--[[
	Config — Configuración versionada de TRAPOBALL (Biblia Vol. I + Vol. II).

	Contrato (Vol. II §0.2 y DOC 10): «Ningún valor se copia como número suelto en el código: todos viven en
	Shared/Config». Las fuentes de verdad por sistema están en DOC 11 §11.8 (Vol. II).

	Unidad única (E-01 / D-13): el STUD. 1 stud = 28 cm (tabla oficial de Roblox). Prohibido usar metros
	en el código: las conversiones a metros del documento son solo orientativas.

	Etiquetas de origen de cada valor:
	  [PH-xx]      parámetro de la tabla maestra (DOC 02 §2.16, Vol. II), con su rango de prueba en Config.PH
	  [E-xx]       errata aprobada del Vol. II (prevalece sobre el Vol. I)
	  [D-xx]       decisión del registro (DOC 11 §11.1, Vol. II)
	  [DOC xx §y]  valor literal del documento (Vol. I si §≤ la numeración original; Vol. II si es posterior)
	  [DERIVADO]   calculado a partir de un valor del documento
	  [PROTO]      parámetro técnico que el documento no fija (docs/DECISION_LOG.md, sección P)
	El cliente solo lee esta tabla (DOC 06 §6.3): se congela entera al final del módulo.
]]

local Config = {}

-- DOC 02 §2.17: «Cada versión de Config lleva número, fecha, motivo e ID de decisión, y queda
-- registrada en el historial de cada partido».
Config.VERSION = "3.0.0"
Config.CHANGELOG = {
	{
		version = "1.0.0",
		date = "2026-11-28",
		reason = "Valores iniciales de prototipo del Volumen I (DOC 02 §2.7).",
		decisions = { "D-01", "D-12" },
	},
	{
		version = "2.0.0",
		date = "2026-11-28",
		reason = "Integración del Volumen II: fe de erratas, tabla maestra PH-01..PH-77, reglamento de 18 reglas, liga con MMR, Retales, pase 40 × 600 XP.",
		decisions = {
			"E-01",
			"E-02",
			"E-03",
			"E-04",
			"E-05",
			"E-06",
			"E-07",
			"E-08",
			"E-09",
			"E-10",
			"E-11",
			"E-13",
			"E-14",
			"D-13",
			"D-14",
			"D-15",
			"D-16",
			"D-17",
			"D-18",
			"D-19",
			"D-20",
			"D-21",
			"D-22",
			"D-23",
			"D-24",
			"D-25",
			"D-26",
			"D-27",
			"D-28",
			"D-29",
			"D-30",
			"D-31",
			"D-32",
			"D-33",
			"D-34",
			"D-35",
			"D-36",
			"D-37",
			"D-38",
			"D-40",
			"D-41",
			"D-42",
		},
	},
	{
		version = "3.0.0",
		date = "2026-11-29",
		reason = "Integración del Volumen III: estadios como datos (§3.23), técnicas exactas y Patio de Entreno, sensación de juego y animación A-01…A-40, tutorial T-01…T-12, avisos N-01…N-24, desbloqueo progresivo, operación en vivo; porterías 40 × 21 a petición del propietario.",
		decisions = {
			"E-16",
			"E-17",
			"E-18",
			"D-43",
			"D-44",
			"D-45",
			"D-46",
			"D-47",
			"D-48",
			"D-49",
			"D-50",
			"D-51",
			"D-52",
			"D-53",
			"D-54",
			"D-55",
			"D-56",
			"D-57",
			"D-58",
			"D-59",
			"D-60",
			"D-61",
			"U-01",
			"U-02",
			"U-03",
			"U-04",
			"U-05",
			"U-06",
			"U-07",
			"U-08",
			"U-09",
			"U-10",
			"U-11",
			"U-17", -- estadios: adaptador de pieles (Playa, Nieve, Tejado), ambiente sincronizado con los peligros y aro del hielo
			"U-15", -- director de dinámicas (de una en una, con calma y bolsas sin repetir) y energía un 50 % más larga
			"U-14", -- Biblia 4D, lote 1: resolvedor único de apariencia, moldes en Roblox (malla importada o maqueta) y lastre
			"U-13", -- pantalla limpia en partido: solo avisos de eventos y goles
			"U-12", -- canchas Amplio (×1,5) y Gigante (×2) con porterías fijas; obstáculos vivos y carretes; rediseño de tela
		},
	},
}

Config.Units = {
	Unit = "stud", -- [E-01 / D-13] unidad única
	CentimetersPerStud = 28, -- [Vol. II §0.2] solo para mostrar conversiones orientativas, nunca para calcular
}

---------------------------------------------------------------------------
-- Red y autoridad (DOC 06 §6.1, §6.7)
---------------------------------------------------------------------------
Config.Net = {
	-- Opciones del spike (DOC 06 §6.1; DOC 09 semanas 1–2):
	--   "SA"     = A) Server Authority completo (AuthorityMode = Server en Studio).
	--   "Hybrid" = B) raíz y manos en el servidor; extremidades visuales en el cliente (E-06). Favorita [H-03].
	--   "C"      = C) propiedad de red del servidor siempre + validación propia.
	AuthorityOption = "Hybrid",
	IntentRateHz = 30, -- [DOC 06 §6.7] con la opción C, un único mensaje no fiable a 30 Hz
	ActionRateLimit = 20, -- [PROTO] acciones discretas por segundo y jugador
	SpeedTolerance = 1.35, -- [PROTO] margen del SanityChecker sobre la velocidad máxima legal por estado
	CorrectionCooldown = 1.0, -- [PROTO] s de propiedad del servidor tras una corrección
	TargetHeartbeat = 59, -- [DOC 06 §6.11] latido ≥ 59 Hz con 8 jugadores
	MaxMispredictionsPerMinute = 2, -- [DOC 08 QA-25] menos de 2 correcciones visibles por minuto
	-- Contrato de mensajes del cliente al servidor (DOC 06 §6.7). limit mensajes cada `per` segundos.
	-- Un exceso se descarta en silencio y cuenta para el SanityChecker.
	Requests = {
		GestureSend = { id = "R-01", limit = 3, per = 5 },
		MarkBall = { id = "R-02", limit = 1, per = 1 },
		PositionPreference = { id = "R-03", limit = 2, per = 10 },
		ReadyUp = { id = "R-04", limit = 1, per = "partido" },
		RematchVote = { id = "R-05", limit = 1, per = "partido" },
		Unstuck = { id = "R-06", limit = 1, per = 15 },
		EquipItem = { id = "R-07", limit = 5, per = 1 },
		SaveOutfit = { id = "R-08", limit = 1, per = 2 },
		PurchaseIntent = { id = "R-09", limit = 1, per = 2 },
		QueueJoin = { id = "R-10", limit = 1, per = 3 },
		QueueLeave = { id = "R-11", limit = 1, per = 3 },
		ClubCreate = { id = "R-12", limit = 1, per = 60 },
		ClubAction = { id = "R-13", limit = 5, per = 10 },
		EmblemSave = { id = "R-14", limit = 1, per = 5 },
		SettingsSave = { id = "R-15", limit = 1, per = 2 },
		ChallengeReroll = { id = "R-16", limit = 1, per = "dia" },
		ClaimReward = { id = "R-17", limit = 10, per = 1 },
		TutorialSkip = { id = "R-18", limit = 1, per = "sesion" },
		CaptureShared = { id = "R-19", limit = 5, per = 60 },
		MuteGestures = { id = "R-20", limit = 10, per = 60 },
		-- [PROTO Vol. III §4.17] Patio de Entreno: entrar en la zona de un ejercicio o salir de ella / de su cola.
		YardJoin = { id = "R-21", limit = 2, per = 3 },
		YardLeave = { id = "R-22", limit = 2, per = 3 },
	},
	-- Mensajes del servidor al cliente (DOC 06 §6.7).
	Events = {
		MatchState = "E-01",
		GameEvent = "E-02",
		FoulCalled = "E-03",
		Progress = "E-04",
		QueueStatus = "E-05",
		EquipConfirmed = "E-06",
		ClubUpdated = "E-07",
		ReplayMarker = "E-08",
		Notice = "E-09",
	},
	ClockSyncHz = 1, -- [DOC 06 §6.7 E-01] sincronización de reloj a 1 Hz
}

---------------------------------------------------------------------------
-- Mundo físico
---------------------------------------------------------------------------
Config.Physics = {
	Gravity = 130, -- [PROTO] studs/s²; el servidor calcula catapultas y pases a partir de este valor (DOC 02 §2.13)
	FloorFriction = 0.6, -- [PROTO]
}

---------------------------------------------------------------------------
-- Cuerpo del Blandito (DOC 02 §2.10–2.11) y movimiento (PH-01..PH-15)
---------------------------------------------------------------------------
Config.Body = {
	Height = 6, -- [E-02] Blandito de 6 studs (1,68 m)
	CenterOfMassHeight = 1.9, -- [DOC 02 §2.10] en el torso inferior (lastre), un tercio de la altura [D-18]
	RootCapsule = { radius = 1.3, height = 5.6 }, -- [DOC 02 §2.10] hitbox competitiva: cápsula de 2,6 × 5,6

	RunSpeed = 16, -- [PH-01] cruzar 112 studs en 7 s
	SprintSpeed = 22, -- [PH-02] 5,1 s en sprint (E-04)
	AccelTime = 0.25, -- [PH-03] aceleración hasta carrera
	BrakeTime = 0.2, -- [PH-04] frenada
	TurnRateDeg = 540, -- [PH-05] grados por segundo
	TurnStumbleAngle = 120, -- [PH-06] giro brusco de más de 120°…
	TurnStumbleSpeedFrac = 0.9, -- [PH-06] …en sprint ≥ 90 %
	JumpHeight = 4, -- [PH-07] no permite saltar una muralla de 6 studs sin ayuda

	StumbleThreshold = 18, -- [PH-12] impacto entre 18 y 30 u → Tambaleo
	FallThreshold = 30, -- [PH-13] impacto > 30 u → Caído
	ThresholdTolerance = 0.4, -- [PH-12/13] rango de prueba ±40 %
	BallImpactFactor = 0.6, -- [PH-11 DERIVADO] masa Blandito : balón = 1 : 0,6
	ImpactCooldown = 0.5, -- [PROTO]
	StumbleDuration = 0.6, -- [DOC 02 §2.11] Tambaleo ≤ 0,6 s

	-- Mezcla de control por estado (DOC 02 §2.11): fracción del control del jugador, fuerza de pose (FP)
	-- y fuerza de equilibrio (FE).
	StateControl = {
		Erguido = { control = 1.0, pose = 1.0, balance = 1.0 },
		Corriendo = { control = 1.0, pose = 1.0, balance = 1.0 },
		Tambaleo = { control = 0.5, pose = 0.45, balance = 0.3 },
		Caido = { control = 0, pose = 0.05, balance = 0 },
		Levantandose = { control = 0, pose = 0.6, balance = 0.5 },
		Aire = { control = 0.3, pose = 0.8, balance = 0.6 },
		Lanzado = { control = 0, pose = 0.15, balance = 0 },
		Agarrado = { control = 0, pose = 0.6, balance = 0.7 },
		Arrastrado = { control = 0, pose = 0.05, balance = 0 },
		Colgado = { control = 0.3, pose = 0.7, balance = 0 },
		Expulsado = { control = 0, pose = 0, balance = 0 },
	},

	GetUpAuto = 1.2, -- [PH-14] solo a los 1,2 s
	GetUpHelped = 0.4, -- [PH-14] con ayuda, 0,4 s
	GetUpProtection = 0.5, -- [PH-15 / D-19] 0,5 s sin poder ser derribado (sí empujado)
	GetUpMinDown = 0.4, -- [DOC 02 §2.11] Caído dura ≥ 0,4 s
	GetUpAnim = 0.35, -- [PROTO] duración visual de Levantándose (se superpone a la protección)
	HardLandingDown = 1.2, -- [DOC 02 §2.13] aterrizaje duro = Caído 1,2 s
	FallenLoseBallCollision = 1.0, -- [DOC 04 §4.3 Vol. I] el caído pierde colisión con el balón tras 1 s
	HardLandingSpeed = 95, -- [PROTO] velocidad vertical de aterrizaje duro
	AirMinTime = 0.15, -- [PROTO]

	-- [U-15] (1-dic) «Quiero que las barritas de energía que tienen los jugadores duren un 50 % más»: todo lo que
	-- gasta energía (sprint, manos, placajes y la muralla, que va sobre el sprint) gasta 1,5 veces menos. La barra y
	-- la recuperación no cambian. PH-09 sigue dentro de su rango (12–30).
	Stamina = {
		Max = 100, -- [PH-08]
		SprintDrain = 20 / 1.5, -- [PH-09 · U-15] sprint continuo de 7,5 s (antes 5 s)
		Regen = 25, -- [PH-10] por segundo…
		RegenDelay = 0.8, -- [PH-10] …tras 0,8 s sin gastar
		CorredorRegenBonus = 0.15, -- [PH-10 / D-15] el Corredor recupera un 15 % más rápido
		MinToSprint = 8, -- [PROTO]
		TackleCost = 14 / 1.5, -- [PROTO · U-15]
		-- Coste por mano según la columna «Resistencia» de la matriz (DOC 02 §2.12), por segundo.
		HandCost = { Baja = 3 / 1.5, Media = 6 / 1.5 }, -- [PROTO · U-15] valores de «Baja» y «Media»
		RivalHoldMultiplier = 2, -- [DOC 02 §2.12] sujetar a un rival: 2× (sobre «Media»)
		WallMultiplier = 1.5, -- [PH-61] la muralla gasta 1,5× (sobre el gasto de sprint)
	},
}
-- [DERIVADO PH-07] potencia de salto para alcanzar JumpHeight con la gravedad configurada.
Config.Body.JumpPower = math.sqrt(2 * Config.Physics.Gravity * Config.Body.JumpHeight)

-- Partes del cuerpo (DOC 02 §2.10). Tamaños en studs y masa relativa (suma 100 %).
Config.BodyParts = {
	Head = { shape = "Ball", size = 2.1, mass = 0.10, collision = "competitiva", layer = "Fisica" },
	UpperTorso = { size = { 2.2, 1.2, 1.4 }, mass = 0.24, collision = "raiz", layer = "Fisica" },
	LowerTorso = { size = { 2.0, 0.8, 1.4 }, mass = 0.28, collision = "raiz", layer = "Fisica" }, -- lastre de arena [D-18]
	UpperArm = { length = 0.9, mass = 0.025, collision = "no", layer = "Visual" },
	LowerArm = { length = 0.8, mass = 0.02, collision = "no", layer = "Visual" },
	Mitt = { shape = "Ball", size = 0.9, mass = 0.015, collision = "agarre", layer = "Fisica" },
	UpperLeg = { length = 0.8, mass = 0.06, collision = "no", layer = "Visual" },
	LowerLeg = { length = 0.7, mass = 0.05, collision = "no", layer = "Visual" },
	Foot = { size = { 0.4, 0.5, 0.8 }, mass = 0.02, collision = "suelo", layer = "Fisica" },
	-- Articulaciones (14 por Blandito, E-06): límites iniciales [HIP].
	Joints = {
		Neck = { kind = "Rotula", cone = 35, twist = 40 },
		Waist = { kind = "Rotula", cone = 25, twist = 30 },
		Shoulder = { kind = "Rotula", cone = 110, twist = 70 },
		Elbow = { kind = "Bisagra", min = 0, max = 135 },
		Wrist = { kind = "Rotula", cone = 30, twist = 0 },
		Hip = { kind = "Rotula", cone = 60, twist = 25 },
		Knee = { kind = "Bisagra", min = 0, max = 120 },
		Ankle = { kind = "Rotula", cone = 20, twist = 0 },
	},
	JointsPerBlandito = 14, -- [DOC 02 §2.10 / E-06]
}

---------------------------------------------------------------------------
-- Dos manos (DOC 02 §2.12) — PH-20..PH-27
---------------------------------------------------------------------------
Config.Hands = {
	ArmLength = 2.2, -- [E-03] el «2,2» del Vol. I es la longitud del brazo en studs
	AssistReach = 4, -- [PH-20 / E-03] alcance asistido de 4 studs desde el hombro
	AssistConeDeg = 35, -- [PH-21] cono de agarre de 35° (semiapertura)
	ServerMaxRange = 5, -- [PH-22 / E-03] el servidor acepta hasta 5 studs…
	LatencyTolerance = 1, -- [PH-22] …más 1 stud por latencia
	QARejectRange = 6, -- [E-03 / QA-01] nunca un agarre a más de 6 studs
	ServerConeToleranceDeg = 10, -- [PROTO] margen por latencia en el cono
	ShoulderHeight = 1.35, -- [DERIVADO DOC 02 §2.10] hombro (y = 3,45) respecto a la raíz (y = 2,1)
	ShoulderOffset = 1.35, -- [DERIVADO] hombro del rig (media anchura del torso superior + brazo)
	CloseTime = 0.12, -- [PH-23] tiempo de cierre de la mano

	GripForce = 1.0, -- [PH-24] fuerzas de agarre
	GripForceRange = { 0.6, 1.6 },
	StruggleRange = { 0.8, 2.0 }, -- [PH-24] forcejeos de 0,8–2,0 s
	RivalHoldMax = 2.0, -- [PH-25] sujetar a un rival: máx. 2,0 s y suelta sola
	DoubleHoldFoulAt = 1.5, -- [PH-26] sujeción doble: falta a los 1,5 s
	AnchoredHoldMax = 2.0, -- [DOC 02 §2.12 fila 15] Rival + Estructura cuenta como sujeción simple
	MaxRivalHandsOnPlayer = 2, -- [DOC 02 §2.2]
	FallenRivalGrace = 0.25, -- [PROTO] margen para no pitar si el rival cae mientras se le sujeta

	-- Multiplicadores de movimiento (columna «Movimiento» de la matriz §2.12)
	CarryOneSpeedMult = 0.9, -- [PH-27] fila 2: llevar de lado −10 %, con sprint
	HugSpeedMult = 0.8, -- [PH-27] fila 6: abrazo −20 %, sin sprint
	HandPassSpeedMult = 0.8, -- fila 7: balón + compañero −20 %
	TowSpeedMult = 0.75, -- fila 3: remolcar −25 %
	HoldRivalSpeedMult = 0.6, -- fila 4: sujetar a un rival −40 %
	ChainCenterSpeedMult = 0.7, -- fila 10: eslabón central −30 %
	HeldByRivalSpeedMult = 0.55, -- [PROTO] quien es sujetado forcejea

	HandPassMaxDistance = 4, -- [DOC 02 §2.12 fila 7] entrega de mano a mano a ≤ 4 studs
	ApartarCooldown = 2, -- [DOC 02 §2.12 fila 8 / D-14] mano sobre un rival con el balón = «Apartar»
	ApartarSpeed = 18, -- [PROTO] empujón corto
	AnchorMax = 3, -- [DOC 02 §2.12 fila 9] anclarse con el balón: máx. 3 s; no te pueden mover
	ReachOutRange = 6, -- [DOC 02 §2.12 / D-20] mano tendida: compañero a menos de 6 studs
	ReachOutHold = 0.35, -- [PROTO] mantener la mano sin objetivo para tenderla

	-- Pase (PH-44): alcance de 12 a 30 studs según la carga de 0,2 a 0,8 s. El servidor calcula la velocidad.
	PassRangeMin = 12,
	PassRangeMax = 30,
	PassChargeMin = 0.2,
	PassChargeMax = 0.8,
	PassAngleDeg = 28, -- [PROTO] ángulo de salida del pase
	ThrowStateTime = 0.2,
	StealContestTime = 0.5, -- [PROTO] robo del balón a quien lo lleva con una mano (jugada 13)
	ShoveSpeed = 22, -- [PROTO]
	RegrabCooldown = 0.25,
	PassWindow = 2.5, -- [PROTO] para registrar first_pass / técnica
	ClimbBoostUp = 40, -- [PROTO] escalar o impulsarse (fila 16)
	ClimbBoostForward = 22,
}

---------------------------------------------------------------------------
-- Balón (DOC 02 §2.5, DOC 04 reglas 2 y 6) — PH-40..PH-44
---------------------------------------------------------------------------
Config.Ball = {
	Diameter = 8, -- [PH-40 / E-02] esfera de 8 studs
	MassRatio = 0.6, -- [PH-11]
	Restitution = 0.35, -- [PH-41] ningún bote cruza el campo solo
	MaxSpeed = 80, -- [PH-42]
	StuckTime = 3, -- [PH-43] atascado más de 3 s → bote neutral
	StuckSpeed = 1.5, -- [PROTO]
	NeutralDropHeight = 10, -- [DOC 04 regla 6] el balón cae desde 10 studs y nadie lo toca hasta que bota
	OutOfBoundsInset = 10, -- [DOC 04 regla 6] si sale, cae a 10 studs hacia dentro del punto más cercano
	Friction = 0.55, -- [PROTO]
	LinearDamping = 0.55, -- [PROTO] «mucho amortiguamiento» (1/s, horizontal)
	AngularDamping = 2.5, -- [PROTO]
	MaxSpin = 8, -- [DOC 02 §2.5] sin efecto Magnus
}

---------------------------------------------------------------------------
-- Placajes (DOC 02 §2.3; DOC 04 regla 10) — PH-30..PH-35
---------------------------------------------------------------------------
Config.Tackle = {
	PushRange = 4.2, -- [PROTO] empujón por contacto
	HitRange = 4.6, -- [PROTO] alcance de la embestida
	SprintFracRequired = 0.7, -- [PH-30]
	Window = 0.25, -- [PH-31]
	FailDown = 0.8, -- [PH-32] fallo en carrera
	DiveDown = 1.5, -- [PH-32] fallo en plancha
	DoubleWindow = 0.3, -- [PH-33]
	Cooldown = 1.5, -- [PH-34]
	NonCarrierBallMax = 21, -- [PH-35 / E-05] placar sin balón solo si el balón está a ≤ 21 studs
	BehindConeDeg = 90, -- [DOC 04 regla 10.3] cono trasero de 90° (±45°), solo a jugadores sin balón [D-16]
	DiveWindow = 0.4, -- [PROTO]
	DiveRadiusMult = 1.6, -- [PROTO] «derribo amplio»
	LungeSpeed = 30, -- [PROTO]
	DiveSpeed = 34,
	DiveUp = 12,
	KnockSpeed = 26, -- [PROTO] impulso del derribo
}

---------------------------------------------------------------------------
-- Catapulta (DOC 02 §2.13) — PH-50..PH-54
---------------------------------------------------------------------------
Config.Catapult = {
	ChargeMin = 0.4, -- [PH-50]
	ChargeMax = 1.2,
	RangeMin = 15, -- [PH-51] la carga fija el alcance entre 15 y 50 studs
	RangeMax = 50,
	MuelleChargeBonus = 0.2, -- [PH-52] el Muelle carga un 20 % más rápido…
	MuelleRangeBonus = 5, -- [PH-52] …y con 5 studs más de alcance (55)
	TripleRangeBonus = 0.2, -- [DOC 02 §2.13] tercero que ancla al lanzador: +20 % de alcance
	PitchMinDeg = 25, -- [DOC 02 §2.13] el ángulo sale de la inclinación de la cámara, limitado a 25°–60°
	PitchMaxDeg = 60,
	CancelWindow = 0.3, -- [PH-53]
	LauncherCooldown = 3, -- [PH-54] el lanzador no puede volver a lanzar en 3 s
	ProjectileCooldown = 2, -- [PH-54] el proyectil no puede ser lanzado hasta 2 s después de aterrizar
	LiftHeight = 4.5, -- [PROTO] altura del proyectil sobre el lanzador al cargar
	FlightGrace = 1.0, -- [PROTO] margen tras aterrizar para que cuente como Trapogol
	MatBounceBoost = 1.15, -- [PROTO] rebote en colchoneta
	MaxFlightTime = 4,
	CollisionStumble = true, -- [DOC 02 §2.13] choque en vuelo con un rival: los dos en Tambaleo
}

---------------------------------------------------------------------------
-- Cadenas y murallas (DOC 02 §2.14) — PH-60..PH-62
---------------------------------------------------------------------------
Config.Chain = {
	MinMembers = 2, -- [PH-60] de 2 a 4 Blanditos
	MaxMembers = 4,
	TechniqueMinMembers = 3, -- [PROTO P-08] la técnica «Cadena» cuenta desde 3 eslabones
	LinkLength = 3, -- [PH-60] cada eslabón es un muelle de 3 studs
	LinkStiffness = 120, -- [PROTO] «tiene holgura pero no se rompe con un empujón normal»
	CenterStability = 1.5, -- [DOC 02 §2.4 Vol. I] el centro da estabilidad
	ExtremeSlack = 1.0, -- [PROTO] holgura extra de los extremos
	WhipMultiplier = 1.5, -- [PH-62] el último eslabón sale a 1,5× la velocidad de sprint
	WhipUp = 14, -- [PROTO]
	WhipTurnRateDeg = 180, -- [PROTO] giro del ancla en sprint que dispara el látigo
}

Config.Wall = {
	MinMembers = 2, -- [DOC 02 §2.14] 2 o más enlazados…
	AutoMaxSpeed = 4, -- […] moviéndose a menos de 4 studs/s
	MaxDuration = 4, -- [PH-61]
	StaminaMultiplier = 1.5, -- [PH-61]
	Cooldown = 3, -- [PH-61]
	SpeedMult = 0.22, -- [DERIVADO] «muralla móvil» (jugada 12): 16 × 0,22 ≈ 3,5 studs/s, por debajo de los 4 de activación
	ThresholdMult = 3, -- [PROTO] los cuerpos se suman: inmune a empujones e impactos simples
	WidthPerMember = 3, -- [DOC 02 §2.14] cuatro Blanditos ocupan 12 de los 64 studs
}

