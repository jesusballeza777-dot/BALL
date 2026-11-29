# Volumen II · Impacto en el código

Qué cambió al integrar la *Biblia de Diseño Integral, Volumen II* (94 páginas, DOC 01–12 ampliados).
Regla de oro del Vol. II (§0.2): **todos los valores viven en `Shared/Config`**; el código no tiene números
mágicos de diseño. `scripts/check_config.luau` comprueba en cada build que toda ruta `Config.X.Y` existe.

## Resumen por documento

| DOC | Qué añade el Vol. II | Implementación |
|---|---|---|
| 01 | Vestuario de 24 con sala, patio de prácticas (dianas, carril de cadena, muñecos) y rincón de Don Relleno (D-34). | `Meta/Lobby.luau` (contadores `practice`, consejo `don_casi` / `don_patio`), `UIRoot` abre las pantallas desde los objetos |
| 02 | Cuerpo de 6 studs con 16 partes y 14 articulaciones, lastre bajo, 11 estados, matriz de 16 filas, catapulta por alcance (15–50, Muelle 55) y ángulo de cámara (25°–60°), cadena, muralla automática y látigo; PH-01…PH-77. | `BlanditoRig`, `Physics/{Body, Grab, Throw, Catapult, Chain, Tackle, Ball}`, `Logic/{BodyStates, HandMatrix, GrabValidator, CatapultLogic, ChainLogic, TackleRules}` |
| 03 | Don Relleno de 9 studs (pana, ojos negro y azul, gorra, chándal, silbato, parche «R»); Rayas y Rombo con 120 líneas (C-001…C-120) y diálogos; estadios simétricos y anunciados; colores de marca. | `Tutorial.buildDonRelleno`, `Content/CommentaryLines`, `CommentaryDirector` en el cliente, `ArenaBuilder`, `Config.UI.Brand` |
| 04 | Reglamento de 18 reglas (6 faltas, ventaja de 2 s, tiro libre al borde del área, permanencia en el área, desatascar, tiros 1v1 solo en Ranked y torneos), liga MMR Elo con PL y subdivisiones III/II/I, clubes con tipos y permisos, torneos, bots por utilidad (4 niveles). | `Match/Match.luau`, `Logic/{FoulRules, MatchClock, MatchStateMachine, LeagueLogic, MatchmakingLogic, TournamentLogic, BotBrain}`, `Meta/{League, Club, Tournament}`, `Match/Bots.luau` |
| 05 | Controles por plataforma (E-07), cámara §5.9, ajustes §5.10 completos con reasignación de teclas, pantallas P-01…P-16 (HUD P-06, resultados P-08, Vestidor P-09/P-10, liga P-11, perfil P-13, torneos P-14, tienda P-15/P-16), audio con buses y biblioteca S-01…S-15. | `Input/*`, `Camera/CameraController`, `UI/Screens/*`, `Audio/AudioController` |
| 06 | Contrato de red R-01…R-20 con límites por petición y E-01…E-09, esquema de perfil v1 y migración desde el Vol. I, claves de MemoryStore, repeticiones en el cliente y puntuación en el servidor, sanciones. | `Meta/Requests` (`register(name, fn, contrato)`), `Logic/PlayerSchema`, `Meta/{PlayerData, Matchmaking}`, `RagdollVisual/Replay` |
| 07 | Retales, curva de niveles, retos diarios acumulables, pase 40 × 600 XP, regla de conjuntos, precios en tiempo real, cuentas con restricciones. | `Logic/{EconomyLogic, ChallengeLogic, Progression}`, `Meta/{Shop, Rewards}`, `MetaScreens.tienda/pase/retos` |
| 08 | Catálogo de analítica §8.6 y QA-01…QA-44. | `Meta/Telemetry`, `tests/specs/*` |
| 12 | Recuento E-10, conjuntos E-11, 22 novedades del pase T1 (arte y animaciones), títulos e insignias. | `CatalogDefinitions`, `CosmeticRenderer/ArtKit`, `RagdollVisual/Animations` |

## Migración de datos

`PlayerSchema.migrate` convierte un perfil del Vol. I (monedero `wallet.retal`, liga por puntos) al esquema
v1 del Vol. II (`retales`, liga con MMR, subdivisión y PL, retos, pase, títulos, insignias, vitrina,
historial de 20 partidos y `commentaryHeard`) **sin perder progreso**. Probado en `vol2_meta.spec`.

## Calidad

- **197 pruebas automáticas** (`lune run tests/run.luau`): física y manos, reglamento, flujo de partido,
  comentaristas, emparejamiento con 500 tickets (QA-40), 200 partidos de bots simulados (QA-30), liga,
  economía, pase, torneos, moderación, arte (regla de 0,3 studs con el rig nuevo).
- `scripts/build.sh`: sintaxis, referencias entre módulos, rutas de Config, Selene (0 avisos), pruebas y
  los tres lugares con Rojo.
- La prueba del ajuste de PL encontró un error real (redondeo a −7 con un máximo de ±6) y quedó corregido.

## Lo que solo se puede comprobar en Roblox Studio o en dispositivos

QA-02 y QA-25/26 (red con 8 clientes a 150–300 ms), QA-07 (FPS en un móvil de 2022), QA-27/28 (móvil),
QA-29 (mando), QA-33 (1.000 mensajes por segundo: los límites R-01…R-20 están implementados), QA-36
(grupos que pierden a propósito: se registra en la telemetría), QA-41/42 (caídas de servidor y de
DataStore). Instrucciones en `docs/QA.md`.

## Producción (sin efecto en el código)

E-12 / D-39: calendario de 30 semanas con 4 personas hasta la semana 16, beta abierta en la semana 13.
E-15: corrección de una fuente. Ver el Vol. II, DOC 09.
