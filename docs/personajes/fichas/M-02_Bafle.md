# Ficha M-02 · Panda «Bafle»

| Campo | Valor |
|---|---|
| ID | M-02 |
| Clase (§6.2) | **Cabeza** |
| Referencias | REF-05 (giro), REF-06 (despiece con patrones y primeros planos de lino, fieltro y punto negro), REF-07 (seis poses) |
| Look de serie | Cuerpo «Chaleco de Fieltro» (chaleco verde abierto, camiseta de lino con lazada, pantalón negro con franjas verdes, botas negras) · Cascos de Balón (cabeza) · Muñequeras de Rizo Verde (muñecas) |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

Convenciones de medida, frontal (4,4 studs²), brazalete y envolvente: ver `M-00_Blandito.md` §0.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Lectura de la lámina |
|---|---|---|---|
| Cabeza | Esfera 2,1 de lino crema, costura central | 3,9–6,0 | REF-05 |
| Orejas (2) | Disco negro de 0,75, grueso 0,28 | Centro a 5,92, x = ±0,8 | Asoman 0,3 sobre la coronilla; el arco de los cascos pasa entre ellas |
| Manchas de los ojos | Óvalos negros de 0,62 × 0,5, inclinados 15° hacia fuera y abajo | Centros a 5,05, x = ±0,45 | Pintadas en la textura (sin relieve), como en REF-06 |
| Hocico | Ligero abultamiento de 0,7 × 0,45, sobresale 0,12 | Centro a 4,5 | — |
| Nariz | 0,22 × 0,16 negra | 4,65 | — |
| Cejas | Dos trazos negros de 0,22 | 5,55, x = ±0,4 | Marca del molde |
| Rayas de mejilla «//» | Dos trazos de 0,15 | 4,6, x = ±0,75 | Marca del molde |
| Cola | — | — | La lámina no la dibuja; la bola blanca del despiece es relleno. Ver CH-02-3 |
| Cascos (accesorio) | Arco de 0,22 de ancho, 0,12 sobre la coronilla; copas de Ø 0,85 y 0,3 de grueso (0,35 en la lámina) | Copas centradas a 5,0 sobre los lados de la cabeza | En partido 0,3 de grueso (≤ 0,3) |
| Muñequeras (accesorio) | Anillo de 0,25 de alto, 0,08 de grueso | Muñecas, 2,35 | No tocan la manopla |

**Envolvente (look de serie, en reposo)**

| Medida | Valor | Pieza que la fija |
|---|---|---|
| Altura total | **6,30** | Orejas (arco de los cascos a 6,12) |
| Ancho total | **2,70** | Copas de los cascos (±1,35) |
| Cola | 0 | — |

## 2 · Paleta y telas

| Zona | Hex (lámina) | Tela (§6.5) |
|---|---|---|
| Pelaje claro (cabeza, antebrazos, piernas) | #E6D8BE (sombra #C9B898) | Lino |
| Pelaje negro (orejas, manchas, hombros, brazos superiores, manos, pies) | #1F1C1A | Punto grueso |
| Interior de orejas | #2E2A27 | Punto grueso |
| Tinta de ojos (sobre las manchas) | #F2E8D2 crema | Pintada |
| Tinta de boca, nariz, cejas | #1F1C1A | Pintada |
| Costuras | #EFE0C0 | Pintadas, puntada 0,15 |
| Chaleco | #6E9A2A (luz #86B33A) | Fieltro |
| Estrella del chaleco | #F2C81E | Fieltro → Amarillo Botón #FFC23C (ΔE < 6) |
| Camiseta | #E9DCC2 con lazada «x» #1F1C1A | Lino |
| Pantalón | #1F1C1A, franjas #6E9A2A | Punto grueso |
| Cascos: arco | #6E9A2A con franjas #D8D2C4 | Fieltro |
| Cascos: copas | #2A2726, aro #6E9A2A | Cuero cosido |
| Cascos: tapa con balón | Ver revisión de parecidos (balón propio) | Fieltro |
| Muñequeras | #6E9A2A y #E9DCC2 | Punto grueso |

