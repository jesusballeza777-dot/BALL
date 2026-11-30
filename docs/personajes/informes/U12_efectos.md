# U-12 · Efectos y balón de tela

Petición del propietario (30-nov-2026, U-12): todo el juego modelado a los diseños de «Los del Estante» (prompt 24).
Este informe cubre **los efectos y el balón** de la vista previa. Láminas de referencia: `docs/arte/referencias/`
(balones REF-13…16; estadios REF-17…19). Lenguaje común: fieltro con borde de tijera dentada, pespunte en hilo
ocre o crudo, botones de cuatro agujeros, lentejuelas, carretes de madera, alfileres y relleno de algodón.

Solo cambia lo que se ve. No se ha tocado `01_core.js`…`04d_u12.js`, `Config.luau` ni `Shared/Logic`: la
colisión, la masa y los tiempos son los de antes.

## Archivos

| Archivo | Qué hay |
|---|---|
| `preview/src/05c_fx.js` | Reescrito: texturas de tela, pools (`TelaPool`, `HiloCinta`), anillos de puntadas, postes del evento, barreras, viento, géiseres, aceleradores, retos de la cancha y el confeti del gol. |
| `preview/src/05k_balones.js` | `View.prototype.applyDefaultBall(sim)`: balón por defecto BL-01. El bloque generado por `contraste.py` no cambia; la paridad sigue al 0,000 %. |
| `tools/arte/capturar_efectos.js` | Capturas y medidas (Playwright, pasos fijos de 60 Hz). |
| `docs/personajes/informes/img/U12_fx_*.png` | 13 capturas, hechas con el perfil de escritorio. |

## Balón

- **Por defecto, BL-01 «Estrella Clásica»** de lona con su contorno de QA-50 (`PH_BalonContorno`) y su brillo
  de gol (`PH_BalonBrillo`). `buildArcade` llama a `applyDefaultBall(sim)` cuando el partido no trae
  `ballDesign` y el jugador lleva el balón de serie (`DEFAULT_EQUIP.balon`). Si eligió otro balón del catálogo,
  se respeta. `trapoBallTexture()` devuelve ahora la textura de BL-01, así que el «balón de trapo» del vestidor y el
  segundo balón de U-09 (que clona el material) también son de tela.
- **No hace falta enganche en `05_render.js`**: lo resuelven `buildArcade` y `buildCosmetics`, que vuelve a poner
  `ballSkin('trapo')`, es decir, la misma textura.
- **Estela: hilo que se desenrolla.** Es una cinta de 44 puntos, de 0,8 studs de ancho, orientada a la cámara y
  con textura de hilo retorcido. Sale de la superficie trasera del balón y gira con él (cada vuelta suelta hilo).
  Lo más viejo se riza y se afina. Toma el color del equipo que tocó el balón por última vez: naranja con
  supertiro y el color del cambio cuando hay mutador. Se corta en los saltos de más de 12 studs (saque, gol) y en
  cada tiro nuevo: hay dos cintas que se alternan y la anterior se apaga sola. Aparece por encima de 22 studs/s,
  igual que la estela antigua.
- **Al botar, un soplo de pelusa**: una corona de 4 a 9 copos de algodón a ras de suelo, que nace en el borde del
  balón y se abre hacia fuera. En los botes fuertes (más de 16 studs/s) se añade un anillo de puntadas crudo bajo
  el balón.
- **QA-50**: BL-01 sigue pasando con contorno en los cuatro suelos (`python3 tools/arte/contraste.py --paridad`:
  paridad 0,000 %, QA-50 en verde). Capturas: `U12_fx_balon_Playa.png`, `U12_fx_balon_Nieve.png` y
  `U12_fx_balon_Tejado.png`.

## Efectos

