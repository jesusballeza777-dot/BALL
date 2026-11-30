# Ficha M-05 · Lobo «Colmillo»

| Campo | Valor |
|---|---|
| ID | M-05 (base de la variante VR-02 «Colmillo de Hielo») |
| Clase (§6.2) | **Cabeza** |
| Referencias | REF-21 (giro), REF-22 (despiece y primeros planos de punto oscuro, melena en capas y ribete naranja), REF-23 (seis poses) |
| Look de serie | Cuerpo «Chaqueta de Manada» (chaqueta gris oscuro con ribetes naranjas, bolsillos y emblema; camiseta naranja con lazada en «X»; pantalón con franja naranja; calcetines grises y botas) · sin accesorios |
| Estado | [PROP] pendiente del punto de control 2 · director-de-arte, 30-11-2026 |

Convenciones de medida, frontal (4,4 studs²), brazalete y envolvente: ver `M-00_Blandito.md` §0.

## 1 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Lectura de la lámina |
|---|---|---|---|
| Cabeza | Esfera 2,1 de punto oscuro, costura central con hilo naranja | 3,9–6,0 | REF-21 |
| Orejas (2) | Triángulo de base 0,8 y alto 0,75, grueso 0,22; interior salmón de 0,5 × 0,45 | Base a 5,7, x = ±0,6, abiertas 15° | Punta a **6,50** |
| Orejas plegadas | Dobladas hacia atrás | Punta a 6,15 | Para «Aplasta» |
| Melena (mejillas y nuca) | Tres capas de mechones en punta a cada lado: oscura arriba (0,45 de largo), clara abajo (0,4); 5 mechones en la nuca | De 4,0 a 5,6; sale hasta x = ±1,42 | REF-21 la abre hasta ≈ 2,85 de ancho: cabe. Es **pieza del molde, rígida** (sin hueso: solo orejas y cola llevan huesos extra) |
| Cejas | Fieltro claro de 0,4 × 0,14 | 5,42, x = ±0,4 | Marca del molde (el ceño de la lámina) |
| Hocico | 1,0 de ancho × 0,75 de alto, sobresale **0,35** | Centro a 4,55 | REF-22 |
| Nariz | 0,3 × 0,2 negra | Punta del hocico, a 4,75 | — |
| Marca de la frente | **Rayo naranja** de 0,3 × 0,22 en la lámina | Frente, lado derecho de la costura, a 5,6 | **Se sustituye** (§6.12, C-04): ver la revisión de parecidos |
| Cola | Tupida, 1,4 de largo, Ø 0,7 en el centro, en capas oscura y clara con punta clara | Raíz a 2,0 en la espalda; cae en diagonal hacia abajo y atrás | REF-21 de perfil sale ≈ 1,2: **se baja 15° para dejarla en 0,95** |

**Envolvente (look de serie, en reposo)**

| Medida | Valor | Pieza que la fija |
|---|---|---|
| Altura total | **6,50** | Orejas |
| Ancho total | **2,85** | Melena (±1,42) |
| Cola | **0,95** (≤ 1,0) | Cola tupida |

La cola cuelga por debajo de la etiqueta del número: su punto más alto en la espalda es 2,2 y la etiqueta empieza en 2,4. No la
tapa nunca (QA-56); el muelle solo la mueve de lado y hacia abajo.

## 2 · Paleta y telas

| Zona | Hex (lámina) | Tela (§6.5) |
|---|---|---|
| Pelaje oscuro | #55525A (sombra #3E3B42) | Punto grueso |
| Pelaje claro (melena baja, mejillas, hocico, cejas, punta de la cola) | #C9C2BC | Fieltro |
| Interior de orejas | #E0968A | Fieltro |
| Ojos (rellenos de la tinta del molde) | Ámbar #F2A818 con pupila #1E1A1A | Pintada |
| Nariz | #1E1A1A | Botón (pintado con brillo) |
| Costuras | #E89A1E | Pintadas, puntada 0,15 |
| Chaqueta | #3E3B42 con ribetes #E8901E | Punto grueso, ribetes de fieltro |
| Camiseta | #EE8A1A, lazada «X» #2A2420 | Punto grueso |
| Pantalón | #3E3B42, franja #E8901E | Punto grueso |
| Calcetines | #8A8790 | Punto grueso |
| Botas | #3E3B42, puntera #C9C2BC | Punto grueso |
| Manoplas (serie) | #3E3B42 | Punto grueso |

## 3 · Despiece

