# C2 · Pieles de estadio (prompt 24, §5.3 y §6.14)

Petición del propietario (30-11-2026): las láminas REF-17 (Playa), REF-18 (Nieve) y REF-19 (Tejado) se usan **solo como
referencia para mejorar los estadios que ya existen**, y **cada estadio tiene su propio suelo**. La economía no se trata.

- Código: `preview/src/05m_estadios.js` (único archivo nuevo de `preview/src/`; ya figura en el orden de `scripts/build_preview.py`).
  - `View.prototype.floorPainter(name, g, w, h, PPS)`: pinta el suelo sobre el canvas del campo antes de las líneas (enganche de `buildField`).
  - `View.prototype.dressStadium(name, skin)`: añade la decoración en un grupo `PH_PielEstadio_<nombre>` y deja `this.estStats = { name, tris, meshes, invaders }`.
- Medición: `node tools/arte/medir_estadios.js [Playa,Nieve,…]` (Playwright + Chromium; `THREE_JS=` sirve three.js r128 sin red).
  Sale con código 1 si hay errores de consola, piezas dentro del campo, más de 45.000 triángulos o un campo que no es lo más claro.

## Suelos

| Estadio | Suelo | Detalle |
|---|---|---|
| Playa | Arena de arpillera | Trama tejida visible, dunas suaves en espejo, granos |
| Nieve | Fieltro crema + pista de hielo de raso azul | Brillo del raso y borde de borreguillo con pespunte cosidos sobre la textura final |
| Tejado | Lona clara | Costuras con pespunte, remiendos simétricos por giro de 180°, ojales de latón en el borde, pliegues |
| Luna | Regolito gris claro | Cráteres pintados con luz y sombra, en espejo |
| Volcán | Roca media (no negra) | Losas, grietas cálidas con brillo y ceniza |
| Discoteca | Baldosas de tela acolchadas | Cinco colores suaves con pespunte; el color del campo que late se suaviza (ver abajo) |
| Marino | Arena mojada | Manchas húmedas, ondas y conchas bordadas |
| Selva | Césped de punto | Franjas de uves y flores bordadas |

Las líneas se leen en todos: cada suelo lleva un halo suave bajo el trazado de las líneas (mismo trazado que `buildField`).
El tinte de la luz de cada estadio (cielo hemisférico + sol de `View.build`) se compensa en el canvas para que la arena
se vea arena y un cielo claro no queme el suelo a blanco (Marino al 35 %, para conservar su luz de agua; Discoteca sin compensar).

## Decoración (toda fuera del campo, sin colisiones)

- **Playa:** torres de socorrista de cuerda con flotador rojo y blanco y sombrilla de retales en las cuatro esquinas exteriores;
  ola de fieltro turquesa con pespunte a lo largo de las dos bandas (alta al fondo, baja en la banda de la cámara y con hueco en
  el banquillo); hamacas de rayas como respaldo de las gradas laterales y sueltas en la arena; sombrillas de retales; valla de
  cuerda y postes alrededor del recinto; gradas de arpillera con asiento de tablas; suelo exterior de arena más oscura.
- **Nieve:** muñecos de nieve de punto con gorro, pompón y bufanda azules y brazos de anilla en las cuatro esquinas exteriores;
  montañas de punto con cumbre crema al fondo y a los lados; gradas de edredones con copos bordados y rulo de edredón; franja de
  borreguillo entre la pared y las gradas; suelo exterior de punto azul grisáceo.
- **Tejado:** dos cañones de fuelle (rojo y verde azulado) con boca de latón, rejilla y botón, simétricos por un giro de 180°
  en los huecos de esquina; cuatro antenas de celosía con bobinas de cobre y luz de botón; carretes de hilo y dedales gigantes
  (parejas giradas 180°); luces de botón en postes alrededor del campo; gradas de baúles y cajas con asiento de tablas; ciudad
  de cartón morada en tres capas con ventanas encendidas (impostores 2D) y a los lados. La luna ya existía.
- **Luna:** rocas de fieltro y banderas de fieltro en las esquinas. **Volcán:** rocas oscuras, charcas de lava y chimeneas.
  **Discoteca:** bafles de fieltro que laten y luces de botón de colores. **Marino:** estrellas de mar y conchas; suelo exterior
  de arena oscura. **Selva:** flores de fieltro gigantes con tallo y hoja, y helechos.

Todo lo repetido es `InstancedMesh` (una por pieza: `estAssemble`). Texturas canvas: la mayor es de 1.024 × 256 (ciudad); los
azulejos de trama del suelo, ≤ 256 px. Ninguna pieza cae dentro de `|x| ≤ HL, |z| ≤ HW` (`estInvaders`, 0 en los ocho).

## Medidas

Partido de fondo (cámara lateral de espectador), 1.280 × 720, Chromium con SwiftShader. Luminancia = luma Rec. 709 (0–255)
de los píxeles del fotograma; el campo se separa con una pasada de máscara que respeta lo que lo tapa.

