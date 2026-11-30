# DOC 11 · Decisiones pendientes y discrepancias detectadas

> Contrato del DOC 10: *«Claude Code no cambia ni las reglas ni la identidad. Cualquier cambio pasa por DOC 11.»*
>
> Este archivo lista **todo** lo que el Volumen I no fija, lo que contradice otra parte del documento
> o lo que tuve que interpretar para que el juego funcione. Cada punto indica qué hace hoy el código y
> **dónde se cambia** (casi siempre una línea de `Config.luau`). Nada de esto altera los pilares ni
> el canon; son huecos que el equipo de diseño debe cerrar.

> **Volumen II.** Muchos de estos puntos quedaron resueltos por la Fe de erratas del Vol. II (E-01…E-15) y
> por las decisiones D-13…D-42, aplicadas a petición del propietario. La tabla de lo resuelto y las
> decisiones nuevas tomadas al implementar el Vol. II (P-40…P-46) están en **`docs/DECISION_LOG.md`**.
> Resueltos: P-01 (E-01), P-03 (E-04), P-05 (E-07), P-15 (E-13), P-17 (E-11), P-19 (E-10), P-32 (E-02 +
> P-40), minuto de oro (E-08) y rotación de posiciones (E-09). Las cifras en metros de este archivo son
> del Vol. I; el código ya trabaja en studs.

Etiquetas: **[INTERP]** interpretación de un texto ambiguo · **[HUECO]** el documento no lo define ·
**[CONTRADICCIÓN]** dos partes del documento no casan · **[PROTO]** valor técnico provisional.

---

## A. Discrepancias encontradas por las pruebas automáticas

| ID | Tipo | Hallazgo | Estado actual | Qué decidir |
|---|---|---|---|---|
| P-17 | CONTRADICCIÓN | **Conjunto «Capitán Clásico» (999 R$) cuesta más que sus piezas por separado.** Tres de sus cinco piezas son gratuitas (Ceño de Capitán = Nivel 5, Reverencia = Nivel 12, Brazos al Cielo = Inicial); las de pago suman 474 R$. Rompe «999 R$, un 25 % menos que por separado» (§12.10 I). Los demás conjuntos: Rugido −26 %, Astronauta −31 %, Caballero −23 %. | Se vende a 999 R$ tal como dice la tabla. | Cambiar su composición o su precio (p. ej. 349 R$). |
| P-19 | CONTRADICCIÓN | **El catálogo tiene 105 elementos sueltos, no 145.** §12.11 dice «unos 52 de los 145 elementos sueltos (36 %)»; las tablas A–G suman 20+15+20+15+15+10+10 = 105, de los que **47 (45 %)** se ganan jugando. | Se implementan los 105 de las tablas. | Confirmar si faltan 40 elementos (¿símbolos del emblema?) o corregir la cifra. |
| P-14 | CONTRADICCIÓN | «Gafas de Bucear» usa la ranura **Rostro**, que también es la de las 15 Expresiones: equiparlas quitaría la cara. | Subranura `rostro_acc` (accesorio sobre la cara; cuenta para el límite de 3 accesorios). | Confirmar o mover las gafas a «cabeza». |
| P-13 | HUECO | §12.2 no lista una ranura para los 15 **patrones** («zonas no reservadas»). | Ranura `patron` (espalda y muslos; nunca torso frontal ni manoplas). | Confirmar. |
| P-15 | INTERP | «Pase T1» (sin «gratis») frente a «Pase gratis T1» y «Pase T1 premium». | «Pase T1» = vía premium. Niveles impares gratuitos, pares premium; Socorrista en el nivel 40 premium. | Confirmar la pista exacta de 40 niveles. |
| P-18 | HUECO | El **«estampado»** del vídeo recompensado no está en el catálogo. | Marcador `patron_zigzag`; toda la función (anuncio + 3 partidas para menores) está **desactivada** (`Config.Ads.Enabled = false`) hasta cumplir los requisitos del creador (13+ con DNI y 2.000 visitantes/mes). | Elegir el artículo y activar. |

## B. Unidades, campo y física

