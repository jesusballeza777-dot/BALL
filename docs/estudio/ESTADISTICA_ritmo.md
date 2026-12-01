# Estadística del aleatorio y ritmo del partido (U-16)

Petición del propietario (1-dic-2026): «uno que analice una estadística de qué tanto se están apareciendo los obstáculos,
qué tanto está haciendo cada cosa, y reestructure toda esta parte aleatoria para que sea más jugable, más divertida, sin que
sea tanto de golpe que dificulte muchísimo la jugabilidad, sino que también permita una jugabilidad completa, pero que sea
competitiva».

**Resumen.** Antes de este cambio, en un partido de 2 × 2:30 pasaba algo aleatorio **7,2 veces por minuto** (una cada
6,6 s de mediana; el 10 % de las veces, dos cosas a menos de 1,4 s), solo la mitad del tiempo era fútbol limpio y en el
primer medio minuto ya había 7 interrupciones por minuto. La culpa era sobre todo de los **saltos de obstáculos**: las setas
(2,4/min) y los cañones de banda nuevos (2,2/min) con relojes sueltos. Los peligros de estadio nuevos (04f) no los lanzaba
nadie en partido; con su reloj de pruebas habrían subido el total a 8,5/min y dejado el juego limpio en el 33 %.
Ahora el director lleva la agenda completa: **3,4 interrupciones/min**, **61 % de juego limpio**, nunca más de 2 cosas a la
vez, inicio tranquilo, recta final con más dinámicas y los peligros de estadio entran como un turno más. El azar sigue sin
decidir partidos: el 1,5 % de los goles nace de un evento (antes, 1,3 %).

## 1. Cómo se mide

Herramienta: `preview/tools/ritmo.js` (Node, sin navegador; usa `preview/_sim.js`). Juega partidos completos de bots
(«Mirar partido», 4 niveles rotando) en los 8 estadios y las 2 canchas, a 60 Hz, y escucha **todo** lo que emite el
simulador (`sim.on`). Muestra de este informe: **128 partidos por configuración** (8 semillas × 8 estadios × 2 canchas),
~5,2 min de juego por partido. Medido con el motor de peligros `preview/src/04f_peligros.js` ya estable (sin
cambios desde su entrega) y con las bandas de goma de U-16 A.

| Categoría | Qué entra | ¿Cuenta como aleatorio? |
|---|---|---|
| Dinámica grande | Aviso y duración de evento del campo, balón que cambia, reto y artefacto en el campo; sus efectos (rayos, lava, terremoto…) | Sí |
| Peligro por turno (04f) | `hazardWarn2` → `hazardStart2` → `hazardEnd2` (olas, fauna, rayos, meteoros, cañones, láser) y sus golpes | Sí |
| Peligro fijo (§3.23) | Ola de Playa (30 s), cañones del Tejado (20 s), géiseres del Volcán (15 s), a su hora | Sí |
| Obstáculo salta | Setas, postes y cañones de banda que cambian de sitio (los que empiezan en el mismo fotograma son **un** momento) | Sí |
| Artefacto (efecto) | Recogida y efecto (tormenta, terremoto, congelar, turbo, gigante) | Sí (la recogida la decide el jugador) |
| Peligro nuevo | Cualquier evento desconocido: `xxxWarn` abre, `xxx` dispara, `xxxEnd` cierra (o `data.cat`) | Sí |
| Placa cambia | Placas de turbo (no chocan) | No |
| Terreno | Setas, carretes y cañones fijos que golpean | No (son el campo) |
| Habilidad / Balón caliente / Juego | Lo que deciden los jugadores | No |

Definiciones:
- **Interrupción aleatoria**: el comienzo de algo aleatorio (aviso de dinámica o de peligro, salto de obstáculos, recogida
  de artefacto). Se miden por minuto de juego (solo con el balón en juego) y su **separación** (mín., p10, mediana).
- **Concurrencia**: cuántas cosas aleatorias están activas a la vez (aviso, dinámica, peligro, salto, efecto).
- **Juego limpio**: porcentaje del tiempo de juego con concurrencia 0; **racha limpia**: cuánto dura cada tramo limpio.
- **Curva**: lo anterior por tramos de 30 s del reloj del partido.
- **Competición**: goles, diferencia, partidos ajustados (≤ 1), remontadas (el ganador fue perdiendo), posesiones,
  **goles nacidos de un evento** (el goleador o el portero que encaja recibió un empujón aleatorio — aturdido, caído,
  lanzado o tambaleo — ≤ 3 s antes; también se da la versión que incluye el balón empujado), tiempo-jugador fuera
  (aturdido, tambaleándose, caído o lanzado) por causa, y simetría de los empujones neutrales por equipo.

