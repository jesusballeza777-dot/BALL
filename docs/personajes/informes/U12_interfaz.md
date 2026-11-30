# U-12 · Interfaz «Los del Estante» (vista previa) · prompt 24

Petición del propietario (30-nov-2026, U-12): todo, «incluso la misma pantalla introductoria», debe basarse en los diseños
nuevos (láminas de `docs/arte/referencias/`): juguetes de tela hechos a mano en una estantería. La interfaz era la de U-08
(neón azul noche, «Proyecto Alejandría»). Ahora es de tela.

**No cambia la jugabilidad ni la economía**: precios, rarezas y formas de conseguir las cosas siguen igual. Tampoco cambian
los ids ni los atributos que usan el código, las pruebas y el jugador automático (`#play`, `#ready`, `#go`, `#back`,
`.chip[data-grp][data-val]`, `.act[data-a]`, `.ab[data-i]`, `.tabb[data-t]`, `.vcard[data-fig]`, etc.), ni lo que hace cada botón.

## Lenguaje visual
| Pieza | Antes (U-08) | Ahora (U-12) |
|---|---|---|
| Fondo | degradado azul noche | **arpillera clara** (trama en CSS) y **madera** en la barra superior de cada pantalla |
| Título | logotipo neón (imagen) + «TRAPO/BALL» en cursiva | **letras de fieltro cosidas** (SVG en línea): fieltro rojo y mostaza sobre un fondo crema, pespunte en el borde y la «O» convertida en un **botón de costura** de 4 agujeros |
| Escaparate del inicio | foco violeta | **balda de la estantería**: fondo de arpillera, tabla de madera y marco; nombre en una **etiqueta colgante** |
| JUGAR | lingote dorado brillante | gran **parche de fieltro mostaza** con pespunte marrón |
| Paneles y secciones | cristal azul con brillo cian | **lona acolchada** (rombos) con **costura discontinua de hilo ocre**; título en una **cinta de fieltro rojo** |
| Fichas (chips) elegidas | cian claro con el título oscuro (casi ilegible) | **mostaza con pespunte rojo marcado y ✔** (tinta sobre mostaza: 11:1) |
| Accesos del inicio | baldosas azules | **retales** de telas distintas (lona, vaquero claro, fieltro verde, mostaza, rosa) |
| Marcador | cajas brillantes | **etiquetas cosidas**: fieltro oscuro del color del equipo con su dibujo (rayas / lunares) y el reloj como la **etiqueta trasera con número** del Blandito |
| Botones de acción | cuadrados con degradado | **botones de abrigo forrados**: redondos, con reborde y costura circular, cada acción con su fieltro |
| Habilidades | círculos violeta que laten | botones forrados; «lista» = **aro mostaza fijo** (sin pulso), activa = mostaza, bloqueada = gris con 🔒 y los partidos que faltan |
| Minimapa | rectángulo verde | **tapete de fieltro verde** con líneas cosidas (discontinuas) y marco de madera |
| Avisos, guía, reto, ayuda, propuesta, marcador (Tab) | píldoras oscuras y paneles azules | **etiquetas de lona** con pespunte y borde de tinta (se separan bien de la arena de la cancha) |

Tipografía: la misma que ya cargaba la página (Fredoka para títulos, Nunito para texto); se deja de usar Exo 2 en cursiva.
Texturas: degradados CSS (lona, arpillera, madera, acolchado) y un ruido SVG en línea para el fieltro. Sin imágenes externas.

## Archivos
- `preview/template.html`: capa «[U-12] Tema "Los del Estante"» al final del CSS (variables, texturas, inicio, pantallas,
  presentación, pausa, resultados, HUD, Vestidor y reducir movimiento). Las variables de U-08 (`--panel`, `--txt`, `--gold2`…)
  se reasignan al mundo de tela, así las reglas anteriores heredan la piel sin tocarlas una a una.
- `preview/src/06b_screens.js`: título `FELT_LOGO()` (SVG con `role="img"` y `aria-label="TRAPOBALL"`; `textLength` fija el
  ancho aunque la fuente no cargue) en lugar de la imagen neón; marcador final y tabla de resultados con el tono oscuro de cada
  equipo; `applySettings` pone la clase `.rm` en `#app` cuando «Reducir movimiento» está activado en el juego.
- `preview/src/06_ui.js`: marcador y tarjetas de la presentación con `--td` (tono oscuro del equipo); `aria-label` en la barra
  de herramientas; ❔ → ❓ (el blanco no se veía sobre la lona); subtítulo de Rombo con texto en tinta; nombre del estadio con
  tilde en la presentación; minimapa con fieltro verde y líneas discontinuas.
- El **Vestidor** (U-11) solo cambia de piel: estructura, giro de 360°, «Así te verán en el partido», ficha y estados
  (cargando, vacío, error, bloqueado) siguen igual.

