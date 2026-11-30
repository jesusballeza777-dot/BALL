# Ficha VR-01 · Remiendo Real (variante de lujo del M-01 Oso) [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Apéndice mayor** (capa + alas de cordón). Mismo esqueleto y misma hitbox que el M-01; ranura `espalda` ocupada |
| Sobre | M-01 Oso «Remiendo» (su ficha manda en cabeza, orejas, cola y lienzo; aquí solo lo que cambia) |
| Referencias | REF-38 (lámina de lujo), REF-02/03 como base. **Falta el despiece**: definido por escrito al final (§5.4, C-13) |
| Datos actuales | `Config.Molds.List.VR01` |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 3 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dice la lámina (REF-38)

Oso de punto **chocolate** (más oscuro que el M-01 de REF-02), hocico tostado, costura central ocre. **Ojo derecho con una estrella
cosida** y puntadas «× ×» sobre el izquierdo (C-02). Corona de terciopelo granate en cuatro lóbulos con galón dorado, perlas y
medallón de estrella. Capa de terciopelo granate hasta los tobillos con estrellas doradas, forro acolchado en rombos y fleco dorado;
esclavina con dos broches de medallón y una **estola con estrella** que cae sobre el pecho. **Alas de cordón dorado** (tres bucles
por ala) con estrellas colgantes. Bandolera de cuero con hebilla, cinturón con riñoneras, pantalón corto con remiendo en «X», botas.
Vista de espalda: laurel con estrella bordado en la capa (no se ve el número). Celebración con los dos puños arriba y estallido de
estrellas.

## 2 · Medidas sobre la hoja de modelo (solo lo que cambia respecto al M-01)

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Piel del oso | Misma malla que el M-01, textura chocolate | — | Molde (variante) |
| Ojos | **Dos ojos de botón iguales** (C-02); se conservan las puntadas «× ×» sobre el ojo izquierdo como remiendo | Los del lienzo del M-01 | Molde |
| Capa completa | De 3,9 a 0,3; bajo de 3,2 de ancho; fondo 0,35 | Espalda, anclaje `BodyBackAttachment` | Molde (apéndice) |
| Capa corta | De 3,9 a **2,0** (por encima de la cintura); bajo de 2,6; fondo 0,3 | Igual | Molde (apéndice, en el juego activo) |
| Esclavina y broches | Cuello de 0,12 + dos medallones de 0,3 | Broches centrados a 3,95, x ±0,7 | Molde |
| Estola con estrella | Panel de 0,7 × 1,4 con estrella de 0,45 | Pecho, lado derecho del personaje | Molde (solo fuera del partido) |
| Alas de cordón plegadas | Tres bucles recogidos; ancho total **3,2**; fondo total con la capa **1,2** | Raíz en x ±0,4, y 3,6 | Molde (apéndice, 2 huesos por ala) |
| Alas de cordón desplegadas | Envergadura **5,6**; puntas a 5,4 | Solo fuera del juego activo | Molde (LOD propio) |
| Estrellas colgantes | Estrella de fieltro de 0,3 con cordón; plegadas: 3 por ala, cordón 0,2; desplegadas: 5 por ala, cordón 0,3–0,6 | Bucles inferiores | Molde (piezas rígidas con muelle en el cliente) |
| Corona | Banda de 0,9 de diámetro × 0,25; 4 lóbulos que abren a 1,0 (las orejas del M-01 empiezan en x ±0,46: no se tocan); medallón de 0,3; 8 perlas de 0,08 | Asentada a 5,85; arriba a **6,6** | Accesorio `cabeza` |
| Bandolera y riñoneras | Las del M-01 (`ACC_M01_Bandolera`), con una posición más: correa bajo la capa | Fuera del partido: en diagonal; en partido: bajo la capa | Accesorio `cintura` (el del M-01) |
| Pantalón corto con remiendo | Remiendo «X» de 0,4 | Pierna izquierda | Cuerpo |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,6** (partido: 6,35, las orejas del M-01; la corona estrecha llega a 6,3) | Corona completa | Sí |
| Anchura ≤ 3,4 | **3,2** | Alas de cordón plegadas y bajo de la capa completa | Sí |
| Cola ≤ 1,0 | ≤ 0,2 | La del M-01, si se aprueba (ficha M-01); asomaría bajo la capa corta | Sí |
| Apéndice plegado ≤ 1,4 | **1,2** | Capa (0,35) + alas de cordón | Sí |
| Alas desplegadas ≤ 6 (fuera del juego activo) | **5,6** | Alas de cordón | Sí |
| Accesorios en partido ≤ 0,3 | Corona 0,6 sobre la cabeza | La corona sobresale más de 0,3 | **Variante estrecha en partido:** lóbulos recogidos, arriba a 6,3 |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Piel | `#5A3320` | Punto grueso | Más oscuro que el M-01 y que la pana de Don Relleno `#9C6B3F` |
| Hocico | `#C89A6A` | Punto fino | |
| Costuras | `#E0A93A` | Hilo | |
| Capa y corona | `#8E1E2E` | Terciopelo | `Config` igual |
| Forro de la capa | `#6E1624` | Terciopelo acolchado | |
| Galón, fleco, cordón de las alas | `#E8B23A` | Cordón retorcido | `Config` igual. Sin brillo en el juego activo |
| Estrellas | `#F2B32A` | Fieltro | |
| Perlas | `#F2C14E` | Botón | |
| Bandolera y riñonera | `#4A2E1C` / `#5A3A22` | Cuero cosido | |
| Remiendo | `#C9A040` | Lino | |
| Manoplas (fuera del partido) | `#5A3320` | Punto | En partido: equipo |