Comandos:

```bash
node preview/tools/ritmo.js --n=8 --json=docs/estudio/ritmo_despues.json                     # hoy
node preview/tools/ritmo.js --n=8 --base=docs/estudio/ritmo_base_u15.json --json=docs/estudio/ritmo_antes.json   # U-15
node preview/tools/ritmo.js --n=8 --base=docs/estudio/ritmo_base_u15.json --auto --json=...  # U-15 + peligros con su reloj de pruebas
node preview/tools/ritmo.js --comparar=docs/estudio/ritmo_antes.json,docs/estudio/ritmo_despues.json
node preview/tools/ritmo.js --n=3 --estadios=Tejado --svg=docs/estudio/img --lineas=Tejado:Gigante:3   # línea de tiempo
node preview/tools/ritmo.js --n=3 --pares                                                     # interrupciones a < 3 s
```

`--base` usa el motor de hoy con el director (`04e_director.js`) de la revisión 9e4af52 y los tiempos guardados en
`docs/estudio/ritmo_base_u15.json`: el antes y el después solo se diferencian en el aleatorio, aunque otros agentes estén
cambiando la física a la vez.

## 2. Curva de intensidad objetivo (partido de 2 × 2:30)

| Medida | Objetivo | Por qué |
|---|---|---|
| Juego limpio | **≥ 55 %** del tiempo de juego | Más de la mitad del partido es fútbol: se juega, no se esquiva |
| Interrupciones aleatorias | **≤ 3,5/min** de media (con los peligros fijos) | Cada una tiene ~8 s de efecto (aviso + acción); a 3,5/min queda ≥ 50 % limpio |
| …de lo que reparte el director | **≤ 2,5/min** (dinámicas, peligros por turno, saltos, artefactos) | Es la parte que se puede afinar; los peligros fijos del §3.23 no se tocan |
| Peor tramo de 30 s | **≤ 5/min** | Ni en el tramo más cargado hay más de 2–3 cosas en medio minuto |
| Concurrencia | **3 o más a la vez < 1 %**; máximo 2 | Una dinámica y, como mucho, un peligro del estadio |
| Separación | **p10 ≥ 5 s** (sin contar recogidas de artefacto) | «Sin que sea tanto de golpe»: tiempo para leer una cosa antes de la siguiente |
| Inicio | **0:00–0:30 ≤ 1,5/min** | Primero se juega al fútbol; solo los peligros con hora fija |
| Recta final | Tiempo con dinámica grande en 4:30–5:00 **≥ 1,15 ×** el de la parte central (1:00–2:30 y 3:00–4:00) | Final más intenso, pero con dinámicas que se leen, no con más golpes |
| Que el azar no decida | **< 15 %** de los goles nacidos de un evento | Competitivo: gana quien juega mejor |
| Simetría | Empujones de fuentes neutrales repartidos **±10 %** (o dentro del ruido, ≤ 2σ) | Ningún equipo sale beneficiado |
| Castigo | **≤ 2 %** del tiempo-jugador fuera por el aleatorio | Nadie se pasa el partido en el suelo |

El objetivo de interrupciones se fijó en 3,0/min antes de medir y se subió a 3,5 (con el desglose «del director ≤ 2,5»)
al ver que los peligros fijos del §3.23 ya dan 2–4/min en tres estadios y no se pueden mover (Vol. III).

## 3. Diagnóstico (antes, U-15)

| Categoría | Interrupciones/min | Por partido | Nota |
|---|---:|---:|---|
| Obstáculo salta | **4,58** | 23,7 | Setas 12,3 (reloj 22–30 s) + cañones de banda 11,4 (reloj 24–34 s de 04f) |
| Dinámica grande | 1,31 | 6,8 | Una cada 28–38 s de reloj (la calma corría también en goles y descanso) |
| Peligro fijo (§3.23) | 1,18 | 6,1 | En su estadio: ~20 géiseres, ~17 cañonazos o ~11 olas por partido |
| Artefacto (recogida) | 0,16 | 0,8 | |
| **Total** | **7,23** | | separación mediana 6,6 s, p10 1,4 s; 3+ a la vez 1,1 %, máximo 4 |

