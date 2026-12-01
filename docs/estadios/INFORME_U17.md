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
- en el único motor que se puede ejecutar aquí (la vista previa de three.js), el relato de cada sede, el campo al tamaño
  activo y las capturas pareadas: `VISTA_PREVIA_U17.md`.

Nada se ha publicado. No hay ningún ID de Roblox inventado ni ninguna ruta local presentada como recurso publicado.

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
- **Destruye** la arena `Match:finish` → `ArenaBuilder.destroy` → `model:Destroy()`.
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
5. Revisión de la línea base: `7cf4e19`. Triángulos por fotograma en la vista previa (Amplio): Playa 145 583 (piel
   7 112), Nieve 153 625 (piel 6 024), Tejado 108 161 (piel 8 966).

### Capturas con las mismas cámaras

`tools/arte/capturar_sedes.js` fija cinco cámaras por sede (general, lateral, portería, jugador y grada) en función del
tamaño de la cancha y rotula cada captura con el motor, la revisión y la cancha. Línea base:
`docs/estadios/img/<Sede>_<vista>_antes.jpg`.

Comparación a tres columnas (concepto | render del modelo entregado | captura real del motor):

| Sede | Concepto | Render del modelo (documento) | Motor real — vista previa, antes |
|---|---|---|---|
| Playa | ![](../arte/estadios/Playa_concepto.jpg) | ![](../arte/estadios/Playa_render_modelo.jpg) | ![](img/Playa_general_antes.jpg) |
| Nieve | ![](../arte/estadios/Nieve_concepto.jpg) | ![](../arte/estadios/Nieve_render_modelo.jpg) | ![](img/Nieve_general_antes.jpg) |
| Tejado | ![](../arte/estadios/Tejado_concepto.jpg) | ![](../arte/estadios/Tejado_render_modelo.jpg) | ![](img/Tejado_general_antes.jpg) |

La tercera columna es la vista previa (three.js r128). **No hay captura de Roblox**: sin Studio no se puede ejecutar el
lugar. Las capturas «después» y las láminas compuestas están en `VISTA_PREVIA_U17.md`.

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
| Montaje | `Arena/SkinMount` | Clona la plantilla en `Deco > Piel`, la coloca, la sanea y oculta —solo a la vista— la pieza nativa que tapa |
| Presentación | `Arena/StadiumPresenter` | Decide qué arena viste este cliente, escucha `hazardWarn`/`hazard` y mueve los nodos con la hora del servidor |
| Servidor | `Match.stepHazards`, `ArenaBuilder` | El aviso lleva su hora y queda en atributos de la arena; `Origin`, `FieldLength`, `FieldWidth`; aro del hielo |

Garantías del montaje (cada una con su prueba en `tests/specs/u17_estadios.spec.luau`):

- **Una piel por instancia de arena**, en `Deco`; montar dos veces no deja dos.
- Todo lo montado queda **anclado y con `CanCollide`, `CanTouch` y `CanQuery` desactivados**, sin masa, sin scripts, sin
  etiquetas y sin atributos `TB_…`.
- Se conservan `TB_Grabbable`, `TB_Floor`, las consultas del balón, las paredes, los rebotes, el plano de gol, las redes y
  las cuatro colchonetas: el adaptador no escribe en ninguna pieza nativa salvo `LocalTransparencyModifier`.
- **Duplicados visibles: solo cambia la presentación.** La pieza nativa tapada se oculta en ese cliente y se restaura al
  desmontar. Nunca se ocultan líneas, círculo, colchonetas, límites ni marcadores de peligro.
- La plantilla **se mide antes de montarla** (tapiz de 112 × 64 centrado en el pivote, ± 0,5): si no cumple, queda el
  estadio nativo y el motivo escrito en un atributo.
- Una pieza tan extensa que llegaría al estadio vecino (a 420 studs) no se monta.

## 3. El campo al tamaño activo

`StadiumSkin.layout(L, W)` da el plano para cualquier cancha; `place` coloca cada pieza según su capa:

