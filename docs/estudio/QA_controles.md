# QA de controles · vista previa (estudio U-16, 1-12-2026)

Petición del propietario: «un agente que detecte si los controles están fallando, si están correctos, no funcionan».
Responsable: controles (QA y rendimiento). Alcance: la vista previa del navegador (`preview/`), que es donde se juega.

## Cómo se prueba

`node preview/tools/controltest.js` (Playwright + Chromium; `NODE_PATH=$(npm root -g)` si no encuentra `playwright`).
Regenera el HTML (`python3 scripts/build_preview.py`), abre un partido real (Amplio · Playa · Corredor con 1 partido
jugado: Turbo y Dash desbloqueadas, Fantasma y Robo con candado) y acciona cada control con **entradas reales del
navegador**: teclas por CDP (`page.keyboard`), ratón (`page.mouse`) y toques por CDP (`Input.dispatchTouchEvent`, varios
dedos a la vez). Mira el efecto en la simulación (`window.__tb.sim`, el humano es `sim.human`) y en el HUD.

- Antes de cada prueba prepara la jugada (coloca al humano, el balón, un compañero o un rival; bots quietos y campo sin
  dinámicas), pero el control en sí **nunca** se llama por código: siempre es la tecla, el clic o el dedo.
- Engancha `sim.step` (traza del humano en cada paso), `sim.on` (eventos), `view.frame` (fotogramas y hacia dónde mira la
  cámara en el suelo) y los `keydown`/`keyup`/`touch*` de la ventana, para medir latencias y ángulos.
- Grupos: `SOLO=teclado,tactil,limite`. `HTML_FILE=…` prueba otro HTML (así se midió el «antes» de los arreglos).
  `DATOS=…` cambia el JSON. `PRUEBA='Pásamela|touchcancel'` repite solo esas pruebas. Código de salida 1 si algo
  **falla** (`ESTRICTO=1`: también con «dudoso»).
- Salidas: consola (tabla), `docs/estudio/QA_controles.json` (resultados, latencias, errores de consola) y capturas
  `docs/estudio/img/controles_*.png`.
- Duración: ≈ 20–25 min con SwiftShader (sin GPU, 2–3 FPS; cada fotograma avanza 0,1 s de partido por el tope de `dt`).

### Límites del entorno (lo que esta prueba NO puede decir)

- **Sin GPU**: la página va a 2–3 FPS. La latencia se mide en **fotogramas dibujados** (no en ms): a 60 FPS, 1 fotograma
  = 16,7 ms. Para la cifra en ms hay que repetirla con GPU (ver «Pendiente en dispositivo real»).
- **Móvil emulado** (Chromium con `isMobile` y `hasTouch`, DPR 1): valida disposición, joystick, multitáctil y eventos,
  pero no la ergonomía real (alcance del pulgar, rechazo de la palma, gestos del sistema). Por CDP cada evento táctil
  espera a un fotograma; los «toques» de dos eventos se mandan a la vez para que duren menos que el toque corto de 0,18 s.
- **Perder el foco**: se simula con el evento `blur` de la ventana (lo que Chromium manda al cambiar de pestaña o de
  aplicación); sin `keyup`/`mouseup` de lo que se soltó fuera, como en la realidad.
- Roblox (Studio) queda fuera: sus controles son `StarterPlayerScripts` y se prueban en Studio (QA-45…QA-60).

## Resultado

Pasada final (1-12-2026, HTML regenerado, 20 min): **82 ok · 0 falla · 5 dudoso**, código de salida 0.

Antes de los arreglos (mismo script; `HTML_FILE` = HTML con el `06_ui.js` de `HEAD`): **9 fallos reales** — cámara lateral
(W A S D a 90°), `touchcancel` en las dos orientaciones, tres de perder el foco (Espacio, E y clic), dos de la pausa y el
gol con la carga puesta — más el joystick que seguía empujado tras perder el foco. Todos están arreglados (abajo).

### Tabla control → estado