| Antes | Ahora |
|---|---|
| Chispas (cubos de colores, una malla nueva por chispa) | Retales de fieltro dentados con pespunte (55 %), botones de cuatro agujeros con hilo cruzado (25 %) y lentejuelas con reflejo (20 %). Caen girando, se quedan tumbados en el césped y se encogen. |
| Anillos de impacto (un `RingGeometry` y un material nuevos por anillo, sin liberar) | Pool de 24 anillos de puntadas (pespunte grueso con cruces) que crecen girando. |
| Placajes y caídas (sin efecto propio) | Soplo de relleno de algodón: 11 copos en el placaje (14 si es falta), 18 en el doble, 7 al caer, 5 al empujar, 4 al aterrizar y 3 al tropezar. Además, un retal del color de la camiseta del placado. |
| Gol: confeti de puntos cuadrados | Las 220 partículas del confeti de `05_render.js` pasan a ser **lentejuelas** (otra textura para el mismo `Points`). Se suman 70 retales y 26 botones de los colores del equipo, y de 3 a 6 **serpentinas de hilo** que caen rizándose. Hay doble anillo de puntadas en la portería. |
| Catapultas y vuelos | Hilo del color del equipo desde la cintura del que vuela (4 cintas). Al catapultar, un soplo y un anillo ocre. |
| Postes del evento «Obstáculos» (cilindro coral con un toro) | Por parejas simétricas: **carrete de pie** (bridas de madera, hilo enrollado, cabo suelto y etiqueta de fieltro) y **alfiletero gigante** (carrete con un cojín de seis gajos y alfileres de cabeza de color). Nacen con un anillo de puntadas y retales. |
| Barreras de la portería móvil (cajas doradas translúcidas) | Cojines acolchados en rombos, mostaza, con un vivo de hilo crudo arriba. La textura se repite según el largo y no se estira. |
| Viento (líneas de 1 px) | 72 hilos sueltos rizados que cruzan el campo dando vueltas (una `InstancedMesh`) y copos de pelusa llevados por el viento. |
| Fiesta (evento «Disco») | El campo cambia de color como antes y caen lentejuelas despacio cerca de la acción. La bola de espejos es de lentejuelas. |
| Auras de habilidad (cilindro liso, malla nueva en cada activación) | Tul con dobladillo pespunteado. Se crea una vez por jugador y luego solo se muestra u oculta. |
| Géiseres (Volcán) | Cojín acolchado con un vivo de hilo y una columna de relleno de algodón que sube. Al dispararse, un soplo vertical. |
| Aceleradores (Discoteca, Selva) | Parche de fieltro dentado con un rayo cosido y un anillo de puntadas que gira. |
| Retos de la cancha | Aro: un **bastidor de bordar** de dos aros de madera, con tornillo y tela tensada translúcida con una estrella pespunteada. Diana: de fieltro, con aros dentados y un botón en el centro. Zona: un anillo de puntadas. |
| Tiro sobrecargado (humo gris) | Soplo de algodón. |

Los colores de habilidades y mutadores (`ABILITY_COLORS`, `MUT_COLORS`) no cambian: siguen siendo la señal de
juego.

## Lo que se ve coincide con lo que choca

En los postes del evento «Obstáculos», `tools/arte/capturar_efectos.js` mide la caja de cada grupo `v.g` con la
escala 1 y sin el giro del cuerpo. La colisión de `04b_arcade.js` es un cilindro de radio `o.r` y altura `o.h`.

| Pieza | o.r | o.h | Radio visible | Alto visible | Triángulos |
|---|---|---|---|---|---|
| `PH_CarreteDePie` | 2,6 | 5 | 2,60 | 5,01 (etiqueta a 0,005 sobre la brida) | 316 |
| `PH_Alfiletero` | 2,6 | 5 | 2,60 | 4,95 | 1.708 |

Las cabezas de los alfileres se recortan solas para no salirse del cilindro.

La raíz sigue siendo `v.g`. U-12 (`05n_u12fx.js`) la desliza (`position.x/z`) y la escala al deshilacharse.
`05c` solo toca `v.g.position.y` (sale del suelo) y el giro lento de `v.g.userData.body`, que es un hijo.

## Coste

Los pools se crean una vez por partido. En cada fotograma solo se escriben matrices, colores de instancia y
vértices de las cintas. Ningún `new THREE.*` por fotograma: el aura de tul se crea la primera vez que un jugador
activa una habilidad y luego se reutiliza. Las piezas de tela vivas se compactan al principio de su
`InstancedMesh` (`count` = piezas vivas), así que un pool vacío no dibuja nada.

