# Ficha M-10 · Robot «Tuerca» [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (compatibilidad total) |
| Referencias | REF-35 (giro), REF-36 (despiece), REF-40 (poses) |
| Datos actuales | `Config.Molds.List.M10` |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 2 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0 (centro 4,95); hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 =
> 4,4 st². **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dicen las láminas

- **REF-35 (giro):** cabeza de **caja redondeada** de lino beige (más ancha que alta), costura central ocre que pasa por encima y
  por la nuca, **pantalla negra** de fieltro con borde de puntada cian y cara de iconos cian (dos óvalos y una sonrisa). Discos
  laterales azules (auriculares) con un botón cosido en «X» ocre. Antena de muelle gris con estrella de fieltro amarilla.
  Chaleco rojo abierto con dos botones por lado; panel azul en el pecho con una **«R»** crema; tramos azul marino en brazos,
  codos, muñecas, cintura, rodillas y tobillos; pantalón corto azul; botas azules; manoplas azul marino. Etiqueta azul con el «7»
  sobre la espalda del chaleco.
- **REF-36 (despiece):** casco en dos mitades, pantalla, auriculares con aro, antena (muelle + estrella), chaleco en tres piezas,
  panel con la «R», cuerpo de lino con costura central, tramos y botas; primer plano de arpillera y del botón con «X».
- **REF-40 (poses):** reposo; carrera; agachado con una manopla en el suelo; contento (iconos «^ ^») con los puños cerrados;
  pensativo con la manopla en la pantalla e icono de «cargando»; **«V» con dos dedos** (choque B-3).

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | Caja redondeada **2,0 × 1,9 × 1,9**, radio de esquina 0,5. Área frontal 3,59 st² frente a 3,46 de la esfera de 2,1 (+3,7 %) | y 4,0–5,9, centro 4,95 | Molde |
| Pantalla | 1,5 × 1,05, esquinas de 0,2, hundida 0,03; borde de puntada cian | Cara, centro y 4,98 | Molde (lienzo) |
| Auriculares | Disco de 0,75 × 0,3 con aro de 0,08 y botón en «X» | Laterales, centro y 4,95; borde exterior en x ±1,3 | Molde |
| Antena | Muelle gris de 0,12 × 0,35 + estrella de fieltro de 0,6 × 0,15 | Centro de la coronilla; estrella arriba a **6,85** | Molde (hueso extra, como oreja) |
| Antena plegada | Muelle comprimido (oculto) y estrella de 0,35 tumbada sobre la coronilla | — | Molde (malla «Aplasta») |
| Cuerpo | Lino beige con costura central (textura sobre el cuerpo compartido) | — | Molde (textura) |
| Panel del pecho | Es el frontal; la «R» desaparece (C-03, ver §15) | Frontal | Cuerpo |
| Chaleco | Solapas de 0,15 dentro del frontal; botones de 0,18 en los flancos | Torso, hasta 2,0 | Cuerpo |
| Tramos | Anillos de 0,25 de alto (el del brazo superior, 0,3), sobresalen 0,05 | Brazo sup. (3,25), codo (2,55), muñeca (1,85), rodilla (1,1), tobillo (0,45) | Cuerpo |
| Pantalón corto y botas | Botas 0,6 × 0,95 con suela de 0,12 | 1,3–1,9 y pies | Cuerpo |

**Regla propuesta para cabezas no esféricas:** el área frontal visible se queda en ±5 % de la de la esfera de 2,1 (3,46 st²), para
no dar ni quitar tamaño aparente (§12 del prompt). La hitbox sigue siendo la esfera de 2,1.

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,85** | Estrella de la antena | Sí |
| Anchura ≤ 3,4 | **2,6** | Auriculares (cabeza 2,0) | Sí |
| Cola ≤ 1,0 | 0 | — | Sí |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | Sin accesorios de serie | — | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Casco y cuerpo | `#D9C6A2` | Lino o arpillera | `Config` `#E9E1CF` es más claro: **corregir** |
| Costuras | `#E0A93A` | Hilo | |
| Pantalla | `#121418` | Fieltro | `Config` `#14202C`: vale |
| Iconos y borde de la pantalla | `#3FD0E8` | Bordado (sin emisión en el juego activo) | `Config` `#43E5F0`: vale |
| Auriculares | `#2F5FB0` con aro `#1F2F5C` | Fieltro | |
| Antena | Muelle `#8A8A8A`, estrella `#F2C230` | Fieltro | |
| Chaleco | `#B8322C` | Fieltro | **Riesgo de legibilidad** (§13, B-4) |
| Tramos, pantalón, botas | `#2B3F80` | Punto | **Riesgo de legibilidad** (§13, B-4) |
| Panel del pecho (fuera del partido) | `#2F6FC0` con emblema crudo | Fieltro | En partido: equipo |
| Manoplas (fuera del partido) | `#26346A` | Punto | En partido: equipo |

