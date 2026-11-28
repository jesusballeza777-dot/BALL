--[[
	Config — Configuración versionada de TRAPOBALL.

	Contrato (DOC 10): fuentes de verdad = DOC 04 (reglas), DOC 02 + Config (física) y DOC 12 (catálogo).
	Estos valores "viven en una configuración versionada y solo cambian mediante DOC 11" (DOC 02 §2.7).
	Cada valor indica su origen:
	  [DOC xx §y]  = valor literal del documento
	  [DERIVADO]   = calculado a partir de un valor del documento
	  [PROTO]      = parámetro técnico necesario que el documento no fija (ver docs/DOC11_PENDIENTES.md)
	El cliente solo lee esta tabla (DOC 06 §6.3 Config: "Solo lectura en el cliente").
]]

-- 1 stud = 0,28 m (unidad de avatar de Roblox). [PROTO: conversión, ver DOC11_PENDIENTES P-01]
local STUDS_PER_METER = 1 / 0.28

local function m(meters: number): number
	return meters * STUDS_PER_METER
end

local Config = {}

Config.VERSION = "1.0.0"
Config.CHANGELOG = {
	{ version = "1.0.0", date = "2026-11-28", note = "Valores iniciales de prototipo (DOC 02 §2.7) — no óptimos [HIP]." },
}

Config.Units = {
	STUDS_PER_METER = STUDS_PER_METER,
	m = m,
}

---------------------------------------------------------------------------
-- Red y autoridad (DOC 06 §6.1)
---------------------------------------------------------------------------
Config.Net = {
	-- Opciones de la prueba técnica (DOC 06 §6.1):
	--   "SA"     = A) Server Authority completo (requiere AuthorityMode=Server en Studio).
	--   "Hybrid" = B) autoridad del servidor en raíces, manos y balón durante el contacto;
	--              extremidades visuales en el cliente. Favorita [HIP].
	--   "C"      = C) propiedad de red del servidor en todo momento + validación propia.
	AuthorityOption = "Hybrid",
	IntentRateHz = 30, -- [DOC 06 §6.5] entrada limitada a 30 Hz
	ActionRateLimit = 20, -- [PROTO] acciones discretas por segundo y jugador
	SpeedTolerance = 1.35, -- [PROTO] margen antitrampas sobre la velocidad máxima legal
	CorrectionCooldown = 1.0, -- [PROTO] s de propiedad del servidor tras una corrección
	TargetHeartbeat = 59, -- [DOC 06 §6.4] heartbeat del servidor ≥ 59
}

---------------------------------------------------------------------------
-- Mundo físico
---------------------------------------------------------------------------
Config.Physics = {
	Gravity = 130, -- [PROTO] studs/s²; da vuelo legible a catapultas y pases
	FloorFriction = 0.6, -- [PROTO]
}

