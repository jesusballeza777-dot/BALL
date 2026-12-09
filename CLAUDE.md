# CLAUDE.md · TRAPOBALL

Juego de Roblox en Luau construido a partir de la *Biblia de Diseño Integral* (Vol. I y Vol. II).
Estructura del DOC 10; textos, comentarios y documentación en **español**.

## Fuentes de verdad
- **Fuente de verdad = Vol. I + Vol. II + Vol. III**; las erratas aprobadas prevalecen (Vol. III > Vol. II > Vol. I;
  E-01…E-18). Decisiones aplicadas: `docs/DECISION_LOG.md`. Resumen del Vol. III: `docs/BIBLIA_TRAPOBALL_Vol3.md`;
  qué módulo implementa cada parte: `docs/VOL3_IMPACTO.md`.
- Las figuras F-01…F-26 del Vol. III son briefs de arte: medidas, colores y posiciones vinculantes; el estilo, no.
- Identificadores oficiales: V-xx (efectos), VB-xx (vibración), A-xx (animaciones), T-xx (pasos del tutorial) y
  N-xx (avisos); todos con sus datos en `Config` (`Feedback`, `Animation`, `Tutorial.Script`, `Notices`).
- Reglas: DOC 04. Física: DOC 02 + `src/ReplicatedStorage/Shared/Config.luau`. Catálogo: DOC 12 (`CatalogDefinitions.luau`).
- **Todos los valores de diseño viven en `Config.luau`** (v3.0.0, congelada en ejecución), con su etiqueta
  `[E-xx]`, `[D-xx]`, `[PH-xx]`, `[U-xx]` (petición del propietario) o `[PROTO]`. Nada de números mágicos en el código.
- Unidad única: **stud** (1 stud = 28 cm). Blandito de 6 studs, balón de 8, mapa base de 112 × 64 jugado en la vista previa a
  escala 3 (Amplio, 336 × 192) o 4 (Gigante, 448 × 256) según `Field.PlaySizes` (U-12; en Roblox sigue `Field.PlayScale` = 2), porterías de 40 × 21 (U-01…U-04, U-09) y área de 64 × 14 (U-05). Modo arcade (U-06, ampliado por U-07: porterías que
  cambian de tamaño, retos de la cancha, tiros con estilo, despeje del portero y reparto del balón): `Config.Arcade`,
  `Logic/ArcadeRules`, `Physics/Abilities`; en la vista previa, `preview/src/04b_arcade.js` y `05c_fx.js`. Los estadios son datos con coordenadas del mapa (§3.23).
- El código no cambia reglas ni identidad: lo que el documento no fija o contradice se anota en
  `docs/DECISION_LOG.md` (sección 3) o `docs/DOC11_PENDIENTES.md` con su línea de Config.

## Arquitectura
- `ServerScriptService/Main.server.luau` crea un `ctx` con todos los módulos en orden (`ORDER`) y arranca
  los de la lista `start`. Cada módulo expone `init(ctx)` y, si hace falta, `start()`.
- `Shared/Logic/*`: reglas **puras** (sin servicios de Roblox) y probadas en Lune. Si añades lógica de reglas,
  ponla aquí y pruébala.
- Peticiones de meta: `ctx.Requests.register(nombre, fn, contrato?)` con los límites R-01…R-20 de
  `Config.Net.Requests`. Acciones de partido: `Physics/Intents.luau` (`Action` remote).
- Cliente: `StarterPlayerScripts/Main.client.luau` inicializa `ClientState` y los controladores; la UI usa
  `UI/Theme` y `UI/UIRoot` (pantallas registradas por nombre).
- Los comentaristas se eligen **en cada cliente** (`ClientState` + `CommentaryDirector`); el servidor solo
  envía `commentEvent`.
- Sensación de juego: el servidor sella cada acción en el modelo (`Act`/`ActAt`) y envía `fx` (Match/FeedbackRelay);
  el cliente responde con `Feedback/FeedbackDirector` y anima por capas (`RagdollVisual/GameplayAnimations`). Nunca
  se pausa la simulación (D-45).
