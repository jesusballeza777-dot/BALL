# Jugabilidad · Peligros de estadio y cañones que cambian de sitio (U-16)

Petición del propietario (1-dic-2026): «Todos los cañones me gustaría que aparecieran en diferentes lugares, no nada más
en las esquinas, y que se agreguen 2 o 3 cosas diferentes… que haya estadios donde aparezcan cañones, que en otro
aparezcan los relámpagos, que en el que es de playa aparezca de repente una tormenta de agua que empuja a todos, como
una tipo ola, que aparezcan tiburones… muy estructurado… sin que sea tanto de golpe… pero que sea competitiva.»

Contrato: `docs/estudio/PLAN_ESTUDIO.md` (tipos, reparto, estado `sim.hz` y eventos).

## 1. Estructura

Una **biblioteca de 6 tipos** de peligro (`Config.Arcade.StadiumHazards.Kinds`) y una **piel por estadio**
(`StadiumHazards.Skins`: nombre para el dibujo, texto del aviso y, si hace falta, sus propios valores). Cada estadio usa
**dos** tipos (`StadiumHazards.ByStadium`), elegidos por su tema. Así hay coherencia: lo que pasa en la Playa es «cosa del
mar», lo del Volcán «cosa del volcán», y la misma regla (simétrica, avisada, moderada) vale para todos.

| Capa | Dónde | Qué |
|---|---|---|
| Datos | `Config.Arcade.StadiumHazards` (`[U-16]`) | duraciones, avisos, radios, fuerzas, velocidades, cuántos, por estadio y por cancha (`{ Amplio, Gigante }`) |
| Reglas puras | `Logic/ArcadeRules.luau` (`hazard*`, `cannonSpotOk`, `cannonPick`) | sitios válidos, ola, fauna, rayos/meteoros, láser, puntería de cañones, empujón del balón |
| Pruebas | `tests/specs/u16_peligros.spec.luau` (25 pruebas) | reparto, D-40, simetría, áreas, cancha, valores por cancha |
| Motor (vista previa) | `preview/src/04f_peligros.js` | `sim.hz`, eventos `hazard*2`, `sim.hazardStart(kind)`, `sim.hazardBusy()`, bots que esquivan, cañones que cambian de sitio |
| Prueba jugando | `preview/tools/simtest.js` (bloque U-16) y pasada con Playwright | invariantes y medidas |

Enganches: una línea en `04b_arcade.js` (`if (this.hzStep) this.hzStep(dt);` al final de `arcadeStep`) y el archivo en
`scripts/build_preview.py` (después de `04e_director.js`). Los bots esquivan desde `04f` (envoltorio de `arcadeBots`, que es
lo último que fija su entrada antes de moverse); no hace falta tocar `04_bots.js`.

## 2. Reglas comunes (D-40)

- **Simétricos**: todas las piezas van en parejas espejo `(x, z) ↔ (−x, −z)` (`items[2k + 1]` es el espejo de `items[2k]`) o
  centradas (láser). Las bolsas reparten los dos peligros del estadio por igual.
- **Anunciados**: `StadiumHazards.Warning = 2,5 s` de aviso (fase `aviso`, ≥ `Stadiums.MinWarning`). Además, cada rayo o
  meteoro marca su sitio en el suelo 1,5–1,8 s antes de caer, y el cañón brilla 0,6 s antes de cada disparo.
- **Moderados**: tambaleo de 0,6 s (`StumbleDuration`) o aturdimiento de 0,6 s (rayo; la habilidad Rayo aturde 1 s) y un
  empujón; nunca derriban. Un mismo peligro no vuelve a tocar al mismo jugador antes de 1,5 s (`HitCooldown`) y tras un
  aturdimiento hay 2,5 s de inmunidad. Medido: nadie pasó más de 1,2 s seguidos tambaleándose o aturdido.
- **Neutrales con la portería**: nada nace, se mueve ni empuja dentro de un área (`hazardMaxX` = medio largo − fondo del
  área − 6). **El balón nunca recibe empuje hacia una portería**: solo de lado (z) o hacia arriba (`hazardBallKick`).
- **Nada con el balón parado**: si hay gol, falta, descanso o saque, el peligro se corta (fase `fin`): el círculo central
  queda libre en los saques.
- **De uno en uno**: `hazardBusy()` es cierto mientras uno avisa o actúa; `hazardStart` no lanza otro.
- **Donde se juega**: para que se noten (y no caigan en una esquina vacía), los rayos/meteoros «cercanos» apuntan a donde
  estará el balón al caer, el primer carril de la fauna y los cañones salen cerca de la x del balón.

