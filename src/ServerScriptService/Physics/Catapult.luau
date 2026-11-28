--[[
	Catapult — catapulta (DOC 02 §2.4; DOC 04 §4.1–§4.3; DOC 10 US-03).

	Propuesta → (proyectil suelta ≤ 0,3 s) Cancelada
	          → Carga → (placaje al lanzador) Interrumpida
	                  → (soltar) Vuelo
	· El lanzador sujeta al proyectil con las dos manos; carga de 0,4 a 1,2 s con el arco visible.
	· El proyectil puede llevar el balón. El Muelle carga un 20 % más rápido.
	· Niveles: básica → con balón → con rebote en colchoneta → triple.
	· US-03: "Catapulto a un compañero — cancelable en ≤ 0,3 s; interrumpible".
]]

local Workspace = game:GetService("Workspace")

local Catapult = {}

local ctx, Config, CatapultLogic, Geometry, BodyStates
local sessions: { [any]: any } = {} -- [lanzador] = sesión
local flights: { [any]: any } = {} -- [proyectil] = vuelo

function Catapult.init(c)
	ctx = c
	Config = c.Config
	CatapultLogic = require(c.Shared.Logic.CatapultLogic)
	Geometry = require(c.Shared.Util.Geometry)
	BodyStates = require(c.Shared.Logic.BodyStates)
end

local function now()
	return os.clock()
end

function Catapult.canPropose(launcher, projectile): boolean
	return not BodyStates.isDown(projectile.state)
		and projectile.state ~= "Aire"
		and launcher.state ~= "Aire"
		and launcher.catapultRole == nil
		and projectile.catapultRole == nil
		and ctx.Grab.carriedBall(launcher) == nil
		and not launcher.frozen
		and not projectile.frozen
		and projectile.flight == nil
end

local function sessionOf(actor)
	if actor.catapultRole == "launcher" then
		return sessions[actor]
	elseif actor.catapultRole == "projectile" then
		for _, s in sessions do
			if s.projectile == actor then
				return s
			end
		end
	end
	return nil
end

function Catapult.propose(launcher, projectile)
	local t = now()
	local s = {
		launcher = launcher,
		projectile = projectile,
		start = t,
		rate = CatapultLogic.chargeRate(launcher.position, Config),
	}
	for _, hand in launcher.hands do
		if hand.target == projectile and hand.constraint then
			hand.constraint.Enabled = false
		end
	end
	local align = Instance.new("AlignPosition")
	align.Name = "CatapultLift"
	align.Attachment0 = projectile.attach.RootAtt
	align.Attachment1 = launcher.attach.LiftAtt
	align.MaxForce = 2e5
	align.Responsiveness = 45
	align.Parent = projectile.root
	local orient = Instance.new("AlignOrientation")
	orient.Name = "CatapultOrient"
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.Attachment0 = projectile.attach.RootAtt
	orient.CFrame = launcher.root.CFrame.Rotation
	orient.MaxTorque = 2e5
	orient.Responsiveness = 30
	orient.Parent = projectile.root
	s.align, s.orient = align, orient

	projectile.humanoid.PlatformStand = true
	ctx.Ownership.claim(launcher, "catapult")
	ctx.Ownership.claim(projectile, "catapult")
	launcher.catapultRole = "launcher"
	projectile.catapultRole = "projectile"
	sessions[launcher] = s

	launcher.model:SetAttribute("CatapultStart", Workspace:GetServerTimeNow())
	launcher.model:SetAttribute("CatapultRate", s.rate)
	launcher.model:SetAttribute("CatapultPhase", "Propuesta")
	projectile.model:SetAttribute("CatapultPhase", "Proyectil")
	ctx.Bus.fire("CatapultPropose", { launcher = launcher, projectile = projectile })
end

local function endSession(s, reason: string)
	local L, P = s.launcher, s.projectile
	if sessions[L] ~= s then
		return
	end
	sessions[L] = nil
	if s.align then
		s.align:Destroy()
	end
	if s.orient then
		s.orient:Destroy()
	end
	if not P.flight then
		P.humanoid.PlatformStand = false
	end
	L.catapultRole = nil
	P.catapultRole = nil
	L.model:SetAttribute("CatapultStart", nil)
	L.model:SetAttribute("CatapultRate", nil)
	L.model:SetAttribute("CatapultPhase", nil)
	P.model:SetAttribute("CatapultPhase", nil)
	ctx.Ownership.release(L, "catapult")
	ctx.Ownership.release(P, "catapult")
	for _, hand in L.hands do
		if hand.target == P and hand.state == "Sujetando" then
			ctx.Grab.release(hand, { silent = true, fromCatapult = true })
		end
	end
	if reason ~= "Vuelo" then
		ctx.Bus.fire("CatapultCancel", { launcher = L, projectile = P, reason = reason })
	end
end

-- El proyectil cancela pulsando salto o una mano en los primeros 0,3 s. Devuelve true si canceló.
function Catapult.projectileCancel(actor): boolean
	if actor.catapultRole ~= "projectile" then
		return false
	end
	local s = sessionOf(actor)
	if not s then
		return false
	end
	if CatapultLogic.canCancel(now() - s.start, Config) and not actor.flags.noCancel then
		endSession(s, "Cancelada")
		return true
	end
	return true -- tras la ventana, sus pulsaciones no hacen nada mientras está alzado
