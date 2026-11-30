# U-12 · La cancha y todo lo que hay en ella, en tela (prompt 24 «Los del Estante»)

Petición del propietario (30-11-2026, U-12): estadio, balón, efectos, obstáculos y toda la dinámica actual «modelados a los
nuevos diseños». Este encargo cubre **la cancha y sus elementos** en la vista previa del navegador; sigue la línea de las
pieles C2 (`05m_estadios.js`). **Solo aspecto**: no cambia ninguna regla, coordenada, radio ni altura de juego.
Todas las piezas nuevas se llaman `PH_Cancha_*` (maquetas).

## Archivos y funciones

| Archivo | Qué cambia |
|---|---|
| `preview/src/05_render.js` | Bloque nuevo `TELA` (medidas y colores del aspecto) y utilidades `telaTex`, `telaMix`, `telaLumaCap`, `telaUV`, `telaFelt`, `telaStitch`, `telaButton`, `telaQuiltProfile`, `telaQuiltGeo`, `telaQuiltTex`, `telaSpiralTex`, `telaNetTex`, `telaPennantTex`. Cambian `buildField` (solo las líneas), `buildWalls`, `buildGoals` y `buildBanners`. |
| `preview/src/05i_u09fx.js` | Texturas nuevas de `U9` (`patch`, `lava`, `belt`, `organza`, `capDots`, `gills`, `yarn`, `hoop`, `grille`, `ring`, `bellowsGeo`; fuera `chevrons`, `hex` y `dots`). Cambian la construcción de `buildU09` (cristal, setas, placas, artefacto, lava, cintas, trampolines, muros, nubes) y `u9Cannon`. En `updateU09` solo cambia la línea de las cintas (ver «Decisiones»). |
| `preview/src/05n_u12fx.js` | Reescrito: carretes, marca de aviso con aguja, hebras de deshilachar y coser. |
| `tools/arte/medir_cancha.js` | Herramienta nueva: triángulos, luminancia (cámara del partido y cámara fija), capturas, salto U-12 forzado, partido real y modo móvil. |

Contratos que se mantienen: `this.u9.bumpers[i] = { s, g, cap, ring, hit }` (materiales propios por seta, para que
`updateU09` las vuelva translúcidas por separado; el chafado del sombrero va en la geometría porque `cap.scale` late),
`this.u9.pads[i] = { m, halo, pd }`, `this.u12.spools[i] = { s, g, roll, … }`, `u9Cannon → { g, pivot, barrel, glow, c, kick }`,
`u.art = { g, gem, halo, beam, ring, icon, name }`, `this.goalGroups[sx]`, `this.fieldMesh`. Los efectos de lectura del balón
(U-10: `buildReadability`/`updateReadability`, halo, línea de altura, marca de caída, anillo de patada) y el pase apuntado no se tocan.

## Qué se ve

- **Líneas** (canvas del campo, 0 triángulos): mismo trazado de siempre, como **pespunte** de hilo crudo sobre un cordón suave
  (de lejos se lee la línea entera), con sombra y brillo en cada puntada. Áreas y círculo central son **retales** (velo claro);
  el punto del saque es un **botón cosido** con hilo ocre en cruz; los nombres de los equipos van **bordados** (relleno suave y
  contorno de pespunte). El halo bajo las líneas de C2 sigue debajo.
- **Paredes**: **bandas acolchadas de edredón** (`telaQuiltGeo`): almohadas de 6 studs con la costura pellizcada, pespunte ocre
  en cada costura y a lo largo del lomo y un punto de cruz en cada almohada. La cara interior está en |z| = HW y |x| = HL y mide
  `F.WallHeight`. Colores por estadio (`TELA.Retales`; Playa coral y turquesa, Nieve rojo y azul, Tejado burdeos y vaquero…),
  mezclados con crudo y con la luminancia acotada (`lumaMax` 0,58) para que el campo siga siendo lo más claro. Material Lambert:
  el sombreado suave dibuja el abombado. En cada esquina, un **puf** con botón y un **banderín de fieltro** del equipo que
  defiende ese lado.
- **Cristal U-09**: los paneles siguen casi invisibles; el marco es un **cordón crudo tensado** (línea discontinua de pespunte).
- **Porterías**: postes y larguero de **tubo de tela cruda con costura en espiral** roja (radio `F.PostThickness / 2`, lo mismo
  que choca), nudos en las esquinas y **red de punto** en rombo con nudos; el fondo cuelga con algo de comba.
