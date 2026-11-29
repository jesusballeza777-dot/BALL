--[[
	CatalogDefinitions — Catálogo cosmético como datos (DOC 12 §12.10 Vol. I; §12.15–12.20 y DOC 07 §7.12 Vol. II).

	Catálogo inicial: 105 elementos sueltos (E-10): 47 se consiguen jugando (44,8 %), 52 con Robux,
	4 en la pista premium del pase y 2 en el kit de club. Las recompensas del pase T1 que no estaban en
	el catálogo inicial son elementos NUEVOS de la Temporada 1 (`initial = false`).
	Los precios de las filas son PRECIOS DE REFERENCIA (DOC 07 §7.10): la interfaz nunca los muestra;
	pide el precio real a Roblox al mostrarlo (§7.13).

	Común a todo el catálogo: compatible con la malla base del Blandito. Impacto deportivo: NINGUNO.
	Sin masa ni colisión y con los mismos tiempos para todos (DOC 12 §12.10, §12.13, QA-05).
	Exclusividad: P = permanente, T = temporada, L = logro, E = evento.

	Las filas reproducen las tablas del documento tal cual (nombre, rareza, diseño, obtención, excl.)
	y `parseAcquisition` convierte el texto "Obtención/Precio" en reglas estructuradas.
	Esquema de cada elemento (DOC 12 §12.12):
	  {itemId, slot, rarity, assetRefs, animDuration, acquisition, exclusivity, season}
	Ampliación: añadir un artículo = una fila de datos más un recurso (DOC 12 §12.12).
]]

local Catalog = {}

local RARITY = {
	["Común"] = "Comun",
	["Poco común"] = "PocoComun",
	["Raro"] = "Raro",
	["Épico"] = "Epico",
	["Legendario"] = "Legendario",
	["Ed. especial"] = "EdicionEspecial",
}

Catalog.RarityOrder = { "Comun", "PocoComun", "Raro", "Epico", "Legendario", "EdicionEspecial" }
Catalog.RarityLabels = {
	Comun = "Común",
	PocoComun = "Poco común",
	Raro = "Raro",
	Epico = "Épico",
	Legendario = "Legendario",
	EdicionEspecial = "Edición especial",
}
-- DOC 12 §12.4: la rareza refleja elaboración visual.
Catalog.RarityMeaning = {
	Comun = "Recolor con patrón",
	PocoComun = "Tela nueva",
	Raro = "Detalle 3D",
	Epico = "Con animación",
	Legendario = "Animación, efecto y sonido",
	EdicionEspecial = "Solo se gana y nunca se vende",
}
-- [Vol. III §3.24 / D-60] Colores de rareza fijos, reservados a marcos, etiquetas y bordes de tarjeta.
Catalog.RarityColors = {
	Comun = Color3.fromRGB(154, 147, 138), -- #9A938A
	PocoComun = Color3.fromRGB(59, 154, 94), -- #3B9A5E
	Raro = Color3.fromRGB(47, 143, 224), -- #2F8FE0
	Epico = Color3.fromRGB(123, 75, 183), -- #7B4BB7
	Legendario = Color3.fromRGB(227, 155, 28), -- #E39B1C
	EdicionEspecial = Color3.fromRGB(200, 50, 58), -- #C8323A
}

-- Ranuras (DOC 12 §12.2) + subranuras documentadas en DOC11_PENDIENTES (patron, rostro_acc).
Catalog.Slots = {
	"cuerpo",
	"patron",
	"rostro",
	"rostro_acc",
	"cabeza",
	"cuello",
	"espalda",
	"munecas",
	"cintura",
	"efecto",
	"entrada",
	"presentacion",
	"pose",
	"celebracion",
	"gesto",
	"victoria",
	"derrota",
}
Catalog.AccessorySlots = { "cabeza", "cuello", "espalda", "munecas", "cintura", "rostro_acc" }
Catalog.AnimationSlots = { "entrada", "presentacion", "pose", "celebracion", "gesto", "victoria", "derrota" }

-- Logros con nombre (texto de "Obtención" que no es nivel/precio/partidos).
local ACHIEVEMENTS = {
	["Top Seda"] = "division_Seda",
	["Top Terciopelo"] = "division_Terciopelo",
	["Cadena Bronce"] = "tecnica_Cadena_Bronce",
	["Catapulta Plata"] = "tecnica_Catapulta_Plata",
	["Ganar un torneo"] = "torneo",
	["Capitán 4 semanas"] = "capitan_4_semanas",
	["Club en el top 10"] = "club_top10",
	["Primer Trapogol"] = "primer_trapogol",
	["Ganar una remontada"] = "remontada",
	["10 partidos sin faltas"] = "sin_faltas_10",
	["Club campeón"] = "club_campeon",
}
Catalog.AchievementLabels = {
	division_Seda = "Llegar a Seda",
	division_Terciopelo = "Llegar a Terciopelo",
	tecnica_Cadena_Bronce = "Cadena en Bronce",
	tecnica_Catapulta_Plata = "Catapulta en Plata",
	torneo = "Ganar un torneo",
	capitan_4_semanas = "Ser Capitán de club 4 semanas",
	club_top10 = "Tu club en el top 10 de la jornada",
	primer_trapogol = "Marcar tu primer Trapogol",
	remontada = "Ganar una remontada",
	sin_faltas_10 = "10 partidos seguidos sin faltas",
	club_campeon = "Tu club, campeón",
	victorias_50 = "50 victorias",
	partidos_1000 = "1.000 partidos",
}

