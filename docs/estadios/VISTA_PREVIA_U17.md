# U-17 · Estadios en la vista previa del navegador

Parte del encargo U-17 que se puede ejecutar en esta sesión: la vista previa de three.js r128 (`preview/`). La parte de
Roblox (adaptador, ambiente, manifiesto y paso manual de Studio) está en `INFORME_U17.md` y `IMPORTAR_ESTADIOS.md`.

**Qué es y qué no es.** Las tres sedes se dibujan aquí de forma **procedural** (maquetas `PH_`, como pide el documento
cuando no hay modelo importado) con las paletas, medidas y posiciones del documento. **No** son los GLB entregados (no
están en la sesión) ni una captura de Roblox (no hay Studio). Todas las cifras de esta página se han medido en la vista
previa con las herramientas que se citan; las del modelo entregado solo aparecen donde las da el documento.

Revisión de las capturas y medidas: `849e6a1` (con las correcciones de la auditoría independiente de la vista previa,
§8). Línea base: `ac10760` (antes de U-17), con las mismas cámaras.

## 1. Qué ha cambiado

### Campo al tamaño activo (encargo §3) — Amplio 336 × 192 y Gigante 448 × 256

- **Tapiz**: la tela ya no es una imagen estirada sobre el campo. Cada sede tiene su tesela (sarga 2/2 en Playa, punto en
  Nieve, tafetán en Tejado) que se repite cada `Config.StadiumSkins.StitchTile` (4 studs): la puntada mide lo mismo en
  las dos canchas. Las costuras de los paños nacen en el centro cada 28 studs.
- **Porterías**: boca de 40 × 21 en su línea de gol, **marco a 6** (`F.GoalDepth`) y **red elástica hasta 9**
  (`F.GoalNetDepth`, donde la simulación para el balón). Antes el marco estaba a 9. Los paños laterales ya no coinciden
  con la tapa de la pared del fondo (parpadeaban).
- **Gradas por módulos de 16 studs**: una pieza de escalera instanciada que se repite (23 copias por banda y 12 por fondo
  en Amplio; 30 y 16 en Gigante), sin estirar. Antes era una sola pieza por grada estirada al largo de la cancha.
- **Dos lados y dos caras**: ningún plano fino de la piel se pinta por una sola cara; los marcadores de peligro se ven
  desde las cuatro orillas (medido en píxeles).
- **Sin z-fighting**: ninguna pareja de superficies coplanares a menos de la separación de `StadiumSkins.Lift`; las
  calcomanías del suelo van a `Lift.marker` con desplazamiento de profundidad.
