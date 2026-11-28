--[[
	Bots — compañeros y rivales artificiales (DOC 04 §4.7; DOC 10 US-06).

	· Se comportan según su posición (Portero-Ancla, Muelle, Corredor).
	· Reacción de 0,6 a 0,25 s según la dificultad; usan técnicas (catapulta, pase de mano a mano,
	  cadena, placaje doble).
	· Llevan un botón cosido como distintivo (lo dibuja el cliente con el atributo IsBot).
	· Usan EXACTAMENTE la misma vía de entrada que los humanos (Intents.botAction): mismas reglas.
	· Evitan faltas: no placan sin balón cerca, no por la espalda en sprint ni sujetan > 1,1 s.
	· Tutorial: dejan marcar al jugador al menos una vez (DOC 05 §5.4).
]]

local Workspace = game:GetService("Workspace")

local Bots = {}

local ctx, Config, Geometry, Catalog, CosmeticRules
local rayParams: RaycastParams
local nameIndex = 0

local NAMES = {
	"Retalito", "Botón", "Dedal", "Ovillo", "Pespunte", "Hilván", "Calcetín", "Borla",
	"Pompón", "Cremallera", "Corchete", "Lentejuela", "Remiendo", "Bies", "Festón", "Ojal",
}

function Bots.init(c)
	ctx = c
	Config = c.Config
	Geometry = require(c.Shared.Util.Geometry)
	Catalog = require(c.Shared.CatalogDefinitions)
	CosmeticRules = require(c.Shared.Logic.CosmeticRules)
	rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
end

