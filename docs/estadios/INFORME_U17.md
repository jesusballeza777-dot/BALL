# U-17 · Integración de estadios: Playa, Nieve y Tejado

Encargo del propietario (1-12-2026) con el documento «TRAPOBALL · Estadios: modelado y producción» (22 pp.; texto en
`docs/arte/estadios/documento_estadios.txt`, láminas en `docs/arte/estadios/`).

**Qué había en la sesión y qué no.** Había el repositorio y el PDF. **No había** Roblox Studio, ni Blender, ni el directorio
`ESTADIOS_TRAPOBALL` (los seis GLB, las escenas editables, `Produccion/mediciones.json`, `Produccion/anclajes.json`,
`Mapas/Valores_PBR`). Siguiendo el propio encargo («si el entorno carece de acceso a Studio o de permiso para cargar activos,
completa el adaptador, las pruebas disponibles y el manifiesto con los campos pendientes explícitos; identifica el paso
manual que falta»), se entrega:

- el **adaptador completo** en Roblox, probado en Lune con Instances reales, detrás de un interruptor apagado;
- el **ambiente sincronizado** con los avisos y disparos del servidor, con piel y sin ella;
- el **manifiesto** de activos y pivotes con lo pendiente escrito como `PENDIENTE` (`manifiesto.json`);
- el **paso manual que falta**, exacto: `IMPORTAR_ESTADIOS.md`;
- la parte del único motor que se puede ejecutar aquí (la vista previa de three.js: relato de cada sede, campo al
  tamaño activo, ambiente sincronizado, capturas pareadas, láminas a tres columnas y métricas en móvil emulado) va en su
  propio documento, `VISTA_PREVIA_U17.md`.

Nada se ha publicado. No hay ningún ID de Roblox inventado ni ninguna ruta local presentada como recurso publicado.

**Lo que este informe NO puede afirmar.** El adaptador no se ha ejecutado nunca en Roblox. Lo probado es su lógica
(Lune, con Instances reales). Lo que Lune no tiene —`GetPivot`, `ScaleTo`, `PivotOffset`, `SurfaceAppearance`, la
réplica de instancias y `LocalTransparencyModifier` en el motor— se comprueba en el paso manual. Una auditoría
independiente del código (apartado 7) encontró dos fallos bloqueantes y trece importantes; están corregidos y con prueba.

## 1. Línea base

### Fuentes leídas

| Fuente | Qué dice |
|---|---|
| `Config.Field` | Campo base 112 × 64, área 64 × 14, pared 6, techo 40, portería 40 × 21, marco 6, red elástica 9, poste 1. `PlaySizes`: Amplio ×3 (336 × 192) y Gigante ×4 (448 × 256). `PlayScale = 2` |
| `Config.Stadiums` | Playa: ola en dos bandas de 8 studs, cada 30 s, aviso 3 s; cuatro torres con flotador. Nieve: hielo fijo de radio 18 en el centro; cuatro muñecos. Tejado: dos cañones (giro de 180°), cada 20 s, aviso 2 s; dos antenas y dos chimeneas |
| `Logic/StadiumDefinition` | Coordenadas del mapa → locales, zonas, trayectoria fija de los cañones, simetría |
| `Match/ArenaBuilder.build` | Construye `Estadio_<sede>_<id>` (Model) en `Workspace` con `Grabbables` y `Deco`; suelo, líneas, paredes, porterías, redes, cuatro colchonetas, límites, gradas y las piezas de cada sede |
| `Match/Match.stepHazards` | Con el reloj del partido emite `hazardWarn { kind, inSeconds }` y `hazard { kind, at }` y aplica el efecto (empuje de la ola, lanzamiento del cañón) |

### Quién crea, quién destruye, quién escucha

- **Crea** la arena `Match.new` (`ctx.ArenaBuilder.build(self.stadium, self.origin, self.id)`); el origen lo reparte
  `MatchService.allocateOrigin` (un estadio cada 420 studs a lo largo de X). `ReplicatedStorage/TB_Matches/<id>/Arena`
  (ObjectValue) apunta al modelo.
- **Destruye** la arena `Match:close` → `ArenaBuilder.destroy` → `model:Destroy()`. Antes pone `MatchId = ""` en cada
  jugador, así que el cliente desmonta la piel antes de que el modelo desaparezca.