## 5 · Despiece

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Piel chocolate, ojos iguales, remiendo «× ×» | Molde (variante del M-01) | `molde` | No |
| Capa (completa y corta), esclavina, broches, estola, alas de cordón, estrellas colgantes, parche del número | Molde (apéndice mayor) | `molde` (ocupa `espalda`) | No |
| Corona Real | Accesorio | `cabeza` | Solo como parte de la variante (ver C-12) |
| Bandolera con riñonera | Accesorio | `cintura` | Sí |
| Pantalón corto con remiendo | Cuerpo | `cuerpo` | Sí |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Estola con estrella | 0 % | Se retira (fuera del partido tapa ≈ 22 %) |
| Esclavina y broches | **1,4 %** | Solo asoma el borde inferior de los broches |
| Bandolera | 0 % | Pasa por la espalda, bajo la capa (la regla del oso de QA-47) |
| Riñonera | 0 % | En el flanco; cinturón con borde superior a 1,9 |
| **Total** | **1,4 %** | ≤ 15 % |

- Capa **corta** (hasta 2,0) y alas de cordón **plegadas** en todo el juego activo (§6.7, QA-55).
- **Número (QA-56):** parche cosido de 0,9 × 1,1 sobre la capa, centro a 2,95, tela crudo `#EFE3C8` con costura dorada, en la capa
  corta y en la completa (el laurel de REF-38 baja a 1,4 en la capa completa y no se ve en la corta).
- Manoplas: equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo (la capa no lo tapa: abre por encima del hombro).
- Accesorios en partido: 2 (corona estrecha, bandolera con riñonera).

## 7 · Lienzo de rostro

El del M-01 (su ficha). Cambia la tinta del contorno a `#1A1210` para que se lea sobre el chocolate. Reacciones automáticas:
**Espiral**, **Sorpresa «O»**, **Ceño de Capitán**, **Estrellas** y **Dormilón**, en los **dos** ojos iguales (por eso se quita la
estrella fija del ojo: taparía la reacción).

## 8 · Sombreros

Los del M-01 (orejas redondas pequeñas: **Por encima**). Cualquier otro sombrero sustituye a la corona.

## 9 · Utilería

No tiene. El estallido de estrellas de la celebración es un efecto (≤ 30 partículas), solo en celebración.

## 10 · Personalidad

1. «Remiendo Real no nació rey: se cosió la corona con sus propios retales.»
2. «Su capa es para abrigar al equipo, no para presumir.»
3. «Saluda a la grada como un rey… y luego ayuda a recoger los conos.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `celebracion` | «Lluvia de estrellas» | 3,0 s | REF-38, panel inferior | Despliega las alas (0,6 s), dos puños arriba, las estrellas colgantes giran; pliega (0,4 s) antes de acabar |
| `entrada` | «Paso real» | 2,0 s | REF-38, figura principal | Entra con la capa completa ondeando, se ajusta la corona con una manopla y alza el puño |
| `victoria` | «Saludo real» | 3,0 s | REF-38, figura principal | Puño en alto, la otra manopla en la cadera; reverencia corta al rival al final |

Relación con el M-01: comparte todas las animaciones A-xx del oso.

## 12 · Colección sugerida

