# U-16 · Efectos más vivos y peligros de estadio (artista técnico, 1-12-2026)

Petición del propietario: «diseños un poquito más 3D, más vívidos; efectos más llamativos» (rayos más grandes y fuertes,
lava realista, setas con viveza, piedras bonitas, cañones…) y «demasiados objetos durante el campo». Estilo: sigue siendo el
mundo de juguetes de tela de «Los del Estante» (pespuntes, fieltro, botones), con más volumen, brillo, contraste y movimiento.
Nada cambia la jugabilidad: radios, tiempos y posiciones los fija el simulador; aquí solo se dibujan.

## Qué cambió

| Efecto | Antes | Ahora | Archivo |
|---|---|---|---|
| **Rayos** (habilidad Rayo, artefacto/habilidad Tormenta, modo Tormenta, peligro Rayos) | Línea de 1 px de 14 puntos y una esfera | Rayo-cinta orientado a la cámara con zigzag (puente browniano: siempre acaba en el punto exacto), 4 ramas que se afinan, parpadeo real (golpe, apagón, re-golpe con otro zigzag), sale de la nube más cercana que se ilumina por dentro; **destello**: luz puntual breve que ilumina la escena y aclara el cielo; impacto con dos ondas, chispas de luz, retales encendidos, humo, temblor de cámara según distancia y **marca chamuscada** (5 s) | `05i_u09fx.js` (`VfxBolts`, `u9Bolt`, `vfxImpact`) |
| Nubes y cielo de tormenta | 7 esferas sobre el balón | Nubes de guata (más oscuras abajo); 3 grandes del cielo para el modo Tormenta, la tormenta de agua y los peligros de rayos que **van hacia donde va a caer el rayo**; la escena se oscurece un poco (luz, cielo y niebla) mientras dura. Nunca tapan: se vuelven transparentes si la cámara está cerca o si quedan entre la cámara y el balón | `05i_u09fx.js` (`vfxCloud`, `vfxStormTick`) |
| Aviso de rayo | Anillo amarillo | **Marca de puntadas que se llena** (relleno que crece hasta el borde), anillo que gira y late cada vez más rápido, flechas hacia dentro y **columna de luz** fina que se ve de lejos | `05i_u09fx.js` (`VfxMarks`, reutilizada por 05o) |
| **Lava** (modo «El suelo es lava», charcos de los meteoros del Volcán, charcas del decorado del Volcán) | Disco de fieltro con capas | Shader propio: corteza oscura en placas (Voronoi que se mueve) con **grietas incandescentes que laten**, centro fundido que fluye, borde irregular que **nunca pasa del radio** (lo que se ve quema), dobladillo de puntadas; piedras de basalto en el borde con el reflejo naranja abajo, **burbujas que crecen y revientan** (chispas), humo oscuro que sube, columna y halo de calor; aparece y se enfría al irse | `05i_u09fx.js` (`vfxLavaMat`, `vfxLavaPool`, `vfxLavaTick`), `05m_estadios.js` (charcas del Volcán) |
| **Setas** | Media esfera achatada y lunares pintados | Sombrero abombado (torno) con el borde vuelto, **lunares de fieltro en relieve** (instanciados), tallo con barriga y curva, falda, láminas debajo; **color saturado por estadio** (rojo, azul hielo, magenta neón, violeta con lunares que brillan en la Luna, naranja volcán, fucsia disco, coral, rojo selva); al golpe, **squash & stretch** con rebote amortiguado y brillo; respiran en reposo. El borde del sombrero sigue midiendo `s.r` | `05i_u09fx.js` |
| **Piedras** (estructuras «Roca» de Luna, Marino y Volcán; decorado de Luna y Volcán) | Dodecaedro gris liso | Piedra **facetada** abollada (icosaedro con color por cara: arriba claro, abajo oscuro); **Luna**: racimo de cristales azules con halo; **Marino**: roca coral con ramas de coral de colores; **Volcán**: basalto con esquirlas de obsidiana brillante, brasa que late en la base y chispas. Ocupan su radio de choque | `05i_u09fx.js` (`vfxRockGeo`, `vfxRock`), `05c_fx.js`, `05m_estadios.js` (solo Luna y Volcán) |
| **Cañones** (los fijos de las bandas, los del modo Cañones) | Tambor + fuelle | Ruedas de madera con radios, fuelle a rayas de fieltro con aros de latón, **mecha con chispa** cuando está listo, boca que brilla por dentro, el fuelle **se aplasta al disparar** (bocanada de algodón, chispas, retales). **Siguen su sitio cada fotograma** (`features.cannons[i].x/z`), apuntan hacia donde lanza el simulador y animan el cambio: con la fase de las setas (`alpha`/`phase`, de 04f) se encogen girando, marca en el sitio nuevo (`hopTo`), soplo y vuelven a salir con un bote; si saltan a la vista sin fase, se esconden, se teletransportan y salen | `05i_u09fx.js` (`u9Cannon`, `vfxCannonTick`) |
| **Bandas de goma** (nuevas) | — | En cada pared del fondo, del larguero (`mouthOf(sx).h`, sigue a la portería si cambia de tamaño) al techo (`F.CeilingHeight`) y en todo el ancho: 5 cordones elásticos trenzados rojo/crudo translúcidos (3 en móvil) y tiras de anclaje. Con `rubberBounce {kind:'banda'}` vibran: onda que se abre desde el golpe y se amortigua (1,8 s). Con `{kind:'techo'}`, dos ondas suaves en el techo | `05i_u09fx.js` (`u9BuildBands`, `u9BandHit`, `u9UpdateBands`) |
| **Densidad** | Luciérnagas y burbujas como **cuadrados blancos** por todo el campo | Luciérnagas redondas y solo por fuera del juego (64, antes 90); burbujas del Marino redondas (96, antes 140); halos de las placas de turbo y anillos de las setas más discretos; anclajes de las bandas en una sola malla por fondo | `05c_fx.js`, `05i_u09fx.js` |

