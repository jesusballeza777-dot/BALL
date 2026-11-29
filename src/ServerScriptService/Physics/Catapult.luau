--[[
	Catapult — la catapulta en detalle (DOC 02 §2.13, Vol. II; DOC 06 §6.6 CatapultSystem; US-03).

	Propuesta (dos manos sobre el mismo compañero) → (el proyectil cancela < 0,3 s) Cancelada
	          → mantener «Lanzar» = Carga → (placaje al lanzador) Interrumpida: los dos caen
	                                      → soltar «Lanzar» = Vuelo (estado Lanzado)
	· Carga de 0,4 a 1,2 s (Muelle +20 % más rápida). La carga fija el ALCANCE: 15–50 studs (55 el Muelle);
	  el ángulo sale de la inclinación de la cámara (25°–60°); el servidor calcula la velocidad con la
	  gravedad (QA-32: una fuerza falsificada no existe porque el cliente no la envía).
	· Soltar pronto = alcance corto (el proyectil cae a los pies del rival). Triple: un tercero ancla al
	  lanzador desde atrás (+20 % de alcance).
	· Lectura del rival: mientras carga, el lanzador brilla y suena el «ñiiic» (atributo CatapultPhase).
	· Enfriamientos (PH-54): el lanzador no relanza en 3 s; el proyectil, hasta 2 s después de aterrizar.
	· Trapogol (regla 7.3): proyectil en vuelo que toca el balón, lanzado desde campo rival.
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
	c.Bus.on("Landed", function(e)
		Catapult.onLanded(e.actor, e.hard)
	end)
end

local function now()
	return os.clock()
end

function Catapult.canPropose(launcher, projectile): boolean
	local t = now()
	return not BodyStates.isDown(projectile.state)
		and not BodyStates.isAirborne(projectile.state)
		and not BodyStates.isAirborne(launcher.state)
		and not BodyStates.isOut(projectile.state)
		and CatapultLogic.launcherReady(launcher.lastLaunchAt, t, Config)
		and CatapultLogic.projectileReady(projectile.lastLandedAt, t, Config)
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
		chargeStart = nil, -- empieza al mantener «Lanzar»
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

	launcher.model:SetAttribute("CatapultStart", nil)
	launcher.model:SetAttribute("CatapultRate", s.rate)
	launcher.model:SetAttribute("CatapultPhase", "Propuesta")
	launcher.model:SetAttribute(
		"CatapultRangeMax",
		CatapultLogic.range(1, launcher.position, Catapult.isTriple(launcher, projectile), Config)
	)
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
	L.model:SetAttribute("CatapultRangeMax", nil)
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

-- Un placaje al lanzador durante la carga interrumpe la catapulta y los dos caen (DOC 02 §2.13, QA-15).
function Catapult.interrupt(launcher, by)
	local s = sessions[launcher]
	if not s then
		return
	end
	local P = s.projectile
	endSession(s, "Interrumpida")
	ctx.Body.knockDown(P, { reason = "catapulta_interrumpida", by = by })
end

-- Triple: un tercer compañero ancla al lanzador desde atrás (le sujeta con una mano).
function Catapult.isTriple(launcher, projectile): boolean
	for _, hand in launcher.heldBy do
		local o = hand.owner
		if o ~= projectile and (ctx.Actors.teammates(o, launcher) or o.match == nil) then
			local back = launcher.root.CFrame.LookVector
			local rel = o.root.Position - launcher.root.Position
			if Geometry.flatUnit(rel):Dot(Geometry.flatUnit(back)) < 0.2 then
				return true
			end
		end
	end
	return false
end

-- «Lanzar» pulsado por el lanzador: empieza la carga (E-07; en móvil, tercer toque).
function Catapult.startCharge(launcher): boolean
	local s = sessions[launcher]
	if not s or s.chargeStart then
		return s ~= nil
	end
	s.chargeStart = now()
	launcher.model:SetAttribute("CatapultStart", Workspace:GetServerTimeNow())
	launcher.model:SetAttribute("CatapultPhase", "Carga")
	ctx.Bus.fire("CatapultCharge", { launcher = launcher, projectile = s.projectile })
	return true
end

-- «Lanzar» soltado: vuela con el alcance de la carga y el ángulo de la cámara.
function Catapult.releaseCharge(launcher, aim: Vector3?, cameraPitch: number?): boolean
	local s = sessions[launcher]
	if not s then
		return false
	end
	if not s.chargeStart then
		return true -- soltó sin haber cargado: no pasa nada (la propuesta sigue)
	end
	if aim then
		s.aimDir = Geometry.flatUnit(aim)
	end
	s.pitch = CatapultLogic.pitchFromCamera(cameraPitch, Config)
	local fraction = CatapultLogic.chargeFraction(now() - s.chargeStart, s.rate, Config) or 0
	Catapult.launch(s, fraction)
	return true
end

function Catapult.abort(actor)
	local s = sessionOf(actor)
	if s then
		endSession(s, "Cancelada")
	end
end

function Catapult.launch(s, fraction: number)
	local t = now()
	local L, P = s.launcher, s.projectile
	local dir = s.aimDir or L.root.CFrame.LookVector
	local triple = Catapult.isTriple(L, P)
	local range = CatapultLogic.range(fraction, L.position, triple, Config)
	local pitch = s.pitch or CatapultLogic.pitchFromCamera(nil, Config)
	local vel = CatapultLogic.launchVelocity(range, pitch, dir, Config.Physics.Gravity)
	local ball = ctx.Grab.carriedBall(P)
	local match = P.match
	local side = if P.team and Config.Teams[P.team] then Config.Teams[P.team].side else 0
	local flight = {
		launcher = L,
		projectile = P,
		team = P.team,
		hadBall = ball ~= nil,
		touchedBall = ball ~= nil,
		launchPos = L.root.Position,
		-- Regla 7.3 / E-05: el lanzador tiene que estar en campo rival al soltar.
		launchedFromRivalHalf = match ~= nil
			and side ~= 0
			and CatapultLogic.inRivalHalf(match:localX(L.root.Position), side),
		start = t,
		bounced = false,
		triple = triple,
		landedAt = nil,
		scored = false,
		fraction = fraction,
		range = range,
	}
	P.flight = flight
	flights[P] = flight
	endSession(s, "Vuelo")
	L.lastLaunchAt = t
	ctx.Body.launch(P, vel, "catapulta")
	L.stats.catapults = (L.stats.catapults or 0) + 1
	ctx.Bus.fire("CatapultLaunch", { launcher = L, projectile = P, flight = flight })
	ctx.Bus.fire("TechniqueCandidate", { actor = L, technique = "Catapulta", flight = flight, projectile = P })
end

-- El lanzador suelta una mano: la catapulta se cancela (si estaba cargando, sale con lo cargado).
function Catapult.onLauncherRelease(launcher)
	local s = sessions[launcher]
	if not s then
		launcher.catapultRole = nil
		return
	end
	if s.chargeStart then
		local fraction = CatapultLogic.chargeFraction(now() - s.chargeStart, s.rate, Config) or 0
		Catapult.launch(s, fraction)
	else
		endSession(s, "Cancelada")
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

-- Aterrizaje (lo detecta Body para cualquier Lanzado): marca el vuelo para el Trapogol y los niveles.
function Catapult.onLanded(P, hard: boolean)
	local flight = flights[P]
	if not flight or flight.landedAt then
		return
	end
	flight.landedAt = now()
	P.flight = nil
	ctx.Bus.fire("CatapultLand", { flight = flight, hard = hard })
end

function Catapult.step(_dt: number)
	local t = now()
	for L, s in sessions do
		local P = s.projectile
		if
			L.removed
			or P.removed
			or BodyStates.isDown(L.state)
			or BodyStates.isDown(P.state)
			or L.frozen
			or P.frozen
		then
			endSession(s, "Cancelada")
			continue
		end
		local elapsed = t - s.start
		local phase = if s.chargeStart then "Carga" else CatapultLogic.phase(elapsed, Config)
		if phase == "Carga" and not s.chargeStart then
			phase = "Lista" -- pasada la ventana de cancelación, espera a «Lanzar»
		end
		if L.model:GetAttribute("CatapultPhase") ~= phase then
			L.model:SetAttribute("CatapultPhase", phase)
		end
		if s.orient then
			s.orient.CFrame = L.root.CFrame.Rotation
		end
		-- Mantener la carga llena demasiado tiempo lanza automáticamente.
		if s.chargeStart and (t - s.chargeStart) * s.rate > Config.Catapult.ChargeMax + 1.5 then
			Catapult.launch(s, 1)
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
				P.root.AssemblyLinearVelocity =
					Vector3.new(v.X, math.abs(v.Y) * Config.Catapult.MatBounceBoost + 12, v.Z)
				f.bounced = true
				P.launch = { reason = "rebote", start = t } -- sigue Lanzado tras el rebote
				ctx.Bus.fire("MatBounce", { actor = P, flight = f })
			elseif elapsed > Config.Catapult.MaxFlightTime + 1 then
				Catapult.onLanded(P, false)
			end
		elseif t - f.landedAt > Config.Catapult.FlightGrace + 0.25 then
			flights[P] = nil
		end
	end
end

return Catapult
