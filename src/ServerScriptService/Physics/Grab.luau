--[[
	Grab — dos manos independientes (DOC 02 §2.2 Vol. I; DOC 02 §2.12 Vol. II; DOC 06 §6.6 GrabSystem).

	Cada mano: Libre → (mantener botón) Buscando → (objetivo válido) Sujetando → (soltar) Libre.
	El lanzamiento (pase o catapulta) va por su propia acción «Lanzar» (E-07): mantener para cargar y soltar.
	Liberación forzada: fuerza > umbral, resistencia 0 o límite de sujeción de rival (2,0 s).
	Matriz de 16 filas (HandMatrix): «Apartar» (fila 8, D-14), anclarse ≤ 3 s (fila 9), sujeción anclada
	(fila 15) = sujeción simple de 2,0 s, sujeción doble = falta a los 1,5 s (fila 14).
	Mano tendida (D-20): una mano sin objetivo con un compañero a menos de 6 studs se estira hacia él y
	brilla; si el compañero también la tiende, se enlazan solos.
	Validación: Shared/Logic/GrabValidator (E-03: 4 studs asistidos, 5 + 1 en el servidor, nunca > 6).

	El servidor busca y elige el objetivo con SUS posiciones; la pista (hint) del cliente solo
	desempata entre objetivos que el servidor ya considera válidos (QA-01).
]]

local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Grab = {}

local ctx, Config, GrabValidator, HandMatrix, Geometry, ChainLogic, FoulRules, BodyStates
local overlap: OverlapParams
local struggleTime = 1.28

function Grab.init(c)
	ctx = c
	Config = c.Config
	GrabValidator = require(c.Shared.Logic.GrabValidator)
	HandMatrix = require(c.Shared.Logic.HandMatrix)
	Geometry = require(c.Shared.Util.Geometry)
	ChainLogic = require(c.Shared.Logic.ChainLogic)
	FoulRules = require(c.Shared.Logic.FoulRules)
	BodyStates = require(c.Shared.Logic.BodyStates)
	overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	local H = Config.Hands
	local f = (H.GripForce - H.GripForceRange[1]) / (H.GripForceRange[2] - H.GripForceRange[1])
	struggleTime = H.StruggleRange[1] + (H.StruggleRange[2] - H.StruggleRange[1]) * math.clamp(f, 0, 1)
end

local function now(): number
	return os.clock()
end

local function other(side: string): string
	return if side == "L" then "R" else "L"
end

local function handPartName(side: string): string
	return if side == "L" then "LeftHand" else "RightHand"
end

function Grab.handOrigin(actor, side: string): Vector3
	local H = Config.Hands
	local sign = if side == "R" then 1 else -1
	-- Hombro en coordenadas de la raíz (la raíz está a la altura de la cintura).
	return (actor.root.CFrame * CFrame.new(sign * H.ShoulderOffset, H.ShoulderHeight, -0.3)).Position
end

local function targetInstance(kind: string, target): Instance?
	if kind == "Balon" then
		return target.part
	elseif kind == "Companero" or kind == "Rival" then
		return target.model
	elseif kind == "Estructura" then
		return target
	end
	return nil
end

local function syncHand(hand)
	local actor = hand.owner
	ctx.Actors.setAttr(actor, "Hand" .. hand.side, hand.state)
	ctx.Actors.setAttr(actor, "Hand" .. hand.side .. "Kind", if hand.state == "Sujetando" then hand.kind else "Libre")
	if hand.targetValue then
		hand.targetValue.Value = if hand.state == "Sujetando" then targetInstance(hand.kind, hand.target) else nil
	end
end

-- Limpia la mano sin efectos secundarios (la usa también Ball.detach).
function Grab.clearHand(hand)
	if hand.constraint then
		hand.constraint:Destroy()
		hand.constraint = nil
	end
	if hand.extra then
		hand.extra:Destroy()
		hand.extra = nil
	end
	hand.state = "Libre"
	hand.kind = "Libre"
	hand.target = nil
	hand.contest = nil
	hand.hint = nil
	syncHand(hand)
end

function Grab.comboOf(actor): string
	local L, R = actor.hands.L, actor.hands.R
	local kl = if L.state == "Sujetando" then L.kind else "Libre"
	local kr = if R.state == "Sujetando" then R.kind else "Libre"
	local same = L.target ~= nil and L.target == R.target and kl == kr
	return HandMatrix.resolve(kl, kr, same)