| Grupo | Control | Estado | Medida (pasada final) |
|---|---|---|---|
| Teclado | W A S D relativo a la cámara · Balón | ok | error medio 0° (máx 0°) entre la entrada y la cámara; velocidad final 0°; en pantalla 3,1° (máx 14,8°, perspectiva) |
| Teclado | W A S D · Detrás | ok | 0° (máx 0°); en pantalla 3,1° |
| Teclado | W A S D · Lateral | ok (**arreglado**) | antes: 90° de error (W iba a la derecha de la pantalla); ahora 0° (máx 0,1°). En pantalla 31° de media (máx 64°): perspectiva de esta cámara alta y lejana con el Blandito lejos del centro (la cámara sigue al balón) |
| Teclado | Shift sprint | ok | correr 17,9 studs/s, sprint 24,6 (×1,37; Config ×1,375) |
| Teclado | Shift sprint continuo | ok | 7,50 s esprintando hasta energía 0 (Config: 100 / 13,33 = 7,5 s; un tambaleo por un choque en el recorrido no gasta); 0 pasos de sprint en los 0,8 s siguientes |
| Teclado | Shift parado | ok | no gasta energía |
| Teclado | Shift pegado con la energía vacía | dudoso | vuelve a esprintar 1,1–1,4 s después de vaciarse, a tirones de 0,6–1,5 s (recupera `MinToSprint` = 8 y los gasta), una y otra vez |
| Teclado | ×1 / ×2 / ×4 | ok | 0,1 / 0,2 / 0,4 s de partido por fotograma (×2,0 y ×4,0) |
| Teclado | Espacio con balón: barra y tiro | ok | 0,1 s → 42 %, 0,5 s → 67 %, 1,0 s → 100 %, 2,2 s → «sobrecarga»; barra mostrada y fuerza del tiro a ≤ 8,3 puntos (1 fotograma) |
| Teclado | Espacio: franja dorada | ok | barra «¡PERFECTO!» → tiro «perfecto» |
| Teclado | Espacio sin balón (suelto cerca) | ok | patea; mantener junto al balón = patada sola a los 0,23 s |
| Teclado | Espacio sin balón (en el aire) | ok | volea |
| Teclado | Espacio sin balón (lejos) | ok | carga con «acércate al balón», al soltar «¡Al aire!» y se limpia |
| Teclado | E toque | ok | pase directo, 1 fotograma |
| Teclado | E mantener | ok | parábola, aro y «26 m · al espacio» mientras se mantiene; pase apuntado (110 studs) al soltar; la guía se borra |
| Teclado | E sin balón («¡Pásamela!») | ok | el botón cambia a «¡Pásamela!», sale la petición y el compañero bot te la pasa a los 0,62 s (3 de 3 repeticiones) |
| Teclado | F placaje | ok | 1 placaje con 2 pulsaciones seguidas (enfriamiento 1,5 s), 1 fotograma |
| Teclado | V salto | ok | 3,7 studs; una segunda V en el aire no vuelve a saltar; 1 fotograma |
| Teclado | R catapulta | ok | empieza, carga y lanza al soltar |
| Teclado | Q / Z / X / C y 1–4 | ok | Q → Turbo, Q otra vez y 1 → nada (espera «7»), Z → Dash, X y C (🔒 3P y 6P) → nada |
| Teclado | Habilidad bloqueada | ok (**arreglado** después, ver abajo) | antes: pulsarla no decía nada (solo el candado; el motivo estaba en el `title`, que en táctil no se ve); ahora el botón pulsado hace un gesto de «no» (sin texto) |
| Teclado | T emote · H ayuda · Tab marcador · G gestos | ok | emote en pantalla; ayuda abre/cierra; marcador mientras se mantiene; rueda y 1–8 sin disparar habilidades |
| Teclado | B y 🎥 | ok | Balón → Detrás → Lateral → Balón |
| Teclado | [ ] | ok | ±1,26 rad en 0,5 s |
| Teclado | Esc y ⏸ | ok | congela `sim.t`, panel, reanuda |
| Teclado | Espacio con el foco en un botón de la barra | ok | no «pulsa» el botón (el `preventDefault` del keydown basta) |
| Ratón | Clic izquierdo | ok | carga y tira |
| Ratón | Clic derecho | ok | pase apuntado |
| Ratón | Mayús + arrastrar · botón central · rueda | ok | 100 px = 0,6 rad; rueda: distancia 1 → 1,3; sin disparar acciones |
| Ratón | Botones de la barra | ok | Tiro: mantener carga; salir del botón suelta |
| Táctil | Controles visibles | ok | ocultos en la presentación, visibles en juego (390 × 844 y 844 × 390) |
| Táctil | Botones de acción ≥ 44 px | ok | el menor: 46 px (vertical) y 48 px (horizontal) |
| Táctil | Barra superior ≥ 44 px | ok | todos ≥ 44 px |
| Táctil | Solapes | dudoso (vertical) / ok | 390 × 844: la esquina del recuadro de la habilidad Q roza 18 px² (0,8 %) de la zona del joystick; el dedo llega al botón en sus 5 puntos |
| Táctil | El dedo llega a cada botón | ok | `elementFromPoint` en el centro y 4 esquinas de los 16 botones: 5/5 |
| Táctil | Joystick flotante | ok | se centra a 0,4 px del dedo; al soltar vuelve a su sitio |
| Táctil | Zona muerta | ok | 4,5 px (< 12 % = 7,6 px) → 0; 18,9 px → 0,12 |
| Táctil | Curva `joyCurve` 1,35 | ok | 35 % del radio → 0,16 (Config 0,16); 60 % → 0,45 (0,44); velocidad 2,9 → 8 studs/s |
| Táctil | Dirección relativa a la cámara | ok | 0° de media (máx 0,1°), 2 giros de cámara × 4 direcciones |
| Táctil | Joystick al fondo = sprint | ok | > 85 % esprinta (24,6 studs/s), 70 % no, al soltar se para |
| Táctil | Tiro mantener | ok | 0,1 s → 58 %, 0,8 s → 100 % (cada evento táctil por CDP espera un fotograma: el «0,1 s» dura más) |
| Táctil | Multitáctil (correr + cargar) | ok | corre a 11,6 studs/s con la carga puesta; tira (83–92 %); el joystick sigue tras soltar el tiro |
| Táctil | Soltar fuera del botón | ok | tira y se limpia |
| Táctil | `touchcancel` en Tiro | ok (**arreglado**) | antes: carga colgada, barra visible y botón hundido para siempre |
| Táctil | Pase toque / mantener | ok | toque = directo; mantener = guía y apuntado |
| Táctil | Habilidad Q con el dedo | ok | Turbo |
| Táctil | Botón Sprint (alternar) | ok | encendido esprinta con el joystick a medias; apagado no |
| Táctil | Perder el foco con el dedo en el joystick | ok (**arreglado**) | antes: seguía corriendo (0,72) hasta el `touchcancel`; ahora 0 |
| Límite | Teclas en la presentación | ok | nada cargado, sin errores |
| Límite | W mantenida desde el saque | ok | se mueve en el mismo paso del «¡Ya!»; quieto durante la cuenta |
| Límite | Espacio mantenido desde el saque | dudoso | no empieza a cargar al «¡Ya!» (hay que volver a pulsar); por diseño, sin estado colgado |
| Límite | Espacio + E con balón | ok | sale el pase; nada colgado |
| Límite | W + D + Shift + Espacio | ok | esprinta y carga a la vez; tira |
| Límite | Blur con W + Espacio | ok (**arreglado**) | antes: barra «¡Demasiado!» colgada para siempre |
| Límite | Blur con E mantenida | ok (**arreglado**) | antes: la parábola del pase se quedaba en pantalla |
| Límite | Blur con el clic pulsado | ok (**arreglado**) | antes: el siguiente clic en cualquier sitio (p. ej. ❓) disparaba un tiro |
| Límite | Pausa con la barra cargada | ok (**arreglado**) | antes: soltar Espacio en la pausa disparaba el tiro |
| Límite | F / Q / V en pausa | ok (**arreglado**) | antes: placaje, Turbo y salto con el partido congelado |
| Límite | Gol mientras cargas | ok (**arreglado**) | antes: con Espacio mantenido hasta después del saque, la barra salía «¡Demasiado!» y al soltar: tiro 100 % «sobrecarga» |
| Límite | Desatascar + W mantenida | ok | reaparece y sigue andando con la W |
| Límite | Desatascar con `setTimeout` | ok (**arreglado** después, ver abajo) | antes: los 3 s eran de reloj, no de partido; ahora cuentan en tiempo de partido y, desde la auditoría de U-17, un saque los anula |
| Límite | Caído + Espacio | ok | 1,18 s en el suelo sin pulsar, 0,40 s pulsando (`GetUpMinDown`) |
| Límite | Aturdido | ok | velocidad 0 y sin habilidades; al pasar, corre con la W aún pulsada |

