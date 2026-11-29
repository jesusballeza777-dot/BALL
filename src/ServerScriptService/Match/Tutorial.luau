--[[
	Tutorial — los primeros cinco minutos (DOC 05 §5.4; DOC 10 US-05 "Aprendo en 90 s sin leer").

	Vestuario → (primer agarre) PasilloBalon → MiniCatapulta → Tunel → (t = 90 s) PartidoBots
	PartidoBots ⇄ PropiaPuerta (primer placaje) → Resultados
	· 0–10 s: Don Relleno lanza un cojín y el jugador lo agarra con la mano derecha.
	· 10–40 s: lleva el balón hasta una cesta.
	· 40–70 s: un bot lo catapulta: «¡Has volado!».
	· 70–90 s: túnel y presentación de los calcetines.
	· 90 s: partido contra bots (canon). El primer placaje falla siempre y acaba en gol en propia
	  puerta (canon). Don Relleno: «Así empiezan las leyendas». Los bots dejan marcar al menos una vez.
	· 5:00: primer cosmético y botón de «Otra partida».
	Las indicaciones son iconos + texto mínimo; nunca se regaña.
]]

local Workspace = game:GetService("Workspace")

local Tutorial = {}

local ctx, Config, Geometry, BotBrain
local sessions: { [Player]: any } = {}
local usedSlots: { [number]: boolean } = {}

function Tutorial.init(c)
	ctx = c
	Config = c.Config
	Geometry = require(c.Shared.Util.Geometry)
	BotBrain = require(c.Shared.Logic.BotBrain)

	ctx.Bus.on("Grab", function(e)
		local s = e.actor.player and sessions[e.actor.player]
		if s and s.step == "Vestuario" and s.cushion and e.target == s.cushion then
			ctx.Telemetry.event(e.actor.player, "first_grab", { hand = e.hand.side })
			Tutorial.advance(s, "PasilloBalon")
		end
	end)
	ctx.Bus.on("CatapultLand", function(e)
		local P = e.flight.projectile
		local s = P.player and sessions[P.player]
		if s and s.step == "MiniCatapulta" then
			s.flown = true
			Tutorial.don(s, "don_volado")
			Tutorial.comment(s, "C-040", "Rayas")
			task.delay(2.5, function()
				if s.step == "MiniCatapulta" then
					Tutorial.advance(s, "Tunel")
				end
			end)
		end
	end)
	ctx.Bus.on("TutorialTackleFailed", function(e)
		local player = e.actor.player
		local s = player and sessions[player]
		if s and s.match and s.step == "PartidoBots" then
			Tutorial.ownGoal(s)
		end
	end)
	ctx.Bus.on("Goal", function(e)
		local m = e.match
		if not m.flags.tutorial then
			return
		end
		if e.scorer and e.scorer.player and not e.ownGoal then
			m.flags.humanScored = true
		end
		local s
		for _, sess in sessions do
			if sess.match == m then
				s = sess
			end
		end
		if s and s.step == "PropiaPuerta" then
			Tutorial.don(s, "don_leyendas")
			s.step = "PartidoBots"
			ctx.Telemetry.tutorialStep(s.player, 6, "PropiaPuerta")
		end
	end)
end

local function now()
	return os.clock()
end

local function send(s, kind: string, payload)
	ctx.Net.get("MatchEvent"):FireClient(s.player, kind, payload, "tutorial")
end

function Tutorial.don(s, key: string)
	send(s, "don", { key = key })
end

function Tutorial.comment(s, id: string, speaker: string)
	send(s, "comment", { id = id, speaker = speaker })
end

function Tutorial.isActive(player: Player): boolean
	return sessions[player] ~= nil
end

