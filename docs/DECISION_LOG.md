# Registro de decisiones (DOC 11) · Volumen II aplicado

> **Aplicación.** El Volumen II (§10.5) pide no aplicar decisiones sin aprobación. El propietario del
> proyecto pidió expresamente *«agrega este volumen 2 al juego de manera específica»* (28-11-2026), así que
> la **Fe de erratas E-01…E-15 y las decisiones D-13…D-42 se aplicaron por instrucción del usuario**.
> Cada valor vive en `src/ReplicatedStorage/Shared/Config.luau` (v2.0.0, congelada) con su etiqueta
> `[E-xx]`, `[D-xx]`, `[PH-xx]` o `[PROTO]`; cualquier cambio posterior pasa por este registro.
>
> Prevalencia: **Vol. II > Vol. I**. Donde el Vol. II corrige al Vol. I, manda la errata.

## 1. Fe de erratas (prevalece sobre el Vol. I)

| ID | Corrección del Vol. II | Estado | Dónde vive |
|---|---|---|---|
| E-01 | Unidad única: el **stud** (1 stud = 28 cm). | ✅ Aplicada | `Config.Units`; todas las distancias del código y las pruebas en studs |
| E-02 | Blandito de **6 studs** y balón de **8 studs**. | ✅ Aplicada | `Config.Body.Height`, `Config.BodyParts`, `Config.Ball.Diameter`, `BlanditoRig` |
| E-03 | Agarre asistido de **4 studs** con cono de 35°; servidor **5 + 1**; QA-01 falla a más de **6**. | ✅ Aplicada | `Config.Hands`, `GrabValidator`, prueba QA-01 |
| E-04 | Campo de **112 × 64 studs** (7,0 s a la carrera; 5,1 s en sprint). | ✅ Aplicada | `Config.Field`, `ArenaBuilder` |
| E-05 | Distancia de respeto única de **14 studs**; placar sin balón si el balón está a **≤ 21**; Trapogol desde **campo rival**. | ✅ Aplicada | `Config.Match.RespectDistance`, `Config.Tackle.NonCarrierBallMax`, `CatapultLogic.isTrapogol` |
| E-06 | Dos presupuestos: **14 articulaciones** por Blandito y **40 constraints dinámicos** a la vez. | ✅ Aplicada | `Config.BodyParts.JointsPerBlandito`, `Config.Performance.MaxDynamicConstraints` |
| E-07 | Control de sprint: **Shift** sprint, **F** placaje, **E** lanzar; móvil > 85 % del joystick; mando clic del stick o empuje total. | ✅ Aplicada | `Config.Controls`, `InputController`, `MobileControls` |
| E-08 | «Minuto de oro» pasa a **«Recta final»**: sin cambios de reglas (música, cámara y comentaristas). | ✅ Aplicada | `MatchClock:isRectaFinal`, HUD ámbar, audio y comentarios `RectaFinal` |
| E-09 | Posición elegida antes del saque; en el descanso el sistema **propone** un cambio (5 s); en Ranked, preferencias de la cola. | ✅ Aplicada | `Config.Positions`, `Match:proposeHalftimeSwaps`, `MatchmakingLogic.assignPositions`, HUD |
| E-10 | Catálogo inicial de **105**: 47 jugando, 52 Robux, 4 premium del pase, 2 kit de club. | ✅ Aplicada y probada | `CatalogDefinitions` (`initial`), prueba E-10 |
| E-11 | Conjuntos al **75 %** de sus piezas de pago, acabado en 9; «completa el conjunto» por tramos. Capitán Clásico **759 R$**. | ✅ Aplicada y probada | `Catalog.bundleRulePrice`, `EconomyLogic.bundleQuote`, tienda |
| E-12 | Calendario de 30 semanas con 4 personas hasta la semana 16. | 📄 Producción (no afecta al código) | `docs/VOL2_IMPACTO.md` |
| E-13 | Pase de **40 × 600 XP**: impares gratis y pares premium; el premium entrega al instante lo alcanzado. | ✅ Aplicada y probada (QA-43) | `Config.Pass`, `Progression.passTrack/passClaimable`, `Catalog.PassT1` |
| E-14 | Voces en ES y PT: API de voz donde exista; si no, «calcetinés» con subtítulos. | ✅ Aplicada | `Config.Commentary.VoiceLanguages`, `AudioController.speak` |
| E-15 | Enlace corregido de la carta a accionistas (fuentes). | 📄 Documental | — |