-- Convierte el texto de "Obtención/Precio" en una regla estructurada.
function Catalog.parseAcquisition(text: string)
	local price = string.match(text, "^(%d+) R%$$")
	if price then
		return { kind = "precio", value = tonumber(price), text = text }
	end
	if text == "Inicial" then
		return { kind = "inicial", text = text }
	end
	local lvl = string.match(text, "^Nivel (%d+)$")
	if lvl then
		return { kind = "nivel", value = tonumber(lvl), text = text }
	end
	local matches = string.match(text, "^([%d%.]+) partidos$")
	if matches then
		local n = tonumber((string.gsub(matches, "%.", "")))
		return { kind = "partidos", value = n, text = text }
	end
	local wins = string.match(text, "^(%d+) victorias$")
	if wins then
		return { kind = "victorias", value = tonumber(wins), text = text }
	end
	-- «Pase gratis T1», «Pase gratis T3»… (E-18 lleva el Edredón Nórdico a la temporada 3).
	local freeSeason = string.match(text, "^Pase gratis T(%d+)$")
	if freeSeason then
		return { kind = "pase", value = tonumber(freeSeason), track = "free", text = text }
	end
	local passLevel = string.match(text, "^Pase T1 nivel (%d+)$")
	if passLevel then
		local lvl = tonumber(passLevel) :: number
		-- E-13: impares = pista gratuita, pares = premium.
		return { kind = "pase", value = 1, level = lvl, track = if lvl % 2 == 1 then "free" else "premium", text = text }
	end
	if text == "Pase T1" or text == "Pase T1 premium" then
		return { kind = "pase", value = 1, track = "premium", text = text } -- P-15
	end
	if text == "Jugar la T1" then
		return { kind = "temporada", value = 1, text = text }
	end
	local event = string.match(text, "^Evento (.+)$")
	if event then
		return { kind = "evento", value = event, text = text }
	end
	if text == "Unirse a un club" then
		return { kind = "club", value = "unirse", text = text }
	end
	if text == "Kit de club" then
		return { kind = "kitclub", text = text }
	end
	if text == "Completar el tutorial" then
		return { kind = "tutorial", text = text }
	end
	if ACHIEVEMENTS[text] then
		return { kind = "logro", value = ACHIEVEMENTS[text], text = text }
	end
	error("Obtención no reconocida en el catálogo: " .. text)
end

local items: { any } = {}
local byId: { [string]: any } = {}

local function slugify(s: string): string
	local map = {
		["á"] = "a",
		["é"] = "e",
		["í"] = "i",
		["ó"] = "o",
		["ú"] = "u",
		["ñ"] = "n",
		["Á"] = "a",
		["É"] = "e",
		["Í"] = "i",
		["Ó"] = "o",
		["Ú"] = "u",
		["Ñ"] = "n",
		["«"] = "",
		["»"] = "",
	}
	for k, v in map do
		s = string.gsub(s, k, v)
	end
	s = string.lower(s)
	s = string.gsub(s, "[^%w]+", "_")
	s = string.gsub(s, "^_+", "")
	s = string.gsub(s, "_+$", "")
	return s
end
Catalog.slugify = slugify

local PREFIX = {
	cuerpo = "cuerpo",
	patron = "patron",
	accesorio = "acc",
	expresion = "cara",
	animacion = "anim",
	celebracion = "cele",
	efecto = "efx",
}

local function add(
	category: string,
	slot: string,
	name: string,
	rarity: string,
	design: string,
	acq: string,
	excl: string,
	animDuration: number?
)
	local id = PREFIX[category] .. "_" .. slugify(name)
	assert(byId[id] == nil, "itemId duplicado: " .. id)
	local r = RARITY[rarity]
	assert(r, "Rareza desconocida: " .. rarity)
	local acquisition = Catalog.parseAcquisition(acq)
	local item = {
		itemId = id,
		name = name,
		category = category,
		slot = slot,
		rarity = r,
		design = design,
		assetRefs = { kit = id }, -- recurso visual procedural (StarterPlayerScripts/CosmeticRenderer)
		animDuration = animDuration,
		acquisition = acquisition,
		exclusivity = excl,
		season = if excl == "T" or excl == "E" or acquisition.kind == "temporada" then 1 else nil,
		collection = nil,
		initial = true, -- catálogo inicial (E-10); las novedades del pase T1 llevan false
	}
	table.insert(items, item)
	byId[id] = item
	return item
end

---------------------------------------------------------------------------
-- A. Diseños corporales (20) — ranura cuerpo
---------------------------------------------------------------------------
add("cuerpo", "cuerpo", "Lona de Entreno", "Común", "Lona beige, costura roja", "Inicial", "P")
add("cuerpo", "cuerpo", "Calcetín Rayado", "Común", "Punto con rayas", "Nivel 3", "P")
add("cuerpo", "cuerpo", "Saco de Patatas", "Común", "Arpillera con sello", "10 partidos", "P")
add("cuerpo", "cuerpo", "Toalla de Playa", "Común", "Rizo con flecos", "75 R$", "P")
add("cuerpo", "cuerpo", "Pana Otoñal", "Poco común", "Pana con coderas", "Nivel 10", "P")
add("cuerpo", "cuerpo", "Vaquero Remendado", "Poco común", "Denim con 4 remiendos", "149 R$", "P")
add("cuerpo", "cuerpo", "Punto de Abuela", "Poco común", "Ganchillo de cuadros", "149 R$", "P")
add("cuerpo", "cuerpo", "Lona de Circo", "Raro", "Rayas rojas y blancas, flecos dorados", "249 R$", "P")
add("cuerpo", "cuerpo", "Neopreno Surfero", "Raro", "Neopreno con cremallera", "249 R$", "P")
add("cuerpo", "cuerpo", "Fieltro Arcade", "Raro", "Píxeles bordados", "249 R$", "P")
-- [E-18 Vol. III] Diseño invernal: pasa a la pista gratuita de la Temporada 3, «Invierno de Fieltro».
add("cuerpo", "cuerpo", "Edredón Nórdico", "Raro", "Acolchado en rombos", "Pase gratis T3", "T")
add("cuerpo", "cuerpo", "Retal de Campeón", "Raro", "Parches de rivales", "50 victorias", "L")
add("cuerpo", "cuerpo", "Terciopelo de Gala", "Épico", "Granate con botones dorados", "399 R$", "P")
add("cuerpo", "cuerpo", "Peluche Monstruo", "Épico", "Pelo largo, cuernos, cola", "399 R$", "P")
add("cuerpo", "cuerpo", "Tapiz Medieval", "Épico", "Escudos tejidos", "399 R$", "P")
add("cuerpo", "cuerpo", "Traje Espacial Acolchado", "Épico", "Nailon plateado con parches", "399 R$", "P")
add("cuerpo", "cuerpo", "Hilo Luminoso", "Legendario", "Costuras emisivas tenues", "699 R$", "P")
add("cuerpo", "cuerpo", "Manta de Veterano", "Legendario", "1.000 puntadas de colores", "1.000 partidos", "L")
add("cuerpo", "cuerpo", "Remiendo de Fundador", "Ed. especial", "Parche «T1»", "Jugar la T1", "E")
add("cuerpo", "cuerpo", "Bordado de Oro de Liga", "Ed. especial", "Costuras doradas", "Top Seda", "L")