---------------------------------------------------------------------------
-- Cuerpo del Blandito (DOC 02 §2.1, §2.6, §2.7)
---------------------------------------------------------------------------
Config.Body = {
	RunSpeed = 16, -- [DOC 02 §2.7] inicial 16 studs/s (rango 12–20)
	SprintSpeed = 22, -- [DOC 02 §2.7] inicial 22 studs/s (rango 18–28)
	RunSpeedRange = { 12, 20 },
	SprintSpeedRange = { 18, 28 },
	-- Sprint por inercia: DOC 05 no asigna botón de sprint; se activa al mantener la dirección. [PROTO P-05]
	SprintBuildUp = 0.6, -- s moviéndose en la misma dirección
	SprintKeepAngle = 50, -- grados de tolerancia para mantener la inercia

	StumbleThreshold = 18, -- [DOC 02 §2.7] umbral de tambaleo (velocidad relativa de impacto)
	FallThreshold = 30, -- [DOC 02 §2.7] umbral de caída
	ThresholdTolerance = 0.4, -- [DOC 02 §2.7] ±40 %
	BallImpactFactor = 0.6, -- [DERIVADO] masa Blandito:balón = 1:0,6
	ImpactCooldown = 0.5, -- [PROTO]

	TurnStumbleAngle = 120, -- [DOC 02 §2.1] giro de más de 120° a toda velocidad
	TurnStumbleSpeedFrac = 0.85, -- [PROTO] "toda velocidad" = ≥85 % del sprint
	StumbleDuration = 0.6, -- [DOC 02 §2.1 diagrama] Tambaleo → Erguido en ≤0,6 s

	GetUpAuto = 1.2, -- [DOC 02 §2.7] solo a los 1,2 s (rango 0,8–2,0)
	GetUpHelped = 0.4, -- [DOC 02 §2.1] con ayuda de un compañero, 0,4 s
	GetUpMinDown = 0.45, -- [PROTO] tiempo mínimo en el suelo antes de poder pulsar "levantarse"
	GetUpAnim = 0.35, -- [PROTO] duración de Levantándose
	FallenLoseBallCollision = 1.0, -- [DOC 04 §4.3] el caído pierde colisión con el balón tras 1 s
	HardLandingSpeed = 95, -- [PROTO] velocidad vertical de aterrizaje duro
	AirMinTime = 0.15, -- [PROTO]

	JumpPower = 42, -- [PROTO] con gravedad 130 ≈ 6,8 studs de salto
	Height = 6.6, -- [DERIVADO] balón 2,4 m ≈ 1,3 × altura del Blandito

	Stamina = {
		Max = 100,
		SprintDrain = 18, -- [PROTO] por segundo; unidad base de drenaje
		Regen = 16, -- [PROTO]
		RegenDelay = 0.8, -- [PROTO]
		TackleCost = 14, -- [PROTO]
		HoldDrain = 6, -- [PROTO] por mano: sujetar compañero o estructura (colgarse, anclarse)
		RivalHoldMultiplier = 2, -- [DOC 02 §2.2] sujetar a un rival consume el doble (× HoldDrain)
		WallMultiplier = 1.5, -- [DOC 02 §2.4] la muralla drena a 1,5×
		MinToSprint = 8, -- [PROTO]
	},
}

---------------------------------------------------------------------------
-- Dos manos (DOC 02 §2.2)
---------------------------------------------------------------------------
Config.Hands = {
	AssistConeDeg = 35, -- [DOC 02 §2.2] cono asistido de 35° (semiapertura, P-02)
	AssistRange = m(2.2), -- [DOC 02 §2.2] 2,2 m
	ServerMaxRange = m(2.4), -- [DOC 06 §6.3] validación: distancia ≤ 2,4 m
	ServerConeToleranceDeg = 10, -- [PROTO] margen por latencia en la validación del cono
	AbsoluteRejectRange = m(3.0), -- [DOC 08 QA-01] nunca un agarre a más de 3 m
	ShoulderHeight = 1.4, -- [PROTO] origen de la mano respecto a la raíz
	ShoulderOffset = 1.1,

	GripForce = 1.0, -- [DOC 02 §2.7] 1,0 u (rango 0,6–1,6)
	GripForceRange = { 0.6, 1.6 },
	StruggleRange = { 0.8, 2.0 }, -- [DOC 02 §2.7] forcejeos de 0,8–2,0 s
	RivalHoldMax = 2.0, -- [DOC 02 §2.2] sujetar a un rival dura como máximo 2,0 s
	DoubleHoldFoulAt = 1.5, -- [DOC 02 §2.2 matriz] Rival+Rival → falta a los 1,5 s
	MaxRivalHandsOnPlayer = 2, -- [DOC 02 §2.2]
	FallenRivalGrace = 0.25, -- [PROTO] margen para no pitar falta si el rival cae mientras se le sujeta

	CarryOneSpeedMult = 0.9, -- [DOC 02 §2.2] llevar de lado: −10 %
	HugSpeedMult = 0.8, -- [DOC 02 §2.2] abrazo: −20 % y sin sprint
	HeldByRivalSpeedMult = 0.55, -- [PROTO]
	TowSpeedMult = 0.85, -- [PROTO]

	ThrowSpeedOne = 46, -- [PROTO] lanzar el balón con una mano (soltar moviendo)
	ThrowSpeedTwo = 58, -- [PROTO] lanzar desde el abrazo
	ThrowUpOne = 24,
	ThrowUpTwo = 30,
	ThrowMinMove = 0.55, -- [PROTO] magnitud de movimiento para que "soltar" sea "lanzar"
	ThrowStateTime = 0.2,
	StealContestTime = 0.5, -- [PROTO] robo del balón a quien lo lleva con una mano
	ShoveSpeed = 22,
	RegrabCooldown = 0.25,
	PassWindow = 2.5, -- [PROTO] para registrar first_pass / técnica
	ClimbBoostUp = 48, -- [PROTO] escalar o impulsarse
	ClimbBoostForward = 26,
}

