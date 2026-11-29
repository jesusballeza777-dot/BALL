# CLAUDE.md · TRAPOBALL

Juego de Roblox en Luau construido a partir de la *Biblia de Diseño Integral* (Vol. I y Vol. II).
Estructura del DOC 10; textos, comentarios y documentación en **español**.

## Fuentes de verdad
- **Vol. II prevalece sobre el Vol. I** (Fe de erratas E-01…E-15). Decisiones aplicadas: `docs/DECISION_LOG.md`.
- Reglas: DOC 04. Física: DOC 02 + `src/ReplicatedStorage/Shared/Config.luau`. Catálogo: DOC 12 (`CatalogDefinitions.luau`).
- **Todos los valores de diseño viven en `Config.luau`** (v2.0.0, congelada en ejecución), con su etiqueta
  `[E-xx]`, `[D-xx]`, `[PH-xx]` o `[PROTO]`. Nada de números mágicos en el código.
- Unidad única: **stud** (1 stud = 28 cm). Blandito de 6 studs, balón de 8, campo de 112 × 64.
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

## Comandos
```bash
./scripts/build.sh                 # sintaxis, referencias, rutas de Config, selene, pruebas y 3 lugares
lune run tests/run.luau            # 198 pruebas (tests/specs/*.spec.luau)
lune run scripts/check_config.luau # toda ruta Config.X.Y existe
python3 scripts/check_refs.py      # toda llamada ctx.Modulo.fn existe
selene src                         # lint (debe dar 0 errores y 0 avisos)
stylua src tests scripts           # formato (stylua.toml)
lune run scripts/export_preview.luau && python3 scripts/build_preview.py   # vista previa en el navegador (preview/)
node preview/tools/simtest.js      # prueba de humo del simulador de la vista previa
```
Herramientas en `/root/.cargo/bin` (lune, rojo, selene, stylua).

## Vista previa en el navegador (`preview/`)
- `preview/trapoball_preview.html` es un solo archivo generado (three.js r128 desde cdnjs). Se edita en `preview/src/*.js`
  y `preview/template.html`; los datos salen de la Config real (`scripts/export_preview.luau` → `preview/data.json`).
- Es una simulación simplificada en JS: si cambias reglas en `Shared/Logic` o `Config`, regenera los datos y revisa si
  hay que reflejar la regla en `preview/src/02_sim.js`–`04_bots.js` (el `BotBrain` está portado a mano).

## Convenciones
- Pruebas nuevas en `tests/specs/` y registradas en `tests/run.luau`; usa `H.shared("Logic/…")` y los tipos de
  `H.roblox` (su Vector3 es de 32 bits: compara con tolerancia).
- Textos visibles: claves en `Shared/Content/Strings.luau` con `es`, `en` y `pt`.
- Arte procedural: `CosmeticRenderer/ArtKit.luau` (dibujado con medidas del Vol. I; el renderizador lo escala
  con `CosmeticRules.artScale`); animaciones en `RagdollVisual/Animations.luau`. Todo artículo del catálogo
  necesita su arte o animación (lo comprueba `art.spec`).
- Git: rama de trabajo `claude/juego-volumen-1-0ywc66`; sin identificadores de modelo en commits ni código.
