# Importar la piel de un estadio en Studio (U-17)

Este es **el paso manual que falta**. En la sesión en la que se escribió el adaptador no había Roblox Studio ni el
directorio `ESTADIOS_TRAPOBALL` (solo el PDF «TRAPOBALL · Estadios: modelado y producción»). El adaptador está escrito y
probado en Lune, pero **no se ha ejecutado nunca en Studio**: este procedimiento es también su primera prueba real.

Quién: el propietario o quien tenga permiso para subir activos al grupo o a la cuenta de la experiencia.
Dónde: **una copia de trabajo del lugar**, nunca el lugar publicado. Empieza por Playa.

## 1. Preparar la copia

1. `./scripts/build.sh` y abre `build/TRAPOBALL_Match.rbxlx` (el lugar de partido; `TRAPOBALL.rbxlx` sirve para probar
   todo junto). **Guárdalo con otro nombre fuera de `build/`**: `build.sh` regenera esos archivos y pisaría lo importado.
2. En `ReplicatedStorage` crea, si no existen, `TB_Assets` (Folder) › `Estadios` (Folder). Rojo no toca esa carpeta
   (`$ignoreUnknownInstances`), así que lo importado no se pierde al sincronizar con `rojo serve`.
3. Comprueba que `Workspace.StreamingEnabled` está **apagado** (así sale de `build.sh`). Un lugar nuevo de Studio lo trae
   encendido: con él, las piezas de la arena llegarían a trozos.
4. La plantilla debe acabar en **todos los lugares que jueguen partidos** (el de partido y, si se usa, el único).

## 2. Importar el GLB móvil

1. *Avatar → 3D Importer* › `Playa_Movil.glb` (el GLB «Móvil · partido»; el «Alta» es solo de referencia: si se importa
   por error, el adaptador lo rechaza con `demasiadas_mallas`).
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
| `Telon` | Mar, montañas o ciudad del fondo | Lo aleja lo que crece el campo; en calidad «Baja» no se monta |
| `Animados` | Nodos `Ola_…`, `Fuelle_…`, `Banderin_…` | Siguen a su sitio y se animan con los avisos |

Reglas:

- **Pivote**: el centro del tapiz, con la **cara superior del tapiz a cota 0** y la meta de Tomate en −X. Si el pivote
  del modelo no cae ahí, añade una pieza invisible llamada `Pivote` en ese punto (el adaptador la prefiere). Si tras
  importar Tomate queda en +X, pon `yaw = 180` en `AssetRegistry.Stadiums.Playa`.
- **Medida**: el tapiz (todo lo que haya en `Campo`) debe medir **112 × 64** centrado en el pivote (± 0,5) y con su cara
  superior entre −0,05 y +0,02 (más alto taparía las líneas nativas). Si no, la piel **no se monta** y el motivo queda
  escrito. Si el archivo viene en otra unidad, ajusta `scale` en el registro: se escala primero y se mide después.
- **Puntada**: para que la tela se repita en vez de estirarse, el tapiz debe ser una `Part` con `Texture`
  (`StudsPerTileU/V`) o usar un `MaterialVariant`. Una `MeshPart` con `SurfaceAppearance` o `TextureID` lleva la UV fija:
  a 112 × 64 se ve bien, pero si la cancha crece el adaptador lo avisa (`tela_estirada`).
- **Nodos animados** (hijos directos de `Animados`; el pivote que cuenta es el que tenga la pieza en Studio):
  - `Ola_…`, **una por banda** (la de z negativa es «Norte»). Se coloca conservando su distancia a la línea de banda y
    se repite por sectores a lo largo. Todo el nodo sube con la cresta (en las láminas la cresta va sobre la pared de
    cordón; el borde del campo no se mueve). Las piezas cuyo nombre empieza por `Espuma` cambian de opacidad y son **la
    señal de aviso**: si el nodo no trae ninguna, el adaptador añade su propia franja y lo anota (`nodo_sin_senal`).
    Las que empiezan por `Zocalo` no se mueven.
  - `Fuelle_A` y `Fuelle_B` (el sufijo es el id del cañón): pivote en la **base**, con el frente (−Z del pivote) hacia
    **su diana**; si se desvía más de 10° se anota (`eje_fuelle`). Las piezas `Zocalo…` no se mueven; las `Boquilla…` se
    encienden cambiando su `Color` (deben ser piezas sin `SurfaceAppearance`, o no se teñirán); el resto se acorta y se
    alarga sobre ese eje. El cañón nativo solo se oculta —a la vista— si su fuelle existe.
  - `Banderin_…`: pivote en el mástil; las piezas `Zocalo…` (el mástil) no giran.
- **Sectores que no se repiten** (un marcador, la grada con el hueco de la portería): atributo `NoRepetir = true`.
- **Duplicados**: una pieza nativa solo se oculta —a la vista y en ese cliente— si una pieza de la capa correspondiente
  la **cubre** (su centro cae dentro). Si no, se queda visible y se anota `sin_cobertura:<pieza>`: es la lista de lo que
  hay que revisar (¿falta esa parte en la piel?, ¿está en otra capa?). Las piezas con color de equipo (postes, larguero)
  solo desaparecen si la meta de la piel las cubre: comprueba que la meta importada sigue identificando el lado.
- **Piezas firma** (torres con flotador, muñecos de nieve, antenas, chimeneas): las originales agarrables se quedan en
  `Grabbables`. Solo cuando hayas comprobado que la pieza de la piel coincide con el agarre, pon en la plantilla el
  atributo `OcultaFirmas = true`.
- No hace falta borrar scripts, sonidos, etiquetas ni atributos `TB_…` de lo importado: el adaptador los quita del clon.

## 4. Encender y comprobar (solo en la copia)