---------------------------------------------------------------------------
-- Campo reglamentario (DOC 04 §4.8; DOC 03 §3.13) — E-04
---------------------------------------------------------------------------
Config.Field = {
	Length = 112, -- [E-04] 112 × 64 studs
	Width = 64,
	WallHeight = 6, -- [DOC 04 §4.8] paredes hinchables de 6 studs
	CeilingHeight = 40, -- [DOC 04 §4.8] techo invisible a 40 studs (por encima del larguero de 21)
	-- [U-01 / U-03 / U-04] Peticiones del propietario sobre la portería del DOC 04 §4.8 (20 × 14): 40 × 42
	-- (29-nov), 40 × 21 (30-nov) y, después, la mitad más de alto y la mitad más de largo: 60 × 31,5.
	-- El fondo no cambia. Ver docs/DECISION_LOG.md (sección 7).
	-- [U-09] (30-nov) «hazlas un tercio de tamaño más pequeñas»: 60 × 31,5 × 2/3 = 40 × 21.
	GoalWidth = 40,
	GoalHeight = 21,
	GoalDepth = 6,
	-- [P-40 CONFLICTO-V2] Con 6 studs de fondo un balón de 8 no puede cruzar entero el plano (regla 7.1).
	-- La red del fondo es elástica: su colisión está a GoalNetDepth. Ver docs/DECISION_LOG.md.
	GoalNetDepth = 9,
	PostThickness = 1,
	-- [U-02 / U-05 DERIVADO] El área (32 × 14 en el DOC 04 §4.8) tiene que abrazar la portería: con una boca de 60
	-- en un campo de 64, el área ocupa todo el ancho. El fondo de 14 no cambia.
	AreaWidth = 64,
	AreaDepth = 14,
	CenterCircleRadius = 14, -- [DOC 04 §4.8 / E-05] círculo central de radio 14 = distancia de respeto
	BoundaryHeight = 60, -- [PROTO] pared invisible por encima del techo de juego
	BenchOffset = Vector3.new(0, 0, 44), -- [PROTO] banquillo (Expulsado) junto a la banda
	-- [U-09] «Quiero que solo exista el campo grande»: el mapa base (112 × 64, coordenadas del §3.23) se juega
	-- siempre a escala 2 (224 × 128). Porterías, áreas, círculo central y Blanditos no se escalan.
	PlayScale = 2,
	-- [U-17] Separación entre estadios del mismo servidor, a lo largo de X (MatchService.allocateOrigin). La piel de
	-- un estadio no puede pasar de la mitad de esta distancia (StadiumSkins.NeighbourMargin) o invadiría al vecino.
	ArenaSpacing = 420,
	-- [U-12] (30-nov) «Son muy pequeñas las canchas… el primer estadio, la mitad más de lo de ahorita; el otro, el doble
	-- de largo y el doble de ancho. Las porterías, del mismo tamaño.» Dos canchas sobre el mismo mapa base:
	-- Amplio = 1,5 × la actual (escala 3 → 336 × 192) y Gigante = 2 × la actual (escala 4 → 448 × 256).
	-- Porterías, áreas, círculo central y Blanditos no se escalan. `speedMult` acelera un poco a todos (también a
	-- los bots) para que cruzar la cancha siga siendo una carrera y no una caminata; el balón no cambia.
	PlaySizes = {
		Order = { "Amplio", "Gigante" },
		Default = "Amplio",
		-- kickMult: la patada al balón suelto llega más lejos. chasers: cuántos van a por el balón (Arcade.Spacing).
		-- botShotReach: los bots tiran desde más lejos (distancias de tiro × este valor).
		-- carryMult: el balón caliente (BallFeel.carryMax) tarda algo más en quemar; si no, en la Gigante nadie llegaba
		-- a distancia de tiro antes de perderlo (auditoría U-12: 1,3 goles por partido).
		Amplio = { scale = 3, label = "Amplio", speedMult = 1.12, extraBumpers = 1, carryMult = 1.25, botShotReach = 1.1, kickMult = 1.06 },
		Gigante = { scale = 4, label = "Gigante", speedMult = 1.25, extraBumpers = 2, carryMult = 1.5, botShotReach = 1.2, kickMult = 1.12, chasers = 3 },
	},
	-- Los equipos: Tomate en el campo izquierdo (−X), Cielo en el derecho (+X) (DOC 04 §4.8).
}

---------------------------------------------------------------------------
-- Posiciones (DOC 04 §4.11; E-09)
---------------------------------------------------------------------------
Config.Positions = {
	Order = { "Ancla", "Muelle", "Corredor" },
	Ancla = { count = 1, label = "Portero-Ancla", icon = "⚓" }, -- único que abraza y permanece en su área
	Muelle = { count = 1, label = "Muelle", icon = "🌀" }, -- carga un 20 % más rápido, +5 studs
	Corredor = { count = 2, label = "Corredor", icon = "👟" }, -- icono «Zapatilla»; recupera un 15 % más rápido
	-- [E-09] En el descanso el sistema PROPONE un cambio que el jugador acepta o rechaza en 5 s.
	HalftimeProposal = true,
	HalftimeProposalTime = 5,
	-- [DOC 04 §4.11] Casual: si nadie elige portero, lo es el jugador más cercano a su portería.
	-- Ranked: el reparto sale de las preferencias declaradas en la cola (3 funciones ordenadas).
}

---------------------------------------------------------------------------
-- Partido y reglamento (DOC 04 §4.9) — PH-70..PH-77
---------------------------------------------------------------------------
Config.Match = {
	TeamSize = 4, -- [CANON regla 3]
	HalfDuration = 150, -- [PH-70] dos mitades de 2:30
	HalftimeDuration = 10, -- [PH-70] descanso de 10 s
	StoppageCap = 30, -- [PH-71] el reloj detenido no supera 30 s en total
	RectaFinalDuration = 30, -- [E-08 / D-41] los últimos 30 s: música, cámara y comentaristas, nunca las reglas
	GoalPoints = 1, -- [regla 7.2]
	TrapogolPoints = 2, -- [regla 7.3, HIP H-02]
	GoldenGoalDuration = 60, -- [PH-72]
	FoulsForSinBin = 3, -- [PH-73 / regla 14]
	SinBinDuration = 20, -- [PH-73] sin bot; al volver, la cuenta empieza de cero
	RespectDistance = 14, -- [PH-74 / E-05 / D-42] saque y tiro libre
	RespectTime = 3, -- [regla 5.2 / 13.4] hasta que el balón se mueva (o salga del círculo) o pasen 3 s
	OwnAreaMaxTime = 3, -- [PH-75 / regla 12.2] permanencia en el área = sexta falta [D-17]
	OutOfFieldRespawn = 3, -- [PH-76] reaparición tras salir del campo
	DisconnectBotDelay = 5, -- [PH-77 / regla 17.1]
	RejoinWindow = 60, -- [PH-77 / regla 17.2]
	InactivityBotAfter = 30, -- [regla 15.1] sin entrada durante 30 s → un bot toma el control
	AdvantageTime = 2, -- [regla 13.2] ley de la ventaja
	KickoffDropHeight = 10, -- [regla 5.1 / D-23] saque neutral: el balón cae desde 10 studs en el centro
	FreeKickAreaEdgeInset = 1, -- [regla 13.3] falta dentro del área rival → en el borde del área
	-- Regla 16: Casual acaba en empate tras el gol de oro [D-25]; Ranked y torneos van a tiros 1v1.
	ShootoutModes = { Ranked = true, Torneo = true },
	ShootoutRounds = 3, -- [regla 16.4] tres rondas por equipo, alternas
	ShootoutTime = 8, -- [regla 16.4] 8 s, Corredor desde el centro con el balón abrazado
	ShootoutSuddenDeathMax = 10, -- [PROTO] tope de seguridad de la muerte súbita
	RankedBotTeamLossFactor = 0.5, -- [regla 17.3] con un bot, se pierde solo la mitad de los PL
	UnstuckDelay = 3, -- [regla 18.1] «Desatascar» reaparece en su línea de portería en 3 s…
	UnstuckCooldown = 15, -- […] con 15 s de enfriamiento
	LoadWaitMax = 15, -- [DOC 06 §6.10 / P-05] los que no lleguen en 15 s se sustituyen por bots

	PresentationDuration = 8, -- [DOC 05 P-05] 8 s; si los 8 pulsan «Listo» empieza antes
	KickoffCountdown = 2.0, -- [PROTO]
	GoalCelebration = 3.0, -- [DOC 12 F] celebraciones de 3,0 s fijos
	GoalReplay = 4.0, -- [DOC 05 P-06/P-07] repetición de 4 s que se salta
	FoulSetup = 2.0, -- [PROTO]
	FoulCardDuration = 1.5, -- [DOC 04 §4.10] tarjeta de 1,5 s
	PostMatchReplay = 10, -- [DOC 05 P-07] jugada del partido, 10 s
	ResultsDuration = 25, -- [DOC 05 P-08] resultados ≤ 25 s
	FinalDuration = 2.5,
	RematchVoteWindow = 10, -- [DOC 05 P-08] revancha si al menos 6 de 8 aceptan en 10 s
	RematchMinAccept = 6,
	RematchMinFraction = 0.75, -- [DERIVADO] 6/8 cuando hay menos de 8 humanos
}

---------------------------------------------------------------------------
-- Estadios (DOC 03 §3.9–3.13): campo base + elementos como datos + piel + ambiente
---------------------------------------------------------------------------
Config.Stadiums = {
	Order = { "Playa", "Nieve", "Tejado", "Luna", "Volcan", "Disco", "Marino", "Selva" },
	-- Reglas para cualquier elemento móvil [D-40]: simétrico, anunciado ≥ 2 s, periódico (reloj del servidor),
	-- moderado (tambalea o lanza, nunca derriba) y neutral con la portería.
	MinWarning = 2,
	-- [Vol. III DOC 03 §3.23 / D-59] Cada estadio es un StadiumDefinition: datos sobre el campo base de 112 × 64.
	-- Coordenadas del MAPA en studs: origen en la esquina superior izquierda (lado de Tomate), x a lo largo
	-- (0–112) y z a lo ancho (0–64). Logic/StadiumDefinition las pasa al espacio local del campo
	-- (centro = 0, Tomate en −X): local = (x − 56, z − 32).
	-- Simetría (QA-21): Playa y Nieve por espejo; Tejado por giro de 180° → (112 − x, 64 − z).
	Playa = {
		concept = "Castillo hinchable a la orilla de un mar de gelatina",
		release = "Lanzamiento",
		enabled = true,
		symmetry = "Espejo",
		elements = {
			{
				kind = "Ola", -- [§3.23 F-08]
				zone = "Bandas", -- las dos bandas a la vez, todo el largo
				bands = { { z0 = 0, z1 = 8 }, { z0 = 56, z1 = 64 } }, -- [§3.23] z 0–8 y z 56–64
				bandWidth = 8,
				period = 30, -- [§3.23] en 30, 60, 90, 120 y 150 s de cada mitad
				phase = 0,
				warning = 3, -- [§3.23] espuma y bocina
				effect = "Tambaleo", -- empuja hacia el centro; nunca Caída
				push = 14, -- [§3.23] empuje de 14 u hacia el centro (sustituye al [PROTO] de 30)
				ballPush = 6, -- [§3.23] el balón recibe 6 u
				duration = 1.2, -- [PROTO]
			},
		},
		structures = { -- [§3.23] torres con flotador: estructuras agarrables de radio 3
			{ kind = "FlotadorTorre", at = { 4, 4 }, radius = 3 },
			{ kind = "FlotadorTorre", at = { 108, 4 }, radius = 3 },
			{ kind = "FlotadorTorre", at = { 4, 60 }, radius = 3 },
			{ kind = "FlotadorTorre", at = { 108, 60 }, radius = 3 },
		},
		colors = {
			sand = Color3.fromRGB(244, 217, 160), -- #F4D9A0 Arena
			jelly = Color3.fromRGB(95, 211, 201), -- #5FD3C9 Gelatina
			coral = Color3.fromRGB(255, 122, 89), -- #FF7A59 Coral
		},
		music = "SurfPop",
	},
	Nieve = {
		concept = "Iglú de goma gigante con pista de patinaje de plástico",
		release = "Lanzamiento",
		enabled = true,
		symmetry = "Espejo",
		elements = {
			{
				kind = "Hielo", -- [§3.23 F-09] fijo: sin línea de tiempo
				zone = "Circulo",
				center = { 56, 32 }, -- [§3.23] círculo del centro
				radius = 18, -- [§3.23]
				period = 0,
				traction = 0.25, -- [§3.23 HIP] fricción al 25 % de la normal: giros amplios
				tackleSlideMult = 1.4, -- [PROTO] placajes que deslizan
			},
		},
		structures = { -- [§3.23] muñecos de nieve agarrables
			{ kind = "MunecoNieve", at = { 5, 5 }, radius = 2 },
			{ kind = "MunecoNieve", at = { 107, 5 }, radius = 2 },
			{ kind = "MunecoNieve", at = { 5, 59 }, radius = 2 },
			{ kind = "MunecoNieve", at = { 107, 59 }, radius = 2 },
		},
		colors = {
			snow = Color3.fromRGB(243, 247, 251), -- #F3F7FB Nieve
			ice = Color3.fromRGB(155, 211, 242), -- #9BD3F2 Hielo
			scarf = Color3.fromRGB(217, 69, 79), -- #D9454F Bufanda
		},
		music = "Polka",
	},
	Tejado = {
		concept = "La azotea de la tienda, de noche, con la ciudad al fondo",
		release = "Mes1", -- [DOC 07 §7.15] Mes 1
		enabled = true, -- activado para pruebas internas; DOC 07 §7.15 lo publica en el Mes 1
		symmetry = "Giro180",
		elements = {
			{
				kind = "Canon", -- [§3.23 F-10]
				zone = "Chorro",
				period = 20, -- [§3.23] los dos a la vez
				phase = 0,
				warning = 2, -- [§3.23] luz roja y silbido
				jetWidth = 6, -- [§3.23] chorro de 6 studs de ancho
				landingRadius = 4, -- [§3.23] zona de aterrizaje de radio 4
				cannons = {
					{ id = "A", origin = { 28, 3 }, target = { 80, 44 } }, -- [§3.23] lanza hacia el campo rival de Tomate
					{ id = "B", origin = { 84, 61 }, target = { 32, 20 } }, -- [§3.23] pareja por giro de 180°
				},
				flightTime = 1.3, -- [PROTO] trayectoria fija: siempre el mismo tiempo de vuelo hasta la diana
			},
		},
		structures = { -- [§3.23] antenas y chimeneas agarrables
			{ kind = "Antena", at = { 6, 6 }, radius = 0.5 },
			{ kind = "Antena", at = { 106, 58 }, radius = 0.5 },
			{ kind = "Chimenea", at = { 56, 2 }, radius = 1.5 },
			{ kind = "Chimenea", at = { 56, 62 }, radius = 1.5 },
		},
		decor = { "Tendedero" }, -- [DOC 03 §3.12] fuera del campo, sin efecto
		colors = {
			night = Color3.fromRGB(30, 34, 64), -- #1E2240 Noche
			neonPink = Color3.fromRGB(255, 79, 163), -- #FF4FA3 Neón rosa
			neonCyan = Color3.fromRGB(63, 224, 255), -- #3FE0FF Neón cian
			amber = Color3.fromRGB(255, 197, 107), -- #FFC56B Foco
		},
		music = "FunkNocturno",
	},
	-- [U-06] Estadios nuevos del modo arcade (petición del propietario, 30-nov-2026). Jugables en la vista previa;
	-- en Roblox quedan fuera de la rotación (`enabled = false`) hasta tener arte y física probados en Studio.
	Luna = {
		concept = "Cancha de fieltro gris en la Luna, con la Tierra de fondo",
		release = "Arcade",
		enabled = false,
		symmetry = "Espejo",
		elements = {
			{ kind = "Gravedad", zone = "Todo", period = 0, gravity = 0.45 }, -- saltos y balones lentos y altos
		},
		structures = {
			{ kind = "Roca", at = { 30, 16 }, radius = 2.5 },
			{ kind = "Roca", at = { 82, 16 }, radius = 2.5 },
			{ kind = "Roca", at = { 30, 48 }, radius = 2.5 },
			{ kind = "Roca", at = { 82, 48 }, radius = 2.5 },
		},
		colors = {
			dust = Color3.fromRGB(200, 204, 214),
			space = Color3.fromRGB(16, 18, 40),
			earth = Color3.fromRGB(70, 150, 230),
		},
		music = "Espacial",
	},
	Volcan = {
		concept = "Isla de gelatina de fresa con géiseres que soplan",
		release = "Arcade",
		enabled = false,
		symmetry = "Espejo",
		elements = {
			{
				kind = "Geiser",
				zone = "Puntos",
				period = 15,
				phase = 0,
				warning = 2, -- burbujas y silbido
				radius = 4,
				up = 55, -- lanza hacia arriba lo que esté encima: nunca derriba
				geysers = { { 28, 32 }, { 84, 32 } },
			},
		},
		structures = {
			{ kind = "Roca", at = { 56, 6 }, radius = 2 },
			{ kind = "Roca", at = { 56, 58 }, radius = 2 },
		},
		colors = {
			lava = Color3.fromRGB(255, 90, 70),
			rock = Color3.fromRGB(70, 50, 60),
			glow = Color3.fromRGB(255, 190, 80),
		},
		music = "Tambores",
	},
	Disco = {
		concept = "Pista de baile hinchable con luces y aceleradores",
		release = "Arcade",
		enabled = false,
		symmetry = "Espejo",
		elements = {
			{ kind = "Pista", zone = "Todo", period = 8, phase = 0, warning = 0 }, -- el suelo cambia de color cada 8 s
			{
				kind = "Acelerador",
				zone = "Puntos",
				period = 0,
				radius = 3,
				boost = 1.5, -- ×1,5 de velocidad durante 1,5 s al pisarlo
				duration = 1.5,
				pads = { { 40, 20 }, { 72, 20 }, { 40, 44 }, { 72, 44 } },
			},
		},
		structures = {},
		colors = {
			pink = Color3.fromRGB(255, 79, 163),
			cyan = Color3.fromRGB(63, 224, 255),
			gold = Color3.fromRGB(255, 205, 70),
		},
		music = "Disco",
	},
	-- [U-08] Marino y Selva (mapas del tablero «Proyecto Alejandría»). Solo vista previa por ahora (`enabled = false`).
	Marino = {
		concept = "Fondo marino con corales, burbujas y rayos de sol",
		release = "Arcade",
		enabled = false,
		symmetry = "Espejo",
		elements = {
			{ kind = "Gravedad", zone = "Todo", period = 0, gravity = 0.7 }, -- el agua frena los saltos
		},
		structures = {
			{ kind = "Roca", at = { 34, 14 }, radius = 2.2 },
			{ kind = "Roca", at = { 78, 14 }, radius = 2.2 },
			{ kind = "Roca", at = { 34, 50 }, radius = 2.2 },
			{ kind = "Roca", at = { 78, 50 }, radius = 2.2 },
		},
		colors = {
			water = Color3.fromRGB(22, 120, 190),
			coral = Color3.fromRGB(255, 120, 140),
			light = Color3.fromRGB(170, 240, 255),
		},
		music = "Marino",
	},
	Selva = {
		concept = "Claro de selva con troncos, lianas y hojas saltarinas",
		release = "Arcade",
		enabled = false,
		symmetry = "Espejo",
		elements = {
			{
				kind = "Acelerador",
				zone = "Puntos",
				period = 0,
				radius = 3,
				boost = 1.5,
				duration = 1.5,
				pads = { { 56, 16 }, { 56, 48 } }, -- hojas que impulsan
			},
		},
		structures = {
			{ kind = "Roca", at = { 26, 32 }, radius = 2.4 },
			{ kind = "Roca", at = { 86, 32 }, radius = 2.4 },
		},
		colors = {
			leaf = Color3.fromRGB(60, 190, 90),
			bark = Color3.fromRGB(110, 70, 40),
			light = Color3.fromRGB(255, 240, 160),
		},
		music = "Selva",
	},
}

---------------------------------------------------------------------------
-- Bots (DOC 04 §4.15) — IA por utilidad con pizarra por equipo [D-33]
---------------------------------------------------------------------------
Config.Bots = {
	PerceptionHz = 10, -- [DOC 04 §4.15]
	DecisionHz = 10,
	NamePrefix = "Bot", -- [§4.15] su nombre empieza por «Bot» y llevan un botón cosido en el pecho
	Levels = {
		Pelusa = { reaction = 0.6, aimErrorDeg = 20, techniqueUse = 0.05, order = 1 },
		Boton = { reaction = 0.45, aimErrorDeg = 12, techniqueUse = 0.3, order = 2 },
		Hilo = { reaction = 0.35, aimErrorDeg = 7, techniqueUse = 0.6, order = 3 },
		Aguja = { reaction = 0.25, aimErrorDeg = 4, techniqueUse = 1.0, order = 4 },
	},
	LevelOrder = { "Pelusa", "Boton", "Hilo", "Aguja" },
	LevelLabels = { Pelusa = "Pelusa", Boton = "Botón", Hilo = "Hilo", Aguja = "Aguja" },
	-- [PROTO] el nivel sale del MMR medio del partido; los novatos (pocas partidas) juegan contra Pelusa.
	NoviceMatches = 10,
	LevelMMR = { Boton = 0, Hilo = 1450, Aguja = 1700 },
	CorredorTackleRange = 8, -- [§4.15] placar al portador si está a menos de 8 studs
	MuelleCatapultPartner = 4, -- [§4.15] catapulta si hay un compañero a menos de 4 studs
	PassPressureRange = 12, -- [PROTO]
	HoldRivalMax = 1.1, -- [PROTO] nunca llegan a la falta de 1,5 s
	TutorialLetScore = true, -- [§4.15] los entrenadores dejan marcar al menos una vez…
	TutorialMissFirstTackle = true, -- […] y fallan su primer placaje de forma visible
}

---------------------------------------------------------------------------
-- Emparejamiento (DOC 04 §4.12; DOC 06 §6.9)
---------------------------------------------------------------------------
Config.Matchmaking = {
	CasualWindowStart = 100, -- [§4.12.5] ±100 de MMR…
	CasualWindowGrowth = 100, -- […] que se amplía cada 10 s
	WindowInterval = 10,
	BotFillAt = 45, -- [§4.12.5] bots a los 45 s (Casual)
	RankedWindowStart = 150, -- [§4.12.6] ±150 que crece…
	RankedWindowMax = 400, -- […] hasta ±400 a los 90 s
	RankedMaxWait = 90, -- después se ofrece Casual
	GroupVsSoloMMR = 100, -- [§4.12.4] un grupo de 4 sin rivales en grupo juega con +100 de MMR
	PingWindowStart = 0.12, -- [PROTO]
	PingWindowGrowth = 0.05,
	StudioBotFillAt = 3, -- [PROTO] solo en Studio
	TicketTTL = 120, -- [DOC 06 §6.9] 120 s por ticket, renovada mientras espera
	LockTTL = 5, -- [DOC 06 §6.9] 5 s, renovado
	AssignTTL = 60, -- [DOC 06 §6.9] mm:assign:{ticketId}
	RematchTTL = 60, -- [DOC 06 §6.9] rematch:{matchId}
	TeleportRetries = 2, -- [DOC 05 P-04] reintento automático (2) y vuelta a la cola sin perder el sitio
}

---------------------------------------------------------------------------
-- Liga individual (DOC 04 §4.12) [D-30]
---------------------------------------------------------------------------
Config.League = {
	Divisions = { "Algodon", "Lana", "Pana", "Terciopelo", "Seda" },
	DivisionLabels = { Algodon = "Algodón", Lana = "Lana", Pana = "Pana", Terciopelo = "Terciopelo", Seda = "Seda" },
	Subdivisions = { "III", "II", "I" }, -- [§4.12] Seda: clasificación abierta
	PointsPerSubdivision = 100, -- [§4.12] cada subdivisión tiene 100 PL
	DivisionMMR = { Algodon = 0, Lana = 1200, Pana = 1400, Terciopelo = 1600, Seda = 1800 }, -- MMR esperado
	StartMMR = 1500, -- [§4.12] empieza en 1.500…
	StartUncertainty = 350, -- [PROTO] …con incertidumbre alta…
	MinUncertainty = 60, -- [PROTO] …que se reduce partida a partida
	UncertaintyDecay = 0.92, -- [PROTO]
	EloScale = 400, -- [§4.12] E = 1 / (1 + 10^((Rrival − Rpropio) / 400))
	K = { first = 48, firstMatches = 10, mid = 32, midMatches = 50, late = 20, seda = 16 }, -- [§4.12]
	WinPL = 20, -- [§4.12] victoria +20 de base
	LossPL = -16, -- [§4.12] derrota −16 de base
	DrawPL = 0, -- [PROTO] Ranked no acaba en empate (tiros 1v1); por seguridad
	PLAdjustMax = 6, -- [§4.12] ajuste de ±6 según la distancia al MMR esperado
	PLAdjustSpan = 200, -- [PROTO] distancia de MMR que da el ajuste completo
	PromotionProtection = 3, -- [§4.12] protección de 3 partidas al subir de división
	PlacementMatches = 5, -- [§4.12] 5 partidas de colocación
	RankedMinLevel = 10, -- [§4.12 / D-29] acceso a Ranked: nivel 10…
	RankedMinMatches = 20, -- […] y 20 partidas jugadas
	SeasonWeeks = 8, -- [§4.12]
	SeasonMMRCompress = 0.25, -- [§4.12] al cerrar, el MMR se acerca un 25 % a 1.500
	SeasonUncertaintyBump = 60, -- [PROTO] «la incertidumbre sube un poco»
	SeasonDivisionDrop = 1, -- [§4.12] la división visible baja una (Seda → Terciopelo I)
	SedaTopBadge = 100, -- [§4.12] top 100 con insignia
	SeasonEpoch = 1764547200, -- 2025-12-01 00:00 UTC [PROTO]; la Temporada 1 empieza con el lanzamiento
}

---------------------------------------------------------------------------
-- Liga de clubes (DOC 04 §4.12; DOC 06 §6.9) [D-31]
---------------------------------------------------------------------------
Config.ClubLeague = {
	BestWins = 10, -- [§4.12] las 10 mejores victorias de la semana…
	MinMembersSameTeam = 2, -- […] con al menos 2 miembros en el mismo equipo
	CasualPoints = 10, -- 10 puntos en Casual…
	RankedPoints = 15, -- …15 en Ranked…
	MaxWeekly = 150, -- …como máximo 150 por semana
	Divisions = { "Hilvan", "Pespunte", "PuntoDeCruz", "Bordado", "AltaCostura" },
	DivisionLabels = {
		Hilvan = "Hilván",
		Pespunte = "Pespunte",
		PuntoDeCruz = "Punto de Cruz",
		Bordado = "Bordado",
		AltaCostura = "Alta Costura",
	},
	PromoteShare = 0.2, -- [§4.12] sube el 20 % mejor…
	RelegateShare = 0.2, -- […] y baja el 20 % peor
	WeekStartsMonday = true, -- [§4.12] jornada de lunes a domingo
	FlushInterval = 300, -- [DOC 06 §6.9] volcado de MemoryStore al registro del club cada 5 min
	WeekKeyGrace = 7 * 24 * 3600, -- [DOC 06 §6.9] caduca al cierre de la semana + 7 días
	WeeklyChallengePoints = 100, -- [DOC 07 §7.7] reto de club semanal
}