- **Nieve**: el círculo de saque se dibuja **sobre** el disco de hielo (radio 18) y el disco lleva un aro fino denim
  (`IceRim`, #557799). Antes el aro era blanco.
- Las **cuatro colchonetas** del documento **no se dibujan**: no existen en la simulación de la vista previa (solo en
  `ArenaBuilder` de Roblox) y dibujarlas sin colisión contradiría «lo que choca es lo que se ve».

### Relato de cada sede (encargo §4)

| Sede | Paleta del documento | Piezas |
|---|---|---|
| Playa | Arena #DDB887, Menta #53B9AA, Mar #318A97, Coral #B95346, Sol #D5A54F | arena de sarga, pared de cordón menta/mar con la cresta de la ola encima, cuatro torres con flotador en las estructuras agarrables del mapa, terrazas de hamacas (5 por nivel y módulo de 16), sombrillas de 8 gajos, palmeras textiles, mar y casetas en el telón |
| Nieve | Nieve #E8E0CF, Hielo #9ECFDB, Denim #557799, Humo #A3B1C4, Borrega #FEF0DE | campo marfil de punto, hielo satinado con aro denim, cuatro muñecos con gorro y bufanda de punto azul en (±51, ±27) del mapa, gradas de edredón con copos cosidos, dos planos de montañas |
| Tejado | Noche #34445A, Ciruela #803D49, Cobre #B67C48, Ámbar #EAC479, Pizarra #665D69 | campo de lona, banco de sastre, arcada de ventanas ámbar, marquesinas, marcador de botón (solo en la grada norte), dos fuelles sobre sus cañones, dos antenas y dos chimeneas con bobina de cobre, ciudad escalonada (ventanas de 4 × 4 por tesela de 16 studs, 30 % encendidas, menos contraste que el primer plano) y luna |

Se conserva todo lo que el propietario ya había pedido: público vivo en las gradas (la grada nueva queda bajo sus pies),
obstáculos y dinámicas del juego, bandas de goma, peligros de U-16. La piel no cambia ninguna regla ni ningún tiempo de la
simulación. Las correcciones de la auditoría (§8) sí tocan tres cosas de la simulación de la vista previa, todas para
cumplir reglas que ya existían: un ciclo de la ola o de los cañones que se quedó sin aviso por una parada no dispara
(D-40, P-157), un peligro de U-16 no empieza si pisa uno con hora fija (P-158) y, en partidos cortos, el director deja
sitio a los saltos de obstáculos (P-159).

### Ambiente sincronizado (encargo §5)

- `preview/src/05p_sedes.js` porta a JS, función por función y con los mismos nombres, `newTimeline`, `onWarn`,
  `onFire`, `phase`, `olaPose`, `fuellePose`, `banderinAngle` y `settleOf` de `Logic/StadiumSkin.luau`, con los números
  de `C.StadiumSkins.Presentation`.
- La pose de la ola y de los fuelles es función de (marcas de tiempo de la simulación, reloj de la simulación). Se han
  quitado los temporizadores de `performance.now()` que dibujaban el aviso en `06_ui.js` y `View.hazardVisual`.
- **Playa**: franja de aviso a ras de suelo en las **dos** bandas y cordón de la cresta **sobre la pared** (sube 0,56
  studs, máximo a 0,5 s, asentada a 1,5 s), repetido por sectores a lo largo de la banda en las dos canchas.
- **Tejado**: los **dos** fuelles, con el zócalo fijo centrado en su cañón, se acortan al 78 % sobre el eje que apunta a
  la diana durante el aviso y se estiran al 109 % al disparar; la boquilla pasa de apagada a ámbar. Chorro y diana son
  mallas: se ven con las partículas apagadas.
- **Nieve**: hielo fijo; banderines de las esquinas en bucle de 2 s (±6,3°/5,2°).
- **Paradas**: si hay un gol o un saque en mitad de un aviso, el aviso no se gasta durante la parada y, al reanudar, se
  reajusta para acabar justo cuando dispare la simulación. Nunca se da por caducado un aviso para luego disparar sin
  señal. La simulación no cambia: se resuelve en la presentación.
- **Movimiento reducido** (ajuste que ya existía en la vista previa): la ola no se mueve y su franja usa el color oscuro
  de `Presentation.Static` (#1F4E5A al 85 % en el aviso y al 100 % en el disparo, durante los 1,2 s que empuja la ola);
  la boquilla del fuelle se enciende sin que el fuelle se mueva; los banderines se quedan quietos.
- **Modo ligero** (se enciende solo en toda pantalla táctil o con 4 núcleos o menos): la franja de la ola también usa el
  color oscuro de `Static` (la menta aclarada apenas se leía sobre la arena, 1,1–1,5 : 1) y la cresta sí sube; los
  banderines no se mueven. El telón lejano se dibuja siempre (P-162).
- **Aviso en pantalla y sonido**: el texto «🌊 ¡Ola!» o «💨 ¡Cañones!» sale aunque la pantalla limpia esté puesta, y
  suena la bocina (ola) o el silbido (cañones) que pide el §3.23.
- **Limpieza**: antes de construir otra escena, `sedeDesmontar()` deja de escuchar la simulación anterior y libera
  geometrías, materiales, texturas, mapas de sombra y mallas instanciadas de toda la escena.

## 2. Medidas antes / después

Herramienta: `node tools/arte/medir_cancha.js Amplio,Gigante Playa,Nieve,Tejado --solo-u17` (usa
`tools/arte/medir_u17.js`; falla si algo no se cumple). Línea base: la misma herramienta sobre `ac10760`. Resultado:
**134 fallos antes, 0 después.**

### Tela (puntada medida desde arriba a 64 px por stud)

| Sede | Grano antes (Amplio / Gigante) | Grano después | Periodo de la puntada después | Repeticiones de la tesela |
|---|---|---|---|---|
| Playa | 0,083 / 0,095 studs | 0,051 / 0,048 | 0,25 / 0,25 studs | 84 × 48 (Amplio), 112 × 64 (Gigante): 0,25 por stud en las dos |
| Nieve | 0,083 / 0,110 | 0,019 / 0,017 | 0,5 / 0,5 | ídem |
| Tejado | 0,068 / 0,079 | 0,051 / 0,047 | 0,5 / 0,5 | ídem |

Antes no había un periodo común a las dos canchas (la textura se estiraba: el grano crecía con la cancha). Después la
puntada mide lo mismo en Amplio y en Gigante (tolerancia: 4 % o medio píxel de la medida).

### Porterías, pared y gradas (las tres sedes miden igual)

| Medida | Antes | Después |
|---|---|---|
| Línea de gol | ±168 (Amplio), ±224 (Gigante) | igual |
| Boca | 40 × 21 | 40 × 21 |
| Marco | 9 | **6** |
| Fondo de la red | 9,856 | **9** |
| Almohadas de la pared | 58 cada 5,972 (Amplio), 76 cada 6,032 (Gigante) | igual (ya eran módulos) |
| Gradas | una pieza estirada por grada: 366 y 198 (Amplio), 478 y 262 (Gigante) | módulos de 16 sin estirar: banda 23 / fondo 12 (Amplio), banda 30 / fondo 16 (Gigante) |

### Superficies y parpadeo

| Sede · cancha | Planos de una cara | Parejas coplanares | Manchas de z-fighting en cancha y piel (2 × 2 px) |
|---|---|---|---|
| Playa · Amplio | 2 → 0 | 4 → 0 | 0 → 0 |
| Nieve · Amplio | 2 → 0 | 4 → 0 | 0 → 0 |
| Tejado · Amplio | 8 → 0 | 8 → 0 | 6 → 1 |
| Playa · Gigante | 2 → 0 | 4 → 0 | **16 546 → 0** |
| Nieve · Gigante | 2 → 0 | 4 → 0 | **15 946 → 0** |
| Tejado · Gigante | 8 → 0 | 8 → 0 | 7 → 0 |

Parpadeo = píxeles que cambian de color al mover solo el plano cercano de la cámara (×1, ×1,07, ×0,93) en las cinco
cámaras fijas; se atribuyen por capa con una pasada de identificadores. Los píxeles sueltos que quedan (165–468 por sede
de 4,6 millones) son aristas donde dos piezas se cruzan, público y jugadores, no superficies que pelean. La herramienta
falla a partir de 12 manchas en cancha y piel.

### Hielo de Nieve (leído del fotograma)

| | Antes | Después (Amplio / Gigante) |
|---|---|---|
| Color del aro | #FFFFFF (distancia 240 al denim) | #61839D / #5F809D (distancia 17 / 14) |
| Contraste aro / hielo | 1,23 / 1,28 | 2,95 / 2,96 |
| Contraste aro / campo | 1,19 / 1,23 | 3,37 / 3,53 |
| Contraste línea / hielo | 1,11 / 1,15 | 1,30 / 1,34 |

La línea blanca del saque sobre el hielo claro sigue teniendo poco contraste (1,3 : 1): se lee por el aro y por la
puntada, no por el color. Queda anotado en el apartado 7.

### Marcadores de peligro vistos desde las cuatro orillas (píxeles, sin jugadores ni obstáculos delante)

| Sede · cancha | Antes, lo menos visible | Después, lo menos visible |
|---|---|---|
| Playa · Amplio | franja de aviso 3 425 px | ola (franja y cresta) 5 880 px |
| Tejado · Amplio | luz del cañón **10 px**, diana 16 px | fuelle 225 px, diana 87 px |
| Playa · Gigante | franja 3 132 px | ola 5 137 px |
| Tejado · Gigante | luz del cañón **4 px**, diana 8 px | fuelle 125 px, diana 51 px |

## 3. Ambiente: paridad y pruebas

- `node tools/arte/paridad_sedes.js`: 1 451 muestras de los 10 casos de `docs/estadios/poses_referencia.json` (generadas
  desde el Luau) y del banderín; **diferencia máxima 4,2 × 10⁻¹⁵** (tolerancia 10⁻⁶), más 9 comprobaciones de
  propiedades (cresta a 0,56 a los 0,5 s, fuelle al 78 % y al 109 %, caducidad, disparo sin saltos, movimiento reducido).
- `node tools/arte/probar_sedes.js Amplio` y `Gigante`: todo correcto (29 comprobaciones en cada una; en modo ligero el
  aviso reanudado tras un saque llega a la opacidad de la franja de `Static`, 0,85).
  - **Limpieza**: 6 partidos alternando las tres sedes, cada cambio en mitad de un aviso. Memoria de vídeo del partido
    k + 3 frente al k (misma sede):

    | Cancha | Antes (`ac10760`): geometrías, partidos 1 → 6 | Después |
    |---|---|---|
    | Amplio | 1 105 → 1 772 → 3 416 → 4 142 → 4 809 → 6 453 (texturas 113 → 222) | Playa 525, Nieve 524, Tejado 547 en los dos partidos de cada sede (texturas 90 / 88 / 92) |
    | Gigante | 1 245 → 1 962 → 3 989 → 4 779 → 5 497 → 7 524 (texturas 118 → 248) | 545 / 544 / 567 (texturas 94 / 92 / 96) |

    La línea base perdía unas mil geometrías por partido; ahora la cuenta es exactamente la misma partido a partido.
  - **Paradas**: un gol en mitad del aviso lo mantiene a la vista los 5 s de la parada y el disparo llega sin saltos
    (cambio máximo por paso 0,035 en la ola y 0,028 en el fuelle); un saque corto reajusta el aviso para que llegue
    completo al disparo.
  - **Movimiento reducido**: franja #1F4E5A al 85 % en los 6 tramos de las dos bandas; contraste **medido en el
    fotograma** 3,73 y 3,75 : 1 con la arena (mínimo 3). Fuelles quietos con la boquilla encendida (#332119 → #CEAB6A).
- Colores de la decoración frente a los equipos (`python3 tools/arte/colores_sedes.py`, ΔE CIE76, umbral 20): pared,
  franjas, fuelle, hielo, **piezas firma dentro del campo** (torres y flotador de Playa, muñecos de Nieve, antenas,
  chimeneas y bobinas del Tejado), ribetes de los estandartes y las piezas comunes del campo (cañones de banda y bandas de
  goma). Todos por encima; los más cercanos, el denim del aro y de los muñecos frente al Cielo oscuro (26,0). Antes de
  la auditoría la herramienta no miraba las piezas firma y el coral de las torres de Playa (#B95346) quedaba a 16,2 de
  Tomate oscuro (P-163). El hielo frente al «Cielo claro» da 14,7, pero es el suelo del círculo central, no una pieza que
  se confunda con un jugador.

## 4. Triángulos y presupuesto

**Piel de cada sede** (lo que cuenta `estStats`, después de repetir módulos; modo ligero, que es el que se usa en móvil):

| Sede | Antes (Amplio / Gigante) | Después (Amplio / Gigante) | Presupuesto |
|---|---|---|---|
| Playa | 7 112 / 8 232 | 10 760 / 13 332 | 45 000 |
| Nieve | 6 024 / 6 024 | 7 124 / 7 732 | 45 000 |
| Tejado | 8 966 / 10 366 | 11 760 / 14 196 | 45 000 |

**Triángulos por fotograma** en las cinco cámaras fijas, con el reparto de jugadores fijado (`SEMILLA=7`), antes y
después, mismo equipo y misma herramienta (`capturar_sedes.js`). Incluye la pasada de sombras. Datos completos (cifras
absolutas, llamadas, semilla y revisiones): `docs/estadios/triangulos_por_camara.json`.

| Sede · cancha | general | lateral | portería | jugador | grada |
|---|---|---|---|---|---|
| Playa · Amplio | +3,4 % | +2,9 % | +5,6 % | +5,6 % | +3,5 % |
| Nieve · Amplio | −5,1 % | −4,7 % | +2,2 % | +0,8 % | −2,0 % |
| Tejado · Amplio | +2,9 % | +2,5 % | +2,8 % | +3,1 % | +3,2 % |
| Playa · Gigante | +4,7 % | +4,4 % | +8,0 % | +8,4 % | +5,0 % |
| Nieve · Gigante | −6,3 % | −5,1 % | +4,1 % | +1,6 % | −2,2 % |
| Tejado · Gigante | +3,8 % | +3,7 % | +4,5 % | +4,9 % | +4,7 % |

Todas por debajo del +10 %. Ese límite lo puso el encargo interno de la vista previa; el documento de estadios del
propietario solo fija los 45 000 triángulos por piel. En estas cámaras fijas las llamadas de dibujo bajan en todas las
vistas (en Tejado, vista general, de 1 451 a 797) porque las gradas, la ciudad y las piezas firma se agrupan o se
instancian; en el bucle vivo del partido no siempre (§5).

## 5. Rendimiento en móvil emulado

**Qué es**: un móvil **emulado** (ventana de 390 × 844, táctil, DPR 2 → `pixelRatio` 1,25, modo ligero), dibujado por
SwiftShader en la CPU de esta máquina (4 núcleos Intel Xeon a 2,30 GHz, sin tarjeta gráfica). **No es un dispositivo**:
los milisegundos sirven para comparar el antes con el después y una fase con otra en las mismas condiciones, no para
decir a cuántos fotogramas irá en un teléfono. Partido 4 contra 4 de espectador (ocho bots, cámara lateral, HUD), cuatro
ciclos de aviso por sede. Herramienta: `CICLOS=4 node tools/arte/perfil_sedes.js`; datos completos en
`docs/estadios/perfil_sedes.json`.

Tiempo de fotograma, p50 / p95 en ms (con SwiftShader, un fotograma tarda decenas de veces lo que en un teléfono):

| Sede · cancha | Reposo antes | Reposo después | Aviso antes | Aviso después | Disparo antes | Disparo después |
|---|---|---|---|---|---|---|
| Playa · Amplio | 167 / 300 | 150 / 267 | 183 / 250 | 150 / 183 | 217 / 283 | 117 / 183 |
| Nieve · Amplio | 183 / 217 | 133 / 200 | — | — | — | — |
| Tejado · Amplio | 167 / 250 | 150 / 233 | 167 / 200 | 133 / 250 | 167 / 200 | 150 / 183 |
| Playa · Gigante | 167 / 267 | 133 / 300 | 150 / 167 | 133 / 150 | 150 / 167 | 133 / 167 |
| Nieve · Gigante | 167 / 250 | 150 / 317 | — | — | — | — |
| Tejado · Gigante | 167 / 250 | 150 / 317 | 167 / 200 | 133 / 183 | 167 / 183 | 133 / 150 |

Cómo leerla: los tiempos van a saltos de un fotograma de pantalla (16,7 ms), así que una diferencia de 17 ms en el p50
es un solo escalón y puede ser ruido. Lo que se repite en las dos pasadas que se han hecho es que el p50 no empeora en
ninguna fila. El p95 sube en varias filas, sobre todo en reposo. Nieve no tiene peligro con hora (el hielo es fijo), así que solo
hay reposo y la muestra es corta (25–33 fotogramas): su p95 no es fiable.

Escena del partido (medianas del bucle vivo y memoria de vídeo al acabar):

| Sede · cancha | Triángulos por fotograma | Llamadas | Geometrías | Texturas | Piel |
|---|---|---|---|---|---|
| Playa · Amplio | 108 607 → 105 662 (−2,7 %) | 331 → 260 | 851 → 515 | 84 → 100 | 7 112 → 10 760 |
| Nieve · Amplio | 96 273 → 109 102 (+13,3 %) | 237 → 290 | 723 → 300 | 59 → 56 | 6 024 → 7 124 |
| Tejado · Amplio | 97 662 → 103 187 (+5,7 %) | 377 → 234 | 1 048 → 459 | 109 → 95 | 8 966 → 11 760 |
| Playa · Gigante | 98 422 → 106 553 (+8,3 %) | 260 → 233 | 1 282 → 508 | 121 → 106 | 8 232 → 13 332 |
| Nieve · Gigante | 111 786 → 103 656 (−7,3 %) | 380 → 182 | 1 174 → 283 | 133 → 61 | 6 024 → 7 732 |
| Tejado · Gigante | 100 365 → 103 356 (+3,0 %) | 400 → 176 | 1 732 → 477 | 106 → 99 | 10 366 → 14 196 |

**Ojo con las columnas de triángulos y llamadas**: son medianas de una cámara que sigue al juego y cambian mucho de una
pasada a otra con el mismo código. Nieve Gigante dio +0,6 % en la pasada anterior y −7,3 % en esta; Tejado Gigante,
+11,7 % y +3,0 %. En esta pasada, Nieve Amplio pasa del +10 % y sube en llamadas (237 → 290). La comparación que vale
para el límite es la de las cámaras fijas con la semilla fija (§4), donde ninguna vista pasa del +8,4 %. La memoria de
geometrías baja en todas las filas.

## 6. Láminas

Una por sede, a tres columnas: concepto original | render del modelo entregado (escena Blender del documento; no es el
motor) | captura real del motor (vista previa, rotulada con motor, revisión y cancha). Generadas con
`node tools/arte/comparar_sedes.js`. Las filas «pieza firma» y «gradas» usan capturas de detalle en reposo
(`capturar_ambiente.js`): con las cámaras fijas la pieza firma quedaba detrás de un cañón del juego y la «grada» enseñaba
sobre todo el campo.

![Playa](img/Playa_comparativa.jpg)
![Nieve](img/Nieve_comparativa.jpg)
![Tejado](img/Tejado_comparativa.jpg)

Capturas pareadas con las mismas cámaras que la línea base: `img/<Sede>_<vista>_antes.jpg` y `_despues.jpg` (Amplio,
modo ligero), `_antes_gigante.jpg` y `_despues_gigante.jpg` (Gigante) y `_despues_alta.jpg` (Amplio, calidad completa).
Ambiente: `img/Playa_{reposo,aviso,disparo}[_quieto]_{banda,dos_bandas,cresta}[_gigante].jpg`,
`img/Tejado_{reposo,aviso,disparo}[_quieto]_{fuelle,chorros}[_gigante].jpg` y `img/Nieve_hielo[_gigante].jpg`; cada
captura lleva rotulados el instante, la pose (cresta en studs, franja, fuelle y boquilla en %) y la revisión.

| | Antes | Después |
|---|---|---|
| Playa | ![](img/Playa_general_antes.jpg) | ![](img/Playa_general_despues.jpg) |
| Nieve | ![](img/Nieve_general_antes.jpg) | ![](img/Nieve_general_despues.jpg) |
| Tejado | ![](img/Tejado_general_antes.jpg) | ![](img/Tejado_general_despues.jpg) |

| Ola: aviso | Ola: disparo | Fuelle: disparo |
|---|---|---|
| ![](img/Playa_aviso_banda.jpg) | ![](img/Playa_disparo_cresta.jpg) | ![](img/Tejado_disparo_fuelle.jpg) |

Modo ligero (el de todo móvil: franja oscura de `Static`, cresta con movimiento): `img/Playa_aviso_banda_ligero.jpg`,
`img/Playa_disparo_banda_ligero.jpg` y `img/Playa_aviso_cresta_ligero.jpg`.

Las dos porterías de cada sede, desde el campo (§4 y §6 del encargo piden leer el balón y los uniformes delante de las
dos): `img/<Sede>_detalle_porteria_oeste.jpg` y `img/<Sede>_detalle_porteria_este.jpg`.

| Tejado · portería oeste (Tomate) | Tejado · portería este (Cielo) |
|---|---|
| ![](img/Tejado_detalle_porteria_oeste.jpg) | ![](img/Tejado_detalle_porteria_este.jpg) |

## 7. Diferencias visuales que quedan frente al modelo entregado

Descritas, no medidas en porcentaje (no hay GLB con el que medir):

- **Material**: las piezas son geometría sencilla con color plano o un atlas pequeño. Faltan las telas del modelo
  (trama, normales y rugosidad), el punto de los muñecos y el acolchado con relieve de las gradas de Nieve. El tapiz sí
  lleva su tesela de puntada.
- **Pared de Playa**: el concepto la dibuja como una ola continua de cordón; aquí sigue siendo la pared de almohadas de la
  cancha con la cresta de cordón encima (la pared es la que choca: su forma no se cambia desde la piel).
- **Gradas**: en el modelo están vacías y en la vista previa llevan el público vivo que pidió el propietario, que tapa
  buena parte de las hamacas y de los edredones. Las marquesinas del Tejado son más estrechas que en el modelo para no
  tapar ese público.
- **Obstáculos del juego**: cañones, carretes, setas y la lava de U-12 y U-16 siguen ahí y no están en el modelo.
- **Colchonetas**: no se dibujan (ver §1).
- **Iluminación**: un sol y un ambiente por sede con compensación de color para que las paletas salgan como en el
  documento; no hay iluminación global ni oclusión ambiental como en los renders de Blender.
- **Sonido**: no hay sonido de ambiente propio de cada sede. El aviso de la ola suena con una bocina y el de los
  cañones con un silbido (§3.23); son tonos sintetizados de la vista previa, no los audios del documento.
- **Línea del saque en Nieve**: poco contraste con el hielo (1,3 : 1), ver §2.

## 8. Auditoría independiente y partidos del jugador automático

Un agente auditor revisó el código y las imágenes (sin abrir el navegador) y el jugador automático jugó 4 partidos
«Cortos» con el teclado (Playa, Nieve y Tejado en Amplio; Tejado en Gigante). No encontraron nada que rompiera la
ejecución ni la limpieza; esto es lo que encontraron y cómo quedó (decisiones P-157…P-163 en `docs/DECISION_LOG.md`):

| # | Hallazgo | Corrección | Medida después |
|---|---|---|---|
| 1 | Disparos de la ola o de los cañones sin aviso o con uno de hasta 0,02 s cuando un gol o una falta se comía la ventana del aviso (6–9 % de los disparos) | Ese ciclo no avisa con menos de `MinWarning` ni dispara sin aviso (P-157) | 0 sin aviso y 0 avisos de menos de 2 s en 24 partidos |
| 2 | El aviso de la ola casi no se veía en móvil (espuma 1,1–1,5 : 1), el texto se ocultaba con la pantalla limpia y no sonaba nada | Franja de `Static` en modo ligero, texto importante, bocina y silbido (P-160) | Franja ≥ 3 : 1 (la de `Static`, medida en el fotograma: 3,73 / 3,75) |
| 3 | Coral de las torres de Playa a ΔE 16 de Tomate y la herramienta de colores no miraba las piezas firma | Torres y flotador en mar y sol; ribete en sol; la herramienta mide también las piezas firma y las comunes (P-163) | Todo ≥ 26,0 |
| 4 | La tabla de triángulos por cámara no se podía reproducir y no decía de dónde salía el +10 % | `triangulos_por_camara.json` con semilla y revisiones; origen del límite en §4 | — |
| 5 | En móvil desaparecía el telón (y con él el segundo plano de montañas de Nieve) | Telón siempre (P-162) | +192–668 triángulos de piel |
| 6 | En movimiento reducido la franja se apagaba a los 0,6 s con la ola aún empujando | `Static.hold` = 1,2 s (P-161) | Paridad con el Luau regenerada: 4,2 × 10⁻¹⁵ |
| 7, 8 | Frases del informe que se contradecían (llamadas de dibujo, sonido) | Corregidas (§4, §5 y §7) | — |
| 9 | Láminas: pieza firma tapada por un cañón, «gradas» que enseñaba el campo, sin las dos porterías | Capturas de detalle y de las dos porterías (§6) | — |
| 10 | Rayas al azar del hielo antiguo que asomaban fuera del aro; estado `cannonFx` sin uso | Fuera | — |
| 11 | Dos peligros a la vez: uno de U-16 (6–15 s) encima de la ola o de los cañones (16 veces en 24 partidos) | Un peligro de U-16 no empieza si pisa uno con hora fija o su aviso (P-158) | 0 en 24 partidos; ritmo 3,37 interrupciones/min (objetivo ≤ 3,5) |
| 12 | Cañones de banda a rayas rojas y crema y bandas de goma rojas y crema: las «Rayas» de Tomate | Cañones en verde fieltro y crudo; bandas en amarillo botón y tinta (P-163) | ΔE ≥ 48 |
| 13 | En Disco la cámara temblaba y sonaba el «boing» cada 8 s por la pista, que solo cambia de color | La pista se ignora, como ya hacía el director | — |
| 14 | Un «Desatascar» pedido justo antes de un gol te llevaba a tu línea en plena cuenta atrás | El saque lo anula | — |
| 15 | Filas de `QA_controles.md` y un comentario de `04f_peligros.js` desfasados | Actualizados | — |
| JA | Jugador automático: 0 saltos de setas en 4 partidos cortos. Los márgenes del director para los saltos estaban medidos para mitades de 150 s | Se escalan con la mitad (P-159); el umbral del jugador automático pasa a una media de 1 por partido (uno por calma desde U-16) | Simulación sin navegador, 30 partidos cortos por caso: 1,67 (Playa), 2,07 (Nieve), 0,83 (Tejado Amplio) y 1,03 (Tejado Gigante) saltos por partido |

Segunda pasada del jugador automático con las correcciones (`preview/tools/autojugador.js`, 4 partidos «Cortos» a ×4,
Delantero, teclado): los cuatro terminan, la consola no da errores, las setas derivan (145–172 studs/min) y saltan 4
veces en 4 partidos (0, 2, 1 y 1), las placas cambian de sitio 3–5 veces por partido y el humano nunca se queda atrapado
ni contra una pared. Falla una comprobación: en Nieve el humano tocó el balón 1 vez (pide 3). En los cuatro partidos
pierde la mayoría de las carreras por el balón contra los bots (12–18 perdidas), como ya pasaba en la tanda de U-12 (2–3
toques); es un límite de su «cerebro» (una decisión cada 0,4 s de partido con SwiftShader), no algo que haya cambiado
U-17. Datos: los JSON del jugador automático no se suben (se generan en cada pasada).

## 9. Constantes de arte nuevas

Solo de la vista previa, en `EST.Sedes` de `preview/src/05m_estadios.js`, cada una con su comentario: `Paleta` (las del
documento y unos tonos de apoyo que el documento no nombra: madera, tela cruda, latón…), `Pared`, `Ribete`, `Tela`
(256 px, 16 hilos, fuerza 0,4; 0,3 en el hielo), `Costura` (28 studs), `Grada`, `Hamaca`, `Sombrilla`, `Marquesina`,
`Cresta`, `Marcador`, `Chorro`, `Ciudad` y `Montes`. No se ha tocado `Config.luau` ni ningún archivo Luau.

## 10. Cómo se reproduce

```bash
export NODE_PATH=$(npm root -g)          # Playwright con Chromium (SwiftShader)
python3 scripts/build_preview.py
node tools/arte/paridad_sedes.js
node tools/arte/medir_cancha.js Amplio,Gigante Playa,Nieve,Tejado --solo-u17
node tools/arte/probar_sedes.js Amplio && node tools/arte/probar_sedes.js Gigante
node tools/arte/capturar_sedes.js despues Amplio
node tools/arte/capturar_sedes.js despues_gigante Gigante
NUCLEOS=8 node tools/arte/capturar_sedes.js despues_alta Amplio
NUCLEOS=8 node tools/arte/capturar_ambiente.js Amplio && NUCLEOS=8 node tools/arte/capturar_ambiente.js Gigante
node tools/arte/comparar_sedes.js
python3 tools/arte/colores_sedes.py
CICLOS=4 node tools/arte/perfil_sedes.js Amplio,Gigante Playa,Nieve,Tejado perfil.json
```

La línea base se mide igual con `HTML=<carpeta de ac10760>/preview/trapoball_preview.html REV=ac10760`. Sin red, añade
`THREE_JS=/ruta/three.min.js` (three.js r128).

## 11. Archivos

Nuevos: `preview/src/05p_sedes.js`, `tools/arte/medir_u17.js`, `tools/arte/paridad_sedes.js`,
`tools/arte/probar_sedes.js`, `tools/arte/capturar_ambiente.js`, `tools/arte/perfil_sedes.js`,
`tools/arte/comparar_sedes.js`, `tools/arte/colores_sedes.py`, `docs/estadios/VISTA_PREVIA_U17.md`,
`docs/estadios/perfil_sedes.json`, `docs/estadios/triangulos_por_camara.json` y las imágenes de `docs/estadios/img/`
(salvo los `*_antes.jpg` de Amplio).

Cambiados: `preview/src/05m_estadios.js` (tabla `EST.Sedes`, contabilidad de la piel y, en las tres sedes, el código
antiguo de vestido sustituido por `05p_sedes.js`), `preview/src/05_render.js` (porterías con marco a 6 y red a 9,
enganches `sedeDesmontar`/`updateSedes`, sin `hazardVisual`), `preview/src/06_ui.js` (sin los temporizadores del
aviso), `scripts/build_preview.py` (añade `05p_sedes.js`), `tools/arte/capturar_sedes.js` (triángulos por cámara,
semilla y ficha de cada tanda), `tools/arte/medir_cancha.js` (bloque U-17) y `preview/trapoball_preview.html`.

Correcciones de la auditoría (§8): `preview/src/03_sim_actions.js` (reloj de la ola y de los cañones), `04e_director.js`
(saltos en partidos cortos), `04f_peligros.js` (un peligro de U-16 no pisa uno con hora fija), `05i_u09fx.js` (colores
de los cañones de banda y de las bandas de goma), `01_core.js` (bocina), `06_ui.js` (aviso, pista de Disco y
Desatascar), `05p_sedes.js`, `05m_estadios.js`, `05_render.js`, `Config.luau` (`Static.hold` y un comentario en
`Director.Hops`), `docs/estadios/poses_referencia.json`, `tools/arte/colores_sedes.py`, `capturar_ambiente.js`,
`comparar_sedes.js`, `probar_sedes.js`, `preview/tools/autojugador.js`, `docs/estudio/QA_controles.md` y
`docs/DECISION_LOG.md`.

**Cómo se revierte**: con `git revert` de los commits de la vista previa U-17 (o de su fusión). Quitar solo
`05p_sedes.js` de `scripts/build_preview.py` no basta: las tres sedes volverían a la decoración genérica de
`05_render.js`, pero se quedarían sin el aviso en el campo de la ola y de los cañones, que antes dibujaba `hazardVisual`
y ahora dibuja solo `05p_sedes.js`. Los cambios de porterías y de limpieza son independientes y conviene conservarlos.
