# Encargo al artista 3D · ENC-M-10 · Robot «Tuerca»

Ficha: `docs/personajes/fichas/M-10_Tuerca.md` · Láminas: REF-35, REF-36, REF-40 · Estado: [PROP], director-de-arte, 30-11-2026.
Maqueta `PH_M10_…` hasta el arte final. **Sin la «R»**: el panel del pecho lleva el emblema que elija el propietario (tuerca o
engranaje, ficha §15). Los ojos de la pantalla los pone el sistema de expresiones.

**Reglas comunes:** `ENC-M-00.md` §1. Clase **Cabeza**: cuerpo común del M-00 sin cambios.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M10_Cabeza` | Caja redondeada de 2,0 × 1,9 × 1,9, radio 0,5 (y 4,0–5,9) | 520 | 260 | 110 |
| `M10_Rostro` | La pantalla: 1,5 × 1,05, hundida 0,03; UV 0–1 = lienzo | 80 | 40 | 20 |
| `M10_Auricular_L` / `_R` | Disco de 0,75 × 0,3 con aro y botón en «X» | 2 × 120 | 2 × 60 | 2 × 25 |
| `M10_Antena` | Muelle de 0,12 × 0,35 + estrella de 0,6; arriba a 6,85 | 220 | 110 | 50 |
| `M10_AntenaPlegada` | Estrella de 0,35 tumbada (no suma) | (80) | (40) | (20) |
| **Subtotal** | | **1.060** | **530** | **230** |

**Cuerpo de serie «Hojalata»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M10_Chaleco` | Solapas de 0,15, botones en los flancos | 350 | 170 | 60 |
| `M10_Tramos` | Anillos en codos, muñecas, cintura, rodillas y tobillos (el del brazo superior izquierdo **no**: lo pone `ZR_Brazalete`) | 300 | 150 | 40 |
| `M10_PantalonBotas` | Pantalón corto y botas con suela | 250 | 130 | 50 |
| **Subtotal** | | **900** | **450** | **150** |

**Total del molde con su look: 1.600 + 1.060 + 900 = 3.560 / 1.780 / 680.** Sin accesorios de serie.

## 2 · Texturas

`M10_Molde_Color/Normal.png` (lino, costura central, auriculares, antena) · `M10_Rostro_Color.png` (fieltro negro y borde de
puntada cian; **interior vacío**) · `M10_Piel_Color/Normal.png` (lino sobre brazos y piernas) · `M10_Cuerpo_Color/Normal.png`
(chaleco, tramos, pantalón, botas) y `M10_Cuerpo_Color_Legible.png` (chaleco `#8E2F24`, tramos `#1F2A4A`, ficha §13, B-4) ·
`ZR_Frontal_M10_Color.png` (panel con el emblema elegido en alfa 0) · `ZR_Manopla_M10_Color.png` (256). **Sin emisión**: el brillo de
la pantalla lo pone el sistema fuera del juego activo.

## 3 · Esqueleto

R15 del M-00 sin cambios + `Oreja_L` en la base de la antena (0; 5,9; 0), hijo de `Head` (la antena cuenta como oreja a efectos
del esqueleto). Sin cola.

## 4 · Anclajes propios

`HatAttachment` a 5,9 (tapa plana del casco). Los demás, ENC-M-00 §1.5.

## 5 · Archivos

Maqueta: `PH_M10_Tuerca_LOD0/1/2.fbx`. Final: `M10_Tuerca_LOD0/1/2.fbx`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Altura 6,85 ± 0,05; ancho 2,6 ± 0,05 (auriculares).
- Área frontal de la cabeza dentro de ±5 % de la esfera de 2,1 (3,46 st²); la de este encargo, 3,59.
- Antena plegada presente.
- Frontal en partido: solapas (13,6 %); ningún relieve en el panel del pecho.
- Ninguna letra en el panel del pecho (recorte del atlas en el informe para revisión del director-de-arte).
- Antena y auriculares sin colisión, sin masa y sin consulta.
