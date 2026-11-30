# Ficha M-03 · Conejo «Turbo»

| Campo | Valor |
|---|---|
| ID | M-03 |
| Clase (§6.2) | **Cabeza** |
| Referencias | REF-08 (giro), REF-09 (despiece y primeros planos de arpillera, punto rojo y costura), REF-10 (seis poses) |
| Look de serie | Cuerpo «Cazadora Universitaria» (cazadora roja con ribetes crema, pantalón corto crema con franjas rojas, zapatillas rojas y crema) · Gafa de Carreras de una lente (`gafa_una`, cabeza; C-20) |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

Convenciones de medida, frontal (4,4 studs²), brazalete y envolvente: ver `M-00_Blandito.md` §0.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Lectura de la lámina |
|---|---|---|---|
| Cabeza | Esfera 2,1 de arpillera, costura central | 3,9–6,0 | REF-08 |
| Orejas (2) | Pieza de 1,5 de largo (1,25 visibles sobre la coronilla, 0,25 hundidos), 0,58 de ancho máximo, 0,2 de grueso; interior rosa de 1,1 × 0,32 | Raíz a 5,75, x = ±0,42; abiertas 6° hacia fuera e inclinadas 15° hacia atrás | **En REF-08 asoman ≈ 1,73 sobre la coronilla (punta a ≈ 7,7): no caben en 7,2.** Se acortan al 72 % y se inclinan 15° atrás → punta a **7,15** (ver CH-03-1) |
| Orejas plegadas (malla obligatoria) | Doblez a 0,35 de la raíz; el resto, tumbado hacia atrás sobre la coronilla | Punta a 6,25, sin pasar de −1,1 por detrás | Para sombreros «Aplasta» |
| Nariz | Triángulo rosa de 0,14 | 4,72 | — |
| Bigotes | Tres puntadas rosas de 0,25 por lado, bordadas planas | 4,6, x = ±0,75 | En REF-08 son bordado: sin relieve |
| Cola | Pompón de arpillera de Ø 0,5 | Centro a 1,85, asoma **0,45** por detrás del pantalón | REF-08, perfil y espalda |
| Gafa de carreras (accesorio, `gafa_una`) | **Una sola** copa de Ø 0,54 con lente de Ø 0,44, sobresale 0,25; correa de 0,18 de alto | Sobre la frente, encima del ojo izquierdo del personaje (x −0,3), centro de la copa a 5,7; correa alrededor de la cabeza a 5,6 | Nunca bajan a los ojos (§3.16: nunca tapan los dos ojos) |

**Envolvente (look de serie, en reposo)**

| Medida | Valor | Pieza que la fija |
|---|---|---|
| Altura total | **7,15** (≤ 7,2; margen 0,05) | Puntas de las orejas |
| Ancho total | **2,40** | Cazadora (torso + 0,1 por lado); orejas ±0,84 |
| Cola | **0,45** (≤ 1,0) | Pompón |

El muelle de las orejas (solo cliente) no puede subir la punta: oscilación lateral y hacia atrás, nunca hacia arriba.

## 2 · Paleta y telas

| Zona | Hex (lámina) | Tela (§6.5) |
|---|---|---|
| Pelaje (cabeza, orejas, piernas, cola) | #E8D3B0 (sombra #C9B08A) | Lino o arpillera |
| Interior de orejas | #E8707E | Fieltro |
| Nariz, bigotes, rubor | #E87A8A | Pintada |
| Tinta de ojos y boca | #2A2420 | Pintada |
| Interior de boca / lengua | #8A2A2E / #F08A9A | Pintada |
| Costuras | #D9A54A | Pintadas, puntada 0,15 |
| Cazadora | #B52228 (sombra #8E1A20) | Punto grueso |
| Ribetes de la cazadora | #EFE0C4 | Punto grueso |
| Franja marrón de las mangas | #6B3A2A | Punto grueso |
| Estrella y parches del pecho | #EFE0C4 | Fieltro |
| Pantalón | #EBDCC0, franjas #B52228 | Lino |
| Zapatillas | #B52228 y #EFE0C4 | Punto grueso, suela de fieltro |
| Gafa: montura | #7A1622 (granate; igual en partido, ΔE 40 frente a Tomate) | Cuero cosido |
| Gafa: lente | #3A3A44 con brillo pintado #9A9AA0 | Nailon acolchado (liso y brillante) |
| Gafa: correa | #4A2E1C con «x» #D9A54A | Cuero cosido |

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza, orejas largas, orejas plegadas, nariz, bigotes bordados, cola pompón, lienzo | Molde | `molde` |
| Textura de pelaje para el cuerpo común | Molde | `molde` |
| Cazadora universitaria (con estrella y parches), pantalón con franjas, zapatillas | Cuerpo | `cuerpo` |
| Gafa de Carreras (una lente) | Accesorio | `cabeza` |
| Frontal, manoplas, brazalete | Zonas reservadas | — |

