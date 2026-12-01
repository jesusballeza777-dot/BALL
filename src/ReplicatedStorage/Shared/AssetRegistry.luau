--!strict
--[[
	AssetRegistry — registro de activos de arte importados [U-14] (Biblia «Master Visual & 4D Production»).

	Qué es: la tabla de equivalencias entre la Biblia 4D (P-xx, EL-xx, B-xx, S-xx) y las claves del proyecto
	(M-xx, VR-xx, CJ-xx, BL-xx, estadios), y el sitio donde se anota CADA recurso importado de verdad.

	Qué NO es: una lista de IDs. Aquí no hay ningún `rbxassetid` inventado. Un activo solo existe para el juego
	cuando alguien lo ha importado en Studio (3D Importer) y lo ha dejado en
	`ReplicatedStorage/TB_Assets/<carpeta>/<plantilla>`; el renderizador mira si la plantilla está y, si no,
	dibuja la maqueta procedural (PH_). `Imported` se rellena a mano tras cada importación, con la fecha y
	los IDs que devuelva Studio (procedimiento: docs/arte/IMPORTAR_EN_STUDIO.md).

	Rojo no gestiona `TB_Assets`: vive en el lugar de Studio y los proyectos la conservan con
	`$ignoreUnknownInstances` (default.project.json, lobby.project.json, match.project.json).
]]
local AssetRegistry = {}

-- Carpeta raíz en ReplicatedStorage y subcarpetas (se crean en Studio al importar).
AssetRegistry.Root = "TB_Assets"
AssetRegistry.Folders = { Molds = "Moldes", Balls = "Balones", Stadiums = "Estadios", Anims = "Animaciones" }

-- Sufijos de las plantillas: una por equipo (los GLB de `_equipos` del paquete) y, opcional, su LOD de móvil.
AssetRegistry.TeamSuffix = { A = "Tomate", B = "Cielo" }
AssetRegistry.LodSuffix = "LOD"

--[[
	Moldes. `bible` = código de la Biblia 4D; `page` = página del retrato en el PDF.
	`bind`: cómo se monta la malla sobre el rig — "segmentos" (piezas rígidas soldadas a cada parte del rig,
	primer lote) o "huesos" (malla con piel; los Bone siguen a las partes del rig).
	`frontYaw`: giro en grados para que el frente de la malla mire a −Z (se confirma al importar; en Blender
	el frente es −Y). `scale`: studs por unidad del archivo (1 unidad = 1 stud según la Biblia; se calibra
	con la regla de 6 studs al importar).
]]
local function mold(bible: string, name: string, page: number)
	return { bible = bible, bibleName = name, page = page, bind = "segmentos", frontYaw = 0, scale = 1 }
end
AssetRegistry.Molds = {
	M00 = mold("P-00", "Blandito", 4),
	M01 = mold("P-01", "Osito", 11),
	M02 = mold("P-02", "Pandi", 17),
	M03 = mold("P-03", "Conejo", 23),
	M04 = mold("P-05", "Gato", 35), -- ojo: en la Biblia 4D el gato es P-05 y el lobo P-04
	M05 = mold("P-04", "Lobo", 29),
	M06 = mold("P-06", "Ajoli", 41),
	M07 = mold("P-07", "Tortu", 47),
	M08 = mold("P-08", "Pingo", 53),
	M09 = mold("P-09", "Reno", 59),
	M10 = mold("P-10", "Roboto", 65),
	M11 = mold("P-15", "Dragón", 95),
	M12 = mold("P-14", "Alien", 89),
	CJ01 = mold("P-11", "Pirata", 71), -- conjuntos sobre el M-00
	CJ02 = mold("P-12", "Ninja", 77),
	CJ03 = mold("P-13", "Payaso", 83),
	VR01 = mold("EL-01", "Oso Élite", 101), -- variantes élite
	VR02 = mold("EL-02", "Lobo Élite", 104),
}

-- Candidatos NUEVOS de la Biblia 4D: clave explícita, sin tocar inventarios ni el catálogo hasta que el
-- propietario los apruebe (no están en Config.Molds.Order).
AssetRegistry.Candidates = {
	Molds = { VR03 = { bible = "EL-03", bibleName = "Dragón Élite", page = 107, base = "M11", status = "candidato" } },
	Balls = { BL05 = { bible = "B-03", bibleName = "Galáctico", page = 116, status = "candidato" } },
}

-- Balones: una sola piel acordada por el servidor sobre el balón compartido de 8 studs (sin colisión, sin
-- consulta, sin contacto y sin masa: la física es la del balón del partido).
AssetRegistry.Balls = {
	BL01 = { bible = "B-01", bibleName = "Clásico", page = 110 },
	BL02 = { bible = "B-02", bibleName = "Eléctrico", page = 113 },
	BL03 = { bible = "B-05", bibleName = "Dracónico", page = 122 },
	BL04 = { bible = "B-04", bibleName = "Élite", page = 119 },
}

