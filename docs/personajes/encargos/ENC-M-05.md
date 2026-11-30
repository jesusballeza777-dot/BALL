# Encargo al artista 3D · ENC-M-05 · Lobo «Colmillo»

Ficha: `docs/personajes/fichas/M-05_Colmillo.md` · Referencias: REF-21 (giro), REF-22 (despiece y telas), REF-23 (poses).
Reglas comunes: `ENC-M-00.md` §1. Depende de: ENC-M-00 aprobado. Es la base de VR-02 «Colmillo de Hielo» (encargo aparte).
Estado: [PROP], director-de-arte, 30-11-2026.

> **Atención:** **sin rayo en la frente** (§6.12). Se modela la alternativa que elija el propietario: A) zigzag cosido en la
> mejilla izquierda (textura) o B) mechón claro en la frente (malla). La huella de la solapa se cambia por un colmillo bordado.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350; es el molde más cargado: melena + cola)

| Malla | Medidas (ficha §1) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M05_Cabeza` | Esfera 2,1 de punto oscuro, costura central naranja; cejas de fieltro en relieve de normales | 560 | 280 | 120 |
| `M05_Rostro` | Lienzo; ojos a 5,05 (x ±0,42), boca a 4,40 sobre el hocico | 60 | 30 | 10 |
| `M05_Oreja_L` / `_R` | Triángulo base 0,8, alto 0,75; base a 5,7, x ±0,6, 15° fuera | 2 × 80 | 2 × 40 | 2 × 20 |
| `M05_OrejaPlegada_L` / `_R` | Punta a 6,15 (sustituyen; no suman) | (2 × 70) | (2 × 35) | (2 × 15) |
| `M05_Melena` | Tres capas de mechones por lado y 5 en la nuca, de 4,0 a 5,6, hasta x ±1,42; **rígida** | 320 | 160 | 80 |
| `M05_Hocico` | 1,0 × 0,75, sobresale 0,35; nariz 0,3 × 0,2 incluida | 140 | 70 | 30 |
| `M05_Cola` | Tupida, 1,4 de largo, Ø 0,7; raíz a 2,0; baja en diagonal, ≤ 0,95 por detrás, punto más alto 2,2 | 260 | 130 | 60 |
| **Subtotal** | | **1.500** | **750** | **340** |

Con la alternativa B (mechón, 40 / 20 / 10), la melena baja a 280 / 140 / 70 para no pasar del tope.

**Cuerpo de serie «Chaqueta de Manada»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M05_Chaqueta` | Chaqueta con cuello alto, ribetes, bolsillos con botón y colmillo bordado | 420 | 210 | 70 |
| `M05_Chaqueta_Partido` | Solapas de **0,12**, sin emblema (sustituye en partido) | (420) | (210) | (70) |
| `M05_Camiseta` | Camiseta con lazada «X» (el frontal es `ZR_Frontal`) | 80 | 40 | 10 |
| `M05_Pantalon` | Pantalón con franja lateral | 200 | 100 | 40 |
| `M05_Botas` | Calcetines grises y botas con puntera clara | 200 | 100 | 30 |
| **Subtotal** | | **900** | **450** | **150** |

Sin accesorios de serie.

**Total del molde con su look: 1.600 + 1.500 + 900 = 4.000 / 2.000 / 790** (justo en el tope; no hay margen).

## 2 · Texturas (512 px)
`M05_Molde_Color/Normal.png` (punto oscuro, fieltro claro, interior salmón), `M05_Piel_Color/Normal.png`,
`M05_Cuerpo_Color/Normal.png` (ribetes naranjas #E8901E), **`M05_Cuerpo_Partido_Color.png`** (ribetes, costuras de la chaqueta
y franja en mostaza #C9A040; variante de partido propuesta por el riesgo de daltonismo), `ZR_Frontal_M05_Color.png` (lazada «X»
con alfa 0), `ZR_Manopla_M05_Color.png` (256). Paleta: ficha §2.

## 3 · Esqueleto
R15 del M-00 + `Oreja_L`, `Oreja_R` + `Cola_01`, `Cola_02`, `Cola_03`. La melena **no** lleva huesos.

## 4 · Archivos
Maqueta: `PH_M05_Colmillo_LOD0/1/2.fbx`. Final: `M05_Colmillo_LOD0/1/2.fbx`.

## 5 · Qué validará el importador (además de `ENC-M-00.md` §1.8)
- Altura 6,50 ± 0,05; ancho 2,85 ± 0,05 (melena); cola ≤ 1,0 (objetivo 0,95) y ningún vértice de la cola por encima de 2,3 en
  la espalda (la etiqueta empieza en 2,4; QA-56).
- Triángulos exactos: el molde está en el tope; cualquier exceso falla.
- Orejas plegadas presentes.
- `M05_Chaqueta_Partido` presente; frontal en partido ≤ 15 % (objetivo 13,2 %).
- Revisión manual: ningún rayo en texturas ni mallas.