## 3. Los seis peligros

### Ola (Playa: «Tormenta de agua»; Marino: «Corriente marina»)
- **Por qué ahí**: es lo que pidió el propietario para la playa; en el fondo marino es una corriente de burbujas.
- **Aviso**: 2,5 s de espuma en las dos bandas (las dos olas ya están en su sitio, `items[0..1]`).
- **Qué hace**: dos olas (pareja espejo) nacen en las dos bandas y avanzan hacia la línea media hasta romper en el centro
  (Amplio 14 studs de ancho a 26 studs/s, ~3,4 s; Gigante 18 a 30, ~4 s). A quien pillan lo arrastran hacia el centro
  (10 studs/s mientras le cubre, ~10 studs en total) y, al primer contacto con el frente, tambalea. El balón suelto se va
  con la ola (20 studs/s, de lado). Las áreas quedan fuera.
- **Cómo se contrarresta**: es más rápida que un sprint (no se huye): **se salta** justo cuando llega el frente (si estás en
  el aire, no tropiezas) o se espera en el área. Leer dónde deja el balón (en el centro) da ventaja al que lo prevé.

### Fauna (Playa: tiburones; Nieve: pingüinos; Marino: medusas; Selva: monos)
- **Por qué ahí**: la fauna de cada tema (el propietario pidió tiburones); cada piel cambia velocidad, vaivén y tamaño
  (pingüinos rápidos y rectos, medusas lentas y anchas, monos con mucho vaivén).
- **Aviso**: 2,5 s con las criaturas asomando en su banda de salida.
- **Qué hace**: 4 criaturas (2 parejas espejo) cruzan la cancha de banda a banda, ida y vuelta, por carriles fuera de las
  áreas y del círculo central, durante 12 s. Tocar una: tambaleo y empujón (12); el balón rebota y recibe un empujón de lado.
  Nadie queda atrapado: si una criatura te alcanza, te saca de su cuerpo.
- **Cómo se contrarresta**: van más despacio que correr (10–17 studs/s) y en carriles fijos: se esquivan rodeándolas.
  Usar el rebote para cambiar el balón de carril es una jugada.

### Rayos (Tejado: tormenta eléctrica; Volcán: tormenta volcánica; Selva: tormenta tropical)
- **Por qué ahí**: azotea de noche, volcán y selva tropical: los tres temas con tormenta.
- **Aviso**: 2,5 s de nubes y, después, cada rayo marca su círculo en el suelo 1,5 s antes de caer.
- **Qué hace**: 3 parejas (Amplio, radio 6) o 4 (Gigante, radio 7), una cada 0,9 s; dos de cada tres caen a ≤ 10 studs de
  donde estará el balón. Aturde 0,6 s a quien esté dentro (si lleva el balón, lo suelta); el balón da un salto (22) y un
  empujón de lado.
- **Cómo se contrarresta**: salir de la marca (1,5 s dan para 25 studs). El que lleva el balón tiene que cambiar de rumbo:
  ahí está lo competitivo.

### Meteoros (Nieve: bolas de nieve; Luna: meteoritos; Volcán: lluvia de lava)
- **Por qué ahí**: lo que «cae del cielo» en cada tema.
- **Aviso**: 2,5 s y luego la sombra de cada meteoro crece 1,8 s en el suelo (la altura `y` baja de 60 a 0).
- **Qué hace**: 3/4 parejas, una cada 0,8 s, como los rayos. Al caer: tambaleo y empujón radial (14) a quien esté dentro;
  el balón salta (20). Deja un charco/cráter de radio 5 durante 5–6 s que frena (55 % de la velocidad; lava y nieve 50 %,
  cráter lunar 65 %) y frena el balón que rueda.
- **Cómo se contrarresta**: salir de la sombra y rodear los charcos; los charcos cambian los caminos durante unos segundos.

### Cañones (Tejado: de fuelle; Luna: lanzacohetes; Disco: de confeti)
- **Por qué ahí**: cañones de fuelle en la azotea (como los de §3.23), lanzacohetes en la Luna, confeti en la discoteca.
- **Aviso**: 2,5 s con los dos cañones apareciendo en sitios nuevos de las bandas (pareja espejo, cerca de la x del balón);
  cada disparo se anuncia 0,6 s antes (el cañón brilla y gira hacia el juego).
