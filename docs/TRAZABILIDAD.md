# Trazabilidad · De la Biblia de Diseño (Vol. I) al código

Cada sección del documento y el lugar donde vive en el proyecto.

## DOC 01 — Master GDD
| Sección | Implementación |
|---|---|
| 1.1 Público sin chat | `UI/UIRoot.luau` (chat desactivado), `TextChatService` sin canales, gestos en `MatchScreens.luau` |
| 1.2 Pilares y filtro de rechazo | Pilar 5 «Expresión sin ventaja»: `CosmeticRules` + QA-05; sin mascotas, huevos ni azar de pago |
| 1.4 Diferenciación A + C (+ B mínima) | A: balón llevado con las manos, sin chutes (`Grab`, `Ball`); C: Blandito con dueño (`CosmeticRenderer`, clubes); B: elementos deterministas (`ArenaBuilder`, `Match` peligros) |

## DOC 02 — Jugabilidad y física
| Sección | Implementación |
|---|---|
| 2.1 Movimiento y diagrama de estados | `Shared/Logic/BodyStates.luau`, `Physics/Body.luau` (inercia, levantarse, resistencia) |
| 2.2 Dos manos y matriz | `Shared/Logic/HandMatrix.luau`, `Shared/Logic/GrabValidator.luau`, `Physics/Grab.luau` |
| 2.3 Placajes | `Shared/Logic/TackleRules.luau`, `Physics/Tackle.luau` |
| 2.4 Catapulta, cadena y muralla | `Shared/Logic/CatapultLogic.luau`, `Physics/Catapult.luau`, `Shared/Logic/ChainLogic.luau`, `Physics/Chain.luau` |
| 2.5 Balón | `Physics/Ball.luau`, `Util/Geometry.ballFullyCrossed` |
| 2.6 Personaje físico (R15, capas) | `Shared/BlanditoRig.luau` (capa 1), `RagdollVisual` (capa 2), `CosmeticRenderer` (capa 3) |
| 2.7 Parámetros de prototipo | `Shared/Config.luau` (versionada, solo lectura) |
| 2.8 Jugadas emergentes | Surgen del sistema: catapulta sobre la muralla, rescate en cadena, tortuga, placaje doble, proyectil soltado antes, látigo, portero colgado del larguero (larguero agarrable), pase de mano a mano, catapulta con rebote, robo con una mano, escalón humano, arrastrar al caído, pase con el cañón de aire… |

## DOC 03 — Mundo y arte
| Elemento | Implementación |
|---|---|
| Blanditos (silueta, torso y manoplas del equipo, rayas A / lunares B) | `CosmeticRenderer.luau`, `ArtKit.luau` |
| Don Relleno (ojo de botón distinto, silbato) | `Tutorial.buildDonRelleno`, subtítulos en `MatchScreens.luau`, consejo en `Scoring.adviceFor` |
| Calcetines Rayas y Rombo | `Content/CommentaryLines.luau` (ES/EN/PT), `Logic/CommentaryDirector.luau` |
| Estadios Playa / Nieve / Tejado | `Match/ArenaBuilder.luau` (módulo 60×36 + piel), peligros en `Match.luau` |
| Confeti de tela, nunca sangre | `CosmeticRenderer.burst` |

## DOC 04 — Competición y social
| Sección | Implementación |
|---|---|
| 4.1 Posiciones | `Match.luau` (elección en la presentación, rotación en el descanso), `Catapult` (Muelle +20 %), `Grab` (solo el Ancla abraza en su área) |
| 4.2 Reglamento | `Logic/MatchClock.luau`, `Logic/FoulRules.luau`, `Match.luau` |
| 4.3 Estrategias dominantes | Muralla 4 s, sujeción ≤ 2 s, área 3 s, Trapogol ≤ 15 m, caído sin colisión con el balón tras 1 s |
| 4.4 Ritmo | `Match.luau` + `HUD.luau` (minuto de oro), `Replay.luau` (10 s), resultados ≤ 25 s y revancha |
| 4.5 Clubes y liga | `Meta/Club.luau`, `Logic/EmblemRules.luau`, `Logic/LeagueLogic.luau`, `Meta/League.luau`, `Meta/Matchmaking.luau` |
| 4.6 Maestría | `Logic/MasteryLogic.luau`, `Meta/Rewards.luau` |
| 4.7 Bots y gestos | `Match/Bots.luau`, rueda de gestos en `MatchScreens.luau` |

