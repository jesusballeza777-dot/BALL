# PROMPT 24 · Los del Estante — incorporar los personajes a TRAPOBALL

Para: Claude Code · Proyecto: TRAPOBALL (Roblox) · Sigue a: Prompts 00–23
Fuente de verdad: Biblia Vol. I + II + III con sus erratas > este prompt > las imágenes de referencia.
Etiquetas: [CANON] viene de la Biblia · [PROP] propuesta pendiente de aprobación · [HIP] hipótesis que se mide.

> Copia fiel del prompt que entregó el propietario el 30-11-2026 (guardado para el relevo entre sesiones).

## 0 · Cómo usarlo

1. Copia en la raíz del repositorio `docs/arte/referencias/` (53 imágenes y su índice), `docs/personajes/` y `.claude/agents/`.
2. Abre Claude Code en el repositorio y pega solo esto:
   «Lee completo docs/personajes/PROMPT_24.md y ejecútalo de principio a fin. Si existe docs/personajes/RELEVO.md, léelo primero y continúa desde donde se quedó.»
3. El trabajo se detiene en 6 puntos de control (§7). En cada uno revisas el tablero, apruebas o corriges y escribes «adelante».
4. Si la sesión se queda sin contexto, Claude Code habrá dejado `docs/personajes/RELEVO.md` al día. Abre una sesión nueva y pega el mismo bloque: continuará donde iba.

## 1 · Misión y resultado esperado

Incorpora a TRAPOBALL los personajes de `docs/arte/referencias/` con calidad profesional y trabajando como un equipo de diseño. Son 13 moldes, 2 variantes y 3 conjuntos de disfraz, además de 4 balones y 3 pieles de estadio.

Al terminar tendrás:

1. Una ficha de diseño por personaje.
2. El juego preparado para recibirlos: datos, inventario, validación en el servidor, tintado de equipo y biblioteca de telas.
3. Todos los personajes jugables con maquetas fieles: animados, con rostros y presentados en el Vestidor.
4. Balones y estadios vestidos.
5. Un importador que convierte la entrega de un artista 3D en arte final con una sola validación.
6. Todas las pruebas en verde y un informe final con lo pendiente.

**Honestidad sobre el arte.** No puedes modelar en 3D con la calidad de las imágenes. Construyes todo lo que rodea al arte para que, cuando un artista entregue un modelo, entrar en el juego sea importar, validar y listo. Toda maqueta provisional se llama `PH_…` y nunca se presenta como arte final.

## 2 · Tu papel y tu equipo

Eres el productor y director técnico: planificas, repartes, integras y das la cara. El equipo son seis subagentes en `.claude/agents/`:

| Subagente | Es dueño de | Puede vetar |
|---|---|---|
| director-de-arte | Fidelidad a referencias y Biblia, fichas, críticas, parecidos, encargos 3D | El aspecto |
| artista-tecnico | Pipeline, datos de moldes, telas, tintado, LOD, presupuestos, validadores, maquetas, importador, balones, estadios | Lo que no cabe en el presupuesto |
| animador | Paridad de esqueleto, mapeo a A-xx, animaciones firma, movimiento secundario, rostros | Lo que rompe una animación compartida |
| disenador-ui | Vestidor, selector de molde, giro 360°, «Así te verán en el partido», tarjetas, iconos | Lo que un niño de 8 años no entiende |
| guardian-de-juego | Hitbox, zonas reservadas, legibilidad, servidor, cero pago por ventaja | Todo: su veto es final |
| qa-rendimiento | QA-45 a QA-60, rendimiento en móvil, regresiones | Cerrar algo con pruebas en rojo |

Cómo trabaja el equipo:

- **Un tablero, una verdad.** `docs/personajes/TABLERO.md` recoge cada tarea con su dueño, estado (Por hacer · En curso · En revisión · Hecho · Bloqueado), dependencias y enlace al resultado.
- **Contratos de entrega.** Cada subagente escribe solo en sus rutas (§11). Lo que afecta a otro dueño se pide por el tablero y lo integras tú.
- **Paralelo por defecto.** Lanza a la vez los subagentes que no dependen entre sí, sobre todo los carriles de cada oleada.
- **Brief, trabajo, crítica y corrección.** Nada pasa a «Hecho» sin la crítica del director-de-arte (aspecto) y del guardian-de-juego (reglas). Cada crítica es concreta: qué falla, contra qué referencia o sección, y cómo se arregla.
- **Sin suposiciones silenciosas.** Si una referencia choca con la Biblia, gana la Biblia y el choque se anota en `docs/personajes/CONFLICTOS.md` con una propuesta.
- **Decisiones registradas.** Las decisiones D-62 a D-80 (§10) van a `docs/DECISION_LOG.md` como «pendiente de aprobación».
- **Relevo continuo.** Al cerrar cada etapa u oleada, y siempre que el contexto se esté agotando, actualiza `docs/personajes/RELEVO.md` con: lo hecho; lo pendiente; las decisiones; las rutas reales; las mediciones; los riesgos; el siguiente paso exacto.