- **Reciben** `hazardWarn` y `hazard` solo los jugadores humanos de ESE partido (`Match:broadcast` → `FireClient` con el
  id del partido). En el cliente los escuchaban dos módulos: `HUD` (rótulo) y `AudioController` (sonido). **No había ninguna
  presentación en el estadio.**
- **Rama de producción**: el repositorio solo tiene la rama de trabajo `claude/juego-volumen-1-0ywc66`; no hay rama de
  producción. A producción se llega construyendo con Rojo y publicando desde Studio, que es del propietario.
- **Vista previa**: `preview/src/05m_estadios.js` viste los estadios; el tamaño se elige en `Field.PlaySizes`
  (`02_sim.js`, `sizeName`) y la cancha se construye ya a ese tamaño.

### Hallazgos de la línea base

1. **Los dos motores no resuelven la misma escala.** Roblox construye siempre 112 × 64: ningún módulo lee `PlayScale`
   ni `PlaySizes`. La vista previa juega a 336 × 192 o 448 × 256. El adaptador no depende de ello (lee el tamaño de la
   arena), pero es una diferencia de juego que el propietario debe conocer (P-148).
2. **Error encontrado y arreglado**: `HUD` y `AudioController` comparaban `payload.kind == "ola"` y el servidor envía
   `"Ola"`: la ola salía siempre con el texto y el sonido del cañón.
3. **Aviso falso**: con el interruptor `OlaPlaya` apagado el servidor seguía avisando de una ola que no llegaba. Ya no
   avisa; si se apaga durante un aviso, el aviso caduca solo.
4. **Nieve**: el disco de hielo (radio 18, cara superior a 0,2) tapaba el círculo de saque (radio 14, a 0,03) y la línea
   de medio campo.
5. Revisión de la línea base: **`ac10760`**, el commit anterior al primero de U-17, construido en limpio en una carpeta
   aparte. Triángulos por fotograma en la vista previa (Amplio, formación del saque): Playa 111 435 (piel 7 112), Nieve
   109 393 (piel 6 024), Tejado 100 939 (piel 8 966).

### Capturas con las mismas cámaras

`tools/arte/capturar_sedes.js` fija cinco cámaras por sede (general, lateral, portería, jugador y grada) en función del
tamaño de la cancha y rotula cada captura con el motor, la revisión y la cancha. Línea base:
`docs/estadios/img/<Sede>_<vista>_antes.jpg` (`HTML=<ac10760>/preview/trapoball_preview.html REV=ac10760`).

Comparación a tres columnas (concepto | render del modelo entregado | captura real del motor):

| Sede | Concepto | Render del modelo (documento) | Motor real — vista previa, antes |
|---|---|---|---|
| Playa | ![](../arte/estadios/Playa_concepto.jpg) | ![](../arte/estadios/Playa_render_modelo.jpg) | ![](img/Playa_general_antes.jpg) |
| Nieve | ![](../arte/estadios/Nieve_concepto.jpg) | ![](../arte/estadios/Nieve_render_modelo.jpg) | ![](img/Nieve_general_antes.jpg) |
| Tejado | ![](../arte/estadios/Tejado_concepto.jpg) | ![](../arte/estadios/Tejado_render_modelo.jpg) | ![](img/Tejado_general_antes.jpg) |

La tercera columna es la vista previa (three.js r128). **No hay captura de Roblox**: sin Studio no se puede ejecutar el
lugar. Las capturas «después» (mismas cámaras, Amplio y Gigante) y las láminas compuestas están en `VISTA_PREVIA_U17.md`.

| Sede | Concepto | Render del modelo (documento) | Motor real — vista previa, después |
|---|---|---|---|
| Playa | ![](../arte/estadios/Playa_concepto.jpg) | ![](../arte/estadios/Playa_render_modelo.jpg) | ![](img/Playa_general_despues_alta.jpg) |
| Nieve | ![](../arte/estadios/Nieve_concepto.jpg) | ![](../arte/estadios/Nieve_render_modelo.jpg) | ![](img/Nieve_general_despues_alta.jpg) |
| Tejado | ![](../arte/estadios/Tejado_concepto.jpg) | ![](../arte/estadios/Tejado_render_modelo.jpg) | ![](img/Tejado_general_despues_alta.jpg) |

## 2. Integración sobre el flujo normal de partidas

No se ha creado ningún flujo paralelo: la arena la sigue construyendo `ArenaBuilder` dentro de `Match.new` y la piel se
monta encima, en el cliente.