- Técnicas: los sistemas físicos disparan `TechniqueCandidate`; `Physics/Techniques` las confirma con
  `TechniqueDetector` y emite `Technique{counts}`. Solo las que cuentan llegan a maestría y retos.
- Funciones arriesgadas: pregunta `ctx.LiveOps.switchOn(nombre)` (interruptores del DOC 14 §14.3). Avisos al
  jugador: `ctx.Requests.notice(player, "N-xx")`.

## Comandos
```bash
./scripts/build.sh                 # sintaxis, referencias, rutas de Config, selene, pruebas y 3 lugares
lune run tests/run.luau            # 564 pruebas (tests/specs/*.spec.luau)
lune run scripts/check_release.luau --dia=N   # lista de publicación del DOC 14 §14.2 (1 = lunes)
lune run scripts/check_config.luau # toda ruta Config.X.Y existe
python3 scripts/check_refs.py      # toda llamada ctx.Modulo.fn existe
selene src                         # lint (debe dar 0 errores y 0 avisos)
stylua src tests scripts           # formato (stylua.toml)
lune run scripts/export_preview.luau && python3 scripts/build_preview.py   # vista previa en el navegador (preview/)
node preview/tools/simtest.js      # prueba de humo del simulador de la vista previa
node preview/tools/metatest.js     # perfil de la vista previa: XP, retos, tienda, medallas, Ranked
node preview/tools/ritmo.js        # estadística del aleatorio: interrupciones por minuto y juego limpio (U-16)
lune run scripts/export_estadios.luau   # manifiesto de las pieles de estadio y poses de referencia (U-17)
```
Herramientas en `/root/.cargo/bin` (lune, rojo, selene, stylua).
Roblox Studio por MCP: `.mcp.json` declara el servidor `Roblox_Studio` (`%LOCALAPPDATA%\Roblox\mcp.bat`, lo instala Studio).
Solo arranca en Claude Code en el PC con Windows donde está Studio (hay que aprobarlo la primera vez); en la nube no existe.
Sirve para el paso manual de `docs/estadios/IMPORTAR_ESTADIOS.md`; publicar sigue pendiente de la aprobación del propietario.

## Vista previa en el navegador (`preview/`)
- `preview/trapoball_preview.html` es un solo archivo generado (three.js r128 desde cdnjs). Se edita en `preview/src/*.js`
  y `preview/template.html`; los datos salen de la Config real (`scripts/export_preview.luau` → `preview/data.json`).
- Perfil, progresión, inventario, tienda, cofres y Copa de la vista previa: `preview/src/05d_catalog.js` (26 personajes y
  catálogo), `05d_meta.js` (lógica, probada en `metatest.js`), `05g_figuras.js` (modelo 3D de las figuras), `05h_icons.js`,
  `05e_cosmetics.js` (efectos y escaparate) y `06b_screens.js` (pantallas). Todo estético: nada de pago para ganar. Decisiones
  P-58…P-74; las láminas del tablero «Proyecto Alejandría» están en `docs/TABLERO_ALEJANDRIA.md` (U-08).
- Es una simulación simplificada en JS: si cambias reglas en `Shared/Logic` o `Config`, regenera los datos y revisa si
  hay que reflejar la regla en `preview/src/02_sim.js`–`04c_u09.js` (el `BotBrain` está portado a mano).
- U-09 (balón vivo, 4 habilidades por posición con desbloqueo, artefactos, modos del campo, pase apuntado y controles
  clásicos): motor en `preview/src/04c_u09.js` (pruebas de invariantes en `simtest.js`), efectos y público vivo en
  `05i_u09fx.js`; reglas puras en `Logic/ArcadeRules` (`u09.spec`); decisiones P-75…P-84 en `docs/DECISION_LOG.md` (§11).
- U-12 (canchas Amplio y Gigante, obstáculos vivos que derivan y saltan en parejas espejo, carretes y todo de tela): reglas en
  `Logic/ArcadeRules` (`u12.spec`), motor en `preview/src/04d_u12.js`, dibujo en `05n_u12fx.js`; P-89…P-98 (§14).
