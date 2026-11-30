# Encargo al artista 3D · ENC-VR-01 · Remiendo Real

Ficha: `docs/personajes/fichas/VR-01_Remiendo_Real.md` · Lámina: REF-38 y el despiece escrito (ficha §14) · Base: `ENC-M-01.md` ·
Estado: [PROP], director-de-arte, 30-11-2026. Maqueta `PH_VR01_…` hasta el arte final. **Dos ojos de botón iguales** (C-02).

**Reglas comunes:** `ENC-M-00.md` §1. Clase **Apéndice mayor** (capa + alas de cordón) sobre el M-01: **reutiliza** cabeza, rostro,
orejas, hocico y nariz del M-01 (mismas mallas, textura nueva), su pantalón y sus botas, su bandolera y el cuerpo común del M-00.

## 1 · Piezas y triángulos

**Molde** (el del M-01 más el apéndice)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| Molde del M-01 (cabeza, rostro, orejas, hocico, nariz; ENC-M-01) | Sin cambios de malla | 1.160 | 580 | 250 |
| `VR01_CapaCorta` | De 3,9 a 2,0; bajo de 2,6; fondo 0,3; parche del número | 270 | 132 | 50 |
| `VR01_AlasCordonPlegadas` | Bucles recogidos: ancho 3,2; fondo total con la capa 1,2 | 340 | 170 | 50 |
| `VR01_Estrella_01…06` | 3 estrellas de 0,3 por ala con cordón de 0,2 (muelle en el cliente) | 6 × 15 | 6 × 8 | 0 |
| **Subtotal** | | **1.860** | **930** | **350** |

El bloque supera el tope de 1.500 de ENC-M-00 §1.2: **propuesta** para los moldes de apéndice mayor: el bloque «molde» puede pasar de
1.500 si el total sigue en ≤ 4.000 / 2.000 / 800 (lo aprueba el artista-tecnico, dueño de los presupuestos).

**Cuerpo de serie:** `M01_Pantalon` y `M01_Botas` del M-01 (460 / 230 / 90), sin el chaleco (REF-38 no lo lleva).

**Total en el juego activo: 1.600 + 1.860 + 460 = 3.920 / 1.960 / 740.**

**Fuera del juego activo** (entrada, gol, celebración, Vestidor):
- `VR01_CapaCompleta` (de 3,9 a 0,3; bajo de 3,2; esclavina, broches y estola): **350 / 172 / 70** en lugar de la corta → total
  **4.000 / 2.000 / 760**.
- `VR01_AlasCordonDesplegadas` con 10 estrellas: **1.200** triángulos en un solo LOD, en lugar de alas plegadas y 6 estrellas (§6.7).

**Accesorios** (archivos aparte)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_VR01_Corona` · `Completa` + `Partido` | Banda de 0,9, cuatro lóbulos que abren a 1,0 (no tocan las orejas del M-01), medallón y 8 perlas; arriba a 6,6 (completa) y 6,3 (partido) | 400 | 200 |
| `ACC_M01_Bandolera` (la del M-01) | Con un anclaje alternativo `Correa_BajoCapa` para el partido | (ENC-M-01) | |

## 2 · Texturas

`VR01_Molde_Color/Normal.png` sobre las UV del M-01 (punto chocolate `#5A3320`, dos ojos iguales, remiendo «× ×») ·
`VR01_Piel_Color/Normal.png` · `VR01_Apendice_Color/Normal.png` (terciopelo granate, estrellas, forro en rombos, fleco, cordón,
**hueco crudo del parche del número** en las dos capas) · `ACC_VR01_Corona_Color.png` (256). Frontal y manoplas: los del M-01
(`ZR_Frontal_M01_Color.png`, `ZR_Manopla_M01_Color.png`) con el pelaje chocolate. Sin emisión.

## 3 · Esqueleto

El del M-01 (R15 del M-00 + `Oreja_L`, `Oreja_R` y, si se aprueba, `Cola_01`) + **alas** `Ala_L_01`, `Ala_L_02`, `Ala_R_01`,
`Ala_R_02` (hijos de `UpperTorso`; raíz en x ±0,4 a 3,6, detrás de la capa). Hay que añadir `Ala_*` a ENC-M-00 §1.4 (ver ENC-M-11).
La capa **no** lleva huesos: se pesa a `UpperTorso`, `LowerTorso` y los muslos.

## 4 · Anclajes propios

`TB_Etiqueta` sobre la capa (0; 2,95; +1,05), en la corta y en la completa. Los demás, ENC-M-00 §1.5.

## 5 · Archivos

Maqueta: `PH_VR01_RemiendoReal_LOD0/1/2.fbx`, `PH_VR01_RemiendoReal_AlasDesplegadas.fbx`, `PH_ACC_VR01_Corona_LOD0/1.fbx`.
Final: sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Juego activo: altura 6,35 sin corona y 6,3 con la corona de partido; ancho 3,2; fondo plegado ≤ 1,4 (objetivo 1,2).
- Fuera: corona completa a 6,6; capa completa con bajo ≤ 3,4; alas desplegadas ≤ 6 (5,6) y ≤ 1.200 triángulos.
- `TB_Etiqueta` sobre la capa en las dos versiones.
- Frontal en partido ≤ 15 % (objetivo 1,4 %: broches); la estola solo en la capa completa.
- Ojos iguales (comparación de las dos zonas de ojo del atlas); ninguna gorra ni silbato (§6.13).
- Capa, alas, estrellas y corona sin colisión, sin masa y sin consulta.
