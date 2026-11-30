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
| E | 🤝 Pasar | Pase directo al compañero mejor colocado |
| F | 💥 Placaje | Placaje |
| Q | ⭐ Habilidad | La habilidad de tu posición (el botón enseña cuánto falta para volver a usarla) |
| R (mantener) | 🚀 Aventar | Cerca de un compañero lo catapultas; si agarras a un rival, lo avientas |
| V | ⤒ Saltar | Saltar / levantarse |

Posiciones: 🧤 Portero (gigante 3 s, 15 s de espera) · 🛡 Defensor (placaje de área) · 🪨 Tanque (imparable) ·
🌀 Muelle (supersalto) · 🧲 Organizador (imán) · 👟 Corredor (turbo) · 🎯 Delantero (más potencia y supertiro).
El balón cambia cada 22–30 s (gigante, mini, saltarín, flotante, rápido, pesado) y el campo cada 30–40 s (fiesta de
colores, obstáculos, porterías que se mueven, viento), siempre con aviso. Estadios nuevos: Luna, Volcán y Discoteca.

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
```

`./scripts/build.sh` ya hace las tres cosas. El código está en `preview/src/` (01 núcleo, 02–04 simulación y bots,
05 render con three.js r128, 06 interfaz) y la plantilla en `preview/template.html`.

## Límites (honestidad)

La física del balón, los agarres y el ragdoll de Roblox no se reproducen: aquí son aproximaciones. No hay cadena
ni muralla, tiros 1v1, repeticiones, tienda, clubes ni liga: eso solo está en el juego de Roblox. Sirve para ver el
aspecto, el ritmo de un partido y las reglas; la sensación final se prueba en Studio.