---------------------------------------------------------------------------
-- Balón (DOC 02 §2.5)
---------------------------------------------------------------------------
Config.Ball = {
	DiameterMeters = 2.4, -- [DOC 02 §2.5]
	Diameter = m(2.4),
	MassRatio = 0.6, -- [DOC 02 §2.7] Blandito:balón = 1:0,6
	Restitution = 0.35, -- [DOC 02 §2.7] (≤ 0,5 en §2.5)
	Friction = 0.55,
	LinearDamping = 0.55, -- [PROTO] "mucho amortiguamiento" (1/s, horizontal)
	AngularDamping = 2.5, -- [PROTO]
	MaxSpin = 8, -- [DOC 02 §2.5] sin efecto Magnus: el giro se limita y no curva
	StuckTime = 3, -- [DOC 02 §2.5] encajado más de 3 s → bote neutral
	StuckSpeed = 1.5,
	NeutralDropHeight = 14,
	MaxSpeed = 140, -- [PROTO]
}

---------------------------------------------------------------------------
-- Placajes (DOC 02 §2.3)
---------------------------------------------------------------------------
Config.Tackle = {
	PushRange = 4.2, -- [PROTO] empujón por contacto
	HitRange = 4.6, -- [PROTO] alcance de la embestida
	SprintFracRequired = 0.7, -- [DOC 02 §2.3] sprint ≥ 70 %
	Window = 0.25, -- [DOC 02 §2.3] ventana de 0,25 s
	FailDown = 0.8, -- [DOC 02 §2.3] si falla, el placador queda caído 0,8 s
	DiveDown = 1.5, -- [DOC 02 §2.3] en plancha: el placador queda caído 1,5 s
	DiveWindow = 0.4, -- [PROTO]
	DiveRadiusMult = 1.6, -- [PROTO] "derribo amplio"
	DoubleWindow = 0.3, -- [DOC 02 §2.3] 2 placadores en menos de 0,3 s
	NonCarrierBallMax = m(6), -- [DOC 02 §2.3] placar a quien no lleva el balón solo si está a ≤ 6 m
	BehindAngleDeg = 60, -- [PROTO] "por la espalda"
	LungeSpeed = 30, -- [PROTO]
	DiveSpeed = 34,
	DiveUp = 12,
	Cooldown = 0.6,
	KnockSpeed = 26, -- [PROTO] impulso del derribo
}

---------------------------------------------------------------------------
-- Catapulta, cadena y muralla (DOC 02 §2.4)
---------------------------------------------------------------------------
Config.Catapult = {
	ChargeMin = 0.4, -- [DOC 02 §2.4] carga de 0,4 a 1,2 s
	ChargeMax = 1.2,
	CancelWindow = 0.3, -- [DOC 02 §2.4] el proyectil puede cancelar en los primeros 0,3 s
	MuelleChargeBonus = 0.2, -- [DOC 04 §4.1] el Muelle carga un 20 % más rápido
	MinSpeed = 62, -- [PROTO]
	MaxSpeed = 104, -- [PROTO]
	PitchDeg = 36, -- [PROTO]
	LiftHeight = 5.5, -- [PROTO] altura del proyectil sobre el lanzador al cargar
	TrapogolMaxDistance = m(15), -- [DOC 04 §4.3] el Trapogol solo cuenta a ≤ 15 m
	FlightGrace = 1.0, -- [PROTO] margen tras aterrizar para que cuente como Trapogol
	MatBounceBoost = 1.15, -- [PROTO] rebote en colchoneta
	MaxFlightTime = 4,
}

