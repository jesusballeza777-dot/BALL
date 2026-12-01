--[[
	MoldKit — maquetas procedurales (PH_) de los moldes en Roblox [U-14] (Biblia «Master Visual & 4D Production»).

	Es la ALTERNATIVA cuando la malla importada de un molde no está en `ReplicatedStorage/TB_Assets/Moldes`:
	dibuja un único cuerpo de peluche con primitivas (bolas, cilindros y cajas) sobre el rig real, sin masa ni
	colisión (todo pasa por el builder del CosmeticRenderer, que sanea cada pieza: QA-05).

	Lote 1: M-00 Blandito y M-01 Remiendo según las láminas P-00 y P-01 (docs/arte/biblia4d). El resto de moldes
	usa la construcción genérica (cuerpo común + color de pelaje + orejas sencillas) hasta que llegue su lote.

	Reglas que respeta (prompt 24 §4 y decisiones del productor):
	· En partido, frontal del torso, manoplas y brazalete son del equipo (color y patrón); los colores de serie
	  pasan a su versión neutra (MoldRules.matchColor); el número va en la etiqueta dorsal.
	· Fuera del partido, el look de serie de la lámina.
	· Coordenadas relativas al centro de cada parte del rig en reposo; el rig mira a −Z (derecha = +X).

	No se ha podido ver en Studio: medidas comprobadas en Lune (tests/specs/appearance.spec.luau).
]]

local MoldKit = {}

local A = CFrame.Angles
local rad = math.rad
local UP = A(0, 0, rad(90)) -- cilindro (eje X) puesto de pie (eje Y)
local FWD = A(0, rad(90), 0) -- cilindro a lo largo de Z

local HILO = Color3.fromRGB(224, 169, 58) -- hilo ocre de las costuras
local TINTA = Color3.fromRGB(30, 26, 30)
local CREMA = Color3.fromRGB(241, 228, 204)
local BLANCO = Color3.fromRGB(255, 255, 255)

local function hex(c: any, default: Color3): Color3
	if type(c) == "string" and #c == 7 then
		local ok, v = pcall(Color3.fromHex, c)
		if ok then
			return v
		end
	end
	return default
end
MoldKit.hex = hex

-- Cápsula de tela: cilindro de pie con una bola en cada extremo (extremidades de peluche).
local function capsule(b, part: string, d: number, len: number, color: Color3, mat: string, caps: boolean?)
	b:cyl(part, Vector3.new(len, d, d), UP, color, mat)
	if caps ~= false then
		b:ball(part, Vector3.one * d, CFrame.new(0, len / 2, 0), color, mat)
		b:ball(part, Vector3.one * d, CFrame.new(0, -len / 2, 0), color, mat)
	end
end

-- Anillo alrededor de una extremidad (raya de manga, puño, brazalete, dobladillo).
local function ring(b, part: string, d: number, h: number, y: number, color: Color3, mat: string?)
	b:cyl(part, Vector3.new(h, d, d), CFrame.new(0, y, 0) * UP, color, mat)
end

--[[
	Cara pintada en un panel frontal de la cabeza. Devuelve el Frame raíz (para las reacciones automáticas).
	`style`: "boton" (Blandito: ojos ovalados con brillo y sonrisa cosida con nudo de reparación) u "oso"
	(ojo de fieltro con ceja, parche de estrella sobre el ojo izquierdo del personaje y dos cruces en la frente).
]]
function MoldKit.paintFace(ArtKit, f: Frame, style: string, spec)
	local frame, glyph = ArtKit.frame, ArtKit.glyph
	local s = UDim2.fromScale
	local function eye(x: number, y: number)
		local e = frame(f, s(x, y), s(0.13, 0.19), TINTA, true)
		frame(e, s(0.36, 0.3), s(0.3, 0.26), BLANCO, true) -- brillo
	end
	local function smile(y: number, w: number, curve: number)
		for i = 0, 8 do
			local u = i / 8
			frame(
				f,
				s(0.5 + (u - 0.5) * w, y + math.sin(u * math.pi) * curve),
				s(0.06, 0.028),
				TINTA,
				false,
				(u - 0.5) * -60
			)
		end
	end
	if style == "oso" then
		-- Ojo derecho del personaje (izquierda del panel): fieltro negro con ceja inclinada.
		eye(0.33, 0.36)
		frame(f, s(0.33, 0.24), s(0.2, 0.05), TINTA, false, 18)
		-- [C-34] Parche de estrella de fieltro mostaza cosido sobre el ojo izquierdo (Biblia 4D P-01 A y B).
		frame(f, s(0.67, 0.36), s(0.2, 0.24), TINTA, true)
		glyph(f, s(0.67, 0.36), s(0.24, 0.3), "★", hex(spec.starPatch, Color3.fromRGB(242, 184, 30)))
		-- Dos cruces cosidas en la frente.
		glyph(f, s(0.24, 0.1), s(0.08, 0.1), "✕", CREMA)
		glyph(f, s(0.34, 0.1), s(0.08, 0.1), "✕", CREMA)
		return
	end
	eye(0.34, 0.36)
	eye(0.66, 0.36)
	smile(0.6, 0.42, 0.1)
	-- Nudo de reparación: tres puntadas de hilo ocre en la comisura (derecha del personaje).
	for i = 0, 2 do
		frame(f, s(0.24 + i * 0.035, 0.62 + i * 0.012), s(0.022, 0.075), HILO, false, -25)
	end
