# Encargo al artista 3D · ENC-M-07 · Tortuga «Brújula»

Ficha: `docs/personajes/fichas/M-07_Brujula.md` (manda sobre las láminas) · Láminas: REF-27, REF-28 y el giro escrito (ficha §14)
· Estado: [PROP], director-de-arte, 30-11-2026. Mientras no llegue el arte final, el juego usa `PH_M07_…`, que nunca se presenta como
final.

**Reglas comunes:** `ENC-M-00.md` §1 (medidas, escala 1 stud = 0,28 m, pose, presupuesto por bloques, texturas, esqueleto, anclajes,
nombres, formato FBX 7.4 y validaciones). Aquí solo lo propio.

Clase **Apéndice mayor** (caparazón): usa el **cuerpo común** del M-00 sin cambios de cuello a pies.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M07_Cabeza` | Esfera 2,1, costura central, manchas y cicatriz en textura | 590 | 290 | 140 |
| `M07_Rostro` | Lienzo entre 4,35 y 5,35; ojos a 5,02 (x ±0,35) | 60 | 30 | 10 |
| `M07_Caparazon` | Domo 2,6 × 2,4 × 1,1 (y 1,6–4,0) con reborde, 6 placas, asas y parche del número de 0,95 × 1,15 | 850 | 430 | 200 |
| **Subtotal** | | **1.500** | **750** | **350** |

**Cuerpo de serie «Explorador»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M07_Chaleco` | Solapas de 0,15 en el frontal, bolsillos en los flancos, insignia de brújula en la hombrera izquierda | 450 | 220 | 80 |
| `M07_Rodilleras` | 0,45 × 0,4 en las rodillas | 80 | 40 | 10 |
| `M07_Botas` | Botas de cuero con costura | 170 | 90 | 40 |
| **Subtotal** | | **700** | **350** | **130** |

**Total del molde con su look: 1.600 + 1.500 + 700 = 3.800 / 1.900 / 780.**

**Accesorios y utilería** (archivos aparte)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M07_Gafas` | Montura, lentes y correa; en la frente (centro a 5,65). Tres texturas: lámina, A y B (ficha §15) | 350 | 170 |
| `ACC_M07_Mapa` (utilería) | Mapa doblado y abierto, rígido a la manopla derecha | 150 | 80 |

## 2 · Texturas (512 px salvo indicación)

`M07_Molde_Color/Normal.png` (punto verde, manchas, cicatriz; placas de fieltro, reborde y asas de cuero; **hueco del parche del
número** en crudo `#EFE3C8`, sin número) · `M07_Piel_Color/Normal.png` (punto verde sobre brazos y piernas del cuerpo común) ·
`M07_Cuerpo_Color/Normal.png` · `ZR_Frontal_M07_Color.png` + `ZR_Frontal_M07_Normal.png` (el **peto**: relieve de 3 × 4 celdas en la
normal; color con alfa de tinte 1 en la tela y 0 en las costuras) · `ZR_Manopla_M07_Color.png` (256) · `ACC_M07_Gafas_Color.png`
(256, con `_A` y `_B`) · `ACC_M07_Mapa_Color.png` (256). Sin emisión.

## 3 · Esqueleto

R15 del M-00 sin cambios. **Ningún hueso extra.** El caparazón se pesa a `UpperTorso` (70 %) y `LowerTorso` (30 %).

## 4 · Anclajes propios

`TB_Etiqueta` se desplaza a la superficie del caparazón: (0; 2,95; +1,8), mirando a +Z. `TB_Utileria` (propuesto) en `RightHand`,
(0; −0,1; 0), para el mapa. Los demás, los de ENC-M-00 §1.5.

## 5 · Archivos

Maqueta: `PH_M07_Brujula_LOD0/1/2.fbx`, `PH_ACC_M07_Gafas_LOD0/1.fbx`, `PH_ACC_M07_Mapa_LOD0/1.fbx`. Final: los mismos sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Altura 6,0 ± 0,02; ancho 2,6 ± 0,05 (caparazón); fondo del caparazón 1,1 ± 0,05 (≤ 1,4); sin cola.
- Frontal en partido: solo las solapas (13,6 %); la insignia y los bolsillos fuera del rectángulo 1,9–3,9 × ±1,1.
- Las gafas no tapan los ojos en ningún LOD (ninguna malla de `ACC_M07_Gafas` por debajo de 5,375).
- `TB_Etiqueta` sobre el caparazón y visible desde atrás.
- Caparazón, gafas y mapa sin colisión, sin masa y sin consulta; el mapa marcado como utilería (nunca en el juego activo).
