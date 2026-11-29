--[[
	FeedbackRelay — puente entre la física del servidor y la sensación de juego del cliente
	(Vol. III DOC 02 §2.21–2.25, prompt 22).

	· Sella cada ACCIÓN en el modelo del Blandito (atributos `Act` = acción y `ActAt` = hora del servidor): todos los
	  clientes (y las repeticiones) reproducen la animación A-xx que toca, sincronizada con el tiempo del servidor.
	  La animación nunca decide nada: el servidor ya aplicó el efecto (AnimationRules.forAction).
	· Envía al cliente el EVENTO de la tabla del §2.22 (`fx`), con el modelo implicado: cada cliente decide su
	  sonido, efecto, cámara, vibración e interfaz con FeedbackRules y sus propios ajustes. Nada de pausas globales.
	· Sella las reacciones de la cara del §3.18 (`ExprEvent`, `ExprAt`).
]]

local Workspace = game:GetService("Workspace")

local FeedbackRelay = {}

local ctx, Config, FeedbackRules

local function stamp(actor, action: string)
	if not actor or actor.removed or not actor.model then
		return
	end
	actor.model:SetAttribute("Act", action)
	actor.model:SetAttribute("ActAt", Workspace:GetServerTimeNow())
end

local function send(actor, eventName: string?, other)
	if not eventName or not actor or not actor.model then
		return
	end
	local payload = { e = eventName, a = actor.model, b = other and other.model or nil }
	local m = actor.match
	if m then
		m:broadcast("fx", payload)
	elseif actor.player then
		ctx.Net.get("MatchEvent"):FireClient(actor.player, "fx", payload, "lobby")
	end
end

function FeedbackRelay.expression(actor, name: string)
	if not actor or not actor.model then
		return
	end
	actor.model:SetAttribute("ExprEvent", name)
	actor.model:SetAttribute("ExprAt", Workspace:GetServerTimeNow())
end

function FeedbackRelay.init(c)
	ctx = c
	Config = c.Config
	FeedbackRules = require(c.Shared.Logic.FeedbackRules)
	local Bus = c.Bus

	Bus.on("Grab", function(e)
		stamp(e.actor, "Alcanzar")
		local ball = e.kind == "Balon" and ctx.Grab.carriedBall(e.actor)
		send(e.actor, FeedbackRules.eventFor("Grab", { kind = e.kind, hug = ball and ball.mode == "hug" }))
	end)
	Bus.on("Release", function(e)
		if e.thrown then
			stamp(e.actor, "Pase")
		end
		send(e.actor, FeedbackRules.eventFor("Release", { thrown = e.thrown }))
	end)
	Bus.on("Pass", function(e)
		stamp(e.from, "Pase")
	end)
	Bus.on("Throw", function(e)
		stamp(e.actor, "Pase")
	end)
	Bus.on("Apartar", function(e)
		stamp(e.actor, "Apartar")
		stamp(e.target, "GolpeLeve")
	end)
	Bus.on("TackleStart", function(e)
		stamp(e.actor, e.kind or "Empujon")
	end)
	Bus.on("Tackle", function(e)
		if e.hit and e.target then
			stamp(e.target, "GolpeFuerte")
		end
		send(e.actor, FeedbackRules.eventFor("Tackle", { hit = e.hit }), e.target)
	end)
	Bus.on("Impact", function(e)
		if e.b then
			stamp(e.b, if (e.speed or 0) > Config.Body.FallThreshold then "GolpeFuerte" else "GolpeLeve")
		end
	end)
	Bus.on("BodyState", function(e)
		local a = e.actor
		if e.to == "Caido" then
			send(a, "Caer")
		end
	end)
	Bus.on("GetUp", function(e)
		local a = e.actor
		local action = if e.reason == "ayuda"
			then "LevantarseAyuda"
			elseif a.id % 2 == 0 then "LevantarseArriba"
			else "LevantarseAbajo"
		stamp(a, action)
		send(a, "Levantarse")
	end)
	Bus.on("CatapultCharge", function(e)
		stamp(e.launcher, "CatapultaCarga")
		send(e.launcher, "CargarCatapulta", e.projectile)
	end)
	Bus.on("CatapultLaunch", function(e)
		stamp(e.launcher, "CatapultaSuelta")
		send(e.launcher, "Lanzar", e.projectile)
	end)
	Bus.on("Landed", function(e)
		local a = e.actor
		stamp(a, if e.hard then "AterrizajeDuro" else "AterrizajeSuave")
		send(a, FeedbackRules.eventFor("Landed", { hard = e.hard }))
	end)
	Bus.on("Foul", function(e)
		if e.actor then
			FeedbackRelay.expression(e.actor, "Falta")
			send(e.actor, "Falta")
		end
	end)
end

return FeedbackRelay