## 2. Decisiones D-13…D-42

| ID | Decisión | Estado | Dónde vive |
|---|---|---|---|
| D-13 | Unidad única: el stud. | ✅ | `Config.Units` |
| D-14 | Mano sobre un rival mientras llevas el balón = **Apartar** (empujón con enfriamiento de 2 s). | ✅ | `HandMatrix` fila 8, `Grab` |
| D-15 | Corredor: recupera resistencia un **15 %** más rápido. | ✅ | `Config.Body.Stamina.CorredorRegenBonus`, `Body` |
| D-16 | El placaje por la espalda solo es falta si el placado **no lleva** el balón. | ✅ | `TackleRules.foulFor`, `BotBrain.legalTackle` |
| D-17 | **Permanencia en el área** (> 3 s, salvo el portero) es la sexta falta. | ✅ | `FoulRules.areaStayExceeded`, `Match` |
| D-18 | Lastre de arena: centro de masa bajo. | ✅ | `Config.Body.CenterOfMassHeight`, `BlanditoRig.densityFor` |
| D-19 | Protección de **0,5 s** tras levantarse. | ✅ | `BodyStates.knockable`, `Config.Body.GetUpProtection` |
| D-20 | Dos manos en el mismo compañero = catapulta; en dos distintos = cadena; mano tendida a ≤ 6 studs. | ✅ | `HandMatrix.resolve`, `GrabValidator.reachOut` |
| D-21 | Comentarios elegidos **en cada cliente**; nunca se leen nombres de jugador. | ✅ | `ClientState` + `CommentaryDirector`, `commentEvent` |
| D-22 | Voces pregeneradas; «calcetinés» donde no haya idioma. | ✅ | `AudioController` |
| D-23 | Saque neutral al inicio de cada mitad; tras un gol saca quien lo recibe. | ✅ | `Match:startKickoff` |
| D-24 | Campo cerrado por paredes hinchables; bote neutral si el balón escapa. | ✅ | `ArenaBuilder`, `Ball` (`OutOfBoundsInset`) |
| D-25 | Casual puede acabar en empate; **tiros 1v1** solo en Ranked y torneos. | ✅ | `MatchStateMachine.afterGoldenGoal`, `Config.Match.ShootoutModes` |
| D-26 | Agarre fijo activado por defecto en móvil. | ✅ | `Config.Settings.agarreFijo = "porDispositivo"`, `InputController` |
| D-27 | Precios fijos durante C4; gestionados después. Precio real mostrado = cobrado. | ✅ | `Config.Shop`, `Shop.priceOf` (MarketplaceService), QA-44 |
| D-28 | **Retales**: moneda solo de juego para Común y Poco común y variantes de color. | ✅ | `Config.Retales`, `EconomyLogic`, tienda «Con Retales» |
| D-29 | Curva 400 + 40(n − 1); Ranked desde **nivel 10** y **20 partidos**. | ✅ | `Progression`, `LeagueLogic.canPlayRanked`, `Matchmaking.join` |
| D-30 | MMR oculto con Elo y PL visibles; recompensa por la división máxima. | ✅ | `LeagueLogic.apply/seasonReset` |
| D-31 | Divisiones de clubes con nombres de costura; jornada semanal. | ✅ | `Config.ClubLeague`, `LeagueLogic.clubSeasonMoves`, `Club` |
| D-32 | Invitaciones de club solo a amigos o compañeros de los últimos 7 días. | ✅ | `Club.rememberTeammates`, `Config.Club.InviteRecentDays` |
| D-33 | Bots por utilidad con 4 niveles (Pelusa, Botón, Hilo, Aguja); nunca dan ni quitan PL. | ✅ | `BotBrain`, `Bots`, `LeagueLogic.apply` (`humanRivals`) |
| D-34 | Vestuario de 24 jugadores con sala y patio. | ✅ | `Lobby`, `Config.Lobby` |
| D-35 | Repeticiones grabadas en el cliente; puntuación en el servidor. | ✅ | `Replay` (12 s a 30 Hz), `Scoring.playScore`, `replayMarker` |
| D-36 | Comentarios: 12 por partido, 8 s entre líneas, sin repetir en 3 partidos. | ✅ | `CommentaryDirector`, pruebas |
| D-37 | Regla de precio de conjuntos y «completa el conjunto» por tramos. | ✅ | `Catalog.bundleRulePrice`, `EconomyLogic.bundleQuote` |
| D-38 | Pase de 40 niveles de 600 XP, impares gratuitos. | ✅ | `Config.Pass`, `Progression` |
| D-39 | Calendario de 30 semanas. | 📄 Producción | `docs/VOL2_IMPACTO.md` |
| D-40 | Elementos de estadio simétricos, anunciados, periódicos, sin derribo ni gol. | ✅ | `Config.Stadiums` (`MinWarning`), `Match` peligros |
| D-41 | «Recta final» sin cambios de reglas. | ✅ | `MatchClock`, ninguna regla consulta `isRectaFinal` |
| D-42 | Campo de 112 × 64 y distancia de respeto de 14 studs. | ✅ | `Config.Field`, `Config.Match.RespectDistance` |

