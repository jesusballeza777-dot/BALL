# QA · Cómo se verifica cada criterio (Volumen II, DOC 08)

Leyenda:
- ✅ **Automatizado**: prueba en `tests/` que pasa en cada build (`lune run tests/run.luau`, 197 pruebas).
- 🟡 **Implementado, verificar en Studio**: depende del motor (física, red, dispositivo).
- ⚪ **Requiere jugadores o datos reales** (compuertas C0–C5).

Todas las distancias en studs (E-01). Studio: *Test → Clients and Servers* con 8 clientes y, en
*Network Simulation*, 150 ms de latencia y 2 % de pérdida, para los casos de red.

| ID | Área | Caso | Estado | Cómo |
|---|---|---|---|---|
| QA-01 | Seguridad | 1.000 agarres manipulados | ✅ | 0 aceptados a más de 6 studs (lejanos, NaN, infinito, radio falso). El servidor usa **sus** posiciones (`Grab`). |
| QA-02 | Red | Balón en el límite de la portería | ✅ + 🟡 | Solo el servidor decide el gol (balón entero cruza el plano). Probar con 8 clientes a 150 ms. |
| QA-03 | Partido | Desconexión | ✅ + 🟡 | Bot en 5 s y hueco guardado 60 s (`MatchmakingLogic.disconnectAction`). |
| QA-04 | Economía | Corte de red en una compra | ✅ | `ReceiptLedger`: nunca se concede ni se cobra dos veces. |
| QA-05 | Cosméticos | Física con y sin cosméticos | ✅ | Piezas `Massless` sin colisión/consulta/toque; ningún artículo define física. |
| QA-06 | Seguridad | Cuenta sin anuncios permitidos | ✅ | `AdsPolicy` falla cerrado; función desactivada por defecto. |
| QA-07 | Rendimiento | 8 jugadores en un móvil de 2022 | 🟡 | Presupuesto: 14 articulaciones fijas, ≤ 40 constraints dinámicos, < 300 partículas. Medir en el dispositivo. |
| QA-08 | Manos | Balón en una mano y compañero en la otra | ✅ | Matriz fila 7: las dos activas (`HandMatrix`). |
| QA-09 | Manos | Sujetar a un rival 3 s | ✅ | Suelta sola a los 2,0 s (`Effects.Sujetar.maxTime`, `Grab`). |
| QA-10 | Reglas | Sujeción doble 1,6 s | ✅ | Falta a partir de 1,5 s, una sola vez. |
| QA-11 | Balón | Empujones y placaje simple al portador | ✅ | El empujón no quita el balón; la carrera sí salvo abrazado; el doble siempre. |
| QA-12 | Reglas | Placaje a un jugador sin balón | ✅ | Legal a 20 studs del balón, falta a 22 (límite 21). |
| QA-13 | Física | Placajes repetidos a quien se levanta | ✅ | Sin derribo en Levantándose ni en la protección de 0,5 s. |
| QA-14 | Catapulta | Cancelar a 0,29 s y a 0,31 s | ✅ | Cancela a 0,29; no a 0,31. |
| QA-15 | Catapulta | Placaje al lanzador durante la carga | 🟡 | `Catapult` interrumpe y los dos caen (motor). |
| QA-16 | Reglas | Catapulta con balón desde campo propio y rival | ✅ | 1 punto y 2 puntos (Trapogol solo desde campo rival). |
| QA-17 | Formaciones | Muralla 5 s; muralla en el área propia | ✅ | Se suelta a los 4 s; falta en el área propia. |
| QA-18 | Formaciones | Cinco intentan enlazarse | ✅ | El quinto no entra (`ChainLogic.wouldExceed`). |
| QA-19 | Balón | Balón encajado | ✅ + 🟡 | Bote neutral a los 3 s (`Config.Ball.StuckTime`, `Ball`). |
| QA-20 | Balón | Balón por encima de la pared | ✅ + 🟡 | Vuelve 10 studs hacia dentro (`OutOfBoundsInset`). |
| QA-21 | Estadios | 20 disparos de ola y de cañón | 🟡 | Simétricos en los dos campos y con aviso (`Config.Stadiums`, `Match`). |
| QA-22 | Partido | Muchas faltas y goles seguidos | ✅ | El reloj detenido no supera 30 s en total. |
| QA-23 | Partido | Empate en Casual y en Ranked | ✅ | Casual: gol de oro y empate; Ranked y Torneo: tiros 1v1. |
| QA-24 | Reglas | Tres faltas de un jugador | ✅ | 20 s fuera y su cuenta vuelve a cero. |
| QA-25 | Red | 8 clientes a 150 ms y 2 % de pérdida | 🟡 | Autoridad híbrida (`Config.Net.AuthorityOption`), correcciones registradas. |
| QA-26 | Red | Un cliente a 300 ms | 🟡 | Las decisiones las toma siempre el servidor. |
| QA-27 | Móvil | Minimizar y volver | 🟡 | El bot toma el control por inactividad y lo devuelve al volver. |
| QA-28 | Móvil | Distribución en 5 pantallas | 🟡 | `MobileControls` escala en tablet (×1,15) y respeta 44 px mínimos. |
| QA-29 | Mando | Todos los menús | 🟡 | `GuiService.SelectedObject`, LB/RB en el Vestidor, Start = menú. |
| QA-30 | Bots | 200 partidos de bots | ✅ | Simulación de 200 partidos: 0 bloqueos, 0 faltas y goles. |
| QA-31 | Seguridad | Velocidad imposible | ✅ + 🟡 | Corrección y registro; a la tercera, expulsión (`ModerationLogic`). |
| QA-32 | Seguridad | Fuerza de catapulta falsificada | ✅ | El servidor calcula la velocidad; un alcance imposible se detecta (`CatapultLogic.rangeOf`). |
| QA-33 | Seguridad | 1.000 mensajes por segundo | 🟡 | Límites R-01…R-20 por petición (`Requests`, `Intents`). Medir el latido en Studio. |
| QA-34 | Seguridad | Equipar algo que no se posee | ✅ | Rechazado (`CosmeticRules.canEquip`). |
| QA-35 | Sanciones | 3 abandonos de Ranked en 24 h | ✅ | Aviso, 30 min y 24 h (`MatchmakingLogic.registerAbandon`). |
| QA-36 | Sanciones | Grupo que pierde a propósito | ⚪ | Se registra en la telemetría para revisión. |
| QA-37 | Moderación | Club con una palabra prohibida | ✅ + 🟡 | Forma validada; filtrado con `TextService` en el servidor; denuncia → cambio forzado y luego disolución. |
| QA-38 | Moderación | Emblema con un índice inválido | ✅ | Rechazado, también con campos extra. |
| QA-39 | Moderación | Vías de texto libre | ✅ | No existen: chat desactivado, gestos con lista cerrada. |
| QA-40 | Emparejamiento | 500 tickets simulados | ✅ | Todos encuentran partido y nadie espera más de 46 s en Casual. |
| QA-41 | Persistencia | Cierre del servidor a mitad de partido | 🟡 | El resultado solo se escribe en `Rewards.applyMatch` (idempotente por partido). |
| QA-42 | Persistencia | DataStore caído | 🟡 | Perfil temporal sin sobrescribir el real; «Progreso pendiente» en resultados. |
| QA-43 | Pase | Comprar el premium en el nivel 20 | ✅ | Entrega inmediata de las 10 recompensas premium alcanzadas. |
| QA-44 | Economía | Precio mostrado = cobrado | ✅ + 🟡 | Los precios se piden en tiempo real (`shopPrices`) por clave de producto; tramos coherentes. |