| ID | Tipo | Decisión | Dónde |
|---|---|---|---|
| P-01 | PROTO | **1 stud = 0,28 m** para convertir las medidas en metros (cono 2,2 m, agarre 2,4 m, balón 2,4 m, 6/8/10/15 m). | `Config.Units` |
| P-03 | INTERP | «Módulo base de 60×36 studs»: el campo son **2×2 módulos = 120×72 studs**. Así se cumple «cruzar el campo en 6–8 s» a 16 studs/s (7,5 s). | `Config.Field` |
| P-32 | PROTO | Portería 26×15×12 studs (más profunda que el balón para que «el balón entero» pueda cruzar). Área 18×46. | `Config.Field` |
| P-04 | PROTO | Gravedad 130 studs/s² (vuelo legible de catapultas y pases). | `Config.Physics.Gravity` |
| P-33 | PROTO | Balón: amortiguamiento horizontal 0,55/s; giro máximo 8 rad/s (sin Magnus); densidad derivada de 1:0,6. | `Config.Ball` |
| P-02 | INTERP | Cono asistido de 35° = **semiapertura** (70° en total); el servidor tolera +10° por latencia y nunca acepta más de 3 m (QA-01). | `Config.Hands` |
| P-05 | HUECO | **No hay botón de sprint** en la tabla de controles (Shift es placaje). Sprint **por inercia**: 0,6 s manteniendo la dirección; un giro >120° a toda velocidad provoca tambaleo (encaja con DOC 02 §2.1). | `Config.Body.SprintBuildUp` |
| P-36 | PROTO | Resistencia: sprint 18/s, recuperación 16/s tras 0,8 s, placaje 14, sujetar compañero/estructura 6/s por mano, rival ×2, muralla 1,5× del sprint (≈3,7 s: coherente con «máximo 4 s»). | `Config.Body.Stamina` |

## C. Manos, placajes y técnicas

| ID | Tipo | Decisión | Dónde |
|---|---|---|---|
| P-06 | HUECO | Celda **Rival + Estructura** vacía en la matriz de DOC 02 §2.2 → se trata como **no permitida**. | `HandMatrix` |
| P-30 | HUECO | ¿Puede placar quien lleva el balón? → Solo **empujón** (no embiste soltando el balón). | `Tackle.request` |
| P-35 | INTERP | «Por la espalda»: el placador llega dentro de ±60° de la espalda del objetivo. | `Config.Tackle.BehindAngleDeg` |
| P-34 | INTERP | «Sujetar a un rival caído»: falta si se le agarra **ya caído**; si cae mientras se le sujeta, se le suelta solo (margen 0,25 s). | `FoulRules.holdingFallen` |
| P-07 | INTERP | Nivel **«triple»** de la catapulta = con balón + rebote en colchoneta + gol. | `CatapultLogic.level` |
| P-21 | INTERP | «El Trapogol solo cuenta a 15 m o menos»: distancia **del punto de lanzamiento** a la línea de gol rival; vale si el gol entra durante el vuelo o ≤1 s tras aterrizar. | `CatapultLogic.isTrapogol` |
| P-08 | INTERP | **Muralla**: se activa al pulsar placaje dentro de una cadena («afianzarse») o al sujetar a un rival estando enganchado («Compañero + Rival = Muralla activa»). La técnica **Cadena** cuenta desde 3 eslabones (2 es un simple remolque). | `Chain`, `Config.Chain.TechniqueMinMembers` |
| P-24 | INTERP | «Técnica en Oro: parche exclusivo» = **insignia de perfil** (una de las 3 de la tarjeta), no un cosmético de ranura. | `Catalog.Badges` |

## D. Reglamento y partido

| ID | Tipo | Decisión | Dónde |
|---|---|---|---|
| P-20 | HUECO | «En el área solo el portero puede estar más de 3 s» no dice la sanción → **repulsión suave** fuera del área y aviso; no es falta (se respetan las 5 faltas del DOC 04). | `Config.Match.OwnAreaMaxTime` |
| P-09 | HUECO | Cómo se rota la posición en el descanso → rotación cíclica de la plantilla: Ancla → Muelle → Corredor → Corredor → Ancla. | `Config.Positions.RotationOrder` |
| P-10 | HUECO | Formato de los **tiros 1v1** tras el gol de oro → 3 por equipo desde 10 m contra el Portero-Ancla, 8 s cada uno; luego muerte súbita hasta 8; si sigue igual, empate. | `Config.Match.Shootout*` |
| P-37 | PROTO | Tiempos de transición: presentación 8 s, cuenta atrás de saque 2 s, celebración 3 s (fijo por DOC 12), repetición tras gol 4 s, preparación de falta 2 s. | `Config.Match` |
| P-22 | INTERP | Desconectarse en Ranked cuenta como **abandono** (3 en 24 h = 30 min sin Ranked). | `Match:onPlayerLeft` |

