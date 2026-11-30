# Encargo al artista 3D · ENC-M-04 · Gato «Ovillo»

Ficha: `docs/personajes/fichas/M-04_Ovillo.md` · Referencias: REF-11 (giro), REF-12 (despiece y telas), REF-20 (poses).
Reglas comunes: `ENC-M-00.md` §1. Depende de: ENC-M-00 aprobado. Estado: [PROP], director-de-arte, 30-11-2026.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §1) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M04_Cabeza` | Esfera 2,1 atigrada con máscara crema hasta 4,95; costura central | 640 | 320 | 140 |
| `M04_Rostro` | Lienzo; ojos a 5,05 (x ±0,45) con halo crema, boca a 4,4 | 60 | 30 | 10 |
| `M04_Oreja_L` / `_R` | Triángulo base 0,75, alto 0,7, grueso 0,22; base a 5,75, x ±0,55, 12° fuera | 2 × 90 | 2 × 45 | 2 × 20 |
| `M04_OrejaPlegada_L` / `_R` | Punta a 6,15 (sustituyen; no suman) | (2 × 80) | (2 × 40) | (2 × 20) |
| `M04_Nariz` | Triángulo 0,16 a 4,62 | 20 | 10 | 0 |
| `M04_Bigotes` | 6 cordones de 0,5 × Ø 0,04, sobresalen 0,25 | 120 | 60 | 0 (pintados) |
| `M04_Cola` | Tubo Ø 0,42, 1,9 de largo, 6 franjas; raíz a 1,95; en «?» detrás, x de −0,6 a 0, máximo 0,85 por detrás | 380 | 190 | 90 |
| **Subtotal** | | **1.400** | **700** | **280** |

**Cuerpo de serie «Chaqueta de Piloto»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M04_Chaqueta` | Chaqueta abierta con bolsillo y botón | 380 | 190 | 60 |
| `M04_Chaqueta_Partido` | Solapas delanteras de **0,12** (sustituye en partido) | (380) | (190) | (60) |
| `M04_Camiseta` | Camiseta naranja (el frontal es `ZR_Frontal`) | 100 | 50 | 20 |
| `M04_Pantalon` | Pantalón gris | 200 | 100 | 40 |
| `M04_Botas` | Calcetines rayados y botas con suela crema | 220 | 110 | 30 |
| **Subtotal** | | **900** | **450** | **150** |

**Accesorios** (tope 600 / 300 cada uno)

| Archivo / malla | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M04_Gafas` · `Copa_L`, `Copa_R`, `Correa`, `Banda` | Copas Ø 0,55 (lente 0,42), sobresalen 0,28; botones de latón con «x»; banda morada | 520 | 260 |
| `ACC_M04_Bufanda` · `Anillo`, `Extremo` | Anillo de 0,32; extremo 0,55 × 1,7 con huella y flecos (pieza aparte) | 260 + 220 = 480 | 240 |
| `ACC_M04_Bufanda` · `Nudo_Partido` | Bufanda corta de partido: nudo de 0,35 con la huella sobre el hombro izquierdo (sustituye al extremo) | (80) | (40) |
| `ACC_M04_Cinturon` | Correa 0,16 y hebilla 0,22 × 0,2; anclaje alternativo `Cinturon_Partido` a 1,82 | 120 | 60 |

**Total del molde con su look (sin accesorios): 1.600 + 1.400 + 900 = 3.900 / 1.950 / 730.** Está cerca del tope: si la maqueta
necesita más cola, se recorta de los bigotes (pintados desde LOD1).

## 2 · Texturas (512 px)
`M04_Molde_Color/Normal.png` (tela gris atigrada, lino crema), `M04_Piel_Color/Normal.png` (brazos grises, piernas rayadas),
`M04_Cuerpo_Color/Normal.png` (lona, punto naranja), `ZR_Frontal_M04_Color.png` (estrella con alfa 0),
`ZR_Manopla_M04_Color.png` (256; morada de serie), `ACC_M04_Gafas_Color.png` (256; lentes con degradado pintado, sin emisión),
`ACC_M04_Bufanda_Color.png` (256), `ACC_M04_Cinturon_Color.png` (128). Paleta: ficha §2.

## 3 · Esqueleto
R15 del M-00 + `Oreja_L`, `Oreja_R` + `Cola_01`, `Cola_02`, `Cola_03`, `Cola_04` (hijos de `LowerTorso`). Los bigotes no llevan
hueso: van rígidos en la cabeza.

## 4 · Archivos
Maqueta: `PH_M04_Ovillo_LOD0/1/2.fbx`, `PH_ACC_M04_Gafas_LOD0/1.fbx`, `PH_ACC_M04_Bufanda_LOD0/1.fbx`,
`PH_ACC_M04_Cinturon_LOD0/1.fbx`. Final: sin `PH_`.

## 5 · Qué validará el importador (además de `ENC-M-00.md` §1.8)
- Altura 6,55 ± 0,05; ancho ≤ 2,6 (bigotes); cola ≤ 0,85 por detrás y dentro de x ∈ [−0,6, 0] en reposo.
- Orejas plegadas presentes.
- `M04_Chaqueta_Partido` y `Nudo_Partido` presentes; frontal en partido ≤ 15 % (objetivo 13,2 %); cinturón de partido fuera
  del frontal.
- 3 accesorios en partido, todos a ≤ 0,3 de la silueta (gafas 0,28).
- Contraste de la tinta de los ojos con su halo frente al gris ≥ 3:1.
