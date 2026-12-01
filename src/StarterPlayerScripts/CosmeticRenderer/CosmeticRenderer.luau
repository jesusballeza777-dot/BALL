--[[
	CosmeticRenderer — capa 3 del personaje (DOC 02 §2.6; DOC 12 §12.2, §12.12).

	· CanCollide/CanQuery/CanTouch = false y Massless = true en TODA pieza (QA-05).
	· Torso frontal y manoplas SIEMPRE del equipo (color + patrón: rayas A, lunares B), con la paleta elegida
	  (estándar o daltonismo, §5.10). Las medidas salen del rig del Vol. II (6 studs, E-02): los diseños del
	  arte se escalan por parte para encajar en el cuerpo nuevo.
	· En partido: ≤ 3 accesorios y que no sobresalgan más de 0,3 studs (se ajustan por eje).
	· Efectos solo en entrada, gol y celebración. El modo de alta legibilidad los oculta.
	· Equipar se ve en los demás clientes en ≤ 1 s: se redibuja al cambiar el atributo "Cosmetics".
	· Los bots llevan un botón cosido como distintivo (DOC 04 §4.7).
	Todo se dibuja en local: el servidor nunca crea ni lee piezas cosméticas.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CosmeticRenderer = {}

local State, Config, ArtKit, BlanditoRig, CosmeticRules, Catalog
local ExpressionRules, AnimationRules
local AppearanceRules, MoldRules, AssetRegistry, MoldKit, MeshBinder -- [U-14]
local built: { [Model]: any } = {}
local previews: { [Model]: any } = {} -- [U-14] vistas previas con malla con piel (sus huesos también se actualizan)
local activeParticles = 0
local T_WHITE = Color3.fromRGB(255, 255, 255)

function CosmeticRenderer.init(state)
	State = state
	Config = state.Config
	ArtKit = require(script.Parent.ArtKit)
	BlanditoRig = require(state.Shared.BlanditoRig)
	CosmeticRules = require(state.Shared.Logic.CosmeticRules)
	Catalog = require(state.Shared.CatalogDefinitions)
	ExpressionRules = require(state.Shared.Logic.ExpressionRules)
	AnimationRules = require(state.Shared.Logic.AnimationRules)
	AppearanceRules = require(state.Shared.Logic.AppearanceRules)
	MoldRules = require(state.Shared.Logic.MoldRules)
	AssetRegistry = require(state.Shared.AssetRegistry)
	MoldKit = require(script.Parent.MoldKit)
	MeshBinder = require(script.Parent.MeshBinder)
end

local function mat(name: string?): Enum.Material
	if not name then
		return Enum.Material.Fabric
	end
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else Enum.Material.SmoothPlastic
end

---------------------------------------------------------------------------
-- Builder: crea piezas visuales soldadas a las partes del rig
---------------------------------------------------------------------------
-- partScale: escala por parte para los diseños del arte, dibujados para el cuerpo del Vol. I.
local function newBuilder(model: Model, folder: Folder?, rec, scale: Vector3?, partScale: { [string]: number }?)
	local b = {
		model = model,
		folder = folder,
		rec = rec,
		scale = scale or Vector3.one,
		partScale = partScale,
		spinners = {},
		bobbers = {},
		pulses = {},
		glows = {},
	}

	function b:_make(
		partName: string,
		shape: Enum.PartType?,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: string?
	): BasePart
		local ps = if self.partScale then (self.partScale[partName] or self.partScale.default or 1) else 1
		if self.rec then
			table.insert(
				self.rec,
				{ part = partName, size = size * ps, offset = CFrame.new(offset.Position * ps) * offset.Rotation }
			)
			return Instance.new("Part") -- no se usa (medición)
		end
		local anchor = self.model:FindFirstChild(partName) :: BasePart
		local sc = self.scale * ps
		local off = CFrame.new(offset.Position * sc) * offset.Rotation
		local p = Instance.new("Part")
		if shape then
			p.Shape = shape
		end
		p.Size =
			Vector3.new(math.max(size.X * sc.X, 0.05), math.max(size.Y * sc.Y, 0.05), math.max(size.Z * sc.Z, 0.05))
		p.Color = color
		p.Material = mat(material)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		CosmeticRules.sanitizePart(p) -- QA-05
		p.CFrame = anchor.CFrame * off
		local w = Instance.new("Weld")
		w.Part0 = anchor
		w.Part1 = p
		w.C0 = off
		w.Parent = p
		p.Name = "V_" .. partName
		p.Parent = self.folder
		return p
	end
	function b:box(partName, size, offset, color, material)
		return self:_make(partName, nil, size, offset, color, material)
	end
	function b:ball(partName, size, offset, color, material)
		return self:_make(partName, Enum.PartType.Ball, size, offset, color, material)
	end
	function b:cyl(partName, size, offset, color, material)
		return self:_make(partName, Enum.PartType.Cylinder, size, offset, color, material)
	end
	function b:panel(partName, size, offset, face: Enum.NormalId, paint)
		local p = self:_make(partName, nil, size, offset, Color3.new(1, 1, 1), "SmoothPlastic")
		if self.rec then
			return p
		end
		p.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.PixelsPerStud = 60
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.LightInfluence = 1
		local root = Instance.new("Frame")
		root.Size = UDim2.fromScale(1, 1)
		root.BorderSizePixel = 0
		root.BackgroundColor3 = Color3.new(1, 1, 1)
		root.ClipsDescendants = true
		root.Parent = gui
		gui.Parent = p
		paint(root)
		return p, root
	end
	function b:spin(part: BasePart, speed: number, whenRunning: boolean?)
		table.insert(self.spinners, { part = part, speed = speed, running = whenRunning })
	end
	function b:bob(part: BasePart)
		table.insert(self.bobbers, part)
	end
	function b:pulse(part: BasePart)
		table.insert(self.pulses, part)
	end
	return b
end

-- Escala para que un accesorio no sobresalga más de 0,3 studs de la silueta (DOC 12 §12.2).
local function protrusionScale(rec): Vector3
	return Vector3.one * CosmeticRules.protrusionScale(rec, BlanditoRig.Parts, Config.Cosmetics.MaxProtrusion)
end
CosmeticRenderer.protrusionScale = protrusionScale

-- Escala por parte del arte (dibujado con las medidas del Vol. I) para el rig del Vol. II.
local legacyScale: { [string]: number }? = nil
local function artScale(): { [string]: number }
	if not legacyScale then
		legacyScale = CosmeticRules.artScale(BlanditoRig.Parts)
	end
	return legacyScale :: { [string]: number }
end

---------------------------------------------------------------------------
-- Construcción completa de un Blandito
---------------------------------------------------------------------------
local function teamInfo(model: Model)
	local t = model:GetAttribute("Team")
	if Config.Teams[t or ""] then
		local tc = State.teamColors(t) -- paleta estándar o de daltonismo (§5.10)
		tc.key = t
		return tc
	end
	-- Sin equipo (vestuario): tonos neutros del club Trapoball.
	return {
		key = "",
		pattern = "Rayas",
		color = Color3.fromRGB(176, 38, 47),
		dark = Color3.fromRGB(110, 20, 28),
		light = Color3.fromRGB(240, 170, 170),
	}
end

-- Vol. II (DOC 03 §3.4): Tomate con rayas blancas horizontales y Cielo con lunares blancos.
local function teamPaint(team)
	if team.pattern == "Lunares" then
		return { kind = "dots", base = team.color, fg = T_WHITE, sizes = { 0.12, 0.16 }, cols = 4, rows = 3 }
	end
	return { kind = "stripesH", base = team.color, fg = T_WHITE, n = 5 }
end

local function clearBuild(model: Model)
	local info = built[model]
	if info then
		if info.folder then
			info.folder:Destroy()
		end
		if info.highlight then
			info.highlight:Destroy()
		end
	end
	built[model] = nil
end

function CosmeticRenderer.build(model: Model, opts: { forceFull: boolean? }?)
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not root or not head then
		return
	end
	clearBuild(model)
	-- [U-14] Con molde (interruptor `moldes_activos` encendido) el cuerpo lo decide el resolvedor de apariencia:
	-- malla importada si existe su plantilla y, si no, la maqueta procedural. Sin molde, el camino clásico de abajo.
	if not AppearanceRules.isLegacy(model:GetAttribute("Mold")) then
		return CosmeticRenderer.buildMold(model, opts)
	end
	local eq, variants = CosmeticRules.decode(model:GetAttribute("Cosmetics"))
	local team = teamInfo(model)
	local isBot = model:GetAttribute("IsBot") == true
	local inMatch = (model:GetAttribute("MatchId") or "") ~= "" and not (opts and opts.forceFull)
	local highLeg = State.settings.altaLegibilidad == true and inMatch
	local design = ArtKit.Bodies[eq.cuerpo or ""] or ArtKit.Bodies.cuerpo_lona_de_entreno
	local main, second = design.main, design.second
	-- Variante de color comprada con Retales (§7.5): tiñe el color principal del cuerpo.
	local tint = variants[eq.cuerpo or ""] and ArtKit.VariantColors and ArtKit.VariantColors[variants[eq.cuerpo]]
	if tint then
		main = main:Lerp(tint, 0.65)
	end
	local fabric = design.material or "Fabric"
	local P = BlanditoRig.Parts
	local puff = 1.08 -- la tela abulta un poco sobre la caja física

	local folder = Instance.new("Folder")
	folder.Name = "TB_Visual"
	local b = newBuilder(model, folder)
	local art = newBuilder(model, folder, nil, nil, artScale()) -- extras del arte, escalados al cuerpo nuevo

	-- Capa base (silueta idéntica para todos), con las medidas del rig (DOC 02 §2.10).
	local headD = P.Head.size.X * puff
	local ut, lt = P.UpperTorso.size, P.LowerTorso.size
	b:ball("Head", Vector3.one * headD, CFrame.new(), main, fabric)
	b:box("UpperTorso", ut * puff, CFrame.new(), main, fabric)
	b:box("LowerTorso", lt * puff, CFrame.new(), main:Lerp(Color3.new(0, 0, 0), 0.1), fabric)
	b:box(
		"LowerTorso",
		Vector3.new(lt.X * puff + 0.05, 0.1, lt.Z * puff + 0.05),
		CFrame.new(0, lt.Y * 0.42, 0),
		main:Lerp(Color3.new(0, 0, 0), 0.35)
	) -- costura de la cintura
	for _, side in { "Left", "Right" } do
		b:box(side .. "UpperArm", P[side .. "UpperArm"].size * puff, CFrame.new(), main, fabric)
		b:box(side .. "LowerArm", P[side .. "LowerArm"].size * puff, CFrame.new(), main, fabric)
		b:box(side .. "UpperLeg", P[side .. "UpperLeg"].size * puff, CFrame.new(), second, fabric)
		b:box(side .. "LowerLeg", P[side .. "LowerLeg"].size * puff, CFrame.new(), second, fabric)
		b:box(side .. "Foot", P[side .. "Foot"].size * puff, CFrame.new(), second:Lerp(Color3.new(0, 0, 0), 0.35))
		-- Manoplas muy legibles, siempre del equipo (zona reservada): color + patrón.
		local mitt = P[side .. "Hand"].size.X
		local sign = if side == "Left" then 1 else -1
		b:ball(side .. "Hand", Vector3.one * mitt * puff, CFrame.new(), team.color, fabric)
		b:ball(
			side .. "Hand",
			Vector3.one * mitt * 0.42,
			CFrame.new(sign * mitt * 0.35, mitt * 0.12, -mitt * 0.32),
			team.color,
			fabric
		) -- pulgar
		if team.pattern == "Lunares" then
			b:ball(side .. "Hand", Vector3.one * mitt * 0.27, CFrame.new(0, mitt * 0.08, mitt * 0.42), T_WHITE)
		else
			b:cyl(
				side .. "Hand",
				Vector3.new(0.14, mitt * 1.02, mitt * 1.02),
				CFrame.new(0, mitt * 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)),
				T_WHITE
			)
		end
	end
	-- Torso frontal del equipo con su patrón (rayas blancas Tomate, lunares blancos Cielo).
	local frontZ = -(ut.Z * puff) / 2 - 0.03
	b:panel(
		"UpperTorso",
		Vector3.new(ut.X * 0.9, ut.Y * 0.95, 0.06),
		CFrame.new(0, 0, frontZ),
		Enum.NormalId.Front,
		function(f)
			ArtKit.paint(f, teamPaint(team))
		end
	)
	-- Escudo del club «sobre el corazón» (izquierda del pecho) si el Blandito juega con su club.
	if (model:GetAttribute("ClubId") or "") ~= "" then
		b:cyl(
			"UpperTorso",
			Vector3.new(0.08, 0.46, 0.46),
			CFrame.new(ut.X * 0.24, ut.Y * 0.2, frontZ - 0.05) * CFrame.Angles(0, math.rad(90), 0),
			Config.UI.Brand.CremaHilo
		)
		b:cyl(
			"UpperTorso",
			Vector3.new(0.09, 0.3, 0.3),
			CFrame.new(ut.X * 0.24, ut.Y * 0.2, frontZ - 0.07) * CFrame.Angles(0, math.rad(90), 0),
			team.dark
		)
	end

	if not highLeg then
		-- Patrón en zonas no reservadas (espalda y muslos).
		local patternSpec = ArtKit.Patterns[eq.patron or ""] or design.backPattern
		if patternSpec then
			local _, panelRoot = b:panel(
				"UpperTorso",
				Vector3.new(ut.X * 0.9, ut.Y * 0.95, 0.06),
				CFrame.new(0, 0, -frontZ),
				Enum.NormalId.Back,
				function(f)
					ArtKit.paint(f, patternSpec)
				end
			)
			if patternSpec.glow and panelRoot then
				table.insert(b.glows, panelRoot)
			end
			for _, side in { "Left", "Right" } do
				local ul = P[side .. "UpperLeg"].size
				b:panel(
					side .. "UpperLeg",
					Vector3.new(ul.X * 0.95, ul.Y * 0.7, 0.04),
					CFrame.new(0, 0, -(ul.Z * puff) / 2 - 0.02),
					Enum.NormalId.Front,
					function(f)
						ArtKit.paint(f, patternSpec)
					end
				)
			end
		end
		if design.extras then
			design.extras(art)
		end
	end

	-- Rostro.
	local faceFn = ArtKit.Faces[eq.rostro or ""] or ArtKit.Faces.cara_sonrisa_cosida
	local _, faceRoot = b:panel(
		"Head",
		Vector3.new(headD * 0.7, headD * 0.6, 0.04),
		CFrame.new(0, -headD * 0.02, -headD / 2),
		Enum.NormalId.Front,
		function(f)
			f.BackgroundTransparency = 1
			faceFn(f)
		end
	)

	-- Accesorios (máx. 3; en partido ajustados a ≤ 0,3 studs).
	if not highLeg then
		local count = 0
		for _, slot in Catalog.AccessorySlots do
			local id = eq[slot]
			local fn = id and ArtKit.Accessories[id]
			if fn and count < Config.Cosmetics.MaxAccessories then
				count += 1
				local scale = Vector3.one
				if inMatch then
					local rec = {}
					fn(newBuilder(model, nil, rec, nil, artScale()), team)
					scale = protrusionScale(rec)
				end
				local ab = newBuilder(model, folder, nil, scale, artScale())
				fn(ab, team)
				for _, k in { "spinners", "bobbers", "pulses" } do
					for _, v in ab[k] do
						table.insert(b[k], v)
					end
				end
			end
		end
	end

	-- Botón cosido de los bots.
	if isBot then
		local bx, by = -ut.X * 0.3, ut.Y * 0.22
		b:cyl(
			"UpperTorso",
			Vector3.new(0.1, 0.55, 0.55),
			CFrame.new(bx, by, frontZ - 0.05) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(150, 110, 70),
			"Wood"
		)
		for _, d in { { -0.1, -0.1 }, { 0.1, -0.1 }, { -0.1, 0.1 }, { 0.1, 0.1 } } do
			b:cyl(
				"UpperTorso",
				Vector3.new(0.12, 0.08, 0.08),
				CFrame.new(bx + d[1], by + d[2], frontZ - 0.08) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(60, 40, 30)
			)
		end
	end
	for _, k in { "spinners", "bobbers", "pulses", "glows" } do
		for _, v in art[k] do
			table.insert(b[k], v)
		end
	end

	folder.Parent = model
	-- Ocultar las cajas físicas: solo se ve la tela.
	for _, name in BlanditoRig.LimbNames do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end

	local hl
	if highLeg then
		hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = team.color
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = model
		hl.Parent = folder
	end

	built[model] = {
		folder = folder,
		spinners = b.spinners,
		bobbers = b.bobbers,
		pulses = b.pulses,
		glows = b.glows,
		face = faceRoot,
		faceShown = eq.rostro or "cara_sonrisa_cosida",
		faceEquipped = eq.rostro or "cara_sonrisa_cosida",
		highlight = hl,
		signature = CosmeticRenderer.signature(model),
	}
end

---------------------------------------------------------------------------
-- [U-14] Moldes: un único cuerpo por actor (malla importada o maqueta procedural)
---------------------------------------------------------------------------
-- Carpeta de plantillas importadas en Studio (ReplicatedStorage/TB_Assets/Moldes). Rojo no la gestiona.
local function moldTemplates(): Instance?
	local root = game:GetService("ReplicatedStorage"):FindFirstChild(AssetRegistry.Root)
	return root and root:FindFirstChild(AssetRegistry.Folders.Molds)
end

-- Entrada del resolvedor a partir de los atributos replicados del modelo (los mismos en partido y en vistas).
local function appearanceInput(model: Model, opts: { forceFull: boolean? }?)
	local number = model:GetAttribute("Number")
	return {
		cosmetics = model:GetAttribute("Cosmetics"),
		mold = model:GetAttribute("Mold"),
		team = model:GetAttribute("Team"),
		isBot = model:GetAttribute("IsBot") == true,
		inMatch = (model:GetAttribute("MatchId") or "") ~= "",
		forceFull = opts ~= nil and opts.forceFull == true,
		matchView = model:GetAttribute("MatchView") == true,
		highLegibility = State.settings.altaLegibilidad == true,
		palette = State.settings.paleta,
		clubId = model:GetAttribute("ClubId"),
		number = if type(number) == "number" and number > 0 then number else nil,
		lowDetail = State.platform() == "movil", -- State.platform() devuelve "movil", "tablet", "consola" o "pc"
	}
end
CosmeticRenderer.appearanceInput = appearanceInput

function CosmeticRenderer.buildMold(model: Model, opts: { forceFull: boolean? }?)
	local ap = AppearanceRules.resolve(appearanceInput(model, opts), Config, Catalog.DefaultEquipped)
	local team = teamInfo(model)
	local eq = ap.equipped
	local P = BlanditoRig.Parts
	local ut = P.UpperTorso.size

	local folder = Instance.new("Folder")
	folder.Name = "TB_Visual"
	local b = newBuilder(model, folder)

	-- Fuente del cuerpo: una sola.
	local template, templateName = MeshBinder.findTemplate(moldTemplates(), ap.templates)
	local source = AppearanceRules.bodySource(template ~= nil)
	local face, bones, meshStats = nil, nil, nil
	local moldFace = nil
	if template then
		local entry = AssetRegistry.Molds[ap.moldId] or { bind = "segmentos", frontYaw = 0, scale = 1 }
		local grip = (model:FindFirstChild("LeftHand") :: Instance?) and (model :: any).LeftHand:FindFirstChild("GripL")
		local bound = MeshBinder.bind(model, template, entry, {
			AppearanceRules = AppearanceRules,
			CosmeticRules = CosmeticRules,
			restParts = P,
			gripLocal = if grip then (grip :: Attachment).Position else nil,
		})
		if bound then
			bound.root.Parent = folder
			bones = if #bound.bones > 0 then bound.bones else nil
			meshStats = bound.stats
			-- El número sigue siendo dinámico: etiqueta dorsal sobre la malla.
			b:panel(
				"UpperTorso",
				Vector3.new(0.9, 0.66, 0.05),
				CFrame.new(0, 0.12, ut.Z / 2 + 0.12),
				Enum.NormalId.Back,
				function(f)
					f.BackgroundColor3 = Config.UI.Brand.CremaHilo
					ArtKit.glyph(
						f,
						UDim2.fromScale(0.5, 0.5),
						UDim2.fromScale(0.8, 0.9),
						tostring(ap.number or 7),
						Color3.fromRGB(30, 26, 30)
					)
				end
			)
			-- Una plantilla neutra (sin sufijo de equipo) no lleva el patrón: se pinta el frontal reservado.
			if ap.reservedTeam and templateName == AssetRegistry.moldTemplate(ap.moldId, nil, ap.lowDetail) then
				b:panel(
					"UpperTorso",
					Vector3.new(ut.X * 0.86, ut.Y * 0.98, 0.05),
					CFrame.new(0, 0, -ut.Z / 2 - 0.12),
					Enum.NormalId.Front,
					function(f)
						ArtKit.paint(f, teamPaint(team))
					end
				)
			end
		else
			source = "procedural" -- plantilla vacía: se dibuja la maqueta
		end
	end
	if source == "procedural" then
		local out = MoldKit.build(b, ap, team, P, {
			ArtKit = ArtKit,
			MoldRules = MoldRules,
			Config = Config,
			teamPaint = teamPaint,
			bodyDesign = ArtKit.Bodies[eq.cuerpo or ""],
		})
		face = out.face
		-- Un rostro del catálogo equipado por el jugador sustituye a la cara de serie del molde.
		local equippedFace = eq.rostro and eq.rostro ~= Catalog.DefaultEquipped.rostro and ArtKit.Faces[eq.rostro]
		if face and equippedFace then
			for _, ch in face:GetChildren() do
				ch:Destroy()
			end
			equippedFace(face)
		else
			local style = if ap.spec.species == "Oso" then "oso" else "boton"
			moldFace = function(f)
				MoldKit.paintFace(ArtKit, f, style, ap.spec)
			end
		end
	end

	-- Accesorios del catálogo que lleva el jugador (máx. 3; en partido ajustados a ≤ 0,3 studs).
	if not ap.highLegibility then
		local count = 0
		for _, slot in Catalog.AccessorySlots do
			local id = eq[slot]
			local fn = id and ArtKit.Accessories[id]
			-- [§6.3] Orejas bajo sombrero: «Incompatible» no deja poner nada en la cabeza de ese molde.
			local blocked = slot == "cabeza" and MoldRules.hatRule(ap.moldId, Config) == "Incompatible"
			if fn and not blocked and count < ap.playerAccessories then
				count += 1
				local scale = Vector3.one
				if ap.match then
					local rec = {}
					fn(newBuilder(model, nil, rec, nil, artScale()), team)
					scale = protrusionScale(rec)
				end
				local ab = newBuilder(model, folder, nil, scale, artScale())
				fn(ab, team)
				for _, k in { "spinners", "bobbers", "pulses" } do
					for _, v in ab[k] do
						table.insert(b[k], v)
					end
				end
			end
		end
	end

	-- Botón cosido de los bots (DOC 04 §4.7), en el hombro para no tapar el frontal reservado.
	if ap.isBot then
		b:cyl(
			"UpperTorso",
			Vector3.new(0.1, 0.42, 0.42),
			CFrame.new(-ut.X * 0.42, ut.Y * 0.36, -ut.Z / 2 - 0.1) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(150, 110, 70),
			"Wood"
		)
	end

	-- Rastro para auditar en Studio sin depender de la caché de módulos: qué se dibujó y con qué medidas.
	folder:SetAttribute("Mold", ap.moldId)
	folder:SetAttribute("Source", source)
	folder:SetAttribute("Template", if source == "malla" then templateName else "")
	if meshStats then
		folder:SetAttribute("Pieces", meshStats.pieces)
		folder:SetAttribute("ByName", meshStats.byName)
		folder:SetAttribute("ByNearest", meshStats.byNearest)
		for hand, v in meshStats.palmResidual do
			folder:SetAttribute("PalmResidual" .. hand, v)
		end
		for hand, v in meshStats.gripGap do
			folder:SetAttribute("GripGap" .. hand, v)
		end
	end
	folder.Parent = model
	-- Ocultar las cajas físicas: solo se ve la tela.
	for _, name in BlanditoRig.LimbNames do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end

	local hl
	if ap.highLegibility then
		hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = team.color
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = model
		hl.Parent = folder
	end

	built[model] = {
		folder = folder,
		spinners = b.spinners,
		bobbers = b.bobbers,
		pulses = b.pulses,
		glows = b.glows,
		face = face,
		moldFace = moldFace,
		faceShown = eq.rostro or "cara_sonrisa_cosida",
		faceEquipped = eq.rostro or "cara_sonrisa_cosida",
		highlight = hl,
		bones = bones,
		mold = ap.moldId,
		source = source, -- "malla" | "procedural"
		template = if source == "malla" then templateName else nil,
		meshStats = meshStats,
		signature = CosmeticRenderer.signature(model),
	}
end

-- Qué se dibujó para un modelo (auditoría y pruebas en Studio): molde, fuente del cuerpo y medidas del montaje.
function CosmeticRenderer.describe(model: Model)
	local info = built[model]
	if not info then
		return nil
	end
	return { mold = info.mold or "", source = info.source or "clasico", template = info.template, mesh = info.meshStats }
end

-- [Vol. III §3.18] Reacción automática de la cara: redibuja el rostro cuando cambia el que toca mostrar.
local function updateFace(model: Model, info)
	if not info.face or not info.face.Parent then
		return
	end
	local events = {}
	local ev = model:GetAttribute("ExprEvent")
	local at = model:GetAttribute("ExprAt")
	if ev and at then
		events[ev] = at
	end
	local charging = model:GetAttribute("Act") == "CatapultaCarga"
		and Workspace:GetServerTimeNow() - (model:GetAttribute("ActAt") or 0) < 6
	local face = ExpressionRules.face(
		info.faceEquipped,
		model:GetAttribute("BodyState") or "Erguido",
		charging,
		events,
		Workspace:GetServerTimeNow(),
		Config
	)
	-- [§2.25 A-39] Parpadeo: 0,15 s cada 3–5 s (solo con los ojos abiertos de pie).
	local t = os.clock()
	info.nextBlink = info.nextBlink or AnimationRules.nextBlink(t, math.random(), Config)
	if t >= info.nextBlink then
		info.face.Visible = false
		if t >= info.nextBlink + Config.Animation.Clips["A-39"].duration then
			info.face.Visible = true
			info.nextBlink = AnimationRules.nextBlink(t, math.random(), Config)
		end
	end
	if face and face ~= info.faceShown and ArtKit.Faces[face] then
		info.faceShown = face
		for _, ch in info.face:GetChildren() do
			ch:Destroy()
		end
		-- [U-14] Al volver de una reacción, un molde sin rostro del catálogo recupera su propia cara.
		if face == info.faceEquipped and info.moldFace then
			info.moldFace(info.face)
		else
			ArtKit.Faces[face](info.face)
		end
	end
end

function CosmeticRenderer.signature(model: Model): string
	return table.concat({
		tostring(model:GetAttribute("Mold")), -- [U-14]
		tostring(model:GetAttribute("Number")),
		tostring(model:GetAttribute("MatchView")),
		tostring(model:GetAttribute("Cosmetics")),
		tostring(model:GetAttribute("Team")),
		tostring(model:GetAttribute("IsBot")),
		tostring((model:GetAttribute("MatchId") or "") ~= ""),
		tostring(model:GetAttribute("ClubId")),
		tostring(State.settings.altaLegibilidad),
		tostring(State.settings.paleta),
	}, "|")
end

---------------------------------------------------------------------------
-- Efectos (solo entrada, gol, celebración)
---------------------------------------------------------------------------
function CosmeticRenderer.effect(model: Model, context: string)
	if not CosmeticRules.effectVisible(context, State.settings.altaLegibilidad == true) then
		return
	end
	local eq = CosmeticRules.decode(model:GetAttribute("Cosmetics"))
	local def = ArtKit.Effects[eq.efecto or ""]
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not def or not root then
		return
	end
	CosmeticRenderer.burst(root, def)
end

function CosmeticRenderer.burst(part: BasePart, def, offset: Vector3?)
	if activeParticles + def.count > Config.Performance.MaxParticles then
		return -- presupuesto: < 300 partículas (DOC 06 §6.4)
	end
	local att = Instance.new("Attachment")
	att.Position = offset or Vector3.new(0, if def.rain then 8 else 2, 0)
	att.Parent = part
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = def.texture
	local keys = {}
	for i, c in def.colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(#def.colors - 1, 1), c))
	end
	pe.Color = ColorSequence.new(keys)
	pe.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, def.size), NumberSequenceKeypoint.new(1, def.size * 0.6) })
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.8, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Lifetime = NumberRange.new(1.2, 2.2)
	pe.Speed = NumberRange.new(def.speed * 0.6, def.speed)
	pe.SpreadAngle = Vector2.new(def.spread, def.spread)
	pe.Acceleration = Vector3.new(0, def.gravity, 0)
	pe.RotSpeed = NumberRange.new(-180, 180)
	pe.Rotation = NumberRange.new(0, 360)
	pe.Drag = 1.5
	pe.LightEmission = 0.3
	pe.Rate = 0
	if def.swirl then
		pe.Shape = Enum.ParticleEmitterShape.Cylinder
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	elseif def.ring then
		pe.Shape = Enum.ParticleEmitterShape.Sphere
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	end
	pe.Parent = att
	pe:Emit(def.count)
	activeParticles += def.count
	task.delay(2.5, function()
		activeParticles -= def.count
		att:Destroy()
	end)