---------------------------------------------------------------------------
-- Clubes (DOC 04 §4.14; DOC 12 §12.18) [D-32]
---------------------------------------------------------------------------
Config.Club = {
	MinLevel = 5, -- [§4.14] gratis desde el nivel 5
	MaxMembers = 40,
	Ranks = { "Presidente", "Capitan", "Jugador", "Aspirante" },
	RankLabels = { Presidente = "Presidente", Capitan = "Capitán", Jugador = "Jugador", Aspirante = "Aspirante" },
	Types = { "Abierto", "Solicitud", "Cerrado" }, -- [§4.14]
	NameMin = 3,
	NameMax = 20, -- [§4.14] único sin distinguir mayúsculas ni acentos
	RenamesPerSeason = 1, -- [§4.14] el Presidente puede renombrarlo una vez por temporada
	InviteRecentDays = 7, -- [§4.14] amigos o jugadores con los que se compartió partido en 7 días
	AspiranteToJugadorMatches = 5, -- [§4.14]
	MaxClubLevel = 20, -- [§4.14] nivel 1 a 20 con puntadas
	PuntadasPerLevel = 500, -- [PROTO]
	PuntadasPerWinTogether = 10, -- [PROTO]
	PuntadasPerJornadaPoint = 1, -- [PROTO]
	AltKitLevel = 4, -- [DOC 12 §12.18] uniforme alternativo en el nivel 4
	CollectiveCelebrationLevel = 10, -- [§4.14] celebración colectiva gratuita en el nivel 10
	BannerSlotsPerLevels = 5, -- [PROTO] un hueco de banner más cada 5 niveles
	InactiveDays = 60, -- [§4.14] inactivos más de 60 días pasan a «exjugadores»
	PresidentInactiveDays = 30, -- [§4.14] presidencia al Capitán más antiguo
	DissolveConfirmations = 2, -- [§4.14] confirmación doble
	CaptainWeeksForArmband = 4, -- [DOC 12 C] Brazalete de Capitán
	-- Matriz de permisos (DOC 04 §4.14). "jugador_aspirante" = solo sobre Jugadores y Aspirantes.
	Permissions = {
		jugar = { Presidente = true, Capitan = true, Jugador = true, Aspirante = true },
		invitar = { Presidente = true, Capitan = true, Jugador = true, Aspirante = false },
		aceptar = { Presidente = true, Capitan = true, Jugador = false, Aspirante = false },
		expulsar = { Presidente = true, Capitan = "jugador_aspirante", Jugador = false, Aspirante = false },
		rangos = { Presidente = true, Capitan = "ascender_a_jugador", Jugador = false, Aspirante = false },
		emblema = { Presidente = true, Capitan = false, Jugador = false, Aspirante = false },
		copa = { Presidente = true, Capitan = true, Jugador = false, Aspirante = false },
		disolver = { Presidente = true, Capitan = false, Jugador = false, Aspirante = false },
	},
}

Config.Emblem = {
	Symbols = 40, -- [DOC 04 §4.5 Vol. I]
	Shapes = 12,
	Colors = 16,
	Patterns = 10,
}

---------------------------------------------------------------------------
-- Torneos (DOC 04 §4.13)
---------------------------------------------------------------------------
Config.Tournaments = {
	CopaFinDeSemana = {
		teams = 8, -- 8 equipos, eliminatoria a partido único (3 rondas)
		rounds = 3,
		days = { 6, 7 }, -- sábado y domingo (1 = lunes)
		slotsPerDay = 3, -- 3 franjas por región
		champion = "logro_corona_carton",
		finalistBadge = "insignia_finalista_copa",
	},
	CopaClubes = { groupSize = 4, quarterly = true, champion = "fx_lluvia_trofeos", crestStar = true },
	LigaAmigos = { privateServer = true, countsForRanked = false },
	IncompleteGrace = 120, -- [DOC 05 P-14] 2 min de gracia y luego se completa desde la cola individual
	-- Ningún torneo cobra inscripción ni da ventajas de juego (DOC 04 §4.13).
}

---------------------------------------------------------------------------
-- Maestría (DOC 04 §4.6 Vol. I; DOC 02 §2.13 niveles de la catapulta)
---------------------------------------------------------------------------
Config.Mastery = {
	Techniques = {
		"Catapulta",
		"Muralla",
		"Cadena",
		"Tortuga",
		"EscalonHumano",
		"Latigo",
		"PlacajeDoble",
		"Rescate",
		"PaseManoAMano",
	},
	Bronce = 5,
	Plata = 25,
	OroRanked = 10,
	NearlyThreshold = 0.6, -- Don Relleno sugiere técnicas casi logradas
	NearlyUsesLeft = 3, -- [DOC 03 §3.5] «Te faltan 3 catapultas para la Plata»
	Achievements = { -- [DOC 02 §2.13] niveles 3 y 4 de la catapulta
		MuelleDeOro = "titulo_muelle_de_oro",
		TripleSalto = "insignia_triple_salto",
	},
	-- [Vol. III DOC 02 §2.20 / D-47] Una técnica cuenta como máximo una vez cada 10 s por jugador y técnica.
	CountCooldown = 10,
	-- [§2.20 / D-48] Dónde cuenta: Casual, Ranked y torneos. Bronce y Plata en cualquiera de ellos; Oro solo
	-- en Ranked. El Patio de Entreno, la Liga de Amigos, el Entreno y el Tutorial no cuentan.
	CountsInModes = { Casual = true, Ranked = true, Torneo = true },
	-- [§2.20] Condiciones exactas de TechniqueDetector («cuenta cuando… / no cuenta si…»).
	Rules = {
		Catapulta = { minFlight = 12 }, -- recorre ≥ 12 studs en vuelo; no si se cancela o la interrumpe un placaje
		Muralla = { minDuration = 1.5, minContacts = 1 }, -- dura ≥ 1,5 s y frena ≥ 1 contacto rival; no en área propia
		Cadena = { minLinks = 3, linkedTime = 1, recoverLinks = 2 }, -- ≥ 3 eslabones 1 s, o 2 que recuperan el balón
		Tortuga = { advance = 15, escorts = 2, escortRadius = 4 }, -- avanza 15 con 2 compañeros a ≤ 4
		EscalonHumano = { minHeight = 8, partnerMaxSpeed = 2 }, -- despega de una cabeza y supera 8 de altura
		Latigo = { minSprintMult = 1.3 }, -- el último eslabón sale a ≥ 1,3 × sprint; no si la cadena no tiene ancla
		PlacajeDoble = { window = 0.3 }, -- dos placajes al mismo rival en < 0,3 s y lo derriban; no si uno es falta
		Rescate = { dragDistance = 6 }, -- levantas a un caído o lo arrastras ≥ 6; no si ya se levantaba solo
		PaseManoAMano = { rivalRadius = 6 }, -- entregas el balón con un rival a ≤ 6
	},
	CandidateTimeout = 8, -- [PROTO] una técnica pendiente de confirmar se descarta a los 8 s
}

---------------------------------------------------------------------------
-- Patio de Entreno (Vol. III DOC 04 §4.17; DOC 03 §3.22 F-07): nueve ejercicios con medallas
---------------------------------------------------------------------------
Config.TrainingYard = {
	-- Las medallas no dan ventaja: completan la tarjeta del jugador. Oro en los nueve = título.
	GraduateTitle = "titulo_graduado_del_patio",
	QueueMax = 3, -- [§4.17] si la zona está ocupada, cola visible de esa zona (máximo 3 en espera)
	Size = { 34, 56 }, -- [§3.22] patio de 34 × 56 studs
	Order = {
		"DianasCatapulta",
		"RescateCornisa",
		"SaltoMuralla",
		"MunecosPlacaje",
		"PlacajeSincronizado",
		"SlalomPortador",
		"Latigazo",
		"LevantaEquipo",
		"PaseBajoPresion",
	},
	-- metric: "puntos"/"veces"/"aciertos" (más es mejor) o "segundos" (menos es mejor).
	-- medals = { bronce, plata, oro }; duration = tiempo del ejercicio (o tope para los de cronómetro).
	Exercises = {
		DianasCatapulta = {
			n = 1,
			technique = "Catapulta",
			metric = "puntos",
			duration = 60,
			medals = { 3, 6, 9 },
			targets = { { 20, 1 }, { 35, 2 }, { 50, 3 } },
		},
		RescateCornisa = { n = 2, technique = "Cadena", metric = "segundos", duration = 60, medals = { 40, 25, 15 } },
		SaltoMuralla = { n = 3, technique = "EscalonHumano", metric = "veces", duration = 60, medals = { 1, 3, 5 } },
		MunecosPlacaje = {
			n = 4,
			technique = "PlacajeCarrera",
			metric = "veces",
			duration = 45,
			medals = { 5, 8, 12 },
			sprintOnly = true,
		},
		PlacajeSincronizado = {
			n = 5,
			technique = "PlacajeDoble",
			metric = "veces",
			duration = 60,
			medals = { 2, 4, 6 },
		},
		SlalomPortador = { n = 6, technique = "Tortuga", metric = "segundos", duration = 60, medals = { 50, 38, 30 } },
		Latigazo = { n = 7, technique = "Latigo", metric = "aciertos", duration = 60, medals = { 1, 2, 3 } },
		LevantaEquipo = { n = 8, technique = "Rescate", metric = "veces", duration = 45, medals = { 3, 5, 8 } },
		PaseBajoPresion = { n = 9, technique = "PaseManoAMano", metric = "veces", duration = 60, medals = { 4, 7, 10 } },
	},
}

---------------------------------------------------------------------------
-- Progresión de la cuenta (DOC 07 §7.6) [D-29]
---------------------------------------------------------------------------
Config.Progression = {
	XPBase = 100, -- [§7.6] 100 de base…
	XPWin = 40, -- […] + 40 por victoria…
	XPPerTechnique = 10, -- […] + 10 por técnica usada…
	XPTechniqueCap = 30, -- […] (máximo 30)…
	XPMVP = 20, -- […] + 20 al MVP
	XPCurveBase = 400, -- [§7.6] pasar de n a n+1 cuesta 400 + 40 × (n − 1)
	XPCurveStep = 40,
	MaxLevel = 50, -- [§7.6] a partir del 50, cada «nivel» es una puntada de veterano
	VeteranMatches = 1000, -- [DOC 12 §12.3]
	-- Desbloqueos por nivel (§7.6). Los ids viven en CatalogDefinitions.
	Unlocks = {
		[2] = { item = "pat_lunares_grandes" },
		[3] = { item = "body_calcetin_rayado" },
		[4] = { item = "acc_diadema_sudor" },
		[5] = { item = "face_ceno_capitan", feature = "crear_club" },
		[6] = { item = "acc_munequeras" },
		[7] = { item = "cel_avioncito" },
		[8] = { item = "pose_estiramiento" },
		[9] = { item = "fx_pelusa" },
		[10] = { item = "body_pana_otonal", feature = "ranked" },
		[12] = { item = "pres_reverencia" },
		[15] = { item = "pat_escoces" },
		[20] = { item = "face_boca_cremallera" },
		[30] = { title = "titulo_habitual" },
		[50] = { title = "titulo_veterano", feature = "puntadas_veterano" },
	},
}

---------------------------------------------------------------------------
-- Retales: moneda solo de juego (DOC 07 §7.5) [D-28]
---------------------------------------------------------------------------
Config.Retales = {
	PerMatch = 10, -- [§7.5] partido terminado: 10…
	WinBonus = 5, -- […] (+5 si ganas)
	PerChallenge = 50, -- reto diario
	Technique = { Bronce = 50, Plata = 100, Oro = 200 },
	-- Sumideros (tienda de Retales): solo Común y Poco común de la tienda permanente y variantes de color.
	Prices = { Comun = 600, PocoComun = 1500, ColorVariant = 300 },
	ColorVariants = { "Mostaza", "Morado", "Plata", "Granate", "Coral", "Menta" }, -- [PROTO]
}

---------------------------------------------------------------------------
-- Retos diarios acumulables (DOC 07 §7.7)
---------------------------------------------------------------------------
Config.Challenges = {
	PerDay = 1, -- cada día se añade un reto…
	ReserveMax = 7, -- […] hasta un máximo de 7; no caducan en la temporada
	XP = 300,
	Retales = 50,
	RerollsPerDay = 1, -- se puede cambiar un reto al día
}

---------------------------------------------------------------------------
-- Tienda y precios (DOC 07 §7.10–7.13; DOC 12 §12.19) [D-27, D-37]
---------------------------------------------------------------------------
Config.Shop = {
	-- [§7.10] Precio DE REFERENCIA por rareza. La interfaz NUNCA lo muestra como precio: el precio real se
	-- pide a Roblox al mostrarlo (§7.13 regla 1). Solo se usa para la regla de conjuntos y elegir tramos.
	ReferencePriceByRarity = {
		Comun = 75,
		PocoComun = 149,
		Raro = 249,
		Epico = 399,
		Legendario = 699,
	},
	BundleShare = 0.75, -- [E-11 / D-37] el conjunto cuesta como máximo el 75 % de sus piezas de pago…
	BundlePriceEnding = 9, -- […] redondeado hacia abajo a una cifra acabada en 9
	PassPrice = 449, -- [§7.10] referencia del pase premium
	ClubKitPrice = 799, -- [§7.8] referencia
	LeagueServerPrice = 99, -- [§7.8] servidor de liga, 99 R$/mes (suscripción de servidor privado)
	PermanentShare = 0.7, -- [DOC 12 §12.5]
	RotationMaxReturnWeeks = 12,
	WeekEpoch = 1764547200,
	ManagedPricingAfterC4 = true, -- [D-27] precios fijos durante C4; gestionados después
	PriceCacheSeconds = 60, -- [PROTO] cache del precio leído en tiempo real
	-- Tramos de Developer Products (§12.19): el servidor elige el tramo inmediatamente inferior al precio
	-- calculado. IDs de producto: rellenar al publicar (0 = sin configurar → compras simuladas en Studio).
	Tiers = { 75, 149, 199, 249, 299, 349, 399, 449, 499, 549, 599, 649, 699, 759, 799, 849, 899, 969, 999 },
	Products = {}, -- [precio del tramo] = productId
	PassProduct = 0, -- Developer Product o Game Pass del pase premium
	ClubKitProduct = 0,
}

---------------------------------------------------------------------------
-- Pase de temporada (DOC 07 §7.12; E-13) [D-38]
---------------------------------------------------------------------------
Config.Pass = {
	Season = 1,
	SeasonName = "Verano Hinchable",
	Levels = 40, -- [§7.12] 40 niveles…
	XPPerLevel = 600, -- […] de 600 XP cada uno (24.000 XP)
	FreeLevelsAreOdd = true, -- [E-13] impares gratis, pares premium
	PremiumGrantsReached = true, -- [E-13] quien compra recibe al instante todo lo alcanzado
}

Config.Ads = {
	Enabled = false, -- [DOC 07] exige creador +13 con DNI y 2.000 visitantes únicos/mes
	MatchesForMinorReward = 3,
	RewardItem = "patron_zigzag", -- [P-18] pendiente: el «estampado» temporal (DOC 11 §11.3)
}

---------------------------------------------------------------------------
-- Cosméticos y legibilidad (DOC 12 §12.2, §12.16)
---------------------------------------------------------------------------
Config.Cosmetics = {
	MaxAccessories = 3,
	MaxProtrusion = 0.3,
	Outfits = 6,
	Showcase = 6, -- [DOC 12 §12.17] vitrina de 6 elementos
	ProfileBadges = 3, -- [DOC 12 §12.17] tres insignias a elección
	MaxFavorites = 30,
	EntranceDuration = 2.0,
	PresentationDuration = 2.0,
	CelebrationDuration = 3.0,
	GestureDuration = 1.0,
	ReplicationBudget = 1.0, -- [US-25] equipar se ve en los demás clientes en ≤ 1 s
	-- Zonas reservadas al equipo (DOC 03 §3.4 / DOC 12 §12.16): no las altera ningún cosmético en partido.
	ReservedZones = { "TorsoFrontal", "Manoplas", "Brazalete" },
	ChampionAppearanceDays = 7, -- [DOC 12 §12.17] marco dorado y entrada con focos durante una semana
}

---------------------------------------------------------------------------
-- Comentaristas (DOC 03 §3.6–3.8) [D-21, D-22, D-36]
---------------------------------------------------------------------------
Config.Commentary = {
	Cooldown = 8, -- [D-36] 8 s entre líneas
	MaxPerMatch = 12, -- [D-36] máximo 12 por partido
	NoRepeatMatches = 3, -- [D-36] sin repetir en 3 partidos
	Priority = { Trapogol = 6, Gol = 5, Propia = 5, Catapulta = 4, Falta = 3, Caida = 2, Relleno = 1 },
	CooldownExempt = { Trapogol = true, Gol = true }, -- [§3.8] ignoran el enfriamiento, nunca el tope
	InterruptAfter = 0.5, -- [§3.8] una línea de más prioridad interrumpe a otra pasados 0,5 s
	FillerAfter = 25, -- [§3.8] los rellenos solo suenan tras 25 s sin otra línea
	PendingTTL = 2.5,
	HeardHistory = 40, -- [DOC 06 §6.8] commentaryHeard: últimas 40 líneas oídas
	Languages = { "es", "en", "pt" },
	-- [E-14 / D-22] voces pregeneradas con la API de texto a voz donde el idioma exista; si no, «calcetinés».
	VoiceLanguages = { en = true }, -- [DOC 11 §11.3] verificar idiomas de la API de voz antes del prompt 15
	VoiceModes = { "VozYSubtitulos", "SoloSubtitulos", "Desactivados" },
	SubtitleColors = {
		Rayas = Color3.fromRGB(255, 194, 60), -- Amarillo Botón
		Rombo = Color3.fromRGB(156, 195, 240), -- [Vol. III §3.20] azul claro #9CC3F0 (antes Azul Vaquero)
		Don = Color3.fromRGB(255, 243, 220), -- Crema Hilo
	},
}

---------------------------------------------------------------------------
-- Don Relleno (DOC 03 §3.5)
---------------------------------------------------------------------------
Config.DonRelleno = {
	Height = 9, -- [§3.5] 9 studs, más grande que un Blandito
	MaxLinesPerScreen = 2, -- [§3.5] no habla más de 2 veces por pantalla
	-- Consejos basados en datos (§3.5): umbrales.
	AdviceLostCarry = 3, -- perdiste el balón 3 veces o más llevándolo de lado
	AdviceMissedTackles = 3, -- fallaste 3 placajes o más
	AdviceGroundSeconds = 60, -- más de un minuto en el suelo
}

---------------------------------------------------------------------------
-- Gestos y comunicación sin chat (DOC 04 §4.16)
---------------------------------------------------------------------------
Config.Gestures = {
	List = { "Lanzame", "Cadena", "Atras", "Aqui", "Bien", "Perdon", "Saludo", "Celebrar" },
	Icons = {
		Lanzame = "🌀", -- Muelle
		Cadena = "🔗", -- Eslabones
		Atras = "⬇", -- Flecha abajo
		Aqui = "✋", -- Mano abierta
		Bien = "👍", -- Pulgar arriba
		Perdon = "🤦", -- Mano en la cara
		Saludo = "👋", -- Mano que saluda
		Celebrar = "🎉", -- Confeti
	},
	Sounds = { -- [§4.16] el sonido de cada gesto
		Lanzame = "Boing",
		Cadena = "Cascabel",
		Atras = "SilbidoCorto",
		Aqui = "Eh",
		Bien = "PitidoAlegre",
		Perdon = "Ups",
		Saludo = "Hola",
		Celebrar = "Trompetilla",
	},
	LimitCount = 3, -- [§4.16 / regla 15.2] más de 3 gestos…
	LimitWindow = 5, -- […] en 5 s…
	SilenceDuration = 30, -- […] = 30 s de silencio
	MarkBallDuration = 2, -- [§4.16] marca de 2 s visible para el equipo
	MarkBallHold = 0.45, -- [PROTO] mantener el botón de gestos mirando al balón
	MarkBallConeDeg = 25, -- [PROTO] «mirando al balón»
	Duration = 2.2,
}

---------------------------------------------------------------------------
-- Cámara (DOC 05 §5.9)
---------------------------------------------------------------------------
Config.Camera = {
	FOV = 60,
	States = {
		Normal = { distance = 22, pitch = -35 },
		ConBalon = { distance = 25, pitch = -35 }, -- +15 %
		Apuntando = { distance = 12, pitchMin = -45, pitchMax = -10, shoulder = 2.2, sensitivity = 0.7 },
		Caido = { distance = 24, pitch = -40 },
		Lanzado = { distance = 26, pitch = -30, lag = 0.35 },
		Expulsado = { side = true },
	},
	BallFramingShift = 0.3, -- [§5.9] el encuadre se desplaza un 30 % hacia el balón…
	BallFramingRange = 40, -- […] si está a menos de 40 studs
	MaxAutoRotateDeg = 30, -- [§5.9] nunca gira sola más de 30°
	OccluderTransparency = 0.7, -- [§5.9] los cuerpos que tapan se vuelven semitransparentes
	SideHeight = 54,
	SideDistance = 84,
	ShakeDefault = 0.6, -- [§5.10] vibración de cámara y mando: 60 %
	DistancePresets = { Cerca = 0.85, Normal = 1.0, Lejos = 1.2 }, -- [§5.9] ajustes del jugador
}

---------------------------------------------------------------------------
-- Controles (DOC 05 §5.8; E-07) [D-26]
---------------------------------------------------------------------------
Config.Controls = {
	MobileSprintThreshold = 0.85, -- [E-07] sprint automático al empujar el joystick más del 85 %
	GamepadSprintThreshold = 0.95, -- [E-07] empuje total del stick
	MobileThrowAimDeg = 15, -- [§5.8] arrastrar el botón Lanzar ajusta ±15°
	TabletButtonScale = 1.15, -- [§5.8] botones un 15 % más grandes en tablet
	MinTouchTarget = 44, -- [DOC 05 §5.6] área táctil mínima de 44 px
	DefaultKeys = { -- [§5.8] PC
		Sprint = "LeftShift",
		Jump = "Space",
		Throw = "E",
		Tackle = "F",
		Gestures = "G",
		Scoreboard = "Tab",
		Menu = "Escape",
		-- [U-06] Modo arcade: habilidad de la posición, tiro cargado y pase directo.
		Ability = "Q",
		Shoot = "K",
		PassTo = "R",
	},
	DefaultGamepad = {
		Sprint = "ButtonL3",
		Jump = "ButtonA",
		HandLeft = "ButtonL2",
		HandRight = "ButtonR2",
		Throw = "ButtonX",
		Tackle = "ButtonB",
		Ability = "ButtonY", -- [U-06]
		Shoot = "ButtonR1", -- [U-06] mantener para cargar
		PassTo = "ButtonL1", -- [U-06]
		Gestures = "DPadUp",
		Scoreboard = "ButtonSelect",
		Menu = "ButtonStart",
	},
}

Config.UI = {
	ScaleMin = 0.8, -- [§5.10] 80–140 %
	ScaleMax = 1.4,
	MobileHandButton = 72, -- [§5.8] botones «I» y «D» de 72 px
	PrimaryButtonHeight = 64, -- [§5.6] botón principal ≥ 64 px
	ToastDuration = 3, -- [§5.6] aviso de 3 s que nunca tapa el balón
	-- [U-13] (1-dic) «Al jugar salen muchos avisos en la pantalla, diálogos… solo deja cuando vaya a aparecer algún
	-- evento o cuando se anota gol; mantén limpia esa parte.» Con la pantalla limpia (por defecto) no salen avisos
	-- de jugada, momentos, guía, pistas de teclas, subtítulos de los comentaristas ni cuenta atrás. Se ajusta en Ajustes.
	CleanHud = true,
	TechniqueProgressDuration = 2, -- [P-06] progreso de técnica durante 2 s
	ScoreboardIconsPerTeam = 4,
	Brand = { -- [DOC 03 §3.4]
		RojoTrapo = Color3.fromRGB(200, 50, 58), -- #C8323A
		CremaHilo = Color3.fromRGB(255, 243, 220), -- #FFF3DC
		AmarilloBoton = Color3.fromRGB(255, 194, 60), -- #FFC23C
		AzulVaquero = Color3.fromRGB(46, 94, 140), -- #2E5E8C
		VerdeFieltro = Color3.fromRGB(75, 174, 110), -- #4BAE6E
		Tinta = Color3.fromRGB(42, 36, 32), -- #2A2420
	},
}

-- Ajustes del jugador y valores por defecto (DOC 05 §5.10). El servidor valida contra este esquema (R-15).
Config.Settings = {
	agarreFijo = { kind = "bool", default = "porDispositivo" }, -- Sí en móvil, No en PC y mando [D-26]
	alternarManos = { kind = "bool", default = false },
	alternarSprint = { kind = "bool", default = false },
	alternarLanzar = { kind = "bool", default = false },
	agarreAutomatico = { kind = "bool", default = false },
	paleta = { kind = "enum", options = { "Estandar", "Daltonismo" }, default = "Estandar" },
	altaLegibilidad = { kind = "bool", default = false },
	escalaUI = { kind = "number", min = 0.8, max = 1.4, default = 1.0 },
	subtitulos = { kind = "bool", default = true },
	tamanoSubtitulos = { kind = "enum", options = { "S", "M", "L" }, default = "M" },
	voces = {
		kind = "enum",
		options = { "VozYSubtitulos", "SoloSubtitulos", "Desactivados" },
		default = "VozYSubtitulos",
	},
	senalesSonoras = { kind = "bool", default = true },
	sensibilidadCamara = { kind = "number", min = 0.1, max = 2.0, default = 1.0 },
	invertirY = { kind = "bool", default = false },
	distanciaCamara = { kind = "enum", options = { "Cerca", "Normal", "Lejos" }, default = "Normal" },
	seguirBalon = { kind = "bool", default = true },
	camaraLateral = { kind = "bool", default = false },
	vibracion = { kind = "number", min = 0, max = 1, default = 0.6 }, -- [Vol. III §2.23 / D-46] 0–100 %, 60 %
	reducirMovimiento = { kind = "bool", default = false }, -- [Vol. III §5.15 / D-52] independiente de la vibración
	calidad = { kind = "enum", options = { "Automatica", "Baja", "Media", "Alta" }, default = "Automatica" },
	idioma = { kind = "enum", options = { "es", "en", "pt" }, default = "cuenta" },
	musica = { kind = "number", min = 0, max = 1, default = 1 },
	efectos = { kind = "number", min = 0, max = 1, default = 1 },
	teclas = { kind = "bindings", default = "Controls" },
}

---------------------------------------------------------------------------
-- Audio (DOC 05 §5.11–5.12)
---------------------------------------------------------------------------
Config.Audio = {
	MaxSimultaneousImpacts = 6, -- [§5.11] conjunto de impactos
	Buses = { -- volumen base en dB
		Musica = -12,
		Voces = 0,
		Juego = -3,
		Publico = -9,
		Interfaz = -6,
	},
	MusicDuckOnVoice = 6, -- [§5.11] la música baja 6 dB cuando habla alguien
	CrowdBoost = 6, -- [§5.11] el público sube 6 dB en goles y en la Recta final
	-- Biblioteca S-01..S-15: prioridad (mayor = más importante) y máximo simultáneo.
	Library = {
		Pasos = { id = "S-01", priority = 1, max = 4 },
		ChoqueLeve = { id = "S-02", priority = 2, max = 6, group = "impactos" },
		ChoqueFuerte = { id = "S-03", priority = 2, max = 6, group = "impactos" },
		Agarre = { id = "S-04", priority = 2, max = 4 },
		Soltar = { id = "S-05", priority = 1, max = 2 },
		Bote = { id = "S-06", priority = 3, max = 2 },
		CargaCatapulta = { id = "S-07", priority = 3, max = 2 },
		Lanzamiento = { id = "S-08", priority = 3, max = 2 },
		Placaje = { id = "S-09", priority = 2, max = 6, group = "impactos" },
		Silbato = { id = "S-10", priority = 4, max = 1, neverDrop = true },
		Gol = { id = "S-11", priority = 5, max = 1, neverDrop = true },
		Trapogol = { id = "S-12", priority = 5, max = 1, neverDrop = true },
		Estadio = { id = "S-13", priority = 3, max = 2 },
		Publico = { id = "S-14", priority = 1, max = 1 },
		Interfaz = { id = "S-15", priority = 2, max = 3 },
	},
}

