# U-18 · Llevar a Roblox todo lo trabajado en la vista previa

Encargo del propietario (9-12-2026): «quiero que Claude replique lo trabajado aquí pero en Roblox, al estilo de Roblox; que
haga una adaptación en Roblox lo más exacta posible con toda la información que ya tiene».

Este documento es para una sesión de Claude Code **en el PC con Windows del propietario**, con Roblox Studio abierto y el
servidor MCP `Roblox_Studio` conectado (`.mcp.json`). Léelo entero antes de empezar, junto con `CLAUDE.md`.

## 1. Punto de partida (comprobado el 9-12-2026 en la revisión `c783eb2`)

La **vista previa** (`preview/src/*.js`, unas 15 500 líneas de JS, three.js) es hoy la versión más completa del juego. La
mayor parte de lo que el propietario ha pedido desde U-06 se jugó y se midió allí. En **Roblox** (`src/`, Luau):

- **Ya existe y funciona** (Vol. I–III): física de Blanditos y manos, balón, placaje, catapulta, cadena, partido 4v4,
  bots (`BotBrain`), tutorial, meta (perfil, liga, clubes, tienda, torneos), habilidades por posición (`Physics/Abilities`),
  pase, tiro con estilo, despeje, rebote del balón con techo y bandas de goma (U-16 A), peligros con hora fija del §3.23
  (`Match.stepHazards` + `StadiumDefinition.periodicStep`), adaptador de pieles de estadio (U-17: `Arena/SkinMount`,
  `SkinController`, `StadiumPresenter`, que **esperan un modelo importado**).
- **Ya existe solo como lógica pura probada en Lune** (`Shared/Logic/ArcadeRules.luau`, specs `u09`, `u12`, `u15`, `u16`,
  `u16_peligros`), **sin sistema de servidor ni presentación**: obstáculos vivos de U-12 (`driftOffset`, `hopPhase`,
  `pickHop`, `clampObstacle`…), director del aleatorio de U-15/U-16 (`directorKinds`, `directorNext`, `periodicFireTimes`,
  `calmMult`, `hopInCalm`, `bagNext`), peligros propios de cada estadio de U-16 (`hazardKinds`, `hazardParams`,
  `hazardWavePush`, `hazardFaunaPos`, `hazardLaserHits`, `cannonPick`…), porterías que cambian de tamaño y retos de la
  cancha (`goalSize`, `ringHit`, `dianaHit`), balón vivo de U-09 (`kick`, `catchable`, `hotBall`, `bounce`, `muroBlocks`),
  tamaño de cancha (`playSize`).
- **No existe en Roblox**: canchas Amplio y Gigante (Roblox construye 112 × 64; nada lee `Field.PlaySizes`, P-148),
  mutadores del balón, eventos de la arena, artefactos y modos del campo, obstáculos vivos, carretes, placas de turbo,
  director, peligros de U-16, público vivo, la piel de las sedes dibujada (la vista previa la dibuja de forma procedural en
  `05p_sedes.js`; Roblox espera un GLB que no está), y casi todos los efectos visuales de la vista previa.

**Lo primero que harás (fase 0) es comprobar esta lista tú mismo** y escribir la tabla de huecos real en
`docs/encargos/U18_HUECOS.md`. Si algo de este apartado no es cierto, manda lo que encuentres en el código.

## 2. Qué significa «exacta» y qué significa «al estilo de Roblox»

- **Exacta** = mismas reglas, mismos números y mismos tiempos que la vista previa. Los números salen **siempre de
  `Config.luau`** (no de los `.js`). Las reglas, de `Shared/Logic` (ya portadas y probadas). Si la vista previa hace algo
  que no está en Config ni en `Shared/Logic`, pórtalo primero a `Shared/Logic` con su prueba en Lune y después úsalo.
  Las decisiones que lo justifican están en `docs/DECISION_LOG.md` (P-75…P-163).