- **Qué hace**: cada cañón dispara 3 balas (cada 1,8 s, 40 studs/s; lanzacohetes 34), girando como mucho 35° hacia el
  balón y siempre hacia dentro. La bala tambalea y empuja al primero que pilla y desaparece; al balón lo empuja de lado.
- **Cómo se contrarresta**: apartarse de la línea de tiro durante la carga (se ve hacia dónde mira el cañón).

### Láser (Disco)
- **Por qué ahí**: el láser de la pista de baile.
- **Aviso**: 2,5 s con el haz quieto y tenue.
- **Qué hace**: un haz (las dos mitades: simétrico) gira alrededor del centro a 0,45 rad/s (una vuelta cada 14 s) durante
  10 s. Llega hasta 6 studs de la banda y nunca a las áreas. Si te pilla en el suelo, tambaleo y un empujoncito en el
  sentido del giro; el balón da un saltito.
- **Cómo se contrarresta**: **se salta** (el haz está a 1,4 studs; el salto llega a 4). Cerca del centro va despacio:
  se le deja atrás andando en su sentido.

## 4. Cañones fijos que cambian de sitio

Los 4 cañones de U-09 (dos parejas espejo, `features.cannons`) empiezan en sus esquinas y, por turnos, **una pareja**
cambia a otro sitio de las bandas (`FieldFeatures.Cannons.Hop`): a 5–9 studs de la banda, entre el 22 % y el 88 % del medio
largo y siempre fuera de las áreas, a ≥ 30 studs del sitio viejo y lejos de setas, carretes, estructuras y del otro cañón.
El cambio reutiliza el aviso de las setas de U-12 (`U12.phase`/`U12.alpha`: marca en el sitio nuevo → se deshilacha →
reaparece) y deja en cada cañón `alpha`, `phase`, `solid` y `hopTo` para el dibujo. Mientras no está sólido no dispara y al
reaparecer espera su enfriamiento (no lanza a nadie por sorpresa). Su lanzamiento sigue igual: al campo contrario.
El turno lo da el director de ritmo (U-15/U-16) junto con el salto de las setas; sin director, su propio reloj
(primer cambio a los 10–16 s y luego cada 24–34 s).

## 5. Parámetros (Config.Arcade.StadiumHazards, todos `[U-16]`)

| Tipo | Duración | Cuántos | Radio / ancho | Fuerza | Otros |
|---|---|---|---|---|---|
| Común | aviso 2,5 s, despedida 0,8 s | uno a la vez | fuera de áreas (+6), 6 de la banda | `HitCooldown` 1,5 s | bots esquivan: Pelusa 30 %, Botón 50 %, Hilo 70 %, Aguja 85 % |
| Ola | hasta romper + 0,5 s | 2 olas | ancho 14 / 18 | arrastre 10, balón 20 | velocidad 26 / 30 (Marino 22 / 26), cresta 3 |
| Fauna | 12 s | 4 (2 parejas) | radio 3 (pingüinos 2,6, medusas 3,4) | empujón 12, balón 10 | velocidad 14 (tiburones 16, pingüinos 17, medusas 10, monos 15), vaivén 5, alto 4 |
| Rayos | ~4,3 / 5,2 s | 6 / 8 | radio 6 / 7 | aturde 0,6 s, balón 22 ↑ + 8 | marca 1,5 s, cada 0,9 s, 2/3 a ≤ 10 del balón previsto |
| Meteoros | ~8,4 / 9,2 s | 6 / 8 | radio 6 / 7; charco 5 | empujón 14, balón 20 ↑ + 10 | sombra 1,8 s, cada 0,8 s, charco 5–6 s al 50–65 % |
| Cañones | ~8–10 s | 2 cañones × 3 balas | bala 3 | empujón 14, balón 18 + 8 ↑ | carga 0,6 s, cada 1,8 s, 40 studs/s (cohetes 34), giro ≤ 35° |
| Láser | 10 s | 1 haz (2 mitades) | grosor 1,5, alto 1,4 | empujón 8, balón 14 ↑ | 0,45 rad/s, acaba a 6 de la banda |

Valores `a / b` = Amplio / Gigante.

## 6. Medidas (simtest, bloque U-16)

32 partidos de bots (8 estadios × 2 canchas × 2 semillas, niveles variados) con `opts.hazardsAuto` (un peligro cada
30–40 s, que es más a menudo de lo que los pondrá el director):