| Pieza | Capa | Ranura / zona |
|---|---|---|
| Cabeza, orejas, orejas plegadas, melena, cejas, hocico, nariz, marca de la frente (alternativa elegida), cola, lienzo | Molde | `molde` |
| Textura de pelaje para el cuerpo común | Molde | `molde` |
| Chaqueta con cuello alto, ribetes, bolsillos y emblema; camiseta con «X»; pantalón con franja; calcetines y botas | Cuerpo | `cuerpo` |
| Frontal, manoplas, brazalete | Zonas reservadas | — |

Sin accesorios de serie: en partido quedan las 3 plazas libres.

## 4 · Versión de partido (§6.4)

- Frontal: la camiseta toma el color y el patrón del equipo; la lazada «X» queda como costura; el emblema de la solapa se quita;
  la chaqueta queda en **solapas de 0,12**.
- **Riesgo de lectura de equipo con daltonismo (§3.17):** el naranja de ribetes y franja (#E8901E) es casi el naranja de
  daltonismo de Tomate (#F08A24). Un lobo de Cielo con ribetes naranjas confunde en ese modo. Propuesta [PROP] para el
  guardian-de-juego: en partido, ribetes, costuras de la chaqueta y franja del pantalón pasan a **mostaza #C9A040** (ΔE alto
  frente a los dos naranjas) y la camiseta, que es frontal, ya va del equipo.
- Melena y cola: piezas del molde, sin colisión; dentro de la envolvente.

| Pieza sobre el frontal | Medida | Área | % del frontal |
|---|---|---|---|
| Solapas de la chaqueta (2) | 2 × 0,12 × 2,0 | 0,48 | 10,9 % |
| Cuello alto de la chaqueta (lo que baja de 3,9) | 0,05 × 2,0 | 0,10 | 2,3 % |
| Melena | Termina a 4,0: fuera del frontal | 0 | 0 % |
| **Total** | | **0,58** | **13,2 %** (≤ 15 %) |

## 5 · Lienzo de rostro (§6.6)

- Ojos: centros a **5,05**, x = ±0,42, caja de 0,42. La tinta del lobo tiene dos colores: **relleno ámbar #F2A818** para los ojos
  abiertos y **trazo #1E1A1A**. Sobre el gris oscuro el ojo abierto siempre lleva el relleno ámbar (contraste alto); los ojos
  cerrados se dibujan en claro #E8E2DA.
- Boca: sobre el hocico, a **4,40**, caja de 0,5 × 0,25 (la media sonrisa de la lámina).
- Marca fija del molde: cejas de fieltro (las expresiones con cejas propias las repintan encima).

| Reacción | Cómo se ve en Colmillo |
|---|---|
| Ojos de Espiral | Espirales #1E1A1A dentro del relleno ámbar (0,38); boca ondulada en el hocico |
| Sorpresa «O» | Ámbar más grande (0,42) con pupila pequeña; «O» de 0,2 × 0,24 bajo la nariz con un colmillo de fieltro |
| Ceño de Capitán | El ceño natural de la lámina: cejas a 25° hacia dentro, ojos ámbar entornados |
| Estrellas en los Ojos | Estrellas amarillas de 0,42 en lugar del ámbar, contorno #1E1A1A |
| Dormilón | Arcos claros #E8E2DA hacia abajo de 0,34; boca pequeña |

## 6 · Sombreros (§6.3)

| Accesorio de cabeza | Comportamiento |
|---|---|
| Diadema de Sudor, Corona de Cartón, Flor de Playa, Antenas de Limpiapipas, Hélice de Gorro | Por encima |
| Orejeras | Por encima (las copas se apoyan sobre la melena, a 5,0) |
| Gorro con Pompón, Gorra de Visera, Gorro de Baño, Casco Vikingo de Fieltro, Casco de Burbuja | Aplasta |
| Sombrero de Paja | Aplasta (el ala pasa por encima de la melena) |
| Tres picos del pirata (CJ-01, US-70) | Aplasta; en partido, variante estrecha del tres picos (§6.4) |
| Cascos de Balón (del panda) | Por encima; las copas desplazan la melena del medio (la capa media se oculta) |
| Gafas de Bucear (rostro) | Compatible (la goma pasa por encima de la melena) |

## 7 · Utilería

Ninguna.

## 8 · Personalidad

1. «La manada no deja a nadie en el suelo.»
2. «Pongo cara de malo, pero el primero que te levanta soy yo.»
3. «Un aullido por cada gol… y otro por cada pase bonito.»

## 9 · Animaciones firma

| Ranura | Nombre [PROP] | Duración | De la lámina | Intención |
|---|---|---|---|---|
| Celebración | Aullido | 3,0 s | REF-23, pose 6 | Manopla a la boca, echa la cabeza atrás y aúlla; la cola se agita. El sonido solo en la celebración |
| Gesto | Mano al Pecho | 1,0 s | REF-23, pose 4 (recortada) | Manopla al pecho e inclinación corta de cabeza: «a tus órdenes» |
| Pose | Guardia Baja | 2,0 s | REF-23, pose 3 | Agachado, brazos abiertos, mirada al frente con el ceño |
| Victoria | Reverencia de Manada | 3,0 s | REF-23, pose 4 | Ojos cerrados, manopla al pecho y el otro brazo ofrece el camino al equipo (no confundir con «Reverencia» del catálogo) |
| Derrota | Sacudir la Melena | 3,0 s | REF-23, pose 5 | Sacude la cabeza como un perro mojado, puños apretados, y sonríe: «la próxima» |

Movimiento secundario (solo cliente): cola (3 huesos) y orejas. La melena va rígida (no admite huesos extra).

## 10 · Colección sugerida

Los del Estante (sin precio). Su variante VR-02 «Colmillo de Hielo» va en su propia ficha.

## 11 · Siluetas (QA-53)

La melena en punta a los lados de la cabeza y la cola tupida hacia abajo lo separan del gato (cabeza lisa, cola fina en «?»)
en negro sobre blanco. Orejas más bajas y abiertas que las del gato.

## 12 · Choques con la Biblia y el prompt

- **CH-05-1 (C-04)** · Rayo en la frente: riesgo de parecido (§6.12). Dos alternativas abajo.
- **CH-05-2** · Cola de REF-21 a ≈ 1,2 por detrás (§6.3: 1,0). Se baja 15° → 0,95.
- **CH-05-3** · Naranja de los ribetes frente al naranja de daltonismo de Tomate (§3.17): variante mostaza en partido.

## Revisión de parecidos (QA-57)

**Qué se comparó.** El rayo en la frente frente a la **cicatriz en forma de rayo del joven mago** de una saga literaria y
cinematográfica muy conocida, y frente a emblemas de superhéroes con rayo; lobos de videojuegos (el lobo piloto de una saga de
naves, lobos antropomórficos de juegos de lucha), el lobo feroz de los cuentos (dominio público) y mascotas deportivas.

**Qué se cambió.**
- El rayo desaparece de la frente.
- Sin chaqueta de cuero con calavera ni parche: la chaqueta es de punto con ribetes, en clave deportiva.
- La huella de la solapa se cambia por un **colmillo bordado** (evita repetir la huella del gato y de logotipos).

**Dos alternativas concretas para el rayo:**
- A) **Zigzag cosido en la mejilla izquierda**: tres puntadas naranjas en zigzag de 0,35 × 0,15, horizontales, sobre la melena
  clara bajo el ojo (a 4,8, x = −0,6). Se lee como costura de remate, no como cicatriz ni rayo (recomendada; coincide con
  `Config.Molds.List.M05.mark = "zigzag_mejilla"`). En partido sigue igual (está en la cabeza).
