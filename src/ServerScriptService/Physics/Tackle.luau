--[[
	Tackle — placajes (DOC 02 §2.3 Vol. I; DOC 04 regla 10 y §4.10 Vol. II; DOC 06 §6.6 TackleSystem).

	| Empujón    | Contacto                       | Tambaleo                                  | Bajo                  |
	| En carrera | Sprint ≥ 70 % y ventana 0,25 s | Derribo; el balón cae salvo si va abrazado | Si falla, caído 0,8 s |
	| En plancha | Desde el aire                  | Derribo amplio                            | Placador caído 1,5 s  |
	| Doble      | 2 placadores en < 0,3 s        | Derribo y balón suelto                    | Deja dos huecos       |
	Placaje F (E-07). Placar a quien no lleva el balón solo si el balón está a ≤ 21 studs (PH-35); por la
	espalda en carrera (cono trasero de 90°) solo es falta contra quien NO lleva el balón (D-16).
	Enfriamiento de 1,5 s (PH-34). Un placaje doble rompe la muralla; un placaje al lanzador durante la carga
	interrumpe la catapulta y los dos caen; un placaje en carrera sobre un eslabón central rompe la cadena.
	Nadie puede ser derribado durante los 0,5 s de protección tras levantarse (QA-13).
	El primer placaje del tutorial falla siempre de forma visible (DOC 04 §4.15).
]]

local Tackle = {}

local ctx, Config, TackleRules, Geometry, BodyStates, HandMatrix

function Tackle.init(c)
	ctx = c
	Config = c.Config
	TackleRules = require(c.Shared.Logic.TackleRules)
	Geometry = require(c.Shared.Util.Geometry)
	BodyStates = require(c.Shared.Logic.BodyStates)
	HandMatrix = require(c.Shared.Logic.HandMatrix)
end

local function now()
	return os.clock()
end

local function ballInfo(target)
	local ball = target.match and target.match.ball
	if not ball then
		return false, 0, false
	end
	local carries = ball.holder == target
	local dist = (ball.part.Position - target.root.Position).Magnitude - ball.radius
	local hugs = carries and ball.mode == "hug"
	return carries, math.max(dist, 0), hugs
end

function Tackle.request(actor)
	local t = now()
	if actor.frozen or actor.removed then
		return
	end
	if not BodyStates.canTackle(actor.state) or t < (actor.tackleCooldown or 0) or actor.tackle then
		return
	end
	if actor.catapultRole or actor.wall then
		return
	end
	if actor.stamina < Config.Body.Stamina.TackleCost * 0.5 then
		return
	end
	local inAir = actor.state == "Aire" or not actor.grounded
	local kind =
		TackleRules.classify(inAir, actor.speed or 0, Config.Body.SprintSpeed, Config.Tackle.SprintFracRequired)
	if kind == "Carrera" and actor.stamina < Config.Body.Stamina.TackleCost then
		kind = "Empujon"
	end
	-- Con el balón en las manos solo se puede empujar (no se embiste soltándolo).
	if ctx.Grab.carriedBall(actor) then
		kind = "Empujon"
	end
	actor.tackleCooldown = t + Config.Tackle.Cooldown
	actor.stamina -= if kind == "Empujon" then Config.Body.Stamina.TackleCost * 0.5 else Config.Body.Stamina.TackleCost
	actor.lastDrain = t

	if kind == "Empujon" then
		ctx.Bus.fire("TackleStart", { actor = actor, kind = kind })
		Tackle.push(actor)
		return
	end

	-- Embestida (carrera) o plancha: ventana activa.
	local look = Geometry.flatUnit(actor.root.CFrame.LookVector)
	local move = actor.intent.move
	if move.Magnitude > 0.4 then
		look = Geometry.flatUnit(move)
	end
	ctx.Ownership.claimFor(actor, "tackle", Config.Tackle.DiveWindow + 0.3)
	ctx.Grab.releaseAll(actor, { silent = true })
	if kind == "Carrera" then
		local slide = if actor.zone == "Hielo" then Config.Stadiums.Nieve.elements[1].tackleSlideMult else 1
		ctx.Body.push(actor, look * Config.Tackle.LungeSpeed * slide, Config.Tackle.Window + 0.1, 6)
	else
		ctx.Body.push(
			actor,
			look * Config.Tackle.DiveSpeed + Vector3.new(0, Config.Tackle.DiveUp, 0),
			Config.Tackle.DiveWindow + 0.1
		)
	end
	actor.tackle = {
		kind = kind,
		start = t,
		window = if kind == "Carrera" then Config.Tackle.Window else Config.Tackle.DiveWindow,
		dir = look,
		hits = {},
		forceMiss = actor.flags.firstTackleFails == true,
	}
	ctx.Bus.fire("TackleStart", { actor = actor, kind = kind })
