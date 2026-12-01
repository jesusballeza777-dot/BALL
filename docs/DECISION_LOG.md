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

---

# Volumen III aplicado (Config v3.0.0)

> **Aplicación.** El propietario pidió *«Lee el documento y ejecuta el volumen 3, hazlo con precisión»*
> (29-11-2026). El Vol. III (DOC 11 §11.9) marca sus erratas y decisiones como **pendientes de aprobación**; se
> aplican por instrucción del usuario y quedan anotadas aquí para su validación. Prevalencia: **Vol. III > Vol. II
> > Vol. I**. Las figuras F-01…F-26 son *briefs* de arte (D-43): sus medidas, colores y posiciones son
> vinculantes; el estilo de dibujo, no.

## 5. Fe de erratas del Vol. II (E-16…E-18)

| ID | Corrección | Dónde |
|---|---|---|
| E-16 | La matriz de las manos tiene **16** combinaciones (15 parejas de tipos + mismo compañero / dos compañeros). | `Logic/HandMatrix` (ya tenía 16 filas); prueba en `vol3.spec`. |
| E-17 | Debilidad del Corredor: «Sus catapultas son más lentas de cargar y más cortas que las del Muelle». | `Strings.pos_debil_Corredor` (ES/EN/PT). |
| E-18 | Nivel 11 del pase «Verano Hinchable» = **Toalla de Rayas Marineras** (Común, corporal). El Edredón Nórdico pasa a la pista gratuita de la **T3** («Invierno de Fieltro»). | `CatalogDefinitions` (artículo nuevo con su arte en `ArtKit`), `PassT1[11]`, obtención «Pase gratis T3». |

## 6. Decisiones D-43…D-61 (pendientes de aprobación humana)

| ID | Decisión | Dónde vive |
|---|---|---|
| D-43 | Figuras del atlas = briefs: medidas, colores y posiciones vinculantes. | `Config.ModelSheet`, `Config.Kits`, `Config.UIKit.Palette`, `Config.Stadiums` |
| D-44 | Nombres localizados (Coach Stuffing, Seu Recheio, Stripes/Argyle, Listra/Losango…). | Glosario en `docs/BIBLIA_TRAPOBALL_Vol3.md`; textos en `Strings` |
| D-45 | Sin pausa de impacto global: solo realce local (pulso 5 % / 0,1 s; micro-zoom 3 % / 0,12 s). | `Config.Feedback`, `Logic/FeedbackRules`, `Feedback/FeedbackDirector` |
| D-46 | Vibración (0–100 %, 60 %) y «reducir movimiento» son ajustes independientes. | `Config.Settings.vibracion`, `reducirMovimiento` |
| D-47 | Condiciones exactas de las técnicas y una cuenta cada 10 s por jugador y técnica. | `Config.Mastery.Rules/CountCooldown`, `Logic/TechniqueDetector`, `Physics/Techniques` |
| D-48 | El Patio y la Liga de Amigos no cuentan para los niveles de técnica. | `Config.Mastery.CountsInModes` |
| D-49 | Partido de entrenamiento del tutorial de 3 minutos (2 × 1:30). | `Config.Tutorial.MatchHalf = 90` |
| D-50 | Gol en propia puerta guionizado solo en el tutorial, tras el primer placaje (acierte o falle). | `Match/Tutorial` (`tutorialFirstTackle`) |
| D-51 | Desbloqueo progresivo: tienda de pago y pase tras 3 partidos. | `Config.Unlocks`, `Logic/UnlockRules`, `Shop.buy`, `Menu` |
| D-52 | Nuevo ajuste de accesibilidad «reducir movimiento». | `Config.UIKit.Motion`, `CameraController` |
| D-53 | Catálogo de avisos N-01…N-24; uno a la vez. | `Config.Notices`, `Strings.aviso_N-xx`, `Logic/NoticeQueue`, `Requests.notice` |
| D-54 | Sin servidor oficial de Discord en el lanzamiento. | `docs/BIBLIA_TRAPOBALL_Vol3.md` (comunidad) |
| D-55 | Publicación solo de martes a jueves; nunca viernes, fin de semana ni víspera de evento (salvo SEV1). | `Config.LiveOps.ReleaseDays`, `scripts/check_release.luau --dia` |
| D-56 | Interruptores de emergencia por función, leídos cada 60 s. | `Config.LiveOps.Switches`, `Logic/LiveSwitches`, `Meta/LiveOps` |
| D-57 | Niveles de incidente SEV1…SEV3 con tiempos de respuesta. | `Config.LiveOps.Incidents`, `docs/RUNBOOK.md` |
| D-58 | Icono sin texto; tres miniaturas en rotación con texto alternativo. | `Content/Brand` |
| D-59 | Estadios definidos como datos (`StadiumDefinition`) con coordenadas en studs. | `Config.Stadiums`, `Logic/StadiumDefinition` |
| D-60 | Colores de rareza fijos y reservados a marcos y etiquetas. | `Catalog.RarityColors`, `Config.UIKit.Palette.Rarezas` |
| D-61 | El retorno del público menor de 13 años no depende de notificaciones. | `docs/BIBLIA_TRAPOBALL_Vol3.md` (lanzamiento) |

## 7. Peticiones del propietario que cambian el canon (U-xx)

| ID | Petición | Valor | Consecuencias derivadas |
|---|---|---|---|
| U-01 | «Que las porterías sean 3 veces más altas y 2 veces más largas» (29-11-2026). | Portería de **40 × 42** (antes 20 × 14, DOC 04 §4.8); fondo 6 y red de 9 sin cambios. Altura revisada por U-03. | Más goles por partido (bots en la vista previa: ~14,7 frente a ~12,7). Reevaluar el ritmo en las compuertas C0/C1. |
| U-02 | Derivado de U-01. | Área de **52 × 14** (6 studs de margen por lado, como antes). | Sin el ensanche, la portería quedaría fuera del área y la regla 12 (solo el Ancla abraza en su área) no cubriría su boca. |
| U-03 | «Haz que las porterías sean más bajas (la mitad de alto)» (30-11-2026). | Portería de **40 × 21** (la mitad de 42). | El techo de juego vuelve a los **40** del DOC 04 §4.8 (límite invisible a 60), que el larguero de 42 había obligado a subir a 60. |
| U-04 | «La portería un poco más alta (la mitad de alta más) y la mitad de larga más» (30-11-2026). | Portería de **60 × 31,5**. | Con 60 de boca en un campo de 64, entre poste y esquina quedan 2 studs: casi toda la línea de gol es portería. |
| U-05 | Derivado de U-04. | Área de **64 × 14** (todo el ancho). | El área tiene que abrazar la boca para que la regla 12 siga teniendo sentido. |
| U-06 | Modo arcade: pase al compañero, tiro cargado con medidor, posiciones con habilidades especiales, balón que cambia, campo con vida, estadios nuevos y botones más claros (30-11-2026). | `Config.Arcade` y `Logic/ArcadeRules` (pruebas en `arcade.spec`); en Roblox, habilidades, tiro y pase en `Physics/Abilities` (teclas Q, K y R). Todo jugable en la vista previa. | **Cambia el canon**: 7 posiciones (Portero, Defensor, Tanque, Muelle, Organizador, Corredor, Delantero) en lugar de 3; cada una con habilidad y enfriamiento. Los estadios Luna, Volcán y Discoteca están en `Config.Stadiums` pero fuera de la rotación de Roblox hasta tener arte y física (`enabled = false`). |

