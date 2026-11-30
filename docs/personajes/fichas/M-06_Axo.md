# Ficha M-06 · Ajolote «Axo»

| Campo | Valor |
|---|---|
| ID | M-06 |
| Clase (§6.2) | **Cabeza** |
| Referencias | REF-24 (giro), REF-25 (despiece y primeros planos de lino rosa, branquias y costura), REF-26 (seis poses) |
| Look de serie | Cuerpo «Sudadera de Charca» (sudadera azul con capucha morada, cremallera roja, cordones y mangas a rayas crema; pantalón corto rosa con vuelta crema) · sin accesorios |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

Convenciones de medida, frontal (4,4 studs²), brazalete y envolvente: ver `M-00_Blandito.md` §0.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Lectura de la lámina |
|---|---|---|---|
| Cabeza | Esfera 2,1 de lino rosa, costura central | 3,9–6,0 | REF-24 |
| Branquias (3 por lado) | Cápsulas de **0,62** de largo y Ø 0,24, con base crema de 0,3 × 0,2 | Raíz en el costado de la cabeza (x = ±0,88, hundida 0,15), de 4,9 a 5,45; abanico a **75°, 40° y 5°** sobre la horizontal | REF-24: ≈ 0,85 de largo y abanico a 50°, 15° y −20° → **3,7 de ancho**: no caben en 3,4. Se acortan al 73 % y el abanico sube 25° → ancho **3,24** (ver CH-06-1) |
| Branquias plegadas (malla obligatoria) | Abanico cerrado a 30°, 15° y 0°, pegado al costado, largo 0,5 | — | Para sombreros con ala o casco (equivalente a «Aplasta») |
| Rubor | Tres trazos rojos de 0,1 por lado | 4,75, x = ±0,7 | Marca del molde |
| Cola | Aleta de 1,4 de largo: borde magenta y centro crema, 0,12 de grueso | Raíz a 1,8; baja en curva hacia el suelo con la punta a 0,5 | REF-24 de perfil sale ≈ 1,3: **se curva hacia abajo** → 0,95 por detrás |

Cálculo del ancho: la branquia baja (5°) llega a 0,88 + 0,62 × cos 5° + 0,12 = **1,62** → 3,24 de punta a punta. La alta (75°)
llega a 6,13 de altura. Queda un margen de 0,16 para el muelle (±5°).

**Envolvente (look de serie, en reposo)**

| Medida | Valor | Pieza que la fija |
|---|---|---|
| Altura total | **6,13** | Branquia alta |
| Ancho total | **3,24** (≤ 3,4; margen 0,16) | Branquias bajas |
| Cola | **0,95** (≤ 1,0) | Aleta |

## 2 · Paleta y telas

| Zona | Hex (lámina) | Tela (§6.5) |
|---|---|---|
| Pelaje rosa (cabeza, manos, piernas, pies) | #EE9C9A (sombra #D9807E) | Lino |
| Branquias y borde de la cola | #E0307A | Punto grueso |
| Bases de branquias y centro de la cola | #F0DCC4 | Lino |
| Costuras de las branquias | #F6E8D2 | Pintadas, puntada 0,15 |
| Costura central | #E47A8E | Pintada |
| Tinta de ojos y boca | #1E1A1A | Pintada |
| Rubor | #E0445A | Pintada |
| Sudadera | #2E5A9A (sombra #234679) | Punto grueso |
| Capucha | #7A40B0 | Fieltro |
| Mangas: rayas | #2E5A9A y #EFE0C6 | Punto grueso |
| Cinta de la cremallera / puños | #D9343C | Punto grueso |
| Tirador | #8A8A90 | Cuero cosido (pintado metálico mate) |
| Solapas de los bolsillos | #E8606A | Fieltro |
| Cordones | #EFE0C6 | Cordón pintado |
| Pantalón | #EE8A96, vuelta #EEDFC4 | Lino |

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza, 6 branquias, branquias plegadas, rubor, cola, lienzo | Molde | `molde` |
| Textura de pelaje para el cuerpo común (manos y piernas rosas) | Molde | `molde` |
| Sudadera con capucha, cremallera, cordones y bolsillos; pantalón con vuelta | Cuerpo | `cuerpo` |
| Frontal, manoplas, brazalete | Zonas reservadas | — |

Sin accesorios de serie.

## 4 · Versión de partido (§6.4)

- Frontal: la sudadera cerrada toma el color y el patrón del equipo; la cinta roja de la cremallera queda **teñida** (solo la
  costura); las solapas de los bolsillos se quitan; quedan el tirador y los cordones.