- **De golpe**: con tres relojes sueltos (setas, cañones, director) y los peligros fijos, el 10 % de las interrupciones
  llegaba a menos de 1,4 s de la anterior.
- **Inicio**: 7,2/min en el primer medio minuto (los relojes de los saltos empiezan antes del saque).
- **Peligros de estadio nuevos (04f)**: en partido no los lanzaba nadie (solo `opts.hazardsAuto` en pruebas). Con ese reloj
  de pruebas (uno cada 30–40 s), el total sube a **8,5/min**, el juego limpio cae al **33 %** y la racha limpia mediana a 3,7 s.
- **Competición**: el azar no decidía partidos (1,3 % de goles de evento) y el tiempo-jugador fuera por el aleatorio era
  del 0,2 %. Lo que más interrumpe a los jugadores no es el aleatorio: habilidades (29/min, 27 s de tiempo-jugador fuera por
  partido), terreno (setas y carretes, 21/min, 25 s) y el propio juego (37 s).

## 4. Qué se ha cambiado y por qué

### `Config.Arcade.Director` (todo con `[U-16]`)

| Valor | Antes | Ahora | Por qué |
|---|---|---|---|
| `FirstAt` | 25 s de reloj | **30 s de juego** | Inicio tranquilo: el primer medio minuto es fútbol |
| `Calm` | 28–38 s de reloj | 28–38 s **de juego** | Un gol o el descanso ya no se comen la calma |
| `SecondHalfQuiet` | — | **15 s** | La 2.ª parte también empieza tranquila |
| `HazardGap` | — | **4 s** | Nada del director avisa ni salta a menos de 4 s de un peligro con hora fija |
| `MinGap` | — | **6 s** | Separación mínima entre un aviso de dinámica y un salto de obstáculos |
| `HazardIgnore` | — | `{ "Pista" }` | La pista de Disco solo cambia de color |
| `HazardWeight` | — | **2** | Los peligros de 04f son el turno «Estadio» de la bolsa (2 de cada 6: ~2 por partido, los dos del estadio) |
| `HazardStretch` | — | `per = 0,15`, `max = 1,6` | Presupuesto: la calma se estira con los peligros fijos (Playa ×1,3, Tejado ×1,45, Volcán ×1,6) |
| `Hops` | — | `first = 45`, `at = 0,4–0,6`, `finalQuiet = 30` | Un cambio de obstáculos por calma, en su centro: una pareja de setas (o postes) **y** una de cañones a la vez, con la misma marca; nunca en los últimos 30 s |
| `Final` | — | `last = 85`, `calmMult = 0,55` | Desde el 3:35 la calma se acorta: más dinámicas en la recta final; en el gol de oro, calma normal |

`Config.Arcade.LiveObstacles.Hop.every`: 22–30 → **40–55 s**. Solo es el reloj de reserva si no hay director (en la vista
previa el turno lo da el director). No se han tocado duraciones ni avisos de dinámicas, artefactos ni retos: el problema
era la frecuencia y el solapamiento, no la duración.

### `preview/src/04e_director.js`

- Reloj de juego propio (`d.play`): calma, `FirstAt`, `SecondHalfQuiet` y `Hops.first` cuentan solo con el balón en juego.
- **Agenda con los peligros fijos**: `periodicFireTimes` predice las horas de los peligros del estadio (§3.23) y
  `dirClear(desde, hasta)` no deja avisar una dinámica ni hacer saltar obstáculos a menos de `HazardGap` s de uno.
  Reactivo: cualquier `xxxWarn` de otro sistema reserva `HazardGap` s (los peligros futuros se respetan solos).
- **Peligros de estadio (04f) en el turno**: el tipo «Estadio» llama a `sim.hazardStart()` y el director espera a
  `sim.hazardBusy()`. Con `opts.hazardsAuto` (pruebas de 04f) no los reparte.
- **Saltos en el turno del director**: cada fotograma pone `hopClock.obs` (setas y postes, 04d) y `hzGuns.next`
  (cañones de banda, 04f) en `Infinity`; en el momento elegido de la calma los pone a `t` y saltan juntos.
- `calmMult` (fase del partido y peligros del estadio) se recalcula cada fotograma: al entrar en la recta final la calma
  que queda se acorta.
- `bagNext`: con pesos (elementos repetidos) se baraja de nuevo si quedan dos iguales juntos (nunca dos seguidas iguales).
- API para otros sistemas: `sim.dirQuiet()` (¿quiere calma el director?), `sim.dirWarning()` (ahora también con un peligro
  a punto de saltar) y el gancho opcional `sim.hazardTimes(desde, hasta)` para anunciar horas propias.

