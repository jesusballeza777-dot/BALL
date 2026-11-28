--[[
	Match — un partido 4v4 de 5 minutos (DOC 04, DOC 06 §6.2 diagrama de MatchState).

	Solo el servidor transiciona (contrato MatchState). Estados:
	Lobby → Emparejando → Presentacion → Saque → EnJuego → {Falta | Descanso | Gol → Repeticion} → Saque …
	EnJuego (empate a 5:00) → GolDeOro → (Penaltis) → Final → Resultados → Lobby.

	Reglamento (DOC 04 §4.2): mitades de 2:30; el reloj se detiene en goles y faltas hasta 30 s;
	saque desde el centro con los equipos a 8 m; gol 1, Trapogol 2; faltas → tiro libre a 10 m;
	3 faltas = 20 s de banquillo; empate → gol de oro 60 s y luego tiros 1v1;
	desconexión → bot en 5 s y vuelta en 60 s. Ritmo (§4.4): descanso 10 s, minuto de oro 4:30–5:00,
	después del partido ≤ 25 s con repetición de 10 s, resultados y revancha.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Match = {}
Match.__index = Match

local ctx, Config, Geometry, MSM, MatchClock, FoulRules, CatapultLogic, Scoring, CommentaryDirector, CommentaryLines, MatchmakingLogic

local matchesFolder: Folder

-- Puestos de la plantilla (DOC 04 §4.1); se toma de Config.Positions.RotationOrder en init.
local SLOT_ORDER = { "Ancla", "Muelle", "Corredor", "Corredor" }
Match.SlotOrder = SLOT_ORDER

function Match.init(c)
	ctx = c
	Config = c.Config
	Geometry = require(c.Shared.Util.Geometry)
	MSM = require(c.Shared.Logic.MatchStateMachine)
	MatchClock = require(c.Shared.Logic.MatchClock)
	FoulRules = require(c.Shared.Logic.FoulRules)
	CatapultLogic = require(c.Shared.Logic.CatapultLogic)
	Scoring = require(c.Shared.Logic.Scoring)
	CommentaryDirector = require(c.Shared.Logic.CommentaryDirector)
	CommentaryLines = require(c.Shared.Content.CommentaryLines)
	MatchmakingLogic = require(c.Shared.Logic.MatchmakingLogic)
	SLOT_ORDER = table.clone(Config.Positions.RotationOrder)
	Match.SlotOrder = SLOT_ORDER
	matchesFolder = Instance.new("Folder")
	matchesFolder.Name = "TB_Matches"
	matchesFolder.Parent = ReplicatedStorage
end

local function now()
	return os.clock()
end


--[[
	opts = {
	  id, mode, stadium, origin,
	  teams = { A = {Player...}, B = {Player...} },  -- humanos
	  flags = { tutorial = true, botsLetScore = true, ... },
	  halfDuration?, halftime?, onFinished?(match)
	}
]]
function Match.new(opts)
	local self = setmetatable({}, Match)
	self.id = opts.id
	self.mode = opts.mode
	self.stadium = opts.stadium
	self.origin = opts.origin
	self.flags = opts.flags or {}
	self.onFinished = opts.onFinished
	self.halfDuration = opts.halfDuration or Config.Match.HalfDuration
	self.halftime = opts.halftime or Config.Match.HalftimeDuration
	self.ranked = opts.mode == "Ranked"

	self.arena = ctx.ArenaBuilder.build(self.stadium, self.origin, self.id)
	self.grabbables = self.arena.grabbables
	self.ball = ctx.Ball.new(self, self.arena.model, self.origin + Vector3.new(0, Config.Ball.Diameter / 2 + 1, 0))

	self.sm = MSM.new("Lobby")
	self.clock = MatchClock.new(self.halfDuration, Config.Match.StoppageCap, self.halfDuration * 2 - 30)
	self.fouls = FoulRules.new(Config)
	self.score = { A = 0, B = 0 }
	self.maxDeficit = { A = 0, B = 0 }
	self.slots = { A = {}, B = {} }
	self.votes = {}
	self.goalsLog = {}
	self.areaTime = {}
	self.restartKind = "half"
	self.kickoffTeam = if math.random() < 0.5 then "A" else "B"
	self.half = 1
	self.startedAt = now()
	self.playStartedAt = nil
	self.lastHazard = 0
	self.hazardIndex = 0
	self.picks = {}
	self.finished = false
	self.gestureCooldown = {}

	local folder = Instance.new("Folder")
	folder.Name = self.id
	folder:SetAttribute("State", "Lobby")
	folder:SetAttribute("StateAt", Workspace:GetServerTimeNow())
	folder:SetAttribute("Clock", 0)
	folder:SetAttribute("Half", 1)
	folder:SetAttribute("ScoreA", 0)
	folder:SetAttribute("ScoreB", 0)
	folder:SetAttribute("Stadium", self.stadium)
	folder:SetAttribute("Mode", self.mode)
	folder:SetAttribute("Origin", self.origin)
	folder:SetAttribute("GoldenMinute", false)
	folder:SetAttribute("HalfDuration", self.halfDuration)
	folder:SetAttribute("NoClock", self.mode == "Entreno")
	local ballRef = Instance.new("ObjectValue")
	ballRef.Name = "Ball"
	ballRef.Value = self.ball.part
	ballRef.Parent = folder
	local arenaRef = Instance.new("ObjectValue")
	arenaRef.Name = "Arena"
	arenaRef.Value = self.arena.model
	arenaRef.Parent = folder
	folder.Parent = matchesFolder
	self.folder = folder

	-- Comentaristas: evitar líneas usadas por estos jugadores en sus 2 partidos anteriores.
	local recent = {}
	for _, team in { "A", "B" } do
		for _, p in opts.teams[team] or {} do
			for _, id in ctx.PlayerData.recentCommentary(p) do
				table.insert(recent, id)
			end
		end
	end
	self.commentary = CommentaryDirector.new(Config, CommentaryLines.ByCategory, recent, math.floor(os.clock() * 1000) % 100000)
	self.lastCommentAt = now()

	self.sm:onChange(function(from, to)
		folder:SetAttribute("State", to)
		folder:SetAttribute("StateAt", Workspace:GetServerTimeNow())
		self:broadcast("state", { from = from, to = to })
	end)

	-- Plantillas: humanos y bots por equipo.
	for _, team in { "A", "B" } do
		local humans = opts.teams[team] or {}
		for i = 1, Config.Match.TeamSize do
			local slot = { team = team, index = i, position = SLOT_ORDER[i], player = humans[i], userId = humans[i] and humans[i].UserId or nil, actor = nil }
			table.insert(self.slots[team], slot)
		end
	end
	self:assignPreferredPositions()
	return self
end

---------------------------------------------------------------------------
-- Utilidades geométricas
---------------------------------------------------------------------------
function Match:localPos(world: Vector3): Vector3
	return world - self.origin
end

function Match:world(lp: Vector3): Vector3
	return self.origin + lp
end

function Match:inArea(team: string, lp: Vector3): boolean
	local F = Config.Field
	local gx = self.arena.goals[team].x
	local dir = self.arena.goals[team].dir
	local depth = (gx - lp.X) * dir -- distancia hacia dentro del campo desde la línea de gol
	return depth >= -1 and depth <= F.AreaDepth and math.abs(lp.Z) <= F.AreaWidth / 2
end

function Match:isInOwnArea(actor): boolean
	if not actor.team then
		return false
	end
	return self:inArea(actor.team, self:localPos(actor.root.Position))
end

function Match:distanceToOpponentGoal(team: string?, world: Vector3): number
	if not team then
		return math.huge
	end
	local opp = if team == "A" then "B" else "A"
	local lp = self:localPos(world)
	return math.abs(self.arena.goals[opp].x - lp.X)
end

function Match:matAt(world: Vector3)
	for _, m in self.arena.mats do
		local d = world - m.center
		if math.abs(d.X) <= m.size.X / 2 + 1 and math.abs(d.Z) <= m.size.Z / 2 + 1 and d.Y <= 4.5 and d.Y > -1 then
			return m
		end
	end
	return nil
end

function Match:actors()
	local out = {}
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.actor and not slot.actor.removed then
				table.insert(out, slot.actor)
			end
		end
	end
	return out
end

function Match:humans(): { Player }
	local out = {}
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.player and slot.player.Parent == Players then
				table.insert(out, slot.player)
			end
		end
	end
	return out
end

function Match:slotOfActor(actor)
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.actor == actor then
				return slot
			end
		end
	end
	return nil
end

function Match:broadcast(kind: string, payload: any)
	local remote = ctx.Net.get("MatchEvent")
	for _, p in self:humans() do
		remote:FireClient(p, kind, payload, self.id)
	end
end

function Match:sendTo(player: Player, kind: string, payload: any)
	ctx.Net.get("MatchEvent"):FireClient(player, kind, payload, self.id)
end

local function opposite(team: string): string
	return if team == "A" then "B" else "A"
end
Match.opposite = opposite

---------------------------------------------------------------------------
-- Comentaristas
---------------------------------------------------------------------------
function Match:comment(category: string)
	local line = self.commentary:offer(category, now())
	if line then
		self.lastCommentAt = now()
		self:broadcast("comment", { id = line.id, speaker = line.speaker })
	end
end

---------------------------------------------------------------------------
-- Plantillas, posiciones y aparición
---------------------------------------------------------------------------
function Match:assignPreferredPositions()
	for _, team in { "A", "B" } do
		local slots = self.slots[team]
		-- Humanos primero en los puestos que prefieren (ajuste de perfil), luego el resto.
		local humans, positions = {}, {}
		for _, s in slots do
			if s.player then
				table.insert(humans, s.player)
			end
		end
		local free = table.clone(SLOT_ORDER)
		for _, p in humans do
			local pref = ctx.PlayerData.preferredPosition(p)
			local idx = pref and table.find(free, pref)
			if idx then
				positions[p] = table.remove(free, idx)
			end
		end
		for _, p in humans do
			if not positions[p] then
				positions[p] = table.remove(free, if table.find(free, "Corredor") then table.find(free, "Corredor") else 1)
			end
		end
		local i = 1
		for _, s in slots do
			if s.player then
				s.position = positions[s.player]
			else
				s.position = free[i] or "Corredor"
				i += 1
			end
		end
	end
end

function Match:spawnSlot(slot)
	local team = slot.team
	local actor
	if slot.player and slot.player.Parent == Players then
		actor = ctx.Lobby.takeActor(slot.player)
		if not actor then
			actor = ctx.Lobby.createPlayerActor(slot.player)
		end
	else
		actor = ctx.Bots.create(self, team, slot.position)
		slot.player = nil
	end
	slot.actor = actor
	actor.match = self
	actor.team = team
	actor.position = slot.position
	actor.frozen = true
	actor.stats = {}
	ctx.Actors.setAttr(actor, "Team", team)
	ctx.Actors.setAttr(actor, "Position", slot.position)
	ctx.Actors.setAttr(actor, "MatchId", self.id)
	if actor.player then
		actor.player:SetAttribute("MatchId", self.id)
		actor.player:SetAttribute("Team", team)
	end
	return actor
end

function Match:placeAtKickoff()
	local idxByTeam = { A = 0, B = 0 }
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			local a = slot.actor
			if a and not a.removed and not self.fouls:isInSinBin(a.id, now()) then
				local idx = 1
				if slot.position == "Corredor" then
					idxByTeam[team] += 1
					idx = idxByTeam[team]
				end
				local lp = ctx.ArenaBuilder.spawnLocal(team, slot.position, idx)
				local face = if team == "A" then Vector3.new(1, 0, 0) else Vector3.new(-1, 0, 0)
				local pos = self:world(lp)
				if a.model.Parent then
					ctx.Actors.teleport(a, CFrame.lookAt(pos, pos + face))
				else
					ctx.Actors.spawn(a, CFrame.lookAt(pos, pos + face))
				end
				ctx.Body.forceUpright(a)
				a.stamina = Config.Body.Stamina.Max
			end
		end
	end
	ctx.Ball.place(self.ball, self:world(Vector3.new(0, Config.Ball.Diameter / 2 + 0.5, 0)))
	self.ball.lastTouch = nil
	self.ball.thrownBy = nil
end

function Match:freezeAll(frozen: boolean)
	for _, a in self:actors() do
		if not self.fouls:isInSinBin(a.id, now()) then
			a.frozen = frozen
			ctx.Actors.setAttr(a, "Frozen", frozen)
		end
	end
end

function Match:pickPosition(actor, position: string)
	if self.sm.state ~= "Presentacion" then
		return
	end
	local slot = self:slotOfActor(actor)
	if not slot then
		return
	end
	-- Intercambio con el compañero que tenga ese puesto (si es bot, cede siempre).
	if slot.position == position then
		return
	end
	for _, other in self.slots[slot.team] do
		if other ~= slot and other.position == position then
			if other.player and self.picks[other] then
				return -- otro humano ya lo eligió
			end
			other.position, slot.position = slot.position, position
			self.picks[slot] = true
			for _, s in { slot, other } do
				if s.actor then
					s.actor.position = s.position
					ctx.Actors.setAttr(s.actor, "Position", s.position)
				end
			end
			ctx.PlayerData.setPreferredPosition(actor.player, position)
			self:broadcast("positions", self:positionsPayload())
			return
		end
	end
end

function Match:positionsPayload()
	local out = {}
	for _, team in { "A", "B" } do
		for _, s in self.slots[team] do
			if s.actor then
				table.insert(out, { id = s.actor.id, team = team, position = s.position, name = s.actor.name, isBot = s.actor.isBot })
			end
		end
	end
	return out
end

-- Rotación en el descanso (DOC 04 §4.1): cada jugador pasa al siguiente puesto de la plantilla.
function Match:rotatePositions()
	for _, team in { "A", "B" } do
		local slots = self.slots[team]
		local n = #slots
		local positions = {}
		for i, s in slots do
			positions[i] = s.position
		end
		for i, s in slots do
			s.position = positions[(i % n) + 1]
			if s.actor then
				s.actor.position = s.position
				ctx.Actors.setAttr(s.actor, "Position", s.position)
			end
		end
	end
	self:broadcast("positions", self:positionsPayload())
end

---------------------------------------------------------------------------
-- Flujo del partido
---------------------------------------------------------------------------
function Match:begin()
	local t = now()
	self.sm:transition("Emparejando", t)
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			self:spawnSlot(slot)
		end
	end
	self:placeAtKickoff()
	self:freezeAll(true)
	self.sm:transition("Presentacion", t)
	self:broadcast("presentation", { cards = self:presentationCards(), positions = self:positionsPayload(), duration = Config.Match.PresentationDuration })
	ctx.Bus.fire("MatchStart", { match = self })
end

function Match:presentationCards()
	local cards = {}
	for _, a in self:actors() do
		local card = if a.player then ctx.PlayerData.profileCard(a.player) else { title = "Bot de trapo", badges = {}, favorite = "" }
		card.id = a.id
		card.name = a.name
		card.team = a.team
		card.isBot = a.isBot
		table.insert(cards, card)
	end
	return cards
end

function Match:startKickoff(kind: string, team: string?)
	self.restartKind = kind
	if kind ~= "freekick" then
		self:placeAtKickoff()
		self.kickoffTeam = team or self.kickoffTeam
	end
	self:freezeAll(true)
	self.ball.dead = false
	self.ball.part.Anchored = false
	self:broadcast("kickoff", { kind = kind, team = self.kickoffTeam, countdown = if kind == "freekick" then 1.2 else Config.Match.KickoffCountdown })
end

function Match:transition(to: string, data: any?)
	return self.sm:transition(to, now(), data)
end

function Match:onGoal(defendingTeam: string)
	local t = now()
	local ball = self.ball
	local scoringTeam = opposite(defendingTeam)
	local scorer = ball.holder
	if not scorer and ball.lastTouch and t - ball.lastTouchAt < 8 then
		scorer = ball.lastTouch
	end
	local ownGoal = scorer ~= nil and scorer.team == defendingTeam
	local flight = scorer and ctx.Catapult.flightFor(scorer)
	local trapogol = not ownGoal and flight ~= nil and CatapultLogic.isTrapogol(flight, scoringTeam, t, Config)
	if flight and trapogol then
		flight.scored = true
	end
	local points = Scoring.goalPoints(trapogol, Config)
	self.score[scoringTeam] += points
	self.folder:SetAttribute("Score" .. scoringTeam, self.score[scoringTeam])
	local deficit = self.score[scoringTeam] - self.score[defendingTeam]
	self.maxDeficit[defendingTeam] = math.max(self.maxDeficit[defendingTeam], deficit)

	if scorer then
		if ownGoal then
			scorer.stats.ownGoals = (scorer.stats.ownGoals or 0) + 1
		else
			scorer.stats.goals = (scorer.stats.goals or 0) + 1
			if trapogol then
				scorer.stats.trapogoles = (scorer.stats.trapogoles or 0) + 1
			end
		end
	end
	local entry = {
		t = Workspace:GetServerTimeNow(),
		team = scoringTeam,
		scorerId = scorer and scorer.id or 0,
		scorerName = scorer and scorer.name or "",
		trapogol = trapogol,
		ownGoal = ownGoal,
		points = points,
		level = if flight then CatapultLogic.level(flight) else nil,
		clock = self.clock.elapsed,
	}
	table.insert(self.goalsLog, entry)
	ctx.Ball.setDead(ball, true)
	self:freezeAll(true)
	self:broadcast("goal", entry)
	ctx.Bus.fire("Goal", { match = self, scorer = scorer, team = scoringTeam, trapogol = trapogol, ownGoal = ownGoal, flight = flight })
	if trapogol then
		self:comment("Trapogol")
	elseif ownGoal then
		self:comment("GolPropia")
	elseif self.sm.state == "GolDeOro" then
		self:comment("GolDeOro")
	else
		self:comment("Gol")
	end
	return scoringTeam
end

function Match:onFoul(actor, kind: string, position: Vector3?)
	local state = self.sm.state
	if self.mode == "Entreno" then
		self:broadcast("notice", { key = "falta_" .. kind })
		return
	end
	if state ~= "EnJuego" and state ~= "GolDeOro" then
		return
	end
	local t = now()
	local entry = self.fouls:record(t, actor.id, actor.team, kind, position)
	actor.stats.fouls = (actor.stats.fouls or 0) + 1
	self:broadcast("foul", { kind = kind, offenderId = actor.id, offenderName = actor.name, team = actor.team, awardedTo = entry.awardedTo, sinBin = entry.sinBin, count = entry.count })
	self:comment(if entry.sinBin then "Expulsion" else "Falta")
	if entry.sinBin then
		self:sendToBench(actor)
	end
	self.pendingFreeKick = { team = entry.awardedTo, position = position or actor.root.Position }
	self:freezeAll(true)
	if state == "EnJuego" then
		self:transition("Falta")
	else
		self.goldenFoulAt = t -- el gol de oro gestiona su propio tiro libre
	end
end

function Match:sendToBench(actor)
	ctx.Grab.releaseAll(actor, { silent = true })
	ctx.Body.forceUpright(actor)
	local slotIdx = if actor.team == "A" then -1 else 1
	local pos = self.arena.bench + Vector3.new(slotIdx * (8 + actor.id % 3 * 4), 0, 0)
	ctx.Actors.teleport(actor, CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)))
	actor.frozen = true
	ctx.Actors.setAttr(actor, "Frozen", true)
	ctx.Actors.setAttr(actor, "SinBinUntil", Workspace:GetServerTimeNow() + Config.Match.SinBinDuration)
