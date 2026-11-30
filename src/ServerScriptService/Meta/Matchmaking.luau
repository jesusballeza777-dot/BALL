--[[
	Matchmaking — emparejamiento (DOC 04 §4.12; DOC 06 §6.6 MatchmakingService y §6.9–6.10, Vol. II).

	Casual: ventana de ±100 de MMR que se amplía cada 10 s; bots a los 45 s.
	Ranked: solo humanos; ±150 que crece hasta ±400 a los 90 s; después se ofrece Casual. Acceso: nivel 10 y
	20 partidas (D-29); las 3 funciones ordenadas por preferencia (R-03) deciden el reparto de posiciones.
	Entreno: inmediato con bots pasivos. Grupos: juntos en el mismo equipo; un grupo de 4 sin rivales en grupo
	juega con +100 de MMR. Mientras espera, QueueStatus (E-05) a 1 Hz con la espera estimada.
	Claves de MemoryStore (§6.9): mm:{modo}:{región} (tickets, 120 s), mm:lock:{modo}:{región} (5 s),
	mm:assign:{ticketId} (60 s). Teletransporte con 2 reintentos y vuelta a la cola sin perder el sitio.

	Modos de despliegue (atributo Workspace.TB_PlaceRole puesto por el proyecto de Rojo):
	  "All"   → vestuario y partidos en el mismo servidor (Studio, pruebas, lugar único).
	  "Lobby" → cola entre servidores con MemoryStore; el partido va a un servidor reservado del
	            lugar "Match" (Config.Places.MatchPlaceId). Si no está configurado, cae a "All".
	  "Match" → recibe la plantilla por TeleportData y, al acabar, devuelve al vestuario.
]]

local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Matchmaking = {}

local ctx, Config, MatchmakingLogic, LeagueLogic
local REGION = "global" -- [PROTO] regiones vecinas unidas mientras la población sea baja (§4.12.7)
local waitSamples: { [string]: { number } } = { Casual = {}, Ranked = {} }

local function mmKey(mode: string): string
	return "mm:" .. mode .. ":" .. REGION -- DOC 06 §6.9
end
local tickets: { [Player]: any } = {}
local parties: { [Player]: { leader: Player, members: { Player } } } = {}
local partyInvites: { [Player]: Player } = {}
local role = "All"

function Matchmaking.init(c)
	ctx = c
	Config = c.Config
	MatchmakingLogic = require(c.Shared.Logic.MatchmakingLogic)
	LeagueLogic = require(c.Shared.Logic.LeagueLogic)
	role = Workspace:GetAttribute("TB_PlaceRole") or "All"

	local R = c.Requests
	R.register("queueJoin", function(player, mode, prefs) -- R-10
		if type(prefs) == "table" then
			ctx.MatchService.setPositionPreference(player, prefs)
		end
		return Matchmaking.join(player, mode)
	end, "QueueJoin")
	R.register("queueLeave", function(player) -- R-11
		Matchmaking.leave(player)
		ctx.Telemetry.event(player, "queue_cancel", {})
		return R.ok()
	end, "QueueLeave")
	R.register("leaveMatch", function(player)
		ctx.MatchService.leave(player)
		return R.ok()
	end)
	R.register("partyInvite", function(player, userId)
		local target = type(userId) == "number" and Players:GetPlayerByUserId(userId)
		if not target or target == player then
			return R.fail("no_esta")
		end
		partyInvites[target] = player
		R.notify(target, "partyInvite", { from = player.DisplayName })
		return R.ok()
	end)
	R.register("partyRespond", function(player, accept)
		local leader = partyInvites[player]
		partyInvites[player] = nil
		if not leader or accept ~= true or not leader.Parent then
			return R.ok()
		end
		local party = parties[leader] or { leader = leader, members = { leader } }
		if #party.members >= Config.Match.TeamSize then
			return R.fail("grupo_lleno")
		end
		table.insert(party.members, player)
		for _, m in party.members do
			parties[m] = party
			R.notify(m, "party", { members = Matchmaking.partyNames(party) })
		end
		return R.ok()
	end)
	R.register("partyLeave", function(player)
		Matchmaking.leaveParty(player)
		return R.ok()
	end)
end

function Matchmaking.partyOf(player: Player)
	return parties[player]
end

function Matchmaking.partyNames(party)
	local out = {}
	for _, m in party.members do
		table.insert(out, m.DisplayName)
	end
	return out
end