```
Match.new → ArenaBuilder.build ─→ Estadio_<sede>_<id>   (servidor: física, agarres, redes, líneas, colchonetas)
                                   ├─ Grabbables         (piezas originales etiquetadas TB_Grabbable)
                                   └─ Deco
                                       └─ Piel            (cliente, solo presentación, una por arena)
                                           ├─ Campo  ├─ Metas  ├─ Gradas  ├─ Telon
                                           └─ Animados   (Ola_…, Fuelle_…, Banderin_…)
```

| Pieza | Archivo | Qué hace |
|---|---|---|
| Datos | `Config.StadiumSkins` | Capas y operación de cada una, presupuesto, tiempos del ambiente, alturas, aro del hielo, medidas de los GLB del documento |
| Registro | `Shared/AssetRegistry` (`Stadiums`) | Plantilla `<Sede>_Movil` en `ReplicatedStorage/TB_Assets/Estadios`, pivote, giro, escala y lo pendiente. `Imported` sigue vacío |
| Reglas puras | `Logic/StadiumSkin` | Ejes del archivo, plano de montaje para el tamaño activo, presupuesto tras repetir, línea de tiempo y poses |
| Montaje | `Arena/SkinMount` | Mide la plantilla, la clona en `Deco > Piel`, la coloca, la sanea y oculta —solo a la vista— la pieza nativa que cubre |
| Estado | `Arena/SkinController` | Qué arena está vestida y en qué pose está el ambiente; sin servicios de Roblox, probado entero en Lune |
| Conexión | `Arena/StadiumPresenter` | Solo conecta el controlador a `MatchEvent`, a los ajustes, al interruptor y a un único bucle de fotograma |
| Reloj del servidor | `Logic/StadiumDefinition` (`periodicStep`, `gate`, `pendingWarn`) | Un aviso y un disparo por ciclo; nunca un disparo sin su aviso; aviso repetido tras una parada |
| Servidor | `Match.stepHazards`, `ArenaBuilder`, `LiveOps` | El aviso lleva su hora y lo que falta de verdad, y queda en atributos de la arena; `Origin`, `FieldLength`, `FieldWidth`; aro del hielo; interruptores forzables solo en Studio |

Garantías del montaje (cada una con su prueba en `tests/specs/u17_estadios.spec.luau`):

- **Una piel por instancia de arena**, en `Deco`; montar dos veces no deja dos.
- Todo lo montado queda **anclado y con `CanCollide`, `CanTouch` y `CanQuery` desactivados**, sin masa, sin scripts, sin
  etiquetas y sin atributos `TB_…`.
- Se conservan `TB_Grabbable`, `TB_Floor`, las consultas del balón, las paredes, los rebotes, el plano de gol, las redes y
  las cuatro colchonetas: el adaptador no escribe en ninguna pieza nativa salvo `LocalTransparencyModifier`.
- **Duplicados visibles: solo cambia la presentación, y solo si la piel cubre de verdad a la pieza nativa** (su centro
  cae dentro de una pieza de esa capa). Si no la cubre se queda a la vista y se anota `sin_cobertura`: así no puede
  quedar una pared que rebota y no se ve. La oculta se marca y se restaura al desmontar, y también si un montaje
  anterior se quedó a medias. Nunca se ocultan líneas, círculo, colchonetas, límites, suelos ni marcadores de peligro.
- La plantilla **se mide antes de montarla**, ya escalada: tapiz de 112 × 64 centrado en el pivote (± 0,5) y con su cara
  superior a cota cero; con muchas más mallas que el GLB móvil (el «Alta») se rechaza. Si no cumple, queda el estadio
  nativo y el motivo escrito en un atributo.
- Una pieza que, ya colocada, llegaría al estadio vecino no se monta. Con la separación actual (420 studs) cabe el
  campo base; **no cabe una cancha Gigante** (448 de largo): si Roblox adopta canchas mayores, `Field.ArenaSpacing`
  tiene que crecer antes (P-148).
- Si montar falla (plantilla rota), se deshace lo hecho, el estadio queda nativo, el error se anota en la arena
  (`PielError`) y no se reintenta en bucle.

## 3. El campo al tamaño activo

`StadiumSkin.layout(L, W)` da el plano para cualquier cancha; `place` coloca cada pieza según su capa:

