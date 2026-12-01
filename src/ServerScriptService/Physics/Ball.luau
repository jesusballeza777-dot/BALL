--[[
	Ball — balón gigante (DOC 02 §2.5, DOC 06 §6.3 contrato Ball).

	· Esfera de 2,4 m (≈1,3 × la altura de un Blandito). Baja densidad y mucho amortiguamiento.
	· Masa Blandito : balón = 1 : 0,6. Restitución 0,35 (≤ 0,5). Sin efecto Magnus.
	· Agarre: con una mano se lleva de lado (−10 %); con dos se abraza (−20 %, sin sprint).
	· Si queda encajado más de 3 s, bote neutral.
	· El gol (cruce del plano, todo el balón) lo comprueba el servidor en MatchService.
	El balón libre es SIEMPRE propiedad del servidor.
]]

local Workspace = game:GetService("Workspace")

local Ball = {}

local ctx, Config, Geometry
local ArcadeRules -- [U-16]
local rayParams: RaycastParams
local density = 0.03

local SIDE_OFFSET: CFrame
local HUG_OFFSET: CFrame

function Ball.init(c)
	ctx = c
	Config = c.Config
	Geometry = require(c.Shared.Util.Geometry)
	ArcadeRules = require(c.Shared.Logic.ArcadeRules)
	rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	-- Densidad derivada de la proporción de masas (DOC 02 §2.7).
	local blanditoVolume = 0
	for _, def in c.BlanditoRig.Parts do
		if def.ball then
			local r = math.min(def.size.X, def.size.Y, def.size.Z) / 2
			blanditoVolume += 4 / 3 * math.pi * r ^ 3
		else
			blanditoVolume += def.size.X * def.size.Y * def.size.Z
		end
	end
	local blanditoMass = blanditoVolume * 0.7
	local r = Config.Ball.Diameter / 2
	local ballVolume = 4 / 3 * math.pi * r ^ 3
	density = math.max(0.01, blanditoMass * Config.Ball.MassRatio / ballVolume)

	local rootY = c.BlanditoRig.Parts.HumanoidRootPart.pos.Y
	local carryY = (r + 0.35) - rootY
	SIDE_OFFSET = CFrame.new(1.15 + r, carryY, -0.6)
	HUG_OFFSET = CFrame.new(0, carryY, -(0.8 + r))
end

-- opts (opcional) = { diameter, name, color } — p. ej. el cojín del tutorial.
function Ball.new(match, parent: Instance, worldPos: Vector3, opts: any?)
	local o = opts or {}
	local diameter = o.diameter or Config.Ball.Diameter
	local r = diameter / 2
	local part = Instance.new("Part")
	part.Name = o.name or "Balon"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * diameter
	part.Color = o.color or Color3.fromRGB(250, 248, 240)
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CustomPhysicalProperties =
		PhysicalProperties.new(density, Config.Ball.Friction, Config.Ball.Restitution, 1, 100)
	part.CollisionGroup = "TB_Ball"
	part.CFrame = CFrame.new(worldPos)
	part:SetAttribute("TB_Ball", true)
	part:SetAttribute("Kind", o.name or "Balon")
	game:GetService("CollectionService"):AddTag(part, "TB_BallClient")
	part:SetAttribute("Holder", 0)
	part:SetAttribute("Mode", "")
	part.Parent = parent
	ctx.Ownership.serverOwnPart(part)

	local ball = {
		match = match,
		part = part,
		radius = r,
		holder = nil,
		sides = {},
		mode = "",
		weld = nil,
		lastTouch = nil,
		lastTouchAt = 0,
		thrownBy = nil,
		thrownAt = 0,
		stuckSince = nil,
		dead = false,
		impactCooldown = {},
	}
	return ball
end

function Ball.destroy(ball)
	if ball.weld then
		ball.weld:Destroy()
	end
	ball.part:Destroy()
end

local function setAttrs(ball)
	local holder = ball.holder
	ball.part:SetAttribute("Holder", if holder then holder.id else 0)
	ball.part:SetAttribute("Mode", ball.mode)
	if holder then
		ctx.Actors.setAttr(holder, "Carry", if ball.mode == "hug" then "Both" elseif ball.sides.L then "L" else "R")
	end
end