---------------------------------------------------------------------------
-- Construcción del recorrido
---------------------------------------------------------------------------
--[[
	Don Relleno (DOC 03 §3.5, Vol. II): oso marrón de pana, un ojo de botón negro y otro azul, distinto;
	gorra de entrenador, chándal de punto, silbato colgado y un parche en la barriga con la «R» de la
	tienda. Mide 9 studs (Config.DonRelleno.Height): más grande que un Blandito, se distingue en cualquier
	escena. Las medidas están pensadas para 9 studs y se escalan si cambia la altura.
]]
local function buildDonRelleno(parent: Instance, pos: Vector3, look: Vector3)
	local P = ctx.ArenaBuilder.part
	local Brand = Config.UI.Brand
	local k = Config.DonRelleno.Height / 9
	local model = Instance.new("Model")
	model.Name = "DonRelleno"
	model:SetAttribute("DonRelleno", true)
	local pana = Color3.fromRGB(140, 92, 54) -- pana marrón
	local panaClara = Color3.fromRGB(205, 160, 110)
	local chandal = Brand.AzulVaquero
	local cf = CFrame.lookAt(pos, pos + look)
	local function at(x: number, y: number, z: number)
		return cf * CFrame.new(x * k, y * k, z * k)
	end
	local function sz(x: number, y: number?, z: number?)
		return Vector3.new(x, y or x, z or x) * k
	end
	local fabric = Enum.Material.Fabric
	-- Patas.
	for _, sx in { -1, 1 } do
		P(model, {
			name = "Pata",
			shape = Enum.PartType.Ball,
			size = sz(1.9, 1.3, 2.2),
			cframe = at(sx * 1.3, 0.65, -0.3),
			color = pana,
			material = fabric,
			collide = false,
		})
		P(model, {
			name = "Pernera",
			shape = Enum.PartType.Cylinder,
			size = sz(1.3, 1.7, 1.7),
			cframe = at(sx * 1.3, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
			color = chandal,
			material = fabric,
			collide = false,
		})
	end
	-- Cuerpo con el chándal de punto (rayas blancas en los costados).
	P(model, {
		name = "Cuerpo",
		shape = Enum.PartType.Ball,
		size = sz(4.6, 4.4, 4.0),
		cframe = at(0, 3.6, 0),
		color = chandal,
		material = fabric,
		collide = true,
	})
	for _, sx in { -1, 1 } do
		P(model, {
			name = "RayaChandal",
			size = sz(0.18, 3.2, 0.5),
			cframe = at(sx * 2.2, 3.6, 0),
			color = Brand.CremaHilo,
			material = fabric,
			collide = false,
		})
	end
	-- Parche de la barriga con la «R» de la tienda.
	local patch = P(model, {
		name = "ParcheR",
		shape = Enum.PartType.Cylinder,
		size = sz(0.2, 1.6, 1.6),
		cframe = at(0, 3.3, -1.95) * CFrame.Angles(0, math.rad(90), 0),
		color = Brand.CremaHilo,
		material = fabric,
		collide = false,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Left
	gui.CanvasSize = Vector2.new(200, 200)
	gui.LightInfluence = 1
	local r = Instance.new("TextLabel")
	r.BackgroundTransparency = 1
	r.Size = UDim2.fromScale(1, 1)
	r.Text = "R"
	r.Font = Enum.Font.FredokaOne
	r.TextScaled = true
	r.TextColor3 = Brand.RojoTrapo
	r.Parent = gui
	gui.Parent = patch
	-- Cabeza de pana con hocico, nariz y orejas.
	P(model, {
		name = "Cabeza",
		shape = Enum.PartType.Ball,
		size = sz(3.4),
		cframe = at(0, 6.9, 0),
		color = pana,
		material = fabric,
		collide = false,
	})
	P(model, {
		name = "Hocico",
		shape = Enum.PartType.Ball,
		size = sz(1.5, 1.2, 1.3),
		cframe = at(0, 6.5, -1.5),
		color = panaClara,
		material = fabric,
		collide = false,
	})
	P(model, {
		name = "Nariz",
		shape = Enum.PartType.Ball,
		size = sz(0.55),
		cframe = at(0, 6.75, -2.15),
		color = Color3.fromRGB(40, 30, 30),
		collide = false,
	})
	for _, sx in { -1, 1 } do
		P(model, {
			name = "Oreja",
			shape = Enum.PartType.Ball,
			size = sz(1.2, 1.2, 0.6),
			cframe = at(sx * 1.45, 8.1, 0.1),
			color = pana,
			material = fabric,
			collide = false,
		})
		P(model, {
			name = "Remiendo",
			size = sz(0.5, 0.5, 0.08),
			cframe = at(sx * 1.2, 6.6 + sx * 0.4, -1.2) * CFrame.Angles(0, 0, math.rad(20 * sx)),
			color = panaClara,
			material = fabric,
			collide = false,
		})
	end
	-- Un ojo de botón negro y otro azul, distinto (más grande).
	P(model, {
		name = "OjoBotonNegro",
		shape = Enum.PartType.Cylinder,
		size = sz(0.2, 0.6, 0.6),
		cframe = at(-0.65, 7.35, -1.55) * CFrame.Angles(0, math.rad(90), 0),
		color = Color3.fromRGB(25, 25, 30),
		collide = false,
	})
	P(model, {
		name = "OjoBotonAzul",
		shape = Enum.PartType.Cylinder,
		size = sz(0.2, 0.85, 0.85),
		cframe = at(0.7, 7.4, -1.5) * CFrame.Angles(0, math.rad(90), 0),
		color = Color3.fromRGB(60, 130, 220),
		collide = false,
	})
	-- Gorra de entrenador (copa + visera); la parte más alta queda a 9 studs.
	P(model, {
		name = "Gorra",
		shape = Enum.PartType.Ball,
		size = sz(3.2, 1.5, 3.2),
		cframe = at(0, 8.25, 0),
		color = Brand.RojoTrapo,
		material = fabric,
		collide = false,
	})
	P(model, {
		name = "Visera",
		size = sz(2.0, 0.15, 1.2),
		cframe = at(0, 7.85, -1.75),
		color = Brand.RojoTrapo,
		material = fabric,
		collide = false,
	})
	P(model, {
		name = "BotonGorra",
		shape = Enum.PartType.Ball,
		size = sz(0.3),
		cframe = at(0, 8.85, 0),
		color = Brand.AmarilloBoton,
		collide = false,
	})
	-- Silbato colgado del cuello.
	P(model, {
		name = "Cordon",
		size = sz(0.08, 1.4, 0.08),
		cframe = at(0.45, 4.9, -1.85) * CFrame.Angles(0, 0, math.rad(-15)),
		color = Color3.fromRGB(30, 30, 30),
		collide = false,
	})
	P(model, {
		name = "Silbato",
		shape = Enum.PartType.Cylinder,
		size = sz(0.8, 0.45, 0.45),
		cframe = at(0.65, 4.2, -2.0),
		color = Brand.AmarilloBoton,
		material = Enum.Material.Metal,
		collide = false,
	})
	-- Brazos con mangas del chándal y zarpas de pana.
	for _, sx in { -1, 1 } do
		P(model, {
			name = "Manga",
			shape = Enum.PartType.Ball,
			size = sz(1.5, 2.4, 1.5),
			cframe = at(sx * 2.6, 4.0, -0.3) * CFrame.Angles(0, 0, math.rad(-20 * sx)),
			color = chandal,
			material = fabric,
			collide = false,
		})
		P(model, {
			name = "Zarpa",
			shape = Enum.PartType.Ball,
			size = sz(1.2),
			cframe = at(sx * 3.0, 2.9, -0.5),
			color = pana,
			material = fabric,
			collide = false,
		})
	end
	model.Parent = parent
	return model
end

Tutorial.buildDonRelleno = buildDonRelleno

local function buildCourse(origin: Vector3, id: string)
	local P = ctx.ArenaBuilder.part
	local model = Instance.new("Model")
	model.Name = "Tutorial_" .. id
	local wood = Enum.Material.WoodPlanks
	local floorCol = Color3.fromRGB(214, 190, 150)
	local wallCol = Color3.fromRGB(176, 38, 47)
	local function floor(center: Vector3, size: Vector3, color: Color3?)
		P(model, {
			name = "Suelo",
			size = Vector3.new(size.X, 2, size.Z),
			cframe = CFrame.new(origin + center - Vector3.new(0, 1, 0)),
			color = color or floorCol,
			material = wood,
			group = "TB_Floor",
			floor = true,
		})
	end
	local function wall(center: Vector3, size: Vector3, color: Color3?)
		P(model, {
			name = "Pared",
			size = size,
			cframe = CFrame.new(origin + center + Vector3.new(0, size.Y / 2, 0)),
			color = color or wallCol,
			material = Enum.Material.Fabric,
		})
	end
	-- Vestuario (40×30)
	floor(Vector3.new(0, 0, 0), Vector3.new(40, 0, 30))
	wall(Vector3.new(0, 0, 15.5), Vector3.new(40, 12, 1))
	wall(Vector3.new(-20.5, 0, 0), Vector3.new(1, 12, 30))
	wall(Vector3.new(20.5, 0, 0), Vector3.new(1, 12, 30))
	for i = -3, 3 do
		P(model, {
			name = "Taquilla",
			size = Vector3.new(4, 9, 2),
			cframe = CFrame.new(origin + Vector3.new(i * 5, 4.5, 14)),
			color = Color3.fromHSV((i + 3) / 7, 0.35, 0.95),
			material = Enum.Material.SmoothPlastic,
		})
	end
	-- Pasillo del balón (14 de ancho)
	floor(Vector3.new(0, 0, -45), Vector3.new(16, 0, 60))
	wall(Vector3.new(-8.5, 0, -45), Vector3.new(1, 10, 60))
	wall(Vector3.new(8.5, 0, -45), Vector3.new(1, 10, 60))
	local basket = origin + Vector3.new(0, 0, -70)
	P(model, {
		name = "Cesta",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.6, 14, 14),
		cframe = CFrame.new(basket + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromRGB(240, 200, 90),
		material = Enum.Material.Fabric,
		collide = false,
	})
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		P(model, {
			name = "CestaBorde",
			size = Vector3.new(1.2, 3, 4.6),
			cframe = CFrame.new(basket + Vector3.new(math.cos(a) * 7.2, 1.5, math.sin(a) * 7.2))
				* CFrame.Angles(0, -a, 0),
			color = Color3.fromRGB(200, 150, 70),
			material = Enum.Material.Fabric,
		})
	end
	-- Mini catapulta (40×40) con colchoneta
	floor(Vector3.new(0, 0, -100), Vector3.new(40, 0, 40))
	wall(Vector3.new(-20.5, 0, -100), Vector3.new(1, 10, 40))
	wall(Vector3.new(20.5, 0, -100), Vector3.new(1, 10, 40))
	local matCenter = origin + Vector3.new(0, 0.6, -116)
	P(model, {
		name = "Colchoneta",
		size = Vector3.new(18, 1.2, 12),
		cframe = CFrame.new(matCenter),
		color = Color3.fromRGB(120, 200, 255),
		material = Enum.Material.SmoothPlastic,
		group = "TB_Floor",
		floor = true,
		physics = PhysicalProperties.new(0.5, 0.3, 0.9, 1, 100),
	})
	-- Túnel
	floor(Vector3.new(0, 0, -145), Vector3.new(14, 0, 40), Color3.fromRGB(90, 70, 60))
	wall(Vector3.new(-7.5, 0, -145), Vector3.new(1, 11, 40), Color3.fromRGB(60, 40, 40))
	wall(Vector3.new(7.5, 0, -145), Vector3.new(1, 11, 40), Color3.fromRGB(60, 40, 40))
	P(model, {
		name = "TechoTunel",
		size = Vector3.new(16, 1, 40),
		cframe = CFrame.new(origin + Vector3.new(0, 11.5, -145)),
		color = Color3.fromRGB(60, 40, 40),
		material = Enum.Material.Fabric,
	})
	for k = 0, 5 do
		P(model, {
			name = "Luz",
			size = Vector3.new(2, 0.3, 2),
			cframe = CFrame.new(origin + Vector3.new(0, 11, -130 - k * 6)),
			color = Color3.fromRGB(255, 230, 160),
			material = Enum.Material.Neon,
			collide = false,
			query = false,
		})
	end
	P(model, {
		name = "Puerta",
		size = Vector3.new(14, 11, 1),
		cframe = CFrame.new(origin + Vector3.new(0, 5.5, -165.5)),
		color = Color3.fromRGB(255, 255, 255),
		material = Enum.Material.Neon,
		transparency = 0.3,
	})
	buildDonRelleno(model, origin + Vector3.new(0, 0, -8), Vector3.new(0, 0, 1))
	model.Parent = Workspace
	return model, basket, matCenter
end

---------------------------------------------------------------------------
-- Sesión
---------------------------------------------------------------------------
local function allocate(): (Vector3, number)
	local slot = 0
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true
	return Vector3.new(-1400 - slot * 240, 0, 0), slot
end

function Tutorial.start(player: Player)
	if sessions[player] then
		return
	end
	local origin, slot = allocate()
	local model, basket, matCenter = buildCourse(origin, tostring(player.UserId))
	local actor = ctx.Actors.fromPlayer(player) or ctx.Lobby.createPlayerActor(player, true)
	local s = {
		player = player,
		actor = actor,
		origin = origin,
		slot = slot,
		model = model,
		basket = basket,
		matCenter = matCenter,
		step = "Vestuario",
		startedAt = now(),
		stepAt = now(),
	}
	sessions[player] = s
	local spawn = origin + Vector3.new(0, 0, 8)
	if actor.model.Parent then
		ctx.Actors.teleport(actor, CFrame.lookAt(spawn, spawn - Vector3.new(0, 0, 1)))
	else
		ctx.Actors.spawn(actor, CFrame.lookAt(spawn, spawn - Vector3.new(0, 0, 1)))
	end
	player:SetAttribute("Tutorial", "Vestuario")
	ctx.Telemetry.tutorialStep(player, 1, "Vestuario")
	send(s, "tutorial", { step = "Vestuario", prompt = "tut_agarra", icon = "mano_D" })
	Tutorial.don(s, "don_hola")
	-- El cojín llega volando a los 1,5 s.
	task.delay(1.5, function()
		if sessions[player] ~= s or s.step ~= "Vestuario" then
			return
		end
		local from = origin + Vector3.new(0, 7, -6)
		local cushion =
			ctx.Ball.new(nil, model, from, { diameter = 2.4, name = "Cojin", color = Color3.fromRGB(255, 150, 170) })
		s.cushion = cushion
		actor.tutorialBalls = { cushion }
		local target = actor.root.Position + actor.root.CFrame.LookVector * 3 + Vector3.new(1.2, 0.5, 0)
		cushion.part.AssemblyLinearVelocity = Geometry.ballisticVelocity(from, target, 0.9, Workspace.Gravity)
	end)
end

function Tutorial.advance(s, step: string)
	s.step = step
	s.stepAt = now()
	local player = s.player
	local actor = s.actor
	player:SetAttribute("Tutorial", step)
	local idx = table.find(Config.Tutorial.Steps, step) or 0
	ctx.Telemetry.tutorialStep(player, idx, step)
	ctx.Grab.releaseAll(actor, { silent = true })
	if step == "PasilloBalon" then
		Tutorial.don(s, "don_bien")
		if s.cushion then
			ctx.Ball.destroy(s.cushion)
			s.cushion = nil
		end
		local start = s.origin + Vector3.new(0, 0, -18)
		ctx.Actors.teleport(actor, CFrame.lookAt(start, start - Vector3.new(0, 0, 1)))
		local ball = ctx.Ball.new(nil, s.model, s.origin + Vector3.new(0, Config.Ball.Diameter / 2 + 1, -26))
		s.ball = ball
		actor.tutorialBalls = { ball }
		task.delay(0.8, function()
			Tutorial.don(s, "don_cesta")
		end)
		send(s, "tutorial", { step = step, prompt = "tut_lleva", icon = "balon", target = s.basket })
	elseif step == "MiniCatapulta" then
		if s.ball then
			ctx.Ball.destroy(s.ball)
			s.ball = nil
		end
		actor.tutorialBalls = {}
		local start = s.origin + Vector3.new(0, 0, -92)
		ctx.Actors.teleport(actor, CFrame.lookAt(start, start - Vector3.new(0, 0, 1)))
		actor.flags.noCancel = true
		local bot = ctx.Actors.create({ name = "Muelle", isBot = true, position = "Muelle", cosmetics = "" })
		bot.brain = nil
		local bs = s.origin + Vector3.new(4, 0, -84)
		ctx.Actors.spawn(bot, CFrame.lookAt(bs, start))
		s.bot = bot
		send(s, "tutorial", { step = step, prompt = "tut_volar", icon = "catapulta" })
	elseif step == "Tunel" then
		actor.flags.noCancel = nil
		if s.bot then
			ctx.Actors.remove(s.bot)
			s.bot = nil
		end
		local start = s.origin + Vector3.new(0, 0, -128)
		ctx.Actors.teleport(actor, CFrame.lookAt(start, start - Vector3.new(0, 0, 1)))
		Tutorial.don(s, "don_tunel")
		task.delay(2.0, function()
			Tutorial.comment(s, "C-001", "Rayas")
		end)
		task.delay(5.0, function()
			Tutorial.comment(s, "C-002", "Rombo")
		end)
		send(s, "tutorial", { step = step, prompt = "tut_tunel", icon = "tunel" })
	elseif step == "PartidoBots" then
		Tutorial.startMatch(s)
	end
end

function Tutorial.startMatch(s)
	local player = s.player
	ctx.Actors.teleport(s.actor, CFrame.new(s.origin))
	s.match = ctx.MatchService.create({
		mode = "Tutorial",
		stadium = "Playa",
		teams = { A = { player }, B = {} },
		flags = { tutorial = true, botsLetScore = true },
		halfDuration = Config.Tutorial.MatchHalf,
		halftime = Config.Tutorial.MatchHalftime,
		onFinished = function(_m)
			Tutorial.finish(s)
		end,
	})
	s.actor.flags.firstTackleFails = true
	send(s, "tutorial", { step = "PartidoBots" })
end

-- Primer placaje fallido → gol en propia puerta (canon).
function Tutorial.ownGoal(s)
	local m = s.match
	if not m or s.ownGoalDone then
		return
	end
	s.ownGoalDone = true
	s.step = "PropiaPuerta"
	s.player:SetAttribute("Tutorial", "PropiaPuerta")
	local ball = m.ball
	if ball.holder then
		ctx.Ball.detach(ball, Vector3.zero)
	end
	local g = m.arena.goals[s.actor.team]
	local target = m:world(Vector3.new(g.x + g.dir * (ball.radius + 3), ball.radius + 1, 0))
	local from = ball.part.Position
	ball.lastTouch = s.actor
	ball.lastTouchAt = os.clock()
	ball.thrownBy = nil
	local dist = (target - from).Magnitude
	ball.part.AssemblyLinearVelocity =
		Geometry.ballisticVelocity(from, target, math.clamp(dist / 55, 0.8, 2.2), Workspace.Gravity)
	-- Rebote cómico: el balón ignora a todos durante el vuelo.
	ball.part.CollisionGroup = "TB_BallHeld"
	task.delay(math.clamp(dist / 55, 0.8, 2.2) + 0.4, function()
		if not ball.holder and ball.part.Parent then
			ball.part.CollisionGroup = "TB_Ball"
		end
	end)
end

function Tutorial.finish(s)
	local player = s.player
	if player.Parent then
		ctx.Rewards.completeTutorial(player)
		player:SetAttribute("Tutorial", "")
		ctx.Matchmaking.returnToLobby(player)
	end
	Tutorial.cleanup(s)
end

function Tutorial.cleanup(s)
	sessions[s.player] = nil
	usedSlots[s.slot] = nil
	if s.cushion then
		ctx.Ball.destroy(s.cushion)
	end
	if s.ball then
		ctx.Ball.destroy(s.ball)
	end
	if s.bot then
		ctx.Actors.remove(s.bot)
	end
	if s.actor then
		s.actor.tutorialBalls = nil
		s.actor.flags.noCancel = nil
	end
	s.model:Destroy()
end

function Tutorial.skip(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	if s.match then
		return -- dentro del partido no se salta
	end
	ctx.Telemetry.event(player, "tutorial_skip", { step = s.step })
	ctx.PlayerData.update(player, function(d)
		d.tutorial.completed = true
		d.tutorial.skipped = true
	end)
	player:SetAttribute("Tutorial", "")
	Tutorial.cleanup(s)
	ctx.Matchmaking.returnToLobby(player)
end

-- Bot de la mini catapulta: se acerca, agarra con las dos manos, carga y suelta hacia la colchoneta.
local function driveBot(s, t: number)
	local bot, actor = s.bot, s.actor
	if not bot or bot.removed or s.flown then
		return
	end
	local d = actor.root.Position - bot.root.Position
	if bot.catapultRole == "launcher" then
		-- Catapulta en tres toques (DOC 05 §5.8): dos manos sobre el compañero, mantener «Lanzar» y soltar.
		bot.intent.move = Vector3.zero
		local toMat = s.matCenter - bot.root.Position
		local sess = ctx.Catapult.sessionFor(bot)
		if sess and not sess.chargeStart and os.clock() - sess.start >= Config.Catapult.CancelWindow + 0.05 then
			ctx.Intents.botAction(bot, "throw", true)
		elseif sess and sess.chargeStart then
			local range = Geometry.flat(toMat).Magnitude
			local need = BotBrain.catapultCharge(range, bot.position, sess.rate, Config)
			if os.clock() - sess.chargeStart >= need then
				ctx.Intents.botAction(bot, "throw", false, Geometry.flatUnit(toMat), 45)
			end
		end
		return
	end
	if t - s.stepAt < 1.5 then
		return
	end
	if d.Magnitude > 4.5 then
		bot.intent.move = Geometry.flatUnit(d)
	else
		bot.intent.move = Vector3.zero
		if bot.hands.R.state == "Libre" then
			ctx.Intents.botAction(bot, "hand", "R", true, actor.model)
		elseif bot.hands.L.state == "Libre" then
			ctx.Intents.botAction(bot, "hand", "L", true, actor.model)
		end
	end
	-- Mirar al jugador para que el cono acierte.
	if d.Magnitude > 0.5 then
		bot.root.CFrame = CFrame.lookAt(bot.root.Position, bot.root.Position + Geometry.flatUnit(d))
	end
end

function Tutorial.step(_dt: number)
	local t = now()
	for player, s in sessions do
		if not player.Parent then
			Tutorial.cleanup(s)
			continue
		end
		local elapsed = t - s.startedAt
		if s.step == "PasilloBalon" and s.ball then
			local lp = s.ball.part.Position - s.basket
			if Vector3.new(lp.X, 0, lp.Z).Magnitude < 7.5 then
				Tutorial.advance(s, "MiniCatapulta")
			end
		elseif s.step == "MiniCatapulta" then
			driveBot(s, t)
		elseif s.step == "Tunel" then
			local z = s.actor.root.Position.Z - s.origin.Z
			if z < -160 or elapsed >= Config.Tutorial.TunelEnd + 6 then
				Tutorial.advance(s, "PartidoBots")
			end
		end
		-- Red de seguridad: nunca atascarse (US-05: el 80 % debe llegar al partido).
		if s.step == "Vestuario" and t - s.stepAt > 25 then
			Tutorial.advance(s, "PasilloBalon")
		elseif s.step == "PasilloBalon" and t - s.stepAt > 45 then
			Tutorial.advance(s, "MiniCatapulta")
		elseif s.step == "MiniCatapulta" and t - s.stepAt > 30 then
			Tutorial.advance(s, "Tunel")
		end
	end
end

return Tutorial
