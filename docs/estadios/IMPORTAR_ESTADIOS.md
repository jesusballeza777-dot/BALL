# Importar la piel de un estadio en Studio (U-17)

Este es **el paso manual que falta**. En la sesión en la que se escribió el adaptador no había Roblox Studio ni el
directorio `ESTADIOS_TRAPOBALL` (solo el PDF «TRAPOBALL · Estadios: modelado y producción»). Todo lo demás está hecho y
probado: en cuanto la plantilla exista en el lugar y el interruptor esté encendido, la piel se monta sola.

Quién: el propietario o quien tenga permiso para subir activos al grupo o a la cuenta de la experiencia.
Dónde: **una copia de trabajo del lugar**, nunca el lugar publicado. Empieza por Playa.

## 1. Preparar la copia

1. `./scripts/build.sh` y abre `build/TRAPOBALL.rbxlx` en Studio (o sincroniza con `rojo serve`).
2. En `ReplicatedStorage` crea, si no existen, `TB_Assets` (Folder) › `Estadios` (Folder). Rojo no toca esa carpeta
   (`$ignoreUnknownInstances`), así que lo importado no se pierde al sincronizar.

## 2. Importar el GLB móvil

1. *Avatar → 3D Importer* › `Playa_Movil.glb` (el GLB «Móvil · partido»; el «Alta» es solo de referencia y no se monta
   en un partido).
2. Opciones del importador (los rótulos cambian con la versión de Studio; lo que importa es el resultado): importar
   como **un solo modelo**, **anclado**, conservando la **posición de la escena** y con el **pivote en el origen de la
   escena** (el centro del tapiz), unidad **stud**. La colisión que genere da igual: el adaptador desactiva colisión,
   contacto y consulta de todo lo que monta.
3. Anota los avisos que dé el importador y separa el fondo lejano del perímetro (p. 18).

## 3. Dejar la plantilla con el contrato del adaptador

El modelo importado se llama `Playa_Movil` y va en `ReplicatedStorage/TB_Assets/Estadios`. Dentro, cinco hijos (Folder o
Model) con estos nombres exactos — es la jerarquía de la página 18 del documento:

| Capa | Qué va dentro | Qué hace el adaptador al cambiar el tamaño de la cancha |
|---|---|---|
| `Campo` | El tapiz de sarga y nada más | Lo estira; la tela debe repetirse (ver nota de la puntada) |
| `Metas` | Los dos marcos, redes y sus adornos | Los mueve con su línea de gol; no cambian de tamaño |
| `Gradas` | Hamacas, gradas, pared de cordón, por sectores | Los repite por sectores a lo largo de la banda y del fondo |
| `Telon` | Mar, montañas o ciudad del fondo | Lo aleja lo que crece el campo; en calidad Baja no se monta |
| `Animados` | Nodos `Ola_…`, `Fuelle_…`, `Banderin_…` | Siguen a su punto del campo y se animan con los avisos |

Reglas:

- **Pivote**: el centro del tapiz, a cota 0, con la meta de Tomate en −X. Si el pivote del modelo no cae ahí, añade una
  pieza invisible llamada `Pivote` en ese punto (el adaptador la prefiere al pivote del modelo). Si tras importar Tomate
  queda en +X, pon `yaw = 180` en `AssetRegistry.Stadiums.Playa`.
- **Medida**: el tapiz (todo lo que haya en `Campo`) debe medir **112 × 64** centrado en el pivote, con ±0,5 studs. Si no, la
  piel **no se monta** y el motivo queda escrito (`tapiz_fuera_de_medida` o `pivote_descentrado`). Si el archivo viene en
  otra unidad, ajusta `scale` en el registro.
- **Puntada**: para que la tela se repita en vez de estirarse, el tapiz debe ser una `Part` con `Texture`
  (`StudsPerTileU/V`) o usar un `MaterialVariant`. Una `MeshPart` con `SurfaceAppearance` lleva la UV fija: a 112 × 64 se
  ve bien, pero si la cancha crece el adaptador lo avisa (`tela_estirada:<pieza>`).
- **Nodos animados** (hijos directos de `Animados`):
  - `Ola_…` (uno por banda): su pivote en el centro de la banda. Todo el nodo sube con la cresta; las piezas cuyo nombre
    empieza por `Espuma` cambian de opacidad y las que empiezan por `Zocalo` no se mueven.
  - `Fuelle_A` y `Fuelle_B`: pivote en la base, con el frente (−Z del pivote) hacia su diana. Las piezas `Zocalo…` no se
    mueven; las `Boquilla…` se encienden; el resto se acorta y se alarga sobre ese eje.
  - `Banderin_…`: pivote en el mástil; las piezas `Zocalo…` (el mástil) no giran.
