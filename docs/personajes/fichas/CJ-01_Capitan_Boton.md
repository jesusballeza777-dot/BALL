# Ficha CJ-01 · Pirata «Capitán Botón» (conjunto de disfraz sobre el M-00) [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (es el M-00 con Cuerpo, accesorios y utilería; sin molde ni esqueleto nuevos, §6.8) |
| Referencias | REF-47 (despiece con pose), REF-48 (giro). Sin lámina de poses: las firmas salen de la figura de REF-47 |
| Datos actuales | `Config.Molds.List.CJ01` |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 4 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dicen las láminas

- **REF-47 (despiece):** cabeza del Blandito en arpillera con costura central, un ojo de botón, cicatriz de cuatro puntadas en la
  mejilla y sonrisa. Tricornio de fieltro negro con cordón ocre y **calavera con tibias** cruda; pañuelo rojo anudado al lado; parche
  negro. Casaca negra con ribete ocre y botones de latón; camisa cruda con cordón; bandolera y cinturón de cuero con hebillas;
  bolsa; pantalón de arpillera con remiendo «X»; botas marrones con vuelta. **Guantes de cinco dedos** marrón y crudo (choque B-2).
  Sable de tela cruda con guarda dorada y **punta afilada** (choque B-3). Primeros planos: arpillera, cordón ocre, costura central.
- **REF-48 (giro):** el tricornio abre ≈ 1,7 veces el ancho de la cabeza (≈ 3,6 con la cabeza de 2,1 como escala) y sube ≈ 0,9;
  faldones de la casaca acampanados hasta la rodilla; etiqueta cruda con el «7» en la espalda (bien); manoplas crudas en la vista
  frontal, de color en la trasera.

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | La del M-00 (esfera 2,1, arpillera `#D9B98A`) | y 3,9–6,0 | Molde M-00 |
| Tricornio (completo) | Ancho **3,2**, fondo 2,4, alto 0,9 sobre la cabeza; cordón de 0,1 | Asentado a 5,85; arriba a **6,75** | Accesorio `cabeza` |
| Tricornio (partido) | Alas recogidas: ancho **2,7**, alto 0,8 | Arriba a 6,65 | Accesorio `cabeza` (variante estrecha) |
| Emblema del tricornio | 0,55 de ancho, aplicado | Frente del tricornio | Parte del tricornio (cambia: §15) |
| Pañuelo | Banda de 0,25 bajo el tricornio; nudo de 0,3 con dos puntas de 0,45 (partido: 0,25) | Lado izquierdo de la cabeza; punta en x −1,35 | Parte del tricornio |
| Parche | Óvalo de 0,55 × 0,45 con cinta de 0,05 | Ojo izquierdo del personaje, y 5,05 | Accesorio `rostro_acc` |
| Parche «arriba» | El mismo, subido a la frente (y 5,6) | Durante las 5 reacciones automáticas | Malla alternativa del parche |
| Casaca | Solapas de 0,15 en el frontal; faldones hasta 1,0 con vuelo de 2,6; puños de 0,35 | Torso y muslos | Cuerpo |
| Camisa con cordón | Estampado del frontal | Frontal | Cuerpo |
| Pantalón con remiendo | Remiendo «X» de 0,4 | Pierna derecha | Cuerpo |
| Botas con vuelta | 0,65 × 1,0; vuelta de 0,2 | Pies | Cuerpo |
| Cinturón, bandolera y bolsa | Cinturón de 0,25 con hebilla de 0,45 × 0,35; bandolera de 0,2; bolsa de 0,45 × 0,4 | Cintura y diagonal | Accesorio `cintura` |
| Sable de tela | Hoja curva de 1,6 × 0,25, **punta redonda de radio 0,12**; guarda de 0,3; mango de 0,4 | Manopla derecha | Utilería |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,75** (partido 6,65) | Tricornio | Sí |
| Anchura ≤ 3,4 | **3,2** (partido 2,7) | Tricornio (faldones 2,6) | Sí (la lámina daba ≈ 3,6) |
| Cola ≤ 1,0 | 0 | — | Sí |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | **0,3** | Tricornio estrecho (2,7 = 2,1 + 2 × 0,3); nudo del pañuelo 0,25 | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Tricornio y casaca | `#2B2622` | Fieltro | `Config` igual |
| Cordón y ribetes | `#D9A23A` | Cordón | `Config` igual |
| Botones y hebillas | `#C9962A` | Latón pintado | |
| Emblema | `#EADBC0` | Fieltro | |
| Pañuelo | `#C0222C` | Lino | Rojo junto al Tomate: área pequeña, en la cabeza; medir (QA-48) |
| Parche | `#1A1614` | Fieltro | |
| Camisa (fuera del partido) | `#EADBC0` con cordón `#C9962A` | Lino | En partido: equipo |
| Pantalón | `#D7C29A` | Arpillera | `Config` igual |
| Remiendo | `#EADBC0` con «X» ocre | Lino | |
| Cinturón, bandolera, bolsa | `#6B3F22` | Cuero cosido | |
| Botas | `#6B3F22`, vuelta `#D7C29A` | Cuero cosido | |
| Manoplas (fuera del partido) | `#E8D9B8` | Punto | En partido: equipo |
| Sable | Hoja `#E8DCC0`, guarda `#D9A23A`, mango `#6B3F22` | Lona rellena | |