local function randomLook(rng)
	-- Los bots visten piezas comunes (nunca exclusivas de logro o pago).
	local eq = table.clone(Catalog.DefaultEquipped)
	local function pick(slot)
		local pool = {}
		for _, it in Catalog.bySlot(slot) do
			if it.rarity == "Comun" or it.rarity == "PocoComun" then
				table.insert(pool, it.itemId)
			end
		end
		if #pool > 0 then
			eq[slot] = pool[rng:NextInteger(1, #pool)]
		end
	end
	pick("cuerpo")
	pick("patron")
	pick("rostro")
	if rng:NextNumber() < 0.6 then
		pick("cabeza")
	else
		eq.cabeza = nil
	end
	return CosmeticRules.encode(eq)
end

function Bots.create(match, team: string, position: string)
	nameIndex += 1
	local rng = Random.new(nameIndex * 7 + #team)
	local name = NAMES[((nameIndex - 1) % #NAMES) + 1]
	local actor = ctx.Actors.create({
		name = name,
		isBot = true,
		team = team,
		position = position,
		cosmetics = randomLook(rng),
	})
	actor.match = match
	local slow, fast = Config.Bots.ReactionSlow, Config.Bots.ReactionFast
	local reaction = slow
	if match and match.mode ~= "Tutorial" and match.mode ~= "Entreno" then
		-- Dificultad según el MMR medio de los humanos del partido.
		local sum, n = 0, 0
		for _, p in match:humans() do
			sum += ctx.PlayerData.mmrOf(p)
			n += 1
		end
		local mmr = if n > 0 then sum / n else Config.League.StartMMR
		local k = math.clamp((mmr - 800) / 600, 0, 1)
		reaction = slow + (fast - slow) * k
	end
	actor.brain = {
		reaction = reaction,
		nextThink = 0,
		goal = nil,
		holdStart = nil,
		catapult = nil,
		rng = rng,
		passive = match and match.mode == "Entreno",
	}
	return actor
end

---------------------------------------------------------------------------
-- Percepción
---------------------------------------------------------------------------
local function lp(match, v: Vector3): Vector3
	return match:localPos(v)
end

local function oppTeam(team)
	return if team == "A" then "B" else "A"
end

local function nearestTo(list, point: Vector3, filter)
	local best, bestD = nil, math.huge
	for _, a in list do
		if not filter or filter(a) then
			local d = (a.root.Position - point).Magnitude
			if d < bestD then
				best, bestD = a, d
			end
		end
	end
	return best, bestD
end

local function press(bot, side: string, down: boolean, hint: Instance?, dir: Vector3?)
	ctx.Intents.botAction(bot, "hand", side, down, hint, dir)
end

local function handFree(bot, side)
	return bot.hands[side].state == "Libre"
end

local function goalCenter(match, team: string): Vector3
	local g = match.arena.goals[team]
	return match:world(Vector3.new(g.x, 0, 0))
end

local function humanTutorialCarrier(match)
	if not match.flags.botsLetScore or match.flags.humanScored then
		return nil
	end
	local ball = match.ball
	if ball.holder and ball.holder.player then
		return ball.holder
	end
	return nil
end

---------------------------------------------------------------------------
-- Decisión (cada `reaction` segundos)
---------------------------------------------------------------------------
local function think(bot, match, t: number)
	local brain = bot.brain
	local ball = match.ball
	local holder = ball.holder
	local team = bot.team
	local opp = oppTeam(team)
	local actors = match:actors()
	local myGoal = goalCenter(match, team)
	local theirGoal = goalCenter(match, opp)
	local pos = bot.root.Position
	local ballPos = ball.part.Position
	local carrying = ctx.Grab.carriedBall(bot) ~= nil
	local letScore = humanTutorialCarrier(match)

	brain.goal = { kind = "idle", point = pos }

	if brain.passive then
		-- Entreno: compañeros que responden a gestos y se colocan, sin presionar.
		brain.goal = { kind = "move", point = match:world(ctx.ArenaBuilder.spawnLocal(team, bot.position, 1)) }
		return
	end

	-- Peligro: salir de la gelatina hacia el campo.
	if bot.zone == "Gelatina" then
		brain.goal = { kind = "move", point = match:world(Vector3.new(lp(match, pos).X, 0, 0)), sprint = true }
		return
	end

	-- Sin faltas: soltar rivales antes de 1,1 s.
	for _, hand in bot.hands do
		if hand.state == "Sujetando" and hand.kind == "Rival" and t - hand.since > Config.Bots.HoldRivalMax then
			press(bot, hand.side, false)
		end
	end

	-- Responder a gestos de humanos del equipo (Lánzame / Cadena / Aquí).
	for _, a in actors do
		if a.player and a.team == team and a.model:GetAttribute("GestureAt") then
			local age = Workspace:GetServerTimeNow() - (a.model:GetAttribute("GestureAt") or 0)
			local g = a.model:GetAttribute("Gesture")
			if age < 2.5 then
				if g == "Lanzame" and bot.position == "Muelle" and not bot.catapultRole and not carrying then
					brain.goal = { kind = "catapult", target = a }
					return
				elseif g == "Aqui" and carrying then
					brain.goal = { kind = "passTo", target = a }
					return
				elseif g == "Cadena" and (bot.root.Position - a.root.Position).Magnitude < 14 and not carrying and bot.position ~= "Ancla" then
					brain.goal = { kind = "link", target = a }
					return
				end
			end
		end
	end

	if carrying then
		local myLp = lp(match, pos)
		if bot.position == "Ancla" and match:isInOwnArea(bot) then
			-- Saque del portero: al compañero más adelantado.
			local mate = nearestTo(actors, theirGoal, function(a)
				return a.team == team and a ~= bot
			end)
			brain.goal = { kind = "passTo", target = mate }
			return
		end
		-- Presión delante → pase.
		local toGoal = Geometry.flatUnit(theirGoal - pos)
		local pressure = false
		for _, a in actors do
			if a.team == opp and not a.frozen then
				local d = a.root.Position - pos
				if d.Magnitude < Config.Bots.PassPressureRange and Geometry.flatAngle(toGoal, d) < 60 then
					pressure = true
				end
			end
		end
		if pressure and brain.rng:NextNumber() < 0.55 then
			local mate = nearestTo(actors, pos, function(a)
				return a.team == team and a ~= bot and a.position ~= "Ancla" and not a.frozen
			end)
			if mate then
				brain.goal = { kind = "passTo", target = mate }
				return
			end
		end
		brain.goal = { kind = "carry", point = theirGoal + Vector3.new(0, 0, brain.rng:NextNumber(-6, 6)), sprint = true, hug = pressure and math.abs(myLp.X - match.arena.goals[opp].x) < 30 }
		return
	end

	if holder and holder.team == team then
		-- Un compañero lleva el balón.
		local dGoal = match:distanceToOpponentGoal(team, holder.root.Position)
		if bot.position == "Muelle" and not holder.flight and dGoal > 18 and dGoal <= Config.Bots.CatapultUseRange + 18 and (holder.root.Position - pos).Magnitude < 22 and not holder.catapultRole then
			brain.goal = { kind = "catapult", target = holder }
			return
		end
		if bot.position == "Ancla" then
			brain.goal = { kind = "move", point = myGoal + Geometry.flatUnit(theirGoal - myGoal) * 6 }
			return
		end
		-- Escolta: delante y a un lado del portador (recibir pases / tortuga).
		local side = if bot.id % 2 == 0 then 1 else -1
		local ahead = holder.root.Position + Geometry.flatUnit(theirGoal - holder.root.Position) * 10 + Vector3.new(0, 0, side * 9)
		brain.goal = { kind = "move", point = ahead, sprint = true }
		return
	end

	if holder and holder.team == opp then
		-- Defensa.
		local hp = holder.root.Position
		if bot.position == "Ancla" then
			local dir = Geometry.flatUnit(hp - myGoal)
			brain.goal = { kind = "move", point = myGoal + dir * 5 }
			if (hp - pos).Magnitude < 11 and match:isInOwnArea(holder) and not letScore then
				brain.goal = { kind = "tackle", target = holder }
			end
			return
		end
		if letScore == holder then
			brain.goal = { kind = "move", point = pos + Geometry.flatUnit(hp - pos) * 2 } -- presión blanda
			return
		end
		brain.goal = { kind = "tackle", target = holder }
		return
	end

	-- Balón libre: el más cercano de cada equipo va a por él.
	local nearestMate = nearestTo(actors, ballPos, function(a)
		return a.team == team and a.position ~= "Ancla" and not a.frozen and a.state ~= "Caido"
	end)
	if nearestMate == bot or (bot.position == "Ancla" and match:inArea(team, lp(match, ballPos))) then
		brain.goal = { kind = "fetch", sprint = true }
		return
	end
	if bot.position == "Ancla" then
		brain.goal = { kind = "move", point = myGoal + Geometry.flatUnit(ballPos - myGoal) * 5 }
		return
	end
	-- Apoyo: entre el balón y la portería rival, abiertos.
	local side = if bot.id % 2 == 0 then 1 else -1
	brain.goal = { kind = "move", point = ballPos:Lerp(theirGoal, 0.35) + Vector3.new(0, 0, side * 12) }
end

---------------------------------------------------------------------------
-- Ejecución (cada tick)
---------------------------------------------------------------------------
local function steer(bot, point: Vector3, sprint: boolean?)
	local pos = bot.root.Position
	local d = Geometry.flat(point - pos)
	if d.Magnitude < 1.5 then
		bot.intent.move = Vector3.zero
		return
	end
	local dir = d.Unit
	-- Evitar estructuras (se ignoran Blanditos y balón).
	local filter = { Workspace:FindFirstChild("TB_Actors") or bot.model }
	if bot.match and bot.match.ball then
		table.insert(filter, bot.match.ball.part)
	end
	rayParams.FilterDescendantsInstances = filter
	local hit = Workspace:Raycast(pos, dir * 6, rayParams)
	if hit and not hit.Instance:GetAttribute("TB_Floor") and not hit.Instance:GetAttribute("TB_Ball") then
		dir = Geometry.rotateY(dir, if bot.id % 2 == 0 then 65 else -65)
	end
	bot.intent.move = dir
	bot.wantSprint = sprint
end

local function ballchaseGrab(bot, ball, wantHug: boolean)
	local reach = (ball.part.Position - bot.root.Position).Magnitude - ball.radius
	if reach < Config.Hands.AssistRange + 1.5 then
		if handFree(bot, "R") then
			press(bot, "R", true, ball.part)
		elseif wantHug and handFree(bot, "L") and ctx.Grab.carriedBall(bot) then
			press(bot, "L", true, ball.part)
		end
	end
end

local function act(bot, match, _dt: number, t: number)
	local goal = bot.brain.goal
	local ball = match.ball
	if not goal then
		bot.intent.move = Vector3.zero
		return
	end
	local kind = goal.kind
	local pos = bot.root.Position

	-- Manos que siguen buscando sin objetivo: soltar el botón tras un momento.
	for _, hand in bot.hands do
		if hand.state == "Buscando" and t - hand.since > 0.6 then
			press(bot, hand.side, false)
		end
	end

	if kind == "move" or kind == "idle" then
		steer(bot, goal.point, goal.sprint)
	elseif kind == "fetch" then
		steer(bot, ball.part.Position, true)
		ballchaseGrab(bot, ball, false)
	elseif kind == "carry" then
		steer(bot, goal.point, true)
		if goal.hug and handFree(bot, "L") and ctx.Grab.carriedBall(bot) and not (match:isInOwnArea(bot) and bot.position ~= "Ancla") then
			press(bot, "L", true, ball.part)
		end
	elseif kind == "passTo" then
		local mate = goal.target
		if not mate or mate.removed then
			bot.brain.goal = nil
			return
		end
		local d = mate.root.Position - pos
		steer(bot, mate.root.Position, false)
		-- Pase de mano a mano si está pegado; si no, lanzar soltando en movimiento.
		if d.Magnitude < 6 and ctx.Grab.carriedBall(bot) then
			local free = if handFree(bot, "L") then "L" elseif handFree(bot, "R") then "R" else nil
			if free then
				press(bot, free, true, mate.model)
				bot.brain.goal = nil
				return
			end
		end
		if ctx.Grab.carriedBall(bot) and d.Magnitude < 40 then
			for _, hand in bot.hands do
				if hand.state == "Sujetando" and hand.kind == "Balon" then
					press(bot, hand.side, false, nil, Geometry.flatUnit(d))
				end
			end
			bot.brain.goal = nil
		end
	elseif kind == "tackle" then
		local target = goal.target
		if not target or target.removed or target.state == "Caido" then
			bot.brain.goal = nil
			return
		end
		local tp = target.root.Position
		local d = tp - pos
		local dist = d.Magnitude
		-- No placar por la espalda en sprint: rodear hasta ponerse delante.
		local targetLook = target.root.CFrame.LookVector
		local fromBehind = Geometry.flatAngle(targetLook, tp - pos) < Config.Tackle.BehindAngleDeg + 10
		if fromBehind and dist < 14 then
			steer(bot, tp + Geometry.flatUnit(targetLook) * 7, true)
		else
			steer(bot, tp + (target.vel or Vector3.zero) * 0.25, true)
		end
		local ball2 = match.ball
		local legal = ball2.holder == target or (ball2.part.Position - tp).Magnitude - ball2.radius <= Config.Tackle.NonCarrierBallMax
		if legal and dist < 5 and ball2.holder == target and ball2.mode == "side" and handFree(bot, "R") then
			press(bot, "R", true, ball2.part) -- robo con una mano
		elseif legal and not fromBehind and (dist < 4 or (dist < Config.Bots.TackleRange * 0.45 and (bot.speed or 0) > Config.Body.SprintSpeed * 0.7)) then
			ctx.Intents.botAction(bot, "tackle")
		end
	elseif kind == "catapult" then
		local target = goal.target
		local brain = bot.brain
		if not target or target.removed or target.state == "Caido" then
			brain.goal = nil
			return
		end
		if bot.catapultRole == "launcher" then
			local s = ctx.Catapult.sessionFor(bot)
			if s then
				local theirGoal = goalCenter(match, oppTeam(bot.team))
				local dir = Geometry.flatUnit(theirGoal - bot.root.Position)
				ctx.Catapult.setAim(bot, dir)
				-- Fracción para alcanzar la portería (alcance balístico a 36°).
				local D = Geometry.flat(theirGoal - bot.root.Position).Magnitude + 3
				local g = Workspace.Gravity
				local v = math.sqrt(D * g / math.sin(math.rad(2 * Config.Catapult.PitchDeg)))
				local frac = math.clamp((v - Config.Catapult.MinSpeed) / (Config.Catapult.MaxSpeed - Config.Catapult.MinSpeed), 0, 1)
				local C = Config.Catapult
				local need = (C.ChargeMin + frac * (C.ChargeMax - C.ChargeMin)) / s.rate
				if os.clock() - s.start >= need then
					press(bot, "L", false)
					brain.goal = nil
				end
			end
			bot.intent.move = Vector3.zero
			return
		end
		local d = (target.root.Position - pos).Magnitude
		steer(bot, target.root.Position, true)
		if d < 7 then
			if handFree(bot, "R") then
				press(bot, "R", true, target.model)
			elseif handFree(bot, "L") then
				press(bot, "L", true, target.model)
			end
		end
	elseif kind == "link" then
		local target = goal.target
		if not target or target.removed then
			bot.brain.goal = nil
			return
		end
		steer(bot, target.root.Position, false)
		if (target.root.Position - pos).Magnitude < 6 and handFree(bot, "R") then
			press(bot, "R", true, target.model)
			bot.brain.goal = { kind = "move", point = target.root.Position }
		end
	end
end

function Bots.step(dt: number)
	local t = os.clock()
	for _, bot in ctx.Actors.all() do
		if not bot.isBot or bot.removed or not bot.match or not bot.model.Parent then
			continue
		end
		local match = bot.match
		if bot.frozen or match.finished then
			bot.intent.move = Vector3.zero
			continue
		end
		if bot.state == "Caido" then
			if t - (bot.downSince or t) > 0.5 then
				ctx.Intents.botAction(bot, "getup")
			end
			bot.intent.move = Vector3.zero
			continue
		end
		local brain = bot.brain
		if t >= brain.nextThink then
			brain.nextThink = t + brain.reaction * (0.8 + brain.rng:NextNumber() * 0.4)
			think(bot, match, t)
		end
		act(bot, match, dt, t)
	end
end

return Bots