function Matchmaking.leaveParty(player: Player)
	local party = parties[player]
	if not party then
		return
	end
	parties[player] = nil
	local idx = table.find(party.members, player)
	if idx then
		table.remove(party.members, idx)
	end
	if party.leader == player then
		party.leader = party.members[1]
	end
	for _, m in party.members do
		ctx.Requests.notify(m, "party", { members = Matchmaking.partyNames(party) })
	end
end

local function crossServer(): boolean
	return role == "Lobby" and Config.Places.MatchPlaceId ~= 0 and not RunService:IsStudio()
end

function Matchmaking.join(player: Player, mode: any)
	local R = ctx.Requests
	if mode ~= "Casual" and mode ~= "Ranked" and mode ~= "Entreno" then
		return R.fail("modo")
	end
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	if ctx.Tutorial.isActive(player) or ctx.MatchService.forPlayer(player) then
		return R.fail("ocupado")
	end
	if mode == "Ranked" then
		if not ctx.LiveOps.switchOn("Ranked") then
			return R.fail("ranked_apagado") -- [§14.3] la cola de Ranked se cierra (banner en la selección de modo)
		end
		if not LeagueLogic.canPlayRanked(d.level, d.stats.matches or 0, Config) then
			ctx.Requests.notice(player, "N-14") -- «Ranked se abre en el nivel 10 con 20 partidos.»
			return R.fail("ranked_requisito") -- nivel 10 y 20 partidas (la pantalla muestra el requisito)
		end
		if (d.moderation.rankedBanUntil or 0) > os.time() then
			return R.fail("ranked_bloqueado")
		end
	end
	local party = parties[player]
	if party and party.leader ~= player then
		return R.fail("solo_lider")
	end
	if mode == "Entreno" then
		ctx.MatchService.create({ mode = "Entreno", teams = { A = { player }, B = {} } })
		return R.ok({ started = true })
	end
	local members = if party then party.members else { player }
	local partyIds = {}
	for _, m in members do
		table.insert(partyIds, m.UserId)
	end
	for _, m in members do
		tickets[m] = {
			id = m.UserId,
			player = m,
			mmr = ctx.PlayerData.mmrOf(m),
			ping = math.clamp(m:GetNetworkPing(), 0, 2),
			joinedAt = os.clock(),
			wallJoined = os.time(),
			mode = mode,
			party = if #partyIds > 1 then partyIds else nil,
			prefs = ctx.MatchService.positionPreference(m.UserId),
			region = REGION,
		}
		m:SetAttribute("Queue", mode)
		ctx.Telemetry.event(m, "queue_join", { mode = mode })
	end
	if crossServer() then
		task.spawn(Matchmaking.publishTicket, tickets[player])
	end
	return R.ok({ queued = true })
end

function Matchmaking.leave(player: Player)
	local party = parties[player]
	local members = if party then party.members else { player }
	for _, m in members do
		tickets[m] = nil
		m:SetAttribute("Queue", "")
		if crossServer() then
			task.spawn(function()
				pcall(function()
					MemoryStoreService:GetSortedMap(mmKey("Casual")):RemoveAsync(tostring(m.UserId))
					MemoryStoreService:GetSortedMap(mmKey("Ranked")):RemoveAsync(tostring(m.UserId))
				end)
			end)
		end
	end
end

-- Devuelve al jugador al vestuario (o al lugar del vestuario si estamos en el lugar Partido).
function Matchmaking.returnToLobby(player: Player)
	if role == "Match" and Config.Places.LobbyPlaceId ~= 0 and not RunService:IsStudio() then
		pcall(function()
			TeleportService:TeleportAsync(Config.Places.LobbyPlaceId, { player })
		end)
		return
	end
	ctx.Lobby.respawn(player)
end