### Latencia (fotogramas dibujados desde la entrada hasta el cambio en la simulación)

| Entrada | Máx. | Media | Medidas |
|---|---|---|---|
| W A S D | 1 | 1 | 20 |
| Espacio (soltar → tiro) | 1 | 1 | 4 |
| E toque → pase | 1 | 1 | 1 |
| F → placaje | 1 | 1 | 1 |
| V → salto | 1 | 1 | 1 |
| Joystick (390 × 844 y 844 × 390), desde el `touchmove` | 1 | 1 | 16 |
| Botón Tiro (soltar → tiro) | 1 | 1 | 4 |

Toda entrada se aplica en el primer paso de simulación del fotograma siguiente (`applyInput` antes de cada `sim.step`):
a 60 FPS, ≤ 16,7 ms más el tiempo de dibujo. Error angular medio entre la dirección pedida y la cámara: **0°** en las
tres cámaras (teclado) y con el joystick; la velocidad real acaba en la dirección pedida (0°) tras ≈ 0,15 s de aceleración.

## Fallos encontrados y arreglados (`preview/src/06_ui.js`)

Todos se reprodujeron con el script sobre el HTML de antes (`HTML_FILE`) y pasan sobre el de ahora.

1. **Cámara lateral: W A S D y joystick giran 90°** — *Grave*.
   Pasos: en partido, pulsa B dos veces (📺 Cámara lateral) y mantén W. Esperado: el Blandito sube por la pantalla. Pasó:
   va hacia la derecha (90° de error en los 210 pasos medidos; también con el joystick).
   Causa: `applyInput` usa `view.yaw`, pero la cámara lateral (`View.updateCamera`, 05_render.js) mira siempre hacia −z
   y no usa `yaw`. Arreglo: con `camMode === 'side'` la referencia es −π/2.
