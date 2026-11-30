# U-12 · Autojugador: un Blandito que juega para auditar las canchas grandes y los obstáculos vivos

Prompt 24 · qa-rendimiento · 30-nov-2026 · petición del propietario U-12: «genera un personaje para que al jugar vea si
realmente se mantienen esos obstáculos, esa dinámica se mantiene… Toda esta parte genera una buena auditoría».

Base: commit `c6e8766` (U-12) más los cambios en curso de otros agentes en `05_render.js`, `05c_fx.js`, `05i_u09fx.js`,
`05k_balones.js` y `05n_u12fx.js` (la vista previa se regenera al empezar cada pasada). Datos completos:
`docs/personajes/informes/U12_autojugador.json`. Capturas: `docs/personajes/informes/img/U12_auto_*.png`.

## Veredicto

| Área | Estado | En una línea |
|---|---|---|
| Obstáculos vivos (simulación) | Verde | Derivan unos 200 studs/min, saltan entre 10 y 15 veces por minuto (cada salto mueve la pareja), siempre en espejo, nunca dentro de un área; mientras no son sólidos se atraviesan y al volver a ser sólidos rebotan. |
| Obstáculos vivos (lo que se ve) | Verde | En las 44.990 comprobaciones de mallas el desfase fue de 0,00 studs; ninguna malla no sólida se vio entera; en los 244 saltos la marca se vio en las dos setas de la pareja, 2,4 s antes de que se cosieran y a 1,9 studs como mucho del sitio donde salen. |
| Carretes | Verde, con aviso | Van de banda a banda y rebotan en las dos. Golpean a los jugadores hasta 12 veces por minuto (de 5 a 12 en 6 de los 7 partidos de la Amplio y la Gigante). |
| Movilidad del balón y reparto | Ámbar | El balón se mueve **menos** cuanto más grande es la cancha (2.845 → 2.400 → 2.100–2.500 studs/min) y hay **muchos menos tiros y goles**. Nadie se amontona: hay de media 0,4–0,6 jugadores a menos de 12 studs del balón. |
| El humano | Verde, con aviso | Llega al balón y ningún obstáculo lo atrapa (0 veces); la cámara deja el balón en pantalla entre el 98 y el 100 % del tiempo. En la Gigante toca poco el balón (2,5–2,9 toques/min, sin contar el partido del fallo del probador) y tarda de 6 a 10 s de media en llegar. |
| Rendimiento (QA-51, bloqueante) | **Rojo** | En el móvil se dibujan entre 210.000 y 262.000 triángulos (el público pone 163.000–215.000) y se hacen 446–467 llamadas de dibujo. Los presupuestos son unos 130.000 triángulos y menos de 250 llamadas. |
| Consola | Verde | 0 errores y 0 avisos en las 3 pasadas (sin contar los avisos del controlador GL de SwiftShader). |

## Cómo se ejecuta

```bash
python3 scripts/build_preview.py          # lo hace el propio script salvo con NO_BUILD=1
node preview/tools/autojugador.js         # pasada completa: 30–40 min con SwiftShader; sale con 1 si algo falla
# Sin red: THREE_JS=/ruta/three.min.js node preview/tools/autojugador.js
# Solo rendimiento:  PARTIDOS=ninguno ESCALA2=0 REFERENCIA=0 node preview/tools/autojugador.js
# Un partido:        PARTIDOS=Gigante:Nieve ESCALA2=0 REFERENCIA=0 RENDIMIENTO=0 node preview/tools/autojugador.js
```

Variables: `PARTIDOS`, `ESCALA2`, `MITAD` (60), `VELOCIDAD` (4), `PUBLICO` (0), `RENDIMIENTO`, `MOVIL`, `REFERENCIA`,
`SEMILLAS`, `NO_BUILD`, `THREE_JS`, `SALIDA` y `DATOS`. Están descritas en la cabecera del script. No forma parte de
`./scripts/build.sh` porque necesita Chromium y tarda mucho; es una pasada de QA que se lanza a mano antes de publicar
cambios en U-12, en la cámara o en el arte de la cancha.