| U-07 | «Que la portería también pueda cambiar de tamaño, que la cancha tenga retos, disparos mejores y con más dinamismo, que no se empalmen todos y que los porteros despejen» (30-11-2026). | `Config.Arcade.ShotStyle`, `Clearance`, `Spacing`, `FieldChallenges` y el evento `PorteriaTamano`; reglas puras en `Logic/ArcadeRules` (`shotQuality`, `styleShot`, `curveAccel`, `goalSize`, `clearance`, `chasers`, `ringHit`, `dianaHit`; pruebas en `arcade.spec`). En Roblox, tiro con estilo y despeje del portero en `Physics/Abilities`. Todo jugable en la vista previa. | En 6 partidos de bots por campo: tiempo con 6+ jugadores amontonados 16 % → 2,6 % (reglamentario), pases 29 → 49, portero con el balón 1,7 → 1,2 s, ~21 despejes, ~7,5 retos por partido (~4 superados). En el campo Grande los goles bajan de ~11 a ~6. |
| U-08 | Dos láminas del tablero «Proyecto Alejandría» (30-11-2026): «Haz que lo que viene en estas imágenes sea realidad en el juego. Sobre todo la parte visual. Los accesorios y personajes me gustan. Agrega todo menos los monstruos.» | 26 personajes, camisetas con dorsal y escudo, pantalones, botas, 13 expresiones, coronas, auriculares, gafas, alas, auras, estelas, balones, efectos de gol, celebraciones, emotes, escudos, copas, cofres, monedas y gemas, Copa Trapo, ranking, club, códigos y los mapas Marino y Selva, con interfaz neón. `Config.Gems`, `Chests`, `Cup`, `Codes` y los estadios nuevos; `Logic/ChestLogic` (pruebas en `alejandria.spec`). Todo jugable en la vista previa; trazabilidad en `docs/TABLERO_ALEJANDRIA.md`. | **Cambia el canon visual**: el Blandito de trapo pasa a ser una figura de 26 personajes en la vista previa (misma estructura de articulaciones y animaciones A-01…A-40; los colores del equipo siguen mandando en camiseta, manoplas y aro). Quedan fuera los monstruos, huevos y mascotas (petición expresa). |
| U-09 | «Es muy aburrido que el balón siempre esté a ras de suelo… que el balón bote, rebote, le puedas pegar con fuerza y pegue en las paredes; solo el campo grande; porterías un tercio más pequeñas; habilidades (tormenta de rayos con un artefacto, terremoto, porterías que se mueven; el portero atrae el balón, se hace gigante y patea muy fuerte); un cañón para dispararte; modos fiesta, lava y dos balones; botones clásicos con habilidades por posición que se desbloquean; gradas con vida; pase con línea y distancia como en el fútbol americano y barra de fuerza; mejores efectos, auras, personajes y cofres; rendimiento y una auditoría jugando» (30-11-2026). | Porterías **40 × 21** (60 × 31,5 × 2/3) y `Config.Field.PlayScale = 2` (solo el campo grande, 224 × 128). `Config.Arcade.BallFeel` (bote 0,66, paredes 0,8 y fondo 0,45, cristal hasta el techo, patada al balón suelto, balón caliente a los 4 s), `PassPowerMult`, `AimPass`, barra de fuerza 26–112, 9 posiciones con 4 habilidades cada una (`AbilityUnlock` 0/1/3/6 partidos, `BotAbilities` por nivel), 22 habilidades nuevas, `FieldFeatures`, `Artifacts` y 7 modos del campo nuevos. Reglas puras en `Logic/ArcadeRules` (pruebas en `u09.spec`). Vista previa: `04c_u09.js` (motor) y `05i_u09fx.js` (efectos y público). | **Cambia el canon físico del modo arcade**: el balón ya no es el de trapo del DOC 02 (rebote 0,35) y nadie puede entrar en su propia portería. Los botones de manos desaparecen de la interfaz (el balón se agarra solo). Ver la sección 11 para cada decisión de diseño. |
| U-10 | «Mejora el tema visual del jugador, a veces por la velocidad del juego no logra seguir el balón con claridad. Mejora la sensibilidad de los controles y del área visual» (30-11-2026). | `Config.Arcade.Feel` (arranque y frenada ×0,6, giro 900°/s, sin tambaleo por giro brusco, control en el aire 0,6, ayuda de patada +1,5, joystick con zona muerta 0,12 y curva 1,35) y `Config.Arcade.Camera` (cámara «Balón» por defecto, campo de visión 62/70/78°). Pruebas en `u09.spec`. | **Cambia el DOC 05 §5.9** en la cámara por defecto del modo arcade: gira sola hacia el balón sin el límite de 30° (ese límite sigue en la cámara «Detrás»). Decisiones P-85…P-88 (sección 12). |
| U-11 | Prompt 24 «Los del Estante» (30-11-2026): incorporar los personajes, balones y estadios de las láminas. Respuestas al punto de control 1: «que se mantengan como en las imágenes, ese tipo de arquetipo»; verlo primero en el navegador y después pasarlo a Roblox Studio; mantener los subagentes, cada uno con su tarea, más un auditor; dejar la economía para el final. | `Config.Molds` (18 personajes: 13 moldes, 2 variantes, 3 conjuntos), `Logic/MoldRules` (pruebas en `moldes.spec`), interruptor `moldes_activos` apagado; vista previa: `05j_moldes.js` (maquetas `PH_`), `05k_balones.js`, `05l_anim_moldes.js`, `05m_estadios.js`. Referencias en `docs/arte/referencias/`; trabajo del equipo en `docs/personajes/`. | **Cambia el canon visual de U-08**: las 26 figuras con pelo dejan de elegirse; los personajes son los peluches de las láminas sobre el cuerpo del Blandito (misma hitbox). Todos disponibles mientras no se decida la economía. Decisiones D-62…D-80 en la sección 13. |
«Largas» se interpretó como el ancho de la boca (la dimensión larga de una portería); si se quería decir el
fondo, basta cambiar `GoalWidth`/`GoalDepth` en `Config.Field`.

## 8. Decisiones tomadas al implementar el Vol. III (pendientes de validar)

| ID | Tipo | Hallazgo | Qué hace hoy el código | Qué decidir |
|---|---|---|---|---|
| P-48 | HUECO | El §3.23 fija el chorro del cañón (6 studs) y la diana (radio 4) pero no la duración del vuelo. | Trayectoria fija con **1,3 s** de vuelo [PROTO] desde donde esté el cuerpo hasta la diana (`flightTime`). | Afinar en Studio. |
| P-49 | HUECO | «Fricción al 25 %» del hielo no dice cómo se aplica. | Se usa como factor de tracción (0,25) del giro y la aceleración en el hielo. | Validar la sensación. |
| P-50 | HUECO | El §2.20 no define cuándo un rival «choca» con la muralla. | Contacto = rival a ≤ 3,2 studs de un miembro mientras la muralla está activa. | Validar. |
| P-51 | HUECO | «Supera los 8 studs de altura» (escalón humano) no dice qué parte del cuerpo. | Altura de los **pies** sobre el suelo del campo. | Validar. |
| P-52 | SIMPLIFICACIÓN | Los ejercicios del Patio piden bots entrenadores con comportamiento propio. | Bots entrenadores quietos (o caídos en «Levanta al equipo»); en «Placaje sincronizado» la luz del bot marca la ventana del placaje doble (0,3 s). | Sustituir por bots con guion en Studio. |
| P-53 | HUECO | Requests del Patio (entrar / salir de la zona) no estaban en R-01…R-20. | R-21 `YardJoin` y R-22 `YardLeave` (2 cada 3 s). | Validar límites. |
| P-54 | HUECO | El §2.21 pide «inflar» el cuerpo un 5 %, pero los Motor6D no escalan. | En Roblox, un impulso visual de la raíz y de los hombros; en la vista previa, escala del cuerpo. | Sustituir por un `Scale` de la malla de arte. |
| P-55 | HUECO | El tutorial del Vol. III añade dos cojines y una cesta pequeña que el recorrido del Vol. II no tenía. | Cojines y cesta a 6 studs creados por el guion; el pasillo del balón tiene un muñeco que empuja hasta los 15 s. | — |
| P-56 | CONTRADICCIÓN LEVE | T-11 (Recta final) a las 4:30 y T-12 a las ~4:40 con un partido de 3 min que empieza en 1:30. | El partido termina a ~4:35 (con 5 s de descanso); la Recta final son sus últimos 30 s; el total previsto es 4:55 (dentro de 5:00 ± 0:20). | — |
| P-57 | HUECO | Las alertas de denuncias, espera, errores de cliente y D1 necesitan datos de toda la experiencia. | El servidor mide compras, almacén, latido y correcciones (`Meta/Alerts`); el resto, en el panel de analítica con los mismos umbrales (`docs/ALERTAS.md`). | — |

