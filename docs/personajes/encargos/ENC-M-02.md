# Encargo al artista 3D · ENC-M-02 · Panda «Bafle»

Ficha: `docs/personajes/fichas/M-02_Bafle.md` · Referencias: REF-05 (giro), REF-06 (despiece, patrones y telas), REF-07 (poses).
Reglas comunes: `ENC-M-00.md` §1. Depende de: ENC-M-00 aprobado. Estado: [PROP], director-de-arte, 30-11-2026.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §1) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M02_Cabeza` | Esfera 2,1 de lino, costura central; manchas, cejas y rayas de mejilla en textura | 640 | 320 | 140 |
| `M02_Rostro` | Lienzo; ojos a 5,05 (x ±0,45) **dentro de las manchas**, boca a 4,38 | 60 | 30 | 10 |
| `M02_Oreja_L` / `_R` | Disco negro 0,75 × 0,28; centro a 5,92, x ±0,8 | 2 × 110 | 2 × 55 | 2 × 25 |
| `M02_OrejaPlegada_L` / `_R` | Pegadas hacia atrás (sustituyen; no suman) | (2 × 90) | (2 × 45) | (2 × 20) |
| `M02_Hocico` | Abultamiento 0,7 × 0,45, sobresale 0,12, a 4,5 | 80 | 40 | 10 |
| `M02_Nariz` | 0,22 × 0,16 a 4,65 | 30 | 15 | 0 |
| **Subtotal** | | **1.030** | **515** | **210** |

**Cuerpo de serie «Chaleco de Fieltro»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M02_Chaleco` | Chaleco verde abierto con estrella y parches | 300 | 150 | 50 |
| `M02_Chaleco_Partido` | Mismo chaleco con solapas delanteras de **0,12** y sin estrella ni parches (sustituye al de serie en partido) | (300) | (150) | (50) |
| `M02_Camiseta` | Camiseta de lino con lazada «x» (el frontal es `ZR_Frontal`) | 120 | 60 | 20 |
| `M02_Pantalon` | Pantalón negro con dos franjas verdes por lado | 260 | 130 | 50 |
| `M02_Botas` | Botas negras con suela cosida crema | 200 | 100 | 30 |
| **Subtotal** | | **880** | **440** | **150** |

**Accesorios** (tope 600 / 300 cada uno)

| Archivo / malla | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M02_Cascos` · `Arco`, `Copa_L`, `Copa_R` | Arco de 0,22 a 0,12 sobre la coronilla; copas Ø 0,85 × **0,3** (piezas aparte para el muelle). Tapa de la copa con el **balón BL-01** (gajos rojo y crudo con estrella), no el de pentágonos | 160 + 2 × 180 = 520 | 260 |
| `ACC_M02_Munequeras` · `L`, `R` | Anillo 0,25 × 0,08 a 2,35, verde y crema | 2 × 100 = 200 | 100 |

**Total del molde con su look (sin accesorios): 1.600 + 1.030 + 880 = 3.510 / 1.755 / 660.**

## 2 · Texturas (512 px)
`M02_Molde_Color/Normal.png` (lino crema y manchas de punto negro), `M02_Piel_Color/Normal.png` (**hombros y brazos negros**,
antebrazos y piernas crema, pies negros), `M02_Cuerpo_Color/Normal.png` (fieltro verde, lino, punto negro),
`ZR_Frontal_M02_Color.png`, `ZR_Manopla_M02_Color.png` (256; en serie negra), `ACC_M02_Cascos_Color.png` (256),
`ACC_M02_Munequeras_Color.png` (128). Paleta: ficha §2.

**Ojos de serie:** sin «X» (revisión de parecidos): botón crema con dos agujeros o media luna, según la decisión del propietario.

## 3 · Esqueleto
R15 del M-00 + `Oreja_L`, `Oreja_R`. Sin cola.

## 4 · Archivos
Maqueta: `PH_M02_Bafle_LOD0/1/2.fbx`, `PH_ACC_M02_Cascos_LOD0/1.fbx`, `PH_ACC_M02_Munequeras_LOD0/1.fbx`. Final: sin `PH_`.

## 5 · Qué validará el importador (además de `ENC-M-00.md` §1.8)
- Altura 6,30 ± 0,05; ancho 2,70 ± 0,05 con los cascos (copas de 0,3: ≤ 0,3 de la silueta).
- Orejas plegadas presentes.
- `M02_Chaleco_Partido` presente; frontal en partido ≤ 15 % (objetivo 10,9 %).
- Brazos negros en la textura de piel, manoplas en malla `ZR_Manopla_*` aparte (para teñirlas sin teñir el brazo).
- Contraste del brazalete sobre el brazo negro ≥ 3:1 con los cuatro colores de equipo (Tomate, Cielo y los dos de daltonismo);
  si no, ribete crema de 0,05 en `ZR_Brazalete`.
- Revisión manual: sin ojos en «X» ni balón de pentágonos en ninguna textura.