### Qué hace el personaje

- **Juega como una persona.** Elige cancha, estadio (Playa, Volcán, Selva, Nieve y Discoteca) y posición (Delantero, con las 4
  habilidades) en las preferencias. Pulsa **Jugar** y **Listo**, rechaza la propuesta del descanso con su botón, sube la
  velocidad con el botón **×4** de la barra y juega con el teclado real (`Input.dispatchKeyEvent`): W A S D según hacia
  dónde mira la cámara, Shift para esprintar, Espacio para el tiro cargado o la patada, E para el pase o el «¡Pásamela!»,
  F para el placaje, V para levantarse y Q, Z, X y C para las habilidades. Su cerebro lee `window.__tb` para decidir,
  pero nunca llama a la lógica del juego.
- **Cómo decide.** Con el balón, conduce hacia la portería, chuta a menos de 85 studs y pasa si le presionan o si el
  balón se va a quemar. Sin el balón, lo persigue si es de los dos más cercanos de su equipo; si no, se abre en ataque.
  Rodea los obstáculos sólidos que tiene delante. Además, como probador, cuando el balón está lejos cruza las setas que
  se están deshilando para comprobar que no chocan.
- **Un medidor de solo lectura** se engancha a `sim.step` (cada 1/60 s) y a `view.frame` (cada fotograma). Comprueba
  los espejos, las áreas, las bandas, que la marca aparece antes de que la seta reaparezca y en su sitio, que los
  obstáculos no sólidos se atraviesan, que nada queda dentro de un obstáculo sólido, que los carretes van de banda a
  banda, que las mallas de `view.u9.bumpers`, `view.u9.pads`, `view.u12.spools` y de los postes están donde está el
  obstáculo y que se encogen o se ocultan cuando no es sólido. También comprueba la cámara (si el balón y el humano
  quedan dentro de la pantalla al proyectarlos) y lee `renderer.info`.
- **En el móvil** (Pixel 5 emulado, con toque) juega 30 s con el **joystick flotante** y el botón de tiro, con toques
  reales (`Input.dispatchTouchEvent`), y comprueba que el Blandito va hacia donde apunta el dedo.
- **Como referencia**, juega partidos de bots contra bots sin navegador (`preview/_sim.js`) en la escala 2 (U-09), la 3
  (Amplio) y la 4 (Gigante).

## Tabla de medidas

### Partidos jugados por el autojugador (mitades de 60 s, ×4)

| Cancha | Estadio | Min. en juego | Marcador | Balón (studs/min) | Posesiones/min | Compañero más cercano (studs) | Jugadores a < 12 del balón | Toques del humano | Llega al balón (media / mediana, s) | Persecuciones ganadas | Rebotes del humano (seta / carrete) | Balón en pantalla (%) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Amplio | Playa | 2 | 0-1 | 2398 | 5.5 | 49 | 0.51 | 3 (1.5/min) | 1.4 / 0.7 | 3/10 | 3 / 0 | 100 |
| Amplio | Volcán | 2.7 | 1-0 | 2417 | 6.3 | 50.8 | 0.59 | 11 (4.1/min) | 3 / 2.7 | 10/32 | 8 / 4 | 99.5 |
| Amplio | Selva | 2 | 0-1 | 2342 | 5.5 | 56.3 | 0.40 | 3 (1.5/min) | 3.7 / 4.7 | 3/16 | 0 / 4 | 100 |
| Gigante | Playa | 2.8 | 0-1 | 2076 | 5.8 | 66.4 | 0.53 | 7 (2.5/min) | 6.2 / 2.8 | 6/15 | 1 / 0 | 99.5 |
| Gigante | Nieve | 2 | 2-0 | 2117 | 5.0 | 63.3 | 0.48 | 2 (1/min) | 19.4 / 31.6 | 2/12 | 7 / 0 | 99.3 |
| Gigante (repetido) | Nieve | 3 | 0-0 | 2117 | 6.3 | 74.8 | 0.37 | 8 (2.7/min) | 9.6 / 3.9 | 7/14 | 3 / 3 | 99.6 |
| Gigante | Discoteca | 2.8 | 0-1 | 2531 | 5.1 | 69.4 | 0.44 | 8 (2.9/min) | 8.9 / 9.6 | 8/17 | 0 / 3 | 98.8 |
| Escala 2 (U-09) | Playa | 2.6 | 2-3 | 2845 | 12.5 | 36.2 | 0.72 | 11 (4.2/min) | 1.8 / 1.4 | 11/38 | 12 / 1 | 98.2 |

