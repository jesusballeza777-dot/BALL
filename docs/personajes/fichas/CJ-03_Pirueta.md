# Ficha CJ-03 · Bufón «Pirueta» (conjunto de disfraz sobre el M-00) [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (M-00 con Cuerpo, accesorios y una expresión nueva, §6.8) |
| Referencias | REF-52 (despiece), REF-53 (poses). **Falta el giro**: definido por escrito al final (§5.4, C-13) |
| Datos actuales | `Config.Molds.List.CJ03` |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 4 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dicen las láminas

- **REF-52 (despiece):** cabeza de lino crema con costura central; **cara de payaso**: ojos de botón negros con una «X» blanca
  cosida, nariz roja de pompón, mejillas rosas con borde cosido, sonrisa abierta roja con lengua rosa. Gorro de bufón de dos
  cuernos (morado a la derecha del personaje, rojo a la izquierda) con estrellas amarillas de fieltro, cascabeles dorados en las
  puntas y banda con costura ocre. Gorguera azul en zigzag con ribete amarillo. Mono bicolor morado y rojo con estrellas amarillas
  y tres botones-pompón amarillos en el centro del pecho; mangas a rayas morado y amarillo con puño crudo; manoplas **verde lima**;
  zapatos rojo y morado con puntera cruda. Primeros planos: unión morado-rojo, costura de la banda, estrella de fieltro.
- **Medición:** con la cabeza de 2,1 como escala, el gorro con cascabeles abre ≈ 4,1 y sube ≈ 0,55; la gorguera mide ≈ 1,7.
- **REF-53 (poses):** reposo; carrera saltarina; agachado con los brazos abiertos («¡tachán!»); salto con brazos y piernas abiertos;
  presentando con un brazo (ojos sonrientes); reverencia profunda con los cascabeles colgando delante.

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | La del M-00 (esfera 2,1) | y 3,9–6,0 | Molde M-00 |
| Gorro (completo) | Banda de 0,3; dos cuernos caídos; cascabeles de 0,4 en x ±1,5, y 5,2; ancho **3,4** | Arriba a **6,55** | Accesorio `cabeza` |
| Gorro (partido) | Cuernos recogidos hacia arriba; cascabeles en x ±1,15, y 5,9; ancho **2,7** | Arriba a 6,6 | Accesorio `cabeza` (variante estrecha) |
| Cascabeles | Esfera de 0,4 con ranura en cruz | Puntas de los cuernos | Parte del gorro (piezas rígidas con muelle en el cliente) |
| Gorguera | Corona en zigzag de 8 puntas, diámetro 1,7, alto 0,3 | Cuello; fuera del partido 3,75–4,05; en partido 3,85–4,15 | Accesorio `cuello` |
| Mono bicolor | Mitad morada (derecha del personaje) y roja (izquierda); 6 estrellas de 0,4 fuera del frontal | Cuerpo entero | Cuerpo |
| Botones-pompón | 3 de 0,3 | Centro del frontal | Cuerpo (estampado del frontal) |
| Rayas de las mangas | Anillos de 0,2 alternos | Brazo y antebrazo | Cuerpo |
| Zapatos | 0,65 × 1,0 con puntera de 0,3 | Pies | Cuerpo |
| Cara de Payaso | Expresión (lienzo; ver §7) | Rostro | Expresión `rostro` |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,6** (partido) · 6,55 (completo) | Gorro | Sí |
| Anchura ≤ 3,4 | **3,4** (completo, justo en el límite) · 2,7 (partido) | Gorro | Sí (la lámina daba ≈ 4,1) |
| Cola ≤ 1,0 | 0 | — | Sí |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | **0,3** (gorro estrecho) · 0,15 (gorguera) | — | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Morado (gorro, mono) | `#6A2FA0` | Lino | `Config` igual |
| Rojo (gorro, mono) | `#C0303A` | Lino | Medir junto al Tomate (B-3) |
| Estrellas y botones-pompón | `#F2B82A` | Fieltro | |
| Cascabeles | `#E8B42A` con ranura `#2A2420` | Latón pintado | Sin brillo en el juego activo |
| Gorguera (lámina) | `#2E6FC0` con ribete `#F2B82A` | Fieltro | **Cambia en partido** (B-2) |
| Puños y punteras | `#F1E6D0` | Lino | |
| Manoplas (lámina) | `#8CC63F` | Punto | **Cambian** (§15) |
| Cara de Payaso | Base `#F3EAD8`, nariz `#D9303A`, mejillas `#E88AA0`, boca `#C0303A`, lengua `#F08A9A` | Bordado | |