- **Estandartes**: fieltro azul noche con borde pespunteado en ocre y punta de banderín; el mástil es una aguja de tejer con bola.
- **Cañones de esquina** (REF-19): tambor de lona del radio que dispara (`c.r`) con aro de latón y botón, **fuelle de fieltro en
  acordeón** (rojo; morado en el modo Cañones) y boca de latón con rejilla. El anillo del suelo es de puntadas y late igual.
- **Setas de pinball**: sombrero de **fieltro rojo con lunares crudos cosidos** de radio exactamente `s.r` (antes 1,25 × s.r: se
  veía más grande de lo que chocaba), ribete de punto, láminas cosidas debajo y tallo de **muelle de tela** (se lee «rebota»).
  Altura total ≈ 4,8 studs (el choque llega a 6).
- **Placas de turbo**: **parche de fieltro azul** de radio `pd.r` con borde en zigzag y tres **flechas de fieltro cosidas**; el
  halo suave sigue igual.
- **Artefacto**: **ovillo de lana mágico** con tres vueltas de hebra, una hebra suelta y dos agujas de tejer; anillo de puntadas en
  el suelo, columna de luz e icono como antes (halo algo más suave para que se vea la lana).
- **Lava**: charco de **fieltro en capas** (granate, naranja, ámbar y amarillo) con pespunte en cada capa y brillos; el borde
  ondulado nunca pasa del radio que quema.
- **Cintas**: **cinta métrica de costurera** (amarilla, ribete rojo pespunteado, rayas y números) con flechas de fieltro rojo.
- **Trampolín**: **bastidor de bordar** de madera con cierre de latón y vichy rosa con una estrella bordada.
- **Muro del portero**: **cortina de organza** (pliegues translúcidos, dobladillo pespunteado y lunares bordados).
- **Nubes de tormenta**: guata de fieltro.
- **Carretes U-12**: madera torneada (tapas con bisel, `LatheGeometry`) con **etiqueta de papel** «Nº 40», hilo enrollado algo
  abombado y una **hebra suelta** que se arrastra detrás y se da la vuelta al cambiar de sentido. Radio de la tapa = `s.r`.
- **Marca de aviso U-12**: anillo de **puntadas rojas** con cruz de hilvanar ocre que late, y una **aguja** que lo va cosiendo.
- **Deshilacharse / coserse** (pool de 12): al deshilacharse, el obstáculo suelta 16 **hebras rizadas** de su color que se abren y
  caen; ausente, se apagan; al coserse, las hebras se recogen y una **aguja da vueltas** pinchando alrededor. Valen para setas y
  para los postes del evento Obstáculos (hebras crudas).

## Triángulos

Suma de geometrías visibles (copias de `InstancedMesh` incluidas), partido de fondo en Playa. «Entorno» = todo menos público,
jugadores y piel C2 (como `medir_estadios.js`). Antes = `HEAD` sin estos cambios, con la misma herramienta.

| Cancha | Modo | Entorno antes | Entorno ahora | Diferencia |
|---|---|---:|---:|---:|
| Gigante 448 × 256 | escritorio | 32.592 | 37.076 | **+4.484** (límite +15.000) |
| Amplio 336 × 192 | escritorio | 27.132 | 30.504 | +3.372 |
| Gigante | móvil (`LOW_END`) | ~33.100 | 27.282 | **−5.800** |
| Amplio | móvil (`LOW_END`) | ~27.600 | 23.070 | −4.500 |

Desglose en la Gigante, escritorio / móvil (visible): paredes, pufs y banderines 11.912 / 6.128; porterías 1.400 / 1.096;
estandartes 2.544; cañones de fuelle (4) 3.456 / 2.288; setas (6) 4.368 / 2.592; carretes (4) 2.544 / 1.696; parches 112.
En reserva (ocultos hasta que hacen falta): hebras 4.896, marcas 1.440, bastidores 2.376, ovillo 1.612, lava 320.
En móvil bajan los tramos de cada almohada (2 en vez de 3) y los vértices del perfil (7 en vez de 9) y los segmentos de setas,
carretes, cañones, porterías y pufs. El lienzo del campo no cambia de tamaño (lo fija `buildField`).

## Luminancia (el campo sigue siendo lo más claro)

Luma Rec. 709 (0–255), máscara del campo como en C2. Cámara fija = detrás de la banda sur, alta (igual en las dos versiones).