## 3 · Qué leer, en este orden

1. `CLAUDE.md`, `docs/DECISION_LOG.md` y, si existe, `docs/personajes/RELEVO.md`.
2. Este prompt completo.
3. `docs/arte/referencias/REFERENCIAS.md` y las 53 imágenes con Read, una a una.
4. Biblia:
   - Vol. III DOC 03 §3.16–3.21 (hoja de modelo, equipaciones, expresiones, Don Relleno, siluetas) y §3.23 (estadios).
   - Vol. II DOC 03 §3.15 (presupuestos).
   - Vol. II DOC 12 §12.2, §12.4 y §12.15–12.19 (ranuras, rarezas, colecciones, legibilidad, conjuntos).
   - Vol. III DOC 02 §2.25 (animaciones A-01 a A-40).

Cómo leer las láminas:

- **Giro**: fija la silueta, las proporciones y la posición de cada pieza.
- **Despiece**: es la lista de piezas a modelar y la frontera entre molde y cosmético.
- **Poses**: dan la intención de actuación, no la pose literal.
- **Primeros planos**: definen las telas.

El fotorrealismo y la luz de estudio son inspiración. En Roblox se traducen a texturas de 512 px, mapas de normales de punto y costuras pintadas.

## 4 · Reglas que no se tocan [CANON]

| Regla | Consecuencia |
|---|---|
| Blandito de 6 studs: cabeza 2,1, brazo 2,2, manopla 0,9, piernas 1,9, centro de masa a 1,9 | Todas las fichas se miden sobre esta hoja |
| Hitbox competitiva idéntica: cápsula raíz de 2,6 × 5,6, esfera de cabeza, esferas de manoplas | Orejas, colas, alas, ropa y utilería: sin colisión, sin masa, sin consulta |
| Zonas reservadas en partido: frontal del torso, manoplas y brazalete | Toman el color y el patrón del equipo en todos los personajes |
| En partido, como máximo 3 accesorios, a no más de 0,3 studs de la silueta | Cada personaje tiene un look «de partido» |
| Efectos solo en entrada, gol y celebración | Brillos, chispas y sonidos cosméticos fuera del juego activo |
| Animaciones cosméticas fuera del juego activo, con duración fija e igual para todos | Las animaciones firma van solo en celebración, gesto, pose, victoria y derrota |
| Número en la etiqueta de la espalda; el nombre nunca va cosido | El «7» de las referencias es dinámico, con tamaño y posición canónicos |
| Daltonismo y modo de alta legibilidad (§3.17) | Funcionan igual en todos los personajes |
| Silueta reconocible en negro sobre blanco | Cada molde se distingue de los demás y de Don Relleno |
| Sin pago por ventaja, sin cajas de botín de pago, precios leídos en vivo | Al menos un molde se gana con Retales |
| Jugable sin chat; autoridad del servidor | El servidor valida todo el equipamiento |
| Presupuestos: molde con su look ≤ 4.000 / 2.000 / 800 triángulos y 512 px; accesorio ≤ 600 / 300; balón ≤ 1.200; piel de estadio ≤ 45.000 y atlas de 1.024 px | La escena en móvil se queda en ≈ 130.000 triángulos, < 150 MB, < 250 llamadas de dibujo y ≥ 30 FPS en un móvil de 2022 [HIP] |
| Coordenadas de estadio (§3.23) y campo base | Solo se visten; no se mueve nada |

## 5 · Catálogo de lo que se incorpora

Los nombres de los personajes y de las colecciones son [PROP]. Las paletas y la descripción de cada lámina están en `REFERENCIAS.md`.

### 5.1 Moldes (especies)

