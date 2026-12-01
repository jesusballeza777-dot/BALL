--[[
	ArenaBuilder — estadios hinchables (DOC 03 §3.9–3.13, Vol. II; DOC 04 §4.8).

	Capas (§3.9): campo base (igual en todos) · elementos como datos (tipo, zona, periodo, fase, aviso,
	efecto) · piel (colores y decoración) · ambiente.
	Campo base (E-04 / §3.13): superficie de 112 × 64 studs con paredes hinchables de 6 studs y techo
	invisible a 40; porterías de 20 × 14 × 6; áreas de 32 × 14; círculo central de radio 14; puntos de
	inicio, áreas, círculo y líneas como datos. La piel no añade colisiones que alteren el juego.
	Fichas:
	| Playa  | Castillo hinchable, mar de gelatina | Ola cada 30 s en las dos bandas de arena (8 studs) |
	| Nieve  | Iglú de goma con pista de plástico  | Pista de hielo circular fija de radio 18           |
	| Tejado | Azotea nocturna de la tienda        | Un cañón de aire por mitad, los dos cada 20 s      |
	Reglas de cualquier elemento (D-40): simétrico, anunciado ≥ 2 s, periódico (reloj del servidor),
	moderado (tambalea o lanza, nunca derriba) y neutral con la portería.
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local ArenaBuilder = {}

local Config
local StadiumDefinition

function ArenaBuilder.init(c)
	Config = c.Config
	StadiumDefinition = require(c.Shared.Logic.StadiumDefinition)
end

local function mat(name: string, fallback: Enum.Material): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else fallback
end

-- Pieles (DOC 03 §3.10–3.12): colores de cada ficha. El campo es siempre la zona más clara y la
-- decoración no usa los colores de los equipos (§3.14).
local function skins()
	local P, N, T = Config.Stadiums.Playa.colors, Config.Stadiums.Nieve.colors, Config.Stadiums.Tejado.colors
	return {
		Playa = {
			floor = P.sand,
			floorAlt = P.sand:Lerp(Color3.new(1, 1, 1), 0.12),
			floorMat = "Sand",
			line = Color3.fromRGB(255, 255, 255),
			wall = P.coral,
			wallAlt = P.jelly,
			hazard = P.jelly,
			band = P.sand:Lerp(P.coral, 0.12),
			sky = "dia",
		},
		Nieve = {
			floor = N.snow,
			floorAlt = N.snow:Lerp(N.ice, 0.15),
			floorMat = "Snow",
			line = N.scarf,
			wall = N.snow:Lerp(N.ice, 0.35),
			wallAlt = N.scarf,
			hazard = N.ice,
			band = N.ice,
			sky = "nublado",
		},
		Tejado = {
			floor = Color3.fromRGB(96, 100, 122), -- la zona más clara de la escena nocturna
			floorAlt = Color3.fromRGB(88, 92, 114),
			floorMat = "Concrete",
			line = T.amber,
			wall = T.neonPink,
			wallAlt = T.neonCyan,
			hazard = T.neonPink,
			band = T.night,
			sky = "noche",
		},
	}
end

local function part(parent: Instance, props): BasePart
	local p = Instance.new(props.class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.material or Enum.Material.SmoothPlastic
	if props.shape then
		(p :: Part).Shape = props.shape
	end
	p.Size = props.size
	p.CFrame = props.cframe
	p.Color = props.color or Color3.new(1, 1, 1)
	p.Transparency = props.transparency or 0
	p.CanCollide = if props.collide == nil then true else props.collide
	p.CanQuery = if props.query == nil then p.CanCollide else props.query
	p.CanTouch = false
	p.CastShadow = props.shadow == true
	p.CollisionGroup = props.group or "TB_Structure"
	if props.physics then
		p.CustomPhysicalProperties = props.physics
	end
	p.Name = props.name or "Pieza"
	if props.floor then
		p:SetAttribute("TB_Floor", true)
	end
	p.Parent = parent
	if props.grab then
		CollectionService:AddTag(p, "TB_Grabbable")
	end
	return p
end
ArenaBuilder.part = part

local function line(parent, origin: Vector3, center: Vector3, size: Vector3, color: Color3)
	return part(parent, {
		name = "Linea",
		size = size,
		cframe = CFrame.new(origin + center + Vector3.new(0, Config.StadiumSkins.Lift.line, 0)),
		color = color,
		material = Enum.Material.SmoothPlastic,
		collide = false,
		query = false,
	})
end

--[[
	Construye un estadio en `origin` (centro del campo a ras de suelo). Devuelve un objeto arena.
]]
function ArenaBuilder.build(stadium: string, origin: Vector3, id: string)
	local F = Config.Field
	local SK = skins()
	local skin = SK[stadium] or SK.Playa
	local model = Instance.new("Model")
	model.Name = "Estadio_" .. stadium .. "_" .. id
	model:SetAttribute("Stadium", stadium)
	model:SetAttribute("Sky", skin.sky)
	-- [U-17] Datos para la piel del cliente (Arena/StadiumPresenter): dónde está y cuánto mide ESTA cancha.
	model:SetAttribute("Origin", origin)
	model:SetAttribute("FieldLength", F.Length)
	model:SetAttribute("FieldWidth", F.Width)
	local grab = Instance.new("Folder")
	grab.Name = "Grabbables"
	grab.Parent = model
	local deco = Instance.new("Folder")
	deco.Name = "Deco"
	deco.Parent = model

	local L, W = F.Length, F.Width
	local hx, hz = L / 2, W / 2
	local floorMat = mat(skin.floorMat, Enum.Material.SmoothPlastic)
	local padMat = mat("Fabric", Enum.Material.SmoothPlastic)
	local vinyl = mat("Rubber", Enum.Material.SmoothPlastic)

	-- Superficie de juego 112 × 64 (E-04), en cuatro cuadrantes para leer el campo.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part(model, {
				name = "CampoBase",
				size = Vector3.new(hx, 2, hz),
				cframe = CFrame.new(origin + Vector3.new(sx * hx / 2, -1, sz * hz / 2)),
				color = if sx * sz > 0 then skin.floor else skin.floorAlt,
				material = floorMat,
				group = "TB_Floor",
				floor = true,
				physics = PhysicalProperties.new(0.7, Config.Physics.FloorFriction, 0.1, 1, 1),
			})
		end
	end

	-- [U-17] Con disco de hielo (Nieve), el círculo de saque y la línea de medio campo se dibujan ENCIMA del hielo
	-- (antes el disco, de radio 18, los tapaba) y el disco lleva un aro fino y contrastado en su borde.
	local Lift = Config.StadiumSkins.Lift
	local ice = nil
	for _, el in (Config.Stadiums[stadium] and Config.Stadiums[stadium].elements) or {} do
		if el.kind == "Hielo" then
			ice = el
		end
	end
	local circleY = if ice then Lift.overIce else Lift.line

	-- Líneas: media, círculo central (radio 14 = distancia de respeto), áreas 32 × 14 y líneas de gol.
	line(model, origin, Vector3.new(0, 0, 0), Vector3.new(0.5, 0.06, W - 1), skin.line)
	local radius = F.CenterCircleRadius
	for i = 0, 39 do
		local a0 = (i / 40) * math.pi * 2
		local a1 = ((i + 1) / 40) * math.pi * 2
		local p0 = Vector3.new(math.cos(a0) * radius, 0, math.sin(a0) * radius)
		local p1 = Vector3.new(math.cos(a1) * radius, 0, math.sin(a1) * radius)
		local mid = (p0 + p1) / 2
		local seg = part(model, {
			name = "Circulo",
			size = Vector3.new(0.5, 0.06, (p1 - p0).Magnitude + 0.1),
			cframe = CFrame.lookAt(origin + mid + Vector3.new(0, circleY, 0), origin + p1 + Vector3.new(0, circleY, 0)),
			color = skin.line,
			collide = false,
			query = false,
		})
		seg.Parent = deco
	end
	if ice then
		local c = StadiumDefinition.toLocal(ice.center)
		local centre = Vector3.new(c.x, 0, c.z)
		-- Tramo de la línea de medio campo que cruza el disco, a la altura del círculo.
		part(deco, {
			name = "LineaHielo",
			size = Vector3.new(0.5, 0.06, ice.radius * 2 - 0.5),
			cframe = CFrame.new(origin + centre + Vector3.new(0, circleY, 0)),
			color = skin.line,
			collide = false,
			query = false,
		})
		-- Aro del borde del disco: el límite de la zona resbaladiza se lee durante todo el partido.
		local R = Config.StadiumSkins.IceRim
		for i = 0, R.segments - 1 do
			local a0 = (i / R.segments) * math.pi * 2
			local a1 = ((i + 1) / R.segments) * math.pi * 2
			local p0 = centre + Vector3.new(math.cos(a0) * ice.radius, Lift.rim, math.sin(a0) * ice.radius)
			local p1 = centre + Vector3.new(math.cos(a1) * ice.radius, Lift.rim, math.sin(a1) * ice.radius)
			part(deco, {
				name = "AroHielo",
				size = Vector3.new(R.width, 0.06, (p1 - p0).Magnitude + 0.1),
				cframe = CFrame.lookAt(origin + (p0 + p1) / 2, origin + p1),
				color = R.color,
				collide = false,
				query = false,
			})
		end
	end
	for _, sgn in { -1, 1 } do
		local gx = sgn * hx
		local ax = gx - sgn * F.AreaDepth
		line(model, origin, Vector3.new(gx, 0, 0), Vector3.new(0.6, 0.06, W - 1), skin.line)
		line(model, origin, Vector3.new(ax, 0, 0), Vector3.new(0.5, 0.06, F.AreaWidth), skin.line)
		line(
			model,
			origin,
			Vector3.new((gx + ax) / 2, 0, F.AreaWidth / 2),
			Vector3.new(F.AreaDepth, 0.06, 0.5),
			skin.line
		)
		line(
			model,
			origin,
			Vector3.new((gx + ax) / 2, 0, -F.AreaWidth / 2),
			Vector3.new(F.AreaDepth, 0.06, 0.5),
			skin.line
		)
	end

	-- Paredes hinchables de 6 studs (regla 1): el balón rebota y sigue en juego. Agarrables (anclas).
	local WH = F.WallHeight
	local wallPhys = PhysicalProperties.new(0.7, 0.4, 0.6, 1, 10)
	for _, sz in { -1, 1 } do
		for i = 0, 13 do
			part(grab, {
				name = "ParedHinchable",
				size = Vector3.new(L / 14, WH, 1.5),
				cframe = CFrame.new(origin + Vector3.new(-hx + (i + 0.5) * L / 14, WH / 2, sz * (hz + 0.75))),
				color = if i % 2 == 0 then skin.wall else skin.wallAlt,
				material = vinyl,
				grab = true,
				physics = wallPhys,
			})
		end
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local len = hz - F.GoalWidth / 2 - F.PostThickness
			part(grab, {
				name = "ParedFondo",
				size = Vector3.new(1.5, WH, len),
				cframe = CFrame.new(
					origin + Vector3.new(sx * (hx + 0.75), WH / 2, sz * (F.GoalWidth / 2 + F.PostThickness + len / 2))
				),
				color = skin.wall,
				material = vinyl,
				grab = true,
				physics = wallPhys,
			})
		end
	end

	-- Porterías de 20 × 14 × 6 (§4.8): postes y larguero agarrables (jugada 7: portero colgado).
	-- [P-40] La red del fondo es elástica: su colisión está a GoalNetDepth para que el balón entero cruce.
	local GW, GH, GD, PT = F.GoalWidth, F.GoalHeight, F.GoalDepth, F.PostThickness
	local ND = F.GoalNetDepth
	local goals = {}
	for _, team in { "A", "B" } do
		local sgn = Config.Teams[team].side -- A (Tomate) defiende −X; B (Cielo), +X
		local gx = sgn * hx
		local tcol = Config.Teams[team].color
		for _, sz in { -1, 1 } do
			part(grab, {
				name = "Poste",
				size = Vector3.new(PT, GH, PT),
				cframe = CFrame.new(origin + Vector3.new(gx, GH / 2, sz * (GW / 2 + PT / 2))),
				color = tcol,
				grab = true,
			})
			part(model, {
				name = "RedLateral",
				size = Vector3.new(ND, GH, 0.4),
				cframe = CFrame.new(origin + Vector3.new(gx + sgn * ND / 2, GH / 2, sz * (GW / 2 + PT))),
				color = Color3.new(1, 1, 1),
				transparency = 0.55,
				material = padMat,
			})
		end
		part(grab, {
			name = "Larguero",
			size = Vector3.new(PT, PT, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx, GH + PT / 2, 0)),
			color = tcol,
			grab = true,
		})
		part(model, {
			name = "MarcoFondo",
			size = Vector3.new(0.3, GH, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * GD, GH / 2, 0)),
			color = Color3.new(1, 1, 1),
			transparency = 0.8,
			material = padMat,
			collide = false,
			query = false,
		})
		part(model, {
			name = "RedFondoElastica",
			size = Vector3.new(0.4, GH, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * ND, GH / 2, 0)),
			color = Color3.new(1, 1, 1),
			transparency = 0.55,
			material = padMat,
			physics = PhysicalProperties.new(0.5, 0.6, 0.05, 1, 100),
		})
		part(model, {
			name = "RedTecho",
			size = Vector3.new(ND, 0.4, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * ND / 2, GH, 0)),
			color = Color3.new(1, 1, 1),
			transparency = 0.6,
			material = padMat,
		})
		part(model, {
			name = "SueloPorteria",
			size = Vector3.new(ND, 2, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * ND / 2, -1, 0)),
			color = tcol:Lerp(Color3.new(1, 1, 1), 0.6),
			group = "TB_Floor",
			floor = true,
		})
		-- [U-16] Banda de goma sobre el larguero: toda la pared del fondo desde el larguero hasta el techo. Un tiro alto
		-- rebota y vuelve al campo (antes podía caer dentro de la portería). Elástica, sin consulta ni agarre.
		local bandH = F.CeilingHeight - GH - PT
		part(model, {
			name = "BandaGoma",
			size = Vector3.new(1, bandH, W),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * 0.5, GH + PT + bandH / 2, 0)),
			color = Color3.fromRGB(255, 194, 60),
			transparency = 0.85,
			material = padMat,
			query = false,
			physics = PhysicalProperties.new(0.5, 0.3, Config.Arcade.BallFeel.Rubber.bandRestitution, 1, 100),
		})
		goals[team] = { x = gx, dir = sgn }
	end

	-- Colchonetas hinchables (catapulta con rebote, nivel 3 del §2.13). Simétricas, fuera de las áreas.
	local mats = {}
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local c = origin + Vector3.new(sx * 28, 0.6, sz * 18)
			local size = Vector3.new(9, 1.2, 7)
			part(model, {
				name = "Colchoneta",
				size = size,
				cframe = CFrame.new(c),
				color = Color3.fromRGB(255, 194, 60), -- Amarillo Botón: neutral para los dos equipos
				material = vinyl,
				group = "TB_Floor",
				floor = true,
				physics = PhysicalProperties.new(0.5, 0.3, 0.9, 1, 100),
			})
			table.insert(mats, { center = c, size = size })
		end
	end

	-- Límites invisibles: techo a 40 (regla 1) y contención exterior para el bote neutral.
	local outer = 16
	for _, sz in { -1, 1 } do
		part(model, {
			name = "Limite",
			size = Vector3.new(L + outer * 2 + 30, F.BoundaryHeight, 2),
			cframe = CFrame.new(origin + Vector3.new(0, F.BoundaryHeight / 2, sz * (hz + outer + 1))),
			transparency = 1,
			group = "TB_Boundary",
			query = false,
		})
	end
	for _, sx in { -1, 1 } do
		part(model, {
			name = "Limite",
			size = Vector3.new(2, F.BoundaryHeight, W + outer * 2 + 4),
			cframe = CFrame.new(origin + Vector3.new(sx * (hx + ND + 8), F.BoundaryHeight / 2, 0)),
			transparency = 1,
			group = "TB_Boundary",
			query = false,
		})
	end
	part(model, {
		name = "TechoInvisible",
		size = Vector3.new(L + 60, 2, W + outer * 2 + 4),
		cframe = CFrame.new(origin + Vector3.new(0, F.CeilingHeight + 1, 0)),
		transparency = 1,
		group = "TB_Boundary",
		query = false,
	})
	for _, sz in { -1, 1 } do
		part(model, {
			name = "Exterior",
			size = Vector3.new(L + ND * 2 + 16, 2, outer),
			cframe = CFrame.new(origin + Vector3.new(0, -1.2, sz * (hz + 1.5 + outer / 2))),
			color = skin.hazard,
			material = if stadium == "Playa" then mat("Glass", Enum.Material.SmoothPlastic) else floorMat,
			transparency = if stadium == "Playa" then 0.15 else 0,
			group = "TB_Floor",
		})
	end
	for _, sx in { -1, 1 } do
		part(model, {
			name = "ExteriorFondo",
			size = Vector3.new(8, 2, W + outer * 2),
			cframe = CFrame.new(origin + Vector3.new(sx * (hx + ND + 4), -1.2, 0)),
			color = skin.hazard,
			material = floorMat,
			group = "TB_Floor",
		})
	end

	-- Banquillo (Expulsado, regla 14): fuera del campo, con vista lateral (cámara DOC 05 §5.9).
	local bench = origin + Vector3.new(0, 0, hz + outer + 10)
	part(model, {
		name = "Banquillo",
		size = Vector3.new(40, 2, 10),
		cframe = CFrame.new(bench + Vector3.new(0, -1, 0)),
		color = Color3.fromRGB(120, 90, 70),
		material = mat("WoodPlanks", Enum.Material.Wood),
		group = "TB_Floor",
		floor = true,
	})
	part(deco, {
		name = "BanquilloRespaldo",
		size = Vector3.new(40, 5, 1),
		cframe = CFrame.new(bench + Vector3.new(0, 2.5, 5)),
		color = Color3.fromRGB(200, 50, 58), -- Rojo Trapo
		material = padMat,
	})

	-- Grada de peluches (decorado sin colisión; en móvil se sustituye por impostores en el cliente).
	local rng = Random.new(#id * 7919 + #stadium)
	for row = 0, 2 do
		local y = 2 + row * 3
		local zrow = -(hz + outer + 6 + row * 4)
		part(deco, {
			name = "Grada",
			size = Vector3.new(L, 3, 4),
			cframe = CFrame.new(origin + Vector3.new(0, y - 1.5, zrow)),
			color = skin.band:Lerp(Color3.new(1, 1, 1), 0.2 + row * 0.15),
			material = padMat,
			collide = false,
			query = false,
		})
		for i = 1, 10 do
			local x = -hx + (i - 0.5) * L / 10 + rng:NextNumber(-2, 2)
			local plush = part(deco, {
				name = "Peluche",
				shape = Enum.PartType.Ball,
				size = Vector3.one * rng:NextNumber(2.2, 3.0),
				cframe = CFrame.new(origin + Vector3.new(x, y + 1.3, zrow)),
				color = Color3.fromHSV(rng:NextNumber(0.08, 0.16), 0.35, 0.95), -- tonos neutros, nunca de equipo
				material = padMat,
				collide = false,
				query = false,
			})
			CollectionService:AddTag(plush, "TB_Crowd")
		end
	end

	-- Elementos del estadio como DATOS (§3.9) + piel.
	local hazard = { stadium = stadium, elements = {} }
	local cfgStadium = Config.Stadiums[stadium]
	for _, el in (cfgStadium and cfgStadium.elements) or {} do
		table.insert(hazard.elements, el)
	end
	-- Estructuras agarrables en las coordenadas del mapa (§3.23): torres con flotador, muñecos de nieve,
	-- antenas y chimeneas. Todas tienen su pareja simétrica (StadiumDefinition.checkSymmetry).
	local vertical = CFrame.Angles(0, 0, math.rad(90))
	for _, st in StadiumDefinition.structures(stadium) do
		local base = origin + Vector3.new(st.x, 0, st.z)
		if st.kind == "FlotadorTorre" then
			part(model, {
				name = "TorreHinchable",
				shape = Enum.PartType.Cylinder,
				size = Vector3.new(10, st.radius * 2, st.radius * 2),
				cframe = CFrame.new(base + Vector3.new(0, 5, 0)) * vertical,
				color = skin.wall,
				material = vinyl,
			})
			part(grab, {
				name = "FlotadorTorre",
				shape = Enum.PartType.Cylinder,
				size = Vector3.new(1.4, st.radius * 2 + 2.2, st.radius * 2 + 2.2),
				cframe = CFrame.new(base + Vector3.new(0, 3.2, 0)) * vertical,
				color = Config.Stadiums.Playa.colors.coral,
				material = vinyl,
				grab = true,
				collide = false,
			})
		elseif st.kind == "MunecoNieve" then
			part(grab, {
				name = "MunecoNieve",
				shape = Enum.PartType.Ball,
				size = Vector3.one * st.radius * 2,
				cframe = CFrame.new(base + Vector3.new(0, st.radius, 0)),
				color = Config.Stadiums.Nieve.colors.snow,
				material = vinyl,
				grab = true,
			})
			part(grab, {
				name = "MunecoNieveCabeza",
				shape = Enum.PartType.Ball,
				size = Vector3.one * st.radius * 1.3,
				cframe = CFrame.new(base + Vector3.new(0, st.radius * 2.5, 0)),
				color = Config.Stadiums.Nieve.colors.snow,
				material = vinyl,
				grab = true,
			})
		elseif st.kind == "Antena" then
			part(grab, {
				name = "Antena",
				size = Vector3.new(st.radius * 2, 9, st.radius * 2),
				cframe = CFrame.new(base + Vector3.new(0, 4.5, 0)),
				color = Color3.fromRGB(180, 180, 190),
				material = Enum.Material.Metal,
				grab = true,
			})
		elseif st.kind == "Chimenea" then
			part(grab, {
				name = "Chimenea",
				size = Vector3.new(st.radius * 2, 7, st.radius * 2),
				cframe = CFrame.new(base + Vector3.new(0, 3.5, 0)),
				color = Color3.fromRGB(150, 70, 60),
				material = Enum.Material.Brick,
				grab = true,
			})
		end
	end

	if stadium == "Playa" then
		-- Bandas de ola (§3.23: z 0–8 y z 56–64, todo el largo).
		local el = cfgStadium.elements[1]
		for _, b in el.bands do
			part(deco, {
				name = "BandaArena",
				size = Vector3.new(L, 0.05, b.z1 - b.z0),
				cframe = CFrame.new(origin + Vector3.new(0, Lift.band, (b.z0 + b.z1) / 2 - hz)),
				color = skin.band,
				material = floorMat,
				collide = false,
				query = false,
			})
		end
		hazard.band = el.bandWidth
	elseif stadium == "Nieve" then
		-- Pista de hielo fija (§3.23: círculo de centro (56, 32) y radio 18).
		local el = cfgStadium.elements[1]
		local c = StadiumDefinition.toLocal(el.center)
		part(model, {
			name = "PistaHielo",
			class = "Part",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(0.2, el.radius * 2, el.radius * 2),
			cframe = CFrame.new(origin + Vector3.new(c.x, 0.1, c.z)) * vertical,
			color = Config.Stadiums.Nieve.colors.ice,
			material = mat("Ice", Enum.Material.SmoothPlastic),
			transparency = 0.15,
			group = "TB_Floor",
			floor = true,
			physics = PhysicalProperties.new(0.9, 0.02, 0.1, 100, 1),
		})
		hazard.iceRadius = el.radius
	elseif stadium == "Tejado" then
		-- Ciudad nocturna al fondo; el campo es siempre la zona más clara (§3.24 regla 3).
		for i = 1, 14 do
			local sx = if i % 2 == 0 then 1 else -1
			local h = rng:NextNumber(30, 70)
			part(deco, {
				name = "Edificio",
				size = Vector3.new(rng:NextNumber(14, 22), h, rng:NextNumber(14, 22)),
				cframe = CFrame.new(origin + Vector3.new(-hx + i * (L / 14) - 8, h / 2 - 30, sx * (hz + outer + 24))),
				color = Config.Stadiums.Tejado.colors.night,
				material = Enum.Material.SmoothPlastic,
				collide = false,
				query = false,
			})
			part(deco, {
				name = "Ventanas",
				size = Vector3.new(10, h * 0.6, 0.2),
				cframe = CFrame.new(
					origin + Vector3.new(-hx + i * (L / 14) - 8, h * 0.45 - 30, sx * (hz + outer + 13))
				),
				color = if i % 3 == 0
					then Config.Stadiums.Tejado.colors.amber
					else Config.Stadiums.Tejado.colors.neonCyan,
				material = Enum.Material.Neon,
				transparency = 0.35,
				collide = false,
				query = false,
			})
		end
		-- Cañones A y B (§3.23): disparan a la vez; lo que esté en su chorro de 6 studs pasa a Lanzado con una
		-- trayectoria fija hasta la zona de aterrizaje de radio 4. Simetría por giro de 180°.
		local cannons = {}
		for _, cn in StadiumDefinition.cannons(stadium) do
			local pos = origin + Vector3.new(cn.origin.x, 2.5, cn.origin.z)
			local yaw = math.atan2(-cn.dir.z, cn.dir.x)
			part(model, {
				name = "CanonAire" .. cn.id,
				shape = Enum.PartType.Cylinder,
				size = Vector3.new(5, 5, 5),
				cframe = CFrame.new(pos) * CFrame.Angles(0, yaw, 0),
				color = Config.Stadiums.Tejado.colors.neonPink,
				material = Enum.Material.Metal,
				collide = false,
			})
			part(deco, {
				name = "Aterrizaje" .. cn.id,
				class = "Part",
				shape = Enum.PartType.Cylinder,
				size = Vector3.new(0.06, cn.landingRadius * 2, cn.landingRadius * 2),
				cframe = CFrame.new(origin + Vector3.new(cn.target.x, Lift.marker, cn.target.z)) * vertical,
				color = Config.Stadiums.Tejado.colors.amber,
				material = Enum.Material.Neon,
				transparency = 0.6,
				collide = false,
				query = false,
			})
			table.insert(cannons, cn)
		end
		hazard.cannons = cannons
	end

	model.Parent = Workspace

	local arena = {
		id = id,
		stadium = stadium,
		model = model,
		origin = origin,
		grabbables = grab,
		goals = goals,
		mats = mats,
		hazard = hazard,
		bench = bench,
		builtAt = os.clock(),
	}
	return arena
end

-- Posiciones de inicio como datos (§3.13), fuera del círculo de respeto (regla 5).
function ArenaBuilder.spawnLocal(team: string, position: string, index: number): Vector3
	local sgn = Config.Teams[team].side
	local hx = Config.Field.Length / 2
	if position == "Ancla" then
		return Vector3.new(sgn * (hx - 4), 0, 0)
	elseif position == "Muelle" then
		return Vector3.new(sgn * 34, 0, 0)
	end
	local z = if index == 1 then -12 else 12
	return Vector3.new(sgn * (Config.Field.CenterCircleRadius + 8), 0, z)
end

-- Zona del estadio bajo un punto local: "Arena" (bandas de ola), "Hielo" (Nieve), "Chorro" (Tejado).
-- Los datos y la geometría viven en Logic/StadiumDefinition (§3.23).
function ArenaBuilder.zoneAt(arena, lp: Vector3): string
	return StadiumDefinition.zoneAt(arena.stadium, lp.X, lp.Z, lp.Y)
end

function ArenaBuilder.destroy(arena)
	arena.model:Destroy()
end

return ArenaBuilder