end

function Match:setupFreeKick()
	local fk = self.pendingFreeKick
	self.pendingFreeKick = nil
	if not fk then
		return
	end
	local F = Config.Field
	local lp = self:localPos(fk.position)
	lp = Vector3.new(math.clamp(lp.X, -F.Length / 2 + 8, F.Length / 2 - 8), 0, math.clamp(lp.Z, -F.Width / 2 + 6, F.Width / 2 - 6))
	local spot = self:world(lp)
	-- Lanzador: el jugador del equipo beneficiado más cercano (no el Portero-Ancla si hay otro).
	local taker, best = nil, math.huge
	for _, a in self:actors() do
		if a.team == fk.team and not self.fouls:isInSinBin(a.id, now()) then
			local d = (a.root.Position - spot).Magnitude + (if a.position == "Ancla" then 30 else 0)
			if d < best then
				taker, best = a, d
			end
		end
	end
	local goalDir = Vector3.new(if fk.team == "A" then 1 else -1, 0, 0)
	if taker then
		ctx.Actors.teleport(taker, CFrame.lookAt(spot, spot + goalDir))
		ctx.Body.forceUpright(taker)
	end
	-- Rivales a 10 m (DOC 04 §4.2).
	local minD = Config.Match.FreeKickDistance
	for _, a in self:actors() do
		ctx.Grab.releaseAll(a, { silent = true })
		if a.team ~= fk.team and not self.fouls:isInSinBin(a.id, now()) then
			local d = a.root.Position - spot
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude < minD then
				local dir = if flat.Magnitude > 0.5 then flat.Unit else -goalDir
				local np = spot + dir * (minD + 2)
				local nlp = self:localPos(np)
				nlp = Vector3.new(math.clamp(nlp.X, -F.Length / 2 + 3, F.Length / 2 - 3), 0, math.clamp(nlp.Z, -F.Width / 2 + 3, F.Width / 2 - 3))
				local wp = self:world(nlp)
				ctx.Actors.teleport(a, CFrame.lookAt(wp, spot))
				ctx.Body.forceUpright(a)
			end
		end
	end
	ctx.Ball.place(self.ball, spot + Vector3.new(0, Config.Ball.Diameter / 2 + 0.5, 0))
	if taker then
		ctx.Ball.attach(self.ball, taker, "R")
		taker.hands.R.state = "Sujetando"
		taker.hands.R.kind = "Balon"
		taker.hands.R.target = self.ball
		taker.hands.R.since = now()
		ctx.Actors.setAttr(taker, "HandR", "Sujetando")
		ctx.Actors.setAttr(taker, "HandRKind", "Balon")
	end
