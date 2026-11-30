# Ficha M-09 · Reno «Cascabel» [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (compatibilidad total) |
| Referencias | REF-32 (giro), REF-33 (despiece), REF-34 (poses) |
| Datos actuales | `Config.Molds.List.M09` (ver correcciones en §4 y §13) |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 2 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dicen las láminas

- **REF-32 (giro):** cabeza de punto marrón con máscara crema en forma de corazón, costura central ocre, ojos de botón con brillo,
  **nariz roja de pompón**, sonrisa, tres puntadas ocres en cada mejilla. Orejas redondeadas con interior rosado, hacia los lados.
  Astas de fieltro con borde cosido ocre, tres puntas cada una. Gafas de aviador cobrizas subidas en la frente, correa marrón.
  Pañuelo rojo al cuello. Camiseta crema con medallón de brújula; chaleco tostado abierto con bolsillos; cinturón con hebilla dorada;
  pantalón cargo marrón; calentadores crudos; botas marrones. Manoplas rojas de punto con puño. Etiqueta con el «7» en la espalda
  del chaleco.
- **Medición en REF-32 (frente):** con la cabeza de 2,1 como escala (≈ 89 px/stud), las astas suben ≈ 1,0 sobre la cabeza
  (altura total ≈ 7,0) y abren **≈ 3,76** de ancho; las orejas, 3,4. El problema de la lámina es la **anchura**, no la altura.
- **REF-34 (poses):** reposo; carrera; agachado preparado; ajustándose las gafas con los ojos cerrados; sacudiéndose la nieve con un
  guiño; saludo con el puño en alto.

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | Esfera 2,1 | y 3,9–6,0 | Molde |
| Máscara facial | Corazón de 1,7 × 1,5 | Cara, 4,2–5,7 | Molde (lienzo) |
| Nariz | Pompón de 0,4, sobresale 0,25 | Centro y 4,75 | Molde (ver §15: cambia) |
| Puntadas de mejilla | 3 × 0,25 por lado | y 4,6, x ±0,7 | Molde (textura) |
| Orejas | Hoja de 0,6 × 0,4 × 0,12, inclinada 20° hacia abajo | Laterales, y 5,45; punta en x ±1,65 | Molde (hueso extra) |
| Orejas plegadas | Pegadas a la cabeza, punta en x ±1,2 | — | Molde (malla «Aplasta») |
| Astas | Tallo de 0,22 de grosor; 3 puntas; alto 1,1 sobre la cabeza; enderezadas 15° respecto a la lámina | Base en x ±0,6, y 5,75; punta exterior en x ±1,6, arriba a **7,1** | Molde (hueso extra, como oreja) |
| Astas plegadas | Abatidas 60° hacia atrás, alto 0,4 sobre la cabeza | — | Molde (malla «Aplasta») |
| Camiseta con medallón | Medallón de 0,4 (estampado) | Frontal | Cuerpo |
| Chaleco | Solapas de 0,15 dentro del frontal; flancos con bolsillos 0,45 × 0,4 | Torso, hasta 1,9 | Cuerpo |
| Cinturón | Alto 0,22, hebilla 0,3 × 0,25 | Borde superior a 1,9 en partido | Cuerpo |
| Pantalón cargo | Bolsillos laterales 0,4 × 0,4 | 1,0–1,9 | Cuerpo |
| Calentadores | Anillo de 0,25 | Tobillo, y 0,45 | Cuerpo |
| Botas | Pie 0,6 × 0,95 | Pies | Cuerpo |
| Pañuelo | Triángulo delantero (ver §6) | Cuello, 3,8–4,1 | Accesorio `cuello` |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **7,1** | Astas (margen 0,1) | Sí |
| Anchura ≤ 3,4 | **3,3** | Orejas (astas 3,2; cabeza 2,1) | Sí (la lámina daba 3,76) |
| Cola ≤ 1,0 | 0 | Sin cola: REF-32 no la tiene (`Config` dice `bola`: **quitar**) | Sí |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | 0,15 (pañuelo) | — | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Pelo | `#9A5A2E` | Punto grueso | `Config` `#9A6234`: vale |
| Máscara | `#EDD2A6` | Punto fino | `Config` `#E2C7A0`: vale |
| Interior de orejas | `#E8A58A` | Fieltro | |
| Astas | `#8E4F26` con borde `#E8A93A` | Fieltro | `Config` `#C9965A` es demasiado claro: **corregir** |
| Nariz (lámina) | `#C0242C` | Pompón de punto | **Se cambia** (§15) |
| Costuras | `#E8A93A` | Hilo | |
| Gafas | Montura `#D9792A`, lentes `#23262E`, correa `#4A2E1C` | Cuero cosido | |
| Pañuelo | `#B8302A` | Lino | Rojo cerca del Tomate: área pequeña, medir (QA-48) |
| Camiseta (fuera del partido) | `#EAD9B5` | Lino | En partido: equipo |
| Chaleco | `#D4A860` | Fieltro | |
| Medallón y hebilla | `#C9962A` / `#E0A93A` | Latón pintado | |
| Cinturón | `#5A3A22` | Cuero cosido | |
| Pantalón | `#6E4426` | Lona | `Config` `#6E5232`: vale |
| Calentadores | `#E9D5AE` | Punto grueso | |
| Botas | `#7A4A2A`, suela `#4A2E1C` | Cuero cosido | |
| Manoplas (fuera del partido) | `#B8302A` | Punto grueso | En partido: equipo |

