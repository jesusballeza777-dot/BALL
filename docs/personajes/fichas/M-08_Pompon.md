# Ficha M-08 · Pingüino «Pompón» [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cuerpo completo**: malla propia de cuello a pies sobre el mismo esqueleto R15 y con la misma hitbox |
| Referencias | REF-29 (giro), REF-30 (despiece), REF-31 (poses) |
| Datos actuales | `Config.Molds.List.M08` (la firma `deslizar` no sale de las láminas: ver §11 y §13) |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 5 (la más arriesgada; si no alcanza la paridad de animación QA-58, se aplaza y no bloquea a nadie) |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros en x = ±1,35 a 3,45; brazo 2,2; manoplas de 0,9 en x = ±1,35, y = 1,4.
> **Frontal** = 2,2 × 2,0 = 4,4 st². **Anchura del molde** sin los brazos. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].
> Hitbox (cápsula 2,6 × 5,6, esfera de cabeza, esferas de manoplas) **idéntica** a la del M-00.

## 1 · Qué dicen las láminas

- **REF-29 (giro):** cuerpo de huevo de punto negro sin cuello visible; máscara facial crema en forma de corazón con costura central;
  ojos negros brillantes; pico amarillo anaranjado; mejillas rosas de tres puntadas; peto crudo cosido bajo la bufanda; aletas
  cortas negras con costura cruda; patas amarillas grandes; gorro azul de canalé con vuelta y pompón; bufanda azul con flecos que
  cuelga por delante (vista frontal) y por el hombro (espalda). Etiqueta cruda con el «7» en la espalda, en su sitio canónico.
- **REF-30 (despiece):** gorro, máscara, laterales de la cabeza, cuerpo delantero y trasero, peto, mangas, aletas, patas con suela,
  bufanda, ojos, pico, mejillas; carretes crudo, azul, amarillo y negro.
- **REF-31 (poses):** reposo; andar balanceado; risa agachado con las aletas abiertas; rascarse el gorro (el pompón bota); risita
  tapándose el pico; caída de culete. **No hay** «deslizarse de barriga», aunque lo diga el índice (choque B-4).

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | Esfera 2,1 | y 3,9–6,0 | Molde |
| Máscara facial | Corazón de 1,6 × 1,3, relieve 0,03 | Cara, de 4,3 a 5,6 | Molde (lienzo) |
| Pico | 0,55 × 0,35, sobresale 0,35 de la cara; dos mallas (cerrado y abierto 0,15) | Centro y 4,75 | Molde |
| Cuerpo de huevo | Ancho máximo **2,6** (igual que la cápsula) a y 2,2; fondo 2,0; de 0,45 a 4,1 | Envuelve torso y muslos | Molde |
| Peto (frontal) | 2,2 × 2,0, esquinas redondeadas de 0,35 (4,29 st² = 97,5 % del frontal del M-00) | y 1,9–3,9 | Molde (zona reservada: MeshPart propia) |
| Aletas | Brazo de **2,2** (canon) aplanado a 0,3 de grosor; la punta es la manopla | Hombros x = ±1,35 | Molde |
| Punta de aleta = manopla | Elipsoide 0,9 × 0,9 × 0,5 alrededor de la esfera de 0,9 | y 1,4 | Molde (zona reservada: MeshPart propia) |
| Patas | Óvalo 0,65 × 1,0 × 0,35; dedos insinuados con costura | Pies | Molde |
| Cola | Lengüeta de 0,45 × 0,3, sobresale **0,4** | y 0,9, espalda | Molde |
| Gorro de canalé | Copa sobre la cabeza +0,25; vuelta de 0,35; pompón de 0,65 | Cabeza; arriba del pompón a 6,9 | Accesorio `cabeza` |
| Bufanda | Vuelta al cuello de 0,35 de alto; caída de 0,45 × 1,0 con flecos de 0,2 | Cuello, y 3,85–4,2 | Accesorio `cuello` |

Las piernas del esqueleto (1,9) siguen ahí: los muslos quedan dentro del huevo y solo asoman las patas; al correr, la parte baja del
huevo se deforma con los muslos (pesos repartidos entre `LowerTorso` y `UpperLeg`).