end

local function heldKind(hand): string
	return if hand.state == "Sujetando" then hand.kind else "Libre"
end

function Grab.carriedBall(actor)
	for _, hand in actor.hands do
		if hand.state == "Sujetando" and hand.kind == "Balon" and hand.target and hand.target.holder == actor then
			return hand.target
		end
	end
	return nil
end

local function freeSideOf(actor): string?
	if actor.hands.R.state == "Libre" then
		return "R"
	elseif actor.hands.L.state == "Libre" then
		return "L"
	end
	return nil
end

-- Balones que puede alcanzar el actor (partido o vestuario).
function Grab.ballsFor(actor)
	if actor.tutorialBalls then
		return actor.tutorialBalls
	end
	if actor.match then
		return if actor.match.ball then { actor.match.ball } else {}
	end
	return if ctx.Lobby and ctx.Lobby.balls then ctx.Lobby.balls else {}
end

local function actorsNear(actor)
	if actor.match then
		return ctx.Actors.inMatch(actor.match)
	end
	local out = {}
	for _, a in ctx.Actors.all() do
		if a.match == nil and not a.removed and a.model.Parent then
			table.insert(out, a)
		end
	end
	return out
end

-- En el vestuario no hay equipos: todos cuentan como compañeros (para practicar catapulta y cadena).
local function relation(a, b): string?
	if a.match == nil and b.match == nil then
		return "Companero"
	end
	if ctx.Actors.teammates(a, b) then
		return "Companero"
	elseif ctx.Actors.rivals(a, b) then
		return "Rival"
	end
	return nil
end

local function grabbableRoots(actor): { Instance }
	local roots = {}
	if actor.match and actor.match.grabbables then
		table.insert(roots, actor.match.grabbables)
	elseif not actor.match and ctx.Lobby and ctx.Lobby.grabbables then
		table.insert(roots, ctx.Lobby.grabbables)
	end
	return roots
end

---------------------------------------------------------------------------
-- Reglas propias de cada tipo de objetivo
---------------------------------------------------------------------------
local function ruleCheck(actor, _hand, cand, otherHand): boolean
	local kind = cand.kind
	if kind == "Balon" then
		local ball = cand.target
		if ball.dead or not ctx.Ball.touchable(ball) then
			return false -- bote neutral: nadie lo toca antes de que bote (regla 6)
		end
		if ball.holder == nil then
			return true
		end
		if ball.holder == actor then
			-- Segunda mano = abrazo. Solo el Portero-Ancla abraza dentro de su área (DOC 04 §4.1).
			if actor.match and actor.match:isInOwnArea(actor) and actor.position ~= "Ancla" then
				return false
			end
			return true
		end
		if relation(actor, ball.holder) == "Rival" then
			return ball.mode ~= "hug" -- robo solo a quien lo lleva con una mano (jugada 13)
		end
		return false
	elseif kind == "Companero" then
		local target = cand.target
		if target.frozen then
			return false
		end
		-- Dos manos sobre el mismo compañero = catapulta.
		if heldKind(otherHand) == "Companero" and otherHand.target == target then
			return ctx.Catapult.canPropose(actor, target)
		end
		-- Pase de mano a mano (fila 7): el compañero necesita una mano libre y estar a ≤ 4 studs.
		if heldKind(otherHand) == "Balon" then
			local gap = (Grab.handOrigin(actor, _hand.side) - target.parts.UpperTorso.Position).Magnitude - 1.0
			return freeSideOf(target) ~= nil and gap <= Config.Hands.HandPassMaxDistance
		end
		-- Cadena de 2 a 4.
		local edges = ctx.Chain.edgesFor(actor.match)
		return not ChainLogic.wouldExceed(edges, actor.id, target.id, Config.Chain.MaxMembers)
	elseif kind == "Rival" then
		return not cand.target.frozen and not BodyStates.isOut(cand.target.state)
	end
	return true
end