## 5 · Despiece (piezas sueltas, §6.8)

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Mono de Pirueta (con zapatos) | Cuerpo | `cuerpo` | Sí |
| Gorro de Cascabeles | Accesorio | `cabeza` | Sí: **Aplasta** con orejas, astas, cuernos y antenas |
| Gorguera | Accesorio | `cuello` | Sí |
| **Cara de Payaso** | Expresión nueva (la 16.ª) | `rostro` | **Sí, en cualquier molde** (ver §7) |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Delantero del mono | 0 % (es el frontal) | Color y patrón del equipo; los botones-pompón desaparecen |
| Gorguera | **3,9 %** | Sube a 3,85–4,15 (fuera del partido tapa 8,9 %) y pasa a crudo `#F1E6D0` (B-2) |
| **Total** | **3,9 %** | ≤ 15 % |

Manoplas: equipo. **Brazalete:** la raya del brazo superior izquierdo es el brazalete y toma el color del equipo. Número: etiqueta
canónica en la espalda del mono. **Cascabeles mudos en el juego activo** (§4: sonidos cosméticos solo fuera); el movimiento
secundario sigue, solo en el cliente. Accesorios en partido: 2 (gorro estrecho, gorguera).

## 7 · Rostro y «Cara de Payaso» (§6.6)

**Lienzo del M-00.** La Cara de Payaso es una expresión de catálogo (ranura `rostro`), equipable en cualquier molde; tono siempre
amable (nada de dientes, sonrisas exageradas ni maquillaje oscuro en los ojos).

| Elemento | Medida (M-00) | Cómo se adapta a los demás moldes |
|---|---|---|
| Base blanca | Óvalo de 1,5 × 1,3 a 4,95 | Dentro del lienzo de cada molde (máscara del reno, del pingüino…) |
| Ojos | Botones de 0,38 en x ±0,5, y 5,05 (los del lienzo del M-00; cosido: ver §15) | Posición de ojos de cada molde; panda: crema dentro de las manchas; robot: icono |
| Nariz | Círculo de 0,35 con **relieve en el mapa de normales** (sin geometría) | En los moldes con hocico o pico (reno, dragón, oso, lobo, pingüino) va en la punta del hocico |
| Mejillas | Círculos de 0,3 con borde cosido | Igual |
| Boca | Sonrisa abierta de 0,7 con lengua | Ninja: pliegue en U de la máscara; pingüino: pico abierto; robot: icono |

Reacciones automáticas con la Cara de Payaso puesta: la base, la nariz y las mejillas se quedan; ojos y boca hacen **Espiral**,
**Sorpresa «O»**, **Ceño de Capitán**, **Estrellas** y **Dormilón** como en el M-00.

## 8 · Sombreros

El gorro es el del conjunto; cualquier otro lo sustituye. Gorro en otros moldes: **Aplasta** en los que tienen orejas, astas,
cuernos o antenas; **Por encima** en los demás.

## 9 · Utilería

No tiene.

## 10 · Personalidad

1. «Pirueta convierte cada caída en una voltereta… casi siempre.»
2. «Hace reír al rival, nunca se ríe de él.»
3. «Sus cascabeles callan mientras se juega: suenan cuando hay algo que celebrar.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `celebracion` | «Pirueta» | 3,0 s | REF-53, poses 4 y 3 | Salto abierto, giro completo en el aire, aterriza en «¡tachán!» con los brazos abiertos; cascabeles sonando |
| `presentacion` | «¡Tachán!» | 2,0 s | REF-53, pose 5 | Presenta con un brazo, como quien abre el telón, y guiña |
| `derrota` | «Reverencia del bufón» | 3,0 s | REF-53, pose 6 | Reverencia profunda al rival; los cascabeles cuelgan delante y tintinean una vez |

`Config` usa `voltereta`: equivale a «Pirueta».

## 12 · Colección sugerida

**Baúl de Disfraces**.

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | Gorro de ≈ 4,1 de ancho | §6.3 y §6.4 | 3,4 fuera del partido; 2,7 en partido |
| B-2 | Gorguera azul `#2E6FC0` sobre el borde del frontal, muy cerca de Cielo `#2F8FE0` (US-64) | Biblia | En partido, gorguera crudo `#F1E6D0` con ribete amarillo; fuera del partido, la azul de la lámina. Alternativa: crudo siempre |
| B-3 | Mitad del mono en rojo `#C0303A`, cerca de Tomate `#E8483B` | Biblia (QA-48) | Medir; si confunde, la mitad roja pasa a frambuesa `#A8305A` |
| B-4 | Cascabeles sonoros | §4 | Mudos en el juego activo |
| B-5 | Ojos con «X»: en el catálogo la «X» es el ojo del Guiño y en dibujos se lee como «noqueado» (confunde con el estado Caído) | §3.18 (lectura de las reacciones) | Cosido en «=» o en «+» (§15) |

