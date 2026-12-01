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
	  juego (TB_Grabbable, TB_Floor) y sin scripts. La física, los agarres, las redes, el plano de gol, las consultas
	  del balón y las cuatro colchonetas siguen siendo los del constructor.
	· Las piezas nativas que la piel tapa solo se ocultan EN ESTE CLIENTE (LocalTransparencyModifier) y se
	  restauran al desmontar. Líneas, círculo, colchonetas, límites y marcadores de peligro no se ocultan nunca.
	· Sin servicios de Roblox: se prueba en Lune con Instances reales (tests/specs/u17_estadios.spec.luau).

	SIN VERIFICAR EN STUDIO: no había Studio ni el paquete ESTADIOS_TRAPOBALL al escribirlo.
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

-- Pivote de una pieza: la pieza marcada como pivote, el pivote del modelo o, si no hay, su primera parte.
local function pivotOf(inst: Instance, marker: string?): CFrame
	if marker then
		local m = inst:FindFirstChild(marker, true)
		if m and m:IsA("BasePart") then
			return m.CFrame
		elseif m and m:IsA("Attachment") then
			return m.WorldCFrame
		end
	end
	if inst:IsA("BasePart") then
		return inst.CFrame
	end
	local ok, cf = pcall(function()
		return (inst :: any):GetPivot()
	end)
	if ok and typeof(cf) == "CFrame" then
		return cf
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

-- Extremos de una pieza a lo largo de X y de Z en el espacio de `pivot` (caja alineada con el campo).
local function extents(inst: Instance, pivot: CFrame): (number, number, number, number)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, p in parts(inst) do
		local rel = pivot:ToObjectSpace(p.CFrame)
		local s = p.Size
		local r, u, l = rel.RightVector, rel.UpVector, rel.LookVector
		local ex = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2
		local ez = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
		minX, maxX = math.min(minX, rel.Position.X - ex), math.max(maxX, rel.Position.X + ex)
		minZ, maxZ = math.min(minZ, rel.Position.Z - ez), math.max(maxZ, rel.Position.Z + ez)
	end
	return minX, maxX, minZ, maxZ
end

-- Deja una pieza como decoración pura: anclada, sin colisión, sin contacto, sin consulta y sin datos de juego.
function SkinMount.sanitize(inst: Instance)
	for _, d in inst:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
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
	Mide el tapiz de la plantilla (capa Campo) en el espacio de su pivote. Devuelve
	{ ok, length, width, centerX, centerZ, reason } — `ok` es false si no mide 112 × 64 centrado (± FitTolerance).
	Una plantilla sin capa Campo no se mide (ok = true): solo viste alrededor.
]]
function SkinMount.check(template: Instance, cfg, yaw: number?)
	local S = cfg.StadiumSkins
	local campo = template:FindFirstChild("Campo")
	if not campo then
		return { ok = true, length = 0, width = 0, centerX = 0, centerZ = 0, reason = "" }
	end
	local pivot = pivotOf(template, S.PivotMarker) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	local minX, maxX, minZ, maxZ = extents(campo, pivot)
	if minX == math.huge then
		return { ok = true, length = 0, width = 0, centerX = 0, centerZ = 0, reason = "" }
	end
	local length, width = maxX - minX, maxZ - minZ
	local cx, cz = (maxX + minX) / 2, (maxZ + minZ) / 2
	local tol = S.FitTolerance
	local reason = ""
	if math.abs(length - S.Template.length) > tol or math.abs(width - S.Template.width) > tol then
		reason = "tapiz_fuera_de_medida"
	elseif math.abs(cx) > tol or math.abs(cz) > tol then
		reason = "pivote_descentrado"
	end
	return { ok = reason == "", length = length, width = width, centerX = cx, centerZ = cz, reason = reason }
end

---------------------------------------------------------------------------
-- Nodos animados
---------------------------------------------------------------------------