-- «Apartar» (fila 8 / D-14): la mano libre sobre un rival mientras llevas el balón es un empujón corto.
function Grab.apartar(actor, rival): boolean
	local t = now()
	if t < (actor.apartarUntil or 0) then
		return false
	end
	actor.apartarUntil = t + Config.Hands.ApartarCooldown
	actor.stamina = math.max(0, actor.stamina - Config.Body.Stamina.HandCost.Baja)
	local dir = Geometry.flatUnit(rival.root.Position - actor.root.Position)
	ctx.Body.push(rival, dir * Config.Hands.ApartarSpeed, 0.25, 4)
	ctx.Body.stumble(rival, "apartar", dir, actor)
	ctx.Bus.fire("Apartar", { actor = actor, target = rival })
	return true
end

---------------------------------------------------------------------------
-- Búsqueda y agarre
---------------------------------------------------------------------------
function Grab.tryGrab(actor, hand): boolean
	local side = hand.side
	local otherHand = actor.hands[other(side)]
	local otherKind = heldKind(otherHand)
	local origin = Grab.handOrigin(actor, side)
	local facing = actor.root.CFrame.LookVector
	local candidates = {}

	for _, ball in Grab.ballsFor(actor) do
		table.insert(
			candidates,
			{ kind = "Balon", target = ball, point = ball.part.Position, radius = ball.radius, inst = ball.part }
		)
	end
	for _, a in actorsNear(actor) do
		if a ~= actor and not a.removed then
			local rel = relation(actor, a)
			if rel then
				table.insert(
					candidates,
					{ kind = rel, target = a, point = a.parts.UpperTorso.Position, radius = 1.0, inst = a.model }
				)
			end
		end
	end
	local roots = grabbableRoots(actor)
	if #roots > 0 then
		overlap.FilterDescendantsInstances = roots
		for _, part in Workspace:GetPartBoundsInRadius(origin, Config.Hands.ServerMaxRange + 2, overlap) do
			if CollectionService:HasTag(part, "TB_Grabbable") then
				local p = Geometry.closestPointOnBox(part.CFrame, part.Size, origin)
				table.insert(candidates, { kind = "Estructura", target = part, point = p, radius = 0, inst = part })
			end
		end
	end

	local best, bestScore = nil, math.huge
	for _, cand in candidates do
		local req = {
			origin = origin,
			facing = facing,
			targetPoint = cand.point,
			targetRadius = cand.radius,
			kind = cand.kind,
			otherHandKind = otherKind,
			stamina = actor.stamina,
			rivalHandsOnTarget = if cand.kind == "Rival" then ctx.Body.rivalHandsOn(cand.target) else 0,
			bodyCanUseHands = BodyStates.canUseHands(actor.state),
			isAssist = false,
		}
		local ok = GrabValidator.validate(req, Config)
		local sameTeammate = cand.kind == "Companero" and otherKind == "Companero" and otherHand.target == cand.target
		local apartar = ok and cand.kind == "Rival" and HandMatrix.outcome(otherKind, "Rival") == "Apartar"
		if apartar then
			if Grab.apartar(actor, cand.target) then
				Grab.clearHand(hand)
				return true
			end
			continue
		end
		if
			ok
			and (sameTeammate or HandMatrix.allowed(otherKind, cand.kind))
			and ruleCheck(actor, hand, cand, otherHand)
		then
			local dist = math.max((cand.point - origin).Magnitude - cand.radius, 0)
			local ang = Geometry.flatAngle(facing, cand.point - origin)
			local score = GrabValidator.score(cand.kind, dist, ang)
			if hand.hint and (hand.hint == cand.inst or hand.hint:IsDescendantOf(cand.inst)) then
				score -= 4
			end
			if score < bestScore then
				best, bestScore = cand, score
			end
		end
	end
	if best then
		Grab.attach(actor, hand, best)
		return true
	end
	return false
end

local function makeRope(actor, hand, a1: Attachment, length: number): RopeConstraint
	local rope = Instance.new("RopeConstraint")
	rope.Name = "Grip" .. hand.side
	rope.Attachment0 = actor.attach["Grip" .. hand.side]
	rope.Attachment1 = a1
	rope.Length = length
	rope.Restitution = 0
	rope.Visible = false
	rope.Parent = actor.parts[handPartName(hand.side)]
	return rope
end

function Grab.linkLength(actor, target): number
	local L = Config.Chain.LinkLength
	if actor.chain and actor.chain.role == "extremo" then
		L += Config.Chain.ExtremeSlack -- los extremos dan alcance
	end
	local d = (actor.root.Position - target.root.Position).Magnitude
	return math.clamp(d, 1.6, L)
