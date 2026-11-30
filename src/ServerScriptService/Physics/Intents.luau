--[[
	Intents — recepción y validación de la entrada de los clientes (DOC 06 §6.7, Vol. II).

	· El cliente envía INTENCIONES (dirección, sprint, pulsaciones); el servidor decide. Ningún mensaje del
	  cliente puede expresar un resultado («he marcado», «he ganado», «tengo este objeto»).
	· Entrada de movimiento limitada a 30 Hz (canal no fiable). Acciones discretas con su limitador y, para
	  los mensajes del contrato R-xx, el límite de Config.Net.Requests (un exceso se descarta en silencio y
	  cuenta para el SanityChecker).
	· Todo dato se valida (tipo, finitud, rango); un dato inválido se descarta en silencio.
	Acciones de juego (DOC 05 §5.8): manos I/D, Lanzar (mantener para cargar, soltar para lanzar: pase o
	catapulta, E-07), placaje (F), salto/levantarse, gestos (R-01), marcar el balón (R-02), preferencia de
	posición (R-03), «Listo» (R-04), revancha (R-05), «Desatascar» (R-06), cambio de posición del descanso.
]]

local Intents = {}

local ctx
local intentLimiter
local actionLimiter
local spamCount: { [Player]: number } = {}

local function finiteVec(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e6
end

local function sanitizeMove(v: any): Vector3
	if not finiteVec(v) then
		return Vector3.zero
	end
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude > 1 then
		flat = flat.Unit
	end
	return flat
end
Intents.sanitizeMove = sanitizeMove

local function finiteNumber(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(v, lo, hi)
end

-- Excesos de frecuencia: se descartan en silencio y se cuentan (DOC 06 §6.7, QA-33).
local function countSpam(player: Player)
	spamCount[player] = (spamCount[player] or 0) + 1
	if spamCount[player] % 50 == 0 then
		ctx.Bus.fire("Spam", { player = player, count = spamCount[player] })
	end
end

-- Limitador por mensaje del contrato R-xx (ventana deslizante).
local windows: { [any]: { [string]: { number } } } = {}
function Intents.allowRequest(player: any, name: string): boolean
	local def = ctx.Config.Net.Requests[name]
	if not def or type(def.per) ~= "number" then
		return true -- los límites «por partido/día/sesión» los aplica su manejador
	end
	local t = os.clock()
	windows[player] = windows[player] or {}
	local list = windows[player][name] or {}
	local kept = {}
	for _, at in list do
		if t - at < def.per then
			table.insert(kept, at)
		end
	end
	if #kept >= def.limit then
		windows[player][name] = kept
		countSpam(player)
		return false
	end
	table.insert(kept, t)
	windows[player][name] = kept
	return true
end

function Intents.init(c)
	ctx = c
	intentLimiter = ctx.Net.newRateLimiter(ctx.Config.Net.IntentRateHz + 4)
	actionLimiter = ctx.Net.newRateLimiter(ctx.Config.Net.ActionRateLimit)

	ctx.Net.get("Intent").OnServerEvent:Connect(function(player: Player, move: any, seq: any, sprint: any)
		if not intentLimiter.allow(player) then
			countSpam(player)
			return
		end
		local actor = ctx.Actors.fromPlayer(player)
		if not actor then
			return
		end
		if type(seq) == "number" and seq < actor.intent.seq and actor.intent.seq - seq < 1000 then
			return -- paquete atrasado (canal no fiable)
		end
		actor.intent.move = sanitizeMove(move)
		actor.intent.sprint = sprint == true
		actor.intent.seq = if type(seq) == "number" then seq else actor.intent.seq
		actor.intent.at = os.clock()
		if actor.intent.move.Magnitude > 0.1 then
			actor.lastInputAt = actor.intent.at -- regla 15.1: entrada del jugador
		end
	end)

	ctx.Net.get("Action").OnServerEvent:Connect(function(player: Player, kind: any, a: any, b: any, c2: any, d: any)
		if type(kind) ~= "string" or not actionLimiter.allow(player) then
			countSpam(player)
			return
		end
		Intents.dispatch(player, kind, a, b, c2, d)
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(p)
		intentLimiter.forget(p)
		actionLimiter.forget(p)
		windows[p] = nil
		spamCount[p] = nil
	end)
end

function Intents.dispatch(player: Player, kind: string, a: any, b: any, c2: any, _d: any)
	local actor = ctx.Actors.fromPlayer(player)
	-- Acciones que no requieren cuerpo
	if kind == "rematch" then -- R-05 (sí o no; una vez por partido, lo controla MatchService)
		ctx.MatchService.voteRematch(player, a ~= false)
		return
	elseif kind == "skipReplay" then -- P-06: la repetición de 4 s se puede saltar (si todos saltan, se salta)
		ctx.MatchService.skipReplay(player)
		return
	elseif kind == "skipTutorial" then -- R-18
		ctx.Tutorial.skip(player)
		return
	elseif kind == "positionPref" then -- R-03: orden de las 3 funciones
		if Intents.allowRequest(player, "PositionPreference") and type(a) == "table" then
			ctx.MatchService.setPositionPreference(player, a)
		end
		return
	end
	if not actor then
		return
	end
	actor.lastInputAt = os.clock()
	if kind == "hand" then
		if (a ~= "L" and a ~= "R") or type(b) ~= "boolean" then
			return
		end
		local hint = if typeof(c2) == "Instance" then c2 else nil
		if b then
			ctx.Grab.handDown(actor, a, hint)
		else
			ctx.Grab.handUp(actor, a)
		end
	elseif kind == "throw" then
		-- E-07: Lanzar. a = pulsado (true) / soltado (false); b = dirección de puntería; c2 = inclinación
		-- de la cámara en grados (la catapulta toma de ahí su ángulo, acotado a 25°–60°).
		if type(a) ~= "boolean" then
			return
		end
		local aim = if finiteVec(b) then sanitizeMove(b) else nil
		local pitch = finiteNumber(c2, -89, 89)
		ctx.Throw.input(actor, a, aim, pitch)
	elseif kind == "ability" then -- [U-06] habilidad de la posición
		ctx.Abilities.use(actor)
	elseif kind == "shoot" then -- [U-06] tiro cargado: a = pulsado/soltado; b = dirección
		if type(a) ~= "boolean" then
			return
		end
		ctx.Abilities.shoot(actor, a, if finiteVec(b) then sanitizeMove(b) else nil)
	elseif kind == "passTo" then -- [U-06] pase directo al mejor compañero
		ctx.Abilities.passTo(actor)
	elseif kind == "tackle" then
		ctx.Tackle.request(actor)
	elseif kind == "jump" then
		ctx.Body.requestJump(actor)
	elseif kind == "getup" then
		actor.getupPressed = os.clock()
	elseif kind == "gesture" then -- R-01 (el límite de 3 cada 5 s lo aplica la moderación de gestos)
		if type(a) == "string" and table.find(ctx.Config.Gestures.List, a) then
			ctx.MatchService.gesture(actor, a)
		end
	elseif kind == "markBall" then -- R-02
		if Intents.allowRequest(player, "MarkBall") then
			ctx.MatchService.markBall(actor)
		end
	elseif kind == "position" then
		if type(a) == "string" and ctx.Config.Positions[a] then
			ctx.MatchService.pickPosition(actor, a)
		end
	elseif kind == "ready" then -- R-04
		ctx.MatchService.ready(actor)
	elseif kind == "unstuck" then -- R-06
		if Intents.allowRequest(player, "Unstuck") then
			ctx.MatchService.unstuck(actor)
		end
	elseif kind == "halftimeAnswer" then -- E-09: aceptar o rechazar el cambio propuesto
		if type(a) == "boolean" then
			ctx.MatchService.answerHalftimeProposal(actor, a)
		end
	end
end

-- Los bots usan exactamente la misma vía que los humanos (DOC 04 §4.15: mismas acciones y validaciones).
function Intents.botAction(actor, kind: string, a: any, b: any, c2: any, d: any)
	if kind == "hand" then
		if b then
			ctx.Grab.handDown(actor, a, c2)
		else
			ctx.Grab.handUp(actor, a)
		end
	elseif kind == "throw" then
		ctx.Throw.input(actor, a, b, c2)
	elseif kind == "tackle" then
		ctx.Tackle.request(actor)
	elseif kind == "jump" then
		ctx.Body.requestJump(actor)
	elseif kind == "getup" then
		actor.getupPressed = os.clock()
	elseif kind == "gesture" then
		ctx.MatchService.gesture(actor, a)
	end
	local _ = d
end

return Intents