## E. Progresión, liga y economía

| ID | Tipo | Decisión | Dónde |
|---|---|---|---|
| P-23 | HUECO | Puntos de liga: 100 por división; victoria +20, empate +5, derrota −12; protección 5 partidos tras ascender; al descender se empieza con 70; MMR Elo K=32 (Ranked) / 16 (Casual); temporada nueva = baja una división y comprime el MMR un 25 %. | `Config.League` |
| P-38 | HUECO | Curva de nivel (400 + 40 por nivel), XP y Retales por partido. | `Config.Progression` |
| P-25 | HUECO | **Moneda Retal**: se gana y se muestra, pero el documento no dice en qué se gasta. No se ha inventado ningún uso: decidir (sin romper «nada da poder»). | `wallet.retal` |
| P-12 | PROTO | Developer Products: **uno por nivel de precio** (8 productos) + intención de compra registrada en el servidor. Si llega un recibo sin intención (reinicio), se guarda un **crédito canjeable**: nunca se pierde una compra. | `Config.Shop.Products` |
| P-26 | INTERP | **Kit de club** (799 R$): concede «Lanzar al Capitán» y «Coreografía de Club» al comprador y marca el kit del club si lo compra el Presidente. | `Shop.grantOffer` |
| P-16 | INTERP | Reparto de piezas en las 5 **colecciones** (H). | `Catalog.Collections` |
| P-27 | PROTO | Fechas del Evento Nieve: 15-dic-2026 → 7-ene-2027 (UTC). | `LiveOps.Events` |
| P-39 | INTERP | Tienda 70 % permanente / 30 % rotativa: rotan primero Épicos y Legendarios (la estantería fija siempre tiene opciones asequibles). Cada rotativo vuelve en ≤ 12 semanas (probado). | `ShopRotation.split` |

## F. Técnica (prueba de las semanas 1–2)

| ID | Tipo | Decisión | Dónde |
|---|---|---|---|
| P-29 | PROTO | Opción de autoridad por defecto **«Hybrid» (B)**: el cliente mueve su cuerpo mientras está libre; el servidor toma raíz y manos en cualquier contacto; el balón libre es del servidor. «C» = servidor siempre. «SA» = Server Authority nativo (usa `BindToSimulation` si existe). **Hay que validarlo en la prueba técnica** (8 Blanditos a 150 ms y 2 % de pérdida). | `Config.Net.AuthorityOption` |
| P-28 | INTERP | Regla de 0,3 studs: en partido cada accesorio se **escala uniformemente** hasta cumplirla (probado en los 20). Fuera del partido se ven a tamaño completo. | `CosmeticRules.protrusionScale` |
| P-31 | PROTO | Dificultad de los bots: reacción entre 0,6 y 0,25 s según el MMR medio de los humanos. | `Bots.create` |
| P-11 | PROTO | Tutorial: el partido contra bots usa mitades de 100 s para que el primer cosmético llegue hacia el minuto 5 (DOC 05 §5.4). | `Config.Tutorial.MatchHalf` |

---

### Cómo se cierra un punto

1. Diseño decide en DOC 11 (ID + decisión + tipo PROP/HIP).
2. Se cambia **solo** la línea indicada en `Config.luau` (o el módulo citado) y se sube `Config.VERSION`.
3. `scripts/build.sh` vuelve a pasar las 149 pruebas; si la decisión cambia una regla, se añade su prueba.

## Modo arcade [U-06] — pendiente en Roblox

La vista previa en el navegador lo tiene todo; en Roblox ya están los datos (`Config.Arcade`), la lógica pura probada
(`Logic/ArcadeRules`) y, en el servidor, las habilidades, el tiro cargado y el pase directo (`Physics/Abilities`,
acciones `ability`, `shoot` y `passTo`; teclas Q, K y R; mando Y, R1 y L1). Falta, para hacer en Studio:

