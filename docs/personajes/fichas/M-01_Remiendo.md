# Ficha M-01 · Oso «Remiendo»

| Campo | Valor |
|---|---|
| ID | M-01 |
| Clase (§6.2) | **Cabeza** (orejas, hocico y lienzo propios; de cuello a pies, el cuerpo del M-00) |
| Referencias | REF-02 (giro), REF-03 (despiece y tres primeros planos de punto), REF-04 (seis poses) |
| Look de serie | Cuerpo «Chaleco de Remiendo» (chaleco de punto con peto rojo y estrella, pantalón corto con remiendo, botas de punto) · Bufanda de Punto Rojo (cuello) · Bandolera con Riñoneras (cintura) |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

Convenciones de medida, frontal (4,4 studs²), brazalete y envolvente: ver `M-00_Blandito.md` §0.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Lectura de la lámina |
|---|---|---|---|
| Cabeza | Esfera 2,1 (malla propia con costura central) | 3,9–6,0 | REF-02: cabeza algo más ancha que alta; se respeta la esfera de 2,1 [CANON] |
| Orejas (2) | Disco de 0,8 de diámetro y 0,3 de grueso; interior de 0,5 | Centro a 5,95, x = ±0,86, inclinadas 25° hacia fuera | Asoman 0,35 sobre la coronilla y 0,21 por cada lado. Borde crema cosido (REF-02/03) |
| Hocico | Elipse 1,0 × 0,7, sobresale 0,3 | Centro a 4,55 | Ocupa el tercio inferior de la cara como en REF-03 |
| Nariz | 0,26 × 0,18, botón negro | Arriba del hocico, a 4,78 | — |
| Marcas «xx» cosidas | Dos cruces de 0,14 | Frente, sobre el ojo derecho del jugador, a 5,55 | Se conservan como marca del molde (REF-02) |
| Cola | — | — | **La lámina no la muestra** (ni perfil ni espalda); la bola blanca del despiece es el relleno. Ver CH-01-3 |
| Bufanda (accesorio) | Anillo de 0,3 de grueso, Ø exterior 2,4; extremo de 0,45 × 1,2 con flecos de 0,25 | Cuello, 3,8–4,2; extremo sobre el hombro derecho del jugador | En REF-02 el extremo vuela hacia fuera: en juego cuelga pegado al hombro |
| Bandolera (accesorio) | Correa de 0,2 de ancho (0,15 en partido), hebilla 0,25 × 0,22 | Del hombro izquierdo a la cadera derecha | REF-02/03 |
| Cinturón y riñoneras (mismo accesorio) | Cinturón 0,2 de alto; riñonera 0,5 × 0,45 × 0,25 (×2) | Cintura 1,9; riñoneras en las caderas | En la lámina una riñonera queda delante: en partido pasa al costado |

**Envolvente (look de serie, en reposo)**

| Medida | Valor | Pieza que la fija |
|---|---|---|
| Altura total | **6,35** (≤ 7,2) | Orejas |
| Ancho total | **2,9** (≤ 3,4) | Extremo de la bufanda (−1,45) y riñonera (+1,35); orejas ±1,26 |
| Cola | 0 (o 0,2 si se aprueba CH-01-3) | — |

## 2 · Paleta y telas

| Zona | Hex (lámina) | Tela (§6.5) | Nota |
|---|---|---|---|
| Pelaje | #8E4F27 (luz #A8642F, sombra #6A3A1C) | Punto grueso | Ver la revisión frente a Don Relleno: propuesta #8A4A24 (canela) |
| Hocico | #E3C298 | Punto grueso | Más claro que el hocico de Don Relleno (#D9A77A) |
| Interior de orejas | #C79466 con ribete #E8D0A8 | Punto grueso | — |
| Ojos y nariz | #1E1714 | Botón (pintado con brillo) | — |
| Estrella del ojo (lámina) | #F2B81E | Fieltro | **Sale del ojo** (C-02); se queda en el peto |
| Costuras | #E0A530 | Pintadas, puntada de 0,15 | Hilo mostaza muy visible en REF-03 |
| Peto | #B8232A | Fieltro | En partido: frontal del equipo |
| Estrella del peto | #F2C21E | Fieltro | Amarillo Botón #FFC23C (ΔE < 6) |
| Bufanda | #B8232A | Punto grueso | Candidato a Rojo Trapo #C8323A (medir ΔE) |
| Bandolera, cinturón, riñoneras | #5A3A22, hebillas #C9A04A | Cuero cosido | — |
| Remiendo del pantalón | #8C8E4A con «x» crema | Fieltro | — |
| Vendas de los brazos | #E4C9A0 | Punto grueso | La del brazo superior izquierdo es el **brazalete** en partido |

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza, orejas (y orejas plegadas), hocico, nariz, marcas «xx», lienzo | Molde | `molde` |
| Textura de pelaje para el cuerpo común (brazos, piernas, manos) | Molde | `molde` |
| Chaleco con peto y estrella, vendas de brazos, pantalón con remiendo, botas | Cuerpo | `cuerpo` |
| Bufanda de Punto Rojo (anillo + extremo como pieza aparte para el muelle) | Accesorio | `cuello` |
| Bandolera con Riñoneras (correa, hebilla, cinturón, 2 riñoneras) | Accesorio | `cintura` |
| Frontal, manoplas, brazalete | Zonas reservadas (del M-00) | — |