--[[
	Estadios [U-17] («TRAPOBALL · Estadios: modelado y producción», 22 pp.). Decoración modular fuera de juego: el
	constructor (ArenaBuilder) y las coordenadas vigentes mandan; la piel solo viste.
	`bible`/`page` = Biblia 4D; `doc` = páginas del documento de estadios; `template` = nombre de la plantilla en
	`ReplicatedStorage/TB_Assets/Estadios` (la deja ahí quien importa el GLB móvil en Studio); `source` = archivo del
	paquete ESTADIOS_TRAPOBALL del que sale. `sourceConfirmed` es false cuando el nombre del archivo NO aparece en el
	documento y se ha puesto por analogía con el de Playa.
	`yaw` y `scale` corrigen el giro y la unidad del archivo si al importar no salen como dice el documento.
	`pending` = lo que falta para dar la sede por integrada. Nada de esto es un recurso publicado: no hay IDs.
]]
local function stadium(bible: string, page: number, doc: string, sede: string, confirmed: boolean)
	return {
		bible = bible,
		page = page,
		doc = doc,
		template = sede .. "_Movil",
		reference = sede .. "_Alta", -- GLB de referencia: no se monta en partido
		source = sede .. "_Movil.glb",
		sourceConfirmed = confirmed,
		pivot = "centro del tapiz, y = 0; Tomate en −X", -- [doc p. 3 y 18]
		yaw = 0, -- giro en grados para que la meta de Tomate quede en −X (se confirma al importar)
		scale = 1, -- studs por unidad del archivo (se calibra con el tapiz de 112 studs)
		pending = {
			"paquete ESTADIOS_TRAPOBALL (no estaba en la sesión)",
			"importar el GLB móvil en una copia de Studio (3D Importer) y dejar la plantilla en TB_Assets/Estadios",
			"sha256 y triángulos por capa de Produccion/mediciones.json",
			"anclajes de Produccion/anclajes.json",
			"IDs de malla y de textura que devuelva Studio al importar",
		},
	}
end
AssetRegistry.Stadiums = {
	Playa = stadium("S-01", 125, "pp. 4–7", "Playa", true), -- «Playa_Movil.glb» se nombra en el encargo (p. 20)
	Nieve = stadium("S-02", 129, "pp. 8–11", "Nieve", false),
	Tejado = stadium("S-03", 133, "pp. 12–15", "Tejado", false),
}

-- Nombre de la plantilla de la piel de una sede ("" si la sede no tiene piel registrada).
function AssetRegistry.stadiumTemplate(sede: string): string
	local e = (AssetRegistry.Stadiums :: any)[sede]
	return if e then e.template else ""
end

--[[
	Activos importados de verdad. Vacío mientras nadie importe: NO escribir aquí nada que no exista.
	Formato de cada entrada (clave = nombre de la plantilla, p. ej. "M00_Tomate"):
	  { importedAt = "AAAA-MM-DD", by = "quién", source = "ruta dentro del ZIP", sha256 = "…",
	    assetIds = { malla = "rbxassetid://…", color = "…", normal = "…", rugosidad = "…" }, notes = "…" }
]]
AssetRegistry.Imported = {} :: { [string]: any }

-- Nombre de la plantilla de un molde para un equipo ("" = sin equipo) y, si se pide, su LOD de móvil.
function AssetRegistry.moldTemplate(moldId: string, team: string?, lod: boolean?): string
	local name = moldId
	local suffix = team and AssetRegistry.TeamSuffix[team]
	if suffix then
		name ..= "_" .. suffix
	end
	if lod then
		name ..= "_" .. AssetRegistry.LodSuffix
	end
	return name
end

-- Plantillas a probar, de la más específica a la más general (equipo + LOD → equipo → neutra).
function AssetRegistry.moldCandidates(moldId: string, team: string?, lod: boolean?): { string }
	local out = {}
	local function add(n: string)
		if not table.find(out, n) then
			table.insert(out, n)
		end
	end
	if lod then
		add(AssetRegistry.moldTemplate(moldId, team, true))
	end
	add(AssetRegistry.moldTemplate(moldId, team, false))
	if lod then
		add(AssetRegistry.moldTemplate(moldId, nil, true))
	end
	add(AssetRegistry.moldTemplate(moldId, nil, false))
	return out
end

function AssetRegistry.isImported(templateName: string): boolean
	return AssetRegistry.Imported[templateName] ~= nil
end

return AssetRegistry
