# Ficha M-00 · Blandito clásico

| Campo | Valor |
|---|---|
| ID | M-00 (molde por defecto de todos los jugadores) |
| Clase (§6.2) | **Cabeza** · es la referencia: su cuerpo de cuello a pies es el que comparten todos los moldes de clase Cabeza |
| Referencias | REF-01 (giro frente, perfil, espalda, salto con «Estrellas en los Ojos» y cinco primeros planos) |
| Look de serie | Equipación Tomate · expresión «Sonrisa Cosida» (en la lámina aparece «Estrellas en los Ojos», que es la reacción de gol) |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

> Esta ficha es el **patrón de acabado**: todas las demás fichas miden contra estas convenciones.

## 0 · Convenciones de medida (válidas para todas las fichas)

- Unidad: stud (1 stud = 28 cm). Alturas desde el suelo, con el Blandito en reposo (A-01). «x» lateral (0 = eje del cuerpo),
  «delante» y «detrás» en profundidad desde la cara del torso.
- Hoja de modelo [CANON §3.16, `Config.ModelSheet` y `Config.BodyParts`]:
  - Cabeza: esfera de 2,1 con centro a 4,95 → de 3,9 a **6,0**; ±1,05 de ancho.
  - Torso: superior 2,2 × 1,2 × 1,4 (de 2,7 a 3,9) e inferior 2,0 × 0,8 × 1,4 (de 1,9 a 2,7). Cara delantera a 0,7 del eje, cara trasera a −0,7.
  - Brazo 2,2 con manopla de 0,9 (muñeca a 2,35 en reposo). Piernas 1,9 (cadera a 1,9; pie 0,4 × 0,5 × 0,8).
  - Centro de masa a 1,9, en el lastre, visible como **parche cosido** de perfil y de espaldas.
  - Anclajes: Cabeza 6,0 · Rostro 4,95 · Cuello 3,9 · Espalda 2,9 · Muñecas 2,35 · Cintura 1,9.
- **Frontal del torso** (zona reservada) para medir tapados: rectángulo proyectado de **2,2 × 2,0 = 4,4 studs²** (de 1,9 a 3,9).
  Es la misma base que usa `Config.Molds.LapelWidth` (2 × 0,15 / 2,2 = 13,6 %). Una pieza «tapa» si no toma el color y el
  patrón del equipo; las costuras pintadas (puntada de 0,15) no cuentan.
- **Brazalete** (zona reservada): banda en el brazo superior izquierdo (donde el HUD dibuja la costura de resistencia,
  `HUD.luau`, `LeftUpperArm`). [PROP] Banda de 0,3 de ancho centrada a 3,25 de altura.
- **Etiqueta del número** [PROP, C-08]: 0,9 × 1,1 centrada en la espalda a 2,95 de altura (lectura de REF-01: ocupa el 43 % del
  ancho del torso). El número es dinámico; el nombre nunca va cosido.
- **Envolvente del molde** (§6.3): altura ≤ 7,2; ancho ≤ 3,4; cola ≤ 1,0 por detrás de la cara trasera del torso.
  **Interpretación del ancho:** se mide en la proyección frontal de la cabeza, las piezas del molde y la ropa del tronco. Los
  brazos y las manoplas de la malla común **no cuentan**: en reposo el M-00 mide ≈ 3,8 de manopla a manopla y es igual en todos.
  Si el productor quiere otra lectura, hay que decidirlo antes de A3 (si no, ningún molde pasaría QA-46).
- Paletas: medidas a ojo sobre las láminas, sin la luz de estudio. Las ajusta `tools/arte/paleta.py` (A2-1): si un color queda a
  ΔE < 6 de la paleta del juego (§3.24), se usa el del juego.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Nota contra REF-01 |
|---|---|---|---|
| Cabeza | Esfera 2,1 | Centro 4,95 (3,9–6,0) | En la lámina la cabeza mide ≈ 2,4 de alto y 2,5 de ancho en proporción al cuerpo: **gana la Biblia (2,1)**. Ver choque CH-00-1 |
| Costura central | Puntada de 0,15, de la nuca a la barbilla por el plano medio | Visible de frente, de perfil y de espaldas | [CANON §3.16] seña de identidad; en REF-01 se ve bien en las cuatro vistas |
| Torso | 2,2 / 2,0 de ancho, 2,0 de alto | 1,9–3,9 | — |
| Brazos | 2,2 con manopla 0,9 | Hombro a 3,65 | La lámina abre más los brazos; da igual: reposo A-01 |
| Piernas | 1,9 | 0–1,9 | Patas rectas y gruesas (≈ 0,8 de diámetro) como en REF-01 |
| Parche de lastre | 0,5 × 0,35 | Centrado a 1,9, en la espalda y en las dos caderas | **No aparece en REF-01** (el parche de la lámina está en el tobillo). Ver CH-00-2 |
| Parche del tobillo | 0,35 × 0,3 | Pierna izquierda, cara trasera, a 0,45 | Detalle de REF-01: se conserva como remiendo pintado (no es el lastre) |
| Etiqueta del número | 0,9 × 1,1 | Espalda, centro a 2,95 | REF-01 lleva un «1»: es dinámico |

