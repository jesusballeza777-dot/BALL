# Ficha M-04 · Gato «Ovillo»

| Campo | Valor |
|---|---|
| ID | M-04 |
| Clase (§6.2) | **Cabeza** |
| Referencias | REF-11 (giro), REF-12 (despiece y primeros planos de tela atigrada, gafas y flecos), REF-20 (seis poses) |
| Look de serie | Cuerpo «Chaqueta de Piloto» (chaqueta gris abierta con bolsillo y botón, camiseta naranja con estrella, pantalón gris, calcetines rayados y botas) · Gafas de Piloto con Botones (cabeza) · Bufanda Morada con Huella (cuello) · Cinturón de Hebilla (cintura) |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

Convenciones de medida, frontal (4,4 studs²), brazalete y envolvente: ver `M-00_Blandito.md` §0.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Lectura de la lámina |
|---|---|---|---|
| Cabeza | Esfera 2,1; mitad superior tela atigrada gris, máscara crema en la mitad inferior (de la boca a las mejillas) | 3,9–6,0 | REF-12: la máscara crema sube hasta justo debajo de los ojos (≈ 4,95) |
| Orejas (2) | Triángulo redondeado de base 0,75 y alto 0,7, grueso 0,22; interior crema de 0,45 × 0,42 | Base a 5,75, x = ±0,55, abiertas 12° hacia fuera | Punta a **6,55**; REF-11 las dibuja algo más altas: se respeta la proporción con la cabeza de 2,1 |
| Orejas plegadas | Dobladas hacia atrás desde la base | Punta a 6,15 | Para «Aplasta» |
| Nariz | Triángulo marrón de 0,16 | 4,62 | — |
| Bigotes | Tres cordones de 0,5 por lado, Ø 0,04, rígidos | Mejillas a 4,55; sobresalen **0,25** de la silueta de la cabeza | REF-11 los borda; REF-20 (pose 4) los saca en relieve: se modelan cortos para la celebración |
| Cola | Tubo de Ø 0,42 y 1,9 de largo, rayado gris y crema (6 franjas) | Raíz a 1,95 en la espalda; sube en «?» detrás del cuerpo, desplazada a la izquierda (x de −0,6 a 0) | En REF-11 asoma por el lado en vista frontal; en juego queda **detrás**: 0,85 por detrás como máximo |
| Gafas (accesorio) | Copas de Ø 0,55 con lente de 0,42, sobresalen 0,28; correa de cuero de 0,2 con botones de latón de 0,16; banda morada de 0,12 debajo | Sobre la frente; copas a 5,72, correa a 5,6 | REF-12 |
| Bufanda (accesorio) | Anillo de 0,32 de grueso; extremo de 0,55 × 1,7 con huella y flecos de 0,3 | Cuello 3,75–4,2; extremo por delante (lado izquierdo del jugador) | El extremo tapa el frontal: **variante corta en partido** |
| Cinturón (accesorio) | Correa de 0,16 de alto, hebilla 0,22 × 0,2 | Cintura | En partido baja a la cintura del pantalón |

**Envolvente (look de serie, en reposo)**

| Medida | Valor | Pieza que la fija |
|---|---|---|
| Altura total | **6,55** | Orejas (gafas a 6,02) |
| Ancho total | **2,60** | Bigotes (±1,3); chaqueta 2,4 |
| Cola | **0,85** (≤ 1,0) | Curva de la cola |

## 2 · Paleta y telas

