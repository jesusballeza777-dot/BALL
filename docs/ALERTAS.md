# Alertas (Vol. III DOC 14 §14.4)

Umbrales en `Config.LiveOps.Alerts`; lógica en `Shared/Logic/AlertRules.luau` (probada en `tests/specs/vol3.spec.luau`).

| Señal | Umbral | Nivel | Quién la mide | Cómo comprobarla |
|---|---|---|---|---|
| Errores al procesar compras | > 0,5 % en 15 min | SEV1 | Servidor (`Meta/Alerts`, contador de `Shop.processReceipt`) | Evento de analítica `alert` con `id = compras`; en Studio, forzar `NotProcessedYet` en un recibo de prueba. |
| Errores del almacén de datos | > 1 % en 10 min | SEV1 | Servidor (`PlayerData.save`) | `alert` con `id = datos`; en Studio, desactivar el acceso a la API (modo memoria no cuenta). |
| Denuncias por hora | 3 × la media de la semana | SEV2 | Panel de analítica | Comparar la serie horaria con su media de 7 días. |
| Latido medio del servidor | < 55 durante 5 min | SEV2 | Servidor (`Simulation.heartbeat`) | `alert` con `id = latido`; en Studio, 8 clientes con simulación de red. |
| Correcciones visibles por minuto | > 3 de media durante 10 min | SEV2 | Servidor (evento `Correction`) | `alert` con `id = correcciones`. |
| Espera mediana en Casual | > 90 s durante 15 min | SEV2 | Panel de analítica (`queue_wait`) | Mediana móvil de 15 min. |
| Errores de cliente por sesión | El doble de la media de la semana | SEV2 | Panel de analítica | Errores registrados / sesiones. |
| D1 de la cohorte del día | 20 % por debajo de la semana anterior | Revisión, no incidente | Creator Analytics | Comparación semanal. |

El servidor evalúa sus alertas cada 60 s; una alerta disparada se escribe en el registro (`[TRAPOBALL][SEV1] …`) y se
envía a la analítica como `alert`. Qué hacer después: `docs/RUNBOOK.md`.
