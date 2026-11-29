--[[
	Throw — la acción «Lanzar» (DOC 05 §5.8; E-07).

	PC: E (mantener para cargar, soltar para lanzar). Móvil: botón Lanzar (mantener, arrastrar ±15°, soltar).
	Mando: X. Según lo que tenga el Blandito en las manos:
	  · dos manos sobre el mismo compañero (catapulta propuesta) → carga y vuelo (DOC 02 §2.13);
	  · el balón (de lado o abrazado) → pase de 12 a 30 studs según una carga de 0,2 a 0,8 s (PH-44);
	  · ancla de una cadena de 3+ → látigo (DOC 02 §2.14).
	El cliente solo envía «pulsado/soltado», la dirección de puntería y la inclinación de la cámara;
	alcance y velocidad los calcula el servidor (QA-32).
]]

local Throw = {}

local ctx

function Throw.init(c)
	ctx = c
end

local function now(): number
	return os.clock()
end

function Throw.input(actor, pressed: boolean, aim: Vector3?, cameraPitch: number?)
	if actor.frozen or actor.removed then
		return
	end
	if pressed then
		if actor.catapultRole == "launcher" then
			ctx.Catapult.startCharge(actor)
			return
		end
		if ctx.Grab.carriedBall(actor) then
			actor.passCharge = { start = now() }
			ctx.Actors.setAttr(actor, "PassCharge", workspace:GetServerTimeNow())
			return
		end
		ctx.Chain.tryWhip(actor)
		return
	end
	-- Soltado
	if actor.catapultRole == "launcher" then
		ctx.Catapult.releaseCharge(actor, aim, cameraPitch)
		return
	end
	local charge = actor.passCharge
	actor.passCharge = nil
	ctx.Actors.setAttr(actor, "PassCharge", 0)
	if not charge then
		return
	end
	local ball = ctx.Grab.carriedBall(actor)
	if not ball then
		return
	end
	local range = ctx.Ball.passRange(now() - charge.start)
	-- Las manos que sujetaban el balón quedan libres.
	for _, hand in actor.hands do
		if hand.state == "Sujetando" and hand.kind == "Balon" then
			ctx.Grab.clearHand(hand)
			hand.cooldownUntil = now() + ctx.Config.Hands.RegrabCooldown
		end
	end
	ctx.Ball.pass(ball, actor, range, aim or actor.root.CFrame.LookVector)
	ctx.Bus.fire("Release", { actor = actor, kind = "Balon", target = ball, thrown = true })
end

return Throw
