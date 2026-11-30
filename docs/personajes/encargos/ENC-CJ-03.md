# Encargo al artista 3D · ENC-CJ-03 · Bufón «Pirueta»

Ficha: `docs/personajes/fichas/CJ-03_Pirueta.md` · Láminas: REF-52, REF-53 y el giro escrito (ficha §14) · Estado: [PROP],
director-de-arte, 30-11-2026. Maqueta `PH_CJ03_…` hasta el arte final. Color de manoplas y cosido de los ojos: según la elección del
propietario (ficha §15).

**Reglas comunes:** `ENC-M-00.md` §1. **Conjunto de disfraz** sobre el M-00 (§6.8): un Cuerpo, dos accesorios y una expresión nueva
(«Cara de Payaso»), cada pieza equipable suelta.

## 1 · Piezas y triángulos

| Bloque | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| Cuerpo común (M-00) | — | 1.600 | 800 | 300 |
| Molde del M-00 (`M00_Cabeza` + `M00_Rostro`) | Sin cambios | 700 | 350 | 150 |
| `CJ03_Mono` (Cuerpo «Mono de Pirueta») | Mono bicolor (morado a la derecha del personaje, rojo a la izquierda), estrellas de fieltro fuera del frontal, rayas de las mangas (la del brazo superior izquierdo **no**: la pone `ZR_Brazalete`), puños crudos, zapatos con puntera | 900 | 450 | 150 |
| **Total** | | **3.200** | **1.600** | **600** |

**Accesorios** (archivos aparte; ≤ 600 / 300)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_CJ03_Gorro` · `Completo` / `Partido` / `Aplasta` + `Cascabel_L`, `Cascabel_R` | Completo: ancho 3,4, cascabeles de 0,4 en x ±1,5 a 5,2; partido: ancho 2,7, cascabeles en x ±1,15 a 5,9; «Aplasta» con hueco para orejas plegadas. Cascabeles aparte para el muelle del cliente | 520 + 2 × 40 | 260 + 2 × 20 |
| `ACC_CJ03_Gorguera` · `Normal` / `Partido` | Zigzag de 8 puntas, diámetro 1,7, alto 0,3; normal a 3,75–4,05, partido a 3,85–4,15 | 300 | 150 |

**Expresión «Cara de Payaso»** (ranura `rostro`, la 16.ª): no es malla. Se entrega como imágenes de 256 px con alfa sobre el lienzo
`Rostro` (UV 0–1) del M-00: `EXP_CaraDePayaso_Base.png` (óvalo blanco de 1,5 × 1,3), `_Ojos_A.png` (botón con cosido «=»),
`_Ojos_B.png` (botón con «+»), `_Nariz.png` + `_Nariz_Normal.png` (relieve, sin geometría), `_Mejillas.png`, `_Boca.png`. El animador
la recoloca en el lienzo de cada molde.

## 2 · Texturas

`CJ03_Cuerpo_Color/Normal.png` (morado y rojo, estrellas, rayas, puntera) y `CJ03_Cuerpo_Color_Frambuesa.png` (mitad roja en
`#A8305A`, ficha §13, B-3) · `ZR_Frontal_CJ03_Color.png` (delantero del mono; botones-pompón en alfa 0) · `ZR_Manopla_CJ03_Color.png`
(256; amarillo Botón `#FFC23C` o crudo con puño morado, según la elección) · `ACC_CJ03_Gorro_Color.png` (256) ·
`ACC_CJ03_Gorguera_Color.png` (256; azul) y `_Crudo` (partido). Sin emisión.

## 3 · Esqueleto

El del M-00, sin huesos extra (los cascabeles son piezas rígidas con muelle procedural).

## 4 · Archivos

Maqueta: `PH_CJ03_Pirueta_LOD0/1/2.fbx` (Cuerpo), `PH_ACC_CJ03_Gorro_LOD0/1.fbx`, `PH_ACC_CJ03_Gorguera_LOD0/1.fbx`, imágenes
`PH_EXP_CaraDePayaso_*.png`. Final: sin `PH_`.

## 5 · Qué validará el importador (además de ENC-M-00 §1.8)

- Gorro completo ≤ 3,4 y de partido ≤ 2,7; altura ≤ 7,2 (objetivo 6,6).
- Frontal en partido ≤ 15 % (objetivo 3,9 %: gorguera de partido).
- Los cascabeles no llevan sonido asociado en el juego activo (marca en el manifiesto).
- La Cara de Payaso se coloca sin errores en los lienzos del M-00, del panda, del robot (como icono), del ninja y del pingüino.
- Gorro, cascabeles y gorguera sin colisión, sin masa y sin consulta.