**Envolvente:** altura **6,0** (cabeza) · ancho **2,2** (torso; cabeza 2,1) · cola **no tiene** (0).

## 2 · Paleta y telas

| Zona | Lámina | Juego (§3.24) | Tela (§6.5) |
|---|---|---|---|
| Cabeza, cuello y piel visible | #D8B98C (sombra #B8956A) | — | Lona |
| Costura central y costuras | #9C7A52 | — | Pintada en la textura |
| Equipación de serie (rojo) | #C9302A | **Tomate #E8483B** [CANON]: gana el de la Biblia | Punto grueso |
| Rayas | #F1E6D6 | Crema Hilo #FFF3DC (ΔE < 6 → se usa la del juego) | Punto grueso |
| Manoplas | #C9302A | Color del equipo (zona reservada) | Punto grueso |
| Etiqueta | #EFE3CA | Crema Hilo #FFF3DC | Lona |
| Número | #2A2420 | Tinta #2A2420 | Bordado pintado |
| Parche del tobillo | #A82A26 | — | Fieltro |
| Tinta del rostro | #2A2420 | Tinta #2A2420 | Pintada |
| Estrellas (reacción) | #F7C22E, contorno #5A3418 | Amarillo Botón #FFC23C (ΔE < 6) | Pintada |
| Boca abierta / lengua | #4A1E1E / #E88A8A | — | Pintada |

Rayas [CANON §3.17]: blancas de 0,4 separadas 0,6. REF-01 las dibuja más anchas y más juntas (tres rayas en el pecho): **gana
la Biblia**; con 2,0 de torso caben dos rayas completas en el frontal.

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza esférica con costura central y lienzo de rostro | Molde | `molde` |
| Cuerpo común de cuello a pies (torso, brazos, piernas, pies) | Molde (compartido por todos los de clase Cabeza) | — |
| Frontal del torso | Zona reservada (MeshPart propia) | `TorsoFrontal` |
| Manoplas izquierda y derecha | Zona reservada (MeshParts propias) | `Manoplas` |
| Brazalete | Zona reservada (MeshPart propia, banda) | `Brazalete` |
| Etiqueta del número | Molde (superficie fija para el número dinámico) | — |
| Parche de lastre | Molde (pintado) | — |
| Equipación Tomate (camiseta de rayas, mangas, pantalón rojo, dobladillos) | Cuerpo | `cuerpo` + `patron` |
| Parche del tobillo | Cuerpo (pintado) | `cuerpo` |
| Estrellas en los ojos | Expresión | `rostro` |

No hay accesorios de serie.

## 4 · Versión de partido (§6.4)

- La equipación es la del equipo del jugador, **completa**: Tomate (rayas) o Cielo (lunares); en daltonismo, naranja #F08A24 o
  azul profundo #2D5FD3 con el mismo patrón. El rojo de la lámina no se usa en partido fuera de la equipación Tomate.
- Alta legibilidad: contorno blanco de 0,14 alrededor del torso; se ocultan los accesorios y efectos de los demás.

| Pieza sobre el frontal | Área | % del frontal |
|---|---|---|
| — (ninguna) | 0 | **0 %** |

Accesorios en partido: 0 de 3.

## 5 · Lienzo de rostro (§6.6)

- Zona: casquete frontal de la esfera entre 4,1 y 5,7 de altura y ±0,9 de ancho proyectado. UV: cuadrante superior izquierdo
  del atlas de cabeza (256 × 256 px de los 512).
- Ojos: centros a **5,05**, x = ±0,5, caja de 0,55. Boca: centro a **4,40**, caja de 0,7 × 0,4. La costura central pasa entre
  los ojos y por el centro de la boca (la boca se dibuja encima).
- Tinta: #2A2420, trazo de 0,06.

| Reacción | Cómo se ve en el M-00 |
|---|---|
| Ojos de Espiral (Caído) | Dos espirales de 0,5 (2,5 vueltas, trazo 0,05) en las cajas de los ojos; boca en zigzag pequeño |
| Sorpresa «O» (Lanzado, falta) | Ojos redondos de 0,3 con punto de brillo crema; boca «O» rellena #4A1E1E de 0,3 × 0,36 |
| Ceño de Capitán (carga de catapulta) | Cejas de 0,4 inclinadas 20° hacia dentro a 5,35; ojos en media luna; boca recta de 0,4 |
| Estrellas en los Ojos (gol, 3 s) | Estrellas de 0,56 amarillo con contorno de 0,05; boca abierta con lengua (exactamente REF-01) |
| Dormilón (expulsado) | Arcos hacia abajo de 0,4; boca pequeña entreabierta de 0,12. Sin «Z» flotante (sería un efecto) |

