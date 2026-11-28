--[[
	MatchService — crea y gestiona partidos; enruta eventos del bus hacia el partido de cada actor.

	En el lugar "Partido" (DOC 10: Lobby y Partido van en lugares separados) hay un partido por
	servidor reservado. En el lugar "All" (desarrollo/Studio) pueden convivir varios partidos con
	el vestuario, cada uno en su propio estadio desplazado.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local MatchService = {}

local ctx, Config
local matches: { any } = {}
local usedOrigins: { [number]: boolean } = {}
local nextMatchId = 0

function MatchService.init(c)
	ctx = c
	Config = c.Config

	-- Faltas detectadas por la física → el partido decide (solo en juego).
	ctx.Bus.on("Foul", function(e)
		local m = e.actor and e.actor.match
		if m and not m.finished then
			m:onFoul(e.actor, e.kind, e.position)
		end
	end)
	ctx.Bus.on("BallStuck", function(e)
		local m = e.ball and e.ball.match
		if m and not m.finished then
			m:neutralDropNear()
		end
	end)
	-- Comentaristas (DOC 03): prioridad gol > catapulta > falta > caída > relleno.
	ctx.Bus.on("CatapultLaunch", function(e)
		local m = e.launcher.match
		if m then
			m:comment("Catapulta")
		end
	end)
	ctx.Bus.on("MatBounce", function(e)
		local m = e.actor.match
		if m then
			m:broadcast("matBounce", { id = e.actor.id })
		end
	end)
	ctx.Bus.on("Whip", function(e)
		local m = e.actor.match
		if m then
			m:comment("Latigo")
		end
	end)
	ctx.Bus.on("WallStart", function(e)
		local m = e.members[1] and e.members[1].match
		if m then
			m:comment("Muralla")
		end
	end)
	ctx.Bus.on("Technique", function(e)
		local m = e.actor and e.actor.match
		if m and e.technique == "Rescate" then
			m:comment("Rescate")
		end
		if m and e.actor.player then
			m:sendTo(e.actor.player, "technique", { technique = e.technique })
		end
	end)
	ctx.Bus.on("Fall", function(e)
		local m = e.actor.match
		if not m then
			return
		end
		if e.reason == "placaje_propio" then
			m:comment("PlacajeFallido")
		elseif e.reason == "placaje" then
			m:comment(if e.tackleKind == "Doble" then "Placaje" else "Caida")
		else
			m:comment("Caida")
		end
		m:broadcast("fall", { id = e.actor.id, reason = e.reason })
	end)
	ctx.Bus.on("Tackle", function(e)
		local m = e.actor.match
		if m and e.hit then
			m:broadcast("tackle", { id = e.actor.id, target = e.target and e.target.id or 0, kind = e.kind })
		end
	end)
	ctx.Bus.on("Steal", function(e)
		local m = e.actor.match
		if m then
			m:comment("Placaje")
		end
	end)
	ctx.Bus.on("Pass", function(e)
		e.from.stats.passes = (e.from.stats.passes or 0) + 1
	end)
	ctx.Bus.on("Throw", function(e)
		-- Pase lanzado: si lo atrapa un compañero en la ventana, cuenta como pase.
		local thrower = e.actor
		local ball = e.ball
		local t0 = os.clock()
		local conn
		conn = ctx.Bus.on("BallHeld", function(h)
			if h.ball ~= ball then
				return
			end
			conn:Disconnect()
			if os.clock() - t0 <= Config.Hands.PassWindow and h.actor ~= thrower and ctx.Actors.teammates(h.actor, thrower) then
				thrower.stats.passes = (thrower.stats.passes or 0) + 1
				ctx.Bus.fire("Pass", { from = thrower, to = h.actor, kind = "lanzado", counted = true })
			end
		end)
		task.delay(Config.Hands.PassWindow + 0.1, function()
			if conn.Connected then
				conn:Disconnect()
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		for _, m in matches do
			m:onPlayerLeft(player)
		end
	end)
end

function MatchService.start() end

local function allocateOrigin(): (Vector3, number)
	local slot = 0
	while usedOrigins[slot] do
		slot += 1
	end
	usedOrigins[slot] = true
	-- Estadios lejos del vestuario (que está en el origen) y separados entre sí.
	return Vector3.new(1400 + slot * 420, 0, 0), slot
end

--[[
	Crea y arranca un partido.
	opts = { mode, stadium?, teams = {A={Player}, B={Player}}, flags?, halfDuration?, halftime?, onFinished? }
]]
function MatchService.create(opts)
	nextMatchId += 1
	local origin, slot = allocateOrigin()
	local stadium = opts.stadium or MatchService.pickStadium()
	local id = string.format("M%04d", nextMatchId)
	local match = ctx.Match.new({
		id = id,
		mode = opts.mode or "Casual",
		stadium = stadium,
		origin = origin,
		teams = opts.teams,
		flags = opts.flags,
		halfDuration = opts.halfDuration,
		halftime = opts.halftime,
		onFinished = function(m, rematch, teams)
			usedOrigins[slot] = nil
			local idx = table.find(matches, m)
			if idx then
				table.remove(matches, idx)
			end
			if opts.onFinished then
				opts.onFinished(m, rematch, teams)
			else
				MatchService.defaultFinished(m, rematch, teams)
			end
		end,
	})
	table.insert(matches, match)
	match:begin()
	ctx.Bus.fire("MatchCreated", { match = match })
	return match
end

function MatchService.defaultFinished(m, rematch: boolean, teams)
	if rematch then
		MatchService.create({ mode = m.mode, stadium = MatchService.pickStadium(), teams = teams })
		return
	end
	for _, team in { "A", "B" } do
		for _, p in teams[team] do
			ctx.Matchmaking.returnToLobby(p)
		end
	end
end

-- Rotación determinista de estadios habilitados (DOC 07: lanzamiento Playa y Nieve; Mes 1 Tejado).
local rotation = 0
function MatchService.pickStadium(): string
	local enabled = {}
	for _, name in Config.Stadiums.Order do
		if Config.Stadiums[name].enabled then
			table.insert(enabled, name)
		end
	end
	rotation += 1
	return enabled[((rotation - 1) % #enabled) + 1]
end

function MatchService.step(dt: number)
	for _, m in table.clone(matches) do
		m:step(dt)
	end
	-- Balones del vestuario.
	if ctx.Lobby and ctx.Lobby.balls then
		for _, b in ctx.Lobby.balls do
			ctx.Ball.step(b, dt)
		end
	end
end

function MatchService.all()
	return matches
end

function MatchService.forPlayer(player: Player)
	local actor = ctx.Actors.fromPlayer(player)
	if actor and actor.match then
		return actor.match
	end
	for _, m in matches do
		for _, team in { "A", "B" } do
			for _, slot in m.slots[team] do
				if slot.player == player or (slot.userId == player.UserId and slot.disconnectedAt) then
					return m
				end
			end
		end
	end
	return nil
end

function MatchService.voteRematch(player: Player)
	local m = MatchService.forPlayer(player)
	if m then
		m:voteRematch(player)
	end
end

function MatchService.pickPosition(actor, position: string)
	if actor.match then
		actor.match:pickPosition(actor, position)
	end
end

-- Gestos (DOC 04 §4.7): sustituyen al chat. Burbuja visible sobre el Blandito.
function MatchService.gesture(actor, name: string)
	local t = os.clock()
	if t < (actor.gestureCooldown or 0) then
		return
	end
	actor.gestureCooldown = t + Config.Gestures.Cooldown
	actor.model:SetAttribute("Gesture", name)
	actor.model:SetAttribute("GestureAt", Workspace:GetServerTimeNow())
	ctx.Bus.fire("Gesture", { actor = actor, name = name })
end

-- Abandonar un Entreno.
function MatchService.leave(player: Player)
	local m = MatchService.forPlayer(player)
	if m and m.mode == "Entreno" then
		m:finish("salida")
	end
end

function MatchService.tryRejoin(player: Player): boolean
	for _, m in matches do
		if m:tryRejoin(player) then
			return true
		end
	end
	return false
end

return MatchService