### Reglas puras (`Shared/Logic/ArcadeRules.luau`) y pruebas (`tests/specs/u15.spec.luau`)

`directorNext(…, mult?)`, `directorKinds`, `periodicLoad`, `periodicFireTimes`, `periodicClear`, `calmMult`, `hopInCalm` y
`bagNext` con pesos; 7 pruebas nuevas en «Curva de intensidad del aleatorio [U-16]» (peligros por minuto de cada
estadio, horas de la ola, hueco en el Volcán, calma estirada y acortada, salto en el centro de la calma, ritmo del director
≤ 2,5/min y bolsa con pesos sin repeticiones). El servidor de Roblox aún no tiene director: las reglas quedan listas.

### `preview/tools/simtest.js` (umbrales ajustados por el cambio de ritmo)

- Calma mínima entre dinámicas: `Calm[1]` → `Calm[1] × Final.calmMult` (la recta final la acorta a propósito); los
  peligros de 04f cuentan como dinámica grande (`hazardWarn2`).
- Saltos de obstáculos: ≥ 4 → **≥ 3 por partido** (ahora ~4,5: uno por calma, antes 12).
- Artefactos recogidos: ≥ 0,4 → **≥ 0,25 por partido** (ahora salen en 1 de cada 6 turnos, no en 1 de cada 4).
- Cañones de banda (sección de 04f, con `hazardsAuto`): ≥ 4 → **≥ 3 por partido** (cambian en el turno del director).
- Falso positivo arreglado: con «Las porterías se mueven» la boca llega a la esquina y un jugador puede estar en la red
  junto a la banda (lo destapó un camino aleatorio distinto: Tejado, Gigante, semilla 10).

## 5. Antes y después (128 partidos cada uno)

| Medida | Antes (U-15) | Antes + peligros 04f con su reloj | **Después** | Objetivo |
|---|---|---|---|---|
| Juego limpio | 50 % ✗ | 33 % ✗ | **61 %** ✓ | ≥ 55 % |
| Interrupciones aleatorias / min | 7,23 ✗ | 8,53 ✗ | **3,39** ✓ | ≤ 3,5 |
| …del director / min | 6,05 ✗ | 7,37 ✗ | **2,24** ✓ | ≤ 2,5 |
| Peor tramo de 30 s | 9,11 ✗ | 10,83 ✗ | **4,65** ✓ | ≤ 5 |
| 3 o más a la vez | 1,1 % ✗ | 1,8 % ✗ | **0,0 %** ✓ (máx. 2) | < 1 % |
| 2 a la vez | 10,0 % | 15,2 % | **1,3 %** | |
| Separación p10 (sin recogidas) | 1,4 s ✗ | 1,2 s ✗ | **6,4 s** ✓ | ≥ 5 s |
| Separación mediana | 6,6 s | 5,6 s | **14,6 s** | |
| Racha limpia mediana / p90 | 6,1 / 14,8 s | 3,7 / 11,3 s | **11,0 / 21,0 s** | |
| Primer tramo (0:00–0:30) | 7,15/min ✗ | 9,12/min ✗ | **1,00/min** ✓ | ≤ 1,5 |
| Recta final / parte central (dinámica activa) | 0,97 ✗ | 0,89 ✗ | **1,42** ✓ | ≥ 1,15 |
| Goles nacidos de un evento | 1,3 % ✓ | 2,2 % ✓ | **1,5 %** ✓ | < 15 % |
| …incluido el balón empujado | 1,3 % | 3,0 % | 2,6 % | |
| Simetría de empujones neutrales | 2,3 % ✓ | 0,9 % ✓ | **4,3 %** ✓ (278/303, 1,0σ) | ±10 % |
| Tiempo-jugador fuera por el aleatorio | 0,2 % ✓ | 0,3 % ✓ | **0,2 %** ✓ | ≤ 2 % |

Por categoría (interrupciones por minuto de juego):

| Categoría | Antes | Después |
|---|---:|---:|
| Obstáculo salta (setas + cañones) | 4,58 | **0,87** (4,6 + 4,6 por partido, juntos) |
| Dinámica grande | 1,31 | 0,86 |
| Peligro por turno (04f) | — (nunca salía) | 0,42 (2,2 por partido) |
| Peligro fijo (§3.23) | 1,18 | 1,15 (no cambia) |
| Artefacto (recogida) | 0,16 | 0,09 |
| **Total** | **7,23** | **3,39** |