## 9. Revisión de experiencia (30-11-2026): decisiones de la vista previa (pendientes de validar)

Salen de jugar partidas completas con un jugador automático (teclas reales) antes y después de los cambios; el
informe está en `docs/REVISION_EXPERIENCIA.md`. Ninguna cambia una regla del reglamento ni un valor de `Config`.

| ID | Tipo | Hallazgo | Qué hace hoy la vista previa | Qué decidir |
|---|---|---|---|---|
| P-58 | ERROR | El nivel de los bots se aplicaba a los dos equipos: elegir «Aguja» no hacía el partido más difícil (se ganó 10-9 igual que con Botón). | El nivel elegido es el de los **rivales**; tus compañeros bots juegan a **Botón** (`opts.mateLevel`). «Mirar partido» usa el nivel en los dos equipos. | En Roblox el nivel sale del MMR (`Bots.LevelMMR`); confirmar que los bots que rellenan TU equipo no suben con él. |
| P-59 | HUECO | Con 3 bots en tu equipo, el jugador tocaba el balón ~2–3 s por partido de 2 min. | **«¡Pásamela!»**: el botón Pasar sin balón pide el pase al compañero bot que lo lleva (si estás a ≤ `Arcade.Pass.maxRange`); lo hace tras su tiempo de reacción. | Portar a Roblox como intención `requestPass` (DOC11_PENDIENTES). |
| P-60 | MEJORA DE BOT | Con la boca de 60 × 31,5 (U-04) el portero bot no reaccionaba a los tiros. | El portero bot va al punto por donde el balón cruzará la línea y salta si llega alto. En 6 partidos simulados: −8 % goles y +11 % paradas. | Portar a `Logic/BotBrain`. |
| P-61 | HUECO | Un partido sin tocar nada se ganó 7-6 y daba la recompensa completa; la regla 15.1 no estaba en la vista previa. | Regla 15.1: a los 30 s sin entrada un bot toma el control; cualquier entrada lo devuelve. Si el bot jugó **más de la mitad** del tiempo de juego, el partido no da XP, Retales, retos ni medallas. | El umbral del 50 % es [PROTO]; decidir si Roblox aplica lo mismo en `Progression.matchRewards`. |
| P-62 | ADAPTACIÓN | El banco de retos del §7.7 usa técnicas y clubes que la vista previa no tiene. | Mismas reglas (1 al día, reserva de 7 sin caducidad, 300 XP + 50 Retales, 1 cambio al día) con un banco adaptado (goles, pases, placajes, habilidad, victoria, paradas de Portero, tiro cargado, gol en Nieve, Muelle, gol lejano). | — |
| P-63 | ADAPTACIÓN | Las medallas de la vista previa no existen en el catálogo. | 18 medallas de habilidad; dan Retales en la escala de las medallas de técnica (50/100/200) y, cuando el catálogo lo dice, su artículo (Primer Trapogol → Estrellas en los Ojos, Ganar una remontada → Lágrima de Alegría). Los títulos de medalla son nuevos y solo estéticos. | Validar los títulos nuevos. |
| P-64 | SIMPLIFICACIÓN | Ranked contra bots en la vista previa. | Mismo bloqueo (nivel 10 y 20 partidos), +20 / −16 / 0 PL, 100 PL por subdivisión; nunca bajas de la división alcanzada; los rivales son del nivel que corresponde al MMR de tu división. | — |
| P-65 | ACCESIBILIDAD | Los equipos se distinguían mal: cuerpos beige iguales, solo manoplas y aro. | «Alta legibilidad» (`Kits.HighLegibilityOutline`) activada por defecto: contorno del color del equipo en cabeza y tronco. Se puede quitar en Ajustes. | Decidir si en Roblox va activada por defecto. |
| P-66 | SENSACIÓN | Los goles pasaban sin momento propio. | Cámara de gol que gira alrededor de quien marca durante la celebración (no pausa la simulación, D-45), jugadas con nombre («¡Cañonazo!», «¡Hat-trick!», «¡Relámpago!»…) y la celebración elegida en el Vestidor. «Reducir movimiento» lo desactiva. | — |

**Tensión abierta para el propietario.** Con la boca de 60 × 31,5 (U-04) en el campo reglamentario hay ~21 goles por
partido de bots (uno cada ~14 s; ~30 % del tiempo es celebración y saque). En el campo Grande (por defecto) bajan a ~11
y en partidas reales con el jugador, a ~4–7 en 2 minutos. No se ha tocado la portería porque es una petición explícita;
si se quiere más tensión por gol, la palanca es `Config.Field.GoalWidth` (p. ej. 44) sin cambiar nada más.

## 10. Decisiones de la vista previa para el tablero «Proyecto Alejandría» (U-08, pendientes de validar)

