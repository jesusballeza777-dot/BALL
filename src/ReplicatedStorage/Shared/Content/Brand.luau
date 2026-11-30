--[[
	Brand — plataforma de marca y página de la experiencia (Vol. III DOC 13 §13.1–13.5). Solo datos.

	Lo usa el kit de creadores, la pantalla de carga y la comprobación previa a la publicación (scripts/
	check_release.luau verifica que la página tiene sus tres idiomas y que nunca promete lo que no debe).
]]

local Brand = {}

-- [§13.1] Plataforma de marca.
Brand.Platform = {
	Lema = "Deporte de verdad con cuerpos de trapo", -- [CANON]
	Promesa = "Te ríes desde el primer segundo y ganas por cómo juegas con tu equipo",
	Personalidad = { "Torpe pero valiente", "Cálida", "Deportiva", "Nunca cruel" },
	Voz = "La de Don Relleno y los calcetines: frases cortas, humor de tela, cero presión (DOC 05 §5.16)",
	Diferencia = "El único deporte de Roblox donde lanzas a tu amigo con las dos manos para marcar",
	Pruebas = { "¿Se entiende en 3 segundos?", "¿Suena a juguete y a tela?", "¿Es amable con quien pierde?" },
	Nunca = { "Violencia o sangre", "Burla al rival", "Presión de compra", "Personajes o marcas ajenas" },
}

-- [§13.2] Logotipo: tres versiones y reglas de uso.
Brand.Logo = {
	Versions = {
		A = { name = "Horizontal", use = "Pantalla de carga, tráiler, miniaturas", minWidth = 120 },
		B = { name = "Parche", use = "Icono de la experiencia, redes, merchandising" },
		C = {
			name = "Insignia",
			use = "Torneos, insignias, eventos y créditos",
			minWidth = 64,
			ring = "TRAPOBALL · LA TRAPOLIGA ·",
		},
	},
	Font = "Archivo Black", -- siempre en mayúsculas
	Seam = "La línea discontinua roja es parte del logotipo; no se elimina salvo por debajo del tamaño mínimo",
	Clearance = "La altura de la «T» alrededor del logotipo",
	Backgrounds = { "Crema", "Blanco", "Rojo de marca", "Tinta" }, -- nunca colores de equipo ni fotos con detalle
	BallForO = { version = "A", minWidth = 300 }, -- la «O» de TRAPO puede ser el balón solo en la A y a más de 300 px
	Status = "Concepto [PROP]: la versión final la dibuja el equipo de arte a partir de la figura F-19",
}

-- [§13.3 / D-58] Icono sin texto y tres miniaturas en rotación con texto alternativo.
Brand.Icon =
	{ size = { 512, 512 }, text = false, concept = "Cabeza del Blandito con ojos de estrella, una manopla y el balón" }
Brand.Thumbnails = {
	{
		order = 1,
		title = "¡Trapogol!",
		alt = "Tres muñecos de trapo cuelgan en cadena de una portería mientras entra un balón gigante.",
		says = "La regla del juego en 3 s",
		candidate = true, -- [H-21] candidata principal
	},
	{
		order = 2,
		title = "Lanza a tu compañero",
		alt = "Un muñeco lanza a otro por encima de una muralla de rivales hacia la portería.",
		says = "La mecánica emblema",
	},
	{
		order = 3,
		title = "Tu club, tu liga",
		alt = "Cuatro muñecos con la gorra de su club delante de su escudo, junto a un oso entrenador.",
		says = "Pertenencia y liga",
	},
}
Brand.ThumbnailSize = { 1920, 1080 } -- 16:9 [DEV]