| Pool | Escritorio | Modo ligero (`LOW_END`) | Triángulos por pieza | Con el pool lleno (escritorio) |
|---|---|---|---|---|
| Retales | 200 | 100 | 2 | 400 |
| Botones | 72 | 36 | 48 | 3.456 |
| Lentejuelas | 96 | 48 | 10 | 960 |
| Copos de algodón | 110 | 55 | 2 | 220 |
| Anillos de puntadas | 24 | 24 | 2 | 48 |
| Cintas de hilo (2 del balón, 4 de vuelos y 8 serpentinas; 4 en modo ligero) | 14 | 10 | 86 | 1.204 |
| Hilos del viento | 72 | 36 | 60 | 4.320 |

- **Peor caso**: unos 10.600 triángulos con todo lleno a la vez, que no pasa. En un gol real se ven 72 retales,
  27 botones, 6 serpentinas y las 220 lentejuelas: unos 1.700 triángulos.
- **Llamadas de dibujo**: una por pool o cinta visible.
- **Escena de referencia**: en la Playa grande hay unos 184.000 a 200.000 triángulos por fotograma, contando el
  estadio y el público.
- **Modo ligero**: la mitad de partículas en cada ráfaga (`TFX.k`), salvo un mínimo de 1 (3 en el soplo del bote).
- **Texturas**: 15 lienzos pequeños hechos una sola vez (de 32 × 32 a 256 × 256).
- **BL-01**: pintar su textura de 1.024 × 512 cuesta unos 140 ms en node. Ocurre una vez por sesión (caché).

## Legibilidad (U-10)

- **Ninguna mezcla aditiva** en los efectos de juego. Las lentejuelas son Phong con brillo especular, no emisivas.
  El brillo fuerte se queda en las celebraciones: el destello del gol (0,6) y el brillo del balón de diseño, que
  enciende y apaga `06_ui.js`.
- **Destello del tiro perfecto**: baja de 0,25 a 0,12 porque ocurre en juego activo. El anillo dorado y los
  retales dorados siguen marcando el tiro.
- **El hilo del balón no tapa el balón**: mide 0,8 studs frente a 8 de diámetro, sale de detrás de la superficie
  y respeta la profundidad. El soplo del bote nace fuera de la silueta del balón y se queda a ras de suelo.
- **Placajes**: los copos de algodón nacen en el placado, no en el balón.

## Capturas

| Archivo | Qué muestra |
|---|---|
| `img/U12_fx_balon_Playa.png`, `img/U12_fx_balon_Nieve.png`, `img/U12_fx_balon_Tejado.png` | BL-01 por defecto con contorno sobre los tres suelos |
| `img/U12_fx_estela.png` | Hilo del equipo Tomate desenrollándose tras un tiro raso |
| `img/U12_fx_bote.png` | Soplo de pelusa al botar |
| `img/U12_fx_placaje.png` | Soplo de relleno en el placado |
| `img/U12_fx_gol.png`, `img/U12_fx_gol_suelo.png` | Confeti de retales, botones, lentejuelas y serpentinas; después, retales y botones en el césped |
| `img/U12_fx_obstaculos.png`, `img/U12_fx_obstaculos_carrete.png`, `img/U12_fx_obstaculos_campo.png` | Alfiletero, carrete de pie y vista general del evento |
| `img/U12_fx_viento.png` | Hilos sueltos del viento |
| `img/U12_fx_porteria_movil.png` | Barrera acolchada en la línea de gol |

Reproducir:

```bash
python3 scripts/build_preview.py
THREE_JS=/ruta/three.min.js node tools/arte/capturar_efectos.js   # LIGERO=1 para el modo ligero
```

La herramienta devuelve un código de salida distinto de 0 si:

- hay errores de consola;
- un poste se sale de `o.r × o.h`;
- el balón por defecto no es BL-01 con contorno.

Última pasada: 0 errores, tanto en escritorio como en modo ligero.

## Pendiente

- Las medidas y la paleta de los efectos (`TFX` en `05c_fx.js`) son arte sin efecto en el juego, como los de
  `tools/arte/balones.json`. Si el integrador lo pide, pasan a `Config` con la etiqueta `[PROTO]`.
- `Particles` de `05e_cosmetics.js` (rastros y efectos del vestidor) no se ha tocado: su catálogo y su forma de
  equiparse siguen igual. Si se quiere, la geometría `plane` puede usar la textura `retal` de `tfxTex`.
