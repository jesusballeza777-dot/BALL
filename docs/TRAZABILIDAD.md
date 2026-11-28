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