---------------------------------------------------------------------------
-- Rendimiento (DOC 06 §6.11; E-06)
---------------------------------------------------------------------------
Config.Performance = {
	MaxDynamicConstraints = 40, -- [E-06] agarres, catapulta y cadena a la vez (las articulaciones aparte)
	MaxParticles = 300, -- [DOC 03 §3.14]
	RagdollJoints = { "Neck", "Waist", "LeftShoulder", "RightShoulder", "LeftHip", "RightHip" },
	AnimatorTracks = 6, -- [DOC 02 §2.15] máximo 6 de las 8 pistas por Animator
	Devices = { -- [DOC 06 §6.11]
		MovilBasico = { fps = 30, memoryMB = 450, quality = "Baja", particles = 100, shadows = false },
		MovilMedio = { fps = 30, memoryMB = 600, quality = "Media", particles = 200, shadows = "simples" },
		Tablet = { fps = 30, memoryMB = 700, quality = "Media", particles = 200, shadows = "simples" },
		PC = { fps = 60, memoryMB = 1500, quality = "Alta", particles = 300, shadows = true },
		Consola = { fps = 60, quality = "Alta", particles = 300, shadows = true },
	},
	DownlinkKBps = 50, -- [DOC 06 §6.11 HIP] objetivo de bajada por cliente en partido
}

---------------------------------------------------------------------------
-- Repeticiones (DOC 06 §6.12) [D-35]
---------------------------------------------------------------------------
Config.Replay = {
	BufferSeconds = 12, -- [§6.12] cada cliente guarda los últimos 12 s…
	SampleHz = 30, -- […] a 30 Hz
	Score = { -- [§6.12.2] puntuación de cada jugada en el servidor
		Trapogol = 5,
		Propia = 3,
		Catapulta = 3,
		GolLejano = 2,
		Cadena = 2,
		RemontadaRectaFinal = 2,
		PlacajeDoble = 1,
	},
	LongGoalDistance = 40, -- [§6.12.2] gol desde más de 40 studs
}

---------------------------------------------------------------------------
-- Calendario de contenido del primer año (DOC 07 §7.15–7.16). Meses desde el lanzamiento.
-- El contenido nuevo es siempre visual, de estadio o de formato; reglas y parámetros, solo entre temporadas.
---------------------------------------------------------------------------
Config.LiveOps = {
	LaunchEpoch = 1764547200, -- [PROTO] = League.SeasonEpoch: la Temporada 1 empieza con el lanzamiento
	MonthDays = 30,
	Calendar = {
		{ month = 0, content = "Playa y Nieve; Casual, Entreno y clubes; Temporada 1 «Verano Hinchable»" },
		{
			month = 1,
			content = "Tejado; Ranked abierto; primera jornada de liga de clubes",
			frozen = "Parámetros de juego congelados",
		},
		{ month = 2, content = "Copa de Fin de Semana; Temporada 2 «Monstruos de Tela»" },
		{ month = 3, content = "Primera Copa de Clubes; editor de uniforme alternativo" },
		{ month = 4, content = "Temporada 3 «Invierno de Fieltro» con el evento Nieve" },
		{ month = 5, content = "Ajustes competitivos entre temporadas (si los datos lo piden)" },
		{ month = 6, content = "Estadio 4: La Lavandería (en pruebas); Temporada 4 «Retales del Espacio»" },
		{ month = 7, content = "Liga de Amigos mejorada" },
		{ month = 9, content = "Temporada 5 «Torneo de Almohadas»; evento «Noche de Tejado»" },
		{ month = 10, content = "Estadio 5 (según datos de uso); Copa de Clubes del otoño" },
		{ month = 12, content = "Temporada 6 «Clásica de Liga»; aniversario y Copa de Clubes anual" },
	},
	-- [Vol. III DOC 14 §14.3 / D-56] Interruptores de emergencia: cada función arriesgada se apaga sin publicar
	-- versión. Los servidores los leen cada 60 s del almacenamiento de configuración; si la lectura falla, ningún
	-- interruptor cambia (se queda el último valor bueno; al arrancar, estos valores por defecto).
	SwitchPollSeconds = 60,
	SwitchStore = "TRAPOBALL_LiveConfig_v1", -- [PROTO] DataStore con la clave «switches»
	-- [U-17] Solo en Studio: un atributo booleano en Workspace con este prefijo y el nombre del interruptor
	-- (p. ej. TB_Switch_pieles_estadio) manda sobre el almacén. Sirve para probar una función apagada en una copia de
	-- trabajo sin tocar el almacén de producción. Fuera de Studio no se lee.
	StudioOverridePrefix = "TB_Switch_",
	Switches = {
		Tienda = { default = true, off = "No se puede comprar; lo comprado sigue equipado", notice = "N-21" },
		Ranked = {
			default = true,
			off = "La cola de Ranked se cierra; los partidos en curso terminan",
			notice = "banner",
		},
		Torneos = { default = true, off = "No se abren inscripciones nuevas", notice = "banner" },
		CanonesTejado = { default = true, off = "El Tejado sale de la rotación; se juega en Playa y Nieve" },
		OlaPlaya = { default = true, off = "La ola deja de dispararse" },
		Capturas = { default = true, off = "Los botones de capturas y compartir desaparecen", notice = "N-23" },
		VideoRecompensado = { default = true, off = "El estampado temporal solo se consigue jugando" },
		VocesComentaristas = { default = true, off = "Solo subtítulos" },
		CreacionClubes = {
			default = true,
			off = "No se crean clubes nuevos; los existentes siguen",
			notice = "pantalla_club",
		},
		UnirRegiones = { default = false, off = "Se activa la cola global si la población cae" }, -- encendido = cola global
		-- [U-11 / prompt 24] Personajes de las láminas (moldes). Apagado: todos se ven y se validan como el M-00.
		moldes_activos = { default = false, off = "Todos los Blanditos se ven como el clásico (M-00)" },
		-- [U-17] Pieles de estadio y ambiente sincronizado (Config.StadiumSkins). Apagado: el estadio se ve con el
		-- constructor clásico y los peligros solo avisan con el rótulo y el sonido de siempre.
		pieles_estadio = {
			default = false,
			off = "Los estadios se ven con el constructor clásico, sin piel ni ambiente",
		},
	},
	-- [§14.4] Señales y umbrales de alerta (las comprueba Logic/AlertRules; ver docs/ALERTAS.md).
	Alerts = {
		{
			id = "compras",
			signal = "Errores al procesar compras",
			kind = "ratio",
			above = 0.005,
			window = 15 * 60,
			level = "SEV1",
		},
		{
			id = "datos",
			signal = "Errores del almacén de datos",
			kind = "ratio",
			above = 0.01,
			window = 10 * 60,
			level = "SEV1",
		},
		{
			id = "denuncias",
			signal = "Denuncias por hora",
			kind = "vsWeekMean",
			factor = 3,
			window = 3600,
			level = "SEV2",
		},
		{
			id = "latido",
			signal = "Latido medio del servidor",
			kind = "below",
			below = 55,
			window = 5 * 60,
			level = "SEV2",
		},
		{
			id = "correcciones",
			signal = "Correcciones visibles por minuto",
			kind = "above",
			above = 3,
			window = 10 * 60,
			level = "SEV2",
		},
		{
			id = "esperaCasual",
			signal = "Espera mediana en Casual",
			kind = "above",
			above = 90,
			window = 15 * 60,
			level = "SEV2",
		},
		{
			id = "erroresCliente",
			signal = "Errores de cliente por sesión",
			kind = "vsWeekMean",
			factor = 2,
			window = 3600,
			level = "SEV2",
		},
		{
			id = "d1",
			signal = "D1 de la cohorte del día",
			kind = "dropVsLastWeek",
			drop = 0.2,
			window = 86400,
			level = "Revision",
		},
	},
	-- [§14.5 / D-57] Niveles de incidente: respuesta y comunicación.
	Incidents = {
		SEV1 = { respond = 15 * 60, anyHour = true, communicate = 30 * 60 }, -- cobros, datos, juego caído, menores
		SEV2 = { respond = 3600, anyHour = false, communicateIfLonger = 3600 }, -- función clave degradada
		SEV3 = { respond = "siguiente parche" }, -- fallo visual o menor
	},
	-- [§14.1 / D-55] Publicación solo de martes a jueves; nunca viernes, fin de semana ni víspera de evento
	-- (SEV1, la única excepción). Días: 1 = lunes … 7 = domingo.
	ReleaseDays = { [2] = true, [3] = true, [4] = true },
	VersionFormat = "año.temporada.parche", -- [§14.2] p. ej. 1.1.3
	Events = { -- §7.16
		Nieve = { month = 4, days = 14, label = "Evento Nieve" }, -- 2 semanas; vuelve cada año con su etiqueta
		NocheTejado = { month = 9, days = 2, label = "Noche de Tejado" }, -- 1 fin de semana: torneo nocturno
		Aniversario = { month = 12, days = 7, label = "Aniversario" }, -- 1 semana: vuelve la colección T1
	},
}

---------------------------------------------------------------------------
-- Persistencia (DOC 06 §6.8)
---------------------------------------------------------------------------
Config.Persistence = {
	AutosaveInterval = 180, -- [§6.8] cada 3 minutos (compras y resultados, al instante)
	HistorySize = 20, -- [§6.8] últimos 20 partidos
	MaxRetries = 5,
	BackoffBase = 0.5,
}

---------------------------------------------------------------------------
-- Sanciones (DOC 06 §6.13; DOC 04 regla 15)
---------------------------------------------------------------------------
Config.Sanctions = {
	RankedAbandon = {
		warnFirst = true, -- primera vez: aviso
		tier1 = { count = 3, window = 24 * 3600, ban = 30 * 60 }, -- 3 en 24 h: 30 min sin Ranked
		tier2 = { count = 6, window = 7 * 24 * 3600, ban = 24 * 3600 }, -- 6 en 7 días: 24 h sin Ranked
	},
	ImpossibleMovement = { expelAfter = 3, rankedBanDays = 7 }, -- tras 3: expulsión del partido y 7 días sin Ranked
	GestureSpamRepeat = "restoDelPartido", -- reincidencia: silencio de gestos el resto del partido
}

---------------------------------------------------------------------------
-- Vestuario (DOC 01 §1.9) [D-34]
---------------------------------------------------------------------------
Config.Lobby = {
	MaxPlayers = 24, -- [§1.9 HIP]
	MaxWalkSeconds = 10, -- [§1.9] todo a menos de 10 s a pie
	Zones = { "Banquillo", "Taquillas", "Tablon", "Patio", "RinconDon" },
}

---------------------------------------------------------------------------
-- Tutorial (DOC 05 §5.4 Vol. I)
---------------------------------------------------------------------------
Config.Tutorial = {
	-- Fases físicas del recorrido (el guion T-01…T-12 del Vol. III vive en Script).
	Steps = { "Vestuario", "PasilloBalon", "MiniCatapulta", "Tunel", "PartidoBots", "PropiaPuerta", "Resultados" },
	VestuarioEnd = 10,
	PasilloEnd = 40,
	CatapultaEnd = 70,
	TunelEnd = 90,
	-- [Vol. III §5.18 / D-49] Partido de entrenamiento de 3 minutos (dos mitades de 1:30) para que el tutorial
	-- cierre a los 5 minutos. No cambia el canon: los partidos reales siguen durando 5 minutos.
	MatchHalf = 90,
	MatchHalftime = 5,
	BotLevel = "Pelusa", -- [DOC 04 §4.15]
	RewardItem = "acc_silbato_colgante", -- [§5.18 T-12] primer cosmético: Silbato Colgante
	-- [§5.18] Guion: tiempo previsto (s), fase física, quién habla (claves de Strings), señal y cuándo se supera.
	-- help = ayudas si se atasca: { [segundos en el paso] = acción }.
	Script = {
		{
			id = "T-01",
			at = 0,
			phase = "Vestuario",
			say = { "don_t01" },
			signal = "camaraBaja",
			pass = "auto",
			auto = 5,
		},
		{
			id = "T-02",
			at = 5,
			phase = "Vestuario",
			say = { "don_t02" },
			signal = "lateD",
			pass = "agarraCojin",
			help = { [6] = "cojinRueda", [12] = "agarreAuto" },
		},
		{
			id = "T-03",
			at = 15,
			phase = "Vestuario",
			say = { "don_t03" },
			signal = "lateI",
			pass = "dosManos",
			help = { [6] = "cojinRueda", [12] = "agarreAuto" },
		},
		{
			id = "T-04",
			at = 25,
			phase = "Vestuario",
			say = { "don_t04" },
			signal = "cestaBrilla",
			pass = "cojinEnCesta",
			help = { [10] = "cestaSeAcerca" },
		},
		{
			id = "T-05",
			at = 40,
			phase = "PasilloBalon",
			say = { "don_t05" },
			signal = "iconoDosManos",
			pass = "balonEnCesta",
			help = { [15] = "munecoQuieto" },
		},
		{
			id = "T-06",
			at = 55,
			phase = "MiniCatapulta",
			say = { "rayas_t06", "don_t06" },
			signal = "arcoVisible",
			pass = "auto",
		},
		{
			id = "T-07",
			at = 70,
			phase = "Tunel",
			say = { "rayas_t07", "rombo_t07" },
			signal = "planoCabina",
			pass = "auto",
		},
		{
			id = "T-08",
			at = 90,
			phase = "PartidoBots",
			say = {},
			signal = "silbato",
			pass = "partido",
			help = { [40] = "botTraeBalon" },
		},
		{
			id = "T-09",
			at = 100,
			phase = "PartidoBots",
			say = { "rombo_t09", "don_t09" },
			signal = "repeticion4",
			pass = "auto",
			auto = 4,
		},
		{
			id = "T-10",
			at = 120,
			phase = "PartidoBots",
			say = { "don_primera_vez" },
			signal = "iconosContexto",
			pass = "auto",
			help = { [0] = "botsDejanMarcar" },
		},
		{ id = "T-11", at = 270, phase = "PartidoBots", say = { "rayas_t11" }, signal = "relojAmbar", pass = "auto" },
		{
			id = "T-12",
			at = 280,
			phase = "Resultados",
			say = { "don_t12" },
			signal = "tarjetaRecompensa",
			pass = "botonSalida",
		},
	},
	SkipFrom = "T-02", -- [§5.18] el botón «Ya sé jugar» aparece desde T-02…
	SkipTo = "T-08", -- …y lleva directamente al partido de entrenamiento
	IdleWave = 20, -- [§5.18] a los 20 s sin hacer nada, Don Relleno saluda…
	IdleAdvance = 45, -- …y a los 45 s el paso avanza solo
	TargetEnd = 300, -- [prompt 22] el tutorial termina en 5:00 ± 0:20
	TargetTolerance = 20,
	BasketDistance = 6, -- [T-04] cesta a 6 studs
	ReplaySeconds = 4, -- [T-09] repetición de 4 s
}

---------------------------------------------------------------------------
-- Atlas de personajes (Vol. III DOC 03 §3.16–3.18; F-01…F-03) [D-43: medidas y colores vinculantes]
---------------------------------------------------------------------------
Config.ModelSheet = {
	Height = 6, -- [§3.16] Blandito de 6 studs
	Head = 2.1, -- cabeza: esfera de 2,1
	Arm = 2.2, -- brazo de 2,2 con manopla de 0,9
	Mitt = 0.9,
	Legs = 1.9,
	CenterOfMass = 1.9, -- en el lastre de arena, visible como parche cosido en perfil y espalda
	-- Puntos de anclaje de los accesorios: altura en studs desde el suelo y regla de cada ranura.
	Anchors = {
		Cabeza = { height = 6.0, note = "Gorros, coronas, cascos, antenas" },
		Rostro = { height = 4.95, note = "Gafas y bigotes; nunca tapa los dos ojos a la vez" },
		Cuello = { height = 3.9, note = "Bufandas, pajaritas, medallas" },
		Espalda = { height = 2.9, note = "Mochilas, capas, escudos; no tapa la etiqueta del número" },
		Munecas = { height = 2.35, note = "Muñequeras y pulseras; nunca cambian el color de la manopla" },
		Cintura = { height = 1.9, note = "Cinturones y flotadores" },
	},
	BackNumber = true, -- la etiqueta de la espalda lleva el número; el nombre solo aparece en la interfaz
	HeadSeam = true, -- la costura central de la cabeza aparece en todas las vistas y en el logotipo
}

Config.Kits = { -- [§3.17 F-02]
	StripeWidth = 0.4, -- rayas de Tomate: horizontales, blancas, de 0,4 studs…
	StripeGap = 0.6, -- …separadas 0,6
	DotDiameter = 0.4, -- lunares de Cielo: blancos, de 0,4 de diámetro…
	DotGrid = 1, -- …en rejilla de 1 stud
	HighLegibilityOutline = 0.14, -- contorno blanco de 0,14 studs alrededor del torso
	HighLegibilityHidesOthers = true, -- los efectos y accesorios de los demás se ocultan
	ReservedZones = { "TorsoFrontal", "Manoplas", "Brazalete" }, -- [DOC 12 §12.16]
}

-- [§3.18] Reacciones automáticas: un estado sustituye un momento la expresión equipada. Si la equipada ya es
-- una de estas, se mantiene.
Config.Expressions = {
	Auto = {
		Caido = { face = "cara_ojos_de_espiral", duration = "estado" }, -- mientras dure la caída
		Lanzado = { face = "cara_sorpresa_o", duration = "estado" }, -- hasta aterrizar
		CargaCatapulta = { face = "cara_ceno_de_capitan", duration = "estado" }, -- mientras carga
		Gol = { face = "cara_estrellas_en_los_ojos", duration = 3 },
		GolPropia = { anim = "A-30", duration = 2 }, -- se tapa la cara con las manoplas (animación)
		Falta = { face = "cara_sorpresa_o", duration = 1.5 },
		Expulsado = { face = "cara_dormilon", duration = "estado" }, -- en el banquillo
	},
}

---------------------------------------------------------------------------
-- Sensación de juego (Vol. III DOC 02 §2.21–2.25)
---------------------------------------------------------------------------
Config.Feedback = {
	-- [§2.21 / D-45] Realce local, nunca pausa: solo en la pantalla de quien lo vive y sin tocar la simulación.
	Pulse = { scale = 1.05, duration = 0.1 }, -- el cuerpo afectado se infla un 5 % durante 0,1 s (capa visual)
	MicroZoom = { amount = 0.03, duration = 0.12 }, -- micro-zoom de cámara del 3 % durante 0,12 s
	ParticleBudget = 300, -- [§2.24] presupuesto total, cosméticos de los jugadores incluidos
	-- [§2.22] Respuesta a cada evento: sonido (S-xx o descripción), efecto V-xx, cámara, vibración VB-xx e interfaz.
	Events = {
		ObjetivoResaltado = { fx = "V-01", ui = "manoIlumina" },
		AgarreConseguido = { sound = "Agarre", fx = "V-02", vib = "VB-01", ui = "manoLlena" },
		AgarreFallido = { sound = "SoplidoSuave", ui = "manoParpadeaGris" },
		SoltarConImpulso = { sound = "Soltar", fx = "V-03" },
		AbrazarBalon = { sound = "CrujidoVinilo", cam = { kind = "alejar", amount = 0.15 }, ui = "iconoAbrazo" },
		PlacajeAcertado = {
			sound = "Placaje",
			fx = "V-04",
			cam = { kind = "sacudida", duration = 0.15, onlyInvolved = true },
			vib = "VB-02",
			pulse = true,
		},
		PlacajeFallido = { sound = "Fiuuu", fx = "V-05" },
		Caer = { sound = "ChoqueFuerte", fx = "V-02", cam = { kind = "caido" }, vib = "VB-03", pulse = true },
		Levantarse = { sound = "Pop", fx = "brilloProteccion" },
		CargarCatapulta = {
			sound = "CargaCatapulta",
			fx = "V-06",
			cam = { kind = "hombro" },
			vib = "VB-04",
			ui = "arcoVuelo",
		},
		Lanzar = {
			sound = "Lanzamiento",
			fx = "V-07",
			cam = { kind = "alejar", amount = 0.10 },
			vib = "VB-05",
			microZoom = true,
		},
		AterrizajeDuro = { sound = "Flump", fx = "V-02", cam = { kind = "sacudida", duration = 0.1 }, vib = "VB-01" },
		Gol = {
			sound = "Gol",
			fx = "V-08",
			cam = { kind = "repeticion", after = 1 },
			vib = "VB-06",
			ui = "marcadorRebota",
		},
		Trapogol = {
			sound = "Trapogol",
			fx = "V-09",
			cam = { kind = "repeticion", after = 1 },
			vib = "VB-06L",
			ui = "rotuloTrapogol",
		},
		GolEnContra = { sound = "Uuuh", fx = "V-10", ui = "marcadorRivalRebota" },
		Falta = { sound = "Silbato", fx = "V-11", vib = "VB-01", ui = "tarjetaFalta" },
		Expulsion = { sound = "SilbatoLargo", fx = "V-12", ui = "contador20" },
		AvisoEstadio = { sound = "BocinaOSilbido", fx = "V-13", ui = "iconoAvisoBorde" },
		TecnicaSubeNivel = { sound = "Campanilla", fx = "V-14", vib = "VB-01", ui = "avisoTela" },
		Recompensa = { sound = "FanfarriaCorta", fx = "V-15", ui = "tarjetaSeLevanta" },
		RectaFinal = { sound = "Percusion", fx = "V-16", ui = "relojAmbar" },
	},
	-- [§2.23] Patrones de vibración: pulsos {duración ms, intensidad 0–1}, separados por `gap` ms.
	Vibration = {
		["VB-01"] = { pulses = { 20 }, gap = 0, intensity = 0.3 }, -- agarre, falta, técnica (baja)
		["VB-02"] = { pulses = { 40 }, gap = 0, intensity = 0.6 }, -- placaje acertado (media)
		["VB-03"] = { pulses = { 25, 25 }, gap = 60, intensity = 0.3 }, -- caer (baja)
		["VB-04"] = { ramp = true, intensity = 0.6 }, -- rampa de 0 a media durante la carga
		["VB-05"] = { pulses = { 60 }, gap = 0, intensity = 1.0 }, -- lanzar (alta)
		["VB-06"] = { pulses = { 40, 40, 40 }, gap = 80, intensity = 0.6 }, -- gol (media)
		["VB-06L"] = { pulses = { 40, 40, 40, 40, 40 }, gap = 80, intensity = 0.6 }, -- Trapogol: cinco pulsos
	},
	VibrationDefault = 0.6, -- [§2.23 / D-46] de 0 a 100 %, 60 % por defecto; «reducir movimiento» no la apaga
	-- [§2.24] Catálogo de efectos visuales. particles = máximo; mobile = en móvil básico; legible = en alta
	-- legibilidad (número, "igual" u "oculta"). info = efecto de información: nunca se oculta.
	Effects = {
		["V-01"] = {
			name = "Contorno del objetivo",
			duration = "resaltado",
			particles = 0,
			color = "AmarilloBoton",
			mobile = "igual",
			legible = "igual",
			info = true,
		},
		["V-02"] = {
			name = "Pelusa pequeña",
			duration = 0.4,
			particles = 12,
			color = "Crema",
			mobile = 6,
			legible = "igual",
		},
		["V-03"] = {
			name = "Estela corta",
			duration = 0.3,
			particles = 0,
			ribbon = true,
			color = "Cuerpo",
			mobile = "cintaCorta",
			legible = "oculta",
		},
		["V-04"] = {
			name = "Pelusa y botones",
			duration = 0.6,
			particles = 24,
			color = "CremaYBotones",
			mobile = 12,
			legible = "igual",
		},
		["V-05"] = {
			name = "Nube de polvo",
			duration = 0.5,
			particles = 16,
			color = "Suelo",
			mobile = 8,
			legible = "igual",
		},
		["V-06"] = {
			name = "Brillo de carga",
			duration = "carga",
			particles = 20,
			color = "Amarillo",
			mobile = 10,
			legible = "igual",
			info = true,
		},
		["V-07"] = {
			name = "Estela de hilo",
			duration = "vuelo",
			particles = 0,
			ribbon = true,
			color = "Equipo",
			mobile = "igual",
			legible = "oculta",
		},
		["V-08"] = {
			name = "Confeti de retales",
			duration = 2,
			particles = 120,
			color = "EquipoQueMarca",
			mobile = 60,
			legible = 40,
		},
		["V-09"] = {
			name = "Confeti dorado y estrellas",
			duration = 2.5,
			particles = 160,
			color = "Dorado",
			mobile = 80,
			legible = 40,
		},
		["V-10"] = {
			name = "Pelusa gris",
			duration = 1,
			particles = 30,
			color = "Gris",
			mobile = 15,
			legible = "igual",
		},
		["V-11"] = {
			name = "Tarjeta de falta",
			duration = 1.5,
			particles = 0,
			color = "Rojo",
			mobile = "igual",
			legible = "igual",
			info = true,
		},
		["V-12"] = {
			name = "Nube de expulsión",
			duration = 0.8,
			particles = 30,
			color = "Blanco",
			mobile = 15,
			legible = "igual",
		},
		["V-13"] = {
			name = "Aviso de estadio",
			duration = 3,
			particles = 40,
			color = "EspumaOLuzRoja",
			mobile = 20,
			legible = "igual",
			info = true,
		},
		["V-14"] = { name = "Parche que se cose", duration = 1, particles = 0, mobile = "igual", legible = "igual" },
		["V-15"] = {
			name = "Confeti de tela",
			duration = 1.2,
			particles = 60,
			color = "Marca",
			mobile = 30,
			legible = 20,
		},
		["V-16"] = {
			name = "Borde ámbar",
			duration = 30,
			particles = 0,
			color = "Ambar",
			mobile = "igual",
			legible = "igual",
		},
	},
}

