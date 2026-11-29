--[[
	MatchmakingLogic — emparejamiento puro (DOC 04 §4.12, Vol. II).

	1. Cada ticket lleva jugadores, MMR medio y máximo, región, ping, preferencias de posición y grupo.
	2. Se forman partidos de 8 minimizando la diferencia de MMR entre equipos y la espera.
	3. Reparto en «serpiente»: el mejor al A, el 2.º y el 3.º al B, el 4.º y el 5.º al A… (grupos juntos).
	4. Un grupo de 4 prefiere rivales que también sean grupo; si no hay, juega con +100 de MMR.
	5. Casual: ventana de ±100 que se amplía cada 10 s; bots a los 45 s.
	6. Ranked: ventana de ±150 que crece hasta ±400 a los 90 s; después se ofrece Casual.
	Entreno / Tutorial: inmediato con bots. Los bots eligen su nivel según el MMR medio (§4.15).
]]

local MatchmakingLogic = {}

export type Ticket = {
	id: any, -- userId
	mmr: number,
	ping: number, -- segundos
	joinedAt: number,
	mode: string,
	party: { any }?, -- ids del grupo (incluido el propio)
	prefs: { string }?, -- orden de las 3 funciones (Ranked, R-03)
	region: string?,
}

-- Ventana de MMR y de ping según el modo y la espera.
function MatchmakingLogic.window(waited: number, cfg, mode: string?)
	local M = cfg.Matchmaking
	local steps = math.floor(waited / M.WindowInterval)
	local ping = M.PingWindowStart + steps * M.PingWindowGrowth
	if mode == "Ranked" then
		local f = math.clamp(waited / M.RankedMaxWait, 0, 1)
		return M.RankedWindowStart + (M.RankedWindowMax - M.RankedWindowStart) * f, ping
	end
	return M.CasualWindowStart + steps * M.CasualWindowGrowth, ping
end

-- Agrupa tickets por grupo: devuelve unidades {ids, mmr medio, ping máx, joinedAt mínimo}.
local function units(tickets: { Ticket })
	local byParty = {}
	local list = {}
	for _, t in tickets do
		local key = if t.party and #t.party > 1
			then table.concat(
				(function()
					local c = table.clone(t.party)
					table.sort(c, function(a, b)
						return tostring(a) < tostring(b)
					end)
					for i, v in c do
						c[i] = tostring(v)
					end
					return c
				end)(),
				","
			)
			else tostring(t.id)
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
	-- §4.12.4: un grupo de 4 prefiere rivales en grupo; si no los hay, juega con +100 de MMR.
	local fullGroups = 0
	for _, u in us do
		if #u.ids == cfg.Match.TeamSize then
			fullGroups += 1
		end
	end
	if fullGroups == 1 then
		for _, u in us do
			if #u.ids == cfg.Match.TeamSize then
				u.mmr += cfg.Matchmaking.GroupVsSoloMMR
			end
		end
	end
	local anchor = us[1]
	local waited = now - anchor.joinedAt

	if mode == "Entreno" or mode == "Tutorial" then
		local chosen = { anchor }
		return MatchmakingLogic.balance(chosen, size, cfg), "listo"
	end

	local mmrWin, pingWin = MatchmakingLogic.window(waited, cfg, mode)
	local chosen = { anchor }
	local count = #anchor.ids
	for i = 2, #us do
		local u = us[i]
		if
			count + #u.ids <= size
			and math.abs(u.mmr - anchor.mmr) <= mmrWin
			and u.ping <= math.max(pingWin, anchor.ping)
		then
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
			return nil, "ofrecer_casual" -- §4.12.6: después de 90 s se ofrece Casual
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