## Peligros de estadio (nuevo `preview/src/05o_peligros_fx.js`)

Lee `sim.hz.active` (contrato de `04f_peligros.js`; si no existe, no dibuja nada) y dibuja cada peligro con la piel de su
estadio (`h.skin`). El aviso en el suelo es **siempre legible**: marca de puntadas que se llena (rayos, meteoros, criaturas al
salir) o **franja pespunteada que se llena** (olas desde la banda hacia el centro, carril de cada cañón antes de cada
disparo, las dos mitades del láser desde el centro). Golpes (`hazardHit2`): chispazo del color de la piel.

| Tipo | Piel (estadio) | Dibujo |
|---|---|---|
| Ola | TormentaAgua (Playa) | Ola de tela turquesa con labio que vuelca, banda de espuma cosida, ondulación, espuma que salta de la cresta y mucha al romper en el centro; nubes, cielo cargado y lluvia |
| Ola | Corriente (Marino) | Corriente de burbujas (instanciadas) que suben y avanzan, flechas de agua que se desplazan por el suelo y velo turquesa |
| Fauna | Tiburones (Playa) | Aleta de fieltro gruesa, lomo y cola que asoman, montoncito de arena, sombra del cuerpo y surco de arena/espuma |
| Fauna | Medusas (Marino) · Monos (Selva) · Pingüinos (Nieve) | Campana translúcida que late con tentáculos que ondulan · mono de fieltro que corre a saltos y bracea · pingüino de barriga con polvo de nieve. Todas con anillo en el suelo del tamaño de su choque |
| Rayos | TormentaElectrica (Tejado) · TormentaVolcanica (Volcán) · TormentaTropical (Selva) | Los rayos de 05i con su color (azul, naranja con ceniza, verde claro con lluvia), nubes que van a cada marca y columna de luz en cada aviso |
| Meteoros | RocasLava (Volcán) · Meteoritos (Luna) · BolasNieve (Nieve) | Caída inclinada desde `it.y` con estela (fuego, luz fría o nieve) e impacto con ondas, polvo y temblor; dejan **charco de lava viva** (el mismo shader), **cráter** con su meteorito o **montón de nieve** mientras dura `it.puddle` |
| Cañones | Fuelle (Tejado) · Lanzacohetes (Luna) · Confeti (Disco) | Cañón de fuelle con ruedas · tubo de cohetes en trípode · cono de fiesta a rayas; brillan al cargar (`fireAt − charge`), retroceden al disparar; balas: bola de fieltro con costura, cohete con llama y humo, bola de lentejuelas que suelta confeti |
| Láser | LaserDisco (Disco) | Haz de doble mitad (núcleo blanco y resplandor que cambia de tono) a la altura del salto, brillo en el suelo, chispas en las puntas y a lo largo, prisma de lentejuelas que gira en un cojín bajo en el centro |

Enganche: una línea en `05_render.js` junto a `buildU12`/`updateU12`; `05o_peligros_fx.js` va detrás de `05n_u12fx.js` en
`scripts/build_preview.py`. Los eventos `hazardWarn2/Start2/Hit2/End2` llegan por `u09Fx` → `pgEvent`.

## Coste (medido en el navegador, cancha Amplia, cámara cenital que ve todo el campo)

Triángulos y llamadas de dibujo de toda la escena (`renderer.info`):

