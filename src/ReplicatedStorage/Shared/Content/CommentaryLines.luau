--[[
	CommentaryLines — líneas de los calcetines comentaristas (DOC 03). ES, EN y PT.
	Rayas: entusiasta, reacciona a la épica.  Rombo: irónico, comenta los fallos.
	El servidor elige el id; cada cliente muestra el texto en su idioma (subtítulos).
]]

local L = {}

-- { id, speaker, es, en, pt }
local RAW = {
	Gol = {
		{ "gol_01", "Rayas", "¡GOOOL! ¡Eso ha entrado con relleno y todo!", "GOOOAL! That went in, stuffing and all!", "GOOOL! Entrou com enchimento e tudo!" },
		{ "gol_02", "Rayas", "¡Al fondo de la red! ¡Qué costura más fina!", "Back of the net! What a fine stitch!", "No fundo da rede! Que costura mais fina!" },
		{ "gol_03", "Rombo", "Bueno, alguien tenía que marcar. Ha sido ese.", "Well, someone had to score. It was that one.", "Bem, alguém tinha que marcar. Foi esse." },
		{ "gol_04", "Rayas", "¡Golazo! ¡Que lo enmarquen en fieltro!", "Screamer! Frame it in felt!", "Golaço! Emoldurem em feltro!" },
		{ "gol_05", "Rombo", "El portero estaba mirando un hilo suelto. Comprensible.", "The keeper was looking at a loose thread. Understandable.", "O goleiro olhava um fio solto. Compreensível." },
		{ "gol_06", "Rayas", "¡Dentro! ¡El balón ha cruzado entero, sin trampas!", "In! The whole ball crossed, no tricks!", "Dentro! A bola cruzou inteira, sem truques!" },
		{ "gol_07", "Rombo", "Un gol. Lo apuntaré en mi calcetín izquierdo.", "A goal. I'll note it on my left sock.", "Um gol. Vou anotar na minha meia esquerda." },
		{ "gol_08", "Rayas", "¡Lo han empujado entre todos! ¡Juntos es mejor!", "They all pushed it in! Together is better!", "Empurraram todos juntos! Juntos é melhor!" },
		{ "gol_09", "Rayas", "¡Qué jugada! ¡Se me han soltado dos puntadas!", "What a play! I just popped two stitches!", "Que jogada! Soltaram-se dois pontos meus!" },
		{ "gol_10", "Rombo", "Gol. Sin estilo, pero los marcadores no ven el estilo.", "Goal. No style, but scoreboards can't see style.", "Gol. Sem estilo, mas o placar não vê estilo." },
		{ "gol_11", "Rayas", "¡Marcador en movimiento! ¡La grada de peluches enloquece!", "The score moves! The plush stands go wild!", "O placar mexe! A torcida de pelúcia enlouquece!" },
		{ "gol_12", "Rombo", "Abrazar el balón hasta la portería. Una táctica clásica. Muy clásica.", "Hug the ball all the way in. A classic tactic. Very classic.", "Abraçar a bola até o gol. Tática clássica. Bem clássica." },
		{ "gol_13", "Rayas", "¡Lo ha metido con el alma de algodón!", "Scored with a heart of cotton!", "Marcou com alma de algodão!" },
		{ "gol_14", "Rombo", "Bonito. Ahora a ver quién saca el balón de ahí.", "Lovely. Now who's getting the ball out of there.", "Bonito. Agora quem tira a bola dali." },
	},
	Trapogol = {
		{ "trapo_01", "Rayas", "¡TRAPOGOL! ¡Dos puntos volando por los aires!", "TRAPOGOAL! Two points flying through the air!", "TRAPOGOL! Dois pontos voando pelos ares!" },
		{ "trapo_02", "Rayas", "¡Catapulta con balón! ¡Eso vale doble y lo vale todo!", "Catapult with the ball! Worth double, worth everything!", "Catapulta com bola! Vale o dobro e vale tudo!" },
		{ "trapo_03", "Rombo", "Lanzar a un compañero a la portería. Legal. Increíblemente legal.", "Throwing a teammate into the goal. Legal. Incredibly legal.", "Lançar um colega no gol. Legal. Incrivelmente legal." },
		{ "trapo_04", "Rayas", "¡Ha aterrizado con el balón dentro! ¡Leyenda de trapo!", "Landed with the ball inside! A rag legend!", "Aterrissou com a bola dentro! Lenda de trapo!" },
		{ "trapo_05", "Rombo", "La física ha dicho que sí. Yo sigo procesándolo.", "Physics said yes. I'm still processing it.", "A física disse sim. Eu ainda estou processando." },
		{ "trapo_06", "Rayas", "¡Vuelo, abrazo y red! ¡Trapogol de manual!", "Flight, hug and net! Textbook Trapogoal!", "Voo, abraço e rede! Trapogol de manual!" },
	},
	GolPropia = {
		{ "propia_01", "Rombo", "Técnicamente, eso también es un gol. De los otros.", "Technically, that's also a goal. For the others.", "Tecnicamente, isso também é gol. Dos outros." },
		{ "propia_02", "Rombo", "Ha marcado. En la portería equivocada, pero ha marcado.", "They scored. Wrong goal, but they scored.", "Marcou. No gol errado, mas marcou." },
		{ "propia_03", "Rayas", "¡Así empiezan las grandes historias! ¡Al revés!", "That's how great stories begin! Backwards!", "Assim começam as grandes histórias! Ao contrário!" },
		{ "propia_04", "Rombo", "Generosidad deportiva llevada al extremo.", "Sporting generosity taken to the extreme.", "Generosidade esportiva levada ao extremo." },
		{ "propia_05", "Rombo", "El rebote tenía otros planes.", "The bounce had other plans.", "O quique tinha outros planos." },
		{ "propia_06", "Rayas", "¡Nadie lo vio venir! ¡Ni el que lo hizo!", "Nobody saw that coming! Not even the scorer!", "Ninguém viu isso chegando! Nem quem fez!" },
	},
	GolDeOro = {
		{ "oro_01", "Rayas", "¡GOL DE ORO! ¡Se acabó! ¡Qué final!", "GOLDEN GOAL! It's over! What a finish!", "GOL DE OURO! Acabou! Que final!" },
		{ "oro_02", "Rayas", "¡Gol de oro! ¡Que suene el silbato de juguete!", "Golden goal! Blow the toy whistle!", "Gol de ouro! Toquem o apito de brinquedo!" },
		{ "oro_03", "Rombo", "Gol de oro. Los demás pueden desinflarse ya.", "Golden goal. Everyone else may deflate now.", "Gol de ouro. Os outros já podem murchar." },
		{ "oro_04", "Rayas", "¡Muerte súbita y vida eterna para ese Blandito!", "Sudden death and eternal life for that Blandito!", "Morte súbita e vida eterna para esse Blandito!" },
	},
	Catapulta = {
		{ "cata_01", "Rayas", "¡Ha volado más que mi colada!", "That flew higher than my laundry!", "Voou mais que a minha roupa no varal!" },
		{ "cata_02", "Rayas", "¡Catapulta! ¡Despegue autorizado!", "Catapult! Cleared for takeoff!", "Catapulta! Decolagem autorizada!" },
		{ "cata_03", "Rombo", "Lanzar a un amigo. Así se demuestra el cariño aquí.", "Throwing a friend. That's how love works here.", "Lançar um amigo. É assim que se mostra carinho aqui." },
		{ "cata_04", "Rayas", "¡Mirad ese arco! ¡Perfecto como un dobladillo!", "Look at that arc! Perfect as a hem!", "Olha esse arco! Perfeito como uma bainha!" },
		{ "cata_05", "Rombo", "Aterrizaje pendiente de revisión.", "Landing pending review.", "Aterrissagem pendente de revisão." },
		{ "cata_06", "Rayas", "¡Por encima de todos! ¡Ese Muelle tiene muelles!", "Over everyone! That Spring has springs!", "Por cima de todos! Esse Mola tem molas!" },
		{ "cata_07", "Rayas", "¡Rebote en la colchoneta y sigue volando!", "Bounce off the mat and still flying!", "Quicou no colchão e continua voando!" },
		{ "cata_08", "Rombo", "El proyectil ha firmado algo antes de despegar, espero.", "I hope the projectile signed a waiver.", "Espero que o projétil tenha assinado um termo." },
	},
	Latigo = {
		{ "latigo_01", "Rayas", "¡Látigo de cadena! ¡Eso ha salido disparado!", "Chain whip! That one shot off!", "Chicote de corrente! Saiu disparado!" },
		{ "latigo_02", "Rombo", "La física del látigo, explicada en vivo. Y en vuelo.", "Whip physics, explained live. And airborne.", "A física do chicote, explicada ao vivo. E no ar." },
		{ "latigo_03", "Rayas", "¡Cuatro de la mano y uno a la Luna!", "Four holding hands and one to the Moon!", "Quatro de mãos dadas e um para a Lua!" },
	},
	Muralla = {
		{ "muralla_01", "Rayas", "¡Muralla! ¡Por ahí no pasa ni un hilo!", "Wall! Not even a thread gets through!", "Muralha! Por aí não passa nem um fio!" },
		{ "muralla_02", "Rombo", "Una muralla. Cuatro segundos de arquitectura.", "A wall. Four seconds of architecture.", "Uma muralha. Quatro segundos de arquitetura." },
		{ "muralla_03", "Rayas", "¡Placaje doble y la muralla se desmorona!", "Double tackle and the wall crumbles!", "Placagem dupla e a muralha desmorona!" },
		{ "muralla_04", "Rombo", "Muralla móvil. Lenta, pero muy convencida.", "A moving wall. Slow, but very convinced.", "Muralha móvel. Lenta, mas muito convicta." },
	},
	Rescate = {
		{ "rescate_01", "Rayas", "¡Rescate! ¡Nadie se queda en la gelatina!", "Rescue! Nobody stays in the jelly!", "Resgate! Ninguém fica na gelatina!" },
		{ "rescate_02", "Rayas", "¡La cadena salva el balón! ¡Trabajo en equipo!", "The chain saves the ball! Teamwork!", "A corrente salva a bola! Trabalho em equipe!" },
		{ "rescate_03", "Rombo", "Lo ha levantado del suelo. Qué detalle.", "Picked them up off the floor. How thoughtful.", "Levantou do chão. Que gentileza." },
		{ "rescate_04", "Rayas", "¡Arriba, compañero! ¡En cero coma cuatro!", "Up you get, mate! In point four seconds!", "De pé, parceiro! Em zero vírgula quatro!" },
	},
	Falta = {
		{ "falta_01", "Rombo", "Falta. El reglamento existe, aunque no lo parezca.", "Foul. The rulebook exists, believe it or not.", "Falta. O regulamento existe, acredite." },
		{ "falta_02", "Rombo", "Placaje fantasma. El balón estaba en otro código postal.", "Phantom tackle. The ball was in another postcode.", "Placagem fantasma. A bola estava em outro CEP." },
		{ "falta_03", "Rombo", "Por la espalda y a toda velocidad. Valiente. Ilegal.", "From behind at full speed. Brave. Illegal.", "Por trás e a toda velocidade. Corajoso. Ilegal." },
		{ "falta_04", "Rayas", "¡Tiro libre! ¡Todos a diez metros!", "Free kick! Everyone ten metres back!", "Tiro livre! Todos a dez metros!" },
		{ "falta_05", "Rombo", "Sujetar con las dos manos tanto rato es un abrazo, no defensa.", "Holding with both hands that long is a hug, not defence.", "Segurar com as duas mãos tanto tempo é abraço, não defesa." },
		{ "falta_06", "Rombo", "A un rival caído no se le sujeta. Se le deja descansar.", "You don't hold a fallen rival. You let them rest.", "Não se segura rival caído. Deixa descansar." },
		{ "falta_07", "Rombo", "Muralla en su propia área. Muy segura. Demasiado.", "A wall in their own box. Very safe. Too safe.", "Muralha na própria área. Muito segura. Demais." },
		{ "falta_08", "Rayas", "¡Silbato de juguete! ¡Pita, pita!", "Toy whistle! Toot toot!", "Apito de brinquedo! Piii, piii!" },
	},
	Expulsion = {
		{ "expulsion_01", "Rombo", "Tres faltas. Veinte segundos de reflexión en el banquillo.", "Three fouls. Twenty seconds to reflect on the bench.", "Três faltas. Vinte segundos de reflexão no banco." },
		{ "expulsion_02", "Rombo", "Al banquillo. Que le cosan la paciencia.", "To the bench. Someone sew on some patience.", "Para o banco. Que costurem a paciência." },
		{ "expulsion_03", "Rayas", "¡Cuatro contra tres! ¡Es el momento!", "Four against three! This is the moment!", "Quatro contra três! É a hora!" },
		{ "expulsion_04", "Rombo", "Expulsión temporal. Volverá. Más sabio, quizá.", "Sin-binned. They'll be back. Wiser, maybe.", "Expulsão temporária. Volta. Mais sábio, talvez." },
	},
	Caida = {
		{ "caida_01", "Rombo", "Y al suelo. Con una elegancia discutible.", "And down they go. With debatable elegance.", "E pro chão. Com elegância discutível." },
		{ "caida_02", "Rombo", "Eso ha sonado a «flump».", "That sounded like a 'flump'.", "Isso soou como um 'flump'." },
		{ "caida_03", "Rayas", "¡Derribo limpio! ¡De manual!", "Clean takedown! Textbook!", "Derrubada limpa! De manual!" },
		{ "caida_04", "Rombo", "Las piernas cortas tienen sus inconvenientes.", "Short legs have their drawbacks.", "Pernas curtas têm seus inconvenientes." },
		{ "caida_05", "Rombo", "Se ha tumbado a pensar en la vida.", "Lay down to ponder life.", "Deitou para pensar na vida." },
		{ "caida_06", "Rayas", "¡Placaje en carrera! ¡El balón rueda libre!", "Running tackle! The ball rolls free!", "Placagem em corrida! A bola rola livre!" },
		{ "caida_07", "Rombo", "Giro brusco a toda velocidad. La inercia no perdona.", "Sharp turn at full speed. Inertia never forgives.", "Curva brusca a toda velocidade. A inércia não perdoa." },
		{ "caida_08", "Rayas", "¡En plancha! ¡Se ha llevado a dos por delante!", "Flying tackle! Took two of them down!", "De peixinho! Levou dois de uma vez!" },
	},
	PlacajeFallido = {
		{ "fallido_01", "Rombo", "Placaje fallido. El aire ha sido derribado con éxito.", "Missed tackle. The air was successfully tackled.", "Placagem falhada. O ar foi derrubado com sucesso." },
		{ "fallido_02", "Rombo", "Mucho ímpetu, poca puntería.", "Lots of momentum, very little aim.", "Muito ímpeto, pouca pontaria." },
		{ "fallido_03", "Rayas", "¡Casi! ¡La próxima lo clava!", "So close! Next time it lands!", "Quase! A próxima acerta!" },
		{ "fallido_04", "Rombo", "Se ha placado a sí mismo. Un clásico.", "Tackled themself. A classic.", "Derrubou a si mesmo. Um clássico." },
		{ "fallido_05", "Rombo", "Ha llegado tarde. Bueno, no ha llegado.", "Arrived late. Well, didn't arrive.", "Chegou atrasado. Bem, não chegou." },
	},
	Placaje = {
		{ "placaje_01", "Rayas", "¡Placaje doble! ¡Coordinación de costurero!", "Double tackle! Sewing-box coordination!", "Placagem dupla! Coordenação de costureira!" },
		{ "placaje_02", "Rayas", "¡Qué entrada! ¡Balón recuperado!", "What a tackle! Ball recovered!", "Que entrada! Bola recuperada!" },
		{ "placaje_03", "Rombo", "Le ha robado el balón con una mano. Descarado.", "Stole the ball one-handed. Cheeky.", "Roubou a bola com uma mão. Atrevido." },
		{ "placaje_04", "Rayas", "¡Empujón y tambaleo! ¡Ese Blandito baila!", "Shove and wobble! That Blandito is dancing!", "Empurrão e cambaleio! Esse Blandito dança!" },
		{ "placaje_05", "Rombo", "Empujoncito. Nada personal.", "A little shove. Nothing personal.", "Empurrãozinho. Nada pessoal." },
	},
	Relleno = {
		{ "relleno_01", "Rayas", "¡Qué ambiente hay hoy en la tienda de deportes!", "What an atmosphere in the sports shop today!", "Que clima hoje na loja de esportes!" },
		{ "relleno_02", "Rombo", "Ocho Blanditos, un balón gigante y ningún plan. Me encanta.", "Eight Blanditos, one giant ball, no plan. Love it.", "Oito Blanditos, uma bola gigante e nenhum plano. Adoro." },
		{ "relleno_03", "Rayas", "¡Recordad: cada mano es una decisión!", "Remember: every hand is a decision!", "Lembrem: cada mão é uma decisão!" },
		{ "relleno_04", "Rombo", "El balón mide más que ellos. Eso explica muchas cosas.", "The ball is taller than they are. Explains a lot.", "A bola é maior que eles. Explica muita coisa." },
		{ "relleno_05", "Rayas", "¡Pedid la catapulta! ¡Para eso está el Muelle!", "Ask for the catapult! That's what the Spring is for!", "Peçam a catapulta! Para isso existe o Mola!" },
		{ "relleno_06", "Rombo", "Mucha carrera, poca cadena. Se nota.", "Lots of running, not much chaining. It shows.", "Muita corrida, pouca corrente. Dá pra ver." },
		{ "relleno_07", "Rayas", "¡El Portero-Ancla vigila su área como un oso a su miel!", "The Anchor guards the box like a bear guards honey!", "O Goleiro-Âncora vigia a área como urso vigia mel!" },
		{ "relleno_08", "Rombo", "Una pausa táctica. O un despiste colectivo.", "A tactical pause. Or a collective daydream.", "Uma pausa tática. Ou uma distração coletiva." },
		{ "relleno_09", "Rayas", "¡Abrazad ese balón, que no se escape!", "Hug that ball, don't let it go!", "Abracem essa bola, não deixem escapar!" },
		{ "relleno_10", "Rombo", "Me pica el talón. Cosas de calcetín.", "My heel itches. Sock problems.", "Meu calcanhar coça. Coisas de meia." },
		{ "relleno_11", "Rayas", "¡Pasad de mano a mano, que es gratis!", "Pass it hand to hand, it's free!", "Passem de mão em mão, é de graça!" },
		{ "relleno_12", "Rombo", "Tres segundos en el área y el portero ya se queja.", "Three seconds in the box and the keeper complains.", "Três segundos na área e o goleiro já reclama." },
	},
	Saque = {
		{ "saque_01", "Rayas", "¡Silbatazo! ¡Arranca el partido!", "Whistle! We're under way!", "Apito! Começa a partida!" },
		{ "saque_02", "Rombo", "Saque desde el centro. Todos a ocho metros, por favor.", "Kick-off from the centre. Eight metres, everyone.", "Saída do centro. Todos a oito metros, por favor." },
		{ "saque_03", "Rayas", "¡Segunda parte! ¡Posiciones rotadas y a por todas!", "Second half! Positions rotated, let's go!", "Segundo tempo! Posições trocadas e vamos!" },
		{ "saque_04", "Rombo", "Volvemos. Con el mismo balón y la misma física.", "We're back. Same ball, same physics.", "Voltamos. Mesma bola, mesma física." },
	},
	MinutoOro = {
		{ "minoro_01", "Rayas", "¡MINUTO DE ORO! ¡Treinta segundos para la gloria!", "GOLDEN MINUTE! Thirty seconds to glory!", "MINUTO DE OURO! Trinta segundos para a glória!" },
		{ "minoro_02", "Rombo", "Minuto de oro. Ahora sí corren.", "Golden minute. Now they run.", "Minuto de ouro. Agora sim correm." },
		{ "minoro_03", "Rayas", "¡Todo puede pasar! ¡Todo!", "Anything can happen! Anything!", "Tudo pode acontecer! Tudo!" },
		{ "minoro_04", "Rombo", "Últimos segundos. Que nadie se tropiece. Bueno, da igual.", "Final seconds. Nobody trip. Well, whatever.", "Últimos segundos. Ninguém tropece. Bem, tanto faz." },
	},
}

L.ByCategory = {}
L.Text = {}
L.Speaker = {}
for category, list in RAW do
	L.ByCategory[category] = {}
	for _, row in list do
		local id, speaker = row[1], row[2]
		assert(L.Text[id] == nil, "id de comentario duplicado: " .. id)
		table.insert(L.ByCategory[category], { id = id, speaker = speaker })
		L.Text[id] = { es = row[3], en = row[4], pt = row[5] }
		L.Speaker[id] = speaker
	end
end

L.Speakers = {
	Rayas = { name = "Rayas", color = Color3.fromRGB(238, 112, 38), personality = "entusiasta" },
	Rombo = { name = "Rombo", color = Color3.fromRGB(120, 80, 190), personality = "irónico" },
}

function L.text(id: string, lang: string): string
	local t = L.Text[id]
	if not t then
		return ""
	end
	return t[lang] or t.es
end

return L