--[[
	Reparto en dos equipos (§4.12.3): los grupos van juntos (primero, al equipo con menos MMR acumulado)
	y los jugadores sueltos se reparten en «serpiente» por MMR: A, B, B, A, A, B, B, A…
	Rellena con bots los huecos.
]]
function MatchmakingLogic.balance(chosen, size: number, _cfg)
	local half = size // 2
	local groups, singles = {}, {}
	for _, u in chosen do
		if #u.ids > 1 then
			table.insert(groups, u)
		else
			table.insert(singles, u)
		end
	end
	table.sort(groups, function(a, b)
		if #a.ids ~= #b.ids then
			return #a.ids > #b.ids
		end
		return a.mmr > b.mmr
	end)
	table.sort(singles, function(a, b)
		return a.mmr > b.mmr
	end)
	local A, B = {}, {}
	local sumA, sumB = 0, 0
	local function put(team, u)
		for _, id in u.ids do
			table.insert(team, id)
		end
		if team == A then
			sumA += u.mmr * #u.ids
		else
			sumB += u.mmr * #u.ids
		end
	end
	for _, u in groups do
		local canA = #A + #u.ids <= half
		local canB = #B + #u.ids <= half
		if canA and (not canB or sumA <= sumB) then
			put(A, u)
		elseif canB then
			put(B, u)
		end
	end
	-- Serpiente: el turno empieza en el equipo con menos MMR acumulado (con grupos) o en A.
	local pattern = { "A", "B", "B", "A" }
	local offset = if sumA > sumB then 1 else 0
	local k = 0
	for _, u in singles do
		local want = pattern[((k + offset) % 4) + 1]
		k += 1
		local target = if want == "A" then A else B
		if #target >= half then
			target = if target == A then B else A
		end
		if #target < half then
			put(target, u)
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
	Reparto de posiciones en Ranked (§4.11): el emparejador reparte maximizando primeras opciones.
	players = { {id, prefs = {"Muelle","Corredor","Ancla"}} } (hasta 4). Devuelve { [id] = posición }.
]]
function MatchmakingLogic.assignPositions(players, cfg)
	local slots = {}
	for _, pos in cfg.Positions.Order do
		for _ = 1, cfg.Positions[pos].count do
			table.insert(slots, pos)
		end
	end
	local n = #players
	local best, bestCost = nil, math.huge
	local used = {}
	local current = {}
	local function cost(i, pos)
		local prefs = players[i].prefs or cfg.Positions.Order
		local rank = table.find(prefs, pos) or 4
		return (rank - 1) * (rank - 1) -- castiga más una tercera opción que dos segundas
	end
	local function search(i, acc)
		if acc >= bestCost then
			return
		end
		if i > n then
			bestCost = acc
			best = table.clone(current)
			return
		end
		for j, pos in slots do
			if not used[j] then
				used[j] = true
				current[i] = pos
				search(i + 1, acc + cost(i, pos))
				used[j] = false
			end
		end
	end
	search(1, 0)
	local out = {}
	for i, p in players do
		out[p.id] = best and best[i] or "Corredor"
	end
	return out
end

-- Nivel de los bots (§4.15): según el MMR medio del partido; novatos y tutorial contra Pelusa.
function MatchmakingLogic.botLevel(avgMMR: number, minMatchesPlayed: number, mode: string, cfg): string
	if mode == "Tutorial" or minMatchesPlayed < cfg.Bots.NoviceMatches then
		return "Pelusa"
	end
	local level = "Boton"
	for _, name in cfg.Bots.LevelOrder do
		local threshold = cfg.Bots.LevelMMR[name]
		if threshold and avgMMR >= threshold then
			level = name
		end
	end
	return level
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

--[[
	Abandonos en Ranked (DOC 06 §6.13): la primera vez, aviso; 3 en 24 h = 30 min sin Ranked;
	6 en 7 días = 24 h sin Ranked. Devuelve (abandonos recientes, bloqueo hasta, sanción).
]]
function MatchmakingLogic.registerAbandon(abandons: { number }, now: number, cfg)
	local S = cfg.Sanctions.RankedAbandon
	local recent = {}
	for _, t in abandons do
		if now - t < S.tier2.window then
			table.insert(recent, t)
		end
	end
	table.insert(recent, now)
	local in24 = 0
	for _, t in recent do
		if now - t < S.tier1.window then
			in24 += 1
		end
	end
	if #recent >= S.tier2.count then
		return recent, now + S.tier2.ban, "24h"
	elseif in24 >= S.tier1.count then
		return recent, now + S.tier1.ban, "30min"
	end
	return recent, 0, "aviso"
end

return MatchmakingLogic
