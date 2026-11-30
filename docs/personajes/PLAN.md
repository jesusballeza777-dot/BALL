# PLAN · Prompt 24 «Los del Estante»

Estado: **punto de control 1** (A1 terminada, sin código de juego). Fecha: 30-11-2026.
Productor y director técnico: Claude Code. Equipo: los seis subagentes de `.claude/agents/`.

## 1 · Reconocimiento del repositorio

| Área | Qué hay hoy | Dónde |
|---|---|---|
| Hoja de modelo y cuerpo | Blandito de 6 studs, hitbox (cápsula 2,6 × 5,6, cabeza 2,1, manoplas 0,9), 14 articulaciones, anclajes Cabeza 6,0 · Rostro 4,95 · Cuello 3,9 · Espalda 2,9 · Muñecas 2,35 · Cintura 1,9 | `Config.Body`, `Config.BodyParts`, `Config.ModelSheet`; `Shared/BlanditoRig.luau` (R15 de 15 partes) |
| Equipaciones y zonas reservadas | Rayas de Tomate y lunares de Cielo, contorno de alta legibilidad, `ReservedZones = { TorsoFrontal, Manoplas, Brazalete }` | `Config.Kits` |
| Rostro y reacciones | 7 reacciones automáticas (§3.18) | `Config.Expressions`, `Logic/ExpressionRules` |
| Catálogo e inventario | 17 ranuras (cuerpo, patrón, rostro, accesorios, efecto, 7 de animación), 70 entradas de catálogo; 3 accesorios como máximo | `Shared/CatalogDefinitions.luau`, `Logic/CosmeticRules`, `Meta/Cosmetics` (servidor) |
| Datos del jugador | `PlayerSchema.VERSION = 1`, migración desde el Vol. I y limpieza de objetos inexistentes | `Logic/PlayerSchema`, `Meta/PlayerData` |
| Vestidor | Pantalla de Roblox (399 líneas) y, en la vista previa, «Inventario» con 26 figuras (U-08) | `UI/Screens/Vestidor.luau`; `preview/src/05d_catalog.js`, `05g_figuras.js`, `06b_screens.js` |
| Arte | Procedural, sin recursos externos: `ArtKit` dibuja accesorios con medidas del Vol. I; animaciones como funciones puras f(t, dur) | `CosmeticRenderer/ArtKit.luau`, `RagdollVisual/Animations.luau`, `GameplayAnimations.luau` |
| Interruptores | `Config.LiveOps.Switches` (Tienda, Ranked…) | `Config.LiveOps` |
| Pruebas | 336 pruebas en Lune; QA-01…QA-44; simulador y perfil de la vista previa en Node; flujo y solapes con Playwright | `tests/specs/`, `preview/tools/` |
| Estadios | Coordenadas del mapa §3.23 en `Config.Stadiums` (Playa, Nieve, Tejado + arcade); la vista previa juega a escala 2 (U-09) | `Logic/StadiumDefinition`, `Match/ArenaBuilder`, `preview/src/05_render.js` |
| Identificadores libres | Último QA-44 · US-62 · D-61 · P-88 → el prompt usa QA-45…60, US-63…70 y D-62…80 sin choques | — |

Herramientas del entorno: Lune, Rojo, Selene, StyLua, Node, Python con Pillow, Chromium con Playwright.
**No hay** Roblox Studio ni Blender (`bpy` no está). Red: `create.roblox.com` permitida desde hoy.

## 2 · APIs de Roblox comprobadas (fuente y fecha en `docs/API_NOTES.md`)

- `SurfaceAppearance.Color` tiñe el `ColorMap`; con `AlphaMode = TintMask` el alfa del `ColorMap` decide **cuánto** tiñe. Es justo lo
  que piden las zonas reservadas: la tela toma el color del equipo y las costuras y el número no.
- `MaterialVariant` (ColorMap, NormalMap, `StudsPerTile`) sirve para las telas repetibles; la documentación no dice cómo se combina
  con `BasePart.Color` → se verifica en Studio antes de depender de ello.
