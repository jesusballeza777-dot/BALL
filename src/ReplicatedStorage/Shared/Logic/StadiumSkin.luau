--!strict
--[[
	StadiumSkin — reglas PURAS de las pieles de estadio [U-17] («TRAPOBALL · Estadios: modelado y producción»).
	Sin servicios de Roblox: se prueba en Lune (tests/specs/u17_estadios.spec.luau).

	Qué decide:
	· Ejes del archivo (Blender: +Z arriba, +Y = −Z del campo) → espacio local de la cancha (Tomate en −X).
	· Plano de montaje para el tamaño ACTIVO de la cancha: la superficie se estira y la tela se repite (la puntada
	  mide lo mismo), las metas se recolocan con su línea de gol sin cambiar de tamaño, las gradas se repiten por
	  sectores y el telón se aleja.
	· Triángulos de la piel DESPUÉS de repetir módulos, contra el presupuesto.
	· La línea de tiempo del ambiente: aviso → disparo (o aviso que caduca si el servidor no dispara) → reposo, siempre
	  en función de la hora del servidor. Es una función de (marcas de tiempo, ahora): no acumula nada, así que una
	  reconexión o un cambio de arena no pueden dejar restos.
	· Las poses de la ola, del fuelle y del banderín, con su versión sin movimiento (movimiento reducido).

	Qué NO decide: reglas de juego. La ola empuja y el cañón lanza en el servidor (Match.stepHazards) con los datos
	de Config.Stadiums; aquí solo se dibuja.
]]
local StadiumSkin = {}

export type Layout = {
	length: number,
	width: number,
	scaleX: number,
	scaleZ: number,
	shiftX: number,
	shiftZ: number,
	surface: { studsPerTile: number, tilesU: number, tilesV: number },
	bands: { count: number, pitch: number, stretch: number, offsets: { number } },
	ends: { count: number, pitch: number, stretch: number, offsets: { number } },
	exact: boolean,
}

-- fromA / fromB: la pose que había en el instante del disparo (cresta y espuma, o longitud y brillo): el disparo
-- arranca desde ella, así que un disparo que llega tarde o un aviso recortado no dan saltos.
export type Timeline = { warnAt: number, warnFor: number, fireAt: number, fromA: number?, fromB: number? }

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function smooth(x: number): number
	local t = clamp01(x)
	return t * t * (3 - 2 * t)
end

local function easeOut(x: number): number
	local t = 1 - clamp01(x)
	return 1 - t * t
end

---------------------------------------------------------------------------
-- Ejes y tamaños
---------------------------------------------------------------------------

-- Punto del archivo (Blender: X a lo largo, Y hacia el fondo, Z arriba) → espacio local de la cancha (Y arriba).
function StadiumSkin.fromFile(x: number, y: number, z: number): (number, number, number)
	return x, z, -y
end

-- Inversa: espacio local de la cancha → archivo.
function StadiumSkin.toFile(x: number, y: number, z: number): (number, number, number)
	return x, -z, y
end

function StadiumSkin.hasSkin(sede: string, cfg): boolean
	return table.find(cfg.StadiumSkins.Sedes, sede) ~= nil
end

-- Tamaño activo de la cancha: los atributos que publica la arena o, si faltan, el campo base de la Config.
function StadiumSkin.fieldSize(attrLength: any, attrWidth: any, cfg): (number, number)
	local L = if type(attrLength) == "number" and attrLength > 0 then attrLength else cfg.Field.Length
	local W = if type(attrWidth) == "number" and attrWidth > 0 then attrWidth else cfg.Field.Width
	return L, W
end

-- Repite un tramo de longitud `module` hasta cubrir `target`. Devuelve cuántas copias, cada cuánto y cuánto hay
-- que estirar cada copia para que casen sin hueco (1 = casan justas).
function StadiumSkin.repeatCount(target: number, module: number): (number, number, number)
	local count = math.max(1, math.floor(target / module + 0.5))
	local pitch = target / count
	return count, pitch, pitch / module
end

local function offsets(count: number, pitch: number): { number }
	local out = {}
	for i = 1, count do
		table.insert(out, (i - (count + 1) / 2) * pitch)
	end
	return out
end