| ID | Tipo | Hallazgo | Qué hace hoy la vista previa | Qué decidir |
|---|---|---|---|---|
| P-67 | CAMBIO DE CANON | Las láminas muestran personajes con pelo, rostro y ropa de equipo, no muñecos de trapo (DOC 03 §3.16). | 26 personajes (`ROSTER`) sobre el mismo rig articulado: cabeza redondeada, 12 peinados, camiseta con dorsal y escudo, pantalón, medias y botas. El **color del equipo manda** en camiseta, manoplas y aro (regla de equipos, DOC 03); el contorno de «alta legibilidad» sigue activo por defecto. | Si el Blandito de trapo se retira del todo o convive como un personaje más (hoy no existe en la vista previa). |
| P-68 | CAMBIO DE ECONOMÍA | Las láminas traen una segunda moneda (gemas) y cofres. El canon solo tiene Robux y Retales (D-27, D-28). | **Gemas**: solo se ganan jugando (medallas, subir de nivel, cofres, Copa, códigos) y compran Raro y Épico (los Legendarios solo llegan por medallas, niveles, victorias o cofres). **Cofres**: nunca se compran; llegan por niveles, medallas, Copa y ascensos; las probabilidades salen en pantalla; si ya lo tienes todo se convierten en Retales. Todo es estético. | En Roblox lo Raro y superior se vende con Robux (DOC 12). Decidir si las gemas/cofres existen allí y, si existen, que sigan sin poder comprarse con Robux (hoy así). |
| P-69 | HUECO | «Torneo» en las láminas, sin reglas. | **Copa Trapo**: 3 rondas de partidos cortos contra bots de nivel creciente; un empate se decide por tiros a puerta (y, si siguen iguales, a cara o cruz); campeón (oro; violeta si no encajas), finalista (plata) y participación. | Si el torneo de Roblox (`TournamentLogic`) debe sustituirla. |
| P-70 | ADAPTACIÓN | El botón «Código» pide validar códigos. | Cuatro códigos en `Config.Codes`, validados en local y de un solo uso. En Roblox los validaría el servidor. | Quién emite códigos y cómo caducan. |
| P-71 | ADAPTACIÓN | «Ranking» sin jugadores reales en una vista previa. | Tu escalera de divisiones (escudos), tu progreso y tus mejores victorias. **No** es una clasificación entre jugadores y la pantalla lo dice. | — |
| P-72 | EXCLUIDO | Monstruos, huevos y mascotas (petición expresa); amigos y clubes con otros jugadores (necesitan red). | No están. «Club» es solo nombre y escudo propios; las jornadas, la presidencia y los amigos siguen en el juego de Roblox. | — |
| P-73 | HUECO | Los mapas «Marino» y «Selva» no tenían datos. | Dos estadios en `Config.Stadiums` (simétricos, probados): Marino (gravedad ×0,7, corales) y Selva (aceleradores y tocones). Fuera de la rotación de Roblox (`enabled = false`). «Ciudad», «Montaña», «Espacio» y «Dragones» se corresponden con Tejado, Nieve, Luna y Volcán. | Arte y física de los dos mapas en Studio. |
| P-74 | SENSACIÓN | Las láminas piden «efectos y VFX» y «animaciones especiales». | Estelas del balón (cometa, fuego, anillos, estrellas), efectos de gol (estallido de corona, fuegos, tormenta) y ocho celebraciones. Solo los ve quien los lleva puestos; «Reducir movimiento» desactiva la cámara de gol. | — |

## 11. Decisiones de U-09: balón vivo y campo con vida (pendientes de validar)

### Investigación: 5 aspectos que hacen el campo interesante

Se estudió qué hace divertido a un juego de pelota arcade con coches o personajes (sin copiar ninguno) y se eligieron cinco
aspectos que encajan con TRAPOBALL:

1. **Paredes que devuelven el balón**: el balón nunca sale; rebota en cristal hasta el techo y el juego no se para. → `BallFeel.cageHeight`.
2. **Moverse por el aire a voluntad**: cañones fijos en las cuatro esquinas que te disparan al campo contrario (con o sin balón). → `FieldFeatures.Cannons`.
3. **Elementos de pinball**: dos setas que devuelven el balón con más fuerza y apartan a los jugadores. → `FieldFeatures.Bumpers`.
4. **Recursos repartidos que obligan a moverse**: placas de turbo y artefactos que aparecen en el campo y se disputan. → `FieldFeatures.BoostPads`, `Artifacts`.
5. **Saques que arrancan con emoción**: el balón del saque neutral cae desde el cielo y bota. → `FieldFeatures.SkyDrop`.

| ID | Tipo | Hallazgo | Qué hace hoy | Qué decidir |
|---|---|---|---|---|
| P-75 | CAMBIO DE CANON | El balón de trapo (rebote 0,35, apenas se levanta) hacía que el 66 % del tiempo estuviera en manos y solo el 8 % en el aire (medido con 6 partidos de bots). | Balón vivo: bota (0,66), rebota en paredes y cristal, los choques lo levantan (hasta 18 de velocidad vertical) y se patea suelto desde cualquier parte. Tras el cambio: 19 % en manos, 35 % en el aire, 6,2 goles y 37 pases por partido. | Si Roblox usa el mismo balón o uno propio del modo arcade. |
| P-76 | REGLA NUEVA | Llevar el balón mucho rato frena el juego. | **Balón caliente**: a los 4 s en manos (aviso a los 2,8 s) sale disparado hacia delante. | El tiempo exacto. |
| P-77 | REGLA NUEVA | Con balones rápidos, el portero metía goles en propia al empujar el balón o al dejarse empujar dentro de su portería. | Nadie entra en su **propia** portería (en la rival sí, por el trapogol); el portero desvía con el cuerpo hacia fuera y atrapa lo que le toca en su zona; un tiro rival que se desvía en un defensor sigue siendo del que tiró. Goles en propia: de 1,0 a 0,33 por partido. | — |
| P-78 | REGLA NUEVA | Habilidades que se encadenan (rayo tras rayo) frustran. | Tras un aturdimiento, 2,5 s de inmunidad; el Fantasma es inmune. | La duración. |
| P-79 | ADAPTACIÓN | El Muro del portero devolvía sus propios despejes a su portería. | El Muro es de **un solo sentido**: frena lo que va hacia su portería y deja salir lo demás. | — |
| P-80 | ADAPTACIÓN | Atraer e Imán seguían tirando del balón después de soltarlo. | Terminan al coger, pasar, tirar o patear el balón. | — |
| P-81 | INTERFAZ | «Botones clásicos». | Mover, Sprint, Tiro/Patada, Pase (toque = directo; mantener = apuntado con parábola, punto de caída y metros), Placaje, Salto, Aventar y 4 botones de habilidad (Q Z X C o 1–4). Clic izquierdo = tiro, clic derecho = pase. Las manos ya no tienen botón: el balón se agarra solo. La cámara pasa a la tecla B. | Si en Roblox se mantiene un modo «manos» para jugadores avanzados. |
| P-82 | PROGRESIÓN | «Hasta 3 o 4 habilidades que se desbloquean». | 4 por posición: la 1.ª desde el principio; la 2.ª tras 1 partido en esa posición, la 3.ª tras 3 y la 4.ª tras 6. Los bots llevan 1–4 según su nivel. Es progresión de juego, nunca de pago. | Los umbrales. |
| P-83 | RENDIMIENTO | Más efectos y público vivo. | Partículas recicladas (sin crear mallas ni materiales por chispa); público instanciado a 30 Hz; modo ligero automático (móvil o ≤ 4 núcleos): resolución 1,25, sombras de 1536, público a 15 Hz y contorno solo para tu jugador. | — |
| P-84 | ARTE | «Juego de clase mundial». | Sombreado toon de 3 tonos y contorno de tinta en los personajes; auras con brillo en el suelo, columna de luz y destellos; cofres con tablas, esquineras, remaches y gema, que tiemblan, se abren con rayos y estallido. | Dirección de arte definitiva en Roblox. |

## 12. Decisiones de U-10: seguir el balón y controles más finos (pendientes de validar)