`Config.Molds.List.M02` lleva hoy chaqueta #3E8E5A y franja #F2C14E: la lámina dice verde oliva #6E9A2A y franjas verdes. Se
pide al artista-tecnico que lo ajuste con `paleta.py`.

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza, orejas (y orejas plegadas), manchas, hocico, nariz, cejas, rayas de mejilla, lienzo | Molde | `molde` |
| Textura de pelaje para el cuerpo común: **brazos negros** del hombro al codo y manos negras, antebrazos y piernas crema, pies negros | Molde | `molde` |
| Chaleco verde, camiseta de lino, pantalón con franjas, botas | Cuerpo | `cuerpo` |
| Cascos de Balón (arco + 2 copas; las copas, piezas aparte para el muelle) | Accesorio | `cabeza` |
| Muñequeras de Rizo Verde | Accesorio | `munecas` |
| Frontal, manoplas, brazalete | Zonas reservadas | — |

## 4 · Versión de partido (§6.4)

- **Manoplas:** pasan de negro al color del equipo. **Los brazos siguen negros** (identidad del panda).
- **Brazalete:** banda del brazo superior izquierdo con el color del equipo sobre el brazo negro (contraste alto en Tomate y
  Cielo; comprobar el azul profundo de daltonismo #2D5FD3 sobre #1F1C1A: si no llega a 3:1, ribete crema de 0,05).
- Frontal: camiseta del color y patrón del equipo; el chaleco queda en **solapas de 0,12** a cada lado; la estrella y los
  parches del chaleco se quitan del frontal.
- Cascos con copas de 0,3 de grueso. Muñequeras: no cambian el color de la manopla (§3.16).
- Accesorios en partido: 2 de 3.

| Pieza sobre el frontal | Medida | Área | % del frontal |
|---|---|---|---|
| Solapas del chaleco (2) | 2 × 0,12 × 2,0 | 0,48 | 10,9 % |
| Lazada del cuello de la camiseta | Teñida con el frontal (solo costura) | 0 | 0 % |
| **Total** | | **0,48** | **10,9 %** (≤ 15 %) |

Nota para el guardian-de-juego: `Config.Molds.LapelWidth` = 0,15 (13,6 %). Para moldes que suman otra pieza en el frontal
propongo 0,12; en el panda bastaría 0,15.

## 5 · Lienzo de rostro (§6.6) · caso especial

- Las manchas negras son fijas (molde). Los **ojos se dibujan en crema #F2E8D2 dentro de las manchas** (§6.6). La boca y lo que
  quede fuera de las manchas, en negro #1F1C1A.
- Ojos: centros a **5,05**, x = ±0,45, caja de 0,34 (cabe dentro de la mancha con 0,08 de margen). Boca: a **4,38**, caja de
  0,4 × 0,22 bajo la nariz.
- UV: cuadrante superior izquierdo del atlas de cabeza; las manchas están pintadas debajo de la capa de expresión.

| Reacción | Cómo se ve en Bafle |
|---|---|
| Ojos de Espiral | Espirales crema de 0,3 dentro de cada mancha |
| Sorpresa «O» | Ojos crema redondos de 0,26 con pupila negra; «O» negra de 0,18 × 0,22 |
| Ceño de Capitán | Las cejas del molde se inclinan 20° hacia dentro (se repintan en la expresión) y los ojos crema en media luna |
| Estrellas en los Ojos | Estrellas amarillas de 0,34 dentro de las manchas, contorno crema de 0,03 |
| Dormilón | Arcos crema hacia abajo de 0,26; boca pequeña |

## 6 · Sombreros (§6.3)

Los Cascos de Balón son su accesorio de cabeza: si se equipa otro, lo sustituye.

| Accesorio de cabeza | Comportamiento |
|---|---|
| Gorra de Visera, Diadema de Sudor, Corona de Cartón, Hélice de Gorro, Flor de Playa, Antenas de Limpiapipas, Orejeras | Por encima |
| Gorro con Pompón, Gorro de Baño, Casco Vikingo de Fieltro, Sombrero de Paja, Casco de Burbuja | Aplasta |
| Cascos de Balón en otros moldes | Por encima en M-00, M-01, M-04, M-05; Aplasta en M-03; ver cada ficha |
| Gafas de Bucear (rostro) | Compatible: la goma pasa por encima de las manchas, sin tapar los dos ojos (los cristales a 5,05 son transparentes) |

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «Yo no oigo los abucheos: llevo puesta la grada que canta.»
2. «Pásamela al ritmo: uno, dos… ¡bafle!»
3. «Despacio por fuera, a tope por dentro.»

## 9 · Animaciones firma

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Baile de Cascos | 3,0 s | REF-07, pose 4 | Puño al cielo y otro al pecho, tres golpes de cadera al ritmo; las copas rebotan (muelle) |
| Gesto | Manos al Corazón | 1,0 s | REF-07, pose 5 | Cruza las manoplas en el pecho y se balancea una vez |
| Pose | Escucha el Estadio | 2,0 s | REF-07, pose 6 | Manopla en la copa del casco y el otro brazo señala la grada |
| Victoria | Sube el Volumen | 3,0 s | REF-07, poses 6 + 4 | Gira una rueda imaginaria en la copa y salta con el puño arriba |
| Derrota | Bajón de Volumen | 3,0 s | REF-07, pose 3 (cuclillas) | Se pone en cuclillas, baja el volumen de la copa y asiente despacio al ritmo |

El sonido de música solo suena en la celebración (§4: efectos solo en entrada, gol y celebración).

## 10 · Colección sugerida

Los del Estante (sin precio).

## 11 · Siluetas (QA-53)

Orejas redondas como el oso, pero con el **arco de los cascos** entre ellas y las dos copas a los lados de la cabeza: en negro
sobre blanco se lee una cabeza «con asas» que ningún otro molde tiene. Sin hocico saliente: se distingue de Remiendo y de Don
Relleno de perfil.

## 12 · Choques con la Biblia

- **CH-02-1** · Ninguno con la Biblia. Riesgo de legibilidad: el brazalete sobre el brazo negro en daltonismo (§3.17). Medirlo.
- **CH-02-2** · La estrella y los parches del chaleco desaparecen del frontal en partido (zona reservada, DOC 12 §12.16).
- **CH-02-3** · `Config.Molds.List.M02.tail = "bola_oscura"`, pero la lámina no tiene cola visible. Propuesta: sin cola.

## Revisión de parecidos (QA-57)

**Qué se comparó.** Pandas de películas de animación y de dibujos (el panda de artes marciales, el panda de una pandilla de
osos), mascotas de marcas de auriculares, el sello de **ojos en «XX»** de una conocida marca de arte urbano y juguetes de
diseñador, y el balón de fútbol clásico de pentágonos negros.

**Riesgo detectado (alto).** Los ojos de la lámina son **dos «X» cosidas dentro de las manchas**: es el sello reconocible de la
marca de arte urbano citada. Se cambia.

**Qué se cambió.**
- Ojos de serie sin «X»: se aplica la alternativa elegida (abajo). Las reacciones ya los dibujan distintos.
- Las copas llevan **el balón propio del juego** en lugar del balón de pentágonos genérico: gajos rojo y crudo con la estrella
  de BL-01 «Estrella Clásica» (REF-13), en fieltro. Une el personaje con la marca.

**Dos alternativas para el rasgo de riesgo «ojos en X»:**
- A) Ojos de botón crema redondos de 0,26 con dos agujeros cosidos en negro (recomendada: se lee como peluche y no como sello).
- B) Ojos en media luna crema (arco hacia arriba de 0,3), siempre alegres.

**Pendiente de revisión legal.** Ojos en «X» (eliminados del diseño; confirmar que no quedan en la textura de serie ni en
iconos), y la combinación panda + auriculares frente a mascotas de marcas de audio. Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = chaleco`: camiseta cruda con el chaleco verde abierto y la estrella amarilla.
- Cascos en partido algo más pegados (x 1,08): sobresalen 0,27 (≤ 0,3, QA-45).
