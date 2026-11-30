--[[
	Abilities — modo arcade [U-06]: habilidades de posición, tiro cargado y pase directo en el servidor.

	El cliente solo pide (acciones `ability`, `shoot` y `passTo` del remoto Action); el servidor decide con
	Logic/ArcadeRules y sus propias posiciones:
	  · Gigante (Portero): 3 s con el doble de tamaño visible (atributo `Giant`) y alcance de agarre doble; 15 s.
	  · Placaje de área (Defensor): derriba a los rivales en 9 studs (los protegidos, no).
	  · Imparable (Tanque): 4 s sin poder ser placado; arrolla a quien choca.
	  · Supersalto (Muelle) · Imán (Organizador) · Turbo (Corredor) · Supertiro (Delantero).
	Tiro: el servidor mide cuánto se mantuvo el botón (no se fía del cliente) y lanza con ArcadeRules.shot.
	Pendiente de Studio (docs/DOC11_PENDIENTES.md): escalar la malla del portero gigante y afinar fuerzas.
]]

local Workspace = game:GetService("Workspace")

local Abilities = {}

local ctx, Config, AR, Geometry
local states = {} -- actor → AbilityState
local shotStart = {} -- actor → os.clock() al pulsar «Disparar»

local function now(): number
	return os.clock()
end

local function stateOf(actor)
	local s = states[actor]
	if not s then
		s = AR.newAbility()
		states[actor] = s
	end
	return s
end

function Abilities.active(actor, ability: string): boolean
	local s = states[actor]
	return s ~= nil and AR.abilityOf(actor.position or "", Config) == ability and AR.active(s, now())
end

-- Multiplicador de velocidad (Turbo) que usa Body al mover.
function Abilities.speedMult(actor): number
	if Abilities.active(actor, "Turbo") then
		return Config.Arcade.Abilities.Turbo.speedMult
	end
	return 1
end

-- ¿Inmune a placajes? (Imparable)
function Abilities.unstoppable(actor): boolean
	return Abilities.active(actor, "Imparable")
end

function Abilities.use(actor)
	if not actor or actor.removed or actor.frozen then
		return
	end
	local ability = AR.abilityOf(actor.position or "", Config)
	if not ability then
		return
	end
	local s = stateOf(actor)
	if not AR.use(s, ability, now(), Config) then
		return
	end
	local A = Config.Arcade.Abilities[ability]
	ctx.Actors.setAttr(actor, "Ability", ability)
	ctx.Actors.setAttr(actor, "AbilityAt", Workspace:GetServerTimeNow())
	ctx.Actors.setAttr(actor, "AbilityReadyAt", Workspace:GetServerTimeNow() + A.cooldown)
	if ability == "Gigante" then
		ctx.Actors.setAttr(actor, "Giant", true)
		task.delay(A.duration, function()
			if not actor.removed then
				ctx.Actors.setAttr(actor, "Giant", false)
			end
		end)
	elseif ability == "PlacajeArea" then
		for _, o in ctx.Actors.all() do
			if o.match == actor.match and ctx.Actors.rivals(o, actor) and not o.removed then
				local d = o.root.Position - actor.root.Position
				if Vector3.new(d.X, 0, d.Z).Magnitude <= A.radius and now() >= (o.protectedUntil or 0) then
					ctx.Body.knockDown(o, {
						reason = "placaje_area",
						by = actor,
						impulse = Geometry.flatUnit(d) * A.knock + Vector3.new(0, 10, 0),
					})
				end
			end
		end
	elseif ability == "Supersalto" then
		local v = actor.root.AssemblyLinearVelocity
		actor.root.AssemblyLinearVelocity = Vector3.new(v.X, Config.Body.JumpPower * A.jumpMult, v.Z)
	elseif ability == "Iman" then
		local m = actor.match
		local ball = m and m.ball
		if ball and not ball.holder then
			local d = actor.root.Position - ball.part.Position
			if d.Magnitude <= A.radius then
				ball.part.AssemblyLinearVelocity = d.Unit * A.pull + Vector3.new(0, 6, 0)
			end
		end
	end
	ctx.Bus.fire("Ability", { actor = actor, ability = ability })
end

-- Tiro cargado: pulsar empieza a medir; soltar dispara hacia `dir` con la fuerza y el ángulo de la carga.
function Abilities.shoot(actor, down: boolean, dir: Vector3?)
	if down then
		shotStart[actor] = now()
		return
	end
	local t0 = shotStart[actor]
	shotStart[actor] = nil
	local m = actor.match
	local ball = m and m.ball
	if not t0 or not ball or ball.holder ~= actor then
		return
	end
	local _, speed, pitch = AR.shot(now() - t0, actor.position, Abilities.active(actor, "Supertiro"), Config)
	local flat = if dir and dir.Magnitude > 0.1
		then Geometry.flatUnit(dir)
		else Geometry.flatUnit(actor.root.CFrame.LookVector)
	local th = math.rad(pitch)
	local v = flat * (speed * math.cos(th)) + Vector3.new(0, speed * math.sin(th), 0)
	ctx.Ball.detach(ball, v)
	ball.part.CFrame =
		CFrame.new(actor.root.Position + flat * (ball.radius + 1.6) + Vector3.new(0, ball.radius * 0.5, 0))
	ball.thrownBy = actor
	ball.thrownAt = now()
	ball.lastTouch = actor
	ball.lastTouchAt = ball.thrownAt
	ctx.Bus.fire("Throw", { ball = ball, actor = actor, twoHands = false, range = speed, shot = true })
end

-- Pase directo al compañero mejor colocado.
function Abilities.passTo(actor)
	local m = actor.match
	local ball = m and m.ball
	if not ball or ball.holder ~= actor then
		return
	end
	local mates, byId = {}, {}
	for _, o in ctx.Actors.inMatch(m) do
		if o ~= actor and ctx.Actors.teammates(o, actor) and o.state ~= "Expulsado" then
			table.insert(mates, { id = o.id, x = o.root.Position.X, z = o.root.Position.Z })
			byId[o.id] = o
		end
	end
	local look = Geometry.flatUnit(actor.root.CFrame.LookVector)
	local id = AR.passTarget(
		{ x = actor.root.Position.X, z = actor.root.Position.Z },
		{ x = look.X, z = look.Z },
		mates,
		Config
	)
	local q = id and byId[id]
	if not q then
		return
	end
	local lead = q.root.AssemblyLinearVelocity * Config.Arcade.Pass.lead
	local to = q.root.Position + Vector3.new(lead.X, 0, lead.Z) - actor.root.Position
	local range =
		math.clamp(Vector3.new(to.X, 0, to.Z).Magnitude, Config.Hands.PassRangeMin * 0.6, Config.Arcade.Pass.maxRange)
	ctx.Ball.pass(ball, actor, range, to)
end

function Abilities.init(c)
	ctx = c
	Config = c.Config
	AR = require(c.Shared.Logic.ArcadeRules)
	Geometry = require(c.Shared.Util.Geometry)
end

return Abilities