| Capa | Operación | Base 112 × 64 | Amplio 336 × 192 | Gigante 448 × 256 |
|---|---|---|---|---|
| Campo | Se estira; la tela se repite cada 4 studs | 28 × 16 repeticiones | 84 × 48 | 112 × 64 |
| Metas | Viajan con su línea de gol; 40 × 21, marco 6 y red 9 intactos | x = ± 56 | ± 168 | ± 224 |
| Gradas (banda) | Se repite la hilera completa (7 módulos de 16) | 1 vez | 3 veces, casan justas | 4 veces, casan justas |
| Gradas (fondo) | Se repite a lo ancho | 1 | 3 | 4 |
| Telón | Se aleja lo que crece el campo | — | + 112 / + 64 | + 168 / + 96 |
| Animados | Siguen a su punto (banda, cañón, esquina) | — | — | — |

En Roblox, hoy, la cancha es la base: nada se estira ni se repite. La tabla de Amplio y Gigante está probada con
Instances en Lune (tapiz de 336 × 192, metas en ± 171 con su tamaño intacto, 42 módulos de hamaca de 16 studs) para el
día en que el propietario decida agrandar el campo de Roblox.

Legibilidad y z-fighting en Roblox: las marcas nativas son `Part` (se ven desde cualquier lado) y cada capa va 0,01
por encima de la anterior (`StadiumSkins.Lift`). **Nieve**: el círculo de saque y el tramo de la línea de medio campo que
cruza el disco se dibujan ahora sobre el hielo, y el disco lleva un aro fino #557799 (`AroHielo`, 48 segmentos de 0,5).

Límite conocido: una `MeshPart` con `SurfaceAppearance` lleva la UV fija; si la cancha crece, la puntada se estiraría.
El adaptador lo detecta y lo anota (`tela_estirada:<pieza>`); la solución es de arte (tapiz como `Part` con `Texture` o
`MaterialVariant`) y está en el procedimiento.

## 4. El relato de cada sede

En Roblox el relato lo trae la piel importada (pendiente del paso manual). Lo que el adaptador ya resuelve por sede:

| Sede | Nodos animados | Pieza nativa que se oculta solo a la vista | Piezas firma agarrables (se conservan) |
|---|---|---|---|
| Playa | `Ola_Norte`, `Ola_Sur` sobre las bandas de 8 studs (z = ± 28) | — | 4 torres con flotador en (± 52, ± 28) |
| Nieve | Ninguno de peligro (hielo fijo); `Banderin_…` de la piel | — | 4 muñecos en (± 51, ± 27) |
| Tejado | `Fuelle_A` en (−28, −29) → diana (24, 12); `Fuelle_B` en (28, 29) → (−24, −12) | `CanonAireA`, `CanonAireB` | 2 antenas y 2 chimeneas |

En la vista previa el relato se ha dibujado de forma procedural con las paletas del documento: ver `VISTA_PREVIA_U17.md`.

## 5. Ambiente sincronizado con la acción

- **Solo la arena que toca**: el presentador monta la arena de `TB_Matches/<MatchId>/Arena` y descarta los eventos cuyo
  id de partido no sea el suyo.
- **Hora del servidor**: `hazard` ya traía `at`; ahora `hazardWarn` también. La pose de cada nodo es una función de
  (hora del aviso, duración, hora del disparo, `Workspace:GetServerTimeNow()`).
- **Un aviso puede caducar**: si el servidor no dispara (LiveOps apagó la ola durante el aviso), la señal se retira sola
  0,6 s después de la hora prevista, con 0,5 s de salida suave.
- **Sin acumulación**: no hay tweens, partículas, sonidos ni conexiones por aviso. Hay un único bucle para todo el
  ambiente; al cambiar de partido o destruirse la arena se desmonta todo y se restauran las piezas nativas. Repetir un
  aviso (reconexión, evento más atributo) no cambia nada.
- **Quien entra tarde** lee `HzKind`, `HzWarnAt`, `HzWarnFor` y `HzFireAt` de la arena y cae en la misma pose.
- **Playa**: la espuma asoma en las dos bandas durante el aviso (hasta el 15 % de la cresta), la cresta sube 0,56 studs
  al disparo autorizado (máximo a 0,5 s) y se asienta suave a 1,5 s.
- **Tejado**: los dos fuelles se comprimen al 78 % durante el aviso, se expanden al 109 % en 0,125 s y vuelven al 100 %;
  cada uno sobre el eje de su propia diagonal. Las dianas nativas (`Aterrizaje…`) siguen visibles.
