--[[
	Body — cuerpo del Blandito en el servidor (DOC 02 §2.1, §2.6, §2.7).

	· Estados: Erguido, Corriendo, Tambaleo, Agarrado, Aire, Caído, Levantándose (diagrama §2.1).
	· Inercia: un giro de más de 120° a toda velocidad provoca tambaleo.
	· Levantarse: con un botón o solo a los 1,2 s; si ayuda un compañero, 0,4 s.
	· Resistencia: regula el sprint, el placaje y la sujeción de rivales (costura del brazalete).
	· Impactos: umbral de tambaleo 18 y de caída 30 (velocidad relativa de cierre).
	· Ragdoll ligero: 6 BallSocketConstraint por Blandito caído (presupuesto < 40, DOC 06 §6.4).
	· Validación antitrampas del movimiento cuando el cliente simula su locomoción (opción Hybrid).
]]

local Workspace = game:GetService("Workspace")

local Body = {}

local ctx, Config, BodyStates, Geometry, HandMatrix
local rayParams: RaycastParams
local corrections = 0

function Body.init(c)
	ctx = c
	Config = c.Config
	BodyStates = require(c.Shared.Logic.BodyStates)
	Geometry = require(c.Shared.Util.Geometry)
	HandMatrix = require(c.Shared.Logic.HandMatrix)
	rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true
end

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
local function now(): number
	return os.clock()
end

function Body.setGroup(actor, group: string)
	for _, p in actor.parts do
		p.CollisionGroup = group
	end
end

function Body.groundHit(actor): RaycastResult?
	local excl = { actor.model }
	local match = actor.match
	if match and match.ball and match.ball.holder == actor then
		table.insert(excl, match.ball.part)
	end
	rayParams.FilterDescendantsInstances = excl
	local root = actor.root
	local len = ctx.BlanditoRig.HipHeight + root.Size.Y / 2 + 0.9
	return Workspace:Raycast(root.Position, Vector3.new(0, -len, 0), rayParams)
end

function Body.rivalHandsOn(actor): number
	local n = 0
	for _, hand in actor.heldBy do
		if ctx.Actors.rivals(hand.owner, actor) then
			n += 1
		end
	end
	return n
end

function Body.teammateHelping(actor): boolean
	for _, hand in actor.heldBy do
		if ctx.Actors.teammates(hand.owner, actor) then
			return true
		end
	end
	return false
end

-- Multiplicador de estabilidad (centro de cadena, muralla, tortuga, anclado).
function Body.stability(actor): number
	local k = 1
	if actor.wall then
		k *= Config.Wall.ThresholdMult
	end
	if actor.chain and actor.chain.role == "centro" then
		k *= Config.Chain.CenterStability
	end
	if actor.tortuga then
		k *= 1.5
	end
	local effect = HandMatrix.effect(ctx.Grab.comboOf(actor))
	if effect.anchored then
		k *= 4
	end
	return k
end

---------------------------------------------------------------------------
-- Estados
---------------------------------------------------------------------------
function Body.setState(actor, newState: string): boolean
	local old = actor.state
	if old == newState then
		return true
	end
	if not BodyStates.canTransition(old, newState) then
		return false
	end
	actor.state = newState
	actor.stateSince = now()
	ctx.Actors.setAttr(actor, "BodyState", newState)
	if newState == "Tambaleo" then
		ctx.Ownership.claimFor(actor, "stumble", Config.Body.StumbleDuration + 0.15)
	end
	ctx.Bus.fire("BodyState", { actor = actor, from = old, to = newState })
	return true
end

--[[
	Empuje desde el servidor (ola, cañón, látigo, embestida...). En el suelo, el controlador del
	Humanoid frenaría el impulso en pocos fotogramas; por eso se eleva un poco al Blandito y se
	suspende su intención de movimiento durante el empuje: así el impulso se conserva.
]]
function Body.push(actor, velocity: Vector3, duration: number, minUp: number?)
	local up = minUp or 8
	local v = if velocity.Y < up then Vector3.new(velocity.X, up, velocity.Z) else velocity
	ctx.Ownership.claimFor(actor, "push", duration + 0.25)
	actor.pushUntil = now() + duration
	actor.root.AssemblyLinearVelocity = v