end

-- Cañón de confeti de tela en la portería (DOC 05 Audio/visual del gol).
local function confettiAt(position: Vector3, team: string?)
	local cfg = State.teamColors(if Config.Teams[team or ""] then team :: string else "A")
	local p = Instance.new("Part")
	p.Anchored = true
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(position)
	CosmeticRules.sanitizePart(p)
	p.Anchored = true
	p.Parent = Workspace
	CosmeticRenderer.burst(p, {
		texture = "rbxasset://textures/particles/sparkles_main.dds",
		colors = { cfg.color, cfg.light, Color3.fromRGB(255, 255, 255), Color3.fromRGB(250, 220, 70) },
		count = 80,
		speed = 40,
		size = 0.6,
		spread = 35,
		gravity = -30,
	}, Vector3.zero)
	task.delay(3, function()
		p:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Balón de trapo (decoración local del balón)
---------------------------------------------------------------------------
local decoratedBalls: { [BasePart]: boolean } = {}
local function decorateBall(part: BasePart)
	if decoratedBalls[part] or part:GetAttribute("Kind") == "Cojin" then
		return
	end
	decoratedBalls[part] = true
	local d = part.Size.X
	for i, rot in
		{ CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(0, math.rad(90), 0), CFrame.Angles(math.rad(90), 0, 0) }
	do
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.25, d + 0.06, d + 0.06)
		ring.Color = if i == 2 then Color3.fromRGB(176, 38, 47) else Color3.fromRGB(240, 200, 70)
		ring.Material = Enum.Material.Fabric
		ring.Transparency = 0
		CosmeticRules.sanitizePart(ring)
		ring.CFrame = part.CFrame * rot
		local w = Instance.new("Weld")
		w.Part0 = part
		w.Part1 = ring
		w.C0 = rot
		w.Parent = ring
		ring.Parent = part
	end
	part.Material = Enum.Material.Fabric
	part.AncestryChanged:Connect(function()
		if not part.Parent then
			decoratedBalls[part] = nil
		end
	end)