end

-- Empujón por contacto: tambaleo del rival más cercano delante.
function Tackle.push(actor)
	local best, bestD = nil, math.huge
	local look = actor.root.CFrame.LookVector
	for _, other in ctx.Actors.inMatch(actor.match) do
		if
			other ~= actor
			and ctx.Actors.rivals(actor, other)
			and not BodyStates.isDown(other.state)
			and not BodyStates.isOut(other.state)
		then
			local d = other.root.Position - actor.root.Position
			if d.Magnitude <= Config.Tackle.PushRange and Geometry.flatAngle(look, d) <= 70 and d.Magnitude < bestD then
				best, bestD = other, d.Magnitude
			end
		end
	end
	if best then
		Tackle.hit(actor, best, "Empujon")
	end
	ctx.Bus.fire("Tackle", { actor = actor, target = best, kind = "Empujon", hit = best ~= nil })
end

-- Aplica el efecto de un placaje que ha alcanzado al objetivo.
function Tackle.hit(actor, target, kind: string)
	local t = now()
	local carries, ballDist, hugs = ballInfo(target)

	-- [U-06] Tanque «Imparable»: no se le puede placar; el placador rebota.
	if ctx.Abilities.unstoppable(target) then
		ctx.Body.stumble(actor, "rebote_imparable", -(target.root.Position - actor.root.Position))
		ctx.Bus.fire("Tackle", { actor = actor, target = target, kind = kind, hit = false, blocked = true })
		return
	end
	-- ¿Doble? Segundo placador distinto (mismo equipo) en < 0,3 s.
	local prev = target.lastTackled
	if kind ~= "Empujon" or prev then
		if
			prev
			and TackleRules.isDouble(prev.t, prev.by and prev.by.id, t, actor.id, Config.Tackle.DoubleWindow)
			and prev.by
			and ctx.Actors.teammates(prev.by, actor)
		then
			kind = "Doble"
		end
	end
	target.lastTackled = { t = t, by = actor }
	-- [Vol. III §2.20] Un placaje a un proyectil en vuelo interrumpe la catapulta: ya no cuenta como técnica.
	if target.flight and not target.flight.landedAt then
		target.flight.interrupted = true
	end

	-- Legalidad (faltas).
	local foul = TackleRules.foulFor(
		kind,
		carries,
		ballDist,
		target.root.CFrame.LookVector,
		target.root.Position - actor.root.Position,
		Config
	)
	if kind == "Doble" then
		foul = nil -- el segundo placador ya entra sobre un jugador placado legalmente
	end
	target.lastTackled.foul = foul ~= nil
	local doubleGap = if prev then t - prev.t else math.huge
	local prevFoul = prev ~= nil and prev.foul == true

	-- Anclado con el balón a una estructura (fila 9): no te pueden mover durante 3 s.
	if HandMatrix.effect(ctx.Grab.comboOf(target)).immovable then
		ctx.Body.stumble(actor, "rebote_ancla", -(target.root.Position - actor.root.Position))
		ctx.Bus.fire("Tackle", { actor = actor, target = target, kind = kind, hit = false, blocked = true })
		return
	end
	-- Muralla: inmune a placajes simples; el placaje doble la rompe.
	if target.wall and kind ~= "Doble" then
		ctx.Body.stumble(actor, "rebote_muralla", -(target.root.Position - actor.root.Position))
		ctx.Bus.fire("Tackle", { actor = actor, target = target, kind = kind, hit = false, blocked = true })
		return
	end
	if kind == "Doble" and target.wall then
		ctx.Chain.breakWall(target, "placaje_doble")
	end

	-- La catapulta se interrumpe con un placaje al lanzador: los dos caen (QA-15).
	local interruptedCatapult = false
	if target.catapultRole == "launcher" then
		ctx.Catapult.interrupt(target, actor)
		interruptedCatapult = true
	end
	-- Un placaje en carrera sobre un eslabón central rompe la cadena (DOC 02 §2.14).
	if TackleRules.breaksChain(kind, target.chain ~= nil and target.chain.role == "centro") then
		ctx.Chain.breakAt(target, "placaje")
	end

	local outcome = TackleRules.outcome(kind, true, hugs, Config)
	local dir = Geometry.flatUnit(target.root.Position - actor.root.Position)
	if interruptedCatapult then
		outcome.target = "fall"
	end
	if outcome.target == "fall" then
		ctx.Body.knockDown(target, {
			reason = "placaje",
			tackleKind = kind,
			by = actor,
			forceDrop = outcome.forceDrop,
			keepHug = not outcome.dropBall,
			impulse = dir * Config.Tackle.KnockSpeed + Vector3.new(0, 12, 0),
		})
	elseif outcome.target == "stumble" then
		ctx.Body.stumble(target, "empujon", dir, actor)
	end

	actor.stats.tackles = (actor.stats.tackles or 0) + 1
	if kind == "Doble" then
		-- [Vol. III §2.20] Cuenta si los dos placan en < 0,3 s, lo derriban y ninguno de los dos placajes es falta.
		local facts = {
			technique = "PlacajeDoble",
			gap = doubleGap,
			knockedDown = outcome.target == "fall",
			anyFoul = prevFoul or foul ~= nil,
		}
		local fa = table.clone(facts) :: any
		fa.actor = actor
		ctx.Bus.fire("TechniqueCandidate", fa)
		if prev and prev.by and prev.by ~= actor then
			local fb = table.clone(facts) :: any
			fb.actor = prev.by
			ctx.Bus.fire("TechniqueCandidate", fb)
		end
	end
	ctx.Bus.fire("Tackle", { actor = actor, target = target, kind = kind, hit = true })
	if foul then
		ctx.Bus.fire("Foul", { actor = actor, kind = foul, position = target.root.Position, target = target })
	end