end

function Grab.attach(actor, hand, cand)
	local t = now()
	local kind, target = cand.kind, cand.target
	hand.state = "Sujetando"
	hand.kind = kind
	hand.target = target
	hand.since = t
	hand.hint = nil
	local otherHand = actor.hands[other(hand.side)]

	if kind == "Balon" then
		local ball = target
		if ball.holder and ball.holder ~= actor then
			hand.contest = { since = t, holder = ball.holder }
		else
			ctx.Ball.attach(ball, actor, hand.side)
		end
	elseif kind == "Companero" or kind == "Rival" then
		hand.constraint = makeRope(actor, hand, target.attach.Chest, Grab.linkLength(actor, target))
		table.insert(target.heldBy, hand)
		ctx.Ownership.claim(actor, "link")
		ctx.Ownership.claim(target, "link")
		if kind == "Rival" then
			if target.state == "Caido" or target.state == "Levantandose" then
				-- §4.10: mano sobre un rival en estado Caído o Levantándose = falta.
				ctx.Bus.fire(
					"Foul",
					{ actor = actor, kind = "SujetarCaido", position = target.root.Position, target = target }
				)
			else
				ctx.Body.setState(target, "Agarrado")
			end
		else
			if target.state == "Caido" or target.zone == "Ola" then
				ctx.Bus.fire("TechniqueCandidate", { actor = actor, technique = "Rescate", target = target })
			end
			local ball = Grab.carriedBall(actor)
			if ball and heldKind(otherHand) == "Balon" and ball.mode == "side" then
				-- Pase de mano a mano (Balón + Compañero).
				local freeSide = freeSideOf(target)
				if freeSide then
					ctx.Ball.detach(ball, Vector3.zero)
					ctx.Ball.attach(ball, target, freeSide)
					local th = target.hands[freeSide]
					th.state = "Sujetando"
					th.kind = "Balon"
					th.target = ball
					th.since = t
					syncHand(th)
					ctx.Bus.fire("Pass", { from = actor, to = target, kind = "mano" })
					ctx.Bus.fire("TechniqueCandidate", { actor = actor, technique = "PaseManoAMano", target = target })
					syncHand(hand)
					Grab.release(hand, { silent = true })
					return
				end
			end
			if heldKind(otherHand) == "Companero" and otherHand.target == target then
				syncHand(hand)
				ctx.Catapult.propose(actor, target)
			end
		end
	elseif kind == "Estructura" then
		local a = Instance.new("Attachment")
		a.Name = "TB_GrabPoint"
		a.WorldPosition = cand.point
		a.Parent = target
		hand.extra = a
		local d = (Grab.handOrigin(actor, hand.side) - cand.point).Magnitude
		hand.constraint = makeRope(actor, hand, a, math.clamp(d, 0.6, 1.8))
		ctx.Ownership.claim(actor, "hang")
	end
	syncHand(hand)
	ctx.Bus.fire("Grab", { actor = actor, hand = hand, kind = kind, target = target })
end

---------------------------------------------------------------------------
-- Entrada
---------------------------------------------------------------------------
function Grab.handDown(actor, side: string, hint: Instance?)
	local hand = actor.hands[side]
	hand.buttonDown = true
	local t = now()
	if ctx.Body.rivalHandsOn(actor) > 0 then
		actor.struggleBoostUntil = t + 0.4 -- forcejeo: pulsar ayuda a soltarse
	end
	if ctx.Catapult.projectileCancel(actor) then
		return
	end
	if hand.state ~= "Libre" or actor.frozen or t < hand.cooldownUntil then
		return
	end
	if not BodyStates.canUseHands(actor.state) then
		return
	end
	hand.state = "Buscando"
	hand.since = t
	hand.hint = hint
	syncHand(hand)
	Grab.tryGrab(actor, hand)
end

-- Soltar el botón de la mano suelta lo que tenga (E-07: lanzar es la acción «Lanzar», no soltar).
-- Con agarre fijo (móvil, D-26) el cliente no envía el «soltar» hasta volver a pulsar la mano.
function Grab.handUp(actor, side: string)
	local hand = actor.hands[side]
	hand.buttonDown = false
	hand.reach = nil
	ctx.Actors.setAttr(actor, "Reach" .. side, 0)
	if hand.state == "Buscando" then
		Grab.clearHand(hand)
	elseif hand.state == "Sujetando" then
		Grab.release(hand, { throw = false })
	end