## 3. Decisiones nuevas tomadas al implementar el Vol. II (pendientes de validar)

| ID | Tipo | Hallazgo | Qué hace hoy el código | Qué decidir |
|---|---|---|---|---|
| P-40 | CONTRADICCIÓN | La portería mide **6 studs** de fondo y el balón **8**: el balón entero no cabe dentro. | Red elástica de **9 studs** (`Config.Field.GoalNetDepth`) detrás de una línea de gol de 6; el gol sigue siendo «el balón entero cruza el plano». | Confirmar la profundidad de la red. |
| P-41 | PROTO | El arte del catálogo se dibujó para el cuerpo del Vol. I. | `CosmeticRules.artScale` escala cada pieza por la parte del rig a la que va soldada; la regla de 0,3 studs se mide con la silueta del rig nuevo. | El equipo de arte puede sustituir piezas sin tocar la lógica. |
| P-42 | INTERP | «Silenciar gestos» (US-46) no dice si afecta a otros. | Solo para quien lo activa (menú ≡ del partido); los propios se siguen viendo. | Confirmar. |
| P-43 | PROTO | Variantes de color de Retales: la paleta no está definida. | 6 variantes (Mostaza, Morado, Plata, Granate, Coral, Menta) que tiñen el color principal. | Paleta definitiva de arte. |
| P-44 | INTERP | El ajuste de PL «±6» con redondeo hacia abajo daba −7 en el extremo. | Redondeo simétrico: nunca pasa de ±6 (probado). | — |
| P-45 | PROTO | Puntuaciones de las jugadas (§6.12.2) con el mismo valor. | A igualdad gana la más reciente. | Confirmar. |
| P-47 | CONTRADICCIÓN | La vista previa en el navegador reveló que los bots no evitaban quedarse más de 3 s en su área, así que cometían la sexta falta (permanencia en el área) pese a que §4.15 pide bots sin faltas. | `BotBrain.leaveOwnArea` y su uso en `Bots.think`: pasado el 55 % de los 3 s, el bot sale del área. Probado en `match_flow.spec`. | — |
| P-46 | HUECO | CaptureService (guardar/compartir clip) depende de la API vigente de Roblox. | Botones solo si el servicio existe; si no, la jugada se ve igual y se registra `replay_viewed`. | Verificar la API antes del lanzamiento (DOC 11 §11.3). |

## 4. Pendientes del Vol. I resueltos por el Vol. II

| Pendiente (Vol. I) | Resuelto por | Resultado |
|---|---|---|
| P-01 metros ↔ studs | E-01 | Todo en studs. |
| P-03 tamaño del campo | E-04 | 112 × 64 studs. |
| P-05 sin botón de sprint | E-07 | Shift / joystick > 85 % / stick. |
| P-14 gafas en la ranura Rostro | — | Se mantiene la subranura `rostro_acc`. |
| P-15 pista del pase | E-13 | Impares gratis, pares premium, 40 × 600 XP. |
| P-17 precio de Capitán Clásico | E-11 | 759 R$ por la regla del 75 %. |
| P-19 recuento del catálogo | E-10 | 105 elementos: 47 + 52 + 4 + 2. |
| P-32 profundidad de la portería | E-02 + P-40 | Portería 20 × 14 × 6 y red de 9. |
| Minuto de oro | E-08 | «Recta final» sin cambios de reglas. |
| Rotación de posiciones | E-09 | Propuesta en el descanso, 5 s. |
