# B · Vestidor de personajes (vista previa) · prompt 24 §6.10, US-63, US-64 y US-66

Carril «Vestidor» del disenador-ui. Se ha hecho solo en la vista previa del navegador (`preview/src/06b_screens.js` y
`preview/template.html`). **La economía no se ha tocado**: en lo nuevo no hay precios, rarezas ni forma de obtención.

## Qué hay
Inventario → pestaña **Personajes** (`scr_personajes`; las demás pestañas siguen como estaban):

1. **Selector** de los 18 moldes de `C.Molds` (vía `MOLD_FIGS`): tarjetas con miniatura 3D (`Snap`), nombre, especie y
   colección, agrupadas por colección en el orden de la Config (Clásica de Liga, Los del Estante, Invierno de Lana,
   Retales del Espacio, Monstruos de Tela, Baúl de Disfraces). Fichas de colección («páginas») para filtrar. Las variantes y
   los disfraces llevan la etiqueta «Variante» o «Disfraz». Marca discreta «maqueta» en cada tarjeta, «Maqueta provisional» en
   el escaparate y una nota arriba (son PH_, no arte final).
2. **Tocar una tarjeta solo enseña** el personaje (US-63); el botón **«Elegir a …»** del escaparate lo equipa
   (`Profile.equip('personaje', …)`); si ya lo llevas: «✔ Lo llevas puesto».
3. **Giro de 360°**: arrastre con dedo o ratón (con captura de puntero: el giro sigue aunque el dedo salga del lienzo; si el
   gesto es vertical, desplaza la página), botones ⟲ ⟳ (45°) y flechas del teclado con el escaparate enfocado (Inicio = de
   frente). El giro automático se para al tocar y no existe con «reducir movimiento». El encuadre se recalcula con la altura
   real del escaparate para que quepa la envolvente de 7,2 studs y el botón no tape al personaje.
4. Interruptor **«Así te verán en el partido»** (`role="switch"`, con texto Sí/No): viste con `look.match = true`
   (como máximo 3 accesorios, variantes estrechas), deja elegir equipo (Tomate con rayas / Cielo con lunares: nombre, dibujo y
   color, nunca solo color: US-64 y US-66), pliega alas y recoge la capa (se despliegan al celebrar) y guarda la utilería de
   mano. Debajo, lo que cambia: colores del equipo, «se ven X de Y accesorios», apéndice y mismo tamaño de choque.
5. **Ficha** bajo el escaparate: especie, clase (Cabeza / Apéndice mayor / Cuerpo completo, en palabras de niño),
   sombreros (Encima / Aplasta las orejas o los cuernos / No se puede, con el porqué según orejas, astas o antenas; aviso si tu
   sombrero se guardará), colección, tipo (M-xx, VR-xx, CJ-xx) y láminas de referencia. Las tildes que la Config guarda sin
   ellas (Brujula, Pompon, Clasica…) se ponen al mostrar.
6. **Estados**: cargando (escaparate con aviso y miniaturas con indicador de carga), vacío (colección sin personajes, con
   «Ver todas»), error (sin WebGL o contexto perdido: aviso, «Reintentar» y se puede seguir eligiendo; «sin imagen» en las
   miniaturas), bloqueado (tarjeta oscurecida, «🔒 Aún no lo tienes», botón desactivado; ahora mismo los 18 son de salida).
   Para forzarlos en pruebas: `__tb.vForce = 'cargando' | 'vacio' | 'error'`.

En móvil vertical (≤ 720 px de ancho y ≥ 600 px de alto) el escaparate y el interruptor se quedan fijos arriba mientras se
recorre el selector. En escritorio, la columna del escaparate es fija y se desplaza por dentro.

## Accesibilidad (Vol. III)
- Todos los botones de la pantalla miden ≥ 44 × 44 px, también «Volver» y los contadores de la barra (antes, 39–40 px).
- Contraste: ningún texto sobre fondo liso queda por debajo de AA (medido con un script); los textos sobre degradado son
  claros sobre azul noche u oscuros sobre oro.
- Ningún estado depende solo del color: elegido («👁 Lo estás viendo» y borde más grueso), puesto («✔ Lo llevas»), filtro
  activo (✔), equipo (✔, nombre y dibujo), interruptor (posición y «Sí/No»).
- Pestañas con `role="tab"`, filtros con `aria-pressed`, equipos con `role="radio"`, ficha con `aria-live` y foco visible.

## Pruebas (Playwright, Chromium con SwiftShader)
- 320 × 640, 360 × 740 y 390 × 844 (táctil) y 1280 × 800: sin desplazamiento horizontal, sin solapes entre las capas del
  escaparate, sin texto recortado (los 18 personajes, en las dos vistas, a 320 px), objetivos ≥ 44 px y sin errores de consola.
- Giro: 120 px de dedo = +1,6 rad; un deslizamiento vertical desplaza la página (186 px) sin girar; un arrastre de ratón que
  sale del lienzo sigue girando; ⟳ = 45°; ← = 22,5°.
- Apéndices: Brasa y Remiendo Real a 1 en el Vestidor, a 0 en la vista de partido y abiertos al celebrar; el mapa de
  Brújula y el sable de Capitán Botón se ocultan en la vista de partido.
- Reintentar desde el error vuelve a montar el escaparate; 12 aperturas seguidas sin errores falsos; Elegir equipa;
  la pestaña Equipación sigue funcionando. `node preview/tools/metatest.js`: 87 comprobaciones correctas.

Capturas en `docs/personajes/informes/img/`: `vestidor_{320,360,390,1280}_inicio.png`, `vestidor_{320,360,390,1280}_partido.png`,
`vestidor_{320,360,390}_selector.png`, `vestidor_1280_ficha.png`, `vestidor_m11_{vestidor,partido}.png`,
`vestidor_vr01_{vestidor,partido}.png` y `vestidor_390_estado_{cargando,vacio,error}.png`.

## Pendiente
- **Contrato con el animador** (`05l_anim_moldes.js`): su escaparate despliega siempre el apéndice y enseña la utilería. El
  Vestidor no toca su archivo: envuelve `m.appendix.setOpen` con un tope y marca `sc.matchView` y `m.appendix.hold` (0 | 1).
  Lo limpio es que `showcaseTick` use `driveAppendix(m, S, sc.matchView ? 0 : 1)` y oculte la utilería con `sc.matchView`;
  la pose de «sujetar» (`S.hold`) se sigue viendo sin la utilería.
- Vista previa de las **animaciones firma** (§6.10): ahora «Celebrar» lanza la celebración equipada (o la firma, si el
  animador la pone por defecto); falta un botón propio de «firma».
- **Economía** (precios en vivo o «No disponible» y qué se gana jugando): al final del prompt 24, como se pidió.
- **Roblox**: `UI/Screens/Vestidor.luau` y las claves de `Shared/Content/Strings.luau` (es, en, pt) de estos textos están
  sin hacer; en este encargo solo se podía escribir en la vista previa.
- `Showcase.setLooks` no libera la figura anterior (cambiar de equipo o de vista la rehace): poca memoria, pero conviene
  liberarla en `05e_cosmetics.js`.
