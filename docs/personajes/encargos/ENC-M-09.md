# Encargo al artista 3D · ENC-M-09 · Reno «Cascabel»

Ficha: `docs/personajes/fichas/M-09_Cascabel.md` · Láminas: REF-32, REF-33, REF-34 · Estado: [PROP], director-de-arte, 30-11-2026.
Maqueta `PH_M09_…` hasta el arte final. **La nariz se modela en la alternativa que elija el propietario** (A botón marrón o B
fieltro negro, ficha §15): nunca roja.

**Reglas comunes:** `ENC-M-00.md` §1. Clase **Cabeza**: cuerpo común del M-00 sin cambios.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M09_Cabeza` | Esfera 2,1 con máscara en corazón y puntadas de mejilla | 540 | 270 | 120 |
| `M09_Rostro` | Lienzo en la máscara; ojos a 5,05 (x ±0,42), boca a 4,5 | 60 | 30 | 10 |
| `M09_Nariz` | Botón de 0,4 (A) o triángulo de 0,45 × 0,3 (B) | 40 | 20 | 0 (pintada) |
| `M09_Oreja_L` / `_R` | Hoja de 0,6 × 0,4, 20° hacia abajo, a 5,45 | 2 × 80 | 2 × 40 | 2 × 20 |
| `M09_OrejaPlegada_L` / `_R` | Pegadas, punta en x ±1,2 (no suman) | (2 × 70) | (2 × 35) | (2 × 15) |
| `M09_Asta_L` / `_R` | Tallo de 0,22 con 3 puntas; base en x ±0,6 a 5,75; arriba a 7,1 | 2 × 180 | 2 × 90 | 2 × 40 |
| `M09_AstaPlegada_L` / `_R` | Abatidas 60° hacia atrás, 0,4 sobre la cabeza (no suman) | (2 × 150) | (2 × 75) | (2 × 35) |
| **Subtotal** | | **1.160** | **580** | **250** |

**Cuerpo de serie «Explorador de Invierno»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M09_Chaleco` | Solapas de 0,15; bolsillos en los flancos (la camiseta con el medallón es la textura del frontal) | 360 | 180 | 60 |
| `M09_Pantalon` | Cargo con bolsillos laterales y cinturón (borde superior a 1,9 en partido) | 260 | 130 | 50 |
| `M09_Botas` | Botas con calentadores crudos | 240 | 120 | 40 |
| **Subtotal** | | **860** | **430** | **150** |

**Total del molde con su look: 1.600 + 1.160 + 860 = 3.620 / 1.810 / 700.**

**Accesorios** (archivos aparte)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M09_Gafas` | Aviador cobrizo en la frente (centro a 5,7, de 5,4 a 6,0) | 300 | 150 |
| `ACC_M09_Panuelo` · `Nudo` + `Punta` + `PuntaPartido` | Punta de serie 0,9 × 0,35; de partido 0,6 × 0,12 | 200 | 100 |

## 2 · Texturas

`M09_Molde_Color/Normal.png` (punto marrón, máscara, interior de orejas, astas con borde ocre) · `M09_Piel_Color/Normal.png` ·
`M09_Cuerpo_Color/Normal.png` · `ZR_Frontal_M09_Color.png` (camiseta crema con el medallón en alfa 0 para quitarlo en partido) ·
`ZR_Manopla_M09_Color.png` (256) · `ACC_M09_Gafas_Color.png`, `ACC_M09_Panuelo_Color.png` (256). Sin emisión.

## 3 · Esqueleto

R15 del M-00 sin cambios + `Oreja_L`, `Oreja_R` (orejas) y `Oreja_L_2`, `Oreja_R_2` (astas: cuentan como orejas a efectos del
esqueleto, §6.3), hijos de `Head` en la raíz de cada pieza. Sin cola.

## 4 · Archivos

Maqueta: `PH_M09_Cascabel_LOD0/1/2.fbx`, `PH_ACC_M09_Gafas_LOD0/1.fbx`, `PH_ACC_M09_Panuelo_LOD0/1.fbx`. Final: sin `PH_`.

## 5 · Qué validará el importador (además de ENC-M-00 §1.8)

- Altura 7,1 ± 0,05 (astas); ancho 3,3 ± 0,05 (orejas) y astas ≤ 3,2; sin cola.
- Mallas plegadas de orejas y astas presentes (obligatorias); astas plegadas ≤ 6,4.
- Frontal en partido ≤ 15 % (objetivo 14,4 %: solapas + punta corta del pañuelo).
- Color de la nariz a ΔE > 20 de `#C0242C` (comprobación sobre el atlas).
- Orejas, astas y accesorios sin colisión, sin masa y sin consulta.