- Presupuesto de Roblox por cuerpo: cabeza 4.000, torso 1.750, cada brazo y cada pierna 1.248 (total 10.742). **Nuestro presupuesto
  (4.000 / 2.000 / 800 por molde con su look) es más estricto y manda.**
- Anclajes estándar: `HatAttachment`, `HairAttachment`, `NeckAttachment`, `BodyBackAttachment`, `WaistFront/Center/BackAttachment`,
  `Left/RightCollarAttachment`, `Left/RightShoulderAttachment`. Los nombres de los encargos FBX usarán estos.

## 3 · Arquitectura: acepto el §6 del prompt con seis ajustes

1. **Dos destinos, una fuente.** Los datos y las reglas viven en Luau (`Config.Molds`, `Shared/MoldDefinitions.luau`,
   `Shared/Logic/MoldRules.luau`, probados en Lune) y se exportan a la vista previa con `export_preview.luau`, como el resto de la
   Config. Las maquetas `PH_` se construyen dos veces con los mismos datos: en Roblox con piezas procedurales (al estilo de `ArtKit`)
   y en la vista previa con three.js, que es donde el propietario juega y donde puedo verlas, medirlas y fotografiarlas.
2. **Sin Studio ni Blender aquí.** Las maquetas no salen de Blender: se generan por código (mallas de revolución, cajas
   redondeadas y extrusiones con la paleta y las medidas de la ficha). Para probar el importador escribo FBX ASCII con un generador
   propio en `tools/arte/`. La validación en Studio (tintado real, rendimiento en un móvil de 2022) queda preparada y anotada como
   pendiente de ejecutar fuera de este entorno.
3. **Importador en dos capas.** `tools/arte/importar_fbx.py` lee el FBX (ASCII y binario 7.x) y comprueba nombres, huesos frente al
   M-00 (más los extra permitidos), triángulos por LOD y tamaño de texturas; `MoldRules.validarManifiesto` comprueba en Lune anclajes,
   envolvente, zonas reservadas separadas y apéndices sin colisión. Una sola orden emite un informe legible y, si todo pasa, cambia
   `PH_…` por el recurso final en los datos del molde.
4. **Ranura `molde` en el catálogo** (no un sistema aparte): el molde, las variantes y las piezas de los conjuntos son artículos con
   rareza, colección y obtención, igual que los demás. Así el servidor reutiliza `Cosmetics.equip` y `CosmeticRules`, y la migración
   solo añade `equipped.molde = "M-00"`.
5. **Interruptor `moldes_activos`** en `Config.LiveOps.Switches`, apagado. Apagado, el servidor trata cualquier molde equipado como
   M-00 y el Vestidor no muestra la pestaña: el juego queda exactamente como hoy (prueba de regresión).
6. **Estadios con su suelo** (petición del propietario, 30-11): las tres láminas solo mejoran los estadios existentes y cada uno
   tiene su suelo propio: Playa **arena**, Nieve **fieltro crema con hielo central**, Tejado **lona**; y los de la vista previa: Luna
   regolito, Volcán roca y ceniza, Discoteca pista de baile, Fondo marino arena mojada, Selva **césped**. El campo sigue siendo la
   zona más clara de la escena (se mide).

## 4 · Rutas (adaptadas del §11)

