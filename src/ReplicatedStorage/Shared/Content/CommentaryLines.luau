--[[
	CommentaryLines — biblioteca de líneas de Rayas y Rombo (DOC 03 §3.6–3.7, Vol. II). ES, EN y PT.
	Rayas: entusiasta, exagerado, vive la épica (goles, catapultas, remontadas).
	Rombo: irónico, sabelotodo, se fija en los fallos (fallos, faltas, goles en propia puerta).
	Las líneas C-001…C-120 son la muestra oficial del §3.7; el resto amplía cada categoría hasta ≥ 6 variantes.
	Filas: { id, quién, es, en, pt }. Las líneas de «Pareja» guardan el diálogo como { {quién, texto}, … }.
	Variables {equipo} y {club}: nombres ya filtrados por el servidor. Los nombres de jugador nunca se leen
	en voz alta: solo aparecen en el subtítulo (D-21). Cada cliente elige sus líneas (§3.8).
]]

local L = {}

-- { id, speaker, es, en, pt }
local RAW = {
	Gol = {
		{
			"gol_01",
			"Rayas",
			"¡GOOOL! ¡Eso ha entrado con relleno y todo!",
			"GOOOAL! That went in, stuffing and all!",
			"GOOOL! Entrou com enchimento e tudo!",
		},
		{
			"gol_02",
			"Rayas",
			"¡Al fondo de la red! ¡Qué costura más fina!",
			"Back of the net! What a fine stitch!",
			"No fundo da rede! Que costura mais fina!",
		},
		{
			"gol_03",
			"Rombo",
			"Bueno, alguien tenía que marcar. Ha sido ese.",
			"Well, someone had to score. It was that one.",
			"Bem, alguém tinha que marcar. Foi esse.",
		},
		{
			"gol_04",
			"Rayas",
			"¡Golazo! ¡Que lo enmarquen en fieltro!",
			"Screamer! Frame it in felt!",
			"Golaço! Emoldurem em feltro!",
		},
		{
			"gol_05",
			"Rombo",
			"El portero estaba mirando un hilo suelto. Comprensible.",
			"The keeper was looking at a loose thread. Understandable.",
			"O goleiro olhava um fio solto. Compreensível.",
		},
		{
			"gol_06",
			"Rayas",
			"¡Dentro! ¡El balón ha cruzado entero, sin trampas!",
			"In! The whole ball crossed, no tricks!",
			"Dentro! A bola cruzou inteira, sem truques!",
		},
		{
			"gol_07",
			"Rombo",
			"Un gol. Lo apuntaré en mi calcetín izquierdo.",
			"A goal. I'll note it on my left sock.",
			"Um gol. Vou anotar na minha meia esquerda.",
		},
		{
			"gol_08",
			"Rayas",
			"¡Lo han empujado entre todos! ¡Juntos es mejor!",
			"They all pushed it in! Together is better!",
			"Empurraram todos juntos! Juntos é melhor!",
		},
		{
			"gol_09",
			"Rayas",
			"¡Qué jugada! ¡Se me han soltado dos puntadas!",
			"What a play! I just popped two stitches!",
			"Que jogada! Soltaram-se dois pontos meus!",
		},
		{
			"gol_10",
			"Rombo",
			"Gol. Sin estilo, pero los marcadores no ven el estilo.",
			"Goal. No style, but scoreboards can't see style.",
			"Gol. Sem estilo, mas o placar não vê estilo.",
		},
		{
			"gol_11",
			"Rayas",
			"¡Marcador en movimiento! ¡La grada de peluches enloquece!",
			"The score moves! The plush stands go wild!",
			"O placar mexe! A torcida de pelúcia enlouquece!",
		},
		{
			"gol_12",
			"Rombo",
			"Abrazar el balón hasta la portería. Una táctica clásica. Muy clásica.",
			"Hug the ball all the way in. A classic tactic. Very classic.",
			"Abraçar a bola até o gol. Tática clássica. Bem clássica.",
		},
		{
			"gol_13",
			"Rayas",
			"¡Lo ha metido con el alma de algodón!",
			"Scored with a heart of cotton!",
			"Marcou com alma de algodão!",
		},
		{
			"gol_14",
			"Rombo",
			"Bonito. Ahora a ver quién saca el balón de ahí.",
			"Lovely. Now who's getting the ball out of there.",
			"Bonito. Agora quem tira a bola dali.",
		},
		{
			"C-010",
			"Rayas",
			"¡GOOOL! ¡Eso ha entrado con todo el relleno!",
			"GOOOAL! That went in with all the stuffing!",
			"GOOOL! Isso entrou com todo o recheio!",
		},
		{
			"C-011",
			"Rayas",
			"¡Dentro! ¡Que alguien cosa esa red, que se ha quedado temblando!",
			"In! Someone stitch that net, it's still shaking!",
			"Dentro! Alguém costure essa rede, que ficou tremendo!",
		},
		{
			"C-012",
			"Rombo",
			"Gol. Correcto. Limpio. Casi aburrido. Me encanta.",
			"Goal. Correct. Clean. Almost boring. I love it.",
			"Gol. Correto. Limpo. Quase chato. Adoro.",
		},
		{
			"C-013",
			"Pareja",
			{ { "Rayas", "¡Qué golazo!" }, { "Rombo", "Admito que ha estado bien. No se lo digas." } },
			{ { "Rayas", "What a goal!" }, { "Rombo", "I admit it was good. Don't tell them." } },
			{ { "Rayas", "Que golaço!" }, { "Rombo", "Admito que foi bom. Não conte a ninguém." } },
		},
	},
	Trapogol = {
		{
			"trapo_01",
			"Rayas",
			"¡TRAPOGOL! ¡Dos puntos volando por los aires!",
			"TRAPOGOAL! Two points flying through the air!",
			"TRAPOGOL! Dois pontos voando pelos ares!",
		},
		{
			"trapo_02",
			"Rayas",
			"¡Catapulta con balón! ¡Eso vale doble y lo vale todo!",
			"Catapult with the ball! Worth double, worth everything!",
			"Catapulta com bola! Vale o dobro e vale tudo!",
		},
		{
			"trapo_03",
			"Rombo",
			"Lanzar a un compañero a la portería. Legal. Increíblemente legal.",
			"Throwing a teammate into the goal. Legal. Incredibly legal.",
			"Lançar um colega no gol. Legal. Incrivelmente legal.",
		},
		{
			"trapo_04",
			"Rayas",
			"¡Ha aterrizado con el balón dentro! ¡Leyenda de trapo!",
			"Landed with the ball inside! A rag legend!",
			"Aterrissou com a bola dentro! Lenda de trapo!",
		},
		{
			"trapo_05",
			"Rombo",
			"La física ha dicho que sí. Yo sigo procesándolo.",
			"Physics said yes. I'm still processing it.",
			"A física disse sim. Eu ainda estou processando.",
		},
		{
			"trapo_06",
			"Rayas",
			"¡Vuelo, abrazo y red! ¡Trapogol de manual!",
			"Flight, hug and net! Textbook Trapogoal!",
			"Voo, abraço e rede! Trapogol de manual!",
		},
		{
			"C-020",
			"Rayas",
			"¡TRAPOGOL! ¡Lo han lanzado como un calcetín a la cesta de la ropa!",
			"TRAPOGOAL! Tossed like a sock into the laundry basket!",
			"TRAPOGOL! Lançaram como uma meia no cesto de roupa!",
		},
		{
			"C-021",
			"Rayas",
			"¡Dos puntos voladores! ¡Ha volado más que mi colada!",
			"Two flying points! Flew further than my laundry!",
			"Dois pontos voadores! Voou mais que a minha roupa!",
		},
		{
			"C-022",
			"Rombo",
			"Eso no estaba en ningún manual. Y ahora sí.",
			"That wasn't in any manual. Now it is.",
			"Isso não estava em manual nenhum. Agora está.",
		},
	},
	Propia = {
		{
			"propia_01",
			"Rombo",
			"Técnicamente, eso también es un gol. De los otros.",
			"Technically, that's also a goal. For the others.",
			"Tecnicamente, isso também é gol. Dos outros.",
		},
		{
			"propia_02",
			"Rombo",
			"Ha marcado. En la portería equivocada, pero ha marcado.",
			"They scored. Wrong goal, but they scored.",
			"Marcou. No gol errado, mas marcou.",
		},
		{
			"propia_03",
			"Rayas",
			"¡Así empiezan las grandes historias! ¡Al revés!",
			"That's how great stories begin! Backwards!",
			"Assim começam as grandes histórias! Ao contrário!",
		},
		{
			"propia_04",
			"Rombo",
			"Generosidad deportiva llevada al extremo.",
			"Sporting generosity taken to the extreme.",
			"Generosidade esportiva levada ao extremo.",
		},
		{
			"propia_05",
			"Rombo",
			"El rebote tenía otros planes.",
			"The bounce had other plans.",
			"O quique tinha outros planos.",
		},
		{
			"propia_06",
			"Rayas",
			"¡Nadie lo vio venir! ¡Ni el que lo hizo!",
			"Nobody saw that coming! Not even the scorer!",
			"Ninguém viu isso chegando! Nem quem fez!",
		},
		{
			"C-030",
			"Rombo",
			"Técnicamente, eso también es un gol. De los otros.",
			"Technically, that's a goal too. For the others.",
			"Tecnicamente, isso também é gol. Dos outros.",
		},
		{
			"C-031",
			"Rombo",
			"Un gol precioso. En la portería equivocada, pero precioso.",
			"A beautiful goal. Wrong net, but beautiful.",
			"Um gol lindo. No gol errado, mas lindo.",
		},
		{
			"C-032",
			"Pareja",
			{ { "Rayas", "¡Qué desgracia!" }, { "Rombo", "Así empiezan las leyendas. O eso dice el oso." } },
			{ { "Rayas", "What a disaster!" }, { "Rombo", "That's how legends begin. Or so the bear says." } },
			{ { "Rayas", "Que desgraça!" }, { "Rombo", "Assim começam as lendas. Ou é o que diz o urso." } },
		},
	},
	GolDeOro = {
		{
			"oro_01",
			"Rayas",
			"¡GOL DE ORO! ¡Se acabó! ¡Qué final!",
			"GOLDEN GOAL! It's over! What a finish!",
			"GOL DE OURO! Acabou! Que final!",
		},
		{
			"oro_02",
			"Rayas",
			"¡Gol de oro! ¡Que suene el silbato de juguete!",
			"Golden goal! Blow the toy whistle!",
			"Gol de ouro! Toquem o apito de brinquedo!",
		},
		{
			"oro_03",
			"Rombo",
			"Gol de oro. Los demás pueden desinflarse ya.",
			"Golden goal. Everyone else may deflate now.",
			"Gol de ouro. Os outros já podem murchar.",
		},
		{
			"oro_04",
			"Rayas",
			"¡Muerte súbita y vida eterna para ese Blandito!",
			"Sudden death and eternal life for that Blandito!",
			"Morte súbita e vida eterna para esse Blandito!",
		},
		{
			"C-083",
			"Pareja",
			{ { "Rayas", "¡Gol de oro!" }, { "Rombo", "El próximo gol gana. Sin presión. Muchísima presión." } },
			{ { "Rayas", "Golden goal!" }, { "Rombo", "Next goal wins. No pressure. So much pressure." } },
			{ { "Rayas", "Gol de ouro!" }, { "Rombo", "O próximo gol vence. Sem pressão. Muitíssima pressão." } },
		},
	},
	Catapulta = {
		{
			"cata_01",
			"Rayas",
			"¡Ha volado más que mi colada!",
			"That flew higher than my laundry!",
			"Voou mais que a minha roupa no varal!",
		},
		{
			"cata_02",
			"Rayas",
			"¡Catapulta! ¡Despegue autorizado!",
			"Catapult! Cleared for takeoff!",
			"Catapulta! Decolagem autorizada!",
		},
		{
			"cata_03",
			"Rombo",
			"Lanzar a un amigo. Así se demuestra el cariño aquí.",
			"Throwing a friend. That's how love works here.",
			"Lançar um amigo. É assim que se mostra carinho aqui.",
		},
		{
			"cata_04",
			"Rayas",
			"¡Mirad ese arco! ¡Perfecto como un dobladillo!",
			"Look at that arc! Perfect as a hem!",
			"Olha esse arco! Perfeito como uma bainha!",
		},
		{
			"cata_05",
			"Rombo",
			"Aterrizaje pendiente de revisión.",
			"Landing pending review.",
			"Aterrissagem pendente de revisão.",
		},
		{
			"cata_06",
			"Rayas",
			"¡Por encima de todos! ¡Ese Muelle tiene muelles!",
			"Over everyone! That Spring has springs!",
			"Por cima de todos! Esse Mola tem molas!",
		},
		{
			"cata_07",
			"Rayas",
			"¡Rebote en la colchoneta y sigue volando!",
			"Bounce off the mat and still flying!",
			"Quicou no colchão e continua voando!",
		},
		{
			"cata_08",
			"Rombo",
			"El proyectil ha firmado algo antes de despegar, espero.",
			"I hope the projectile signed a waiver.",
			"Espero que o projétil tenha assinado um termo.",
		},
		{
			"C-040",
			"Rayas",
			"¡Despegue! ¡Ese Blandito tiene más vuelo que una sábana tendida!",
			"Liftoff! That Blandito flies better than a sheet on the line!",
			"Decolagem! Esse Blandito voa mais que um lençol no varal!",
		},
		{
			"C-041",
			"Rayas",
			"¡Mira cómo vuela! ¡Mira cómo… sí, sigue volando!",
			"Look at it fly! Look at it… yes, still flying!",
			"Olha como voa! Olha como… sim, continua voando!",
		},
	},
	Latigo = {
		{
			"latigo_01",
			"Rayas",
			"¡Látigo de cadena! ¡Eso ha salido disparado!",
			"Chain whip! That one shot off!",
			"Chicote de corrente! Saiu disparado!",
		},
		{
			"latigo_02",
			"Rombo",
			"La física del látigo, explicada en vivo. Y en vuelo.",
			"Whip physics, explained live. And airborne.",
			"A física do chicote, explicada ao vivo. E no ar.",
		},
		{
			"latigo_03",
			"Rayas",
			"¡Cuatro de la mano y uno a la Luna!",
			"Four holding hands and one to the Moon!",
			"Quatro de mãos dadas e um para a Lua!",
		},
	},
	Muralla = {
		{
			"muralla_01",
			"Rayas",
			"¡Muralla! ¡Por ahí no pasa ni un hilo!",
			"Wall! Not even a thread gets through!",
			"Muralha! Por aí não passa nem um fio!",
		},
		{
			"muralla_02",
			"Rombo",
			"Una muralla. Cuatro segundos de arquitectura.",
			"A wall. Four seconds of architecture.",
			"Uma muralha. Quatro segundos de arquitetura.",
		},
		{
			"muralla_03",
			"Rayas",
			"¡Placaje doble y la muralla se desmorona!",
			"Double tackle and the wall crumbles!",
			"Placagem dupla e a muralha desmorona!",
		},
		{
			"muralla_04",
			"Rombo",
			"Muralla móvil. Lenta, pero muy convencida.",
			"A moving wall. Slow, but very convinced.",
			"Muralha móvel. Lenta, mas muito convicta.",
		},
	},
	Rescate = {
		{
			"rescate_01",
			"Rayas",
			"¡Rescate! ¡Nadie se queda en la gelatina!",
			"Rescue! Nobody stays in the jelly!",
			"Resgate! Ninguém fica na gelatina!",
		},
		{
			"rescate_02",
			"Rayas",
			"¡La cadena salva el balón! ¡Trabajo en equipo!",
			"The chain saves the ball! Teamwork!",
			"A corrente salva a bola! Trabalho em equipe!",
		},
		{
			"rescate_03",
			"Rombo",
			"Lo ha levantado del suelo. Qué detalle.",
			"Picked them up off the floor. How thoughtful.",
			"Levantou do chão. Que gentileza.",
		},
		{
			"rescate_04",
			"Rayas",
			"¡Arriba, compañero! ¡En cero coma cuatro!",
			"Up you get, mate! In point four seconds!",
			"De pé, parceiro! Em zero vírgula quatro!",
		},
		{
			"C-071",
			"Rayas",
			"¡Rescatado! ¡Nadie se queda atrás en la Trapoliga!",
			"Rescued! Nobody gets left behind in the Trapoliga!",
			"Resgatado! Ninguém fica para trás na Trapoliga!",
		},
	},
	Falta = {
		{
			"falta_01",
			"Rombo",
			"Falta. El reglamento existe, aunque no lo parezca.",
			"Foul. The rulebook exists, believe it or not.",
			"Falta. O regulamento existe, acredite.",
		},
		{
			"falta_02",
			"Rombo",
			"Placaje fantasma. El balón estaba en otro código postal.",
			"Phantom tackle. The ball was in another postcode.",
			"Placagem fantasma. A bola estava em outro CEP.",
		},
		{
			"falta_03",
			"Rombo",
			"Por la espalda y a toda velocidad. Valiente. Ilegal.",
			"From behind at full speed. Brave. Illegal.",
			"Por trás e a toda velocidade. Corajoso. Ilegal.",
		},
		{
			"falta_04",
			"Rayas",
			"¡Tiro libre! ¡Todos a catorce studs!",
			"Free kick! Everyone fourteen studs back!",
			"Tiro livre! Todos a catorze studs!",
		},
		{
			"falta_05",
			"Rombo",
			"Sujetar con las dos manos tanto rato es un abrazo, no defensa.",
			"Holding with both hands that long is a hug, not defence.",
			"Segurar com as duas mãos tanto tempo é abraço, não defesa.",
		},
		{
			"falta_06",
			"Rombo",
			"A un rival caído no se le sujeta. Se le deja descansar.",
			"You don't hold a fallen rival. You let them rest.",
			"Não se segura rival caído. Deixa descansar.",
		},
		{
			"falta_07",
			"Rombo",
			"Muralla en su propia área. Muy segura. Demasiado.",
			"A wall in their own box. Very safe. Too safe.",
			"Muralha na própria área. Muito segura. Demais.",
		},
		{
			"falta_08",
			"Rayas",
			"¡Silbato de juguete! ¡Pita, pita!",
			"Toy whistle! Toot toot!",
			"Apito de brinquedo! Piii, piii!",
		},
		{
			"C-060",
			"Rombo",
			"Silbato. Las manos quietas, que esto no es una lavadora.",
			"Whistle. Hands still, this isn't a washing machine.",
			"Apito. Mãos quietas, isto não é uma máquina de lavar.",
		},
		{
			"C-061",
			"Rombo",
			"Eso era un placaje a alguien que pasaba por allí.",
			"That was a tackle on someone just passing by.",
			"Isso foi uma derrubada em alguém que só passava por ali.",
		},
	},
	Expulsion = {
		{
			"expulsion_01",
			"Rombo",
			"Tres faltas. Veinte segundos de reflexión en el banquillo.",
			"Three fouls. Twenty seconds to reflect on the bench.",
			"Três faltas. Vinte segundos de reflexão no banco.",
		},
		{
			"expulsion_02",
			"Rombo",
			"Al banquillo. Que le cosan la paciencia.",
			"To the bench. Someone sew on some patience.",
			"Para o banco. Que costurem a paciência.",
		},
		{
			"expulsion_03",
			"Rayas",
			"¡Cuatro contra tres! ¡Es el momento!",
			"Four against three! This is the moment!",
			"Quatro contra três! É a hora!",
		},
		{
			"expulsion_04",
			"Rombo",
			"Expulsión temporal. Volverá. Más sabio, quizá.",
			"Sin-binned. They'll be back. Wiser, maybe.",
			"Expulsão temporária. Volta. Mais sábio, talvez.",
		},
		{
			"C-062",
			"Rombo",
			"Veinte segundos al banquillo a pensar en sus costuras.",
			"Twenty seconds on the bench to think about their seams.",
			"Vinte segundos no banco para pensar nas suas costuras.",
		},
	},
	Caida = {
		{
			"caida_01",
			"Rombo",
			"Y al suelo. Con una elegancia discutible.",
			"And down they go. With debatable elegance.",
			"E pro chão. Com elegância discutível.",
		},
		{
			"caida_02",
			"Rombo",
			"Eso ha sonado a «flump».",
			"That sounded like a 'flump'.",
			"Isso soou como um 'flump'.",
		},
		{
			"caida_03",
			"Rayas",
			"¡Derribo limpio! ¡De manual!",
			"Clean takedown! Textbook!",
			"Derrubada limpa! De manual!",
		},
		{
			"caida_04",
			"Rombo",
			"Las piernas cortas tienen sus inconvenientes.",
			"Short legs have their drawbacks.",
			"Pernas curtas têm seus inconvenientes.",
		},
		{
			"caida_05",
			"Rombo",
			"Se ha tumbado a pensar en la vida.",
			"Lay down to ponder life.",
			"Deitou para pensar na vida.",
		},
		{
			"caida_06",
			"Rayas",
			"¡Placaje en carrera! ¡El balón rueda libre!",
			"Running tackle! The ball rolls free!",
			"Placagem em corrida! A bola rola livre!",
		},
		{
			"caida_07",
			"Rombo",
			"Giro brusco a toda velocidad. La inercia no perdona.",
			"Sharp turn at full speed. Inertia never forgives.",
			"Curva brusca a toda velocidade. A inércia não perdoa.",
		},
		{
			"caida_08",
			"Rayas",
			"¡En plancha! ¡Se ha llevado a dos por delante!",
			"Flying tackle! Took two of them down!",
			"De peixinho! Levou dois de uma vez!",
		},
	},
	PlacajeFallido = {
		{
			"fallido_01",
			"Rombo",
			"Placaje fallido. El aire ha sido derribado con éxito.",
			"Missed tackle. The air was successfully tackled.",
			"Placagem falhada. O ar foi derrubado com sucesso.",
		},
		{
			"fallido_02",
			"Rombo",
			"Mucho ímpetu, poca puntería.",
			"Lots of momentum, very little aim.",
			"Muito ímpeto, pouca pontaria.",
		},
		{
			"fallido_03",
			"Rayas",
			"¡Casi! ¡La próxima lo clava!",
			"So close! Next time it lands!",
			"Quase! A próxima acerta!",
		},
		{
			"fallido_04",
			"Rombo",
			"Se ha placado a sí mismo. Un clásico.",
			"Tackled themself. A classic.",
			"Derrubou a si mesmo. Um clássico.",
		},
		{
			"fallido_05",
			"Rombo",
			"Ha llegado tarde. Bueno, no ha llegado.",
			"Arrived late. Well, didn't arrive.",
			"Chegou atrasado. Bem, não chegou.",
		},
		{
			"C-051",
			"Rombo",
			"Ha placado con muchísima convicción. Al aire.",
			"Tackled with enormous conviction. The air.",
			"Derrubou com muitíssima convicção. O ar.",
		},
		{
			"C-052",
			"Rombo",
			"Se ha lanzado a por él… y ha encontrado el césped.",
			"Dived at them… and found the grass.",
			"Mergulhou nele… e encontrou a grama.",
		},
	},
	PlacajeDoble = {
		{
			"placaje_01",
			"Rayas",
			"¡Placaje doble! ¡Coordinación de costurero!",
			"Double tackle! Sewing-box coordination!",
			"Placagem dupla! Coordenação de costureira!",
		},
		{
			"placaje_02",
			"Rayas",
			"¡Qué entrada! ¡Balón recuperado!",
			"What a tackle! Ball recovered!",
			"Que entrada! Bola recuperada!",
		},
		{
			"placaje_03",
			"Rombo",
			"Le ha robado el balón con una mano. Descarado.",
			"Stole the ball one-handed. Cheeky.",
			"Roubou a bola com uma mão. Atrevido.",
		},
		{
			"placaje_04",
			"Rayas",
			"¡Empujón y tambaleo! ¡Ese Blandito baila!",
			"Shove and wobble! That Blandito is dancing!",
			"Empurrão e cambaleio! Esse Blandito dança!",
		},
		{
			"placaje_05",
			"Rombo",
			"Empujoncito. Nada personal.",
			"A little shove. Nothing personal.",
			"Empurrãozinho. Nada pessoal.",
		},
		{
			"C-050",
			"Rayas",
			"¡Bocadillo de Blandito! ¡Dos contra uno y al suelo!",
			"Blandito sandwich! Two on one and down!",
			"Sanduíche de Blandito! Dois contra um e pro chão!",
		},
	},
	Relleno = {
		{
			"relleno_01",
			"Rayas",
			"¡Qué ambiente hay hoy en la tienda de deportes!",
			"What an atmosphere in the sports shop today!",
			"Que clima hoje na loja de esportes!",
		},
		{
			"relleno_02",
			"Rombo",
			"Ocho Blanditos, un balón gigante y ningún plan. Me encanta.",
			"Eight Blanditos, one giant ball, no plan. Love it.",
			"Oito Blanditos, uma bola gigante e nenhum plano. Adoro.",
		},
		{
			"relleno_03",
			"Rayas",
			"¡Recordad: cada mano es una decisión!",
			"Remember: every hand is a decision!",
			"Lembrem: cada mão é uma decisão!",
		},
		{
			"relleno_04",
			"Rombo",
			"El balón mide más que ellos. Eso explica muchas cosas.",
			"The ball is taller than they are. Explains a lot.",
			"A bola é maior que eles. Explica muita coisa.",
		},
		{
			"relleno_05",
			"Rayas",
			"¡Pedid la catapulta! ¡Para eso está el Muelle!",
			"Ask for the catapult! That's what the Spring is for!",
			"Peçam a catapulta! Para isso existe o Mola!",
		},
		{
			"relleno_06",
			"Rombo",
			"Mucha carrera, poca cadena. Se nota.",
			"Lots of running, not much chaining. It shows.",
			"Muita corrida, pouca corrente. Dá pra ver.",
		},
		{
			"relleno_07",
			"Rayas",
			"¡El Portero-Ancla vigila su área como un oso a su miel!",
			"The Anchor guards the box like a bear guards honey!",
			"O Goleiro-Âncora vigia a área como urso vigia mel!",
		},
		{
			"relleno_08",
			"Rombo",
			"Una pausa táctica. O un despiste colectivo.",
			"A tactical pause. Or a collective daydream.",
			"Uma pausa tática. Ou uma distração coletiva.",
		},
		{
			"relleno_09",
			"Rayas",
			"¡Abrazad ese balón, que no se escape!",
			"Hug that ball, don't let it go!",
			"Abracem essa bola, não deixem escapar!",
		},
		{
			"relleno_10",
			"Rombo",
			"Me pica el talón. Cosas de calcetín.",
			"My heel itches. Sock problems.",
			"Meu calcanhar coça. Coisas de meia.",
		},
		{
			"relleno_11",
			"Rayas",
			"¡Pasad de mano a mano, que es gratis!",
			"Pass it hand to hand, it's free!",
			"Passem de mão em mão, é de graça!",
		},
		{
			"relleno_12",
			"Rombo",
			"Tres segundos en el área y el portero ya se queja.",
			"Three seconds in the box and the keeper complains.",
			"Três segundos na área e o goleiro já reclama.",
		},
		{
			"C-100",
			"Rombo",
			"¿Sabías que un Blandito pierde un tres por ciento de pelusa por partido? Me lo acabo de inventar.",
			"Did you know a Blandito loses three percent of its fluff per match? I just made that up.",
			"Sabia que um Blandito perde três por cento de fiapo por partida? Acabei de inventar.",
		},
		{
			"C-101",
			"Rayas",
			"¡Qué ambiente en la grada! ¡Los peluches no paran!",
			"What an atmosphere in the stands! The plushies won't stop!",
			"Que clima na arquibancada! As pelúcias não param!",
		},
		{
			"C-102",
			"Pareja",
			{ { "Rombo", "¿Dónde está tu pareja, Rayas?" }, { "Rayas", "¿Y la tuya?" }, { "Rombo", "…" } },
			{ { "Rombo", "Where's your other half, Rayas?" }, { "Rayas", "Where's yours?" }, { "Rombo", "…" } },
			{ { "Rombo", "Cadê o seu par, Rayas?" }, { "Rayas", "E o seu?" }, { "Rombo", "…" } },
		},
	},
	Inicio = {
		{
			"saque_01",
			"Rayas",
			"¡Silbatazo! ¡Arranca el partido!",
			"Whistle! We're under way!",
			"Apito! Começa a partida!",
		},
		{
			"saque_02",
			"Rombo",
			"Balón al centro. Los rivales, fuera del círculo, por favor.",
			"Ball to the centre. Opponents outside the circle, please.",
			"Bola no centro. Adversários fora do círculo, por favor.",
		},
		{
			"saque_03",
			"Rayas",
			"¡Segunda parte! ¡Balón neutral y a por todas!",
			"Second half! Neutral drop and let's go!",
			"Segundo tempo! Bola neutra e vamos com tudo!",
		},
		{
			"saque_04",
			"Rombo",
			"Volvemos. Con el mismo balón y la misma física.",
			"We're back. Same ball, same physics.",
			"Voltamos. Mesma bola, mesma física.",
		},
		{
			"C-001",
			"Rayas",
			"¡Buenas noches, Trapoliga! ¡Los hinchables están inflados y los Blanditos, rellenos!",
			"Good evening, Trapoliga! The inflatables are pumped and the Blanditos are stuffed!",
			"Boa noite, Trapoliga! Os infláveis estão cheios e os Blanditos, recheados!",
		},
		{
			"C-002",
			"Rombo",
			"Cinco minutos de deporte serio. Bueno. De deporte.",
			"Five minutes of serious sport. Well. Of sport.",
			"Cinco minutos de esporte sério. Bem. De esporte.",
		},
		{
			"C-003",
			"Pareja",
			{
				{ "Rayas", "¿Tu pronóstico, Rombo?" },
				{ "Rombo", "Que alguien acabará en la portería. Probablemente el balón." },
			},
			{
				{ "Rayas", "Your prediction, Rombo?" },
				{ "Rombo", "Someone will end up in the goal. Probably the ball." },
			},
			{ { "Rayas", "Seu palpite, Rombo?" }, { "Rombo", "Que alguém vai acabar no gol. Provavelmente a bola." } },
		},
	},
	RectaFinal = {
		{
			"minoro_01",
			"Rayas",
			"¡RECTA FINAL! ¡Treinta segundos para la gloria!",
			"HOME STRETCH! Thirty seconds to glory!",
			"RETA FINAL! Trinta segundos para a glória!",
		},
		{
			"minoro_02",
			"Rombo",
			"Recta final. Ahora sí corren.",
			"Home stretch. Now they run.",
			"Reta final. Agora sim eles correm.",
		},
		{
			"minoro_03",
			"Rayas",
			"¡Todo puede pasar! ¡Todo!",
			"Anything can happen! Anything!",
			"Tudo pode acontecer! Tudo!",
		},
		{
			"minoro_04",
			"Rombo",
			"Últimos segundos. Que nadie se tropiece. Bueno, da igual.",
			"Final seconds. Nobody trip. Well, whatever.",
			"Últimos segundos. Ninguém tropece. Bem, tanto faz.",
		},
		{
			"C-080",
			"Rayas",
			"¡Treinta segundos! ¡Se me ponen los hilos de punta!",
			"Thirty seconds! My threads are standing on end!",
			"Trinta segundos! Meus fios estão arrepiados!",
		},
		{
			"C-081",
			"Rombo",
			"Últimos treinta segundos. Hora de que alguien haga algo muy tonto.",
			"Last thirty seconds. Time for someone to do something very silly.",
			"Últimos trinta segundos. Hora de alguém fazer algo muito bobo.",
		},
	},
	CatapultaFallida = {
		{
			"C-042",
			"Rombo",
			"El lanzamiento era a la portería. La portería no se ha enterado.",
			"The launch was aimed at the goal. The goal didn't notice.",
			"O lançamento era para o gol. O gol nem percebeu.",
		},
		{
			"C-043",
			"Rombo",
			"Aterrizaje de cara. Siete sobre diez en estilo.",
			"Face-first landing. Seven out of ten for style.",
			"Aterrissagem de cara. Sete de dez em estilo.",
		},
		{
			"catafall_03",
			"Rombo",
			"Lo han cancelado a tiempo. Prudencia de calcetín.",
			"Cancelled in time. Sock-level prudence.",
			"Cancelaram a tempo. Prudência de meia.",
		},
		{
			"catafall_04",
			"Rayas",
			"¡Casi! ¡Un poco más de carga y era historia!",
			"So close! A bit more charge and it was history!",
			"Quase! Um pouco mais de carga e era história!",
		},
		{
			"catafall_05",
			"Rombo",
			"Placaje al lanzador. Los dos al suelo. Física.",
			"Tackle on the launcher. Both down. Physics.",
			"Derrubada no lançador. Os dois no chão. Física.",
		},
		{
			"catafall_06",
			"Rombo",
			"Ha caído a los pies del rival. Muy amable.",
			"Landed at the rival's feet. How kind.",
			"Caiu aos pés do rival. Que gentil.",
		},
	},
	Cadena = {
		{
			"C-070",
			"Rayas",
			"¡Cadena! ¡Esto es un tendedero en movimiento!",
			"Chain! It's a washing line on the move!",
			"Corrente! Isto é um varal em movimento!",
		},
		{
			"cadena_02",
			"Rayas",
			"¡De la mano hasta el balón! ¡Así se juega!",
			"Hand in hand to the ball! That's the way!",
			"De mãos dadas até a bola! É assim que se joga!",
		},
		{
			"cadena_03",
			"Rombo",
			"Tres Blanditos agarrados. Ninguno sabe quién manda.",
			"Three Blanditos holding hands. None knows who's in charge.",
			"Três Blanditos de mãos dadas. Nenhum sabe quem manda.",
		},
		{
			"cadena_04",
			"Rayas",
			"¡Mano tendida y enganchados! ¡Sin hablar!",
			"Hands out and hooked up! Without a word!",
			"Mão estendida e engatados! Sem falar!",
		},
		{
			"cadena_05",
			"Rombo",
			"Una cadena de cuatro. El límite legal de la amistad.",
			"A chain of four. The legal limit of friendship.",
			"Uma corrente de quatro. O limite legal da amizade.",
		},
		{
			"cadena_06",
			"Rayas",
			"¡El ancla aguanta y la cadena gira!",
			"The anchor holds and the chain swings!",
			"A âncora aguenta e a corrente gira!",
		},
	},
	MurallaRota = {
		{ "C-072", "Rayas", "¡Han deshilachado la muralla!", "They've unravelled the wall!", "Desfiaram a muralha!" },
		{
			"murrota_02",
			"Rayas",
			"¡Placaje doble y la muralla se desmorona!",
			"Double tackle and the wall crumbles!",
			"Placagem dupla e a muralha desmorona!",
		},
		{
			"murrota_03",
			"Rombo",
			"Cuatro segundos de muralla. Ni uno más. Reglamento.",
			"Four seconds of wall. Not one more. Rules.",
			"Quatro segundos de muralha. Nem um a mais. Regulamento.",
		},
		{
			"murrota_04",
			"Rombo",
			"La muralla se ha cansado. Les pasa a las mejores.",
			"The wall got tired. Happens to the best.",
			"A muralha cansou. Acontece com as melhores.",
		},
		{
			"murrota_05",
			"Rayas",
			"¡Por encima de la muralla con una catapulta!",
			"Over the wall with a catapult!",
			"Por cima da muralha com uma catapulta!",
		},
		{
			"murrota_06",
			"Rombo",
			"La han rodeado. Las murallas no giran bien.",
			"They went around it. Walls don't turn well.",
			"Contornaram. Muralhas não viram bem.",
		},
	},
	Remontada = {
		{
			"C-082",
			"Rayas",
			"¡Lo han dado la vuelta como a un calcetín!",
			"They've turned it inside out like a sock!",
			"Viraram o jogo como uma meia!",
		},
		{
			"remontada_02",
			"Rayas",
			"¡Remontada! ¡Nadie se rinde en la Trapoliga!",
			"Comeback! Nobody gives up in the Trapoliga!",
			"Virada! Ninguém desiste na Trapoliga!",
		},
		{
			"remontada_03",
			"Rombo",
			"Iban perdiendo. Ya no. Qué cosas.",
			"They were losing. Not anymore. Imagine that.",
			"Estavam perdendo. Não mais. Vejam só.",
		},
		{
			"remontada_04",
			"Rayas",
			"¡Del revés y del derecho! ¡Qué partido!",
			"Inside out and right side out! What a match!",
			"Do avesso e do direito! Que partida!",
		},
		{
			"remontada_05",
			"Rombo",
			"La ventaja era de algodón. Se ha deshilachado.",
			"The lead was made of cotton. It unravelled.",
			"A vantagem era de algodão. Desfiou.",
		},
		{
			"remontada_06",
			"Rayas",
			"¡El marcador ha cambiado de equipo!",
			"The scoreboard switched teams!",
			"O placar mudou de time!",
		},
	},
	Tiros = {
		{
			"C-084",
			"Rombo",
			"Uno contra uno. El portero contra el destino.",
			"One on one. The keeper against destiny.",
			"Um contra um. O goleiro contra o destino.",
		},
		{
			"tiros_02",
			"Rayas",
			"¡Tiros uno contra uno! ¡Ocho segundos de pura tensión!",
			"One-on-one shoot-out! Eight seconds of pure tension!",
			"Disputa um contra um! Oito segundos de pura tensão!",
		},
		{
			"tiros_03",
			"Rombo",
			"Sin catapulta. Solo un abrazo y mucha fe.",
			"No catapult. Just a hug and a lot of faith.",
			"Sem catapulta. Só um abraço e muita fé.",
		},
		{
			"tiros_04",
			"Rayas",
			"¡Muerte súbita! ¡El siguiente decide!",
			"Sudden death! The next one decides!",
			"Morte súbita! O próximo decide!",
		},
		{
			"tiros_05",
			"Rombo",
			"El portero se ha colgado del larguero. Estrategia o pánico.",
			"The keeper is hanging off the crossbar. Strategy or panic.",
			"O goleiro se pendurou no travessão. Estratégia ou pânico.",
		},
		{
			"tiros_06",
			"Rayas",
			"¡Parada del Portero-Ancla! ¡Qué brazos de trapo!",
			"Save by the Anchor! What rag arms!",
			"Defesa do Goleiro-Âncora! Que braços de pano!",
		},
	},
	FinalVictoria = {
		{
			"C-090",
			"Rayas",
			"¡Final! ¡Victoria para los de {equipo}!",
			"Full time! Victory for {equipo}!",
			"Fim! Vitória para o {equipo}!",
		},
		{
			"finv_02",
			"Rayas",
			"¡Se acabó! ¡{equipo} se lleva el partido!",
			"It's over! {equipo} take the match!",
			"Acabou! {equipo} leva a partida!",
		},
		{
			"finv_03",
			"Rombo",
			"Ha ganado {equipo}. Lo apunto en mi calcetín izquierdo.",
			"{equipo} win. I'll note it on my left sock.",
			"Venceu o {equipo}. Vou anotar na minha meia esquerda.",
		},
		{
			"finv_04",
			"Rayas",
			"¡Victoria de {equipo}! ¡Que suene la trompetilla!",
			"Victory for {equipo}! Sound the toy trumpet!",
			"Vitória do {equipo}! Toquem a cornetinha!",
		},
		{
			"finv_05",
			"Rombo",
			"{equipo} gana. El otro equipo pierde con dignidad. Mucha.",
			"{equipo} win. The other side loses with dignity. Lots of it.",
			"{equipo} vence. O outro time perde com dignidade. Muita.",
		},
		{
			"finv_06",
			"Rayas",
			"¡Fin del partido! ¡Aplausos de fieltro para {equipo}!",
			"Final whistle! Felt applause for {equipo}!",
			"Fim de jogo! Aplausos de feltro para o {equipo}!",
		},
	},
	FinalEmpate = {
		{
			"C-091",
			"Rombo",
			"Empate. Todos ganan. Nadie gana. Filosofía de lavandería.",
			"A draw. Everyone wins. No one wins. Laundry philosophy.",
			"Empate. Todos ganham. Ninguém ganha. Filosofia de lavanderia.",
		},
		{
			"fine_02",
			"Rayas",
			"¡Empate! ¡Mismos puntos y mismas sonrisas!",
			"A draw! Same points, same smiles!",
			"Empate! Mesmos pontos e mesmos sorrisos!",
		},
		{
			"fine_03",
			"Rombo",
			"Ni para unos ni para otros. Como los calcetines desparejados.",
			"Neither one nor the other. Like odd socks.",
			"Nem para uns nem para outros. Como meias desparceiradas.",
		},
		{
			"fine_04",
			"Rayas",
			"¡Reparto de puntos! ¡Que vuelvan mañana!",
			"Points shared! Come back tomorrow!",
			"Pontos divididos! Voltem amanhã!",
		},
		{
			"fine_05",
			"Rombo",
			"El gol de oro no ha querido salir. Tímido.",
			"The golden goal didn't want to come out. Shy.",
			"O gol de ouro não quis aparecer. Tímido.",
		},
		{
			"fine_06",
			"Rayas",
			"¡Empate y revancha en el aire!",
			"A draw and a rematch in the air!",
			"Empate e revanche no ar!",
		},
	},
	FinalAjustado = {
		{
			"C-092",
			"Pareja",
			{ { "Rayas", "¡Qué partidazo!" }, { "Rombo", "Pido revancha. Y no juego." } },
			{ { "Rayas", "What a match!" }, { "Rombo", "I demand a rematch. And I don't even play." } },
			{ { "Rayas", "Que partidaça!" }, { "Rombo", "Peço revanche. E nem jogo." } },
		},
		{
			"finaj_02",
			"Rayas",
			"¡Por un punto! ¡Por un hilo!",
			"By one point! By a thread!",
			"Por um ponto! Por um fio!",
		},
		{
			"finaj_03",
			"Rombo",
			"Ajustado. Como un calcetín recién lavado.",
			"Tight. Like a freshly washed sock.",
			"Apertado. Como uma meia recém-lavada.",
		},
		{
			"finaj_04",
			"Rayas",
			"¡Hasta el último segundo! ¡Qué nervios!",
			"Right to the last second! What nerves!",
			"Até o último segundo! Que nervos!",
		},
		{
			"finaj_05",
			"Rombo",
			"Un gol de diferencia. Suficiente para presumir.",
			"One goal in it. Enough to brag about.",
			"Um gol de diferença. Suficiente para se gabar.",
		},
		{
			"finaj_06",
			"Rayas",
			"¡Partido de los que se cuentan en el vestuario!",
			"A match they'll talk about in the locker room!",
			"Partida de contar no vestiário!",
		},
	},
	Club = {
		{
			"C-110",
			"Rayas",
			"¡Gol del club {club}! ¡Eso es jugar en casa!",
			"Goal for club {club}! That's playing at home!",
			"Gol do clube {club}! Isso é jogar em casa!",
		},
		{
			"C-111",
			"Rombo",
			"Los de {club} se entienden sin hablar. Normal: nadie aquí habla.",
			"The {club} lot understand each other without talking. Naturally: nobody here talks.",
			"O pessoal do {club} se entende sem falar. Normal: ninguém aqui fala.",
		},
		{
			"club_03",
			"Rayas",
			"¡{club} suma para la jornada!",
			"{club} adds to the matchday!",
			"{club} soma para a rodada!",
		},
		{
			"club_04",
			"Rombo",
			"Compañeros de club en el mismo equipo. Sospechosamente coordinados.",
			"Clubmates on the same team. Suspiciously coordinated.",
			"Colegas de clube no mesmo time. Suspeitamente coordenados.",
		},
		{
			"club_05",
			"Rayas",
			"¡El escudo de {club} brilla en la grada!",
			"The {club} crest shines in the stands!",
			"O escudo do {club} brilha na arquibancada!",
		},
		{
			"club_06",
			"Rombo",
			"{club}: mismo hilo, misma aguja.",
			"{club}: same thread, same needle.",
			"{club}: mesma linha, mesma agulha.",
		},
	},
	Torneo = {
		{
			"C-120",
			"Rayas",
			"¡Final de la Copa! ¡Que alguien me planche, que estoy de los nervios!",
			"Cup final! Someone iron me, I'm a nervous wreck!",
			"Final da Copa! Alguém me passe a ferro, estou uma pilha!",
		},
		{
			"torneo_02",
			"Rombo",
			"Partido de copa. Mismas reglas, más sudor de algodón.",
			"A cup match. Same rules, more cotton sweat.",
			"Jogo de copa. Mesmas regras, mais suor de algodão.",
		},
		{
			"torneo_03",
			"Rayas",
			"¡Eliminatoria! ¡Aquí no hay mañana!",
			"Knockout! There's no tomorrow here!",
			"Mata-mata! Aqui não tem amanhã!",
		},
		{
			"torneo_04",
			"Rombo",
			"Una corona de cartón en juego. Prestigio puro.",
			"A cardboard crown at stake. Pure prestige.",
			"Uma coroa de papelão em jogo. Puro prestígio.",
		},
		{
			"torneo_05",
			"Rayas",
			"¡Copa de Fin de Semana! ¡Ocho equipos y un sueño!",
			"Weekend Cup! Eight teams and one dream!",
			"Copa de Fim de Semana! Oito times e um sonho!",
		},
		{
			"torneo_06",
			"Rombo",
			"Los finalistas se llevan insignia. Los demás, recuerdos.",
			"Finalists get a badge. Everyone else, memories.",
			"Os finalistas levam insígnia. Os demais, lembranças.",
		},
	},
	-- [Vol. III DOC 05 §5.18] Guion del tutorial (T-06, T-07, T-09 y T-11). Solo los usa el tutorial.
	Tutorial = {
		{ "C-T06", "Rayas", "¡Despegue!", "Liftoff!", "Decolagem!" },
		{
			"C-T07A",
			"Rayas",
			"¡Bienvenido a tu primer partido!",
			"Welcome to your first match!",
			"Bem-vindo à sua primeira partida!",
		},
		{
			"C-T07B",
			"Rombo",
			"Sin presión. Bueno, un poco.",
			"No pressure. Well, a little.",
			"Sem pressão. Bom, um pouco.",
		},
		{
			"C-T09",
			"Rombo",
			"Técnicamente, eso también es un gol. De los otros.",
			"Technically, that's a goal too. For the other side.",
			"Tecnicamente, isso também é gol. Dos outros.",
		},
		{ "C-T11", "Rayas", "¡Treinta segundos!", "Thirty seconds!", "Trinta segundos!" },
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

-- DOC 03 §3.6: Rayas (calcetín deportivo alto, rayas amarillas y rojas, pompón; voz aguda y rápida)
-- y Rombo (argyle gris y azul con gafas de botón; voz grave y lenta). Color del subtítulo de cada uno.
L.Speakers = {
	Rayas = { name = "Rayas", color = Color3.fromRGB(255, 194, 60), personality = "entusiasta" }, -- Amarillo Botón
	Rombo = { name = "Rombo", color = Color3.fromRGB(156, 195, 240), personality = "irónico" }, -- [Vol. III §3.20] #9CC3F0
}

-- Partes de una línea: { {quién, texto}, … } (una sola para Rayas o Rombo; varias para «Pareja»).
function L.parts(id: string, lang: string, vars: { [string]: string }?): { { string } }
	local t = L.Text[id]
	if not t then
		return {}
	end
	local v = t[lang] or t.es
	local out = {}
	if type(v) == "table" then
		for _, part in v do
			table.insert(out, { part[1], L.fill(part[2], vars) })
		end
	else
		table.insert(out, { L.Speaker[id], L.fill(v, vars) })
	end
	return out
end

-- Sustituye {equipo} y {club} por nombres ya filtrados por el servidor.
function L.fill(text: string, vars: { [string]: string }?): string
	if not vars then
		return text
	end
	return (string.gsub(text, "{(%w+)}", function(k)
		return vars[k] or ("{" .. k .. "}")
	end))
end

-- Texto completo de una línea (los diálogos se unen con « · »).
function L.text(id: string, lang: string, vars: { [string]: string }?): string
	local parts = L.parts(id, lang, vars)
	local chunks = {}
	for _, p in parts do
		table.insert(chunks, if #parts > 1 then p[1] .. ": «" .. p[2] .. "»" else p[2])
	end
	return table.concat(chunks, " · ")
end

-- ¿Necesita la línea una variable? (las de {club} solo se usan si hay club)
function L.needs(id: string): { [string]: boolean }
	local out = {}
	local t = L.Text[id]
	local v = t and t.es
	local text = if type(v) == "table" then v[1][2] .. (v[2] and v[2][2] or "") else (v or "")
	for k in string.gmatch(text, "{(%w+)}") do
		out[k] = true
	end
	return out
end

return L