-- [§2.25] Biblia de animación [HIP: duraciones de prototipo]. type: Bucle / UnaVez / Aditiva / Procedural.
-- blend = { entrada, salida }; marks = marcas de evento (s) en las que la animación avisa al juego; el servidor usa
-- sus propios tiempos y la animación solo se sincroniza con ellos.
Config.Animation = {
	MaxTracks = 6, -- [§2.25] como máximo 6 pistas activas de las 8 que permite cada Animator (DOC 02 §2.15)
	AnimatorTracks = 8,
	Layers = { "Locomocion", "Torso", "Accion", "Aditiva", "Cara", "Cabeza" },
	Clips = {
		["A-01"] = { name = "Reposo", type = "Bucle", duration = 2.4, blend = { 0.2, 0.2 }, layer = "Locomocion" },
		["A-02"] = {
			name = "Andar",
			type = "Bucle",
			duration = 0.9,
			blend = { 0.15, 0.15 },
			layer = "Locomocion",
			marks = { Pisada = { 0.0, 0.45 } },
		},
		["A-03"] = {
			name = "Correr",
			type = "Bucle",
			duration = 0.6,
			blend = { 0.1, 0.1 },
			layer = "Locomocion",
			marks = { Pisada = { 0.0, 0.3 } },
		},
		["A-04"] = {
			name = "Sprint",
			type = "Bucle",
			duration = 0.45,
			blend = { 0.1, 0.1 },
			layer = "Locomocion",
			marks = { Pisada = { 0.0, 0.225 } },
		},
		["A-05"] = { name = "Tambaleo", type = "UnaVez", duration = 0.6, blend = { 0.05, 0.15 }, layer = "Locomocion" },
		["A-06"] = {
			name = "Bucle de caída",
			type = "Bucle",
			duration = 0.8,
			blend = { 0.05, 0.1 },
			layer = "Locomocion",
		},
		["A-07"] = {
			name = "Levantarse boca arriba",
			type = "UnaVez",
			duration = 1.2,
			blend = { 0, 0.15 },
			layer = "Accion",
			marks = { DePie = { 1.1 } },
		},
		["A-08"] = {
			name = "Levantarse boca abajo",
			type = "UnaVez",
			duration = 1.2,
			blend = { 0, 0.15 },
			layer = "Accion",
			marks = { DePie = { 1.1 } },
		},
		["A-09"] = {
			name = "Levantarse con ayuda",
			type = "UnaVez",
			duration = 0.4,
			blend = { 0, 0.1 },
			layer = "Accion",
			marks = { DePie = { 0.35 } },
		},
		["A-10"] = {
			name = "Sacudirse la pelusa",
			type = "Aditiva",
			duration = 0.5,
			blend = { 0.05, 0.1 },
			layer = "Aditiva",
		},
		["A-11"] = {
			name = "Alcanzar con una mano",
			type = "UnaVez",
			duration = 0.12,
			blend = { 0.03, 0.08 },
			layer = "Torso",
			marks = { Cierre = { 0.12 } },
		},
		["A-12"] = { name = "Llevar de lado", type = "Bucle", duration = 0.6, blend = { 0.1, 0.1 }, layer = "Torso" },
		["A-13"] = { name = "Abrazo", type = "Bucle", duration = 0.8, blend = { 0.1, 0.1 }, layer = "Torso" },
		["A-14"] = { name = "Forcejeo", type = "Bucle", duration = 0.5, blend = { 0.05, 0.1 }, layer = "Torso" },
		["A-15"] = { name = "Colgarse", type = "Bucle", duration = 1.0, blend = { 0.1, 0.1 }, layer = "Accion" },
		["A-16"] = {
			name = "Escalar",
			type = "Bucle",
			duration = 0.7,
			blend = { 0.1, 0.1 },
			layer = "Accion",
			marks = { Agarre = { 0.35 } },
		},
		["A-17"] = {
			name = "Pase",
			type = "UnaVez",
			duration = 0.35,
			blend = { 0.05, 0.1 },
			layer = "Torso",
			marks = { Suelta = { 0.2 } },
		},
		["A-18"] = {
			name = "Carga de catapulta",
			type = "Bucle",
			duration = 0.4,
			blend = { 0.1, 0.05 },
			layer = "Accion",
		},
		["A-19"] = {
			name = "Suelta de catapulta",
			type = "UnaVez",
			duration = 0.25,
			blend = { 0, 0.15 },
			layer = "Accion",
			marks = { Suelta = { 0.05 } },
		},
		["A-20"] = {
			name = "Vuelo del proyectil",
			type = "Bucle",
			duration = 0.6,
			blend = { 0.05, 0.1 },
			layer = "Accion",
		},
		["A-21"] = {
			name = "Empujón",
			type = "UnaVez",
			duration = 0.3,
			blend = { 0.05, 0.1 },
			layer = "Accion",
			marks = { Contacto = { 0.15 } },
		},
		["A-22"] = {
			name = "Placaje en carrera",
			type = "UnaVez",
			duration = 0.45,
			blend = { 0.03, 0.1 },
			layer = "Accion",
			marks = { Ventana = { 0.1, 0.35 } },
		},
		["A-23"] = {
			name = "Placaje en plancha",
			type = "UnaVez",
			duration = 0.6,
			blend = { 0.03, 0.1 },
			layer = "Accion",
			marks = { Contacto = { 0.2 } },
		},
		["A-24"] = {
			name = "Apartar",
			type = "UnaVez",
			duration = 0.25,
			blend = { 0.03, 0.1 },
			layer = "Torso",
			marks = { Contacto = { 0.1 } },
		},
		["A-25"] = {
			name = "Salto",
			type = "UnaVez",
			duration = 0.3,
			blend = { 0.05, 0.1 },
			layer = "Locomocion",
			marks = { Despegue = { 0.08 } },
		},
		["A-26"] = {
			name = "Aterrizaje suave",
			type = "UnaVez",
			duration = 0.25,
			blend = { 0, 0.1 },
			layer = "Locomocion",
		},
		["A-27"] = {
			name = "Aterrizaje duro",
			type = "UnaVez",
			duration = 0.35,
			blend = { 0, 0.1 },
			layer = "Locomocion",
			next = "A-06",
		},
		["A-28"] = { name = "Golpe leve", type = "Aditiva", duration = 0.3, blend = { 0, 0.1 }, layer = "Aditiva" },
		["A-29"] = { name = "Golpe fuerte", type = "Aditiva", duration = 0.45, blend = { 0, 0.1 }, layer = "Aditiva" },
		["A-30"] = {
			name = "Taparse la cara",
			type = "UnaVez",
			duration = 2.0,
			blend = { 0.1, 0.2 },
			layer = "Torso",
			onlyInPause = true,
		},
		["A-31"] = {
			name = "Gesto Lánzame",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Lanzame",
		},
		["A-32"] = {
			name = "Gesto Cadena",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Cadena",
		},
		["A-33"] = {
			name = "Gesto Atrás",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Atras",
		},
		["A-34"] = {
			name = "Gesto Aquí",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Aqui",
		},
		["A-35"] = {
			name = "Gesto Bien",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Bien",
		},
		["A-36"] = {
			name = "Gesto Perdón",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Perdon",
		},
		["A-37"] = {
			name = "Gesto Saludo",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Saludo",
		},
		["A-38"] = {
			name = "Gesto Celebrar",
			type = "UnaVez",
			duration = 1.0,
			blend = { 0.1, 0.1 },
			layer = "Torso",
			gesture = "Celebrar",
		},
		["A-39"] = { name = "Parpadeo", type = "Aditiva", duration = 0.15, every = { 3, 5 }, layer = "Cara" },
		["A-40"] = { name = "Mirar el balón", type = "Procedural", layer = "Cabeza" },
	},
	-- [PROTO] Umbrales de la locomoción (velocidad horizontal en studs/s).
	IdleBelow = 0.6,
	WalkBelow = 9,
	HardLandingSpeed = 40, -- velocidad vertical a partir de la que el aterrizaje es duro (A-27)

	-- ── [U-14] «Anima un juguete con lastre» (Biblia Master Visual & 4D: «El peso llega antes que el hilo») ──────
	-- Todo es visual y del cliente: la raíz física, la hitbox y los tiempos del servidor no cambian.
	-- Una única fuente de pose por articulación y estado (AnimationRules.poseSource). Order = prioridad: manda la
	-- primera fuente que reclame la articulación y esté permitida en el estado; su peso la mezcla sobre la siguiente.
	-- Catalogo = celebración, gesto, pose, victoria y derrota · Postura = catapulta y muralla · Agarre = palmas al
	-- contacto que marca el servidor · Lanzar = pase en dos tiempos · Accion = clip sellado (Act/ActAt) · Gesto =
	-- rueda · Zancada = piernas con apoyos · Manos = llevar y tender · Locomocion = el resto.
	Sources = {
		-- [U-14]
		Order = { "Catalogo", "Postura", "Agarre", "Lanzar", "Accion", "Gesto", "Zancada", "Manos", "Locomocion" },
		Ragdoll = { Caido = true }, -- [U-14] la animación pesa 0: manda el ragdoll
		Exclusive = { Levantandose = "Accion" }, -- [U-14] fuente única del estado mientras esté activa
		States = { -- [U-14] estados en los que puede escribir cada fuente (si falta, en todos menos los de ragdoll)
			Catalogo = { Erguido = true },
			Gesto = { Erguido = true, Aire = true },
			Lanzar = { Erguido = true, Aire = true, Tambaleo = true },
			Zancada = { Erguido = true },
		},
		Joints = { -- [U-14] articulaciones que puede reclamar cada fuente (si falta, todas las que defina su pose)
			Agarre = {
				LeftShoulder = true,
				LeftElbow = true,
				LeftWrist = true,
				RightShoulder = true,
				RightElbow = true,
				RightWrist = true,
			},
			Zancada = {
				LeftHip = true,
				LeftKnee = true,
				LeftAnkle = true,
				RightHip = true,
				RightKnee = true,
				RightAnkle = true,
			},
		},
		-- [U-14] Fuentes rígidas: sin el retardo de extremidad blanda y sin capas aditivas encima (la palma no se
		-- despega del contacto y el pie de apoyo no patina).
		Rigid = { Agarre = true, Zancada = true },
		-- [U-14] Capas aditivas (se suman a la fuente; nunca la sustituyen) y articulaciones que pueden tocar.
		Additive = {
			Golpe = true, -- A-10, A-28 y A-29
			Mirada = { Neck = true }, -- A-40
			CabezaRetraso = { Neck = true },
			Lastre = { Root = true },
			Pulso = { Root = true, LeftShoulder = true, RightShoulder = true }, -- realce local §2.21
		},
	},
	Recover = { Blend = 0.3 }, -- [U-14][PROTO] s de mezcla desde la pose visible del ragdoll al levantarse
	-- [U-14][PROTO] La cabeza llega después: muelle amortiguado sobre el cuello (rad). PerAccel = rad por stud/s² de
	-- aceleración del cuerpo, PerSpeed = rad por stud/s de velocidad (el aire), PerTurn = rad por rad/s de giro.
	HeadLag = { Freq = 2.4, Damping = 0.4, PerAccel = 0.004, PerSpeed = 0.004, PerTurn = 0.03, Max = 0.3 },
	-- [U-14][PROTO] Lastre (centro de masas a Body.CenterOfMassHeight): el cuerpo se balancea alrededor del lastre y
	-- se asienta al frenar y al aterrizar. Drop en studs, Tilt en rad; solo mueve la articulación Root (visual).
	Ballast = {
		Freq = 3.2,
		Damping = 0.38,
		DropPerAccel = 0.004, -- studs por stud/s² de frenada vertical (aterrizaje)
		MaxDrop = 0.4,
		TiltPerAccel = 0.0035, -- rad por stud/s² de aceleración horizontal
		MaxTilt = 0.16,
	},
	-- [U-14][PROTO] Zancada con apoyos: el pie de apoyo retrocede a la velocidad del cuerpo. duty = fracción del
	-- ciclo con el pie en el suelo; step = paso (studs) de la velocidad más baja a la más alta del clip.
	Stride = {
		RateMin = 0.5,
		RateMax = 2.6,
		MaxStep = 1.9, -- lo que da de sí una pierna de 1,5 studs sin hundir la cadera más de la cuenta
		Lift = 0.38, -- altura del pie en el vuelo (studs)
		Match = 1.0, -- cuánto iguala el pie la velocidad del suelo antes de pisar (más = adelanta más la pierna)
		Extend = 0.96, -- la pierna de apoyo nunca se estira del todo (evita el latigazo de rodilla al despegar)
		Clips = {
			["A-02"] = { duty = 0.5, step = { 0.7, 1.5 }, speed = { 0.6, 9 }, bob = 0.06, arm = 0.3, lean = 0.06 },
			["A-03"] = { duty = 0.26, step = { 1.3, 1.6 }, speed = { 9, 16 }, bob = 0.09, arm = 0.55, lean = 0.16 },
			["A-04"] = { duty = 0.2, step = { 1.55, 1.7 }, speed = { 16, 22 }, bob = 0.1, arm = 0.75, lean = 0.3 },
		},
	},
	-- [U-14][PROTO] Pase en dos tiempos sobre A-17: el torso gira antes de la marca «Suelta» (= ActAt del servidor,
	-- instante de liberación) y el codo completa el arco después. Tiempos en s del clip. Hold = punto en el que
	-- espera la carga (atributo PassCharge) con el torso girado hacia atrás.
	Throw = {
		Clip = "A-17",
		Mark = "Suelta",
		Coil = 0.12, -- el torso termina de cargar (girado hacia atrás)
		Hold = 0.13,
		Torso = { 0.13, 0.21 }, -- el torso gira hacia delante: empieza antes de soltar
		Shoulder = { 0.16, 0.27 }, -- el hombro le sigue
		Elbow = { 0.2, 0.35 }, -- el codo se estira desde la suelta y completa el arco
	},
	-- [U-14][PROTO] Recepción: las dos palmas van al punto de contacto del balón que sujeta el servidor.
	-- Spread y Drop (studs) separan y bajan el punto respecto al hombro; Palm = del centro de la manopla al balón;
	-- Present = distancia (studs, de la raíz al balón libre) a la que una mano que busca ya se presenta al balón.
	Grip = { Spread = 0.9, Drop = 0.6, Palm = 0.45, Blend = 0.1, ElbowOut = 0.6, Present = 11 },
}

---------------------------------------------------------------------------
-- Interfaz en imagen (Vol. III DOC 05 §5.13–5.17)
---------------------------------------------------------------------------
Config.UIKit = {
	MinTouch = 44, -- [§5.13] tamaño táctil mínimo
	HandButtons = 72, -- botones de mano en partido
	ControlsOpacity = 0.9, -- [§5.14] controles semitransparentes (90 %)
	FocusLift = 4, -- [§5.13] con mando, el elemento enfocado se eleva 4 px…
	FocusBorder = 3, -- …y gana un borde amarillo de 3 px
	ToastStay = 3, -- aviso: entra, permanece 3 s, sale; uno a la vez y los demás en cola
	ResultsStagger = 0.15, -- [§5.14 F-15] bloques escalonados 0,15 s
	ResultsButtonsMax = 2, -- los botones aparecen a los 2 s como máximo
	IconSizes = { 24, 32, 48, 64 }, -- [§3.25] trazo de 3 px a 64 px, proporcional en el resto
	IconStrokeAt64 = 3,
	IconUse = { Posicion = 32, Falta = 48, Tecnica = 32 }, -- sobre la cabeza / tarjeta / aviso de progreso
	Fonts = { Display = "Archivo Black", Titles = "Inter ExtraBold", Text = "Inter Regular" }, -- 16–18 px en móvil
	TextGrowth = 1.3, -- [§5.17] la interfaz admite textos un 30 % más largos sin cortarse
	MinContrast = 4.5, -- [§3.24 regla 4]
	-- [§3.24] Paletas oficiales (F-11).
	Palette = {
		Playa = { Arena = "#F4D9A0", Gelatina = "#5FD3C9", Coral = "#FF7A59" },
		Nieve = { Nieve = "#F3F7FB", Hielo = "#9BD3F2", Bufanda = "#D9454F" },
		Tejado = { Noche = "#1E2240", NeonRosa = "#FF4FA3", NeonCian = "#3FE0FF", Foco = "#FFC56B" },
		Rarezas = {
			Comun = "#9A938A",
			PocoComun = "#3B9A5E",
			Raro = "#2F8FE0",
			Epico = "#7B4BB7",
			Legendario = "#E39B1C",
			EdicionEspecial = "#C8323A",
		},
	},
	-- [§5.15] Movimiento de la interfaz y su versión con «reducir movimiento» [D-52].
	Motion = {
		CambioPantalla = { normal = "telon", duration = 0.35, reduced = "fundido", reducedDuration = 0.2 },
		BotonPulsado = { normal = "hundir4", duration = 0.08, back = 0.12, reduced = "color" },
		Aviso = { normal = "cuerda", enter = 0.25, stay = 3, exit = 0.2, reduced = "aparecer" },
		TarjetaFalta = { normal = "giro8", duration = 0.15, stay = 1.5, reduced = "sinGiro" },
		BarraProgreso = { normal = "coser", duration = 0.8, reduced = "golpe" },
		MarcadorGol = { normal = "rebote", duration = 0.4, reduced = "brillo" },
		Recompensa = { normal = "confeti", duration = 1.2, reduced = "tarjeta" },
		ColaEncontrada = { normal = "latido2", duration = 0.6, reduced = "color" },
		RectaFinal = { normal = "ambar1Hz", duration = 30, reduced = "ambarFijo" },
	},
}

-- [§5.16 / D-53] Catálogo de avisos: el servidor envía el código N-xx en el mensaje E-09 y el texto vive en la
-- localización (Strings `aviso_N-xx` en ES, EN y PT). Un aviso a la vez; los demás esperan en cola.
Config.Notices = {
	Codes = {
		"N-01",
		"N-02",
		"N-03",
		"N-04",
		"N-05",
		"N-06",
		"N-07",
		"N-08",
		"N-09",
		"N-10",
		"N-11",
		"N-12",
		"N-13",
		"N-14",
		"N-15",
		"N-16",
		"N-17",
		"N-18",
		"N-19",
		"N-20",
		"N-21",
		"N-22",
		"N-23",
		"N-24",
	},
	When = {
		["N-01"] = "PartidoEncontrado",
		["N-02"] = "FalloTeletransporte",
		["N-03"] = "GuardadoPendiente",
		["N-04"] = "PerfilTemporal",
		["N-05"] = "CompraEnCurso",
		["N-06"] = "CompraCompletada",
		["N-07"] = "ArticuloNoDisponible",
		["N-08"] = "NombreClubRechazado",
		["N-09"] = "GestosSilenciados",
		["N-10"] = "VolverTrasAusencia",
		["N-11"] = "BotSustituye",
		["N-12"] = "ExpulsionTemporal",
		["N-13"] = "RankedEnPausa",
		["N-14"] = "RankedBloqueado",
		["N-15"] = "EsperaLargaRanked",
		["N-16"] = "RetoCompletado",
		["N-17"] = "TecnicaSubeNivel",
		["N-18"] = "FinalTemporada",
		["N-19"] = "ArticuloRotativo",
		["N-20"] = "Mantenimiento",
		["N-21"] = "TiendaDesactivada",
		["N-22"] = "ErrorGenerico",
		["N-23"] = "ClipsNoDisponibles",
		["N-24"] = "Desatascar",
	},
	Stay = 3,
	QueueMax = 6, -- [PROTO] avisos en espera; los más viejos se descartan si llegan demasiados
	Empty = { "vacio_club", "vacio_ranura", "vacio_clasificacion" }, -- pantallas vacías (§5.16)
}

-- [Vol. III DOC 01 §1.10 / D-51] Desbloqueo progresivo de funciones. Un anuncio por pantalla; nada caduca.
-- Unirse a un club está disponible desde el primer día.
Config.Unlocks = {
	Order = { "Basico", "Retos", "Tienda", "SugerenciaClub", "CrearClub", "Ranked", "CopaFinDeSemana" },
	Rules = {
		Basico = { tutorial = true, opens = { "Casual", "Vestidor", "Patio", "Gestos" }, announce = "don_resultados" },
		Retos = { matches = 2, opens = { "Retos" }, announce = "latido_retos" },
		Tienda = { matches = 3, opens = { "Tienda", "Pase" }, announce = "aviso_tienda_abierta" },
		SugerenciaClub = { matches = 3, opens = { "SugerenciaClub" }, announce = "tablon_tres_clubes" },
		CrearClub = { level = 5, opens = { "CrearClub" }, announce = "don_rincon" },
		Ranked = { level = 10, matches = 20, opens = { "Ranked" }, announce = "aviso_ranked_abierto" },
		CopaFinDeSemana = { weekend = true, opens = { "Copa" }, announce = "banner_modo" },
	},
	AlwaysOpen = { "UnirseClub" },
}

