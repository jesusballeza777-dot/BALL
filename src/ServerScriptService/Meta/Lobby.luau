--[[
	Lobby — el Vestuario (DOC 01 §1.9, Vol. II) [D-34].

	El lobby es pequeño a propósito: una sala y un patio, todo a menos de 10 s a pie. Existe para tres cosas:
	lucir el Blandito, practicar técnicas sin presión y sentir el club. Hasta 24 jugadores por servidor.
	Zonas:
	  · Banquillo central: botón «Jugar» físico y gigante y pantalla de cola (pulsar o acercarse).
	  · Taquillas: vestidor y tienda (abrir taquilla).
	  · Tablón del club: escudo, jornada, últimas jugadas y rangos (cada cliente dibuja SU club).
	  · Patio de Entreno: muñecos de práctica, dianas de catapulta, carril de cadena y colchoneta, con
	    contador visible.
	  · Rincón de Don Relleno: consejos de técnicas casi logradas (pulsar sobre Don Relleno).
	En el Vestuario no hay equipos: todos cuentan como compañeros para practicar catapulta y cadena.
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Lobby = {}

local ctx, Config, MasteryLogic
local model: Model
local spawnIndex = 0
local targets: { { center: Vector3, radius: number } } = {}
local chainLine: { x: number, z0: number, z1: number }? = nil
local dummies: { BasePart } = {}
local chainCounted: { [string]: number } = {}
Lobby.balls = {}
Lobby.grabbables = nil
Lobby.origin = Vector3.zero

function Lobby.init(c)
	ctx = c
	Config = c.Config
	MasteryLogic = require(c.Shared.Logic.MasteryLogic)

	-- Contadores del Patio de Entreno (§1.9): catapulta a la diana, cadena por el carril, placaje al muñeco.
	c.Bus.on("Landed", function(e)
		local a = e.actor
		if a.match or not a.player or e.reason ~= "catapulta" then
			return
		end
		for _, t in targets do
			local d = a.root.Position - t.center
			if Vector3.new(d.X, 0, d.Z).Magnitude <= t.radius then
				Lobby.count(a.player, "diana")
			end
		end
	end)
	c.Bus.on("TackleStart", function(e)
		local a = e.actor
		if a.match or not a.player then
			return
		end
		for _, dm in dummies do
			if (dm.Position - a.root.Position).Magnitude < 6 then
				Lobby.count(a.player, "muneco")
				break
			end
		end
	end)
end

function Lobby.count(player: Player, kind: string)
	local key = "Practice_" .. kind
	local n = (player:GetAttribute(key) or 0) + 1
	player:SetAttribute(key, n)
	ctx.Requests.notify(player, "practice", { kind = kind, count = n })
end

local function prompt(parent: BasePart, action: string, objectText: string, key: string)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = objectText
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp:SetAttribute("TB_Open", key)
	pp.Parent = parent
	pp.Triggered:Connect(function(player)
		if key == "don" then
			Lobby.donAdvice(player)
		else
			ctx.Requests.notify(player, "openScreen", { screen = key })
		end
	end)
	return pp
end

local function build()
	local P = ctx.ArenaBuilder.part
	local Brand = Config.UI.Brand
	model = Instance.new("Model")
	model.Name = "Vestuario"
	local grab = Instance.new("Folder")
	grab.Name = "Grabbables"
	grab.Parent = model
	Lobby.grabbables = grab
	local O = Lobby.origin
	local wood = Enum.Material.WoodPlanks
	local fabric = Enum.Material.Fabric

	-- Sala (60 × 50) y patio (70 × 50): todo a menos de 10 s a pie (§1.9).
	P(model, {
		name = "SueloSala",
		size = Vector3.new(64, 2, 54),
		cframe = CFrame.new(O + Vector3.new(-34, -1, 0)),
		color = Color3.fromRGB(205, 175, 130),
		material = wood,
		group = "TB_Floor",
		floor = true,
	})
	P(model, {
		name = "SueloPatio",
		size = Vector3.new(72, 2, 54),
		cframe = CFrame.new(O + Vector3.new(34, -1, 0)),
		color = Color3.fromRGB(120, 190, 110),
		material = Enum.Material.Grass,
		group = "TB_Floor",
		floor = true,
	})
	-- [Vol. III §4.17] Zonas de los nueve ejercicios del Patio, a continuación del patio libre.
	P(model, {
		name = "SueloEjercicios",
		size = Vector3.new(66, 2, 54),
		cframe = CFrame.new(O + Vector3.new(104, -1, 0)),
		color = Color3.fromRGB(150, 205, 140),
		material = Enum.Material.Grass,
		group = "TB_Floor",
		floor = true,
	})
	for _, spec in
		{
			{ Vector3.new(36, 10, -27.5), Vector3.new(208, 20, 1) },
			{ Vector3.new(36, 10, 27.5), Vector3.new(208, 20, 1) },
			{ Vector3.new(-66.5, 10, 0), Vector3.new(1, 20, 54) },
			{ Vector3.new(137.5, 10, 0), Vector3.new(1, 20, 54) },
		}
	do
		P(model, {
			name = "Pared",
			size = spec[2],
			cframe = CFrame.new(O + spec[1]),
			color = Brand.RojoTrapo,
			material = fabric,
		})
	end
	-- Rótulo de neón de la tienda «El Relleno».
	local rotulo = P(model, {
		name = "Rotulo",
		size = Vector3.new(40, 6, 1),
		cframe = CFrame.new(O + Vector3.new(-34, 15, -26.8)),
		color = Color3.fromRGB(255, 90, 100),
		material = Enum.Material.Neon,
		collide = false,
		query = false,
	})
	local sign = Instance.new("SurfaceGui")
	sign.Face = Enum.NormalId.Back
	sign.PixelsPerStud = 20
	sign.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "TRAPOBALL"
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Brand.CremaHilo
	label.Parent = sign
	sign.Parent = rotulo

	-- Banquillo central con el botón «Jugar» gigante y la pantalla de cola.
	P(model, {
		name = "Banquillo",
		size = Vector3.new(20, 2, 5),
		cframe = CFrame.new(O + Vector3.new(-34, 1, -6)),
		color = Color3.fromRGB(150, 110, 70),
		material = wood,
	})
	local playButton = P(model, {
		name = "BotonJugar",
		class = "Part",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(1.6, 9, 9),
		cframe = CFrame.new(O + Vector3.new(-34, 1.2, 2)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Brand.RojoTrapo,
		material = Enum.Material.SmoothPlastic,
	})
	CollectionService:AddTag(playButton, "TB_PlayButton")
	prompt(playButton, "Jugar", "Banquillo", "jugar")
	local screen = P(model, {
		name = "PantallaCola",
		size = Vector3.new(16, 7, 0.5),
		cframe = CFrame.new(O + Vector3.new(-34, 7, -8.5)),
		color = Brand.Tinta,
		material = Enum.Material.SmoothPlastic,
		collide = false,
	})
	CollectionService:AddTag(screen, "TB_QueueScreen")

	-- Taquillas: vestidor y tienda.
	for i, spec in { { -58, "vestidor", "Vestidor" }, { -52, "tienda", "Tienda" } } do
		local locker = P(model, {
			name = "Taquilla" .. i,
			size = Vector3.new(5, 10, 3),
			cframe = CFrame.new(O + Vector3.new(spec[1], 5, 24)),
			color = if i == 1 then Brand.AzulVaquero else Brand.AmarilloBoton,
			material = Enum.Material.Metal,
		})
		prompt(locker, "Abrir", spec[3], spec[2])
	end

	-- Tablón del club (cada cliente dibuja el de su club; sin club, invita a buscar uno).
	local board = P(model, {
		name = "TablonClub",
		size = Vector3.new(14, 9, 0.6),
		cframe = CFrame.new(O + Vector3.new(-16, 6, -26.6)),
		color = Color3.fromRGB(176, 120, 70),
		material = Enum.Material.Wood,
	})
	CollectionService:AddTag(board, "TB_ClubBoard")
	prompt(board, "Ver", "Tablón del club", "club")

	-- Rincón de Don Relleno.
	ctx.Tutorial.buildDonRelleno(model, O + Vector3.new(-58, 0, -18), Vector3.new(1, 0, 1).Unit)
	local donPad = P(model, {
		name = "RinconDon",
		size = Vector3.new(6, 0.2, 6),
		cframe = CFrame.new(O + Vector3.new(-58, 0.1, -18)),
		color = Brand.CremaHilo,
		collide = false,
		query = false,
	})
	prompt(donPad, "Pedir consejo", "Don Relleno", "don")

	-- Patio de Entreno (§1.9): mini campo, colchoneta, dianas de catapulta, carril de cadena y muñecos.
	local yard = O + Vector3.new(34, 0, 0)
	for _, sx in { -1, 1 } do
		P(grab, {
			name = "Poste",
			size = Vector3.new(1, 14, 1),
			cframe = CFrame.new(yard + Vector3.new(sx * 30, 7, -10)),
			color = Color3.new(1, 1, 1),
			grab = true,
		})
		P(grab, {
			name = "Poste",
			size = Vector3.new(1, 14, 1),
			cframe = CFrame.new(yard + Vector3.new(sx * 30, 7, 10)),
			color = Color3.new(1, 1, 1),
			grab = true,
		})
		P(grab, {
			name = "Larguero",
			size = Vector3.new(1, 1, 21),
			cframe = CFrame.new(yard + Vector3.new(sx * 30, 14.5, 0)),
			color = Color3.new(1, 1, 1),
			grab = true,
		})
	end
	P(model, {
		name = "Colchoneta",
		size = Vector3.new(16, 1.2, 10),
		cframe = CFrame.new(yard + Vector3.new(0, 0.6, 18)),
		color = Brand.AmarilloBoton,
		material = Enum.Material.SmoothPlastic,
		group = "TB_Floor",
		floor = true,
		physics = PhysicalProperties.new(0.5, 0.3, 0.9, 1, 100),
	})
	targets = {}
	for i, spec in
		{ { Vector3.new(-16, 0.06, -18), 4 }, { Vector3.new(4, 0.06, -18), 3 }, { Vector3.new(22, 0.06, -18), 2.2 } }
	do
		local center = yard + spec[1]
		P(model, {
			name = "Diana" .. i,
			class = "Part",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(0.1, spec[2] * 2, spec[2] * 2),
			cframe = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
			color = if i % 2 == 1 then Brand.RojoTrapo else Brand.CremaHilo,
			collide = false,
			query = false,
		})
		table.insert(targets, { center = center, radius = spec[2] })
	end
	-- Carril de cadena: cruzar la línea con una cadena de 3+ suma al contador.
	P(model, {
		name = "CarrilCadena",
		size = Vector3.new(60, 0.05, 6),
		cframe = CFrame.new(yard + Vector3.new(0, 0.03, 0)),
		color = Brand.AzulVaquero,
		collide = false,
		query = false,
	})
	chainLine = { x = yard.X + 28, z0 = yard.Z - 3, z1 = yard.Z + 3 }
	-- Muñecos de práctica (placaje), acolchados y agarrables.
	dummies = {}
	for i = 0, 2 do
		local dm = P(grab, {
			name = "MunecoPractica",
			class = "Part",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(6, 3, 3),
			cframe = CFrame.new(yard + Vector3.new(-20 + i * 8, 3, 10)) * CFrame.Angles(0, 0, math.rad(90)),
			color = Brand.CremaHilo,
			material = fabric,
			grab = true,
		})
		table.insert(dummies, dm)
	end
	ctx.TrainingYard.build(model, grab, O + Vector3.new(104, 0, 0))
	model.Parent = Workspace

	-- Balones de práctica.
	for _, x in { -12, 12 } do
		table.insert(Lobby.balls, ctx.Ball.new(nil, model, yard + Vector3.new(x, Config.Ball.Diameter / 2 + 1, 0)))
	end
end

function Lobby.start()
	build()
end

-- Rincón de Don Relleno: consejo de la técnica casi lograda (DOC 03 §3.5).
function Lobby.donAdvice(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d then
		return
	end
	local nearly = MasteryLogic.nearlyAchieved(d.techniques, Config)
	local first = nearly[1]
	-- [Vol. III §4.17] Don Relleno sugiere el ejercicio de la técnica que más le cuesta.
	ctx.Net.get("MatchEvent"):FireClient(player, "don", {
		key = if first then "don_casi" else "don_patio",
		technique = first and first.technique,
		n = first and first.left,
		next = first and first.next,
		exercise = ctx.TrainingYard.suggest(player),
	}, "lobby")
end

function Lobby.spawnCFrame(): CFrame
	spawnIndex += 1
	local a = spawnIndex * 2.399 -- ángulo áureo: reparte a los jugadores
	local r = 6 + (spawnIndex % 5) * 2
	local pos = Lobby.origin + Vector3.new(-34 + math.cos(a) * r, 0, 12 + math.sin(a) * r * 0.5)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
end

function Lobby.createPlayerActor(player: Player, noSpawn: boolean?)
	local existing = ctx.Actors.fromPlayer(player)
	if existing and not existing.removed then
		return existing
	end
	local actor = ctx.Actors.create({
		name = player.DisplayName,
		player = player,
		cosmetics = ctx.Cosmetics.encodedFor(player),
	})
	if not noSpawn then
		ctx.Actors.spawn(actor, Lobby.spawnCFrame())
	end
	ctx.Cosmetics.refreshActor(player)
	return actor
end

function Lobby.takeActor(player: Player)
	local a = ctx.Actors.fromPlayer(player)
	if a and not a.removed then
		return a
	end
	return nil
end

function Lobby.respawn(player: Player)
	if not player.Parent then
		return
	end
	local actor = Lobby.takeActor(player)
	if not actor then
		Lobby.createPlayerActor(player)
		return
	end
	actor.match = nil
	actor.team = nil
	actor.position = nil
	actor.frozen = false
	actor.botControl = false
	actor.stats = {}
	ctx.Actors.setAttr(actor, "Team", "")
	ctx.Actors.setAttr(actor, "Position", "")
	ctx.Actors.setAttr(actor, "Frozen", false)
	ctx.Actors.setAttr(actor, "MatchId", "")
	ctx.Actors.setAttr(actor, "Absent", false)
	player:SetAttribute("MatchId", "")
	ctx.Cosmetics.refreshActor(player)
	if actor.model.Parent then
		ctx.Actors.teleport(actor, Lobby.spawnCFrame())
	else
		ctx.Actors.spawn(actor, Lobby.spawnCFrame())
	end
	ctx.Body.forceUpright(actor)
end

function Lobby.step(_dt: number)
	-- Balones de práctica: si se salen, vuelven al patio.
	for i, b in Lobby.balls do
		local p = b.part.Position - Lobby.origin
		if p.Y < -20 or p.X < -80 or p.X > 150 or math.abs(p.Z) > 40 then
			ctx.Ball.place(
				b,
				Lobby.origin + Vector3.new(34 + (if i == 1 then -12 else 12), Config.Ball.Diameter / 2 + 1, 0)
			)
		end
	end
	-- Carril de cadena: una cadena de 3+ que cruza la línea del final suma al contador (una vez cada 3 s).
	if chainLine then
		local t = os.clock()
		for _, a in ctx.Actors.all() do
			if not a.match and a.player and a.chain and a.chain.size >= Config.Chain.TechniqueMinMembers then
				local pos = a.root.Position
				if pos.X >= chainLine.x and pos.Z >= chainLine.z0 and pos.Z <= chainLine.z1 then
					if t - (chainCounted[a.chain.key] or 0) > 3 then
						chainCounted[a.chain.key] = t
						for _, m in a.chain.members do
							if m.player then
								Lobby.count(m.player, "cadena")
							end
						end
					end
				end
			end
		end
	end
end

return Lobby