---------------------------------------------------------------------------
-- B. Patrones (15) — zonas no reservadas
---------------------------------------------------------------------------
add("patron", "patron", "Vichy", "Común", "Cuadro pequeño", "Inicial", "P")
add("patron", "patron", "Lunares Grandes", "Común", "3 tamaños", "Nivel 2", "P")
add("patron", "patron", "Zigzag", "Común", "Dos tonos", "75 R$", "P")
add("patron", "patron", "Escocés", "Poco común", "Tartán", "Nivel 15", "P")
add("patron", "patron", "Pata de Gallo", "Poco común", "Clásico", "149 R$", "P")
add("patron", "patron", "Argyle", "Poco común", "Rombos cruzados", "149 R$", "P")
add("patron", "patron", "Estrellas Cosidas", "Poco común", "Apliques", "Cadena Bronce", "L")
add("patron", "patron", "Ondas de Playa", "Raro", "Olas serigrafiadas", "Pase T1", "T")
add("patron", "patron", "Copos", "Raro", "Copos de fieltro", "Evento Nieve", "E")
add("patron", "patron", "Camuflaje de Retales", "Raro", "Retales de un solo tono", "249 R$", "P")
add("patron", "patron", "Constelación", "Épico", "Constelaciones", "399 R$", "P")
add("patron", "patron", "Llamas de Fieltro", "Épico", "Llamas en capas", "399 R$", "P")
add("patron", "patron", "Pixel 8-bit", "Raro", "Píxeles", "249 R$", "P")
add("patron", "patron", "Patrón de Mi Club", "Poco común", "Patrón del club", "Unirse a un club", "P")
add("patron", "patron", "Tablero de Trapogol", "Legendario", "Balones que brillan al marcar", "699 R$", "P")

---------------------------------------------------------------------------
-- C. Accesorios (20) — sin colisión
---------------------------------------------------------------------------
local SLOT = {
	Cabeza = "cabeza",
	Cuello = "cuello",
	Espalda = "espalda",
	["Muñecas"] = "munecas",
	Cintura = "cintura",
	Rostro = "rostro_acc", -- P-14: comparte "Rostro" con las expresiones → capa de accesorio
}
local function acc(name, slotLabel, rarity, design, acq, excl)
	return add("accesorio", SLOT[slotLabel], name, rarity, design, acq, excl)
end
acc("Gorro con Pompón", "Cabeza", "Común", "Pompón que bota", "Inicial", "P")
acc("Gorra de Visera", "Cabeza", "Común", "Tela con botón", "75 R$", "P")
acc("Diadema de Sudor", "Cabeza", "Común", "Rizo a rayas", "Nivel 4", "P")
acc("Bufanda de Club", "Cuello", "Poco común", "Colores del club", "Unirse a un club", "P")
acc("Mochila Mini", "Espalda", "Poco común", "Lona con chapa", "149 R$", "P")
acc("Muñequeras", "Muñecas", "Común", "Rizo", "Nivel 6", "P")
acc("Cinturón de Botones", "Cintura", "Poco común", "6 botones", "149 R$", "P")
acc("Antenas de Limpiapipas", "Cabeza", "Raro", "Espirales", "249 R$", "P")
acc("Corona de Cartón", "Cabeza", "Raro", "Cartón con pegatinas", "Ganar un torneo", "L")
acc("Casco Vikingo de Fieltro", "Cabeza", "Raro", "Cuernos blandos", "249 R$", "P")
acc("Gafas de Bucear", "Rostro", "Poco común", "Goma con tubo", "Pase gratis T1", "T")
acc("Orejeras", "Cabeza", "Poco común", "Pelo sintético", "Evento Nieve", "E")
acc("Pajarita", "Cuello", "Común", "Cuadros", "75 R$", "P")
acc("Brazalete de Capitán", "Muñecas", "Raro", "«C» bordada", "Capitán 4 semanas", "L")
acc("Silbato Colgante", "Cuello", "Poco común", "De juguete", "Completar el tutorial", "P")
acc("Hélice de Gorro", "Cabeza", "Raro", "Gira al correr", "249 R$", "P")
acc("Flor de Playa", "Cabeza", "Común", "Flor de tela", "Pase T1", "T")
acc("Escudo de Almohada", "Espalda", "Épico", "Cojín con blasón", "399 R$", "P")
acc("Casco de Burbuja", "Cabeza", "Épico", "Burbuja blanda", "399 R$", "P")
acc("Medalla de Jornada", "Cuello", "Raro", "Medalla de fieltro", "Club en el top 10", "L")

---------------------------------------------------------------------------
-- D. Expresiones (15) — ranura rostro
---------------------------------------------------------------------------
local function face(name, rarity, design, acq, excl)
	return add("expresion", "rostro", name, rarity, design, acq, excl)
