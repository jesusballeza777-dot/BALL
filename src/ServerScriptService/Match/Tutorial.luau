--[[
	Tutorial — los primeros cinco minutos con el guion T-01…T-12 del Vol. III (DOC 05 §5.18; US-56).

	Fases físicas: Vestuario (T-01…T-04: cojines y cesta) → PasilloBalon (T-05) → MiniCatapulta (T-06) →
	Tunel (T-07) → PartidoBots (T-08…T-11) → Resultados (T-12). El orden y las ayudas los decide
	Logic/TutorialScript con los datos de Config.Tutorial.Script; este módulo solo pone las cosas en el mundo.
	  · T-02/T-03: Don Relleno lanza un cojín y luego otro («Atrápalo con la derecha» / «Y ahora con la otra»).
	    Si se atasca: a los 6 s el cojín rueda hasta el jugador; a los 12 s, agarre automático solo en ese paso.
	  · T-04: cesta a 6 studs que brilla; a los 10 s se acerca.
	  · T-05: balón gigante en el pasillo y un muñeco que empuja; a los 15 s deja de empujar.
	  · T-06: el bot entrenador Pelusa lo lanza. T-07: túnel y cabina de los calcetines.
	  · T-08: partido de entrenamiento de 3 minutos [D-49]. T-09: tras su PRIMER placaje, acierte o falle, un
	    empujón del servidor desvía el balón hacia su portería [D-50]; repetición de 4 s. Si no placa en 40 s, el
	    bot rival le lleva el balón y la mano de placaje late.
	  · T-10: juego libre con ayudas de una sola vez; los bots dejan marcar al menos una vez. T-11: Recta final.
	  · T-12: resultados y primer cosmético (Silbato Colgante).
	«Ya sé jugar» desde T-02 lleva a T-08. Inactividad: saludo a los 20 s y avance a los 45 s. Cada paso envía
	`tutorial_step` con su T-xx y sus segundos.
]]

local Workspace = game:GetService("Workspace")

local Tutorial = {}

local ctx, Config, Geometry, BotBrain, TutorialScript
local sessions: { [Player]: any } = {}
local usedSlots: { [number]: boolean } = {}