-- [§13.4] Página de la experiencia.
Brand.Page = {
	Name = "TRAPOBALL",
	Genre = "Deportes",
	Maturity = "Mínima, según el cuestionario de Roblox (verificar al publicar)",
	Price = "Gratis",
	Description = {
		es = "¡Deporte de verdad con cuerpos de trapo! Agarra con tus dos manos, placa, forma cadenas y lanza a tus compañeros para llevar un balón gigante a la portería rival. Partidos 4 contra 4 de cinco minutos en estadios hinchables de playa, nieve y tejado. Únete a un club, sube de división en la Trapoliga y viste a tu Blandito como quieras: nada de lo que compras te hace más fuerte.",
		en = "Real sports with ragdoll bodies! Grab with both hands, tackle, form chains and launch your teammates to carry a giant ball into the rival goal. Five-minute 4v4 matches in inflatable beach, snow and rooftop stadiums. Join a club, climb the Trapoliga divisions and dress your Blandito any way you like: nothing you buy makes you stronger.",
		pt = "Esporte de verdade com corpos de pano! Agarre com as duas mãos, derrube, forme correntes e lance seus colegas para levar uma bola gigante até o gol rival. Partidas 4 contra 4 de cinco minutos em estádios infláveis de praia, neve e telhado. Entre em um clube, suba de divisão na Trapoliga e vista seu Blandito do seu jeito: nada do que você compra te deixa mais forte.",
	},
	-- Lo que la página nunca dice (la comprobación previa busca estas palabras).
	NeverSays = { "Robux gratis", "free Robux", "valora", "rate us", "5 estrellas", "millones de jugadores" },
}

-- [§13.5] Tráiler de 30 s en ocho planos (todo grabado dentro del juego; sin texto salvo el rótulo final).
Brand.Trailer = {
	{
		shot = 1,
		from = 0,
		to = 3,
		image = "La tienda «El Relleno» cierra de noche",
		sound = "Silencio, grillos, la persiana",
	},
	{
		shot = 2,
		from = 3,
		to = 6,
		image = "Los Blanditos despiertan en la estantería",
		sound = "Primeras notas silbadas del tema",
	},
	{
		shot = 3,
		from = 6,
		to = 9,
		image = "Saque neutral: el balón cae en el centro",
		sound = "Silbato de juguete; entra la percusión",
	},
	{
		shot = 4,
		from = 9,
		to = 13,
		image = "Agarres, empujones, un placaje doble",
		sound = "«Flumps» de tela, risas de la grada",
	},
	{
		shot = 5,
		from = 13,
		to = 18,
		image = "La catapulta por encima de la muralla",
		sound = "«Ñiiic» que se tensa y «boing»",
	},
	{
		shot = 6,
		from = 18,
		to = 23,
		image = "Trapogol con la cadena colgada de la portería",
		sound = "Rayas: «¡TRAPOGOL!»; cañón de confeti",
	},
	{ shot = 7, from = 23, to = 27, image = "Club, vestidor y Don Relleno", sound = "El tema completo" },
	{ shot = 8, from = 27, to = 30, image = "Logotipo y «Juega gratis»", sound = "Las cinco notas del tema" },
}
Brand.TrailerCuts = { [15] = { 3, 5, 6, 8 }, [6] = { 6, 8 } }

-- [§13.6] Plan de lanzamiento (L = semana 30 del calendario de producción).
Brand.Launch = {
	{ at = "L-8", action = "Comunidad oficial en Roblox" },
	{ at = "L-6", action = "Kit de creadores listo" },
	{ at = "L-4", action = "Evento de lanzamiento creado en Roblox (botón «Notificarme»)" },
	{ at = "L-2", action = "Tráiler publicado; creadores invitados (13 años o más, servidores privados)" },
	{ at = "L-1", action = "Congelación de la versión (DOC 08 §8.5)" },
	{ at = "L", action = "Publicación y Temporada 1" },
	{ at = "L+1", action = "Primera Copa de Fin de Semana" },
	{ at = "L+2..4", action = "Tejado y Ranked (anuncio de actualización)" },
	{ at = "L+4", action = "Primera notificación de experiencia (solo 13+ que la activaron)" },
	{ at = "L+4", action = "Candidatura al programa de promoción fuera de la plataforma" },
}

return Brand