**Los del Estante** (variante de lujo). Rareza y obtención: al final (decisión del propietario).

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | C-02: ojo con estrella cosida frente al «ojo de botón distinto» de Don Relleno (§3.19) | Biblia | Dos ojos iguales; la estrella vive en la estola y en las alas |
| B-2 | C-12: la corona compite con la «Corona de Cartón» (logro, solo ganable) | Biblia (§6.15) | Distinta en forma, material y color (§15) |
| B-3 | REF-38 lleva capa **y** alas: dos apéndices en la espalda | §6.7 | Se tratan como un solo apéndice mayor: plegado conjunto ≤ 1,4 de fondo y 3,4 de ancho |
| B-4 | La capa de la lámina tapa la espalda y no deja ver el número | §3.16, QA-56 | Parche cosido con el número sobre la capa |
| B-5 | Estola con estrella sobre el frontal (≈ 22 %) | QA-47 | Se retira en partido |

## 14 · Lámina que falta: despiece de Remiendo Real (REF-38b, por escrito)

Formato igual que REF-03 y REF-27: a la izquierda, el personaje completo en ¾ con la pose de REF-38; en el centro, las piezas
planas ordenadas de arriba abajo sobre fondo crema `#F3E6D2` con luz cálida de ventana; abajo a la izquierda, los patrones de papel
con línea de costura discontinua; abajo, relleno (guata y bolitas); a la derecha, tres primeros planos. Misma luz y escala que REF-03.

1. **Fila 1 · Cabeza:** las piezas de la cabeza del M-01 en punto chocolate (con los **dos ojos de botón iguales** y el remiendo
   «× ×»); la corona desmontada: banda de galón dorado, cuatro lóbulos de terciopelo acolchado, medallón de estrella y ocho perlas.
2. **Fila 2 · Capa:** capa completa extendida (exterior granate con nueve estrellas de fieltro), forro acolchado en rombos, fleco
   dorado en tira, esclavina con sus dos broches de medallón, estola con estrella y laurel, **parche crudo del número** y la capa
   corta (versión de partido) al lado, para que se vea la diferencia de largo.
3. **Fila 3 · Alas de cordón:** dos alas de tres bucles de cordón retorcido con su nudo central, diez estrellas colgantes con sus
   cordones y las dos versiones (plegada y desplegada) dibujadas en silueta junto a ellas.
4. **Fila 4 · Cuerpo y accesorios:** pantalón corto con remiendo «X», bandolera con hebilla, cinturón con dos riñoneras, botas.
5. **Primeros planos:** terciopelo granate con estrella cosida a canutillo; cordón dorado retorcido; galón de la corona con perla.

Coherencia: todas las piezas en la escala de la hoja de modelo, sin brillo (el brillo de REF-38 es solo de celebración).

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Don Relleno (§3.19, §6.13), la «Corona de Cartón» del catálogo, osos de peluche reales con corona y capa
(osos de marcas de juguetes y de recuerdos), Lotso (*Toy Story 3*: oso rosa) y el oso Paddington (sombrero y trenca).

**Qué se cambió.** Dos ojos iguales (C-02); piel chocolate, más oscura que la pana de Don Relleno; sin silbato, sin gorra y con 6
studs; corona distinta de la de cartón.

**Corona frente a la «Corona de Cartón» (C-12):**

| Rasgo | Corona de Cartón (logro) | Corona Real (VR-01) |
|---|---|---|
| Forma | Banda con 6 puntas abiertas en zigzag (`ArtKit.acc_corona_de_carton`) | Corona cerrada de 4 lóbulos acolchados, sin puntas |
| Material | Cartón con pegatinas | Terciopelo con galón y perlas |
| Color dominante | Cartón dorado `#E6BE5A` | Granate `#8E1E2E` (el oro solo en la banda) |
| Obtención | Solo ganable (no cambia) | Solo como parte de la variante |

Alternativas si la revisión pide más distancia: A) corona de tela blanda caída hacia un lado (tipo gorro de rey de cuento); B) diadema
de terciopelo con una sola estrella grande en la frente.

**Pendiente de la revisión legal del estudio.** Que el conjunto oso + corona + capa no se asocie a una mascota de marca concreta.

Firmado: director-de-arte, 30-11-2026 (borrador).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- Número en un parche cosido sobre la capa, a la altura de la etiqueta y por delante de la capa recogida o abierta.
- `front = estola`: estola granate con estrellas doradas sobre el chaleco.
- Corona de terciopelo en partido más baja: sobresale 0,22 (≤ 0,3).
- Sin cola (`tail = "ninguna"`): la bola del oso asomaba a través de la capa abierta y REF-38 no la muestra.