## 4 · Versión de partido (§6.4)

- Frontal: la cazadora cerrada toma el color y el patrón del equipo, ribete de la cintura incluido (solo queda la costura).
  La estrella y los dos parches del pecho se quitan.
- **Riesgo de lectura de equipo (US-64):** la cazadora es **roja** en mangas y espalda. En un jugador de Cielo, el rojo se lee
  como Tomate. Propuesta [PROP] para el guardian-de-juego: en partido, mangas y espalda pasan a **crema #EFE0C4 con franjas
  granate #6B2A2A** (variante de partido), y el rojo solo vuelve fuera del partido. Regla general propuesta: toda superficie no
  reservada de más del 10 % de la silueta con ΔE < 25 frente a cualquiera de los colores de equipo (y sus variantes de
  daltonismo) usa una variante neutra en partido.
- Gafa sobre la frente, sobresale 0,25 (≤ 0,3; QA-45 mide 0,25). Accesorios en partido: 1 de 3.
- **Aplicado (C-17):** en partido, cazadora crema `#E9D8B4` con franjas y zapatillas granate `#6E1A26` (`matchColors`); ΔE mínimo 40,4.

| Pieza sobre el frontal | Medida | Área | % del frontal |
|---|---|---|---|
| Tirador de la cremallera | 0,12 × 0,25 | 0,03 | 0,7 % |
| Cuello de canalé (lo que baja de 3,9) | 0,1 × 1,2 | 0,12 | 2,7 % |
| **Total** | | **0,15** | **3,4 %** (≤ 15 %) |

## 5 · Lienzo de rostro (§6.6)

- Ojos: centros a **5,0**, x = ±0,45, caja de 0,36 (justo bajo las gafas, que empiezan a 5,46). Boca: a **4,42**, caja de
  0,55 × 0,4 (la risa abierta de la lámina).
- Tinta #2A2420 sobre arpillera clara (contraste alto). Bigotes y nariz son marca del molde (fijos).
- Expresión de la lámina: ojos cerrados de risa «^ ^» con boca abierta = «Sonrisa Cosida» en versión de molde.

| Reacción | Cómo se ve en Turbo |
|---|---|
| Ojos de Espiral | Espirales de 0,34; boca ondulada; las orejas caen (pose de capa visual, no de molde) |
| Sorpresa «O» | Ojos redondos de 0,3; «O» de 0,22 × 0,28 |
| Ceño de Capitán | Cejas de 0,3 a 5,3 inclinadas 20° (por debajo de las gafas, sin tocarlas) |
| Estrellas en los Ojos | Estrellas de 0,36 amarillas con contorno tinta |
| Dormilón | Arcos hacia abajo de 0,3; boca pequeña |

## 6 · Sombreros (§6.3)

Las orejas son altas y salen del centro de la coronilla: casi todo «Aplasta».

| Accesorio de cabeza | Comportamiento |
|---|---|
| Diadema de Sudor, Flor de Playa, Corona de Cartón (las orejas pasan por dentro del aro), Orejeras | Por encima |
| Antenas de Limpiapipas | Por encima si su punta queda ≤ 7,2 (comprobar en A3); si no, Incompatible |
| Gorro con Pompón, Gorra de Visera, Hélice de Gorro, Gorro de Baño, Casco Vikingo de Fieltro, Sombrero de Paja, Casco de Burbuja | Aplasta |
| Cascos de Balón (del panda) | Aplasta (el arco pisaría la raíz de las orejas) |
| Gafas de Bucear (rostro) | Compatible |