end

---------------------------------------------------------------------------
-- Iluminación del estadio (local)
---------------------------------------------------------------------------
local SKY = {
	dia = {
		clock = 14.5,
		ambient = Color3.fromRGB(150, 140, 130),
		brightness = 2.4,
		fog = Color3.fromRGB(200, 225, 255),
	},
	nublado = {
		clock = 13,
		ambient = Color3.fromRGB(170, 180, 200),
		brightness = 2,
		fog = Color3.fromRGB(225, 235, 245),
	},
	noche = { clock = 21.5, ambient = Color3.fromRGB(90, 80, 130), brightness = 1.4, fog = Color3.fromRGB(40, 30, 70) },
	vestuario = {
		clock = 15,
		ambient = Color3.fromRGB(160, 130, 110),
		brightness = 2,
		fog = Color3.fromRGB(240, 220, 200),
	},
}
local function applySky(name: string)
	local s = SKY[name] or SKY.vestuario
	Lighting.ClockTime = s.clock
	Lighting.Ambient = s.ambient
	Lighting.OutdoorAmbient = s.ambient
	Lighting.Brightness = s.brightness
	Lighting.FogColor = s.fog
	Lighting.FogStart = 300
	Lighting.FogEnd = 1200
end

---------------------------------------------------------------------------
-- Bucle
---------------------------------------------------------------------------
function CosmeticRenderer.start()
	local function scan()
		local folder = State.actorsFolder()
		if folder then
			for _, m in folder:GetChildren() do
				if m:IsA("Model") and m:GetAttribute("TB_Blandito") then
					local info = built[m]
					if not info or info.signature ~= CosmeticRenderer.signature(m) or not info.folder.Parent then
						CosmeticRenderer.build(m)
					end
				end
			end
		end
		for model in built do
			if not model:IsDescendantOf(Workspace) then
				built[model] = nil
			end
		end
		for model in previews do
			if not model.Parent then
				previews[model] = nil -- la vista se cerró: nada que actualizar
			end
		end
		for _, p in CollectionService:GetTagged("TB_BallClient") do
			decorateBall(p)
		end
	end
	-- Escaneo frecuente: los cambios de equipamiento se ven en ≤ 1 s (DOC 12 §12.12).
	task.spawn(function()
		while true do
			pcall(scan)
			task.wait(0.25)
		end
	end)
	State.SettingsChanged:Connect(function()
		task.defer(scan)
	end)

	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for _, info in previews do
			MeshBinder.stepBones(info.bones)
		end
		for model, info in built do
			updateFace(model, info)
			if info.bones then
				MeshBinder.stepBones(info.bones) -- [U-14] malla con piel: los huesos siguen al rig
			end
			local root = model.PrimaryPart
			local moving = root and root.AssemblyLinearVelocity.Magnitude > 3
			for _, sp in info.spinners do
				if sp.part.Parent and (not sp.running or moving) then
					local w = sp.part:FindFirstChildOfClass("Weld")
					if w then
						w.C0 *= CFrame.Angles(0, sp.speed * dt, 0)
					end
				end
			end
			for _, p in info.bobbers do
				local w = p:FindFirstChildOfClass("Weld")
				if w then
					w:SetAttribute("BaseY", w:GetAttribute("BaseY") or w.C0.Y)
					local baseY = w:GetAttribute("BaseY")
					w.C0 = CFrame.new(
						w.C0.X,
						baseY + math.abs(math.sin(t * 8)) * 0.12 * (if moving then 1 else 0.3),
						w.C0.Z
					) * w.C0.Rotation
				end
			end
			for _, p in info.pulses do
				p.Transparency = 0.2 + 0.25 * (math.sin(t * 3) + 1) / 2
			end
			-- Ojos de espiral: giran al caer.
			if info.face and model:GetAttribute("BodyState") == "Caido" then
				for _, lbl in info.face:GetDescendants() do
					if lbl:GetAttribute("Spin") then
						(lbl :: TextLabel).Rotation += dt * 540
					end
				end
			end
		end
	end)

	-- Iluminación según el estadio del jugador.
	local function refreshSky()
		local folder = State.matchFolder()
		local arena = folder and folder:FindFirstChild("Arena")
		local sky = arena and arena.Value and arena.Value:GetAttribute("Sky")
		applySky(sky or "vestuario")
	end
	State.player:GetAttributeChangedSignal("MatchId"):Connect(function()
		task.delay(0.5, refreshSky)
	end)
	refreshSky()

	State.MatchEvent:Connect(function(kind, payload)
		if kind == "goal" then
			local folder = State.matchFolder()
			local ref = folder and folder:FindFirstChild("Ball")
			if ref and ref.Value then
				confettiAt(ref.Value.Position + Vector3.new(0, 6, 0), payload.team)
			end
			local m = payload.scorerId and State.actorModel(payload.scorerId)
			if m and not payload.ownGoal then
				CosmeticRenderer.effect(m, "gol")
				task.delay(1.2, function()
					CosmeticRenderer.effect(m, "celebracion")
				end)
			end
			-- Tablero de Trapogol: los balones del patrón brillan al marcar.
			for model, info in built do
				if model:GetAttribute("Team") == payload.team then
					for _, g in info.glows do
						for _, lbl in g:GetDescendants() do
							if lbl:IsA("TextLabel") then
								local orig = lbl.TextColor3
								lbl.TextColor3 = Color3.fromRGB(255, 240, 90)
								TweenService:Create(lbl, TweenInfo.new(2), { TextColor3 = orig }):Play()
							end
						end
					end
				end
			end
		elseif kind == "presentation" then
			for _, card in payload.cards or {} do
				local m = State.actorModel(card.id)
				if m then
					CosmeticRenderer.effect(m, "entrada")
				end
			end
		end
	end)
end

-- Construye un Blandito completo para vistas 3D (menú, vestidor) sin pasar por el partido.
function CosmeticRenderer.buildPreview(model: Model)
	CosmeticRenderer.build(model, { forceFull = true })
	local info = built[model]
	previews[model] = if info and info.bones then info else nil
	-- En un ViewportFrame se ocultan las cajas físicas con Transparency (modelo solo local).
	for _, name in BlanditoRig.LimbNames do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.Transparency = 1
		end
	end
end

return CosmeticRenderer