-- Plano de montaje para una cancha de L × W.
function StadiumSkin.layout(L: number, W: number, cfg): Layout
	local S = cfg.StadiumSkins
	local L0, W0 = S.Template.length, S.Template.width
	local bc, bp, bs = StadiumSkin.repeatCount(L, L0)
	local ec, ep, es = StadiumSkin.repeatCount(W, W0)
	return {
		length = L,
		width = W,
		scaleX = L / L0,
		scaleZ = W / W0,
		shiftX = (L - L0) / 2,
		shiftZ = (W - W0) / 2,
		-- La tela no se estira: se repite cada `studsPerTile`, así que la puntada mide lo mismo en cualquier cancha.
		surface = { studsPerTile = S.StitchTile, tilesU = L / S.StitchTile, tilesV = W / S.StitchTile },
		bands = { count = bc, pitch = bp, stretch = bs, offsets = offsets(bc, bp) }, -- a lo largo de X
		ends = { count = ec, pitch = ep, stretch = es, offsets = offsets(ec, ep) }, -- a lo largo de Z
		exact = math.abs(bs - 1) <= S.EndGap and math.abs(es - 1) <= S.EndGap,
	}
end

-- Sector de una pieza según su posición en la plantilla: "campo", "banda", "fondo" o "esquina".
function StadiumSkin.sector(x: number, z: number, cfg): string
	local T = cfg.StadiumSkins.Template
	-- Una pieza con el pivote justo en el borde ya es de fuera (va con su banda o con su fondo).
	local outX, outZ = math.abs(x) >= T.length / 2 - 1e-6, math.abs(z) >= T.width / 2 - 1e-6
	if outX and outZ then
		return "esquina"
	elseif outX then
		return "fondo"
	elseif outZ then
		return "banda"
	end
	return "campo"
end

local function sign(v: number): number
	return if v < 0 then -1 else 1
end

--[[
	Dónde va una pieza de la plantilla en la cancha activa. `op` es la operación de su capa (Config.StadiumSkins.Layers)
	y (x, z) su posición en la plantilla. Devuelve la lista de colocaciones:
	  { x, z, scaleX, scaleZ } — posición local y cuánto se estira la pieza (1 = no cambia de tamaño).
	`fixed` = la pieza no se repite (atributo `NoRepetir` de la plantilla): solo se aleja con su lado.
]]
function StadiumSkin.place(op: string, x: number, z: number, plan: Layout, cfg, fixed: boolean?)
	if op == "estirar" then
		return { { x = x * plan.scaleX, z = z * plan.scaleZ, scaleX = plan.scaleX, scaleZ = plan.scaleZ } }
	elseif op == "recolocar" then
		-- Las metas viajan con su línea de gol. Ni se estiran ni se abren: portería 40 × 21, marco 6 y red 9.
		return { { x = x + sign(x) * plan.shiftX, z = z, scaleX = 1, scaleZ = 1 } }
	elseif op == "alejar" then
		local sec = StadiumSkin.sector(x, z, cfg)
		local dx = if sec == "fondo" or sec == "esquina" then sign(x) * plan.shiftX else x * (plan.scaleX - 1)
		local dz = if sec == "banda" or sec == "esquina" then sign(z) * plan.shiftZ else z * (plan.scaleZ - 1)
		return { { x = x + dx, z = z + dz, scaleX = 1, scaleZ = 1 } }
	elseif op == "anclar" then
		-- Sigue al punto del campo al que pertenece: lo de dentro escala con el campo; lo de fuera, con su borde.
		local sec = StadiumSkin.sector(x, z, cfg)
		local ax = if sec == "fondo" or sec == "esquina" then x + sign(x) * plan.shiftX else x * plan.scaleX
		local az = if sec == "banda" or sec == "esquina" then z + sign(z) * plan.shiftZ else z * plan.scaleZ
		return { { x = ax, z = az, scaleX = 1, scaleZ = 1 } }
	end
	-- "repetir": gradas por sectores.
	local sec = StadiumSkin.sector(x, z, cfg)
	local out = {}
	if sec == "banda" and not fixed then
		for _, off in plan.bands.offsets do
			table.insert(out, {
				x = x * plan.bands.stretch + off,
				z = z + sign(z) * plan.shiftZ,
				scaleX = plan.bands.stretch,
				scaleZ = 1,
			})
		end
	elseif sec == "fondo" and not fixed then
		for _, off in plan.ends.offsets do
			table.insert(out, {
				x = x + sign(x) * plan.shiftX,
				z = z * plan.ends.stretch + off,
				scaleX = 1,
				scaleZ = plan.ends.stretch,
			})
		end
	else
		local dx = if sec == "fondo" or sec == "esquina" then sign(x) * plan.shiftX else 0
		local dz = if sec == "banda" or sec == "esquina" then sign(z) * plan.shiftZ else 0
		table.insert(out, { x = x + dx, z = z + dz, scaleX = 1, scaleZ = 1 })
	end
	return out
end