end
face("Sonrisa Cosida", "Común", "Puntada en U", "Inicial", "P")
face("Botones Curiosos", "Común", "Ojos desiguales", "Inicial", "P")
face("Ceño de Capitán", "Común", "Cejas inclinadas", "Nivel 5", "P")
face("Lengua Fuera", "Común", "Fieltro", "75 R$", "P")
face("Guiño", "Poco común", "Ojo en X", "149 R$", "P")
face("Bigote de Hilo", "Poco común", "Lana rizada", "149 R$", "P")
face("Boca de Cremallera", "Poco común", "Semiabierta", "Nivel 20", "P")
face("Ojos de Espiral", "Raro", "Giran al caer", "249 R$", "P")
face("Estrellas en los Ojos", "Raro", "Lentejuelas", "Primer Trapogol", "L")
face("Sorpresa «O»", "Común", "Boca redonda", "75 R$", "P")
face("Pícaro", "Poco común", "Media sonrisa", "149 R$", "P")
face("Lágrima de Alegría", "Raro", "Cuenta azul", "Ganar una remontada", "L")
face("Mirada de Campeón", "Épico", "Ojos dorados", "Top Terciopelo", "L")
face("Dormilón", "Poco común", "Burbuja de tela", "149 R$", "P")
face("Cara de Monstruo", "Épico", "Colmillos y 3 ojos", "399 R$", "P")

---------------------------------------------------------------------------
-- E. Animaciones (15) — duración fija, fuera del juego activo
---------------------------------------------------------------------------
local ANIM_SLOT = {
	Entrada = "entrada",
	["Presentación"] = "presentacion",
	Pose = "pose",
	Victoria = "victoria",
	Derrota = "derrota",
	Gesto = "gesto",
}
local ANIM_DURATION = {
	entrada = 2.0, -- "Trote y saludo, 2,0 s"
	presentacion = 2.0, -- "presentación de 2 s" (DOC 12 §12.6)
	pose = 2.0,
	victoria = 3.0,
	derrota = 3.0,
	gesto = 1.0, -- "Choque de Manoplas: 1,0 s"
}
local function anim(name, typeLabel, rarity, design, acq, excl)
	local slot = ANIM_SLOT[typeLabel]
	return add("animacion", slot, name, rarity, design, acq, excl, ANIM_DURATION[slot])
end
anim("Túnel Clásico", "Entrada", "Común", "Trote y saludo, 2,0 s", "Inicial", "P")
anim("Rodar al Campo", "Entrada", "Raro", "Rueda, 2,0 s", "249 R$", "P")
anim("Lanzado por la Afición", "Entrada", "Épico", "Lanzado por los peluches, 2,0 s", "399 R$", "P")
anim("Desenrollarse", "Entrada", "Legendario", "Sale de un rollo de tela", "699 R$", "P")
anim("Brazos Cruzados", "Presentación", "Común", "Pose firme", "Inicial", "P")
anim("Flexión de Relleno", "Presentación", "Poco común", "Músculo que se desinfla", "149 R$", "P")
anim("Reverencia", "Presentación", "Poco común", "Inclinación", "Nivel 12", "P")
anim("Estiramiento", "Pose", "Común", "Brazos de goma", "Nivel 8", "P")
anim("Calentar Manos", "Pose", "Poco común", "Se frota las manoplas", "149 R$", "P")
anim("Saltitos", "Pose", "Común", "Bota en el sitio", "75 R$", "P")
anim("Baile de Victoria", "Victoria", "Raro", "De lado a lado", "249 R$", "P")
anim("Lanzar al Capitán", "Victoria", "Épico", "Manteo grupal", "Kit de club", "P")
anim("Desinflarse", "Derrota", "Común", "Con dignidad", "Inicial", "P")
anim("Aplauso Deportivo", "Derrota", "Poco común", "Aplaude al rival", "10 partidos sin faltas", "L")
anim("Choque de Manoplas", "Gesto", "Común", "1,0 s", "Inicial", "P")

---------------------------------------------------------------------------
-- F. Celebraciones de gol (10) — 3,0 s fijos
---------------------------------------------------------------------------
local function cele(name, rarity, design, acq, excl)
	return add("celebracion", "celebracion", name, rarity, design, acq, excl, 3.0)
end
cele("Brazos al Cielo", "Común", "Salto", "Inicial", "P")
cele("Avioncito", "Común", "Brazos abiertos", "Nivel 7", "P")
cele("Gusano", "Poco común", "Ondear en el suelo", "149 R$", "P")
cele("Cosido Rápido", "Poco común", "Cose el balón", "Catapulta Plata", "L")
cele("Castillo de Arena", "Raro", "Lo construye y lo pisa", "Pase T1", "T")
cele("Muñeco de Nieve", "Raro", "Se apila", "Evento Nieve", "E")
cele("Desmayo Teatral", "Raro", "Cae rígido", "249 R$", "P")
cele("Concierto de Calcetín", "Épico", "Guitarra de calcetín", "399 R$", "P")
cele("Ola de Peluches", "Épico", "Hace la ola con la grada", "399 R$", "P")
cele("Coreografía de Club", "Legendario", "4 jugadores sincronizados", "Kit de club", "P")

---------------------------------------------------------------------------
-- G. Efectos (10) — solo en entrada, gol y celebración
---------------------------------------------------------------------------
local function efx(name, rarity, design, acq, excl)
	return add("efecto", "efecto", name, rarity, design, acq, excl)
end
efx("Confeti de Retales", "Común", "Confeti de tela", "Inicial", "P")
efx("Pelusa", "Común", "Nube de pelusa", "Nivel 9", "P")
efx("Burbujas", "Poco común", "Burbujas", "149 R$", "P")
efx("Botones Saltarines", "Poco común", "Botones que rebotan", "149 R$", "P")
efx("Copos Cosidos", "Raro", "Copos de fieltro", "Evento Nieve", "E")
efx("Arena Dorada", "Raro", "Remolino", "Pase T1", "T")
efx("Estela de Hilo", "Raro", "Escribe el nombre al entrar", "249 R$", "P")
efx("Fuegos de Fieltro", "Épico", "Fuegos de tela", "399 R$", "P")
efx("Constelación del Club", "Épico", "Estrellas que forman el escudo", "399 R$", "P")
efx("Lluvia de Trofeos", "Legendario", "Mini trofeos", "Club campeón", "L")