| Capa | Operación | Base 112 × 64 | Amplio 336 × 192 | Gigante 448 × 256 |
|---|---|---|---|---|
| Campo | Se estira la pieza; la tela se repite sola si es `Part` + `Texture` o `MaterialVariant` (el adaptador no toca la UV) | — | × 3 | × 4 |
| Metas | Viajan con su línea de gol; 40 × 21, marco 6 y red 9 intactos | x = ± 56 | ± 168 | ± 224 |
| Gradas (banda) | Se repite la hilera completa (7 módulos de 16) | 1 vez | 3 veces, casan justas | 4 veces, casan justas |
| Gradas (fondo) | Se repite a lo ancho | 1 | 3 | 4 |
| Telón | Se aleja lo que crece el campo | — | + 112 / + 64 | + 168 / + 96 |
| Animados | La ola conserva su distancia a la línea de banda y se repite por sectores; fuelles y banderines siguen a su punto | — | ola × 3 | ola × 4 |

En Roblox, hoy, la cancha es la base: nada se estira ni se repite. La tabla de Amplio y Gigante está probada con
Instances en Lune (tapiz de 336 × 192, metas en ± 171 con su tamaño intacto, 42 módulos de hamaca de 16 studs) para el
día en que el propietario decida agrandar el campo de Roblox.

Limitaciones conocidas de la repetición (latentes: Roblox juega hoy a 112 × 64): en Amplio el sector del fondo se
repite tres veces, hueco de la portería incluido, y en Gigante (cuatro sectores) la junta cae detrás del centro de la
boca; hasta ver el GLB, el sector con el hueco debe marcarse `NoRepetir`. Una cancha que no sea múltiplo de la plantilla
estira los sectores para que casen y lo anota (`sectores_ajustados`).

Legibilidad y z-fighting en Roblox: las marcas nativas son `Part` (se ven desde cualquier lado) y cada capa va 0,01
por encima de la anterior (`StadiumSkins.Lift`, que ya usa `ArenaBuilder`). Lo que el adaptador garantiza es que no
oculta ninguna marca y que el tapiz importado no las tapa (su cara superior no puede pasar de +0,02); que el resto de
la piel no tape una línea es una comprobación del paso manual. **Nieve**: el círculo de saque y el tramo de la línea de medio campo que
cruza el disco se dibujan ahora sobre el hielo, y el disco lleva un aro fino #557799 (`AroHielo`, 48 segmentos de 0,5).

Límite conocido: una `MeshPart` con `SurfaceAppearance` lleva la UV fija; si la cancha crece, la puntada se estiraría.
El adaptador lo detecta y lo anota (`tela_estirada:<pieza>`); la solución es de arte (tapiz como `Part` con `Texture` o
`MaterialVariant`) y está en el procedimiento.

## 4. El relato de cada sede

En Roblox el relato lo trae la piel importada (pendiente del paso manual). Lo que el adaptador ya resuelve por sede:

| Sede | Nodos animados | Pieza nativa que se oculta solo a la vista | Piezas firma agarrables (se conservan) |
|---|---|---|---|
| Playa | `Ola_Norte` y `Ola_Sur`, una por banda de 8 studs: franja de aviso en el suelo (z = ± 28) y cordón de la cresta sobre la pared | — | 4 torres con flotador en (± 52, ± 28) |
| Nieve | Ninguno de peligro (hielo fijo); `Banderin_…` de la piel | — | 4 muñecos en (± 51, ± 27) |
| Tejado | `Fuelle_A` en (−28, −29) → diana (24, 12); `Fuelle_B` en (28, 29) → (−24, −12); cada uno con su cañón | El cañón (`CanonAireA`/`B`) cuyo fuelle existe | 2 antenas y 2 chimeneas |

Lo que NO está en Roblox y depende de la piel importada: toda la pieza de cada sede (hamacas, sombrillas, palmeras,
gradas de edredón, montañas, banco de sastre, arcada, marquesinas, marcador), sus telas (trama, normales, rugosidad) y
su iluminación. Sin la piel, Roblox sigue viéndose como antes y solo añade las maquetas de la ola y de los fuelles.

En la vista previa el relato se dibuja de forma procedural con las paletas del documento (`VISTA_PREVIA_U17.md`, §1 y §7:
qué piezas hay y qué diferencias quedan frente al modelo entregado).

## 5. Ambiente sincronizado con la acción