| Zona | Hex (lámina) | Tela (§6.5) |
|---|---|---|
| Pelaje gris | #6B6668 (rayas #57525A) | Tela gris atigrada |
| Máscara, interior de orejas, rayas claras de la cola, calcetines claros | #E5CFA6 | Lino |
| Nariz y bigotes | #5A3424 | Pintada / cordón |
| Tinta de ojos y boca | #2A1A14 con halo crema de 0,03 sobre el gris | Pintada |
| Lengua | #E0505A | Pintada |
| Costuras | #D9A230 | Pintadas, puntada 0,15 |
| Chaqueta y pantalón | #4A4650 | Lona |
| Botón de la chaqueta | #C99A2E | Cuero cosido (latón pintado) |
| Camiseta | #E08A1E, estrella #D07818 | Punto grueso |
| Bufanda | #7B2FA8, huella #E8B4C8 | Punto grueso |
| Gafas: montura y correa | #7A4422 | Cuero cosido |
| Gafas: lentes | Degradado #6F8AE0 → #8B6FD0 pintado (sin brillo animado) | Nailon acolchado |
| Gafas: banda | #6A2D8A | Fieltro |
| Cinturón | #7A4422, hebilla #C99A2E | Cuero cosido |
| Manoplas (serie) | #5E2F6A | Punto grueso |
| Botas | #4A4650, suela #E5CFA6 | Lona |

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza con máscara, orejas, orejas plegadas, nariz, bigotes de cordón, cola rayada, lienzo | Molde | `molde` |
| Textura de pelaje para el cuerpo común (brazos grises, piernas con rayas) | Molde | `molde` |
| Chaqueta con bolsillo, camiseta naranja con estrella, pantalón, calcetines y botas | Cuerpo | `cuerpo` |
| Gafas de Piloto con Botones | Accesorio | `cabeza` |
| Bufanda Morada con Huella (anillo + extremo aparte) | Accesorio | `cuello` |
| Cinturón de Hebilla | Accesorio | `cintura` |
| Frontal, manoplas, brazalete | Zonas reservadas | — |

## 4 · Versión de partido (§6.4)

- Frontal: la camiseta toma el color y el patrón del equipo; la estrella se quita; la chaqueta queda en **solapas de 0,12**.
- **Bufanda corta:** solo el anillo; el nudo con la huella (0,35) pasa al hombro izquierdo, fuera del frontal; sin extremo
  colgante. Sigue siendo morada: es la seña del gato.
- **Cinturón:** baja a 1,82 (1,74–1,90), fuera del frontal.
- Manoplas moradas → color del equipo. Brazalete en el brazo izquierdo gris.
- Gafas: copas de 0,28 (≤ 0,3). Accesorios en partido: 3 de 3 (gafas, bufanda corta, cinturón).
- Cola: queda detrás (0,85) y fuera del frontal.

| Pieza sobre el frontal | Medida | Área | % del frontal |
|---|---|---|---|
| Solapas de la chaqueta (2) | 2 × 0,12 × 2,0 | 0,48 | 10,9 % |
| Anillo de la bufanda | 0,05 × 2,0 | 0,10 | 2,3 % |
| Cinturón | fuera del frontal | 0 | 0 % |
| **Total** | | **0,58** | **13,2 %** (≤ 15 %) |

Para comparar: el look de serie tapa ≈ 37 % (extremo de la bufanda 21 %, solapas anchas, cinturón).

## 5 · Lienzo de rostro (§6.6)

- Ojos: centros a **5,05**, x = ±0,45, caja de 0,36, sobre el gris (justo encima de la máscara). Boca: a **4,4** en la máscara
  crema, caja de 0,5 × 0,35.
- Tinta #2A1A14 con **halo crema de 0,03** en los ojos: el gris #6B6668 da poco contraste a la tinta sola (≈ 2:1).
  Alternativa si el halo no convence en la maqueta: subir la máscara crema hasta 5,3 (cambia el aspecto de la lámina).
- Marca fija del molde: nariz y bigotes.

| Reacción | Cómo se ve en Ovillo |
|---|---|
| Ojos de Espiral | Espirales de 0,34 con halo; bigotes caídos (capa visual) |
| Sorpresa «O» | Ojos redondos de 0,3 con pupila vertical de gato; «O» de 0,2 × 0,26 en la máscara |
| Ceño de Capitán | Cejas de 0,3 a 5,35 inclinadas 20°, justo bajo la banda de las gafas (5,46) |
| Estrellas en los Ojos | Estrellas de 0,36 amarillas con contorno tinta |
| Dormilón | Arcos hacia abajo de 0,3; boca en «ω» pequeña |

## 6 · Sombreros (§6.3)