--[[
	Dónde va un nodo animado. La ola pertenece a su banda: conserva su distancia a la línea de banda (no se escala
	hacia el centro) y se repite por sectores a lo largo, como la grada. El resto sigue a su punto ("anclar").
]]
function StadiumSkin.placeNode(kind: string, x: number, z: number, plan: Layout, cfg)
	if kind ~= "Ola" then
		return StadiumSkin.place("anclar", x, z, plan, cfg)
	end
	local T = cfg.StadiumSkins.Template
	local edge = sign(z) * (plan.width / 2 - (T.width / 2 - math.abs(z)))
	local out = {}
	for _, off in plan.bands.offsets do
		table.insert(out, { x = x * plan.bands.stretch + off, z = edge, scaleX = plan.bands.stretch, scaleZ = 1 })
	end
	return out
end

-- Banda a la que pertenece un punto: "Norte" (z negativa) o "Sur" (Config.StadiumSkins.NodeSides).
function StadiumSkin.sideOf(z: number, cfg): string
	local sides = cfg.StadiumSkins.NodeSides
	return if z < 0 then sides[1] else sides[2]
end

--[[
	Triángulos de la piel de una sede después de repetir módulos, contra el presupuesto.
	`model` = fila de Config.StadiumSkins.Models[sede][tier]: { triangles, layers? }.
	Con `layers` ({ Campo, Metas, Telon, Animados, GradasBanda, GradasFondo, GradasFijas }) el recuento es exacto.
	Sin él (pendiente de mediciones.json) solo es exacto si nada se repite; si algo se repite se da la COTA SUPERIOR
	(todo el modelo repetido) y `known = false`.
]]
function StadiumSkin.triangles(model, plan: Layout): (number, boolean)
	local kb, ke = plan.bands.count, plan.ends.count
	local ly = model.layers
	if ly then
		local fixed = (ly.Campo or 0) + (ly.Metas or 0) + (ly.Telon or 0) + (ly.Animados or 0) + (ly.GradasFijas or 0)
		return fixed + (ly.GradasBanda or 0) * kb + (ly.GradasFondo or 0) * ke, true
	end
	if kb == 1 and ke == 1 then
		return model.triangles, true
	end
	return model.triangles * math.max(kb, ke), false
end

function StadiumSkin.budget(sede: string, L: number, W: number, cfg)
	local S = cfg.StadiumSkins
	local models = S.Models[sede]
	local model = models and models[S.Tier]
	if not model then
		return { ok = false, known = false, triangles = 0, budget = S.TriangleBudget, reason = "sin_medidas" }
	end
	local plan = StadiumSkin.layout(L, W, cfg)
	local tris, known = StadiumSkin.triangles(model, plan)
	return {
		ok = tris <= S.TriangleBudget,
		known = known,
		triangles = tris,
		budget = S.TriangleBudget,
		reason = if tris <= S.TriangleBudget then "" elseif known then "excede" else "cota_superior_excede",
	}
end

-- Hasta dónde puede llegar una pieza YA COLOCADA a lo largo de X sin invadir el estadio vecino.
function StadiumSkin.reach(cfg): number
	return cfg.Field.ArenaSpacing / 2 - cfg.StadiumSkins.NeighbourMargin
end

-- Cuántas mallas puede traer la plantilla de una sede antes de sospechar que se importó el GLB de referencia.
function StadiumSkin.meshLimit(sede: string, cfg): number
	local S = cfg.StadiumSkins
	local models = S.Models[sede]
	local model = models and models[S.Tier]
	return if model then math.floor(model.meshes * S.MeshSlack) else 0
end

-- Contraste (WCAG) entre dos colores y mezcla de una señal semitransparente sobre su fondo.
local function linear(c: number): number
	return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end

function StadiumSkin.luminance(c: Color3): number
	return 0.2126 * linear(c.R) + 0.7152 * linear(c.G) + 0.0722 * linear(c.B)
end

function StadiumSkin.contrast(a: Color3, b: Color3): number
	local la, lb = StadiumSkin.luminance(a), StadiumSkin.luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

function StadiumSkin.blend(signal: Color3, background: Color3, opacity: number): Color3
	return background:Lerp(signal, math.clamp(opacity, 0, 1))
end

-- Operación de una capa por su nombre (nil si la capa no existe en el contrato).
function StadiumSkin.layerOp(name: string, cfg): string?
	for _, ly in cfg.StadiumSkins.Layers do
		if ly.name == name then
			return ly.op
		end
	end
	return nil
end

-- ¿Se monta esta capa con esta calidad? En calidad baja se deja fuera el telón lejano.
function StadiumSkin.layerVisible(name: string, lowQuality: boolean, cfg): boolean
	if lowQuality and table.find(cfg.StadiumSkins.LowQualitySkip, name) then
		return false
	end
	return true