end

---------------------------------------------------------------------------
-- Soltar
---------------------------------------------------------------------------
local function removeHeld(target, hand)
	local idx = table.find(target.heldBy, hand)
	if idx then
		table.remove(target.heldBy, idx)
	end
end

function Grab.release(hand, opts)
	opts = opts or {}
	local actor = hand.owner
	if hand.state ~= "Sujetando" then
		Grab.clearHand(hand)
		return
	end
	if actor.catapultRole == "launcher" and not opts.fromCatapult then
		ctx.Catapult.onLauncherRelease(actor)
		return
	end
	local kind, target = hand.kind, hand.target
	local t = now()
	local dir = opts.dir or actor.intent.move
	local thrown = opts.throw == true and not opts.silent

	if kind == "Balon" then
		local ball = target
		if hand.contest then
			hand.contest = nil
		elseif ball and ball.holder == actor then
			if thrown then
				local twoHands = ball.mode == "hug"
				ctx.Ball.throw(ball, actor, dir, twoHands)
			else
				ctx.Ball.releaseSide(ball, hand.side)
			end
		end
	elseif kind == "Companero" or kind == "Rival" then
		-- Látigo: un extremo de una cadena de 3+ que suelta en movimiento.
		local whip = thrown
			and kind == "Companero"
			and actor.chain
			and actor.chain.size >= 3
			and actor.chain.role == "extremo"
		local whipEdges = if whip then ctx.Chain.edgesFor(actor.match) else nil
		removeHeld(target, hand)
		if hand.constraint then
			hand.constraint:Destroy()
			hand.constraint = nil
		end
		ctx.Ownership.release(actor, "link")
		ctx.Ownership.release(target, "link")
		if kind == "Rival" and thrown and actor.speed and actor.speed > 8 then
			ctx.Body.stumble(target, "empujon", Geometry.flatUnit(dir), actor)
		end
		if whip then
			ctx.Chain.whip(actor, whipEdges, dir)
		end
	elseif kind == "Estructura" then
		local otherHand = actor.hands[other(hand.side)]
		local wasClimbing = heldKind(otherHand) == "Estructura"
		if hand.constraint then
			hand.constraint:Destroy()
			hand.constraint = nil
		end
		if hand.extra then
			hand.extra:Destroy()
			hand.extra = nil
		end
		ctx.Ownership.release(actor, "hang")
		if heldKind(otherHand) ~= "Estructura" then
			actor.humanoid.PlatformStand = false
		end
		if thrown and wasClimbing then
			-- Escalar o impulsarse (Estructura + Estructura).
			Grab.release(otherHand, { silent = true })
			local f = Geometry.flatUnit(dir)
			ctx.Body.push(actor, Vector3.new(0, Config.Hands.ClimbBoostUp, 0) + f * Config.Hands.ClimbBoostForward, 0.6)
			ctx.Body.setState(actor, "Aire")
		end
	end

	Grab.clearHand(hand)
	if thrown then
		hand.state = "Lanzando"
		hand.since = t
		syncHand(hand)
	end
	hand.cooldownUntil = t + Config.Hands.RegrabCooldown
	if not opts.silent then
		ctx.Bus.fire("Release", { actor = actor, hand = hand, kind = kind, target = target, thrown = thrown })
	end
end

function Grab.releaseAll(actor, opts)
	opts = opts or {}
	for _, hand in actor.hands do
		if hand.state == "Sujetando" then
			Grab.release(hand, { silent = true, fromCatapult = true })
		elseif hand.state ~= "Libre" then
			Grab.clearHand(hand)
		end
	end
	for _, hand in table.clone(actor.heldBy) do
		Grab.release(hand, { silent = true, fromCatapult = true })
	end
	ctx.Catapult.abort(actor)
end

