# Vista previa en el navegador

Una versión **jugable en el navegador** de TRAPOBALL para ver el juego antes de abrir Roblox Studio.
No sustituye a Studio: es una simulación **simplificada** (física propia en JavaScript), pero usa los
**mismos valores de `Config`** que el juego (campo reglamentario de 112 × 64 studs, Blandito de 6, balón de 8,
reglas del Vol. II, comentaristas, bots por utilidad…). Lo que ves aquí lo decide
`src/ReplicatedStorage/Shared/Config.luau`.

## Abrirla

- Abre `preview/trapoball_preview.html` en un navegador (un solo archivo; necesita conexión para cargar three.js
  desde cdnjs y la tipografía de Google Fonts).
- Teclado y ratón en PC; en móvil aparecen un joystick y botones táctiles.
- «Mirar partido de bots» deja ver un partido completo con la cámara lateral (la simulación se puede acelerar ×2 y ×4).

## Tamaño del campo (solo en la vista previa)

El menú tiene un selector **Tamaño del campo**:

| Opción | Medidas | Superficie |
|---|---|---|
| Reglamentario | 112 × 64 (`Config.Field`, E-04) | ×1 |
| **Grande** (por defecto) | 224 × 128 | ×4 |
| Gigante | 448 × 256 | ×16 |

Solo crece el recinto: paredes, gradas, público, escenario, cámara y sombras. Porterías (20 de ancho), áreas
(32 × 14), círculo central, Blanditos y balón **no cambian de tamaño**, y las posiciones de salida se reparten
en proporción. En los campos grandes la cámara lateral sigue al balón y aparece un **minimapa** (arriba a la
izquierda) con jugadores, balón y el encuadre de la cámara. `Config.Field` **no se toca**: el juego de Roblox sigue
con 112 × 64 hasta que se decida cambiarlo (tendría que registrarse en `docs/DECISION_LOG.md`).

Los bots son el `BotBrain` real, sin retocar: en el campo Grande hacen ~8 goles por partido (12 en el
reglamentario) y casi no usan la catapulta, porque solo el Muelle la usa y solo en el área rival.

## Modo arcade

| Tecla | Botón | Qué hace |
|---|---|---|
| Espacio (mantener) | 🦶 Disparar | Con balón: tiro; cuanto más mantienes, más fuerte y más alto (medidor de fuerza y altura). Sin balón: salta |
| E | 🤝 Pasar | Pase directo al compañero mejor colocado. Sin balón: **«¡Pásamela!»** pide el pase al compañero bot que lo lleva |
| F | 💥 Placaje | Placaje |
| Q | ⭐ Habilidad | La habilidad de tu posición (el botón enseña cuánto falta para volver a usarla) |
| R (mantener) | 🚀 Aventar | Cerca de un compañero lo catapultas; si agarras a un rival, lo avientas |
| V | ⤒ Saltar | Saltar / levantarse |

Posiciones: 🧤 Portero (gigante 3 s, 15 s de espera) · 🛡 Defensor (placaje de área) · 🪨 Tanque (imparable) ·
🌀 Muelle (supersalto) · 🧲 Organizador (imán) · 👟 Corredor (turbo) · 🎯 Delantero (más potencia y supertiro).
El balón cambia cada 22–30 s (gigante, mini, saltarín, flotante, rápido, pesado) y el campo cada 30–40 s (fiesta de
colores, obstáculos, porterías que se mueven, viento), siempre con aviso. Estadios nuevos: Luna, Volcán y Discoteca.

### Más dinamismo (U-07)

- **Tiros**: suelta en la **franja dorada** del medidor = **tiro perfecto** (más rápido, al palo lejos del portero);
  mantener de más = **sobrecarga** (se desvía). Moverte de lado al soltar = **efecto** (el balón curva). Tirar nada
  más recibir un pase = **de primera**; en el aire = **volea** (más fuerte y más raso).
- **Portero**: con el balón cerca de su portería, el botón pasa a **Despejar** (toque = pase largo al compañero libre
  más adelantado o patadón a la banda con menos rivales; mantener = hacia donde mira). Los porteros bots también despejan.