Config.Chain = {
	MinMembers = 2, -- [DOC 02 §2.4] de 2 a 4 jugadores
	MaxMembers = 4,
	TechniqueMinMembers = 3, -- [PROTO] cuenta como técnica "Cadena" desde 3 eslabones (P-08)
	LinkLength = 3.4,
	CenterStability = 1.5, -- [DOC 02 §2.4] el centro da estabilidad (umbrales ×1,5)
	ExtremeSlack = 2.0, -- [DOC 02 §2.4] los extremos dan alcance (holgura extra del eslabón)
	SpeedMult = 0.85,
	WhipBaseSpeed = 38, -- [PROTO] látigo de cadena
	WhipPerMember = 12,
	WhipUp = 18,
}

Config.Wall = {
	MaxDuration = 4, -- [DOC 02 §2.4] dura como máximo 4 s
	StaminaMultiplier = 1.5, -- [DOC 02 §2.4] drena resistencia a 1,5×
	Cooldown = 2, -- [PROTO]
	SpeedMult = 0.35, -- [PROTO] "muralla móvil" lenta
	ThresholdMult = 3, -- [PROTO] inmune a empujones e impactos simples
}

---------------------------------------------------------------------------
-- Campo (DOC 03 Producción: módulo base 60×36 studs)
---------------------------------------------------------------------------
Config.Field = {
	ModuleSize = Vector2.new(60, 36), -- [DOC 03] módulo base de 60×36 studs
	Modules = Vector2.new(2, 2), -- [DERIVADO P-03] 2×2 módulos → cruzar en 6–8 s a 16–22 studs/s
	Length = 120,
	Width = 72,
	GoalWidth = 26, -- [PROTO] el balón mide 8,6 studs
	GoalHeight = 15,
	GoalDepth = 12, -- [DERIVADO] > diámetro del balón para que pueda cruzar entero
	PostThickness = 1.4,
	AreaDepth = 18, -- [PROTO]
	AreaWidth = 46,
	BoardHeight = 3,
	BoundaryHeight = 60,
	CenterCircle = m(8), -- [DOC 04 §4.2] equipos a 8 m en el saque
	BenchOffset = Vector3.new(0, 0, 52), -- [PROTO] banquillo (expulsión temporal)
}

---------------------------------------------------------------------------
-- Posiciones (DOC 04 §4.1)
---------------------------------------------------------------------------
Config.Positions = {
	Order = { "Ancla", "Muelle", "Corredor" },
	Ancla = { count = 1, label = "Portero-Ancla", icon = "⚓" }, -- único que abraza el balón en su área
	Muelle = { count = 1, label = "Muelle", icon = "🌀" }, -- carga la catapulta un 20 % más rápido
	Corredor = { count = 2, label = "Corredor", icon = "⚡" }, -- llevan el balón y placan
	-- Rotación en el descanso [PROTO P-09]: cada jugador pasa al siguiente puesto de la plantilla
	-- (Ancla → Muelle → Corredor → Corredor → Ancla), así todos prueban todos los puestos.
	RotationOrder = { "Ancla", "Muelle", "Corredor", "Corredor" },
}