## 4 · Versión de partido (§6.4)

- Frontal: el chaleco y el peto toman el color y el patrón del equipo; **la estrella del peto se quita** (como la «R» del robot).
- Manoplas (garras de punto en la lámina) al color del equipo. Brazalete: la venda del brazo superior izquierdo.
- **Bandolera:** correa de 0,15 que cruza el frontal (cumple QA-47, no hace falta pasarla a la espalda).
- **Cinturón:** baja a 1,82 (de 1,74 a 1,90), sobre la cintura del pantalón: fuera del frontal.
- **Riñoneras:** las dos en los costados (x = ±1,15, giradas 70°), sobresalen 0,25 (≤ 0,3).
- **Bufanda:** solo el anillo; el extremo pasa a la espalda, sobre el omóplato derecho (x = −0,8, 0,6 de largo), sin tapar la
  etiqueta del número (x = ±0,45).
- Accesorios en partido: 2 de 3.

| Pieza sobre el frontal | Medida | Área | % del frontal |
|---|---|---|---|
| Correa de la bandolera | 0,15 × 2,69 (diagonal) | 0,40 | 9,2 % |
| Hebilla (lo que no pisa la correa) | 0,25 × 0,22 | 0,02 | 0,5 % |
| Anillo de la bufanda | 0,05 × 2,0 | 0,10 | 2,3 % |
| Cinturón y riñoneras | fuera del frontal | 0 | 0 % |
| **Total** | | **0,52** | **12,0 %** (≤ 15 %) |

Para comparar: el look de serie tapa ≈ 26 % (correa de 0,2, cinturón delante y riñonera delantera); por eso se adapta.

## 5 · Lienzo de rostro (§6.6)

- Zona: franja entre 4,3 y 5,6, por encima del hocico; la boca va **sobre el hocico**. UV: cuadrante superior izquierdo del
  atlas de cabeza (256 px), con el hocico desplegado en su parte baja.
- Ojos: centros a **5,15**, x = ±0,42, caja de 0,4. Boca: a **4,45** sobre el hocico, caja de 0,45 × 0,25.
- Tinta: #1E1714 (contraste ≈ 3,4:1 sobre el pelaje; suficiente porque los ojos son botones con brillo).
- Marcas fijas del molde (no son expresión): las dos «x» de la frente. La ceja de fieltro de la lámina forma parte de la
  expresión, no del molde.

| Reacción | Cómo se ve en Remiendo |
|---|---|
| Ojos de Espiral | Espirales de 0,38 en tinta en las cajas de los ojos; boca ondulada sobre el hocico |
| Sorpresa «O» | Botones más grandes (0,36) con brillo; «O» de 0,2 × 0,24 bajo la nariz |
| Ceño de Capitán | Cejas de fieltro de 0,35 inclinadas 20° hacia dentro a 5,45 (la ceja de REF-02, pero en los dos ojos) |
| Estrellas en los Ojos | Estrellas amarillas de 0,42 con contorno tinta: el único momento en que hay estrella en los ojos |
| Dormilón | Arcos hacia abajo de 0,32; boca pequeña sobre el hocico |

## 6 · Sombreros (§6.3)

Orejas en los lados de la coronilla: los sombreros pequeños caben entre ellas; los que cubren la coronilla usan las **orejas
plegadas** (malla propia, pegadas hacia atrás, punta a 6,1).

| Accesorio de cabeza | Comportamiento |
|---|---|
| Gorra de Visera, Diadema de Sudor, Corona de Cartón, Hélice de Gorro, Flor de Playa, Antenas de Limpiapipas, Orejeras | Por encima |
| Gorro con Pompón (de serie en el inventario), Gorro de Baño, Casco Vikingo de Fieltro, Sombrero de Paja | Aplasta |
| Casco de Burbuja | Aplasta (orejas plegadas dentro de la burbuja) |
| Cascos de Balón (del panda) | Por encima (el arco pasa entre las orejas) |
| Gafas de Bucear (rostro) | Compatible: se apoyan en el hocico |

**Prohibido en este molde:** Silbato Colgante (§6.13: Remiendo nunca lleva silbato) y cualquier gorra roja con letra.
El Vestidor lo marca como «Incompatible: es cosa de Don Relleno».

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «Cada remiendo es un partido que no me rendí.»
2. «Si te caes, te presto mi bufanda; si me caigo yo, me la ato más fuerte.»
3. «Llevo de todo en las riñoneras: hilo, botones y ganas de jugar.»

