--[[
	Techniques — confirma las técnicas con las condiciones exactas del Vol. III (DOC 02 §2.20, prompt 21).

	Los sistemas físicos disparan `TechniqueCandidate{actor, technique, ...}` en el instante del intento. Este
	módulo sigue cada candidato el tiempo necesario (vuelo de la catapulta, vida de la muralla, 1 s de cadena,
	15 studs de tortuga, altura del escalón, arrastre del rescate), reúne los HECHOS y pide el veredicto a
	Logic/TechniqueDetector. Si la técnica es válida dispara `Technique{actor, technique, facts, counts}`:
	  · `counts` = true solo si el modo cuenta (Casual, Ranked, torneo; D-48) y han pasado 10 s desde la última
	    vez que esa técnica le contó a ese jugador (D-47). Maestría, retos y avisos solo usan las que cuentan.
	  · El Patio de Entreno recibe todas las válidas (sus ejercicios cuentan cada acierto con su cronómetro).
]]

local Techniques = {}

local ctx, Config, TD
local tracker
local pending = {}

local function now(): number
	return os.clock()
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function modeOf(actor): string?
	local m = actor and actor.match
	if not m then
		return nil -- Vestuario / Patio
	end
	if m.flags and m.flags.tournament then
		return "Torneo"
	end
	if m.flags and m.flags.friends then
		return "LigaAmigos"
	end
	return m.mode
end

local function confirm(cand, facts)
	local actor = cand.actor
	if not actor or actor.removed then
		return
	end
	local ok, why = TD.evaluate(cand.technique, facts, Config)
	if not ok then
		ctx.Bus.fire("TechniqueRejected", { actor = actor, technique = cand.technique, reason = why })
		return
	end
	local counts = false
	if TD.countsIn(modeOf(actor), Config) then
		local key = if actor.player then tostring(actor.player.UserId) else tostring(actor.id)
		counts = TD.tryCount(tracker, key, cand.technique, now())
	end
	ctx.Bus.fire("Technique", {
		actor = actor,
		technique = cand.technique,
		facts = facts,
		counts = counts,
		target = cand.target,
		members = cand.members,
		flight = cand.flight,
	})
end

-- Altura de los pies sobre el suelo del campo.
local function feetHeight(actor): number
	local groundY = 0
	local m = actor.match
	if m and m.arena and m.arena.origin then
		groundY = m.arena.origin.Y
	elseif actor.groundY then
		groundY = actor.groundY
	end
	return actor.root.Position.Y - Config.Body.RootCapsule.height / 2 - groundY
end

local function rivalsNear(actor, radius: number): number
	local best = math.huge
	for _, o in ctx.Actors.all() do
		if o ~= actor and not o.removed and o.match == actor.match and not ctx.Actors.teammates(o, actor) then
			best = math.min(best, flatDist(o.root.Position, actor.root.Position))
		end
	end
	return if best <= radius then best else math.huge
end

local function anchoredChain(members): boolean
	for _, m in members or {} do
		for _, side in { "L", "R" } do
			local h = m.hands and m.hands[side]
			if h and h.kind == "Estructura" and h.state == "Sujetando" then
				return true
			end
		end
	end
	return false
end

function Techniques.candidate(e)
	local a = e.actor
	if not a or a.removed or not a.root then
		return
	end
	local t = e.technique
	local cand = {
		actor = a,
		technique = t,
		since = now(),
		target = e.target,
		members = e.members,
		flight = e.flight,
	}
	if t == "Latigo" then
		confirm(cand, {
			anchored = anchoredChain(e.members) or e.anchored == true,
			releaseSpeed = e.releaseSpeed or 0,
			sprintSpeed = Config.Body.SprintSpeed,
		})
	elseif t == "PlacajeDoble" then
		confirm(cand, { gap = e.gap, knockedDown = e.knockedDown, anyFoul = e.anyFoul })
	elseif t == "PaseManoAMano" then
		confirm(cand, { rivalDistance = rivalsNear(a, math.huge) })
	elseif t == "Catapulta" then
		cand.projectile = e.projectile
		cand.start = e.projectile and e.projectile.root.Position
		cand.best = 0
		table.insert(pending, cand)
	elseif t == "Muralla" then
		cand.wall = e.wall
		cand.contacts = {}
		table.insert(pending, cand)
	elseif t == "Cadena" then
		cand.key = e.key
		table.insert(pending, cand)
	elseif t == "Tortuga" then
		cand.start = a.root.Position
		table.insert(pending, cand)
	elseif t == "EscalonHumano" then
		local p = e.partner
		cand.partnerSpeed = if p and p.root
			then Vector3.new(p.root.AssemblyLinearVelocity.X, 0, p.root.AssemblyLinearVelocity.Z).Magnitude
			else 0
		cand.peak = 0
		cand.left = false
		table.insert(pending, cand)
	elseif t == "Rescate" then
		local target = e.target
		cand.start = target and target.root and target.root.Position
		cand.alreadyRising = target ~= nil and target.state == "Levantandose"
		cand.wasDown = target ~= nil and (target.state == "Caido" or target.state == "Arrastrado")
		table.insert(pending, cand)
	end