function Tutorial.init(c)
	ctx = c
	Config = c.Config
	Geometry = require(c.Shared.Util.Geometry)
	BotBrain = require(c.Shared.Logic.BotBrain)
	TutorialScript = require(c.Shared.Logic.TutorialScript)

	ctx.Bus.on("Grab", function(e)
		local s = e.actor.player and sessions[e.actor.player]
		if not s or s.step ~= "Vestuario" then
			return
		end
		Tutorial.event(s, "input")
		local cushions = s.cushions or {}
		if s.script.id == "T-02" and e.target == cushions[1] then
			ctx.Telemetry.event(e.actor.player, "first_grab", { hand = e.hand.side })
			Tutorial.event(s, "agarraCojin")
		elseif s.script.id == "T-03" then
			local held = 0
			for _, side in { "L", "R" } do
				local h = e.actor.hands[side]
				if h and h.kind == "Balon" and table.find(cushions, h.target) then
					held += 1
				end
			end
			if held >= 2 then
				Tutorial.event(s, "dosManos")
			end
		end
	end)
	-- [D-50] El primer placaje del tutorial, acierte o falle, acaba en gol en propia puerta.
	ctx.Bus.on("Tackle", function(e)
		local a = e.actor
		local s = a and a.player and sessions[a.player]
		if s and s.match and a.flags.tutorialFirstTackle then
			a.flags.tutorialFirstTackle = nil
			Tutorial.ownGoal(s)
		end
	end)
	ctx.Bus.on("CatapultLand", function(e)
		local P = e.flight.projectile
		local s = P.player and sessions[P.player]
		if s and s.step == "MiniCatapulta" then
			s.flown = true
			Tutorial.don(s, "don_t06")
			Tutorial.comment(s, "C-T06", "Rayas") -- [T-06] «¡Despegue!»
			task.delay(2.5, function()
				if s.step == "MiniCatapulta" then
					Tutorial.event(s, "aterriza")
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
			s.step = "PartidoBots"
			Tutorial.event(s, "primerPlacaje") -- T-09: repetición de 4 s y las frases de Rombo y Don Relleno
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

-- Paso del guion: telemetría `tutorial_step` (T-xx y segundos), frases y señal para el cliente.
function Tutorial.mark(s, id: string)
	local st = TutorialScript.step(Config, id)
	if not st then
		return
	end
	local seconds = math.floor((now() - s.script.startedAt) * 10) / 10
	local idx = tonumber(string.match(id, "%d+")) or 0
	ctx.Telemetry.tutorialStep(s.player, idx, id)
	ctx.Telemetry.event(s.player, "tutorial_step", { step = id, seconds = seconds })
	s.player:SetAttribute("TutorialStep", id)
	send(s, "tutorial", {
		t = id,
		step = s.step,
		signal = st.signal,
		say = st.say,
		canSkip = TutorialScript.canSkip(s.script, Config),
	})
	Tutorial.onEnter(s, id)
end

-- Un evento del juego para el guion (agarre, cesta, aterrizaje, placaje…).
function Tutorial.event(s, event: string)
	if not s.script then
		return
	end
	local nxt = TutorialScript.onEvent(s.script, Config, event, now())
	if nxt then
		Tutorial.mark(s, nxt)
	end
end

local function throwCushion(s, n: number)
	local from = s.origin + Vector3.new(if n == 1 then 2 else -2, 7, -6)
	local cushion = ctx.Ball.new(nil, s.model, from, {
		diameter = 2.4,
		name = "Cojin",
		color = if n == 1 then Color3.fromRGB(255, 150, 170) else Color3.fromRGB(150, 200, 255),
	})
	s.cushions = s.cushions or {}
	s.cushions[n] = cushion
	s.actor.tutorialBalls = s.cushions
	local side = if n == 1 then 1.2 else -1.2
	local target = s.actor.root.Position + s.actor.root.CFrame.LookVector * 3 + Vector3.new(side, 0.5, 0)
	cushion.part.AssemblyLinearVelocity = Geometry.ballisticVelocity(from, target, 0.9, Workspace.Gravity)
end

local function makeSmallBasket(s, dist: number)
	local P = ctx.ArenaBuilder.part
	if s.smallBasket then
		s.smallBasket:Destroy()
	end
	local look = s.actor.root.CFrame.LookVector
	local center = s.actor.root.Position + Vector3.new(look.X, 0, look.Z).Unit * dist
	center = Vector3.new(center.X, s.origin.Y, center.Z)
	s.smallBasket = P(s.model, {
		name = "CestaCojines",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(2.5, 4, 4),
		cframe = CFrame.new(center + Vector3.new(0, 1.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromRGB(255, 194, 60),
		material = Enum.Material.Neon, -- la cesta brilla (señal de T-04)
		transparency = 0.2,
		collide = false,
	})
	s.smallBasketCenter = center
end

-- Lo que pasa en el mundo al entrar en cada paso.
function Tutorial.onEnter(s, id: string)
	if id == "T-01" then
		Tutorial.don(s, "don_t01")
	elseif id == "T-02" then
		Tutorial.don(s, "don_t02")
		throwCushion(s, 1)
	elseif id == "T-03" then
		Tutorial.don(s, "don_t03")
		throwCushion(s, 2)
	elseif id == "T-04" then
		Tutorial.don(s, "don_t04")
		makeSmallBasket(s, Config.Tutorial.BasketDistance)
	elseif id == "T-05" then
		Tutorial.advance(s, "PasilloBalon")
	elseif id == "T-06" then
		Tutorial.advance(s, "MiniCatapulta")
	elseif id == "T-07" then
		Tutorial.advance(s, "Tunel")
	elseif id == "T-08" then
		if s.step ~= "PartidoBots" and s.step ~= "PropiaPuerta" then
			Tutorial.advance(s, "PartidoBots")
		end
	elseif id == "T-09" then
		Tutorial.comment(s, "C-T09", "Rombo")
		task.delay(1.5, function()
			Tutorial.don(s, "don_t09")
		end)
	elseif id == "T-10" then
		if s.match then
			s.match.flags.botsLetScore = true -- los bots dejan marcar al menos una vez
		end
	elseif id == "T-11" then
		Tutorial.comment(s, "C-T11", "Rayas")
	elseif id == "T-12" then
		Tutorial.don(s, "don_t12")
	end
end

local function handOrigin(actor, side: string): Vector3
	return ctx.Grab.handOrigin(actor, side)
end

-- Ayudas del guion cuando el jugador se atasca (§5.18, columna «Si se atasca»).
function Tutorial.help(s, help: string)
	local actor = s.actor
	if help == "cojinRueda" then
		local cu = s.cushions and s.cushions[if s.script.id == "T-02" then 1 else 2]
		if cu and not cu.holder then
			local to = actor.root.Position + actor.root.CFrame.LookVector * 1.5
			local d = to - cu.part.Position
			cu.part.AssemblyLinearVelocity = Vector3.new(d.X, 0, d.Z) * 1.5
		end
	elseif help == "agarreAuto" then
		local n = if s.script.id == "T-02" then 1 else 2
		local cu = s.cushions and s.cushions[n]
		local side = if n == 1 then "R" else "L"
		if cu and not cu.holder and actor.hands[side].state == "Libre" then
			cu.part.CFrame = CFrame.new(handOrigin(actor, side))
			ctx.Intents.botAction(actor, "hand", side, true, cu.part)
		end
	elseif help == "cestaSeAcerca" then
		makeSmallBasket(s, 3)
	elseif help == "munecoQuieto" then
		s.pusherStopped = true
	elseif help == "botTraeBalon" then
		if s.match then
			s.match.flags.botBringsBall = actor
			send(s, "tutorial", { t = s.script.id, signal = "lateTackle" })
		end
	end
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
	-- [§5.18] T-01: la cámara baja desde el techo del trastero hasta el Blandito (5 s); después, T-02.
	s.script = TutorialScript.new(Config, now())
	Tutorial.mark(s, "T-01")
end

function Tutorial.advance(s, step: string)
	s.step = step
	s.stepAt = now()
	local player = s.player
	local actor = s.actor
	player:SetAttribute("Tutorial", step)
	ctx.Grab.releaseAll(actor, { silent = true })
	for _, cu in s.cushions or {} do
		ctx.Ball.destroy(cu)
	end
	s.cushions = nil
	if s.smallBasket then
		s.smallBasket:Destroy()
		s.smallBasket = nil
	end
	if step == "PasilloBalon" then
		Tutorial.don(s, "don_t05")
		-- [T-05] Un muñeco empuja el balón; si te empujan, abrázalo. A los 15 s deja de empujar.
		s.pusher = ctx.ArenaBuilder.part(s.model, {
			name = "MunecoEmpuja",
			class = "Part",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(5, 3, 3),
			cframe = CFrame.new(s.origin + Vector3.new(6, 2.5, -40)) * CFrame.Angles(0, 0, math.rad(90)),
			color = Color3.fromRGB(255, 243, 220),
			material = Enum.Material.Fabric,
			anchored = true,
			collide = false,
		})
		s.pusherStopped = false
		local start = s.origin + Vector3.new(0, 0, -18)
		ctx.Actors.teleport(actor, CFrame.lookAt(start, start - Vector3.new(0, 0, 1)))
		local ball = ctx.Ball.new(nil, s.model, s.origin + Vector3.new(0, Config.Ball.Diameter / 2 + 1, -26))
		s.ball = ball
		actor.tutorialBalls = { ball }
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
		send(s, "booth", { seconds = 2 }) -- [§3.20] plano de la cabina de 2 s en la presentación
		task.delay(2.0, function()
			Tutorial.comment(s, "C-T07A", "Rayas")
		end)
		task.delay(5.0, function()
			Tutorial.comment(s, "C-T07B", "Rombo")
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
	s.actor.flags.tutorialFirstTackle = true -- [D-50] su primer placaje, acierte o falle
	s.matchStartedAt = now()
	Tutorial.event(s, "partido")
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
	Tutorial.event(s, "resultados") -- T-12: resultados y primer cosmético (Silbato Colgante)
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
	for _, cu in s.cushions or {} do
		ctx.Ball.destroy(cu)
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

-- [§5.18] «Ya sé jugar»: aparece desde T-02 y lleva directamente a T-08 (el partido de entrenamiento).
function Tutorial.skip(player: Player)
	local s = sessions[player]
	if not s or s.match then
		return -- dentro del partido no se salta
	end
	if not TutorialScript.skip(s.script, Config, now()) then
		return
	end
	ctx.Telemetry.event(
		player,
		"tutorial_skip",
		{ step = s.script.log[#s.script.log - 1] and s.script.log[#s.script.log - 1].id or "" }
	)
	ctx.PlayerData.update(player, function(d)
		d.tutorial.skipped = true
	end)
	if s.bot then
		ctx.Actors.remove(s.bot)
		s.bot = nil
	end
	if s.ball then
		ctx.Ball.destroy(s.ball)
		s.ball = nil
	end
	Tutorial.mark(s, "T-08")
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

function Tutorial.step(dt: number)
	local t = now()
	for player, s in sessions do
		if not player.Parent then
			Tutorial.cleanup(s)
			continue
		end
		local actor = s.actor
		-- Inactividad: cualquier intención de movimiento cuenta como actividad.
		if actor.intent and actor.intent.move and actor.intent.move.Magnitude > 0.1 then
			TutorialScript.onEvent(s.script, Config, "input", t)
		end
		if s.step == "Vestuario" and s.smallBasketCenter then
			for _, cu in s.cushions or {} do
				local d = cu.part.Position - s.smallBasketCenter
				if not cu.holder and Vector3.new(d.X, 0, d.Z).Magnitude < 2.4 and d.Y < 4 then
					Tutorial.event(s, "cojinEnCesta")
					break
				end
			end
		elseif s.step == "PasilloBalon" and s.ball then
			local lp = s.ball.part.Position - s.basket
			if Vector3.new(lp.X, 0, lp.Z).Magnitude < 7.5 then
				Tutorial.event(s, "balonEnCesta")
			elseif s.pusher and not s.pusherStopped then
				-- El muñeco va y viene por el pasillo y empuja el balón si no está abrazado.
				local x = math.sin((t - s.stepAt) * 1.4) * 5
				local bz = s.ball.part.Position.Z
				s.pusher.CFrame = CFrame.new(Vector3.new(s.origin.X + x, s.origin.Y + 2.5, bz + 3))
					* CFrame.Angles(0, 0, math.rad(90))
				local held = s.ball.holder ~= nil and s.ball.mode == "hug"
				if not held and (s.ball.part.Position - s.pusher.Position).Magnitude < 6 then
					local v = s.ball.part.AssemblyLinearVelocity
					s.ball.part.AssemblyLinearVelocity = v + Vector3.new(if x > 0 then -6 else 6, 0, 0) * dt * 10
				end
			end
		elseif s.step == "MiniCatapulta" then
			driveBot(s, t)
		elseif s.step == "Tunel" then
			local z = actor.root.Position.Z - s.origin.Z
			if z < -160 then
				Tutorial.event(s, "tunelFin")
			end
		end
		if s.match and s.match.clock and s.match.clock.isRectaFinal and s.match.clock:isRectaFinal() then
			Tutorial.event(s, "rectaFinal")
		end
		-- El guion: avances automáticos, ayudas si se atasca e inactividad.
		for _, action in TutorialScript.tick(s.script, Config, t) do
			local kind, arg = string.match(action, "^(%a+):?(.*)$")
			if kind == "avanza" then
				Tutorial.mark(s, arg)
			elseif kind == "ayuda" then
				Tutorial.help(s, arg)
			elseif kind == "saluda" then
				Tutorial.don(s, "don_saluda")
			end
		end
	end
end

return Tutorial