--[[
	Al caer (DOC 02 §2.3): el balón cae salvo si lo lleva abrazado (excepto placaje doble).
	Los rivales no pueden seguir sujetando a un caído; los compañeros sí (ayudan a levantarse).
]]
function Grab.onFall(actor, opts)
	ctx.Catapult.abort(actor)
	for _, hand in actor.hands do
		if hand.state == "Sujetando" then
			local keep = hand.kind == "Balon"
				and hand.target
				and hand.target.holder == actor
				and hand.target.mode == "hug"
				and not opts.forceDrop
			if not keep then
				if hand.kind == "Balon" and hand.target and hand.target.holder == actor then
					if hand.target.mode == "side" then
						actor.stats.ballsLostCarrying = (actor.stats.ballsLostCarrying or 0) + 1 -- consejo de Don (§3.5)
					end
					local away = Geometry.flatUnit(opts.impulse or actor.root.CFrame.LookVector)
					ctx.Ball.releaseSide(hand.target, hand.side, away * 12 + Vector3.new(0, 14, 0))
				end
				Grab.release(hand, { silent = true, fromCatapult = true })
			end
		elseif hand.state ~= "Libre" then
			Grab.clearHand(hand)
		end
	end
	local ball = Grab.carriedBall(actor)
	if ball then
		ball.part.CollisionGroup = "TB_Ball" -- el abrazo caído se apoya en el suelo
	end
	for _, hand in table.clone(actor.heldBy) do
		if ctx.Actors.rivals(hand.owner, actor) then
			Grab.release(hand, { silent = true, fromCatapult = true })
		end
	end
end

---------------------------------------------------------------------------
-- Bucle
---------------------------------------------------------------------------
local function stepHeld(actor, hand, t: number, dt: number)
	local kind, target = hand.kind, hand.target
	if kind == "Rival" then
		if target.removed or BodyStates.isDown(target.state) or target.frozen or BodyStates.isOut(target.state) then
			Grab.release(hand, { silent = true })
			return
		end
		if t - hand.since >= Config.Hands.RivalHoldMax or actor.stamina <= 0 then
			Grab.release(hand, { silent = true })
			return
		end
		local dist = (actor.root.Position - target.root.Position).Magnitude
		if dist > Config.Chain.LinkLength + 5 then
			Grab.release(hand, { silent = true }) -- fuerza > umbral
			return
		end
		-- Forcejeo: el sujeto tira en dirección contraria (0,8–2,0 s según fuerza de agarre).
		local away = Geometry.flatUnit(target.root.Position - actor.root.Position)
		local pull = target.intent.move:Dot(away)
		if pull > 0.4 then
			local boost = if (target.struggleBoostUntil or 0) > t then 1.6 else 1
			hand.struggle = (hand.struggle or 0) + dt * boost
			if hand.struggle >= struggleTime then
				hand.struggle = 0
				Grab.release(hand, { silent = true })
				ctx.Bus.fire("BreakFree", { actor = target, from = actor })
			end
		end
	elseif kind == "Companero" then
		if target.removed or target.frozen then
			Grab.release(hand, { silent = true })
		elseif hand.constraint then
			local desired = Grab.linkLength(actor, target)
			if math.abs(hand.constraint.Length - desired) > 0.5 and desired > hand.constraint.Length then
				hand.constraint.Length = desired
			end
		end
	elseif kind == "Balon" then
		local ball = target
		if hand.contest then
			if ball.holder == nil or ball.holder == actor then
				hand.contest = nil
				if ball.holder == nil then
					ctx.Ball.attach(ball, actor, hand.side)
				end
			elseif ball.mode == "hug" then
				Grab.release(hand, { silent = true }) -- el abrazo no se roba
			elseif t - hand.contest.since >= Config.Hands.StealContestTime then
				local victim = ball.holder
				ctx.Ball.detach(ball, Vector3.zero)
				ctx.Ball.attach(ball, actor, hand.side)
				hand.contest = nil
				ctx.Bus.fire("Steal", { actor = actor, from = victim })
			end
		elseif ball.holder ~= actor then
			Grab.clearHand(hand)
		end
	elseif kind == "Estructura" then
		if not hand.extra or not hand.extra.Parent then
			Grab.release(hand, { silent = true })
			return
		end
		-- Anclarse con el balón (fila 9): máximo 3 s.
		if heldKind(actor.hands[other(hand.side)]) == "Balon" and t - hand.since >= Config.Hands.AnchorMax then
			Grab.release(hand, { silent = true })
			return
		end
		local hanging = not actor.grounded
		if actor.humanoid.PlatformStand ~= hanging and ctx.Ownership.isServer(actor) then
			actor.humanoid.PlatformStand = hanging
		end
	end