--[[
	Une el balón a una mano del actor. Devuelve true si lo consiguió.
	Una mano → de lado; dos manos → abrazo.
]]
function Ball.attach(ball, actor, side: string): boolean
	if ball.dead then
		return false
	end
	if ball.holder and ball.holder ~= actor then
		return false
	end
	local part = ball.part
	ball.holder = actor
	ball.sides[side] = true
	local hug = ball.sides.L and ball.sides.R
	ball.mode = if hug then "hug" else "side"
	local offset
	if hug then
		offset = HUG_OFFSET
	else
		local sign = if ball.sides.R then 1 else -1
		offset = CFrame.new(SIDE_OFFSET.X * sign, SIDE_OFFSET.Y, SIDE_OFFSET.Z)
	end
	part.Anchored = false
	part.Massless = true
	part.CollisionGroup = "TB_BallHeld"
	if not ball.weld then
		local w = Instance.new("Weld")
		w.Name = "CarryWeld"
		w.Part0 = actor.root
		w.Part1 = part
		w.C0 = offset
		w.Parent = part
		ball.weld = w
	else
		ball.weld.C0 = offset
	end
	ball.lastTouch = actor
	ball.lastTouchAt = os.clock()
	ball.lastTouchPos = actor.root.Position
	if actor.flight and not actor.flight.landedAt then
		actor.flight.touchedBall = true -- atrapa el balón en vuelo: nivel «con balón» y Trapogol posible
	end
	ball.stuckSince = nil
	setAttrs(ball)
	ctx.Bus.fire("BallHeld", { ball = ball, actor = actor, mode = ball.mode })
	return true
end

-- Suelta una mano; si no quedan manos, el balón queda libre.
function Ball.releaseSide(ball, side: string, velocity: Vector3?)
	if not ball.holder then
		return
	end
	ball.sides[side] = nil
	if next(ball.sides) == nil then
		Ball.detach(ball, velocity)
	else
		-- vuelve a llevarse de lado con la mano restante
		local holder = ball.holder
		local remaining = if ball.sides.L then "L" else "R"
		ball.sides = {}
		Ball.attach(ball, holder, remaining)
	end
end

function Ball.detach(ball, velocity: Vector3?)
	local holder = ball.holder
	local part = ball.part
	if ball.weld then
		ball.weld:Destroy()
		ball.weld = nil
	end
	part.Massless = false
	part.CollisionGroup = "TB_Ball"
	local inherit = if holder then holder.root.AssemblyLinearVelocity else Vector3.zero
	ball.holder = nil
	ball.sides = {}
	ball.mode = ""
	if holder then
		ctx.Actors.setAttr(holder, "Carry", "")
		-- Liberar cualquier mano del portador que siguiera marcada sobre el balón.
		for _, hand in holder.hands do
			if hand.kind == "Balon" then
				ctx.Grab.clearHand(hand)
			end
		end
	end
	ctx.Ownership.serverOwnPart(part)
	part.AssemblyLinearVelocity = velocity or inherit
	setAttrs(ball)
	ctx.Bus.fire("BallFree", { ball = ball, from = holder })
end

--[[
	Pase (PH-44, E-07): «Lanzar» mantenido de 0,2 a 0,8 s fija el alcance entre 12 y 30 studs. El servidor
	calcula la velocidad a partir de la gravedad configurada (el cliente solo manda la dirección y la carga).
]]
function Ball.passRange(charge: number): number
	local H = Config.Hands
	local f = math.clamp((charge - H.PassChargeMin) / (H.PassChargeMax - H.PassChargeMin), 0, 1)
	return H.PassRangeMin + (H.PassRangeMax - H.PassRangeMin) * f
end

function Ball.pass(ball, actor, range: number, dir: Vector3)
	local flat = Geometry.flatUnit(dir)
	if flat.Magnitude < 0.5 then
		flat = Geometry.flatUnit(actor.root.CFrame.LookVector)
	end
	local theta = math.rad(Config.Hands.PassAngleDeg)
	local g = Config.Physics.Gravity
	local speed = math.min(math.sqrt(range * g / math.sin(2 * theta)), Config.Ball.MaxSpeed)
	local v = flat * (speed * math.cos(theta)) + Vector3.new(0, speed * math.sin(theta), 0)
	local twoHands = ball.mode == "hug"
	-- Separar del cuerpo para no chocar con el lanzador.
	Ball.detach(ball, v)
	ball.part.CFrame =
		CFrame.new(actor.root.Position + flat * (ball.radius + 1.6) + Vector3.new(0, ball.radius * 0.5, 0))
	ball.thrownBy = actor
	ball.thrownAt = os.clock()
	ball.lastTouch = actor
	ball.lastTouchAt = ball.thrownAt
	ctx.Bus.fire("Throw", { ball = ball, actor = actor, twoHands = twoHands, range = range })
end

-- Compatibilidad: lanzar sin carga = pase corto.
function Ball.throw(ball, actor, dir: Vector3, _twoHands: boolean?)
	Ball.pass(ball, actor, Config.Hands.PassRangeMin, dir)
end

function Ball.place(ball, worldPos: Vector3)
	if ball.holder then
		Ball.detach(ball, Vector3.zero)
	end
	ball.part.Anchored = false
	ball.part.CFrame = CFrame.new(worldPos)
	ball.part.AssemblyLinearVelocity = Vector3.zero
	ball.part.AssemblyAngularVelocity = Vector3.zero
	ball.stuckSince = nil
	ball.thrownBy = nil
	ctx.Ownership.serverOwnPart(ball.part)
end

-- Bote neutral (DOC 04 regla 6): el balón cae desde 10 studs y nadie puede tocarlo antes de que toque el suelo.
function Ball.neutralDrop(ball, worldFloorPos: Vector3)
	Ball.place(ball, worldFloorPos + Vector3.new(0, Config.Ball.NeutralDropHeight, 0))
	ball.lastTouch = nil
	ball.neutralUntilGround = true
	ctx.Bus.fire("NeutralDrop", { ball = ball })