## 5 · Despiece

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Casco, pantalla, auriculares, antena (normal y plegada), textura de lino del cuerpo | Molde | `molde` | No |
| Chaleco rojo, panel del pecho, tramos, pantalón corto, botas | Cuerpo | `cuerpo` | Sí |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Panel del pecho | 0 % (es el frontal) | Color y patrón del equipo; la «R» (o el emblema que la sustituya) **desaparece** (§6.4) |
| Solapas del chaleco | **13,6 %** | En la lámina cada panel tapa ≈ 25 %: se recortan a 0,15 |
| Botones del chaleco | 0 % | Pasan a los flancos |
| **Total** | **13,6 %** | ≤ 15 % |

- Manoplas: equipo. **Brazalete:** el tramo del brazo superior izquierdo es el brazalete y toma el color del equipo.
- Pantalla: los iconos cian son bordado sin brillo en el juego activo; el brillo suave solo en entrada, gol, celebración y Vestidor.
- Número: etiqueta canónica sobre la espalda del chaleco.

## 7 · Lienzo de rostro: iconos cian en la pantalla

Lienzo = pantalla de 1,5 × 1,05. Rejilla de iconos de 0,3 (ojos) y 0,6 (boca), tinta `#3FD0E8` sobre `#121418`, puntada visible.

| Expresión | Icono |
|---|---|
| Sonrisa Cosida | Dos óvalos verticales y una sonrisa (la de REF-35) |
| Botones Curiosos | Un círculo grande y uno pequeño |
| Ceño de Capitán | Óvalos con una barra diagonal encima de cada uno |
| Lengua Fuera | Óvalos y una «D» tumbada con lengua |
| Guiño | Un óvalo y un «>» |
| Bigote de Hilo | Óvalos y un bigote en zigzag |
| Boca de Cremallera | Óvalos y una línea con dientes de cremallera |
| Ojos de Espiral | Dos espirales que giran |
| Estrellas en los Ojos | Dos estrellas de contorno |
| Sorpresa «O» | Dos círculos y una «O» |
| Pícaro | Óvalos entornados y media sonrisa |
| Lágrima de Alegría | «^ ^» y una gota |
| Mirada de Campeón | Óvalos con un brillo en forma de rombo |
| Dormilón | Dos arcos cerrados y «z» pequeñas que suben |
| Cara de Monstruo | Tres óvalos y una boca con dos colmillos |
| Cara de Payaso (CJ-03) | Ojos de botón en icono, círculo relleno de nariz y sonrisa ancha |

Reacciones automáticas: **Espiral**, **Sorpresa «O»**, **Ceño de Capitán**, **Estrellas** (también cian: §6.6) y **Dormilón**,
con los iconos de la tabla. Parpadeo (A-39): los óvalos se aplastan a una línea 0,15 s.

## 8 · Sombreros (antena)

| Comportamiento | Cuándo | Ejemplos |
|---|---|---|
| **Aplasta** | Cualquier sombrero que cubra la coronilla: la antena pasa a su malla plegada | Gorros, gorras, coronas, tricornio, capucha ninja, gorro de bufón, casco vikingo |
| **Sustituye** | Antenas de Limpiapipas: ocupan el sitio de la antena (la de serie se oculta) | — |
| **Incompatible** | Casco de Burbuja: con los auriculares necesitaría 2,8 de diámetro y se pasaría de 0,3 | El Vestidor: «La cabeza del robot no cabe en la burbuja» |

Los sombreros se apoyan sobre la tapa plana del casco (0,05 más bajos que en una esfera).

## 9 · Utilería

No tiene.

## 10 · Personalidad

