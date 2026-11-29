# Vista previa en el navegador

Una versión **jugable en el navegador** de TRAPOBALL para ver el juego antes de abrir Roblox Studio.
No sustituye a Studio: es una simulación **simplificada** (física propia en JavaScript), pero usa los
**mismos valores de `Config`** que el juego (campo de 112 × 64 studs, Blandito de 6, balón de 8, reglas del
Vol. II, comentaristas, bots por utilidad…). Lo que ves aquí lo decide `src/ReplicatedStorage/Shared/Config.luau`.

## Abrirla

- Abre `preview/trapoball_preview.html` en un navegador (un solo archivo; necesita conexión para cargar three.js
  desde cdnjs y la tipografía de Google Fonts).
- Teclado y ratón en PC; en móvil aparecen un joystick y botones táctiles.
- «Mirar partido de bots» deja ver un partido completo con la cámara lateral (la simulación se puede acelerar ×2 y ×4).

## Qué incluye

- Campo con paredes hinchables, porterías con red de 9 studs, banquillos, público y los estadios **Playa**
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
node preview/tools/simtest.js          # prueba de humo: 12 partidos completos de bots (sin navegador)
```

`./scripts/build.sh` ya hace las tres cosas. El código está en `preview/src/` (01 núcleo, 02–04 simulación y bots,
05 render con three.js r128, 06 interfaz) y la plantilla en `preview/template.html`.

## Límites (honestidad)

La física del balón, los agarres y el ragdoll de Roblox no se reproducen: aquí son aproximaciones. No hay cadena
ni muralla, tiros 1v1, repeticiones, tienda, clubes ni liga: eso solo está en el juego de Roblox. Sirve para ver el
aspecto, el ritmo de un partido y las reglas; la sensación final se prueba en Studio.