## Accesibilidad (Vol. III)
- **Contraste AA**: auditoría automática de todos los textos sobre fondo liso en 18 vistas (inicio, 10 pantallas, Equipación,
  ventana modal, cofre abierto, presentación, HUD, pausa y resultados) a las 7 resoluciones: **0 fallos**. Los colores vivos de
  los equipos (#e8483b, #2f8fe0) no llegan a 4,5:1 con texto blanco, así que el marcador, la presentación y los resultados usan
  su tono oscuro (`dark` de la Config: 8:1 y 8,7:1) y el color vivo queda como franja o dibujo.
- **44 px**: todos los botones miden ≥ 44 × 44 px a 320, 360, 390, 667 × 375, 844 × 390, 1280 × 720 y 1920 × 1080 (antes no:
  barra de herramientas 31–40 px, cerrar de la ventana 34 px, «Cambiar» 30 px, comprar 30 px, «Ya sé jugar» 16 px, habilidades
  40 px a 320). En móvil vertical la barra de herramientas pasa a una rejilla de 3 × 2 bajo el marcador; en horizontal, a 2 × 3.
- **Nada solo por color**: elegido = ✔ y pespunte rojo marcado; ronda actual ▶, superada ✔; resultado de cada ronda ✔ / ✖;
  medalla conseguida ✔; rareza con su nombre (y un punto de color); sprint fijado ✔; habilidad bloqueada 🔒 + partidos.
- **Reducir movimiento**: se respeta `prefers-reduced-motion` y, además, el ajuste del juego (clase `.rm`: sin animaciones ni
  transiciones en la interfaz).
- Foco visible: aro de tinta con halo mostaza en todos los botones.

## HUD y rendimiento
- Cobertura del HUD (suma de las cajas visibles: marcador, minimapa, herramientas, acciones, habilidades, joystick, resistencia,
  guía, reto y aviso): **móvil 390 × 844: 29,7 % (antes 29,7 %) · escritorio 1280 × 720: 13,5 % (antes 13,6 %)**. Para no tapar
  más con las herramientas de 44 px: joystick de 120 px en móvil, habilidades de 46 px y minimapa de 178 px en escritorio.
- Sin animaciones permanentes en el HUD: se quitan los pulsos de «habilidad lista» y de «¡Pásamela!» (animaban `box-shadow`
  en bucle). Las texturas son imágenes estáticas (se rasterizan una vez).
- Capas: el cartel de gol y el «momento» quedan por encima de la guía; la ayuda, la propuesta, el marcador (Tab) y la rueda de
  gestos, por encima de todo lo demás del HUD.
- Arreglado de paso: a 320 px el marcador y sus iconos se salían por los lados; en móvil el aviso se solapaba con el minimapa
  (lo marcaba `ovl.js`) y se partía en dos líneas por quedarse con media pantalla.

## Pruebas
- `python3 scripts/build_preview.py` y `node --check` de `06_ui.js` y `06b_screens.js`: correctos.
- `play/ovl.js`: JUGAR visible, sin desplazamiento horizontal y **sin solapes del HUD en las 7 resoluciones** (antes: aviso ×
  minimapa a 320, 360 y 390).
- `play/flow2.js` (original): ya fallaba **antes** de U-12 por dos motivos ajenos a la piel (comprobado con la versión
  anterior compilada aparte): (1) toca la habilidad cuando la simulación sigue en «Saque» (con SwiftShader 3,5 s reales son 2 s
  de partido) y (2) busca `.item[data-id=fig_zafiro]`, que no existe desde el selector de moldes de U-11.
  Copia adaptada `play/u12_flow2.js` (espera al saque, elige con `.vcard` + `#vEquip` y lleva cada elemento del Vestidor al
  borde inferior antes de tocarlo, porque en móvil su escaparate fijo tapa lo que Playwright desplaza arriba): **31 de 33**.
  Los 2 fallos (tienda: falta la medalla «Coleccionista», +100 Retales y +10 gemas) también salen con la versión anterior:
  dependen del recuento de personajes, no de la interfaz. `gol_rayos` falla de vez en cuando por tiempos (efectos 3D).
- `node preview/tools/metatest.js` (87) y `node preview/tools/simtest.js`: correctos.
- Auditoría propia `play/u12_audit.js` (contraste, 44 px, desplazamiento horizontal y solapes entre botones): todo bien salvo
  el pie fijo de resultados a 320 × 568, que tapa «Estadísticas del partido» hasta que se desplaza (era así antes).

## Capturas (`docs/personajes/informes/img/`)
`U12_ui_{antes|despues}_{inicio|presentacion|hud|partida|vestidor|ajustes}_{movil|pc}.png` (móvil 390 × 844 táctil y
escritorio 1280 × 720).

## Pendiente o para revisar
- **Iconos dibujados en `05h_icons.js`** (corona, moneda, cofres, escudos, copas) y el **disco de la peana** del escaparate
  (`05e_cosmetics.js`) siguen con el brillo de U-08. No son archivos de este carril.
- Falta anotar la decisión en `docs/DECISION_LOG.md` (paso de U-08 a U-12 en la interfaz; tonos oscuros del equipo para AA).
- `flow2.js` necesita ponerse al día con el Vestidor de U-11 (ver arriba) o usar la copia adaptada.