| ID | Tipo | Hallazgo | Qué hace hoy | Qué decidir |
|---|---|---|---|---|
| P-85 | CÁMARA | Con el balón vivo, la cámara fija se quedaba mirando al frente y el balón salía del plano. | Cámara **Balón** (por defecto): gira suave hacia el balón (o hacia la portería rival si lo llevas), con zona muerta de 6° y sin girar con el balón a menos de 9 studs; girar a mano la pausa 1,5 s. La tecla B alterna Balón → Detrás (máx. 30°, DOC 05) → Lateral. Campo de visión amplio (70°), tope de 96° en vertical. | Si en Roblox la cámara al balón es la opción por defecto. |
| P-86 | LECTURA | A gran velocidad cuesta saber dónde está y dónde caerá el balón. | Halo con tamaño mínimo en pantalla (se ve a lo lejos, casi invisible de cerca), línea de altura y anillo bajo el balón, marca amarilla de **dónde va a caer** (trayectoria con gravedad, frenado y paredes), anillo verde cuando está **al alcance de tu patada** y la flecha de fuera de pantalla en metros. | — |
| P-87 | JUGADOR | Encontrarse entre ocho Blanditos. | Etiqueta «★ Tú» más grande con borde dorado, anillo que late bajo tus pies y flecha en el suelo hacia donde miras (= hacia donde sale tu patada). | — |
| P-88 | CONTROL | Movimiento pesado y tambaleo al girar a toda velocidad. | Valores de `Arcade.Feel` para todos los Blanditos del modo arcade (también los bots, para que sea justo); joystick flotante en la mitad izquierda con zona muerta y curva; ajustes de cámara (modo, visión, distancia y sensibilidad de giro). Con bots, el equilibrio no cambia: 6,2 goles y 37 pases por partido. | Los valores definitivos con jugadores reales. |

## 13. Decisiones del prompt 24 «Los del Estante» (D-62…D-80, pendientes de aprobación)

| ID | Decisión | Qué hace hoy | Sección del prompt |
|---|---|---|---|
| D-62 | Ranura Molde; cuerpo compartido de cuello hacia abajo | En la vista previa, el personaje es el molde (ranura `personaje`); `dressMolde` cambia cabeza, apéndices, ropa y colores, nunca las articulaciones ni la hitbox | §6.1 |
| D-63 | Método de tintado de equipo | Roblox: `SurfaceAppearance.Color` + `AlphaMode.TintMask` (verificado en la documentación; falta probarlo en Studio). Vista previa: el frontal y las manoplas son mallas propias con el color del equipo | §6.5 |
| D-64 | Biblioteca de telas compartida | Punto, lona, fieltro, terciopelo y acolchado como texturas de detalle repetibles (`fabricTex`) | §6.5 |
| D-65 | Cosméticos de balón | BL-01…BL-04 con la misma esfera y masa; contorno oscuro si el contraste es < 3:1 (QA-50) | §6.11 |
| D-66 | Dónde se usan los balones cosméticos | Vista previa: partidas privadas contra bots; el oficial sigue por defecto | §6.11 |
| D-67 | Envolvente del molde | 7,2 de alto, 3,4 de ancho, 1 de cola, 1,4 de apéndice plegado (`Config.Molds.Envelope`) | §6.3 |
| D-68 | Orejas bajo sombrero | Encima / Aplasta (orejas al 45 %) / Incompatible (el sombrero no se pone) por molde | §6.3 |
| D-69 | Nombres de personajes y colecciones | Los del prompt (Remiendo, Bafle, Turbo…) | §5, §6.15 |
| D-70 | Movimiento secundario solo en el cliente | Muelles en orejas, colas, flecos y cascabeles; apagado en gama baja | §7 B |
| D-71 | Al menos un molde ganable con Retales; ninguno solo en cajas | Pendiente: la economía se decide al final (petición del propietario) | §4 |
| D-72 | Tres clases de molde | Cabeza, Apéndice mayor y Cuerpo completo | §6.2 |
| D-73 | Apéndices mayores plegados en el juego activo | Alas, capa y caparazón plegados; desplegados en presentación, gol, celebración y Vestidor | §6.7 |
| D-74 | Variantes VR-xx | Remiendo Real y Colmillo de Hielo heredan del oso y del lobo | §6.15 |
| D-75 | Revisión de parecidos | Lobo: zigzag en la mejilla (sin rayo en la frente); reno: nariz marrón; robot: sin «R»; oso: ojos iguales | §6.12 |
| D-76 | Reparto de personajes en colecciones | Clásica de Liga, Los del Estante, Invierno de Lana, Retales del Espacio, Monstruos de Tela, Baúl de Disfraces | §6.15 |
| D-77 | Producción por oleadas | Las 18 maquetas a la vez en la vista previa; el arte final por oleadas con el artista 3D | §7 B |
| D-78 | Conjuntos de disfraz CJ-xx | Pirata, Ninja y Bufón sobre el M-00 | §6.8 |
| D-79 | Utilería de mano fuera del juego activo | Mapa, fuego de hilo, sable de tela y pergamino solo en la animación firma y el escaparate | §6.9 |
| D-80 | Colecciones nuevas | Los del Estante, Invierno de Lana y Baúl de Disfraces | §6.15 |


## 14. Decisiones de U-12: canchas más grandes, obstáculos vivos y todo de tela (pendientes de validar)

Petición del propietario (30-11-2026): «Los estadios quiero que sean más grandes… lo importante es que la pelota tenga mayor
movilidad… el primer estadio, la mitad más; el otro, el doble de largo y el doble de ancho; las porterías del mismo tamaño… que
los obstáculos puedan moverse poco a poco; de repente aparece, desaparece y aparece en otro lado… todo basado en los diseños que
te pasé». También pide que el productor decida los detalles pequeños de los personajes (sección «Decisiones del productor» de
`docs/personajes/CONFLICTOS.md`).

| ID | Decisión | Valor | Config |
|---|---|---|---|
| P-89 | Dos canchas sobre el mismo mapa base | Amplio = escala 3 (336 × 192, ×1,5 la de U-09); Gigante = escala 4 (448 × 256, ×2). Porterías 40 × 21 sin cambio | `Field.PlaySizes` |
| P-90 | Velocidad en las canchas grandes | Todos (también los bots) corren ×1,12 en Amplio y ×1,25 en Gigante; el balón no cambia | `PlaySizes.*.speedMult` |
| P-91 | Más setas en las canchas grandes | Amplio +1 pareja, Gigante +2 parejas (espejo) | `FieldFeatures.ExtraBumpers` |
| P-92 | Obstáculos que derivan | Figura de Lissajous lenta (≤ 3,5 studs/s), recortada para no entrar nunca en un área | `LiveObstacles.Drift`, `ArcadeRules.driftOffset/clampObstacle` |
| P-93 | Obstáculos que desaparecen y reaparecen | Cada 10–16 s una pareja avisa 1,2 s con una marca de puntadas, se deshilacha 0,6 s, desaparece 0,8 s y se cose 0,6 s en el sitio nuevo; no choca mientras no es sólida; nunca encima de alguien ni en un área | `LiveObstacles.Hop`, `ArcadeRules.hopPhase/pickHop` |
| P-94 | Placas de turbo que cambian de sitio | Cada 14–20 s, con un fundido corto | `LiveObstacles.Pads` |
| P-95 | Carretes de hilo rodantes | Amplio 1 pareja, Gigante 2; ruedan de banda a banda a 6 studs/s, paran 1,5–3 s y rebotan balón y jugadores | `LiveObstacles.Spools` |
| P-96 | Todo en parejas espejo | (x, z) ↔ (−x, −z): ningún equipo sale beneficiado | — |
| P-97 | Estructuras del estadio fijas | Torres, muñecos y antenas del §3.23 no se mueven (identidad del estadio) | — |
| P-98 | Rediseño de tela | Cancha (puntadas, porterías acolchadas, red de punto), elementos del campo, efectos y balón con el lenguaje de las láminas del prompt 24 | vista previa |

