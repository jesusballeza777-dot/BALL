--[[
	MatchService — crea y gestiona partidos; enruta eventos del bus hacia el partido de cada actor.

	En el lugar "Partido" (DOC 10: Lobby y Partido van en lugares separados) hay un partido por
	servidor reservado. En el lugar "All" (desarrollo/Studio) pueden convivir varios partidos con
	el vestuario, cada uno en su propio estadio desplazado.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local MatchService = {}

local ctx, Config, ModerationLogic
local matches: { any } = {}
local usedOrigins: { [number]: boolean } = {}
local nextMatchId = 0

function MatchService.init(c)
	ctx = c
	Config = c.Config
	ModerationLogic = require(c.Shared.Logic.ModerationLogic)

	-- Faltas detectadas por la física → el partido decide (solo en juego).
	ctx.Bus.on("Foul", function(e)
		local m = e.actor and e.actor.match
		if m and not m.finished then
			m:onFoul(e.actor, e.kind, e.position, e.target)
		end
	end)
	ctx.Bus.on("BallStuck", function(e)
		local m = e.ball and e.ball.match
		if m and not m.finished then
			m:neutralDropNear()
		end
	end)
	-- Comentaristas (DOC 03 §3.7–3.8): el servidor solo emite el evento; cada cliente elige la línea.
	ctx.Bus.on("CatapultLaunch", function(e)
		local m = e.launcher.match
		if m then
			m:comment("Catapulta")
		end
	end)
	ctx.Bus.on("CatapultLand", function(e)
		local f = e.flight
		local m = f and f.projectile and f.projectile.match
		if m and not f.scored and (e.hard or not f.touchedBall) then
			m:comment("CatapultaFallida")
		end
		-- Niveles 3 y 4 de dominio (DOC 02 §2.13): logros «Muelle de Oro» y «Triple Salto».
		local launcher = f and f.launcher
		if launcher and launcher.player then
			if f.bounced then
				ctx.Rewards.grantAchievement(launcher.player, "catapulta_rebote")
			end
			if f.triple then
				ctx.Rewards.grantAchievement(launcher.player, "catapulta_triple")
			end
		end
	end)
	ctx.Bus.on("CatapultCancel", function(e)
		local m = e.launcher and e.launcher.match
		if m and e.reason == "Interrumpida" then
			m:comment("CatapultaFallida")
		end
	end)
	ctx.Bus.on("ChainFormed", function(e)
		local m = e.members[1] and e.members[1].match
		if m then
			m:comment("Cadena")
		end
	end)
	ctx.Bus.on("WallEnd", function(e)
		local m = e.members[1] and e.members[1].match
		if m and e.reason == "placaje_doble" then
			m:comment("MurallaRota")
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
		if not e.counts then
			return -- [Vol. III §2.20] solo las técnicas que cuentan llegan a comentarios, retos y avisos
		end
		local m = e.actor and e.actor.match
		if m and e.technique == "Rescate" then
			m:comment("Rescate")
		end
		if e.actor and e.actor.stats then
			local key = "tech_" .. e.technique
			e.actor.stats[key] = (e.actor.stats[key] or 0) + 1 -- contadores de retos (DOC 07 §7.7)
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
			m:comment(if e.tackleKind == "Doble" then "PlacajeDoble" else "Caida")
		else
			m:comment("Caida")
		end
		m:broadcast("fall", { id = e.actor.id, reason = e.reason })
	end)
	ctx.Bus.on("Tackle", function(e)
		local m = e.actor.match
		if m and e.hit then
			m:broadcast("tackle", { id = e.actor.id, target = e.target and e.target.id or 0, kind = e.kind })
			if e.kind == "Doble" then
				m.recentDoubleTackleAt = os.clock() -- jugada del partido (+1)
			end
		elseif m and e.hit == false and not e.blocked then
			m:comment("PlacajeFallido")
		end
	end)
	ctx.Bus.on("Steal", function(e)
		local m = e.actor.match
		if m then
			m:comment("PlacajeDoble")
		end
	end)
	ctx.Bus.on("Pass", function(e)
		e.from.stats.passes = (e.from.stats.passes or 0) + 1
		if e.kind == "mano" and e.to and e.to.stats then
			e.to.stats.handPassesReceived = (e.to.stats.handPassesReceived or 0) + 1
		end
	end)
	-- Paradas del Portero-Ancla: atrapa en su área un balón lanzado por un rival (retos y MVP).
	ctx.Bus.on("BallHeld", function(h)
		local a = h.actor
		local ball = h.ball
		local m = a and a.match
		if
			m
			and a.position == "Ancla"
			and ball.thrownBy
			and ctx.Actors.rivals(ball.thrownBy, a)
			and os.clock() - (ball.thrownAt or 0) < 3
			and m:isInOwnArea(a)
		then
			a.stats.saves = (a.stats.saves or 0) + 1
		end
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
			if
				os.clock() - t0 <= Config.Hands.PassWindow
				and h.actor ~= thrower
				and ctx.Actors.teammates(h.actor, thrower)
			then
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
	return Vector3.new(1400 + slot * Config.Field.ArenaSpacing, 0, 0), slot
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
		prefs = opts.prefs,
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
		MatchService.create({ mode = m.mode, stadium = MatchService.pickStadium(), teams = teams, prefs = m.prefs })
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
		-- [Vol. III §14.3] Interruptor «Cañones del Tejado»: el Tejado sale de la rotación.
		local switchedOff = name == "Tejado" and not ctx.LiveOps.switchOn("CanonesTejado")
		if Config.Stadiums[name].enabled and not switchedOff then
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

function MatchService.voteRematch(player: Player, yes: boolean?)
	local m = MatchService.forPlayer(player)
	if m then
		m:voteRematch(player, yes)
	end
end

function MatchService.pickPosition(actor, position: string)
	if actor.match then
		actor.match:pickPosition(actor, position)
	end
end

-- R-03: preferencia de posición (orden de las 3 funciones), en cola o en la presentación.
local positionPrefs: { [number]: { string } } = {}
function MatchService.setPositionPreference(player: Player, order: any)
	if type(order) ~= "table" or #order ~= 3 then
		return
	end
	local seen = {}
	for _, pos in order do
		if type(pos) ~= "string" or not Config.Positions[pos] or seen[pos] then
			return -- permutación no válida
		end
		seen[pos] = true
	end
	positionPrefs[player.UserId] = { order[1], order[2], order[3] }
	ctx.PlayerData.setPreferredPosition(player, order[1])
end

function MatchService.positionPreference(userId: number): { string }?
	return positionPrefs[userId]
end

-- R-04
function MatchService.ready(actor)
	if actor.match then
		actor.match:setReady(actor)
	end
end

-- R-06
function MatchService.unstuck(actor)
	if actor.match then
		actor.match:requestUnstuck(actor)
	end
end

-- E-09
function MatchService.answerHalftimeProposal(actor, accept: boolean)
	if actor.match then
		actor.match:answerHalftimeProposal(actor, accept)
	end
end

-- R-02: marcar el balón.
function MatchService.markBall(actor)
	if actor.match then
		actor.match:markBall(actor)
	end
end

function MatchService.skipReplay(player: Player)
	local m = MatchService.forPlayer(player)
	if m then
		m:skipReplay(player)
	end
end

--[[
	Gestos (DOC 04 §4.16; regla 15.2): rueda de 8 gestos con icono y sonido. Límite: 3 gestos cada 5 s;
	un exceso silencia los gestos del jugador 30 s; si se repite, el resto del partido (DOC 06 §6.13).
]]
function MatchService.gesture(actor, name: string)
	local t = os.clock()
	local key = actor.player or actor
	local m = actor.match
	local store = if m then m.gestureState else MatchService._lobbyGestures
	store[key] = store[key] or {}
	local ok, state, sanction = ModerationLogic.gesture(store[key], t, Config)
	store[key] = state
	if sanction and actor.player then
		-- [§5.16] N-09 «Demasiados gestos seguidos. Respira 30 segundos.»
		ctx.Requests.notice(actor.player, "N-09", {
			seconds = if sanction == "silencio_30s" then Config.Gestures.SilenceDuration else -1,
		})
		ctx.Telemetry.event(actor.player, "gesture_silenced", { sanction = sanction })
	end
	if not ok then
		return
	end
	actor.model:SetAttribute("Gesture", name)
	actor.model:SetAttribute("GestureAt", Workspace:GetServerTimeNow())
	ctx.Bus.fire("Gesture", { actor = actor, name = name })
end
MatchService._lobbyGestures = {}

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