local function startsWith(s: string, prefix: string): boolean
	return string.sub(s, 1, #prefix) == prefix
end

-- Registra un nodo animado con su pose de reposo (cada fotograma se parte del reposo: no hay deriva).
local function registerNode(nodes, inst: Instance, kind: string, rest: CFrame, cfg, standIn: boolean)
	local NP = cfg.StadiumSkins.NodeParts
	local entry = { inst = inst, kind = kind, rest = rest, parts = {}, standIn = standIn, live = true }
	for _, p in parts(inst) do
		table.insert(entry.parts, {
			part = p,
			rel = rest:ToObjectSpace(p.CFrame),
			size = p.Size,
			color = p.Color,
			transparency = p.Transparency,
			fixed = startsWith(p.Name, NP.fixed),
			foam = startsWith(p.Name, NP.foam),
			glow = startsWith(p.Name, NP.glow),
		})
	end
	nodes[kind] = nodes[kind] or {}
	table.insert(nodes[kind], entry)
	return entry
end

-- Ola: todo el nodo sube `crest` studs (el borde del campo no se mueve) y la espuma cambia de opacidad.
function SkinMount.applyOla(node, crest: number, foam: number)
	local lifted = CFrame.new(0, crest, 0) * node.rest
	for _, e in node.parts do
		if not e.fixed then
			e.part.CFrame = lifted * e.rel
		end
		if e.foam then
			e.part.Transparency = 1 - foam * (1 - e.transparency)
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
-- Montaje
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

-- Coloca un clon de `piece` en la cancha. `rel` = su CFrame en el espacio de la plantilla; `place` = dónde va.
local function placeClone(piece: Instance, piecePivot: CFrame, rel: CFrame, place, origin: CFrame, parent: Instance)
	local clone = piece:Clone()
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
			if p:FindFirstChildWhichIsA("SurfaceAppearance") then
				stretchedUv = true -- malla con UV fija: la puntada se estiraría (hay que usar Texture o MaterialVariant)
			end
		else
			p.CFrame = target * local0
		end
	end
	clone.Parent = parent
	return clone, target, stretchedUv
end

--[[
	Monta la piel de `template` en `arena`.
	  origin  — CFrame del centro del tapiz de la arena (y = 0, Tomate en −X)
	  plan    — StadiumSkin.layout(L, W, cfg)
	  opts    — { lowQuality: boolean?, yaw: number?, scale: number? }
	  deps    — { StadiumSkin, Config }
	Devuelve el montaje o nil y el motivo si la plantilla no cumple el contrato (entonces se usa el camino nativo).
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
	local piel = folder(deco, S.Folder)
	local mounted = {
		arena = arena,
		folder = piel,
		origin = origin,
		plan = plan,
		layers = {} :: { [string]: boolean },
		nodes = {},
		hidden = {} :: { BasePart },
		stats = { source = "maqueta", pieces = 0, copies = 0, warnings = {} :: { string }, reason = "" },
	}
	if not template then
		return mounted
	end

	local yaw = opts.yaw or 0
	local fit = SkinMount.check(template, cfg, yaw)
	mounted.stats.fit = fit
	if not fit.ok then
		mounted.stats.reason = fit.reason
		return mounted
	end

	local source = template
	if opts.scale and opts.scale ~= 1 then
		source = template:Clone()
		pcall(function()
			(source :: any):ScaleTo(opts.scale)
		end)
	end
	local pivot = pivotOf(source, S.PivotMarker) * CFrame.Angles(0, math.rad(yaw), 0)

	for _, ly in S.Layers do
		local layer = source:FindFirstChild(ly.name)
		if layer and SS.layerVisible(ly.name, opts.lowQuality == true, cfg) then
			local out = folder(piel, ly.name)
			local count = 0
			for _, piece in layer:GetChildren() do
				if not (piece:IsA("BasePart") or piece:IsA("Model") or piece:IsA("Folder")) then
					continue
				end
				-- Una pieza tan extensa que llegaría al estadio vecino no se monta (se anota para partirla o cambiarla
				-- por un telón).
				local x0, x1 = extents(piece, pivot)
				if x0 ~= math.huge and math.max(math.abs(x0), math.abs(x1)) > SS.reach(cfg) then
					table.insert(mounted.stats.warnings, "invade_vecina:" .. piece.Name)
					continue
				end
				local piecePivot = pivotOf(piece)
				local rel = pivot:ToObjectSpace(piecePivot)
				local fixed = piece:GetAttribute(S.NoRepeatAttribute) == true
				local places = SS.place(ly.op, rel.Position.X, rel.Position.Z, plan, cfg, fixed)
				for i, place in places do
					local clone, target, stretchedUv = placeClone(piece, piecePivot, rel, place, origin, out)
					SkinMount.sanitize(clone)
					count += 1
					mounted.stats.copies += if i > 1 then 1 else 0
					if stretchedUv then
						table.insert(mounted.stats.warnings, "tela_estirada:" .. piece.Name)
					end
					if ly.name == "Animados" then
						local kind = SS.animatedKind(piece.Name, cfg)
						if kind then
							registerNode(mounted.nodes, clone, kind, target, cfg, false)
						end
					end
				end
			end
			if count > 0 then
				mounted.layers[ly.name] = true
				mounted.stats.pieces += count
			end
		end
	end
	if source ~= template then
		source:Destroy()
	end
	mounted.stats.source = "malla"

	-- Duplicados visibles: solo se cambia la presentación de la pieza nativa, y solo en este cliente.
	local signatures = template:GetAttribute(S.SignatureAttribute) == true
	for _, d in arena:GetDescendants() do
		if d:IsA("BasePart") and not d:IsDescendantOf(piel) then
			if SS.hidesNative(d.Name, mounted.layers, signatures, cfg) then
				SkinMount.hide(mounted, d)
			end
		end
	end
	return mounted
end

-- Oculta una pieza nativa SOLO en este cliente y la apunta para restaurarla al desmontar.
function SkinMount.hide(mounted, part: BasePart)
	if not table.find(mounted.hidden, part) then
		part.LocalTransparencyModifier = 1
		table.insert(mounted.hidden, part)
	end
end

-- Oculta las piezas nativas que ocupan el sitio de un nodo animado presente (p. ej. el cañón bajo el fuelle).
function SkinMount.hideForNodes(mounted, cfg)
	for kind, names in cfg.StadiumSkins.HideForNode do
		if mounted.nodes[kind] and #mounted.nodes[kind] > 0 then
			for _, d in mounted.arena:GetDescendants() do
				if d:IsA("BasePart") and table.find(names, d.Name) and not d:IsDescendantOf(mounted.folder) then
					SkinMount.hide(mounted, d)
				end
			end
		end
	end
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

--[[
	Crea las maquetas que falten para la sede:
	· Playa  → `Ola_Norte` y `Ola_Sur`: franja de espuma y cordón de cresta sobre cada banda de ocho studs.
	· Tejado → `Fuelle_A` y `Fuelle_B`: zócalo fijo, pliegues y boquilla, apuntando a su diana.
	`data` = { bandWidth: number?, cannons: { { id, origin = {x, z}, dir = {x, z} } }? } en el espacio local de la arena.
]]
function SkinMount.standIns(mounted, sede: string, data, cfg)
	local S = cfg.StadiumSkins
	local P = S.Presentation
	local plan, origin = mounted.plan, mounted.origin
	local out = folder(mounted.folder, "Animados")
	if sede == "Playa" and not mounted.nodes.Ola then
		local bw = data.bandWidth or 8
		for _, side in { { "Norte", -1 }, { "Sur", 1 } } do
			local m = Instance.new("Model")
			m.Name = S.AnimatedPrefixes.Ola .. side[1]
			local z = side[2] * (plan.width / 2 - bw / 2)
			local rest = origin * CFrame.new(0, S.Lift.marker, z)
			-- Franja de espuma: marca toda la banda; en reposo no se ve.
			ph(m, S.NodeParts.foam, Vector3.new(plan.length, 0.12, bw), rest, P.Ola.foam, 0.1)
			-- Cordón de la cresta, en el borde interior de la banda (por donde empuja la ola).
			local inner = CFrame.new(0, 0.35, -side[2] * (bw / 2 - 0.6))
			ph(m, S.NodeParts.foam .. "Cordon", Vector3.new(plan.length, 0.7, 1.2), rest * inner, P.Ola.water, 0)
			m.Parent = out
			SkinMount.sanitize(m)
			registerNode(mounted.nodes, m, "Ola", rest, cfg, true)
		end
	elseif sede == "Tejado" and not mounted.nodes.Fuelle then
		local size = P.Fuelle.size
		for _, cn in data.cannons or {} do
			local m = Instance.new("Model")
			m.Name = S.AnimatedPrefixes.Fuelle .. cn.id
			local base = origin * Vector3.new(cn.origin.x, 0, cn.origin.z)
			local rest = CFrame.lookAt(base, base + Vector3.new(cn.dir.x, 0, cn.dir.z))
			-- Zócalo fijo, pliegues (se acortan sobre el eje del nodo) y boquilla hacia la diana.
			ph(m, S.NodeParts.fixed, Vector3.new(size, 1, size), rest * CFrame.new(0, 0.5, 0), P.Fuelle.rim)
			local fold = size * 0.9
			for i = 0, 2 do
				ph(
					m,
					"Pliegue" .. i,
					Vector3.new(fold, fold, size / 3 - 0.1),
					rest * CFrame.new(0, 1 + fold / 2, -(i + 0.5) * size / 3),
					if i % 2 == 0 then P.Fuelle.body else P.Fuelle.rim
				)
			end
			ph(
				m,
				S.NodeParts.glow,
				Vector3.new(fold * 0.7, fold * 0.7, 0.8),
				rest * CFrame.new(0, 1 + fold / 2, -size - 0.4),
				P.Fuelle.body
			)
			m.Parent = out
			SkinMount.sanitize(m)
			registerNode(mounted.nodes, m, "Fuelle", rest, cfg, true)
		end
	end
	SkinMount.hideForNodes(mounted, cfg)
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
function SkinMount.unmount(mounted)
	if not mounted or mounted.gone then
		return
	end
	mounted.gone = true
	for _, p in mounted.hidden do
		pcall(function()
			p.LocalTransparencyModifier = 0
		end)
	end
	table.clear(mounted.hidden)
	table.clear(mounted.nodes)
	if mounted.folder then
		mounted.folder:Destroy()
	end
end

return SkinMount