---------------------------------------------------------------------------
-- Novedades de la Temporada 1 (DOC 07 §7.12, Vol. II): recompensas del pase que no estaban en el
-- catálogo inicial. Rareza [PROTO] salvo Neopreno Dorado (Épico) e Hinchable de Pato (Raro).
---------------------------------------------------------------------------
local function t1(item)
	item.initial = false
	item.season = 1
	return item
end
t1(anim("Surfista", "Gesto", "Poco común", "Surfea una ola imaginaria, 1,0 s", "Pase T1 nivel 6", "T"))
t1(anim("Saludo con Toalla", "Gesto", "Común", "Agita una toalla, 1,0 s", "Pase T1 nivel 7", "T"))
-- [E-18 Vol. III] El nivel 11 del pase «Verano Hinchable» entrega la Toalla de Rayas Marineras.
t1(
	add(
		"cuerpo",
		"cuerpo",
		"Toalla de Rayas Marineras",
		"Común",
		"Rizo blanco con rayas azules y flecos",
		"Pase T1 nivel 11",
		"T"
	)
)
t1(acc("Sombrilla de Espalda", "Espalda", "Raro", "Sombrilla plegada a la espalda", "Pase T1 nivel 8", "T"))
t1(face("Gafas de Sol Cosidas", "Poco común", "Gafas bordadas sobre los botones", "Pase T1 nivel 12", "T"))
t1(anim("Llegada en Colchoneta", "Entrada", "Raro", "Entra flotando en una colchoneta, 2,0 s", "Pase T1 nivel 14", "T"))
t1(add("patron", "patron", "Cubitos", "Común", "Cubitos de hielo estampados", "Pase T1 nivel 15", "T"))
t1(acc("Cinturón Flotador", "Cintura", "Poco común", "Flotador de patito", "Pase T1 nivel 18", "T"))
t1(anim("Tomando el Sol", "Pose", "Poco común", "Tumbado con las manoplas tras la cabeza", "Pase T1 nivel 19", "T"))
t1(anim("Postal de Verano", "Presentación", "Poco común", "Posa en un marco de postal", "Pase T1 nivel 22", "T"))
t1(cele("Chapuzón", "Raro", "Se tira de cabeza a la gelatina", "Pase T1 nivel 23", "T"))
t1(add("patron", "patron", "Sandías", "Común", "Rodajas de sandía", "Pase T1 nivel 24", "T"))
t1(acc("Pulseras de Conchas", "Muñecas", "Poco común", "Conchas de fieltro", "Pase T1 nivel 26", "T"))
t1(acc("Gorro de Baño", "Cabeza", "Común", "Goma con flores", "Pase T1 nivel 27", "T"))
t1(anim("Fiesta de Playa", "Victoria", "Raro", "Conga con flotadores", "Pase T1 nivel 28", "T"))
t1(efx("Pompas", "Poco común", "Pompas de jabón", "Pase T1 nivel 29", "T"))
t1(acc("Sombrero de Paja", "Cabeza", "Poco común", "Paja trenzada", "Pase T1 nivel 30", "T"))
t1(anim("Enterrado en la Arena", "Derrota", "Raro", "Se hunde en la arena con dignidad", "Pase T1 nivel 32", "T"))
t1(add("patron", "patron", "Hawaiano", "Poco común", "Flores tropicales", "Pase T1 nivel 34", "T"))
t1(face("Quemado por el Sol", "Poco común", "Mejillas coloradas", "Pase T1 nivel 35", "T"))
t1(efx("Burbujas de Gelatina", "Raro", "Burbujas turquesa que tiemblan", "Pase T1 nivel 36", "T"))
t1(add("cuerpo", "cuerpo", "Neopreno Dorado", "Épico", "Neopreno con ribetes dorados", "Pase T1 nivel 38", "T"))
t1(add("cuerpo", "cuerpo", "Hinchable de Pato", "Raro", "Flotador de pato con cabeza", "Pase T1 nivel 39", "T"))