| ID | Personaje | Clase (§6.2) | Referencias | Look de serie y accesorios | Riesgo principal |
|---|---|---|---|---|---|
| M-00 | Blandito clásico | Cabeza | REF-01 | Equipación Tomate; «Estrellas en los Ojos» | Es el patrón de acabado para todos |
| M-01 | Oso · Remiendo | Cabeza | REF-02 a 04 | Chaleco con peto y estrella, pantalón con remiendo, botas · bufanda (cuello) · bandolera con riñoneras (cintura) | Confusión con Don Relleno (§6.13); la bandolera cruza el frontal |
| M-02 | Panda · Bafle | Cabeza | REF-05 a 07 | Chaleco de fieltro verde, camiseta de lino, pantalón con franjas · cascos de balón (cabeza) · muñequeras | Manoplas negras que pasan al color del equipo; los brazos siguen negros |
| M-03 | Conejo · Turbo | Cabeza | REF-08 a 10 | Cazadora universitaria, pantalón con franjas, zapatillas · gafas de aviador (cabeza) | Orejas largas: envolvente |
| M-04 | Gato · Ovillo | Cabeza | REF-11, 12, 20 | Chaqueta, camiseta naranja · gafas (cabeza) · bufanda con huella (cuello) · cinturón | La bufanda tapa el frontal: variante corta en partido |
| M-05 | Lobo · Colmillo | Cabeza | REF-21 a 23 | Chaqueta con huella, camiseta naranja con «X», pantalón con franja | Rayo en la frente (§6.12); melena y cola |
| M-06 | Ajolote · Axo | Cabeza | REF-24 a 26 | Sudadera azul con capucha morada, pantalón rosa | Branquias a lo ancho: inclinarlas para caber en 3,4 studs |
| M-07 | Tortuga · Brújula | Apéndice mayor | REF-27, 28 | Chaleco de explorador, rodilleras · gafas (cabeza) · mapa (utilería) | Gafas naranjas (§6.12); el caparazón tapa el número |
| M-08 | Pingüino · Pompón | Cuerpo completo | REF-29 a 31 | Gorro con pompón (cabeza) · bufanda (cuello) | No comparte el cuerpo del M-00 |
| M-09 | Reno · Cascabel | Cabeza | REF-32 a 34 | Pañuelo (cuello), chaleco de explorador, pantalón cargo · gafas (cabeza) | Nariz roja (§6.12); las astas superan 7,2 studs |
| M-10 | Robot · Tuerca | Cabeza | REF-35, 36, 40 | Chaleco rojo con «R», tramos azules; cara de pantalla | 15 expresiones como iconos cian |
| M-11 | Dragón · Brasa | Apéndice mayor | REF-37, 41 a 43 | Casaca bordada con hombreras de escamas, cinturón de estrella · diadema · fuego (utilería) | Alas; brillo continuo prohibido en el juego activo |
| M-12 | Alien · Órbita | Cabeza | REF-44 a 46 | Traje espacial plateado acolchado con parche de planeta | Antenas; parecido con el «Traje Espacial Acolchado» del catálogo |

### 5.2 Variantes de lujo y conjuntos de disfraz

| ID | Nombre | Sobre | Referencias | Contenido | Riesgo |
|---|---|---|---|---|---|
| VR-01 | Remiendo Real | M-01 | REF-38 | Corona, capa con estrellas, alas de cordón con estrellas colgantes | La capa tapa el número; la corona compite con la «Corona de Cartón» de logro |
| VR-02 | Colmillo de Hielo | M-05 | REF-39 | Chaqueta marino con cuello de cristales cian | Los cristales pasan de 0,3 studs |
| CJ-01 | Pirata · Capitán Botón | M-00 | REF-47, 48 | Sombrero de tres picos, pañuelo, parche, casaca, cinturones, botas · sable (utilería) | Sable; sombrero ancho |
| CJ-02 | Ninja · Hilván | M-00 | REF-49 a 51 | Capucha, máscara, kimono, faja, rodilleras · pergamino (utilería) | La máscara tapa la boca |
| CJ-03 | Bufón · Pirueta | M-00 | REF-52, 53 | Gorro con cascabeles, gorguera, mono bicolor · rostro de payaso (expresión) | Tono siempre amable; cascabeles sonoros |

### 5.3 Balones y estadios

| ID | Diseño | Referencia | Colección sugerida | Rareza sugerida |
|---|---|---|---|---|
| BL-01 | Estrella Clásica | REF-13 | Clásica de Liga | Común |
| BL-02 | Relámpago | REF-14 | Retales del Espacio | Épico |
| BL-03 | Escamas | REF-15 | Monstruos de Tela (conjunto con el Dragón) | Épico |
| BL-04 | Damasco de Oro | REF-16 | Torneo de Almohadas | Legendario (animación, efecto y sonido) |

Estadios: Playa (REF-17), Nieve (REF-18) y Tejado (REF-19) son la dirección de arte de las pieles del §3.23. Ya coinciden con el canon: Playa (torres de socorrista agarrables y bandas de ola), Nieve (pista de hielo central y muñecos de nieve en las esquinas), Tejado (dos cañones de fuelle simétricos por un giro de 180°).