- **Sectores que no se repiten** (un marcador, la grada con el hueco de la portería): atributo `NoRepetir = true`.
- **Piezas firma** (torres con flotador, muñecos de nieve, antenas, chimeneas): las originales agarrables se quedan en
  `Grabbables`. Solo cuando hayas comprobado que la pieza de la piel coincide con el agarre, pon en la plantilla el
  atributo `OcultaFirmas = true` para que la nativa deje de verse (sigue ahí para la física y el agarre).
- No hace falta borrar scripts, etiquetas ni atributos `TB_…` de lo importado: el adaptador los quita del clon.

## 4. Encender y comprobar (solo en la copia)

1. En una sesión de prueba de Studio, desde la consola de comandos **del servidor**:
   `game.ReplicatedStorage.LiveConfig:SetAttribute("pieles_estadio", true)`
   Vale para esa sesión: el servidor solo vuelve a publicar los interruptores si el almacén `TRAPOBALL_LiveConfig_v1`
   tiene la clave `switches`. **No escribas esa clave desde una copia que comparta universo con producción**: el
   almacén es el mismo y encenderías la piel para todos. En producción el interruptor nace **apagado** y solo lo
   cambia el propietario (clave `switches`, `pieles_estadio = true`).
2. Entra en un partido de Playa. En `Workspace/Estadio_Playa_<id>/Deco/Piel` mira los atributos:

   | Atributo | Debe decir |
   |---|---|
   | `Fuente` | `malla` (si dice `maqueta`, mira `Motivo`) |
   | `Motivo` | vacío |
   | `Avisos` | vacío (o la lista de piezas que hay que arreglar) |
   | `Triangulos` / `Presupuesto` | 36 679 / 45 000 para Playa |
   | `Cancha` | `112 x 64` |

3. Comprobaciones del documento (p. 18 y 19), con las tres cámaras de cada sede:
   - mide el tapiz, los dos postes y su separación: cada línea de gol a 56 studs del centro;
   - agarra un poste desde el suelo y colgado, tira al larguero, mete un gol (el balón entero cruza el plano) y rebota
     en las paredes: todo debe comportarse igual que con el interruptor apagado;
   - las cuatro colchonetas, las líneas, el círculo y las bandas se ven desde los dos lados;
   - espera a la ola (cada 30 s, aviso de 3 s): la espuma asoma en las dos bandas y la cresta sube al disparo;
   - destruye la arena durante un aviso (termina el partido): la siguiente se abre limpia;
   - Ajustes › *Reducir movimiento*: la ola y los fuelles se quedan quietos y se leen por contraste.
4. Repite con `Nieve_Movil` y `Tejado_Movil` (los nombres de archivo de estas dos sedes no aparecen en el documento: se
   han puesto por analogía con el de Playa; corrígelos en el registro si son otros).

## 5. Anotar lo importado

En `src/ReplicatedStorage/Shared/AssetRegistry.luau`, tabla `Imported`, una entrada por plantilla con la fecha, quién, la
ruta dentro del ZIP, el `sha256` de `Produccion/mediciones.json` y los IDs **que devuelva Studio**. Después,
`lune run scripts/export_estadios.luau` regenera `docs/estadios/manifiesto.json`. Con los triángulos por capa de
`mediciones.json` rellena `Config.StadiumSkins.Models.<Sede>.Movil.layers` para que el presupuesto de las canchas
grandes deje de ser una cota superior.

## 6. Cómo revertir la piel

Por orden de rapidez; ninguno toca la física ni requiere publicar:

1. **Interruptor** `pieles_estadio` a `false`: en la siguiente lectura (< 90 s) cada cliente desmonta la piel, restaura
   las piezas nativas y deja de dibujar el ambiente. Es el estado por defecto.
2. Quitar la plantilla de `TB_Assets/Estadios`: el estadio se ve nativo y la ola y los fuelles usan su maqueta.
3. Revertir el código: `git revert` del commit de U-17 (los cambios de servidor son tres: la hora en `hazardWarn`, los
   atributos `Hz…` de la arena y el aro del hielo).

La publicación de los activos y la promoción a producción quedan a la aprobación del propietario.