end

--[[
	Mano tendida (DOC 02 §2.12 / D-20): sin objetivo y con un compañero a menos de 6 studs, el brazo se
	estira hacia él y brilla (atributo ReachL/ReachR = id del compañero). Si el compañero también tiende la
	mano hacia este jugador, se enlazan solos (respetando el máximo de 4 por cadena y QA-01).
]]
function Grab.reachOut(actor, hand)
	local origin = Grab.handOrigin(actor, hand.side)
	local best, bestDist = nil, Config.Hands.ReachOutRange
	for _, a in actorsNear(actor) do
		if a ~= actor and not a.removed and relation(actor, a) == "Companero" and BodyStates.canUseHands(a.state) then
			local dist = math.max((a.parts.UpperTorso.Position - origin).Magnitude - 1.0, 0)
			if dist <= bestDist then
				best, bestDist = a, dist
			end
		end
	end
	if hand.reach ~= best then
		hand.reach = best
		ctx.Actors.setAttr(actor, "Reach" .. hand.side, if best then best.id else 0)
	end
	if not best or bestDist > Config.Hands.QARejectRange then
		return
	end
	for _, theirs in best.hands do
		if theirs.state == "Buscando" and theirs.reach == actor then
			local edges = ctx.Chain.edgesFor(actor.match)
			if ChainLogic.wouldExceed(edges, actor.id, best.id, Config.Chain.MaxMembers) then
				return
			end
			Grab.attach(actor, hand, {
				kind = "Companero",
				target = best,
				point = best.parts.UpperTorso.Position,
				radius = 1.0,
				inst = best.model,
			})
			Grab.attach(best, theirs, {
				kind = "Companero",
				target = actor,
				point = actor.parts.UpperTorso.Position,
				radius = 1.0,
				inst = actor.model,
			})
			hand.reach, theirs.reach = nil, nil
			ctx.Actors.setAttr(actor, "Reach" .. hand.side, 0)
			ctx.Actors.setAttr(best, "Reach" .. theirs.side, 0)
			ctx.Bus.fire("ReachLink", { a = actor, b = best })
			return
		end
	end
end

function Grab.step(dt: number)
	local t = now()
	for _, actor in ctx.Actors.all() do
		if actor.removed or not actor.model.Parent then
			continue
		end
		for _, hand in actor.hands do
			if hand.state == "Buscando" then
				if not BodyStates.canUseHands(actor.state) or actor.frozen then
					Grab.clearHand(hand)
				elseif not Grab.tryGrab(actor, hand) and t - hand.since >= Config.Hands.ReachOutHold then
					Grab.reachOut(actor, hand)
				end
			elseif hand.state == "Lanzando" then
				if t - hand.since >= Config.Hands.ThrowStateTime then
					Grab.clearHand(hand)
				end
			elseif hand.state == "Sujetando" then
				stepHeld(actor, hand, t, dt)
			end
		end

		-- Sujeción doble (> 1,5 s con las dos manos sobre rivales).
		local L, R = actor.hands.L, actor.hands.R
		if heldKind(L) == "Rival" and heldKind(R) == "Rival" then
			actor.doubleSince = actor.doubleSince or t
			if FoulRules.doubleHoldExceeded(t - actor.doubleSince, actor.doubleCalled == true, Config) then
				actor.doubleCalled = true
				ctx.Bus.fire(
					"Foul",
					{ actor = actor, kind = "SujecionDoble", position = actor.root.Position, target = L.target }
				)
			end
		else
			actor.doubleSince = nil
			actor.doubleCalled = false
		end

		-- Tortuga: portador abrazando con 2+ compañeros enganchados (DOC 02 §2.8 jugada 3).
		local ball = Grab.carriedBall(actor)
		local escorts = 0
		if ball and ball.mode == "hug" then
			for _, h in actor.heldBy do
				if ctx.Actors.teammates(h.owner, actor) then
					escorts += 1
				end
			end
		end
		local tortuga = escorts >= 2
		if tortuga and not actor.tortuga then
			ctx.Bus.fire("TechniqueCandidate", { actor = actor, technique = "Tortuga" })
		end
		actor.tortuga = tortuga
	end
end

return Grab
