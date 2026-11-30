# Ficha M-12 · Alien «Órbita» [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (compatibilidad total) |
| Referencias | REF-44 (despiece), REF-45 (giro). **REF-46 (poses) no entregada**: definida por escrito al final (C-13) |
| Datos actuales | `Config.Molds.List.M12` (sombreros: ver §8) |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 4 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dicen las láminas

- **REF-45 (giro):** cabeza grande de punto verde lima con costura central ocre; ojos negros almendrados e inclinados con un brillo;
  sonrisa cosida. Dos antenas de tallo con bola. Traje plateado acolchado con costuras ocre: doble anillo al cuello, hombreras
  naranja-ocre, parche de planeta con anillo en el pecho, cuatro remaches, bolsa en la cadera derecha, rodilleras redondas, botas
  plateadas con suela cruda. Manoplas verdes (manos del alien). Etiqueta cruda con el «7» en la espalda.
- **Medición en REF-45:** con la cabeza como escala, las antenas suben ≈ 0,65 sobre la cabeza y abren ≈ 2,4. La cabeza de la lámina
  es mayor que la del Blandito: aquí se queda en 2,1 (sin ventaja de tamaño aparente).
- **REF-44 (despiece):** cabeza en dos mitades, antenas con su anillo de base, traje en piezas (anillos, pechera, espalda, mangas,
  pantalón, botas, rodilleras, bolsa), manoplas verdes con pulgar; primeros planos de punto verde, anillo de cuello y costura.

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | Esfera 2,1 | y 3,9–6,0 | Molde |
| Ojos | Almendra de 0,6 × 0,38, inclinada 20° | x ±0,45, y 5,0 | Molde (lienzo) |
| Antenas | Tallo de 0,15 × 0,35, inclinado 20° hacia fuera; bola de 0,38; anillo de base de 0,3 × 0,08 | Base en x ±0,45, y 5,9; arriba a **6,7**; ancho de puntas 2,4 | Molde (hueso extra, como oreja) |
| Antenas plegadas | Tallo doblado 70° hacia atrás, bolas detrás del sombrero, +0,1 sobre él | — | Molde (malla «Aplasta») |
| Anillos del cuello | Dos toros de 1,6 × 0,15 | y 3,85–4,15 | Cuerpo |
| Mono acolchado | Nailon con costura de rombos; cremallera central (costura) | Cuello a tobillos | Cuerpo |
| Hombreras | 0,6 × 0,25 × 0,5 | Hombros | Cuerpo |
| Parche de planeta | Disco de 0,5 (fuera del partido, en el pecho); de 0,35 en la hombrera izquierda en partido | Ver §6 | Cuerpo |
| Remaches | 4 × 0,12 | Pecho (estampado del frontal) | Cuerpo |
| Bolsa | 0,4 × 0,45 × 0,2 | Flanco derecho, y 1,8 | Cuerpo |
| Rodilleras | Disco de 0,45 | Rodillas | Cuerpo |
| Botas | 0,65 × 1,0, suela de 0,15 | Pies | Cuerpo |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,7** | Bolas de las antenas | Sí |
| Anchura ≤ 3,4 | **2,5** | Hombreras (antenas 2,4; cabeza 2,1) | Sí |
| Cola ≤ 1,0 | 0 | — | Sí |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | Sin accesorios de serie | — | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Cabeza, antenas, manos | `#8CC63F` | Punto grueso | `Config` `#8CC63F`: igual |
| Ojos | `#14141A` con brillo `#FFFFFF` | Fieltro con vinilo | |
| Costuras | `#D9A03A` | Hilo | |
| Traje | `#B8BCC4` con sombra `#8A8E98` | Nailon acolchado | §3.21 (Retales del Espacio) da `#BFC6CF`: vale |
| Hombreras, rodilleras, ribetes | `#D9A03A` | Fieltro | `Config` `patch` = `#F2752B`: **no** (ver B-3) |
| Parche de planeta | Fondo `#1E2A5A`, planeta `#D9A03A` | Fieltro bordado | El azul noche es el de §3.21 |
| Suela | `#E8DCC0` | Lona | |