«Persecuciones ganadas» cuenta las veces que el balón queda suelto o lo gana el rival y el humano lo toca antes que nadie
de su equipo, sobre el total de esas veces. La primera vez en Nieve el probador iba a por setas que todavía eran sólidas
y rebotó 7 veces; es un fallo del autojugador, ya corregido, y por eso se repitió el partido.

### Obstáculos vivos y su dibujo

| Cancha | Estadio | Deriva de cada seta (studs/min) | Saltos de pareja | Marca vista / saltos | Antelación de la marca (s) | Marca ↔ sitio real, máx. (studs) | Ancla sin deriva ↔ sitio real, media / máx. | Placas movidas (desplazamiento mínimo) | Pasos a través (jugador o balón, sin rebote) | Rebotes en setas ya movidas | Algo dentro de un obstáculo sólido | Empujones (`overlapBad`) | Carrete: recorrido / tope, giros | Carrete: golpes al balón / a jugadores | Desfase máx. de malla (comprobaciones) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Amplio | Playa | 199.5 | 20 (10/min) | 20/20 | 2.4 | 1.7 | 8.8 / 15.3 | 14 (59.6) | 3 | 29 | 0 | 0 | 165.2/165.2, 4 | 2 / 1 | 0 (3870) |
| Amplio | Volcán | 198.3 | 26 (9.6/min) | 26/26 | 2.4 | 1.4 | 8.7 / 13.4 | 19 (35.4) | 0 | 33 | 0 | 0 | 165.2/165.2, 5 | 1 / 20 | 0 (4920) |
| Amplio | Selva | 197.9 | 19 (9.5/min) | 19/19 | 2.4 | 1.5 | 7.5 / 12.5 | 14 (19.8) | 1 | 9 | 0 | 0 | 165.2/165.2, 4 | 0 / 18 | 0 (3870) |
| Gigante | Playa | 202.9 | 40 (14.5/min) | 40/40 | 2.4 | 1.6 | 10.2 / 13.4 | 20 (38.5) | 2 | 7 | 0 | 0 | 229.2/229.2, 4 | 1 / 21 | 0 (7000) |
| Gigante | Nieve | 201.4 | 30 (15/min) | 30/30 | 2.4 | 1.4 | 9.8 / 15.0 | 15 (29.4) | 1 | 24 | 0 | 0 | 229.2/229.2, 3 | 2 / 11 | 0 (5600) |
| Gigante (rep.) | Nieve | 202.0 | 43 (14.3/min) | 43/43 | 2.4 | 1.9 | 8.7 / 12.3 | 21 (44.0) | 0 | 18 | 0 | 1 | 229.2/229.2, 4 | 5 / 23 | 0 (7420) |
| Gigante | Discoteca | 200.1 | 38 (13.8/min) | 38/38 | 2.4 | 1.9 | 8.2 / 14.4 | 20 (51.1) | 0 | 6 | 0 | 0 | 229.2/229.2, 4 | 3 / 33 | 0 (7000) |
| Escala 2 | Playa | 191.7 | 28 (10.6/min) | 28/28 | 2.4 | 1.4 | 8.2 / 11.7 | 22 (**7.4**) | 4 | 38 | 0 | **10** | 101.2/101.2, 8 | 7 / 19 | 0 (5310) |

Comprobaciones que dieron siempre bien y no tienen columna:

