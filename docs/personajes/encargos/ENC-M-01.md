# Encargo al artista 3D · ENC-M-01 · Oso «Remiendo»

Ficha: `docs/personajes/fichas/M-01_Remiendo.md` · Referencias: REF-02 (giro), REF-03 (despiece y telas), REF-04 (poses).
Reglas comunes (escala, presupuesto, texturas, esqueleto, anclajes, nombres, FBX y validaciones generales): `ENC-M-00.md` §1.
Depende de: ENC-M-00 aprobado (cuerpo común). Estado: [PROP], director-de-arte, 30-11-2026.

## 1 · Piezas y triángulos

**Molde** (cabeza y piezas propias; tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §1) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M01_Cabeza` | Esfera 2,1, costura central con hilo mostaza, marcas «xx» en relieve de 0,01 | 640 | 320 | 140 |
| `M01_Rostro` | Lienzo entre 4,3 y 5,6; ojos a 5,15 (x ±0,42) | 60 | 30 | 10 |
| `M01_Oreja_L` / `_R` | Disco 0,8 × 0,3, interior 0,5; centro a 5,95, x ±0,86, 25° hacia fuera | 2 × 120 | 2 × 60 | 2 × 30 |
| `M01_OrejaPlegada_L` / `_R` | Pegadas hacia atrás, punta a 6,1 (sustituyen a las normales: no suman) | (2 × 100) | (2 × 50) | (2 × 25) |
| `M01_Hocico` | Elipse 1,0 × 0,7, sobresale 0,3, centro a 4,55 | 180 | 90 | 40 |
| `M01_Nariz` | Botón 0,26 × 0,18 a 4,78 | 40 | 20 | 0 (pintada) |
| **Subtotal** | | **1.160** | **580** | **250** |

**Cuerpo de serie «Chaleco de Remiendo»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M01_Chaleco` | Chaleco de punto con peto rojo y estrella de fieltro (la estrella, en el frontal, va en la textura con alfa 0 para poder quitarla en partido) | 360 | 180 | 60 |
| `M01_Pantalon` | Pantalón corto con remiendo verde y «x» | 260 | 130 | 50 |
| `M01_Botas` | Botas de punto con suela cosida | 200 | 100 | 40 |
| `M01_Vendas` | Vendas crema de los brazos (la del brazo superior izquierdo coincide con `ZR_Brazalete`) | 60 | 30 | 0 |
| **Subtotal** | | **880** | **440** | **150** |

**Accesorios** (archivos aparte; tope 600 / 300 cada uno)

| Archivo / malla | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M01_Bufanda` · `Anillo` + `Extremo` | Anillo Ø 2,4 × 0,3 y extremo de 0,45 × 1,2 con flecos (pieza aparte para el muelle del cliente) | 260 + 200 | 130 + 100 |
| `ACC_M01_Bandolera` · `Correa`, `Hebilla`, `Cinturon`, `Rinonera_L`, `Rinonera_R` | Correa de 0,2 (serie) **y** correa de 0,15 (partido) en mallas distintas; riñoneras de 0,5 × 0,45 × 0,25 | 140 + 120 + 2 × 150 = 560 | 280 |

Posiciones de partido que debe traer el accesorio (como anclajes alternativos): `Cinturon_Partido` a 1,82; `Rinonera_Partido_L/R`
en x = ±1,15 girados 70°; `Extremo_Partido` en la espalda, x = −0,8, 0,6 de largo.

**Total del molde con su look (sin accesorios): 1.600 + 1.160 + 880 = 3.640 / 1.820 / 700.**

## 2 · Texturas (512 px)
`M01_Molde_Color/Normal.png` (punto grueso; pelaje #8E4F27 o canela #8A4A24 según la decisión de parecidos), `M01_Piel_Color/Normal.png`
(pelaje en brazos y piernas), `M01_Cuerpo_Color/Normal.png`, `ZR_Frontal_M01_Color.png` (peto y chaleco con alfa de tinte;
estrella con alfa 0 y capa aparte para quitarla), `ZR_Manopla_M01_Color.png` (256), `ACC_M01_Bufanda_Color.png` (256),
`ACC_M01_Bandolera_Color.png` (256). Paleta: ficha §2.

**Ojos:** dos botones negros iguales (C-02). La estrella **no** va en el ojo.

## 3 · Esqueleto
R15 del M-00 sin cambios + `Oreja_L`, `Oreja_R` (hijos de `Head`, en la raíz de cada oreja). `Cola_01` solo si el productor
aprueba la cola (ficha CH-01-3).

## 4 · Archivos
Maqueta: `PH_M01_Remiendo_LOD0.fbx`, `_LOD1.fbx`, `_LOD2.fbx`, `PH_ACC_M01_Bufanda_LOD0/1.fbx`, `PH_ACC_M01_Bandolera_LOD0/1.fbx`.
Final: los mismos sin `PH_`. Mallas con `PH_` en la maqueta; huesos y anclajes nunca.

## 5 · Qué validará el importador (además de `ENC-M-00.md` §1.8)
- Altura 6,35 ± 0,05 (orejas); ancho ≤ 2,9 con el look de serie; sin cola o cola ≤ 0,2.
- Orejas plegadas presentes (obligatorias en moldes con orejas) y con punta ≤ 6,1.
- Frontal en partido: proyección de correa de 0,15 + hebilla + anillo de bufanda ≤ 15 % (objetivo 12,0 %); cinturón y
  riñoneras de partido fuera del rectángulo 1,9–3,9 × ±1,1.
- Accesorios de partido a ≤ 0,3 de la silueta (riñoneras 0,25).
- Bufanda, bandolera y orejas sin colisión, sin masa y sin consulta.
- Revisión manual del director-de-arte: ojos iguales, ni gorra ni silbato en ninguna pieza (§6.13).