end

function Body.isPushed(actor): boolean
	return (actor.pushUntil or 0) > now()
end

function Body.stumble(actor, reason: string, pushDir: Vector3?, by)
	local st = actor.state
	if st == "Caido" or st == "Levantandose" or st == "Aire" then
		return
	end
	if actor.wall or actor.tortuga then
		return -- inmunes al empujón
	end
	if st == "Tambaleo" then
		actor.stateSince = now() -- se renueva
	elseif not Body.setState(actor, "Tambaleo") then
		return
	end
	if pushDir and pushDir.Magnitude > 0 then
		local v = actor.root.AssemblyLinearVelocity
		Body.push(actor, Vector3.new(v.X, 0, v.Z) * 0.4 + Geometry.flatUnit(pushDir) * 14, 0.3, 6)
	end
	ctx.Bus.fire("Stumble", { actor = actor, reason = reason, by = by })
end

--[[
	Derribo (Caído). opts = { reason, minDown, impulse, keepHug, forceDrop, by, tackleKind }
]]
function Body.knockDown(actor, opts)
	opts = opts or {}
	if actor.removed then
		return
	end
	if actor.state == "Caido" then
		actor.minDown = math.max(actor.minDown or 0, opts.minDown or 0)
		return
	end
	if actor.flight and opts.reason ~= "aterrizaje" then
		-- el proyectil en vuelo no se derriba en el aire (aterrizará)
		return
	end
	ctx.Grab.onFall(actor, opts)
	ctx.Ownership.claim(actor, "ragdoll")
	if not Body.setState(actor, "Caido") then
		ctx.Ownership.release(actor, "ragdoll")
		return
	end
	local hum = actor.humanoid
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end)
	hum.AutoRotate = false
	for _, name in Config.Performance.RagdollJoints do
		local m = actor.motors[name]
		local s = actor.sockets[name]
		if m and s then
			m.Enabled = false
			s.Enabled = true
		end
	end
	for name, p in actor.parts do
		if name ~= "HumanoidRootPart" then
			p.CanCollide = true
		end
	end
	actor.root.CanCollide = false
	if opts.impulse then
		actor.root.AssemblyLinearVelocity += opts.impulse
	end
	local t = now()
	actor.downSince = t
	actor.minDown = opts.minDown or 0
	actor.helpedSince = nil
	actor.getupPressed = nil
	actor.fallenGroup = false
	actor.stats.falls = (actor.stats.falls or 0) + 1
	ctx.Bus.fire("Fall", { actor = actor, reason = opts.reason or "impacto", by = opts.by, tackleKind = opts.tackleKind })
end

local function uprightCFrame(actor): CFrame
	local root = actor.root
	local pos = root.Position
	rayParams.FilterDescendantsInstances = { actor.model }
	local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), rayParams)
	local y = if hit then hit.Position.Y + ctx.BlanditoRig.Parts.HumanoidRootPart.pos.Y else pos.Y + 1
	local look = Geometry.flatUnit(root.CFrame.LookVector)
	if look.Magnitude < 0.5 then
		look = Geometry.flatUnit(root.CFrame.UpVector)
	end
	if look.Magnitude < 0.5 then
		look = Vector3.new(0, 0, -1)
	end
	local p = Vector3.new(pos.X, y, pos.Z)
	return CFrame.lookAt(p, p + look)
end

local function restoreJoints(actor)
	for _, name in Config.Performance.RagdollJoints do
		local m = actor.motors[name]
		local s = actor.sockets[name]
		if m and s then
			s.Enabled = false
			m.Enabled = true
		end
	end
	for name, p in actor.parts do
		if name ~= "HumanoidRootPart" then
			p.CanCollide = (name == "UpperTorso" or name == "LowerTorso" or name == "Head")
		end
	end
	Body.setGroup(actor, "TB_Character")
	actor.fallenGroup = false
