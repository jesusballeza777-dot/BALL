# Encargo al artista 3D · ENC-M-06 · Ajolote «Axo»

Ficha: `docs/personajes/fichas/M-06_Axo.md` · Referencias: REF-24 (giro), REF-25 (despiece y telas), REF-26 (poses).
Reglas comunes: `ENC-M-00.md` §1. Depende de: ENC-M-00 aprobado. Estado: [PROP], director-de-arte, 30-11-2026.

> **Atención:** las branquias de la lámina miden 3,7 de punta a punta. Se modelan **más cortas (0,62)** y con el abanico
> **25° más alto (75°, 40°, 5°)**: 3,24 de ancho. La cola se curva hacia el suelo (0,95 por detrás).

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §1) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M06_Cabeza` | Esfera 2,1 de lino rosa, costura central | 640 | 320 | 140 |
| `M06_Rostro` | Lienzo; ojos a 5,0 (x ±0,42), boca a 4,62; rubor en textura | 60 | 30 | 10 |
| `M06_Branquia_L1…L3`, `_R1…R3` | Cápsulas 0,62 × Ø 0,24 con base crema 0,3 × 0,2; raíz x ±0,88 (hundida 0,15), de 4,9 a 5,45; a 75°, 40° y 5° | 6 × 80 | 6 × 40 | 6 × 20 |
| `M06_BranquiaPlegada_L1…R3` | Abanico cerrado a 30°, 15° y 0°, largo 0,5 (sustituyen; no suman) | (6 × 70) | (6 × 35) | (6 × 15) |
| `M06_Cola` | Aleta de 1,4, borde magenta y centro crema, grueso 0,12; raíz a 1,8, punta a 0,5 de altura | 260 | 130 | 60 |
| **Subtotal** | | **1.440** | **720** | **330** |

**Cuerpo de serie «Sudadera de Charca»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M06_Sudadera` | Sudadera con capucha caída (anillo de 0,3), cremallera, bolsillos, mangas a rayas y puños rojos | 480 | 240 | 80 |
| `M06_Cordones` | Dos cordones de 0,05 × 0,6 con nudo, y tirador de 0,1 × 0,22 | 60 | 30 | 0 |
| `M06_Pantalon` | Pantalón corto rosa con vuelta crema | 200 | 100 | 40 |
| **Subtotal** | | **740** | **370** | **120** |

Los pies son de piel (rosa): no hay calzado. Sin accesorios de serie.

**Total del molde con su look: 1.600 + 1.440 + 740 = 3.780 / 1.890 / 750.**

## 2 · Texturas (512 px)
`M06_Molde_Color/Normal.png` (lino rosa, punto magenta, lino crema), `M06_Piel_Color/Normal.png` (manos, piernas y pies rosas),
`M06_Cuerpo_Color/Normal.png`, **`M06_Cuerpo_Partido_Color.png`** (mangas y espalda moradas #7A40B0 con rayas crema, solo si
`paleta.py` mide ΔE < 25 frente a Cielo o al azul de daltonismo), `ZR_Frontal_M06_Color.png` (cinta de la cremallera con
alfa 1, solapas de bolsillo con alfa 0), `ZR_Manopla_M06_Color.png` (256). Paleta: ficha §2.

## 3 · Esqueleto
R15 del M-00 + seis huesos de branquia tratados como orejas: `Oreja_L_B1`, `Oreja_L_B2`, `Oreja_L_B3`, `Oreja_R_B1`,
`Oreja_R_B2`, `Oreja_R_B3` (hijos de `Head`, en la raíz de cada branquia) + `Cola_01`, `Cola_02`, `Cola_03`.
El productor debe confirmar que las branquias cuentan como «orejas» para la regla de huesos extra (§7 A2).

## 4 · Archivos
Maqueta: `PH_M06_Axo_LOD0/1/2.fbx`. Final: `M06_Axo_LOD0/1/2.fbx`.

## 5 · Qué validará el importador (además de `ENC-M-00.md` §1.8)
- **Ancho ≤ 3,4** con las branquias en reposo (objetivo 3,24) y con los huesos `Oreja_*_B*` girados ±5° (límite del muelle).
- Altura 6,13 ± 0,05; cola ≤ 1,0 por detrás (objetivo 0,95).
- Branquias plegadas presentes (seis mallas), ancho plegado ≤ 2,9.
- Frontal en partido ≤ 15 % (objetivo 6,4 %).
- Branquias y cola sin colisión, sin masa y sin consulta.