---------------------------------------------------------------------------
-- Modo arcade [U-06]: posiciones con habilidad especial, tiro cargado, pase directo, balón que cambia y
-- campo con vida. Petición del propietario (30-nov-2026): no está en la Biblia; todos los valores son [PROTO].
-- Lógica pura: Logic/ArcadeRules. Ver docs/DECISION_LOG.md (sección 7).
---------------------------------------------------------------------------
Config.Arcade = {
	-- Alineación por defecto de cada equipo (el Portero siempre; el resto lo elige el jugador o el bot).
	Lineup = { "Ancla", "Defensor", "Corredor", "Delantero" },
	Positions = {
		-- [U-09] Dos posiciones nuevas: Lanzador (pasa y avienta más lejos que nadie) y Electro (rayos).
		-- Cada posición tiene 4 habilidades: `abilities[1]` (= ability) desde el principio y las otras 3 se
		-- desbloquean jugando partidos en esa posición (Config.Arcade.AbilityUnlock).
		Order = {
			"Ancla",
			"Defensor",
			"Tanque",
			"Muelle",
			"Organizador",
			"Corredor",
			"Delantero",
			"Lanzador",
			"Electro",
		},
		Ancla = {
			label = "Portero",
			icon = "🧤",
			ability = "Gigante",
			abilities = { "Gigante", "Atraer", "Patadon", "Muro" },
			depth = 0.82,
			desc = "Se hace gigante y tapa la portería",
		},
		Defensor = {
			label = "Defensor",
			icon = "🛡",
			ability = "PlacajeArea",
			abilities = { "PlacajeArea", "Robo", "Congelar", "Escudo" },
			depth = 0.6,
			desc = "Placaje de área que derriba a todos los rivales cerca",
		},
		Tanque = {
			label = "Tanque",
			icon = "🪨",
			ability = "Imparable",
			abilities = { "Imparable", "Embestida", "Terremoto", "Rebote" },
			depth = 0.45,
			desc = "Nadie lo derriba y arrolla a quien choca",
		},
		Muelle = {
			label = "Muelle",
			icon = "🌀",
			ability = "Supersalto",
			abilities = { "Supersalto", "Chilena", "Trampolin", "Cohete" },
			depth = 0.46,
			desc = "Salta altísimo y carga la catapulta más rápido",
		},
		Organizador = {
			label = "Organizador",
			icon = "🧲",
			ability = "Iman",
			abilities = { "Iman", "PaseMagico", "Intercambio", "Congelar" },
			depth = 0.4,
			desc = "Atrae el balón suelto hacia sus manoplas",
		},
		Corredor = {
			label = "Corredor",
			icon = "👟",
			ability = "Turbo",
			abilities = { "Turbo", "Dash", "Fantasma", "Robo" },
			depth = 0.36,
			desc = "Turbo de velocidad sin gastar resistencia",
		},
		Delantero = {
			label = "Delantero",
			icon = "🎯",
			ability = "Supertiro",
			abilities = { "Supertiro", "Volea", "Efecto", "Misil" },
			depth = 0.28,
			desc = "Tira más fuerte y prepara un supertiro de fuego",
		},
		Lanzador = {
			label = "Lanzador",
			icon = "🏈",
			ability = "PaseBomba",
			abilities = { "PaseBomba", "Cohete", "Patadon", "Dash" },
			depth = 0.5,
			desc = "Avienta el balón más lejos que nadie y lanza pases bomba",
		},
		Electro = {
			label = "Electro",
			icon = "⚡",
			ability = "Rayo",
			abilities = { "Rayo", "Tormenta", "Congelar", "Fantasma" },
			depth = 0.38,
			desc = "Lanza rayos que aturden a los rivales y les quitan el balón",
		},
	},
	-- [U-09] Desbloqueo de habilidades: partidos jugados en esa posición para la 1.ª, 2.ª, 3.ª y 4.ª.
	-- Los bots llevan tantas como marque su nivel (BotAbilities).
	AbilityUnlock = { 0, 1, 3, 6 },
	BotAbilities = { Pelusa = 1, Boton = 2, Hilo = 3, Aguja = 4 },
	-- duration = segundos activa; cooldown = segundos hasta poder usarla otra vez.
	Abilities = {
		Gigante = { duration = 3, cooldown = 15, scale = 2 }, -- ejemplo del propietario: 3 s y 15 s de espera
		PlacajeArea = { duration = 0.4, cooldown = 12, radius = 9, knock = 30 },
		Imparable = { duration = 4, cooldown = 15, knock = 26 },
		Supersalto = { duration = 0, cooldown = 8, jumpMult = 2.4 },
		Iman = { duration = 1.5, cooldown = 14, radius = 24, pull = 46 },
		Turbo = { duration = 3, cooldown = 10, speedMult = 1.6 },
		-- [U-16] pitchMult: el Supertiro sale más raso (un cohete, no un globo): con 1,8× de fuerza y el ángulo normal
		-- subía al techo y, con las bandas de goma, nunca entraba.
		Supertiro = { duration = 6, cooldown = 12, powerMult = 1.8, pitchMult = 0.45 },
		-- [U-09] Habilidades nuevas (petición del propietario, 30-nov-2026). Radios y distancias en studs.
		Atraer = { duration = 0.9, cooldown = 16, radius = 40, pull = 80, steal = 14 }, -- portero: el balón viene de golpe
		Patadon = { duration = 0, cooldown = 9, reach = 10, speed = 104, pitchDeg = 36 }, -- despeje muy fuerte
		Muro = { duration = 4, cooldown = 18, width = 26, height = 16, offset = 5 }, -- pared de cristal ante su portería
		Robo = { duration = 0.35, cooldown = 12, range = 22 }, -- se lanza al que lleva el balón y se lo quita
		Congelar = { duration = 1.2, cooldown = 15, range = 28 }, -- congela al rival más cercano (suelta el balón)
		Escudo = { duration = 4, cooldown = 16, radius = 16 }, -- los compañeros cerca no pueden ser derribados
		Embestida = { duration = 0.5, cooldown = 9, speedMult = 3, knock = 28 }, -- carga que derriba
		Terremoto = { duration = 0, cooldown = 16, radius = 32, up = 30, stun = 0.8 }, -- pisotón: el balón salta
		Rebote = { duration = 6, cooldown = 14, restitution = 0.95, wallBoost = 1.15 }, -- el balón rebota muchísimo
		Chilena = { duration = 0, cooldown = 10, reach = 11, height = 18, speed = 105, pitchDeg = 14 },
		Trampolin = { duration = 9, cooldown = 14, radius = 4.5, up = 46 }, -- deja un trampolín en el suelo
		Cohete = { duration = 0, cooldown = 12, range = 60, flightTime = 1.1 }, -- se dispara hacia el balón
		PaseMagico = { duration = 7, cooldown = 12, steer = 6 }, -- el siguiente pase persigue al compañero
		Intercambio = { duration = 0, cooldown = 16 }, -- cambia el sitio con el compañero más adelantado
		Dash = { duration = 0.35, cooldown = 6, speedMult = 3.2 },
		Fantasma = { duration = 3, cooldown = 14, speedMult = 1.15 }, -- nadie lo derriba ni lo agarra
		Volea = { duration = 0, cooldown = 8, reach = 13, height = 16 }, -- golpea el balón suelto a portería
		Efecto = { duration = 7, cooldown = 10, accel = 70, angleDeg = 22, time = 1.2 }, -- tiro con mucha curva
		Misil = { duration = 7, cooldown = 14, speedMult = 1.35, noGravity = 0.9 }, -- tiro recto como un láser
		PaseBomba = { duration = 7, cooldown = 10, rangeMult = 1.6, speedMult = 1.4 },
		Rayo = { duration = 0, cooldown = 16, range = 40, stun = 1 }, -- rayo al rival más cercano al balón
		Tormenta = { duration = 4, cooldown = 24, radius = 22, every = 1.2, stun = 0.8 }, -- nube sobre el balón
	},
	ShotPowerMult = { Delantero = 1.3, Tanque = 1.15, Lanzador = 1.1 }, -- [U-09] los fuertes tiran más fuerte
	-- [U-09] Fuerza de pase (y de patada larga): el Lanzador avienta el balón mucho más lejos.
	PassPowerMult = { Lanzador = 1.6, Ancla = 1.3, Tanque = 1.2, Organizador = 1.25 },
	-- Tiro cargado: cuanto más se mantiene, más fuerte y más alto. El medidor enseña la fuerza y el ángulo.
	-- [U-09] Barra de fuerza más amplia: de un toque flojo (26) a un cañonazo (112) que marca desde lejos.
	Shot = { chargeTime = 1.2, speedMin = 26, speedMax = 112, pitchMinDeg = 4, pitchMaxDeg = 36, autoAimDeg = 30 },
	-- [U-07] Tiros con más dinamismo (petición del propietario, 30-11-2026):
	-- · Tiro perfecto: soltar con la carga entre perfectFrom y perfectTo → más velocidad y puntería al palo lejano.
	-- · Sobrecarga: mantener más de overHold s con la carga llena → el tiro sale desviado (±overErrorDeg).
	-- · Efecto: la dirección lateral del movimiento al soltar curva el balón (curveAccel studs/s² durante curveTime s).
	-- · De primera: tirar antes de firstTimeWindow s tras recibir un pase → firstTimeMult y carga mínima firstTimeMinCharge.
	-- · Volea: tirar en el aire → volleyMult y el ángulo baja volleyPitchDeg (tiro a la red, no al cielo).
	ShotStyle = {
		perfectFrom = 0.78,
		perfectTo = 0.92,
		perfectMult = 1.1,
		perfectAim = 0.9,
		overHold = 0.45,
		overErrorDeg = 11,
		curveAccel = 30,
		curveTime = 0.9,
		firstTimeWindow = 0.6,
		firstTimeMult = 1.15,
		firstTimeMinCharge = 0.45,
		volleyMult = 1.12,
		volleyPitchDeg = 8,
	},
	-- [U-07] Despeje del portero: con el balón en su zona, lo aleja del peligro. Pase largo a un compañero libre
	-- adelantado; si no hay, patadón hacia la banda con menos rivales del campo contrario.
	Clearance = {
		zoneDepth = 30, -- studs desde su línea de gol en los que el portero despeja en vez de conducir
		holdMin = 0.35, -- el bot espera al menos esto con el balón…
		holdMax = 0.9, -- …y como mucho esto
		panicRadius = 9, -- con un rival a menos de esto, despeja ya
		passMinAdvance = 28, -- el compañero tiene que estar al menos así de adelantado respecto al portero
		openRadius = 7, -- y sin rivales a menos de esto
		speedMin = 58,
		speedMax = 86,
		pitchMinDeg = 30,
		pitchMaxDeg = 46,
		sideZ = 0.55, -- fracción del medio ancho hacia la banda elegida
	},
	-- [U-07] Que no se amontonen todos: por equipo, como mucho `chasers` jugadores van a por el balón; el resto
	-- guarda su zona (defensa: entre el balón y su portería; ataque: abiertos a las bandas).
	Spacing = { chasers = 2, laneZ = 0.5, coverMix = 0.55, attackMix = 0.4 },
	-- Pase directo: elige al compañero mejor colocado delante (o el más cercano) y le da el balón al pie.
	Pass = { coneDeg = 75, lead = 0.4, speed = 48, maxRange = 70 },
	-- [U-09] Pase apuntado (como en el fútbol americano): mantener Pasar enseña la parábola y la distancia;
	-- la distancia crece con el tiempo (de minRange a maxRange × fuerza de la posición en fillTime s).
	-- Un toque corto (< tapTime s) es el pase directo de siempre. Si el punto cae a menos de snapRadius de un
	-- compañero, el pase va a él (con su carrera). La altura del arco es apex × distancia (mínimo apexMin).
	AimPass = {
		tapTime = 0.18,
		minRange = 14,
		maxRange = 110,
		fillTime = 1.1,
		snapRadius = 14,
		apex = 0.22,
		apexMin = 5,
	},
	Throw = { rivalSpeed = 38, rivalUp = 16 }, -- aventar a un rival agarrado
	-- [U-15] Director de dinámicas (1-dic): «que los efectos y dinámicas tengan ese nivel de aleatorio bien
	-- estructurado para que no cambie cada 5 segundos; que tarde un poco más en cambiar». Las cuatro dinámicas grandes
	-- (evento del campo, balón que cambia, reto de la cancha y artefacto) ya no llevan relojes sueltos: van de UNA en
	-- UNA, con calma entre medias, y salen de una bolsa (cada tipo una vez antes de repetir; nunca dos seguidas
	-- iguales). Dentro de cada tipo, el contenido también sale de una bolsa. Los obstáculos vivos cambian de sitio
	-- de pareja en pareja con su propio ritmo, más lento, y nunca mientras se avisa de otra dinámica. Los peligros
	-- propios de cada estadio (§3.23, con sus horas fijas) no cambian. Lógica pura: ArcadeRules.bagNext/directorNext.
	Director = {
		FirstAt = 30, -- [U-16] la primera avisa a los 30 s de JUEGO (antes 25 s de reloj): el partido empieza tranquilo
		Calm = { 28, 38 }, -- calma entre el final de una dinámica y el aviso de la siguiente ([U-16] en tiempo de juego)
		Kinds = { "Evento", "Balon", "Reto", "Artefacto" },
		Warning = 3, -- aviso antes de que empiece (el artefacto aparece directamente: es su propio aviso)
		HopHold = 3, -- con un aviso en pantalla los obstáculos esperan este tiempo antes de saltar
		-- [U-16] Ritmo medido con preview/tools/ritmo.js (docs/estudio/ESTADISTICA_ritmo.md): el director también da el
		-- turno a los saltos de obstáculos y respeta los peligros del estadio, que no se mueven de su hora (§3.23).
		SecondHalfQuiet = 15, -- [U-16] los primeros 15 s de la 2.ª parte no empieza nada nuevo (como el inicio)
		HazardGap = 4, -- [U-16] nada del director avisa ni salta a menos de 4 s de un peligro del estadio: nunca de golpe
		MinGap = 6, -- [U-16] separación mínima entre dos cosas del director (aviso de dinámica y salto de obstáculo)
		HazardIgnore = { "Pista" }, -- [U-16] la pista de Disco solo cambia de color: no cuenta como peligro
		-- [U-16] Los peligros de cada estadio (StadiumHazards, 04f_peligros) son un turno más del director («Estadio»), peso 2 en
		-- su bolsa (2 de cada 6 turnos: ~2 por partido, los dos del estadio): nunca encima de otra dinámica.
		HazardWeight = 2,
		-- [U-16] Presupuesto: un estadio con peligros frecuentes estira la calma ×(1 + per × peligros por minuto), hasta
		-- max (Playa ×1,3 · Tejado ×1,45 · Volcán ×1,6): sus peligros ya dan el ritmo y el total no se dispara.
		HazardStretch = { per = 0.15, max = 1.6 },
		-- [U-16] Un cambio de obstáculos por calma, en su parte central (fracción de la calma): una pareja de setas (o
		-- postes) y una de cañones de banda a la vez, con la misma marca; nunca antes de los 45 s de juego ni en los últimos
		-- finalQuiet s: el campo cambia entre dinámica y dinámica, no encima (antes, setas 2,4/min con su propio reloj).
		Hops = { first = 45, at = { 0.4, 0.6 }, finalQuiet = 30 }, -- [U-17 · P-159] para mitades de Match.HalfDuration; con mitades más cortas, first, finalQuiet y SecondHalfQuiet (para los saltos) se escalan con la mitad
		-- [U-16] Recta final más intensa: en los últimos 85 s del tiempo reglamentario (desde el 3:35 de 5:00) la calma se
		-- acorta a ×0,55 (más dinámicas grandes al final; en los últimos 30 s, sin saltos de obstáculos: Hops.finalQuiet);
		-- en el gol de oro vuelve a la calma normal (que no decida el azar).
		Final = { last = 85, calmMult = 0.55 },
	},
	-- El balón cambia de repente: se anuncia 2 s antes y dura 14 s.
	BallMutators = {
		FirstAt = 22,
		Every = { 22, 30 },
		Warning = 2,
		Duration = 14,
		Order = { "Gigante", "Mini", "Saltarina", "Flotante", "Rapida", "Pesada" },
		List = {
			Gigante = { label = "Balón gigante", scale = 1.6 },
			Mini = { label = "Balón mini", scale = 0.55, speed = 1.15 },
			Saltarina = { label = "Balón saltarín", restitution = 0.92 },
			Flotante = { label = "Balón flotante", gravity = 0.35 },
			Rapida = { label = "Balón rápido", speed = 1.45, damping = 0.4 },
			Pesada = { label = "Balón pesado", speed = 0.65, restitution = 0.12, gravity = 1.5 },
		},
	},
	-- [U-09] Balón vivo (petición del propietario: «que el balón bote, rebote, le puedas pegar con fuerza y que
	-- pegue en las paredes»). Sustituye en el modo arcade al rebote del DOC 02 (0,35).
	BallFeel = {
		restitution = 0.66, -- bote en el suelo
		wallRestitution = 0.8, -- rebote en las bandas y el cristal
		endWallRestitution = 0.45, -- la pared del fondo amortigua: un despeje no vuelve solo a la portería propia
		bounceMinVy = 3, -- por debajo de esta velocidad vertical deja de botar
		groundDecel = 11, -- frenado al rodar (studs/s²)
		damping = 0.4, -- frenado en el aire (en lugar de Ball.LinearDamping)
		maxSpeed = 112,
		cageHeight = 40, -- cristal invisible sobre las paredes hasta el techo: el balón siempre vuelve
		bodyLiftMax = 18, -- un choque fuerte levanta el balón
		bodyLiftK = 0.5,
		catchMaxSpeed = 52, -- un balón más rápido no se agarra: rebota en el cuerpo (el portero sí lo para)
		-- Patada al balón suelto desde cualquier parte: mantener Tiro cerca del balón y soltar.
		kickReach = 6.5,
		kickHeight = 12, -- con un salto llegas más alto (+ la altura del salto)
		kickSpeedMin = 34,
		kickSpeedMax = 100,
		kickPitchMinDeg = 6,
		kickPitchMaxDeg = 32,
		-- Balón caliente: si alguien lo lleva más de carryMax s, quema y sale disparado hacia delante.
		carryMax = 4,
		carryWarn = 1.2,
		hotPop = { speed = 34, up = 24 },
		-- [U-16] Bandas de goma (1-dic): «al disparar muy fuerte la pelota pega en una barrera invisible arriba y
		-- termina siendo gol». Ahora el techo y toda la pared del fondo por ENCIMA del larguero son bandas de goma: el
		-- balón rebota y vuelve al campo (tiro fallido), nunca baja a la portería. El larguero es un cilindro de
		-- verdad (rebota hacia fuera) y un balón que viene del techo no puede ser gol hasta tocar el suelo o a alguien.
		Rubber = {
			bandRestitution = 0.72, -- pared de goma sobre el larguero: devuelve el balón al campo
			bandLift = 4, -- y lo levanta un poco (studs/s) para que el rebote se lea como un bote
			ceilingRestitution = 0.55, -- techo de goma: rebote vertical
			ceilingFriction = 0.7, -- el roce con el techo frena el avance
			endZone = 0.5, -- en la mitad de cada campo más cercana a la portería (fracción del medio largo)…
			backRestitution = 0.55, -- …el techo además devuelve el balón hacia el campo (no hacia la portería)
			crossbarRestitution = 0.6, -- el larguero rebota como un cilindro
		},
	},
	-- [U-10] Sensibilidad de los controles (petición del propietario, 30-nov-2026: «mejora la sensibilidad de los
	-- controles y del área visual»). Vale para todos los Blanditos del modo arcade (también los bots).
	Feel = {
		accelTimeMult = 0.6, -- arranca un 40 % antes (Body.AccelTime × 0,6)
		brakeTimeMult = 0.6, -- y frena un 40 % antes
		turnRateDeg = 900, -- gira más rápido (Body.TurnRateDeg es 540)
		turnStumble = false, -- un giro brusco a toda velocidad ya no hace tambalear
		airControl = 0.6, -- control en el aire (antes 0,35)
		kickReachBonus = 1.5, -- ayuda de patada: tu alcance crece 1,5 studs
		joyDeadZone = 0.12, -- joystick: zona muerta…
		joyCurve = 1.35, -- …y curva de respuesta (más precisión con poco recorrido)
	},
	-- [U-10] Cámara del modo arcade: «Balón» gira sola para que tu Blandito y el balón estén siempre en pantalla
	-- (el DOC 05 §5.9 limita el giro automático a 30°: ese modo sigue disponible como «Detrás»).
	Camera = {
		modes = { "Balon", "Detras", "Lateral" },
		defaultMode = "Balon",
		fov = { Normal = 62, Amplio = 70, MuyAmplio = 78 },
		defaultFov = "Amplio",
		ballCamRate = 3.2, -- rapidez del giro (1/s)
		ballCamDeadDeg = 6, -- no gira por diferencias menores
		ballCamMinDist = 9, -- con el balón más cerca, no gira (evita vueltas locas)
		lookToBall = 0.38, -- el encuadre se desplaza hacia el balón esta fracción
		landingMarker = true, -- marca dónde caerá el balón cuando vuela
		minBallPixels = 16, -- el halo del balón nunca se ve más pequeño que esto
	},
	-- [U-09] Investigación de 5 aspectos que hacen el campo interesante (ver docs/DECISION_LOG.md, U-09):
	-- 1) paredes de cristal que devuelven el balón, 2) cañones fijos en las esquinas para dispararte,
	-- 3) setas de pinball que rebotan balón y jugadores, 4) placas de turbo repartidas, 5) saque desde el cielo.
	FieldFeatures = {
		-- Coordenadas del mapa base (0–112 × 0–64), simétricas por espejo.
		Cannons = {
			at = { { 10, 6 }, { 10, 58 }, { 102, 6 }, { 102, 58 } }, -- sitio de salida; luego cambian de sitio (Hop)
			radius = 3.5,
			flightTime = 1.6,
			reach = 0.62,
			cooldown = 1.5,
			-- [U-16] «Todos los cañones me gustaría que aparecieran en diferentes lugares, no nada más en las esquinas»
			-- (1-dic-2026). Por turnos, UNA pareja espejo cambia a otro sitio de las bandas con el mismo aviso que las
			-- setas de U-12 (marca → se deshilacha → reaparece): ArcadeRules.cannonSpotOk / cannonPick.
			Hop = {
				first = { 10, 16 }, -- [U-16] el primer cambio llega pronto: ya no parecen «de las esquinas»
				every = { 24, 34 }, -- [U-16] luego, una pareja cada tanto (alternando las dos parejas)
				bandInset = { 5, 9 }, -- [U-16] distancia del centro del cañón a la banda (studs): siempre junto a la banda
				xFrac = { 0.22, 0.88 }, -- [U-16] fracción del medio largo; además, nunca dentro de un área (+ areaMargin)
				areaMargin = 6, -- [U-16] distancia extra fuera de cada área
				minMove = 30, -- [U-16] el sitio nuevo está a ≥ 30 studs del viejo (se nota que cambió)
				clear = 12, -- [U-16] distancia libre a setas, carretes, estructuras, jugadores y al otro cañón
				tries = 30, -- [U-16] intentos; si no hay sitio, se queda donde estaba hasta su próximo turno
			},
		},
		Bumpers = { at = { { 40, 32 }, { 72, 32 } }, radius = 3.2, ballBoost = 1.5, playerKnock = 22 },
		BoostPads = { at = { { 56, 8 }, { 56, 56 }, { 28, 32 }, { 84, 32 } }, radius = 3, duration = 1.6, mult = 1.5 },
		SkyDrop = { height = 34 }, -- el balón del saque neutral cae desde el cielo y bota
		-- [U-12] Setas extra por pareja (mapa base, espejo por el centro) para llenar las canchas grandes.
		ExtraBumpers = { { 28, 14 }, { 30, 50 } },
	},
	-- [U-12] Obstáculos vivos (petición del propietario: «que no solo estén estáticos… que puedan moverse poco a poco;
	-- de repente aparece, desaparece y aparece en otro lado»). Valen para setas, placas de turbo, postes del evento
	-- Obstáculos y los carretes nuevos. Siempre en parejas espejo (nadie sale beneficiado) y nunca dentro de un área,
	-- en el círculo central durante un saque ni encima de un jugador o del balón.
	LiveObstacles = {
		Drift = {
			speed = 3.5, -- studs/s como máximo: se ve venir
			amplitude = { 0.1, 0.16 }, -- fracción del medio largo y del medio ancho que recorre cada seta
			maxAmp = 6, -- [auditoría] nunca más de 6 studs del ancla: dos obstáculos vecinos no llegan a tocarse
			period = { 10, 16 }, -- segundos por vuelta (figura de Lissajous, distinta en cada pareja)
		},
		Hop = {
			-- [U-15] cada tanto salta UNA pareja (por turnos): no todas a la vez. [U-16] Con director (vista previa) el turno
			-- lo da él (Director.Hops: uno por calma); este reloj queda de reserva y va más lento (antes 22–30 s: 2,4 saltos/min).
			every = { 40, 55 },
			warn = 1.2, -- antes aparece una marca de tela en el sitio nuevo
			fadeOut = 0.6, -- se deshilacha y deja de chocar al empezar
			gone = 0.8, -- tiempo sin obstáculo
			fadeIn = 0.6, -- se cose de nuevo; vuelve a chocar al terminar
			clearPlayer = 6, -- distancia libre a cualquier jugador o al balón para reaparecer
			clearOther = 22, -- distancia libre a otro obstáculo (≥ 2 × maxAmp + 2 radios + 3: nunca se tocan al derivar)
			centerMargin = 3, -- [auditoría] nunca dentro del círculo central (ni la pareja espejo se cruza en el centro)
			edgeMargin = 10, -- distancia libre a las bandas
			areaMargin = 6, -- distancia extra fuera de cada área
			tries = 24, -- intentos de sitio; si no hay, se queda donde estaba
			sewWait = 0.3, -- si alguien pisa el sitio al coserse, espera (hasta sewRetries veces) en vez de empujar
			sewRetries = 3,
		},
		Pads = { every = { 32, 44 }, minMove = 24 }, -- [U-15] una pareja de placas cambia de sitio cada tanto (≥ 24 studs)
		-- Carretes: bobinas de hilo que ruedan despacio de banda a banda y rebotan balón y jugadores.
		Spools = {
			count = { Amplio = 2, Gigante = 4 }, -- en parejas espejo
			radius = 3.4,
			speed = 6, -- studs/s
			lanes = { 0.6, 0.4 }, -- fracción del medio largo de cada pareja (Amplio usa la primera; lejos de áreas y setas)
			ballBoost = 1.25,
			playerKnock = 10, -- [autojugador] 16 golpeaba demasiado a los jugadores
			pause = { 1.5, 3 }, -- se paran un momento en la banda antes de volver
		},
	},
	-- [U-16] Peligros de estadio (petición del propietario, 1-dic-2026: «que haya estadios donde aparezcan cañones, que
	-- en otro aparezcan los relámpagos, que en el de playa aparezca de repente una tormenta de agua que empuja a todos…
	-- tiburones… muy estructurado… sin que sea tanto de golpe… pero que sea competitiva»). Biblioteca de 6 tipos; cada
	-- estadio usa 2 con su piel. Reglas D-40: simétricos (parejas espejo (x, z) ↔ (−x, −z) o centrados), anunciados
	-- (≥ 2 s), moderados (tambalean o aturden poco; nunca derriban), neutrales con la portería (nada dentro de un área y
	-- el balón nunca recibe empuje hacia una portería: solo de lado o hacia arriba) y legibles. Reglas puras en
	-- Logic/ArcadeRules (hazard*); motor de la vista previa en preview/src/04f_peligros.js. Un valor { Amplio, Gigante }
	-- depende de la cancha. Lo lanza el director de ritmo (U-15, tipo «Estadio»): de uno en uno.
	StadiumHazards = {
		Warning = 2.5, -- [U-16] aviso en el suelo antes de empezar (D-40 pide ≥ 2 s)
		EndFade = 0.8, -- [U-16] tiempo de despedida (fase «fin», sin efecto) para que el dibujo se vaya
		AutoEvery = { 30, 40 }, -- [U-16] solo para pruebas (opts.hazardsAuto): uno cada 30–40 s
		AutoFirst = 15, -- [U-16] solo para pruebas: el primero a los 15 s de juego
		AreaMargin = 6, -- [U-16] distancia extra fuera de cada área (nada nace ni empuja dentro)
		EdgeMargin = 6, -- [U-16] distancia libre a las bandas para las piezas
		HitCooldown = 1.5, -- [U-16] un mismo peligro no vuelve a tocar al mismo jugador antes de 1,5 s
		-- [U-16] Probabilidad de que un bot esquive lo que se ve venir, por nivel (salta la ola o el láser, se aparta
		-- de las marcas): los buenos lo leen mejor, como haría un jugador.
		BotDodge = { Pelusa = 0.3, Boton = 0.5, Hilo = 0.7, Aguja = 0.85 },
		ByStadium = { -- [U-16] reparto del PLAN_ESTUDIO (dos por estadio, coherentes con su tema)
			Playa = { "Ola", "Fauna" },
			Nieve = { "Meteoros", "Fauna" },
			Tejado = { "Rayos", "Canones" },
			Luna = { "Meteoros", "Canones" },
			Volcan = { "Meteoros", "Rayos" },
			Disco = { "Laser", "Canones" },
			Marino = { "Ola", "Fauna" },
			Selva = { "Fauna", "Rayos" },
		},
		Kinds = {
			-- Dos olas nacen en las dos bandas a la vez (pareja espejo) y rompen en el centro: empujan hacia la línea
			-- media (z = 0) a quien pillan (tambaleo al entrar; si saltas justo, no tropiezas). No entran en las áreas.
			Ola = {
				label = "¡Ola!",
				width = { Amplio = 14, Gigante = 18 }, -- [U-16] ancho de cada ola (studs)
				speed = { Amplio = 26, Gigante = 30 }, -- [U-16] más rápida que un sprint (22): no se huye, se salta
				push = 10, -- [U-16] arrastre hacia el centro mientras te cubre (~10 studs en total)
				ballCarry = 20, -- [U-16] el balón suelto se va con la ola (solo de lado: nunca hacia una portería)
				crest = 3, -- [U-16] altura de la cresta: por encima, la ola no te toca
				linger = 0.5, -- [U-16] la rompiente dura un poco en el centro
			},
			-- Criaturas en parejas espejo que cruzan la cancha de banda a banda (ida y vuelta) por carriles fuera de las
			-- áreas, con un vaivén. Tocarlas: tambaleo corto y un empujón; el balón rebota.
			Fauna = {
				label = "¡Fauna!",
				duration = 12, -- [U-16]
				count = { Amplio = 4, Gigante = 4 }, -- [U-16] criaturas (en parejas espejo)
				nearBall = 16, -- [U-16] el primer carril pasa a ±16 studs (en x) de donde está el balón
				radius = 3, -- [U-16]
				speed = 14, -- [U-16] studs/s: menos que correr (16), se puede esquivar
				weave = 5, -- [U-16] vaivén lateral (studs)
				weavePeriod = 3, -- [U-16] segundos por vaivén
				height = 4, -- [U-16] por encima no toca (se salta)
				knock = 12, -- [U-16] empujón al jugador
				ballPush = 10, -- [U-16] empujón lateral al balón al rebotar
				ballUp = 6, -- [U-16] el balón da un saltito al rebotar
				laneGap = 24, -- [U-16] distancia mínima entre carriles
			},
			-- Rayos en parejas espejo: la mitad cerca del balón (donde se juega) y la otra mitad repartida. Marca en el
			-- suelo 1,5 s antes; aturden poco a quien esté dentro; el balón da un salto.
			Rayos = {
				label = "¡Tormenta de rayos!",
				strikes = { Amplio = 6, Gigante = 8 }, -- [U-16] rayos (en parejas espejo)
				every = 0.9, -- [U-16] una pareja cada 0,9 s
				warn = 1.5, -- [U-16] marca en el suelo antes de caer
				radius = { Amplio = 6, Gigante = 7 }, -- [U-16]
				stun = 0.6, -- [U-16] aturdimiento corto (el de la habilidad Rayo es 0,9)
				near = 10, -- [U-16] los rayos «cercanos» caen a ≤ 10 studs de donde estará el balón (se ve venir)
				lead = 0.6, -- [U-16] fracción del aviso que se adelanta la puntería (balón + velocidad × warn × lead)
				nearShare = 0.67, -- [U-16] dos de cada tres parejas son «cercanas»
				ballUp = 22, -- [U-16] salto del balón
				ballPush = 8, -- [U-16] empujón lateral del balón
				flash = 0.5, -- [U-16] el destello dura esto
			},
			-- Bolas que caen del cielo en sitios marcados (sombra que crece); empujan y tambalean al caer y dejan un
			-- charco/cráter que frena un rato.
			Meteoros = {
				label = "¡Lluvia de meteoros!",
				count = { Amplio = 6, Gigante = 8 }, -- [U-16] (en parejas espejo)
				every = 0.8, -- [U-16]
				warn = 1.8, -- [U-16] sombra en el suelo antes del impacto
				radius = { Amplio = 6, Gigante = 7 }, -- [U-16] radio del impacto
				dropHeight = 60, -- [U-16] altura de salida (dibujo)
				near = 12, -- [U-16] los meteoros «cercanos» caen a ≤ 12 studs de donde estará el balón
				lead = 0.6, -- [U-16] fracción del aviso que se adelanta la puntería
				nearShare = 0.67, -- [U-16] dos de cada tres parejas son «cercanas»
				knock = 14, -- [U-16] empujón radial al jugador
				ballUp = 20, -- [U-16]
				ballPush = 10, -- [U-16]
				puddle = { radius = 5, life = 5, slow = 0.55, ballDrag = 1.5 }, -- [U-16] charco: frena (55 % de velocidad), no derriba
			},
			-- Dos cañones (pareja espejo) aparecen en sitios nuevos de las bandas, cerca del juego, y disparan hacia
			-- dentro (girando como mucho maxAim°): la bala tambalea y empuja al primero que pilla; al balón, de lado.
			Canones = {
				label = "¡Cañones!",
				shots = 3, -- [U-16] disparos de cada cañón
				every = 1.8, -- [U-16] segundos entre disparos
				charge = 0.6, -- [U-16] el cañón se ilumina antes de cada disparo
				radius = 3, -- [U-16] radio de la bala (y medio ancho del carril marcado)
				nearBall = 20, -- [U-16] los cañones salen a ±20 studs (en x) de donde está el balón
				maxAim = 35, -- [U-16] mientras carga, gira hacia el juego como mucho 35° (dispara siempre hacia dentro)
				speed = 40, -- [U-16] studs/s
				gunRadius = 3.5, -- [U-16]
				bandInset = 6, -- [U-16] distancia del cañón a la banda
				knock = 14, -- [U-16]
				ballPush = 18, -- [U-16]
				ballUp = 8, -- [U-16]
				height = 4, -- [U-16] por encima no toca (se salta)
			},
			-- Un haz gira despacio alrededor del centro (las dos mitades: simétrico). Hay que saltarlo: si te pilla en
			-- el suelo, tambaleo y un empujoncito. Nunca llega a las áreas.
			Laser = {
				label = "¡Láser!",
				duration = 10, -- [U-16]
				omega = 0.45, -- [U-16] rad/s (una vuelta cada 14 s)
				width = 1.5, -- [U-16] grosor del haz
				height = 1.4, -- [U-16] altura del haz: un salto (4 studs) lo libra
				knock = 8, -- [U-16]
				ballUp = 14, -- [U-16]
				armInset = 6, -- [U-16] el haz acaba a esta distancia de la banda
			},
		},
		-- [U-16] Piel de cada peligro en su estadio (nombre para el dibujo, texto del aviso y ajustes propios).
		Skins = {
			Playa = {
				Ola = { skin = "TormentaAgua", label = "¡Tormenta de agua!" },
				Fauna = { skin = "Tiburones", label = "¡Tiburones!", speed = 16, weave = 4 },
			},
			Nieve = {
				Meteoros = {
					skin = "BolasNieve",
					label = "¡Bolas de nieve!",
					puddle = { radius = 5, life = 6, slow = 0.5, ballDrag = 1.8 }, -- [U-16] montón de nieve
				},
				Fauna = { skin = "Pinguinos", label = "¡Pingüinos!", speed = 17, weave = 2, radius = 2.6 },
			},
			Tejado = {
				Rayos = { skin = "TormentaElectrica", label = "¡Tormenta eléctrica!" },
				Canones = { skin = "Fuelle", label = "¡Cañones de fuelle!" },
			},
			Luna = {
				Meteoros = {
					skin = "Meteoritos",
					label = "¡Meteoritos!",
					puddle = { radius = 5, life = 5, slow = 0.65, ballDrag = 1 }, -- [U-16] cráter de polvo
				},
				Canones = { skin = "Lanzacohetes", label = "¡Lanzacohetes!", speed = 34 },
			},
			Volcan = {
				Meteoros = {
					skin = "RocasLava",
					label = "¡Lluvia de lava!",
					puddle = { radius = 5.5, life = 6, slow = 0.5, ballDrag = 1.8 }, -- [U-16] charco de lava
				},
				Rayos = { skin = "TormentaVolcanica", label = "¡Tormenta volcánica!" },
			},
			Disco = {
				Laser = { skin = "LaserDisco", label = "¡Láser de la pista!" },
				Canones = { skin = "Confeti", label = "¡Cañones de confeti!" },
			},
			Marino = {
				Ola = { skin = "Corriente", label = "¡Corriente marina!", speed = { Amplio = 22, Gigante = 26 } },
				Fauna = { skin = "Medusas", label = "¡Medusas!", speed = 10, weave = 7, radius = 3.4 },
			},
			Selva = {
				Fauna = { skin = "Monos", label = "¡Monos!", speed = 15, weave = 6 },
				Rayos = { skin = "TormentaTropical", label = "¡Tormenta tropical!" },
			},
		},
	},
	-- [U-09] Artefactos: aparecen en el campo y el primero que los toca desata su poder.
	Artifacts = {
		FirstAt = 18,
		Every = { 16, 24 },
		Life = 20, -- [U-15] segundos en el campo si nadie lo coge (antes 16: ahora salen menos veces)
		NearBall = 34, -- [U-15] aparece a ≤ 34 studs del balón, donde se está jugando
		Radius = 3,
		Order = { "Tormenta", "Terremoto", "Gigante", "Copo", "Turbo" },
		List = {
			Tormenta = {
				label = "¡Tormenta de rayos!",
				icon = "⛈",
				duration = 5,
				radius = 28,
				every = 1.1,
				stun = 0.9,
			},
			Terremoto = { label = "¡Terremoto!", icon = "🌋", duration = 5, every = 1.1, up = 26, stun = 0.6 },
			Gigante = { label = "¡Gigante!", icon = "🍄", duration = 6 },
			Copo = { label = "¡Congelados!", icon = "❄", radius = 30, duration = 1.8 },
			Turbo = { label = "¡Turbo de equipo!", icon = "⚡", duration = 5 },
		},
	},
	-- El campo tiene vida: eventos de 10–15 s anunciados 2 s antes.
	ArenaEvents = {
		FirstAt = 40,
		Every = { 30, 40 },
		Warning = 2,
		-- [U-09] Modos del campo nuevos: lava, terremoto, dos balones, cañones, tormenta y suelo de hielo / cintas.
		Order = {
			"Disco",
			"Obstaculos",
			"PorteriaMovil",
			"Viento",
			"PorteriaTamano",
			"Lava",
			"Terremoto",
			"Multibalon",
			"Canones",
			"Tormenta",
			"Hielo",
			"Cintas",
		},
		List = {
			Lava = { label = "¡El suelo es lava!", duration = 12, pools = 6, radius = 9, up = 30, ballUp = 34 },
			Terremoto = { label = "¡Terremoto!", duration = 10, every = 1.4, up = 22, wobble = 6 },
			Multibalon = { label = "¡Dos balones!", duration = 16, scale = 0.7 }, -- un segundo balón, más pequeño
			Canones = { label = "¡Cañones en el campo!", duration = 14, count = 4, radius = 4, flightTime = 1.5 },
			Tormenta = {
				label = "¡Tormenta eléctrica!",
				duration = 12,
				every = 0.9,
				radius = 6,
				warn = 1.1,
				stun = 0.9,
			},
			Hielo = { label = "¡Pista de hielo!", duration = 12, traction = 0.25, ballDecel = 0.3 },
			Cintas = { label = "¡Cintas transportadoras!", duration = 12, bands = 4, speed = 12 },
			Disco = { label = "¡Fiesta en el campo!", duration = 12 }, -- el césped cambia de color y late
			Obstaculos = { label = "¡Obstáculos!", duration = 12, count = 6, radius = 2.6, height = 5 },
			PorteriaMovil = { label = "¡Las porterías se mueven!", duration = 15, width = 30, period = 6 },
			Viento = { label = "¡Viento!", duration = 10, force = 10 },
			-- [U-07] Las porterías cambian de tamaño (ancho × width, alto × height; el ancho nunca pasa de la banda).
			-- «Lider»: crece la portería del equipo que va ganando y encoge la del que pierde (con empate, Gigantes).
			PorteriaTamano = {
				label = "¡Las porterías cambian de tamaño!",
				duration = 14,
				grow = 1.2, -- segundos de la transición
				Order = { "Gigantes", "Mini", "Lider" },
				Variants = {
					Gigantes = { label = "¡Porterías gigantes!", width = 1.25, height = 1.5 },
					Mini = { label = "¡Porterías mini!", width = 0.5, height = 0.6 },
					Lider = {
						label = "¡La portería del líder crece!",
						width = 1.25,
						height = 1.5,
						loserWidth = 0.7,
						loserHeight = 0.8,
					},
				},
			},
		},
	},
	-- [U-07] Retos de la cancha: aparecen en el campo cada 25–35 s y duran 15 s; el primer equipo que lo cumple
	-- recarga las habilidades de todos sus jugadores y gana un acelerón de `boost` s. Se anuncian 2 s antes.
	FieldChallenges = {
		FirstAt = 28,
		Every = { 25, 35 },
		Warning = 2,
		Duration = 15,
		Order = { "Aro", "Zona", "Pases", "Diana" },
		Reward = { boost = 3, retales = 5 },
		List = {
			Aro = { label = "Aro dorado: ¡mete el balón por el aro!", radius = 5, height = 6 }, -- aro vertical
			Zona = { label = "Zona caliente: ¡aguanta el balón dentro 3 s!", radius = 8, hold = 3 },
			Pases = { label = "Cadena: ¡3 pases seguidos sin perderlo!", count = 3 },
			Diana = { label = "Diana: ¡dale con el balón a la diana de la banda!", radius = 4, height = 6 },
		},
	},
}