- U-14 (Biblia «Master Visual & 4D Production», lote 1): `Logic/AppearanceRules` es el resolvedor ÚNICO de apariencia (partido,
  Vestidor y menú); `CosmeticRenderer.buildMold` dibuja un solo cuerpo por actor: malla importada (`MeshBinder`, plantillas en
  `ReplicatedStorage/TB_Assets/Moldes`, que Rojo no gestiona) o maqueta procedural (`MoldKit`). El servidor replica el molde en
  el atributo `Mold` solo con `moldes_activos` encendido ("" = camino clásico intacto). `Shared/AssetRegistry` guarda las
  equivalencias Biblia ↔ proyecto y **ningún ID inventado**. Procedimiento de Studio: `docs/arte/IMPORTAR_EN_STUDIO.md`;
  láminas en `docs/arte/biblia4d/`; pruebas en `appearance.spec`; P-109…P-118 (§16).
- U-16 (disparos altos y estudio del juego): techo y pared sobre el larguero de goma (`Arcade.BallFeel.Rubber`,
  `ArcadeRules.ceilingBounce/bandBounce`, `BandaGoma` en `ArenaBuilder`); en la vista previa, dos peligros propios por estadio
  (`Arcade.StadiumHazards`, `04f_peligros.js`, `05o_peligros_fx.js`) y un director que lleva toda la agenda del aleatorio
  (`Arcade.Director`, `04e_director.js`, medido con `ritmo.js`); plan e informes en `docs/estudio/`; P-125…P-133 (§18).
- U-17 (estadios Playa, Nieve y Tejado): `Config.StadiumSkins`, `Logic/StadiumSkin` (plano de montaje, presupuesto y línea de
  tiempo, puro), `Arena/SkinMount` (montaje), `Arena/SkinController` (estado, sin servicios, probado en Lune) y
  `Arena/StadiumPresenter` (solo conexiones): una piel por arena en `Deco > Piel`, solo presentación, y ambiente
  sincronizado con `hazardWarn`/`hazard` por la hora del servidor. El reloj de los peligros del servidor es puro
  (`StadiumDefinition.periodicStep/gate/pendingWarn`). Interruptor `pieles_estadio` (apagado por defecto; en Studio se
  fuerza con el atributo `TB_Switch_pieles_estadio` en `Workspace`). Plantillas en `ReplicatedStorage/TB_Assets/Estadios` (Rojo no las gestiona; **ningún ID
  inventado**). Paso manual: `docs/estadios/IMPORTAR_ESTADIOS.md`; manifiesto: `docs/estadios/manifiesto.json`; láminas del
  documento en `docs/arte/estadios/`; pruebas en `u17_estadios.spec`; P-135…P-163 (§19); vista previa de las sedes en `preview/src/05p_sedes.js`, informe en `docs/estadios/VISTA_PREVIA_U17.md`.
- U-10 (cámara al balón, ayudas para leer el balón, controles más finos): `Config.Arcade.Feel` y `Config.Arcade.Camera`;
  `View.autoYaw` (05_render), `buildReadability`/`updateReadability` (05i), joystick flotante (06_ui); P-85…P-88 (§12).

## Convenciones
- Pruebas nuevas en `tests/specs/` y registradas en `tests/run.luau`; usa `H.shared("Logic/…")` y los tipos de
  `H.roblox` (su Vector3 es de 32 bits: compara con tolerancia).
- Textos visibles: claves en `Shared/Content/Strings.luau` con `es`, `en` y `pt`.
- Arte procedural: `CosmeticRenderer/ArtKit.luau` (dibujado con medidas del Vol. I; el renderizador lo escala
  con `CosmeticRules.artScale`); animaciones en `RagdollVisual/Animations.luau`. Todo artículo del catálogo
  necesita su arte o animación (lo comprueba `art.spec`).
- Git: rama de trabajo `claude/juego-volumen-1-0ywc66`; sin identificadores de modelo en commits ni código.