---------------------------------------------------------------------------
-- Partido (DOC 04 §4.2–4.4)
---------------------------------------------------------------------------
Config.Match = {
	TeamSize = 4, -- [CANON] 4v4
	HalfDuration = 150, -- [DOC 04 §4.2] dos mitades de 2:30
	HalftimeDuration = 10, -- [DOC 04 §4.4] descanso 10 s
	StoppageCap = 30, -- [DOC 04 §4.2] el reloj se detiene en goles y faltas, hasta 30 s
	GoldenMinuteStart = 270, -- [DOC 04 §4.4] 4:30–5:00 "minuto de oro"
	GoalPoints = 1, -- [DOC 04 §4.2]
	TrapogolPoints = 2, -- [DOC 04 §4.2 HIP, se valida en C1] (D-03)
	FreeKickDistance = m(10), -- [DOC 04 §4.2] tiro libre a 10 m
	KickoffDistance = m(8), -- [DOC 04 §4.2] equipos a 8 m
	FoulsForSinBin = 3, -- [DOC 04 §4.2] tres faltas = 20 s en el banquillo
	SinBinDuration = 20,
	FoulCardDuration = 1.5, -- [DOC 05] tarjeta de falta de 1,5 s
	GoldenGoalDuration = 60, -- [DOC 04 §4.2] gol de oro durante 60 s
	ShootoutRounds = 3, -- [PROTO P-10] tiros 1v1
	ShootoutMaxRounds = 8,
	ShootoutTime = 8,
	ShootoutDistance = m(10),
	DisconnectBotDelay = 5, -- [DOC 04 §4.2] entra un bot en 5 s
	RejoinWindow = 60, -- [DOC 04 §4.2] el jugador puede volver en 60 s
	OwnAreaMaxTime = 3, -- [DOC 04 §4.3] en el área solo el portero puede estar más de 3 s
	AreaRepelSpeed = 28,

	PresentationDuration = 8, -- [PROTO] túnel, tarjetas y elección de posición
	KickoffCountdown = 2.0, -- [PROTO]
	GoalCelebration = 3.0, -- [DOC 12 F] celebraciones de 3,0 s fijos
	GoalReplay = 4.0, -- [PROTO] repetición tras gol
	FoulSetup = 2.0, -- [PROTO]
	PostMatchReplay = 10, -- [DOC 04 §4.4] repetición de 10 s
	ResultsDuration = 25, -- [DOC 04 §4.4] después del partido ≤ 25 s
	FinalDuration = 2.5,
	RematchVoteFraction = 0.5,
}

---------------------------------------------------------------------------
-- Estadios (DOC 03): módulo base + piel; elemento determinista
---------------------------------------------------------------------------
Config.Stadiums = {
	Order = { "Playa", "Nieve", "Tejado" },
	Playa = {
		identity = "Castillo hinchable, mar de gelatina",
		element = "Ola",
		period = 30, -- [DOC 03] ola en las bandas cada 30 s
		warning = 3,
		release = "Lanzamiento", -- [DOC 07 Contenido]
		enabled = true,
	},
	Nieve = {
		identity = "Iglú de goma",
		element = "Hielo",
		period = 0, -- [DOC 03] pista central de hielo fija
		release = "Lanzamiento",
		enabled = true,
	},
	Tejado = {
		identity = "Ciudad nocturna",
		element = "Cañón",
		period = 20, -- [DOC 03] cañón de aire cada 20 s
		warning = 2,
		release = "Mes1", -- [DOC 07] Mes 1: Tejado
		enabled = true, -- activado para pruebas internas; desactivar para la build de lanzamiento
	},
	Hazards = {
		JellySpeedMult = 0.4,
		IceTraction = 0.18,
		WavePush = 46,
		CannonSpeed = 70,
		CannonWidth = 14,
	},
}

---------------------------------------------------------------------------
-- Bots (DOC 04 §4.7)
---------------------------------------------------------------------------
Config.Bots = {
	ReactionSlow = 0.6, -- [DOC 04 §4.7] reacción de 0,6 a 0,25 s
	ReactionFast = 0.25,
	TackleRange = 11,
	PassPressureRange = 12,
	CatapultUseRange = m(15), -- usan catapulta si la portería está al alcance del Trapogol
	HoldRivalMax = 1.1, -- nunca llegan a la falta de 1,5 s
}