2. **Perder el foco con Espacio, E o el clic pulsados deja la acción colgada** — *Grave*.
   Pasos: con balón, mantén Espacio (o E, o el clic izquierdo) y cambia de pestaña o de ventana; suelta fuera y vuelve.
   Esperado: nada pendiente. Pasó: la barra sigue cargando («¡Demasiado!») o la parábola del pase se queda en pantalla;
   con el ratón, el siguiente clic en cualquier sitio (también en ❓ o en la pausa) dispara el tiro.
   Causa: el `blur` solo vaciaba `this.keys`; `shootStart`/`kickStart`/`passStart` y `this.mouseAct` seguían puestos.
   Arreglo: `cancelHeld()` (nuevo) cancela las cargas sin disparar, suelta el ratón y el joystick; el `blur` lo llama.
3. **Pausa: las acciones siguen funcionando** — *Grave*.
   Pasos: con balón, mantén Espacio, pulsa Esc y suelta Espacio; o pulsa F, Q o V en la pausa. Esperado: nada. Pasó: el
   tiro sale (se ve al reanudar), y placaje, Turbo y salto se ejecutan con el partido congelado.
   Arreglo: `actionDown` no hace nada en pausa y `togglePause` cancela las cargas al pausar (`cancelHeld(true)`, conserva
   las teclas de mover).
4. **`touchcancel` en los botones** — *Grave en móvil*.
   Pasos: mantén Tiro con el dedo y que llegue una llamada o un aviso del sistema (el navegador manda `touchcancel`).
   Esperado: se cancela. Pasó: carga colgada, barra visible y botón hundido para siempre.
   Arreglo: los botones de acción escuchan `touchcancel` (→ `cancelHeld(true)`) y los de habilidad sueltan el botón.
5. **Una carga de antes del gol sobrevive al saque** — *Moderado*.
   Pasos: con balón, mantén Espacio; marca alguien; sigue con Espacio pulsado hasta después del saque y coge el balón.
   Esperado: barra vacía. Pasó: barra «¡Demasiado!» y, al soltar, tiro al 100 % con «sobrecarga».
   Causa: `shootStart` no se borra en el gol ni en la recolocación (`Sim.startKickoff`). Arreglo en la interfaz: el evento
   `kickoff` llama a `cancelHeld(true)` (vale también para faltas y descanso).
6. **Perder el foco con el dedo en el joystick** — *Leve*: el Blandito seguía corriendo hasta el `touchcancel`; ahora
   `cancelHeld()` vacía `this.stick` (si el dedo sigue ahí, el siguiente `touchmove` lo recupera).

Cambio total en `06_ui.js`: 19 líneas añadidas y 5 cambiadas (todas marcadas `[QA controles]`); nada fuera de los controles.