- **Al estilo de Roblox** = servidor con autoridad (el cliente solo pide y dibuja), `Part`/`MeshPart`/`Model` con los
  **materiales nativos** de Roblox (`Fabric`, `Plastic`, `SmoothPlastic`, `Neon`, `Ice`, `Sand`, `Wood`…) y los colores
  de la paleta de cada sede, `Beam`/`ParticleEmitter`/`Highlight`/`TweenService` para efectos, `Attributes` y
  `RemoteEvent` para replicar estado, `Humanoid`/`Motor6D` como ya usa el proyecto. Sin texturas ni mallas subidas:
  **ningún ID de Roblox inventado** (`rbxassetid://` solo si ya está en `Shared/AssetRegistry`).
- La vista previa es la **referencia de aspecto y de comportamiento**: sus capturas están en `docs/estadios/img/`,
  `docs/estudio/img/` y `docs/personajes/informes/img/`, y sus informes en `docs/estadios/VISTA_PREVIA_U17.md` y
  `docs/estudio/*.md`. No la rompas: si tocas `Config`, regenera sus datos y pasa sus pruebas.

## 3. Decisión del propietario que este encargo resuelve

- **P-148 (tamaño de cancha en Roblox)**: con este encargo el propietario pide la adaptación más exacta. Roblox adopta
  `Field.PlaySizes` como la vista previa: **Amplio (escala 3) por defecto y Gigante (escala 4)**, porterías fijas de
  40 × 21 (marco 6, red 9), área de 64 × 14 y los multiplicadores de cada tamaño (`speedMult`, `extraBumpers`,
  `carryMult`, `botShotReach`, `kickMult`). `Field.ArenaSpacing` tiene que crecer para que quepa una arena Gigante con su
  piel sin invadir la vecina. Anótalo como P-164 en una sección nueva «§20. Decisiones de U-18» de `DECISION_LOG.md`.

Cualquier otra regla que el documento no fije, **pregúntala**: no la inventes.

## 4. Fases (en este orden; un commit o más por fase)

En cada fase: lógica pura en `Shared/Logic` con prueba en `tests/specs/` (registrada en `tests/run.luau`), sistema de
servidor que la usa, presentación en el cliente, valores en `Config` con su etiqueta (`[U-xx]`, `[U-18]` o `[PROTO]`),
textos visibles en `Shared/Content/Strings.luau` (es, en, pt) y **prueba en Studio por MCP** (ver §6).

0. **Preparación e inventario.** Instala en Windows las herramientas (lune, rojo, selene, stylua: con Rokit o Aftman, o los
   binarios de sus repositorios). Comprueba que `lune run tests/run.luau` da 564 correctas, que `selene src` da 0 y 0, y que
   `./scripts/build.sh` pasa (está en bash: usa Git Bash). Conecta Studio con `rojo serve` y el plugin de Rojo, o trabaja
   regenerando `build/TRAPOBALL.rbxlx`. Escribe `docs/encargos/U18_HUECOS.md` (§1).
1. **Cancha al tamaño activo** (P-148 → P-164): `ArenaBuilder` construye Amplio y Gigante; porterías, área, paredes
   acolchadas, colchonetas, bandas de goma y peligros del §3.23 en su sitio; bots y cámara ajustados con los
   multiplicadores de `PlaySizes`. Elección de tamaño en el vestuario o en la cola (como las preferencias de la vista
   previa).
2. **Balón vivo y modo arcade completos** (U-06, U-07, U-09): porterías que cambian de tamaño, retos de la cancha (aro y
   diana), mutadores del balón, eventos de la arena, artefactos, modos del campo, balón caliente, patada desde cualquier
   sitio. Referencia: `preview/src/04b_arcade.js`, `04c_u09.js`, `05c_fx.js`.
3. **Obstáculos vivos** (U-12): setas que derivan y saltan en parejas espejo, placas de turbo que cambian de sitio,
   carretes que ruedan de banda a banda, postes del evento Obstáculos; siempre simétrico. Referencia: `04d_u12.js`,
   `05n_u12fx.js`.