- Manos rosas → manoplas del color del equipo. Brazalete en la manga izquierda (sobre las rayas).
- **Riesgo de lectura de equipo (US-64):** la sudadera es **azul #2E5A9A** en mangas y espalda; puede leerse como Cielo
  (#2F8FE0) o como el azul profundo de daltonismo (#2D5FD3) en un jugador de Tomate. Propuesta [PROP]: medir ΔE con
  `paleta.py`; si queda por debajo de 25, en partido mangas y espalda pasan a **morado de la capucha #7A40B0** con rayas crema.
- Branquias en posición de juego (abanico 75/40/5); el muelle solo las abre ±5°.

| Pieza sobre el frontal | Medida | Área | % del frontal |
|---|---|---|---|
| Tirador de la cremallera | 0,1 × 0,22 | 0,02 | 0,5 % |
| Cordones (2) | 2 × 0,05 × 0,6 | 0,06 | 1,4 % |
| Capucha (lo que baja de 3,9 por delante) | 0,1 × 2,0 | 0,20 | 4,5 % |
| **Total** | | **0,28** | **6,4 %** (≤ 15 %) |

## 5 · Lienzo de rostro (§6.6)

- Ojos: centros a **5,0**, x = ±0,42, caja de 0,34 (la expresión de la lámina son ojos apretados «> <»). Boca: a **4,62**, caja
  de 0,3 × 0,15, alta y pequeña, como en REF-25.
- Tinta #1E1A1A sobre rosa claro (contraste alto). Marca fija: rubor.

| Reacción | Cómo se ve en Axo |
|---|---|
| Ojos de Espiral | Espirales de 0,32; las branquias se aplastan (pose visual) |
| Sorpresa «O» | Ojos de punto de 0,14 (muy de ajolote) y «O» de 0,16 × 0,2 |
| Ceño de Capitán | Cejas de 0,28 a 5,3 inclinadas 20°; ojos en línea recta |
| Estrellas en los Ojos | Estrellas de 0,34 amarillas con contorno tinta |
| Dormilón | Arcos hacia abajo de 0,3; boca en «w» pequeña |

## 6 · Sombreros (§6.3)

No tiene orejas en la coronilla: casi todo va «Por encima». Para los que tocan los costados se usan las **branquias plegadas**.

| Accesorio de cabeza | Comportamiento |
|---|---|
| Gorra de Visera, Diadema de Sudor, Corona de Cartón, Flor de Playa, Antenas de Limpiapipas | Por encima |
| Gorro con Pompón (de serie en el inventario), Gorro de Baño, Hélice de Gorro | Aplasta (branquias plegadas: el borde del gorro baja hasta 5,3 y pisa la raíz de la branquia alta, a 5,45) |
| Casco Vikingo de Fieltro, Sombrero de Paja | Aplasta (branquias plegadas: los cuernos y el ala chocan con la branquia alta) |
| Casco de Burbuja | Incompatible: las branquias no caben dentro de la burbuja. El Vestidor: «Las branquias de Axo no caben en la burbuja» |
| Orejeras, Cascos de Balón (del panda) | Incompatible: las copas van justo donde nacen las branquias |
| Gafas de Bucear (rostro) | Compatible (y muy de ajolote) |

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «Yo sonrío siempre; lo que cambia es la velocidad.»
2. «Si pierdo una pelea, me crece otra oportunidad.»
3. «La charca es pequeña, pero el campo… ¡el campo es enorme!»

## 9 · Animaciones firma

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Ola de Branquias | 3,0 s | REF-26, pose 4 | «¡Ta-chán!» con los brazos abiertos; las branquias se abren y se cierran en ola tres veces; la cola barre el suelo |
| Gesto | Palmas de Charca | 1,0 s | REF-26, pose 6 | Aplaude dos veces con las manoplas junto a la barbilla |
| Pose | Sentado en la Orilla | 2,0 s | REF-26, pose 3 | En cuclillas con las manoplas delante, balanceándose; branquias abiertas |
| Victoria | Patada de Baile | 3,0 s | REF-26, pose 5 | Patada al aire con los brazos abiertos, dos veces, y giro |
| Derrota | Branquias Caídas | 3,0 s | Sin lámina (se define por escrito) | Se sienta, las branquias se pliegan despacio, suspira, las vuelve a abrir y se levanta sonriendo |

Movimiento secundario (solo cliente): branquias (un hueso cada una, muelle ±5° en juego activo) y cola (3 huesos).

## 10 · Colección sugerida

Los del Estante (sin precio).

## 11 · Siluetas (QA-53)

El abanico de branquias da una cabeza en forma de «sol» que no tiene ningún otro molde; sin orejas arriba. Es el molde más
ancho de la clase Cabeza (3,24).

## 12 · Choques con la Biblia y el prompt

- **CH-06-1** · Branquias de REF-24 a 3,7 de ancho (§6.3: 3,4). Se acortan y se inclinan (cálculo en §1).
- **CH-06-2** · Cola de REF-24 a ≈ 1,3 por detrás (§6.3: 1,0). Se curva hacia el suelo.
- **CH-06-3** · Sudadera azul cerca de Cielo y del azul de daltonismo (§3.17): variante morada en partido si ΔE < 25.

## Revisión de parecidos (QA-57)

**Qué se comparó.** El ajolote de un juego de construcción con bloques (cuerpo rosa y branquias magenta en píxeles), el ajolote
azul de una saga de criaturas de bolsillo, ajolotes de peluche comerciales y mascotas de festivales.

**Qué se cambió.**
- Ni píxeles ni cuerpo de lagartija: es un Blandito de 6 studs con cabeza esférica, cuerpo común y sudadera.
- Seis branquias en abanico de tela cosida con base crema y costura visible, no las tiras planas del juego de bloques.
- Rostro con la tinta de TRAPOBALL (ojos «> <», boca pequeña, rubor de tres trazos), sin la boca ancha característica.

**Dos alternativas para el rasgo de riesgo «rosa con branquias magenta»** (paleta típica del ajolote del juego de bloques):
- A) Mantener el rosa y cambiar las branquias a **coral #FF7A59** (color de la paleta de Playa, §3.24) con base crema.
- B) Mantener las branquias magenta y cambiar el pelaje a **lavanda #C9A8E0** (ajolote «melánico claro»), conservando la
  sudadera.

Recomendación del director-de-arte: ninguna de las dos es imprescindible (el ajolote rosa es un animal real y la forma es
propia); si la revisión legal pide cambio, A.

**Pendiente de revisión legal.** Paleta rosa y magenta frente al ajolote del juego de bloques. Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = sudadera`: sudadera azul con cremallera, cordones y bolsillo canguro rosa. En partido, la sudadera es morada (C-17).
