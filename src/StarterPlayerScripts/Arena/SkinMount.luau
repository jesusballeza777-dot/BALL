--[[
	SkinMount — monta la piel de un estadio sobre una arena real [U-17].

	Entrada: la arena que construyó el servidor (ArenaBuilder: `Estadio_<sede>_<id>` con `Deco` y `Grabbables`) y,
	si existe, la plantilla que alguien importó en Studio y dejó en `ReplicatedStorage/TB_Assets/Estadios/<Sede>_Movil`
	(docs/estadios/IMPORTAR_ESTADIOS.md). Este módulo no carga nada por ID: solo clona lo que ya está en el lugar.

	Salida: una carpeta `Deco > Piel` con las capas `Campo`, `Metas`, `Gradas`, `Telon` y `Animados`, colocadas para
	el tamaño activo de la cancha (Logic/StadiumSkin.place), y la lista de nodos animados (`Ola_`, `Fuelle_`,
	`Banderin_`). Si la piel no trae un nodo que el ambiente necesita, se dibuja su maqueta (PH) con el mismo nombre:
	la ola y los fuelles se ven con piel y sin ella.

	Contrato con el juego (encargo §2):
	· Todo lo que se monta queda anclado, sin colisión, sin contacto y sin consulta, sin etiquetas ni atributos de
	  juego (TB_Grabbable, TB_Floor), sin scripts, sonidos, restricciones ni avisos de proximidad, y se sanea ANTES
	  de entrar en el árbol. La física, los agarres, las redes, el plano de gol, las consultas del balón y las cuatro
	  colchonetas siguen siendo los del constructor.
	· Una pieza nativa solo se oculta si una pieza de la piel la CUBRE de verdad (si no, se queda a la vista y se
	  anota `sin_cobertura`), solo EN ESTE CLIENTE (LocalTransparencyModifier) y marcada con un atributo local para
	  poder restaurarla siempre. Líneas, círculo, colchonetas, límites, suelos y marcadores de peligro no se ocultan.
	· La plantilla se mide (ya escalada) antes de montarla; si no cumple, queda el estadio nativo y el motivo escrito.
	· Sin servicios de Roblox: se prueba en Lune con Instances reales (tests/specs/u17_estadios.spec.luau).

	SIN VERIFICAR EN STUDIO: no había Studio ni el paquete ESTADIOS_TRAPOBALL al escribirlo. `GetPivot`, `ScaleTo` y
	`PivotOffset` no existen en Lune: esas ramas llevan caída a lo que sí se puede probar y están en la lista de
	comprobaciones del procedimiento.
]]

local SkinMount = {}

---------------------------------------------------------------------------
-- Utilidades de instancias (funcionan igual en Roblox y en Lune)
---------------------------------------------------------------------------

local function parts(inst: Instance): { BasePart }
	local out = {}
	if inst:IsA("BasePart") then
		table.insert(out, inst)
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end

--[[
	Pivote de una pieza: la pieza marcada como pivote; si no, el pivote que le puso el artista (`GetPivot`, que en
	una BasePart incluye su PivotOffset); y si el motor no lo da (Lune), la parte principal o la primera.
]]
local function pivotOf(inst: Instance, marker: string?): CFrame
	if marker then
		local m = inst:FindFirstChild(marker, true)
		if m and m:IsA("BasePart") then
			return m.CFrame
		elseif m and m:IsA("Attachment") then
			return m.WorldCFrame
		end
	end
	local ok, cf = pcall(function()
		return (inst :: any):GetPivot()
	end)
	if ok and typeof(cf) == "CFrame" then
		return cf
	end
	if inst:IsA("BasePart") then
		return inst.CFrame
	end
	local primary = inst:IsA("Model") and (inst :: Model).PrimaryPart
	if primary then
		return primary.CFrame
	end
	local list = parts(inst)
	return if list[1] then list[1].CFrame else CFrame.new()