| Estadio | Piel C2 | Entorno previo | Entorno + piel | Fotograma sin piel → con piel | Campo | Resto | Escena | Campo / resto (mín. de 6 muestras) | Resto más claro que el campo |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Playa | 6.584 | 37.658 | 44.242 | 164.001 → 170.585 | 221 | 163 | 204 | 1,36 (1,34) | 15 % |
| Nieve | 6.024 | 49.936 | 55.960 | 165.974 → 171.998 | 232 | 177 | 216 | 1,31 (1,31) | 22 % |
| Tejado | 7.286 | 36.254 | 43.540 | 159.490 → 166.776 | 187 | 127 | 169 | 1,47 (1,46) | 20 % |
| Luna | 1.976 | 38.030 | 40.006 | 161.438 → 163.414 | 161 | 124 | 150 | 1,30 (1,30) | 20 % |
| Volcán | 1.864 | 32.984 | 34.848 | 161.075 → 162.939 | 177 | 131 | 163 | 1,35 (1,32) | 26 % |
| Discoteca | 2.896 | 35.010 | 37.906 | 160.465 → 163.361 | 164 | 103 | 146 | 1,60 (1,53) | 22 % |
| Marino | 3.320 | 40.502 | 43.822 | 164.167 → 167.487 | 189 | 154 | 178 | 1,23 (1,22) | 30 % |
| Selva | 2.648 | 63.304 | 65.952 | 163.867 → 166.515 | 172 | 131 | 160 | 1,31 (1,31) | 30 % |

- **Piel C2:** triángulos que añade `dressStadium` (las copias de cada `InstancedMesh` cuentan). Todas ≤ 7.300.
- **Entorno previo:** lo que ya dibujaban `05_render.js`, `05c_fx.js` y `05i_u09fx.js` sin contar público (111.232) ni
  jugadores (~64.000): paredes, porterías, cristal, setas, cañones U-09, paisaje.
- **Fotograma:** `renderer.info.render.triangles` (incluye la pasada de sombras, el público y los jugadores).
- **Resto más claro que el campo:** píxeles fuera del campo más claros que la media del campo (rayas crema de la pared, redes,
  focos, estandartes, chorros de luz del Marino). La media del campo supera la del resto en los ocho, también en el Tejado de noche.

## Avisos y decisiones

1. **Presupuesto de 45.000.** La piel C2 cumple en los ocho. Contando todo el entorno, cumplen Playa, Tejado, Luna, Volcán,
   Discoteca y Marino; **Nieve (55.960) y Selva (65.952) ya pasaban de 45.000 antes de C2** por geometría de otros archivos:
   los 13 muñecos de nieve de `buildScenery` (`05_render.js`; esferas de 14 × 10 y bufandas, ~13.000) y las copas de los 48
   árboles de `buildSelva` (`05c_fx.js`; 3 esferas de 12 × 9 cada uno, ~27.600). Propuesta para quien lleve esos archivos:
   instanciarlos y bajar segmentos (8 × 6), o sustituir los muñecos lejanos por los de punto de C2.
2. **Radio de la pista de hielo.** El encargo pedía el radio de `C.Stadiums.Nieve.elements` (Hielo) × KX, pero el simulador de
   la vista previa aplica el radio sin escalar (`03_sim_actions.js`: `hyp(p.x, p.z) < e.radius`, 18 studs) y `buildField` tiñe
   lo mismo. Se pinta lo que se juega (`estIceRadius`). Si se quiere la pista × KX, hay que cambiar antes la regla del simulador.
3. **Campo de la Discoteca.** `updateArcade` (`05c_fx.js`) cambia el color del campo cada fotograma con saturación 0,9; en los
   tonos azules el campo quedaba más oscuro que la grada (campo / resto mínimo 0,91). C2 sube la luminancia de ese color a
   0,78 justo antes de dibujarlo (`onBeforeRender`, conserva el tono): colores suaves y campo siempre lo más claro (mín. 1,53).
   Afecta también al evento «Disco» en los demás estadios; con el campo blanco no cambia nada.
4. **Textura del campo.** El canvas del campo lo crea `buildField` (3.136 × 1.792 px, más de 1.024); C2 solo pinta encima.
5. Sin errores de consola en escritorio ni en móvil (modo ligero), con partido real desde el menú y en partido de fondo.
   `./scripts/build.sh` en verde (350 pruebas, simulador y perfil de la vista previa correctos).

## Capturas (`docs/personajes/informes/img/`)

Por estadio: `C2_<Estadio>_juego.png` (cámara del partido), `_general.png` (vista alta), `_diagonal.png` y `_detalleN.png`.

- Playa: `C2_Playa_juego.png`, `C2_Playa_general.png`, `C2_Playa_diagonal.png`, `C2_Playa_detalle1.png` (torre), `C2_Playa_detalle2.png` (ola y hamacas)
- Nieve: `C2_Nieve_juego.png`, `C2_Nieve_general.png`, `C2_Nieve_diagonal.png`, `C2_Nieve_detalle1.png` (muñeco y edredones)
- Tejado: `C2_Tejado_juego.png`, `C2_Tejado_general.png`, `C2_Tejado_diagonal.png`, `C2_Tejado_detalle1.png` y `_detalle2.png` (cañones de fuelle), `C2_Tejado_detalle3.png` (antena)
- Luna, Volcan, Disco, Marino, Selva: `_juego`, `_general`, `_diagonal` y `_detalle1`
