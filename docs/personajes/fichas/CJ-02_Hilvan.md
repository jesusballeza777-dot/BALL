# Ficha CJ-02 · Ninja «Hilván» (conjunto de disfraz sobre el M-00) [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (M-00 con Cuerpo, accesorios y utilería, §6.8) |
| Referencias | REF-49 (giro), REF-50 (despiece), REF-51 (poses) |
| Datos actuales | `Config.Molds.List.CJ02` |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 4 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dicen las láminas

- **REF-49 (giro):** capucha de punto violeta marino con costura ocre de la frente a la nuca y punta caída atrás; máscara negra
  acolchada en rombos que tapa la boca; se ve la franja de cara de arpillera con ojos de botón y cejas gruesas. Kimono de tejido negro
  pardo con solapa marino cruzada en diagonal y puños marino; faja trenzada ciruela; pantalón bombacho con vendas en el tobillo;
  rodilleras grises con «X» cosida; botas negras redondas; manoplas negras. Etiqueta gris con el «7» en la espalda.
- **REF-50 (despiece):** capucha, forro acolchado, cara de arpillera (solo la franja de los ojos) y máscara en pieza aparte; kimono
  delantero y trasero; mangas; faja con sus pasadores; pantalón con rodilleras; manoplas; botas; relleno y muñeco de algodón.
- **REF-51 (poses):** reposo con el nudo de la faja; carrera; aterrizaje agachado con una manopla en el suelo; mostrando un pliego de
  tela (el pergamino); saludo con las manoplas juntas y los ojos sonrientes; paso sigiloso de puntillas.

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | La del M-00 (esfera 2,1) | y 3,9–6,0 | Molde M-00 |
| Capucha | Ancho **2,5** (0,2 por lado); punta de 0,35 hacia atrás; abertura de la cara de 1,5 × 1,3 | Arriba a **6,35**; abertura de 4,3 a 5,6 | Accesorio `cabeza` |
| Máscara | Media esfera delantera acolchada, 0,05 de grosor | De 3,95 a 4,75, mitad delantera de la cabeza | Accesorio `rostro_acc` |
| Kimono | Solapa cruzada de 0,18 de ancho del hombro derecho a la cadera izquierda; faldón hasta 1,5 | Torso | Cuerpo |
| Mangas con puño | Puño de 0,25 | Muñecas | Cuerpo |
| Pantalón bombacho y vendas | Vendas de 0,2 en el tobillo | Piernas | Cuerpo |
| Rodilleras | 0,4 × 0,4 con «X» | Rodillas | Cuerpo |
| Botas | 0,6 × 0,95, redondas | Pies | Cuerpo |
| Faja | Alto 0,35; nudo de 0,35 × 0,3 con dos caídas de 0,45 | Borde superior a 1,9 en partido; nudo centrado | Accesorio `cintura` |
| Pergamino | Rollo de 0,8 × 0,25 con cordón; abierto 0,8 × 0,6 | Manoplas | Utilería |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,35** | Punta de la capucha | Sí |
| Anchura ≤ 3,4 | **2,5** | Capucha (kimono 2,4) | Sí |
| Cola ≤ 1,0 | 0 (la punta de la capucha sale 0,35 por detrás de la cabeza, no del torso) | — | Sí |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | 0,2 (capucha) · 0,05 (máscara) · 0,15 (faja) | — | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Capucha | `#2E2A55` | Punto grueso | `Config` `#232845`: algo más violeta en la lámina |
| Costuras | `#D9A03A` | Hilo | |
| Máscara | `#1E1C24` | Fieltro acolchado en rombos | |
| Kimono, pantalón, botas | `#2A2626` | Lino tejido | `Config` `#22263E` es azul: la lámina es negro pardo |
| Solapa y puños | `#2E3A6A` | Lino | |
| Faja | `#6E4A5A` | Cordón trenzado | `Config` `#4A3A6A`: **corregir** al ciruela de la lámina |
| Rodilleras | `#8C8A88` | Lona | |
| Manoplas (fuera del partido) | `#2A2626` | Punto | En partido: equipo |
| Pergamino | `#EAD9B5` con cordón `#6E4A5A` | Lino | |