---------------------------------------------------------------------------
-- H. Colecciones (5) — fichas del DOC 12 §12.15 (Vol. II): historia, paleta, siluetas, materiales y
-- piezas. Resuelve P-16. Una colección no es un recoloreado.
---------------------------------------------------------------------------
Catalog.Collections = {
	{
		id = "clasica_liga",
		name = "Clásica de Liga",
		theme = "Años 70",
		story = "Los Blanditos fundadores de los años setenta",
		palette = { Color3.fromRGB(217, 164, 60), Color3.fromRGB(122, 75, 42), Color3.fromRGB(227, 106, 46) }, -- #D9A43C #7A4B2A #E36A2E
		silhouettes = "Cuellos de pico, coderas, bigotes de hilo",
		materials = "Punto grueso, pana, terciopelo",
		availability = "Permanente",
		items = {
			"cuerpo_calcetin_rayado",
			"cuerpo_pana_otonal",
			"cuerpo_terciopelo_de_gala",
			"acc_pajarita",
			"cara_bigote_de_hilo",
			"acc_gorra_de_visera",
			"anim_reverencia",
		},
	},
	{
		id = "monstruos_tela",
		name = "Monstruos de Tela",
		theme = "Monstruos de peluche",
		story = "Los peluches olvidados al fondo del cajón",
		palette = { Color3.fromRGB(123, 75, 183), Color3.fromRGB(143, 209, 79), Color3.fromRGB(242, 108, 167) }, -- #7B4BB7 #8FD14F #F26CA7
		silhouettes = "Cuernos blandos, colas, pelo largo, dientes de fieltro",
		materials = "Peluche de pelo largo, fieltro",
		availability = "Permanente",
		items = {
			"cuerpo_peluche_monstruo",
			"cara_cara_de_monstruo",
			"acc_antenas_de_limpiapipas",
			"patron_llamas_de_fieltro",
			"cele_gusano",
			"efx_burbujas",
		},
	},
	{
		id = "retales_espacio",
		name = "Retales del Espacio",
		theme = "Espacio acolchado",
		story = "Retales de un disfraz de astronauta de carnaval",
		palette = { Color3.fromRGB(191, 198, 207), Color3.fromRGB(30, 42, 90), Color3.fromRGB(242, 117, 43) }, -- #BFC6CF #1E2A5A #F2752B
		silhouettes = "Cascos de burbuja, mochilas de cohete acolchadas",
		materials = "Nailon acolchado brillante, costuras emisivas",
		availability = "Permanente",
		items = {
			"cuerpo_traje_espacial_acolchado",
			"acc_casco_de_burbuja",
			"patron_constelacion",
			"efx_constelacion_del_club",
			"cuerpo_hilo_luminoso",
			"anim_rodar_al_campo",
		},
	},
	{
		id = "torneo_almohadas",
		name = "Torneo de Almohadas",
		theme = "Medieval",
		story = "Una pelea de almohadas convertida en torneo de caballería",
		palette = { Color3.fromRGB(142, 42, 59), Color3.fromRGB(201, 164, 67), Color3.fromRGB(242, 230, 200) }, -- #8E2A3B #C9A443 #F2E6C8
		silhouettes = "Yelmos de cojín, escudos de almohada, capas de funda",
		materials = "Tapicería, damasco, borlas",
		availability = "Permanente",
		items = {
			"cuerpo_tapiz_medieval",
			"acc_casco_vikingo_de_fieltro",
			"acc_escudo_de_almohada",
			"cele_desmayo_teatral",
			"acc_corona_de_carton",
		},
	},
	{
		id = "verano_hinchable",
		name = "Verano Hinchable",
		theme = "Temporada 1",
		story = "La primera temporada, a la orilla del mar de gelatina",
		palette = { Color3.fromRGB(255, 122, 89), Color3.fromRGB(95, 211, 201), Color3.fromRGB(244, 217, 160) }, -- #FF7A59 #5FD3C9 #F4D9A0
		silhouettes = "Flotadores, sombrillas, gafas de bucear",
		materials = "Rizo de toalla, neopreno, vinilo",
		availability = "Temporada 1; vuelve un año después con la etiqueta «T1»",
		items = {
			"cuerpo_toalla_de_playa",
			"cuerpo_neopreno_surfero",
			"patron_ondas_de_playa",
			"acc_gafas_de_bucear",
			"acc_flor_de_playa",
			"cele_castillo_de_arena",
			"efx_arena_dorada",
		},
	},
}

---------------------------------------------------------------------------
-- I. Conjuntos (5) — corregidos por E-11 (DOC 12 §12.19, Vol. II) [D-37]
-- Regla: un conjunto cuesta como máximo el 75 % de la suma de sus piezas de pago, redondeado hacia abajo a
-- una cifra acabada en 9, sin pasar de 999 R$ (techo de «Conjuntos 759–999 R$», DOC 07 §7.10). Las piezas
-- gratuitas no se incluyen en un conjunto de pago. «Completa el conjunto»: quien ya tiene alguna pieza paga
-- solo la parte proporcional de lo que le falta (Shop elige el tramo de producto inmediatamente inferior).
---------------------------------------------------------------------------
Catalog.Bundles = {
	{
		id = "set_capitan_clasico",
		name = "Capitán Clásico",
		items = {
			"cuerpo_terciopelo_de_gala",
			"acc_pajarita",
			"cara_bigote_de_hilo",
			"anim_flexion_de_relleno",
			"anim_baile_de_victoria",
		},
		acquisition = { kind = "precio", value = 759, text = "759 R$" }, -- piezas 1.021 R$ → −26 %
	},
	{
		id = "set_rugido_de_trapo",
		name = "Rugido de Trapo",
		items = {
			"cuerpo_peluche_monstruo",
			"cara_cara_de_monstruo",
			"acc_antenas_de_limpiapipas",
			"cele_gusano",
			"efx_burbujas",
		},
		acquisition = { kind = "precio", value = 999, text = "999 R$" }, -- piezas 1.345 R$ → −26 %
	},
	{
		id = "set_astronauta_blandito",
		name = "Astronauta Blandito",
		items = {
			"cuerpo_traje_espacial_acolchado",
			"acc_casco_de_burbuja",
			"efx_constelacion_del_club",
			"anim_rodar_al_campo",
		},
		acquisition = { kind = "precio", value = 999, text = "999 R$" }, -- piezas 1.446 R$ → −31 %
	},
	{
		id = "set_caballero_de_almohada",
		name = "Caballero de Almohada",
		items = {
			"cuerpo_tapiz_medieval",
			"acc_casco_vikingo_de_fieltro",
			"acc_escudo_de_almohada",
			"cele_desmayo_teatral",
		},
		acquisition = { kind = "precio", value = 969, text = "969 R$" }, -- piezas 1.296 R$ → −25 %
	},
	{
		id = "set_socorrista",
		name = "Socorrista",
		items = {
			"cuerpo_neopreno_surfero",
			"acc_gafas_de_bucear",
			"acc_flor_de_playa",
			"cele_castillo_de_arena",
			"efx_arena_dorada",
		},
		acquisition = { kind = "pase", value = 1, level = 40, track = "premium", text = "Pase T1 premium (nivel 40)" },
	},
}
Catalog.BundleMaxPrice = 999

-- Precio de la regla E-11: suma de piezas de pago × reparto, redondeado hacia abajo a una cifra acabada en
-- `ending`, sin pasar de `cap`.
function Catalog.bundleRulePrice(sumPaid: number, share: number, ending: number, cap: number?): number
	local raw = math.floor(sumPaid * share)
	local price = raw - ((raw - ending) % 10)
	if cap then
		price = math.min(price, cap)
	end
	return price