---------------------------------------------------------------------------
-- Cola local (lugar único)
---------------------------------------------------------------------------
local function formLocal()
	local now = os.clock()
	for _, mode in { "Casual", "Ranked" } do
		local list = {}
		for p, t in tickets do
			if p.Parent and t.mode == mode then
				table.insert(list, t)
			else
				if not p.Parent then
					tickets[p] = nil
				end
			end
		end
		if #list > 0 then
			-- DOC 04 §4.5: bots a los 45 s. Solo en Studio se acorta para poder probar.
			local fillAt = if RunService:IsStudio() then Config.Matchmaking.StudioBotFillAt else nil
			local res, status = MatchmakingLogic.tryForm(list, mode, now, Config, fillAt)
			if res then
				local teams = { A = {}, B = {} }
				for _, team in { "A", "B" } do
					for _, id in res.teams[team] do
						local p = Players:GetPlayerByUserId(id)
						if p then
							table.insert(teams[team], p)
							tickets[p] = nil
							p:SetAttribute("Queue", "")
						end
					end
				end
				local prefs = {}
				for _, team in { "A", "B" } do
					for _, p in teams[team] do
						prefs[p.UserId] = ctx.MatchService.positionPreference(p.UserId)
					end
				end
				for _, t in list do
					if not tickets[t.player] then
						Matchmaking.recordWait(mode, now - t.joinedAt)
						ctx.Telemetry.event(
							t.player,
							"queue_match_found",
							{ mode = mode, wait = math.floor(now - t.joinedAt) }
						)
					end
				end
				ctx.MatchService.create({ mode = mode, teams = teams, prefs = prefs })
			else
				for _, t in list do
					local waited = math.floor(now - t.joinedAt)
					-- QueueStatus (E-05): estado, jugadores encontrados y espera estimada.
					ctx.Requests.notify(t.player, "queue", {
						mode = mode,
						waited = waited,
						status = status,
						found = #list,
						estimate = Matchmaking.estimate(mode),
					})
					if status == "ofrecer_casual" then
						tickets[t.player] = nil
						t.player:SetAttribute("Queue", "")
					end
				end
			end
		end
	end
end

-- Espera estimada (DOC 05 P-03/P-04): media de las últimas esperas registradas por modo.
function Matchmaking.recordWait(mode: string, seconds: number)
	local list = waitSamples[mode]
	if not list then
		return
	end
	table.insert(list, seconds)
	while #list > 20 do
		table.remove(list, 1)
	end
end