end

-- Devuelve true cuando el candidato se ha resuelto (confirmado o descartado).
local function resolve(cd): boolean
	local a = cd.actor
	if not a or a.removed or not a.root then
		return true
	end
	local age = now() - cd.since
	local t = cd.technique
	if t == "Catapulta" then
		local P = cd.projectile
		if not P or P.removed or not cd.start then
			return true
		end
		cd.best = math.max(cd.best, flatDist(P.root.Position, cd.start))
		local flying = P.state == "Lanzado" and P.flight == cd.flight
		if flying and age < Config.Catapult.MaxFlightTime + 0.5 then
			return false
		end
		confirm(cd, { flight = cd.best, interrupted = cd.flight and cd.flight.interrupted == true, cancelled = false })
		return true
	elseif t == "Muralla" then
		local w = cd.wall
		local active = w and not w.ended and w.members and w.members[1] and w.members[1].wall == w
		if active then
			-- Rivales que chocan contra un miembro de la muralla (contacto frenado).
			for _, m in w.members do
				for _, o in ctx.Actors.all() do
					if
						o.match == m.match
						and not ctx.Actors.teammates(o, m)
						and flatDist(o.root.Position, m.root.Position) <= 3.2
					then
						cd.contacts[o] = true
					end
				end
			end
			return false
		end
		local n = 0
		for _ in cd.contacts do
			n += 1
		end
		confirm(cd, {
			duration = (w and ((w.endedAt or now()) - w.since)) or 0,
			contacts = n,
			inOwnArea = w ~= nil and w.fouled == true,
		})
		return true
	elseif t == "Cadena" then
		local members = cd.members or {}
		local still = #members > 0
		for _, m in members do
			if m.removed or not m.chain or m.chain.key ~= cd.key then
				still = false
			end
		end
		local R = Config.Mastery.Rules.Cadena
		if still and #members >= R.minLinks and age >= R.linkedTime then
			confirm(cd, { links = #members, linkedTime = age })
			return true
		end
		-- Dos eslabones que recuperan el balón.
		if still and #members >= R.recoverLinks then
			for _, m in members do
				if ctx.Grab.carriedBall(m) then
					confirm(cd, { links = #members, recoveredBall = true, linkedTime = age })
					return true
				end
			end
		end
		return not still or age > Config.Mastery.CandidateTimeout
	elseif t == "Tortuga" then
		local ball = ctx.Grab.carriedBall(a)
		if not ball or ball.mode ~= "hug" then
			confirm(cd, { lostBall = true })
			return true
		end
		local R = Config.Mastery.Rules.Tortuga
		local near = 0
		for _, h in a.heldBy do
			local o = h.owner
			if o and ctx.Actors.teammates(o, a) and flatDist(o.root.Position, a.root.Position) <= R.escortRadius then
				near += 1
			end
		end
		local advance = flatDist(a.root.Position, cd.start)
		if advance >= R.advance and near >= R.escorts then
			confirm(cd, { hugging = true, escortsNear = near, advance = advance })
			return true
		end
		return age > Config.Mastery.CandidateTimeout or near < R.escorts and age > 1
	elseif t == "EscalonHumano" then
		local h = feetHeight(a)
		cd.peak = math.max(cd.peak, h)
		if h > 1 then
			cd.left = true
		end
		local landed = cd.left and a.root.AssemblyLinearVelocity.Y <= 0 and h < cd.peak - 1
		if landed or age > 2.5 then
			confirm(cd, { fromHead = true, partnerSpeed = cd.partnerSpeed, height = cd.peak })
			return true
		end
		return false
	elseif t == "Rescate" then
		local target = cd.target
		if not target or target.removed or not cd.start then
			return true
		end
		if cd.alreadyRising or not cd.wasDown then
			confirm(cd, { alreadyRising = cd.alreadyRising, helpedUp = false, dragged = 0 })
			return true
		end
		local dragged = flatDist(target.root.Position, cd.start)
		local up = target.state == "Levantandose" or target.state == "Erguido"
		if up or dragged >= Config.Mastery.Rules.Rescate.dragDistance then
			confirm(cd, { helpedUp = up, dragged = dragged })
			return true
		end
		return age > Config.Mastery.CandidateTimeout
	end
	return true
end

function Techniques.step(_dt: number)
	local keep = {}
	for _, cd in pending do
		local ok, done = pcall(resolve, cd)
		if ok and not done then
			table.insert(keep, cd)
		end
	end
	pending = keep
end

function Techniques.init(c)
	ctx = c
	Config = c.Config
	TD = require(c.Shared.Logic.TechniqueDetector)
	tracker = TD.newTracker(Config)
	c.Bus.on("TechniqueCandidate", Techniques.candidate)
end

-- Para pruebas: vacía el estado.
function Techniques.reset()
	pending = {}
	tracker = TD.newTracker(Config)
end

return Techniques