end

-- Suma de los precios de referencia de las piezas de pago de un conjunto (total y lo que falta).
function Catalog.bundlePaidSum(bundle, ownedSet: { [string]: boolean }?): (number, number)
	local total, missing = 0, 0
	for _, id in bundle.items do
		local it = byId[id]
		if it and it.acquisition.kind == "precio" then
			total += it.acquisition.value
			if not (ownedSet and ownedSet[id]) then
				missing += it.acquisition.value
			end
		end
	end
	return total, missing
end

---------------------------------------------------------------------------
-- J. Pase de Temporada T1 «Verano Hinchable», nivel a nivel (DOC 07 §7.12, Vol. II) [D-38, E-13]
-- 40 niveles de 600 XP. Impares = pista gratuita; pares = premium. Comprar el pase entrega las 40,
-- incluidas las de niveles ya alcanzados. Retales de la pista gratuita: 2.000 por temporada.
---------------------------------------------------------------------------
Catalog.PassT1 = {
	[1] = { kind = "badge", id = "insignia_verano_1" },
	[2] = { kind = "item", id = "acc_flor_de_playa" },
	[3] = { kind = "retales", amount = 200 },
	[4] = { kind = "item", id = "patron_ondas_de_playa" },
	[5] = { kind = "item", id = "acc_gafas_de_bucear" },
	[6] = { kind = "item", id = "anim_surfista" },
	[7] = { kind = "item", id = "anim_saludo_con_toalla" },
	[8] = { kind = "item", id = "acc_sombrilla_de_espalda" },
	[9] = { kind = "retales", amount = 300 },
	[10] = { kind = "item", id = "cele_castillo_de_arena" },
	[11] = { kind = "item", id = "cuerpo_toalla_de_rayas_marineras" }, -- [E-18]
	[12] = { kind = "item", id = "cara_gafas_de_sol_cosidas" },
	[13] = { kind = "title", id = "titulo_banista" },
	[14] = { kind = "item", id = "anim_llegada_en_colchoneta" },
	[15] = { kind = "item", id = "patron_cubitos" },
	[16] = { kind = "title", id = "titulo_socorrista_oficial" },
	[17] = { kind = "retales", amount = 400 },
	[18] = { kind = "item", id = "acc_cinturon_flotador" },
	[19] = { kind = "item", id = "anim_tomando_el_sol" },
	[20] = { kind = "item", id = "efx_arena_dorada" },
	[21] = { kind = "badge", id = "insignia_socorrista" },
	[22] = { kind = "item", id = "anim_postal_de_verano" },
	[23] = { kind = "item", id = "cele_chapuzon" },
	[24] = { kind = "item", id = "patron_sandias" },
	[25] = { kind = "retales", amount = 500 },
	[26] = { kind = "item", id = "acc_pulseras_de_conchas" },
	[27] = { kind = "item", id = "acc_gorro_de_bano" },
	[28] = { kind = "item", id = "anim_fiesta_de_playa" },
	[29] = { kind = "item", id = "efx_pompas" },
	[30] = { kind = "item", id = "acc_sombrero_de_paja" },
	[31] = { kind = "title", id = "titulo_rey_de_la_ola" },
	[32] = { kind = "item", id = "anim_enterrado_en_la_arena" },
	[33] = { kind = "retales", amount = 600 },
	[34] = { kind = "item", id = "patron_hawaiano" },
	[35] = { kind = "item", id = "cara_quemado_por_el_sol" },
	[36] = { kind = "item", id = "efx_burbujas_de_gelatina" },
	[37] = { kind = "banner", id = "banner_atardecer" },
	[38] = { kind = "item", id = "cuerpo_neopreno_dorado" },
	[39] = { kind = "item", id = "cuerpo_hinchable_de_pato" },
	-- Neopreno Surfero completa el conjunto «Socorrista» + título «Socorrista de temporada».
	[40] = {
		kind = "set",
		id = "set_socorrista",
		item = "cuerpo_neopreno_surfero",
		title = "titulo_socorrista_temporada",
	},
}

-- Asignar colección a cada pieza.
for _, col in Catalog.Collections do
	for _, id in col.items do
		local it = byId[id]
		assert(it, "Colección " .. col.id .. " referencia un artículo inexistente: " .. id)
		it.collection = col.id
	end
end
for _, b in Catalog.Bundles do
	for _, id in b.items do
		assert(byId[id], "Conjunto " .. b.id .. " referencia un artículo inexistente: " .. id)
	end
end
for lvl, r in Catalog.PassT1 do
	if r.kind == "item" then
		assert(byId[r.id], "Pase T1 nivel " .. lvl .. " referencia un artículo inexistente: " .. r.id)
	end
end

Catalog.Items = items
Catalog.ById = byId

function Catalog.get(itemId: string)
	return byId[itemId]
end

function Catalog.bySlot(slot: string)
	local out = {}
	for _, it in items do
		if it.slot == slot then
			table.insert(out, it)
		end
	end
	return out
end

function Catalog.starterItems(): { string }
	local out = {}
	for _, it in items do
		if it.acquisition.kind == "inicial" then
			table.insert(out, it.itemId)
		end
	end
	return out
end

-- Equipamiento por defecto (DOC 12: torso frontal y manoplas siempre del equipo).
Catalog.DefaultEquipped = {
	cuerpo = "cuerpo_lona_de_entreno",
	patron = "patron_vichy",
	rostro = "cara_sonrisa_cosida",
	cabeza = "acc_gorro_con_pompon",
	entrada = "anim_tunel_clasico",
	presentacion = "anim_brazos_cruzados",
	celebracion = "cele_brazos_al_cielo",
	gesto = "anim_choque_de_manoplas",
	derrota = "anim_desinflarse",
	efecto = "efx_confeti_de_retales",
}

-- ¿Se puede comprar con Robux?
function Catalog.isPurchasable(item): boolean
	return item.acquisition.kind == "precio"
