--[[
	ArtKit — "arte" procedural de los Blanditos (DOC 03; DOC 12 §12.10; paso 14 «Arte»).

	Sin recursos externos: cada pieza del catálogo se construye con primitivas y SurfaceGui.
	La rareza refleja elaboración visual (DOC 12 §12.4): común = recolor con patrón; poco común =
	tela nueva; raro = detalle 3D; épico = con animación; legendario = animación, efecto y sonido.
	El equipo de arte puede sustituir cualquier definición por mallas/texturas sin tocar la lógica:
	cada función recibe un "builder" y solo añade piezas visuales sin masa ni colisión.

	Coordenadas: relativas al centro de cada parte del rig en reposo; el rig mira a −Z
	(delante = −Z, detrás = +Z, derecha = +X).
]]

local ArtKit = {}

local C3 = Color3.fromRGB
local A = CFrame.Angles
local rad = math.rad

---------------------------------------------------------------------------
-- Pintura de superficies (patrones y caras) con SurfaceGui
---------------------------------------------------------------------------
local function frame(parent: Instance, pos: UDim2, size: UDim2, color: Color3, round: boolean?, rot: number?)
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
ArtKit.frame = frame

local function glyph(parent: Instance, pos: UDim2, size: UDim2, text: string, color: Color3, rot: number?)
	local t = Instance.new("TextLabel")
	t.Position = pos
	t.Size = size
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = color
	t.Rotation = rot or 0
	t.Parent = parent
	return t
end
ArtKit.glyph = glyph

local function s(x, y)
	return UDim2.fromScale(x, y)
end

-- Generadores de patrón (pintan sobre un Frame que ocupa todo el panel).
local PAINT = {}
PAINT.checker = function(f, p)
	local cols, rows = p.cols or 6, p.rows or 4
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			if (i + j) % 2 == 0 then
				frame(f, s((i + 0.5) / cols, (j + 0.5) / rows), s(1 / cols, 1 / rows), p.fg)
			end
		end
	end