## 3 · Envolvente (§6.3)

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,9** | Pompón del gorro (sin gorro: 6,0) | Sí |
| Anchura ≤ 3,4 | **2,6** | Cuerpo de huevo (bufanda 2,5; cabeza 2,1) | Sí |
| Cola ≤ 1,0 | **0,4** | Lengüeta | Sí |
| Apéndice plegado | — | No tiene | — |
| Accesorios en partido ≤ 0,3 | 0,25 (gorro sobre la cabeza); pompón 0,65 por encima | El pompón sube más de 0,3 | **No**: en partido el pompón baja a 0,3 (ver §6) |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Cuerpo y cabeza | `#1E1C22` | Punto grueso | `Config` `#1E1E26`: vale |
| Máscara y peto (fuera del partido) | `#EADBC0` | Punto grueso | `Config` `#F4F1EA` es demasiado blanco: **corregir** |
| Costuras | `#E8DCC0` (crudo) | Hilo | |
| Pico | `#F2A62A` | Fieltro | |
| Patas | `#E8A824` | Punto grueso | `Config` `#F2A33A`: vale |
| Mejillas | `#E88A80` | Bordado | |
| Ojos | `#14141A` con brillo `#FFFFFF` | Botón de vinilo | |
| Gorro y bufanda | `#1F5FB8` con costura crudo | Punto de canalé | Ver §13, B-3 (azul junto al color Cielo) |
| Pompón | `#2A6CC8` | Punto grueso | |

## 5 · Despiece: Molde, Cuerpo y Accesorio

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Cabeza, máscara, pico, mejillas, cuerpo de huevo, aletas, patas, cola | Molde (cuerpo completo) | `molde` | No |
| Peto (frontal) y puntas de aleta (manoplas) | Molde, zonas reservadas | `molde` | No |
| Gorro de canalé con pompón | Accesorio | `cabeza` | Sí. Propuesta: variante de color del «Gorro con Pompón» del catálogo (misma malla, menos presupuesto) |
| Bufanda de canalé | Accesorio | `cuello` | Sí |

**Compatibilidad del cuerpo completo (§6.2):** la ranura `cuerpo` y la `patron` son **incompatibles** (el punto negro es el
pingüino); el Vestidor dice «El pingüino ya lleva su propio abrigo». Accesorios: `cabeza` y `cuello` compatibles; `munecas`
compatibles marcados (la muñequera se ajusta a la aleta); `espalda` solo los marcados (el anclaje de espalda del pingüino está en
z = +1,0, no en +0,7); `cintura` incompatibles al principio (el huevo mide 2,6 en la cintura).

## 6 · Versión de partido

| Pieza | % del frontal tapado | Qué cambia |
|---|---|---|
| Peto | 0 % (es el frontal) | Color y patrón del equipo; costura cruda como relieve |
| Bufanda: vuelta al cuello | **2,5 %** (0,05 × 2,2) | La vuelta sube a 3,85–4,2 |
| Bufanda: caída con flecos | **0 %** | Versión corta: la caída pasa al hombro izquierdo, por el flanco (no tapa el número) |
| **Total** | **2,5 %** | Fuera del partido la caída delantera tapa un 11 % (no se usa en partido) |

- Manoplas = puntas de aleta con el color del equipo; el resto de la aleta sigue negro. Brazalete: banda de 0,3 en la aleta
  izquierda, a 3,25.
- Gorro: en partido el pompón baja a 0,3 por encima de la copa (variante estrecha) y bota solo en el cliente.
- Número: en la etiqueta canónica de la espalda (0,9 × 1,1 a 2,95); el huevo no la tapa. Accesorios en partido: 2.

## 7 · Lienzo de rostro

- Lienzo = la máscara crema. Ojos: centros en x = ±0,45, y = 5,0; base 0,30. Cejas a 5,30. El pico hace de boca.
- Las bocas de las 15 expresiones se traducen a **pico**: cerrado (Sonrisa Cosida, Pícaro), abierto (Sorpresa «O», Lengua Fuera:
  lengua de fieltro asomando, Cara de Monstruo: dos colmillos pintados en el borde), con hilo (Bigote de Hilo sobre el pico).
  El cambio de pico es un intercambio de malla sin hueso, sincronizado con la expresión.
- Tinta del molde: `#14141A`. Las mejillas rosas son fijas.
- Reacciones automáticas: **Espiral** (espirales en los ojos, pico cerrado), **Sorpresa «O»** (ojos redondos de 0,4, pico
  abierto), **Ceño de Capitán** (cejas en V), **Estrellas** (estrellas `#FFC23C`, pico abierto), **Dormilón** (ojos en arco,
  burbuja de tela desde el pico).

