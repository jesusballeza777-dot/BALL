--[[
	MatchmakingLogic — emparejamiento puro (DOC 04 §4.5, DOC 06 §6.1).

	Casual: por MMR y ping, con la ventana ampliada cada 10 s y bots a los 45 s.
	Ranked: solo humanos, con espera máxima de 90 s.
	Entreno / Tutorial: inmediato con bots.
	Los grupos (party) se mantienen en el mismo equipo ("Invitar a amigos").
]]

local MatchmakingLogic = {}

export type Ticket = {
	id: any, -- userId
	mmr: number,
	ping: number, -- segundos
	joinedAt: number,
	mode: string,
	party: { any }?, -- ids del grupo (incluido el propio)
}

function MatchmakingLogic.window(waited: number, cfg)
	local steps = math.floor(waited / cfg.Matchmaking.WindowInterval)
	return cfg.Matchmaking.MMRWindowStart + steps * cfg.Matchmaking.MMRWindowGrowth,
		cfg.Matchmaking.PingWindowStart + steps * cfg.Matchmaking.PingWindowGrowth
end

-- Agrupa tickets por grupo: devuelve unidades {ids, mmr medio, ping máx, joinedAt mínimo}.
local function units(tickets: { Ticket })
	local byParty = {}
	local list = {}
	for _, t in tickets do
		local key = if t.party and #t.party > 1 then table.concat((function()
			local c = table.clone(t.party)
			table.sort(c, function(a, b)
				return tostring(a) < tostring(b)
			end)
			for i, v in c do
				c[i] = tostring(v)
			end
			return c
		end)(), ",") else tostring(t.id)
		local u = byParty[key]
		if not u then
			u = { ids = {}, mmrSum = 0, ping = 0, joinedAt = math.huge }
			byParty[key] = u
			table.insert(list, u)
		end
		table.insert(u.ids, t.id)
		u.mmrSum += t.mmr
		u.ping = math.max(u.ping, t.ping)
		u.joinedAt = math.min(u.joinedAt, t.joinedAt)
	end
	for _, u in list do
		u.mmr = u.mmrSum / #u.ids
	end
	table.sort(list, function(a, b)
		return a.joinedAt < b.joinedAt
	end)
	return list
end

--[[
	Intenta formar un partido.
	Devuelve nil o { teams = { A = {ids}, B = {ids} }, bots = n, mode } y la lista de ids usados.
	`status` explica por qué no hay partido (para la UI) cuando devuelve nil.
]]
function MatchmakingLogic.tryForm(tickets: { Ticket }, mode: string, now: number, cfg, botFillAt: number?)
	local size = cfg.Match.TeamSize * 2
	local pool = {}
	for _, t in tickets do
		if t.mode == mode then
			table.insert(pool, t)
		end
	end
	if #pool == 0 then
		return nil, "vacio"
	end
	local us = units(pool)
	local anchor = us[1]
	local waited = now - anchor.joinedAt

	if mode == "Entreno" or mode == "Tutorial" then
		local chosen = { anchor }
		return MatchmakingLogic.balance(chosen, size, cfg), "listo"
	end

	local mmrWin, pingWin = MatchmakingLogic.window(waited, cfg)
	local chosen = { anchor }
	local count = #anchor.ids
	for i = 2, #us do
		local u = us[i]
		if count + #u.ids <= size and math.abs(u.mmr - anchor.mmr) <= mmrWin and u.ping <= math.max(pingWin, anchor.ping) then
			table.insert(chosen, u)
			count += #u.ids
		end
		if count == size then
			break
		end
	end

	if count == size then
		return MatchmakingLogic.balance(chosen, size, cfg), "listo"
	end

	if mode == "Ranked" then
		if waited >= cfg.Matchmaking.RankedMaxWait then
			return nil, "ranked_timeout"
		end
		return nil, "buscando"
	end

	-- Casual: bots a los 45 s.
	local fillAt = botFillAt or cfg.Matchmaking.BotFillAt
	if waited >= fillAt then
		return MatchmakingLogic.balance(chosen, size, cfg), "bots"
	end
	return nil, "buscando"
end

-- Reparte unidades en dos equipos equilibrando el MMR (grupos juntos). Rellena con bots.
function MatchmakingLogic.balance(chosen, size: number, _cfg)
	local half = size // 2
	local sorted = table.clone(chosen)
	table.sort(sorted, function(a, b)
		if #a.ids ~= #b.ids then
			return #a.ids > #b.ids
		end
		return a.mmr > b.mmr
	end)
	local A, B = {}, {}
	local sumA, sumB = 0, 0
	for _, u in sorted do
		local canA = #A + #u.ids <= half
		local canB = #B + #u.ids <= half
		local toA
		if canA and canB then
			toA = sumA <= sumB
		else
			toA = canA
		end
		if toA then
			for _, id in u.ids do
				table.insert(A, id)
			end
			sumA += u.mmr * #u.ids
		elseif canB then
			for _, id in u.ids do
				table.insert(B, id)
			end
			sumB += u.mmr * #u.ids
		end
	end
	local used = {}
	for _, id in A do
		table.insert(used, id)
	end
	for _, id in B do
		table.insert(used, id)
	end
	return {
		teams = { A = A, B = B },
		botsA = half - #A,
		botsB = half - #B,
		used = used,
	}
end

--[[
	Desconexión (DOC 04 §4.2): entra un bot en 5 s y el jugador puede volver en 60 s.
	Devuelve la acción a tomar para un hueco en función del tiempo.
]]
function MatchmakingLogic.disconnectAction(disconnectedFor: number, botAssigned: boolean, cfg): string
	if disconnectedFor >= cfg.Match.RejoinWindow then
		return "liberar_hueco"
	end
	if not botAssigned and disconnectedFor >= cfg.Match.DisconnectBotDelay then
		return "meter_bot"
	end
	return "esperar"
end

-- Abandonos en Ranked (DOC 06 §6.5): tres abandonos en 24 h bloquean Ranked durante 30 min.
function MatchmakingLogic.registerAbandon(abandons: { number }, now: number)
	local recent = {}
	for _, t in abandons do
		if now - t < 24 * 3600 then
			table.insert(recent, t)
		end
	end
	table.insert(recent, now)
	local lockUntil = 0
	if #recent >= 3 then
		lockUntil = now + 30 * 60
	end
	return recent, lockUntil
end

return MatchmakingLogic
