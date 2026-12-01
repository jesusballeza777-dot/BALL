# Importar el arte de la Biblia 4D en Roblox Studio (U-14)

Procedimiento exacto de la operación que **no se pudo hacer en el entorno de trabajo** (sin Roblox Studio, sin Blender y
sin el paquete `TRAPOBALL_ART_PRODUCTION`). El código ya está preparado: en cuanto la plantilla exista en el lugar, el
juego la usa; mientras no exista, dibuja la maqueta procedural. No hay ningún ID de Roblox escrito en el proyecto.

## 0 · Qué hace falta

- Roblox Studio con permiso de edición sobre la experiencia (publicar **no** forma parte de este procedimiento: requiere
  autorización aparte).
- El ZIP `TRAPOBALL_ART_PRODUCTION` descomprimido. Según la Biblia (p. 138): `01–03` jugadores, `07` clips, `10` balones,
  `12` canchas, `13` tejidos y estampados, `14_Roblox_Technical/Plantillas_Studio` (regla, balón de escala y tres `.rbxmx`
  de campo), `15` con `registro.json`, `mediciones.json` y `PNG_originales.json` (tamaño y SHA-256 de cada imagen).
- Rojo 7 (`rojo serve default.project.json`) con el complemento de Studio. Los tres proyectos llevan
  `"$ignoreUnknownInstances": true` en `ReplicatedStorage`: Rojo **no borra** `TB_Assets` al sincronizar.

Conserva los originales: trabaja sobre una copia del ZIP y no sobrescribas ningún `.blend` ni GLB.

## 1 · Preparar el lugar

1. Abre el lugar y conecta Rojo.
2. En `ReplicatedStorage` crea la carpeta `TB_Assets` y, dentro, `Moldes`, `Balones`, `Estadios` y `Animaciones`
   (nombres de `Shared/AssetRegistry.luau`: `Root` y `Folders`).
3. Inserta `14_Roblox_Technical/Plantillas_Studio`: la regla de 6 studs y el balón de 8 studs, anclados y sin colisión.
   Son guías; no forman parte del juego.

## 2 · Importar un molde (primer lote: M-00 Blandito y M-01 Remiendo)

Para cada molde importa **dos** archivos de su carpeta `_equipos` (GLB Tomate y GLB Cielo) y, si existe, su `LOD_movil`.

1. *Avatar → 3D Importer*. Elige el GLB (o FBX). **Un solo formato por instancia** (p. 137): no importes GLB y FBX del
   mismo personaje a la vez, o se dibujaría dos veces.
2. En la vista previa del importador comprueba y anota:
   - **Escala**: 1 unidad = 1 stud. Mide con la regla: el cuerpo, sin orejas ni coronas, mide 6 studs.
   - **Frente**: en Blender es −Y. En Studio el personaje debe mirar a **−Z** (como el rig). Si no, anota el giro en
     grados en `frontYaw` de su fila en `AssetRegistry.Molds`.
   - **Pivote** entre los pies (origen de la escena).
   - Advertencias, jerarquía y materiales.
3. Importa como **Model** (no como personaje de avatar: el juego usa su propio controlador, `CharacterAutoLoads = false`).
4. Renombra el Model y arrástralo a `ReplicatedStorage/TB_Assets/Moldes`:

   | Archivo | Nombre de la plantilla |
   |---|---|
   | GLB de equipo Tomate | `M00_Tomate` |
   | GLB de equipo Cielo | `M00_Cielo` |
   | LOD de móvil (si hay) | `M00_Tomate_LOD`, `M00_Cielo_LOD` |
   | Sin equipo (vestidor neutro, opcional) | `M00` |

   El renderizador busca en este orden: equipo + LOD (solo en móvil) → equipo → neutra + LOD → neutra
   (`AssetRegistry.moldCandidates`). Con una plantilla neutra, en partido pinta él el frontal del equipo.
5. **Montaje.** Fila del molde en `AssetRegistry.Molds`:
   - `bind = "segmentos"` (por defecto, primer lote): cada `MeshPart` se suelda a una parte del rig. Si las piezas se
     llaman como las partes (`Head`, `UpperTorso`, `LeftHand`… o `Head_oreja`), se asignan por nombre; si no, añade
     `aliases = { ["nombre del archivo"] = "parte del rig" }`; lo que quede sin nombre se asigna a la parte **más
     cercana en reposo**. Exporta en la pose de reposo del rig (brazos verticales) o corrige con los huesos; con la
     A-pose de la lámina, los brazos quedarían abiertos (ver «Pendiente»).
   - `bind = "huesos"`: malla con piel; cada `Bone` (por nombre o alias) sigue a su parte del rig.
   - Los siete marcadores `ATT_` (cabeza, rostro, cuello, espalda, cintura y dos muñecas) se miden y se ocultan solos.
     Si las muñecas no se llaman `ATT_Muneca_L` / `ATT_Muneca_R` (o `_Izq` / `_Der`), dímelo o añade el alias.