---------------------------------------------------------------------------
-- Emparejamiento (DOC 04 §4.5)
---------------------------------------------------------------------------
Config.Matchmaking = {
	MMRWindowStart = 100,
	MMRWindowGrowth = 100, -- [DOC 04 §4.5] ventana ampliada cada 10 s
	WindowInterval = 10,
	PingWindowStart = 0.12,
	PingWindowGrowth = 0.05,
	BotFillAt = 45, -- [DOC 04 §4.5] bots a los 45 s (Casual)
	RankedMaxWait = 90, -- [DOC 04 §4.5] Ranked: solo humanos, espera máxima 90 s
	StudioBotFillAt = 3, -- [PROTO] en Studio/servidor único se rellena antes
	TicketTTL = 120,
	LockTTL = 10,
}

---------------------------------------------------------------------------
-- Liga y clubes (DOC 04 §4.5)
---------------------------------------------------------------------------
Config.League = {
	Divisions = { "Algodon", "Lana", "Pana", "Terciopelo", "Seda" }, -- [DOC 04 §4.5]
	DivisionLabels = { Algodon = "Algodón", Lana = "Lana", Pana = "Pana", Terciopelo = "Terciopelo", Seda = "Seda" },
	SeasonWeeks = 8, -- [DOC 04 §4.5] temporadas de 8 semanas
	SeasonEpoch = 1764547200, -- 2025-12-01 00:00 UTC [PROTO]; la Temporada 1 empieza con el lanzamiento
	PointsPerDivision = 100, -- [PROTO]
	WinPoints = 20,
	DrawPoints = 5,
	LossPoints = -12,
	PromotionProtection = 5, -- [DOC 04 §4.5] protección tras ascender (partidos)
	DemotionPoints = 70,
	StartMMR = 1000,
	RankedK = 32,
	CasualK = 16,
}

Config.Club = {
	MinLevel = 5, -- [DOC 04 §4.5] se crean gratis desde el nivel 5
	MaxMembers = 40, -- [DOC 04 §4.5]
	Ranks = { "Presidente", "Capitan", "Jugador", "Aspirante" }, -- [DOC 04 §4.5]
	RankLabels = { Presidente = "Presidente", Capitan = "Capitán", Jugador = "Jugador", Aspirante = "Aspirante" },
	BestWinsPerJornada = 10, -- [DOC 04 §4.5] las 10 mejores victorias por jornada
	MinMembersSameTeam = 2, -- [DOC 04 §4.5] con 2 o más miembros en el mismo equipo
	JornadaSeconds = 7 * 24 * 3600, -- [PROTO] jornada semanal
	NameMin = 3,
	NameMax = 20,
	CaptainWeeksForArmband = 4, -- [DOC 12 C] Brazalete de Capitán
}

Config.Emblem = {
	Symbols = 40, -- [DOC 04 §4.5] 40 símbolos
	Shapes = 12, -- 12 formas
	Colors = 16, -- 16 colores
	Patterns = 10, -- 10 patrones
}

---------------------------------------------------------------------------
-- Maestría (DOC 04 §4.6)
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
	Bronce = 5, -- [DOC 04 §4.6] 5 usos
	Plata = 25, -- 25 usos
	OroRanked = 10, -- 10 usos en Ranked
	NearlyThreshold = 0.6, -- Don Relleno sugiere técnicas casi logradas
}

---------------------------------------------------------------------------
-- Progresión, economía y tienda (DOC 07, DOC 12)
---------------------------------------------------------------------------
Config.Progression = {
	MaxLevel = 100,
	XPPerMatch = 100, -- [PROTO]
	XPPerGoal = 25,
	XPPerTechnique = 8,
	XPTechniqueCap = 80,
	XPWin = 50,
	XPCurveBase = 400,
	XPCurveStep = 40,
	RetalPerMatch = 20, -- Moneda Retal: se gana jugando, no se compra [DOC 12 §12.3]
	RetalPerGoal = 5,
	RetalWin = 15,
	VeteranMatches = 1000, -- [DOC 12 §12.3] 1.000 partidos: diseño de veterano
}

