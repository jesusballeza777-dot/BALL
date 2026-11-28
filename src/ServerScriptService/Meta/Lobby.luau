--[[
	Lobby — el vestuario: la trastienda de una tienda de deportes donde viven los Blanditos
	("muñecos cosidos con retales de una tienda de deportes", DOC 03).

	Aquí se puede practicar sin presión: dos balones, barras para colgarse, una colchoneta y
	compañeros con los que probar catapulta y cadena (en el vestuario todos son compañeros).
	La interfaz (menú con «Jugar» dominante, Blandito en 3D y club) se superpone en el cliente.
]]

local Workspace = game:GetService("Workspace")

local Lobby = {}

local ctx, Config
local model: Model
local spawnIndex = 0
Lobby.balls = {}
Lobby.grabbables = nil
Lobby.origin = Vector3.zero

function Lobby.init(c)
	ctx = c
	Config = c.Config
end

local function build()
	local P = ctx.ArenaBuilder.part
	model = Instance.new("Model")
	model.Name = "Vestuario"
	local grab = Instance.new("Folder")
	grab.Name = "Grabbables"
	grab.Parent = model
	Lobby.grabbables = grab
	local O = Lobby.origin
	local wood = Enum.Material.WoodPlanks
	local fabric = Enum.Material.Fabric

	P(model, { name = "Suelo", size = Vector3.new(170, 2, 130), cframe = CFrame.new(O + Vector3.new(0, -1, 0)), color = Color3.fromRGB(205, 175, 130), material = wood, group = "TB_Floor", floor = true })
	-- Paredes de la trastienda.
	for _, spec in {
		{ Vector3.new(0, 15, -65.5), Vector3.new(170, 30, 1) },
		{ Vector3.new(0, 15, 65.5), Vector3.new(170, 30, 1) },
		{ Vector3.new(-85.5, 15, 0), Vector3.new(1, 30, 130) },
		{ Vector3.new(85.5, 15, 0), Vector3.new(1, 30, 130) },
	} do
		P(model, { name = "Pared", size = spec[2], cframe = CFrame.new(O + spec[1]), color = Color3.fromRGB(176, 38, 47), material = fabric })
	end
	P(model, { name = "Techo", size = Vector3.new(170, 1, 130), cframe = CFrame.new(O + Vector3.new(0, 30.5, 0)), color = Color3.fromRGB(240, 230, 210), material = fabric, transparency = 0.6 })
	-- Rótulo de neón.
	P(model, { name = "Rotulo", size = Vector3.new(60, 8, 1), cframe = CFrame.new(O + Vector3.new(0, 22, -64.6)), color = Color3.fromRGB(255, 90, 100), material = Enum.Material.Neon, collide = false, query = false })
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
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = sign
	sign.Parent = model:FindFirstChild("Rotulo")
	-- Estanterías con cajas y bobinas de tela.
	local rng = Random.new(28112026)
	for i = -3, 3 do
		local x = i * 22
		P(model, { name = "Estanteria", size = Vector3.new(18, 14, 4), cframe = CFrame.new(O + Vector3.new(x, 7, 61)), color = Color3.fromRGB(150, 110, 70), material = wood })
		for k = 1, 4 do
			P(model, { name = "Bobina", shape = Enum.PartType.Cylinder, size = Vector3.new(3.2, 2.6, 2.6), cframe = CFrame.new(O + Vector3.new(x - 6 + k * 3, 15.5, 60)), color = Color3.fromHSV(rng:NextNumber(), 0.55, 0.95), material = fabric, collide = false })
		end
	end
	-- Mini campo de práctica con porterías bajitas.
	local pitch = O + Vector3.new(0, 0, -20)
	P(model, { name = "CampoPractica", size = Vector3.new(80, 0.1, 40), cframe = CFrame.new(pitch + Vector3.new(0, 0.05, 0)), color = Color3.fromRGB(120, 190, 110), material = Enum.Material.Grass, collide = false, query = false })
	for _, sx in { -1, 1 } do
		P(grab, { name = "Poste", size = Vector3.new(1, 10, 1), cframe = CFrame.new(pitch + Vector3.new(sx * 40, 5, -10)), color = Color3.new(1, 1, 1), grab = true })
		P(grab, { name = "Poste", size = Vector3.new(1, 10, 1), cframe = CFrame.new(pitch + Vector3.new(sx * 40, 5, 10)), color = Color3.new(1, 1, 1), grab = true })
		P(grab, { name = "Larguero", size = Vector3.new(1, 1, 21), cframe = CFrame.new(pitch + Vector3.new(sx * 40, 10.5, 0)), color = Color3.new(1, 1, 1), grab = true })
	end
	-- Barras para colgarse (practicar Estructura + Estructura = escalar/impulsarse).
	for k = 0, 5 do
		P(grab, { name = "Barra", size = Vector3.new(1, 1, 10), cframe = CFrame.new(O + Vector3.new(-62 + k * 4, 9 + k * 0.6, 30)), color = Color3.fromRGB(250, 200, 60), grab = true })
	end
	P(model, { name = "SoporteBarras", size = Vector3.new(26, 1, 1), cframe = CFrame.new(O + Vector3.new(-52, 12.5, 35)), color = Color3.fromRGB(110, 80, 60) })
	-- Colchoneta hinchable.
	P(model, { name = "Colchoneta", size = Vector3.new(20, 1.2, 14), cframe = CFrame.new(O + Vector3.new(55, 0.6, 30)), color = Color3.fromRGB(120, 200, 255), material = Enum.Material.SmoothPlastic, group = "TB_Floor", floor = true, physics = PhysicalProperties.new(0.5, 0.3, 0.9, 1, 100) })
	-- Don Relleno vigila el vestuario.
	ctx.Tutorial.buildDonRelleno(model, O + Vector3.new(0, 0, 44), Vector3.new(0, 0, -1))
	model.Parent = Workspace

	-- Balones de práctica.
	for _, x in { -14, 14 } do
		table.insert(Lobby.balls, ctx.Ball.new(nil, model, pitch + Vector3.new(x, Config.Ball.Diameter / 2 + 1, 0)))
	end
end

function Lobby.start()
	build()
end

function Lobby.spawnCFrame(): CFrame
	spawnIndex += 1
	local a = spawnIndex * 2.399 -- ángulo áureo: reparte a los jugadores
	local r = 10 + (spawnIndex % 5) * 3
	local pos = Lobby.origin + Vector3.new(math.cos(a) * r, 0, 25 + math.sin(a) * r * 0.5)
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
	actor.stats = {}
	ctx.Actors.setAttr(actor, "Team", "")
	ctx.Actors.setAttr(actor, "Position", "")
	ctx.Actors.setAttr(actor, "Frozen", false)
	ctx.Actors.setAttr(actor, "MatchId", "")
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
	-- Balones de práctica: si se salen, vuelven al campito.
	for i, b in Lobby.balls do
		local p = b.part.Position - Lobby.origin
		if p.Y < -20 or math.abs(p.X) > 90 or math.abs(p.Z) > 70 then
			ctx.Ball.place(b, Lobby.origin + Vector3.new(if i == 1 then -14 else 14, Config.Ball.Diameter / 2 + 1, -20))
		end
	end
end

return Lobby