1. **Interruptor, solo para Studio.** En `Workspace` añade el atributo booleano `TB_Switch_pieles_estadio = true`
   (panel de Propiedades › Atributos). El servidor lo publica al momento y manda sobre el almacén **únicamente dentro
   de Studio**; en un servidor real ese atributo no se lee. No escribas la clave `switches` del almacén
   `TRAPOBALL_LiveConfig_v1` desde una copia que comparta universo con producción: el almacén es el mismo. En
   producción el interruptor nace **apagado** y solo lo cambia el propietario.
2. Entra en un partido de Playa. En `Workspace/Estadio_Playa_<id>/Deco/Piel` mira los atributos:

   | Atributo | Debe decir |
   |---|---|
   | `Fuente` | `malla` (si dice `maqueta`, mira `Motivo`) |
   | `Motivo` | vacío. Si no: `tapiz_fuera_de_medida`, `pivote_descentrado`, `tapiz_fuera_de_cota`, `sin_pivote`, `demasiadas_mallas`, `no_se_puede_escalar`, `cota_superior_excede` |
   | `Avisos` | vacío, o la lista de lo que hay que arreglar: `sin_cobertura:…`, `tela_estirada:…`, `invade_vecina:…`, `falta_nodo:…`, `nodo_sin_senal:…`, `nodo_sin_sitio:…`, `eje_fuelle:…`, `sectores_ajustados` |
   | `Mallas` | las MeshPart contadas en la plantilla (Playa ≈ 150, Nieve ≈ 130, Tejado ≈ 168) |
   | `TriangulosDeclarados` / `Presupuesto` | 36 679 / 45 000 para Playa. Es la cifra **del documento**: el motor no puede contar triángulos; mídelos de verdad con el *MicroProfiler* o las estadísticas de render |
   | `Cancha` | `112 x 64` |

   Si no aparece la carpeta `Piel`, mira en el modelo de la arena (vista del cliente) el atributo `PielError`: es el
   error que dio el montaje; el estadio queda nativo y no se reintenta con esa arena.
3. Comprobaciones del documento (pp. 18, 19 y 21), con las tres cámaras de cada sede:
   - mide el tapiz, los dos postes y su separación: cada línea de gol a 56 studs del centro; pon una sonda en el centro
     de cada portería y comprueba que coincide con la boca de la piel;
   - agarra un poste desde el suelo y colgado, tira al larguero, mete un gol (el balón entero cruza el plano), rebota
     en las paredes y repite las mismas jugadas con el interruptor apagado: todo debe comportarse igual;
   - las cuatro colchonetas, las líneas, el círculo, las áreas y las bandas se ven desde los dos lados y nada de la piel
     las tapa; el balón y los dos uniformes se leen delante de **las dos** porterías (en Tejado, compara el brillo
     desde los dos fondos);
   - materiales: albedo sRGB y normal de datos (revisa el canal verde con luz rasante), rugosidad 0,87 en sarga y punto,
     0,53 en madera y 0,36 en hielo, teselas de 256 px en móvil (p. 16);
   - las cámaras lateral, de Expulsado y de repetición no atraviesan la decoración (no tiene consulta: la cámara no
     choca con ella) y el banquillo nativo (z = +58) no queda dentro de una grada;
   - espera a la ola (cada 30 s, aviso de 3 s): la franja asoma en las dos bandas y la cresta sube al disparo; en
     Tejado, los dos fuelles se comprimen 2 s y se expanden a la vez;
   - termina el partido durante un aviso: la arena siguiente se abre limpia;
   - Ajustes › *Reducir movimiento*: la ola y los fuelles se quedan quietos y la franja se ve oscura sobre la arena.
4. Repite con `Nieve_Movil` y `Tejado_Movil` (los nombres de archivo de estas dos sedes no aparecen en el documento: se
   han puesto por analogía con el de Playa; corrígelos en el registro si son otros).
5. Dispositivo: partida 4 contra 4 en dos móviles, tiempo de fotograma p50 y p95, memoria y picos durante el aviso y el
   disparo, desde los dos equipos (p. 19).

## 5. Anotar lo importado

En `src/ReplicatedStorage/Shared/AssetRegistry.luau`, tabla `Imported`, una entrada por plantilla con la fecha, quién, la
ruta dentro del ZIP, el `sha256` de `Produccion/mediciones.json` y los IDs **que devuelva Studio**. Después,
`lune run scripts/export_estadios.luau` regenera `docs/estadios/manifiesto.json`. Con los triángulos por capa de
`mediciones.json` rellena `Config.StadiumSkins.Models.<Sede>.Movil.layers` para que el presupuesto de las canchas
grandes deje de ser una cota superior.

## 6. Cómo revertir

| Qué quieres deshacer | Cómo | Qué NO deshace |
|---|---|---|
| La piel y el ambiente (ola, fuelles) | Interruptor `pieles_estadio` a `false` (su valor por defecto): en la siguiente lectura cada cliente desmonta la piel y restaura las piezas nativas | Los cambios de servidor de abajo |
| Solo la malla importada | Quitar la plantilla de `TB_Assets/Estadios`: el estadio se ve nativo y el ambiente usa sus maquetas | — |
| Los cambios de servidor | `git revert` de los commits de U-17. Son: la hora y el tiempo restante en `hazardWarn`; los atributos `Hz…`, `Origin`, `FieldLength` y `FieldWidth` de la arena; el aviso repetido tras una parada; «con la ola apagada no se avisa ni se dispara»; en Nieve, el círculo de saque sobre el hielo y el aro; el arreglo de `"ola"`/`"Ola"` en HUD y audio; `Field.ArenaSpacing` | — |

La publicación de los activos y la promoción a producción quedan a la aprobación del propietario.