- **Solo la arena que toca**: el presentador monta la arena de `TB_Matches/<MatchId>/Arena` y descarta los eventos cuyo
  id de partido no sea el suyo.
- **Hora del servidor**: `hazard` ya traía `at`; ahora `hazardWarn` también, con **lo que falta de verdad** para el
  disparo. La pose de cada nodo es una función de (hora del aviso, duración, hora del disparo,
  `Workspace:GetServerTimeNow()`).
- **Un aviso puede caducar**: si el servidor no dispara (LiveOps apagó la ola durante el aviso), la señal se retira sola
  0,6 s después de la hora prevista, con 0,5 s de salida suave. Y al revés: **nunca hay disparo sin su aviso** (si el
  aviso se suprimió, el disparo de ese ciclo se salta aunque el interruptor se encienda entre medias).
- **Paradas**: el reloj del partido se detiene en un gol o una falta; al reanudarse el juego el servidor repite el aviso
  pendiente con el tiempo que queda.
- **Sin saltos**: el disparo arranca desde la pose que había en su instante, llegue tarde o tras un aviso corto.
- **Sin acumulación**: no hay tweens, partículas, sonidos ni conexiones por aviso. Hay un único bucle para todo el
  ambiente; al cambiar de partido o destruirse la arena se desmonta todo y se restauran las piezas nativas. Repetir un
  aviso (reconexión, evento más atributo) no cambia nada.
- **Quien entra tarde** lee `HzKind`, `HzWarnAt`, `HzWarnFor` y `HzFireAt` de la arena y cae en la misma pose.
- **Playa**: la espuma asoma en las dos bandas durante el aviso (hasta el 15 % de la cresta), la cresta sube 0,56 studs
  al disparo autorizado (máximo a 0,5 s) y se asienta suave a 1,5 s.
- **Tejado**: los dos fuelles se comprimen al 78 % durante el aviso, se expanden al 109 % en 0,125 s y vuelven al 100 %;
  cada uno sobre el eje de su propia diagonal. Las dianas nativas (`Aterrizaje…`) siguen visibles.
- **Nieve**: hielo fijo; solo oscilan los banderines de la piel (+ 6,3° / − 5,2° en 2 s).
- **Movimiento reducido**: nada se mueve; la banda se marca con una franja fija de color oscuro (#1F4E5A al 85 % en el
  aviso y al 100 % en el disparo; contraste calculado sobre la arena ≥ 3:1, con prueba) y la boquilla del fuelle se
  enciende. Con una malla importada la señal depende de que el nodo traiga piezas `Espuma…`/`Boquilla…`: si la ola no
  las trae, el adaptador añade su franja; si el fuelle no las trae, se anota (`nodo_sin_senal`).
- **Calidad «Baja»** (solo si el jugador la elige; «Automática» en móvil ya no cuenta como baja): sin telón lejano, sin
  partículas y con los banderines quietos; las señales se conservan.
- **Emparejado**: cada ola con su banda y cada fuelle con su cañón. Si la piel trae solo uno, el otro lleva maqueta y se
  anota (`falta_nodo`); un fuelle que no apunta a su diana (± 10°) se anota (`eje_fuelle`).

El sonido no se ha tocado más que para arreglar el error de `"ola"`: sigue saliendo de `AudioController`.

## 6. Demostración

### Pruebas (Lune, `lune run tests/run.luau`: 564 correctas, 0 fallidas; 79 son de U-17)

| Qué pide el encargo | Cómo está probado | Dónde no llega la prueba |
|---|---|---|
| Dos arenas simultáneas | Dos arenas con Instances: la piel de una no toca la otra; el controlador pasa de una a otra sin dejar nada | Dos partidos reales en un servidor: pendiente de Studio |
| Cambio de sede | Desmontar Playa y montar Tejado: no queda carpeta, nodo ni pieza oculta de la anterior | — |
| Cliente que entra tarde | El controlador, montado tarde sobre una arena con sus marcas, cae en la misma pose (fuelle ya comprimido) | Replicación real de atributos: pendiente de Studio |
| Arena destruida durante un aviso | El controlador desmonta, y la arena siguiente no hereda el aviso | — |
| Montaje que falla | Queda el estadio nativo, el error se anota y no se reintenta | — |
| Regla del servidor | Un aviso y un disparo por ciclo; nunca disparo sin aviso; aviso repetido tras una parada | El bucle real del partido: pendiente de Studio |
| Con piel y sin piel | Plantilla con las cinco capas; sin plantilla (maquetas); plantilla sin ola (la maqueta la suple) | Una plantilla importada de verdad |
| Aviso que caduca, eventos repetidos | Línea de tiempo: aviso → disparo, aviso sin disparo, repetidos, orden cambiado, ciclo siguiente | — |
| Poses | Ola 0,56 / 0,5 s / 1,5 s sin saltos; fuelle 78 % → 109 % → 100 %; banderín; versiones sin movimiento | — |
| Presupuesto de 45 000 tras repetir | Las tres pieles móviles caben en 112 × 64; en Amplio y Gigante, sin reparto por capas, la cota superior no se da por buena | Recuento real por capa: `mediciones.json` |