| Escena | Antes | Ahora | Diferencia |
|---|---|---|---|
| Volcán, sin nada | 139.820 · 760 | 150.715 · 872 | +10.895 · +112 |
| Volcán, «El suelo es lava» | 140.936 | 152.727 | +11.791 |
| Volcán, lluvia de lava (pico, con charcos) | — | 155.715 · 963 | **+15.895** sobre el antes sin nada (peor caso medido) |
| Tejado, sin nada | 148.054 · 1495 | 154.128 · 1519 | +6.074 · +24 |
| Tejado, modo Tormenta + artefacto Tormenta (pico) | 149.768 | 157.048 | +7.280 |
| Tejado, peligros Rayos / Cañones (pico) | — | 157.526 / 158.420 | +10.366 sobre el antes |
| Playa, sin nada | 148.653 · 972 | 156.821 · 1084 | +8.168 |
| Playa, Ola / Tiburones (pico) | — | 159.931 / 159.769 | +11.278 |
| Disco, sin nada | 144.956 · 764 | 152.194 · 853 | +7.238 |
| Disco, Láser / Confeti (pico) | — | 152.832 / 155.516 | +10.560 |

Peor momento en escritorio: **+15,9 k triángulos** (presupuesto ≤ +20 k). Solo los peligros (contando únicamente sus mallas visibles) añaden
entre +0,1 k (láser) y +6,7 k (cuatro monos; pingüinos +6,1 k; el resto, +0,9 a +3,3 k). Las llamadas de dibujo extra vienen de setas, ruedas de cañón y piedras con acento (+24 a +112). Nada
se crea por fotograma: todo son pools (rayos 8, marcas 16 + 14, chamuscados 10, lava 8 + 8, nubes 6, criaturas 4, meteoros 8,
balas 8, franjas 6); las pieles del estadio se preparan al montar el partido. Con `LOW_END`: menos cordones, menos burbujas,
nubes y piedras con menos caras, shader de lava con menos octavas (`LITE`), menos chispas y humo.

Comprobado: `node --check` de los archivos tocados, `python3 scripts/build_preview.py`, `node preview/tools/simtest.js`,
`./scripts/build.sh` en verde y **cero errores de consola** (partido de fondo del menú, partido en escritorio y en modo
táctil/ligero, todos los peligros de los 8 estadios).

## Riesgos

- **Shader de lava** (`ShaderMaterial` sin niebla): coste por píxel proporcional a lo que ocupa en pantalla; en móvil va con
  `LITE`. Probado con SwiftShader.
- **Luz del destello**: una `PointLight` más (a 0 fuera del rayo) en todos los materiales con luz; Tejado y Disco ya tenían
  6–8. Con «Reducir movimiento» el destello baja al 30 %.
- **Cielo de tormenta**: toca `scene.background`, `scene.fog.color`, la luz hemisférica y el sol mientras dura y los devuelve
  a su valor; si otro módulo los cambiase cada fotograma habría conflicto (hoy nadie lo hace).
- **Ola de tela**: normales calculadas una vez con una ola tipo (cada fotograma solo cambia alto y ondulación).
- **Contrato con 04f**: depende de `items`, `guns`, `it.y`, `it.puddle`, `h.angle`, `h.skin`, `alpha/phase/hopTo` de los cañones
  fijos. Si el simulador cambia esos nombres, el dibujo se queda sin piezas, pero no falla.
- **05m_estadios.js**: solo rocas de Luna y Volcán y las charcas de lava del Volcán (mismo shader). Playa, Nieve y Tejado sin tocar.
- Las capturas son de SwiftShader con cámara fija de prueba: los colores y el brillo en una GPU real pueden variar un poco.

## Capturas (`docs/estudio/img/`)

Antes/después (`_antes` / `_despues`): `VISUAL_rayos_aviso`, `VISUAL_rayos_impacto`, `VISUAL_rayos_despues`,
`VISUAL_rayos_nube`, `VISUAL_lava`, `VISUAL_lava_cerca`, `VISUAL_setas_Selva`, `VISUAL_setas_golpe_Selva`,
`VISUAL_setas_Playa`, `VISUAL_setas_golpe_Playa`, `VISUAL_rocas_Luna`, `VISUAL_rocas_Marino`, `VISUAL_rocas_Volcan`,
`VISUAL_canones`, `VISUAL_bandas`, `VISUAL_bandas_vibra`, `VISUAL_bandas_techo`.

Solo después: cañones que cambian de sitio `VISUAL_canones_salto_{1_aviso,2_ausente,3_cosido}[_ligero]_despues`; cada peligro
en su estadio `VISUAL_peligro_<Estadio>_<Tipo>_<n>_despues` (n = 0 aviso, 1–3 activo) para Playa (Ola, Fauna), Nieve
(Meteoros, Fauna), Tejado (Rayos, Cañones), Luna (Meteoros, Cañones), Volcán (Meteoros, Rayos), Disco (Láser, Cañones),
Marino (Ola, Fauna) y Selva (Fauna, Rayos).