Curva por tramos de 30 s (interrupciones/min · juego limpio · tiempo con dinámica grande):

| Tramo | Antes | Después |
|---|---|---|
| 0:00 | 7,15 · 66 % · 14 % | **1,00 · 94 % · 0 %** |
| 0:30 | 5,47 · 46 % · 34 % | 3,94 · 48 % · 43 % (la primera dinámica) |
| 1:00 | 7,51 · 41 % · 43 % | 3,97 · 62 % · 23 % |
| 1:30 | 7,06 · 59 % · 16 % | 3,44 · 64 % · 23 % |
| 2:00 | 6,97 · 46 % · 36 % | 3,00 · 62 % · 28 % |
| 2:30 | 9,11 · 38 % · 42 % | 4,23 · 67 % · 20 % (2.ª parte: 15 s tranquilos) |
| 3:00 | 7,67 · 51 % · 25 % | 3,00 · 64 % · 24 % |
| 3:30 | 6,90 · 50 % · 29 % | 4,65 · 47 % · 39 % (empieza la recta final) |
| 4:00 | 7,05 · 48 % · 32 % | 4,29 · 47 % · 38 % |
| 4:30 | 7,34 · 51 % · 29 % | 3,06 · 55 % · 39 % |

Por estadio (interrupciones/min · juego limpio · separación p10):

| Estadio | Antes | Después | Peligros fijos |
|---|---|---|---|
| Playa | 8,28 · 45 % · 1,1 s | 4,08 · 58 % · 7,0 s | Ola cada 30 s (2,1/min) |
| Nieve | 6,01 · 53 % · 2,0 s | 2,49 · 62 % · 9,5 s | — |
| Tejado | 9,23 · 45 % · 0,9 s | 5,10 · 60 % · 6,0 s | Cañones cada 20 s (3,2/min) |
| Luna | 6,00 · 53 % · 2,0 s | 2,46 · 64 % · 10,0 s | — |
| Volcán | 10,01 · 42 % · 1,0 s | 5,54 · 56 % · 6,0 s | Géiseres cada 15 s (3,9/min) |
| Disco | 6,15 · 53 % · 2,0 s | 2,41 · 63 % · 9,7 s | — |
| Marino | 5,96 · 53 % · 2,0 s | 2,57 · 64 % · 10,3 s | — |
| Selva | 6,10 · 53 % · 2,0 s | 2,53 · 64 % · 9,4 s | — |

En los estadios con peligros fijos el director reparte menos (Volcán 1,6/min, Tejado 1,9, Playa 2,0; sin peligros, ~2,5).

### Efecto en la competición

| Medida | Antes | Después |
|---|---:|---:|
| Goles por partido | 2,96 | 3,05 |
| Diferencia media | 1,45 | 1,32 |
| Partidos ajustados (≤ 1 gol) | 61 % | **69 %** |
| Remontadas (el ganador fue perdiendo) | 21 % | **33 %** |
| Empates al final / gol de oro | 14 % / 23 % | 16 % / 29 % |
| Posesiones (cambios) | 30,9 | 30,4 |
| Goles con una dinámica grande activa | 31 % | 22 % |
| Goles nacidos de un evento (goleador o portero) | 1,3 % | 1,5 % |
| Tiempo-jugador fuera por causa (s por partido, 8 jugadores) | juego 37 · habilidades 27 · terreno 25 · aleatorio 4,0 | juego 38 · habilidades 27 · terreno 26 · aleatorio 4,1 |

Más partidos ajustados y más remontadas con el mismo número de goles; el azar sigue sin decidir (≈ 1 gol de evento cada
20 partidos). Las diferencias de goles y remontadas están dentro de lo que puede variar con 128 partidos (±4–5 puntos).

### Líneas de tiempo (partidos representativos, mismas semillas antes y después)

Filas: dinámica grande, peligro por turno, artefacto, peligro fijo, peligro nuevo, saltos de obstáculos, placas; la
escalera de abajo es cuántas cosas pasan a la vez; los puntos, los goles (borde negro = nacido de un evento).

