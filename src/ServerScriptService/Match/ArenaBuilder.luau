--[[
	ArenaBuilder — estadios procedurales (DOC 03).

	Producción: "Módulo base de 60×36 studs más una piel por estadio". El campo son 2×2 módulos.
	| Playa  | Castillo hinchable, mar de gelatina | Ola en las bandas cada 30 s | Rescate en cadena |
	| Nieve  | Iglú de goma                        | Pista central de hielo fija | Deslizamiento     |
	| Tejado | Ciudad nocturna                     | Cañón de aire cada 20 s     | Pase largo        |
	Elementos deterministas: misma hora → mismo efecto para todos (sin azar).
	Presupuesto móvil: piezas simples, sin texturas pesadas (< 60 K triángulos).
	Efectos de confeti de tela, nunca sangre.
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local ArenaBuilder = {}

local Config

function ArenaBuilder.init(c)
	Config = c.Config
end

local function mat(name: string, fallback: Enum.Material): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else fallback
end

local SKINS = {
	Playa = {
		floor = Color3.fromRGB(240, 214, 160),
		floorAlt = Color3.fromRGB(232, 202, 146),
		floorMat = "Sand",
		line = Color3.fromRGB(255, 255, 255),
		board = Color3.fromRGB(255, 120, 150),
		boardAlt = Color3.fromRGB(255, 220, 90),
		hazard = Color3.fromRGB(120, 230, 190),
		sky = "dia",
	},
	Nieve = {
		floor = Color3.fromRGB(236, 244, 250),
		floorAlt = Color3.fromRGB(224, 236, 246),
		floorMat = "Snow",
		line = Color3.fromRGB(80, 140, 220),
		board = Color3.fromRGB(70, 110, 190),
		boardAlt = Color3.fromRGB(240, 90, 80),
		hazard = Color3.fromRGB(170, 220, 255),
		sky = "nublado",
	},
	Tejado = {
		floor = Color3.fromRGB(64, 66, 78),
		floorAlt = Color3.fromRGB(58, 60, 72),
		floorMat = "Concrete",
		line = Color3.fromRGB(255, 220, 90),
		board = Color3.fromRGB(110, 60, 160),
		boardAlt = Color3.fromRGB(40, 200, 210),
		hazard = Color3.fromRGB(255, 120, 60),
		sky = "noche",
	},
}
ArenaBuilder.Skins = SKINS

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
		cframe = CFrame.new(origin + center + Vector3.new(0, 0.03, 0)),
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
	local skin = SKINS[stadium] or SKINS.Playa
	local model = Instance.new("Model")
	model.Name = "Estadio_" .. stadium .. "_" .. id
	model:SetAttribute("Stadium", stadium)
	model:SetAttribute("Sky", skin.sky)
	local grab = Instance.new("Folder")
	grab.Name = "Grabbables"
	grab.Parent = model
	local deco = Instance.new("Folder")
	deco.Name = "Deco"
	deco.Parent = model

	local L, W = F.Length, F.Width
	local hx, hz = L / 2, W / 2

	-- Módulos base 60×36 (2×2) — DOC 03.
	local floorMat = mat(skin.floorMat, Enum.Material.SmoothPlastic)
	for ix = 0, F.Modules.X - 1 do
		for iz = 0, F.Modules.Y - 1 do
			local cx = -hx + F.ModuleSize.X * (ix + 0.5)
			local cz = -hz + F.ModuleSize.Y * (iz + 0.5)
			part(model, {
				name = "ModuloBase",
				size = Vector3.new(F.ModuleSize.X, 2, F.ModuleSize.Y),
				cframe = CFrame.new(origin + Vector3.new(cx, -1, cz)),
				color = if (ix + iz) % 2 == 0 then skin.floor else skin.floorAlt,
				material = floorMat,
				group = "TB_Floor",
				floor = true,
				physics = PhysicalProperties.new(0.7, Config.Physics.FloorFriction, 0.1, 1, 1),
			})
		end
	end
	-- Franjas del césped/arena (solo visuales).
	for i = -5, 5, 2 do
		line(deco, origin, Vector3.new(i * 10, -0.01, 0), Vector3.new(10, 0.02, W - 2), skin.floorAlt:Lerp(skin.floor, 0.4))
	end

	-- Líneas: central, círculo central (8 m), áreas y líneas de gol.
	line(model, origin, Vector3.new(0, 0, 0), Vector3.new(0.5, 0.06, W - 1), skin.line)
	local radius = F.CenterCircle
	for i = 0, 31 do
		local a0 = (i / 32) * math.pi * 2
		local a1 = ((i + 1) / 32) * math.pi * 2
		local p0 = Vector3.new(math.cos(a0) * radius, 0, math.sin(a0) * radius)
		local p1 = Vector3.new(math.cos(a1) * radius, 0, math.sin(a1) * radius)
		local mid = (p0 + p1) / 2
		local seg = part(model, {
			name = "Circulo",
			size = Vector3.new(0.5, 0.06, (p1 - p0).Magnitude + 0.1),
			cframe = CFrame.lookAt(origin + mid + Vector3.new(0, 0.03, 0), origin + p1 + Vector3.new(0, 0.03, 0)),
			color = skin.line,
			collide = false,
			query = false,
		})
		seg.Parent = deco
	end
	for _, sgn in { -1, 1 } do
		local gx = sgn * hx
		local ax = gx - sgn * F.AreaDepth
		line(model, origin, Vector3.new(gx, 0, 0), Vector3.new(0.6, 0.06, W - 1), skin.line)
		line(model, origin, Vector3.new(ax, 0, 0), Vector3.new(0.5, 0.06, F.AreaWidth), skin.line)
		line(model, origin, Vector3.new((gx + ax) / 2, 0, F.AreaWidth / 2), Vector3.new(F.AreaDepth, 0.06, 0.5), skin.line)
		line(model, origin, Vector3.new((gx + ax) / 2, 0, -F.AreaWidth / 2), Vector3.new(F.AreaDepth, 0.06, 0.5), skin.line)
	end

	-- Bandas acolchadas (agarrables: anclarse / ancla de cadena).
	local BH = F.BoardHeight
	local padMat = mat("Fabric", Enum.Material.SmoothPlastic)
	for _, sz in { -1, 1 } do
		for i = 0, 11 do
			part(grab, {
				name = "Banda",
				size = Vector3.new(L / 12, BH, 1),
				cframe = CFrame.new(origin + Vector3.new(-hx + (i + 0.5) * L / 12, BH / 2, sz * (hz + 0.5))),
				color = if i % 2 == 0 then skin.board else skin.boardAlt,
				material = padMat,
				grab = true,
				physics = PhysicalProperties.new(0.7, 0.4, 0.6, 1, 10),
			})
		end
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local len = hz - F.GoalWidth / 2
			part(grab, {
				name = "BandaFondo",
				size = Vector3.new(1, BH, len),
				cframe = CFrame.new(origin + Vector3.new(sx * (hx + 0.5), BH / 2, sz * (F.GoalWidth / 2 + len / 2))),
				color = skin.board,
				material = padMat,
				grab = true,
				physics = PhysicalProperties.new(0.7, 0.4, 0.6, 1, 10),
			})
		end
	end

	-- Porterías: postes y larguero agarrables (jugada 7: portero colgado del larguero).
	local GW, GH, GD, PT = F.GoalWidth, F.GoalHeight, F.GoalDepth, F.PostThickness
	local goals = {}
	for _, team in { "A", "B" } do
		local sgn = if team == "A" then -1 else 1 -- A defiende −X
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
				size = Vector3.new(GD, GH, 0.4),
				cframe = CFrame.new(origin + Vector3.new(gx + sgn * GD / 2, GH / 2, sz * (GW / 2 + PT))),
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
			name = "RedFondo",
			size = Vector3.new(0.4, GH, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * GD, GH / 2, 0)),
			color = Color3.new(1, 1, 1),
			transparency = 0.55,
			material = padMat,
		})
		part(model, {
			name = "RedTecho",
			size = Vector3.new(GD, 0.4, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * GD / 2, GH, 0)),
			color = Color3.new(1, 1, 1),
			transparency = 0.6,
			material = padMat,
		})
		part(model, {
			name = "SueloPorteria",
			size = Vector3.new(GD, 2, GW + PT * 2),
			cframe = CFrame.new(origin + Vector3.new(gx + sgn * GD / 2, -1, 0)),
			color = tcol:Lerp(Color3.new(1, 1, 1), 0.6),
			group = "TB_Floor",
			floor = true,
		})
		goals[team] = { x = gx, dir = sgn }
	end

	-- Colchonetas hinchables (rebote de catapulta, nivel 3). Una por cuadrante.
	local mats = {}
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local c = origin + Vector3.new(sx * 34, 0.6, sz * 24)
			local size = Vector3.new(10, 1.2, 8)
			part(model, {
				name = "Colchoneta",
				size = size,
				cframe = CFrame.new(c),
				color = if sx < 0 then Config.Teams.A.light else Config.Teams.B.light,
				material = mat("Rubber", Enum.Material.SmoothPlastic),
				group = "TB_Floor",
				floor = true,
				physics = PhysicalProperties.new(0.5, 0.3, 0.9, 1, 100),
			})
			table.insert(mats, { center = c, size = size })
		end
	end

	-- Límites invisibles (bandas de seguridad y techo).
	local outer = 20
	for _, sz in { -1, 1 } do
		part(model, {
			name = "Limite",
			size = Vector3.new(L + outer * 2 + 30, Config.Field.BoundaryHeight, 2),
			cframe = CFrame.new(origin + Vector3.new(0, Config.Field.BoundaryHeight / 2, sz * (hz + outer + 1))),
			transparency = 1,
			group = "TB_Boundary",
			query = false,
		})
	end
	for _, sx in { -1, 1 } do
		part(model, {
			name = "Limite",
			size = Vector3.new(2, Config.Field.BoundaryHeight, W + outer * 2 + 4),
			cframe = CFrame.new(origin + Vector3.new(sx * (hx + GD + 8), Config.Field.BoundaryHeight / 2, 0)),
			transparency = 1,
			group = "TB_Boundary",
			query = false,
		})
	end
	part(model, {
		name = "Techo",
		size = Vector3.new(L + 60, 2, W + outer * 2 + 4),
		cframe = CFrame.new(origin + Vector3.new(0, Config.Field.BoundaryHeight, 0)),
		transparency = 1,
		group = "TB_Boundary",
		query = false,
	})
	-- Suelo exterior entre las bandas y el límite (zona de peligro según la piel).
	for _, sz in { -1, 1 } do
		part(model, {
			name = "Exterior",
			size = Vector3.new(L + GD * 2 + 16, 2, outer),
			cframe = CFrame.new(origin + Vector3.new(0, -1.2, sz * (hz + 1 + outer / 2))),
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
			cframe = CFrame.new(origin + Vector3.new(sx * (hx + GD + 4), -1.2, 0)),
			color = skin.hazard,
			material = floorMat,
			group = "TB_Floor",
		})
	end

	-- Banquillo (expulsión temporal de 20 s): plataforma fuera del límite.
	local bench = origin + Vector3.new(0, 0, hz + outer + 12)
	part(model, {
		name = "Banquillo",
		size = Vector3.new(48, 2, 10),
		cframe = CFrame.new(bench + Vector3.new(0, -1, 0)),
		color = Color3.fromRGB(120, 90, 70),
		material = mat("WoodPlanks", Enum.Material.Wood),
		group = "TB_Floor",
		floor = true,
	})
	part(deco, {
		name = "BanquilloRespaldo",
		size = Vector3.new(48, 5, 1),
		cframe = CFrame.new(bench + Vector3.new(0, 2.5, 5)),
		color = Color3.fromRGB(176, 38, 47),
		material = padMat,
	})

	-- Grada de peluches (decorado barato: bloques + cabezas redondas).
	local rng = Random.new(#id * 7919 + #stadium)
	for _, sz in { -1, 1 } do
		if sz == 1 then
			continue -- el banquillo ocupa este lado
		end
		for row = 0, 2 do
			local y = 2 + row * 3
			local zrow = sz * (hz + outer + 6 + row * 4)
			part(deco, {
				name = "Grada",
				size = Vector3.new(L, 3, 4),
				cframe = CFrame.new(origin + Vector3.new(0, y - 1.5, zrow)),
				color = Color3.fromRGB(176, 38, 47):Lerp(Color3.new(1, 1, 1), row * 0.15),
				material = padMat,
				collide = false,
				query = false,
			})
			for i = 1, 10 do
				local x = -hx + (i - 0.5) * L / 10 + rng:NextNumber(-2, 2)
				part(deco, {
					name = "Peluche",
					shape = Enum.PartType.Ball,
					size = Vector3.one * rng:NextNumber(2.2, 3.0),
					cframe = CFrame.new(origin + Vector3.new(x, y + 1.3, zrow)),
					color = Color3.fromHSV(rng:NextNumber(), 0.45, 0.95),
					material = padMat,
					collide = false,
					query = false,
				})
			end
		end
	end

	-- Piel específica del estadio.
	local hazard = { stadium = stadium }
	if stadium == "Playa" then
		-- Castillo hinchable tras cada portería (almenas agarrables).
		for _, sx in { -1, 1 } do
			local base = origin + Vector3.new(sx * (hx + GD + 4), 0, 0)
			for k = -2, 2 do
				part(grab, {
					name = "Almena",
					size = Vector3.new(4, 10 + (k % 2) * 3, 6),
					cframe = CFrame.new(base + Vector3.new(0, 5 + (k % 2) * 1.5, k * 8)),
					color = if k % 2 == 0 then Color3.fromRGB(255, 120, 150) else Color3.fromRGB(255, 220, 90),
					material = mat("Rubber", Enum.Material.SmoothPlastic),
					grab = true,
					physics = PhysicalProperties.new(0.4, 0.3, 0.85, 1, 100),
				})
			end
		end
		hazard.wavePeriod = Config.Stadiums.Playa.period
		hazard.warning = Config.Stadiums.Playa.warning
	elseif stadium == "Nieve" then
		-- Pista central de hielo fija (deslizamiento).
		local rink = part(model, {
			name = "PistaHielo",
			size = Vector3.new(44, 0.2, 26),
			cframe = CFrame.new(origin + Vector3.new(0, 0.1, 0)),
			color = Color3.fromRGB(190, 230, 255),
			material = mat("Ice", Enum.Material.SmoothPlastic),
			transparency = 0.15,
			group = "TB_Floor",
			floor = true,
			physics = PhysicalProperties.new(0.9, 0.02, 0.1, 100, 1),
		})
		hazard.ice = { center = rink.Position - origin, size = rink.Size }
		-- Iglús de goma (rebotan; la cúpula es agarrable).
		for _, sz in { -1, 1 } do
			local c = origin + Vector3.new(0, 0, sz * (hz - 7))
			part(grab, {
				name = "Iglu",
				shape = Enum.PartType.Ball,
				size = Vector3.one * 11,
				cframe = CFrame.new(c + Vector3.new(0, 0.5, 0)),
				color = Color3.fromRGB(245, 250, 255),
				material = mat("Rubber", Enum.Material.SmoothPlastic),
				grab = true,
				physics = PhysicalProperties.new(0.4, 0.3, 0.8, 1, 100),
			})
		end
	elseif stadium == "Tejado" then
		-- Ciudad nocturna (bloques con ventanas de neón).
		for i = 1, 14 do
			local sx = if i % 2 == 0 then 1 else -1
			local h = rng:NextNumber(30, 70)
			part(deco, {
				name = "Edificio",
				size = Vector3.new(rng:NextNumber(14, 22), h, rng:NextNumber(14, 22)),
				cframe = CFrame.new(origin + Vector3.new(-hx + i * (L / 14) - 8, h / 2 - 30, sx * (hz + outer + 24))),
				color = Color3.fromRGB(30, 30, 46),
				material = Enum.Material.SmoothPlastic,
				collide = false,
				query = false,
			})
			part(deco, {
				name = "Ventanas",
				size = Vector3.new(10, h * 0.6, 0.2),
				cframe = CFrame.new(origin + Vector3.new(-hx + i * (L / 14) - 8, h * 0.45 - 30, sx * (hz + outer + 13))),
				color = if i % 3 == 0 then Color3.fromRGB(255, 220, 120) else Color3.fromRGB(120, 220, 255),
				material = Enum.Material.Neon,
				transparency = 0.35,
				collide = false,
				query = false,
			})
		end
		-- Cañones de aire en las bandas (se alternan cada 20 s).
		local cannons = {}
		for idx, spec in { { x = -30, sz = -1 }, { x = 30, sz = 1 }, { x = 30, sz = -1 }, { x = -30, sz = 1 } } do
			local pos = origin + Vector3.new(spec.x, 2.5, spec.sz * (hz + 4))
			part(model, {
				name = "Canon" .. idx,
				shape = Enum.PartType.Cylinder,
				size = Vector3.new(6, 5, 5),
				cframe = CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0),
				color = Color3.fromRGB(255, 120, 60),
				material = Enum.Material.Metal,
			})
			table.insert(cannons, { pos = pos - origin, dir = Vector3.new(0, 0, -spec.sz) })
		end
		hazard.cannons = cannons
		hazard.cannonPeriod = Config.Stadiums.Tejado.period
		hazard.warning = Config.Stadiums.Tejado.warning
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

-- Posiciones de saque (a ≥ 8 m del centro, DOC 04 §4.2). index = 1..2 para corredores.
function ArenaBuilder.spawnLocal(team: string, position: string, index: number): Vector3
	local sgn = if team == "A" then -1 else 1
	local hx = Config.Field.Length / 2
	if position == "Ancla" then
		return Vector3.new(sgn * (hx - 5), 0, 0)
	elseif position == "Muelle" then
		return Vector3.new(sgn * 40, 0, 0)
	end
	local z = if index == 1 then -14 else 14
	return Vector3.new(sgn * 31, 0, z)
end

-- Zona de peligro bajo un punto local.
function ArenaBuilder.zoneAt(arena, lp: Vector3): string
	local hz = Config.Field.Width / 2
	if arena.stadium == "Playa" and math.abs(lp.Z) > hz + 0.8 then
		return "Gelatina"
	end
	local ice = arena.hazard.ice
	if ice then
		local d = lp - ice.center
		if math.abs(d.X) <= ice.size.X / 2 and math.abs(d.Z) <= ice.size.Z / 2 and lp.Y < 4 then
			return "Hielo"
		end
	end
	return ""
end

function ArenaBuilder.destroy(arena)
	arena.model:Destroy()
end

return ArenaBuilder