## DOC 05 — UI/UX, controles, cámara y audio
| Elemento | Implementación |
|---|---|
| Tabla de controles PC/móvil/mando | `Input/InputController.luau`, `Input/MobileControls.luau` |
| Cámara | `Camera/CameraController.luau` |
| Accesibilidad | `MetaScreens.ajustes`, `UIRoot.applyScale`, `CosmeticRenderer` (alta legibilidad), `AudioController.cue` |
| 5.4 Primeros cinco minutos | `Match/Tutorial.luau` + `MatchScreens` |
| Pantallas | `HUD.luau`, `Menu.luau`, `MatchScreens.luau` (presentación, resultados), `Vestidor.luau` |
| Audio | `Audio/AudioController.luau` |

## DOC 06 — Diseño técnico
| Sección | Implementación |
|---|---|
| 6.1 Autoridad (prueba A/B/C) | `Config.Net.AuthorityOption`, `Physics/Ownership.luau`, `Physics/Simulation.luau` |
| 6.2 Arquitectura y diagramas | Cliente: Input → intenciones; servidor: `Simulation` → Body/Grab/Ball → Rules → Score; persistentes en `Meta/` |
| 6.3 Contratos | Ver `docs/QA.md` |
| 6.4 Rendimiento | Ragdoll ligero, presupuesto de partículas, telemetría `server_hb` |
| 6.5 Persistencia y seguridad | `Logic/PlayerSchema.luau`, `Meta/PlayerData.luau` (UpdateAsync + bloqueo de sesión), `Meta/Shop.luau` (ProcessReceipt idempotente), `Intents.luau` (30 Hz), abandonos |

## DOC 07 — Economía y live ops
`Meta/Shop.luau`, `Logic/ShopRotation.luau`, `Logic/Progression.passTrack`, `Logic/AdsPolicy.luau`, `Meta/LiveOps.luau`.

## DOC 08 — Validación, analítica y QA
`Meta/Telemetry.luau` (todos los eventos), `tests/` (QA-01…QA-06).

## DOC 09 — Producción
Alertas técnicas en telemetría (heartbeat < 59, correcciones por minuto). Calendario fuera del código.

## DOC 10 — Handoff
Estructura exacta (`ServerScriptService/{Match, Physics, Meta}`, `ReplicatedStorage/Shared/{Config, Types, CatalogDefinitions}`,
`StarterPlayerScripts/{Input, Camera, UI, RagdollVisual, CosmeticRenderer, Audio}`); Lobby y Partido como lugares separados
(`lobby.project.json`, `match.project.json`) más un lugar único para Studio (`default.project.json`).
Verificada automáticamente con `scripts/inspect_place.luau`.

## DOC 11 — Decisiones
`docs/DOC11_PENDIENTES.md`.

## DOC 12 — Identidad, personalización y colección
| Sección | Implementación |
|---|---|
| 12.2 Ranuras y reglas en partido | `Logic/CosmeticRules.luau`, `CosmeticRenderer.luau` |
| 12.3 Progresión estética | `Logic/Progression.luau`, `Meta/Rewards.luau` |
| 12.4 Rarezas | `CatalogDefinitions.RarityMeaning` |
| 12.5 Tienda | `Logic/ShopRotation.luau`, `MetaScreens.tienda` |
| 12.6–12.9 Perfil, colección, clubes, vestidor, temporada | `PlayerData.profileCard`, `Vestidor.luau`, `Club.luau`, pase |
| 12.10 Catálogo inicial | `CatalogDefinitions.luau` (filas idénticas a las tablas) + `ArtKit.luau` + `Animations.luau` |
| 12.12 Arquitectura del inventario | `{itemId, slot, rarity, assetRefs, animDuration, acquisition, exclusivity, season}` |
| 12.13 Reglas | QA-05 automatizado |

---

# Volumen II · Trazabilidad de las ampliaciones

La Fe de erratas E-01…E-15 y las decisiones D-13…D-42 están en `docs/DECISION_LOG.md`; el resumen por
documento, en `docs/VOL2_IMPACTO.md`.