- Las parejas estuvieron en espejo exacto en todos los pasos de simulación.
- Ningún obstáculo entró en un área ni se pegó a la banda.
- Ningún sitio nuevo se eligió encima de un jugador (se exige una distancia de `clearPlayer` + r).
- No hubo ningún «sin sitio» (`blockedHops`).
- Ningún rebote vino de un obstáculo no sólido.
- Las setas ausentes no se vieron y las que se deshilachaban o se cosían se dibujaron como mucho a la altura de su
  visibilidad (`alpha`).
- El humano no quedó atrapado ni una vez (empujando contra un obstáculo durante más de 2 s sin avanzar).

### Referencia: bots contra bots sin navegador (6 partidos por cancha, mitades de 60 s)

| Cancha | Balón (studs/min) | Posesiones/min | Compañero más cercano | A < 12 del balón | Goles por partido | Saltos | Placas | Golpes de carrete | Empujones |
|---|---|---|---|---|---|---|---|---|---|
| U-09 (escala 2, 224 × 128) | 2856 | 10.0 | 36.5 | 0.71 | 3.3 | 24.3 | 16.5 | 6.2 | 1.8 |
| Amplio (escala 3, 336 × 192) | 2562 | 6.2 | 52.9 | 0.50 | 1.5 | 23.3 | 16.5 | 2.0 | 0.8 |
| Gigante (escala 4, 448 × 256) | 2254 | 5.2 | 70.8 | 0.50 | 0.7 | 34.3 | 17.2 | 1.8 | 0.5 |

Más medidas con bots (16 a 24 partidos por variante, en `scratchpad`, sin tocar el juego): **tiros por minuto** 15,1
(escala 2), 5,7–6,4 (Amplio) y 2,4–2,6 (Gigante). El **balón suelto sin nadie a menos de 20 studs** está así el 37 %
del tiempo en la escala 2, el 48 % en la Amplio y el 52 % en la Gigante. Cada jugador de campo da 5,5, 3,8 y 3,3
**toques por minuto**, y tarda de media 2,9, 4,7 y 5,1 s en **llegar a un balón disputado** (las tres cifras, en el
orden escala 2, Amplio y Gigante).

### Rendimiento (`renderer.info`, Playa, en pleno partido, 6 s)

| Dispositivo | Cancha | Lienzo | Modo ligero | FPS (SwiftShader) | Triángulos por fotograma | … de ellos, público | … jugadores | Llamadas de dibujo | Mallas visibles (jugadores / resto / piel) | Memoria JS (MB) |
|---|---|---|---|---|---|---|---|---|---|---|
| Escritorio | Amplio | 1280×720 (×1) | no | 1.6 | 249.041 | 163.000 | 73.330 | 760 | 581 / 455 / 60 | 38 |
| Escritorio | Gigante | 1280×720 (×1) | no | 1.7 | 311.886 | 214.768 | 78.898 | 818 | 618 / 516 / 60 | 28 |
| Móvil (Pixel 5) | Amplio | 491×908 (×1,25) | sí | 3.3 | 210.620 | 163.000 | 49.990 | 446 | 387 / 454 / 60 | 36 |
| Móvil (Pixel 5) | Gigante | 491×908 (×1,25) | sí | 1.9 | 262.174 | 214.768 | 46.758 | 467 | 402 / 518 / 60 | 38 |

- El público son 1.694 espectadores en la Amplio y 2.232 en la Gigante. Cada uno lleva 96 triángulos: cuerpo 24, cabeza
  56 y dos brazos de 8. Se dibuja en 4 llamadas, pero se lleva el 77–80 % de los triángulos.
- Las llamadas de dibujo salen sobre todo de **las figuras** (387–618 mallas para 8 jugadores, entre 48 y 77 cada una) y
  del **resto de la escena** (454–518).
- **Los FPS no son válidos aquí.** SwiftShader dibuja con la CPU, a 1–3 FPS, y el tiempo se va esperando a la GPU
  emulada (el perfil de CPU de la página da un 95 % en «(program)»). Solo sirven para comparar entre sí. Los 30 FPS de
  QA-51 hay que medirlos en un móvil real (ver más abajo).