end

-- Estampado del equipo en una manga: rayas (anillos blancos) o lunares (bolitas blancas).
local function sleevePattern(b, part: string, d: number, len: number, team, lowDetail: boolean)
	if lowDetail then
		return
	end
	if team.pattern == "Lunares" then
		b:ball(part, Vector3.one * 0.2, CFrame.new(0, 0, -d / 2 + 0.03), BLANCO)
		b:ball(part, Vector3.one * 0.2, CFrame.new(0, 0, d / 2 - 0.03), BLANCO)
	else
		ring(b, part, d + 0.03, 0.22, len * 0.2, BLANCO)
	end
end

--[[
	Construye el cuerpo completo del molde (única fuente del cuerpo de este actor).
	b       builder del CosmeticRenderer (box / ball / cyl / panel)
	ap      apariencia de AppearanceRules.resolve
	team    { color, dark, light, pattern, key }
	P       BlanditoRig.Parts
	deps    { ArtKit, MoldRules, Config, teamPaint, bodyDesign? }
	Devuelve { face = Frame?, number = Frame? }.
]]
function MoldKit.build(b, ap, team, P, deps)
	local ArtKit, MoldRules, Config = deps.ArtKit, deps.MoldRules, deps.Config
	local spec, id = ap.spec, ap.moldId
	local low = ap.lowDetail == true
	local function col(field: string, default: Color3): Color3
		local v = if ap.match then MoldRules.matchColor(id, field, Config) else spec[field]
		return hex(v, default)
	end
	local oso = spec.species == "Oso"
	local fur = col("fur", Color3.fromRGB(194, 148, 96)) -- lino galleta #C29460
	local furMat = if oso then "Fabric" else "Fabric"
	local legs = col("legs", fur)
	local pants = col("pants", Color3.fromRGB(48, 56, 77)) -- sarga índigo #30384D
	local boots = col("boots", CREMA)
	local sole = col("bootsToe", boots:Lerp(TINTA, 0.25))
	local jacket = col("jacket", team.color)
	-- [C-33] Con un cuerpo del catálogo equipado por el jugador, mandan sus colores en jersey y pantalón.
	local design = deps.bodyDesign
	if ap.bodyOwner == "Jugador" and design then
		jacket, pants = design.main, design.second
	end
	-- Jersey: en partido es del equipo entero (como la lámina E: rayas Tomate, lunares Cielo, mangas incluidas).
	local sweater = if ap.reservedTeam or not oso then team.color else jacket
	local mittColor = if ap.reservedTeam then team.color else col("gloves", team.color)
	local cuff = if ap.reservedTeam then team.dark else hex(spec.cuff, if oso then CREMA else TINTA)

	local ut, lt = P.UpperTorso.size, P.LowerTorso.size
	local headD = P.Head.size.X * 1.04

	-- ── Cabeza ────────────────────────────────────────────────────────────────────────────────────────
	b:ball("Head", Vector3.one * headD, CFrame.new(), fur, furMat)
	if not low then
		-- Costura central de coronilla a barbilla que da la vuelta por la nuca (anillo fino de hilo).
		b:cyl("Head", Vector3.new(0.05, headD + 0.05, headD + 0.05), CFrame.new(), HILO)
	end
	local faceY, faceH = -headD * 0.02, headD * 0.62
	if oso then
		local muzzle = hex(spec.muzzle, CREMA)
		local inner = hex(spec.inner, muzzle)
		for _, sx in { -1, 1 } do
			b:ball("Head", Vector3.one * 0.7, CFrame.new(sx * 0.74, 0.8, 0.05), fur, furMat) -- oreja
			b:ball("Head", Vector3.one * 0.4, CFrame.new(sx * 0.72, 0.8, -0.14), inner, furMat) -- media luna interior
		end
		b:ball("Head", Vector3.one * 0.92, CFrame.new(0, -0.32, -0.7), muzzle, furMat) -- hocico de borrega
		b:ball("Head", Vector3.one * 0.24, CFrame.new(0, -0.16, -1.14), TINTA) -- nariz
		b:box("Head", Vector3.new(0.3, 0.04, 0.04), CFrame.new(0, -0.5, -1.14), TINTA) -- boca cosida
		faceY, faceH = headD * 0.16, headD * 0.5
	else
		local ears = spec.ears
		if ears == "redondas" or ears == "redondas_oscuras" then
			for _, sx in { -1, 1 } do
				b:ball("Head", Vector3.one * 0.66, CFrame.new(sx * 0.74, 0.8, 0.05), hex(spec.dark, fur), furMat)
			end
		elseif ears == "puntiagudas" then
			for _, sx in { -1, 1 } do
				b:box(
					"Head",
					Vector3.new(0.45, 0.6, 0.2),
					CFrame.new(sx * 0.62, 0.92, 0) * A(0, 0, rad(-sx * 20)),
					fur,
					furMat
				)
			end
		elseif ears == "largas" then
			for _, sx in { -1, 1 } do
				b:cyl("Head", Vector3.new(1.3, 0.42, 0.42), CFrame.new(sx * 0.42, 1.5, 0.1) * UP, fur, furMat)
			end
		end
	end
	local _, faceRoot = b:panel(
		"Head",
		Vector3.new(headD * 0.72, faceH, 0.04),
		CFrame.new(0, faceY, -headD / 2 - 0.005),
		Enum.NormalId.Front,
		function(f)
			f.BackgroundTransparency = 1
			MoldKit.paintFace(ArtKit, f, if oso then "oso" else "boton", spec)
		end
	)

	-- ── Torso ─────────────────────────────────────────────────────────────────────────────────────────
	local torsoD = 1.5
	b:box("UpperTorso", Vector3.new(ut.X * 0.92, ut.Y, ut.Z * 0.96), CFrame.new(), sweater, "Fabric")
	b:ball("UpperTorso", Vector3.one * torsoD, CFrame.new(0, -0.1, 0), sweater, "Fabric") -- barriga de relleno
	for _, sx in { -1, 1 } do
		b:ball("UpperTorso", Vector3.one * 0.7, CFrame.new(sx * 1.1, 0.34, 0), sweater, "Fabric") -- hombro
	end
	ring(b, "UpperTorso", 1.05, 0.14, ut.Y / 2 + 0.02, sweater:Lerp(TINTA, 0.25)) -- cuello redondo con pespunte
	-- Frontal: en partido, patrón del equipo; fuera, el frontal de serie de la lámina.
	local frontZ = -(torsoD / 2) - 0.02
	b:panel(
		"UpperTorso",
		Vector3.new(ut.X * 0.86, ut.Y * 0.98, 0.05),
		CFrame.new(0, -0.02, frontZ),
		Enum.NormalId.Front,
		function(f)
			if ap.reservedTeam or not oso then
				ArtKit.paint(f, deps.teamPaint(team))
			else
				-- Serie del oso: peto rojo con estrella entre los tirantes del arnés.
				f.BackgroundColor3 = jacket
				ArtKit.frame(
					f,
					UDim2.fromScale(0.5, 0.5),
					UDim2.fromScale(0.5, 0.86),
					hex(spec.bib, Color3.fromRGB(184, 50, 58))
				)
				ArtKit.glyph(
					f,
					UDim2.fromScale(0.5, 0.42),
					UDim2.fromScale(0.4, 0.46),
					"★",
					hex(spec.star, Color3.fromRGB(242, 194, 30))
				)
			end
		end
	)
	-- Dorsal: jersey del equipo (o de serie) con la etiqueta crema y el número.
	local _, numberRoot = b:panel(
		"UpperTorso",
		Vector3.new(0.9, 0.66, 0.05),
		CFrame.new(0, 0.12, torsoD / 2 + 0.02),
		Enum.NormalId.Back,
		function(f)
			f.BackgroundColor3 = CREMA
			local n =
				ArtKit.glyph(f, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.9), tostring(ap.number or 7), TINTA)
			n.Name = "Numero"
		end
	)
	if oso then
		-- Arnés: dos tirantes estrechos (≤ 0,15 de ancho cada uno: no tapan más del 15 % del frontal en partido).
		local strap = hex(spec.strap, Color3.fromRGB(90, 58, 34))
		local w = Config.Molds.LapelWidth
		for _, sx in { -1, 1 } do
			b:box(
				"UpperTorso",
				Vector3.new(w, ut.Y * 1.02, 0.06),
				CFrame.new(sx * 0.62, 0, frontZ - 0.03),
				strap,
				"Fabric"
			)
		end
	end

	-- ── Cadera, pantalón y lastre ─────────────────────────────────────────────────────────────────────
	b:box("LowerTorso", Vector3.new(lt.X * 0.9, lt.Y, lt.Z * 0.98), CFrame.new(), pants, "Fabric")
	b:ball("LowerTorso", Vector3.one * 1.5, CFrame.new(0, 0.05, 0), pants, "Fabric")
	ring(b, "LowerTorso", 1.72, 0.1, lt.Y * 0.42, pants:Lerp(TINTA, 0.3)) -- cinturilla
	-- Bolsillo del lastre (arena, centro de masa a 1,9): parche miel en la cadera trasera derecha.
	b:cyl(
		"LowerTorso",
		Vector3.new(0.08, 0.5, 0.5),
		CFrame.new(0.5, -0.05, lt.Z / 2 + 0.06) * FWD,
		hex(spec.pocket, Color3.fromRGB(214, 160, 60)),
		"Fabric"
	)
	if oso then
		b:ball("LowerTorso", Vector3.one * 0.4, CFrame.new(0, 0.0, lt.Z / 2 + 0.22), fur, furMat) -- cola
		if not low then
			local leather = hex(spec.strap, Color3.fromRGB(90, 58, 34))
			for _, sx in { -1, 1 } do
				b:box("LowerTorso", Vector3.new(0.3, 0.42, 0.46), CFrame.new(sx * 1.02, 0.02, -0.1), leather, "Fabric") -- riñonera
				b:ball("LowerTorso", Vector3.one * 0.1, CFrame.new(sx * 1.18, 0.02, -0.1), HILO)
			end
		end
	end

	-- ── Brazos, manoplas y brazalete ──────────────────────────────────────────────────────────────────
	local sleeve = if oso and not ap.reservedTeam then fur else sweater
	for _, side in { "Left", "Right" } do
		local ua, la = P[side .. "UpperArm"].size, P[side .. "LowerArm"].size
		capsule(b, side .. "UpperArm", 0.62, ua.Y - 0.2, sleeve, "Fabric")
		capsule(b, side .. "LowerArm", 0.6, la.Y - 0.2, sleeve, "Fabric")
		if sleeve == sweater then
			sleevePattern(b, side .. "UpperArm", 0.62, ua.Y, team, low)
			sleevePattern(b, side .. "LowerArm", 0.6, la.Y, team, low)
		end
		-- Puño (oso) o brazalete de resistencia (solo en la muñeca izquierda, la misma en todas las vistas).
		if oso or side == "Left" then
			ring(b, side .. "LowerArm", 0.68, 0.2, -la.Y / 2 + 0.06, cuff, "Fabric")
		end
		local mitt = P[side .. "Hand"].size.X
		local sx = if side == "Left" then 1 else -1 -- el pulgar mira hacia dentro
		b:ball(side .. "Hand", Vector3.one * mitt * 1.12, CFrame.new(), mittColor, "Fabric")
		b:ball(
			side .. "Hand",
			Vector3.one * mitt * 0.46,
			CFrame.new(sx * mitt * 0.4, mitt * 0.12, -mitt * 0.3),
			mittColor,
			"Fabric"
		)
		if ap.reservedTeam and not low then
			if team.pattern == "Lunares" then
				b:ball(side .. "Hand", Vector3.one * mitt * 0.27, CFrame.new(0, mitt * 0.1, mitt * 0.46), BLANCO)
			else
				b:cyl(
					side .. "Hand",
					Vector3.new(0.12, mitt * 1.14, mitt * 1.14),
					CFrame.new(0, mitt * 0.12, 0) * UP,
					BLANCO
				)
			end
		end
	end

	-- ── Piernas y botas ───────────────────────────────────────────────────────────────────────────────
	for _, side in { "Left", "Right" } do
		local ul, ll, ft = P[side .. "UpperLeg"].size, P[side .. "LowerLeg"].size, P[side .. "Foot"].size
		capsule(b, side .. "UpperLeg", 0.86, ul.Y - 0.25, pants, "Fabric") -- pernera del short
		if not low then
			ring(b, side .. "UpperLeg", 0.9, 0.07, -ul.Y / 2 + 0.08, HILO) -- dobladillo con pespunte
		end
		capsule(b, side .. "LowerLeg", 0.74, ll.Y - 0.25, legs, furMat)
		-- Bota ancha y redonda: caña, puntera y suela.
		-- (el centro del pie del rig está a 0,2 del suelo: nada baja de y = 0)
		b:ball(side .. "Foot", Vector3.one * 0.8, CFrame.new(0, 0.2, 0.18), boots, "Fabric")
		b:cyl(side .. "Foot", Vector3.new(0.55, 0.66, 0.66), CFrame.new(0, 0.13, -0.12) * FWD, boots, "Fabric")
		b:ball(side .. "Foot", Vector3.one * 0.66, CFrame.new(0, 0.13, -0.4), boots, "Fabric")
		b:box(
			side .. "Foot",
			Vector3.new(ft.X * 1.5, 0.1, ft.Z * 1.28),
			CFrame.new(0, -ft.Y / 2 + 0.05, -0.1),
			sole,
			"Fabric"
		)
	end
	if oso and not low and not ap.match then
		-- Remiendo verde con «x» en la pernera (solo de serie: en partido no añade nada a la silueta).
		b:box(
			"LeftUpperLeg",
			Vector3.new(0.34, 0.34, 0.05),
			CFrame.new(0, 0, -0.45),
			hex(spec.patch, Color3.fromRGB(122, 132, 60)),
			"Fabric"
		)
	end

	-- ── Accesorios de serie del molde (los del catálogo los añade el CosmeticRenderer) ────────────────
	local seriesLeft = ap.seriesAccessories
	for _, entry in if type(spec.acc) == "table" then spec.acc else {} do
		if seriesLeft <= 0 then
			break
		end
		local kind = string.match(entry, "^([^:]+)")
		local c = hex(
			if ap.match then MoldRules.matchColor(id, "acc:" .. kind, Config) else string.match(entry, ":(#%x+)$"),
			Color3.fromRGB(203, 57, 61)
		)
		if kind == "bufanda" then
			seriesLeft -= 1
			-- Punto grueso sujeto al cuello; solo la punta cuelga (más corta en partido).
			ring(b, "UpperTorso", 1.42, 0.4, ut.Y / 2 + 0.16, c, "Fabric")
			local len = if ap.match then 0.45 else 0.95
			b:box(
				"UpperTorso",
				Vector3.new(0.34, len, 0.16),
				CFrame.new(-0.72, ut.Y / 2 - len / 2 + 0.1, -0.42),
				c,
				"Fabric"
			)
			if not low and not ap.match then
				for i = -1, 1 do
					b:box(
						"UpperTorso",
						Vector3.new(0.07, 0.18, 0.1),
						CFrame.new(-0.72 + i * 0.11, ut.Y / 2 - len + 0.02, -0.42),
						c,
						"Fabric"
					) -- flecos
				end
			end
		elseif kind == "bandolera" then
			seriesLeft -= 1
			-- En bandolera por la espalda: no cruza el frontal reservado.
			b:box(
				"UpperTorso",
				Vector3.new(0.14, ut.Y * 1.5, 0.06),
				CFrame.new(0, -0.1, torsoD / 2 - 0.08) * A(0, 0, rad(38)),
				c,
				"Fabric"
			)
		end
	end

	return { face = faceRoot, number = numberRoot }
end

return MoldKit