| Sección del Vol. II | Implementación |
|---|---|
| §0.2 Todo en Config / PH-01…PH-77 | `Shared/Config.luau` (v2.0.0, `Config.PH` + `Config.ph(id)`), `scripts/check_config.luau` |
| DOC 01 §1.9 Vestuario (D-34) | `Meta/Lobby.luau` (sala, patio, taquillas, tablón, rincón de Don Relleno) |
| DOC 02 §2.9 Unidades (E-01) | `Config.Units` |
| DOC 02 §2.10 Cuerpo (E-02, D-18) | `Shared/BlanditoRig.luau`, `Config.Body`, `Config.BodyParts` |
| DOC 02 §2.11 Estados (11) y protección (D-19) | `Logic/BodyStates.luau`, `Physics/Body.luau`, `RagdollVisual/RagdollVisual.luau` |
| DOC 02 §2.12 Matriz de 16 filas (D-14, D-20) | `Logic/HandMatrix.luau`, `Logic/GrabValidator.luau`, `Physics/Grab.luau` |
| DOC 02 §2.13 Lanzar, pase y catapulta por alcance | `Physics/Throw.luau`, `Physics/Catapult.luau`, `Logic/CatapultLogic.luau` |
| DOC 02 §2.14 Cadena, muralla automática, látigo | `Logic/ChainLogic.luau`, `Physics/Chain.luau` |
| DOC 03 §3.5 Don Relleno | `Tutorial.buildDonRelleno`, `Scoring.adviceFor`, `Lobby.donAdvice` |
| DOC 03 §3.6–3.8 Rayas y Rombo (D-21, D-22, D-36) | `Content/CommentaryLines.luau` (C-001…C-120), `ClientState` + `Logic/CommentaryDirector.luau`, `AudioController.speak` |
| DOC 03 §3.9 Estadios (D-40) | `Config.Stadiums`, `Match/ArenaBuilder.luau`, peligros en `Match/Match.luau` |
| DOC 04 §4.8–4.9 Campo y reglamento de 18 reglas (D-16, D-17, D-23…D-25, D-41, D-42) | `Match/Match.luau`, `Logic/{FoulRules, MatchClock, MatchStateMachine, TackleRules}` |
| DOC 04 §4.10–4.11 Posiciones (E-09, D-15) | `Config.Positions`, `MatchmakingLogic.assignPositions`, propuesta del descanso en `Match` y HUD |
| DOC 04 §4.12 Liga y emparejamiento (D-29…D-31) | `Logic/{LeagueLogic, MatchmakingLogic}`, `Meta/{League, Matchmaking}` |
| DOC 04 §4.13 Torneos | `Logic/TournamentLogic.luau`, `Meta/Tournament.luau`, `MetaScreens.torneos` |
| DOC 04 §4.14 Clubes (D-32) | `Meta/Club.luau`, `MetaScreens.club` |
| DOC 04 §4.15 Bots (D-33) | `Logic/BotBrain.luau`, `Match/Bots.luau` |
| DOC 04 §4.16 Gestos y moderación | `Logic/ModerationLogic.luau`, `MatchService.gesture`, rueda en `MatchScreens` |
| DOC 05 §5.8 Controles (E-07, D-26) | `Input/InputController.luau`, `Input/MobileControls.luau` |
| DOC 05 §5.9 Cámara | `Camera/CameraController.luau` |
| DOC 05 §5.10 Ajustes | `Config.Settings`, `PlayerSchema.sanitizeSetting` (R-15), `MetaScreens.ajustes` |
| DOC 05 P-05…P-16 Pantallas | `UI/Screens/{HUD, MatchScreens, Menu, Vestidor, MetaScreens}` |
| DOC 05 §5.11–5.12 Audio | `Config.Audio`, `Audio/AudioController.luau` |
| DOC 06 §6.7 Contrato de red R-01…R-20, E-01…E-09 | `Config.Net`, `Meta/Requests.luau`, `Physics/Intents.luau` |
| DOC 06 §6.8 Perfil v1 y migración | `Logic/PlayerSchema.luau`, `Meta/PlayerData.luau` |
| DOC 06 §6.9 MemoryStore | `Meta/Matchmaking.luau`, `Meta/Tournament.luau`, `Meta/Club.luau` |
| DOC 06 §6.12 Repeticiones (D-35) | `RagdollVisual/Replay.luau`, `Scoring.playScore` |
| DOC 06 §6.13 Sanciones | `Config.Sanctions`, `MatchmakingLogic.registerAbandon`, `ModerationLogic` |
| DOC 07 §7.5 Retales (D-28) | `Config.Retales`, `Logic/EconomyLogic.luau`, `Meta/Shop.luau` |
| DOC 07 §7.6 Progresión (D-29) | `Logic/Progression.luau` |
| DOC 07 §7.7 Retos | `Logic/ChallengeLogic.luau`, `Meta/Rewards.luau`, `MetaScreens.retos` |
| DOC 07 §7.10–7.13 Tienda, precios reales (D-27, D-37) | `Meta/Shop.luau` (`shopPrices`), `EconomyLogic.bundleQuote` |
| DOC 07 §7.12 Pase (E-13, D-38) | `Config.Pass`, `Progression.passTrack/passClaimable`, `Catalog.PassT1` |
| DOC 08 §8.6 Analítica | `Meta/Telemetry.luau` |
| DOC 08 QA-01…QA-44 | `tests/specs/*`, `docs/QA.md` |
| DOC 12 §12.19 Conjuntos (E-11) y recuento (E-10) | `CatalogDefinitions.luau` |