end

-- ¿Se obtiene gratis jugando? (DOC 12 §12.11)
function Catalog.isFreeToEarn(item): boolean
	local k = item.acquisition.kind
	if k == "precio" or k == "kitclub" then
		return false
	end
	if k == "pase" and item.acquisition.track == "premium" then
		return false
	end
	return true
end

-- Texto "cómo conseguirlo" (DOC 12 §12.9).
function Catalog.howToGet(item): string
	local a = item.acquisition
	if a.kind == "inicial" then
		return "Lo tienes desde el principio"
	elseif a.kind == "nivel" then
		return "Alcanza el nivel " .. a.value
	elseif a.kind == "partidos" then
		return "Juega " .. a.value .. " partidos"
	elseif a.kind == "victorias" then
		return "Gana " .. a.value .. " partidos"
	elseif a.kind == "precio" then
		return "En la Tienda" -- el precio real lo pide la interfaz a Roblox (DOC 07 §7.13)
	elseif a.kind == "pase" then
		local where = if a.track == "free"
			then "Pase de Temporada 1 (pista gratuita)"
			else "Pase de Temporada 1 (pista premium)"
		return if a.level then where .. ", nivel " .. a.level else where
	elseif a.kind == "temporada" then
		return "Juega un partido durante la Temporada " .. a.value
	elseif a.kind == "evento" then
		return "Participa en el Evento " .. a.value
	elseif a.kind == "club" then
		return "Únete a un club"
	elseif a.kind == "kitclub" then
		return "Kit de club"
	elseif a.kind == "tutorial" then
		return "Completa el tutorial"
	elseif a.kind == "logro" then
		return Catalog.AchievementLabels[a.value] or a.text
	end
	return a.text or "?"
end

-- Títulos (DOC 12 §12.17, Vol. II): se eligen entre los ganados; ninguno se compra.
Catalog.Titles = {
	{ id = "titulo_la_del_latigo", name = "La del Látigo", source = "tecnica_Latigo_Oro" },
	{ id = "titulo_muelle_de_oro", name = "Muelle de Oro", source = "catapulta_rebote" }, -- DOC 02 §2.13 nivel 3
	{ id = "titulo_graduado_del_patio", name = "Graduado del Patio", source = "titulo_graduado_del_patio" }, -- Vol. III §4.17: oro en los 9 ejercicios
	{ id = "titulo_rescatador", name = "Rescatador", source = "tecnica_Rescate_Oro" },
	{ id = "titulo_fundador_t1", name = "Fundador T1", source = "temporada_1" },
	{ id = "titulo_banista", name = "Bañista", source = "pase_1_13" },
	{ id = "titulo_socorrista_oficial", name = "Socorrista oficial", source = "pase_1_16" },
	{ id = "titulo_rey_de_la_ola", name = "Rey de la Ola", source = "pase_1_31" },
	{ id = "titulo_socorrista_temporada", name = "Socorrista de temporada", source = "pase_1_40" },
	{ id = "titulo_habitual", name = "Habitual", source = "nivel_30" }, -- DOC 07 §7.6
	{ id = "titulo_veterano", name = "Veterano", source = "nivel_50" },
}
Catalog.TitlesById = {}
for _, t in Catalog.Titles do
	Catalog.TitlesById[t.id] = t
end

-- Banners de club ganados en el pase (DOC 07 §7.12, nivel 37).
Catalog.ClubBanners = {
	{ id = "banner_atardecer", name = "Atardecer", source = "pase_1_37" },
}

-- Insignias de perfil (DOC 12 §12.3/§12.6 Vol. I; §12.17 Vol. II): técnicas en Oro, divisiones, competición.
Catalog.Badges = {}
for _, tech in
	{
		"Catapulta",
		"Muralla",
		"Cadena",
		"Tortuga",
		"EscalonHumano",
		"Latigo",
		"PlacajeDoble",
		"Rescate",
		"PaseManoAMano",
	}
do
	table.insert(
		Catalog.Badges,
		{ id = "parche_" .. tech, name = "Parche de " .. tech .. " (Oro)", source = "tecnica_" .. tech .. "_Oro" }
	)
end
table.insert(
	Catalog.Badges,
	{ id = "emblema_club_campeon", name = "Emblema de club campeón", source = "club_campeon" }
)
table.insert(
	Catalog.Badges,
	{ id = "insignia_terciopelo", name = "Equipación competitiva", source = "division_Terciopelo" }
)
table.insert(Catalog.Badges, { id = "insignia_veterano", name = "Veterano (1.000 partidos)", source = "partidos_1000" })
table.insert(Catalog.Badges, { id = "insignia_fundador", name = "Fundador T1", source = "temporada_1" })
table.insert(Catalog.Badges, { id = "insignia_triple_salto", name = "Triple Salto", source = "catapulta_triple" }) -- DOC 02 §2.13 nivel 4
table.insert(
	Catalog.Badges,
	{ id = "insignia_copa_finde", name = "Copa de Fin de Semana", source = "copa_finde_final" }
)
table.insert(Catalog.Badges, { id = "insignia_100_trapogoles", name = "100 Trapogoles", source = "trapogoles_100" })
table.insert(Catalog.Badges, { id = "insignia_verano_1", name = "Verano 1", source = "pase_1_1" })
table.insert(Catalog.Badges, { id = "insignia_socorrista", name = "Socorrista", source = "pase_1_21" })
table.insert(Catalog.Badges, { id = "insignia_top100_seda", name = "Top 100 de Seda", source = "seda_top100" })
for _, div in { "Algodon", "Lana", "Pana", "Terciopelo", "Seda" } do
	table.insert(
		Catalog.Badges,
		{ id = "insignia_division_" .. div, name = "División máxima: " .. div, source = "division_max_" .. div }
	)
end
Catalog.BadgesById = {}
for _, b in Catalog.Badges do
	Catalog.BadgesById[b.id] = b
end

return Catalog
