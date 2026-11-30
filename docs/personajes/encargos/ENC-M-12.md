# Encargo al artista 3D · ENC-M-12 · Alien «Órbita»

Ficha: `docs/personajes/fichas/M-12_Orbita.md` · Láminas: REF-44, REF-45 y las poses escritas (ficha §14) · Estado: [PROP],
director-de-arte, 30-11-2026. Maqueta `PH_M12_…` hasta el arte final.

**Reglas comunes:** `ENC-M-00.md` §1. Clase **Cabeza**: cuerpo común del M-00 sin cambios.

**Traje (decisión C-10, ficha §13, B-1):** con la opción A el traje es una **variante de patrón** del «Traje Espacial Acolchado» del
catálogo (misma malla del Cuerpo): aquí se entregan solo la textura «Órbita» y las piezas propias. Con la opción B se modela el
`M12_Traje` completo de la tabla.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M12_Cabeza` | Esfera 2,1 (la de la lámina es mayor: no se copia) | 490 | 250 | 110 |
| `M12_Rostro` | Lienzo; ojos almendrados a 5,0 (x ±0,45), boca a 4,45 | 60 | 30 | 10 |
| `M12_Antena_L` / `_R` | Tallo de 0,15 × 0,35 a 20°, bola de 0,38, anillo de base; arriba a 6,7 | 2 × 120 | 2 × 60 | 2 × 25 |
| `M12_AntenaPlegada_L` / `_R` | Dobladas 70° hacia atrás (no suman) | (2 × 100) | (2 × 50) | (2 × 20) |
| `M12_AntenaBurbuja_L` / `_R` | Dobladas dentro de un diámetro de 2,4, para el Casco de Burbuja (no suman) | (2 × 100) | (2 × 50) | (2 × 20) |
| **Subtotal** | | **790** | **400** | **170** |

**Cuerpo de serie «Traje de Órbita»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M12_Traje` | Mono acolchado, anillos del cuello (borde inferior a 3,85 en partido), hombreras, rodilleras, bolsa, botas | 900 | 450 | 150 |

**Total del molde con su look: 1.600 + 790 + 900 = 3.290 / 1.650 / 620.** Sin accesorios de serie.

## 2 · Texturas

`M12_Molde_Color/Normal.png` (punto verde, costura central, antenas) · `M12_Piel_Color/Normal.png` (manos verdes y lo que asome del
cuerpo común) · `M12_Cuerpo_Color/Normal.png` (nailon plateado acolchado con costura ocre; parche de planeta en la **hombrera
izquierda**; con la opción B, `M12_Cuerpo_Color_B.png` crudo y azul noche) · `ZR_Frontal_M12_Color.png` (pechera con el parche de
planeta y los remaches en alfa 0; cremallera como costura) · `ZR_Manopla_M12_Color.png` (256).

## 3 · Esqueleto

R15 del M-00 sin cambios + `Oreja_L`, `Oreja_R` en la base de cada antena (x ±0,45 a 5,9), hijos de `Head` (las antenas cuentan
como orejas a efectos del esqueleto). Las Antenas de Limpiapipas se anclan en esos mismos huesos cuando sustituyen a las del alien
(decisión C-11).

## 4 · Anclajes propios

`NeckAttachment` a 4,0 (anillos del cuello). Los demás, ENC-M-00 §1.5.

## 5 · Archivos

Maqueta: `PH_M12_Orbita_LOD0/1/2.fbx`. Final: `M12_Orbita_LOD0/1/2.fbx`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Altura 6,7 ± 0,05; ancho 2,5 ± 0,05 (hombreras); antenas 2,4.
- Cabeza: esfera de 2,1 ± 0,02.
- Las tres versiones de antenas presentes.
- Frontal en partido ≤ 15 % (objetivo 1,8 %: solo el borde de los anillos).
- Antenas y traje sin colisión, sin masa y sin consulta.