end

local function endTackle(actor, hitAny: boolean)
	local tk = actor.tackle
	actor.tackle = nil
	local outcome = TackleRules.outcome(tk.kind, hitAny, false, Config)
	if not hitAny then
		actor.stats.missedTackles = (actor.stats.missedTackles or 0) + 1
		ctx.Bus.fire("Tackle", { actor = actor, kind = tk.kind, hit = false })
		if tk.forceMiss then
			actor.flags.firstTackleFails = nil
			ctx.Bus.fire("TutorialTackleFailed", { actor = actor })
		end
	end
	if outcome.tacklerDown then
		ctx.Body.knockDown(actor, { reason = "placaje_propio", minDown = outcome.tacklerDown })
	elseif tk.kind == "Plancha" then
		ctx.Body.knockDown(actor, { reason = "placaje_propio", minDown = Config.Tackle.DiveDown })
	end
end

function Tackle.step(_dt: number)
	local t = now()
	for _, actor in ctx.Actors.all() do
		local tk = actor.tackle
		if not tk or actor.removed then
			continue
		end
		if actor.state == "Caido" then
			actor.tackle = nil
			continue
		end
		local front = actor.root.Position + tk.dir * 1.6
		local radius = Config.Tackle.HitRange * (if tk.kind == "Plancha" then Config.Tackle.DiveRadiusMult else 1)
		if not tk.forceMiss then
			for _, other in ctx.Actors.inMatch(actor.match) do
				if
					other ~= actor
					and not tk.hits[other]
					and ctx.Actors.rivals(actor, other)
					and not BodyStates.isDown(other.state)
					and not BodyStates.isOut(other.state)
					and not other.frozen
				then
					if (other.root.Position - front).Magnitude <= radius then
						tk.hits[other] = true
						Tackle.hit(actor, other, tk.kind)
						if tk.kind == "Carrera" then
							break -- en carrera solo se derriba a uno; la plancha es amplia
						end
					end
				end
			end
		end
		local hitAny = next(tk.hits) ~= nil
		if (tk.kind == "Carrera" and hitAny) or t - tk.start >= tk.window then
			endTackle(actor, hitAny)
		end
	end
end

return Tackle