| Estadio | Peligros (veces) | Golpes a jugadores por peligro | Al balón por peligro | Goles nacidos de un peligro* | Tambaleo/aturdido (s por min de juego) | Racha máx. |
|---|---|---|---|---|---|---|
| Playa | Ola 15 · Fauna 14 | 1,2 | 1,6 | 0 + 2 de 10 | 1,0 | 1,2 s |
| Nieve | Meteoros 12 · Fauna 14 | 0,3 | 0,2 | 0 de 12 | 0,2 | 0,6 s |
| Tejado | Rayos 16 · Cañones 14 | 0,5 | 0,5 | 0 de 16 | 0,4 | 0,6 s |
| Luna | Meteoros 14 · Cañones 14 | 0,7 | 0,2 | 1 + 0 de 8 | 0,6 | 0,6 s |
| Volcán | Meteoros 16 · Rayos 16 | 0,2 | 0,6 | 1 + 0 de 13 | 0,1 | 0,6 s |
| Disco | Láser 15 · Cañones 15 | 2,4 | 0,3 | 0 de 8 | 1,9 | 0,6 s |
| Marino | Ola 14 · Fauna 15 | 1,4 | 1,4 | 1 + 1 de 12 | 1,2 | 0,6 s |
| Selva | Fauna 16 · Rayos 15 | 0,4 | 0,3 | 0 de 17 | 0,2 | 0,6 s |
| **Total** | **235** | **0,9** | **0,6** | **6 de 96 (6 %)** | **0,7** | **1,2 s** |

\* «balón + rival»: gol en los 5 s siguientes a que un peligro tocara el balón + gol en los 5 s siguientes a que un peligro
tocara a un jugador del equipo que encaja.

Por tipo (32 partidos más, golpes a jugadores / al balón por peligro; entre paréntesis, con los bots sin esquivar nada):
Ola 2,6 / 2,8 (5,8) · Láser 4,4 / 0,5 (6,0) · Cañones 1,2 / 0,2 (0,9) · Fauna 0,5 / 0,2 (0,8) · Meteoros 0,2 / 0,4 (0,5) ·
Rayos 0,1 / 0,7 (0,4). Los bots esquivan ≈ 1,3 veces por peligro. Cañones fijos: 3,7 cambios de sitio por partido con el
director dando el turno (11 con su propio reloj), 0 veces sin sitio.

Invariantes comprobados en cada fotograma: ninguna pieza dentro de un área ni fuera de la cancha, todas en parejas espejo,
láser y olas fuera de las áreas, cañones (fijos y del peligro) en espejo y fuera de las áreas, ningún peligro activo con el
balón parado, ningún NaN; por estadio, sus dos peligros salen y ninguno ajeno; nadie más de 3 s seguidos tambaleándose o
aturdido por peligros; un mismo peligro no toca más de 4 veces al mismo jugador.

Lectura: los peligros de toda la cancha (ola, láser) tocan a 1–2,5 jugadores por vez y mueven mucho el balón; los de
sitio (rayos, meteoros, cañones, fauna) tocan poco porque **se ven venir** y los bots los esquivan (≈ 1,3 esquivas por
peligro): obligan a cambiar de rumbo más que a caerse, que es lo que se buscaba («competitivo, sin que dificulte
muchísimo»). Menos del 10 % de los goles llega en los 5 s siguientes a un peligro, y casi siempre porque el equipo que
encaja acababa de tropezar, no porque el peligro empuje el balón a la portería (no puede: solo lo empuja de lado).

Pasada en el navegador (Playwright): cada peligro lanzado a mano (`sim.hazardStart(kind)`) en su estadio, de principio a
fin, sin errores de consola.

## 7. Integración pendiente (productor / director)

- `sim.hazardStart()` sin tipo saca el siguiente de la bolsa del estadio; `sim.hazardBusy()` dice si hay uno en marcha.
  El director (04e) ya añade el turno «Peligro» con su peso y no lanza otra dinámica mientras `hazardBusy()`.
- `opts.hazardsAuto` es solo para pruebas (simtest, autojugador).
- **Ojo**: `updateHazards` (03_sim_actions, peligros con hora fija del §3.23) guarda su reloj en `this.hz[índice]`, el mismo
  objeto que `sim.hz` del contrato. Conviven (claves numéricas suyas, con nombre las nuestras) y `04f` lo tolera, pero
  sería más limpio renombrar el suyo (p. ej. `this.hzClock`).
- Roblox: las reglas puras están listas en `ArcadeRules` (probadas); falta el sistema de servidor que las use (los
  estadios del modo arcade siguen fuera de la rotación, `enabled = false`).