### 5.4 Láminas que faltan

Faltan el giro de la tortuga, el giro del bufón y los despieces de VR-01 y VR-02. Las define por escrito el director-de-arte, con el animador, coherentes con las demás.

## 6 · Arquitectura [PROP]

Si encuentras algo mejor, propónlo en el primer punto de control antes de cambiar nada.

### 6.1 El molde y su regla de oro

Un personaje es la suma de tres capas: **Molde** (la especie: cabeza, hocico, orejas, cola, lienzo de rostro; ranura nueva), **Cuerpo** (la ropa, ranura canónica) y **Accesorios**.

**Regla de oro:** en los moldes de clase Cabeza, del cuello hacia abajo todos comparten exactamente la malla, las articulaciones R15 y los anclajes del M-00. Así funcionan sin retoques todas las equipaciones, Cuerpos, accesorios y animaciones A-xx.

### 6.2 Tres clases de molde

| Clase | Qué cambia | Moldes | Compatibilidad |
|---|---|---|---|
| Cabeza | Cabeza y apéndices pequeños | M-00 a M-06, M-09, M-10, M-12, VR-02 | Total |
| Apéndice mayor | Además, caparazón, alas o capa en la espalda | M-07, M-11, VR-01 | Cuerpos compatibles; la ranura de espalda queda ocupada |
| Cuerpo completo | Malla propia de cuello a pies sobre el mismo esqueleto R15 y con la misma hitbox | M-08 | Solo con Cuerpos y accesorios marcados como compatibles; el Vestidor explica el resto |

**Pingüino.** Su peto es el frontal del torso y sus aletas hacen de manoplas: las dos zonas toman el color del equipo. Si no alcanza la paridad de animación (QA-58), se aplaza y no bloquea a nadie.

### 6.3 Envolvente del molde

| Elemento | Límite |
|---|---|
| Altura total (orejas, astas, antenas) | 7,2 studs |
| Anchura | 3,4 studs |
| Cola | 1,0 stud por detrás |
| Apéndice mayor plegado | 1,4 studs de fondo |

Nada sale de la envolvente durante el juego activo (QA-46).

**Orejas bajo sombrero.** Cada accesorio de cabeza declara cómo se comporta con las orejas: **Por encima** (el sombrero se coloca entre las orejas), **Aplasta** (se usa la malla de orejas plegadas, obligatoria en los moldes con orejas) o **Incompatible** (el sombrero se oculta y el Vestidor explica por qué).

### 6.4 Versión de partido

El sistema aplica las zonas reservadas sin que el jugador haga nada. Cada personaje conserva su identidad en la cabeza, los brazos, las piernas, la espalda y sus accesorios.

- Oso: la bandolera tapa como máximo un 15 % del frontal (QA-47); si tapa más, pasa a la espalda.
- Gato: la bufanda se acorta.
- Panda: los brazos siguen negros.
- Robot: la «R» del pecho desaparece.
- Accesorios anchos (tres picos, gorro de cascabeles, cristales): usan variantes estrechas dentro de los 0,3 studs.

### 6.5 Tintado de equipo y telas

Tintado de equipo:

1. El frontal y las manoplas son MeshParts propias.
2. Antes de elegir, comprueba en create.roblox.com/docs cómo se combinan hoy MaterialVariant, SurfaceAppearance y el color de la pieza. Anota la fuente y la fecha.
3. Si el tintado directo no es fiable, usa juegos de texturas por equipo ya generados.

Biblioteca de telas compartida, con textura de detalle y normales repetibles: punto grueso; lino o arpillera; fieltro; lona; terciopelo; nailon acolchado; tela gris atigrada; cuero cosido. Las costuras (puntada de 0,15 studs) y los remiendos van pintados en la textura de cada pieza.

### 6.6 Rostro

- **Lienzo por molde.** Cada molde tiene la zona UV de ojos y boca. Las 15 expresiones se reubican en ella con la tinta del molde.
- **Reacciones automáticas obligatorias en todos los moldes (§3.18):** Espiral, Sorpresa «O», Ceño de Capitán, Estrellas y Dormilón.
- **Casos especiales:** Panda (los ojos se dibujan en crema dentro de las manchas); Robot (iconos cian en la pantalla); Ninja (todo se lee con los ojos y las cejas); Bufón (su cara de payaso es una expresión nueva que se puede equipar en cualquier molde).

### 6.7 Apéndices mayores (alas, caparazón, capa)

| Estado | Alas | Caparazón | Capa |
|---|---|---|---|
| Juego activo | Plegadas, 3,4 de ancho y 1,4 de fondo | Hasta 1,4 de fondo | Corta, por encima de la cintura |
| Entrada, gol, celebración y Vestidor | Desplegadas, hasta 6 de ancho | Igual | Completa |