end

function Body.getUp(actor, reason: string)
	restoreJoints(actor)
	actor.root.CFrame = uprightCFrame(actor)
	actor.root.AssemblyLinearVelocity = Vector3.zero
	actor.root.AssemblyAngularVelocity = Vector3.zero
	local hum = actor.humanoid
	hum.AutoRotate = true
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
	Body.setState(actor, "Levantandose")
	local downFor = now() - (actor.downSince or now())
	actor.downSince = nil
	ctx.Bus.fire("GetUp", { actor = actor, reason = reason, downFor = downFor })
end

-- Pone al Blandito de pie al instante (teleportes, saques, banquillo).
function Body.forceUpright(actor)
	if actor.state == "Caido" or actor.state == "Levantandose" then
		restoreJoints(actor)
		actor.humanoid.AutoRotate = true
		pcall(function()
			actor.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
		actor.state = "Erguido"
		actor.stateSince = now()
		actor.downSince = nil
		ctx.Actors.setAttr(actor, "BodyState", "Erguido")
		ctx.Ownership.release(actor, "ragdoll")
	elseif actor.state ~= "Erguido" then
		actor.state = "Erguido"
		actor.stateSince = now()
		ctx.Actors.setAttr(actor, "BodyState", "Erguido")
	end
	actor.flight = nil
	actor.humanoid.PlatformStand = false
end

---------------------------------------------------------------------------
-- Entrada
---------------------------------------------------------------------------
function Body.requestJump(actor)
	local t = now()
	if actor.state == "Caido" then
		actor.getupPressed = t
		return
	end
	if ctx.Catapult.projectileCancel(actor) then
		return
	end
	if not BodyStates.canJump(actor.state) or actor.frozen then
		return
	end
	actor.jumpQueued = t
	-- Escalón humano (DOC 04 §4.6): saltar desde encima de un compañero.
	local hit = Body.groundHit(actor)
	local under = hit and ctx.Actors.fromPart(hit.Instance)
	if under and ctx.Actors.teammates(under, actor) then
		Body.push(actor, Vector3.new(actor.vel and actor.vel.X or 0, Config.Body.JumpPower * 1.5, actor.vel and actor.vel.Z or 0), 0.35)
		ctx.Bus.fire("Technique", { actor = actor, technique = "EscalonHumano" })
	end
end

---------------------------------------------------------------------------
-- Paso por actor
---------------------------------------------------------------------------
local function updateKinematics(actor, dt: number)
	local v = actor.root.AssemblyLinearVelocity
	actor.vel = v
	actor.speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local hit = Body.groundHit(actor)
	actor.grounded = hit ~= nil
	actor.groundPart = hit and hit.Instance or nil
	if actor.grounded then
		actor.airTime = 0
	else
		actor.airTime = (actor.airTime or 0) + dt
		actor.minVy = math.min(actor.minVy or 0, v.Y)
	end
end

local function updateSprint(actor, dt: number, t: number)
	local move = actor.intent.move
	local S = Config.Body
	local effect = HandMatrix.effect(ctx.Grab.comboOf(actor))
	local st = actor.state
	if move.Magnitude > 0.5 and (st == "Erguido" or st == "Corriendo") and not actor.frozen then
		local unit = move.Unit
		if actor.sprintDir.Magnitude > 0.5 and Geometry.angleBetween(unit, actor.sprintDir) <= S.SprintKeepAngle then
			actor.momentum += dt
			actor.sprintDir = (actor.sprintDir * 0.85 + unit * 0.15).Unit
		else
			actor.momentum = 0
			actor.sprintDir = unit
		end
	else
		actor.momentum = 0
	end
	local wasSprinting = actor.sprinting
	actor.sprinting = actor.momentum >= S.SprintBuildUp
		and actor.stamina > S.Stamina.MinToSprint
		and effect.sprint
		and not actor.wall
		and (st == "Erguido" or st == "Corriendo")
	if wasSprinting ~= actor.sprinting then
		ctx.Actors.setAttr(actor, "Sprint", actor.sprinting)
	end

	-- Inercia: giro brusco a toda velocidad → tambaleo (DOC 02 §2.1)
	if move.Magnitude > 0.5 and t >= (actor.turnCooldown or 0) then
		local ang = Geometry.flatAngle(actor.vel, move)
		if BodyStates.isSharpTurn(actor.speed, S.SprintSpeed, S.TurnStumbleSpeedFrac, ang, S.TurnStumbleAngle) then
			actor.turnCooldown = t + 1.0
			actor.momentum = 0
			Body.stumble(actor, "giro", actor.vel)
		end
	end
end

local function updateState(actor, dt: number, t: number)
	local st = actor.state
	local B = Config.Body
	if st == "Caido" or st == "Levantandose" then
		actor.stats.timeOnGround = (actor.stats.timeOnGround or 0) + dt
	end
	if st == "Tambaleo" then
		if t - actor.stateSince >= B.StumbleDuration then
			Body.setState(actor, if Body.rivalHandsOn(actor) > 0 then "Agarrado" else "Erguido")
		end
	elseif st == "Caido" then
		local downFor = t - (actor.downSince or t)
		if downFor >= B.FallenLoseBallCollision and not actor.fallenGroup then
			-- DOC 04 §4.3: el caído pierde colisión con el balón tras 1 s
			actor.fallenGroup = true
			Body.setGroup(actor, "TB_Fallen")
		end
		if Body.teammateHelping(actor) then
			actor.helpedSince = actor.helpedSince or t
		else
			actor.helpedSince = nil
		end
		if actor.lockedDown then
			return
		end
		local pressed = actor.getupPressed ~= nil and actor.getupPressed >= (actor.downSince or 0)
		local helpedFor = if actor.helpedSince then t - actor.helpedSince else nil
		local ready, why = BodyStates.getUpReady(downFor, pressed, helpedFor, B, actor.minDown)
		if ready then
			Body.getUp(actor, why :: string)
		end
	elseif st == "Levantandose" then
		if t - actor.stateSince >= B.GetUpAnim then
			Body.setState(actor, "Erguido")
			ctx.Ownership.release(actor, "ragdoll")
		end
	elseif st == "Aire" then
		if actor.flight then
			return -- la catapulta gestiona su aterrizaje
		end
		if actor.grounded then
			local vy = actor.minVy or 0
			actor.minVy = 0
			if vy < -B.HardLandingSpeed then
				Body.knockDown(actor, { reason = "aterrizaje" })
			else
				Body.setState(actor, "Erguido")
			end
		end
	else -- Erguido, Corriendo, Agarrado
		local hanging = HandMatrix.effect(ctx.Grab.comboOf(actor)).hanging
		if not actor.grounded and (actor.airTime or 0) > B.AirMinTime and not hanging then
			actor.minVy = 0
			Body.setState(actor, "Aire")
		elseif Body.rivalHandsOn(actor) > 0 then
			Body.setState(actor, "Agarrado")
		elseif actor.speed > 1.5 and st ~= "Agarrado" then
			Body.setState(actor, "Corriendo")
		else
			Body.setState(actor, "Erguido") -- Agarrado siempre vuelve primero a Erguido
		end
	end
end

local function updateStamina(actor, dt: number, t: number)
	local S = Config.Body.Stamina
	local drain = 0
	if actor.wall then
		drain = S.SprintDrain * Config.Wall.StaminaMultiplier
	else
		if actor.sprinting and actor.speed > 4 then
			drain += S.SprintDrain
		end
		for _, hand in actor.hands do
			if hand.state == "Sujetando" then
				if hand.kind == "Rival" then
					drain += S.HoldDrain * S.RivalHoldMultiplier
				elseif hand.kind == "Estructura" or hand.kind == "Companero" then
					drain += S.HoldDrain
				end
			end
		end
	end
	if drain > 0 then
		actor.stamina -= drain * dt
		actor.lastDrain = t
	elseif t - (actor.lastDrain or 0) >= S.RegenDelay then
		actor.stamina += S.Regen * dt
	end
	actor.stamina = math.clamp(actor.stamina, 0, S.Max)
	local shown = math.floor(actor.stamina + 0.5)
	if shown ~= actor._shownStamina then
		actor._shownStamina = shown
		ctx.Actors.setAttr(actor, "Stamina", shown)
	end
end

function Body.speedFor(actor): number
	local B = Config.Body
	local st = actor.state
	if actor.frozen or actor.catapultRole == "launcher" then
		return 0
	end
	-- Control en el aire en un salto normal (no en vuelo de catapulta ni de látigo).
	local airControl = st == "Aire" and not actor.flight
	if not BodyStates.canMove(st) and not airControl then
		return 0
	end
	local effect = HandMatrix.effect(ctx.Grab.comboOf(actor))
	local base = if actor.sprinting then B.SprintSpeed else B.RunSpeed
	local mult = effect.speed
	if st == "Tambaleo" then
		mult *= 0.45
	elseif st == "Agarrado" then
		mult *= Config.Hands.HeldByRivalSpeedMult
	end
	if actor.wall then
		mult = math.min(mult, Config.Wall.SpeedMult)
	end
	if actor.chain and actor.chain.size >= 2 then
		mult *= Config.Chain.SpeedMult
	end
	if actor.zone == "Gelatina" then
		mult *= Config.Stadiums.Hazards.JellySpeedMult
	end
	return base * mult
end

local function applyMovement(actor, t: number)
	local hum = actor.humanoid
	local speed = Body.speedFor(actor)
	if math.abs(hum.WalkSpeed - speed) > 0.05 then
		hum.WalkSpeed = speed
	end
	local canJump = BodyStates.canJump(actor.state) and not actor.frozen and speed > 0
	local jp = if canJump then Config.Body.JumpPower else 0
	if hum.JumpPower ~= jp then
		hum.JumpPower = jp
	end
	if ctx.Ownership.isServer(actor) and Config.Net.AuthorityOption ~= "SA" then
		local move = actor.intent.move
		if actor.zone == "Hielo" then
			actor.iceDir = (actor.iceDir or Vector3.zero):Lerp(move, Config.Stadiums.Hazards.IceTraction)
			move = actor.iceDir
		end
		if speed <= 0 or Body.isPushed(actor) then
			move = Vector3.zero
		end
		hum:Move(move, false)
		if actor.jumpQueued and t - actor.jumpQueued < 0.25 and canJump and actor.grounded then
			hum.Jump = true
			actor.jumpQueued = nil
		end
	end
end

-- Antitrampas (opción Hybrid): el cliente no puede moverse más rápido de lo legal.
local function validateMovement(actor, t: number)
	if actor.serverOwned then
		actor.lastServerOwnedAt = t
	end
	-- Tras un empuje del servidor (ola, cañón, látigo...) el impulso sigue un momento: no es trampa.
	local recentlyPushed = t - (actor.lastServerOwnedAt or -10) < 1.5
	if actor.isBot or actor.serverOwned or recentlyPushed or actor.state == "Aire" or Config.Net.AuthorityOption ~= "Hybrid" then
		actor.validPos = actor.root.Position
		actor.validAt = t
		return
	end
	local pos = actor.root.Position
	if not actor.validPos then
		actor.validPos, actor.validAt = pos, t
		return
	end
	local elapsed = t - actor.validAt
	if elapsed < 0.5 then
		return
	end
	local d = pos - actor.validPos
	local flatDist = Vector3.new(d.X, 0, d.Z).Magnitude
	local maxLegal = Config.Body.SprintSpeed * Config.Net.SpeedTolerance * elapsed + 2
	if flatDist > maxLegal or d.Y > 40 then
		corrections += 1
		ctx.Ownership.claimFor(actor, "correction", Config.Net.CorrectionCooldown)
		actor.root.CFrame = CFrame.new(actor.validPos) * actor.root.CFrame.Rotation
		actor.root.AssemblyLinearVelocity = Vector3.zero
		ctx.Bus.fire("Correction", { actor = actor, distance = flatDist })
	else
		actor.validPos, actor.validAt = pos, t
	end
end

function Body.takeCorrections(): number
	local n = corrections
	corrections = 0
	return n
end

---------------------------------------------------------------------------
-- Impactos entre Blanditos
---------------------------------------------------------------------------
local function linked(a, b): boolean
	for _, h in a.hands do
		if h.target == b then
			return true
		end
	end
	for _, h in b.hands do
		if h.target == a then
			return true
		end
	end
	return false
end

function Body.applyImpact(actor, speed: number, dir: Vector3, by)
	local B = Config.Body
	local res = BodyStates.classifyImpact(speed, B.StumbleThreshold, B.FallThreshold, Body.stability(actor))
	if res == "fall" then
		Body.knockDown(actor, { reason = "impacto", by = by, impulse = Geometry.flatUnit(dir) * speed * 0.5 + Vector3.new(0, 10, 0) })
	elseif res == "stumble" then
		Body.stumble(actor, "impacto", dir, by)
	end
	return res
end

local function detectImpacts(t: number)
	local B = Config.Body
	local groups = {}
	for _, a in ctx.Actors.all() do
		if not a.removed and a.model.Parent then
			local key = a.match or "lobby"
			groups[key] = groups[key] or {}
			table.insert(groups[key], a)
		end
	end
	for _, group in groups do
		for i = 1, #group do
			local a = group[i]
			for j = i + 1, #group do
				local b = group[j]
				if BodyStates.isDown(a.state) or BodyStates.isDown(b.state) or a.frozen or b.frozen then
					continue
				end
				local d = b.root.Position - a.root.Position
				local flat = Vector3.new(d.X, 0, d.Z)
				local dist = flat.Magnitude
				if dist > 3.4 or dist < 1e-3 or math.abs(d.Y) > 4 then
					continue
				end
				if linked(a, b) then
					continue
				end
				local key = if a.id < b.id then a.id .. ":" .. b.id else b.id .. ":" .. a.id
				if t - (a.lastImpact[key] or -10) < B.ImpactCooldown then
					continue
				end
				local n = flat.Unit
				local va, vb = a.vel or Vector3.zero, b.vel or Vector3.zero
				local closing = (va - vb):Dot(n)
				if closing < B.StumbleThreshold * 0.9 then
					continue
				end
				local factor = if ctx.Actors.teammates(a, b) then 0.6 else 1
				local speed = closing * factor
				local approachA = va:Dot(n)
				local approachB = vb:Dot(-n)
				local victim, aggressor, dir = b, a, n
				if approachB > approachA then
					victim, aggressor, dir = a, b, -n
				end
				a.lastImpact[key] = t
				b.lastImpact[key] = t
				Body.applyImpact(victim, speed, dir, aggressor)
				Body.applyImpact(aggressor, speed * 0.5, -dir, victim)
				ctx.Bus.fire("Impact", { a = aggressor, b = victim, speed = speed })
			end
		end
	end
end

---------------------------------------------------------------------------
-- Bucle
---------------------------------------------------------------------------
function Body.step(dt: number)
	local t = now()
	for _, actor in ctx.Actors.all() do
		if actor.removed or not actor.model.Parent then
			continue
		end
		updateKinematics(actor, dt)
		updateSprint(actor, dt, t)
		updateState(actor, dt, t)
		updateStamina(actor, dt, t)
		applyMovement(actor, t)
		validateMovement(actor, t)
		ctx.Actors.setAttr(actor, "Zone", actor.zone or "")
	end
	detectImpacts(t)
end

return Body