end

---------------------------------------------------------------------------
-- Gol de oro y tiros 1v1
---------------------------------------------------------------------------
function Match:startShootout()
	self.shootout = { round = 1, turn = self.kickoffTeam, scores = { A = 0, B = 0 }, taken = { A = 0, B = 0 }, attempt = nil, next = { A = 1, B = 1 } }
	self:nextShootoutAttempt()
end

function Match:nextShootoutAttempt()
	local so = self.shootout
	local team = so.turn
	local opp = opposite(team)
	-- Lanzadores: rotan entre los no porteros.
	local candidates = {}
	local keeper = nil
	for _, slot in self.slots[team] do
		if slot.actor and slot.position ~= "Ancla" then
			table.insert(candidates, slot.actor)
		end
	end
	for _, slot in self.slots[opp] do
		if slot.actor and slot.position == "Ancla" then
			keeper = slot.actor
		end
	end
	if #candidates == 0 then
		for _, slot in self.slots[team] do
			if slot.actor then
				table.insert(candidates, slot.actor)
			end
		end
	end
	local shooter = candidates[((so.next[team] - 1) % #candidates) + 1]
	so.next[team] += 1
	-- Todos fuera salvo los dos protagonistas.
	local F = Config.Field
	local goal = self.arena.goals[opp]
	for _, a in self:actors() do
		ctx.Grab.releaseAll(a, { silent = true })
		ctx.Body.forceUpright(a)
		if a ~= shooter and a ~= keeper then
			local lp = Vector3.new((a.id % 8 - 4) * 6, 0, -F.Width / 2 + 3)
			local wp = self:world(lp)
			ctx.Actors.teleport(a, CFrame.lookAt(wp, wp + Vector3.new(0, 0, 1)))
			a.frozen = true
		else
			a.frozen = false
		end
		ctx.Actors.setAttr(a, "Frozen", a.frozen)
	end
	if keeper then
		local kp = self:world(Vector3.new(goal.x - goal.dir * 4, 0, 0))
		ctx.Actors.teleport(keeper, CFrame.lookAt(kp, kp - Vector3.new(goal.dir, 0, 0)))
	end
	local sp = self:world(Vector3.new(goal.x - goal.dir * Config.Match.ShootoutDistance, 0, 0))
	ctx.Actors.teleport(shooter, CFrame.lookAt(sp, sp + Vector3.new(goal.dir, 0, 0)))
	ctx.Ball.place(self.ball, sp + Vector3.new(0, Config.Ball.Diameter / 2 + 0.5, 0))
	self.ball.dead = false
	ctx.Ball.attach(self.ball, shooter, "R")
	shooter.hands.R.state = "Sujetando"
	shooter.hands.R.kind = "Balon"
	shooter.hands.R.target = self.ball
	ctx.Actors.setAttr(shooter, "HandR", "Sujetando")
	ctx.Actors.setAttr(shooter, "HandRKind", "Balon")
	so.attempt = { team = team, shooter = shooter, start = now() }
	self.folder:SetAttribute("ShootoutA", so.scores.A)
	self.folder:SetAttribute("ShootoutB", so.scores.B)
	self:broadcast("shootout", { team = team, shooterId = shooter.id, round = so.round, scores = so.scores })
end

function Match:resolveShootoutAttempt(scored: boolean)
	local so = self.shootout
	local team = so.attempt.team
	if scored then
		so.scores[team] += 1
	end
	so.taken[team] += 1
	so.attempt = nil
	self:broadcast("shootoutResult", { team = team, scored = scored, scores = so.scores })
	local R = Config.Match.ShootoutRounds
	local a, b = so.taken.A, so.taken.B
	local sa, sb = so.scores.A, so.scores.B
	-- Decisión anticipada en la tanda regular.
	if a <= R and b <= R then
		local remA, remB = R - a, R - b
		if sa > sb + remB or sb > sa + remA then
			return self:finish("tiros")
		end
	end
	if a == b and a >= R then
		if sa ~= sb then
			return self:finish("tiros")
		end
		if a >= Config.Match.ShootoutMaxRounds then
			return self:finish("empate")
		end
	end
	so.turn = opposite(team)
	so.round = math.max(a, b) + 1
	task.delay(1.2, function()
		if self.sm.state == "Penaltis" and not self.finished then
			self:nextShootoutAttempt()
		end
	end)
end

---------------------------------------------------------------------------
-- Final y resultados
---------------------------------------------------------------------------
function Match:winner(): string?
	if self.score.A > self.score.B then
		return "A"
	elseif self.score.B > self.score.A then
		return "B"
	end
	if self.shootout then
		if self.shootout.scores.A > self.shootout.scores.B then
			return "A"
		elseif self.shootout.scores.B > self.shootout.scores.A then
			return "B"
		end
	end
	return nil
end

function Match:finish(reason: string)
	if self.finished or self.sm.state == "Final" or self.sm.state == "Resultados" then
		return
	end
	self:transition("Final", { reason = reason })
	self:freezeAll(true)
	self.finalAt = now()
	self.finalReason = reason
	ctx.Ball.setDead(self.ball, true)
	self:broadcast("final", { scoreA = self.score.A, scoreB = self.score.B, reason = reason, winner = self:winner() })
end

function Match:computeResults()
	local winner = self:winner()
	local statsById = {}
	for _, a in self:actors() do
		statsById[a.id] = a.stats
	end
	local mvpId = Scoring.pickMVP(statsById)
	local timePlayed = math.max(1, self.clock.elapsed)
	local summaries = {}
	local teamClubs = { A = {}, B = {} }
	local teamMMR = { A = {}, B = {} }
	for _, a in self:actors() do
		if a.player then
			table.insert(teamClubs[a.team], { userId = a.userId, clubId = ctx.PlayerData.clubIdOf(a.player) })
			table.insert(teamMMR[a.team], ctx.PlayerData.mmrOf(a.player))
		end
	end
	local function avg(list)
		if #list == 0 then
			return Config.League.StartMMR
		end
		local s = 0
		for _, v in list do
			s += v
		end
		return s / #list
	end
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			local a = slot.actor
			local player = slot.player
			if a and player and player.Parent == Players and a.player == player then
				local outcome = if winner == nil then "draw" elseif winner == team then "win" else "loss"
				local humanOpp = 0
				for _, s2 in self.slots[opposite(team)] do
					if s2.player and s2.actor and not s2.actor.isBot then
						humanOpp += 1
					end
				end
				local summary = {
					matchId = self.id,
					mode = self.mode,
					ranked = self.ranked,
					stadium = self.stadium,
					team = team,
					outcome = outcome,
					score = { A = self.score.A, B = self.score.B },
					stats = a.stats,
					timePlayed = timePlayed,
					oppMMR = avg(teamMMR[opposite(team)]),
					ownMMR = avg(teamMMR[team]),
					humanOpponents = humanOpp,
					teamClubs = teamClubs[team],
					goalDiff = math.abs(self.score.A - self.score.B),
					comeback = Scoring.isComeback(self.maxDeficit[team], outcome == "win"),
					mvp = mvpId == a.id,
					commentaryUsed = self.commentary:usedIds(),
					tutorial = self.flags.tutorial == true,
				}
				summaries[player] = summary
			end
		end
	end
	return summaries, mvpId
end

function Match:showResults()
	self:transition("Resultados")
	self.resultsAt = now()
	local summaries, mvpId = self:computeResults()
	local mvpActor
	for _, a in self:actors() do
		if a.id == mvpId then
			mvpActor = a
		end
	end
	-- Mejor jugada para la repetición: Trapogol > último gol.
	local highlight = nil
	for _, g in self.goalsLog do
		if not highlight or (g.trapogol and not highlight.trapogol) or (g.trapogol == highlight.trapogol and g.t > highlight.t) then
			highlight = g
		end
	end
	for player, summary in summaries do
		local rewards = ctx.Rewards.applyMatch(player, summary)
		self:sendTo(player, "results", {
			summary = summary,
			rewards = rewards,
			mvp = if mvpActor then { id = mvpActor.id, name = mvpActor.name, team = mvpActor.team } else nil,
			highlight = highlight,
			replay = Config.Match.PostMatchReplay,
			duration = Config.Match.ResultsDuration,
		})
	end
	ctx.Bus.fire("MatchEnd", { match = self, summaries = summaries })
end

function Match:voteRematch(player: Player)
	if self.sm.state ~= "Resultados" then
		return
	end
	self.votes[player] = true
	local humans = self:humans()
	local n = 0
	for _, p in humans do
		if self.votes[p] then
			n += 1
		end
	end
	self:broadcast("rematchVotes", { votes = n, needed = math.max(1, math.ceil(#humans * Config.Match.RematchVoteFraction)) })
end

function Match:close()
	if self.finished then
		return
	end
	self.finished = true
	if self.sm.state == "Resultados" then
		self:transition("Lobby")
	end
	local humans = self:humans()
	local votes = 0
	for _, p in humans do
		if self.votes[p] then
			votes += 1
		end
	end
	local rematch = #humans > 0 and votes >= math.ceil(#humans * Config.Match.RematchVoteFraction) and self.mode ~= "Tutorial"
	local teams = { A = {}, B = {} }
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.player and slot.player.Parent == Players then
				-- Revancha: cambio de lado.
				table.insert(teams[if rematch then opposite(team) else team], slot.player)
			end
		end
	end
	for _, a in self:actors() do
		if a.isBot then
			ctx.Actors.remove(a)
		else
			a.match = nil
			a.team = nil
			a.frozen = false
			ctx.Actors.setAttr(a, "Frozen", false)
			ctx.Actors.setAttr(a, "MatchId", "")
			if a.player then
				a.player:SetAttribute("MatchId", "")
				a.player:SetAttribute("Team", "")
			end
		end
	end
	ctx.Ball.destroy(self.ball)
	ctx.ArenaBuilder.destroy(self.arena)
	self.folder:Destroy()
	if self.onFinished then
		self.onFinished(self, rematch, teams)
	end
end

---------------------------------------------------------------------------
-- Desconexiones (DOC 04 §4.2; QA-03)
---------------------------------------------------------------------------
function Match:onPlayerLeft(player: Player)
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.player == player then
				slot.disconnectedAt = now()
				slot.botAssigned = false
				if slot.actor then
					ctx.Actors.remove(slot.actor)
					slot.actor = nil
				end
				if self.ranked and self.sm.state ~= "Resultados" and self.sm.state ~= "Final" then
					ctx.PlayerData.recordAbandon(player)
				end
				self:broadcast("notice", { key = "sustituido_bot" })
			end
		end
	end
end

function Match:tryRejoin(player: Player): boolean
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.userId == player.UserId and slot.disconnectedAt then
				local action = MatchmakingLogic.disconnectAction(now() - slot.disconnectedAt, slot.botAssigned, Config)
				if action == "liberar_hueco" then
					return false
				end
				local pos = if slot.actor then slot.actor.root.CFrame else CFrame.new(self:world(Vector3.new(0, 0, 0)))
				if slot.actor then
					ctx.Actors.remove(slot.actor)
				end
				slot.player = player
				slot.disconnectedAt = nil
				slot.botAssigned = false
				local actor = self:spawnSlot(slot)
				ctx.Actors.spawn(actor, CFrame.new(pos.Position - Vector3.new(0, 1.75, 0)) * pos.Rotation)
				actor.frozen = self.sm.state ~= "EnJuego" and self.sm.state ~= "GolDeOro"
				return true
			end
		end
	end
	return false
end

local function stepDisconnects(self, t: number)
	for _, team in { "A", "B" } do
		for _, slot in self.slots[team] do
			if slot.disconnectedAt then
				local action = MatchmakingLogic.disconnectAction(t - slot.disconnectedAt, slot.botAssigned, Config)
				if action == "meter_bot" then
					slot.botAssigned = true
					slot.player = nil
					local bot = ctx.Bots.create(self, team, slot.position)
					slot.actor = bot
					bot.match = self
					bot.team = team
					bot.position = slot.position
					local lp = ctx.ArenaBuilder.spawnLocal(team, slot.position, 1)
					ctx.Actors.spawn(bot, CFrame.new(self:world(lp)))
					bot.frozen = self.sm.state ~= "EnJuego" and self.sm.state ~= "GolDeOro"
				elseif action == "liberar_hueco" then
					slot.disconnectedAt = nil
					slot.userId = nil
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Peligros deterministas del estadio (DOC 03)
---------------------------------------------------------------------------
local function stepHazards(self, _t: number)
	local hz = self.arena.hazard
	if not self.playStartedAt then
		return
	end
	local playing = self.sm.state == "EnJuego" or self.sm.state == "GolDeOro"
	local elapsed = self.clock.elapsed
	if hz.wavePeriod and playing then
		local period = hz.wavePeriod
		local idx = math.floor(elapsed / period)
		local phase = elapsed - idx * period
		if idx >= 1 and phase < 0.2 and self.lastHazard ~= idx then
			self.lastHazard = idx
			self:broadcast("hazard", { kind = "ola", at = Workspace:GetServerTimeNow() })
			local hzW = Config.Field.Width / 2
			for _, a in self:actors() do
				local lp = self:localPos(a.root.Position)
				if math.abs(lp.Z) > hzW - 10 and not a.frozen then
					local sgn = if lp.Z > 0 then -1 else 1
					ctx.Body.stumble(a, "ola")
					ctx.Body.push(a, Vector3.new(a.root.AssemblyLinearVelocity.X, 16, sgn * Config.Stadiums.Hazards.WavePush), 0.8)
				end
			end
			local blp = self:localPos(self.ball.part.Position)
			if not self.ball.holder and math.abs(blp.Z) > hzW - 12 then
				local sgn = if blp.Z > 0 then -1 else 1
				self.ball.part.AssemblyLinearVelocity = Vector3.new(0, 20, sgn * Config.Stadiums.Hazards.WavePush)
			end
		elseif idx >= 0 and period - phase <= (hz.warning or 3) and self.warnedHazard ~= idx then
			self.warnedHazard = idx
			self:broadcast("hazardWarn", { kind = "ola", inSeconds = period - phase })
		end
	elseif hz.cannonPeriod and playing then
		local period = hz.cannonPeriod
		local idx = math.floor(elapsed / period)
		local phase = elapsed - idx * period
		local cannonIdx = (idx % #hz.cannons) + 1
		if idx >= 1 and phase < 0.2 and self.lastHazard ~= idx then
			self.lastHazard = idx
			local c = hz.cannons[cannonIdx]
			self:broadcast("hazard", { kind = "canon", index = cannonIdx, at = Workspace:GetServerTimeNow() })
			local width = Config.Stadiums.Hazards.CannonWidth
			local push = c.dir * Config.Stadiums.Hazards.CannonSpeed + Vector3.new(0, 22, 0)
			local function inStream(lp: Vector3): boolean
				local rel = lp - c.pos
				local along = rel:Dot(c.dir)
				local side = (rel - c.dir * along)
				return along > 0 and along < Config.Field.Width + 8 and Vector3.new(side.X, 0, side.Z).Magnitude < width / 2 and lp.Y < 18
			end
			for _, a in self:actors() do
				if not a.frozen and inStream(self:localPos(a.root.Position)) then
					ctx.Body.stumble(a, "canon")
					ctx.Body.push(a, push, 0.9)
				end
			end
			if not self.ball.holder and inStream(self:localPos(self.ball.part.Position)) then
				self.ball.part.AssemblyLinearVelocity += push * 0.9 -- pase largo
			end
		elseif period - phase <= (hz.warning or 2) and self.warnedHazard ~= idx then
			self.warnedHazard = idx
			local nextIdx = ((idx + 1) % #hz.cannons) + 1
			self:broadcast("hazardWarn", { kind = "canon", index = nextIdx, inSeconds = period - phase })
		end
	end
end

-- Solo el Portero-Ancla puede quedarse más de 3 s en su área (DOC 04 §4.3).
local function stepAreas(self, dt: number)
	for _, a in self:actors() do
		if a.position ~= "Ancla" and not a.frozen and self:isInOwnArea(a) and a.state ~= "Caido" then
			self.areaTime[a] = (self.areaTime[a] or 0) + dt
			if self.areaTime[a] > Config.Match.OwnAreaMaxTime then
				local dir = Vector3.new(-self.arena.goals[a.team].dir, 0, 0)
				ctx.Body.push(a, dir * Config.Match.AreaRepelSpeed, 0.4)
				if a.player and not self.areaWarned then
					self:sendTo(a.player, "notice", { key = "area_aviso" })
				end
				self.areaTime[a] = Config.Match.OwnAreaMaxTime - 0.6
			end
		else
			self.areaTime[a] = 0
		end
	end
end

local function stepZones(self)
	for _, a in self:actors() do
		a.zone = ctx.ArenaBuilder.zoneAt(self.arena, self:localPos(a.root.Position))
	end
end

-- Comprueba si el balón ha cruzado entero alguna línea de gol (QA-02: solo el servidor decide).
function Match:checkGoal(): string?
	local ball = self.ball
	if ball.dead then
		return nil
	end
	local lp = self:localPos(ball.part.Position)
	local F = Config.Field
	for _, team in { "A", "B" } do
		local g = self.arena.goals[team]
		if Geometry.ballFullyCrossed(lp, ball.radius, g.x, g.dir, F.GoalWidth / 2, F.GoalHeight, 0) then
			return team -- equipo que defiende esa portería
		end
	end
	return nil
end

local function checkBallSafety(self)
	local ball = self.ball
	local lp = self:localPos(ball.part.Position)
	local F = Config.Field
	if lp.Y < -12 or math.abs(lp.X) > F.Length / 2 + 30 or math.abs(lp.Z) > F.Width / 2 + 30 or lp.Y > 80 then
		ctx.Ball.neutralDrop(ball, self:world(Vector3.new(0, 0, 0)))
		self:broadcast("notice", { key = "bote_neutral" })
	end
end

function Match:neutralDropNear()
	local F = Config.Field
	local lp = self:localPos(self.ball.part.Position)
	local x = math.clamp(lp.X, -F.Length / 2 + 12, F.Length / 2 - 12)
	local z = math.clamp(lp.Z, -F.Width / 2 + 8, F.Width / 2 - 8)
	ctx.Ball.neutralDrop(self.ball, self:world(Vector3.new(x, 0, z)))
	self:broadcast("notice", { key = "bote_neutral" })
end

---------------------------------------------------------------------------
-- Paso principal
---------------------------------------------------------------------------
function Match:step(dt: number)
	if self.finished then
		return
	end
	local t = now()
	local state = self.sm.state
	local since = self.sm:elapsed(t)

	ctx.Ball.step(self.ball, dt)
	stepZones(self)
	stepDisconnects(self, t)
	for _, id in self.fouls:releaseExpired(t) do
		for _, a in self:actors() do
			if a.id == id then
				ctx.Actors.setAttr(a, "SinBinUntil", 0)
				local lp = ctx.ArenaBuilder.spawnLocal(a.team, a.position, 1)
				local wp = self:world(lp)
				ctx.Actors.teleport(a, CFrame.new(wp))
				a.frozen = not (state == "EnJuego" or state == "GolDeOro")
				ctx.Actors.setAttr(a, "Frozen", a.frozen)
			end
		end
	end

	-- Comentarista pendiente e intervenciones de relleno.
	local line = self.commentary:update(t)
	if line then
		self.lastCommentAt = t
		self:broadcast("comment", { id = line.id, speaker = line.speaker })
	elseif (state == "EnJuego") and t - self.lastCommentAt > Config.Commentary.IdleAfter then
		self.lastCommentAt = t
		self:comment("Relleno")
	end

	-- Reloj (Entreno no tiene reloj).
	if self.mode ~= "Entreno" then
		local eligible = self.restartKind == "goal" or self.restartKind == "foul" or self.restartKind == "freekick"
		if state == "EnJuego" then
			self.clock:tick(dt, "EnJuego")
		elseif state == "Gol" or state == "Repeticion" or state == "Falta" or (state == "Saque" and eligible) then
			self.clock:tick(dt, state, true)
		end
	end
	self.folder:SetAttribute("Clock", math.floor(self.clock.elapsed * 10) / 10)
	local golden = self.clock:isGoldenMinute()
	if golden ~= self.folder:GetAttribute("GoldenMinute") then
		self.folder:SetAttribute("GoldenMinute", golden)
		if golden then
			self:comment("MinutoOro")
			self:broadcast("goldenMinute", {})
		end
	end

	if state == "Presentacion" then
		if since >= Config.Match.PresentationDuration then
			self:transition("Saque")
			self:placeAtKickoff()
			self:startKickoff("half", self.kickoffTeam)
		end
	elseif state == "Saque" then
		local countdown = if self.restartKind == "freekick" then 1.2 else Config.Match.KickoffCountdown
		if since >= countdown then
			self:transition("EnJuego")
			self:freezeAll(false)
			self.playStartedAt = self.playStartedAt or t
			if self.restartKind == "half" then
				self:comment("Saque")
			end
			self.restartKind = "play"
		end
	elseif state == "EnJuego" then
		stepAreas(self, dt)
		stepHazards(self, t)
		checkBallSafety(self)
		local defending = self:checkGoal()
		if defending then
			local scoringTeam = self:onGoal(defending)
			self.kickoffTeam = opposite(scoringTeam)
			self:transition("Gol")
			return
		end
		if self.mode ~= "Entreno" then
			if self.clock.half == 1 and self.clock:halfOver() then
				self:transition("Descanso")
				self:freezeAll(true)
				self:rotatePositions()
				self:broadcast("halftime", { duration = self.halftime })
			elseif self.clock:isFullTime() then
				local nextState = MSM.afterFullTime(self.score.A, self.score.B)
				if nextState == "GolDeOro" then
					self:transition("GolDeOro")
					self.goldenAt = t
					self.goldenKickoffAt = t
					self:placeAtKickoff()
					self:freezeAll(true)
					self:broadcast("goldenGoal", { duration = Config.Match.GoldenGoalDuration })
				else
					self:finish("tiempo")
				end
			end
		end
	elseif state == "Falta" then
		if since >= Config.Match.FoulSetup then
			self:setupFreeKick()
			self:transition("Saque")
			self:startKickoff("freekick")
		end
	elseif state == "Descanso" then
		if since >= self.halftime then
			self.clock:startSecondHalf()
			self.folder:SetAttribute("Half", 2)
			self.kickoffTeam = opposite(self.kickoffTeam)
			self:transition("Saque")
			self:startKickoff("half", self.kickoffTeam)
		end
	elseif state == "Gol" then
		if since >= Config.Match.GoalCelebration then
			self:transition("Repeticion")
			local g = self.goalsLog[#self.goalsLog]
			self:broadcast("replay", { at = g and g.t or Workspace:GetServerTimeNow(), length = Config.Match.GoalReplay })
		end
	elseif state == "Repeticion" then
		if since >= Config.Match.GoalReplay then
			self:transition("Saque")
			self:startKickoff("goal", self.kickoffTeam)
		end
	elseif state == "GolDeOro" then
		local sinceKick = t - (self.goldenKickoffAt or t)
		if self.goldenFoulAt then
			if t - self.goldenFoulAt >= Config.Match.FoulSetup then
				self.goldenFoulAt = nil
				self:setupFreeKick()
				self.goldenKickoffAt = t - Config.Match.KickoffCountdown + 1.2
				self:freezeAll(true)
			end
		elseif sinceKick >= Config.Match.KickoffCountdown then
			if self.goldenKickoffAt then
				self.goldenKickoffAt = nil
				self:freezeAll(false)
			end
			stepAreas(self, dt)
			stepHazards(self, t)
			checkBallSafety(self)
			local defending = self:checkGoal()
			if defending then
				self:onGoal(defending)
				self:finish("gol_de_oro")
				return
			end
			if t - self.goldenAt >= Config.Match.GoldenGoalDuration + Config.Match.KickoffCountdown then
				self:transition("Penaltis")
				self:startShootout()
			end
		end
	elseif state == "Penaltis" then
		local so = self.shootout
		if so and so.attempt then
			local defending = self:checkGoal()
			local opp = opposite(so.attempt.team)
			if defending == opp then
				ctx.Ball.setDead(self.ball, true)
				self:resolveShootoutAttempt(true)
			elseif defending or t - so.attempt.start >= Config.Match.ShootoutTime then
				ctx.Ball.setDead(self.ball, true)
				self:resolveShootoutAttempt(false)
			end
		end
	elseif state == "Final" then
		if t - (self.finalAt or t) >= Config.Match.FinalDuration then
			self:showResults()
		end
	elseif state == "Resultados" then
		if t - (self.resultsAt or t) >= Config.Match.ResultsDuration then
			self:close()
		end
	end
end

return Match