- Con caparazón o capa, el número va en un parche cosido encima (QA-56).
- Las alas desplegadas pueden llevar un LOD propio de 1.200 triángulos que solo se carga fuera del juego activo.

### 6.8 Conjuntos de disfraz

El Pirata, el Ninja y el Bufón son el M-00 con un Cuerpo, accesorios y una expresión: no necesitan molde ni esqueleto nuevos. Se registran como conjuntos CJ-xx (§12.19). Cada pieza se puede equipar suelta en otros moldes, siguiendo las reglas de orejas.

### 6.9 Utilería de mano

El sable, el pergamino, el mapa y el fuego del dragón: solo aparecen en gestos, celebraciones, poses y el Vestidor; nunca en el juego activo (QA-59). No tienen colisión ni masa. El sable es de tela, con la punta redonda, y nunca se usa para golpear a otro Blandito. El fuego del dragón es un efecto de hilo y chispas de tela, solo en celebración.

### 6.10 Vestidor

- Selector de Molde, páginas de colección y giro de 360°.
- Interruptor «Así te verán en el partido»: muestra el tintado, el límite de 3 accesorios y las variantes de partido.
- Vista previa de las animaciones firma.
- Precios leídos en vivo; si no los hay, «No disponible». Se dice con claridad qué se gana jugando.
- Estados vacío, bloqueado, cargando y error, con la lista de accesibilidad del Vol. III.

### 6.11 Balones

Reglas no negociables: 8 studs de diámetro, con la misma esfera de colisión y la misma masa (PH-11). Contraste de luminancia de al menos 3:1 contra el campo base, Playa, Nieve y Tejado, medido con un script (QA-50); si falla, lleva un contorno oscuro (el caso de riesgo es el Damasco sobre la arena). Brillo solo en entrada, gol y celebración.

Uso: el balón oficial en partidas públicas y clasificatorias. Los diseños se usan en el Patio de Entreno, en servidores privados, en partidos de club (los elige el local), en celebraciones y en repeticiones. Lo valida el servidor.

### 6.12 Revisión de parecidos

| Personaje | Rasgo | Alternativas sugeridas |
|---|---|---|
| Lobo | Rayo cosido en la frente | Zigzag en la mejilla o un parche con forma de huella |
| Tortuga | Gafas o antifaz naranjas | Gafas de cuero marrón o mostaza |
| Reno | Nariz roja | Nariz de botón marrón o negra |

Para cada uno, el director-de-arte propone dos alternativas y el dueño del proyecto elige. Además, revisa todos los demás personajes. Cada molde, variante y conjunto lleva una ficha firmada (QA-57) con tres apartados: qué se comparó, qué se cambió y qué queda pendiente de la revisión legal del estudio.

### 6.13 Oso frente a Don Relleno

Don Relleno es un oso de 9 studs con un ojo de botón distinto y silbato. Remiendo nunca lleva silbato ni su gorra, mide siempre 6 studs y se distingue por la paleta y por la silueta (bufanda y bandolera). Se comprueba con las siluetas una junto a otra.

### 6.14 Estadios

Viste las tres pieles con sus referencias sin mover ninguna coordenada del §3.23 y manteniendo la simetría (QA-21). Respeta el presupuesto: ≤ 45.000 triángulos, atlas de 1.024 px y público con instancias o impostores 2D en móvil. El campo sigue siendo la zona más clara de la escena, también en el Tejado de noche. Mídelo.

### 6.15 Colecciones y variantes

| Colección | Contenido |
|---|---|
| Los del Estante (nueva) | Oso, Panda, Conejo, Gato, Lobo, Ajolote, Tortuga |
| Invierno de Lana (nueva, de temporada) | Pingüino y Reno; solo en la temporada de invierno, nunca en un pase de verano |
| Retales del Espacio | Robot y Alien. El traje del alien se distingue del «Traje Espacial Acolchado» o pasa a ser una variante suya |
| Monstruos de Tela | Dragón, en conjunto con BL-03 |
| Baúl de Disfraces (nueva) | Pirata, Ninja y Bufón: lo que los Blanditos encuentran en el baúl del trastero del tutorial |

- **Variantes VR-xx.** Mismo esqueleto y misma hitbox. Remiendo Real encaja como Legendario y su corona se distingue de la «Corona de Cartón», que sigue siendo solo ganable. Colmillo de Hielo encaja como Épico.
- **Antenas.** Las «Antenas de Limpiapipas» del catálogo, en el alien, son «Incompatibles» o sustituyen a sus antenas; lo decide el director-de-arte.

