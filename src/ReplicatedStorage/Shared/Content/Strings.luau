--[[
	Strings — textos de interfaz y de Don Relleno en ES, EN y PT (DOC 03, DOC 05).
	Uso: Strings.get("clave", "es", {n = 3}) → sustituye {n}.
	Don Relleno: oso con un ojo de botón distinto y un silbato. Socarrón y paciente; nunca regaña.
]]

local S = {}

local T: { [string]: { es: string, en: string, pt: string } } = {
	-- Menú
	jugar = { es = "JUGAR", en = "PLAY", pt = "JOGAR" },
	modo_Casual = { es = "Casual", en = "Casual", pt = "Casual" },
	modo_Ranked = { es = "Ranked", en = "Ranked", pt = "Ranqueada" },
	modo_Entreno = { es = "Entreno", en = "Training", pt = "Treino" },
	vestidor = { es = "Vestidor", en = "Locker room", pt = "Vestiário" },
	club = { es = "Club", en = "Club", pt = "Clube" },
	liga = { es = "Liga", en = "League", pt = "Liga" },
	tienda = { es = "Tienda", en = "Shop", pt = "Loja" },
	pase = { es = "Pase", en = "Pass", pt = "Passe" },
	ajustes = { es = "Ajustes", en = "Settings", pt = "Ajustes" },
	cerrar = { es = "Cerrar", en = "Close", pt = "Fechar" },
	cancelar = { es = "Cancelar", en = "Cancel", pt = "Cancelar" },
	buscando = { es = "Buscando partido… {t}s", en = "Finding match… {t}s", pt = "Procurando partida… {t}s" },
	buscando_bots = { es = "Rellenando con bots…", en = "Filling with bots…", pt = "Completando com bots…" },
	ranked_timeout = { es = "No hay rivales suficientes. ¡Prueba Casual!", en = "Not enough opponents. Try Casual!", pt = "Sem rivais suficientes. Tente Casual!" },
	ranked_bloqueado = { es = "Ranked bloqueado por abandonos ({m} min)", en = "Ranked locked for leaving ({m} min)", pt = "Ranqueada bloqueada por abandonos ({m} min)" },
	volver_partido = { es = "Volver al partido", en = "Rejoin match", pt = "Voltar à partida" },
	nivel = { es = "Nivel {n}", en = "Level {n}", pt = "Nível {n}" },
	retales = { es = "{n} Retales", en = "{n} Scraps", pt = "{n} Retalhos" },

	-- Equipos y posiciones
	equipo_A = { es = "Rayas", en = "Stripes", pt = "Listras" },
	equipo_B = { es = "Lunares", en = "Dots", pt = "Bolinhas" },
	pos_Ancla = { es = "Portero-Ancla", en = "Anchor Keeper", pt = "Goleiro-Âncora" },
	pos_Muelle = { es = "Muelle", en = "Spring", pt = "Mola" },
	pos_Corredor = { es = "Corredor", en = "Runner", pt = "Corredor" },
	pos_desc_Ancla = { es = "Único que abraza el balón en su área", en = "Only one who can hug the ball in the box", pt = "Único que abraça a bola na área" },
	pos_desc_Muelle = { es = "Carga la catapulta un 20 % más rápido", en = "Charges the catapult 20% faster", pt = "Carrega a catapulta 20% mais rápido" },
	pos_desc_Corredor = { es = "Lleva el balón y placa", en = "Carries the ball and tackles", pt = "Leva a bola e placa" },
	elige_posicion = { es = "Elige posición", en = "Choose position", pt = "Escolha posição" },

	-- Estados del partido
	estado_Presentacion = { es = "Presentación", en = "Line-up", pt = "Apresentação" },
	estado_Saque = { es = "Saque", en = "Kick-off", pt = "Saída" },
	estado_Falta = { es = "Falta", en = "Foul", pt = "Falta" },
	estado_Descanso = { es = "Descanso", en = "Half-time", pt = "Intervalo" },
	estado_Gol = { es = "¡GOL!", en = "GOAL!", pt = "GOL!" },
	estado_Repeticion = { es = "Repetición", en = "Replay", pt = "Replay" },
	estado_GolDeOro = { es = "GOL DE ORO", en = "GOLDEN GOAL", pt = "GOL DE OURO" },
	estado_Penaltis = { es = "Tiros 1v1", en = "1v1 Shoot-out", pt = "Disputa 1v1" },
	estado_Final = { es = "¡Final!", en = "Full time!", pt = "Fim de jogo!" },
	minuto_oro = { es = "MINUTO DE ORO", en = "GOLDEN MINUTE", pt = "MINUTO DE OURO" },
	trapogol = { es = "¡TRAPOGOL! +2", en = "TRAPOGOAL! +2", pt = "TRAPOGOL! +2" },
	gol_propia = { es = "Gol en propia puerta", en = "Own goal", pt = "Gol contra" },
	bote_neutral = { es = "Bote neutral", en = "Neutral drop", pt = "Bola ao alto" },
	area_aviso = { es = "Solo el Portero-Ancla puede quedarse en el área", en = "Only the Anchor Keeper may stay in the box", pt = "Só o Goleiro-Âncora pode ficar na área" },
	banquillo = { es = "Banquillo: {t}s", en = "Sin-bin: {t}s", pt = "Banco: {t}s" },
	sustituido_bot = { es = "Un bot cubre el hueco", en = "A bot fills in", pt = "Um bot cobre a vaga" },
	mitad = { es = "{n}ª parte", en = "Half {n}", pt = "{n}º tempo" },
	ya = { es = "¡YA!", en = "GO!", pt = "JÁ!" },
	aviso_ola = { es = "¡Ola en las bandas!", en = "Wave on the sidelines!", pt = "Onda nas laterais!" },
	aviso_canon = { es = "¡Cañón de aire!", en = "Air cannon!", pt = "Canhão de ar!" },
	salir = { es = "Salir", en = "Leave", pt = "Sair" },
	modo_titulo = { es = "Modo", en = "Mode", pt = "Modo" },
	invitar_grupo = { es = "Invitar al grupo", en = "Invite to party", pt = "Convidar ao grupo" },
	grupo = { es = "Grupo: {names}", en = "Party: {names}", pt = "Grupo: {names}" },
	invitacion_grupo = { es = "{from} te invita a su grupo", en = "{from} invites you to their party", pt = "{from} te convida para o grupo" },
	jugadores_aqui = { es = "Jugadores en este servidor", en = "Players on this server", pt = "Jogadores neste servidor" },
	sin_club = { es = "Aún no tienes club", en = "You're not in a club yet", pt = "Você ainda não tem clube" },
	clubes_abiertos = { es = "Clubes abiertos", en = "Open clubs", pt = "Clubes abertos" },
	rango = { es = "Rango", en = "Rank", pt = "Cargo" },
	clasificacion = { es = "Clasificación", en = "Standings", pt = "Classificação" },
	estadisticas = { es = "Estadísticas", en = "Stats", pt = "Estatísticas" },
	goles = { es = "Goles", en = "Goals", pt = "Gols" },
	placajes = { es = "Placajes", en = "Tackles", pt = "Placagens" },
	pases = { es = "Pases", en = "Passes", pt = "Passes" },
	catapultas = { es = "Catapultas", en = "Catapults", pt = "Catapultas" },
	faltas = { es = "Faltas", en = "Fouls", pt = "Faltas" },
	tecnicas = { es = "Técnicas", en = "Techniques", pt = "Técnicas" },
	recompensas = { es = "Recompensas", en = "Rewards", pt = "Recompensas" },
	votos = { es = "Revancha: {v}/{n}", en = "Rematch: {v}/{n}", pt = "Revanche: {v}/{n}" },
	insignias = { es = "Insignias", en = "Badges", pt = "Insígnias" },
	favorita = { es = "Técnica favorita: {t}", en = "Favourite technique: {t}", pt = "Técnica favorita: {t}" },
	repeticion_titulo = { es = "REPETICIÓN", en = "REPLAY", pt = "REPLAY" },
	creditos = { es = "Créditos: {n}", en = "Credits: {n}", pt = "Créditos: {n}" },
	compra_simulada = { es = "Compra simulada (Studio)", en = "Simulated purchase (Studio)", pt = "Compra simulada (Studio)" },
	nivel_pase = { es = "Nivel del pase: {n}/40", en = "Pass level: {n}/40", pt = "Nível do passe: {n}/40" },
	todos = { es = "Todo", en = "All", pt = "Tudo" },

	-- Faltas (DOC 04 §4.2)
	falta_PlacajeFantasma = { es = "Placaje fantasma", en = "Phantom tackle", pt = "Placagem fantasma" },
	falta_PlacajeEspalda = { es = "Placaje por la espalda", en = "Tackle from behind", pt = "Placagem por trás" },
	falta_SujecionDoble = { es = "Sujeción doble", en = "Double hold", pt = "Segurada dupla" },
	falta_MurallaAreaPropia = { es = "Muralla en el área propia", en = "Wall in own box", pt = "Muralha na própria área" },
	falta_SujetarCaido = { es = "Sujetar a un caído", en = "Holding a fallen player", pt = "Segurar caído" },
	tiro_libre = { es = "Tiro libre para {team}", en = "Free kick to {team}", pt = "Tiro livre para {team}" },

	-- Manos y acciones
	mano_I = { es = "Mano I", en = "Left hand", pt = "Mão E" },
	mano_D = { es = "Mano D", en = "Right hand", pt = "Mão D" },
	placaje = { es = "Placaje", en = "Tackle", pt = "Placagem" },
	salto = { es = "Salto", en = "Jump", pt = "Pulo" },
	levantarse = { es = "Levantarse", en = "Get up", pt = "Levantar" },
	gestos = { es = "Gestos", en = "Gestures", pt = "Gestos" },
	agarre_Balon = { es = "Balón", en = "Ball", pt = "Bola" },
	agarre_Companero = { es = "Compañero", en = "Teammate", pt = "Colega" },
	agarre_Rival = { es = "Rival", en = "Rival", pt = "Rival" },
	agarre_Estructura = { es = "Estructura", en = "Structure", pt = "Estrutura" },
	agarre_Libre = { es = "Libre", en = "Free", pt = "Livre" },

	-- Gestos (DOC 04 §4.7)
	gesto_Lanzame = { es = "¡Lánzame!", en = "Launch me!", pt = "Me lança!" },
	gesto_Cadena = { es = "Cadena", en = "Chain", pt = "Corrente" },
	gesto_Atras = { es = "Atrás", en = "Fall back", pt = "Recua" },
	gesto_Bien = { es = "¡Bien!", en = "Nice!", pt = "Boa!" },
	gesto_Perdon = { es = "Perdón", en = "Sorry", pt = "Foi mal" },
	gesto_Aqui = { es = "¡Aquí!", en = "Here!", pt = "Aqui!" },
	gesto_Saludo = { es = "Saludo", en = "Hello", pt = "Olá" },
	gesto_Celebrar = { es = "¡Celebrar!", en = "Celebrate!", pt = "Comemorar!" },

	-- Técnicas (DOC 04 §4.6)
	tec_Catapulta = { es = "Catapulta", en = "Catapult", pt = "Catapulta" },
	tec_Muralla = { es = "Muralla", en = "Wall", pt = "Muralha" },
	tec_Cadena = { es = "Cadena", en = "Chain", pt = "Corrente" },
	tec_Tortuga = { es = "Tortuga", en = "Turtle", pt = "Tartaruga" },
	tec_EscalonHumano = { es = "Escalón humano", en = "Human step", pt = "Degrau humano" },
	tec_Latigo = { es = "Látigo", en = "Whip", pt = "Chicote" },
	tec_PlacajeDoble = { es = "Placaje doble", en = "Double tackle", pt = "Placagem dupla" },
	tec_Rescate = { es = "Rescate", en = "Rescue", pt = "Resgate" },
	tec_PaseManoAMano = { es = "Pase de mano a mano", en = "Hand-to-hand pass", pt = "Passe de mão em mão" },
	tier_Bronce = { es = "Bronce", en = "Bronze", pt = "Bronze" },
	tier_Plata = { es = "Plata", en = "Silver", pt = "Prata" },
	tier_Oro = { es = "Oro", en = "Gold", pt = "Ouro" },
	tecnica_subida = { es = "{tec}: ¡{tier}!", en = "{tec}: {tier}!", pt = "{tec}: {tier}!" },

	-- Resultados
	resultados = { es = "Resultados", en = "Results", pt = "Resultados" },
	victoria = { es = "¡Victoria!", en = "Victory!", pt = "Vitória!" },
	derrota = { es = "Derrota", en = "Defeat", pt = "Derrota" },
	empate = { es = "Empate", en = "Draw", pt = "Empate" },
	mvp = { es = "MVP", en = "MVP", pt = "MVP" },
	revancha = { es = "Revancha", en = "Rematch", pt = "Revanche" },
	otra_partida = { es = "Otra partida", en = "Play again", pt = "Outra partida" },
	al_lobby = { es = "Al vestuario", en = "To lobby", pt = "Ao lobby" },
	puntos_liga = { es = "Liga {d}: {p} pts", en = "League {d}: {p} pts", pt = "Liga {d}: {p} pts" },
	xp_ganada = { es = "+{n} XP", en = "+{n} XP", pt = "+{n} XP" },
	nuevo_objeto = { es = "¡Nuevo cosmético: {name}!", en = "New cosmetic: {name}!", pt = "Novo cosmético: {name}!" },
	subes_nivel = { es = "¡Nivel {n}!", en = "Level {n}!", pt = "Nível {n}!" },
	ascenso = { es = "¡Asciendes a {d}!", en = "Promoted to {d}!", pt = "Subiu para {d}!" },

	-- Vestidor (DOC 12 §12.9)
	equipar = { es = "Equipar", en = "Equip", pt = "Equipar" },
	quitar = { es = "Quitar", en = "Remove", pt = "Remover" },
	favorito = { es = "Favorito", en = "Favourite", pt = "Favorito" },
	comparar = { es = "Comparar", en = "Compare", pt = "Comparar" },
	conjuntos = { es = "Conjuntos", en = "Outfits", pt = "Conjuntos" },
	guardar_conjunto = { es = "Guardar", en = "Save", pt = "Salvar" },
	como_conseguirlo = { es = "Cómo conseguirlo", en = "How to get it", pt = "Como conseguir" },
	previsualizar = { es = "Ver animación", en = "Preview", pt = "Pré-visualizar" },
	bloqueado = { es = "Bloqueado", en = "Locked", pt = "Bloqueado" },
	sin_ventaja = { es = "Solo estética: ningún objeto cambia la física.", en = "Cosmetic only: no item changes physics.", pt = "Só estética: nenhum item muda a física." },
	slot_cuerpo = { es = "Cuerpo", en = "Body", pt = "Corpo" },
	slot_patron = { es = "Patrón", en = "Pattern", pt = "Padrão" },
	slot_rostro = { es = "Rostro", en = "Face", pt = "Rosto" },
	slot_rostro_acc = { es = "Gafas", en = "Goggles", pt = "Óculos" },
	slot_cabeza = { es = "Cabeza", en = "Head", pt = "Cabeça" },
	slot_cuello = { es = "Cuello", en = "Neck", pt = "Pescoço" },
	slot_espalda = { es = "Espalda", en = "Back", pt = "Costas" },
	slot_munecas = { es = "Muñecas", en = "Wrists", pt = "Pulsos" },
	slot_cintura = { es = "Cintura", en = "Waist", pt = "Cintura" },
	slot_efecto = { es = "Efecto", en = "Effect", pt = "Efeito" },
	slot_entrada = { es = "Entrada", en = "Entrance", pt = "Entrada" },
	slot_presentacion = { es = "Presentación", en = "Intro", pt = "Apresentação" },
	slot_pose = { es = "Pose", en = "Pose", pt = "Pose" },
	slot_celebracion = { es = "Celebración", en = "Celebration", pt = "Comemoração" },
	slot_gesto = { es = "Gesto", en = "Emote", pt = "Gesto" },
	slot_victoria = { es = "Victoria", en = "Victory", pt = "Vitória" },
	slot_derrota = { es = "Derrota", en = "Defeat", pt = "Derrota" },

	-- Tienda / pase
	comprar = { es = "Comprar", en = "Buy", pt = "Comprar" },
	tienda_destacado = { es = "Esta semana", en = "This week", pt = "Esta semana" },
	tienda_permanente = { es = "Siempre", en = "Always", pt = "Sempre" },
	tienda_conjuntos = { es = "Conjuntos", en = "Bundles", pt = "Conjuntos" },
	tienda_calendario = { es = "Calendario público", en = "Public calendar", pt = "Calendário público" },
	tienda_semana = { es = "Semana {n}", en = "Week {n}", pt = "Semana {n}" },
	tienda_nota = { es = "Sin temporizadores ni azar: lo que ves es lo que compras.", en = "No timers, no chance: what you see is what you buy.", pt = "Sem cronômetros nem sorte: o que vê é o que compra." },
	ya_tienes = { es = "Ya lo tienes", en = "Owned", pt = "Você já tem" },
	pase_premium = { es = "Pase premium ({p} R$)", en = "Premium pass ({p} R$)", pt = "Passe premium ({p} R$)" },
	reclamar = { es = "Reclamar", en = "Claim", pt = "Resgatar" },
	gratis = { es = "Gratis", en = "Free", pt = "Grátis" },
	premium = { es = "Premium", en = "Premium", pt = "Premium" },
	kit_club = { es = "Kit de club", en = "Club kit", pt = "Kit do clube" },
	estampado_anuncio = { es = "Ver vídeo para conseguir el estampado", en = "Watch a video for the print", pt = "Veja um vídeo para ganhar a estampa" },
	estampado_partidas = { es = "Juega {n}/3 partidas para el estampado", en = "Play {n}/3 matches for the print", pt = "Jogue {n}/3 partidas pela estampa" },

	-- Club
	club_crear = { es = "Crear club", en = "Create club", pt = "Criar clube" },
	club_unirse = { es = "Unirse", en = "Join", pt = "Entrar" },
	club_salir = { es = "Salir del club", en = "Leave club", pt = "Sair do clube" },
	club_invitar = { es = "Invitar", en = "Invite", pt = "Convidar" },
	club_ascender = { es = "Ascender", en = "Promote", pt = "Promover" },
	club_expulsar = { es = "Expulsar", en = "Remove", pt = "Remover" },
	club_nombre = { es = "Nombre del club", en = "Club name", pt = "Nome do clube" },
	club_nivel_min = { es = "Los clubes se crean gratis desde el nivel 5", en = "Clubs are free from level 5", pt = "Clubes grátis a partir do nível 5" },
	club_miembros = { es = "Miembros {n}/40", en = "Members {n}/40", pt = "Membros {n}/40" },
	club_jornada = { es = "Jornada {n}: {p} pts", en = "Matchday {n}: {p} pts", pt = "Rodada {n}: {p} pts" },
	club_invitacion = { es = "{who} te invita a {club}", en = "{who} invites you to {club}", pt = "{who} te convida para {club}" },
	aceptar = { es = "Aceptar", en = "Accept", pt = "Aceitar" },
	rechazar = { es = "Rechazar", en = "Decline", pt = "Recusar" },
	emblema = { es = "Emblema", en = "Emblem", pt = "Emblema" },
	forma = { es = "Forma", en = "Shape", pt = "Forma" },
	simbolo = { es = "Símbolo", en = "Symbol", pt = "Símbolo" },
	colores = { es = "Colores", en = "Colours", pt = "Cores" },
	patron = { es = "Patrón", en = "Pattern", pt = "Padrão" },

	-- Liga
	division = { es = "División", en = "Division", pt = "Divisão" },
	temporada = { es = "Temporada {n}", en = "Season {n}", pt = "Temporada {n}" },
	proteccion = { es = "Protección: {n} partidos", en = "Protection: {n} matches", pt = "Proteção: {n} partidas" },
	clasificacion_clubes = { es = "Liga de clubes", en = "Club league", pt = "Liga de clubes" },

	-- Ajustes (DOC 05 accesibilidad)
	aj_idioma = { es = "Idioma", en = "Language", pt = "Idioma" },
	aj_camara = { es = "Cámara", en = "Camera", pt = "Câmera" },
	aj_camara_alta = { es = "Alta", en = "High", pt = "Alta" },
	aj_camara_lateral = { es = "Lateral fija", en = "Fixed side", pt = "Lateral fixa" },
	aj_escala = { es = "Tamaño de la interfaz", en = "UI size", pt = "Tamanho da interface" },
	aj_legibilidad = { es = "Alta legibilidad", en = "High legibility", pt = "Alta legibilidade" },
	aj_alternar = { es = "Alternar manos (en vez de mantener)", en = "Toggle hands (instead of hold)", pt = "Alternar mãos (em vez de segurar)" },
	aj_autoagarre = { es = "Agarre automático (móvil)", en = "Auto-grab (mobile)", pt = "Agarre automático (celular)" },
	aj_subtitulos = { es = "Subtítulos", en = "Subtitles", pt = "Legendas" },
	aj_senales = { es = "Señales sonoras", en = "Audio cues", pt = "Sinais sonoros" },
	aj_volumen = { es = "Volumen", en = "Volume", pt = "Volume" },
	si = { es = "Sí", en = "On", pt = "Sim" },
	no = { es = "No", en = "Off", pt = "Não" },

	-- Tutorial (DOC 05 §5.4) — iconos + texto mínimo (US-05: aprendo en 90 s sin leer)
	tut_agarra = { es = "Mantén la mano derecha", en = "Hold right hand", pt = "Segure a mão direita" },
	tut_lleva = { es = "Lleva el balón a la cesta", en = "Carry the ball to the basket", pt = "Leve a bola até a cesta" },
	tut_volar = { es = "¡Prepárate para volar!", en = "Get ready to fly!", pt = "Prepare-se para voar!" },
	tut_tunel = { es = "Al campo", en = "To the pitch", pt = "Para o campo" },
	tut_saltar = { es = "Saltar tutorial", en = "Skip tutorial", pt = "Pular tutorial" },
	tut_mueve = { es = "Muévete", en = "Move", pt = "Mova-se" },

	-- Don Relleno (DOC 03): tutorial, túnel y consejo posterior
	don_hola = { es = "¡Eh, retal nuevo! Toma, coge este cojín.", en = "Hey, new patch! Here, catch this cushion.", pt = "Ei, retalho novo! Toma, pega essa almofada." },
	don_bien = { es = "Eso es. Cada mano piensa por su cuenta.", en = "That's it. Each hand thinks for itself.", pt = "Isso. Cada mão pensa por si." },
	don_cesta = { es = "Ahora el balón. Abrázalo si quieres, pero irás más lento.", en = "Now the ball. Hug it if you like, but you'll be slower.", pt = "Agora a bola. Abrace se quiser, mas vai mais devagar." },
	don_volado = { es = "¡Has volado!", en = "You flew!", pt = "Você voou!" },
	don_tunel = { es = "Te presento a los calcetines. Hablan mucho. Tú juega.", en = "Meet the socks. They talk a lot. You just play.", pt = "Conheça as meias. Falam muito. Você joga." },
	don_leyendas = { es = "Así empiezan las leyendas.", en = "That's how legends begin.", pt = "É assim que começam as lendas." },
	don_premio = { es = "Toma, un silbato. Ya eres de la casa.", en = "Here, a whistle. You're one of us now.", pt = "Toma, um apito. Agora você é de casa." },
	consejo_suelo = { es = "Has pasado un {pct} % en el suelo. Pulsa Salto para levantarte antes.", en = "You spent {pct}% on the ground. Press Jump to get up sooner.", pt = "Você passou {pct}% no chão. Aperte Pulo para levantar antes." },
	consejo_faltas = { es = "{n} faltas, ¿eh? Placa a quien lleva el balón y de frente.", en = "{n} fouls, huh? Tackle the carrier, from the front.", pt = "{n} faltas, hein? Placa quem leva a bola, de frente." },
	consejo_tecnica = { es = "Te falta poco para {tec} en {tier}. Yo lo intentaría.", en = "You're close to {tec} {tier}. I'd give it a go.", pt = "Falta pouco para {tec} em {tier}. Eu tentaria." },
	consejo_catapulta = { es = "Agarra a un compañero con las dos manos y suelta: catapulta.", en = "Grab a teammate with both hands and let go: catapult.", pt = "Agarre um colega com as duas mãos e solte: catapulta." },
	consejo_pase = { es = "Con el balón en una mano, agarra a un compañero con la otra: pase.", en = "Ball in one hand, grab a teammate with the other: pass.", pt = "Bola numa mão, agarre um colega com a outra: passe." },
	consejo_bien = { es = "Buen partido. Mañana, si quieres, más. Sin prisa.", en = "Good game. More tomorrow, if you like. No rush.", pt = "Boa partida. Amanhã, se quiser, mais. Sem pressa." },

	-- Avisos
	aviso_club_unido = { es = "¡Te has unido a {club}!", en = "You joined {club}!", pt = "Você entrou em {club}!" },
	aviso_error = { es = "No se pudo: {why}", en = "Couldn't do that: {why}", pt = "Não foi possível: {why}" },
	aviso_guardado = { es = "Guardado", en = "Saved", pt = "Salvo" },
	cargando = { es = "Cosiendo Blanditos…", en = "Sewing Blanditos…", pt = "Costurando Blanditos…" },
}

S.T = T

-- Idioma del jugador a partir del LocaleId de Roblox.
function S.langFromLocale(locale: string?): string
	local l = string.lower(locale or "")
	if string.sub(l, 1, 2) == "es" then
		return "es"
	elseif string.sub(l, 1, 2) == "pt" then
		return "pt"
	elseif string.sub(l, 1, 2) == "en" then
		return "en"
	end
	return "es"
end

function S.get(key: string, lang: string?, params: { [string]: any }?): string
	local entry = T[key]
	local text = if entry then (entry[lang or "es"] or entry.es) else key
	if params then
		text = string.gsub(text, "{(%w+)}", function(k)
			local v = params[k]
			return if v ~= nil then tostring(v) else "{" .. k .. "}"
		end)
	end
	return text
end

return S