- Joystick táctil (repetido con la corrección): el Blandito fue hacia donde apuntaba el dedo el 87 % de las veces en la
  Amplio y el 97 % en la Gigante (en tramos con la dirección fija).

## Fallos encontrados

### F-1 · QA-51 (bloqueante): triángulos y llamadas de dibujo en el móvil

**Reproducir:** `PARTIDOS=ninguno ESCALA2=0 REFERENCIA=0 node preview/tools/autojugador.js`. A mano: abrir la vista
previa con un Pixel 5 emulado, jugar en la Gigante y escribir en la consola
`__tb.view.renderer.info.render`, que da unos 262.000 triángulos y unas 467 llamadas.

**Causas:**

- El público crece con el perímetro de la cancha (`buildCrowd`, separación fija de 2,8 studs), tampoco se recorta en el
  modo ligero y lleva 96 triángulos por espectador.
- Las figuras no fusionan sus piezas.
- El decorado no está agrupado.

### F-2 · Blanditos dentro de una seta sólida al recolocarse (y al aterrizar)

**Reproducir:** en la vista previa, `C.Field.PlaySizes.Amplio.scale = 2` antes de jugar (o `ESCALA2=1` en el
autojugador). En la escala 2, el simulador tuvo que apartar a 10 Blanditos en un solo partido (`sim.u12Stats.overlapBad`).
Para ver el desglose con bots (12 partidos por cancha) se instrumentó `overlapBad`. De los 34 empujones en la escala 2,
**solo 8 llegaron al coserse una seta**. 20 se dieron con el juego parado (Saque 11, Descanso 5, Gol 2 y Final 2): las
setas siguen derivando mientras los jugadores se recolocan, y el sitio del saque queda dentro de una seta. Los 6
restantes, al aterrizar de un cañón. En la Amplio pasa 0,7 veces por partido y en la Gigante 0,1. No hace daño (se
aparta al jugador sin derribarlo), pero se ve un salto.

**Dónde:** `preview/src/04d_u12.js` (`u12Step`: la deriva y el empujón no miran `this.playing`) y la recolocación del
saque en `02_sim.js`.

### F-3 · Placas de turbo que «cambian de sitio» casi sin moverse

En la escala 2 una placa saltó solo **7,4 studs**, y en la Amplio, 19,8. `U12.pick` evita las otras placas
(`clearOther`), pero no exige alejarse del sitio anterior.

**Reproducir:** pasada `ESCALA2=1` y mirar `placaDesplazMin` en el JSON.

### F-4 (aviso de diversión) · En la Gigante casi no hay tiros

Con bots, en la Gigante hay **2,4–2,6 tiros por minuto**, frente a 15,1 en la escala 2, y 0,7 goles por partido de
2 × 60 s. Los partidos del autojugador en la Gigante acabaron 0-1, 2-0, 0-1 y 0-0 (este último tras el gol de oro).

El bot solo chuta a menos de **105 studs**, un número mágico en `04b_arcade.js` (`dGoal < 105`). Esa cifra no crece
con la cancha, así que, en una cancha de 448, el balón tiene que atravesar más de la mitad del campo antes de que nadie
chute.

### Corregido en el propio autojugador (no es del juego)

- La primera vez en Nieve, el humano tocó el balón solo 2 veces porque el probador iba a por setas en «Aviso», que
  todavía son sólidas. Ahora solo cruza las que se deshilachan o ya no están.
- El joystick salió al 35 % porque el autojugador soltaba el dedo del joystick al tirar (`touchEnd` con puntos). Ya está
  corregido.

### Verificado: la marca de aviso tiene que acompañar a la deriva