## 5 · Despiece (piezas sueltas, §6.8)

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Casaca de Capitán (con camisa, pantalón y botas) | Cuerpo | `cuerpo` | Sí |
| Tricornio con pañuelo | Accesorio | `cabeza` | Sí: orejas según cada molde (US-70: en el lobo, **Aplasta**) |
| Parche de Capitán | Accesorio | `rostro_acc` | Sí; en el ninja no (la capucha deja solo la franja de los ojos: taparía uno de los dos únicos rasgos) |
| Cinturón de Abordaje (cinturón, bandolera y bolsa) | Accesorio | `cintura` | Sí |
| Sable de tela | Utilería | — | Solo con su animación |
| Expresión de serie | «Sonrisa Cosida» del M-00 | `rostro` | — |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Camisa con cordón | 0 % (es el frontal) | Color y patrón del equipo; el cordón desaparece |
| Solapas de la casaca | **13,6 %** | En la lámina los delanteros tapan ≈ 20 % por lado: se recortan a 0,15 |
| Bandolera | 0 % | Pasa a la espalda, en diagonal sin tapar el número (cruza por encima, de hombro a cadera, a 0,1 del borde de la etiqueta) |
| Cinturón y hebilla | **0,4 %** | Borde superior a 1,9; asoma el canto de la hebilla |
| Bolsa | 0 % | En el flanco derecho |
| **Total** | **14,0 %** | ≤ 15 % |

Manoplas: equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo, sobre la manga de la casaca. Número: etiqueta canónica
en la espalda de la casaca (REF-48 ya la tiene). Accesorios en partido: 3 (tricornio estrecho, parche, cinturón): el máximo.

## 7 · Rostro

Lienzo del M-00. El parche tapa **un solo** ojo (§3.16). Para que las 5 reacciones automáticas (Espiral, Sorpresa «O», Ceño de
Capitán, Estrellas, Dormilón) se lean con los dos ojos, el parche cambia a su malla «arriba» (en la frente) mientras dura la reacción
y vuelve al acabar. Cicatriz de la mejilla: textura del disfraz sobre el lienzo, opcional (va con el parche).

## 8 · Sombreros

El tricornio es el sombrero del conjunto. En otros moldes: **Por encima** en los que no tienen orejas (M-00, tortuga, pingüino,
ajolote); **Aplasta** con orejas largas, astas, cuernos o antenas (conejo, gato, lobo, reno, robot, dragón, alien: se usan sus mallas
plegadas); en el oso y el panda, lo que diga su ficha (orejas redondas pequeñas). Ningún molde lo tiene como Incompatible.

## 9 · Utilería: sable de tela (§6.9)

