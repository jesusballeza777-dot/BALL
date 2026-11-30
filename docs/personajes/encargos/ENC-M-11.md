# Encargo al artista 3D · ENC-M-11 · Dragón «Brasa»

Ficha: `docs/personajes/fichas/M-11_Brasa.md` · Láminas: REF-37, REF-43, REF-42, REF-41 · Estado: [PROP], director-de-arte,
30-11-2026. Maqueta `PH_M11_…` hasta el arte final. Color base **granate** `#8A1C28` (ficha §13, B-1), no el rojo vivo de REF-37.

**Reglas comunes:** `ENC-M-00.md` §1. Clase **Apéndice mayor** (alas): cuerpo común del M-00 sin cambios; alas y cola propias.

## 1 · Piezas y triángulos

**Molde** (tope 1.500 / 750 / 350)

| Malla | Medidas (ficha §2) | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M11_Cabeza` | Esfera 2,1 con hocico de 1,1 × 0,8 que sobresale 0,5 y colmillos romos | 540 | 270 | 120 |
| `M11_Rostro` | Lienzo en la esfera (ojos a 5,15, x ±0,42) **y** segunda isla UV en el frente del hocico (boca) | 60 | 30 | 10 |
| `M11_Cuernos` | Conos anillados de 0,35 × 0,8; arriba a 6,7 | 150 | 70 | 30 |
| `M11_CuernosPlegados` | Abatidos, 0,25 sobre la cabeza (no suman) | (120) | (60) | (25) |
| `M11_Puas` | 3 por mejilla (punta en x ±1,5) y 5 en la cresta | 120 | 60 | 20 |
| `M11_AlasPlegadas` | En abanico hacia los flancos: ancho 3,2, fondo 1,2; libre la franja x ±0,5 | 380 | 190 | 100 |
| `M11_Cola` | Rizada, proyección de 1,0, 4 púas | 250 | 130 | 70 |
| **Subtotal** | | **1.500** | **750** | **350** |

**Cuerpo de serie «Casaca Bordada»** (tope 900 / 450 / 150)

| Malla | Contenido | LOD0 | LOD1 | LOD2 |
|---|---|---|---|---|
| `M11_Casaca` | Solapas de 0,15, faldones hasta 1,2 con el bordado de hojas, hombreras con estrella, puños dorados | 600 | 300 | 110 |
| `M11_PantalonBotas` | Pantalón de escamas bordadas y botas | 300 | 150 | 40 |
| **Subtotal** | | **900** | **450** | **150** |

**Total del molde con su look: 1.600 + 1.500 + 900 = 4.000 / 2.000 / 800** (justo en el tope).

**Fuera del juego activo** (§6.7): `M11_AlasDesplegadas`, envergadura 5,8, **1.200** triángulos en un solo LOD; sustituye a
`M11_AlasPlegadas` y solo se carga en entrada, gol, celebración y Vestidor.

**Accesorios y utilería** (archivos aparte)

| Archivo | Contenido | LOD0 | LOD1 |
|---|---|---|---|
| `ACC_M11_CinturonEstrella` | Cinturón con hebilla-estrella de 0,45 (centrada a 1,7 en partido) | 150 | 70 |
| `ACC_M11_DiademaGala` (opcional, REF-41) | Diadema dorada con estrella, en la frente | 300 | 150 |
| `ACC_M11_FuegoHilo` (utilería) | Cinta en espiral de 2,5; las chispas son partículas del sistema | 200 | — |

Variante «Casaca de Gala» (REF-41): `M11_CasacaGala` con hombreras de escamas doradas, mismo tope que `M11_Casaca`.

## 2 · Texturas

`M11_Molde_Color/Normal.png` (terciopelo granate, escamas bordadas, medias lunas, cuernos anillados, membrana y varillas de las alas,
cola; **cejas sin relieve**, van en el lienzo) · `M11_Piel_Color/Normal.png` · `M11_Cuerpo_Color/Normal.png` y `M11_Gala_Color.png` ·
`ZR_Frontal_M11_Color.png` (chaleco de escamas con alfa de tinte; las escamas desaparecen en partido) · `ZR_Manopla_M11_Color.png`
(256) · variante `M11_Molde_Color_Cobre.png` de la membrana `#A8471E`. **Sin mapas de emisión** (C-07): el brillo de REF-41 lo pone
el sistema solo fuera del juego activo.

## 3 · Esqueleto

R15 del M-00 sin cambios + **cola** `Cola_01`, `Cola_02`, `Cola_03` (hijos encadenados de `LowerTorso`) + **alas** `Ala_L_01`,
`Ala_L_02`, `Ala_R_01`, `Ala_R_02` (hijos de `UpperTorso`, raíz en x ±0,55 a 3,7 sobre la cara trasera). El prompt permite huesos
extra para alas (§7 A2): **hay que añadir `Ala_*` a la lista de ENC-M-00 §1.4 y §1.8** (petición al productor). Los cuernos son
rígidos (sus dos estados son dos mallas).

## 4 · Anclajes propios

`TB_Etiqueta` en la espalda de la casaca, entre las alas plegadas (0; 2,95; cara trasera). `TB_Utileria` (propuesto) en la punta del
hocico (0; 4,6; −1,55) para el fuego de hilo.

## 5 · Archivos

Maqueta: `PH_M11_Brasa_LOD0/1/2.fbx`, `PH_M11_Brasa_AlasDesplegadas.fbx`, `PH_ACC_M11_CinturonEstrella_LOD0/1.fbx`,
`PH_ACC_M11_DiademaGala_LOD0/1.fbx`, `PH_ACC_M11_FuegoHilo.fbx`. Final: sin `PH_`.

## 6 · Qué validará el importador (además de ENC-M-00 §1.8)

- Juego activo: altura 6,7 ± 0,05; ancho 3,2 ± 0,05 (alas plegadas); fondo de las alas ≤ 1,4 (objetivo 1,2); cola ≤ 1,0.
- Alas desplegadas ≤ 6 de envergadura y ≤ 1.200 triángulos, marcadas como «solo fuera del juego activo».
- El número se ve desde atrás entre las alas plegadas (franja x ±0,5 libre).
- Frontal en partido ≤ 15 % (objetivo 13,8 %).
- Colmillos y púas con punta redondeada (radio ≥ 0,03).
- Alas, cola, cuernos, púas, accesorios y utilería sin colisión, sin masa y sin consulta; ningún mapa de emisión.