## 7 · Plan de ejecución

Tres etapas y seis puntos de control. En cada punto de control: actualiza `TABLERO.md`, `CHANGELOG.md` y `RELEVO.md`; escribe un resumen de 10 líneas o menos con lo que necesito aprobar; detente.

### Etapa A · Cimientos

**A1 · Reconocimiento y plan** (modo plan, sin código). Inventaría el repositorio (estructura, inventario, DataStore, Vestidor, rig, animaciones y pruebas). Comprueba en la documentación de Roblox las APIs que vas a usar. Escribe `PLAN.md`: acepta o mejora el §6, señala los riesgos y adapta las rutas del §11. Crea `TABLERO.md` con todas las tareas, `CONFLICTOS.md` y `RELEVO.md`.

▶ **Punto de control 1:** plan y arquitectura.

**A2 · Fichas** (director-de-arte, en paralelo por personaje; críticas del guardian-de-juego y del animador):

1. Un script en `tools/arte/` extrae la paleta de cada referencia, descontando fondo y sombras, y la ajusta a la paleta del juego si ΔE < 6.
2. Una ficha en `docs/personajes/fichas/` por cada molde, variante y conjunto, con: clase; medidas en studs sobre la hoja de modelo; envolvente; paleta y telas; despiece clasificado en Molde, Cuerpo o Accesorio, con su ranura; versión de partido, con el % del frontal que tapa cada pieza; lienzo de rostro; comportamiento con sombreros; utilería; tres frases de personalidad; animaciones firma con su ranura; colección y rareza sugeridas.
3. Las láminas que faltan (§5.4), definidas por escrito.
4. La revisión de parecidos (§6.12), con dos alternativas para cada rasgo de riesgo.
5. La figura `docs/img/siluetas_moldes.svg` con todos los moldes y Don Relleno en negro sobre blanco.
6. Encargos para el artista 3D en `docs/personajes/encargos/ENC-<ID>.md`, cada uno con: piezas; triángulos por LOD; texturas; esqueleto R15 (con huesos extra solo para orejas, cola y alas); nombres de archivos y de huesos; formato FBX; qué validará el importador.

▶ **Punto de control 2:** fichas, nombres, alternativas de parecido y decisiones D-62 a D-80.

**A3 · Sistema** (artista-tecnico, revisado por el guardian-de-juego):

- `MoldDefinition` con todos los moldes, variantes y conjuntos. Debe admitir desde el principio las tres clases, la envolvente, los anclajes por molde, el lienzo de rostro, las reglas de orejas, los apéndices plegados y desplegados, el número sobre capa o caparazón, las compatibilidades del cuerpo completo, las variantes sobre su molde base y los conjuntos con piezas sueltas.
- Inventario: ranura Molde, con M-00 por defecto.
- Migración de DataStore con número de versión y prueba de ida y vuelta (QA-52).
- Validación en el servidor: molde poseído, 3 accesorios en partido, compatibilidades y utilería fuera del juego activo.
- Tintado de equipo y biblioteca de telas. Daltonismo y alta legibilidad funcionando.
- Interruptor `moldes_activos`, apagado por defecto. Apagado, el juego se comporta exactamente como antes.
- Pruebas en verde: QA-46 (que incluye QA-05), QA-47, QA-48 y QA-52. Las demás, esbozadas.

▶ **Punto de control 3:** sistema terminado.

### Etapa B · Los personajes cobran vida, por oleadas

Hay cuatro carriles en paralelo por oleada. Cada carril recorre en orden maqueta → animación y rostro → Vestidor → crítica. Lo común (movimiento secundario, pantallas del Vestidor) se hace una sola vez, antes o junto a la oleada 1.

| Oleada | Contenido |
|---|---|
| 1 | Oso, Panda, Conejo, Gato |
| 2 | Lobo, Ajolote, Reno, Robot |
| 3 | Tortuga, Dragón, Remiendo Real, Colmillo de Hielo |
| 4 | Alien, Pirata, Ninja, Bufón |
| 5 | Pingüino (el más arriesgado; nunca bloquea a los demás) |

En cada carril:

