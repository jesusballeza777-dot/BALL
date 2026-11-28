--[[
	Intents — recepción y validación de la entrada de los clientes (DOC 06 §6.3/§6.5).

	· El cliente envía INTENCIONES (dirección, pulsaciones); el servidor decide.
	· Entrada limitada a 30 Hz; acciones discretas con su propio limitador.
	· Todo dato se valida (tipo, finitud, rango); un dato inválido se descarta en silencio.
]]

local Intents = {}

local ctx
local intentLimiter
local actionLimiter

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

function Intents.init(c)
	ctx = c
	intentLimiter = ctx.Net.newRateLimiter(ctx.Config.Net.IntentRateHz + 4)
	actionLimiter = ctx.Net.newRateLimiter(ctx.Config.Net.ActionRateLimit)

	ctx.Net.get("Intent").OnServerEvent:Connect(function(player: Player, move: any, seq: any)
		if not intentLimiter.allow(player) then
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
		actor.intent.seq = if type(seq) == "number" then seq else actor.intent.seq
		actor.intent.at = os.clock()
	end)

	ctx.Net.get("Action").OnServerEvent:Connect(function(player: Player, kind: any, a: any, b: any, c2: any, d: any)
		if type(kind) ~= "string" or not actionLimiter.allow(player) then
			return
		end
		Intents.dispatch(player, kind, a, b, c2, d)
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(p)
		intentLimiter.forget(p)
		actionLimiter.forget(p)
	end)
end

function Intents.dispatch(player: Player, kind: string, a: any, b: any, c2: any, d: any)
	local actor = ctx.Actors.fromPlayer(player)
	-- Acciones que no requieren cuerpo
	if kind == "rematch" then
		ctx.MatchService.voteRematch(player)
		return
	elseif kind == "skipTutorial" then
		ctx.Tutorial.skip(player)
		return
	end
	if not actor then
		return
	end
	if kind == "hand" then
		if (a ~= "L" and a ~= "R") or type(b) ~= "boolean" then
			return
		end
		local hint = if typeof(c2) == "Instance" then c2 else nil
		local throwDir = if finiteVec(d) then sanitizeMove(d) else nil
		if b then
			ctx.Grab.handDown(actor, a, hint)
		else
			ctx.Grab.handUp(actor, a, throwDir)
		end
	elseif kind == "tackle" then
		ctx.Tackle.request(actor)
	elseif kind == "jump" then
		ctx.Body.requestJump(actor)
	elseif kind == "getup" then
		actor.getupPressed = os.clock()
	elseif kind == "gesture" then
		if type(a) == "string" and table.find(ctx.Config.Gestures.List, a) then
			ctx.MatchService.gesture(actor, a)
		end
	elseif kind == "position" then
		if type(a) == "string" and ctx.Config.Positions[a] then
			ctx.MatchService.pickPosition(actor, a)
		end
	end
end

-- Los bots usan exactamente la misma vía que los humanos (DOC 04 §4.7: mismas reglas).
function Intents.botAction(actor, kind: string, a: any, b: any, c2: any, d: any)
	if kind == "hand" then
		if b then
			ctx.Grab.handDown(actor, a, c2)
		else
			ctx.Grab.handUp(actor, a, d)
		end
	elseif kind == "tackle" then
		ctx.Tackle.request(actor)
	elseif kind == "jump" then
		ctx.Body.requestJump(actor)
	elseif kind == "getup" then
		actor.getupPressed = os.clock()
	elseif kind == "gesture" then
		ctx.MatchService.gesture(actor, a)
	end
end

return Intents
