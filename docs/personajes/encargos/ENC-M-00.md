# Encargo al artista 3D · ENC-M-00 · Blandito clásico (y cuerpo común)

Ficha de diseño: `docs/personajes/fichas/M-00_Blandito.md` · Referencia: REF-01 · Estado: [PROP], director-de-arte, 30-11-2026.

> Este encargo es **doble**: el M-00 y el **cuerpo común de cuello a pies** que heredan sin cambios los moldes de clase Cabeza
> (M-01…M-06, M-09, M-10, M-12, VR-02). Se entrega y se aprueba **antes** que cualquier otro molde.
> Mientras no llegue el arte final, el juego usa la maqueta `PH_M00_…`, que nunca se presenta como final.

## 1 · Reglas comunes a todos los encargos (los demás ENC remiten aquí)

### 1.1 Medidas y orientación
- Hoja de modelo [CANON §3.16]: altura 6,0; cabeza esfera 2,1 (centro 4,95); brazo 2,2 con manopla 0,9; piernas 1,9; centro de masa
  1,9; torso superior 2,2 × 1,2 × 1,4 (2,7–3,9) e inferior 2,0 × 0,8 × 1,4 (1,9–2,7).
- Escala: 1 stud = 0,28 m (convención de Roblox; el M-00 mide 1,68 m en el archivo). Y hacia arriba, frente hacia −Z, pies
  apoyados en Y = 0, eje del cuerpo en X = 0, pose en T con brazos a 45° hacia abajo (la de A-01 se aplica después).

### 1.2 Presupuesto de triángulos (molde con su look; §4)

| Bloque | LOD0 | LOD1 | LOD2 |
|---|---|---|---|
| Cuerpo común (cuello a pies, con zonas reservadas) — **este encargo** | 1.600 | 800 | 300 |
| Molde (cabeza, rostro y piezas propias) | ≤ 1.500 | ≤ 750 | ≤ 350 |
| Cuerpo de serie (ropa) | ≤ 900 | ≤ 450 | ≤ 150 |
| **Total del molde con su look** | **≤ 4.000** | **≤ 2.000** | **≤ 800** |
| Cada accesorio (archivo aparte) | ≤ 600 | ≤ 300 | oculto (si es de identidad, su silueta va horneada dentro de los 800) |

Reparto del cuerpo común (LOD0 / LOD1 / LOD2): torso 360 / 180 / 70 · `ZR_Frontal` 120 / 60 / 20 · brazos (4 tramos)
320 / 160 / 60 · `ZR_Manopla_L` + `ZR_Manopla_R` 300 / 150 / 60 · `ZR_Brazalete` 60 / 30 / 10 · piernas (4 tramos)
280 / 140 / 50 · pies 160 / 80 / 30.

### 1.3 Texturas (máximo 512 px; §4)

| Archivo | Tamaño | Contenido |
|---|---|---|
| `<ID>_Molde_Color.png` / `_Normal.png` | 512 | Cabeza y piezas propias; normales de punto o de trama de la tela |
| `<ID>_Piel_Color.png` / `_Normal.png` | 512 | Pelaje o piel del molde sobre la malla del **cuerpo común** (mismo UV que el M-00) |
| `<ID>_Cuerpo_Color.png` / `_Normal.png` | 512 | Ropa de serie, con costuras (puntada de 0,15) y remiendos pintados |
| `ZR_Frontal_<ID>_Color.png` | 512 | Frontal; **alfa = máscara de tinte** (TintMask): 1 = toma el color del equipo, 0 = costuras y detalles que no se tiñen |
| `ZR_Manopla_<ID>_Color.png` | 256 | Igual, con alfa de tinte |
| `ZR_Brazalete_Color.png` | 128 | Común a todos |
| Expresiones (las hace el animador) | 256 | Se pintan sobre la malla `Rostro` (UV 0–1 = lienzo del molde) |

Las telas repetibles de la biblioteca (punto grueso, lino o arpillera, fieltro, lona, terciopelo, nailon acolchado, tela gris
atigrada, cuero cosido) llegan como MaterialVariant: el artista no las hornea, solo las asigna por nombre en el material
(`Tela_PuntoGrueso`, `Tela_Lino`, `Tela_Fieltro`, `Tela_Lona`, `Tela_Terciopelo`, `Tela_NailonAcolchado`, `Tela_Atigrada`,
`Tela_Cuero`).

### 1.4 Esqueleto R15 (idéntico en todos los moldes; QA-45)
`Root` › `HumanoidRootNode` › `LowerTorso` › `UpperTorso` › `Head` · `LeftUpperArm` › `LeftLowerArm` › `LeftHand` ·
`RightUpperArm` › `RightLowerArm` › `RightHand` · `LeftUpperLeg` › `LeftLowerLeg` › `LeftFoot` · `RightUpperLeg` ›
`RightLowerLeg` › `RightFoot`. Catorce articulaciones (E-06). `LeftHand`/`RightHand` llevan la manopla esférica de 0,9.

Huesos extra **solo** para orejas y cola (§7 A2), hijos de `Head` o de `LowerTorso`, con nombre `Oreja_<L|R>[_n]` o
`Cola_<nn>`. Ni la melena, ni la ropa, ni los accesorios llevan huesos.

### 1.5 Anclajes (nodos vacíos en el FBX)