## 5 · Despiece (piezas sueltas, §6.8)

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Kimono de Hilván (con pantalón, rodilleras y botas) | Cuerpo | `cuerpo` | Sí |
| Capucha de Hilván | Accesorio | `cabeza` | Sí: **Aplasta** con orejas, astas, cuernos y antenas; Incompatible con el robot (la abertura no encaja con la pantalla y los auriculares) |
| Máscara de Hilván | Accesorio | `rostro_acc` | Sí; en moldes con hocico (oso, reno, dragón, lobo) usa una malla con bolsa para el hocico |
| Faja trenzada | Accesorio | `cintura` | Sí |
| Pergamino | Utilería | — | Solo con su animación |
| Expresión de serie | «Ceño de Capitán» suave (solo cejas) | `rostro` | — |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Kimono (delantero) | 0 % (es el frontal) | Color y patrón del equipo |
| Solapa cruzada | **9,8 %** (0,18 × 2,4 de diagonal = 0,43 st²) | Nada |
| Faja y nudo | 0 % | Borde superior a 1,9; el nudo y las caídas cuelgan por debajo |
| **Total** | **9,8 %** | ≤ 15 % |

Manoplas: equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo, sobre la manga. Número: etiqueta canónica en la espalda
del kimono; la punta de la capucha acaba a 3,95 y no la tapa. Accesorios en partido: 3 (capucha, máscara, faja): el máximo.

## 7 · Rostro: todo con los ojos y las cejas (§6.6)

Lienzo útil: la franja de la cara entre la máscara (4,75) y el borde de la capucha (5,6). Ojos: x ±0,45, y 5,05, base 0,32 (un
poco más juntos que en el M-00, ±0,5, para caber en la abertura de la capucha, y más grandes para compensar la boca tapada). Cejas: fieltro pintado de 0,4 × 0,08 a 5,35, tinta `#1A1614`, con **cinco
posiciones** (neutra, alta, en V, en ola, relajada). Lo que en otros moldes hace la boca, aquí lo hace un **pliegue de la máscara**
(mapa de normales, sin geometría).

| Expresión | Ojos | Cejas | Máscara |
|---|---|---|---|
| Sonrisa Cosida | Arcos felices | Relajadas | Pliegue en U |
| Botones Curiosos | Uno grande y uno pequeño | Una alta | Lisa |
| Ceño de Capitán | Normales | En V | Lisa |
| Lengua Fuera | Uno cerrado | Altas | Punta de lengua asomando bajo el borde |
| Guiño | Uno en «>» | Una alta | Pliegue en U |
| Bigote de Hilo | Normales | Neutras | Bigote bordado sobre la máscara |
| Boca de Cremallera | Normales | Neutras | Cremallera bordada |
| Ojos de Espiral | Espirales | En ola | Lisa |
| Estrellas en los Ojos | Estrellas `#FFC23C` | Altas | Pliegue en U |
| Sorpresa «O» | Redondos de 0,4 | Muy altas | Pliegue redondo |
| Pícaro | Entornados | Una alta | Pliegue de lado |
| Lágrima de Alegría | Arcos y gota | Relajadas | Pliegue en U |
| Mirada de Campeón | Dorados | En V | Lisa |
| Dormilón | Arcos cerrados | Relajadas | Burbuja de tela saliendo del borde |
| Cara de Monstruo | Tres ojos (el tercero en la frente, bajo la capucha) | En V | Dos colmillos de fieltro sobre el borde |

Reacciones automáticas: **Espiral**, **Sorpresa «O»**, **Ceño de Capitán**, **Estrellas** y **Dormilón**, como en la tabla.

## 8 · Sombreros