6. **Materiales.** En cada `MeshPart`, un `SurfaceAppearance` con `ColorMap`, `NormalMap`, `RoughnessMap` y
   `MetalnessMap` de `13_Materials` (metalicidad 0 en las fibras). Para teñir zonas con el color del equipo sin
   cambiar de textura: `AlphaMode = TintMask` y `SurfaceAppearance.Color` (docs/API_NOTES.md).
7. **Anota lo importado** en `AssetRegistry.Imported`, una entrada por plantilla, con la fecha, quién, la ruta dentro
   del ZIP, el SHA-256 de `PNG_originales.json` / `registro.json` y los IDs **que devuelva Studio**. No escribas IDs de
   memoria.

## 3 · Comprobar (en Studio, con dos clientes si es posible)

1. Enciende el interruptor: en el DataStore `TRAPOBALL_LiveConfig_v1`, clave `switches`, `moldes_activos = true`
   (o, para una prueba local, cambia temporalmente su `default` en `Config.LiveOps.Switches`; **no lo subas así**).
2. En la barra de comandos, con el juego en marcha en un cliente:
   ```lua
   for _, m in workspace:GetDescendants() do
       local v = m:IsA("Model") and m:GetAttribute("TB_Blandito") and m:FindFirstChild("TB_Visual")
       if v then print(m.Name, v:GetAttributes()) end
   end
   ```
   Cada carpeta `TB_Visual` lleva el rastro de lo que se dibujó: `Mold`, `Source` (`malla` o `procedural`; sin esos
   atributos es el Blandito clásico), `Template` y las medidas del montaje: `Pieces`, `ByName`, `ByNearest`,
   `PalmResidualLeftHand/RightHand` (cuánto hubo que mover cada mano para que la palma visible caiga en el agarre
   físico) y `GripGapLeftHand/RightHand` (distancia entre `ATT_Muneca` y el agarre real).
3. **Un solo cuerpo por actor**: con plantilla no debe verse ninguna pieza de la maqueta (`V_*` de cuerpo).
4. **Izquierda y derecha**: haz el gesto de saludo (asimétrico) y comprueba que se levanta el brazo correcto.
5. **Agarre**: coge el balón corriendo; la palma visible debe tocar el balón (no la muñeca). Mira el pase y la catapulta.
6. Cambio de equipo, reaparición y salida: no deben quedar `TB_Visual` ni `TB_Malla` huérfanos
   (`workspace:GetDescendants()` sin modelos sin `HumanoidRootPart`).
7. Alta legibilidad, paleta de daltonismo y un cuerpo del catálogo distinto del de serie.
8. Capturas: mismo molde, equipo, cámara y acción que `docs/personajes/informes/img/B4D_00_inicial_threejs_*.png`,
   rotuladas con motor y versión.
9. Rendimiento (Biblia p. 141): 60 s con ocho jugadores, balón y cámara de partido en el dispositivo objetivo;
   MicroProfiler: tiempo por fotograma p50 y p95, memoria y picos al reaparecer o cambiar de aspecto; repetir con
   efectos apagados. Objetivo inicial: 30 fps en el móvil elegido.

## 4 · Balones y estadios (lotes siguientes)

- **Balones**: la piel se centra sobre el balón oficial de 8 studs, sin colisión, sin consulta, sin contacto y sin
  masa; la física es la del balón del partido. Equivalencias en `AssetRegistry.Balls`. `B-03 Galáctico` es un
  candidato nuevo (`BL05`): no se añade al catálogo hasta que se apruebe.
- **Estadios**: los `.rbxmx` del paquete marcan el campo sobre la planta de arte de 112 × 64; el juego construye el
  campo con `Match/ArenaBuilder` y sus coordenadas vigentes. La decoración se instancia **fuera** del rectángulo
  jugable y las porterías se alinean con los detectores de gol del proyecto, no al revés.

## 5 · Pendiente tras importar

- Pliegues con piel (2–4 influencias) en `AppearanceRules.PendingFolds`: cuello, hombros, codos, caderas y rodillas.
- Reposo de las extremidades si la malla llega en A-pose: `AppearanceRules.restAlign` y `retargetPiece` ya calculan
  el giro por articulación; falta leer las articulaciones de la malla (huesos o marcadores) al montar.
- IDs de animación de los tres clips compartidos de `07_Animations` (el juego anima por código: `GameplayAnimations`).