| P-99 | Nada en el círculo central | Obstáculos fuera del círculo central (+3); la deriva se recorta a un máximo de 6 studs y los vecinos quedan a ≥ 22 | `LiveObstacles.Drift.maxAmp`, `Hop.centerMargin/clearOther` (auditoría) |
| P-100 | Carretes que no atraviesan | Carriles libres de estructuras; el carrete se da la vuelta ante un obstáculo sólido; golpe a jugadores 10 | `Spools.playerKnock` |
| P-101 | Juego parado | Con el juego parado no derivan ni saltan; al coserse, si alguien pisa el sitio, esperan 0,3 s (hasta 3 veces) | `Hop.sewWait/sewRetries` (jugador automático) |
| P-102 | Placas que se alejan | Cada salto de placa, a ≥ 24 studs del sitio anterior | `Pads.minMove` |
| P-103 | Goles en las canchas grandes | Balón caliente ×1,25/×1,5, patada al balón suelto ×1,06/×1,12, bots que tiran desde ×1,1/×1,2 y 3 a por el balón en la Gigante: ~3 goles por partido en las dos | `PlaySizes.*` |
| P-104 | Interfaz de tela | La interfaz neón de U-08 pasa a fieltro, lona y pespuntes; marcador y presentación con el tono oscuro de cada equipo (contraste AA) | `preview/template.html` |
| P-105 | Público ligero | La densidad del público no crece con la cancha; en móviles, más espaciado (QA-51) | `05i_u09fx.js` |

Efecto medido (simtest, 12 partidos por cancha): el balón recorre unos 2.300–2.500 studs por minuto, hay ~30 cambios de posesión
por partido y menos de un jugador de media a menos de 12 studs del balón (nadie se amontona). Tras P-103, unos 3 goles por partido en las dos canchas (antes ~8 en la escala 2, con todos más amontonados).

## 15. Decisiones de U-13: pantalla limpia en partido (pendientes de validar)

Petición del propietario (1-12-2026): «Al jugar salen muchos avisos en la pantalla, diálogos, etc. Elimina eso, solo deja cuando
vaya a aparecer algún evento, o cuando se anota gol, pero trata de mantener limpia esa parte».

| ID | Decisión | Valor | Config |
|---|---|---|---|
| P-106 | Pantalla limpia por defecto | En partido solo salen: aviso y cartel de los eventos del campo, del balón que cambia, de los retos y de los artefactos; el gol (y el trapogol); gol de oro, descanso y final; tus faltas y las expulsiones; el aviso de que un bot juega por ti | `UI.CleanHud` |
| P-107 | Lo que se quita | Avisos de jugada («Tiro 80 %», pases, habilidades, aturdido…), carteles de momentos (paradón, robo…), guía de la primera partida (sigue en ❓), pistas de teclas, subtítulos de los comentaristas (se siguen oyendo), cuenta atrás del saque y «¡Ya!» (se oyen el pito y los tics), «Recta final» (cambia la música) | — |
| P-108 | Se puede volver a todos los avisos | Ajustes → Accesibilidad → «Pantalla limpia» | preferencia `cleanHud` |

## 16. Decisiones de U-14: Biblia «Master Visual & 4D Production», lote 1 (pendientes de validar)

Encargo del propietario (1-12-2026): integrar el arte de la Biblia 4D en el juego existente, empezando por M-00 y M-01,
Tomate y Cielo, balón clásico y Playa. Sin Roblox Studio, sin Blender y sin el paquete de arte en la sesión: se entregan
los cambios locales, las pruebas disponibles y el procedimiento de la operación pendiente (`docs/arte/IMPORTAR_EN_STUDIO.md`).

| ID | Decisión | Valor | Dónde |
|---|---|---|---|
| P-109 | Un único resolvedor de apariencia | El mismo para partido, Vestidor y menú: molde, versión de partido o de serie, accesorios, dorsal y fuente del cuerpo | `Logic/AppearanceRules` |
| P-110 | Un único cuerpo por actor | Malla importada si su plantilla existe en `ReplicatedStorage/TB_Assets/Moldes`; si no, maqueta procedural. Nunca las dos | `CosmeticRenderer.buildMold` |
| P-111 | Interruptor apagado = juego idéntico | Con `moldes_activos` apagado el servidor replica `Mold = ""` y el cliente sigue el camino clásico sin cambios | `Cosmetics.moldsOn`, `AppearanceRules.isLegacy` |
| P-112 | Sin IDs inventados | El registro de activos guarda equivalencias y nombres de plantilla; `Imported` se rellena solo tras importar en Studio | `Shared/AssetRegistry` |
| P-113 | Primer lote con segmentos rígidos | Cada pieza se suelda a su parte del rig (nombre, alias o cercanía en reposo); pliegues pendientes anotados | `MeshBinder`, `AppearanceRules.PendingFolds` |
| P-114 | La palma visible va al agarre físico | Las piezas de cada mano se trasladan al centro de la mano del rig; `ATT_Muneca` (muñeca del paquete) se mide aparte | `AppearanceRules.palmCorrection`, `gripGap` |
| P-115 | Molde fuera del catálogo | Campo `cosmetics.mold` y petición `equipMold` (contrato R-07); no toca inventarios ni precios (C-37) | `PlayerSchema`, `Meta/Cosmetics` |
| P-116 | Dorsal | Atributo `Number` del actor (por ahora derivado de su id); etiqueta dorsal en la maqueta y sobre la malla | `Physics/Actors`, `MoldKit` |
| P-117 | Equivalencias y candidatos | P-xx ↔ M-xx, EL-xx ↔ VR-xx, B-xx ↔ BL-xx; Dragón Élite y Galáctico como candidatos (C-35, C-36) | `Shared/AssetRegistry` |
| P-118 | Ojo de estrella de Remiendo | Parche de fieltro de la Biblia 4D (C-34) | `MoldKit.paintFace`, `05j_moldes.js` |

## 17. Decisiones de U-15: dinámicas con ritmo y energía más larga (pendientes de validar)

Petición del propietario (1-12-2026): «Haz que los efectos y dinámicas que hay durante el juego tengan ese nivel de aleatorio
bien estructurado para que no cambie cada 5 segundos, que tarde un poco más en cambiar las dinámicas del juego. También quiero
que las barritas de energía que tienen los jugadores duren un 50 % más».

| ID | Decisión | Valor | Config |
|---|---|---|---|
| P-119 | Director de dinámicas | Evento del campo, balón que cambia, reto de la cancha y artefacto van de una en una; la primera a los 25 s y después 28–38 s de calma tras terminar cada una (≈ 7 por partido, una cada ~50 s; antes coincidían varias y algo cambiaba cada pocos segundos) | `Arcade.Director` |
| P-120 | Aleatorio con bolsa | Cada tipo sale una vez antes de repetir y nunca dos seguidas iguales; dentro de cada tipo (qué evento, qué cambio del balón, qué reto, qué artefacto) también | `ArcadeRules.bagNext` |
| P-121 | Obstáculos por turnos | Salta una pareja de obstáculos cada 22–30 s y una de placas cada 32–44 s (antes cada pareja por su cuenta cada 10–20 s); nunca mientras se avisa de una dinámica | `LiveObstacles.Hop.every`, `Pads.every`, `Director.HopHold` |
| P-122 | Artefactos donde se juega | Como salen menos veces, aparecen a ≤ 34 studs del balón y duran 20 s | `Artifacts.NearBall`, `Life` |
| P-123 | Energía un 50 % más larga | Todo gasto ÷ 1,5: sprint continuo de 7,5 s (antes 5 s), manos y placajes; la barra (100) y la recuperación no cambian. Vale en Roblox y en la vista previa | `Body.Stamina` |
| P-124 | Peligros de estadio intactos | Las acciones con hora fija de cada estadio (§3.23) siguen igual: son la identidad del estadio | — |