## 8 · Sombreros

Sin orejas: todos **Por encima**, ajustados a la cabeza de 2,1. El gorro propio se sustituye al equipar otro sombrero.

## 9 · Utilería

No tiene.

## 10 · Personalidad

1. «Pompón resbala mucho, pero se levanta siempre con estilo.»
2. «Le encanta el frío y siempre comparte su bufanda.»
3. «Cuando algo le hace gracia, se ríe tapándose el pico.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `celebracion` | «Pompón loco» | 3,0 s | REF-31, poses 3 y 4 | Se agacha riéndose con las aletas abiertas, se rasca el gorro y el pompón bota tres veces |
| `gesto` | «Risita» | 1,0 s | REF-31, pose 5 | Se tapa el pico con la aleta y se le escapa la risa (solo torso) |
| `derrota` | «Culete al suelo» | 3,0 s | REF-31, pose 6 | Se cae sentado, se sacude la nieve de las patas y aplaude al rival |

Relación con las animaciones compartidas: pose 1 → A-01; pose 2 → A-02 Andar con balanceo lateral extra solo visual; pose 6 →
A-27 Aterrizaje duro (referencia de actuación). Paridad A-01…A-40: QA-58.

## 12 · Colección sugerida

**Invierno de Lana** (de temporada: solo en la temporada de invierno, nunca en un pase de verano, §6.15).

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | En REF-29 las aletas son cortas (acaban a media barriga); el canon fija brazo de 2,2 y manopla de 0,9 | Biblia | Aletas de 2,2, aplanadas, con la punta de 0,9 como manopla. Más largas que en la lámina, pero se leen como aletas por el grosor y la forma |
| B-2 | El peto de la lámina es un óvalo (≈ 2,7 st², 61 % del frontal del M-00): menos color de equipo | Biblia (legibilidad, US-64) | Peto de 2,2 × 2,0 con esquinas redondeadas (97,5 %) |
| B-3 | Gorro y bufanda azules `#1F5FB8` muy cerca del azul de daltonismo de Cielo `#2D5FD3` | Biblia (QA-48) | Medir con el script de legibilidad; si confunde, en partido pasan a azul marino `#1E2F5C` (fuera del partido, el azul de la lámina) |
| B-4 | El índice y `Config` hablan de «deslizarse de barriga» y no está en REF-31 | Lámina | Firmas de §11. Si el propietario quiere el deslizamiento, va como `entrada` (2,0 s), sin lámina que la respalde |
| B-5 | Pico abierto/cerrado sin hueso propio (solo se permiten huesos extra para orejas, cola y alas) | Biblia | Intercambio de malla con la expresión |

## 14 · Lámina que falta

Ninguna: hay giro, despiece y poses.

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Pingu, Tux, los pingüinos de Club Penguin, Pororo, *Happy Feet*, Chilly Willy y los pingüinos de juguete de
punto genéricos.

**Qué se cambió.** Nada de gafas de aviador (Pororo) ni pajarita; el gorro es de canalé con costura de hilván crudo y la máscara es
un corazón con costura central: rasgos propios del mundo de trapo. En partido el peto toma el color del equipo.

**Riesgo restante: bajo.** No hace falta cambiar ningún rasgo; si la revisión legal lo pide, las dos alternativas son:
A) gorro de orejeras con borla en vez de pompón; B) bufanda de rayas crudo y azul en vez de lisa.

**Pendiente de la revisión legal del estudio.** Nombre «Pompón» (también es el nombre del gorro del catálogo «Gorro con Pompón»:
conviene que el personaje no se confunda con el artículo en la tienda y en las búsquedas).

Firmado: director-de-arte, 30-11-2026 (borrador).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = babero`: peto crudo de esquinas redondeadas sobre el cuerpo negro.
- **C-17 (B-3 resuelto):** gorro y bufanda `#2F6FD0` (ΔE 14,7 frente al azul de daltonismo) → azul marino `#1E2F5C` en partido
  (`matchAcc`); pico y patas `#F2A33A` (ΔE 13,3 frente al naranja de daltonismo) → mostaza apagada `#C9A24A` en partido.
- Pompón del gorro en partido más pequeño (r 0,15) y pegado: sobresale 0,29 (≤ 0,3).