| Partido | Antes | Después |
|---|---|---|
| Tejado · Gigante · semilla 3 | ![](img/ritmo_antes_Tejado_Gigante_3.svg) | ![](img/ritmo_despues_Tejado_Gigante_3.svg) |
| Playa · Amplio · semilla 2 | ![](img/ritmo_antes_Playa_Amplio_2.svg) | ![](img/ritmo_despues_Playa_Amplio_2.svg) |
| Volcán · Amplio · semilla 1 | ![](img/ritmo_antes_Volcan_Amplio_1.svg) | ![](img/ritmo_despues_Volcan_Amplio_1.svg) |

## 6. Límites de la medida

- Son bots: sus habilidades (29/min) y su forma de esquivar no son las de una persona. Lo que hay que validar con gente es
  la sensación de «de golpe»; la herramienta da los números para comparar.
- Los peligros fijos solo saltan con el balón en juego: si toca durante una parada, saltan al reanudar y el director no lo
  puede prever. Quedan ~4 parejas a menos de 3 s en 48 partidos (`--pares`).
- «Gol nacido de un evento» es una atribución por proximidad (≤ 3 s); infravalora goles de jugadas largas desordenadas.
- Simetría: con ~300 empujones neutrales por muestra, ±5 % es ruido. En las tres muestras el equipo B gana más partidos
  (61–64 de ~108 decididos): no depende del aleatorio (pasa igual antes y después); conviene revisarlo en los bots.
- No se ha ejecutado en Roblox Studio ni en un móvil real: el director solo existe en la vista previa.

## 7. Recomendaciones para el agente de jugabilidad

1. **Géiseres del Volcán cada 15 s** (3,9/min por sí solos): son la mayor fuente de interrupciones que queda. Volcán es un
   estadio arcade (U-06), no del §3.23: proponer `period = 25` en `Config.Stadiums.Volcan` (bajaría el estadio a ~4/min).
2. **Cañones del Tejado cada 20 s** (§3.23, Vol. III): no se pueden tocar sin errata; anotarlo en `docs/DOC11_PENDIENTES.md`
   (el Tejado queda en 5,1/min, el más alto con el Volcán).
3. **Peligros fijos en reloj de partido**: `updateHazards` usa `sim.t` (cuenta presentación y paradas), pero el §3.23 dice
   «en 30, 60, 90, 120 y 150 s de cada mitad». Si se cambia, pasar el reloj de partido a `periodicFireTimes`/`dirClear`.
4. **Habilidades de los bots** (29 usos/min, 27 s de tiempo-jugador fuera por partido) y **terreno** (setas y carretes:
   21 golpes/min, 25 s) interrumpen mucho más que el aleatorio. Revisar enfriamientos de los bots y el tambaleo de las setas
   (`speed > 15`).
5. **Cañones de banda al empezar**: el plan de 04f quería que dejaran pronto las esquinas (`Hop.first = 10–16 s`); con el
   director el primer cambio llega hacia el minuto 1. Mejor colocarlos al azar (parejas espejo) en el saque inicial: sin
   interrupción y sin esquinas. `FieldFeatures.Cannons.Hop.first/every` quedan como reloj de reserva sin director.
6. **Artefactos**: ahora 1 de cada 6 turnos y más de la mitad se va sin que nadie lo coja (antes, la mitad; más en la Gigante). Si se quieren más,
   bajar `Artifacts.Life` no ayuda; mejor `NearBall` más corto o que aparezcan en la línea de pase.
7. **Peligros nuevos**: emitir `xxxWarn` / `xxx` / `xxxEnd` (o `data.cat`) para que `ritmo.js` los mida y el director los
   respete solo; si tienen horas propias, exponer `sim.hazardTimes(desde, hasta)`; antes de lanzar algo opcional,
   preguntar `sim.dirQuiet()`.
8. Antes de tocar cualquier reloj del aleatorio: `node preview/tools/ritmo.js --n=4 --json=…` y comparar con
   `docs/estudio/ritmo_despues.json` (la curva objetivo está al principio de la herramienta, `OBJETIVO`).

## 8. Archivos

- Herramienta: `preview/tools/ritmo.js` · datos: `docs/estudio/ritmo_antes.json`, `ritmo_antes_auto.json`,
  `ritmo_despues.json`, `ritmo_base_u15.json` · líneas de tiempo: `docs/estudio/img/ritmo_*.svg`.
- Cambios: `Config.Arcade.Director`, `Config.Arcade.LiveObstacles.Hop.every`, `preview/src/04e_director.js`,
  `Shared/Logic/ArcadeRules.luau`, `tests/specs/u15.spec.luau`, `preview/tools/simtest.js`.