| Ruta | Contenido | Dueño |
|---|---|---|
| `docs/personajes/` | PLAN, TABLERO, CONFLICTOS, CHANGELOG, RELEVO, INFORME_FINAL, `fichas/`, `encargos/`, `informes/` | Productor; fichas y encargos: director-de-arte |
| `docs/arte/referencias/` | 52 láminas e índice `REFERENCIAS.md` | Solo lectura |
| `docs/img/siluetas_moldes.svg` | Siluetas en negro sobre blanco | director-de-arte (generada por script del artista-tecnico) |
| `tools/arte/` | `paleta.py`, `siluetas.py`, `generar_ph.py` (FBX ASCII de prueba), `importar_fbx.py` | artista-tecnico |
| `src/ReplicatedStorage/Shared/MoldDefinitions.luau`, `Logic/MoldRules.luau`, `Config.Molds`, `Config.Fabrics`, `Config.BallSkins` | Datos y reglas | artista-tecnico; revisa guardian-de-juego |
| `src/StarterPlayerScripts/CosmeticRenderer/MoldBuilder.luau` | Maquetas `PH_` en Roblox | artista-tecnico |
| `RagdollVisual/` y `preview/src/05b_anim.js` | Animaciones firma, movimiento secundario, rostros | animador |
| `preview/src/05j_moldes.js` | Maquetas `PH_` en la vista previa | artista-tecnico + animador |
| `UI/Screens/Vestidor.luau`, `preview/src/06b_screens.js` | Vestidor | disenador-ui |
| `tests/specs/moldes.spec.luau`, `preview/tools/moldtest.js` | QA-45…QA-60 | qa-rendimiento |

## 5 · Cómo trabajará el equipo

- **A2** en paralelo: cuatro director-de-arte (uno por grupo de 4–5 personajes) escriben fichas y encargos; después el
  guardian-de-juego y el animador critican todas las fichas a la vez; el productor integra y corrige.
- **A3** el artista-tecnico construye datos, migración, validación e interruptor; el qa-rendimiento escribe QA-46/47/48/52 en
  paralelo; el guardian-de-juego revisa.
- **B** por oleadas de cuatro carriles en paralelo (maqueta → animación y rostro → Vestidor → crítica), con cierre de oleada del
  qa-rendimiento en móvil emulado.
- **C** tres frentes en paralelo: balones, estadios e importador.

## 6 · Riesgos

| Riesgo | Efecto | Mitigación |
|---|---|---|
| Sin Studio ni Blender | El tintado real y el rendimiento en móvil de Roblox no se pueden medir aquí | Todo lo verificable se prueba en Lune y en la vista previa; lo demás queda con su guion de prueba en `informes/` |
| Las 26 figuras de U-08 (P-67) frente al M-00 clásico de REF-01 | Dos ideas de «personaje base» | Decisión en el punto de control 1 (pregunta 1) |
| El catálogo ya tiene precios en texto («399 R$») | Choca con «precios leídos en vivo» | Los artículos nuevos no llevan precio en el código; los existentes se anotan en CONFLICTOS (C-09) |
| Maquetas procedurales lejos de la calidad de las láminas | Expectativa | Todas se llaman `PH_` y se presentan como maquetas; los encargos al artista 3D son el camino al arte final |
| Rendimiento con 8 moldes, contorno y público vivo | QA-51 | LOD por distancia, contorno solo en LOD0, presupuesto de llamadas de dibujo medido por oleada |
| Pingüino (cuerpo completo) | Paridad de animación | Oleada 5, nunca bloquea a nadie |

## 7 · Lo que necesito que decidas en el punto de control 1

1. **Personaje base.** Propongo que el M-00 vuelva a ser el Blandito clásico de REF-01 y que las 26 figuras de U-08 pasen a ser
   «looks» del M-00 (peinado como accesorio de cabeza, piel y ojos como rostro). ¿O prefieres retirar las figuras de U-08?
2. **Dónde se ven primero.** Propongo hacerlo todo jugable en la vista previa y dejar Roblox con datos, servidor, maquetas
   procedurales y pruebas (sin Studio aquí). ¿De acuerdo?
3. **Subagentes.** No venían en la entrega: los he creado yo en `.claude/agents/` según el §2. Revísalos si quieres cambiar algo.
4. **Láminas que faltan:** poses del alien (REF-46), giro de la tortuga, giro del bufón y despieces de VR-01 y VR-02. Las defino por
   escrito en A2 salvo que me las mandes.
