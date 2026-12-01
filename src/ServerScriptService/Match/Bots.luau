--[[
	Bots — jugadores sin mando (DOC 04 §4.15, Vol. II; DOC 06 §6.6 BotDirector; US-06; QA-30) [D-33].

	· IA por utilidad con una pizarra compartida por equipo (Shared/Logic/BotBrain): percepción a 10 Hz,
	  decisión a 10 Hz más el retardo de reacción del nivel, ejecución cada tick.
	· Niveles: Pelusa (0,6 s, ±20°, casi nunca usa técnicas: tutorial y novatos) · Botón (0,45 s, ±12°) ·
	  Hilo (0,35 s, ±7°) · Aguja (0,25 s, ±4°, siempre que conviene). El nivel sale del MMR medio.
	· Usan EXACTAMENTE la misma vía de entrada que los humanos (Intents.botAction): mismas acciones, límites y
	  validaciones. Llevan un botón cosido en el pecho y su nombre empieza por «Bot».
	· No dan ni quitan PL y no cuentan para retos de victoria ni para la liga de clubes.
	· Tutorial: nivel Pelusa; dejan marcar al menos una vez y fallan su primer placaje de forma visible.
	· También toman el control de un jugador ausente (regla 15.1) hasta que vuelve a pulsar algo.
]]

local Workspace = game:GetService("Workspace")

local Bots = {}

local ctx, Config, Geometry, Catalog, CosmeticRules, BotBrain, MatchmakingLogic
local AppearanceRules -- [U-14]
local rayParams: RaycastParams
local nameIndex = 0

local NAMES = {
	"Retalito",
	"Botón",
	"Dedal",
	"Ovillo",
	"Pespunte",
	"Hilván",
	"Calcetín",
	"Borla",
	"Pompón",
	"Cremallera",
	"Corchete",
	"Lentejuela",
	"Remiendo",
	"Bies",
	"Festón",
	"Ojal",
}

function Bots.init(c)
	ctx = c
	Config = c.Config
	Geometry = require(c.Shared.Util.Geometry)
	Catalog = require(c.Shared.CatalogDefinitions)
	CosmeticRules = require(c.Shared.Logic.CosmeticRules)
	AppearanceRules = require(c.Shared.Logic.AppearanceRules)
	BotBrain = require(c.Shared.Logic.BotBrain)
	MatchmakingLogic = require(c.Shared.Logic.MatchmakingLogic)
	rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
end

local function randomLook(rng)
	-- Los bots visten piezas comunes (nunca exclusivas de logro o pago).
	local eq = table.clone(Catalog.DefaultEquipped)
	local function pick(slot)
		local pool = {}
		for _, it in Catalog.bySlot(slot) do
			if it.initial and (it.rarity == "Comun" or it.rarity == "PocoComun") and it.acquisition.kind ~= "pase" then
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

-- Nivel del bot (§4.15): según el MMR medio del partido; novatos y tutorial contra Pelusa.
local function levelFor(match): string
	if not match or match.mode == "Tutorial" or match.mode == "Entreno" then
		return "Pelusa"
	end
	local sum, n, minMatches = 0, 0, math.huge
	for _, p in match:humans() do
		sum += ctx.PlayerData.mmrOf(p)
		n += 1
		minMatches = math.min(minMatches, ctx.PlayerData.matchesOf(p))
	end
	local mmr = if n > 0 then sum / n else Config.League.StartMMR
	return MatchmakingLogic.botLevel(mmr, if n > 0 then minMatches else 0, match.mode, Config)
end
Bots.levelFor = levelFor