end

-- ¿Se puede tocar ya? (bote neutral: no hasta tocar el suelo)
function Ball.touchable(ball): boolean
	return not ball.neutralUntilGround
end

function Ball.setDead(ball, dead: boolean)
	ball.dead = dead
	if dead and ball.holder then
		Ball.detach(ball, Vector3.zero)
	end
	ball.part.Anchored = dead
end

local function onFieldFloor(ball): boolean
	rayParams.FilterDescendantsInstances = { ball.part }
	local hit = Workspace:Raycast(ball.part.Position, Vector3.new(0, -(ball.radius + 1.2), 0), rayParams)
	if not hit then
		return false
	end
	return hit.Instance:GetAttribute("TB_Floor") == true
end

function Ball.step(ball, dt: number)
	local part = ball.part
	if ball.dead or ball.holder or part.Anchored then
		ball.stuckSince = nil
		return
	end
	local B = Config.Ball
	local t = os.clock()

	-- Amortiguamiento y sin efecto Magnus (el giro se limita y no curva la trayectoria).
	local v = part.AssemblyLinearVelocity
	local k = math.exp(-B.LinearDamping * dt)
	v = Vector3.new(v.X * k, v.Y, v.Z * k)
	if v.Magnitude > B.MaxSpeed then
		v = v.Unit * B.MaxSpeed
	end
	part.AssemblyLinearVelocity = v
	local w = part.AssemblyAngularVelocity * math.exp(-B.AngularDamping * dt)
	if w.Magnitude > B.MaxSpin then
		w = w.Unit * B.MaxSpin
	end
	part.AssemblyAngularVelocity = w

	if ball.neutralUntilGround and onFieldFloor(ball) then
		ball.neutralUntilGround = nil
	end

	-- [U-16] Techo de goma: al tocarlo, el balón rebota, frena y, cerca de una portería, vuelve al campo. Hasta que
	-- toque el suelo o a un jugador no puede ser gol (Match:checkGoal mira `upperTouch`).
	local match0 = ball.match
	if match0 then
		local lp = match0:localPos(part.Position)
		local F = Config.Field
		if lp.Y + ball.radius >= F.CeilingHeight - 0.4 and v.Y > 0 and not ball.ceilingHit then
			ball.ceilingHit = true
			ball.upperTouch = true
			local vx, vy, vz = ArcadeRules.ceilingBounce(lp.X, v.X, v.Y, v.Z, F.Length / 2, Config)
			v = Vector3.new(vx, vy, vz)
			part.AssemblyLinearVelocity = v
		elseif lp.Y + ball.radius < F.CeilingHeight - 3 then
			ball.ceilingHit = nil
		end
		-- La banda sobre el larguero rebota sola (pieza elástica); se marca para la regla del gol.
		if math.abs(lp.X) > F.Length / 2 - ball.radius - 1.5 and lp.Y - ball.radius > F.GoalHeight then
			ball.upperTouch = true
		end
		if ball.upperTouch and onFieldFloor(ball) then
			ball.upperTouch = nil
		end
	end

	-- Encajado más de 3 s → bote neutral.
	if v.Magnitude < B.StuckSpeed and not onFieldFloor(ball) then
		ball.stuckSince = ball.stuckSince or t
		if t - ball.stuckSince > B.StuckTime then
			ctx.Bus.fire("BallStuck", { ball = ball })
			ball.stuckSince = nil
		end
	else
		ball.stuckSince = nil
	end

	-- Contactos con Blanditos: último toque e impactos del balón lanzado.
	local match = ball.match
	if not match then
		return
	end
	for _, actor in ctx.Actors.inMatch(match) do
		local d = actor.root.Position - part.Position
		if d.Magnitude <= ball.radius + 2.2 then
			local rel = (v - (actor.vel or Vector3.zero)):Dot(d.Unit)
			if rel > 2 then
				ball.upperTouch = nil -- [U-16] un toque de jugador vuelve a permitir el gol
				ball.lastTouch = actor
				ball.lastTouchAt = t
				ball.lastTouchPos = actor.root.Position
				if actor.flight and not actor.flight.landedAt then
					actor.flight.touchedBall = true -- el proyectil toca el balón en vuelo (regla 7.3)
				end
			end
			local thrower = ball.thrownBy
			local catching = actor.hands.L.state == "Buscando" or actor.hands.R.state == "Buscando"
			if thrower and ctx.Actors.rivals(thrower, actor) and not catching and t - ball.thrownAt < 2.5 then
				local impact = rel * Config.Body.BallImpactFactor
				if impact >= Config.Body.StumbleThreshold and t - (ball.impactCooldown[actor] or 0) > 0.6 then
					ball.impactCooldown[actor] = t
					ctx.Body.applyImpact(actor, impact, d, thrower)
				end
			end
		end
	end
end

return Ball