end
SkinMount.pivotOf = pivotOf

-- Solo la rotación de un CFrame.
local function rotationOf(cf: CFrame): CFrame
	return cf - cf.Position
end

-- Factor de tamaño por eje LOCAL de una pieza según a qué eje del campo apunta cada uno (X = largo, Z = ancho).
local function axisScale(rot: CFrame, sx: number, sz: number): Vector3
	local function f(v: Vector3): number
		local ax, ay, az = math.abs(v.X), math.abs(v.Y), math.abs(v.Z)
		if ax >= ay and ax >= az then
			return sx
		elseif az >= ay then
			return sz
		end
		return 1
	end
	return Vector3.new(f(rot.RightVector), f(rot.UpVector), f(rot.LookVector))
end

-- Caja de una pieza en el espacio de `pivot`, alineada con el campo: { minX, maxX, minZ, maxZ, maxY } o nil.
local function box(inst: Instance, pivot: CFrame)
	local b = nil
	for _, p in parts(inst) do
		local rel = pivot:ToObjectSpace(p.CFrame)
		local s = p.Size
		local r, u, l = rel.RightVector, rel.UpVector, rel.LookVector
		local ex = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2
		local ey = (math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2
		local ez = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
		local c = rel.Position
		if not b then
			b = { minX = c.X - ex, maxX = c.X + ex, minZ = c.Z - ez, maxZ = c.Z + ez, maxY = c.Y + ey }
		else
			b.minX, b.maxX = math.min(b.minX, c.X - ex), math.max(b.maxX, c.X + ex)
			b.minZ, b.maxZ = math.min(b.minZ, c.Z - ez), math.max(b.maxZ, c.Z + ez)
			b.maxY = math.max(b.maxY, c.Y + ey)
		end
	end
	return b
end

-- Clases que una pieza de decoración no puede traer (se destruyen en el clon).
local FORBIDDEN = { "LuaSourceContainer", "Sound", "Constraint", "ProximityPrompt", "ClickDetector", "ForceField" }

-- Deja una pieza como decoración pura: anclada, sin colisión, sin contacto, sin consulta y sin datos de juego.
function SkinMount.sanitize(inst: Instance, lowQuality: boolean?)
	for _, d in inst:GetDescendants() do
		for _, class in FORBIDDEN do
			local ok, is = pcall(d.IsA, d, class)
			if ok and is then
				d:Destroy()
				break
			end
		end
	end
	local function clean(p: Instance)
		pcall(function()
			for _, tag in (p :: any):GetTags() do
				(p :: any):RemoveTag(tag)
			end
		end)
		for name in p:GetAttributes() do
			if string.sub(name, 1, 3) == "TB_" then
				p:SetAttribute(name, nil)
			end
		end
		if lowQuality and p:IsA("ParticleEmitter") then
			(p :: ParticleEmitter).Enabled = false -- calidad baja: sin partículas (las señales no dependen de ellas)
		end
	end
	clean(inst)
	for _, d in inst:GetDescendants() do
		clean(d)
	end
	for _, p in parts(inst) do
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
	end
end

---------------------------------------------------------------------------
-- Comprobación de la plantilla
---------------------------------------------------------------------------

--[[
	Mide la plantilla (ya escalada) en el espacio de su pivote. Devuelve
	{ ok, length, width, centerX, centerZ, top, meshes, reason }. `reason`:
	  tapiz_fuera_de_medida → la capa Campo no mide 112 × 64 (± FitTolerance)
	  pivote_descentrado    → el tapiz no está centrado en el pivote
	  tapiz_fuera_de_cota   → su cara superior no está a cota cero (taparía las líneas nativas o dejaría ver el suelo)
	  sin_pivote            → la plantilla no trae Campo ni una pieza `Pivote`: no hay con qué alinearla
	  demasiadas_mallas     → trae muchas más mallas que el GLB móvil de la sede: parece el GLB de referencia
]]
function SkinMount.check(template: Instance, cfg, yaw: number?, sede: string?, deps: any?)
	local S = cfg.StadiumSkins
	local out = { ok = true, length = 0, width = 0, centerX = 0, centerZ = 0, top = 0, meshes = 0, reason = "" }
	for _, d in template:GetDescendants() do
		if d:IsA("MeshPart") then
			out.meshes += 1
		end
	end
	local limit = if sede and deps then deps.StadiumSkin.meshLimit(sede, cfg) else 0
	local campo = template:FindFirstChild("Campo")
	local b = campo and box(campo, pivotOf(template, S.PivotMarker) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	if limit > 0 and out.meshes > limit then
		out.reason = "demasiadas_mallas"
	elseif not b then
		if not template:FindFirstChild(S.PivotMarker, true) then
			out.reason = "sin_pivote"
		end
	else
		out.length, out.width = b.maxX - b.minX, b.maxZ - b.minZ
		out.centerX, out.centerZ = (b.maxX + b.minX) / 2, (b.maxZ + b.minZ) / 2
		out.top = b.maxY
		local tol = S.FitTolerance
		if math.abs(out.length - S.Template.length) > tol or math.abs(out.width - S.Template.width) > tol then
			out.reason = "tapiz_fuera_de_medida"
		elseif math.abs(out.centerX) > tol or math.abs(out.centerZ) > tol then
			out.reason = "pivote_descentrado"
		elseif out.top < S.TopRange[1] or out.top > S.TopRange[2] then
			out.reason = "tapiz_fuera_de_cota"
		end
	end
	out.ok = out.reason == ""
	return out
end

---------------------------------------------------------------------------
-- Nodos animados
---------------------------------------------------------------------------

local function startsWith(s: string, prefix: string): boolean
	return string.sub(s, 1, #prefix) == prefix
end

-- Registra un nodo animado con su pose de reposo (cada fotograma se parte del reposo: no hay deriva).
-- `id` = a qué pertenece: la banda ("Norte"/"Sur") para la ola y el cañón ("A"/"B") para el fuelle.
local function registerNode(nodes, inst: Instance, kind: string, id: string, rest: CFrame, cfg, standIn: boolean)
	local NP = cfg.StadiumSkins.NodeParts
	local entry = { inst = inst, kind = kind, id = id, rest = rest, parts = {}, standIn = standIn, signal = false }
	for _, p in parts(inst) do
		local e = {
			part = p,
			rel = rest:ToObjectSpace(p.CFrame),
			size = p.Size,
			color = p.Color,
			transparency = p.Transparency,
			fixed = startsWith(p.Name, NP.fixed),
			foam = startsWith(p.Name, NP.foam),
			glow = startsWith(p.Name, NP.glow),
		}
		entry.signal = entry.signal or e.foam or e.glow
		table.insert(entry.parts, e)
	end
	nodes[kind] = nodes[kind] or {}
	table.insert(nodes[kind], entry)
	return entry
end

-- Ola: todo el nodo sube `crest` studs (el borde del campo no se mueve) y la espuma cambia de opacidad.
-- `tint` (movimiento reducido) pinta la espuma de un color que contrasta con la arena; nil = su color.
function SkinMount.applyOla(node, crest: number, foam: number, tint: Color3?)
	local lifted = CFrame.new(0, crest, 0) * node.rest
	for _, e in node.parts do
		if not e.fixed then
			e.part.CFrame = lifted * e.rel
		end
		if e.foam then
			e.part.Transparency = 1 - foam * (1 - e.transparency)
			e.part.Color = tint or e.color
		end
	end
end

-- Fuelle: los pliegues se acortan o alargan sobre el eje del nodo (su LookVector); el zócalo no se mueve.
function SkinMount.applyFuelle(node, scale: number, glow: number, glowColor: Color3)
	for _, e in node.parts do
		if not e.fixed then
			local pos = e.rel.Position
			local rot = rotationOf(e.rel)
			-- Eje local de la pieza que apunta a lo largo del nodo (Z local del nodo).
			local r, u, l = math.abs(rot.RightVector.Z), math.abs(rot.UpVector.Z), math.abs(rot.LookVector.Z)
			local k = Vector3.new(
				if r >= u and r >= l then scale else 1,
				if u > r and u >= l then scale else 1,
				if l > r and l > u then scale else 1
			)
			e.part.Size = e.size * k
			e.part.CFrame = node.rest * (rot + Vector3.new(pos.X, pos.Y, pos.Z * scale))
		end
		if e.glow then
			e.part.Color = e.color:Lerp(glowColor, math.clamp(glow, 0, 1))
		end
	end
end

-- Banderín: gira sobre el eje vertical de su pivote (el mástil).
function SkinMount.applyBanderin(node, degrees: number)
	local turned = node.rest * CFrame.Angles(0, math.rad(degrees), 0)
	for _, e in node.parts do
		if not e.fixed then
			e.part.CFrame = turned * e.rel
		end
	end
end

---------------------------------------------------------------------------
-- Piezas nativas: ocultar solo a la vista y restaurar siempre
---------------------------------------------------------------------------

local function folder(parent: Instance, name: string): Instance
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local function warn1(mounted, text: string)
	if not table.find(mounted.stats.warnings, text) then
		table.insert(mounted.stats.warnings, text)
	end
end

-- Oculta una pieza nativa SOLO en este cliente, la marca y la apunta para restaurarla al desmontar.
function SkinMount.hide(mounted, part: BasePart, cfg)
	if not table.find(mounted.hidden, part) then
		part.LocalTransparencyModifier = 1
		part:SetAttribute(cfg.StadiumSkins.HiddenAttribute, true)
		table.insert(mounted.hidden, part)
	end
end

-- Devuelve a la vista cualquier pieza de la arena que una piel anterior dejara oculta (montaje interrumpido,
-- error a medias, piel desmontada sin su registro). Se llama siempre antes de montar.
function SkinMount.restore(arena: Instance, cfg)
	local attr = cfg.StadiumSkins.HiddenAttribute
	for _, d in arena:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute(attr) == true then
			d.LocalTransparencyModifier = 0
			d:SetAttribute(attr, nil)
		end
	end
end

-- ¿Cubre de verdad la piel a esta pieza nativa? Su centro debe caer dentro de una pieza de la capa (± FitTolerance).
local function covered(mounted, layer: string, part: BasePart, cfg): boolean
	local tol = cfg.StadiumSkins.FitTolerance
	local c = mounted.origin:ToObjectSpace(part.CFrame).Position
	for _, b in mounted.boxes[layer] or {} do
		if c.X >= b.minX - tol and c.X <= b.maxX + tol and c.Z >= b.minZ - tol and c.Z <= b.maxZ + tol then
			return true
		end
	end
	return false
end

-- Decide si una pieza nativa se oculta con la piel montada (y lo hace). También sirve para las que llegan tarde.
function SkinMount.considerNative(mounted, part: Instance, deps)
	local SS, cfg = deps.StadiumSkin, deps.Config
	local S = cfg.StadiumSkins
	if mounted.gone or not part:IsA("BasePart") or part:IsDescendantOf(mounted.folder) then
		return
	end
	-- Cañón nativo cuyo fuelle existe (de la piel o de maqueta).
	for kind, prefix in S.NodeNative do
		if startsWith(part.Name, prefix) then
			local id = string.sub(part.Name, #prefix + 1)
			for _, n in mounted.nodes[kind] or {} do
				if n.id == id then
					SkinMount.hide(mounted, part, cfg)
				end
			end
			return
		end
	end
	if not SS.hidesNative(part.Name, mounted.layers, mounted.signatures, cfg) then
		return
	end
	if table.find(S.Signature, part.Name) then
		SkinMount.hide(mounted, part, cfg) -- piezas firma: la plantilla lo declara (OcultaFirmas)
		return
	end
	for layer, names in S.HideNative do
		if table.find(names, part.Name) and mounted.layers[layer] then
			if covered(mounted, layer, part, cfg) then
				SkinMount.hide(mounted, part, cfg)
			else
				warn1(mounted, "sin_cobertura:" .. part.Name)
			end
			return
		end
	end
end

---------------------------------------------------------------------------
-- Montaje
---------------------------------------------------------------------------

-- Clon de `piece` colocado en la cancha (sin emparentar). `rel` = su CFrame en la plantilla; `place` = dónde va.
local function placeClone(piece: Instance, piecePivot: CFrame, rel: CFrame, place, origin: CFrame)
	local clone = piece:Clone()
	if not clone then
		error("la pieza " .. piece.Name .. " no se puede clonar (Archivable apagado)")
	end
	local target = origin * (rotationOf(rel) + Vector3.new(place.x, rel.Position.Y, place.z))
	local scaled = place.scaleX ~= 1 or place.scaleZ ~= 1
	local stretchedUv = false
	for _, p in parts(clone) do
		local local0 = piecePivot:ToObjectSpace(p.CFrame) -- respecto al pivote de la pieza
		if scaled then
			-- En ejes del campo: la posición relativa y el tamaño se estiran; la orientación no cambia.
			local fieldRel = rotationOf(rel) * local0
			local pos = fieldRel.Position
			local stretched = rotationOf(fieldRel) + Vector3.new(pos.X * place.scaleX, pos.Y, pos.Z * place.scaleZ)
			p.Size = p.Size * axisScale(rotationOf(fieldRel), place.scaleX, place.scaleZ)
			p.CFrame = origin * (CFrame.new(place.x, rel.Position.Y, place.z) * stretched)
			-- Malla con la UV fija (SurfaceAppearance o TextureID): la puntada se estiraría. Hay que usar una Part
			-- con Texture o un MaterialVariant, que repiten la tela en studs.
			local textured = p:IsA("MeshPart") and (p :: MeshPart).TextureID ~= ""
			if textured or p:FindFirstChildWhichIsA("SurfaceAppearance") then
				stretchedUv = true
			end
		else
			p.CFrame = target * local0
		end
	end
	return clone, target, stretchedUv
end

--[[
	Monta la piel de `template` en `arena`.
	  origin  — CFrame del centro del tapiz de la arena (y = 0, Tomate en −X)
	  plan    — StadiumSkin.layout(L, W, cfg)
	  opts    — { lowQuality: boolean?, yaw: number?, scale: number?, sede: string? }
	  deps    — { StadiumSkin, Config }
	Devuelve el montaje. Si la plantilla no cumple el contrato, `stats.reason` dice por qué y queda el camino nativo.
]]
function SkinMount.mount(arena: Instance, template: Instance?, origin: CFrame, plan, opts, deps)
	local SS, cfg = deps.StadiumSkin, deps.Config
	local S = cfg.StadiumSkins
	opts = opts or {}
	local deco = folder(arena, "Deco")
	local old = deco:FindFirstChild(S.Folder)
	if old then
		old:Destroy() -- una sola piel por arena
	end
	SkinMount.restore(arena, cfg) -- nada de una piel anterior se queda oculto
	local piel = folder(deco, S.Folder)
	local mounted = {
		arena = arena,
		folder = piel,
		origin = origin,
		plan = plan,
		layers = {} :: { [string]: boolean },
		boxes = {} :: { [string]: { any } },
		nodes = {},
		hidden = {} :: { BasePart },
		signatures = false,
		stats = { source = "maqueta", pieces = 0, copies = 0, warnings = {} :: { string }, reason = "" },
	}
	if not template then
		return mounted
	end

	-- Primero la unidad (si el archivo no venía en studs), después la medida: se mide lo que se va a montar.
	local source = template
	if opts.scale and opts.scale ~= 1 then
		source = template:Clone()
		local ok = pcall(function()
			(source :: any):ScaleTo(opts.scale)
		end)
		if not ok then
			source:Destroy()
			mounted.stats.reason = "no_se_puede_escalar"
			return mounted
		end
	end
	local yaw = opts.yaw or 0
	local fit = SkinMount.check(source, cfg, yaw, opts.sede, deps)
	mounted.stats.fit = fit
	if not fit.ok then
		mounted.stats.reason = fit.reason
		if source ~= template then
			source:Destroy()
		end
		return mounted
	end
	if not plan.exact then
		warn1(mounted, "sectores_ajustados") -- la cancha no es múltiplo de la plantilla: los sectores se estiran para casar
	end

	local pivot = pivotOf(source, S.PivotMarker) * CFrame.Angles(0, math.rad(yaw), 0)
	local reach = SS.reach(cfg)
	for _, ly in S.Layers do
		local layer = source:FindFirstChild(ly.name)
		if layer and SS.layerVisible(ly.name, opts.lowQuality == true, cfg) then
			local out = Instance.new("Folder")
			out.Name = ly.name
			local count = 0
			for _, piece in layer:GetChildren() do
				if not (piece:IsA("BasePart") or piece:IsA("Model") or piece:IsA("Folder")) then
					continue
				end
				local piecePivot = pivotOf(piece)
				local rel = pivot:ToObjectSpace(piecePivot)
				local fixed = piece:GetAttribute(S.NoRepeatAttribute) == true
				local kind = if ly.name == "Animados" then SS.animatedKind(piece.Name, cfg) else nil
				local places = if kind
					then SS.placeNode(kind, rel.Position.X, rel.Position.Z, plan, cfg)
					else SS.place(ly.op, rel.Position.X, rel.Position.Z, plan, cfg, fixed)
				for i, place in places do
					local clone, target, stretchedUv = placeClone(piece, piecePivot, rel, place, origin)
					-- Una pieza que, ya colocada, llegaría al estadio vecino no se monta (se anota para partirla o
					-- cambiarla por un telón).
					local b = box(clone, origin)
					if b and math.max(math.abs(b.minX), math.abs(b.maxX)) > reach then
						warn1(mounted, "invade_vecina:" .. piece.Name)
						clone:Destroy()
						continue
					end
					SkinMount.sanitize(clone, opts.lowQuality == true)
					clone.Parent = out
					count += 1
					mounted.stats.copies += if i > 1 then 1 else 0
					if b then
						mounted.boxes[ly.name] = mounted.boxes[ly.name] or {}
						table.insert(mounted.boxes[ly.name], b)
					end
					if stretchedUv then
						warn1(mounted, "tela_estirada:" .. piece.Name)
					end
					if kind then
						local id = if kind == "Ola"
							then SS.sideOf(place.z, cfg)
							else string.sub(piece.Name, #S.AnimatedPrefixes[kind] + 1)
						registerNode(mounted.nodes, clone, kind, id, target, cfg, false)
					end
				end
			end
			if count > 0 then
				out.Parent = piel
				mounted.layers[ly.name] = true
				mounted.stats.pieces += count
			else
				out:Destroy()
			end
		end
	end
	mounted.signatures = template:GetAttribute(S.SignatureAttribute) == true
	if source ~= template then
		source:Destroy()
	end
	mounted.stats.source = "malla"

	-- Duplicados visibles: solo se cambia la presentación de la pieza nativa, solo en este cliente y solo si la
	-- piel la cubre.
	for _, d in arena:GetDescendants() do
		SkinMount.considerNative(mounted, d, deps)
	end
	return mounted
end

---------------------------------------------------------------------------
-- Maquetas (PH) de los nodos que el ambiente necesita y la piel no trae
---------------------------------------------------------------------------

local function ph(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, transparency: number?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = transparency or 0
	p.Material = Enum.Material.Fabric
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function nodeWith(list, id: string, standIn: boolean?)
	for _, n in list or {} do
		if n.id == id and (standIn == nil or n.standIn == standIn) then
			return n
		end
	end
	return nil
end

--[[
	Maqueta de la ola de una banda (documento p. 7: «ola de cordón»; el borde del campo no se mueve):
	· `Espuma`: franja a ras de suelo que marca toda la banda de ocho studs; en reposo no se ve.
	· `EspumaCordon`: el cordón de la cresta, sobre la pared del perímetro; sube con la cresta.
	`signalOnly` = la piel ya trae la cresta pero no la franja de aviso: solo se añade la franja.
]]
local function olaStandIn(mounted, out: Instance, side: string, sgn: number, data, cfg, signalOnly: boolean)
	local S = cfg.StadiumSkins
	local P = S.Presentation
	local plan, bw = mounted.plan, data.bandWidth or 8
	local m = Instance.new("Model")
	m.Name = S.AnimatedPrefixes.Ola .. side .. (if signalOnly then "_Aviso" else "")
	local rest = mounted.origin * CFrame.new(0, S.Lift.marker, sgn * (plan.width / 2 - bw / 2))
	ph(m, S.NodeParts.foam, Vector3.new(plan.length, 0.12, bw), rest, P.Ola.foam, 0.1)
	if not signalOnly then
		local wall = data.wallHeight or cfg.Field.WallHeight
		local onWall = CFrame.new(0, wall + 0.35 - S.Lift.marker, sgn * (bw / 2 + 0.75))
		ph(m, S.NodeParts.foam .. "Cordon", Vector3.new(plan.length, 0.7, 1.7), rest * onWall, P.Ola.water, 0)
	end
	SkinMount.sanitize(m)
	m.Parent = out
	return registerNode(mounted.nodes, m, "Ola", side, rest, cfg, true)
end

-- Maqueta de un fuelle: zócalo fijo centrado en su cañón, pliegues que se acortan sobre su eje y boquilla hacia la diana.
local function fuelleStandIn(mounted, out: Instance, cn, cfg)
	local S = cfg.StadiumSkins
	local F = S.Presentation.Fuelle
	local size = F.size
	local m = Instance.new("Model")
	m.Name = S.AnimatedPrefixes.Fuelle .. cn.id
	local centre = mounted.origin * Vector3.new(cn.origin.x, 0, cn.origin.z)
	local dir = Vector3.new(cn.dir.x, 0, cn.dir.z)
	-- El pivote va en la base trasera: el fuelle ocupa lo mismo que el cañón nativo (no entra más en el campo).
	local rest = CFrame.lookAt(centre - dir * (size / 2), centre + dir)
	ph(m, S.NodeParts.fixed, Vector3.new(size, 1, size), rest * CFrame.new(0, 0.5, -size / 2), F.rim)
	local fold = size * 0.8
	local len = (size - 0.8) / 3
	for i = 0, 2 do
		ph(
			m,
			"Pliegue" .. i,
			Vector3.new(fold, fold, len - 0.1),
			rest * CFrame.new(0, 1 + fold / 2, -(i + 0.5) * len),
			if i % 2 == 0 then F.body else F.rim
		)
	end
	ph(
		m,
		S.NodeParts.glow,
		Vector3.new(fold * 0.7, fold * 0.7, 0.8),
		rest * CFrame.new(0, 1 + fold / 2, -3 * len - 0.4),
		F.body
	)
	SkinMount.sanitize(m)
	m.Parent = out
	return registerNode(mounted.nodes, m, "Fuelle", cn.id, rest, cfg, true)
end

--[[
	Empareja cada nodo con su sitio y dibuja la maqueta de lo que falte:
	· Playa  → una ola por banda (`Ola_Norte`, `Ola_Sur`). Si la piel trae la cresta pero no la franja de aviso
	  (ninguna pieza `Espuma…`), se le añade la franja: sin ella la señal no se leería con movimiento reducido.
	· Tejado → un fuelle por cañón (`Fuelle_A`, `Fuelle_B`), y solo se oculta el cañón nativo que tiene su fuelle.
	`data` = { bandWidth: number?, wallHeight: number?, cannons: { { id, origin = {x, z}, dir = {x, z} } }? } en el
	espacio local de la arena.
]]
function SkinMount.standIns(mounted, sede: string, data, deps)
	local cfg = deps.Config
	local S = cfg.StadiumSkins
	local P = S.Presentation
	local out = folder(mounted.folder, "Animados")
	local skinned = mounted.stats.source == "malla"
	if sede == "Playa" then
		for i, side in S.NodeSides do
			local sgn = if i == 1 then -1 else 1
			local node = nodeWith(mounted.nodes.Ola, side)
			if not node then
				if skinned then
					warn1(mounted, "falta_nodo:" .. S.AnimatedPrefixes.Ola .. side)
				end
				olaStandIn(mounted, out, side, sgn, data, cfg, false)
			elseif not node.signal then
				warn1(mounted, "nodo_sin_senal:" .. node.inst.Name)
				olaStandIn(mounted, out, side, sgn, data, cfg, true)
			end
		end
	elseif sede == "Tejado" then
		for _, cn in data.cannons or {} do
			local node = nodeWith(mounted.nodes.Fuelle, cn.id)
			if not node then
				if skinned then
					warn1(mounted, "falta_nodo:" .. S.AnimatedPrefixes.Fuelle .. cn.id)
				end
				fuelleStandIn(mounted, out, cn, cfg)
			else
				if not node.signal then
					warn1(mounted, "nodo_sin_senal:" .. node.inst.Name)
				end
				-- El eje del fuelle debe seguir la diagonal de su jugada (si no, se comprimiría hacia otro lado).
				local look = node.rest.LookVector
				local dot = look.X * cn.dir.x + look.Z * cn.dir.z
				if dot < math.cos(math.rad(S.AxisTolerance)) then
					warn1(mounted, "eje_fuelle:" .. node.inst.Name)
				end
			end
		end
		-- Un nodo de la piel que no corresponde a ningún cañón (p. ej. «Fuelle.001»).
		for _, n in mounted.nodes.Fuelle or {} do
			local known = false
			for _, cn in data.cannons or {} do
				known = known or cn.id == n.id
			end
			if not known then
				warn1(mounted, "nodo_sin_sitio:" .. n.inst.Name)
			end
		end
	end
	if #out:GetChildren() == 0 and not mounted.layers.Animados then
		out:Destroy()
	end
	for _, d in mounted.arena:GetDescendants() do
		SkinMount.considerNative(mounted, d, deps) -- ahora que se sabe qué fuelles hay
	end
	-- Reposo: la espuma empieza invisible y el fuelle a su longitud.
	for _, n in mounted.nodes.Ola or {} do
		SkinMount.applyOla(n, 0, 0)
	end
	for _, n in mounted.nodes.Fuelle or {} do
		SkinMount.applyFuelle(n, 1, 0, P.Fuelle.warn)
	end
	return mounted
end

-- Desmonta la piel: restaura las piezas nativas ocultas y destruye todo lo creado. Seguro de llamar dos veces.
function SkinMount.unmount(mounted, cfg)
	if not mounted or mounted.gone then
		return
	end
	mounted.gone = true
	for _, p in mounted.hidden do
		pcall(function()
			p.LocalTransparencyModifier = 0
			if cfg then
				p:SetAttribute(cfg.StadiumSkins.HiddenAttribute, nil)
			end
		end)
	end
	table.clear(mounted.hidden)
	table.clear(mounted.nodes)
	if mounted.folder then
		mounted.folder:Destroy()
	end
end

return SkinMount