- **Porterías que cambian de tamaño**: gigantes, mini o «la del líder crece» (la del que va ganando crece y la del que
  pierde encoge).
- **Retos de la cancha** cada 25–35 s: aro dorado, zona caliente (aguanta el balón 3 s), cadena de 3 pases y diana en
  la banda. El primer equipo que lo cumple recarga las habilidades y gana un acelerón; a ti te da Retales y medallas.
- **Menos montoneras**: por equipo solo 2 jugadores van a por el balón; el resto guarda su zona.

## Tablero «Proyecto Alejandría» (U-08)

Hecho a partir de las dos láminas del propietario; la tabla completa, sección por sección, está en `docs/TABLERO_ALEJANDRIA.md`.

- **26 personajes** (pelo, piel y ojos propios) con camiseta (dorsal y escudo), pantalón, medias y botas; el color del equipo
  manda en camiseta, manoplas y aro. Los bots usan los otros personajes.
- **Inventario** con miniaturas 3D de cada artículo y un escaparate que gira: personajes, equipación, cara y cabeza (coronas,
  auriculares, gafas), alas y auras, jugadas (balón, estela, efecto de gol, celebración, emote) e identidad (escudo y título).
- **Economía sin pago para ganar**: Retales y gemas solo se ganan jugando; los **cofres** (madera, plata, oro, violeta) nunca se
  compran y muestran sus probabilidades. Todo es estético.
- **Copa Trapo** (3 rondas contra bots; copas de oro, plata e invicta), **Ranking** personal por divisiones con escudos, **Club**
  (nombre y escudo), **Código** de regalo y **emotes** (tecla T).
- **Mapas nuevos**: Fondo marino y Selva, y estandartes con la corona en todos los estadios.
- Interfaz neón (azul noche, cian, violeta y oro), pensada para móvil: JUGAR siempre queda a la vista.

## Progresión y personalización (se guarda en este navegador)

- **Inicio**: nivel, XP, Retales y título a la vista; **JUGAR** siempre visible (también en móvil, sin desplazarse);
  «Cambiar» abre estadio, posición, rivales, campo y duración. Intro = jugar.
- **Progresión** con los valores de la Biblia: XP por partido (100 + 40 si ganas + 20 si eres MVP), curva
  `400 + 40 × (n − 1)`, Retales (10 + 5), **retos diarios** acumulables (1 al día, reserva de 7, no caducan,
  300 XP + 50 Retales, 1 cambio al día), 18 **medallas** de habilidad, **récords**, historial y **Ranked** contra bots
  (se abre en el nivel 10 con 20 partidos; +20 / −16 PL; los rivales suben con tu división).
- **Vestidor** con artículos del catálogo real (DOC 12): cuerpo, cara, cabeza, cuello, muñecas, espalda, cintura,
  estela al correr, celebración de gol y título, en un maniquí 3D que gira. Se ganan por nivel, partidos, victorias y
  medallas, o con Retales en la **Tienda** (solo Común 600 y Poco común 1.500, como `EconomyLogic`). Lo que en Roblox es
  de pago aparece como «compra opcional en Roblox» y aquí no se vende. **Nada da ventaja**: ni velocidad, ni tamaño de
  choque, ni fuerza; los colores del equipo nunca se tapan.
- **Guía de la primera partida** (moverse, agarrar, disparar, pasar, habilidad): se completa haciéndolo; regalo, el
  Silbato Colgante del tutorial (T-12). «Ya sé jugar» la salta.
- **Momentos**: cámara de gol y jugadas con nombre (¡Cañonazo!, ¡Hat-trick!, ¡Relámpago!, ¡Paradón!, ¡Robo!…).
- **Regla 15.1**: a los 30 s sin tocar nada un bot juega por ti; si juega más de la mitad del partido, no hay recompensa.
- **Dificultad real**: el nivel elegido es el de los rivales; tus compañeros bots juegan a nivel Botón.
- **Ajustes**: volumen general, música, efectos y comentaristas; agarre automático y fijo; alta legibilidad (contorno
  del color del equipo, activada por defecto) y reducir movimiento. Música sintetizada (menú, partido y Recta final).

## Volumen III en la vista previa

