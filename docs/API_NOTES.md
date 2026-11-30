# Notas de API de Roblox pendientes de verificar (Vol. III DOC 11 §11.11)

Fecha de esta nota: 30-11-2026. Este entorno no puede consultar la documentación ni ejecutar Studio: cada punto queda
**pendiente de verificar en la documentación vigente** antes de publicar, como pide el prompt 23.

| Tema | Por qué importa | Supuesto del código | Estado |
|---|---|---|---|
| Volver a una versión anterior del lugar | Vuelta atrás en menos de 10 min (§14.2, US-61) | Historial de versiones del lugar en el panel de creador; el código es compatible hacia atrás una versión | **Verificar** el procedimiento vigente |
| Vibración del dispositivo en móvil | Patrones VB-xx en móvil (§2.23) | `HapticService` con mando; en móvil solo si la plataforma lo permite | **Verificar** |
| Traducción automática de Roblox | Respaldo de textos sin traducir (§5.17) | Todos los textos tienen ES, EN y PT (lo exige `check_release.luau`) | **Verificar** |
| Comparación de miniaturas en Creator Analytics | Medir H-21 | Rotación semanal si no hay comparación | **Verificar** |
| Cuestionario de madurez | Calificación «Mínima» (§13.4) | — | **Verificar al publicar** |
| Notificaciones de experiencia | Solo 13+ que las activan (§13.6, D-61) | El retorno no depende de ellas | **Verificar** |
| Eventos de experiencia | Hasta 10 eventos con «Notificarme» | — | **Verificar** |
| CaptureService | Guardar clip / compartir (P-46) | Botones solo si el servicio existe y el interruptor `Capturas` está encendido | **Verificar** |