El ancla del salto (`o.hopTo`) queda de media a **8–10 studs** del sitio donde sale la seta de verdad, y como mucho a
**15,3 studs**, porque la seta sigue derivando. La versión de `05n_u12fx.js` que hay ahora dibuja la marca en el ancla
más la deriva, y queda a **1,9 studs como mucho**, que es lo que se mueve entre dos fotogramas. El autojugador lo
comprueba (`marcaSitio`). Si alguien vuelve a dibujarla en `o.hopTo`, fallará.

## Recomendaciones (con números)

Las cifras de 1 a 3 salen de variantes de Config probadas solo en memoria, con 16–24 partidos de bots por variante
(mitades de 60 s). Las tasas son por minuto y los goles, por partido.

1. **Repartir a los bots según la cancha** (`Config.Arcade.Spacing`, hoy igual en todas). Hoy la Gigante usa
   `chasers = 2`, `laneZ = 0.5`, `attackMix = 0.4` y `coverMix = 0.55`, que son fracciones de la cancha, así que los
   compañeros quedan a 72 studs. Con **`chasers = 3` solo en la Gigante** salen tiros/min 2,6 → **5,0** (+92 %), goles
   0,96 → **1,38** (+44 %) y compañero más cercano 72 → 50 studs. Y sigue sin haber montones: 0,48 jugadores a menos de
   12 studs y solo el 3 % del tiempo hay 4 o más a menos de 20 studs. Para que el apoyo no se aleje con la escala, otra
   opción es dividir `laneZ` y `attackMix` entre `PlayScale/2` y poner `coverMix = 1 − 0,45/(PlayScale/2)`: el compañero
   más cercano baja a 51 studs (Gigante) y 42 (Amplio). Sumado al punto 2, en la Amplio los goles pasan de 1,38 a 1,88.
2. **Velocidad en la Gigante**: `PlaySizes.Gigante.speedMult` de 1,25 a **1,4** (y de 1,12 a 1,22 en la Amplio).
   - Solo con eso, el balón recorre 2.317 → 2.421 studs/min y los tiros/min pasan de 2,4 a 3,1.
   - Si además se pone `BallFeel.groundDecel` de 11 a **8** y los saltos de las setas cada 8–12 s, salen 2.455
     studs/min, 3,7 tiros/min y 6,3 posesiones/min (hoy 5,4).

   Por sí solo da menos que el punto 1; juntos (sin cambiar los saltos), en la Gigante salen 3,8–4,3 tiros/min.
3. **Distancia de tiro de los bots en Config**: llevar el `105` de `04b_arcade.js` a `Config.Arcade.Bots.shootRange` y
   escalarlo con la cancha (por ejemplo `105 · PlayScale/3`, que da 140 en la Gigante). No se ha probado porque está en
   el código: queda pendiente de una decisión P-xx.
4. **Obstáculos**: añadir `LiveObstacles.Pads.minMove = 24` (studs desde el sitio anterior) para que el cambio de placa
   se note. Para F-2, **congelar la deriva con el juego parado**, o apartar las setas 14 + 4 studs
   (`RespectDistance` + margen) de los puestos del saque mientras dura la recolocación. Antes de coserse, si hay alguien
   a menos de `r + 1,3`, esperar 0,3 s (hasta 3 veces) en lugar de apartarlo.
5. **Carretes**: golpean a los jugadores de 5 a 12 veces por minuto en la Amplio y la Gigante (33 en un partido en
   Discoteca), y el humano se llevó 3–4 golpes por partido aunque los esquivaba. Hay dos cambios:
   - Que los bots rodeen los carretes igual que las setas.
   - Bajar `Spools.playerKnock` de 16 a **10**.

   Objetivo: como mucho 4 golpes a jugadores por minuto, sin bajar de los 1–5 golpes al balón por partido de ahora.
6. **Marca de aviso más visible en la Gigante**: el anillo mide 2·r + 2 = 8,4 studs y está a ras de suelo, así que a
   60–100 studs casi no se ve (ver `U12_auto_Gigante_Playa_aviso.png`). Propuesta: una hebra vertical de **6 studs** que
   suba desde la marca durante los 1,2 s del aviso.