- Estadios con las coordenadas del §3.23: torres con flotador (Playa), muñecos de nieve y pista de hielo (Nieve), antenas,
  chimeneas y los cañones A y B con su chorro y su zona de aterrizaje (Tejado).
- Porterías de 60 × 31,5 (petición del propietario).
- Blandito articulado (cadera, cintura, cuello, codos, rodillas y tobillos) animado con los clips A-01…A-40 de la biblia
  de animación: reposo, andar, correr y sprint con mezclas y pisadas ajustadas a la velocidad, placajes, pases,
  catapulta, saltos, aterrizajes, golpes, levantarse, gestos y taparse la cara tras un gol en propia.
- Caras automáticas del §3.18 (espiral al caer, sorpresa al volar o al cometer falta, ceño al cargar la catapulta,
  estrellas al marcar, dormilón en el banquillo), parpadeo cada 3–5 s y la cabeza que sigue al balón.
- Realce local del §2.21: el cuerpo golpeado se infla un 5 % durante 0,1 s.

## Qué incluye

- Campo con paredes hinchables, porterías de 60 × 31,5 con red de 9 studs, banquillos, público y los estadios **Playa**
  (ola cada 30 s), **Nieve** (hielo en el círculo central) y **Tejado** (cañón de aire cada 20 s), todos anunciados.
- Blanditos con torso y manoplas del equipo (rayas Tomate, lunares Cielo), 11 estados del cuerpo (tambaleo, caída,
  levantarse con protección…), resistencia y sprint, giro brusco, choques por umbrales (18 / 30).
- Dos manos con la matriz de agarres: llevar de lado, abrazo, sujetar rival (máx. 2 s), «Apartar», pase de mano a
  mano, robo contestado y **catapulta** (alcance 15–50 studs, Muelle 55, ángulo de la cámara 25°–60°) con **Trapogol**.
- Placajes (empujón, en carrera, en plancha, doble) y las faltas: placaje fantasma, por la espalda, sujeción
  doble, sujetar a un caído y permanencia en el área; ventaja de 2 s, tiro libre a 14 studs, expulsión de 20 s.
- Reloj de 2 × 2:30 con paradas de hasta 30 s, **Recta final**, descanso con propuesta de cambio de posición,
  gol de oro y final (en Casual puede acabar en empate; los tiros 1v1 de Ranked no están).
- HUD P-06 (marcador con color y patrón, iconos de posición, flecha del balón con distancia, manos, costura de
  resistencia, tarjeta de falta), presentación, resultados P-08 con Don Relleno, gestos (G) y marcador (Tab).
- Rayas y Rombo con las 187 líneas reales del juego y el director de comentarios (8 s, 12 por partido…).
- Bots con el mismo `BotBrain` (port de `Shared/Logic/BotBrain.luau`) y los niveles Pelusa, Botón, Hilo y Aguja.

## Regenerarla tras cambiar el juego

```bash
lune run scripts/export_preview.luau   # Config real, rig, comentarios y textos → preview/data.json
python3 scripts/build_preview.py       # ensambla preview/trapoball_preview.html
node preview/tools/simtest.js          # prueba de humo: partidos completos de bots en los 3 tamaños de campo (sin navegador)
node preview/tools/metatest.js         # perfil: XP, retos, tienda, medallas, Ranked y regla de participación
```

`./scripts/build.sh` ya lo hace todo. El código está en `preview/src/` (01 núcleo, 02–04 simulación y bots,
05 render con three.js r128, 05d catálogo (05d_catalog) y perfil (05d_meta), 05g figuras 3D, 05h iconos, 05e efectos y escaparate, 05f música, 06 interfaz y pantallas, 07 arranque)
y la plantilla en `preview/template.html`.

## Límites (honestidad)

La física del balón, los agarres y el ragdoll de Roblox no se reproducen: aquí son aproximaciones. No hay cadena
ni muralla, tiros 1v1, repeticiones, clubes ni pase de temporada: eso solo está en el juego de Roblox. El perfil vive en
el navegador (localStorage): otro navegador u otro dispositivo empieza de cero. Sirve para ver el
aspecto, el ritmo de un partido y las reglas; la sensación final se prueba en Studio.