## Dudosos y propuestas (no arreglados: no son de una o dos líneas o no son de controles)

- **Sprint a tirones con Shift pegado** (`Config.Body.Stamina.MinToSprint` = 8, `RegenDelay` = 0,8 s): al vaciarse se
  corta bien, pero con Shift mantenido vuelve 1,1–1,4 s después y se vacía otra vez en 0,6–1,5 s, una y otra vez. Propuesta
  (Config, del diseñador): exigir soltar Shift tras vaciarse, o subir `MinToSprint` a ≈ 25.
- **Habilidad bloqueada sin aviso**: X y C con candado no dicen nada al pulsarlas; en táctil el `title` no se ve.
  Propuesta: en `actionDown('ability')`, si la ranura está bloqueada, `notice('🔒 … se desbloquea con N partidos', …, true)`.
- **Espacio mantenido desde la cuenta atrás** no empieza a cargar al «¡Ya!»: por diseño (`humanShootDown` solo carga en
  juego) y sin estado colgado; se podría arrancar la carga en el primer paso de juego si Espacio sigue pulsado.
- **Desatascar mide 3 s con `setTimeout`** (`Game.unstuck`): tiempo de reloj, no de partido; a ×4 o con pocos FPS reaparece
  en otro momento del partido y la cuenta corre aunque se pause. Propuesta: guardar `sim.t + UnstuckDelay` y comprobarlo
  en `applyInput`.
- **Roce de la habilidad Q con la zona del joystick** en 390 × 844 (18 px², 0,8 % de su recuadro): hoy el HUD queda por
  encima y el toque llega al botón, pero con `#joyzone { width: 46% }` (template.html) cualquier cambio de capas lo
  rompería. Propuesta: `#joyzone` hasta el borde izquierdo de `#abils`.
- **Sin giro de cámara en táctil**: en móvil no hay gesto para girar la cámara (solo la automática y el botón 🎥).
- El pomo del joystick se desplaza 38 px fijos (`buildTouch`), aunque el aro mida 108–130 px según la pantalla
  (cosmético).

## Arreglado después por el productor (tres de los dudosos)

Comprobado con la misma prueba (`SOLO=teclado,limite PRUEBA='Q/Z/X/C|Desatascar'`: 3 ok, 0 fallos, 0 dudosos):

| Dudoso | Arreglo | Medida |
|---|---|---|
| Desatascar medía 3 s de reloj | La espera se cuenta en tiempo de partido (respeta la pausa y ×2/×4) | reaparece a los 3,0 s de partido |
| (nuevo, visto al medir) Desatascar te dejaba encima de tu portero y apenas avanzabas | Reapareces en un hueco libre de tu línea (a más de 8 studs de cualquiera) | con W mantenida: 10,8 studs en 0,5 s (antes 1,7) |
| Habilidad bloqueada sin respuesta | El botón pulsado hace un gesto de «no» (sin texto: pantalla limpia, U-13); con movimiento reducido, un contorno | solo se mueve el botón pulsado |

Siguen como propuestas: el sprint a tirones con la energía vacía (`Body.Stamina.MinToSprint`, es una regla de juego), el roce de
18 px² entre el recuadro de Q y la zona del joystick en 390 × 844 (el toque llega al botón) y la cámara sin giro en táctil.

## Pendiente en dispositivo real (no ejecutable aquí)

1. **Latencia en ms con GPU**: en un PC con GPU, `NO_BUILD=1 node preview/tools/controltest.js` (Chromium usa la GPU si
   quitas `--use-angle=swiftshader` de `chromium.launch`); la tabla de latencias en fotogramas × 16,7 ms.
2. **Móvil de verdad** (Android con Chrome y iPhone con Safari): sirve `preview/` por la red local
   (`python3 -m http.server -d preview 8000`), abre `trapoball_preview.html` y comprueba a mano: joystick con el pulgar
   izquierdo y Tiro con el derecho a la vez; mantener Tiro y recibir una notificación (ya no se queda cargando); girar el
   móvil en partido; botones al alcance del pulgar en 6,1″ y 6,7″; que la zona del joystick no se coma el botón Q.
3. **Roblox**: los mismos casos (pausa, foco, gol con la carga, cámara) en Studio con el cliente de
   `StarterPlayerScripts`; la vista previa solo cubre su propio JS.