## 5 · Despiece

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Cabeza, máscara, nariz, orejas (normal y plegada), astas (normal y plegada), lienzo | Molde | `molde` | No |
| Camiseta con medallón, chaleco de explorador, cinturón, pantalón cargo, calentadores, botas | Cuerpo | `cuerpo` | Sí |
| Pañuelo de explorador | Accesorio | `cuello` | Sí |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Solapas del chaleco | **13,6 %** | Ya son de 0,15 (en la lámina el chaleco tapa ≈ 30 % por lado) |
| Medallón de brújula | 0 % | Es estampado del frontal: desaparece al tomar el color y el patrón del equipo |
| Pañuelo | **0,8 %** | Versión «anudado corto»: punta de 0,6 × 0,12 bajo el borde del frontal (fuera del partido, punta de 0,9 × 0,35: 3,6 %) |
| Cinturón y hebilla | 0 % | Borde superior a 1,9 |
| **Total** | **14,4 %** | ≤ 15 % |

Manoplas: equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo. Número: etiqueta canónica sobre la espalda del chaleco.
Accesorios en partido: 1 (pañuelo, granate oscuro `#6E1A26` en partido: C-17).

## 7 · Lienzo de rostro

- Lienzo = máscara crema. Ojos: x = ±0,42, y = 5,05, base 0,30; cejas a 5,3 (bajo la montura de las gafas, que empieza en 5,4).
  Boca: y 4,5, ancho 0,5, bajo la nariz.
- Tinta del molde: `#2A2420`.
- Reacciones: **Espiral**, **Sorpresa «O»** (boca en «O» bajo la nariz), **Ceño de Capitán**, **Estrellas** (`#FFC23C`) y
  **Dormilón**; la nariz no cambia con la expresión.

## 8 · Sombreros (orejas y astas)

| Comportamiento | Cuándo | Ejemplos del catálogo |
|---|---|---|
| **Por encima** | Sombreros de base ≤ 1,1 de ancho: se colocan entre las astas | Corona de Cartón (se estrecha a 1,1), Flor de Playa, Diadema de Sudor |
| **Aplasta** | Gorros que cubren la cabeza: astas y orejas pasan a sus mallas plegadas | Gorro con Pompón, Gorra de Visera, Orejeras, Casco Vikingo (sus cuernos sustituyen a las astas), tricornio, capucha ninja, gorro de bufón |
| **Incompatible** | Lo que choca con las astas incluso plegadas | Casco de Burbuja, Antenas de Limpiapipas, Hélice de Gorro. El Vestidor: «Las astas del reno no caben ahí» |

`Config` marca todos como Incompatible: propongo esta tabla (más sombreros utilizables, US-70).

