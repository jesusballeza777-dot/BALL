# Encargo al artista 3D · ENC-CJ-01 · Pirata «Capitán Botón»

Ficha: `docs/personajes/fichas/CJ-01_Capitan_Boton.md` · Láminas: REF-47, REF-48 · Estado: [PROP], director-de-arte, 30-11-2026.
Maqueta `PH_CJ01_…` hasta el arte final.

**Reglas comunes:** `ENC-M-00.md` §1. **Conjunto de disfraz** sobre el M-00 (§6.8): sin molde ni esqueleto nuevos; un Cuerpo, tres
accesorios y la utilería, **cada pieza equipable suelta** en los demás moldes. Emblema del tricornio: el que elija el propietario
(botón con agujas o carrete con alfileres), **nunca calavera**. Manoplas, no guantes de dedos. Sable con punta redonda.

## 1 · Piezas y triángulos

| Bloque | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| Cuerpo común (M-00) | — | 1.600 | 800 | 300 |
| Molde del M-00 (`M00_Cabeza` + `M00_Rostro`) | Sin cambios | 700 | 350 | 150 |
| `CJ01_Casaca` (Cuerpo «Casaca de Capitán») | Solapas de 0,15, faldones hasta 1,0 con vuelo de 2,6, puños de 0,35, camisa con cordón (textura del frontal), pantalón de arpillera con remiendo, botas con vuelta | 900 | 450 | 150 |
| **Total** | | **3.200** | **1.600** | **600** |

**Accesorios y utilería** (archivos aparte; ≤ 600 / 300 cada uno)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_CJ01_Tricornio` · `Completo` / `Partido` / `Aplasta` (uno a la vez) | Completo 3,2 × 0,9 (arriba a 6,75); partido 2,7 (6,65); «Aplasta» con hueco para orejas, astas, cuernos y antenas plegadas; pañuelo con nudo al lado izquierdo (puntas de 0,45; de partido 0,25) | 600 | 300 |
| `ACC_CJ01_Parche` · `Ojo` / `Arriba` | Óvalo de 0,55 × 0,45 sobre el ojo izquierdo; versión subida a la frente para las reacciones automáticas | 80 | 40 |
| `ACC_CJ01_Cinturon` · `Cinturon`, `Hebilla`, `Bolsa`, `Bandolera`, `BandoleraEspalda` | Cinturón de 0,25 (borde superior a 1,9 en partido), bolsa en el flanco derecho, bandolera diagonal (serie) y por la espalda sin tapar la etiqueta (partido) | 400 | 200 |
| `ACC_CJ01_Sable` (utilería) | Hoja curva de 1,6 × 0,25, **punta de radio 0,12**, guarda de 0,3, mango de 0,4 | 200 | 100 |

## 2 · Texturas

`CJ01_Cuerpo_Color/Normal.png` (fieltro negro, cordón ocre, botones de latón, arpillera, remiendo, botas) ·
`ZR_Frontal_CJ01_Color.png` (camisa cruda; cordón en alfa 0) · `ZR_Manopla_CJ01_Color.png` (256; crudo `#E8D9B8` con el pulgar
insinuado) · `ACC_CJ01_Tricornio_Color.png` (256; emblema A y B en dos archivos `_A` y `_B`) · `ACC_CJ01_Parche_Color.png` (128) ·
`ACC_CJ01_Cinturon_Color.png` (256) · `ACC_CJ01_Sable_Color.png` (256). Sin emisión.

## 3 · Esqueleto

El del M-00, sin huesos extra. Los faldones de la casaca se pesan a `LowerTorso` y a los muslos.

## 4 · Anclajes propios

`ACC_CJ01_Parche`: desfase desde `FaceFrontAttachment` al ojo izquierdo (x −0,5, a 5,05) y, en `Arriba`, a 5,6. `TB_Utileria`
(propuesto) en `RightHand` para el sable.

## 5 · Archivos

Maqueta: `PH_CJ01_CapitanBoton_LOD0/1/2.fbx` (Cuerpo), `PH_ACC_CJ01_Tricornio_LOD0/1.fbx`, `PH_ACC_CJ01_Parche_LOD0/1.fbx`,
`PH_ACC_CJ01_Cinturon_LOD0/1.fbx`, `PH_ACC_CJ01_Sable_LOD0/1.fbx`. Final: sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Tricornio completo ≤ 3,4 (objetivo 3,2) y de partido ≤ 2,7 (0,3 de la cabeza); altura ≤ 7,2.
- Frontal en partido ≤ 15 % (objetivo 14,0 %: solapas + canto de la hebilla); la bandolera de partido no toca `TB_Etiqueta`.
- El parche tapa **un solo** ojo en las dos posiciones.
- Sable: radio de la punta ≥ 0,1; marcado como utilería (nunca en el juego activo); sin colisión, sin masa y sin consulta.
- Piezas sueltas: el tricornio «Aplasta» y la casaca se montan sin errores en el lobo y en el conejo (US-70).
- Manoplas esféricas de 0,9 (ningún dedo modelado).