| Accesorio de cabeza | Comportamiento |
|---|---|
| Diadema de Sudor, Corona de Cartón, Flor de Playa, Antenas de Limpiapipas, Orejeras, Hélice de Gorro | Por encima |
| Gorro con Pompón, Gorra de Visera, Gorro de Baño, Casco Vikingo de Fieltro, Sombrero de Paja, Casco de Burbuja | Aplasta |
| Cascos de Balón (del panda) | Por encima |
| Gafas de Bucear (rostro) | Compatible; si lleva también sus gafas de piloto, el Vestidor avisa de que las dos van en la frente y deja solo una |

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «Siete vidas, una portería: hoy toca gastar una.»
2. «No me enredo con nadie… salvo con el balón.»
3. «Piloto de la banda izquierda, a sus órdenes.»

## 9 · Animaciones firma

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Bigotes al Viento | 3,0 s | REF-20, pose 4 | Se estira los bigotes con las dos manoplas, los suelta (rebotan) y salta sacando la lengua |
| Gesto | Saludo de Piloto | 1,0 s | REF-20, pose 6 | Saludo con la manopla a la frente, junto a las gafas, y la otra en la cadera |
| Pose | Acecho | 2,0 s | REF-20, pose 3 | Agachado con una manopla en el suelo; la cola barre de lado a lado |
| Victoria | Puntillas de Ovillo | 3,0 s | REF-20, pose 5 | Pirueta de puntillas sobre una pierna con los brazos abiertos |
| Derrota | Hecho un Ovillo | 3,0 s | Sin lámina (se define por escrito) | Se sienta, se enrosca con la cola alrededor de los pies y se sube la bufanda hasta la nariz; asiente y se levanta |

Movimiento secundario (solo cliente): cola (4 huesos), extremo y flecos de la bufanda fuera del partido, orejas.

## 10 · Colección sugerida

Los del Estante (sin precio).

## 11 · Siluetas (QA-53)

Orejas en punta + cola en «?» + bufanda: se distingue del lobo (también orejas en punta) porque **no tiene melena** a los lados
de la cabeza y su cola es fina y rayada, no tupida.

## 12 · Choques con la Biblia y el prompt

- **CH-04-1** · La bufanda de la lámina tapa ≈ 21 % del frontal (§6.4, QA-47). Variante corta en partido (§4).
- **CH-04-2** · Contraste de la tinta sobre gris (§3.17, legibilidad del rostro): halo crema.
- **CH-04-3** · La cola de la lámina asoma por el costado en vista frontal; en juego queda detrás (envolvente §6.3).

## Revisión de parecidos (QA-57)

**Qué se comparó.** Gatos de dibujos y cómics (el gato naranja perezoso de las tiras de prensa, el gato con botas de una saga
de animación, la gatita blanca de una marca japonesa de regalos), gatos aviadores de juegos, y la huella de la bufanda frente a
logotipos de marcas de mascotas y de ropa deportiva.

**Qué se cambió.**
- Gris atigrado con máscara crema y bigotes cosidos: nada de naranja en el pelaje, ni lazo, ni botas altas, ni sombrero.
- Huella de la bufanda: **cuatro dedos y almohadilla redonda de punto**, sin contorno de logotipo. Es la misma familia que la
  huella del lobo: ver la revisión del M-05 (se propone que el lobo no use huella en la frente).

**Dos alternativas para el rasgo de riesgo «huella» (repetida con el lobo y genérica en marcas):**
- A) Huella en la bufanda solo del gato; el lobo cambia la huella de su chaqueta por un **colmillo bordado** (recomendada).
- B) La bufanda del gato cambia la huella por un **ovillo de lana** bordado de 0,35 (encaja con el nombre «Ovillo»).

**Pendiente de revisión legal.** Huella genérica frente a logotipos registrados de huellas. Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = camiseta_abierta`: camiseta naranja bajo la chaqueta gris y la huella cosida (la huella solo en el gato, C-20).
- **Cola**: tapaba el «7». Ahora nace bajo la etiqueta y sube poco hacia atrás (punta a 2,5 del suelo; etiqueta desde 2,8).
- Gafas: el aro salía girado (0,47 de saliente); orientado hacia fuera: 0,25.