| Pieza | Qué falta | Dónde |
|---|---|---|
| Cambios del balón | Aplicar `ArcadeRules.ballMods` al balón (tamaño, gravedad con `VectorForce`, rebote, velocidad) y anunciarlos | `Match`, `Physics/Ball` |
| Eventos del campo | Disco, obstáculos, portería móvil (mover la boca y los postes) y viento | `Match`, `ArenaBuilder` |
| Estadios Luna, Volcán y Discoteca | Pieles, gravedad lunar, géiseres y aceleradores; luego `enabled = true` | `ArenaBuilder`, `Match.stepHazards` |
| Portero gigante | Escalar la malla y el alcance (hoy: atributo `Giant`) | `RagdollVisual`, `Grab` |
| Barra de acciones | Botones grandes de Disparar, Pasar, Placaje, Habilidad, Aventar y Saltar con el medidor del tiro y el anillo de enfriamiento | `UI/Screens/HUD`, `Input/MobileControls` |
| Bots | Usar habilidades y tirar (la vista previa tiene una versión sencilla en `04b_arcade.js`) | `Match/Bots`, `Logic/BotBrain` |

## Revisión de experiencia (P-58…P-66) — pendiente en Roblox

La vista previa ya lo tiene; en Roblox, el progreso, los retos, la tienda y el vestidor ya existían (`Meta/*`,
`Logic/Progression`, `ChallengeLogic`, `EconomyLogic`). Falta portar:

| Qué | Cómo | Dónde |
|---|---|---|
| «¡Pásamela!» (P-59) | Intención `requestPass`: el bot compañero que lleva el balón pasa al que lo pide si está a ≤ `Arcade.Pass.maxRange` | `Physics/Intents`, `Physics/Abilities`, `Match/Bots` |
| Portero bot que intercepta (P-60) | Punto de cruce de la línea y salto si el balón llega alto | `Logic/BotBrain` (con prueba nueva en `tests/specs`) |
| Nivel de los compañeros (P-58) | Los bots de relleno de tu equipo no suben de nivel contigo | `Match/Bots`, `Logic/MatchmakingLogic` |
| Participación (P-61) | Sin recompensas si el bot jugó más de la mitad (regla 15.1 ya existe en `Match.stepInactivity`) | `Logic/Progression.matchRewards`, `Meta/PlayerData` |
| Momentos y cámara de gol (P-66) | Jugadas con nombre en el cliente y cámara de celebración | `Feedback/FeedbackDirector`, `Camera` |
| Música por estado | Menú, partido y Recta final con el bus de música de `Config.Audio.Buses` | `Audio` |

## U-07 (porterías que cambian, retos de la cancha, tiros con estilo, despeje y reparto) — pendiente en Roblox

Ya en Roblox: valores (`Config.Arcade`), reglas puras probadas (`Logic/ArcadeRules`) y, en `Physics/Abilities`, el tiro
perfecto / sobrecarga / de primera / volea y el despeje del portero (toque = automático; mantener = dirigido).

| Qué | Cómo | Dónde |
|---|---|---|
| Porterías que cambian de tamaño | Escalar los postes, larguero y red con `ArcadeRules.goalSize`; el detector de gol usa la boca actual | `Match/Arena`, `Physics/Ball` |
| Efecto del tiro | `ArcadeRules.curveAccel` con la `MoveDirection` al soltar, aplicado con una `VectorForce` durante `curveTime` | `Physics/Abilities`, `Physics/Ball` |
| Retos de la cancha | Aro, zona, cadena de pases y diana con `ringHit` / `dianaHit`; recompensa: habilidades recargadas y acelerón | `Match`, cliente (`UI`, `Feedback`) |
| Reparto del balón | `ArcadeRules.chasers`: el resto de bots a su zona | `Match/Bots`, `Logic/BotBrain` |
| Despeje del portero bot | `ArcadeRules.clearance` tras `Clearance.holdMin…holdMax` s o con un rival a `panicRadius` | `Match/Bots` |
| Medidor con la franja dorada | Mostrar `ShotStyle.perfectFrom…perfectTo` en el medidor del tiro | `UI` |

## U-08 (tablero «Proyecto Alejandría») — pendiente en Roblox

Ya en Roblox: valores (`Config.Gems`, `Chests`, `Cup`, `Codes`, estadios Marino y Selva), `Logic/ChestLogic` y sus pruebas.