4. **Director del aleatorio y peligros de cada estadio** (U-15, U-16): una cosa grande cada vez, calmas, recta final,
   saltos de obstáculos en la calma (escalados en partidos cortos, P-159), dos peligros propios por estadio con su aviso
   (≥ 2 s, D-40), nunca un disparo sin aviso (P-157) y nunca dos peligros a la vez (P-158). Referencia: `04e_director.js`,
   `04f_peligros.js`, `05o_peligros_fx.js`, `docs/estudio/ESTADISTICA_ritmo.md` (objetivo ≤ 3,5 interrupciones/min).
5. **Pieles de las sedes Playa, Nieve y Tejado sin GLB** (U-17): un constructor procedural en el cliente (por ejemplo
   `Arena/SkinKit.luau`, como `CosmeticRenderer/MoldKit.luau` para los moldes) que fabrica la plantilla `<Sede>_Movil` con
   el **mismo contrato** que espera `SkinMount` (capas `Campo`, `Metas`, `Gradas`, `Telon`, `Animados`; nodos `Ola_*`,
   `Fuelle_*`, `Banderin_*`; marcador `Pivote`; cota del tapiz; ver `docs/estadios/IMPORTAR_ESTADIOS.md`) y que
   `StadiumPresenter` usa cuando no hay plantilla importada. Medidas, piezas y paletas: `preview/src/05p_sedes.js`,
   `EST.Sedes` en `05m_estadios.js` y el documento de estadios (`docs/arte/estadios/documento_estadios.txt`). Gradas por
   módulos de 16, telón lejano, piezas firma en las estructuras del mapa, presupuesto ≤ 45 000 triángulos por piel. Sigue
   detrás del interruptor `pieles_estadio` (apagado por defecto; en Studio, atributo `TB_Switch_pieles_estadio`).
6. **Público vivo, efectos y legibilidad** (U-09 E, U-10, U-16 B): gradas con público que reacciona, efectos de gol, de
   tiro y de peligros, cámara al balón y ayudas de lectura. Referencia: `05i_u09fx.js`, `05_render.js`,
   `docs/estudio/VISUAL_efectos.md`. Nada rojo y crema en el campo que no sea de Tomate (P-163).
7. **Pantallas y meta de la vista previa** (U-08: 26 personajes, Vestidor, cofres, Copa): **solo lo estético** y solo
   después de las fases 1–6. **La economía queda para el final por decisión del propietario**: no toques precios, monedas
   ni recompensas sin preguntar.

## 5. Reglas que no se negocian

- **No publiques nada** (ni la experiencia ni activos) y no subas a Roblox sin permiso expreso del propietario en ese
  momento. Trabaja sobre la copia local del lugar.
- El código vive en `src/` (gestionado por Rojo). **No dejes scripts escritos solo dentro de Studio**: se perderían.
  Studio por MCP sirve para probar, inspeccionar, medir y capturar.
- Interruptores de LiveOps para lo arriesgado (`ctx.LiveOps.switchOn`); `moldes_activos` y `pieles_estadio` siguen
  apagados por defecto.
- Rendimiento en móvil (QA-51): ≈ 130 000 triángulos por fotograma y < 250 llamadas de dibujo.
- Todo en español (código comentado, documentos, commits). Rama `claude/juego-volumen-1-0ywc66`. Sin nombres de modelo en
  commits ni en código. Antes de cada commit: `lune run tests/run.luau` y `selene src` en verde.
- Haz `git push` al terminar cada fase (la primera vez Git puede pedir al propietario que inicie sesión en GitHub).

## 6. Cómo comprobar cada fase en Studio (por MCP)

1. Pasa las pruebas de Lune y el lint.
2. Lleva el código a Studio (`rojo serve` o reconstruir el lugar).
3. Prueba de juego en Studio (Play o servidor con clientes) en Playa, Nieve y Tejado, en Amplio y en Gigante. Lee la
   consola: **0 errores**.
4. Comprueba lo que la fase promete (por ejemplo: la ola avisa en las dos bandas y empuja; las setas saltan en espejo; el
   director no lanza dos cosas a la vez) y saca capturas comparables con las de la vista previa.
5. Escribe el resultado en `docs/encargos/U18_INFORME.md`: qué se hizo, qué se midió, qué falta y por qué, con capturas.

Al terminar cada fase, resume al propietario en pocas líneas qué puede probar ya en Studio y qué viene después.
