# Encargo al artista 3D · ENC-VR-02 · Colmillo de Hielo

Ficha: `docs/personajes/fichas/VR-02_Colmillo_de_Hielo.md` · Lámina: REF-39 y el despiece escrito (ficha §14) · Base:
`ENC-M-05.md` · Estado: [PROP], director-de-arte, 30-11-2026. Maqueta `PH_VR02_…` hasta el arte final.

**Reglas comunes:** `ENC-M-00.md` §1. Clase **Cabeza** sobre el M-05: **reutiliza** todo el molde del M-05 (cabeza, orejas,
melena, cola, marca de la frente elegida) y el cuerpo común del M-00. Con la opción A de la ficha (§13, B-3) solo cambia la textura
del molde (puntas de escarcha); con la opción B no se entrega textura de molde.

## 1 · Piezas y triángulos

| Bloque | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| Cuerpo común (M-00) | — | 1.600 | 800 | 300 |
| Molde del M-05 (ENC-M-05, sin cambios de malla) | — | 1.500 | 750 | 340 |
| `VR02_Chaqueta` | Solapas de 0,15, cuello de espiga abierto en V, huella en la manga **derecha** | 420 | 210 | 70 |
| `VR02_Pantalon` | Corto con franja cian | 200 | 100 | 40 |
| `VR02_Botas` | Marino con puntera gris | 180 | 90 | 40 |
| **Total** | | **3.900** | **1.950** | **790** |

(El molde del M-05 ya está en su tope; el cuerpo de serie se queda en 800 / 400 / 150 para no pasar de 4.000.)

**Accesorio** (archivo aparte)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_VR02_Cristales` · `Completos` | 17 prismas de 0,7 a 35°; ancho total 3,4 | 550 | 270 |
| `ACC_VR02_Cristales` · `Partido` | Los mismos recortados a 0,3 y casi verticales; ancho 2,9 | 400 | 200 |

## 2 · Texturas

`VR02_Molde_Color.png` (pelo del M-05 con puntas de escarcha `#E6F4F8`; solo con la opción A) · `VR02_Cuerpo_Color/Normal.png`
(punto marino, costura y galones cian, espiga del cuello) · `ZR_Frontal_VR02_Color.png` (camiseta con cordón en «X» y galones en alfa
0) · `ACC_VR02_Cristales_Color.png` (256; cian) y `_Escarcha` (`#CFEFF5`, ficha §13, B-2). Manoplas: `ZR_Manopla_M05_Color.png`. Sin
emisión.

## 3 · Esqueleto

El del M-05 (R15 del M-00 + `Oreja_L`, `Oreja_R`, `Cola_01…03`). Ningún hueso nuevo: los cristales son rígidos.

## 4 · Anclajes propios

Los cristales cuelgan de `NeckAttachment` (3,9); los de la nuca acaban a 4,15 y no tapan `TB_Etiqueta`.

## 5 · Archivos

Maqueta: `PH_VR02_ColmilloDeHielo_LOD0/1/2.fbx`, `PH_ACC_VR02_Cristales_LOD0/1.fbx`. Final: sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Huesos idénticos a los del M-05.
- Ancho ≤ 3,4 con los cristales completos y la melena del M-05; cristales de partido a ≤ 0,3 de la silueta.
- Frontal en partido ≤ 15 % (objetivo 13,6 %); la huella no está en la manga izquierda (brazalete).
- Cristales sin colisión, sin masa y sin consulta; sin emisión.