| Qué | Cómo | Dónde |
|---|---|---|
| 26 personajes | `ModelSheet` nuevo con cabeza, peinado y rostro; cada peinado como accesorio de cabeza; catálogo con el slot `personaje` | `RagdollVisual`, `CosmeticRenderer/ArtKit`, `CatalogDefinitions` (con su arte: lo exige `art.spec`) |
| Camisetas, pantalones, botas, dorsal y escudo | Texturas de camiseta por diseño con el color del equipo siempre visible | `CosmeticRenderer` |
| Coronas, auriculares, gafas, alas, auras | Accesorios con `Attachment` y partículas; alas con animación de aleteo | `CosmeticRenderer/ArtKit`, `Feedback` |
| Balones, estelas y efectos de gol | Skin de balón, `Trail` y efectos de gol propios de quien los lleva | `Physics/Ball` (solo visual), `Feedback/FeedbackDirector` |
| Gemas, cofres y Copa | Moneda nueva en `PlayerData`; peticiones `OpenChest` y `RedeemCode`; Copa sobre `TournamentLogic` | `Meta/PlayerData`, `Meta/Shop`, `Meta/Requests` |
| Estandartes y mapas Marino y Selva | Arte y física en Studio; luego `enabled = true` | `Match/Arena` |
| Interfaz neón | Nuevas pantallas con `UI/Theme` en estilo neón | `UI/*` |

## U-09 (balón vivo, campo grande, habilidades por posición, artefactos y modos del campo) — pendiente en Roblox

Ya en Roblox: valores (`Config.Field.GoalWidth/GoalHeight/PlayScale`, `Config.Arcade.BallFeel`, `PassPowerMult`, `AimPass`,
posiciones Lanzador y Electro con 4 habilidades, `AbilityUnlock`, `BotAbilities`, 22 habilidades nuevas, `FieldFeatures`,
`Artifacts`, modos del campo nuevos) y las reglas puras de `Logic/ArcadeRules` con sus pruebas (`u09.spec`).

| Qué | Cómo | Dónde |
|---|---|---|
| Solo el campo grande | El constructor del estadio y los límites usan `Field.Length × PlayScale` (y `StadiumDefinition.toLocal` escala las coordenadas del mapa) | `Match/ArenaBuilder`, `Match/Match`, `Logic/StadiumDefinition`, `Camera/CameraController` |
| Balón vivo | `BallFeel` en la física del balón: rebote, cristal hasta el techo, levantamiento por choque, balón caliente y `catchable` | `Physics/Ball`, `Physics/Grab` |
| Patada al balón suelto | Acción nueva `Kick` con carga (como `Shoot`) y `ArcadeRules.kick` | `Physics/Intents`, `Physics/Abilities` |
| Pase apuntado | Acción `AimPass` con el punto elegido por el cliente y `ArcadeRules.lobVelocity` validado en el servidor | `Physics/Intents`, `Physics/Abilities` |
| 4 habilidades por posición | Estado de 4 ranuras por jugador; desbloqueo con los partidos por posición de `PlayerData` | `Physics/Abilities`, `Meta/PlayerData` |
| Artefactos, cañones, setas, placas, lava, cintas, hielo, tormenta y dos balones | Piezas del estadio y sistema de eventos del servidor | `Match/Arena`, `Match/Events` |
| Nadie en su propia portería | Colisión del jugador con la boca propia | `Physics/Body` |
| Controles clásicos | Botones táctiles: tiro, pase (mantener = apuntar), placaje, salto, sprint, aventar y 4 habilidades | `Input/InputController`, `UI/*` |
| Público vivo, toon y contorno | Partículas y animaciones del público; materiales y contorno en los personajes | `Arena`, `RagdollVisual` |

## U-10 (seguir el balón y controles más finos) — pendiente en Roblox

| Qué | Cómo | Dónde |
|---|---|---|
| Cámara al balón | Modo nuevo con `Arcade.Camera` (giro suave, zona muerta, pausa al girar a mano) | `Camera/CameraController` |
| Ayudas para leer el balón | Halo con tamaño mínimo, línea de altura, punto de caída y anillo de patada | `Feedback/FeedbackDirector` |
| Controles | `Arcade.Feel` en el movimiento; joystick flotante con zona muerta y curva | `Physics/Body`, `Input/InputController` |