---------------------------------------------------------------------------
-- [U-11] Prompt 24 «Los del Estante» (petición del propietario, 30-11-2026): los personajes de las láminas
-- (docs/arte/referencias, índice REFERENCIAS.md) como MOLDES sobre la hoja de modelo del Blandito. Datos [PROP]
-- pendientes de aprobación (D-62…D-80): paletas medidas sobre las láminas y ajustadas con las fichas de docs/personajes/fichas
-- (oso en canela, lejos de la pana de Don Relleno; panda en verde oliva).
-- Regla de oro (§6.1): del cuello hacia abajo todos comparten malla, articulaciones y anclajes del M-00; la hitbox
-- es la misma para todos (QA-05/QA-46). Zonas reservadas (frontal del torso, manoplas y brazalete) siempre con el
-- color del equipo. La economía (precios, obtención) se decidirá al final: aquí no hay ni un precio.
---------------------------------------------------------------------------
-- [C-17] Paleta neutra de partido de los moldes: lejos (ΔE ≥ Molds.MatchDeltaE) de los colores de los dos equipos.
local MOLD_NEUTRAL = {
	crema = "#E9D8B4",
	crudo = "#F1E6D0",
	mostaza = "#C9A24A", -- mostaza apagada
	granate = "#6E1A26", -- granate oscuro
	carbon = "#4A4A52", -- gris carbón
	morado = "#6A3F8E",
	plata = "#B8C4CC",
	marino = "#1E2F5C", -- azul marino oscuro (ficha M-08 B-3)
}
Config.Molds = {
	Switch = "moldes_activos", -- interruptor del DOC 14 §14.3: apagado, todos se ven como el M-00
	Default = "M00",
	Order = { "M00", "M01", "M02", "M03", "M04", "M05", "M06", "M07", "M08", "M09", "M10", "M11", "M12", "VR01", "VR02", "CJ01", "CJ02", "CJ03" },
	-- [§6.3 / D-67] Envolvente del molde en studs (el cuerpo mide 6).
	Envelope = { height = 7.2, width = 3.4, tailBack = 1.0, appendixDepth = 1.4, wingsOpenWidth = 6 },
	MatchAccessories = 3, -- [§4] como máximo 3 accesorios en partido…
	MatchProtrusion = 0.3, -- …a no más de 0,3 studs de la silueta
	FrontCoverMax = 0.15, -- [§6.4 / QA-47] nada tapa más del 15 % del frontal
	LapelWidth = 0.15, -- solapas de chaqueta en el frontal: 2 × 0,15 / 2,2 = 13,6 %
	-- [C-17] Regla única de partido: todo color de serie a menos de MatchDeltaE (ΔE*ab, CIE76) de un color de equipo
	-- (Config.Teams, campos TeamRefs: normal y daltonismo) lleva su versión neutra en matchColors (campos del molde) o
	-- matchAcc (accesorios, por tipo). Lo comprueba MoldRules.matchPalette en moldes.spec.
	MatchDeltaE = 20,
	TeamRefs = { "color", "colorblind" },
	Neutral = MOLD_NEUTRAL,
	SerieOnly = { "gloves" }, -- colores que solo se ven fuera del partido (en partido, la zona es del equipo)
	-- [QA-56 / C-08] Etiqueta canónica del número (ficha M-00 §1) y tinta elegida por contraste (WCAG ≥ 4,5:1).
	BackLabel = { width = 0.9, height = 1.1, centerY = 2.95, color = "#F1E4CC", appendixScale = 0.8 },
	NumberInk = { dark = "#2A1A10", light = "#F8F1E4", minContrast = 4.5 },
	-- [C-33] Pantalón y botas: manda la versión de serie del molde salvo que el jugador lleve unos del catálogo
	-- distintos de los de salida (MoldRules.kitOwner).
	KitRule = "MoldeSalvoCatalogo",
	-- Clases (§6.2 / D-72): Cabeza, Apendice (caparazón, alas o capa en la espalda), Completo (malla propia).
	-- ears: forma de las orejas · hats: cómo se comporta un sombrero (Encima / Aplasta / Incompatible) (§6.3 / D-68).
	-- face: estilo del lienzo de rostro (§6.6) · eyes: color del ojo · tail: cola (≤ 1 stud) · appendix: apéndice mayor.
	-- acc: look de serie (como máximo 3 en partido) · sig: animación firma (celebración).
	-- front: frontal de serie de la lámina (solo fuera del partido; en partido el frontal es del equipo) · gloves: manoplas
	-- de serie fuera del partido · matchColors / matchAcc: versión neutra de partido (C-17).
	List = {
		M00 = { name = "Blandito", class = "Cabeza", refs = { "REF-01" }, collection = "Clasica de Liga",
			-- [PROTO · Biblia 4D P-00, láminas A–E y ficha del Blandito maestro] Lino galleta, sarga índigo e hilo oscuro son los
			-- de la ficha; lona cruda (botas), lona miel (lastre) e hilo mostaza están muestreados de las láminas B y E. Todos
			-- quedan a ΔE ≥ 20 de los equipos (C-17): ya no hace falta versión neutra de partido. La camiseta es la del equipo.
			fur = "#C29460", muzzle = nil, eyes = "#1B1512", face = "cosida", ears = "ninguna", hats = "Encima", tail = "ninguna",
			jacket = nil, pants = "#30384D", legs = "#C29460", boots = "#EBDCC0", bootsToe = "#EBDCC0", acc = {}, sig = "salto_estrella",
			thread = "#D9A531", threadDark = "#30251F", cuff = "#30251F", pocket = "#D49A3A", -- cuff: brazalete oscuro · pocket: bolsillo del lastre
			-- body: cuerpo de peluche de la Biblia 4D (lote 1; no se hereda: los conjuntos siguen con el cuerpo anterior hasta su
			-- lote). cloth: tela de cada pieza. rough: rugosidad de la ficha (metalicidad 0, emisión 0).
			body = "peluche", braceletSide = "R", -- brazalete en la muñeca derecha del personaje (láminas A, B y cenital)
			cloth = { head = "lino", torso = "algodon", pants = "sarga", legs = "lino", boots = "lona", gloves = "felpa" },
			rough = { lino = 0.90, sarga = 0.88, algodon = 0.83, hilo = 0.72 },
			-- Medidas de la ficha (studs): brazo de 2,2 con manopla de 0,9; el cuello de la camiseta tapa 0,2 de la cabeza.
			plush = { arm = 2.2, mitt = 0.9, collarCover = 0.2, hem = 2.0, shortsHem = 1.2, bootTop = 0.72 } },
		M01 = { name = "Remiendo", species = "Oso", class = "Cabeza", refs = { "REF-02", "REF-03", "REF-04" }, collection = "Los del Estante",
			-- [PROTO · Biblia 4D P-01, láminas A–D] Felpa cacao #77482D y bufanda #CB393D son los de la lámina A; el resto está
			-- muestreado de las láminas B y C. [C-34] Parche de estrella de fieltro mostaza cosido sobre el ojo izquierdo del
			-- personaje (revisa C-02), ojo derecho de fieltro negro con ceja y dos cruces en la frente. Lo heredan las variantes.
			fur = "#77482D", muzzle = "#E3C49A", inner = "#B9855A", earTrim = "#E9D3AE", eyes = "#1B1512", face = "cosida", ears = "redondas",
			earCut = "medias_lunas", -- cada oreja, dos medias lunas: la de fuera de felpa con ribete y la de dentro clara
			hats = "Encima", tail = "bola", eyePatch = "estrella", starPatch = "#F2B81E", patchBack = "#2A211C", brow = true, marks = "xx",
			headScale = { 1.38, 1.0, 1.0 }, -- cabeza ancha de la lámina B (2,9 × 2,1 × 2,1); con las orejas cabe en 3,4 (§6.3)
			-- jacket: ya no hay chaleco amarillo; se conserva el campo (del color de la felpa) para las variantes que lo heredan.
			jacket = "#77482D", pants = "#6B3E26", legs = "#77482D", boots = "#77482D", bootsToe = "#77482D",
			acc = { "bufanda:#CB393D", "bandolera:#3E2616" }, sig = "abrazo_oso", gloves = "#77482D",
			thread = "#D9A531", threadDark = "#30251F", cuff = "#E3C49A", strap = "#3E2616", pouch = "#6E5530", patch = "#8C8A3C", -- patch: remiendo verde con «x»
			body = "peluche", braceletSide = "R",
			cloth = { head = "felpa", torso = "felpa", pants = "felpa", legs = "felpa", boots = "felpa", gloves = "felpa" },
			plush = { arm = 2.2, mitt = 0.9, collarCover = 0.3, hem = 2.0, shortsHem = 1.2, bootTop = 0.8 },
			-- Frontal de serie (fuera del partido): peto rojo con la estrella y correa del arnés; en partido es del equipo.
			front = { kind = "estrella", base = "#77482D", side = "#4A2E1C", detail = "#F2B81E", detail2 = "#B8262B" },
			matchAcc = { bufanda = MOLD_NEUTRAL.granate } }, -- [C-17] bufanda roja → granate oscuro
		M02 = { name = "Bafle", species = "Panda", class = "Cabeza", refs = { "REF-05", "REF-06", "REF-07" }, collection = "Los del Estante",
			fur = "#F2EDE2", dark = "#26232A", muzzle = "#F2EDE2", inner = "#26232A", eyes = "#F2EDE2", face = "panda", ears = "redondas_oscuras",
			hats = "Encima", tail = "bola_oscura", jacket = "#6E9A2A", pants = "#2E2E36", stripe = "#6E9A2A", legs = "#26232A", boots = "#26232A",
			bootsToe = "#F2EDE2", arms = "#26232A", acc = { "cascos_balon:#26232A", "munequeras:#F2C14E" }, sig = "baile_cascos",
			gloves = "#26232A", front = { kind = "chaleco", base = "#F2EDE2", side = "#6E9A2A", detail = "#F2C14E" } },
		M03 = { name = "Turbo", species = "Conejo", class = "Cabeza", refs = { "REF-08", "REF-09", "REF-10" }, collection = "Los del Estante",
			fur = "#EADCC2", muzzle = "#F4EAD6", inner = "#E98AA0", eyes = "#1b1626", face = "risa", ears = "largas", hats = "Aplasta",
			tail = "pompon", jacket = "#B8232E", trim = "#F1E4CC", pants = "#EADCC2", stripe = "#B8232E", legs = "#EADCC2", boots = "#B8232E",
			bootsToe = "#F1E4CC", acc = { "gafa_una:#7A1622" }, sig = "remolino_orejas", gloves = "#B8232E",
			front = { kind = "cazadora", base = "#B8232E", side = "#F1E4CC", detail = "#F1E4CC" },
			-- [C-17] la cazadora roja se lee como Tomate: en partido, crema con ribete granate.
			matchColors = { jacket = MOLD_NEUTRAL.crema, stripe = MOLD_NEUTRAL.granate, boots = MOLD_NEUTRAL.granate } },
		M04 = { name = "Ovillo", species = "Gato", class = "Cabeza", refs = { "REF-11", "REF-12", "REF-20" }, collection = "Los del Estante",
			fur = "#6E6A70", muzzle = "#E9D9B6", inner = "#E9D9B6", eyes = "#1b1626", face = "risa", ears = "puntiagudas", hats = "Aplasta",
			tail = "rayada", tail2 = "#E9D9B6", jacket = "#3A3640", pants = "#3A3640", legs = "#E9D9B6", boots = "#3A3640", bootsToe = "#E9D9B6",
			acc = { "gafas_aviador:#7A4520", "bufanda:#7A2FB0" }, sig = "saludo_bigotes", gloves = "#5A2F7A",
			front = { kind = "camiseta_abierta", base = "#E0902A", side = "#3A3640", detail = "#E9D9B6" } }, -- la huella solo en el gato (C-20)
		M05 = { name = "Colmillo", species = "Lobo", class = "Cabeza", refs = { "REF-21", "REF-22", "REF-23" }, collection = "Los del Estante",
			fur = "#5E5C66", muzzle = "#CFC6BC", inner = "#E39A92", eyes = "#F2A900", face = "lobo", ears = "puntiagudas", hats = "Aplasta",
			tail = "tupida", tail2 = "#CFC6BC", mane = "#5E5C66", jacket = "#3B3940", trim = "#F28C1E", pants = "#3B3940", stripe = "#F28C1E",
			legs = "#8A8790", boots = "#3B3940", bootsToe = "#CFC6BC", mark = "zigzag_mejilla", markColor = "#F28C1E", acc = {},
			sig = "aullido", gloves = "#3B3940", front = { kind = "camiseta_x", base = "#F28C1E", side = "#3B3940", detail = "#2A2626" },
			-- [C-17] el naranja casi igual al naranja de daltonismo: en partido, mostaza apagada (ribete, franja y zigzag).
			matchColors = { trim = MOLD_NEUTRAL.mostaza, stripe = MOLD_NEUTRAL.mostaza, markColor = MOLD_NEUTRAL.mostaza } },
		M06 = { name = "Axo", species = "Ajolote", class = "Cabeza", refs = { "REF-24", "REF-25", "REF-26" }, collection = "Los del Estante",
			fur = "#F4A9B8", muzzle = "#F8C6D0", inner = "#E8558A", eyes = "#1b1626", face = "risa", ears = "branquias", hats = "Encima",
			tail = "ninguna", jacket = "#2D5DA8", hood = "#7A3FA0", pants = "#F07FA0", legs = "#F4A9B8", boots = "#F4A9B8", bootsToe = "#E8558A",
			acc = {}, sig = "ola_branquias", gloves = "#F4A9B8",
			front = { kind = "sudadera", base = "#2D5DA8", side = "#F4F1EA", detail = "#F07FA0" },
			-- [C-17] la sudadera azul se lee como Cielo: en partido, morada como la capucha.
			matchColors = { jacket = MOLD_NEUTRAL.morado } },
		M07 = { name = "Brujula", species = "Tortuga", class = "Apendice", refs = { "REF-27", "REF-28" }, collection = "Los del Estante",
			fur = "#8BC34A", muzzle = "#C5E08A", eyes = "#1b1626", face = "boton", ears = "ninguna", hats = "Encima", tail = "ninguna",
			appendix = "caparazon", shell = "#6E8B2E", shell2 = "#D08A2A", jacket = "#6B5428", trim = "#8C3B22", pants = "#6E5232", legs = "#8BC34A",
			boots = "#5A4028", bootsToe = "#C9A66B", acc = { "gafas_aviador:#8A5A32" }, prop = "mapa", sig = "mapa", gloves = "#5A4028",
			front = { kind = "peto", base = "#E6D6AE", side = "#6B5428", detail = "#C9A66B" },
			matchColors = { shell2 = MOLD_NEUTRAL.mostaza } }, -- [C-17] placas ocre ≈ naranja de daltonismo
		M08 = { name = "Pompon", species = "Pinguino", class = "Completo", refs = { "REF-29", "REF-30", "REF-31" }, collection = "Invierno de Lana",
			fur = "#1E1E26", muzzle = "#F4F1EA", eyes = "#1b1626", face = "pinguino", ears = "ninguna", hats = "Encima", tail = "pinguino",
			beak = "#F2A33A", pants = "#1E1E26", legs = "#1E1E26", boots = "#F2A33A", bootsToe = "#F2A33A",
			acc = { "gorro_pompon:#2F6FD0", "bufanda:#2F6FD0" }, sig = "deslizar", gloves = "#1E1E26",
			front = { kind = "babero", base = "#F4F1EA", side = "#1E1E26" },
			-- [C-17] gorro y bufanda #2F6FD0 ≈ Cielo; pico y patas ≈ naranja de daltonismo (ficha M-08 B-3).
			matchColors = { beak = MOLD_NEUTRAL.mostaza, boots = MOLD_NEUTRAL.mostaza, bootsToe = MOLD_NEUTRAL.mostaza },
			matchAcc = { gorro_pompon = MOLD_NEUTRAL.marino, bufanda = MOLD_NEUTRAL.marino } },
		M09 = { name = "Cascabel", species = "Reno", class = "Cabeza", refs = { "REF-32", "REF-33", "REF-34" }, collection = "Invierno de Lana",
			fur = "#9A6234", muzzle = "#E2C7A0", inner = "#E2C7A0", eyes = "#1b1626", face = "boton", ears = "astas", hats = "Aplasta",
			tail = "ninguna", antler = "#8E4F26", nose = "#4A2E1C", jacket = "#C9A66B", pants = "#6E5232", legs = "#9A6234", boots = "#5A4028",
			bootsToe = "#E2C7A0", acc = { "panuelo:#B8232E" }, sig = "cascabeleo", gloves = "#B8232E", -- sin gafas (C-20)
			front = { kind = "chaleco_brujula", base = "#7A4A2A", side = "#C9A66B", detail = "#E8B23A" },
			matchAcc = { panuelo = MOLD_NEUTRAL.granate } }, -- [C-17] pañuelo rojo → granate oscuro
		M10 = { name = "Tuerca", species = "Robot", class = "Cabeza", refs = { "REF-35", "REF-36", "REF-40" }, collection = "Retales del Espacio",
			fur = "#D9C6A2", muzzle = nil, eyes = "#43E5F0", face = "pantalla", ears = "auriculares", hats = "Encima", tail = "ninguna",
			screen = "#14202C", jacket = "#C8323A", pants = "#2E5DB0", legs = "#D9C6A2", boots = "#2E5DB0", bootsToe = "#D9C6A2",
			cups = "#2E5DB0", gloves = "#2E5DB0", front = { kind = "tuerca", base = "#D9C6A2", side = "#C8323A", detail = "#2E5DB0", detail2 = "#F2C14E" },
			-- [C-24] chaleco rojo y tramos azules: los dos equipos en uno. En partido, mostaza y gris carbón.
			matchColors = { jacket = MOLD_NEUTRAL.mostaza, pants = MOLD_NEUTRAL.carbon, boots = MOLD_NEUTRAL.carbon, cups = MOLD_NEUTRAL.carbon },
			antenna = "#F2C14E", acc = {}, sig = "baile_robot" },
		M11 = { name = "Brasa", species = "Dragon", class = "Apendice", refs = { "REF-37", "REF-41", "REF-42", "REF-43" }, collection = "Monstruos de Tela",
			-- Hocico del color de la piel con fosas (no una bola roja) y casaca con ribete dorado (REF-37, REF-41…43).
			fur = "#8A1C28", muzzle = "#8A1C28", nose = "#3A0C12", inner = "#E8A93A", eyes = "#1b1626", face = "dragon", ears = "cuernos",
			hats = "Aplasta", tail = "dragon", appendix = "alas", wing = "#E8622A", gold = "#E8A93A", jacket = "#7A1622", trim = "#E8A93A",
			pants = "#8A1C28", legs = "#8A1C28", boots = "#7A1622", bootsToe = "#8A1C28", acc = { "cinturon_estrella:#6B4A2E" },
			prop = "fuego_hilo", sig = "aliento_hilo", gloves = "#8A1C28",
			front = { kind = "escamas", base = "#8A1C28", side = "#7A1622", detail = "#E8A93A" },
			matchColors = { wing = MOLD_NEUTRAL.mostaza } }, -- [C-17] membrana naranja ≈ Tomate
		M12 = { name = "Orbita", species = "Alien", class = "Cabeza", refs = { "REF-44", "REF-45" }, collection = "Retales del Espacio",
			fur = "#8CC63F", muzzle = nil, eyes = "#14141a", face = "alien", ears = "antenas", hats = "Aplasta", tail = "ninguna",
			jacket = "#B8BCC4", pants = "#B8BCC4", legs = "#B8BCC4", boots = "#8A8E98", bootsToe = "#B8BCC4", patch = "#D9A03A", acc = {}, sig = "flotar",
			gloves = "#8CC63F", front = { kind = "pechera", base = "#B8BCC4", side = "#8A8E98", detail = "#D9A03A" } },
		VR01 = { name = "Remiendo Real", base = "M01", class = "Apendice", refs = { "REF-38" }, collection = "Los del Estante",
			appendix = "capa", cape = "#8E1E2E", gold = "#E8B23A", acc = { "corona_terciopelo:#8E1E2E", "bandolera:#5A3A22" }, sig = "coronacion",
			tail = "ninguna", -- la cola del oso asomaba a través de la capa abierta (REF-38 no la muestra)
			front = { kind = "estola", base = "#C9A15A", side = "#8E1E2E", detail = "#E8B23A" } },
		VR02 = { name = "Colmillo de Hielo", base = "M05", class = "Cabeza", refs = { "REF-39" }, collection = "Los del Estante",
			jacket = "#1B2550", trim = "#3FD6E8", pants = "#1B2550", stripe = "#3FD6E8", boots = "#1B2550", acc = { "cuello_cristal:#3FD6E8" }, sig = "aullido_hielo",
			frost = "#DCEFF5", -- [C-27] variante con escarcha en el pelo (no solo ropa)
			front = { kind = "galones", base = "#1B2550", side = "#1B2550", detail = "#3FD6E8" },
			matchColors = { trim = MOLD_NEUTRAL.plata, stripe = MOLD_NEUTRAL.plata } }, -- [C-24] cian cerca de Cielo: en partido, plata
		CJ01 = { name = "Capitan Boton", base = "M00", class = "Cabeza", refs = { "REF-47", "REF-48" }, collection = "Baul de Disfraces",
			jacket = "#2B2622", trim = "#D9A23A", pants = "#D7C29A", legs = "#D7C29A", boots = "#6B3F22", bootsToe = "#6B3F22",
			acc = { "tricornio:#2B2622", "panuelo_cabeza:#C0222C", "parche:#1b1626" }, prop = "sable_tela", sig = "abordaje",
			gloves = "#6B3F22", front = { kind = "camisa_cordon", base = "#EADBC0", side = "#2B2622", detail = "#6B3F22" },
			matchAcc = { panuelo_cabeza = MOLD_NEUTRAL.granate } }, -- [C-17] pañuelo rojo → granate oscuro
		CJ02 = { name = "Hilvan", base = "M00", class = "Cabeza", refs = { "REF-49", "REF-50", "REF-51" }, collection = "Baul de Disfraces",
			face = "ninja", jacket = "#2A2626", trim = "#2E3A6A", pants = "#2A2626", legs = "#2A2626", boots = "#2A2626", bootsToe = "#2A2626",
			acc = { "capucha_ninja:#2E2A55", "faja:#6E4A5A" }, prop = "pergamino", sig = "humo_hilo", gloves = "#2A2626",
			front = { kind = "kimono", base = "#2A2626", side = "#2E3A6A", detail = "#D9A23A" } },
		CJ03 = { name = "Pirueta", base = "M00", class = "Cabeza", refs = { "REF-52", "REF-53" }, collection = "Baul de Disfraces",
			fur = "#F1E6D0", face = "payaso", jacket = "#6A2FA0", jacket2 = "#C0222C", pants = "#6A2FA0", legs = "#C0222C", boots = "#C0222C",
			bootsToe = "#F1E6D0", acc = { "gorro_bufon:#6A2FA0", "gorguera:#2A6FC0" }, sig = "voltereta",
			gloves = "#FFC23C", -- [C-29] manoplas amarillas fuera del partido (no las verde lima de la lámina)
			front = { kind = "bufon", base = "#6A2FA0", side = "#C0222C", detail = "#F2B82A" },
			-- [C-17] rojo del mono, piernas, zapatos y cuerno ≈ Tomate → granate oscuro; gorguera azul ≈ Cielo → crudo.
			matchColors = { jacket2 = MOLD_NEUTRAL.granate, legs = MOLD_NEUTRAL.granate, boots = MOLD_NEUTRAL.granate },
			matchAcc = { gorguera = MOLD_NEUTRAL.crudo } },
	},
}

