# Encargo al artista 3D · ENC-M-03 · Conejo «Turbo»

Ficha: `docs/personajes/fichas/M-03_Turbo.md` · Referencias: REF-08 (giro), REF-09 (despiece y telas), REF-10 (poses).
Reglas comunes: `ENC-M-00.md` §1. Depende de: ENC-M-00 aprobado. Estado: [PROP], director-de-arte, 30-11-2026.

> **Atención:** las orejas de la lámina no caben en la envolvente. Se modelan **al 72 %** y **inclinadas 15° hacia atrás**
> (punta a 7,15). No copiar el largo de REF-08.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §1) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M03_Cabeza` | Esfera 2,1 de arpillera, costura central | 640 | 320 | 140 |
| `M03_Rostro` | Lienzo; ojos a 5,0 (x ±0,45), boca a 4,42; nariz, bigotes y rubor en textura | 60 | 30 | 10 |
| `M03_Oreja_L` / `_R` | 1,5 de largo (1,25 visibles), 0,58 × 0,2; interior rosa 1,1 × 0,32; raíz a 5,75, x ±0,42; 6° fuera y 15° atrás | 2 × 200 | 2 × 100 | 2 × 50 |
| `M03_OrejaPlegada_L` / `_R` | Doblez a 0,35 de la raíz; punta a 6,25 (sustituyen; no suman) | (2 × 180) | (2 × 90) | (2 × 45) |
| `M03_Nariz` | Triángulo de 0,14 a 4,72 | 20 | 10 | 0 |
| `M03_Cola` | Pompón Ø 0,5 a 1,85, asoma 0,45 | 120 | 60 | 30 |
| **Subtotal** | | **1.240** | **620** | **280** |

**Cuerpo de serie «Cazadora Universitaria»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M03_Cazadora` | Cazadora cerrada con cremallera, cuello y puños de canalé, franjas en las mangas | 420 | 210 | 70 |
| `M03_Pantalon` | Pantalón corto crema con franjas rojas | 220 | 110 | 40 |
| `M03_Zapatillas` | Zapatillas rojas y crema | 240 | 120 | 40 |
| **Subtotal** | | **880** | **440** | **150** |

**Accesorio** (tope 600 / 300)

| Archivo / malla | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M03_Gafas` · `Copa_L`, `Copa_R`, `Correa` | Copas Ø 0,48 (lente 0,36), sobresalen 0,25; correa de 0,18 con dos «x»; se apoyan en la frente (copas a 5,7) y **no tienen posición sobre los ojos** | 2 × 160 + 160 = 480 | 240 |

Si el propietario elige la alternativa A de parecidos (gafas de una lente), la malla pasa a `Visera` (1,1 × 0,35) con el mismo
presupuesto.

**Total del molde con su look (sin accesorios): 1.600 + 1.240 + 880 = 3.720 / 1.860 / 730.**

## 2 · Texturas (512 px)
`M03_Molde_Color/Normal.png` (arpillera, fieltro rosa), `M03_Piel_Color/Normal.png`, `M03_Cuerpo_Color/Normal.png` (punto
rojo), **`M03_Cuerpo_Partido_Color.png`** (mangas y espalda crema #EFE0C4 con franjas granate #6B2A2A; variante de partido
propuesta, pendiente del guardian-de-juego), `ZR_Frontal_M03_Color.png` (estrella y parches con alfa 0, ribete de cintura con
alfa 1), `ZR_Manopla_M03_Color.png` (256), `ACC_M03_Gafas_Color.png` (256). Paleta: ficha §2.

## 3 · Esqueleto
R15 del M-00 + `Oreja_L_01`, `Oreja_L_02`, `Oreja_R_01`, `Oreja_R_02` (raíz y mitad de cada oreja, para el muelle y la
celebración «Remolino de Orejas») + `Cola_01` (pompón).

## 4 · Archivos
Maqueta: `PH_M03_Turbo_LOD0/1/2.fbx`, `PH_ACC_M03_Gafas_LOD0/1.fbx`. Final: sin `PH_`.

## 5 · Qué validará el importador (además de `ENC-M-00.md` §1.8)
- **Altura ≤ 7,2** con las orejas en reposo (objetivo 7,15) y con los huesos `Oreja_*` en su límite de muelle (no suben).
- Ancho ≤ 2,4 con el look; cola 0,45 ± 0,05 por detrás.
- Orejas plegadas presentes, punta ≤ 6,25.
- Gafas: ningún vértice por debajo de 5,46 (no tapan los ojos, §3.16); ≤ 0,3 de la silueta.
- Frontal en partido ≤ 15 % (objetivo 3,4 %).
- Textura de partido presente si se aprueba la variante.
