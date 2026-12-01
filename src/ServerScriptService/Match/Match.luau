--[[
	Match — un partido 4v4 de 5 minutos: el reglamento oficial de 18 reglas (DOC 04 §4.9, Vol. II) y el
	árbitro automático (§4.10). Solo el servidor transiciona (DOC 06 §6.6 MatchStateMachine).
	Lobby → Emparejando → Presentacion → Saque → EnJuego → {Falta | Descanso | Gol → Repeticion} → Saque …
	EnJuego (empate) → GolDeOro → (Ranked y torneos) Tiros → Final → Resultados → Lobby.

	R1 campo 112 × 64 cerrado por paredes hinchables; si el balón sale por encima, bote neutral.
	R4 dos mitades de 2:30 + descanso 10 s; reloj detenido ≤ 30 s; últimos 30 s = Recta final (sin reglas).
	R5 saque neutral (balón desde 10 studs en el centro) al empezar cada mitad; tras un gol, saca quien lo
	   recibió con su Corredor abrazando el balón en el centro y los rivales fuera del círculo de 14 studs
	   hasta que el balón sale del círculo o pasan 3 s.
	R6 bote neutral: fuera del recinto (10 studs hacia dentro), atascado > 3 s o situación imprevista.
	R7 gol si el balón entero cruza el plano (decide el servidor); 1 punto; Trapogol 2.
	R12–R13 área (solo el Portero-Ancla abraza; permanencia > 3 s = falta) y las seis faltas, con ley de
	   la ventaja (2 s) y tiro libre con el balón abrazado; rivales a 14 studs hasta que se mueva o 3 s.
	R14 tres faltas = 20 s de banquillo, sin bot. R15 sin entrada 30 s → un bot toma el control.
	R16 empate → gol de oro 60 s; Casual acaba en empate; Ranked y torneos, tiros 1v1 (3 rondas + muerte
	   súbita). R17 desconexión → bot en 5 s; vuelta en 60 s; en Ranked, con un bot se pierde la mitad.
	R18 «Desatascar» (3 s, enfriamiento 15 s); fallo del servidor = partido anulado; equipo sin humanos = fin.
	E-09: en el descanso se PROPONE un cambio de posición que cada jugador acepta o rechaza en 5 s.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Match = {}
Match.__index = Match

local ctx, Config, Geometry, MSM, MatchClock, FoulRules, CatapultLogic, Scoring, MatchmakingLogic, BodyStates
local StadiumDefinition

local matchesFolder: Folder

-- Puestos de la plantilla (DOC 04 §4.11): un Portero-Ancla, un Muelle y dos Corredores.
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
	MatchmakingLogic = require(c.Shared.Logic.MatchmakingLogic)
	BodyStates = require(c.Shared.Logic.BodyStates)
	StadiumDefinition = require(c.Shared.Logic.StadiumDefinition)
	SLOT_ORDER = {}
	for _, pos in Config.Positions.Order do
		for _ = 1, Config.Positions[pos].count do
			table.insert(SLOT_ORDER, pos)
		end
	end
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
	self.prefs = opts.prefs or {} -- [userId] = {3 funciones ordenadas} (Ranked, R-03)
	self.ready = {}
	self.proposals = {}
	self.respect = nil
	self.advantage = nil
	self.replayMarkers = {}
	self.recentDoubleTackleAt = -math.huge
	self.unstuck = {}

	self.arena = ctx.ArenaBuilder.build(self.stadium, self.origin, self.id)
	self.grabbables = self.arena.grabbables
	self.ball = ctx.Ball.new(self, self.arena.model, self.origin + Vector3.new(0, Config.Ball.Diameter / 2 + 1, 0))

	self.sm = MSM.new("Lobby")
	self.clock = MatchClock.new(self.halfDuration, Config.Match.StoppageCap, Config.Match.RectaFinalDuration)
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
	self.gestureState = {}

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
	folder:SetAttribute("RectaFinal", false)
	folder:SetAttribute("ConfigVersion", Config.VERSION) -- DOC 02 §2.17: la versión queda en el historial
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

	-- Comentaristas (DOC 03 §3.8, D-21): las líneas se eligen en CADA CLIENTE a partir de estos eventos.

	self.sm:onChange(function(from, to)
		folder:SetAttribute("State", to)
		folder:SetAttribute("StateAt", Workspace:GetServerTimeNow())
		self:broadcast("state", { from = from, to = to })
	end)

	-- Plantillas: humanos y bots por equipo.
	for _, team in { "A", "B" } do
		local humans = opts.teams[team] or {}
		for i = 1, Config.Match.TeamSize do
			local slot = {
				team = team,
				index = i,
				position = SLOT_ORDER[i],
				player = humans[i],
				userId = humans[i] and humans[i].UserId or nil,
				actor = nil,
			}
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

-- X local del campo (para «campo propio / campo rival», regla 7.3).
function Match:localX(world: Vector3): number
	return (world - self.origin).X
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
function Match:comment(category: string, vars: { [string]: string }?)
	self:broadcast("commentEvent", { category = category, vars = vars, at = Workspace:GetServerTimeNow() })
end

---------------------------------------------------------------------------
-- Plantillas, posiciones y aparición
---------------------------------------------------------------------------
--[[
	Asignación (DOC 04 §4.11): en Ranked, el reparto sale de las preferencias declaradas en la cola (las tres
	funciones ordenadas; se maximizan las primeras opciones). En Casual cada jugador elige en la
	presentación (por defecto, su posición preferida del perfil).
]]
function Match:assignPreferredPositions()
	for _, team in { "A", "B" } do
		local slots = self.slots[team]
		local humans = {}
		for _, s in slots do
			if s.player then
				table.insert(humans, s.player)
			end
		end
		local positions = {}
		local free = table.clone(SLOT_ORDER)
		if self.ranked then
			local players = {}
			for _, p in humans do
				table.insert(players, { id = p, prefs = self.prefs[p.UserId] })
			end
			local assigned = MatchmakingLogic.assignPositions(players, Config)
			for _, p in humans do
				local pos = assigned[p]
				local idx = pos and table.find(free, pos)
				if idx then
					positions[p] = table.remove(free, idx)
				end
			end
		else
			for _, p in humans do
				local pref = ctx.PlayerData.preferredPosition(p)
				local idx = pref and table.find(free, pref)
				if idx then
					positions[p] = table.remove(free, idx)
				end
			end
		end
		for _, p in humans do
			if not positions[p] then
				positions[p] =
					table.remove(free, if table.find(free, "Corredor") then table.find(free, "Corredor") else 1)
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
	self.ball.neutralUntilGround = nil
end

-- Da el balón abrazado (las dos manos) a un actor: saque tras gol, tiro libre y tiros 1v1.
function Match:giveHuggedBall(actor)
	for _, side in { "L", "R" } do
		local hand = actor.hands[side]
		if hand.state ~= "Libre" then
			ctx.Grab.clearHand(hand)
		end
	end
	for _, side in { "L", "R" } do
		ctx.Ball.attach(self.ball, actor, side)
		local hand = actor.hands[side]
		hand.state = "Sujetando"
		hand.kind = "Balon"
		hand.target = self.ball
		hand.since = now()
		ctx.Actors.setAttr(actor, "Hand" .. side, "Sujetando")
		ctx.Actors.setAttr(actor, "Hand" .. side .. "Kind", "Balon")
	end
	self.ball.lastTouch = actor
end

--[[
	Distancia de respeto (PH-74, reglas 5.2 y 13.4): los rivales esperan fuera de un círculo de 14 studs
	hasta que el balón sale del círculo (saque) o se mueve (tiro libre), o pasan 3 s.
]]
function Match:startRespect(center: Vector3, rivals: string, mode: string)
	self.respect = {
		center = center,
		team = rivals,
		untilT = now() + Config.Match.RespectTime,
		mode = mode,
		ballStart = self.ball.part.Position,
	}
end

function Match:stepRespect()
	local r = self.respect
	if not r then
		return
	end
	local ballPos = self.ball.part.Position
	local moved = (Vector3.new(ballPos.X, 0, ballPos.Z) - Vector3.new(r.ballStart.X, 0, r.ballStart.Z)).Magnitude
	local released = now() >= r.untilT
		or (r.mode == "saque" and (Vector3.new(ballPos.X, 0, ballPos.Z) - Vector3.new(r.center.X, 0, r.center.Z)).Magnitude > Config.Match.RespectDistance)
		or (r.mode == "tiro_libre" and moved > 2)
	if released then
		self.respect = nil
		return
	end
	local R = Config.Match.RespectDistance
	for _, a in self:actors() do
		if a.team == r.team and not a.frozen then
			local d = a.root.Position - r.center
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude < R then
				local dir = if flat.Magnitude > 0.2 then flat.Unit else Vector3.new(-self.arena.goals[a.team].dir, 0, 0)
				ctx.Body.push(a, dir * 14, 0.15, 2)
			end
		end
	end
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
				table.insert(
					out,
					{ id = s.actor.id, team = team, position = s.position, name = s.actor.name, isBot = s.actor.isBot }
				)
			end
		end
	end
	return out
end

-- Casual (§4.11): si nadie eligió portero, lo es el jugador más cercano a su portería, sin penalización.
function Match:ensureGoalkeepers()
	for _, team in { "A", "B" } do
		local chosen = false
		local keeperSlot = nil
		for _, s in self.slots[team] do
			if s.position == "Ancla" then
				keeperSlot = s
				chosen = chosen or (self.picks[s] == true)
			end
		end
		if not chosen and keeperSlot then
			local goal = self.arena.goals[team]
			local best, bestD = keeperSlot, math.huge
			for _, s in self.slots[team] do
				if s.actor then
					local d = math.abs(self:localX(s.actor.root.Position) - goal.x)
					if d < bestD then
						best, bestD = s, d
					end
				end
			end
			if best ~= keeperSlot then
				best.position, keeperSlot.position = keeperSlot.position, best.position
				for _, s in { best, keeperSlot } do
					if s.actor then
						s.actor.position = s.position
						ctx.Actors.setAttr(s.actor, "Position", s.position)
					end
				end
			end
		end
	end
end

--[[
	Descanso (E-09): el sistema PROPONE un cambio de posición y cada jugador lo acepta o lo rechaza en 5 s.
	Las propuestas emparejan a cada humano con un compañero de otra posición (primero bots, que aceptan
	siempre). El cambio se aplica si aceptan los dos. Nunca se obliga a nadie a jugar de portero.
]]
function Match:proposeHalftimeSwaps()
	self.proposals = {}
	for _, team in { "A", "B" } do
		local taken = {}
		local slots = self.slots[team]
		for _, s in slots do
			if s.player and s.actor and not taken[s] then
				local partner = nil
				for pass = 1, 2 do
					for _, o in slots do
						if o ~= s and not taken[o] and o.position ~= s.position and o.actor then
							local isBot = o.actor.isBot
							if (pass == 1 and isBot) or (pass == 2 and not isBot) then
								partner = partner or o
							end
						end
					end
				end
				if partner then
					taken[s], taken[partner] = true, true
					local prop = {
						a = s,
						b = partner,
						accepted = { [s] = nil, [partner] = if partner.actor.isBot then true else nil },
					}
					table.insert(self.proposals, prop)
					for _, side in { s, partner } do
						if side.player then
							local other = if side == s then partner else s
							self:sendTo(side.player, "positionProposal", {
								position = other.position,
								with = other.actor.name,
								seconds = Config.Positions.HalftimeProposalTime,
							})
						end
					end
				end
			end
		end
	end
	self.proposalUntil = now() + Config.Positions.HalftimeProposalTime
end

function Match:answerHalftimeProposal(actor, accept: boolean)
	if self.sm.state ~= "Descanso" or not self.proposalUntil or now() > self.proposalUntil then
		return
	end
	local slot = self:slotOfActor(actor)
	for _, prop in self.proposals do
		if prop.a == slot or prop.b == slot then
			prop.accepted[slot] = accept
		end
	end
end

function Match:applyHalftimeSwaps()
	for _, prop in self.proposals do
		if prop.accepted[prop.a] == true and prop.accepted[prop.b] == true then
			prop.a.position, prop.b.position = prop.b.position, prop.a.position
			for _, s in { prop.a, prop.b } do
				if s.actor then
					s.actor.position = s.position
					ctx.Actors.setAttr(s.actor, "Position", s.position)
				end
			end
		end
	end
	self.proposals = {}
	self.proposalUntil = nil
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
	self:broadcast("presentation", {
		cards = self:presentationCards(),
		positions = self:positionsPayload(),
		duration = Config.Match.PresentationDuration,
	})
	ctx.Bus.fire("MatchStart", { match = self })
end

function Match:presentationCards()
	local cards = {}
	for _, a in self:actors() do
		local card = if a.player
			then ctx.PlayerData.profileCard(a.player)
			else { title = "Bot de trapo", badges = {}, favorite = "" }
		card.id = a.id
		card.name = a.name
		card.team = a.team
		card.isBot = a.isBot
		table.insert(cards, card)
	end
	return cards
end

--[[
	Saques (regla 5):
	  · "half": saque neutral al empezar cada mitad: el balón cae desde 10 studs en el centro (D-23).
	  · "goal": saca el equipo que recibió el gol: su Corredor abraza el balón en el centro y los rivales
	    esperan fuera del círculo de 14 studs.
	  · "freekick": lo prepara setupFreeKick (regla 13.3).
]]
function Match:startKickoff(kind: string, team: string?)
	self.restartKind = kind
	if kind ~= "freekick" then
		self:placeAtKickoff()
		self.kickoffTeam = team or self.kickoffTeam
	end
	self:freezeAll(true)
	self.ball.dead = false
	self.ball.part.Anchored = false
	if kind == "half" then
		ctx.Ball.neutralDrop(self.ball, self:world(Vector3.new(0, 0, 0)))
		self.ball.part.Anchored = true -- cae al empezar el juego
	elseif kind == "goal" then
		local taker = nil
		for _, slot in self.slots[self.kickoffTeam] do
			if slot.position == "Corredor" and slot.actor and not self.fouls:isInSinBin(slot.actor.id, now()) then
				taker = slot.actor
				break
			end
		end
		if taker then
			local face = Vector3.new(-self.arena.goals[self.kickoffTeam].dir, 0, 0)
			local c = self:world(Vector3.zero)
			ctx.Actors.teleport(taker, CFrame.lookAt(c, c + face))
			ctx.Body.forceUpright(taker)
			ctx.Ball.place(self.ball, c + Vector3.new(0, Config.Ball.Diameter / 2 + 0.5, 0))
			self:giveHuggedBall(taker)
		end
	end
	self:broadcast("kickoff", {
		kind = kind,
		team = self.kickoffTeam,
		countdown = if kind == "freekick" then 1.2 else Config.Match.KickoffCountdown,
	})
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
	-- Regla 7.3: el último que tocó el balón era un proyectil en vuelo lanzado desde campo rival.
	local flight = scorer and ctx.Catapult.flightFor(scorer)
	local trapogol = not ownGoal and flight ~= nil and CatapultLogic.isTrapogol(flight, scoringTeam, t, Config)
	if flight and trapogol then
		flight.scored = true
	end
	local behindBefore = self.score[scoringTeam] < self.score[defendingTeam]
	local points = Scoring.goalPoints(trapogol, Config)
	self.score[scoringTeam] += points
	self.folder:SetAttribute("Score" .. scoringTeam, self.score[scoringTeam])
	local deficit = self.score[scoringTeam] - self.score[defendingTeam]
	self.maxDeficit[defendingTeam] = math.max(self.maxDeficit[defendingTeam], deficit)
	local comeback = behindBefore and self.score[scoringTeam] > self.score[defendingTeam]

	if scorer then
		-- [Vol. III §3.18] Reacción de la cara: Estrellas en los Ojos (3 s) o taparse la cara (A-30, 2 s).
		ctx.FeedbackRelay.expression(scorer, if ownGoal then "GolPropia" else "Gol")
		if ownGoal then
			scorer.stats.ownGoals = (scorer.stats.ownGoals or 0) + 1
		else
			scorer.stats.goals = (scorer.stats.goals or 0) + 1
			if trapogol then
				scorer.stats.trapogoles = (scorer.stats.trapogoles or 0) + 1
			end
		end
	end
	-- Jugada del partido (DOC 06 §6.12): puntuación en el servidor y ReplayMarker (E-08).
	local fromPos = ball.lastTouchPos or (scorer and scorer.root.Position) or ball.part.Position
	local play = {
		trapogol = trapogol,
		ownGoal = ownGoal,
		catapult = flight ~= nil,
		distance = math.abs(self:localX(fromPos) - self.arena.goals[defendingTeam].x),
		chain = scorer ~= nil and scorer.chain ~= nil,
		comebackInRectaFinal = comeback and self.clock:isRectaFinal(),
		doubleTackle = t - self.recentDoubleTackleAt < 6,
	}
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
		score = Scoring.playScore(play, Config),
	}
	table.insert(self.goalsLog, entry)
	local marker = {
		highlightId = self.id .. "-" .. #self.goalsLog,
		start = entry.t - Config.Replay.BufferSeconds,
		finish = entry.t,
		score = entry.score,
	}
	table.insert(self.replayMarkers, marker)
	ctx.Ball.setDead(ball, true)
	self:freezeAll(true)
	self:broadcast("goal", entry)
	self:broadcast("replayMarker", marker)
	ctx.Bus.fire(
		"Goal",
		{ match = self, scorer = scorer, team = scoringTeam, trapogol = trapogol, ownGoal = ownGoal, flight = flight }
	)
	-- Comentaristas: Trapogol > gol > propia; variante de club si 2+ miembros del club marcan juntos.
	local clubName = self:clubPlay(scoringTeam)
	if trapogol then
		self:comment("Trapogol")
	elseif ownGoal then
		self:comment("Propia")
	elseif self.sm.state == "GolDeOro" then
		self:comment("GolDeOro")
	elseif clubName then
		self:comment("Club", { club = clubName })
	elseif comeback then
		self:comment("Remontada")
	else
		self:comment("Gol")
	end
	return scoringTeam
end

-- Nombre (filtrado) del club con 2+ miembros en un equipo, si lo hay (para {club}).
function Match:clubPlay(team: string): string?
	local counts = {}
	for _, slot in self.slots[team] do
		if slot.player and slot.player.Parent == Players then
			local clubId = ctx.PlayerData.clubIdOf(slot.player)
			if clubId then
				counts[clubId] = (counts[clubId] or 0) + 1
			end
		end
	end
	for clubId, n in counts do
		if n >= Config.ClubLeague.MinMembersSameTeam then
			return ctx.Club.nameOf(clubId)
		end
	end
	return nil
end

--[[
	Faltas (regla 13): se anotan siempre. Ley de la ventaja: si el equipo que recibe la falta conserva el
	balón 2 s, el juego sigue; si no, tiro libre para quien sufrió la falta, con el balón abrazado en el
	lugar de la falta (en el borde del área si fue dentro del área rival).
]]
function Match:onFoul(actor, kind: string, position: Vector3?, victim)
	local state = self.sm.state
	if self.mode == "Entreno" then
		self:broadcast("notice", { key = "falta_" .. kind })
		return
	end
	if state ~= "EnJuego" and state ~= "GolDeOro" then
		return
	end
	local t = now()
	local awarded = opposite(actor.team)
	local holder = self.ball.holder
	local advantage = holder ~= nil and holder.team == awarded and holder ~= victim
	local entry = self.fouls:record(t, actor.id, actor.team, kind, position, advantage)
	actor.stats.fouls = (actor.stats.fouls or 0) + 1
	self:broadcast("foul", {
		kind = kind,
		offenderId = actor.id,
		offenderName = actor.name,
		team = actor.team,
		awardedTo = entry.awardedTo,
		sinBin = entry.sinBin,
		count = entry.count,
		advantage = advantage,
		position = position,
	})
	self:comment(if entry.sinBin then "Expulsion" else "Falta")
	if entry.sinBin then
		self:sendToBench(actor)
		ctx.FeedbackRelay.expression(actor, "Expulsado")
		if actor.player then
			self:sendTo(actor.player, "notice", { key = "aviso_N-12", code = "N-12" }) -- 20 s al banquillo
		end
	end
	local fk = { team = entry.awardedTo, position = position or actor.root.Position, victim = victim }
	if advantage then
		-- Regla 13.2: el juego sigue; si el balón se pierde antes de 2 s, se pita el tiro libre.
		self.advantage = { fk = fk, start = t, holder = holder }
		return
	end
	self:callFreeKick(fk)
end

function Match:callFreeKick(fk)
	self.advantage = nil
	self.pendingFreeKick = fk
	self:freezeAll(true)
	if self.sm.state == "EnJuego" then
		self:transition("Falta")
	else
		self.goldenFoulAt = now() -- el gol de oro gestiona su propio tiro libre
	end
end

function Match:stepAdvantage()
	local adv = self.advantage
	if not adv then
		return
	end
	local holder = self.ball.holder
	local kept = holder ~= nil and holder.team == adv.fk.team
	local verdict = FoulRules.advantageState(kept, now() - adv.start, Config)
	if verdict == "ventaja" then
		self.advantage = nil
		self:broadcast("notice", { key = "ventaja" })
	elseif verdict == "tiro_libre" then
		self:callFreeKick(adv.fk)
	end
end

function Match:sendToBench(actor)
	ctx.Grab.releaseAll(actor, { silent = true })
	ctx.Body.forceUpright(actor)
	ctx.Body.setExpelled(actor, true) -- estado Expulsado (§2.11): su equipo juega con tres y sin bot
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
	local lp = self:localPos(fk.position)
	local side = Config.Teams[fk.team].side
	local x, z = FoulRules.freeKickSpot(lp.X, lp.Z, side, Config)
	local spot = self:world(Vector3.new(x, 0, z))
	-- Regla 13.3: el jugador que sufrió la falta recibe el balón abrazado (si no, el más cercano del equipo).
	local taker = nil
	if
		fk.victim
		and not fk.victim.removed
		and fk.victim.match == self
		and not self.fouls:isInSinBin(fk.victim.id, now())
	then
		taker = fk.victim
	else
		local best = math.huge
		for _, a in self:actors() do
			if a.team == fk.team and not self.fouls:isInSinBin(a.id, now()) then
				local d = (a.root.Position - spot).Magnitude
				if d < best then
					taker, best = a, d
				end
			end
		end
	end
	local goalDir = Vector3.new(-side, 0, 0)
	for _, a in self:actors() do
		ctx.Grab.releaseAll(a, { silent = true })
	end
	if taker then
		ctx.Actors.teleport(taker, CFrame.lookAt(spot, spot + goalDir))
		ctx.Body.forceUpright(taker)
	end
	-- Regla 13.4: rivales a 14 studs hasta que el balón se mueva o pasen 3 s.
	local F = Config.Field
	local minD = Config.Match.RespectDistance
	for _, a in self:actors() do
		if a.team ~= fk.team and not self.fouls:isInSinBin(a.id, now()) then
			local d = a.root.Position - spot
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude < minD then
				local dir = if flat.Magnitude > 0.5 then flat.Unit else -goalDir
				local np = spot + dir * (minD + 2)
				local nlp = self:localPos(np)
				nlp = Vector3.new(
					math.clamp(nlp.X, -F.Length / 2 + 3, F.Length / 2 - 3),
					0,
					math.clamp(nlp.Z, -F.Width / 2 + 3, F.Width / 2 - 3)
				)
				local wp = self:world(nlp)
				ctx.Actors.teleport(a, CFrame.lookAt(wp, spot))
				ctx.Body.forceUpright(a)
			end
		end
	end
	ctx.Ball.place(self.ball, spot + Vector3.new(0, Config.Ball.Diameter / 2 + 0.5, 0))
	if taker then
		self:giveHuggedBall(taker)
	end
	self:startRespect(spot, opposite(fk.team), "tiro_libre")
end

---------------------------------------------------------------------------
-- Gol de oro y tiros 1v1
---------------------------------------------------------------------------
--[[
	Tiros 1v1 (regla 16.4, Ranked y torneos): tres rondas por equipo, alternas. En cada una, un Corredor
	parte del centro con el balón abrazado contra el portero rival y tiene 8 s. Sin catapulta.
	Si siguen empatados, muerte súbita.
]]
function Match:startShootout()
	self.shootout = {
		round = 1,
		turn = self.kickoffTeam,
		scores = { A = 0, B = 0 },
		taken = { A = 0, B = 0 },
		attempt = nil,
		next = { A = 1, B = 1 },
	}
	self.flags.noCatapult = true
	self:comment("Tiros")
	self:nextShootoutAttempt()
end

function Match:nextShootoutAttempt()
	local so = self.shootout
	local team = so.turn
	local opp = opposite(team)
	local candidates = {}
	local keeper = nil
	for _, slot in self.slots[team] do
		if slot.actor and slot.position == "Corredor" then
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
			if slot.actor and slot.position ~= "Ancla" then
				table.insert(candidates, slot.actor)
			end
		end
	end
	local shooter = candidates[((so.next[team] - 1) % math.max(#candidates, 1)) + 1]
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
		local kp = self:world(Vector3.new(goal.x - goal.dir * 3, 0, 0))
		ctx.Actors.teleport(keeper, CFrame.lookAt(kp, kp - Vector3.new(goal.dir, 0, 0)))
	end
	if not shooter then
		return self:resolveShootoutAttempt(false)
	end
	local sp = self:world(Vector3.zero) -- desde el centro
	ctx.Actors.teleport(shooter, CFrame.lookAt(sp, sp + Vector3.new(goal.dir, 0, 0)))
	ctx.Ball.place(self.ball, sp + Vector3.new(0, Config.Ball.Diameter / 2 + 0.5, 0))
	self.ball.dead = false
	self:giveHuggedBall(shooter)
	so.attempt = { team = team, shooter = shooter, start = now() }
	self.folder:SetAttribute("ShootoutA", so.scores.A)
	self.folder:SetAttribute("ShootoutB", so.scores.B)
	self:broadcast("shootout", {
		team = team,
		shooterId = shooter.id,
		round = so.round,
		scores = so.scores,
		seconds = Config.Match.ShootoutTime,
	})
end

function Match:resolveShootoutAttempt(scored: boolean)
	local so = self.shootout
	local team = so.attempt and so.attempt.team or so.turn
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
	-- Muerte súbita: tras igualar el número de tiros, gana quien vaya por delante.
	if a == b and a >= R then
		if sa ~= sb then
			return self:finish("tiros")
		end
		if a >= R + Config.Match.ShootoutSuddenDeathMax then
			return self:finish("empate") -- tope de seguridad [PROTO]
		end
	end
	so.turn = opposite(team)
	so.round = math.max(a, b) + 1
	task.delay(1.2, function()
		if self.sm.state == "Tiros" and not self.finished then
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
				-- Regla 17.3: el equipo que juega con un bot (por una desconexión) pierde la mitad de los PL.
				local botOnOwnTeam = false
				for _, s2 in self.slots[team] do
					if s2.everBot and s2 ~= slot then
						botOnOwnTeam = true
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
					rivalTeamMMR = avg(teamMMR[opposite(team)]),
					ownTeamMMR = avg(teamMMR[team]),
					humanRivals = humanOpp,
					rivalsAllBots = humanOpp == 0,
					botOnOwnTeam = botOnOwnTeam,
					configVersion = Config.VERSION,
					teamClubs = teamClubs[team],
					goalDiff = math.abs(self.score.A - self.score.B),
					comeback = Scoring.isComeback(self.maxDeficit[team], outcome == "win"),
					mvp = mvpId == a.id,
					tutorial = self.flags.tutorial == true,
					counters = self:challengeCounters(a),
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
	-- Jugada del partido (DOC 06 §6.12): la de mayor puntuación; a igualdad, la más reciente.
	local highlight = nil
	for _, g in self.goalsLog do
		if
			not highlight
			or (g.score or 0) > (highlight.score or 0)
			or ((g.score or 0) == (highlight.score or 0) and g.t > highlight.t)
		then
			highlight = g
		end
	end
	if highlight then
		self:broadcast("replayMarker", {
			highlightId = self.id .. "-final",
			start = highlight.t - Config.Replay.BufferSeconds,
			finish = highlight.t,
			score = highlight.score,
			final = true,
		})
	end
	for player, summary in summaries do
		summary.highlightScore = if highlight then highlight.score else 0
		local rewards = ctx.Rewards.applyMatch(player, summary)
		self:sendTo(player, "results", {
			summary = summary,
			rewards = rewards,
			mvp = if mvpActor then { id = mvpActor.id, name = mvpActor.name, team = mvpActor.team } else nil,
			highlight = highlight,
			replay = Config.Match.PostMatchReplay,
			duration = Config.Match.ResultsDuration,
			rematchWindow = Config.Match.RematchVoteWindow,
		})
	end
	ctx.Club.rememberTeammates(self:humans()) -- invitaciones seguras: compañeros de los últimos 7 días
	ctx.Bus.fire("MatchEnd", { match = self, summaries = summaries })
end

-- Revancha (DOC 05 P-08): mismo grupo en otro servidor si al menos 6 de 8 aceptan en 10 s (R-05: una vez).
function Match:rematchNeeded(): number
	local humans = #self:humans()
	return math.min(Config.Match.RematchMinAccept, math.max(1, math.ceil(humans * Config.Match.RematchMinFraction)))
end

function Match:voteRematch(player: Player, yes: boolean?)
	if self.sm.state ~= "Resultados" or self.votes[player] ~= nil then
		return
	end
	if now() - (self.resultsAt or 0) > Config.Match.RematchVoteWindow then
		return
	end
	self.votes[player] = yes ~= false
	local n = 0
	for _, p in self:humans() do
		if self.votes[p] == true then
			n += 1
		end
	end
	ctx.Bus.fire("RematchVote", { match = self, player = player, accepted = yes ~= false })
	self:broadcast("rematchVotes", { votes = n, needed = self:rematchNeeded() })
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
		if self.votes[p] == true then
			votes += 1
		end
	end
	local rematch = #humans > 0 and votes >= self:rematchNeeded() and self.mode ~= "Tutorial"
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
				self:broadcast("notice", { key = "aviso_N-11", code = "N-11" })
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
					slot.everBot = true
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
-- Elementos del estadio como datos (DOC 03 §3.9–3.12) [D-40]
---------------------------------------------------------------------------
-- El reloj de cada elemento periódico y la compuerta de LiveOps son reglas puras (Logic/StadiumDefinition:
-- periodicStep, pendingWarn y gate), probadas en Lune.

-- [U-17] Aviso de un peligro: lleva su hora del servidor y lo que falta DE VERDAD para el disparo, y queda en los
-- atributos de la arena (el ambiente del cliente se sincroniza con ellos y quien entra tarde cae en la misma pose).
local function warnHazard(self, kind: string, remaining: number)
	local at = Workspace:GetServerTimeNow()
	local model = self.arena.model
	model:SetAttribute("HzKind", kind)
	model:SetAttribute("HzWarnFor", remaining)
	model:SetAttribute("HzWarnAt", at)
	self:broadcast("hazardWarn", { kind = kind, inSeconds = remaining, at = at })
end

local function stepHazards(self, _t: number)
	local hz = self.arena.hazard
	if not self.playStartedAt then
		return
	end
	local playing = self.sm.state == "EnJuego" or self.sm.state == "GolDeOro"
	if not playing then
		return
	end
	local elapsed = self.clock.elapsed
	local minWarning = Config.Stadiums.MinWarning
	self.hazardClock = self.hazardClock or StadiumDefinition.newClock()
	local clock = self.hazardClock
	-- [U-17] El juego se reanuda tras un gol o una falta: el reloj del partido estuvo parado y los clientes dieron
	-- por caducado el aviso que hubiera en curso. Se repite con lo que falta de verdad.
	local nowS = Workspace:GetServerTimeNow()
	local resumed = self.hazardStepAt ~= nil and nowS - self.hazardStepAt > Config.StadiumSkins.Presentation.ResumeGap
	self.hazardStepAt = nowS
	for i, el in hz.elements or {} do
		local key = el.kind .. i
		-- [§14.3] Interruptor «Ola de Playa». Apagado: ni aviso ni disparo; y un disparo nunca sale sin su aviso,
		-- aunque el interruptor se encienda entre medias (StadiumDefinition.gate, D-40).
		local on = el.kind ~= "Ola" or ctx.LiveOps.switchOn("OlaPlaya")
		if resumed then
			local left = StadiumDefinition.pendingWarn(clock, key, el, elapsed, minWarning)
			if left and on then
				warnHazard(self, el.kind, left)
			end
		end
		local what, remaining = StadiumDefinition.periodicStep(clock, key, el, elapsed, minWarning)
		if what and not StadiumDefinition.gate(clock, key, what, on) then
			continue
		end
		if what == "warn" then
			warnHazard(self, el.kind, remaining)
		elseif what == "fire" and el.kind == "Ola" then
			-- Playa (§3.10 #11): ola en las dos bandas a la vez; empuja hacia el centro y provoca Tambaleo,
			-- nunca Caída.
			local at = Workspace:GetServerTimeNow()
			self.arena.model:SetAttribute("HzFireAt", at)
			self:broadcast("hazard", { kind = "Ola", at = at })
			for _, a in self:actors() do
				local lp = self:localPos(a.root.Position)
				if a.zone == "Arena" and not a.frozen and not BodyStates.isOut(a.state) then
					local sgn = if lp.Z > 0 then -1 else 1
					ctx.Body.stumble(a, "ola")
					ctx.Body.push(a, Vector3.new(a.root.AssemblyLinearVelocity.X, 8, sgn * el.push), el.duration, 6)
				end
			end
			-- [§3.23] El balón suelto en una banda recibe 6 u hacia el centro.
			local blp = self:localPos(self.ball.part.Position)
			if not self.ball.holder and ctx.ArenaBuilder.zoneAt(self.arena, blp) == "Arena" then
				local sgn = if blp.Z > 0 then -1 else 1
				local v = self.ball.part.AssemblyLinearVelocity
				self.ball.part.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 4), v.Z + sgn * el.ballPush)
			end
		elseif what == "fire" and el.kind == "Canon" then
			-- Tejado (§3.23): los dos cañones a la vez; lo que esté en su chorro (6 studs) pasa a Lanzado con una
			-- trayectoria fija hasta su zona de aterrizaje (radio 4). Moderado: lanza, nunca derriba directamente.
			local at = Workspace:GetServerTimeNow()
			self.arena.model:SetAttribute("HzFireAt", at)
			self:broadcast("hazard", { kind = "Canon", at = at })
			local g = Config.Physics.Gravity
			for _, a in self:actors() do
				local lp = self:localPos(a.root.Position)
				local c = if a.frozen or lp.Y >= 8 then nil else StadiumDefinition.jetAt(self.arena.stadium, lp.X, lp.Z)
				if c then
					local vx, vy, vz = StadiumDefinition.cannonVelocity(c, { x = lp.X, z = lp.Z }, g)
					ctx.Body.launch(a, Vector3.new(vx, vy, vz), "canon")
					if a.flight then
						a.flight.bounced = true -- catapulta con rebote en el chorro (nivel 3)
					end
					if a.player then
						a.stats.cannonUsed = (a.stats.cannonUsed or 0) + 1
					end
				end
			end
			local blp = self:localPos(self.ball.part.Position)
			local bc = if self.ball.holder or blp.Y >= 8
				then nil
				else StadiumDefinition.jetAt(self.arena.stadium, blp.X, blp.Z)
			if bc then
				local vx, vy, vz = StadiumDefinition.cannonVelocity(bc, { x = blp.X, z = blp.Z }, g)
				self.ball.part.AssemblyLinearVelocity = Vector3.new(vx, vy, vz) -- pase con el cañón (jugada 18)
				self.ball.lastCannon = bc.id
			end
		end
	end
end

-- Regla 12: solo el Portero-Ancla abraza en su área; un defensor que no sea el portero no puede pasar más
-- de 3 s seguidos en su área (la sexta falta, D-17). La cuenta se reinicia al salir.
local function stepAreas(self, dt: number)
	for _, a in self:actors() do
		if
			a.position ~= "Ancla"
			and not a.frozen
			and self:isInOwnArea(a)
			and not BodyStates.isDown(a.state)
			and not BodyStates.isOut(a.state)
		then
			self.areaTime[a] = (self.areaTime[a] or 0) + dt
			if
				FoulRules.areaStayExceeded(
					self.areaTime[a],
					false,
					self.areaCalled and self.areaCalled[a] == true,
					Config
				)
			then
				self.areaCalled = self.areaCalled or {}
				self.areaCalled[a] = true
				ctx.Bus.fire("Foul", { actor = a, kind = "PermanenciaArea", position = a.root.Position })
			end
			-- 12.1: si no es el portero, el abrazo en su área se convierte en llevar de lado.
			local ball = self.ball
			if ball.holder == a and ball.mode == "hug" then
				ctx.Grab.release(a.hands.L, { silent = true })
			end
		else
			self.areaTime[a] = 0
			if self.areaCalled then
				self.areaCalled[a] = nil
			end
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
	if ball.dead or ball.upperTouch then
		return nil -- [U-16] viene rebotado del techo o de la banda de goma: tiro fallido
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

-- Regla 6: si el balón sale del recinto cae a 10 studs hacia dentro del punto más cercano.
local function checkBallOut(self)
	local ball = self.ball
	if ball.holder then
		return
	end
	local lp = self:localPos(ball.part.Position)
	local F = Config.Field
	local hx, hz = F.Length / 2, F.Width / 2
	local inGoalMouth = math.abs(lp.Z) <= F.GoalWidth / 2 and lp.Y <= F.GoalHeight + 2
	local out = math.abs(lp.Z) > hz + 2
		or (math.abs(lp.X) > hx + 2 and not inGoalMouth)
		or lp.Y < -8
		or lp.Y > F.CeilingHeight + 10
	if out then
		local inset = Config.Ball.OutOfBoundsInset
		local x = math.clamp(lp.X, -hx + inset, hx - inset)
		local z = math.clamp(lp.Z, -hz + inset, hz - inset)
		ctx.Ball.neutralDrop(ball, self:world(Vector3.new(x, 0, z)))
		self:broadcast("notice", { key = "bote_neutral" })
	end
end

function Match:neutralDropNear()
	local F = Config.Field
	local lp = self:localPos(self.ball.part.Position)
	local inset = Config.Ball.OutOfBoundsInset
	local x = math.clamp(lp.X, -F.Length / 2 + inset, F.Length / 2 - inset)
	local z = math.clamp(lp.Z, -F.Width / 2 + inset, F.Width / 2 - inset)
	ctx.Ball.neutralDrop(self.ball, self:world(Vector3.new(x, 0, z)))
	self:broadcast("notice", { key = "bote_neutral" })
end

-- PH-76: un Blandito fuera del campo reaparece a los 3 s en su campo.
local function stepOutOfField(self, t: number)
	local F = Config.Field
	for _, a in self:actors() do
		if BodyStates.isOut(a.state) or a.frozen then
			a.outSince = nil
			continue
		end
		local lp = self:localPos(a.root.Position)
		local out = math.abs(lp.Z) > F.Width / 2 + 3 or math.abs(lp.X) > F.Length / 2 + F.GoalNetDepth + 2 or lp.Y < -10
		if out then
			a.outSince = a.outSince or t
			if t - a.outSince >= Config.Match.OutOfFieldRespawn then
				a.outSince = nil
				local spawn = self:world(ctx.ArenaBuilder.spawnLocal(a.team, a.position, 1))
				ctx.Actors.teleport(a, CFrame.lookAt(spawn, spawn + Vector3.new(-self.arena.goals[a.team].dir, 0, 0)))
				ctx.Body.forceUpright(a)
			end
		else
			a.outSince = nil
		end
	end
end

-- Regla 18.1: «Desatascar» reaparece en su línea de portería en 3 s (enfriamiento de 15 s en Intents).
function Match:requestUnstuck(actor)
	local state = self.sm.state
	if state ~= "EnJuego" and state ~= "GolDeOro" then
		return
	end
	-- R-06: no en el área rival con el balón.
	if self.ball.holder == actor and self:inArea(opposite(actor.team), self:localPos(actor.root.Position)) then
		return
	end
	self.unstuck[actor] = now() + Config.Match.UnstuckDelay
	if actor.player then
		self:sendTo(actor.player, "notice", { key = "aviso_N-24", code = "N-24", seconds = Config.Match.UnstuckDelay })
	end
end

local function stepUnstuck(self, t: number)
	for actor, at in self.unstuck do
		if t >= at then
			self.unstuck[actor] = nil
			if not actor.removed and actor.match == self and not BodyStates.isOut(actor.state) then
				local goal = self.arena.goals[actor.team]
				local p = self:world(Vector3.new(goal.x - goal.dir * 2, 0, 0))
				ctx.Actors.teleport(actor, CFrame.lookAt(p, p - Vector3.new(goal.dir, 0, 0)))
				ctx.Body.forceUpright(actor)
			end
		end
	end
end

-- Regla 15.1: sin entrada durante 30 s, un bot toma el control y el jugador queda marcado como ausente.
local function stepInactivity(self, t: number)
	local playing = self.sm.state == "EnJuego" or self.sm.state == "GolDeOro"
	for _, a in self:actors() do
		if a.player and not a.isBot then
			local idle = t - (a.lastInputAt or t)
			if playing and not a.botControl and idle >= Config.Match.InactivityBotAfter then
				a.botControl = true
				a.absences = (a.absences or 0) + 1
				ctx.Actors.setAttr(a, "Absent", true)
				self:sendTo(a.player, "notice", { key = "aviso_N-10", code = "N-10" })
				-- DOC 06 §6.13: ausencia repetida en Ranked = como un abandono.
				if self.ranked and a.absences >= 2 then
					ctx.PlayerData.recordAbandon(a.player)
				end
			elseif a.botControl and idle < 1 then
				a.botControl = false
				ctx.Actors.setAttr(a, "Absent", false)
			end
		end
	end
end

-- Regla 18.3: un equipo sin humanos → el partido termina (cuenta como abandono para quien se fue).
local function teamWithoutHumans(self): boolean
	if self.mode == "Entreno" or self.mode == "Tutorial" then
		return false
	end
	local hadHumans = false
	for _, team in { "A", "B" } do
		local humans = 0
		for _, slot in self.slots[team] do
			if slot.userId then
				hadHumans = true
			end
			if slot.player and slot.player.Parent == Players and slot.actor and not slot.actor.isBot then
				humans += 1
			end
		end
		if hadHumans and humans == 0 then
			local everHad = false
			for _, slot in self.slots[team] do
				if slot.userId or slot.everBot then
					everHad = true
				end
			end
			if everHad then
				return true
			end
		end
	end
	return false
end

-- Contadores de retos (DOC 07 §7.7) de un actor en este partido.
function Match:challengeCounters(a)
	local st = a.stats
	return {
		Cadena = st.tech_Cadena or 0,
		Catapulta = st.tech_Catapulta or 0,
		Rescate = st.tech_Rescate or 0,
		partidoMuelle = if a.position == "Muelle" then 1 else 0,
		paradasAncla = if a.position == "Ancla" then (st.saves or 0) else 0,
		golNieve = if self.stadium == "Nieve" then (st.goals or 0) else 0,
		canonTejado = if self.stadium == "Tejado" then (st.cannonUsed or 0) else 0,
		victoria = if self:winner() == a.team then 1 else 0,
		pasesManoRecibidos = st.handPassesReceived or 0,
	}
end

-- R-04: «Listo» en la presentación; si todos los humanos lo pulsan, empieza antes.
function Match:setReady(actor)
	if self.sm.state ~= "Presentacion" or not actor.player then
		return
	end
	self.ready[actor.player] = true
	local humans = self:humans()
	local n = 0
	for _, p in humans do
		if self.ready[p] then
			n += 1
		end
	end
	self:broadcast("readyCount", { ready = n, total = #humans })
end

local function allReady(self): boolean
	local humans = self:humans()
	if #humans == 0 then
		return false
	end
	for _, p in humans do
		if not self.ready[p] then
			return false
		end
	end
	return true
end

-- R-02: marcar el balón (2 s, visible para el equipo).
function Match:markBall(actor)
	local state = self.sm.state
	if state ~= "EnJuego" and state ~= "GolDeOro" then
		return
	end
	local pos = self.ball.part.Position
	for _, slot in self.slots[actor.team] do
		if slot.player and slot.player.Parent == Players then
			self:sendTo(
				slot.player,
				"markBall",
				{ by = actor.id, position = pos, duration = Config.Gestures.MarkBallDuration }
			)
		end
	end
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
	stepInactivity(self, t)
	stepUnstuck(self, t)
	for _, id in self.fouls:releaseExpired(t) do
		for _, a in self:actors() do
			if a.id == id then
				-- Regla 14: vuelve al campo con la cuenta de faltas a cero.
				ctx.Actors.setAttr(a, "SinBinUntil", 0)
				ctx.Body.setExpelled(a, false)
				local lp = ctx.ArenaBuilder.spawnLocal(a.team, a.position, 1)
				local wp = self:world(lp)
				ctx.Actors.teleport(a, CFrame.new(wp))
				a.frozen = not (state == "EnJuego" or state == "GolDeOro")
				ctx.Actors.setAttr(a, "Frozen", a.frozen)
			end
		end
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
	-- Recta final (E-08): solo música, cámara y comentaristas.
	local recta = self.mode ~= "Entreno" and self.clock:isRectaFinal()
	if recta ~= self.folder:GetAttribute("RectaFinal") then
		self.folder:SetAttribute("RectaFinal", recta)
		if recta then
			self:comment("RectaFinal")
			self:broadcast("rectaFinal", {})
		end
	end

	if (state == "EnJuego" or state == "GolDeOro" or state == "Saque") and teamWithoutHumans(self) then
		self:finish("equipo_sin_humanos")
		return
	end

	if state == "Presentacion" then
		if since >= Config.Match.PresentationDuration or allReady(self) then
			if not self.ranked then
				self:ensureGoalkeepers()
			end
			self:transition("Saque")
			self:placeAtKickoff()
			self:startKickoff("half", self.kickoffTeam)
		end
	elseif state == "Saque" then
		local countdown = if self.restartKind == "freekick" then 1.2 else Config.Match.KickoffCountdown
		if since >= countdown then
			self:transition("EnJuego")
			self:freezeAll(false)
			self.ball.part.Anchored = false
			self.playStartedAt = self.playStartedAt or t
			if self.restartKind == "half" then
				self:comment("Inicio")
			elseif self.restartKind == "goal" then
				self:startRespect(self:world(Vector3.zero), opposite(self.kickoffTeam), "saque")
			end
			self.restartKind = "play"
		end
	elseif state == "EnJuego" then
		self:stepRespect()
		self:stepAdvantage()
		stepAreas(self, dt)
		stepHazards(self, t)
		stepOutOfField(self, t)
		checkBallOut(self)
		local defending = self:checkGoal()
		if defending then
			local scoringTeam = self:onGoal(defending)
			self.kickoffTeam = opposite(scoringTeam) -- saca quien recibió el gol (regla 5.2)
			self.advantage = nil
			self.respect = nil
			self:transition("Gol")
			return
		end
		if self.mode ~= "Entreno" then
			if self.clock.half == 1 and self.clock:halfOver() then
				self:transition("Descanso")
				self:freezeAll(true)
				self.advantage = nil
				self:broadcast("halftime", { duration = self.halftime })
				if Config.Positions.HalftimeProposal then
					self:proposeHalftimeSwaps()
				end
			elseif self.clock:isFullTime() then
				local nextState = MSM.afterFullTime(self.score.A, self.score.B)
				if nextState == "GolDeOro" then
					self:transition("GolDeOro")
					self.goldenAt = t
					self.goldenKickoffAt = t
					self:placeAtKickoff()
					ctx.Ball.neutralDrop(self.ball, self:world(Vector3.zero))
					self:freezeAll(true)
					self:comment("GolDeOro")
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
		if self.proposalUntil and t >= self.proposalUntil then
			self:applyHalftimeSwaps()
		end
		if since >= self.halftime then
			if self.proposalUntil then
				self:applyHalftimeSwaps()
			end
			self.clock:startSecondHalf()
			self.folder:SetAttribute("Half", 2)
			self:transition("Saque")
			self:startKickoff("half", self.kickoffTeam)
		end
	elseif state == "Gol" then
		if since >= Config.Match.GoalCelebration then
			self.replaySkipped = {}
			self.replaySkips = 0
			self:transition("Repeticion")
			local g = self.goalsLog[#self.goalsLog]
			self:broadcast(
				"replay",
				{ at = g and g.t or Workspace:GetServerTimeNow(), length = Config.Match.GoalReplay }
			)
		end
	elseif state == "Repeticion" then
		if
			since >= Config.Match.GoalReplay
			or (self.replaySkips and self.replaySkips >= #self:humans() and #self:humans() > 0)
		then
			self.replaySkips = 0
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
				self.ball.part.Anchored = false
			end
			self:stepRespect()
			self:stepAdvantage()
			stepAreas(self, dt)
			stepHazards(self, t)
			stepOutOfField(self, t)
			checkBallOut(self)
			local defending = self:checkGoal()
			if defending then
				self:onGoal(defending)
				self:finish("gol_de_oro")
				return
			end
			if t - self.goldenAt >= Config.Match.GoldenGoalDuration + Config.Match.KickoffCountdown then
				-- Regla 16.3–16.4 (D-25): Casual acaba en empate; Ranked y torneos, tiros 1v1.
				local mode = if self.flags.tournament then "Torneo" else self.mode
				local nextState = MSM.afterGoldenGoal(self.score.A, self.score.B, mode, Config.Match.ShootoutModes)
				if nextState == "Tiros" then
					self:transition("Tiros")
					self:startShootout()
				else
					self:finish("empate")
				end
			end
		end
	elseif state == "Tiros" then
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

-- Saltar la repetición tras un gol (DOC 05 P-07: 4 s que se saltan pulsando).
function Match:skipReplay(player: Player)
	if self.sm.state ~= "Repeticion" then
		return
	end
	self.replaySkipped = self.replaySkipped or {}
	if not self.replaySkipped[player] then
		self.replaySkipped[player] = true
		self.replaySkips = (self.replaySkips or 0) + 1
	end
end

return Match