7. **Rendimiento (QA-51)**:
   - **Público**: fijar el número de espectadores en unos **1.150**, los de la escala 2, con
     `gap = 2,8 · PlayScale/2`. Además, bajar cada uno a unos **36 triángulos**: cabeza `SphereGeometry(…, 5, 3)`, cuerpo
     de 5 lados sin tapas y brazos de un solo plano. Pasaría de 163.000–215.000 a unos **41.000** triángulos.
   - **Figuras**: fusionar las piezas por material, como mucho 8 mallas por Blandito, para bajar de 387–618 mallas a
     unas 64.
   - **Decorado fijo** (redes, pancartas, estructuras, líneas): agruparlo, de 454–518 mallas a menos de **100**.

   Con eso el móvil quedaría en unos 90.000–110.000 triángulos y menos de 250 llamadas.
8. **Cámara en vertical**: en el Pixel 5 el cielo ocupa más o menos el **35 % superior** de la pantalla, debajo del
   marcador (ver `U12_auto_movil_Gigante.png`). Propuesta: en vertical, bajar el punto de mira o subir la cámara
   unos 8°, para que se vea más campo por delante.
9. **Cartel de los retos**: el cartel grande («¡Dale con el balón a la diana de la banda!») tapa el 50 % del ancho y
   el 30 % del alto en el centro de la pantalla (`U12_auto_Gigante_Playa_juego.png`). La cámara deja el balón dentro de
   la pantalla, pero el cartel lo puede tapar. Propuesta: reducirlo a la franja superior a los 0,8 s.

## Lo que no se puede medir aquí y cómo hacerlo

- **FPS reales (QA-51 ≥ 30 FPS) en un móvil de verdad**:
  1. Servir `preview/` con `python3 -m http.server 8000` y abrir `http://IP:8000/trapoball_preview.html` en el móvil.
  2. Conectarlo por USB y abrir `chrome://inspect` en el ordenador.
  3. En la consola, en pleno partido en la Gigante, ejecutar:
     `let n=0,t=performance.now();(function f(){n++;if(performance.now()-t<10000)requestAnimationFrame(f);else console.log(n/10,'FPS',__tb.view.renderer.info.render)})()`.
  4. Repetir en la Amplio y anotar FPS, triángulos y llamadas en este informe.
- **Roblox Studio**: esta auditoría es de la vista previa. En el juego, los obstáculos vivos están en
  `Shared/Logic/ArcadeRules` (probados en `tests/specs/u12.spec.luau`). Su rendimiento se mide con el MicroProfiler
  (Ctrl+F6) y el panel *Render* de las estadísticas (Shift+F2) en un servidor local con 8 jugadores.
- La velocidad ×4 que exige SwiftShader hace que el personaje decida cada 0,4 s de partido. Con GPU, `VELOCIDAD=1`
  da reflejos de persona (una decisión por fotograma).

## Capturas

| Momento | Amplio | Gigante |
|---|---|---|
| Vista general | `img/U12_auto_Amplio_Playa_general.png`, `…_Volcan_general.png`, `…_Selva_general.png` | `img/U12_auto_Gigante_Playa_general.png`, `…_Nieve_general.png`, `…_Disco_general.png` |
| Aviso de salto (marca de puntadas y aguja) | `img/U12_auto_Amplio_Playa_aviso.png` | `img/U12_auto_Gigante_Playa_aviso.png` |
| Seta cosiéndose | `img/U12_auto_Amplio_Playa_cosiendo.png` | `img/U12_auto_Gigante_Playa_cosiendo.png` |
| Carrete chocando con el balón | `img/U12_auto_Amplio_Playa_carrete.png` | `img/U12_auto_Gigante_Playa_carrete.png` |
| Pantalla real con HUD | `img/U12_auto_Amplio_Playa_juego.png` | `img/U12_auto_Gigante_Playa_juego.png` |
| Móvil (Pixel 5) | — | `img/U12_auto_movil_Gigante.png` |
| Escala 2 (U-09) para comparar | `img/U12_auto_Escala2_Playa_general.png` | — |