| Nodo | Hueso | Altura | Ranura |
|---|---|---|---|
| `HatAttachment` | Head | 6,0 | Cabeza |
| `FaceFrontAttachment` | Head | 4,95 | Rostro |
| `NeckAttachment` | UpperTorso | 3,9 | Cuello |
| `BodyBackAttachment` | UpperTorso | 2,9 | Espalda |
| `TB_Muneca_L` / `TB_Muneca_R` | LeftLowerArm / RightLowerArm | 2,35 en reposo | Muñecas |
| `WaistCenterAttachment` | LowerTorso | 1,9 | Cintura |
| `TB_Etiqueta` | UpperTorso | 2,95, cara trasera | Número dinámico (0,9 × 1,1) |
| `TB_Lastre` | LowerTorso | 1,9, cara trasera | Parche de lastre |

### 1.6 Nombres
- Maqueta: **prefijo `PH_`** en el archivo y en cada malla (`PH_M00_Cabeza`). Arte final: el mismo nombre **sin** `PH_`.
- Los **huesos y los anclajes nunca llevan `PH_`**: la paridad de animación (QA-45) exige nombres idénticos al M-00.
- Archivos: `[PH_]<ID>_<Nombre>_LOD0.fbx`, `_LOD1.fbx`, `_LOD2.fbx`; accesorios `[PH_]ACC_<ID>_<Nombre>_LOD0.fbx` y `_LOD1.fbx`.
- Zonas reservadas: mallas separadas `ZR_Frontal`, `ZR_Manopla_L`, `ZR_Manopla_R`, `ZR_Brazalete` (con `PH_` delante en maqueta).

### 1.7 Formato
FBX 7.4 o superior (binario o ASCII), una malla con piel por LOD, triángulos (sin n-gonos), normales y tangentes exportadas,
máximo 4 influencias por vértice, UV en el canal 0, sin animaciones dentro (las A-xx van aparte), sin luces ni cámaras.

### 1.8 Qué valida el importador (`tools/arte/importar_fbx.py` + `MoldRules.validarManifiesto`)
1. Nombres de archivo, mallas y LOD; `PH_` solo en maquetas; ningún `PH_` en huesos ni anclajes.
2. Esqueleto: los 15 huesos R15 + raíz con los nombres y la jerarquía del M-00; extra solo `Oreja_*` y `Cola_*`.
3. Triángulos por LOD y por bloque (tabla 1.2).
4. Texturas ≤ 512 px y potencia de dos; alfa presente en las de zonas reservadas.
5. Anclajes presentes y a su altura (± 0,05).
6. Envolvente: altura ≤ 7,2; ancho ≤ 3,4 (cabeza, piezas y ropa del tronco; brazos comunes fuera); cola ≤ 1,0 por detrás de
   la cara trasera del torso; escala total 6,0 ± 0,02 en la cabeza del M-00.
7. Zonas reservadas: las cuatro mallas `ZR_*` existen, separadas y con su alfa de tinte.
8. Apéndices, ropa y accesorios: `CanCollide`, `CanQuery` y `CanTouch` desactivados y `Massless` activado (QA-46).
9. Cuerpo común: en moldes de clase Cabeza, vértices y pesos de cuello a pies idénticos al M-00 (tolerancia 0,001).
10. Malla `Rostro` presente con UV 0–1.
Informe legible; si todo pasa, sustituye `PH_…` por el recurso final sin tocar los datos del molde.

## 2 · Piezas de este encargo

| Malla | Contenido | LOD0 / LOD1 / LOD2 | Notas |
|---|---|---|---|
| `M00_Cabeza` | Esfera 2,1 con costura central (relieve de 0,02) | 640 / 320 / 140 | Esfera perfecta, nunca ovalada (revisión de parecidos) |
| `M00_Rostro` | Casquete frontal fino (0,005 sobre la esfera) entre 4,1 y 5,7, ±0,9 | 60 / 30 / 10 | Lienzo: ojos a 5,05 (x ±0,5), boca a 4,40 |
| Cuerpo común | Torso, brazos, piernas, pies | ver 1.2 | Piernas rectas de ≈ 0,8 de diámetro; parche de lastre pintado a 1,9 |
| `ZR_Frontal`, `ZR_Manopla_L/R`, `ZR_Brazalete` | Zonas reservadas | ver 1.2 | Brazalete: banda de 0,3 en el brazo superior izquierdo, centrada a 3,25 |
| `M00_Cuerpo` (Equipación Tomate) | Dobladillos de cuello, mangas y pantalón (relieve 0,04) | 400 / 200 / 80 | Rayas blancas de 0,4 separadas 0,6 (§3.17) en la textura; patrón por equipo con alfa de tinte |
| **Total** | | **2.700 / 1.350 / 530** | Margen de 1.300 / 650 / 270 bajo el tope |

Texturas: `M00_Molde_Color/Normal.png` (lona), `M00_Piel_Color/Normal.png` (lona), `M00_Cuerpo_Color/Normal.png` (punto grueso),
`ZR_Frontal_M00_Color.png`, `ZR_Manopla_M00_Color.png`. Paleta en la ficha §2 (rojo de serie = Tomate #E8483B).

Huesos extra: ninguno.

Archivos: `PH_M00_Blandito_LOD0.fbx`…`_LOD2.fbx` (maqueta) → `M00_Blandito_LOD0.fbx`…`_LOD2.fbx` (final).

## 3 · Validaciones propias del M-00
- Altura 6,0 ± 0,02; ancho de la cabeza 2,1 ± 0,02; ninguna pieza por encima de 6,0.
- Es la referencia del punto 9 de 1.8: su cuerpo común se guarda como «huella» para comparar a los demás moldes.
- Sin cremallera ni tirador en el pecho (revisión de parecidos).
