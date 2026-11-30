# Encargo al artista 3D · ENC-M-08 · Pingüino «Pompón»

Ficha: `docs/personajes/fichas/M-08_Pompon.md` · Láminas: REF-29, REF-30, REF-31 · Estado: [PROP], director-de-arte, 30-11-2026.
Maqueta `PH_M08_…` hasta el arte final.

**Reglas comunes:** `ENC-M-00.md` §1. Aquí solo lo propio.

Clase **Cuerpo completo**: **no usa el cuerpo común**; trae su propia malla de cuello a pies sobre el **mismo esqueleto R15** y con
la misma hitbox. Es el encargo más arriesgado (QA-58): se entrega primero un bloque sin texturas para la prueba de paridad A-01…A-40.

## 1 · Piezas y triángulos

**Cuerpo propio** (sustituye al común; mismo tope 1.600 / 800 / 300, zonas reservadas incluidas)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M08_Cuerpo` | Huevo de 2,6 de ancho (y 0,45–4,1), aletas de 2,2 aplanadas, patas de 0,65 × 1,0 | 1.220 | 610 | 230 |
| `ZR_Frontal` | Peto de 2,2 × 2,0 con esquinas de 0,35 | 120 | 60 | 20 |
| `ZR_Manopla_L` / `_R` | Puntas de aleta de 0,9 × 0,9 × 0,5 | 2 × 100 | 2 × 50 | 2 × 20 |
| `ZR_Brazalete` | Banda de 0,3 en la aleta izquierda, a 3,25 | 60 | 30 | 10 |
| **Subtotal** | | **1.600** | **800** | **300** |

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M08_Cabeza` | Esfera 2,1 con la máscara en relieve de 0,03 | 540 | 270 | 110 |
| `M08_Rostro` | Lienzo = máscara (de 4,3 a 5,6); ojos a 5,0 (x ±0,45) | 60 | 30 | 10 |
| `M08_PicoCerrado` / `M08_PicoAbierto` | 0,55 × 0,35, sobresale 0,35; se intercambian (cuenta uno) | 50 | 20 | 10 |
| `M08_Cola` | Lengüeta de 0,45 × 0,3, sobresale 0,4 | 60 | 30 | 0 |
| **Subtotal** | | **710** | **350** | **130** |

Cuerpo de serie: **ninguno** (las ranuras `cuerpo` y `patron` son incompatibles con el pingüino).

**Total: 1.600 + 710 = 2.310 / 1.150 / 430.**

**Accesorios** (archivos aparte)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M08_Gorro` · `Copa` + `Pompon` | Canalé con vuelta; pompón de 0,65 aparte (muelle en el cliente); posición de partido del pompón 0,3 más baja | 330 + 120 | 160 + 60 |
| `ACC_M08_Bufanda` · `Anillo` + `Extremo` + `ExtremoPartido` | Vuelta de 0,35 y caída de 0,45 × 1,0 con flecos; caída de partido sobre el hombro izquierdo | 300 + 250 | 150 + 130 |

## 2 · Texturas

`M08_Molde_Color/Normal.png` (cabeza, máscara, mejillas, pico, cola) · `M08_Piel_Color/Normal.png` (huevo, aletas, patas) ·
`ZR_Frontal_M08_Color.png` (peto con alfa de tinte; costura crudo con alfa 0) · `ZR_Manopla_M08_Color.png` (256) ·
`ACC_M08_Gorro_Color.png` y `ACC_M08_Bufanda_Color.png` (256; variantes `_Partido` en azul marino `#1E2F5C`, ficha §13, B-3).

## 3 · Esqueleto

R15 del M-00 sin cambios + `Cola_01` (hijo de `LowerTorso`, en la raíz de la cola). Nada más: el pico se resuelve con dos mallas.
Los muslos quedan dentro del huevo: la parte baja del huevo se pesa entre `LowerTorso` y `LeftUpperLeg`/`RightUpperLeg` para que se
deforme al correr sin que asomen las piernas.

## 4 · Anclajes propios

`NeckAttachment` a 3,85 (el huevo no tiene cuello); `BodyBackAttachment` y `TB_Etiqueta` sobre la superficie del huevo (z = +1,0);
los demás, ENC-M-00 §1.5.

## 5 · Archivos

Maqueta: `PH_M08_Pompon_LOD0/1/2.fbx`, `PH_ACC_M08_Gorro_LOD0/1.fbx`, `PH_ACC_M08_Bufanda_LOD0/1.fbx`. Final: sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8, salvo el punto 9, que no aplica)

- Altura 6,0 sin gorro y 6,9 con gorro; ancho 2,6 ± 0,05; cola 0,4 ± 0,05.
- **El huevo no supera la cápsula de la hitbox** (2,6 de ancho) y las aletas miden 2,2 con la punta de 0,9.
- `ZR_Frontal`, `ZR_Manopla_L/R` y `ZR_Brazalete` existen, separadas, con alfa de tinte; la bufanda de partido tapa ≤ 2,5 %.
- Paridad: el importador reproduce A-01…A-40 sobre el modelo y avisa si un vértice de las piernas asoma fuera del huevo (QA-58).
- Cola, gorro y bufanda sin colisión, sin masa y sin consulta.