## 18. Decisiones de U-16: disparos altos, peligros de cada estadio y ritmo medido (pendientes de validar)

Petición del propietario (1-12-2026): los tiros fuertes y altos pegaban en la barrera invisible de arriba y acababan en gol
(«que haya como unas bandas de goma»); diseños más vivos y efectos más llamativos; dos o tres cosas nuevas **propias de cada
estadio**, «muy estructurado»; y un estudio con agentes por especialidad (visual, jugabilidad, controles, estadística del
aleatorio y un jugador de prueba). Plan y reparto: `docs/estudio/PLAN_ESTUDIO.md`.

| ID | Decisión | Valor | Config / dónde |
|---|---|---|---|
| P-125 | Techo y pared sobre el larguero, de goma | El balón que llega al techo (40) o a la pared del fondo por encima del larguero rebota y vuelve al campo; ya no cae dentro de la portería | `Arcade.BallFeel.Rubber`, `ArcadeRules.ceilingBounce/bandBounce`, `ArenaBuilder` (`BandaGoma`) |
| P-126 | Gol solo sin rebote previo arriba | Un balón que ha tocado el techo o la banda no puede ser gol hasta que toque el suelo o a un jugador | `Match:checkGoal` (`ball.upperTouch`) |
| P-127 | Larguero cilíndrico | El balón rebota en el larguero según dónde le da (antes se colaba por debajo) | `Rubber.crossbarRestitution`, `ArcadeRules.crossbarBounce` |
| P-128 | Supertiro raso | El Supertiro sale con menos elevación para que siga pudiendo ser gol con el techo de goma | `Arcade.Abilities.Supertiro.pitchMult` = 0,45 |
| P-129 | Dos peligros propios por estadio | Biblioteca de seis (ola, fauna, rayos, meteoros, cañones, láser) con la piel de cada estadio; simétricos, anunciados ≥ 2 s, moderados y neutrales con la portería (D-40) | `Arcade.StadiumHazards`, `ArcadeRules.hazard*`, `preview/src/04f_peligros.js`, `docs/estudio/JUGABILIDAD_peligros.md` |
| P-130 | Cañones que cambian de sitio | Las parejas de cañones de banda saltan a sitios nuevos, siempre en espejo y fuera de las áreas | `Arcade.FieldFeatures.Cannons.Hop`, `ArcadeRules.cannonPick` |
| P-131 | El director lleva toda la agenda | Los peligros de estadio son un turno más («Estadio»); inicio tranquilo, calma tras cada dinámica y nunca más de dos cosas a la vez | `Arcade.Director` (`SecondHalfQuiet`, `HazardGap`, `MinGap`, `HazardWeight`) |
| P-132 | Ritmo medido, no estimado | De 7,2 a 3,4 interrupciones aleatorias por minuto y del 50 % al 61 % de juego limpio (128 partidos por configuración); el azar decide el 1,5 % de los goles | `preview/tools/ritmo.js`, `docs/estudio/ESTADISTICA_ritmo.md` |
| P-133 | Solo en la vista previa | Los peligros por turno y el director no tienen aún sistema de servidor en Roblox; las bandas de goma y el Supertiro sí están en los dos motores | pendiente |
| P-134 | Efectos y controles revisados por especialidad | Efectos más vivos (rayos ramificados, lava con corteza, setas, rocas, cañones y bandas de goma) y una piel por peligro y estadio, dentro de +20 000 triángulos en el peor momento; controles probados con entradas reales (82 comprobaciones): 9 fallos arreglados, entre ellos la cámara lateral girada 90° y las cargas que se quedaban colgadas al pausar o perder el foco | `05i_u09fx.js`, `05o_peligros_fx.js`, `06_ui.js`, `preview/tools/controltest.js`, `docs/estudio/VISUAL_efectos.md`, `QA_controles.md` |

## 19. Decisiones de U-17: integración de estadios (Playa, Nieve y Tejado) (pendientes de validar)

Encargo del propietario (1-12-2026) con el documento «TRAPOBALL · Estadios: modelado y producción» (22 pp.). En la sesión no
había Roblox Studio, ni Blender, ni el directorio `ESTADIOS_TRAPOBALL` (GLB, escenas, `mediciones.json`, `anclajes.json`): se
entrega el adaptador completo, las pruebas disponibles, el manifiesto con lo pendiente a la vista y el paso manual que falta
(`docs/estadios/IMPORTAR_ESTADIOS.md`). Informe: `docs/estadios/INFORME_U17.md`.