1. **Maqueta** (artista-tecnico): `PH_` con las medidas de la ficha, el cuerpo compartido (salvo el pingüino), las telas, la paleta, las zonas reservadas separadas y LOD de 4.000, 2.000 y 800 triángulos. Orejas «Aplasta», apéndices plegados y desplegados, y el número dinámico. Si hay Blender, mallas generadas con bpy y exportadas a FBX con R15. Si no, piezas en Studio.
2. **Animación y rostro** (animador): paridad A-01 a A-40 sin retoques (QA-45, automática); cada pose de referencia, relacionada con su A-xx o con su ranura cosmética; animaciones firma de prueba (blocking), con duración fija y especificaciones para el animador final; despliegue de alas, capa y caparazón; movimiento secundario solo en el cliente (orejas, cola, flecos, cascos, cascabeles), con muelles amortiguados y apagado en gama baja; las orejas propias se vuelven transparentes si la cámara está cerca; las 15 expresiones y las reacciones automáticas.
3. **Vestidor** (disenador-ui): el §6.10 completo, con iconos de molde y miniaturas de tienda y de colección.
4. **Crítica** (director-de-arte + guardian-de-juego): rondas de corrección contra la ficha y las referencias, hasta que no quede nada bloqueante.

Cierre de cada oleada (qa-rendimiento): con `moldes_activos` encendido solo en pruebas, un partido de 8 jugadores con moldes mezclados y 3 accesorios cada uno, en un móvil emulado. Se miden FPS, triángulos, memoria y llamadas de dibujo. Deben estar en verde QA-45 a QA-49, QA-53 a QA-56, QA-58 a QA-60 (las que apliquen a la oleada) y QA-05. Informe en `docs/personajes/informes/`, con capturas si el entorno lo permite.

▶ **Punto de control 4:** al terminar la oleada 1. Revisas el resultado y, si apruebas, las oleadas 2 a 5 siguen sin parar. Solo te detienes en una de ellas si aparece un bloqueo o un conflicto nuevo con la Biblia.

### Etapa C · Balones, estadios, importador y cierre

Tres frentes en paralelo:

1. Balones (§6.11).
2. Estadios (§6.14).
3. Importador de arte final (artista-tecnico + qa-rendimiento): plugin de Studio o script en `tools/arte/` que recibe el FBX del artista. Comprueba: nombres; huesos idénticos al M-00, salvo los extra permitidos; triángulos por LOD; tamaño de las texturas; anclajes; envolvente; zonas reservadas separadas; que los apéndices no tengan colisión. Emite un informe legible y, si todo pasa, sustituye la maqueta `PH_` sin tocar los datos. Pruébalo con dos maquetas: una correcta y otra estropeada a propósito, que debe fallar con mensajes claros.

▶ **Punto de control 5:** balones, estadios e importador.

Cierre de calidad: QA-45 a QA-60 en verde, más la regresión completa; prueba de rendimiento definitiva (8 personajes mezclados, balón cosmético y estadio con piel); silueta a 40 studs de distancia; repaso de US-63 a US-70; revisión final del guardian-de-juego contra el §12; `docs/personajes/INFORME_FINAL.md` con el estado de cada pieza (maqueta o final) y de cada prueba, las mediciones, las decisiones aprobadas y las pendientes, los riesgos, los encargos priorizados al artista 3D y al animador, y los pasos para encender `moldes_activos` con seguridad (pruebas previas, métricas que vigilar y cómo apagarlo).

▶ **Punto de control 6:** final. El interruptor sigue apagado en producción; su encendido lo decide el propietario.

## 8 · Pruebas

| ID | Comprueba | Pasa si | Gravedad |
|---|---|---|---|
| QA-45 | Paridad de animación | A-01 a A-40 sin desajustes en todos los moldes | Bloqueante |
| QA-46 | Hitbox y envolvente | Hitbox idéntica a la del M-00 (incluye QA-05); nada fuera de la envolvente | Bloqueante |
| QA-47 | Zonas reservadas | Frontal, manoplas y brazalete del equipo; nada tapa más del 15 % del frontal | Bloqueante |
| QA-48 | Daltonismo y alta legibilidad | Funcionan en todos los personajes | Bloqueante |
| QA-49 | Límites de partido | Como máximo 3 accesorios; sin efectos fuera de entrada, gol y celebración | Bloqueante |
| QA-50 | Contraste del balón | ≥ 3:1 frente a los cuatro campos | Bloqueante |
| QA-51 | Rendimiento | ≥ 30 FPS; ≈ 130.000 triángulos; < 150 MB; < 250 llamadas de dibujo [HIP] | Bloqueante |
| QA-52 | Datos | La migración conserva todos los inventarios; M-00 por defecto | Bloqueante |
| QA-53 | Silueta | Todos los moldes y Don Relleno se distinguen en negro sobre blanco | Mayor |
| QA-54 | Sombreros | Cada accesorio de cabeza se ve bien en todos los moldes (orejas, astas, branquias, antenas) | Mayor |
| QA-55 | Apéndices mayores | Plegados en el juego activo; desplegados solo en entrada, gol, celebración y Vestidor | Bloqueante |
| QA-56 | Número visible | Se lee de espaldas con capa, caparazón o cualquier accesorio de espalda | Bloqueante |
| QA-57 | Parecidos | Ficha de revisión firmada por cada molde, variante y conjunto | Bloqueante |
| QA-58 | Cuerpo completo | El pingüino cumple A-01 a A-40, las zonas reservadas y la hitbox | Bloqueante |
| QA-59 | Utilería | Nunca en el juego activo ni con colisión | Bloqueante |
| QA-60 | Conjuntos | 15 expresiones, zonas reservadas y piezas sueltas equipables | Mayor |