## 9 · Utilería

No tiene. La nieve de fieltro de la celebración es un efecto (≤ 30 partículas), solo en celebración.

## 10 · Personalidad

1. «Cascabel se ajusta las gafas antes de cada carrera, aunque nunca las baje.»
2. «Le da igual la nieve en la cara: se la sacude y sigue sonriendo.»
3. «Siempre saluda a la grada, también cuando pierde.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `presentacion` | «Gafas listas» | 2,0 s | REF-34, pose 4 | Se ajusta las gafas con las dos manoplas, ojos cerrados, y sonríe a cámara |
| `celebracion` | «Sacudida de nieve» | 3,0 s | REF-34, pose 5 | Se sacude como un perro mojado, con un guiño; cae nieve de fieltro (efecto de celebración) |
| `victoria` | «Puño al cielo» | 3,0 s | REF-34, pose 6 | Puño en alto, la otra manopla en la cadera, salto corto |

Relación con las compartidas: pose 1 → A-01; pose 2 → A-03; pose 3 → A-22 Placaje en carrera (preparación, referencia de actuación).
`Config` llama a la firma `cascabeleo`: no sale de las láminas; propongo las tres de arriba.

## 12 · Colección sugerida

**Invierno de Lana** (de temporada).

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | Astas de REF-32: ≈ 3,76 de ancho (> 3,4). La altura medida (≈ 7,0) sí cabe | Biblia | Astas enderezadas 15° (3,2) y orejas inclinadas (3,3); altura 7,1 |
| B-2 | C-06: nariz roja | Revisión de parecidos | Dos alternativas en §15 |
| B-3 | Chaleco de la lámina tapa ≈ 60 % del frontal | Biblia (QA-47) | Solapas de 0,15 y pañuelo corto: 14,4 % |
| B-4 | `Config`: cola `bola`, astas `#C9965A`, sombreros todos Incompatibles | Lámina y §6.3 | Sin cola, astas `#8E4F26`, tabla de §8 |

## 14 · Lámina que falta

Ninguna.

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Rudolph (reno de nariz roja, personaje con marca registrada y asociado a la Navidad), Sven (*Frozen*), los renos
de peluche navideños genéricos y Chopper (*One Piece*: reno pequeño con astas). El rasgo de riesgo alto es **reno + nariz roja**.

**Qué se cambió.** La nariz deja de ser roja; el nombre «Cascabel» y el tema de explorador (gafas, chaleco, brújula) lo separan de la
iconografía navideña; nada de gorro de Papá Noel ni trineo.

**Alternativas para la nariz (el propietario elige):**

| Opción | Forma | Color | Lectura |
|---|---|---|---|
| **A (recomendada)** | Botón de cuatro agujeros cosido con hilo ocre en cruz, 0,4, sobresale 0,12 | Marrón oscuro `#4A2E1C` (es la que ya tiene `Config`) | Encaja con los ojos de botón del mundo de trapo; muy lejos de la nariz luminosa |
| **B** | Triángulo redondeado de fieltro, 0,45 × 0,3, sobresale 0,15 | Negro tinta `#2A2420` con brillo de vinilo | Hocico de reno real; más natural |

**Pendiente de la revisión legal del estudio.** Confirmar que el reno con pañuelo rojo y gafas no se asocia a Rudolph una vez
cambiada la nariz; revisar «Cascabel» como nombre en Roblox.

Firmado: director-de-arte, 30-11-2026 (borrador; espera la elección entre A y B).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- **Sin gafas** (C-20): tres moldes repetían la misma gafa de aviador. Cascabel queda con pañuelo y chaleco; el gesto
  «Gafas listas» de la presentación pasa a «ajustarse el pañuelo» (para el animador).
- Pañuelo rojo `#B8232E` (ΔE 17 frente a Tomate) → en partido, granate oscuro `#6E1A26` (`matchAcc.panuelo`).
- Fuera del partido: frontal de la lámina (`front = chaleco_brujula`: camisa marrón, chaleco crudo y medallón de brújula) y
  manoplas rojas; en partido, frontal, manoplas y brazalete del equipo.