`./scripts/build.sh` completo en verde (sintaxis, referencias, rutas de Config, selene 0/0, pruebas y los tres lugares).
`StadiumPresenter` (unas 150 líneas) usa servicios de Roblox y no se puede ejecutar en Lune: se ha reducido a conectar
eventos; el estado que antes llevaba él está en `SkinController`, con sus pruebas. Lo que sigue sin prueba es esa
conexión y todo lo que solo existe en el motor.

### Métricas

- **Presupuesto**: Playa 36 679, Nieve 41 684 y Tejado 36 701 triángulos (GLB móvil, cifras del documento, p. 17) contra
  45 000, sin repetir nada, que es lo que Roblox construye hoy. Son cifras **declaradas**: el motor no deja contar
  triángulos a un script, así que el atributo se llama `TriangulosDeclarados` y lo que sí se cuenta es el número de
  mallas de la plantilla (huella contra el GLB «Alta»). La medida real es del paso manual.
- **4 contra 4 en móvil, p50/p95**: no se puede medir sin un dispositivo ni Studio. Queda en el procedimiento. Las medidas
  de la vista previa en móvil emulado (SwiftShader, no un dispositivo) están en `VISTA_PREVIA_U17.md` §5: el p50 del
  fotograma mejora o se mantiene en las seis combinaciones de sede y cancha, y la memoria de vídeo deja de crecer de un
  partido a otro (antes perdía unas mil geometrías por partido).

### Archivos

Nuevos: `Shared/Logic/StadiumSkin.luau`, `StarterPlayerScripts/Arena/SkinMount.luau`,
`StarterPlayerScripts/Arena/SkinController.luau`, `StarterPlayerScripts/Arena/StadiumPresenter.luau`,
`tests/specs/u17_estadios.spec.luau`,
`scripts/export_estadios.luau`, `tools/arte/capturar_sedes.js`, `docs/estadios/*`, `docs/arte/estadios/*`.

Cambiados: `Shared/Config.luau` (`StadiumSkins`, `Field.ArenaSpacing`, interruptor, `LiveOps.StudioOverridePrefix`),
`Shared/AssetRegistry.luau`, `Shared/Logic/StadiumDefinition.luau` (reloj y compuerta de los peligros),
`Match/ArenaBuilder.luau` (atributos, alturas desde la Config y aro del hielo), `Match/Match.luau` (hora del aviso,
tiempo restante, atributos y aviso tras una parada), `Match/MatchService.luau` (separación desde la Config),
`Meta/LiveOps.luau` (interruptores forzables solo en Studio), `Main.client.luau`, `UI/Screens/HUD.luau`,
`Audio/AudioController.luau`, `scripts/export_preview.luau`, `tests/run.luau`, `tests/specs/vol3.spec.luau`.

### Lo que falta (y de quién depende)