| ID | Decisión | Valor | Config / dónde |
|---|---|---|---|
| P-135 | La piel es solo presentación y vive en el cliente | Una por arena, la del partido del jugador, en `Estadio > Deco > Piel`; la física, los agarres, las redes, el plano de gol y las colchonetas siguen siendo los del constructor | `Arena/SkinMount`, `Arena/SkinController`, `Arena/StadiumPresenter` |
| P-136 | Interruptor apagado = estadio clásico | `pieles_estadio` nace apagado; apagado no se monta nada ni se dibuja el ambiente | `LiveOps.Switches.pieles_estadio` |
| P-137 | Cinco capas, una operación cada una | Campo se estira (la tela se repite), Metas se recolocan sin cambiar de tamaño, Gradas se repiten por sectores, Telón se aleja, Animados siguen a su punto | `StadiumSkins.Layers`, `StadiumSkin.place` |
| P-138 | Duplicados visibles: solo cambia la presentación, y solo si la piel cubre la pieza | La pieza nativa se oculta en ese cliente (`LocalTransparencyModifier`) solo si una pieza de su capa la cubre de verdad (si no, se queda a la vista y se anota `sin_cobertura`), y se restaura al desmontar; líneas, círculo, colchonetas, límites, suelos y marcadores de peligro no se ocultan nunca | `StadiumSkins.HideNative`, `KeepNative`, `Signature`, `SkinMount.considerNative` |
| P-139 | Una plantilla fuera de medida no se monta | El tapiz debe medir 112 × 64 centrado en el pivote (± 0,5), con su cara superior a cota cero, y la plantilla no puede traer muchas más mallas que el GLB móvil (sería el «Alta»); si no, queda el estadio nativo y el motivo escrito | `StadiumSkins.FitTolerance`, `TopRange`, `MeshSlack`, `SkinMount.check` |
| P-140 | Presupuesto contado tras repetir | 45 000 triángulos; sin el reparto por capas de `mediciones.json`, repetir da una cota superior que **no** se da por buena | `StadiumSkins.TriangleBudget`, `StadiumSkin.budget` |
| P-141 | El ambiente es función de la hora del servidor | El aviso lleva su hora (`at`) y queda en atributos de la arena; la pose sale de (marcas de tiempo, ahora): sin tweens que cancelar, igual para quien entra tarde, y un aviso sin disparo caduca solo (0,6 s + 0,5 s de salida) | `Match.stepHazards`, `StadiumSkin.phase`, `Presentation.ExpireGrace/FadeOut` |
| P-142 | Tiempos del documento | Ola: cresta de 0,56 studs, máximo a 0,5 s, asentada a 1,5 s. Fuelle: 78 % en el aviso, 109 % en 0,125 s. Banderín: +6,3° / −5,2° en 2 s | `StadiumSkins.Presentation` |
| P-143 | Movimiento reducido y calidad baja | Sin movimiento la señal se lee por contraste: franja oscura fija (#1F4E5A, ≥ 3:1 sobre la arena) y boquilla encendida. Solo la calidad «Baja» elegida por el jugador deja fuera el telón, las partículas y el movimiento de los banderines («Automática» en móvil no recorta) | `Presentation.Static`, `LowQualitySkip` |
| P-144 | Con piel y sin ella | Si la piel no trae la ola o los fuelles, el cliente dibuja su maqueta con el mismo nombre de nodo; el cañón nativo solo se oculta a la vista | `SkinMount.standIns`, `HideForNode` |
| P-145 | Ni aviso sin disparo ni disparo sin aviso | Con la ola apagada no se avisa (antes sonaba un aviso que no llegaba a nada) y, si el aviso se suprimió, el disparo de ese ciclo se salta aunque el interruptor se encienda entre medias (D-40) | `StadiumDefinition.gate`, `Match.stepHazards` |
| P-146 | Nieve: el saque se lee sobre el hielo | Círculo y línea de medio campo dibujados encima del disco y aro fino #557799 en su borde | `StadiumSkins.Lift`, `IceRim`, `ArenaBuilder` |
| P-147 | La piel no invade al estadio vecino | Una pieza que, ya colocada, llegue a menos de 10 studs de la mitad de la separación entre estadios (420) no se monta. Con esa separación no cabe una cancha Gigante: si Roblox agranda el campo, la separación debe crecer antes | `Field.ArenaSpacing`, `StadiumSkins.NeighbourMargin` |
| P-148 | Los dos motores no juegan a la misma escala | Roblox construye el campo base de 112 × 64 (`Field.PlayScale` no lo lee nadie); la vista previa juega a 336 × 192 o 448 × 256. El adaptador sirve para cualquier tamaño (lee `FieldLength`/`FieldWidth` de la arena), pero agrandar el campo de Roblox es una decisión de juego que no se toma en este encargo | `ArenaBuilder`, `Field.PlaySizes` |
| P-149 | Registro sin IDs | Plantillas `<Sede>_Movil` con lo pendiente escrito; los nombres de archivo de Nieve y Tejado no aparecen en el documento y se ponen por analogía con el de Playa | `Shared/AssetRegistry`, `docs/estadios/manifiesto.json` |
| P-150 | Arreglo | El HUD y el audio comparaban `"ola"` con `"Ola"`: la ola salía siempre con el texto y el sonido del cañón | `HUD`, `AudioController` |
| P-151 | Interruptores forzables solo en Studio | Un atributo booleano `TB_Switch_<nombre>` en `Workspace` manda sobre el almacén únicamente dentro de Studio: sirve para probar una función apagada en una copia sin tocar el almacén de producción | `LiveOps.StudioOverridePrefix`, `Meta/LiveOps` |
| P-152 | Cada nodo, con su sitio | Una ola por banda y un fuelle por cañón; el que falte lleva maqueta y se anota; el cañón nativo solo se oculta si su fuelle existe; la ola conserva su distancia a la línea de banda y se repite por sectores | `StadiumSkins.NodeSides`, `NodeNative`, `StadiumSkin.placeNode`, `SkinMount.standIns` |
| P-153 | El disparo arranca de la pose que había | Un disparo que llega tarde o tras un aviso corto no da saltos; tras una parada del reloj (gol, falta) el servidor repite el aviso pendiente con lo que falta de verdad | `StadiumSkin.onFire`, `StadiumDefinition.pendingWarn`, `Presentation.ResumeGap` |
| P-154 | La maqueta de la ola sigue la lámina | Franja de aviso en el suelo de la banda y cordón de la cresta sobre la pared del perímetro (el borde del campo no se mueve) | `SkinMount.standIns` |
| P-155 | El presentador se prueba | El estado (qué arena, qué pose, qué falló) vive en un controlador sin servicios, probado en Lune; el presentador solo conecta eventos. Si montar falla, queda el estadio nativo y no se reintenta | `Arena/SkinController` |
| P-156 | Triángulos declarados, no medidos | El motor no deja contar triángulos a un script: el atributo se llama `TriangulosDeclarados` y lo que se comprueba de verdad es el número de mallas de la plantilla | `StadiumSkin.meshLimit`, `SkinController` |

Auditoría independiente del lado de Roblox (2 bloqueantes, 13 importantes y 8 menores, todos corregidos o anotados como
pendientes del paso manual): resumen en `docs/estadios/INFORME_U17.md` §7.

Auditoría independiente de la vista previa (U-16 B y U-17) y partidos del jugador automático: decisiones que salen de ella
(detalle y medidas en `docs/estadios/VISTA_PREVIA_U17.md` §8).

| Nº | Decisión | Detalle | Config |
|---|---|---|---|
| P-157 | Sin aviso no hay disparo, también en la vista previa | El reloj de la ola y de los cañones de la vista previa usa el tiempo de la simulación, que sigue corriendo en un gol o una falta. Si la parada se come la ventana del aviso, al reanudar no se avisa con menos de `MinWarning` y ese ciclo no dispara (como el servidor, que se salta los disparos perdidos). Un aviso dado antes de la parada sí dispara al reanudar: la vista lo mantiene a la vista toda la parada. Antes: 6–9 % de los disparos sin aviso o con uno de hasta 0,02 s; ahora 0 | `Stadiums.MinWarning` |
| P-158 | De uno en uno también con los peligros de U-16 | Un peligro de U-16 (6–15 s) no empieza si en todo su tramo, más el aviso del peligro con hora fija y `HazardGap`, cae un disparo del §3.23. Antes coincidían 16 veces en 24 partidos; ahora 0 | `Arcade.Director.HazardGap` |
| P-159 | Saltos de obstáculos también en partidos cortos | `Hops.first`, `Hops.finalQuiet` y `SecondHalfQuiet` (para los saltos) están medidos para mitades de `Match.HalfDuration`; con mitades más cortas se escalan con la mitad. Con mitades de 60 s el jugador automático vio 0 saltos en 4 partidos; ahora salen 0,8–2,1 por partido | `Arcade.Director.Hops` |
| P-160 | La franja de la ola, oscura en modo ligero | En la vista previa el modo ligero se enciende en toda pantalla táctil y allí la espuma no se mueve: la menta aclarada daba 1,1–1,5 : 1 sobre la arena. En modo ligero la franja usa el color de `Presentation.Static` (≥ 3 : 1) y la cresta sí sube. El texto del aviso sale aunque la pantalla limpia esté puesta y suena la bocina (ola) o el silbido (cañones) que pide el §3.23 | `StadiumSkins.Presentation.Static` |
| P-161 | La franja sin movimiento dura lo que empuja la ola | `Static.hold` pasa de 0,6 a 1,2 s (la `duration` de la ola): antes la franja se apagaba con la ola aún empujando | `StadiumSkins.Presentation.Static.hold` |
| P-162 | Telón lejano siempre en la vista previa | `LowQualitySkip` solo recorta con la calidad «Baja» elegida a mano (P-143); la vista previa no tiene ese ajuste, así que el telón (192–668 triángulos, con el segundo plano de montañas de Nieve) se dibuja siempre | `StadiumSkins.LowQualitySkip` |
| P-163 | Nada rojo y crema en el campo que no sea de Tomate | Torres y flotador de Playa en mar y sol (el coral #B95346 quedaba a ΔE 16 de Tomate oscuro); ribete de los estandartes de Playa en sol; cañones de banda en verde fieltro y crudo; bandas de goma en amarillo botón y tinta. `colores_sedes.py` mide ahora también las piezas firma y las comunes del campo (umbral ΔE 20) | `UI.Brand` |