## 9 · Historias de usuario

| ID | Historia |
|---|---|
| US-63 | Elijo un molde y veo cómo quedará en el partido antes de equiparlo |
| US-64 | Con 8 años, reconozco a mis compañeros por el color aunque lleven moldes distintos |
| US-65 | Sin gastar dinero, consigo al menos un molde jugando |
| US-66 | Con daltonismo, distingo los equipos con cualquier personaje |
| US-67 | Como capitán de club, elijo el balón de nuestros partidos de club |
| US-68 | En móvil juego a 30 FPS aunque los 8 lleven moldes y accesorios |
| US-69 | Como artista 3D, entrego un FBX y recibo un informe claro de lo que falla |
| US-70 | Mi sombrero favorito queda bien en mi conejo, y el sombrero pirata en mi lobo |

## 10 · Decisiones (todas pendientes de aprobación)

| ID | Decisión | Sección |
|---|---|---|
| D-62 | Ranura Molde; cuerpo compartido de cuello hacia abajo | §6.1 |
| D-63 | Método de tintado de equipo | §6.5 |
| D-64 | Biblioteca de telas compartida | §6.5 |
| D-65 | Cosméticos de balón | §6.11 |
| D-66 | Dónde se usan los balones cosméticos | §6.11 |
| D-67 | Envolvente del molde | §6.3 |
| D-68 | Orejas bajo sombrero | §6.3 |
| D-69 | Nombres de personajes y colecciones | §5, §6.15 |
| D-70 | Movimiento secundario solo en el cliente | §7 B |
| D-71 | Al menos un molde ganable con Retales; ninguno solo en cajas | §4 |
| D-72 | Tres clases de molde | §6.2 |
| D-73 | Apéndices mayores plegados en el juego activo | §6.7 |
| D-74 | Variantes VR-xx | §6.15 |
| D-75 | Revisión de parecidos | §6.12 |
| D-76 | Reparto de personajes en colecciones | §6.15 |
| D-77 | Producción por oleadas | §7 B |
| D-78 | Conjuntos de disfraz CJ-xx | §6.8 |
| D-79 | Utilería de mano fuera del juego activo | §6.9 |
| D-80 | Colecciones nuevas: Los del Estante, Invierno de Lana y Baúl de Disfraces | §6.15 |

## 11 · Rutas y propiedad

| Ruta | Dueño |
|---|---|
| `docs/personajes/` (PLAN, TABLERO, CONFLICTOS, CHANGELOG, RELEVO, INFORME_FINAL, fichas, encargos, informes) | Productor; las fichas y los encargos, el director-de-arte |
| `docs/arte/referencias/` | Solo lectura |
| `tools/arte/` (paletas, validadores, importador, generadores de maquetas) | artista-tecnico |
| Datos de moldes, variantes, conjuntos, balones y telas | artista-tecnico, revisado por el guardian-de-juego |
| Animaciones y rostros | animador |
| Interfaz del Vestidor | disenador-ui |
| Pruebas QA-45 a QA-60 | qa-rendimiento |

Respeta la estructura, el estilo y las convenciones de los prompts 00–23 y de `CLAUDE.md`. Si una ruta no encaja, adáptala y anótalo en el PLAN.

## 12 · Lo que no harás

- Cambiar física, tiempos, hitbox, reglas o coordenadas de estadio.
- Poner precios en el código, vender un molde solo en cajas o dar ventaja a cualquier personaje, ni siquiera de tamaño aparente, sonido o camuflaje con el campo.
- Encender `moldes_activos` en producción.
- Presentar maquetas `PH_` como arte final.
- Copiar logotipos, marcas o personajes ajenos.
- Usar la utilería para golpear o fuera de los momentos permitidos.
- Tocar los otros 9 juegos de la lista de experiencias.
- Cerrar un punto de control con pruebas bloqueantes en rojo o sin las críticas de arte y de juego. Si una prueba no se puede ejecutar en este entorno, dilo y deja preparado cómo ejecutarla.