---------------------------------------------------------------------------
-- [U-08] Tablero «Proyecto Alejandría» (petición del propietario, 30-nov-2026): gemas, cofres y Copa Trapo.
-- Todo es estético: ninguna recompensa cambia velocidad, tamaño de choque ni fuerza (sin pago para ganar).
-- Las gemas solo se ganan jugando (medallas, niveles, cofres, Copa); compran artículos Raro, Épico y Legendario.
---------------------------------------------------------------------------
Config.Gems = {
	Prices = { Raro = 150, Epico = 300 }, -- los Legendarios no se compran: llegan por medallas, niveles, victorias o cofres
	PerMedal = { Bronce = 5, Plata = 10, Oro = 25 }, -- según la recompensa en Retales de la medalla (50/100/200)
	PerLevel = 2, -- gemas al subir de nivel
}

Config.Chests = {
	Order = { "Madera", "Plata", "Oro", "Violeta" },
	-- Cada cofre da `items` artículos que aún no tienes (con las probabilidades de `weights`, siempre visibles en la
	-- interfaz), Retales y gemas dentro de los rangos. Si ya lo tienes todo, se convierte en Retales.
	Tiers = {
		Madera = {
			label = "Cofre de madera",
			color = "#B0773A",
			items = 1,
			coins = { 40, 120 },
			gems = { 0, 2 },
			weights = { Comun = 70, PocoComun = 30 },
		},
		Plata = {
			label = "Cofre de plata",
			color = "#C9D2E6",
			items = 1,
			coins = { 100, 300 },
			gems = { 2, 8 },
			weights = { Comun = 35, PocoComun = 40, Raro = 25 },
		},
		Oro = {
			label = "Cofre de oro",
			color = "#FFC23C",
			items = 2,
			coins = { 250, 600 },
			gems = { 8, 25 },
			weights = { PocoComun = 30, Raro = 45, Epico = 25 },
		},
		Violeta = {
			label = "Cofre violeta",
			color = "#8A4DFF",
			items = 2,
			coins = { 500, 1200 },
			gems = { 25, 60 },
			weights = { Raro = 40, Epico = 40, Legendario = 20 },
		},
	},
	-- Qué cofre llega en cada momento (nunca se compran).
	Sources = {
		LevelUp = "Madera",
		Level5 = "Plata",
		Level10 = "Oro",
		Level25 = "Violeta",
		Medal = "Plata",
		CupChampion = "Oro",
		CupFinalist = "Plata",
		CupUnbeaten = "Violeta",
		RankedPromotion = "Oro",
	},
}

-- Copa Trapo: eliminatoria contra bots, tres rondas de partidos cortos con rivales cada vez más fuertes.
Config.Cup = {
	Rounds = {
		{ label = "Cuartos de final", level = "Boton" },
		{ label = "Semifinal", level = "Hilo" },
		{ label = "Final", level = "Aguja" },
	},
	Length = "Corta",
	Rewards = {
		Champion = { retales = 200, gems = 20 },
		Finalist = { retales = 60, gems = 5 },
		Participation = { retales = 20, gems = 0 },
	},
}

-- Códigos canjeables una sola vez (en Roblox los valida el servidor; la vista previa los valida en local).
Config.Codes = {
	ALEJANDRIA = { chest = "Oro" },
	TRAPOBALL = { retales = 500 },
	CORONA = { gems = 100 },
	GG = { chest = "Madera" },
}

---------------------------------------------------------------------------
-- Equipos (DOC 03 §3.4; DOC 04 regla 3): color + patrón obligatorio
---------------------------------------------------------------------------
Config.Teams = {
	A = {
		key = "A",
		name = "Tomate",
		pattern = "Rayas", -- rayas blancas horizontales
		side = -1, -- campo izquierdo
		color = Color3.fromRGB(232, 72, 59), -- #E8483B
		dark = Color3.fromRGB(150, 38, 30),
		light = Color3.fromRGB(255, 190, 180),
		colorblind = Color3.fromRGB(240, 138, 36), -- #F08A24
		colorblindDark = Color3.fromRGB(160, 82, 12),
		colorblindLight = Color3.fromRGB(255, 208, 160),
	},
	B = {
		key = "B",
		name = "Cielo",
		pattern = "Lunares", -- lunares blancos
		side = 1, -- campo derecho
		color = Color3.fromRGB(47, 143, 224), -- #2F8FE0
		dark = Color3.fromRGB(20, 78, 142),
		light = Color3.fromRGB(170, 212, 250),
		colorblind = Color3.fromRGB(45, 95, 211), -- #2D5FD3
		colorblindDark = Color3.fromRGB(20, 44, 120),
		colorblindLight = Color3.fromRGB(165, 186, 245),
	},
}

---------------------------------------------------------------------------
-- Lugares (DOC 06 §6.10)
---------------------------------------------------------------------------
Config.Places = {
	LobbyPlaceId = 0, -- rellenar al publicar
	MatchPlaceId = 0,
}

Config.Telemetry = {
	HeartbeatInterval = 60, -- [DOC 08 §8.6] server_hb / client_fps cada minuto
	DebugPrint = false,
}

-- Experimentos (DOC 07 §7.17; DOC 08 §8.3). Asignación 50/50 estable por jugador.
Config.Experiments = {
	X01 = { name = "Equipaciones destacadas", variants = { "SinDestacados", "ConjuntoDestacado" }, active = false },
	X02 = { name = "Probar en el vestidor", variants = { "BotonProbar", "SinBoton" }, active = false },
	X03 = { name = "Precio de conjunto", variants = { "Proporcional", "Fijo" }, active = false },
	X04 = { name = "Niveles gratuitos del pase", variants = { "Veinte", "Diez" }, active = false },
}

Config.Dev = {
	StudioFreePurchases = true, -- en Studio, sin IDs de productos, simula compras para probar el flujo
	StudioSkipTutorial = false,
}

---------------------------------------------------------------------------
-- [U-17] Pieles de estadio («TRAPOBALL · Estadios: modelado y producción», 22 pp.).
-- La piel es SOLO presentación: el constructor (ArenaBuilder) sigue creando suelo, límites, agarres, redes y
-- colchonetas, y la piel se monta encima, una por arena, en `Estadio > Deco > Piel`. Las cifras marcadas «PDF»
-- salen del documento; las marcadas [PROTO] son de este adaptador y se ajustan al ver el arte en Studio.
-- Lógica pura: Logic/StadiumSkin. Cliente: Arena/SkinMount y Arena/StadiumPresenter. Registro: AssetRegistry.
---------------------------------------------------------------------------
Config.StadiumSkins = {
	Switch = "pieles_estadio", -- interruptor de LiveOps (apagado por defecto: camino clásico intacto)
	Sedes = { "Playa", "Nieve", "Tejado" },
	Folder = "Piel", -- carpeta de la piel dentro de `Deco` (PDF p. 18)
	Tier = "Movil", -- [PDF p. 17] el GLB «Móvil · partido» es el único que se monta en un partido; «Alta» es de referencia
	Template = { length = 112, width = 64 }, -- [PDF p. 3] tapiz de la plantilla: 112 × 64 con el pivote en su centro, y = 0
	TriangleBudget = 45000, -- [encargo §6] por sede, contado DESPUÉS de repetir módulos
	-- [PDF p. 18] Un GLB activo por sede: cada cliente monta solo la piel de SU arena (Arena/SkinController).
	-- [PROTO] Margen con el estadio vecino: una pieza que, YA COLOCADA, llegue a menos de 10 studs de la mitad de
	-- Field.ArenaSpacing (un mar o una ciudad muy extensos, PDF p. 18) no se monta y se anota en los avisos.
	NeighbourMargin = 10,
	-- [PROTO] Huella del modelo: si la plantilla trae más de 1,5 veces las mallas del GLB móvil (p. 17) es que se
	-- ha importado el GLB «Alta» (283 000–375 000 triángulos) y no se monta.
	MeshSlack = 1.5,
	-- Capas de la piel (PDF p. 18) y qué se hace con cada una al cambiar el tamaño de la cancha:
	--   estirar   → solo la superficie; la tela se repite (la puntada mide lo mismo)
	--   recolocar → se mueve con su línea de gol; no cambia de tamaño (portería 40 × 21, marco 6, red 9)
	--   repetir   → se repite por sectores a lo largo de la banda o del fondo
	--   alejar    → se separa lo que crece el campo, sin estirarse ni repetirse
	--   anclar    → sigue al punto del campo al que pertenece (banda, esquina, cañón)
	Layers = {
		{ name = "Campo", op = "estirar" },
		{ name = "Metas", op = "recolocar" },
		{ name = "Gradas", op = "repetir" },
		{ name = "Telon", op = "alejar" },
		{ name = "Animados", op = "anclar" },
	},
	LowQualitySkip = { "Telon" }, -- [PROTO] en calidad Baja no se monta el telón lejano; las señales se conservan
	AnimatedPrefixes = { Ola = "Ola_", Fuelle = "Fuelle_", Banderin = "Banderin_" }, -- [PDF p. 18] nodos animados por nombre
	ModuleLength = 16, -- [PDF p. 5] módulo de grada (fila de hamacas) en studs
	StitchTile = 4, -- [PROTO] studs por repetición de la tela del tapiz (se confirma con Mapas/Valores_PBR)
	EndGap = 1e-3, -- tolerancia al comprobar que los sectores repetidos casan sin hueco
	FitTolerance = 0.5, -- [PROTO] studs: si el tapiz importado no mide 112 × 64 centrado en el pivote, la piel no se monta
	-- [PROTO] Cota de la cara superior del tapiz respecto al pivote: «centro del tapiz a cota cero» (PDF p. 3). Más
	-- alto taparía las líneas nativas (que suben 0,06); más bajo dejaría ver el suelo nativo.
	TopRange = { -0.05, 0.02 },
	AxisTolerance = 10, -- [PROTO] grados que puede desviarse el eje de un fuelle de la diagonal de su cañón
	PivotMarker = "Pivote", -- pieza o Attachment opcional que marca el centro del tapiz en la plantilla
	NoRepeatAttribute = "NoRepetir", -- sector de grada que no se repite (solo se aleja con su lado)
	-- Nombres de las piezas dentro de un nodo animado: la base no se mueve, la espuma cambia de opacidad y la
	-- boquilla se enciende. El resto del nodo sigue la pose.
	NodeParts = { fixed = "Zocalo", foam = "Espuma", glow = "Boquilla" },
	-- Cada nodo animado se empareja con su sitio: la ola por banda y el fuelle por cañón. La pieza nativa que
	-- ocupa el sitio de un fuelle (prefijo + id del cañón) se oculta en el cliente solo si ese fuelle existe.
	NodeSides = { "Norte", "Sur" }, -- Norte = banda de z negativa
	NodeNative = { Fuelle = "CanonAire" },
	HiddenAttribute = "TB_PielOculta", -- marca local de una pieza nativa oculta por la piel (para restaurarla siempre)
	-- Piezas nativas que la piel puede tapar (solo se ocultan EN EL CLIENTE con LocalTransparencyModifier: la
	-- colisión, las consultas, TB_Grabbable y TB_Floor no cambian). Una pieza solo se oculta si la piel trae esa capa
	-- Y una pieza de esa capa la cubre de verdad (su centro cae dentro, ± FitTolerance): si no, se queda a la vista y
	-- se anota `sin_cobertura`. El suelo de la portería no está: el tapiz mide 112 × 64 y no llega a él.
	HideNative = {
		Campo = { "CampoBase" },
		Metas = { "Poste", "Larguero", "RedLateral", "RedTecho", "RedFondoElastica", "MarcoFondo" },
		Gradas = { "Grada", "Peluche", "BanquilloRespaldo", "ParedHinchable", "ParedFondo" },
		Telon = { "Edificio", "Ventanas", "Exterior", "ExteriorFondo" },
	},
	-- Piezas firma (torres con flotador, muñecos, antenas y chimeneas): la original agarrable se conserva en
	-- Grabbables y solo se oculta si la plantilla lleva el atributo `OcultaFirmas` (se pone en Studio tras comprobar
	-- que la pieza de la piel coincide con el agarre).
	SignatureAttribute = "OcultaFirmas",
	Signature = { "TorreHinchable", "FlotadorTorre", "MunecoNieve", "MunecoNieveCabeza", "Antena", "Chimenea" },
	-- Nunca se ocultan: líneas, círculo, colchonetas, límites, suelos de juego y marcadores de peligro (encargo §3).
	KeepNative = {
		"Linea",
		"LineaHielo",
		"Circulo",
		"Colchoneta",
		"Limite",
		"TechoInvisible",
		"BandaGoma",
		"BandaArena",
		"PistaHielo",
		"AroHielo",
		"SueloPorteria",
		"Banquillo",
	},
	KeepNativePrefix = { "Aterrizaje" }, -- las dianas de los cañones llevan el id detrás (AterrizajeA, AterrizajeB)
	-- Alturas de las marcas sobre el tapiz para que nada parpadee (z-fighting): cada capa, 0,01 por encima de la anterior.
	Lift = { band = 0.02, line = 0.03, marker = 0.04, overIce = 0.22, rim = 0.23 }, -- [PROTO]
	-- Nieve (encargo §3): círculo de saque dibujado SOBRE el disco de hielo y aro fino contrastado en su borde.
	IceRim = { width = 0.5, segments = 48, color = Color3.fromRGB(85, 119, 153) }, -- #557799 Denim [PDF p. 8]
	-- Ambiente sincronizado con los avisos y disparos del servidor (encargo §5). Tiempos del clip de 2 s a 24 fps.
	Presentation = {
		ExpireGrace = 0.6, -- [PROTO] un aviso sin disparo (LiveOps apagó la ola) caduca a los 0,6 s de la hora prevista
		ResumeGap = 1, -- [PROTO] s sin juego (gol, falta) tras los que el servidor repite el aviso pendiente con lo que falta de verdad
		FadeOut = 0.5, -- [PROTO] salida suave de un aviso caducado
		Ola = {
			crest = 0.56, -- [PDF p. 7] la cresta sube 0,56 studs…
			rise = 0.5, -- … con el máximo a 0,5 s del disparo…
			settle = 1.5, -- … y se asienta a 1,5 s
			warnSwell = 0.15, -- [PROTO] durante el aviso la espuma asoma el 15 % de la cresta
			foam = Color3.fromRGB(203, 234, 229), -- [PROTO] espuma: Menta #53B9AA aclarada al 70 % (paleta de Playa)
			water = Color3.fromRGB(83, 185, 170), -- Menta #53B9AA [PDF p. 4]
			deep = Color3.fromRGB(49, 138, 151), -- Mar #318A97 [PDF p. 4]
		},
		Fuelle = {
			compress = 0.78, -- [PDF p. 15] el fuelle se comprime al 78 %…
			expand = 1.09, -- … y se expande al 109 %…
			expandTime = 0.125, -- … en 0,125 s (de 0,875 a 1,0 s del clip)
			settle = 1.0, -- [PROTO] vuelve al 100 % en 1 s
			body = Color3.fromRGB(128, 61, 73), -- Ciruela #803D49 [PDF p. 12]
			rim = Color3.fromRGB(182, 124, 72), -- Cobre #B67C48 [PDF p. 12]
			warn = Color3.fromRGB(234, 196, 121), -- Ámbar #EAC479 [PDF p. 12]
			size = 5, -- [PROTO] maqueta del fuelle: como el cañón nativo (5 studs)
		},
		Banderin = { period = 2, forward = 6.3, back = 5.2 }, -- [PDF p. 11] +6,3° a 0,5 s y −5,2° a 1,5 s
		-- Movimiento reducido: la señal se conserva con silueta y contraste, sin movimiento. La franja usa un color
		-- oscuro para leerse sobre la arena (contraste ≥ 3:1 ya mezclada; lo comprueba u17_estadios.spec).
		Static = {
			color = Color3.fromRGB(31, 78, 90), -- [PROTO] #1F4E5A: «Mar» #318A97 oscurecido
			warnOpacity = 0.85,
			fireOpacity = 1,
			hold = 1.2, -- [U-17 · auditoría] igual que Stadiums.Playa (Ola).duration: la franja dura lo que empuja la ola
			minContrast = 3,
		}, -- [PROTO]
	},
	-- Medidas de los GLB entregadas en el documento (p. 17). No se han podido volver a medir: el directorio
	-- ESTADIOS_TRAPOBALL no estaba en la sesión. `layers` (triángulos por capa) queda pendiente de mediciones.json.
	Models = {
		Playa = {
			Alta = { triangles = 283234, meshes = 477, maxMesh = 15400, channels = 4 },
			Movil = { triangles = 36679, meshes = 150, maxMesh = 3740, channels = 4 },
		},
		Nieve = {
			Alta = { triangles = 375568, meshes = 301, maxMesh = 15400, channels = 2 },
			Movil = { triangles = 41684, meshes = 130, maxMesh = 4264, channels = 2 },
		},
		Tejado = {
			Alta = { triangles = 357280, meshes = 543, maxMesh = 15400, channels = 4 },
			Movil = { triangles = 36701, meshes = 168, maxMesh = 3356, channels = 4 },
		},
	},
}

---------------------------------------------------------------------------
-- Tabla maestra de parámetros (DOC 02 §2.16). Cada PH apunta a su valor en esta tabla y lleva el
-- rango de prueba: un valor fuera de rango falla en las pruebas (DOC 06 §6.6, módulo Config).
---------------------------------------------------------------------------
Config.PH = {
	["PH-01"] = { path = { "Body", "RunSpeed" }, range = { 12, 20 } },
	["PH-02"] = { path = { "Body", "SprintSpeed" }, range = { 18, 28 } },
	["PH-03"] = { path = { "Body", "AccelTime" }, range = { 0.15, 0.4 } },
	["PH-04"] = { path = { "Body", "BrakeTime" }, range = { 0.1, 0.35 } },
	["PH-05"] = { path = { "Body", "TurnRateDeg" }, range = { 360, 720 } },
	["PH-06"] = { path = { "Body", "TurnStumbleAngle" }, range = { 90, 150 } },
	["PH-07"] = { path = { "Body", "JumpHeight" }, range = { 3, 6 } },
	["PH-08"] = { path = { "Body", "Stamina", "Max" }, range = { 100, 100 } },
	["PH-09"] = { path = { "Body", "Stamina", "SprintDrain" }, range = { 12, 30 } },
	["PH-10"] = { path = { "Body", "Stamina", "Regen" }, range = { 15, 35 } },
	["PH-11"] = { path = { "Ball", "MassRatio" }, range = { 0.3, 1.0 } },
	["PH-12"] = { path = { "Body", "StumbleThreshold" }, range = { 18 * 0.6, 18 * 1.4 } },
	["PH-13"] = { path = { "Body", "FallThreshold" }, range = { 30 * 0.6, 30 * 1.4 } },
	["PH-14"] = { path = { "Body", "GetUpAuto" }, range = { 0.8, 2.0 } },
	["PH-15"] = { path = { "Body", "GetUpProtection" }, range = { 0.3, 1.0 } },
	["PH-20"] = { path = { "Hands", "AssistReach" }, range = { 3, 5 } },
	["PH-21"] = { path = { "Hands", "AssistConeDeg" }, range = { 25, 50 } },
	["PH-22"] = { path = { "Hands", "ServerMaxRange" }, range = { 5, 5 } },
	["PH-23"] = { path = { "Hands", "CloseTime" }, range = { 0.08, 0.2 } },
	["PH-24"] = { path = { "Hands", "GripForce" }, range = { 0.6, 1.6 } },
	["PH-25"] = { path = { "Hands", "RivalHoldMax" }, range = { 1.5, 3.0 } },
	["PH-26"] = { path = { "Hands", "DoubleHoldFoulAt" }, range = { 1.0, 2.0 } },
	["PH-27"] = { path = { "Hands", "HugSpeedMult" }, range = { 0.7, 0.95 } },
	["PH-30"] = { path = { "Tackle", "SprintFracRequired" }, range = { 0.6, 0.85 } },
	["PH-31"] = { path = { "Tackle", "Window" }, range = { 0.15, 0.4 } },
	["PH-32"] = { path = { "Tackle", "FailDown" }, range = { 0.5, 2.0 } },
	["PH-33"] = { path = { "Tackle", "DoubleWindow" }, range = { 0.2, 0.5 } },
	["PH-34"] = { path = { "Tackle", "Cooldown" }, range = { 1.0, 2.5 } },
	["PH-35"] = { path = { "Tackle", "NonCarrierBallMax" }, range = { 14, 28 } },
	["PH-40"] = { path = { "Ball", "Diameter" }, range = { 7, 9 } },
	["PH-41"] = { path = { "Ball", "Restitution" }, range = { 0.2, 0.5 } },
	["PH-42"] = { path = { "Ball", "MaxSpeed" }, range = { 60, 100 } },
	["PH-43"] = { path = { "Ball", "StuckTime" }, range = { 2, 5 } },
	["PH-44"] = { path = { "Hands", "PassRangeMax" }, range = { 30, 30 } },
	["PH-50"] = { path = { "Catapult", "ChargeMax" }, range = { 0.3, 2.0 } },
	["PH-51"] = { path = { "Catapult", "RangeMax" }, range = { 40, 60 } },
	["PH-52"] = { path = { "Catapult", "MuelleChargeBonus" }, range = { 0.1, 0.3 } },
	["PH-53"] = { path = { "Catapult", "CancelWindow" }, range = { 0.2, 0.5 } },
	["PH-54"] = { path = { "Catapult", "LauncherCooldown" }, range = { 2, 5 } },
	["PH-60"] = { path = { "Chain", "MaxMembers" }, range = { 2, 4 } },
	["PH-61"] = { path = { "Wall", "MaxDuration" }, range = { 3, 6 } },
	["PH-62"] = { path = { "Chain", "WhipMultiplier" }, range = { 1.2, 1.8 } },
	["PH-70"] = { path = { "Match", "HalfDuration" }, range = { 150, 150 } },
	["PH-71"] = { path = { "Match", "StoppageCap" }, range = { 20, 45 } },
	["PH-72"] = { path = { "Match", "GoldenGoalDuration" }, range = { 45, 90 } },
	["PH-73"] = { path = { "Match", "SinBinDuration" }, range = { 15, 30 } },
	["PH-74"] = { path = { "Match", "RespectDistance" }, range = { 10, 18 } },
	["PH-75"] = { path = { "Match", "OwnAreaMaxTime" }, range = { 2, 5 } },
	["PH-76"] = { path = { "Match", "OutOfFieldRespawn" }, range = { 2, 5 } },
	["PH-77"] = { path = { "Match", "DisconnectBotDelay" }, range = { 5, 5 } },
}

-- Lee un parámetro por su ID de la tabla maestra (para la UI de depuración y las pruebas).
function Config.ph(id: string): any
	local def = Config.PH[id]
	assert(def, "Parámetro desconocido: " .. tostring(id))
	local node: any = Config
	for _, key in def.path do
		node = node[key]
	end
	return node
end

-- Inmutable en tiempo de ejecución (DOC 06 §6.3).
local function deepFreeze(t)
	for _, v in t do
		if type(v) == "table" and not table.isfrozen(v) then
			deepFreeze(v)
		end
	end
	table.freeze(t)
	return t
end

return deepFreeze(Config)