## 9 · Animaciones firma

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Puños de Remiendo | 3,0 s | REF-04, pose 4 (brazos en V) | 0–0,4 se encoge; 0,4–1,2 salta abriendo los puños en V, la bufanda ondea; 1,2–3,0 dos puñetazos alternos al aire y se planta |
| Gesto | Puño al Pecho | 1,0 s | REF-04, pose 5 | Se lleva la manopla al peto y asiente una vez (sin pulgar: la manopla común no tiene dedos) |
| Pose | Guardia de Portero | 2,0 s | REF-04, pose 3 | Piernas abiertas y agachado, brazos abiertos, balanceo de lado a lado |
| Victoria | Vuelta de Honor | 3,0 s | REF-04, pose 2 (carrera) | Trota en el sitio con un puño delante y termina con saludo a la frente (pose 6) |
| Derrota | Remendar | 3,0 s | Sin lámina (se define por escrito) | Se sienta, se mira el remiendo del pantalón, le da dos palmaditas y se levanta asintiendo |

Movimiento secundario (solo cliente): extremo de la bufanda y orejas (muelle suave, apagado en gama baja).

## 10 · Colección sugerida

Los del Estante (sin precio; la economía se decide al final).

## 11 · Siluetas (QA-53)

Dos orejas redondas, hocico y el extremo de la bufanda a un lado; bandolera en diagonal que se lee incluso en negro sobre blanco
por la riñonera del costado.

## 12 · Choques con la Biblia

- **CH-01-1 (C-02)** · Ojo con estrella frente al «ojo de botón azul distinto» de Don Relleno (§3.19): un ojo distinto es la
  seña de Don Relleno. Gana la Biblia: **los dos ojos iguales** (botón negro). La estrella vive en el peto y en la reacción de gol.
- **CH-01-2** · Pelaje y hocico cercanos a la paleta de Don Relleno (§3.19: pana #9C6B3F, hocico #D9A77A). Propuesta abajo.
- **CH-01-3** · El índice de referencias habla de «cola corta», pero la lámina no la dibuja. Propuesta: sin cola; si el
  productor la quiere, bola de punto de 0,35 que asoma 0,2 por encima del pantalón (`Config.Molds.List.M01.tail = "bola"` hoy).

## Revisión de parecidos (QA-57)

**Qué se comparó.**
- **Don Relleno** (§3.19, §6.13), una junto a otra: Don Relleno es un oso de **9 studs**, pana marrón #9C6B3F, hocico #D9A77A,
  chándal de punto azul #3A4E7A, gorra roja con «R», **un ojo de botón azul distinto** y silbato colgado.
- Ositos de peluche comerciales y de videojuegos y películas (el oso de peluche rosa con olor a fresa de una saga de juguetes,
  el oso animatrónico de una saga de terror, ositos con parche en el ojo).
- El sello «XX en los ojos» de una marca de arte urbano (las «xx» de Remiendo están en la frente, no en los ojos).

**Qué se cambió.**
1. Los dos ojos iguales (botón negro); la estrella sale del ojo (C-02).
2. Altura siempre 6; nunca gorra, nunca silbato, nunca chándal azul (Vestidor: Silbato Colgante incompatible).
3. Silueta: bufanda con extremo y bandolera cruzada, que Don Relleno no tiene.
4. Pelaje en **punto grueso** (no pana) y hocico más claro.

**Dos alternativas para el rasgo de riesgo «asimetría del ojo»** (la identidad de Remiendo pedía un ojo distinto):
- A) Dos botones negros iguales y la asimetría solo en la frente: las dos «xx» cosidas (recomendada; ya está en la lámina).
- B) Dos botones negros iguales y un **remiendo con forma de estrella** de 0,3 en la mejilla izquierda, en fieltro amarillo.

**Dos alternativas para el rasgo de riesgo «paleta cercana a Don Relleno»:**
- A) Pelaje canela #8A4A24 (más rojo y saturado que la pana #9C6B3F) y hocico crema #E6C9A0 (recomendada).
- B) Mantener el marrón de la lámina y cambiar la tela a punto con jaspeado mostaza visible a 40 studs.

**Pendiente de revisión legal.** Ninguna marca concreta en el diseño; revisar el conjunto «osito con parche y estrella» frente a
peluches comerciales. Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = estrella`: chaleco con bolsillos, remiendo en «X» y la estrella amarilla en un parche rojo (C-02).
- **C-17:** bufanda roja `#C8323A` → granate oscuro `#6E1A26` en partido (`matchAcc.bufanda`).
- Cola: nace más baja (0,05 bajo la cadera) para no tapar la etiqueta; la bandolera pasa por debajo de la etiqueta.