| Pendiente | Depende de |
|---|---|
| Importar `Playa_Movil.glb` (y después Nieve y Tejado) y dejar la plantilla con el contrato | Studio y permiso de subida: propietario. `IMPORTAR_ESTADIOS.md` |
| `sha256`, triángulos por capa y anclajes | `Produccion/mediciones.json` y `anclajes.json` del paquete |
| Confirmar los nombres de archivo de Nieve y Tejado | El paquete (el documento solo nombra `Playa_Movil.glb`) |
| Fidelidad y colisión en Studio: tres cámaras por sede, agarre de postes, tiro al larguero, cruce completo del balón y rebote | Studio |
| Partida 4 contra 4 en dispositivo: p50/p95, memoria y picos de aviso y disparo, en los dos equipos | Dispositivo |
| Decidir si Roblox juega a 112 × 64 o adopta Amplio/Gigante | Propietario (P-148) |
| Fondos de portería en canchas grandes: marcar `NoRepetir` el sector que trae el hueco de la portería | El GLB |
| Materiales: canal verde de las normales con luz rasante, rugosidades 0,87 / 0,53 / 0,36 y teselas de 256 px (p. 16) | Studio |
| Tejado: brillo desde los dos fondos; balón y uniformes legibles delante de las dos porterías | Studio |
| Sondas en el centro de cada portería; cámaras lateral, de Expulsado y de repetición frente a la decoración | Studio |
| Medir los triángulos reales (el atributo es la cifra declarada) | Studio (MicroProfiler) |
| Sistema de servidor para Amplio/Gigante: `Field.ArenaSpacing` debe crecer antes | Propietario (P-148) |

### Cómo revertir

| Qué | Cómo | Qué NO deshace |
|---|---|---|
| La piel y el ambiente | Interruptor `pieles_estadio` a `false` (su valor por defecto): cada cliente desmonta y restaura las piezas nativas | Los cambios de servidor |
| Solo la malla importada | Quitar la plantilla de `TB_Assets/Estadios` | — |
| Los cambios de servidor | `git revert` de los commits de U-17: hora y tiempo restante del aviso, atributos de la arena, aviso tras una parada, «ola apagada = ni aviso ni disparo», círculo y aro del hielo en Nieve, arreglo de `"ola"`, `Field.ArenaSpacing` | — |

La publicación de los activos y la promoción a producción quedan a la aprobación del propietario.

## 7. Auditoría independiente del lado de Roblox

Un agente auditor revisó el código (no un resumen) contra las páginas 20–22 del documento. Encontró 2 fallos
bloqueantes, 13 importantes y 8 menores; ninguno afectaba al juego con el interruptor apagado.

| Hallazgo | Qué pasaba | Corrección |
|---|---|---|
| B1 | El procedimiento decía que un atributo puesto a mano encendía el interruptor; el servidor lo reescribía en menos de un minuto | Atributo `TB_Switch_<nombre>` en `Workspace`, que solo se lee en Studio |
| B2 | Una sola pieza en una capa ocultaba todas las nativas de su grupo, estuvieran cubiertas o no (pared que rebota y no se ve) | Se oculta pieza a pieza y solo si la piel la cubre; el suelo de la portería ya no se oculta nunca |
| I1 | Con la ola apagada se suprimía el aviso; si se encendía durante la ventana, la ola salía sin avisar | Compuerta pura con prueba: sin aviso no hay disparo |
| I2, I3 | El pivote de un nodo de una sola pieza ignoraba el que le puso el artista; `scale` medía antes de escalar | `GetPivot` primero; se escala y luego se mide |
| I4, I5 | Un solo fuelle ocultaba los dos cañones; la franja sin movimiento no contrastaba (1,1:1) | Emparejado por cañón y por banda; franja oscura con contraste ≥ 3:1 |
| I6 | En móvil, la calidad «Automática» dejaba el estadio sin telón | Solo la calidad «Baja» elegida a mano recorta |
| I7, I8 | No se medía la cota del tapiz; el margen con el vecino se medía en la plantilla y no en la cancha | Cota y pivote obligatorios; se mide la pieza ya colocada |
| I9, I10 | El presentador no tenía pruebas ni red; una pieza nativa tardía quedaba duplicada | `SkinController` probado, montaje protegido, piezas tardías atendidas |
| I11–I13 | Triángulos «medidos» que eran declarados; frases del informe sin respaldo; pendientes sin anotar | Atributo renombrado, huella de mallas, informe y procedimiento corregidos |
| Menores | Maqueta de la ola en el suelo y no sobre el cordón; saltos de pose si el disparo llega tarde; saneado después de emparentar; valores de Config sin uso | Corregidos (la ola sube sobre la pared, el disparo arranca de la pose que había, se sanea antes de montar) |

Notas del auditor antes de las correcciones: fidelidad a las láminas en Roblox 2/10 (sin la piel importada no se ve nada
del documento), reglas y seguridad de juego 7/10, calidad técnica 6/10, claridad 4/10, honestidad documental 6/10,
cobertura del encargo 4/10 (todo lo que depende de Studio, del paquete y de un dispositivo). La fidelidad y la cobertura
no suben con código: dependen del paso manual.