1. «Tuerca calcula cada pase… y luego improvisa.»
2. «Cuando está contento, la pantalla se le llena de estrellas.»
3. «Si se cae, se reinicia, se sacude la pelusa y vuelve a correr.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `celebracion` | «¡Batería llena!» | 3,0 s | REF-40, pose 4 | Puños cerrados, rebote de rodillas; en la pantalla una barra de carga se llena y estalla en «^ ^» |
| `gesto` | «Procesando…» | 1,0 s | REF-40, pose 5 | Toca la pantalla con la manopla; icono de rueda girando (solo torso) |
| `victoria` | «Pulgar de hojalata» | 3,0 s | REF-40, pose 6 | La «V» de dos dedos se traduce a **pulgar arriba** con la manopla (no tiene dedos) y guiño en la pantalla |

Relación con las compartidas: pose 1 → A-01; pose 2 → A-03; pose 3 → A-18 Carga de catapulta (referencia de actuación).
`Config` usa `baile_robot`: queda como alternativa si el propietario la prefiere.

## 12 · Colección sugerida

**Retales del Espacio**.

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | C-03: la «R» del pecho recuerda a la gorra con «R» de Don Relleno (§3.19) | Biblia | Se sustituye por un emblema sin letras (§15); en partido desaparece igual |
| B-2 | Cabeza no esférica frente a la esfera de 2,1 de la hoja de modelo | Biblia (hitbox) | Caja de 2,0 × 1,9 × 1,9 con área frontal +3,7 % (regla ±5 %) |
| B-3 | REF-40: «V» con dos dedos; la manopla de 0,9 no tiene dedos | Biblia | Pulgar arriba |
| B-4 | Chaleco rojo `#B8322C` y tramos azul marino `#2B3F80` en el **mismo** personaje: rojo cerca de Tomate `#E8483B`, azul cerca del azul de daltonismo `#2D5FD3` (US-64, US-66, QA-48) | Biblia | Medir con el script de legibilidad. Si confunde: chaleco a rojo ladrillo `#8E2F24` y tramos a azul marino oscuro `#1F2A4A` en todos los estados (conservan la idea y bajan la luminancia) |
| B-5 | Iconos que brillan en la lámina | §4 (efectos solo en entrada, gol y celebración) | Bordado sin emisión en el juego activo |

## 14 · Lámina que falta

Ninguna.

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Astro (Astro Bot: visera negra con ojos ovalados azules), BMO (*Hora de aventuras*: caja con cara de pantalla),
WALL·E, Robotboy, los robots de juguete de hojalata genéricos; la «R» frente a Don Relleno y frente a logotipos con una «R».

**Qué se cambió.** Sin letra en el pecho; casco de lino cosido (no plástico); auriculares con botón en «X» y antena de muelle con
estrella de fieltro, propios del mundo de trapo.

**Riesgo restante: medio** en la cara (pantalla negra con dos óvalos cian se parece a la visera de Astro). Alternativas para el
rasgo de riesgo (los iconos siguen siendo cian, §6.6):

| Opción | Ojos en la pantalla | Lectura |
|---|---|---|
| **A (recomendada)** | Ojos «de punto de cruz»: rejilla de 3 × 4 puntadas cian, rectángulos pixelados en lugar de óvalos lisos | Pantalla bordada; refuerza la costura |
| **B** | Ojos de botón en icono: círculos con cuatro agujeros, y dos botones cosidos bajo la pantalla como botonera | Une la cara con los auriculares de botón |

**Emblema del pecho en lugar de la «R» (C-03):** A (recomendado) una **tuerca hexagonal** crema bordada, que es el nombre del
personaje; B un engranaje de ocho dientes con una estrella en el centro. Los dos desaparecen en partido.

**Pendiente de la revisión legal del estudio.** Cara de pantalla con iconos frente a Astro Bot y BMO con la opción elegida.

Firmado: director-de-arte, 30-11-2026 (borrador; espera la elección de ojos y emblema).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = tuerca`: panel crudo con la tuerca bordada (no la «R», C-03) entre el chaleco rojo con botones amarillos.
- **C-17 / C-24:** chaleco rojo → mostaza, pantalón, botas y **auriculares** azules `#2E5DB0` (ΔE 19,8 frente al azul de
  daltonismo; antes iban fijos en el código) → gris carbón en partido (`matchColors.cups`).
