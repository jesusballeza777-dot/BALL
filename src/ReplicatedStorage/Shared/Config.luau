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
Config.VERSION = "2.0.0"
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

	Stamina = {
		Max = 100, -- [PH-08]
		SprintDrain = 20, -- [PH-09] sprint continuo de 5 s
		Regen = 25, -- [PH-10] por segundo…
		RegenDelay = 0.8, -- [PH-10] …tras 0,8 s sin gastar
		CorredorRegenBonus = 0.15, -- [PH-10 / D-15] el Corredor recupera un 15 % más rápido
		MinToSprint = 8, -- [PROTO]
		TackleCost = 14, -- [PROTO]
		-- Coste por mano según la columna «Resistencia» de la matriz (DOC 02 §2.12), por segundo.
		HandCost = { Baja = 3, Media = 6 }, -- [PROTO] valores de «Baja» y «Media»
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
	CeilingHeight = 40, -- [DOC 04 §4.8] techo invisible a 40 studs
	GoalWidth = 20, -- [DOC 04 §4.8] portería de 20 × 14 × 6
	GoalHeight = 14,
	GoalDepth = 6,
	-- [P-40 CONFLICTO-V2] Con 6 studs de fondo un balón de 8 no puede cruzar entero el plano (regla 7.1).
	-- La red del fondo es elástica: su colisión está a GoalNetDepth. Ver docs/DECISION_LOG.md.
	GoalNetDepth = 9,
	PostThickness = 1,
	AreaWidth = 32, -- [DOC 04 §4.8] área de 32 × 14 delante de cada portería
	AreaDepth = 14,
	CenterCircleRadius = 14, -- [DOC 04 §4.8 / E-05] círculo central de radio 14 = distancia de respeto
	BoundaryHeight = 60, -- [PROTO] pared invisible por encima del techo de juego
	BenchOffset = Vector3.new(0, 0, 44), -- [PROTO] banquillo (Expulsado) junto a la banda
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
	Order = { "Playa", "Nieve", "Tejado" },
	-- Reglas para cualquier elemento móvil [D-40]: simétrico, anunciado ≥ 2 s, periódico (reloj del servidor),
	-- moderado (tambalea o lanza, nunca derriba) y neutral con la portería.
	MinWarning = 2,
	Playa = {
		concept = "Castillo hinchable a la orilla de un mar de gelatina",
		release = "Lanzamiento",
		enabled = true,
		elements = {
			{
				kind = "Ola", -- [DOC 03 §3.10 #11]
				zone = "Bandas", -- las dos bandas a la vez
				bandWidth = 8, -- [§3.10 #3] bandas laterales de 8 studs de «arena»
				period = 30,
				phase = 0,
				warning = 3, -- espuma y bocina
				effect = "Tambaleo", -- empuja hacia el centro; nunca Caída
				push = 30, -- [PROTO]
				duration = 1.2, -- [PROTO]
			},
		},
		structures = { "FlotadorTorre" }, -- [§3.10 #12] agarrables para anclar cadenas
		colors = {
			sand = Color3.fromRGB(244, 217, 160), -- #F4D9A0
			jelly = Color3.fromRGB(95, 211, 201), -- #5FD3C9
			coral = Color3.fromRGB(255, 122, 89), -- #FF7A59
		},
		music = "SurfPop",
	},
	Nieve = {
		concept = "Iglú de goma gigante con pista de patinaje de plástico",
		release = "Lanzamiento",
		enabled = true,
		elements = {
			{
				kind = "Hielo", -- [DOC 03 §3.11 #11] fijo: fricción baja, giros amplios, placajes que deslizan más
				zone = "Circulo",
				radius = 18, -- [§3.11 #3] pista circular fija de radio 18
				period = 0,
				traction = 0.18, -- [PROTO]
				tackleSlideMult = 1.4, -- [PROTO]
			},
		},
		structures = { "MunecoNieve" }, -- [§3.11 #12]
		colors = {
			snow = Color3.fromRGB(243, 247, 251), -- #F3F7FB
			ice = Color3.fromRGB(155, 211, 242), -- #9BD3F2
			scarf = Color3.fromRGB(217, 69, 79), -- #D9454F
		},
		music = "Polka",
	},
	Tejado = {
		concept = "La azotea de la tienda, de noche, con la ciudad al fondo",
		release = "Mes1", -- [DOC 07 §7.15] Mes 1
		enabled = true, -- activado para pruebas internas; DOC 07 §7.15 lo publica en el Mes 1
		elements = {
			{
				kind = "Canon", -- [DOC 03 §3.12 #11]
				zone = "MitadLateral", -- uno en cada mitad, junto a la pared lateral
				period = 20, -- los dos a la vez
				phase = 0,
				warning = 2, -- luz roja y silbido
				jetWidth = 6, -- chorro de 6 studs de ancho
				speed = 70, -- [PROTO] trayectoria fija hacia campo rival
				up = 38, -- [PROTO]
			},
		},
		structures = { "Antena", "Chimenea", "Tendedero" }, -- [§3.12 #12]
		colors = {
			night = Color3.fromRGB(30, 34, 64), -- #1E2240
			neonPink = Color3.fromRGB(255, 79, 163), -- #FF4FA3
			neonCyan = Color3.fromRGB(63, 224, 255), -- #3FE0FF
			amber = Color3.fromRGB(255, 197, 107), -- #FFC56B
		},
		music = "FunkNocturno",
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
		Rombo = Color3.fromRGB(46, 94, 140), -- Azul Vaquero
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
	},
	DefaultGamepad = {
		Sprint = "ButtonL3",
		Jump = "ButtonA",
		HandLeft = "ButtonL2",
		HandRight = "ButtonR2",
		Throw = "ButtonX",
		Tackle = "ButtonB",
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
	vibracion = { kind = "number", min = 0, max = 1, default = 0.6 },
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
	Steps = { "Vestuario", "PasilloBalon", "MiniCatapulta", "Tunel", "PartidoBots", "PropiaPuerta", "Resultados" },
	VestuarioEnd = 10,
	PasilloEnd = 40,
	CatapultaEnd = 70,
	TunelEnd = 90,
	MatchHalf = 100, -- [PROTO P-11]
	MatchHalftime = 5,
	BotLevel = "Pelusa", -- [DOC 04 §4.15]
	RewardItem = "acc_silbato_colgante",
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
