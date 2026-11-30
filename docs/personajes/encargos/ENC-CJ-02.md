# Encargo al artista 3D · ENC-CJ-02 · Ninja «Hilván»

Ficha: `docs/personajes/fichas/CJ-02_Hilvan.md` · Láminas: REF-49, REF-50, REF-51 · Estado: [PROP], director-de-arte, 30-11-2026.
Maqueta `PH_CJ02_…` hasta el arte final.

**Reglas comunes:** `ENC-M-00.md` §1. **Conjunto de disfraz** sobre el M-00 (§6.8): un Cuerpo, tres accesorios y la utilería, cada
pieza equipable suelta. Sin armas de ningún tipo.

## 1 · Piezas y triángulos

| Bloque | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| Cuerpo común (M-00) | — | 1.600 | 800 | 300 |
| Molde del M-00 (`M00_Cabeza` + `M00_Rostro`) | Sin cambios | 700 | 350 | 150 |
| `CJ02_Kimono` (Cuerpo «Kimono de Hilván») | Solapa cruzada de 0,18 (hombro derecho → cadera izquierda), mangas con puño, pantalón bombacho con vendas, rodilleras con «X», botas redondas | 900 | 450 | 150 |
| **Total** | | **3.200** | **1.600** | **600** |

**Accesorios y utilería** (archivos aparte; ≤ 600 / 300)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_CJ02_Capucha` · `Normal` / `Aplasta` | Ancho 2,5, punta de 0,35 hacia atrás (arriba a 6,35); abertura de 1,5 × 1,3 (de 4,3 a 5,6); «Aplasta» con hueco para orejas, astas, cuernos y antenas plegadas | 450 | 220 |
| `ACC_CJ02_Mascara` · `Normal` / `Hocico` | Media esfera delantera acolchada de 3,95 a 4,75; versión con bolsa para moldes con hocico | 200 | 100 |
| `ACC_CJ02_Faja` · `Faja`, `Nudo`, `Caida_L`, `Caida_R` | Alto 0,35, borde superior a 1,9 en partido; caídas de 0,45 con muelle en el cliente | 300 | 150 |
| `ACC_CJ02_Pergamino` (utilería) | Rollo de 0,8 × 0,25 cerrado; abierto 0,8 × 0,6 | 150 | 80 |

## 2 · Texturas

`CJ02_Cuerpo_Color/Normal.png` (lino negro pardo `#2A2626`, solapa y puños marino, rodilleras, costura ocre) ·
`ZR_Frontal_CJ02_Color.png` (delantero del kimono con alfa de tinte; la solapa cruzada con alfa 0) · `ZR_Manopla_CJ02_Color.png` (256) ·
`ACC_CJ02_Capucha_Color.png` (256; violeta con costura central) · `ACC_CJ02_Mascara_Color.png` (256; rombos) y
`ACC_CJ02_Mascara_Pliegues_Normal.png` (512; 4 × 4 celdas de 128 px con los pliegues de la máscara por expresión: U, redondo, de
lado, liso, bigote, cremallera, colmillos, lengua, burbuja; los usa el sistema de expresiones) · `ACC_CJ02_Faja_Color.png` (256) ·
`ACC_CJ02_Pergamino_Color.png` (256; una jugada de la pizarra táctica cosida, **sin letras**). Sin emisión.

## 3 · Esqueleto

El del M-00, sin huesos extra.

## 4 · Anclajes propios

`TB_Utileria` (propuesto) en `RightHand` para el pergamino. La punta de la capucha acaba a 3,95 y no tapa `TB_Etiqueta`.

## 5 · Archivos

Maqueta: `PH_CJ02_Hilvan_LOD0/1/2.fbx` (Cuerpo), `PH_ACC_CJ02_Capucha_LOD0/1.fbx`, `PH_ACC_CJ02_Mascara_LOD0/1.fbx`,
`PH_ACC_CJ02_Faja_LOD0/1.fbx`, `PH_ACC_CJ02_Pergamino_LOD0/1.fbx`. Final: sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Capucha a ≤ 0,3 de la silueta de la cabeza (objetivo 0,2); altura ≤ 7,2 (objetivo 6,35).
- La franja de los ojos (4,75–5,6) queda libre con capucha y máscara puestas.
- Frontal en partido ≤ 15 % (objetivo 9,8 %: solapa cruzada).
- Atlas de pliegues con sus 16 celdas.
- Accesorios y pergamino sin colisión, sin masa y sin consulta; el pergamino marcado como utilería.