function Matchmaking.estimate(mode: string): number
	local list = waitSamples[mode] or {}
	if #list == 0 then
		return if mode == "Ranked" then Config.Matchmaking.RankedMaxWait / 2 else Config.Matchmaking.BotFillAt / 2
	end
	local s = 0
	for _, v in list do
		s += v
	end
	return math.floor(s / #list + 0.5)
end

---------------------------------------------------------------------------
-- Cola entre servidores (MemoryStore + servidor reservado)
---------------------------------------------------------------------------
function Matchmaking.publishTicket(t)
	pcall(function()
		local map = MemoryStoreService:GetSortedMap(mmKey(t.mode))
		map:SetAsync(
			tostring(t.id),
			{ mmr = t.mmr, ping = t.ping, t = t.wallJoined, job = game.JobId, party = t.party, prefs = t.prefs },
			Config.Matchmaking.TicketTTL,
			t.wallJoined
		)
	end)
end

local function acquireLock(mode: string): boolean
	local ok, got = pcall(function()
		local map = MemoryStoreService:GetSortedMap("mm:lock:" .. mode .. ":" .. REGION)
		local mine = false
		map:UpdateAsync("lock", function(old)
			if old and old.job ~= game.JobId and os.time() - old.t < Config.Matchmaking.LockTTL then
				return nil
			end
			mine = true
			return { job = game.JobId, t = os.time() }
		end, Config.Matchmaking.LockTTL)
		return mine
	end)
	return ok and got == true
end

local function formCross()
	for _, mode in { "Casual", "Ranked" } do
		if not acquireLock(mode) then
			continue
		end
		pcall(function()
			local map = MemoryStoreService:GetSortedMap(mmKey(mode))
			local items = map:GetRangeAsync(Enum.SortDirection.Ascending, 100)
			local list = {}
			local prefs = {}
			for _, it in items do
				local v = it.value
				table.insert(
					list,
					{ id = tonumber(it.key), mmr = v.mmr, ping = v.ping, joinedAt = v.t, mode = mode, party = v.party }
				)
				prefs[tonumber(it.key)] = v.prefs
			end
			local res = MatchmakingLogic.tryForm(list, mode, os.time(), Config)
			if not res then
				return
			end
			for _, id in res.used do
				map:RemoveAsync(tostring(id))
			end
			local code = TeleportService:ReserveServer(Config.Places.MatchPlaceId)
			local payload = { code = code, mode = mode, teams = res.teams, prefs = prefs, config = Config.VERSION }
			-- mm:assign:{ticketId} (60 s): partido asignado y código del servidor reservado.
			local assign = MemoryStoreService:GetSortedMap("mm:assign")
			for _, id in res.used do
				assign:SetAsync(tostring(id), payload, Config.Matchmaking.AssignTTL)
			end
			MessagingService:PublishAsync("TB_MM_Match", payload)
		end)
	end
end

-- Teletransporte con reintentos (DOC 05 P-04): 2 reintentos y vuelta a la cola sin perder el sitio.
local function teleportWithRetry(players: { Player }, options, mode: string)
	for attempt = 1, Config.Matchmaking.TeleportRetries + 1 do
		local ok = pcall(function()
			TeleportService:TeleportAsync(Config.Places.MatchPlaceId, players, options)
		end)
		if ok then
			return
		end
		if attempt <= Config.Matchmaking.TeleportRetries then
			task.wait(1.5 * attempt)
		end
	end
	for _, p in players do
		if p.Parent then
			Matchmaking.join(p, mode)
			ctx.Requests.notice(p, "N-02")
		end
	end
end

local function onMatchMessage(message)
	local data = message.Data
	if type(data) ~= "table" then
		return
	end
	local mine = {}
	for _, team in { "A", "B" } do
		for _, id in data.teams[team] or {} do
			local p = Players:GetPlayerByUserId(id)
			if p then
				table.insert(mine, p)
				tickets[p] = nil
			end
		end
	end
	if #mine == 0 then
		return
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = data.code
	-- Datos del teletransporte (DOC 06 §6.10): partido, equipos, modo y versión de Config.
	options:SetTeleportData({ mode = data.mode, teams = data.teams, prefs = data.prefs, config = data.config })
	task.spawn(teleportWithRetry, mine, options, data.mode)
end

---------------------------------------------------------------------------
-- Lugar "Match": plantilla por TeleportData
---------------------------------------------------------------------------
local function startMatchPlace()
	local expected = nil
	local arrived = {}
	local started = false
	local function tryStart(force: boolean)
		if started then
			return
		end
		local teams = { A = {}, B = {} }
		local count, total = 0, 0
		if expected then
			for _, team in { "A", "B" } do
				for _, id in expected.teams[team] or {} do
					total += 1
					local p = Players:GetPlayerByUserId(id)
					if p and ctx.PlayerData.isLoaded(p) then
						table.insert(teams[team], p)
						count += 1
					end
				end
			end
		else
			for _, p in arrived do
				if ctx.PlayerData.isLoaded(p) then
					table.insert(if #teams.A <= #teams.B then teams.A else teams.B, p)
					count += 1
				end
			end
			total = count
		end
		if count == 0 then
			return
		end
		if force or count >= total then
			started = true
			local mode = if expected then expected.mode else "Casual"
			local prefs = {}
			if expected and expected.prefs then
				for id, list in expected.prefs do
					prefs[tonumber(id) or id] = list
				end
			end
			local function launch(t)
				ctx.MatchService.create({
					mode = mode,
					teams = t,
					prefs = prefs,
					onFinished = function(_, rematch, nextTeams)
						if rematch then
							launch(nextTeams)
						else
							for _, team in { "A", "B" } do
								for _, p in nextTeams[team] do
									Matchmaking.returnToLobby(p)
								end
							end
						end
					end,
				})
			end
			launch(teams)
		end
	end
	ctx.PlayerData.Loaded:Connect(function(player)
		local joinData = player:GetJoinData()
		local td = joinData and joinData.TeleportData
		if type(td) == "table" and td.teams and not expected then
			expected = td
		end
		table.insert(arrived, player)
		if started then
			-- Reconexión dentro de los 60 s (DOC 04 §4.2).
			ctx.MatchService.tryRejoin(player)
			return
		end
		tryStart(false)
		-- §6.10: espera a los jugadores hasta 15 s; los que no lleguen se sustituyen por bots.
		task.delay(if RunService:IsStudio() then 3 else Config.Match.LoadWaitMax, function()
			tryStart(true)
		end)
	end)
end

function Matchmaking.start()
	if role == "Match" then
		startMatchPlace()
		return
	end
	if crossServer() then
		pcall(function()
			MessagingService:SubscribeAsync("TB_MM_Match", onMatchMessage)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(if crossServer() then 2 else 0.5)
			if crossServer() then
				formCross()
				-- Avisos de espera locales (ventana y bots).
				for p, t in tickets do
					if p.Parent then
						ctx.Requests.notify(
							p,
							"queue",
							{ mode = t.mode, waited = math.floor(os.clock() - t.joinedAt), status = "buscando" }
						)
					end
				end
			else
				formLocal()
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		tickets[p] = nil
		Matchmaking.leaveParty(p)
	end)
end

function Matchmaking.role(): string
	return role
end

return Matchmaking