Config.Shop = {
	PriceByRarity = { -- [DOC 07 Precios]
		Comun = 75,
		PocoComun = 149,
		Raro = 249,
		Epico = 399,
		Legendario = 699,
	},
	BundlePrice = 999, -- [DOC 07] Conjunto 999
	PassPrice = 449, -- [DOC 07] Pase 449 R$
	ClubKitPrice = 799, -- [DOC 07] Kit de club 799
	LeagueServerPrice = 99, -- [DOC 07] servidores de liga 99/mes (servidor privado; se configura en la web)
	PermanentShare = 0.7, -- [DOC 12 §12.5] permanente 70 %
	RotationMaxReturnWeeks = 12, -- [DOC 12 §12.5] retorno en ≤ 12 semanas
	WeekEpoch = 1764547200,
	-- IDs de Developer Products: rellenar al publicar. 0 = sin configurar.
	-- Se usa un producto por precio + intención de compra registrada en el servidor (P-12).
	Products = {
		Comun = 0,
		PocoComun = 0,
		Raro = 0,
		Epico = 0,
		Legendario = 0,
		Conjunto = 0,
		Pase = 0,
		KitClub = 0,
	},
}

Config.Pass = {
	Season = 1,
	Levels = 40, -- [DOC 12 §12.9] pase de 40 niveles
	FreeRewards = 20, -- 20 gratuitos
	PremiumRewards = 20, -- 20 premium
	XPPerLevel = 300, -- [PROTO]
	XPPerMatch = 100,
	XPWinBonus = 40,
}

Config.Ads = {
	Enabled = false, -- [DOC 07] exige creador +13 con DNI y 2.000 visitantes únicos/mes
	MatchesForMinorReward = 3, -- [DOC 07] los menores ganan el estampado jugando 3 partidas
	RewardItem = "patron_zigzag", -- [PROTO P-18] el «estampado» no está identificado en el catálogo
}

---------------------------------------------------------------------------
-- Cosméticos (DOC 12 §12.2)
---------------------------------------------------------------------------
Config.Cosmetics = {
	MaxAccessories = 3, -- [DOC 12 §12.2] como máximo 3 accesorios
	MaxProtrusion = 0.3, -- [DOC 12 §12.2] que no sobresalgan más de 0,3 studs
	Outfits = 6, -- [DOC 12 §12.9] 6 conjuntos
	MaxFavorites = 30,
	EntranceDuration = 2.0, -- [DOC 12 E]
	PresentationDuration = 2.0, -- [DOC 12 §12.6] presentación de 2 s
	CelebrationDuration = 3.0, -- [DOC 12 F]
	GestureDuration = 1.0,
	ReplicationBudget = 1.0, -- [DOC 12 §12.12] equipar se ve en los demás clientes en ≤ 1 s
}

---------------------------------------------------------------------------
-- Comentaristas (DOC 03)
---------------------------------------------------------------------------
Config.Commentary = {
	Cooldown = 8, -- [DOC 03] 8 s de enfriamiento
	MaxPerMatch = 12, -- [DOC 03] máximo 12 comentarios por partido
	NoRepeatMatches = 3, -- [DOC 03] ninguna línea repetida en 3 partidos
	Priority = { Gol = 5, Catapulta = 4, Falta = 3, Caida = 2, Relleno = 1 }, -- [DOC 03]
	PendingTTL = 2.5,
	IdleAfter = 22,
	Languages = { "es", "en", "pt" }, -- [DOC 03] ES, EN y PT
}