US-70: «Mi sombrero favorito queda bien en mi conejo»: con orejas plegadas todos se pueden poner.

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «¿Salida? Yo ya estaba llegando.»
2. «Si no me ves, mira hacia la portería contraria.»
3. «Las gafas son por si acaso: a esta velocidad todo se emborrona.»

## 9 · Animaciones firma

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Remolino de Orejas | 3,0 s | REF-10, pose 4 | Puño arriba, salta y las orejas giran como una hélice dos vueltas (solo fuera del juego activo); aterriza con las orejas despeinadas |
| Gesto | Ajustar Gafas | 1,0 s | REF-10, pose 5 | Se recoloca las gafas en la frente con las dos manoplas. **No las baja a los ojos** (§3.16) |
| Pose | Salida de Velocista | 2,0 s | REF-10, pose 3 | Agachado con una manopla en el suelo, mira al frente, la cola tiembla |
| Victoria | Turbo | 3,0 s | REF-10, pose 2 | Carrera en el sitio a toda velocidad con las orejas hacia atrás; **sin nube de pelusa** (efectos solo en entrada, gol y celebración) |
| Derrota | Frenazo de Culo | 3,0 s | REF-10, pose 6 | Patina sentado con los brazos abiertos, se ríe y se levanta sacudiéndose. La pelusa de la lámina no se usa aquí |

Movimiento secundario (solo cliente): orejas (dos huesos por oreja, muelle amortiguado) y pompón. Las orejas se vuelven
transparentes cuando la cámara está cerca (§7 B).

## 10 · Colección sugerida

Los del Estante (sin precio).

## 11 · Siluetas (QA-53)

Las orejas largas lo hacen el más alto de los moldes de clase Cabeza junto con el reno: inconfundible en negro sobre blanco.
Las gafas hacen bulto en la frente. Comparte gafas de aviador con el gato, la tortuga y el reno: ver la revisión.

## 12 · Choques con la Biblia y el prompt

- **CH-03-1** · Orejas de REF-08 fuera de la envolvente (§6.3: 7,2). Gana la envolvente: orejas al 72 % de largo e inclinadas
  15° atrás. La silueta sigue siendo «conejo» (la oreja visible mide 1,25, más de la mitad de la cabeza).
- **CH-03-2** · Cazadora roja fuera de las zonas reservadas: riesgo de lectura de equipo (§3.17, DOC 12 §12.16). Variante de
  partido propuesta en §4.
- **CH-03-3** · La «7» bordada en la espalda de la cazadora es el número dinámico de la etiqueta (C-08).

## Revisión de parecidos (QA-57)

**Qué se comparó.** Conejos de dibujos clásicos (el conejo gris de una gran productora de dibujos animados), conejos de series
de animación japonesas y mascotas de marcas de deporte; cazadoras universitarias de equipos reales (letras, escudos).

**Qué se cambió.**
- Sin letra ni escudo en la cazadora: solo una estrella de fieltro y parches lisos.
- Sin zanahoria, sin guantes blancos, sin dientes de conejo: el gesto es de corredor, no de bromista.
- Gafa de carreras **de una sola lente**, granate; se diferencia de las de cuero marrón con botones del gato.

**Dos alternativas para el rasgo de riesgo «gafas de aviador repetidas en cuatro moldes» (conejo, gato, tortuga, reno):**
- A) Turbo cambia a **gafas de carreras de una sola lente** (visera curva roja de 1,1 × 0,35), muy distinta en silueta (recomendada). **Elegida (C-20)**: `gafa_una`.
- B) Mantener las dos copas rojas y reservar las gafas de copa de cuero solo para el gato; tortuga y reno usan otro tipo.

**Pendiente de revisión legal.** Ninguna marca en el diseño; revisar la cazadora universitaria (sin letras, sin colores de un
equipo real). Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Ya no lleva gafas de aviador de dos lentes: lleva `gafa_una` (C-20), una sola copa sobre la frente. El reno ya no lleva gafas; las
  de aviador quedan solo en el gato (cuero y lente violeta) y la tortuga (cuero marrón, ámbar).
- Fuera del partido el frontal es el de la lámina (`front = cazadora`: cremallera cruda, estrella y canalé) y las manoplas son
  rojas (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D en la espalda (0,9 × 0,65 en la zona plana del torso de la maqueta), tinta por contraste.