La capucha es el sombrero del conjunto. Con la capucha puesta, cualquier otro sombrero la sustituye. La máscara se puede llevar con
cualquier sombrero.

## 9 · Utilería: pergamino (§6.9)

Rollo de lino crudo con cordón ciruela. Abierto, muestra **una jugada de la pizarra táctica** (§2.19: círculos y cruces cosidos y una
flecha de hilván), no escritura. Solo en `pose`, `presentacion`, celebración y Vestidor; sin colisión, sin masa (QA-59).

## 10 · Personalidad

1. «Hilván se mueve sin hacer ruido… hasta que tropieza con el balón.»
2. «Hace una reverencia antes y después de cada partido, gane o pierda.»
3. «Su arte secreto es coser jugadas en un pergamino.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `pose` | «Pergamino táctico» | 2,0 s | REF-51, pose 4 | Saca el pergamino, lo muestra a cámara con la jugada, guiña y lo guarda |
| `entrada` | «Paso de puntillas» | 2,0 s | REF-51, pose 6 | Cruza el plano a pasos largos de puntillas, se para y mira a los lados |
| `celebracion` | «Aterrizaje silencioso» | 3,0 s | REF-51, pose 3 | Salto corto, cae agachado con una manopla en el suelo, se levanta y saluda |
| `presentacion` | «Saludo de Hilván» | 2,0 s | REF-51, pose 5 | Manoplas juntas a la altura del pecho, inclinación corta y ojos sonrientes (distinta de «Reverencia» del catálogo, que es solo inclinación) |

`Config` usa `humo_hilo`: propongo dejarlo como efecto opcional de la entrada (nube de pelusa, ≤ 30 partículas), no como firma.

## 12 · Colección sugerida

**Baúl de Disfraces**.

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | La máscara tapa la boca: 6 de las 15 expresiones dependen de ella | §6.6 | Tabla de §7 (ojos, cejas y pliegue de la máscara) |
| B-2 | Personaje casi negro: riesgo de camuflaje en el Tejado de noche (suelo `#60647A`) | §12 del prompt (sin camuflaje) | Medir el contraste de la silueta contra el Tejado; costuras ocre visibles en capucha y kimono; frontal y manoplas del equipo. Si falla, el kimono sube a gris marengo `#3A3838` |
| B-3 | `Config`: kimono `#22263E` (azul) y faja `#4A3A6A` no son los de la lámina | Lámina | `#2A2626` y `#6E4A5A` |

## 14 · Lámina que falta

Ninguna.

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** LEGO Ninjago (ninjas con capucha, máscara de tela y faja, cada uno de un color), Naruto, las Tortugas Ninja, los
ninjas de *Mortal Kombat* (color por personaje) y el arquetipo ninja histórico.

**Qué se cambió y qué se evita.** Sin armas (ni estrellas arrojadizas ni espada); sin símbolos de aldea ni bandas en la frente; sin
caracteres japoneses inventados; sin rasgos faciales estereotipados (los ojos son los botones del Blandito) ni acento en las frases.

**Riesgo restante: medio-bajo** por la combinación capucha + máscara + faja, que comparten muchas marcas. Alternativas:

| Opción | Cambio | Lectura |
|---|---|---|
| **A (recomendada)** | Máscara con borde festoneado de **puntada de hilván** larga y visible (el nombre del personaje) | Firma de costura propia |
| **B** | Capucha con la punta rematada en un pompón pequeño de hilo ocre | Silueta propia a 40 studs |

**Pendiente de la revisión legal del estudio.** Combinación de colores capucha violeta + kimono negro frente a los personajes de
Ninjago.

Firmado: director-de-arte, 30-11-2026 (borrador).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- El número salía en tinta oscura sobre la etiqueta marino `#2E3A6A`: ahora la tinta se elige por contraste (crema).
- `front = kimono`: kimono cruzado con ribete marino y pespunte ocre.
