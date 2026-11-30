# Impacto del Volumen III en el código (prompt 20, DOC 10 §10.6)

Config **3.0.0**. Pruebas: `tests/specs/vol3.spec.luau` (81 nuevas; 279 en total). Comprobación de publicación:
`scripts/check_release.luau`.

| Parte del Vol. III | Qué cambia | Módulos | Pruebas | Prompt |
|---|---|---|---|---|
| E · Fe de erratas E-16…E-18 | 16 combinaciones; debilidad del Corredor; Toalla de Rayas Marineras (nivel 11) y Edredón a la T3 | `HandMatrix`, `Strings`, `CatalogDefinitions`, `ArtKit` | vol3 «Fe de erratas», meta (23 novedades del pase) | 20 |
| DOC 03 §3.16–3.18 · Personajes | Hoja de modelo y anclajes; rayas, lunares, contorno de alta legibilidad; reacciones automáticas de la cara | `Config.ModelSheet/Kits/Expressions`, `Logic/ExpressionRules`, `CosmeticRenderer` | vol3 «Reacciones automáticas», «Marca, atlas…» | 22 |
| §3.19–3.20 · Don Relleno y cabina | Subtítulo de Rombo #9CC3F0; plano de cabina de 2 s en el tutorial | `Config.Commentary.SubtitleColors`, `CommentaryLines.Speakers`, `Tutorial` | match_flow (colores) | 22 |
| §3.22 · Vestuario | Patio de 34 × 56 con las 9 zonas | `Meta/Lobby`, `Meta/TrainingYard` | — (Studio) | 21 |
| §3.23 · Estadios como datos | Coordenadas de Playa, Nieve y Tejado; ola 14 u / balón 6 u; hielo al 25 %; cañones A y B con trayectoria fija; prueba de simetría | `Config.Stadiums`, `Logic/StadiumDefinition`, `ArenaBuilder`, `Match.stepHazards` | vol3 «Estadios como datos» (US-62) | 20, 19 |
| §3.24–3.25 · Paletas e iconos | Colores de rareza oficiales (D-60); tamaños de icono | `Catalog.RarityColors`, `Config.UIKit` | vol3 | 22 |
| DOC 05 §5.13–5.15 · Interfaz | Kit (táctil 44, foco 3 px), movimiento con «reducir movimiento» | `Config.UIKit`, `Logic/FeedbackRules.uiMotion`, `CameraController` | vol3 | 22 |
| §5.16 · Avisos N-01…N-24 | Catálogo en ES/EN/PT, uno a la vez | `Config.Notices`, `Strings`, `Logic/NoticeQueue`, `Requests.notice`, `HUD`, `UIRoot.toastQueued` | vol3 «Avisos» (US-58) | 22 |
| §5.17 · Localización | Glosario EN/PT (D-44) | `docs/BIBLIA_TRAPOBALL_Vol3.md` | `check_release` (3 idiomas) | 20 |
| §5.18 · Tutorial T-01…T-12 | Guion, ayudas, inactividad, «Ya sé jugar», partido de 3 min, gol en propia | `Config.Tutorial.Script`, `Logic/TutorialScript`, `Match/Tutorial`, `Bots` | vol3 «Tutorial» (US-56) | 22 |
| DOC 01 §1.10 · Desbloqueo | Tienda y pase tras 3 partidos; un anuncio por pantalla | `Config.Unlocks`, `Logic/UnlockRules`, `Rewards.announceUnlock`, `Shop.buy`, `Menu` | vol3 «Desbloqueo» (US-57) | 22 |
| DOC 02 §2.19–2.20 · Técnicas | Condiciones exactas, 1 cuenta cada 10 s, solo Casual/Ranked/torneos | `Logic/TechniqueDetector`, `Physics/Techniques`, `Rewards`, `MatchService` | vol3 «Técnicas» (US-52) | 21 |
| DOC 04 §4.17 · Patio de Entreno | 9 ejercicios, medallas, cola de 3, «Graduado del Patio» | `Config.TrainingYard`, `Logic/TrainingYardLogic`, `Meta/TrainingYard`, `PlayerSchema.yard` | vol3 «Patio» (US-51) | 21 |
| DOC 02 §2.21–2.24 · Sensación de juego | Realce local, tabla de 21 eventos, VB-01…VB-06, V-01…V-16 con presupuesto de 300 | `Config.Feedback`, `Logic/FeedbackRules`, `Match/FeedbackRelay`, `Feedback/FeedbackDirector`, `CameraController`, `RagdollVisual.pulse` | vol3 «Sensación» (US-53, US-54, QA-05 ampliada) | 22 |
| §2.25 · Biblia de animación | A-01…A-40 por capas, mezclas y marcas sincronizadas con el servidor (`Act`/`ActAt`) | `Config.Animation`, `Logic/AnimationRules`, `RagdollVisual/GameplayAnimations`, `RagdollVisual` | vol3 «Biblia de animación» (US-55) | 22 |
| DOC 13 · Marca y lanzamiento | Plataforma, logotipo, icono, miniaturas, página ES/EN/PT, tráiler, plan | `Content/Brand` | vol3 «Marca»; `check_release` | — |
| DOC 14 · Operación en vivo | Interruptores (60 s, valor seguro), alertas, publicación, incidentes | `Config.LiveOps`, `Logic/LiveSwitches`, `Logic/AlertRules`, `Meta/LiveOps`, `Meta/Alerts`, `scripts/check_release.luau`, `docs/RUNBOOK.md`, `docs/ALERTAS.md`, `docs/API_NOTES.md` | vol3 «Operación» (US-59…US-61) | 23 |
| DOC 08 §8.8 · Kit de pruebas | Guion de moderación, hoja de observación y cuestionario | `docs/BIBLIA_TRAPOBALL_Vol3.md` | — | — |
| Petición del propietario | Porterías 40 × 42 (U-01) con área de 52 y techo de 60 (U-02) | `Config.Field` | vol3 «Porterías» | — |

## Lo que no se puede verificar aquí

- Sensación física, vibración real y animaciones en Studio y en móvil (US-53…US-55).
- Que el tutorial termine en 5:00 ± 0:20 en 10 pruebas seguidas con bots: la duración prevista por datos es 4:55
  (`TutorialScript.plannedEnd`), pero la prueba de aceptación se hace en Studio.
- Que apagar la tienda deje de ofrecer compras en < 90 s: probado con la lógica (lectura cada 60 s); falta en un
  servidor real con el DataStore.
- Las API marcadas en `docs/API_NOTES.md`.
