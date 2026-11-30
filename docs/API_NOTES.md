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

## Verificado en la documentación oficial (prompt 24, 30-11-2026)

Fuente: create.roblox.com/docs, leída el 30-11-2026 desde este entorno (la página no muestra fecha de actualización).

| Tema | Qué dice la documentación | Página |
|---|---|---|
| Tintado de `SurfaceAppearance` | `SurfaceAppearance.Color`: «Applies a tint to your existing colormap». `AlphaMode` tiene tres valores: `Overlay` (0, el `ColorMap` se superpone al color de la pieza según su alfa), `Transparency` (1, el alfa es transparencia) y `TintMask` (2, «uses the ColorMap alpha channel to control the amount of SurfaceAppearance.Color tinting») | `/reference/engine/classes/SurfaceAppearance`, `/reference/engine/enums/AlphaMode` |
| `MaterialVariant` | Propiedades `BaseMaterial`, `ColorMap`, `NormalMap`, `RoughnessMap`, `MetalnessMap`, `StudsPerTile`, `MaterialPattern`, `AlphaMode`. La página **no dice** cómo se combina con `BasePart.Color` | `/reference/engine/classes/MaterialVariant` |
| `MeshPart.TextureID` | Textura de la malla (también `TextureContent` y `EditableImage`); se puede cambiar en ejecución. La página **no dice** si se multiplica por `BasePart.Color` | `/reference/engine/classes/MeshPart` |
| Presupuesto de un cuerpo de personaje | Por recurso: `DynamicHead` 4.000 triángulos; `Torso` (UpperTorso + LowerTorso) 1.750; cada brazo (UpperArm, LowerArm, Hand) 1.248; cada pierna (UpperLeg, LowerLeg, Foot) 1.248; total 10.742 | `/art/characters/specifications` |
| Accesorios rígidos | Como máximo 4.000 triángulos; geometría estanca | `/art/accessories/specifications` |
| Anclajes de accesorios | `HatAttachment`, `HairAttachment`, `BodyBackAttachment`, `WaistFrontAttachment` / `WaistCenterAttachment` / `WaistBackAttachment`, `NeckAttachment`, `LeftCollarAttachment` / `RightCollarAttachment`, `LeftShoulderAttachment` / `RightShoulderAttachment` | `/art/accessories/specifications` |

**Consecuencia para D-63 (tintado de equipo):** usar `SurfaceAppearance` con `AlphaMode = TintMask` y `Color` = color del equipo en
el frontal y las manoplas: el alfa del `ColorMap` marca qué parte toma el color (la tela) y qué no (costuras, número). Queda por
**verificar en Studio** que el resultado se lee igual en móvil; si no, el plan B son texturas ya teñidas por equipo (§6.5 del prompt 24).
Los presupuestos del TRAPOBALL (4.000 / 2.000 / 800 por molde con su look) son más estrictos que los de Roblox: mandan los nuestros.