Sable curvo de lona rellena, **punta redonda**, sin filo pintado. Solo en `celebracion`, `pose`, `victoria` y el Vestidor; nunca en
el juego activo (QA-59), sin colisión, sin masa, sin consulta. **Nunca apunta a otro Blandito**: todas las animaciones lo llevan
hacia arriba o hacia delante por encima de la altura de las cabezas (≥ 6,5) y vuelve a la vaina antes de terminar.

## 10 · Personalidad

1. «El Capitán Botón no busca tesoros: busca compañeros para el abordaje… del área.»
2. «Lleva parche porque se le descosió un botón, no por una pelea.»
3. «Grita «¡Al abordaje!» y luego ayuda a levantarse a quien se ha caído.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `celebracion` | «¡Al abordaje!» | 3,0 s | REF-47, figura | Desenvaina (0,4 s), alza el sable con la punta al cielo, se quita el tricornio y lo agita, envaina (0,4 s) |
| `gesto` | «Saludo de capitán» | 1,0 s | REF-48, frente | Se toca el ala del tricornio con la manopla y asiente (solo torso; sin sable) |
| `victoria` | «Rumbo al gol» | 3,0 s | REF-47, figura | Pie sobre un cofre de tela imaginario, mano de visera mirando al horizonte y risa |

## 12 · Colección sugerida

**Baúl de Disfraces** (lo que los Blanditos encuentran en el baúl del trastero del tutorial).

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | Calavera con tibias: símbolo de muerte; la marca dice «Nunca: violencia o sangre» (DOC 13) y la experiencia busca calificación «Mínima» | Biblia | Emblema de botón con agujas cruzadas (§15) |
| B-2 | REF-47: guantes de cinco dedos | Biblia (manopla de 0,9) | Manoplas crudas con el pulgar insinuado |
| B-3 | Sable con punta afilada | §6.9 | Punta redonda de radio 0,12 |
| B-4 | Tricornio de ≈ 3,6 | §6.3 y §6.4 | 3,2 fuera del partido; 2,7 en partido |
| B-5 | Bandolera cruzando el pecho | QA-47 | En partido va por la espalda |

## 14 · Lámina que falta

No la pide el §5.4. Recomiendo una lámina de poses (como REF-28) para el animador: reposo, carrera sujetando el tricornio, agachado
mirando por un catalejo de manopla, «¡Al abordaje!», saludo de capitán y risa con las manoplas en la cintura.

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Jack Sparrow, el Capitán Garfio, los piratas de *One Piece* (la calavera con sombrero de paja), los piratas de
LEGO y Playmobil, el pirata de las botellas de ron (marca comercial) y la bandera pirata clásica (dominio público).

**Qué se cambió.** Sin rastas, garfio ni loro; cabeza de Blandito con costura central; parche explicado con humor de costura.

**Alternativas para el emblema del tricornio (el propietario elige):**

| Opción | Emblema | Lectura |
|---|---|---|
| **A (recomendada)** | Botón crudo de cuatro agujeros sobre **dos agujas de coser cruzadas** | Da sentido al nombre «Capitán Botón»; sin connotación de muerte |
| **B** | Carrete de hilo con dos alfileres cruzados detrás | Igual de legible a 40 studs; refuerza el mundo de costura |

**Pendiente de la revisión legal del estudio.** El nombre «Capitán Botón»; que el tricornio con pañuelo rojo no se asocie a una
marca concreta.

Firmado: director-de-arte, 30-11-2026 (borrador; espera la elección del emblema).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- **Tricornio** (REF-47/48): copa de fieltro y **ala levantada en tres paneles con las esquinas altas** (tres picos claros) y ribete
  ocre; botón con agujas cruzadas en el panel delantero. Ancho de punta a punta 3,24 (≤ 3,4). En partido, versión estrecha: copa
  pequeña y los tres picos asomando por encima de la cabeza (saliente 0,28 ≤ 0,3).
- **C-17:** pañuelo rojo `#C0222C` (ΔE 13,9 frente a Tomate) → granate oscuro en partido (`matchAcc.panuelo_cabeza`).
- `front = camisa_cordon`: camisa cruda con cordón entre los faldones de la casaca.