---------------------------------------------------------------------------
-- Gestos (DOC 04 §4.7) — sustituyen al chat
---------------------------------------------------------------------------
Config.Gestures = {
	List = { "Lanzame", "Cadena", "Atras", "Bien", "Perdon", "Aqui", "Saludo", "Celebrar" },
	Icons = {
		Lanzame = "🚀",
		Cadena = "🔗",
		Atras = "⬅",
		Bien = "👍",
		Perdon = "🙏",
		Aqui = "📍",
		Saludo = "👋",
		Celebrar = "🎉",
	},
	Cooldown = 1.2,
	Duration = 2.2,
}

---------------------------------------------------------------------------
-- Cámara, UI, accesibilidad (DOC 05)
---------------------------------------------------------------------------
Config.Camera = {
	Distance = 34,
	Height = 26,
	FOV = 60,
	CarryZoomOut = 0.15, -- [DOC 05] se aleja un 15 % al llevar el balón
	MaxAutoRotateDeg = 30, -- [DOC 05] nunca gira sola más de 30°
	BallFramingWeight = 0.42,
	SideHeight = 70,
	SideDistance = 96,
}

Config.UI = {
	ScaleMin = 0.8, -- [DOC 05] UI del 80 al 140 %
	ScaleMax = 1.4,
	MobileHandButton = 72, -- [DOC 05] botones I/D de 72 px
}

Config.Audio = {
	MaxSimultaneousImpacts = 6, -- [DOC 05] máximo 6 impactos simultáneos
}

---------------------------------------------------------------------------
-- Rendimiento (DOC 06 §6.4)
---------------------------------------------------------------------------
Config.Performance = {
	MaxActiveConstraints = 40, -- [DOC 06 §6.4] menos de 40 constraints
	MaxParticles = 300, -- [DOC 06 §6.4] menos de 300 partículas
	RagdollJoints = { "Neck", "Waist", "LeftShoulder", "RightShoulder", "LeftHip", "RightHip" },
}

---------------------------------------------------------------------------
-- Tutorial (DOC 05 §5.4)
---------------------------------------------------------------------------
Config.Tutorial = {
	Steps = { "Vestuario", "PasilloBalon", "MiniCatapulta", "Tunel", "PartidoBots", "PropiaPuerta", "Resultados" },
	VestuarioEnd = 10, -- 0–10 s
	PasilloEnd = 40, -- 10–40 s
	CatapultaEnd = 70, -- 40–70 s
	TunelEnd = 90, -- 70–90 s
	MatchHalf = 100, -- [PROTO P-11] mitades cortas para que el cosmético llegue hacia el 5:00
	MatchHalftime = 5,
	RewardItem = "acc_silbato_colgante", -- [DOC 12 C] Silbato Colgante: completar el tutorial
}

---------------------------------------------------------------------------
-- Equipos (DOC 03): patrón además del color (daltonismo)
---------------------------------------------------------------------------
Config.Teams = {
	A = {
		key = "A",
		name = "Rayas",
		pattern = "Rayas", -- [DOC 03] rayas para A
		color = Color3.fromRGB(238, 112, 38),
		dark = Color3.fromRGB(150, 58, 16),
		light = Color3.fromRGB(255, 196, 150),
	},
	B = {
		key = "B",
		name = "Lunares",
		pattern = "Lunares", -- [DOC 03] lunares para B
		color = Color3.fromRGB(38, 118, 222),
		dark = Color3.fromRGB(18, 58, 130),
		light = Color3.fromRGB(160, 205, 255),
	},
}

---------------------------------------------------------------------------
-- Lugares (DOC 10: Lobby y Partido van en lugares separados)
---------------------------------------------------------------------------
Config.Places = {
	LobbyPlaceId = 0, -- rellenar al publicar
	MatchPlaceId = 0,
}

Config.Telemetry = {
	HeartbeatInterval = 60,
	DebugPrint = false,
}

Config.Dev = {
	StudioFreePurchases = true, -- en Studio, sin IDs de productos, simula compras para probar el flujo
	StudioSkipTutorial = false,
}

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