function Bots.create(match, team: string, position: string)
	nameIndex += 1
	local rng = Random.new(nameIndex * 7 + #team)
	local name = Config.Bots.NamePrefix .. " " .. NAMES[((nameIndex - 1) % #NAMES) + 1]
	local actor = ctx.Actors.create({
		name = name,
		isBot = true,
		team = team,
		position = position,
		cosmetics = randomLook(rng),
		-- [U-14] Con `moldes_activos` encendido cada bot lleva un molde al azar; apagado, el Blandito clásico.
		mold = AppearanceRules.botMold(rng:NextNumber(), ctx.Cosmetics ~= nil and ctx.Cosmetics.moldsOn(), Config),
	})
	actor.match = match
	local level = levelFor(match)
	local L = Config.Bots.Levels[level]
	actor.model:SetAttribute("BotLevel", level)
	actor.brain = {
		level = level,
		reaction = L.reaction,
		aimError = L.aimErrorDeg,
		technique = L.techniqueUse,
		nextThink = 0,
		nextDecision = nil,
		pending = nil,
		goal = nil,
		rng = rng,
		passive = match and match.mode == "Entreno",
	}
	if match and match.flags and match.flags.tutorial then
		actor.flags.firstTackleFails = Config.Bots.TutorialMissFirstTackle -- falla su primer placaje, a la vista
	end
	return actor
end

-- Cerebro para un humano ausente (regla 15.1).
local function ensureBrain(actor)
	if not actor.brain then
		local L = Config.Bots.Levels.Boton
		actor.brain = {
			level = "Boton",
			reaction = L.reaction,
			aimError = L.aimErrorDeg,
			technique = L.techniqueUse,
			nextThink = 0,
			rng = Random.new(actor.id * 31),
		}
	end
	return actor.brain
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
-- Percepción → vista para BotBrain (coordenadas locales del campo)
---------------------------------------------------------------------------
local function snapshot(match, a)
	local ball = match.ball
	return {
		id = a.id,
		team = a.team,
		position = a.position,
		pos = lp(match, a.root.Position),
		look = a.root.CFrame.LookVector,
		carrying = ball.holder == a,
		down = a.state == "Caido" or a.state == "Levantandose" or a.state == "Arrastrado" or a.state == "Expulsado",
		charging = a.model:GetAttribute("CatapultPhase") == "Carga",
	}
end

local function buildView(bot, match)
	local ball = match.ball
	local team = bot.team
	local opp = oppTeam(team)
	local mates, rivals = {}, {}
	for _, a in match:actors() do
		if a ~= bot then
			table.insert(if a.team == team then mates else rivals, snapshot(match, a))
		end
	end
	local me = snapshot(match, bot)
	me.catapult = bot.catapultRole
	me.stamina = bot.stamina
	local ballLp = lp(match, ball.part.Position)
	local board = match.boards and match.boards[team]
	local letScore = humanTutorialCarrier(match)
	return {
		me = me,
		ball = { pos = ballLp, holder = if ball.holder then { id = ball.holder.id, team = ball.holder.team } else nil },
		mates = mates,
		rivals = rivals,
		myGoal = Vector3.new(match.arena.goals[team].x, 0, 0),
		theirGoal = Vector3.new(match.arena.goals[opp].x, 0, 0),
		inOwnArea = match:isInOwnArea(bot),
		ballInOwnArea = match:inArea(team, ballLp),
		chaserId = board and board.chaserId,
		letScoreId = letScore and letScore.id or nil,
		technique = bot.brain.technique,
		roll = bot.brain.rng:NextNumber(),
	}
end

-- Pizarra por equipo (§4.15): un único perseguidor del balón suelto.
local function updateBoards(match)
	match.boards = match.boards or {}
	local ballLp = lp(match, match.ball.part.Position)
	for _, team in { "A", "B" } do
		local list = {}
		for _, a in match:actors() do
			if a.team == team then
				table.insert(list, snapshot(match, a))
			end
		end
		match.boards[team] = { chaserId = BotBrain.chaser(list, ballLp) }
	end
end

local function findActor(match, id)
	for _, a in match:actors() do
		if a.id == id then
			return a
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Decisión: gestos de los humanos del equipo primero; si no, utilidad
---------------------------------------------------------------------------
local function think(bot, match, t: number)
	local brain = bot.brain
	if brain.passive then
		-- Entreno: compañeros que responden a gestos y se colocan, sin presionar.
		brain.goal = { kind = "move", point = match:world(ctx.ArenaBuilder.spawnLocal(bot.team, bot.position, 1)) }
		return
	end
	-- Sin faltas: soltar rivales antes de 1,1 s.
	for _, hand in bot.hands do
		if hand.state == "Sujetando" and hand.kind == "Rival" and t - hand.since > Config.Bots.HoldRivalMax then
			press(bot, hand.side, false)
		end
	end
	local carrying = ctx.Grab.carriedBall(bot) ~= nil
	-- Gestos de humanos del equipo (Lánzame / Cadena / Aquí).
	for _, a in match:actors() do
		if a.player and a.team == bot.team and a.model:GetAttribute("GestureAt") then
			local age = Workspace:GetServerTimeNow() - (a.model:GetAttribute("GestureAt") or 0)
			local g = a.model:GetAttribute("Gesture")
			if age < 2.5 then
				if g == "Lanzame" and bot.position == "Muelle" and not bot.catapultRole and not carrying then
					brain.goal = { kind = "catapult", actor = a }
					return
				elseif g == "Aqui" and carrying then
					brain.goal = { kind = "pass", actor = a }
					return
				elseif
					g == "Cadena"
					and (bot.root.Position - a.root.Position).Magnitude < 14
					and not carrying
					and bot.position ~= "Ancla"
				then
					brain.goal = { kind = "reach", actor = a }
					return
				end
			end
		end
	end
	-- Sin faltas (§4.15): salir del área antes de los 3 s de la regla 12 (un defensor que no es el portero).
	if not bot.catapultRole then
		local g = match.arena.goals[bot.team]
		local exit = BotBrain.leaveOwnArea(
			bot.position,
			match.areaTime[bot] or 0,
			match:localPos(bot.root.Position),
			g.x,
			g.dir,
			Config
		)
		if exit then
			brain.goal = { kind = "move", point = exit, sprint = true }
			return
		end
	end
	local goal = BotBrain.decide(buildView(bot, match), Config)
	if goal.target then
		goal.actor = findActor(match, goal.target)
	end
	brain.goal = goal
end

---------------------------------------------------------------------------
-- Ejecución (cada tick)
---------------------------------------------------------------------------
local function steer(bot, point: Vector3, sprint: boolean?)
	local pos = bot.root.Position
	local d = Geometry.flat(point - pos)
	if d.Magnitude < 1.5 then
		bot.intent.move = Vector3.zero
		bot.intent.sprint = false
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
	bot.intent.sprint = sprint == true and bot.stamina > 30
end

local function ballchaseGrab(bot, ball, wantHug: boolean)
	local reach = (ball.part.Position - bot.root.Position).Magnitude - ball.radius
	if reach < Config.Hands.AssistReach + 1 then
		if handFree(bot, "R") then
			press(bot, "R", true, ball.part)
		elseif wantHug and handFree(bot, "L") and ctx.Grab.carriedBall(bot) then
			press(bot, "L", true, ball.part)
		end
	end
end

-- Lanzar (E-07): mantener el tiempo de carga y soltar con la dirección (con el error del nivel).
local function throwTo(bot, dirWorld: Vector3, charge: number, pitch: number?)
	local brain = bot.brain
	if brain.throwing then
		return
	end
	brain.throwing = true
	ctx.Intents.botAction(bot, "throw", true)
	local aim = BotBrain.aim(Geometry.flatUnit(dirWorld), brain.aimError, brain.rng:NextNumber() * 2 - 1)
	task.delay(charge, function()
		brain.throwing = false
		if not bot.removed then
			ctx.Intents.botAction(bot, "throw", false, aim, pitch)
		end
	end)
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
	local target = goal.actor

	-- Manos que siguen buscando sin objetivo: soltar el botón tras un momento.
	for _, hand in bot.hands do
		if hand.state == "Buscando" and t - hand.since > 0.8 and kind ~= "reach" then
			press(bot, hand.side, false)
		end
	end

	if kind == "move" then
		steer(bot, match:world(goal.point), goal.sprint)
	elseif kind == "fetch" then
		steer(bot, ball.part.Position, true)
		ballchaseGrab(bot, ball, false)
	elseif kind == "carry" then
		steer(bot, match:world(goal.point), goal.sprint)
		if
			goal.hug
			and handFree(bot, "L")
			and ctx.Grab.carriedBall(bot)
			and not (match:isInOwnArea(bot) and bot.position ~= "Ancla")
		then
			press(bot, "L", true, ball.part)
		end
	elseif kind == "pass" or kind == "handPass" then
		if not target or target.removed then
			bot.brain.goal = nil
			return
		end
		local d = target.root.Position - pos
		steer(bot, target.root.Position, false)
		if not ctx.Grab.carriedBall(bot) then
			bot.brain.goal = nil
			return
		end
		if kind == "handPass" and d.Magnitude < Config.Hands.HandPassMaxDistance + 2.5 then
			local free = if handFree(bot, "L") then "L" elseif handFree(bot, "R") then "R" else nil
			if free then
				press(bot, free, true, target.model)
				bot.brain.goal = nil
				return
			end
		end
		if d.Magnitude <= Config.Hands.PassRangeMax then
			throwTo(bot, d, BotBrain.passCharge(d.Magnitude, Config), nil)
			bot.brain.goal = nil
		end
	elseif kind == "tackle" then
		if not target or target.removed then
			bot.brain.goal = nil
			return
		end
		local tp = target.root.Position
		local d = tp - pos
		local dist = d.Magnitude
		local view = snapshot(match, target)
		local running = (bot.speed or 0) >= Config.Body.SprintSpeed * Config.Tackle.SprintFracRequired
		local legal = BotBrain.legalTackle(view, lp(match, ball.part.Position), lp(match, pos), running, Config)
		if not legal and not view.carrying then
			-- Rodear hasta ponerse delante (nunca por la espalda a quien no lleva el balón).
			steer(bot, tp + Geometry.flatUnit(target.root.CFrame.LookVector) * 7, true)
			return
		end
		steer(bot, tp + (target.vel or Vector3.zero) * 0.25, true)
		if dist < 5 and ball.holder == target and ball.mode == "side" and handFree(bot, "R") then
			press(bot, "R", true, ball.part) -- robo con una mano (jugada 13)
		elseif legal and (dist < 4 or (dist < Config.Bots.CorredorTackleRange * 0.5 and running)) then
			ctx.Intents.botAction(bot, "tackle")
		end
	elseif kind == "catapult" then
		if not target or target.removed or target.state == "Caido" then
			bot.brain.goal = nil
			return
		end
		local d = (target.root.Position - pos).Magnitude
		steer(bot, target.root.Position, true)
		if d < 6 then
			if handFree(bot, "R") then
				press(bot, "R", true, target.model)
			elseif handFree(bot, "L") then
				press(bot, "L", true, target.model)
			end
		end
	elseif kind == "launch" then
		bot.intent.move = Vector3.zero
		local s = ctx.Catapult.sessionFor(bot)
		if s and not bot.brain.throwing and os.clock() - s.start >= Config.Catapult.CancelWindow then
			local theirGoal = goalCenter(match, oppTeam(bot.team))
			local range = Geometry.flat(theirGoal - bot.root.Position).Magnitude + 2
			throwTo(
				bot,
				theirGoal - bot.root.Position,
				BotBrain.catapultCharge(range, bot.position, s.rate, Config),
				45
			)
		end
	elseif kind == "ride" then
		bot.intent.move = Vector3.zero
	elseif kind == "reach" then
		if not target or target.removed then
			bot.brain.goal = nil
			return
		end
		steer(bot, target.root.Position, false)
		if (target.root.Position - pos).Magnitude < Config.Hands.ReachOutRange and handFree(bot, "R") then
			press(bot, "R", true, target.model) -- mano tendida (D-20)
		end
	elseif kind == "hangBar" then
		-- Portero colgado del larguero (jugada 7).
		local g = goalCenter(match, bot.team)
		steer(bot, g + Vector3.new(-match.arena.goals[bot.team].dir * 1.5, 0, 0), true)
		if (g - pos).Magnitude < 5 and handFree(bot, "R") then
			ctx.Intents.botAction(bot, "jump")
			press(bot, "R", true, nil)
		end
	end
end

function Bots.step(dt: number)
	local t = os.clock()
	local seen = {}
	for _, bot in ctx.Actors.all() do
		local driven = bot.isBot or bot.botControl
		if not driven or bot.removed or not bot.match or not bot.model.Parent then
			continue
		end
		local match = bot.match
		if not seen[match] then
			seen[match] = true
			updateBoards(match)
		end
		if bot.frozen or match.finished or bot.state == "Expulsado" then
			bot.intent.move = Vector3.zero
			continue
		end
		if bot.state == "Caido" or bot.state == "Arrastrado" then
			if t - (bot.downSince or t) > 0.5 then
				ctx.Intents.botAction(bot, "getup")
			end
			bot.intent.move = Vector3.zero
			continue
		end
		local brain = ensureBrain(bot)
		-- Percepción y decisión a 10 Hz; la decisión se aplica tras el retardo de reacción del nivel.
		if t >= brain.nextThink then
			brain.nextThink = t + 1 / Config.Bots.DecisionHz
			if not brain.pendingAt then
				brain.pendingAt = t + brain.reaction * (0.85 + brain.rng:NextNumber() * 0.3)
			end
		end
		if brain.pendingAt and t >= brain.pendingAt then
			brain.pendingAt = nil
			think(bot, match, t)
		end
		act(bot, match, dt, t)
		-- [Vol. III §5.18 T-09] Tutorial: si el jugador no placa en 40 s, el bot rival le lleva el balón.
		local target = match.flags and match.flags.botBringsBall
		if target and not target.removed and bot.team ~= target.team and ctx.Grab.carriedBall(bot) then
			local d = target.root.Position - bot.root.Position
			bot.intent.move = Vector3.new(d.X, 0, d.Z).Unit
			bot.intent.sprint = false
		end
	end
end

return Bots