## 5 · Despiece

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Cabeza, antenas (normal y plegadas), lienzo, manos verdes | Molde | `molde` | No |
| Traje de Órbita (mono, anillos, hombreras, parche, bolsa, rodilleras, botas) | Cuerpo | `cuerpo` | Sí (ver C-10 en §13) |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Pechera | 0 % (es el frontal) | Color y patrón del equipo; los remaches desaparecen; la cremallera queda como costura en el tono oscuro del equipo |
| Parche de planeta | 0 % | Pasa a la hombrera izquierda (0,35) para que el alien conserve su emblema |
| Anillos del cuello | **1,8 %** | Suben hasta que su borde inferior queda a 3,85 (0,05 × 1,6) |
| Bolsa | 0 % | En el flanco |
| **Total** | **1,8 %** | ≤ 15 % |

Manoplas (manos verdes): equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo, bajo la hombrera. Número: etiqueta
canónica en la espalda del traje.

## 7 · Lienzo de rostro

- Ojos almendrados de serie (x ±0,45, y 5,0); cejas a 5,35; boca y 4,45, ancho 0,6. Tinta `#14141A`.
- Las 15 expresiones conservan la forma almendrada cuando el ojo está abierto (Botones Curiosos: una almendra grande y una pequeña).
- Reacciones: **Espiral** (espirales dentro de la almendra), **Sorpresa «O»** (almendras redondeadas y boca en «O»), **Ceño de
  Capitán** (cejas en V), **Estrellas** (`#FFC23C`) y **Dormilón** (arcos y burbuja de tela). Las antenas acompañan: se encogen 15°
  en Dormilón y vibran en Sorpresa (movimiento secundario en el cliente).

## 8 · Sombreros (antenas) · decisión sobre C-11

| Comportamiento | Cuándo | Ejemplos |
|---|---|---|
| **Aplasta** | Sombreros que cubren la coronilla: antenas plegadas | Gorros, gorras, coronas, tricornio, capucha ninja, gorro de bufón, casco vikingo |
| **Aplasta dentro** | **Casco de Burbuja**: las antenas se doblan dentro de la burbuja | Encaja con Retales del Espacio |
| **Sustituye** | **Antenas de Limpiapipas**: se ocultan las antenas del alien y las de limpiapipas ocupan sus anclajes (x ±0,45) | Decisión del director-de-arte (§6.15) |

**Decisión C-11:** «Sustituyen», no «Incompatibles». Quien tenga las Antenas de Limpiapipas puede llevarlas en el alien y la silueta
sigue siendo «alien con antenas». `Config` marca todos los sombreros como Incompatibles: **cambiar** a esta tabla.

## 9 · Utilería

No tiene. El rayo de luz de la entrada (§11) es un efecto de entrada (≤ 30 partículas).

## 10 · Personalidad

1. «Órbita vino de muy lejos para aprender a jugar… y se quedó por los amigos.»
2. «Cuando se emociona, las antenas le tiemblan.»
3. «Todavía cree que el balón es un planeta pequeñito.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `entrada` | «Aterrizaje suave» | 2,0 s | REF-46b, pose 6 | Baja en un rayo de luz con las piernas encogidas, toca el suelo y saluda con las antenas |
| `celebracion` | «Gravedad cero» | 3,0 s | REF-46b, pose 4 | Flota 0,6 sobre el suelo girando despacio, con las antenas flotando; vuelve a pisar a los 2,6 s |
| `gesto` | «Antenas en sintonía» | 1,0 s | REF-46b, pose 5 | Se toca una antena con la manopla y las dos se encienden de alegría (sin brillo en el juego activo) |
| `pose` | «Señal a la nave» | 2,0 s | REF-44, figura | Pulgar arriba y señala al cielo con la otra manopla |

## 12 · Colección sugerida