## 6 · Sombreros (§6.3)

Sin orejas: todos los accesorios de cabeza se colocan en el anclaje de 6,0 con su ajuste de referencia. El M-00 es la horma con
la que se diseñan; los demás moldes declaran su comportamiento frente a él.

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «Me caigo, me levanto y vuelvo a pedir el balón.»
2. «No sé cuántas costuras tengo, pero todas son de este equipo.»
3. «Si me lanzas, mira bien adónde: yo ya voy sonriendo.»

## 9 · Animaciones firma

Duraciones fijas por ranura (`Animations.Durations`): celebración 3,0 · gesto 1,0 · pose 2,0 · victoria 3,0 · derrota 3,0.

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Salto Estrella | 3,0 s | REF-01, vista 4 | 0–0,4 se agacha; 0,4–1,1 salto con la rodilla derecha arriba y **un solo** puño al cielo, «Estrellas en los Ojos»; 1,1–3,0 aterriza y da dos saltitos. Se distingue de «Brazos al Cielo» (dos brazos) |

El resto de ranuras usa lo de serie del catálogo (Choque de Manoplas, Brazos Cruzados, Desinflarse…): la lámina no da más poses.

## 10 · Colección sugerida

Clásica de Liga (molde por defecto; no se vende ni se gana: lo tiene todo el mundo).

## 11 · Siluetas (QA-53)

Esfera perfecta sin apéndices sobre un cuerpo de patas rectas. En negro sobre blanco se distingue de todos los moldes por no
tener nada por encima de 6,0 ni a los lados de la cabeza, y de Don Relleno por la altura (6 frente a 9) y la falta de orejas,
gorra y hocico.

## 12 · Choques con la Biblia

- **CH-00-1** · Proporción de cabeza: REF-01 la dibuja ≈ 15 % más grande. Gana §3.16 (2,1). Propuesta: la maqueta y el encargo
  usan 2,1; la lámina vale para la forma (esfera perfecta, costura) y el acabado.
- **CH-00-2** · Parche de lastre: §3.16 lo pide a 1,9 visible de perfil y espalda; REF-01 lo omite y pone un parche en el
  tobillo. Propuesta: parche de lastre de 0,5 × 0,35 a 1,9 (espalda y caderas) **y** el remiendo del tobillo como detalle.
- **CH-00-3** · Rayas y tono de la equipación (ver §2): gana §3.17 y §3.24.

## Revisión de parecidos (QA-57)

**Qué se comparó.** Muñecos de arpillera con cabeza redonda y costuras de videojuegos (en especial el personaje de arpillera de
una conocida saga de plataformas de PlayStation), muñecos vudú, emojis «ojos de estrella» y mascotas deportivas de punto.

**Riesgo detectado.** El rasgo de riesgo es la combinación «cabeza de arpillera beige + costuras vistas»: el muñeco de arpillera
citado se reconoce por su tela de saco marrón con trama gruesa, su cremallera con tirador en el pecho y su cabeza ovalada.

**Qué se cambió o se fija.**
- La cabeza es una **esfera perfecta** con una sola costura central vertical (canon), nunca ovalada.
- Tela **lona** de trama fina, no arpillera de saco.
- **Nunca** lleva cremallera ni tirador en el pecho del M-00 (ni en sus Cuerpos de serie).
- Manoplas esféricas sin dedos y equipación deportiva: lectura de jugador, no de muñeco de plataformas.

**Dos alternativas para el rasgo de riesgo (tono y tela de la cabeza):**
- A) Lona crema más clara #E8D2A8 con trama fina y costura del mismo tono (se aleja del marrón saco).
- B) Mantener #D8B98C y coser la costura central en **Rojo Trapo #C8323A**, como marca propia (se lee también en el logotipo).

Recomendación del director-de-arte: B (no cambia la identidad que ya conoce el jugador y añade una firma propia).

**Pendiente de revisión legal.** El conjunto «muñeco de tela con costuras» frente al personaje de arpillera citado; el emoji de
ojos de estrella es genérico. Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- El número salía diminuto: el dorsal de la espalda iba en una textura con la fuente mal escrita. Ahora lleva la etiqueta
  canónica cruda (`Molds.BackLabel`) con el número a tamaño legible sobre el color y el patrón del equipo.
- **C-17:** pantalón y calcetas rojos `#C8323A` (ΔE 14 frente a Tomate) y botas `#B02A30` → en partido, pantalón carbón
  `#4A4A52`, calcetas crema `#E9D8B4` y botas granate oscuro `#6E1A26` (`matchColors`). Fuera del partido, los de REF-01.
- **C-33:** si el jugador lleva pantalón o botas del catálogo (no los de salida), se respetan los suyos.