end
PAINT.dots = function(f, p)
	local sizes = p.sizes or { 0.12 }
	local k = 0
	for j = 0, (p.rows or 3) - 1 do
		for i = 0, (p.cols or 4) - 1 do
			k += 1
			local sz = sizes[(k % #sizes) + 1]
			local off = if j % 2 == 0 then 0 else 0.5
			frame(
				f,
				s((i + 0.5 + off * 0.5) / (p.cols or 4), (j + 0.5) / (p.rows or 3)),
				UDim2.fromScale(sz, sz * 1.5),
				p.fg,
				true
			)
		end
	end
end
PAINT.stripesH = function(f, p)
	local n = p.n or 5
	for i = 0, n - 1 do
		frame(f, s(0.5, (i + 0.5) / n), s(1, 0.5 / n), if p.alt and i % 2 == 1 then p.alt else p.fg)
	end
end
PAINT.stripesV = function(f, p)
	local n = p.n or 6
	for i = 0, n - 1, 2 do
		frame(f, s((i + 0.5) / n, 0.5), s(1 / n, 1), p.fg)
	end
end
PAINT.zigzag = function(f, p)
	for j = 0, 2 do
		for i = 0, 5 do
			frame(f, s((i + 0.5) / 6, (j + 0.5) / 3), s(0.06, 0.5), p.fg, false, if i % 2 == 0 then 45 else -45)
		end
	end
end
PAINT.diamonds = function(f, p)
	for j = 0, 2 do
		for i = 0, 3 do
			frame(
				f,
				s((i + 0.5) / 4, (j + 0.5) / 3),
				s(0.16, 0.22),
				if (i + j) % 2 == 0 then p.fg else (p.alt or p.fg),
				false,
				45
			)
		end
	end
	if p.lines then
		frame(f, s(0.5, 0.5), s(1.4, 0.015), p.lines, false, 30)
		frame(f, s(0.5, 0.5), s(1.4, 0.015), p.lines, false, -30)
	end
end
PAINT.tartan = function(f, p)
	for i = 0, 3 do
		local band = frame(f, s((i + 0.5) / 4, 0.5), s(0.08, 1), p.fg)
		band.BackgroundTransparency = 0.35
		local band2 = frame(f, s(0.5, (i + 0.5) / 4), s(1, 0.1), p.alt or p.fg)
		band2.BackgroundTransparency = 0.35
	end
end
PAINT.glyphs = function(f, p)
	local cols, rows = p.cols or 4, p.rows or 3
	for j = 0, rows - 1 do
		for i = 0, cols - 1 do
			local off = if j % 2 == 0 then 0 else 0.5
			glyph(
				f,
				s((i + 0.5 + off * 0.4) / cols, (j + 0.5) / rows),
				s(0.9 / cols, 0.9 / rows),
				p.glyph,
				if p.alt and (i + j) % 2 == 1 then p.alt else p.fg,
				if p.spin then (i * 37 + j * 23) % 90 - 45 else 0
			)
		end
	end
end
PAINT.pixels = function(f, p)
	local palette = p.palette
	for j = 0, 5 do
		for i = 0, 7 do
			local idx = ((i * 7 + j * 13) % (#palette + 2)) + 1
			if palette[idx] then
				frame(f, s((i + 0.5) / 8, (j + 0.5) / 6), s(1 / 8, 1 / 6), palette[idx])
			end
		end
	end
end
PAINT.camo = function(f, p)
	for k = 0, 9 do
		local x = ((k * 37) % 100) / 100
		local y = ((k * 61) % 100) / 100
		local sz = 0.18 + ((k * 13) % 10) / 40
		local b = frame(f, s(x, y), s(sz, sz * 1.4), if k % 2 == 0 then p.fg else p.alt, true)
		b.Rotation = k * 31
	end
end
PAINT.constellation = function(f, p)
	local pts = { { 0.15, 0.3 }, { 0.35, 0.2 }, { 0.5, 0.45 }, { 0.7, 0.3 }, { 0.85, 0.6 }, { 0.3, 0.7 }, { 0.6, 0.8 } }
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dx, dy = b[1] - a[1], (b[2] - a[2]) * 0.7
		local len = math.sqrt(dx * dx + dy * dy)
		local l = frame(f, s((a[1] + b[1]) / 2, (a[2] + b[2]) / 2), s(len, 0.02), p.alt)
		l.Rotation = math.deg(math.atan2(dy, dx))
		l.BackgroundTransparency = 0.3
	end
	for _, pt in pts do
		glyph(f, s(pt[1], pt[2]), s(0.14, 0.2), "✦", p.fg)
	end
end
PAINT.flames = function(f, p)
	for i = 0, 5 do
		glyph(f, s((i + 0.5) / 6, 0.62), s(0.24, 0.7), "▲", p.fg)
		glyph(f, s((i + 0.5) / 6, 0.72), s(0.14, 0.4), "▲", p.alt)
	end
end
PAINT.waves = function(f, p)
	for j = 0, 3 do
		glyph(f, s(0.5, (j + 0.5) / 4), s(1, 0.28), "〰〰〰", if j % 2 == 0 then p.fg else (p.alt or p.fg))
	end
end
PAINT.quilt = function(f, p)
	PAINT.diamonds(f, { fg = p.fg, alt = p.alt, lines = p.lines })
end
PAINT.patches = function(f, p)
	for k = 0, (p.n or 6) - 1 do
		local x = 0.12 + ((k * 0.29) % 0.8)
		local y = 0.15 + ((k * 0.43) % 0.72)
		local patch = frame(f, s(x, y), s(0.22, 0.3), p.palette[(k % #p.palette) + 1])
		patch.Rotation = (k * 17) % 20 - 10
		local stroke = Instance.new("UIStroke")
		stroke.Color = C3(40, 30, 30)
		stroke.Thickness = 1
		stroke.Transparency = 0.4
		stroke.Parent = patch
	end
end
ArtKit.Paint = PAINT

function ArtKit.paint(target: Frame, spec)
	if not spec then
		return
	end
	target.BackgroundColor3 = spec.base or target.BackgroundColor3
	local fn = PAINT[spec.kind]
	if fn then
		fn(target, spec)
	end
end

---------------------------------------------------------------------------
-- B. Patrones (zonas no reservadas)
---------------------------------------------------------------------------
ArtKit.Patterns = {
	patron_vichy = { kind = "checker", base = C3(255, 255, 255), fg = C3(220, 90, 100), cols = 8, rows = 5 },
	patron_lunares_grandes = {
		kind = "dots",
		base = C3(250, 230, 120),
		fg = C3(200, 60, 80),
		sizes = { 0.1, 0.16, 0.22 },
		cols = 4,
		rows = 3,
	},
	patron_zigzag = { kind = "zigzag", base = C3(90, 200, 220), fg = C3(255, 255, 255) },
	patron_escoces = { kind = "tartan", base = C3(160, 40, 50), fg = C3(30, 60, 40), alt = C3(250, 210, 80) },
	patron_pata_de_gallo = { kind = "diamonds", base = C3(240, 240, 235), fg = C3(30, 30, 30), alt = C3(30, 30, 30) },
	patron_argyle = {
		kind = "diamonds",
		base = C3(90, 60, 120),
		fg = C3(150, 110, 190),
		alt = C3(230, 200, 90),
		lines = C3(255, 255, 255),
	},
	patron_estrellas_cosidas = {
		kind = "glyphs",
		glyph = "★",
		base = C3(40, 50, 110),
		fg = C3(250, 220, 90),
		spin = true,
	},
	patron_ondas_de_playa = { kind = "waves", base = C3(250, 225, 170), fg = C3(40, 150, 210), alt = C3(90, 200, 220) },
	patron_copos = {
		kind = "glyphs",
		glyph = "❄",
		base = C3(150, 200, 240),
		fg = C3(255, 255, 255),
		cols = 4,
		rows = 3,
	},
	patron_camuflaje_de_retales = {
		kind = "camo",
		base = C3(120, 140, 90),
		fg = C3(90, 110, 70),
		alt = C3(150, 165, 115),
	},
	patron_constelacion = {
		kind = "constellation",
		base = C3(20, 24, 60),
		fg = C3(255, 240, 180),
		alt = C3(160, 180, 255),
	},
	patron_llamas_de_fieltro = { kind = "flames", base = C3(60, 30, 30), fg = C3(255, 110, 40), alt = C3(255, 220, 70) },
	patron_pixel_8_bit = {
		kind = "pixels",
		base = C3(30, 30, 40),
		palette = { C3(255, 80, 120), C3(80, 220, 255), C3(255, 230, 80), C3(120, 255, 140) },
	},
	patron_patron_de_mi_club = {
		kind = "glyphs",
		glyph = "✪",
		base = C3(255, 255, 255),
		fg = C3(176, 38, 47),
		cols = 3,
		rows = 2,
	},
	patron_tablero_de_trapogol = {
		kind = "glyphs",
		glyph = "●",
		base = C3(30, 110, 60),
		fg = C3(255, 255, 255),
		cols = 5,
		rows = 3,
		glow = true,
	},
	-- Pase T1 «Verano de Trapo» (Vol. II, E-10).
	patron_cubitos = {
		kind = "glyphs",
		glyph = "◻",
		base = C3(190, 230, 250),
		fg = C3(255, 255, 255),
		cols = 5,
		rows = 3,
	},
	patron_sandias = {
		kind = "glyphs",
		glyph = "◓",
		base = C3(120, 200, 110),
		fg = C3(240, 70, 80),
		cols = 4,
		rows = 3,
	},
	patron_hawaiano = {
		kind = "glyphs",
		glyph = "✿",
		base = C3(30, 120, 150),
		fg = C3(255, 150, 190),
		cols = 4,
		rows = 3,
	},
}

---------------------------------------------------------------------------
-- A. Diseños corporales (20): colores, material y detalles
---------------------------------------------------------------------------
local function stitches(b, partName: string, from: Vector3, to: Vector3, n: number, color: Color3)
	for i = 0, n - 1 do
		local p = from:Lerp(to, (i + 0.5) / n)
		b:box(partName, Vector3.new(0.08, 0.08, 0.16), CFrame.new(p) * A(0, 0, rad(45)), color)
	end
end

ArtKit.Bodies = {
	cuerpo_lona_de_entreno = {
		main = C3(226, 205, 160),
		second = C3(196, 172, 128),
		extras = function(b)
			stitches(b, "UpperTorso", Vector3.new(-1.29, -0.7, 0), Vector3.new(-1.29, 0.7, 0), 5, C3(200, 40, 40))
			stitches(b, "UpperTorso", Vector3.new(1.29, -0.7, 0), Vector3.new(1.29, 0.7, 0), 5, C3(200, 40, 40))
		end,
	},
	cuerpo_calcetin_rayado = {
		main = C3(245, 245, 245),
		second = C3(245, 245, 245),
		backPattern = {
			kind = "stripesH",
			base = C3(245, 245, 245),
			fg = C3(210, 50, 60),
			alt = C3(50, 90, 200),
			n = 6,
		},
		extras = function(b)
			for _, limb in { "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg" } do
				b:box(limb, Vector3.new(0.66, 0.14, 0.66), CFrame.new(0, 0.1, 0), C3(210, 50, 60))
			end
		end,
	},
	cuerpo_saco_de_patatas = {
		main = C3(186, 154, 104),
		second = C3(160, 130, 86),
		extras = function(b)
			b:cyl(
				"UpperTorso",
				Vector3.new(0.05, 0.9, 0.9),
				CFrame.new(0, 0.1, 0.83) * A(0, rad(90), 0),
				C3(110, 70, 40)
			)
		end,
	},
	cuerpo_toalla_de_playa = {
		main = C3(80, 200, 220),
		second = C3(250, 250, 250),
		extras = function(b)
			for i = -4, 4 do
				b:box("LowerTorso", Vector3.new(0.12, 0.45, 0.12), CFrame.new(i * 0.24, -0.5, -0.66), C3(255, 255, 255))
			end
		end,
	},
	-- [E-18] Toalla de Rayas Marineras: rizo blanco con rayas azules y flecos.
	cuerpo_toalla_de_rayas_marineras = {
		main = C3(250, 250, 250),
		second = C3(46, 94, 140),
		backPattern = {
			kind = "stripesH",
			base = C3(250, 250, 250),
			fg = C3(46, 94, 140),
			alt = C3(46, 94, 140),
			n = 6,
		},
		extras = function(b)
			for i = -4, 4 do
				b:box("LowerTorso", Vector3.new(0.12, 0.45, 0.12), CFrame.new(i * 0.24, -0.5, -0.66), C3(255, 255, 255))
			end
		end,
	},
	cuerpo_pana_otonal = {
		main = C3(150, 95, 55),
		second = C3(120, 75, 45),
		extras = function(b)
			for _, limb in { "LeftLowerArm", "RightLowerArm" } do
				b:ball(limb, Vector3.new(0.5, 0.45, 0.2), CFrame.new(0, 0.05, 0.3), C3(95, 60, 35))
			end
		end,
	},
	cuerpo_vaquero_remendado = {
		main = C3(70, 105, 165),
		second = C3(55, 85, 140),
		backPattern = {
			kind = "patches",
			base = C3(70, 105, 165),
			palette = { C3(220, 80, 70), C3(240, 200, 80), C3(120, 190, 110), C3(200, 120, 200) },
			n = 4,
		},
	},
	cuerpo_punto_de_abuela = {
		main = C3(240, 200, 120),
		second = C3(200, 90, 90),
		backPattern = { kind = "checker", base = C3(240, 200, 120), fg = C3(200, 90, 90), cols = 4, rows = 3 },
	},
	cuerpo_lona_de_circo = {
		main = C3(230, 50, 55),
		second = C3(250, 250, 250),
		backPattern = { kind = "stripesV", base = C3(250, 250, 250), fg = C3(230, 50, 55), n = 8 },
		extras = function(b)
			for i = -5, 5 do
				b:box(
					"LowerTorso",
					Vector3.new(0.14, 0.4, 0.14),
					CFrame.new(i * 0.2, -0.48, -0.66),
					C3(250, 200, 60),
					"Foil"
				)
			end
		end,
	},
	cuerpo_neopreno_surfero = {
		main = C3(35, 40, 52),
		second = C3(30, 34, 44),
		material = "Rubber",
		extras = function(b)
			b:box("UpperTorso", Vector3.new(0.08, 1.6, 0.06), CFrame.new(0, 0, 0.82), C3(200, 200, 210), "Metal")
			b:box("LeftUpperLeg", Vector3.new(0.86, 0.1, 0.86), CFrame.new(0, 0.1, 0), C3(40, 200, 190))
			b:box("RightUpperLeg", Vector3.new(0.86, 0.1, 0.86), CFrame.new(0, 0.1, 0), C3(40, 200, 190))
		end,
	},
	cuerpo_fieltro_arcade = {
		main = C3(90, 60, 165),
		second = C3(60, 40, 120),
		backPattern = {
			kind = "pixels",
			base = C3(90, 60, 165),
			palette = { C3(255, 90, 180), C3(90, 240, 255), C3(255, 240, 90) },
		},
	},
	cuerpo_edredon_nordico = {
		main = C3(235, 242, 250),
		second = C3(170, 200, 235),
		backPattern = {
			kind = "quilt",
			base = C3(235, 242, 250),
			fg = C3(200, 220, 245),
			alt = C3(170, 200, 235),
			lines = C3(150, 180, 220),
		},
	},
	cuerpo_retal_de_campeon = {
		main = C3(210, 200, 180),
		second = C3(120, 110, 100),
		backPattern = {
			kind = "patches",
			base = C3(210, 200, 180),
			palette = { C3(238, 112, 38), C3(38, 118, 222), C3(176, 38, 47), C3(240, 200, 60) },
			n = 7,
		},
	},
	cuerpo_terciopelo_de_gala = {
		main = C3(115, 20, 42),
		second = C3(80, 15, 30),
		material = "Fabric",
		extras = function(b)
			for k = -1, 1 do
				b:cyl(
					"UpperTorso",
					Vector3.new(0.08, 0.26, 0.26),
					CFrame.new(0, k * 0.45, 0.83) * A(0, rad(90), 0),
					C3(240, 190, 70),
					"Foil"
				)
			end
		end,
	},
	cuerpo_peluche_monstruo = {
		main = C3(95, 190, 95),
		second = C3(70, 150, 70),
		extras = function(b)
			b:cyl("Head", Vector3.new(1.0, 0.35, 0.35), CFrame.new(-0.85, 1.3, 0) * A(0, 0, rad(60)), C3(250, 240, 210))
			b:cyl("Head", Vector3.new(1.0, 0.35, 0.35), CFrame.new(0.85, 1.3, 0) * A(0, 0, rad(120)), C3(250, 240, 210))
			for k = 0, 2 do
				b:ball(
					"LowerTorso",
					Vector3.one * (0.55 - k * 0.12),
					CFrame.new(0, -0.1 - k * 0.15, 0.8 + k * 0.4),
					C3(70, 150, 70)
				)
			end
			for k = -2, 2 do
				b:ball("Head", Vector3.one * 0.45, CFrame.new(k * 0.32, 1.3, 0.3), C3(110, 210, 110))
			end
		end,
		epic = true,
	},
	cuerpo_tapiz_medieval = {
		main = C3(40, 52, 115),
		second = C3(30, 38, 85),
		backPattern = {
			kind = "glyphs",
			glyph = "⛨",
			base = C3(40, 52, 115),
			fg = C3(240, 200, 80),
			alt = C3(200, 60, 60),
			cols = 3,
			rows = 2,
		},
	},
	cuerpo_traje_espacial_acolchado = {
		main = C3(205, 210, 220),
		second = C3(170, 175, 190),
		material = "Foil",
		backPattern = {
			kind = "patches",
			base = C3(205, 210, 220),
			palette = { C3(238, 112, 38), C3(38, 118, 222), C3(240, 240, 240) },
			n = 3,
		},
		extras = function(b)
			b:box("UpperTorso", Vector3.new(1.2, 1.1, 0.5), CFrame.new(0, 0.05, 1.05), C3(180, 185, 200), "Foil")
		end,
	},
	cuerpo_hilo_luminoso = {
		main = C3(40, 40, 62),
		second = C3(30, 30, 48),
		extras = function(b)
			local neon = C3(90, 230, 255)
			for _, spec in
				{
					{ "UpperTorso", Vector3.new(2.6, 0.06, 0.06), CFrame.new(0, 0.5, 0.82) },
					{ "UpperTorso", Vector3.new(0.06, 1.7, 0.06), CFrame.new(0, 0, 0.82) },
					{ "LeftUpperLeg", Vector3.new(0.06, 0.6, 0.06), CFrame.new(0, 0, -0.42) },
					{ "RightUpperLeg", Vector3.new(0.06, 0.6, 0.06), CFrame.new(0, 0, -0.42) },
					{ "LeftUpperArm", Vector3.new(0.06, 0.7, 0.06), CFrame.new(-0.32, 0, 0) },
					{ "RightUpperArm", Vector3.new(0.06, 0.7, 0.06), CFrame.new(0.32, 0, 0) },
				}
			do
				local p = b:box(spec[1], spec[2], spec[3], neon, "Neon")
				p.Transparency = 0.25
				b:pulse(p)
			end
		end,
		legendary = true,
	},
	cuerpo_manta_de_veterano = {
		main = C3(220, 190, 150),
		second = C3(150, 120, 90),
		backPattern = {
			kind = "patches",
			base = C3(220, 190, 150),
			palette = {
				C3(220, 80, 70),
				C3(240, 200, 80),
				C3(120, 190, 110),
				C3(90, 140, 220),
				C3(200, 120, 200),
				C3(250, 250, 250),
			},
			n = 10,
		},
		extras = function(b)
			-- Colores fijos: todos los clientes ven el mismo diseño.
			local palette = { C3(220, 80, 70), C3(240, 200, 80), C3(120, 190, 110), C3(90, 140, 220) }
			for i, limb in { "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg" } do
				b:box(limb, Vector3.new(0.4, 0.3, 0.06), CFrame.new(0, 0, -0.35), palette[i])
			end
		end,
		legendary = true,
	},
	cuerpo_remiendo_de_fundador = {
		main = C3(226, 205, 160),
		second = C3(176, 38, 47),
		extras = function(b)
			b:panel("UpperTorso", Vector3.new(0.9, 0.9, 0.06), CFrame.new(0, 0.1, 0.84), Enum.NormalId.Back, function(f)
				f.BackgroundColor3 = C3(176, 38, 47)
				glyph(f, s(0.5, 0.5), s(0.9, 0.8), "T1", C3(255, 240, 200))
			end)
		end,
	},
	cuerpo_bordado_de_oro_de_liga = {
		main = C3(245, 238, 220),
		second = C3(220, 210, 190),
		extras = function(b)
			local gold = C3(240, 190, 60)
			stitches(b, "UpperTorso", Vector3.new(-1.29, -0.8, 0), Vector3.new(-1.29, 0.8, 0), 7, gold)
			stitches(b, "UpperTorso", Vector3.new(1.29, -0.8, 0), Vector3.new(1.29, 0.8, 0), 7, gold)
			stitches(b, "UpperTorso", Vector3.new(-1.1, 0.86, 0.6), Vector3.new(1.1, 0.86, 0.6), 9, gold)
		end,
	},
	cuerpo_neopreno_dorado = {
		main = C3(28, 30, 40),
		second = C3(24, 26, 34),
		material = "Rubber",
		extras = function(b)
			-- Ribetes dorados en costados, cintura y muslos.
			for _, sx in { -1.29, 1.29 } do
				b:box("UpperTorso", Vector3.new(0.06, 1.7, 0.08), CFrame.new(sx, 0, 0), C3(240, 195, 70), "Foil")
			end
			b:box("LowerTorso", Vector3.new(2.26, 0.1, 1.46), CFrame.new(0, 0.3, 0), C3(240, 195, 70), "Foil")
			for _, leg in { "LeftUpperLeg", "RightUpperLeg" } do
				b:box(leg, Vector3.new(0.86, 0.08, 0.86), CFrame.new(0, -0.2, 0), C3(240, 195, 70), "Foil")
			end
			b:box("UpperTorso", Vector3.new(0.08, 1.6, 0.06), CFrame.new(0, 0, 0.82), C3(240, 195, 70), "Metal")
		end,
	},
	cuerpo_hinchable_de_pato = {
		main = C3(255, 215, 60),
		second = C3(250, 200, 50),
		material = "SmoothPlastic",
		extras = function(b)
			-- Flotador de pato con cabeza: aro hinchable en la cintura y cabeza de pato delante.
			b:cyl(
				"LowerTorso",
				Vector3.new(0.7, 2.9, 2.9),
				CFrame.new(0, 0.1, 0) * A(0, 0, rad(90)),
				C3(255, 220, 70),
				"SmoothPlastic"
			)
			b:ball("LowerTorso", Vector3.one * 0.9, CFrame.new(0, 0.6, -1.35), C3(255, 220, 70), "SmoothPlastic")
			b:box("LowerTorso", Vector3.new(0.5, 0.18, 0.4), CFrame.new(0, 0.55, -1.85), C3(250, 140, 40))
			b:ball("LowerTorso", Vector3.one * 0.14, CFrame.new(0.2, 0.75, -1.72), C3(30, 30, 30))
			b:ball("LowerTorso", Vector3.one * 0.14, CFrame.new(-0.2, 0.75, -1.72), C3(30, 30, 30))
		end,
	},
}

---------------------------------------------------------------------------
-- D. Expresiones (15) — se pintan en un panel frontal de la cabeza
---------------------------------------------------------------------------
local INK = C3(30, 26, 30)

local function buttonEye(f, x, y, size, color)
	local e = frame(f, s(x, y), UDim2.fromScale(size, size * 1.18), color or INK, true)
	for _, d in { { -0.18, -0.18 }, { 0.18, -0.18 }, { -0.18, 0.18 }, { 0.18, 0.18 } } do
		frame(e, s(0.5 + d[1], 0.5 + d[2]), s(0.14, 0.14), C3(200, 200, 200), true)
	end
	return e
end

local function stitchMouth(f, y, width, curve)
	for i = 0, 6 do
		local u = i / 6
		local x = 0.5 + (u - 0.5) * width
		local yy = y + math.sin(u * math.pi) * curve
		frame(f, s(x, yy), s(0.07, 0.03), INK, false, if u < 0.5 then -30 + u * 60 else (u - 0.5) * 60)
	end
end

ArtKit.Faces = {
	cara_gafas_de_sol_cosidas = function(f)
		-- Gafas bordadas sobre los botones.
		buttonEye(f, 0.33, 0.4, 0.15)
		buttonEye(f, 0.67, 0.4, 0.15)
		frame(f, s(0.33, 0.4), s(0.26, 0.2), C3(30, 30, 40), true)
		frame(f, s(0.67, 0.4), s(0.26, 0.2), C3(30, 30, 40), true)
		frame(f, s(0.5, 0.37), s(0.12, 0.03), C3(30, 30, 40))
		frame(f, s(0.29, 0.36), s(0.06, 0.04), C3(255, 255, 255), true)
		stitchMouth(f, 0.66, 0.4, 0.1)
	end,
	cara_quemado_por_el_sol = function(f)
		-- Mejillas coloradas.
		buttonEye(f, 0.33, 0.38, 0.16)
		buttonEye(f, 0.67, 0.38, 0.16)
		frame(f, s(0.2, 0.58), s(0.16, 0.11), C3(240, 90, 80), true)
		frame(f, s(0.8, 0.58), s(0.16, 0.11), C3(240, 90, 80), true)
		frame(f, s(0.5, 0.52), s(0.1, 0.07), C3(235, 110, 90), true)
		stitchMouth(f, 0.68, 0.36, 0.08)
	end,
	cara_sonrisa_cosida = function(f)
		buttonEye(f, 0.33, 0.38, 0.17)
		buttonEye(f, 0.67, 0.38, 0.17)
		stitchMouth(f, 0.66, 0.42, 0.1)
	end,
	cara_botones_curiosos = function(f)
		buttonEye(f, 0.32, 0.38, 0.22, C3(40, 60, 120))
		buttonEye(f, 0.68, 0.4, 0.13)
		frame(f, s(0.5, 0.7), s(0.1, 0.12), INK, true)
	end,
	cara_ceno_de_capitan = function(f)
		buttonEye(f, 0.33, 0.42, 0.16)
		buttonEye(f, 0.67, 0.42, 0.16)
		frame(f, s(0.32, 0.25), s(0.22, 0.05), INK, false, 15)
		frame(f, s(0.68, 0.25), s(0.22, 0.05), INK, false, -15)
		frame(f, s(0.5, 0.7), s(0.3, 0.05), INK)
	end,
	cara_lengua_fuera = function(f)
		frame(f, s(0.33, 0.4), s(0.12, 0.15), INK, true)
		frame(f, s(0.67, 0.4), s(0.12, 0.15), INK, true)
		frame(f, s(0.5, 0.66), s(0.36, 0.06), INK)
		frame(f, s(0.53, 0.75), s(0.16, 0.18), C3(240, 110, 140), true)
	end,
	cara_guino = function(f)
		buttonEye(f, 0.33, 0.4, 0.16)
		glyph(f, s(0.67, 0.4), s(0.22, 0.24), "✕", INK)
		stitchMouth(f, 0.65, 0.4, 0.08)
	end,
	cara_bigote_de_hilo = function(f)
		buttonEye(f, 0.33, 0.36, 0.15)
		buttonEye(f, 0.67, 0.36, 0.15)
		glyph(f, s(0.5, 0.6), s(0.6, 0.22), "〰", C3(110, 70, 40))
		frame(f, s(0.5, 0.76), s(0.14, 0.05), INK)
	end,
	cara_boca_de_cremallera = function(f)
		buttonEye(f, 0.33, 0.38, 0.16)
		buttonEye(f, 0.67, 0.38, 0.16)
		frame(f, s(0.5, 0.7), s(0.44, 0.05), C3(180, 180, 190))
		for i = 0, 6 do
			frame(f, s(0.3 + i * 0.066, 0.7), s(0.02, 0.1), C3(150, 150, 160))
		end
		frame(f, s(0.72, 0.7), s(0.05, 0.12), C3(220, 190, 60))
	end,
	cara_ojos_de_espiral = function(f)
		local l = glyph(f, s(0.33, 0.4), s(0.24, 0.3), "@", INK)
		local r = glyph(f, s(0.67, 0.4), s(0.24, 0.3), "@", INK)
		l:SetAttribute("Spin", true)
		r:SetAttribute("Spin", true)
		glyph(f, s(0.5, 0.72), s(0.4, 0.14), "〰", INK)
	end,
	cara_estrellas_en_los_ojos = function(f)
		glyph(f, s(0.33, 0.4), s(0.26, 0.3), "★", C3(250, 200, 50))
		glyph(f, s(0.67, 0.4), s(0.26, 0.3), "★", C3(250, 200, 50))
		frame(f, s(0.5, 0.7), s(0.36, 0.16), INK, true)
	end,
	cara_sorpresa_o = function(f)
		frame(f, s(0.33, 0.38), s(0.1, 0.13), INK, true)
		frame(f, s(0.67, 0.38), s(0.1, 0.13), INK, true)
		local o = frame(f, s(0.5, 0.7), s(0.16, 0.2), C3(255, 255, 255), true)
		local st = Instance.new("UIStroke")
		st.Color = INK
		st.Thickness = 3
		st.Parent = o
		o.BackgroundTransparency = 1
	end,
	cara_picaro = function(f)
		buttonEye(f, 0.33, 0.4, 0.15)
		frame(f, s(0.33, 0.33), s(0.2, 0.08), C3(226, 205, 160))
		buttonEye(f, 0.67, 0.4, 0.15)
		stitchMouth(f, 0.66, 0.26, 0.06)
	end,
	cara_lagrima_de_alegria = function(f)
		buttonEye(f, 0.33, 0.38, 0.16)
		buttonEye(f, 0.67, 0.38, 0.16)
		frame(f, s(0.24, 0.56), s(0.07, 0.11), C3(90, 170, 255), true)
		stitchMouth(f, 0.66, 0.42, 0.11)
	end,
	cara_mirada_de_campeon = function(f)
		buttonEye(f, 0.33, 0.4, 0.17, C3(240, 190, 50))
		buttonEye(f, 0.67, 0.4, 0.17, C3(240, 190, 50))
		frame(f, s(0.32, 0.24), s(0.22, 0.05), INK, false, 8)
		frame(f, s(0.68, 0.24), s(0.22, 0.05), INK, false, -8)
		stitchMouth(f, 0.66, 0.3, 0.07)
	end,
	cara_dormilon = function(f)
		stitchMouth(f, 0.38, 0.18, 0.05)
		frame(f, s(0.33, 0.4), s(0.18, 0.04), INK)
		frame(f, s(0.67, 0.4), s(0.18, 0.04), INK)
		frame(f, s(0.5, 0.72), s(0.12, 0.05), INK)
		frame(f, s(0.78, 0.62), s(0.18, 0.2), C3(170, 220, 255), true).BackgroundTransparency = 0.3
	end,
	cara_cara_de_monstruo = function(f)
		frame(f, s(0.28, 0.42), s(0.14, 0.17), INK, true)
		frame(f, s(0.5, 0.3), s(0.16, 0.2), INK, true)
		frame(f, s(0.72, 0.42), s(0.14, 0.17), INK, true)
		frame(f, s(0.5, 0.72), s(0.5, 0.1), INK)
		glyph(f, s(0.38, 0.8), s(0.1, 0.12), "▼", C3(255, 255, 255))
		glyph(f, s(0.62, 0.8), s(0.1, 0.12), "▼", C3(255, 255, 255))
	end,
}

---------------------------------------------------------------------------
-- C. Accesorios (20). anchor = parte del rig; las medidas se ajustan en partido a ≤ 0,3 studs.
---------------------------------------------------------------------------
local function beanie(b, color: Color3)
	b:cyl("Head", Vector3.new(0.9, 2.7, 2.7), CFrame.new(0, 1.05, 0) * A(0, 0, rad(90)), color)
	b:box("Head", Vector3.new(2.8, 0.25, 2.8), CFrame.new(0, 0.62, 0), color:Lerp(C3(255, 255, 255), 0.3))
end

ArtKit.Accessories = {
	acc_gorro_con_pompon = function(b)
		beanie(b, C3(220, 60, 70))
		local p = b:ball("Head", Vector3.one * 0.8, CFrame.new(0, 1.65, 0), C3(255, 255, 255))
		b:bob(p)
	end,
	acc_gorra_de_visera = function(b)
		b:ball("Head", Vector3.new(2.85, 1.3, 2.85), CFrame.new(0, 0.95, 0), C3(40, 110, 200))
		b:box("Head", Vector3.new(1.7, 0.12, 1.1), CFrame.new(0, 0.78, -1.45), C3(40, 110, 200))
		b:cyl("Head", Vector3.new(0.12, 0.3, 0.3), CFrame.new(0, 1.6, 0) * A(0, 0, rad(90)), C3(255, 255, 255))
	end,
	acc_diadema_de_sudor = function(b)
		b:cyl("Head", Vector3.new(0.45, 2.98, 2.98), CFrame.new(0, 0.55, 0) * A(0, 0, rad(90)), C3(255, 255, 255))
		b:cyl("Head", Vector3.new(0.12, 3.0, 3.0), CFrame.new(0, 0.55, 0) * A(0, 0, rad(90)), C3(220, 60, 70))
	end,
	acc_bufanda_de_club = function(b, team)
		b:cyl("UpperTorso", Vector3.new(0.5, 2.0, 2.0), CFrame.new(0, 0.9, 0) * A(0, 0, rad(90)), team.color)
		b:box("UpperTorso", Vector3.new(0.5, 1.1, 0.12), CFrame.new(0.6, 0.35, -0.95), team.dark)
	end,
	acc_mochila_mini = function(b)
		b:box("UpperTorso", Vector3.new(1.4, 1.4, 0.7), CFrame.new(0, 0, 1.1), C3(196, 150, 90))
		b:box("UpperTorso", Vector3.new(1.0, 0.6, 0.2), CFrame.new(0, -0.3, 1.5), C3(176, 130, 70))
		b:cyl(
			"UpperTorso",
			Vector3.new(0.05, 0.4, 0.4),
			CFrame.new(0.3, 0.3, 1.47) * A(0, rad(90), 0),
			C3(240, 200, 60)
		)
	end,
	acc_munequeras = function(b)
		b:cyl(
			"LeftLowerArm",
			Vector3.new(0.35, 0.72, 0.72),
			CFrame.new(0, -0.15, 0) * A(0, 0, rad(90)),
			C3(255, 255, 255)
		)
		b:cyl(
			"RightLowerArm",
			Vector3.new(0.35, 0.72, 0.72),
			CFrame.new(0, -0.15, 0) * A(0, 0, rad(90)),
			C3(255, 255, 255)
		)
	end,
	acc_cinturon_de_botones = function(b)
		b:box("LowerTorso", Vector3.new(2.28, 0.3, 1.48), CFrame.new(0, 0.15, 0), C3(120, 80, 50))
		for i = 0, 5 do
			local a = (i / 6) * math.pi * 2
			b:cyl(
				"LowerTorso",
				Vector3.new(0.06, 0.22, 0.22),
				CFrame.new(math.cos(a) * 1.0, 0.15, math.sin(a) * 0.72) * A(0, -a, 0),
				C3(240, 200, 70)
			)
		end
	end,
	acc_antenas_de_limpiapipas = function(b)
		for _, sx in { -1, 1 } do
			b:cyl(
				"Head",
				Vector3.new(1.2, 0.12, 0.12),
				CFrame.new(sx * 0.45, 1.75, 0) * A(0, 0, rad(90 - sx * 15)),
				C3(250, 120, 200)
			)
			local tip = b:ball("Head", Vector3.one * 0.4, CFrame.new(sx * 0.6, 2.35, 0), C3(250, 230, 80))
			b:bob(tip)
		end
	end,
	acc_corona_de_carton = function(b)
		b:cyl("Head", Vector3.new(0.6, 2.5, 2.5), CFrame.new(0, 1.2, 0) * A(0, 0, rad(90)), C3(230, 190, 90))
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			b:box(
				"Head",
				Vector3.new(0.35, 0.45, 0.1),
				CFrame.new(math.cos(a) * 1.15, 1.65, math.sin(a) * 1.15) * A(0, -a + math.pi / 2, rad(45)),
				C3(230, 190, 90)
			)
		end
	end,
	acc_casco_vikingo_de_fieltro = function(b)
		b:ball("Head", Vector3.new(2.9, 1.5, 2.9), CFrame.new(0, 0.85, 0), C3(150, 150, 160))
		for _, sx in { -1, 1 } do
			b:cyl(
				"Head",
				Vector3.new(1.1, 0.4, 0.4),
				CFrame.new(sx * 1.4, 1.2, 0) * A(0, 0, rad(sx * 35)),
				C3(250, 240, 210)
			)
		end
	end,
	acc_gafas_de_bucear = function(b)
		b:cyl("Head", Vector3.new(0.18, 2.95, 2.95), CFrame.new(0, 0.25, 0) * A(0, 0, rad(90)), C3(40, 40, 50))
		for _, sx in { -0.45, 0.45 } do
			local lens = b:cyl(
				"Head",
				Vector3.new(0.18, 0.7, 0.7),
				CFrame.new(sx, 0.25, -1.42) * A(0, rad(90), 0),
				C3(120, 210, 255),
				"Glass"
			)
			lens.Transparency = 0.35
		end
		b:cyl("Head", Vector3.new(1.4, 0.18, 0.18), CFrame.new(1.25, 0.6, -0.6), C3(250, 200, 60))
	end,
	acc_orejeras = function(b)
		b:cyl("Head", Vector3.new(0.18, 3.0, 3.0), CFrame.new(0, 0.3, 0) * A(rad(90), 0, 0), C3(200, 60, 80))
		b:ball("Head", Vector3.one * 0.95, CFrame.new(-1.45, 0, 0), C3(255, 240, 245))
		b:ball("Head", Vector3.one * 0.95, CFrame.new(1.45, 0, 0), C3(255, 240, 245))
	end,
	acc_pajarita = function(b)
		b:box(
			"UpperTorso",
			Vector3.new(0.4, 0.35, 0.2),
			CFrame.new(-0.3, 0.75, -0.85) * A(0, 0, rad(15)),
			C3(220, 50, 60)
		)
		b:box(
			"UpperTorso",
			Vector3.new(0.4, 0.35, 0.2),
			CFrame.new(0.3, 0.75, -0.85) * A(0, 0, rad(-15)),
			C3(220, 50, 60)
		)
		b:box("UpperTorso", Vector3.new(0.18, 0.2, 0.22), CFrame.new(0, 0.75, -0.87), C3(180, 30, 40))
	end,
	acc_brazalete_de_capitan = function(b)
		b:cyl("LeftUpperArm", Vector3.new(0.3, 0.7, 0.7), CFrame.new(0, 0.05, 0) * A(0, 0, rad(90)), C3(250, 200, 50))
		b:panel(
			"LeftUpperArm",
			Vector3.new(0.4, 0.28, 0.04),
			CFrame.new(-0.36, 0.05, 0) * A(0, rad(-90), 0),
			Enum.NormalId.Front,
			function(f)
				f.BackgroundTransparency = 1
				glyph(f, s(0.5, 0.5), s(1, 1), "C", C3(40, 30, 30))
			end
		)
	end,
	acc_silbato_colgante = function(b)
		b:cyl("UpperTorso", Vector3.new(0.08, 1.9, 1.9), CFrame.new(0, 0.85, 0) * A(0, 0, rad(90)), C3(40, 40, 40))
		b:cyl("UpperTorso", Vector3.new(0.45, 0.28, 0.28), CFrame.new(0, 0.55, -0.9), C3(250, 210, 60))
	end,
	acc_helice_de_gorro = function(b)
		beanie(b, C3(60, 160, 230))
		b:cyl("Head", Vector3.new(0.4, 0.14, 0.14), CFrame.new(0, 1.75, 0) * A(0, 0, rad(90)), C3(200, 200, 200))
		local hub = b:box("Head", Vector3.new(1.8, 0.06, 0.32), CFrame.new(0, 1.95, 0), C3(250, 80, 80))
		b:spin(hub, 18, true)
	end,
	acc_flor_de_playa = function(b)
		local c = CFrame.new(1.05, 0.9, -0.5)
		b:ball("Head", Vector3.one * 0.32, c, C3(250, 220, 60))
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			b:ball(
				"Head",
				Vector3.new(0.34, 0.34, 0.16),
				c * CFrame.new(math.cos(a) * 0.3, math.sin(a) * 0.3, 0),
				C3(255, 120, 170)
			)
		end
	end,
	acc_escudo_de_almohada = function(b)
		b:box("UpperTorso", Vector3.new(1.8, 1.9, 0.5), CFrame.new(0, 0, 1.12), C3(245, 240, 230))
		b:panel("UpperTorso", Vector3.new(1.4, 1.5, 0.05), CFrame.new(0, 0, 1.4), Enum.NormalId.Back, function(f)
			f.BackgroundColor3 = C3(70, 90, 170)
			glyph(f, s(0.5, 0.5), s(0.8, 0.8), "⛨", C3(250, 210, 70))
		end)
	end,
	acc_casco_de_burbuja = function(b)
		local p = b:ball("Head", Vector3.one * 3.4, CFrame.new(0, 0.1, 0), C3(210, 240, 255), "Glass")
		p.Transparency = 0.7
	end,
	acc_medalla_de_jornada = function(b)
		b:box(
			"UpperTorso",
			Vector3.new(0.15, 0.7, 0.06),
			CFrame.new(-0.2, 0.6, -0.86) * A(0, 0, rad(-20)),
			C3(176, 38, 47)
		)
		b:box(
			"UpperTorso",
			Vector3.new(0.15, 0.7, 0.06),
			CFrame.new(0.2, 0.6, -0.86) * A(0, 0, rad(20)),
			C3(38, 118, 222)
		)
		b:cyl(
			"UpperTorso",
			Vector3.new(0.08, 0.5, 0.5),
			CFrame.new(0, 0.2, -0.88) * A(0, rad(90), 0),
			C3(240, 190, 60),
			"Foil"
		)
	end,
	-- Pase T1 «Verano de Trapo».
	acc_sombrilla_de_espalda = function(b)
		-- Sombrilla plegada a la espalda, en diagonal.
		local c = CFrame.new(0.2, 0.2, 1.0) * A(0, 0, rad(25))
		b:cyl("UpperTorso", Vector3.new(2.4, 0.12, 0.12), c * A(0, 0, rad(90)), C3(200, 200, 200), "Metal")
		b:cyl(
			"UpperTorso",
			Vector3.new(1.3, 0.42, 0.42),
			c * CFrame.new(0, 0.55, 0) * A(0, 0, rad(90)),
			C3(240, 80, 90)
		)
		b:cyl(
			"UpperTorso",
			Vector3.new(0.4, 0.44, 0.44),
			c * CFrame.new(0, 0.2, 0) * A(0, 0, rad(90)),
			C3(255, 255, 255)
		)
	end,
	acc_cinturon_flotador = function(b)
		-- Flotador de patito en la cintura.
		b:cyl(
			"LowerTorso",
			Vector3.new(0.5, 2.6, 2.0),
			CFrame.new(0, 0.05, 0) * A(0, 0, rad(90)),
			C3(255, 215, 60),
			"SmoothPlastic"
		)
		b:ball("LowerTorso", Vector3.one * 0.55, CFrame.new(0.55, 0.3, -0.9), C3(255, 215, 60), "SmoothPlastic")
		b:box("LowerTorso", Vector3.new(0.28, 0.1, 0.22), CFrame.new(0.55, 0.26, -1.2), C3(250, 140, 40))
	end,
	acc_pulseras_de_conchas = function(b)
		for _, arm in { "LeftLowerArm", "RightLowerArm" } do
			b:cyl(arm, Vector3.new(0.12, 0.7, 0.7), CFrame.new(0, -0.2, 0) * A(0, 0, rad(90)), C3(240, 220, 190))
			for k = 0, 2 do
				local a = k / 3 * math.pi * 2
				b:ball(
					arm,
					Vector3.new(0.2, 0.16, 0.08),
					CFrame.new(math.cos(a) * 0.33, -0.2, math.sin(a) * 0.33),
					C3(250, 170, 160)
				)
			end
		end
	end,
	acc_gorro_de_bano = function(b)
		-- Goma con flores.
		b:ball("Head", Vector3.new(2.95, 1.6, 2.95), CFrame.new(0, 0.7, 0), C3(120, 210, 230), "SmoothPlastic")
		for k = 0, 3 do
			local a = k / 4 * math.pi * 2 + 0.4
			b:ball(
				"Head",
				Vector3.new(0.4, 0.4, 0.12),
				CFrame.new(math.cos(a) * 1.0, 1.1, math.sin(a) * 1.0),
				C3(255, 140, 190)
			)
		end
	end,
	acc_sombrero_de_paja = function(b)
		-- Paja trenzada: ala ancha y copa.
		b:cyl("Head", Vector3.new(0.12, 3.6, 3.6), CFrame.new(0, 0.95, 0) * A(0, 0, rad(90)), C3(230, 200, 120))
		b:cyl("Head", Vector3.new(0.75, 2.2, 2.2), CFrame.new(0, 1.3, 0) * A(0, 0, rad(90)), C3(225, 190, 110))
		b:cyl("Head", Vector3.new(0.16, 2.24, 2.24), CFrame.new(0, 1.05, 0) * A(0, 0, rad(90)), C3(200, 60, 60))
	end,
}

---------------------------------------------------------------------------
-- G. Efectos (10) — solo en entrada, gol y celebración (DOC 12 §12.2)
---------------------------------------------------------------------------
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

ArtKit.Effects = {
	efx_confeti_de_retales = {
		texture = SPARK,
		colors = { C3(238, 112, 38), C3(38, 118, 222), C3(250, 220, 70), C3(220, 60, 120) },
		count = 40,
		speed = 18,
		size = 0.45,
		spread = 60,
		gravity = -20,
	},
	efx_pelusa = {
		texture = SMOKE,
		colors = { C3(255, 255, 255), C3(235, 235, 240) },
		count = 18,
		speed = 6,
		size = 1.3,
		spread = 180,
		gravity = 2,
	},
	efx_burbujas = {
		texture = SPARK,
		colors = { C3(170, 220, 255), C3(220, 240, 255) },
		count = 26,
		speed = 5,
		size = 0.7,
		spread = 180,
		gravity = 6,
	},
	efx_botones_saltarines = {
		texture = SPARK,
		colors = { C3(240, 200, 70), C3(220, 60, 70), C3(60, 120, 220) },
		count = 24,
		speed = 22,
		size = 0.5,
		spread = 40,
		gravity = -60,
	},
	efx_copos_cosidos = {
		texture = SPARK,
		colors = { C3(255, 255, 255), C3(200, 230, 255) },
		count = 30,
		speed = 4,
		size = 0.55,
		spread = 180,
		gravity = -4,
	},
	efx_arena_dorada = {
		texture = SPARK,
		colors = { C3(250, 210, 90), C3(240, 180, 60) },
		count = 40,
		speed = 10,
		size = 0.4,
		spread = 180,
		gravity = 0,
		swirl = true,
	},
	efx_estela_de_hilo = {
		texture = SPARK,
		colors = { C3(255, 120, 160), C3(255, 255, 255) },
		count = 20,
		speed = 8,
		size = 0.35,
		spread = 30,
		gravity = 0,
		trail = true,
	},
	efx_fuegos_de_fieltro = {
		texture = FIRE,
		colors = { C3(255, 90, 40), C3(255, 210, 70) },
		count = 34,
		speed = 24,
		size = 0.9,
		spread = 25,
		gravity = -15,
	},
	efx_constelacion_del_club = {
		texture = SPARK,
		colors = { C3(255, 240, 180), C3(160, 180, 255) },
		count = 36,
		speed = 3,
		size = 0.6,
		spread = 180,
		gravity = 0,
		ring = true,
	},
	efx_lluvia_de_trofeos = {
		texture = SPARK,
		colors = { C3(250, 200, 60), C3(255, 240, 160) },
		count = 50,
		speed = 2,
		size = 0.7,
		spread = 20,
		gravity = -30,
		rain = true,
	},
	efx_pompas = {
		texture = SPARK,
		colors = { C3(230, 240, 255), C3(255, 220, 250), C3(210, 255, 240) },
		count = 22,
		speed = 4,
		size = 0.9,
		spread = 180,
		gravity = 5,
	},
	efx_burbujas_de_gelatina = {
		texture = SPARK,
		colors = { C3(40, 210, 200), C3(90, 230, 220) },
		count = 26,
		speed = 5,
		size = 0.8,
		spread = 120,
		gravity = 3,
		swirl = true,
	},
}

-- Variantes de color que se compran con Retales (DOC 07 §7.5): tinte del color principal.
ArtKit.VariantColors = {
	Mostaza = C3(214, 170, 40),
	Morado = C3(120, 70, 160),
	Plata = C3(190, 195, 205),
	Granate = C3(130, 30, 45),
	Coral = C3(250, 120, 100),
	Menta = C3(150, 225, 190),
}

return ArtKit