| Gigante | Campo | Resto antes → ahora (cámara fija) | Campo / resto antes → ahora |
|---|---:|---:|---:|
| Playa | 218 → 217 | 175 → 173 | 1,24 → **1,26** |
| Tejado | 163 → 162 | 123 → 120 | 1,33 → **1,35** |
| Nieve | 231 | 178 → 176 | 1,30 → **1,31** |

Amplio: Playa 1,28 → 1,30; Tejado 1,44 → 1,47; Nieve 1,35 → 1,36. Con la cámara del partido, todas entre 1,25 y 1,44.
Una primera versión con material toon y colores pastel en las paredes bajaba el Tejado a 0,95: de ahí la paleta por estadio,
el tope de luminancia y el Lambert.

## Comprobaciones

- `./scripts/build.sh` en verde (359 pruebas, selene sin avisos, tres lugares); `node preview/tools/simtest.js` y `metatest.js` correctos.
- `node --check` de los tres archivos. Cero errores de consola en escritorio y en móvil emulado (`--movil`), con partido de fondo
  en Playa, Tejado y Nieve, en las dos canchas, y con un **partido real** desde el menú (`#play` → `#ready`, Gigante, Playa).
- Uso: `THREE_JS=… node tools/arte/medir_cancha.js Amplio,Gigante Playa,Tejado,Nieve [--movil] [--capturas] [--eventos] [--salto] [--partido]`
  (`VISTAS=` elige capturas; `HTML=` mide otra versión del HTML).

## Riesgos y avisos

1. **`05c_fx.js` dibuja otro parche sobre las placas de turbo globales.** `buildArcade` recorre todos los `sim.pads`, también los
   globales de U-09 que ya dibuja `05i` (y que U-12 mueve): su parche con rayo se queda en el sitio original cuando la placa salta
   (se ve en `U12_cancha_Gigante_Playa_placa.png`). Ya pasaba antes de este encargo. Propuesta para quien lleva `05c`: filtrar
   `!p.global`. No lo he tocado.
2. **La marca de aviso iba al sitio equivocado.** `04d_u12.js` da `o.hopTo` sin la deriva, pero el obstáculo se cose en
   `hop + deriva` (hasta ~15 studs en x en la Gigante). La marca ahora sigue `U12.clamp(hop + U12.drift(t))` y coincide con el
   obstáculo cuando reaparece. Solo cambia el dibujo; la regla no se toca.
3. **Las cintas iban al revés.** Antes las flechas apuntaban y corrían hacia −z con `dir > 0`, que empuja hacia +z. Ahora cada
   cinta gira 180° según `dir` y la textura avanza hacia la punta de sus flechas. La textura es de 8 px por stud en los dos ejes
   (`U9.beltTile` = 64 studs por repetición; antes se estiraba 4 veces a lo largo).
4. **Las setas se ven más pequeñas** que antes (radio del sombrero 3,2 en vez de 4): ahora el sombrero es exactamente lo que choca.
5. **La máquina de pruebas tiene 4 núcleos**, así que `LOW_END` era verdadero en todas las mediciones automáticas (también en las
   de C2). `medir_cancha.js` fija 8 núcleos en escritorio y 4 con `--movil`.
6. La primera medición tras cargar la página sale con la cámara de presentación en vuelo; la herramienta hace un calentamiento.
7. `gridLines` (`05_render.js`) ya no se usa; se deja por si alguien la necesita.

## Capturas (`docs/personajes/informes/img/`, 256 colores)

- Gigante, Playa: `U12_cancha_Gigante_Playa_juego.png`, `_fija`, `_cenital`, `_setas`, `_carretes`, `_porteria`, `_canon`, `_esquina`, `_placa`
- Gigante, Tejado: `U12_cancha_Gigante_Tejado_juego.png` · Gigante, Nieve: `U12_cancha_Gigante_Nieve_fija.png`, `_general`
- Amplio, Tejado: `U12_cancha_Amplio_Tejado_fija.png`, `_porteria`, `_carretes`, `_canon`
- Elementos de los modos: `U12_cancha_eventos_Gigante_Playa_lava.png`, `_cinta`, `_trampolin`, `_artefacto`, `_muro`
- Salto U-12: `U12_cancha_salto_aviso.png`, `_deshilando`, `_cosiendo`
- Partido real: `U12_cancha_partido.png` (escritorio), `U12_cancha_movil_partido.png` y `U12_cancha_movil_Gigante_Playa_fija.png` (móvil)
