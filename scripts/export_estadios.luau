--[[
	[U-17] Manifiesto de activos y pivotes de las pieles de estadio.
	Uso: lune run scripts/export_estadios.luau   →   docs/estadios/manifiesto.json

	Sale de la Config y del AssetRegistry reales (nada escrito a mano). Todo lo que no se ha podido comprobar en esta
	sesión (sin Studio y sin el paquete ESTADIOS_TRAPOBALL) queda como `null` con su motivo en `pendiente`: no hay IDs
	inventados ni rutas locales presentadas como recursos publicados.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local H = require("../tests/harness")

local Config = H.shared("Config")
local Registry = H.shared("AssetRegistry")
local SS = H.shared("Logic/StadiumSkin")
local StadiumDefinition = H.shared("Logic/StadiumDefinition")

local S = Config.StadiumSkins
local F = Config.Field

local function hex(c): string
	return string.format("#%02X%02X%02X", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

local function sizes(sede: string)
	local out = {}
	local list = { { name = "Base (Roblox hoy)", length = F.Length, width = F.Width } }
	for _, name in F.PlaySizes.Order do
		local z = F.PlaySizes[name]
		table.insert(list, { name = name .. " (vista previa)", length = F.Length * z.scale, width = F.Width * z.scale })
	end
	for _, z in list do
		local plan = SS.layout(z.length, z.width, Config)
		local b = SS.budget(sede, z.length, z.width, Config)
		table.insert(out, {
			cancha = z.name,
			largo = z.length,
			ancho = z.width,
			linea_de_gol_x = z.length / 2,
			sectores_banda = plan.bands.count,
			sectores_fondo = plan.ends.count,
			sectores_casan = plan.exact,
			repeticiones_tela_largo = plan.surface.tilesU,
			repeticiones_tela_ancho = plan.surface.tilesV,
			triangulos = b.triangles,
			triangulos_exactos = b.known,
			presupuesto = b.budget,
			cabe = b.ok,
			motivo = b.reason,
		})
	end
	return out
end

-- Lo que no se ha podido comprobar se escribe así, con todas las letras, para que nadie lo tome por un dato.
local NULL = "PENDIENTE"

local sedes = {}
for _, sede in S.Sedes do
	local reg = Registry.Stadiums[sede]
	local def = Config.Stadiums[sede]
	local models = S.Models[sede]
	local firmas = {}
	for _, st in StadiumDefinition.structures(sede) do
		table.insert(firmas, { pieza = st.kind, x = st.x, z = st.z, radio = st.radius, agarrable = true })
	end
	local elementos = {}
	for _, el in def.elements do
		local e = { tipo = el.kind, periodo_s = el.period, aviso_s = el.warning or 0 }
		if el.kind == "Ola" then
			e.nodos = { S.AnimatedPrefixes.Ola .. "Norte", S.AnimatedPrefixes.Ola .. "Sur" }
			e.banda_studs = el.bandWidth
			e.centro_banda_z = { -(F.Width / 2 - el.bandWidth / 2), F.Width / 2 - el.bandWidth / 2 }
			e.cresta_studs = S.Presentation.Ola.crest
			e.maximo_s = S.Presentation.Ola.rise
			e.asiento_s = S.Presentation.Ola.settle
		elseif el.kind == "Canon" then
			e.nodos = {}
			e.fuelles = {}
			for _, cn in StadiumDefinition.cannons(sede) do
				table.insert(e.nodos, S.AnimatedPrefixes.Fuelle .. cn.id)
				table.insert(e.fuelles, {
					nodo = S.AnimatedPrefixes.Fuelle .. cn.id,
					pivote = { x = cn.origin.x, y = 0, z = cn.origin.z },
					mira_a = { x = cn.target.x, y = 0, z = cn.target.z },
					oculta_nativa = "CanonAire" .. cn.id,
				})
			end
			e.compresion = S.Presentation.Fuelle.compress
			e.expansion = S.Presentation.Fuelle.expand
			e.expansion_s = S.Presentation.Fuelle.expandTime
		elseif el.kind == "Hielo" then
			local c = StadiumDefinition.toLocal(el.center)
			e.nodos = {}
			e.fijo = true
			e.centro = { x = c.x, z = c.z }
			e.radio = el.radius
			e.aro = { pieza = "AroHielo", ancho = S.IceRim.width, color = hex(S.IceRim.color) }
		end
		table.insert(elementos, e)
	end
	sedes[sede] = {
		biblia = reg.bible,
		documento = "TRAPOBALL_Estadios_Modelado_y_Produccion.pdf, " .. reg.doc,
		plantilla = {
			nombre = reg.template,
			ruta_en_el_lugar = string.format(
				"ReplicatedStorage/%s/%s/%s",
				Registry.Root,
				Registry.Folders.Stadiums,
				reg.template
			),
			existe_en_el_lugar = false, -- nadie ha importado nada: Rojo no gestiona TB_Assets
			archivo_origen = reg.source,
			nombre_de_archivo_confirmado = reg.sourceConfirmed,
			sha256 = NULL,
			ids_de_roblox = NULL,
			importado = Registry.isImported(reg.template),
		},
		pivote = {
			descripcion = reg.pivot,
			posicion = { x = 0, y = 0, z = 0 },
			giro_grados = reg.yaw,
			escala_studs_por_unidad = reg.scale,
			marcador_opcional = S.PivotMarker,
			tolerancia_studs = S.FitTolerance,
			ejes_del_archivo = "Blender: +Z arriba, +Y = −Z del campo; en el lugar: Y arriba, Tomate en −X",
		},
		modelo_movil = {
			triangulos = models.Movil.triangles,
			mallas = models.Movil.meshes,
			malla_mayor = models.Movil.maxMesh,
			canales_animados = models.Movil.channels,
			fuente = "documento p. 17 (no se ha vuelto a medir)",
			triangulos_por_capa = NULL,
		},
		modelo_alta = {
			triangulos = models.Alta.triangles,
			mallas = models.Alta.meshes,
			malla_mayor = models.Alta.maxMesh,
			canales_animados = models.Alta.channels,
			uso = "referencia; no se monta en partido",
		},
		capas = S.Layers,
		piezas_firma = firmas,
		elementos = elementos,
		por_cancha = sizes(sede),
		pendiente = reg.pending,
	}
end

local manifest = {
	generado_con = "lune run scripts/export_estadios.luau",
	config = Config.VERSION,
	interruptor = { nombre = S.Switch, por_defecto = Config.LiveOps.Switches[S.Switch].default },
	plantilla_base = {
		tapiz = { largo = S.Template.length, ancho = S.Template.width },
		area = { ancho = F.AreaWidth, fondo = F.AreaDepth },
		pared = F.WallHeight,
		techo = F.CeilingHeight,
		porteria = {
			ancho = F.GoalWidth,
			alto = F.GoalHeight,
			marco = F.GoalDepth,
			red = F.GoalNetDepth,
			poste = F.PostThickness,
		},
		colchonetas = { cantidad = 4, medida = { 9, 1.2, 7 }, centros_x = { -28, 28 }, centros_z = { -18, 18 } },
		modulo_grada = S.ModuleLength,
	},
	jerarquia = string.format("Estadio > Deco > %s > Campo, Metas, Gradas, Telon, Animados", S.Folder),
	prefijos_animados = S.AnimatedPrefixes,
	presupuesto_triangulos = S.TriangleBudget,
	nunca_se_ocultan = S.KeepNative,
	se_ocultan_solo_en_el_cliente = S.HideNative,
	sedes = sedes,
}

-- Muestras de la línea de tiempo y de las poses para comprobar que la vista previa (JS) dibuja lo mismo que Roblox
-- (tools/arte/paridad_sedes.js). Un ciclo de ola (aviso de 3 s) y uno de fuelle (aviso de 2 s), con y sin disparo.
local function samples(node: string, warnFor: number, fires: boolean, static: boolean)
	local tl = SS.newTimeline()
	SS.onWarn(tl, 100, warnFor)
	if fires then
		SS.onFire(tl, 100 + warnFor)
	end
	local settle = SS.settleOf(node, Config)
	local out = {}
	for i = 0, 140 do
		local now = 99.5 + i * 0.05
		local state, u, t = SS.phase(tl, now, settle, Config)
		local a, b
		if node == "Ola" then
			a, b = SS.olaPose(state, u, t, Config, static)
		else
			a, b = SS.fuellePose(state, u, t, Config, static)
		end
		table.insert(out, { now = now, state = state, a = a, b = b })
	end
	return out
end
local flags = {}
for i = 0, 40 do
	table.insert(flags, { now = i * 0.05, angle = SS.banderinAngle(i * 0.05, Config) })
end
local poses = {
	generado_con = "lune run scripts/export_estadios.luau",
	nota = "a/b = cresta (studs) y espuma (0-1) para la ola; longitud (1 = reposo) y brillo (0-1) para el fuelle",
	aviso_en = 100,
	casos = {
		{ nodo = "Ola", aviso_s = 3, dispara = true, quieto = false, muestras = samples("Ola", 3, true, false) },
		{ nodo = "Ola", aviso_s = 3, dispara = false, quieto = false, muestras = samples("Ola", 3, false, false) },
		{ nodo = "Ola", aviso_s = 3, dispara = true, quieto = true, muestras = samples("Ola", 3, true, true) },
		{ nodo = "Fuelle", aviso_s = 2, dispara = true, quieto = false, muestras = samples("Fuelle", 2, true, false) },
		{
			nodo = "Fuelle",
			aviso_s = 2,
			dispara = false,
			quieto = false,
			muestras = samples("Fuelle", 2, false, false),
		},
		{ nodo = "Fuelle", aviso_s = 2, dispara = true, quieto = true, muestras = samples("Fuelle", 2, true, true) },
	},
	banderin = flags,
}
fs.writeFile("docs/estadios/poses_referencia.json", serde.encode("json", poses, false) .. "\n")

fs.writeFile("docs/estadios/manifiesto.json", serde.encode("json", manifest, true) .. "\n")
print("docs/estadios/manifiesto.json · " .. #S.Sedes .. " sedes · Config " .. Config.VERSION)