end

-- Un placaje al lanzador interrumpe la catapulta.
function Catapult.interrupt(launcher)
	local s = sessions[launcher]
	if not s then
		return
	end
	local P = s.projectile
	endSession(s, "Interrumpida")
	ctx.Body.stumble(P, "catapulta_interrumpida")
end

function Catapult.abort(actor)
	local s = sessionOf(actor)
	if s then
		endSession(s, "Cancelada")
	end
end

local function launch(s, fraction: number)
	local t = now()
	local L, P = s.launcher, s.projectile
	local dir = L.intent.move
	if dir.Magnitude < 0.4 then
		dir = L.root.CFrame.LookVector
	end
	if s.aimDir then
		dir = s.aimDir
	end
	local vel = CatapultLogic.launchVelocity(fraction, dir, Config)
	local ball = ctx.Grab.carriedBall(P)
	local match = P.match
	local launchPos = P.root.Position
	local flight = {
		launcher = L,
		projectile = P,
		team = P.team,
		hadBall = ball ~= nil,
		launchPos = launchPos,
		launchDistanceToGoal = if match then match:distanceToOpponentGoal(P.team, launchPos) else math.huge,
		start = t,
		bounced = false,
		landedAt = nil,
		scored = false,
		fraction = fraction,
	}
	P.flight = flight
	flights[P] = flight
	endSession(s, "Vuelo")
	P.humanoid.PlatformStand = true
	ctx.Ownership.claim(P, "flight")
	ctx.Body.setState(P, "Aire")
	P.minVy = 0
	P.root.AssemblyLinearVelocity = vel
	L.stats.catapults = (L.stats.catapults or 0) + 1
	ctx.Bus.fire("CatapultLaunch", { launcher = L, projectile = P, flight = flight })
	ctx.Bus.fire("Technique", { actor = L, technique = "Catapulta", flight = flight })
end

function Catapult.onLauncherRelease(launcher)
	local s = sessions[launcher]
	if not s then
		launcher.catapultRole = nil
		return
	end
	local elapsed = now() - s.start
	local fraction = CatapultLogic.chargeFraction(elapsed, s.rate, Config)
	if fraction == nil then
		endSession(s, "Cancelada") -- soltar antes de la carga mínima
	else
		launch(s, fraction)
	end
end

-- Los bots apuntan con una dirección concreta.
function Catapult.setAim(launcher, dir: Vector3)
	local s = sessions[launcher]
	if s then
		s.aimDir = Geometry.flatUnit(dir)
	end
end

function Catapult.flightFor(actor)
	return flights[actor]
end

function Catapult.sessionFor(actor)
	return sessionOf(actor)
end

local function land(P, flight)
	flight.landedAt = now()
	P.humanoid.PlatformStand = false
	ctx.Ownership.release(P, "flight")
	P.flight = nil
	local vy = math.min(P.minVy or 0, P.vel and P.vel.Y or 0)
	local hard = vy < -Config.Body.HardLandingSpeed
	if hard then
		ctx.Body.knockDown(P, { reason = "aterrizaje" })
	else
		ctx.Body.setState(P, "Erguido")
	end
	ctx.Bus.fire("CatapultLand", { flight = flight, hard = hard })
end

function Catapult.step(_dt: number)
	local t = now()
	for L, s in sessions do
		local P = s.projectile
		if L.removed or P.removed or BodyStates.isDown(L.state) or BodyStates.isDown(P.state) or L.frozen or P.frozen then
			endSession(s, "Cancelada")
			continue
		end
		local elapsed = t - s.start
		local phase = CatapultLogic.phase(elapsed, Config)
		if L.model:GetAttribute("CatapultPhase") ~= phase then
			L.model:SetAttribute("CatapultPhase", phase)
		end
		if s.orient then
			s.orient.CFrame = L.root.CFrame.Rotation
		end
		-- Mantener carga llena demasiado tiempo lanza automáticamente.
		if elapsed * s.rate > Config.Catapult.ChargeMax + 1.5 then
			launch(s, 1)
		end
	end
	for P, f in flights do
		if P.removed then
			flights[P] = nil
			continue
		end
		if not f.landedAt then
			local elapsed = t - f.start
			local match = P.match
			local v = P.root.AssemblyLinearVelocity
			local mat = match and match:matAt(P.root.Position)
			if mat and v.Y < 0 then
				P.root.AssemblyLinearVelocity = Vector3.new(v.X, math.abs(v.Y) * Config.Catapult.MatBounceBoost + 12, v.Z)
				f.bounced = true
				ctx.Bus.fire("MatBounce", { actor = P, flight = f })
			elseif (elapsed > 0.3 and P.grounded) or elapsed > Config.Catapult.MaxFlightTime then
				land(P, f)
			end
		elseif t - f.landedAt > Config.Catapult.FlightGrace + 0.25 then
			flights[P] = nil
		end
	end
end

return Catapult