## 14 · Lámina que falta: giro del bufón (REF-52b, por escrito)

Formato igual que REF-29, REF-35 y REF-49: cuatro vistas en fila (frente, perfil derecho, espalda, ¾ frontal izquierdo), misma
escala, fondo gris cálido `#B9B2AA`, luz de estudio suave, sombra de contacto. Look completo fuera del partido, con la Cara de Payaso.

1. **Frente.** Gorro completo de 3,4: cuerno morado a la derecha del personaje (izquierda del espectador) y rojo a la izquierda,
   caídos, con los cascabeles a 5,2; estrellas amarillas en cada cuerno; banda con costura ocre. Cara de Payaso. Gorguera azul con
   ribete amarillo. Mono partido por la costura central: morado a la derecha del personaje, rojo a la izquierda; tres botones-pompón
   en el pecho; estrellas en los muslos. Mangas a rayas morado y amarillo, puños crudos, manoplas en el color elegido (§15). Zapatos
   rojo y morado con puntera cruda.
2. **Perfil derecho.** Se ve solo el cuerno morado caído hacia delante y abajo, con su cascabel a la altura del ojo y a 0,3 por
   delante de la cara; la gorguera sobresale 0,15 del cuello; costura central de la cabeza visible bajo el gorro.
3. **Espalda.** Los colores se invierten (morado a la izquierda del espectador); costura central del mono de la nuca a la cintura;
   etiqueta crudo con el número en su sitio canónico (0,9 × 1,1 a 2,95), entre dos estrellas que no la tocan; la gorguera la deja
   libre (acaba a 3,75).
4. **¾ frontal izquierdo.** Igual que REF-53, pose 1, con los dos cascabeles visibles y la gorguera en zigzag.

Coherencia: telas y costuras de REF-52; proporciones del resto de giros (cabeza 2,1 sobre cuerpo de 6).

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Harley Quinn (bufón partido en rojo y negro con gorro de dos cuernos), el Joker (traje morado y verde), Ronald
McDonald (payaso rojo y amarillo, marca comercial), Pennywise (payaso con gorguera: no debe dar miedo), arlequines y bufones de
tradición (dominio público) y el Guiño del catálogo («Ojo en X»).

**Qué se cambió.** Partido morado-rojo (no rojo-negro), estrellas de fieltro y cascabeles, cara amable sin dientes; gorguera crudo en
partido.

**Rasgo de riesgo 1 · manoplas verde lima con traje morado** (lectura «Joker»). Alternativas:

| Opción | Manoplas fuera del partido | Lectura |
|---|---|---|
| **A (recomendada)** | Amarillo Botón `#FFC23C` | Repite el color de las estrellas; alegre |
| **B** | Crudo `#F1E6D0` con puño morado | Clásico de arlequín |

**Rasgo de riesgo 2 · ojos con «X»** (lectura de «noqueado» y choque con el Guiño). Alternativas:

| Opción | Ojos de botón | Lectura |
|---|---|---|
| **A (recomendada)** | Botón negro con cosido en «=» (dos puntadas paralelas) y un brillo crudo | Se lee como botón y como mirada |
| **B** | Botón negro con cruz «+» pequeña desplazada hacia arriba | Más cerca de la lámina, sin «X» |

**Pendiente de la revisión legal del estudio.** Partido bicolor con gorro de dos cuernos frente a Harley Quinn; nombre «Pirueta».

Firmado: director-de-arte, 30-11-2026 (borrador; espera la elección de manoplas y ojos).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- **C-17:** mitad roja del mono, piernas, zapatos y **cuerno rojo** `#C0222C` (ΔE 13,9 frente a Tomate) → granate oscuro en
  partido; gorguera azul → cruda (`matchAcc.gorguera`). La banda del gorro y el cuerno toman los colores del mono (`jacket`, `jacket2`).
- **C-29 aplicado:** manoplas amarillas `#FFC23C` fuera del partido.
- Gorro en partido: cuernos cortos recogidos hacia arriba y cascabeles pegados (saliente 0,28 ≤ 0,3, QA-45).
- `front = bufon`: mono morado y rojo con estrellas y tres botones-pompón.