- **Nieve**: hielo fijo; solo oscilan los banderines de la piel (+ 6,3° / − 5,2° en 2 s).
- **Movimiento reducido**: nada se mueve; la banda se marca con una franja fija (35 % en el aviso, 90 % en el disparo) y
  la boquilla del fuelle se enciende. **Calidad baja**: sin telón lejano y con los banderines quietos; las señales se
  conservan.

El sonido no se ha tocado más que para arreglar el error de `"ola"`: sigue saliendo de `AudioController`.

## 6. Demostración

### Pruebas (Lune, `lune run tests/run.luau`: 533 correctas, 0 fallidas; 48 son de U-17)

| Qué pide el encargo | Cómo está probado | Dónde no llega la prueba |
|---|---|---|
| Dos arenas simultáneas | Dos arenas con Instances: la piel de una no toca la otra; todo lo montado está en su arena | Dos partidos reales en un servidor: pendiente de Studio |
| Cambio de sede | Desmontar Playa y montar Tejado: no queda carpeta, nodo ni pieza oculta de la anterior | — |
| Cliente que entra tarde | La línea de tiempo desde los atributos da la misma fase y el mismo avance que la de quien estaba | Replicación real de atributos: pendiente de Studio |
| Con piel y sin piel | Plantilla con las cinco capas; sin plantilla (maquetas); plantilla sin ola (la maqueta la suple) | Una plantilla importada de verdad |
| Aviso que caduca, eventos repetidos | Línea de tiempo: aviso → disparo, aviso sin disparo, repetidos, orden cambiado, ciclo siguiente | — |
| Poses | Ola 0,56 / 0,5 s / 1,5 s sin saltos; fuelle 78 % → 109 % → 100 %; banderín; versiones sin movimiento | — |
| Presupuesto de 45 000 tras repetir | Las tres pieles móviles caben en 112 × 64; en Amplio y Gigante, sin reparto por capas, la cota superior no se da por buena | Recuento real por capa: `mediciones.json` |

`./scripts/build.sh` completo en verde (sintaxis, referencias, rutas de Config, selene 0/0, pruebas y los tres lugares).
`StadiumPresenter` usa servicios de Roblox (`RunService`, `Workspace:GetServerTimeNow`) y no se puede ejecutar en Lune:
su lógica vive en los dos módulos probados y él solo los conecta.

### Métricas

- **Presupuesto**: Playa 36 679, Nieve 41 684 y Tejado 36 701 triángulos (GLB móvil, cifras del documento, p. 17) contra
  45 000, sin repetir nada, que es lo que Roblox construye hoy.
- **4 contra 4 en móvil, p50/p95**: no se puede medir sin un dispositivo ni Studio. Queda en el procedimiento. Las medidas
  de la vista previa en móvil emulado están en `VISTA_PREVIA_U17.md`, rotuladas como emuladas.

### Archivos

Nuevos: `Shared/Logic/StadiumSkin.luau`, `StarterPlayerScripts/Arena/SkinMount.luau`,
`StarterPlayerScripts/Arena/StadiumPresenter.luau`, `tests/specs/u17_estadios.spec.luau`,
`scripts/export_estadios.luau`, `tools/arte/capturar_sedes.js`, `docs/estadios/*`, `docs/arte/estadios/*`.

Cambiados: `Shared/Config.luau` (`StadiumSkins`, `Field.ArenaSpacing`, interruptor), `Shared/AssetRegistry.luau`,
`Match/ArenaBuilder.luau` (atributos y aro del hielo), `Match/Match.luau` (hora del aviso y atributos),
`Match/MatchService.luau` (separación desde la Config), `Main.client.luau`, `UI/Screens/HUD.luau`,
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
| Fondos de portería en Gigante (número par de sectores): confirmar si el sector trae el hueco de la portería y marcarlo `NoRepetir` | El GLB |

### Cómo revertir la piel

1. Interruptor `pieles_estadio` a `false` (es su valor por defecto): en la siguiente lectura cada cliente desmonta la piel
   y restaura las piezas nativas.
2. Quitar la plantilla de `TB_Assets/Estadios`.
3. `git revert` de los commits de U-17.

La publicación de los activos y la promoción a producción quedan a la aprobación del propietario.