**Retales del Espacio** (con el robot).

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | C-10: el traje se parece al «Traje Espacial Acolchado» del catálogo (Épico, «nailon plateado con parches») | Catálogo (ya existe) | **A (recomendada):** un solo Cuerpo «Traje Espacial Acolchado» con dos variantes de patrón: «Clásico» (parches del catálogo) y «Órbita» (hombreras ocre, planeta, rodilleras redondas, anillos). Misma malla, menos presupuesto. **B:** el traje de Órbita se distingue por color: mono crudo `#E8DCC0` con hombreras azul noche `#1E2A5A` y planeta ocre |
| B-2 | C-11: Antenas de Limpiapipas | §6.15 (lo decide el director-de-arte) | Sustituyen (§8) |
| B-3 | §3.21 propone naranja `#F2752B` para Retales del Espacio; está cerca del naranja de daltonismo `#F08A24` | Biblia (QA-48) | Hombreras en ocre `#D9A03A` (el de la lámina), no en `#F2752B` |
| B-4 | Cabeza verde lima sobre el césped (estadio Selva de la vista previa) | §12 del prompt (sin camuflaje) | Medir contraste de la silueta contra el césped; si falla, la costura central y la de las antenas pasan a crudo `#E8DCC0` |
| B-5 | Cabeza de la lámina más grande que 2,1 | Biblia | Cabeza de 2,1 |

## 14 · Lámina que falta: poses del alien (REF-46b, por escrito)

Formato igual que REF-04, REF-28 y REF-34: seis poses en dos columnas y tres filas, fondo crema `#FBF3E6`, sombra de contacto, la
misma escala en todas y el look de serie fuera del partido (traje plateado, manos verdes). Coherente con las demás: la primera fila
es locomoción, la segunda preparación y gesto, la tercera emoción.

1. **Reposo de frente.** Piernas separadas a la anchura de las caderas, brazos ligeramente abiertos, antenas rectas, sonrisa. (A-01)
2. **Carrera.** Tres cuartos, una rodilla alta, brazos alternos; las antenas se inclinan hacia atrás por la velocidad. (A-03)
3. **Agachado curioso.** En cuclillas, una manopla tocando el suelo y la cabeza ladeada mirando algo pequeño; antenas hacia delante.
4. **Gravedad cero.** Flotando a media altura de rodilla, piernas encogidas, brazos abiertos, ojos de felicidad (arcos), antenas
   flotando hacia arriba; tres anillos de puntada cian discontinua bajo los pies. (Celebración)
5. **Antenas en sintonía.** De pie, una manopla toca la bola de la antena derecha, la otra en la cadera; boca en «O» de sorpresa
   contenta; pequeñas líneas de vibración de hilo junto a las antenas. (Gesto)
6. **Aterrizaje.** Acaba de tocar el suelo: rodillas flexionadas, brazos arriba para equilibrarse, un círculo de luz crema bajo los
   pies y dos chispas de fieltro; saludo con una manopla. (Entrada)

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Los marcianitos de *Toy Story* (verdes, tres ojos, una antena), el arquetipo «gris» de ojos almendrados (dominio
público), Marvin el Marciano, Zim, los aliens de *Lilo y Stitch*; trajes y parches de agencias espaciales reales.

**Qué se cambió.** Dos ojos (no tres) y dos antenas; traje de punto y nailon cosido, sin casco; el parche es un planeta con anillo
genérico, sin siglas ni banderas.

**Riesgo restante: bajo.** Alternativas si la revisión lo pide: A) bolas de las antenas en forma de estrella de fieltro; B) ojos
almendrados con pupila de botón crudo en vez de negros enteros.

**Pendiente de la revisión legal del estudio.** Que el parche de planeta no coincida con ningún logotipo de misión espacial.

Firmado: director-de-arte, 30-11-2026 (borrador).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = pechera`: traje plateado con cremallera, remaches y el parche de planeta ocre; manoplas verdes fuera del partido.
