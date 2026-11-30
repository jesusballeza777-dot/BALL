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
local recvAt = {} -- [U-07] actor → cuándo recibió un pase de un compañero (tiro de primera)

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
	local held = now() - t0
	-- [U-07] El portero en su zona despeja: un toque = automático (pase largo o patadón); mantener = hacia donde mira.
	if Abilities.inClearZone(actor) then
		Abilities.clear(actor, held, if held < 0.25 then nil else dir)
		return
	end
	local airborne = actor.humanoid ~= nil and actor.humanoid.FloorMaterial == Enum.Material.Air
	local firstTime = recvAt[actor] ~= nil and now() - recvAt[actor] <= Config.Arcade.ShotStyle.firstTimeWindow
	recvAt[actor] = nil
	local s = AR.styleShot(
		held,
		actor.position,
		Abilities.active(actor, "Supertiro"),
		{ firstTime = firstTime, airborne = airborne },
		Config
	)
	local flat = if dir and dir.Magnitude > 0.1
		then Geometry.flatUnit(dir)
		else Geometry.flatUnit(actor.root.CFrame.LookVector)
	if s.errorDeg > 0 then -- sobrecarga: el tiro se desvía
		flat = CFrame.Angles(0, math.rad(s.errorDeg) * (if math.random() < 0.5 then -1 else 1), 0)
			:VectorToWorldSpace(flat)
	end
	Abilities.kick(actor, ball, flat, s.speed, s.pitch)
	ctx.Bus.fire(
		"Throw",
		{ ball = ball, actor = actor, twoHands = false, range = s.speed, shot = true, quality = s.quality }
	)
end

-- Suelta el balón con dirección plana, velocidad y ángulo (tiros y despejes).
function Abilities.kick(actor, ball, flat: Vector3, speed: number, pitchDeg: number)
	local th = math.rad(pitchDeg)
	local v = flat * (speed * math.cos(th)) + Vector3.new(0, speed * math.sin(th), 0)
	ctx.Ball.detach(ball, v)
	ball.part.CFrame =
		CFrame.new(actor.root.Position + flat * (ball.radius + 1.6) + Vector3.new(0, ball.radius * 0.5, 0))
	ball.thrownBy = actor
	ball.thrownAt = now()
	ball.lastTouch = actor
	ball.lastTouchAt = ball.thrownAt
end

-- [U-07] Zona de despeje del portero: cerca de su propia línea de gol.
function Abilities.inClearZone(actor): boolean
	if actor.position ~= "Ancla" or not actor.root then
		return false
	end
	local goalX = (actor.side or Config.Teams[actor.team].side) * Config.Field.Length / 2
	return math.abs(actor.root.Position.X - goalX) <= Config.Arcade.Clearance.zoneDepth
end

-- [U-07] Despeje: pase largo al compañero libre más adelantado o patadón hacia la banda con menos rivales.
function Abilities.clear(actor, held: number, dir: Vector3?)
	local m = actor.match
	local ball = m and m.ball
	if not ball or ball.holder ~= actor then
		return
	end
	local Cl = Config.Arcade.Clearance
	local side = actor.side or Config.Teams[actor.team].side
	local flat, f
	if dir and dir.Magnitude > 0.1 then
		flat = Geometry.flatUnit(dir)
		f = math.clamp(held / Config.Arcade.Shot.chargeTime, 0, 1)
	else
		local mates, rivals = {}, {}
		for _, o in ctx.Actors.inMatch(m) do
			if o ~= actor and o.state ~= "Expulsado" and o.root then
				local e = { id = o.id, x = o.root.Position.X, z = o.root.Position.Z }
				table.insert(if ctx.Actors.teammates(o, actor) then mates else rivals, e)
			end
		end
		local p = actor.root.Position
		local c = AR.clearance({ x = p.X, z = p.Z, side = side }, mates, rivals, Config.Field.Width / 2, Config)
		if c.kind == "pase" then
			Abilities.passTo(actor, c.id)
			ctx.Bus.fire("Clearance", { actor = actor, kind = "pase" })
			return
		end
		flat = Geometry.flatUnit(Vector3.new(c.x - p.X, 0, c.z - p.Z))
		f = 0.6 + math.random() * 0.4
	end
	if flat.X * -side < 0.2 then -- nunca hacia su propia portería
		flat = Geometry.flatUnit(Vector3.new(-side * 0.6, 0, if flat.Z ~= 0 then flat.Z else 0.5))
	end
	Abilities.kick(
		actor,
		ball,
		flat,
		Cl.speedMin + (Cl.speedMax - Cl.speedMin) * f,
		Cl.pitchMinDeg + (Cl.pitchMaxDeg - Cl.pitchMinDeg) * f
	)
	ctx.Bus.fire("Clearance", { actor = actor, kind = "despeje" })
end

-- Pase directo al compañero mejor colocado.
function Abilities.passTo(actor, targetId: number?)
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
	if targetId and byId[targetId] then
		id = targetId
	end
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
	-- [U-07] Quien recibe un pase de un compañero puede tirar «de primera».
	c.Bus.on("Grab", function(e)
		local m = e.actor and e.actor.match
		local ball = m and m.ball
		if
			e.kind == "Balon"
			and ball
			and ball.thrownBy
			and ball.thrownBy ~= e.actor
			and c.Actors.teammates(ball.thrownBy, e.actor)
		then
			recvAt[e.actor] = now()
		end
	end)
end

return Abilities