### Ampliaciones del Vol. III

| ID | Área | Caso | Estado | Cómo |
|---|---|---|---|---|
| QA-05+ | Sensación | Ningún realce cambia la raíz física ni los tiempos (§2.21, D-45) | ✅ + 🟡 | `FeedbackRules.forEvent` solo devuelve datos visuales; el pulso y el micro-zoom viven en la capa visual. Confirmar en Studio. |
| QA-21+ | Estadios | Simetría de los datos del §3.23 (US-62) | ✅ | `StadiumDefinition.checkSymmetry` para Playa y Nieve (espejo) y Tejado (giro de 180°); los dos cañones disparan a la vez. |
| QA-V3-01 | Técnicas | Cada técnica: un caso que cuenta y uno que no (§2.20) | ✅ | `TechniqueDetector.evaluate` en `vol3.spec`. |
| QA-V3-02 | Técnicas | Repetir una técnica 5 veces en 10 s suma 1 uso (D-47) | ✅ | `TechniqueDetector.tryCount`. |
| QA-V3-03 | Patio | Los usos del Patio no cambian los niveles de técnica (D-48) | ✅ | `countsIn(nil)` es falso: `Technique.counts = false` fuera de partido. |
| QA-V3-04 | Patio | Dos jugadores no ocupan la misma zona | ✅ | `TrainingYardLogic.request` con cola de 3. |
| QA-V3-05 | Tutorial | Termina en 5:00 ± 0:20 en 10 pruebas seguidas con bots | ✅ + 🟡 | Duración prevista 4:55 (`TutorialScript.plannedEnd`); la prueba de 10 partidas se hace en Studio. |
| QA-V3-06 | Desbloqueo | La tienda de pago no aparece antes del tercer partido (D-51) | ✅ | `UnlockRules.feature("Tienda")`; `Shop.buy` lo rechaza y el menú oculta el botón. |
| QA-V3-07 | Accesibilidad | Con «reducir movimiento», la cámara no tiembla y las transiciones son fundidos | ✅ + 🟡 | `FeedbackRules`, `CameraController.shake/microZoom`; ver en Studio. |
| QA-V3-08 | Operación | Apagar la tienda deja de ofrecer compras en < 90 s sin publicar (US-59) | ✅ + 🟡 | Lectura cada 60 s (`LiveSwitches`); probar con un DataStore real. |
| QA-V3-09 | Operación | Si el almacenamiento de configuración no responde, ningún interruptor cambia | ✅ | `LiveSwitches.apply` con lectura fallida. |
| QA-V3-10 | Operación | El script de publicación se niega a publicar si hay un caso que impide salir | ✅ | `scripts/check_release.luau` busca la cruz roja o la palabra «bloqueante» en el estado de esta tabla. |

## Otras verificaciones automáticas

- PH-01…PH-77 dentro de sus rangos; Config de solo lectura; ninguna ruta de Config rota (`check_config`).
- Diagrama de MatchState al 100 % (con Tiros), 11 estados del cuerpo, matriz de 16 filas.
- Comentaristas: prioridad, 8 s, 12 por partido, rellenos tras 25 s, Don Relleno primero, sin repetir en 3 partidos.
- Liga: Elo, K 48/32/20/16, PL ±6, subdivisiones, protección, colocación, cierre de temporada, liga de clubes.
- Catálogo E-10, conjuntos E-11, arte y animación para cada artículo, regla de 0,3 studs con el rig nuevo.
