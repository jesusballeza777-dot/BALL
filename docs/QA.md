# QA · Cómo se verifica cada criterio del Volumen I

Leyenda de estado:
- ✅ **Automatizado**: prueba en `tests/` que pasa en cada build (`lune run tests/run.luau`).
- 🟡 **Implementado, verificar en Studio**: el código existe y está revisado, pero el criterio depende
  del motor de Roblox (física, red, dispositivo) y solo se puede medir en Studio o en un móvil.
- ⚪ **Requiere jugadores/datos reales** (compuertas C0–C5 de DOC 08).

## Casos de QA (DOC 08)

| ID | Caso | Inaceptable | Estado | Cómo |
|---|---|---|---|---|
| QA-01 | Distancia de agarre falseada | Agarre a más de 3 m | ✅ | 1.000 intentos manipulados (lejanos, NaN, infinito, radio falso) → 0 aceptados a más de 3 m. El servidor busca el objetivo con **sus** posiciones; la pista del cliente solo desempata. |
| QA-02 | Gol en el límite a 150 ms | Decisión distinta según el cliente | ✅ + 🟡 | El gol lo decide solo el servidor (`Match:checkGoal`); pruebas de «balón entero cruza el plano» y determinismo en 1.000 evaluaciones. Probar en Studio con 8 clientes a 150 ms. |
| QA-03 | Desconexión | 3v4 durante más de 10 s | ✅ + 🟡 | Bot en 5 s y vuelta en 60 s (`MatchmakingLogic.disconnectAction`, probado). Probar desconectando un cliente en Studio. |
| QA-04 | Compra con fallo de red | Cobro doble | ✅ | `ReceiptLedger`: lectura atómica del historial + recibo guardado en el perfil; fallos de lectura/escritura simulados → nunca se concede dos veces. |
| QA-05 | Legendario equipado | Hitbox o tiempos distintos | ✅ | Toda pieza cosmética: `CanCollide/CanQuery/CanTouch = false`, `Massless = true` (probado sobre `Part` reales). Ningún artículo define parámetros físicos. El rig físico es idéntico para todos y el servidor nunca lee cosméticos. Animaciones de duración fija. |
| QA-06 | Menor de 13 años | Se le ofrece un anuncio | ✅ | Todas las combinaciones con `AreAdsAllowed ≠ true` → no; si no se puede consultar la política → no (fallar cerrado). Función desactivada por defecto. |
| QA-07 | 8 jugadores en móvil | Menos de 25 FPS | 🟡 | Presupuesto aplicado: ragdoll ligero (6 constraints por caído), < 300 partículas, piezas simples, animación solo a < 260 studs. Medir en un móvil de 2022. |

## Contratos (DOC 06 §6.3)

| Módulo | Validación en el servidor | Aceptación | Estado |
|---|---|---|---|
| Grab | Distancia ≤ 2,4 m, cono, resistencia y 2 manos rivales como máximo | 0 agarres a más de 3 m en 1.000 intentos | ✅ |
| Ball | Gol por cruce del plano | 0 goles falsos | ✅ (lógica) + 🟡 (red) |
| Rules | Determinista y registrado | Se detectan las 5 faltas | ✅ (fantasma, espalda, sujeción doble, muralla en área propia, sujetar caído) |
| MatchState | Solo el servidor transiciona | 100 % de cobertura del diagrama | ✅ (18/18 aristas; transiciones ilegales lanzan error) |
| CosmeticInventory | Propiedad y compatibilidad | DOC 12 §12.12 | ✅ (no propio, ranura incompatible, máx. 3 accesorios, codificación segura) |
| Config | Solo lectura en el cliente | Cambios mediante DOC 11 | ✅ (tabla congelada; probado) |

## Historias de usuario (DOC 10)

| ID | Historia | Criterio | Estado |
|---|---|---|---|
| US-01 | Agarro con cada mano por separado | Dos objetos a la vez; QA-01 | ✅ matriz completa de las dos manos probada · 🟡 sensación en Studio |
| US-02 | Abrazo el balón | −20 %; solo cae con placaje en carrera o doble | ✅ |
| US-03 | Catapulto a un compañero | Cancelable en ≤ 0,3 s; interrumpible | ✅ |
| US-04 | El gol es igual para todos | QA-02 | ✅ + 🟡 |
| US-05 | Aprendo en 90 s sin leer | 80 % llega al partido | 🟡 tutorial con iconos, red de seguridad que nunca se atasca; medir el embudo (`tutorial_step`) ⚪ |
| US-06 | Juego con bots creíbles | Respetan la posición; cola ≤ 45 s | ✅ bots a los 45 s (probado) · 🟡 comportamiento |
| US-07 | Los cosméticos no tienen efecto físico | QA-05 | ✅ |
| US-08 | Edito el emblema por piezas | Solo combinatorio; nombre filtrado | ✅ (rechaza datos extra y dibujo libre) · nombre filtrado con `TextService` en el servidor |

## Definition of Done (DOC 10)

| Criterio | Estado |
|---|---|
| Funciona con 8 clientes a 150 ms | 🟡 Studio → *Test → Clients and Servers* (8) + simulación de red 150 ms / 2 % |
| Supera los casos de QA | ✅ QA-01, 04, 05, 06 · 🟡 QA-02, 03, 07 |
| Ninguna decisión se toma en el cliente | ✅ por diseño: el cliente envía intenciones (`Intent`, `Action`) y peticiones validadas (`Meta`) |
| Tiene telemetría | ✅ todos los eventos de DOC 08 (`Telemetry.luau`) |
| Cumple el presupuesto en móvil | 🟡 medir |
| Respeta el contrato §6.3 | ✅ tabla anterior |
| No hay regresiones | ✅ `scripts/build.sh` (sintaxis, referencias, lint, 149 pruebas, build) |

## Otras pruebas automáticas

- Catálogo completo de DOC 12 (20/15/20/15/15/10/10, 5 colecciones, 5 conjuntos), precios coherentes con la rareza, ediciones especiales nunca a la venta, objeto gratuito en cada ranura principal.
- Regla de 0,3 studs en los 20 accesorios; cada artículo tiene arte y animación; poses válidas.
- Reloj (dos mitades de 2:30, parada máxima de 30 s, minuto de oro), comentaristas (enfriamiento 8 s, máx. 12, prioridad, sin repetir en 3 partidos, ES/EN/PT), emparejamiento (ventana cada 10 s, bots a los 45 s, Ranked 90 s, grupos juntos, abandonos), liga (ascenso, protección, bots sin puntos), maestría, tienda (70 %, retorno ≤ 12 semanas), pase (20 + 20).

## Compuertas de producto (DOC 08) — ⚪

C0–C5 necesitan jugadores reales. El juego ya emite la telemetría necesaria: `session_start`,
`tutorial_step`, `first_grab`, `first_tackle`, `first_pass`, `first_catapult`, `first_goal`,
`match_end`, `second_match_start`, `club_join`, `club_invite_sent`, `technique_tier`, `purchase`,
`rewarded_ad`, `capture_shared`, `misprediction_rate`, `server_hb`.