end

--[[
	¿Se oculta (solo en el cliente) esta pieza nativa cuando la piel trae las capas `layers` (conjunto por nombre)?
	`signatures` = la plantilla lleva el atributo OcultaFirmas. Nunca se oculta nada de KeepNative.
]]
function StadiumSkin.hidesNative(partName: string, layers: { [string]: boolean }, signatures: boolean, cfg): boolean
	local S = cfg.StadiumSkins
	if table.find(S.KeepNative, partName) then
		return false
	end
	for _, prefix in S.KeepNativePrefix do
		if string.sub(partName, 1, #prefix) == prefix then
			return false
		end
	end
	for layer, names in S.HideNative do
		if layers[layer] and table.find(names, partName) then
			return true
		end
	end
	if signatures and table.find(S.Signature, partName) then
		return true
	end
	return false
end

-- Tipo de nodo animado por su prefijo ("Ola", "Fuelle", "Banderin") o nil.
function StadiumSkin.animatedKind(nodeName: string, cfg): string?
	for kind, prefix in cfg.StadiumSkins.AnimatedPrefixes do
		if string.sub(nodeName, 1, #prefix) == prefix then
			return kind
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Línea de tiempo del ambiente (hora del servidor)
---------------------------------------------------------------------------

-- Qué nodos animados mueve cada peligro del servidor.
StadiumSkin.HazardNode = { Ola = "Ola", Canon = "Fuelle" }

function StadiumSkin.newTimeline(): Timeline
	return { warnAt = -math.huge, warnFor = 0, fireAt = -math.huge }
end

-- Aviso del servidor. `at` = hora del servidor del aviso (si el evento no la trae, la de llegada).
-- Repetir el mismo aviso (reconexión, atributo + evento) no cambia nada.
function StadiumSkin.onWarn(tl: Timeline, at: number, inSeconds: number)
	if at > tl.warnAt then
		tl.warnAt = at
		tl.warnFor = math.max(inSeconds, 0)
	end
end

--[[
	Disparo autorizado por el servidor. Con `cfg` y `node` ("Ola" o "Fuelle") se apunta la pose que había en ese
	instante (la del aviso, a medias o ya caducado): el disparo arranca desde ella y no hay saltos aunque llegue
	tarde o el aviso fuera corto. Sin ellos, el disparo parte de la pose del aviso completo.
]]
function StadiumSkin.onFire(tl: Timeline, at: number, cfg: any?, node: string?)
	if at <= tl.fireAt then
		return
	end
	tl.fromA, tl.fromB = nil, nil
	if cfg and node then
		local state, u, t = StadiumSkin.phase(tl, at, StadiumSkin.settleOf(node, cfg), cfg)
		if state == "disparo" then
			state, u, t = "reposo", 0, 0 -- el disparo anterior aún se asentaba: se parte del reposo
		end
		if node == "Fuelle" then
			tl.fromA, tl.fromB = StadiumSkin.fuellePose(state, u, t, cfg, false)
		else
			tl.fromA, tl.fromB = StadiumSkin.olaPose(state, u, t, cfg, false)
		end
	end
	tl.fireAt = at
end

-- Línea de tiempo a partir de los atributos de la arena (jugador que entra tarde o se reconecta).
function StadiumSkin.fromAttributes(warnAt: any, warnFor: any, fireAt: any, cfg: any?, node: string?): Timeline
	local tl = StadiumSkin.newTimeline()
	if type(warnAt) == "number" and warnAt > 0 then
		StadiumSkin.onWarn(tl, warnAt, if type(warnFor) == "number" then warnFor else 0)
	end
	if type(fireAt) == "number" and fireAt > 0 then
		if type(warnAt) == "number" and warnAt > fireAt then
			-- El aviso es del ciclo siguiente: el disparo guardado es viejo y no tiene pose de partida que calcular.
			tl.fireAt = fireAt
		else
			StadiumSkin.onFire(tl, fireAt, cfg, node)
		end
	end
	return tl
end

--[[
	Fase en el instante `now` (hora del servidor). `settle` = cuánto dura la animación del disparo.
	Devuelve estado, u y t:
	  "reposo"  → nada que mostrar
	  "aviso"   → u = 0…1 (avance del aviso), t = segundos desde el aviso
	  "caduca"  → el servidor no disparó (interruptor apagado): u = 1…0 mientras la señal se retira
	  "disparo" → t = segundos desde el disparo, u = t / settle
]]
function StadiumSkin.phase(tl: Timeline, now: number, settle: number, cfg): (string, number, number)
	local P = cfg.StadiumSkins.Presentation
	local fired = tl.fireAt >= tl.warnAt -- el disparo conocido es el de este aviso (o no hubo aviso)
	if fired and now >= tl.fireAt then
		local t = now - tl.fireAt
		if t <= settle then
			return "disparo", t / settle, t
		end
		return "reposo", 0, 0
	end
	if now >= tl.warnAt and tl.warnAt > -math.huge then
		local t = now - tl.warnAt
		local u = if tl.warnFor > 0 then clamp01(t / tl.warnFor) else 1
		if fired then
			return "aviso", u, t -- el disparo ya está fechado: el aviso dura hasta él
		end
		local limit = tl.warnFor + P.ExpireGrace
		if t <= limit then
			return "aviso", u, t
		elseif t <= limit + P.FadeOut then
			return "caduca", 1 - (t - limit) / P.FadeOut, t
		end
	end
	return "reposo", 0, 0
end

---------------------------------------------------------------------------
-- Poses
---------------------------------------------------------------------------

-- Ola de Playa: altura de la cresta (studs) y opacidad de la espuma (0…1), iguales en las dos bandas.
-- fromA / fromB = cresta y espuma en el instante del disparo (Timeline); sin ellas, las del aviso completo.
function StadiumSkin.olaPose(
	state: string,
	u: number,
	t: number,
	cfg,
	static: boolean?,
	fromA: number?,
	fromB: number?
): (number, number)
	local P = cfg.StadiumSkins.Presentation
	local O = P.Ola
	if state == "reposo" then
		return 0, 0
	end
	if static then
		-- Sin movimiento: la banda se marca con una franja fija y contrastada.
		if state == "disparo" then
			return 0, if t <= P.Static.hold then P.Static.fireOpacity else 0
		end
		return 0, P.Static.warnOpacity * (if state == "caduca" then u else 1)
	end
	local swell = O.crest * O.warnSwell
	if state == "aviso" then
		return swell * smooth(u), 0.25 + 0.5 * u
	elseif state == "caduca" then
		return swell * u, 0.75 * u
	end
	-- Disparo: sube hasta el máximo a `rise` y se asienta, suave, a `settle`.
	if t <= O.rise then
		local c0, f0 = fromA or swell, fromB or 0.75
		return c0 + (O.crest - c0) * easeOut(t / O.rise), f0 + (1 - f0) * easeOut(t / O.rise)
	end
	local k = 1 - smooth((t - O.rise) / (O.settle - O.rise))
	return O.crest * k, k
end

-- Fuelle del Tejado: longitud (1 = reposo) y brillo de la boquilla (0…1). Los dos fuelles comparten pose.
-- fromA = longitud en el instante del disparo (Timeline); sin ella, la del aviso completo (78 %).
function StadiumSkin.fuellePose(
	state: string,
	u: number,
	t: number,
	cfg,
	static: boolean?,
	fromA: number?,
	_fromB: number?
): (number, number)
	local P = cfg.StadiumSkins.Presentation
	local F = P.Fuelle
	if state == "reposo" then
		return 1, 0
	end
	if static then
		if state == "disparo" then
			return 1, if t <= P.Static.hold then P.Static.fireOpacity else 0
		end
		return 1, P.Static.warnOpacity * (if state == "caduca" then u else 1)
	end
	if state == "aviso" then
		return 1 - (1 - F.compress) * smooth(u), u
	elseif state == "caduca" then
		return 1 - (1 - F.compress) * u, u
	end
	if t <= F.expandTime then
		local s0 = fromA or F.compress
		return s0 + (F.expand - s0) * (t / F.expandTime), 1
	end
	local k = smooth((t - F.expandTime) / (F.settle - F.expandTime))
	return F.expand + (1 - F.expand) * k, 1 - k
end

-- Banderín de esquina: ángulo en grados en el instante `now` (bucle de 2 s: +6,3° a 0,5 s y −5,2° a 1,5 s).
function StadiumSkin.banderinAngle(now: number, cfg, static: boolean?): number
	if static then
		return 0
	end
	local B = cfg.StadiumSkins.Presentation.Banderin
	local half = B.period / 2
	local t = now % B.period
	if t < half then
		return B.forward * math.sin(math.pi * t / half)
	end
	return -B.back * math.sin(math.pi * (t - half) / half)
end

-- Duración de la animación del disparo de cada tipo de nodo.
function StadiumSkin.settleOf(node: string, cfg): number
	local P = cfg.StadiumSkins.Presentation
	return if node == "Fuelle" then P.Fuelle.settle else P.Ola.settle
end

return StadiumSkin