- B) **Mechón claro en la frente**: una capa de melena #C9C2BC de 0,4 que cae sobre la costura central, a 5,7. Cambia la marca
  por un rasgo de silueta, sin dibujo.

La otra sugerencia del §6.12 (parche con forma de huella) se descarta: repite la huella de la bufanda del gato (M-04) y se
parece a logotipos de huellas. Si el propietario la prefiere, que sea la del gato la que cambie (M-04, alternativa B).

**Pendiente de revisión legal.** Confirmar que no queda ningún rayo en texturas, iconos ni tarjetas del lobo; el zigzag elegido
debe revisarse junto a la cicatriz citada. Firma: director-de-arte, 30-11-2026.

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = camiseta_x`: camiseta naranja con la «X» cosida bajo la chaqueta oscura (REF-21).
- **Gorguera** (REF-21…23): mechones **crema** (`muzzle`), suaves y hacia abajo en las mejillas; la melena de la nuca también cae
  hacia abajo. Antes eran púas grises hacia fuera y se leía como un erizo.
- **Cola** tupida colgando hacia abajo desde debajo de la etiqueta, con la punta clara (REF-21); ya no tapa el número.
- **C-17:** ribete, franja y zigzag naranjas `#F28C1E` (ΔE 2,6 frente al naranja de daltonismo) → mostaza apagada `#C9A24A` en
  partido (`matchColors.trim`, `stripe` y `markColor`; el zigzag de la mejilla ya no se pinta fijo en naranja).
