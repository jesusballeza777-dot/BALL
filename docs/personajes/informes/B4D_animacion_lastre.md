# B4D · «Anima un juguete con lastre» (punto 4 del encargo, U-14)

Carril: animación y rostro. Fuente: Biblia «Master Visual & 4D Production» (P-00 D «El peso llega antes que el hilo», Fase 01
«Tres gestos propios del Blandito» y «Leer un gesto en cuatro tiempos»; láminas en `docs/arte/biblia4d/`).
Sin Roblox Studio, sin Blender y sin el paquete de clips: el trabajo está en el código Luau (probado en Lune) y en la vista
previa three.js (medido con Playwright). **Nada de lo de Roblox se ha ejecutado en Studio**; ver §6.

Regla de oro del encargo que se cumple en los dos sitios: todo es visual. No se toca `Physics/*`, la hitbox, la raíz física
ni los tiempos del servidor; en Roblox solo se escribe `Motor6D.Transform` (incluido el de `Root`, que es visual) y en la
vista previa ninguna capa escribe `p.x/p.y/p.z` (medido: raíz del modelo − raíz del simulador = 0).

## 1. Auditoría: quién escribía cada articulación (antes)

Escritores de `Motor6D.Transform` en el juego: solo `RagdollVisual.updateRig` (una escritura final por cuadro, con retardo
exponencial) y `UI/Viewport` (su maqueta del vestidor, otro modelo). `Replay` mueve copias ancladas por `CFrame` y el servidor
solo activa o desactiva los 6 Motor6D del ragdoll (`Physics/Body`). El problema no era de dos módulos, sino de **capas apiladas
sin regla dentro de `updateRig`**: locomoción → manos → catapulta/muralla → acción (`Act`/`ActAt`) → gesto → mirada → pulso →
catálogo → retardo, cada una pisando lo que definía.

| Estado | Root | Cintura y cuello | Brazos | Piernas | Problema |
|---|---|---|---|---|---|
| Erguido / carrera | A-01…A-04 + gesto + pulso | A-01…A-04 + acción + gesto + A-40 | A-01…A-04, luego manos, luego acción, gesto y catálogo | A-01…A-04 + acción | H-7 |
| Agarrando | igual | A-13 (si abrazo) | A-13 fijo, o hombro apuntando al **centro** del balón; A-11 encima 0,2 s | igual | H-2 |
| Lanzando | igual | A-17 | «Lanzando» (hombro a 140°) **y** A-17 | igual | H-3 |
| Caído | nadie (se salía sin tocar) | rótulas del servidor | hombros: rótulas; codos y muñecas: **la última pose animada, congelada** | caderas: rótulas; rodillas y tobillos: congelados | H-4 |
| Levantándose | pose en línea **y** A-07/08/09 | las dos | las dos | las dos | H-5 |
| Celebración, gesto, pose… | catálogo (lo que defina) | catálogo **y** A-31…A-38 a la vez | las dos | catálogo | H-1, H-8 |

Hallazgos:

- **H-1 Gesto con dos fuentes.** `GestureAt` disparaba a la vez el clip A-31…A-38 (`r.gest`) y la animación del catálogo
  (`gesto_*`, por una señal aparte en `start`): dos gestos distintos repartidos por articulaciones. El del catálogo además no
  cedía con las manos ocupadas.
- **H-2 Recepción sin contacto.** Con una mano, el hombro apuntaba al centro de un balón de radio 4 con un brazo de 2,05: la
  palma nunca estaba en la superficie. Con las dos, A-13 fijo. A-11 (sellado *después* de agarrar y dibujado solo para la
  derecha) pisaba el hombro derecho aunque agarrase la izquierda. A-12 (llevar de lado) no se usaba.
- **H-3 Pase a destiempo.** `ActAt` del pase es el instante de liberación, pero A-17 arrancaba ahí en t = 0: la carga y el
  giro ocurrían *después* de soltar y la marca «Suelta» llegaba 0,2 s tarde. El servidor ya replica `PassCharge` (inicio de la
  carga) y nadie lo usaba.
- **H-4 Caído sin fuente definida.** Las 9 articulaciones sin rótula se quedaban con el último giro animado (una rodilla a
  media zancada, el Root hundido de un aterrizaje).
- **H-5 Levantarse con salto.** La mezcla partía de la pose *anterior a la caída*, no de la visible; la raíz física pasa de
  tumbada a de pie en un cuadro; y A-07/A-08 duran 1,2 s cuando el servidor da Levantándose por terminado a los 0,35 s
  (`Body.GetUpAnim`): el clip seguía mandando en piernas y Root con el jugador ya corriendo.
- **H-6 Un golpe borraba la acción.** A-28/A-29 (aditivas) compartían ranura con la acción: recibir un toque cancelaba el pase.
- **H-7 Zancada sin apoyo.** Velocidad de referencia fija, cadencia recortada a 0,6–1,6 y balanceo sinusoidal: no había fase
  de apoyo y el pie se movía respecto al suelo todo el ciclo.
- **H-8 Catálogo sin regla de cuándo.** Nada impedía una animación de catálogo en el juego activo.
- **H-9 Vista previa.** Caído seguía reproduciendo el ciclo de carrera tumbado; la manopla quedaba a 2,65 studs de media del
  punto de agarre; el torso no giraba antes de soltar; el cuerpo se tumbaba a velocidad máxima desde el primer cuadro (18,7°).

## 2. Regla: una única fuente por articulación y estado (después)

`AnimationRules.poseStack(joint, state, layers, cfg)` / `poseSource(...)` con `Config.Animation.Sources` [U-14]. Cada sistema
*propone* su capa (qué articulaciones quiere y con qué peso de entrada o salida) y la regla decide: manda la primera fuente del
orden que reclame la articulación y esté permitida en el estado; las de debajo solo existen mientras la de arriba entra o sale.

Orden: `Catalogo > Postura > Agarre > Lanzar > Accion > Gesto > Zancada > Manos > Locomocion`. Ragdoll: `Caido`.
Fuente exclusiva: `Levantandose → Accion`. Rígidas (sin retardo de extremidad blanda ni aditivas encima): `Agarre`, `Zancada`.
Aditivas (solo suman): `Golpe`, `Mirada` (cuello), `CabezaRetraso` (cuello), `Lastre` (Root), `Pulso` (Root y hombros).

| Estado | Root | Cintura | Cuello | Brazos | Piernas |
|---|---|---|---|---|---|
| Erguido (reposo y carrera) | Locomocion + Lastre | Locomocion | Locomocion + Mirada + CabezaRetraso | Locomocion; Manos si busca | **Zancada** (pie al apoyo) |
| Agarrando (recepción) | Locomocion + Lastre | Manos (A-13 / A-12) | Manos + aditivas | **Agarre** (palma al contacto; también al presentarse al balón que llega) | Zancada |
| Lanzando · carga (`PassCharge`) | Lanzar | Lanzar | Lanzar | Agarre (las palmas siguen en el balón) | Zancada |
| Lanzando · suelta (`ActAt`) | Lanzar | Lanzar | Lanzar | Agarre → Lanzar (salida en 0,1 s) | Zancada |
| Caído | Ragdoll (flojo) | Ragdoll (rótula) | Ragdoll (rótula) | hombros: rótula; codos y muñecas: flojo | caderas: rótula; rodillas y tobillos: flojo |
| Levantándose | Accion (A-07/08/09), mezclada desde la pose visible | igual | igual | igual (lo que el clip no define: Reposo) | igual |
| Celebración, gesto, pose, victoria, derrota | Catalogo en lo que define; el resto, por orden | igual | igual | igual | igual |
| Catapulta y muralla | Postura | Postura | Postura | Postura (brazo entero) | Postura |

Un gesto tiene una sola fuente (`gestureSource`): la del catálogo si existe, si no el clip. El catálogo solo escribe fuera del
juego activo; el gesto, como los gestos (`catalogAllowed`). `RagdollVisual.sources(model)` devuelve la fuente de cada
articulación en el último cuadro, para comprobarlo en Studio.

## 3. Qué cambió

**Reglas puras** (`Shared/Logic/AnimationRules.luau`, valores en `Config.Animation`, todos `[U-14]`):
`animationWeight`, `ragdollDriver`, `poseStack`, `poseSource`, `additiveAllowed`, `soft`, `gestureSource`, `catalogAllowed`,
`recoverBlend`, `spring`, `headLagTarget`, `ballastTarget`, `ballastPivot`, `stride`, `gaitFoot`, `twoBone`, `gripContact`,
`throwTime`, `throwChain`, `syncedTime`. Config: `Sources`, `Recover`, `HeadLag`, `Ballast`, `Stride`, `Throw`, `Grip`.
Solo se ha tocado la sección `Config.Animation`.

**Poses** (`RagdollVisual/GameplayAnimations.luau`): `configure(cfg, rules, BlanditoRig)` saca C0/C1 y longitudes del rig real;
A-02…A-04 con zancada de apoyos (pierna de dos huesos, pie plano, cadera hundida lo justo y manoplas en contrafase); A-17 en
dos tiempos; `jointFrame`, `reach`, `gripPoint`, `gaitLegs`, `ballast`, `headLag`, `capture`, `mirror`.

**Orquestación** (`RagdollVisual/RagdollVisual.luau`): `updateRig` reescrito alrededor de la regla.

- *Carrera.* Cadencia y paso salen de la velocidad real (`stride`): el pie de apoyo retrocede a la velocidad del cuerpo. Las
  piernas se resuelven con el Root ya escrito (lastre incluido), así que el pie no se hunde ni flota. En reposo los pies quedan
  plantados y el lastre dobla las rodillas.
- *Cabeza con retraso.* Muelle amortiguado sobre el cuello, alimentado por la aceleración, la velocidad y el giro de la raíz
  (solo lectura). Al arrancar se queda atrás, al frenar cabecea.
- *Lastre.* Muelle sobre `Root`: se hunde al aterrizar y balancea el cuerpo alrededor del centro de masas
  (`Body.CenterOfMassHeight` = 1,9, no la articulación a 2,1).
- *Recepción.* La palma de cada mano que sujeta va al punto de contacto del balón que lleva el servidor (`Hand?Target`, radio
  del balón); con compañero, rival o estructura, al otro extremo de la cuerda `Grip L/R`. Una mano que busca se presenta al
  balón libre que llega a menos de `Grip.Present`.
- *Lanzamiento.* `PassCharge` gira el torso hacia atrás y espera en `Throw.Hold`; `ActAt` del pase alinea el clip con su marca
  «Suelta»; el torso gira hacia delante, el hombro le sigue y el codo completa el arco. Sin carga (bot o pase instantáneo) el
  clip entra ya en la marca.
- *Caída.* La animación pesa 0: no se escriben las articulaciones con rótula, se **mide** su pose visible cada cuadro y el
  resto cuelga hacia el reposo.
- *Recuperación.* Mezcla desde esa pose visible en `Recover.Blend` (0,3 s). El `Root` se mezcla en el mundo, de modo que la
  tela parte de donde se veía aunque la raíz física ya esté de pie. La marca «De pie» de A-07…A-09 se sincroniza con el fin de
  Levantándose del servidor (`syncedTime`).
- *Golpes* en su propia ranura; *gama baja* sin los muelles de cuello y lastre (mismo criterio que `FeedbackDirector`).

**Vista previa** (`preview/src/05l_anim_moldes.js`, sin editar `05b_anim.js`, `05_render.js`, `05g_figuras.js` ni
`05j_moldes.js`): la capa envuelve `View.prototype.syncActors` y aplica la misma regla con los mismos valores exportados de
`Config.Animation`. Lee las medidas del propio modelo (longitudes de brazo y pierna, radio y posición de la manopla). Además:
ragdoll de muelles que parte de la pose visible y hereda su velocidad (el simulador no tiene trapo), cuerpo que se tumba con
muelle, y el retraso extra de §5. `A-02…A-04` y `A-17` se registran desde este módulo, como ya hacía con `A-16`.

## 4. Medidas (vista previa, `node preview/tools/animtest_lastre.js`)

Un actor recorre las acciones con el simulador real (`updatePlayer`, `updateBall`, `attachBall`, `throwBall`, `knockDown`) y a
cada cuadro de 1/60 s se mide lo que se ve. «Antes» = capa apagada. M-00 y M-01 dan lo mismo salvo decimales (comparten rig).
Datos completos: `docs/personajes/informes/B4D_anim_medidas.json`.

| Medida | Antes | Después |
|---|---|---|
| Carrera · patinaje del pie de apoyo, media / máx. (studs/s) | sin apoyo definido | 0,00 / 0,00 (30 cuadros) |
| Sprint · patinaje del pie de apoyo | sin apoyo definido | 0,00 / 0,00 |
| Carrera · pie más bajo a menos de 0,06 del suelo, media (studs/s) | 16,29 | 6,85 |
| Manoplas · recorrido adelante-atrás (studs) | 1,54 | 1,44 |
| Manoplas · contrafase con el pie del mismo lado (correlación) | −0,93 | −0,80 |
| Cabeza · por detrás del cuello al arrancar (studs) | 0,00 | 0,55, a los 0,18 s |
| Cabeza · muelle, máx. / en carrera (rad; tope del objetivo 0,3) | – | 0,356 / 0,072 |
| Cabeza · llega al 90 % de la velocidad, cuerpo / cabeza (s) | 0,13 / 0,12 | 0,13 / 0,15 |
| Cabeza · cabeceo al frenar (studs) | 0,00 | 0,61 |
| Lastre · hundimiento al aterrizar (studs; tope del objetivo 0,4) | 0,00 | 0,47 |
| Raíz del modelo − raíz del simulador (studs) | 0 | 0 |
| Recepción · manopla ↔ punto de agarre, media / máx. (studs) | 2,646 / 3,341 | 0,000 / 0,000 (384 medidas) |
| Recepción · manopla ↔ superficie del balón (studs) | 2,601 / 3,038 | 0,000 / 0,000 |
| Recepción · manopla ↔ agarre, 6 cuadros antes del contacto (studs) | 0,70 | 0,42 |
| Lanzamiento · giro del torso antes de soltar (rad) | 0,00 | −0,66 |
| Lanzamiento · giro hacia delante tras soltar (rad) | 0,54 | 1,20 |
| Lanzamiento · torso al 90 % / codo al 90 % (s tras soltar) | 0,13 / 0,22 | 0,10 / 0,17 |
| Lanzamiento · palmas en el balón durante la carga (studs) | 2,539 | 0,000 |
| Caída · giro máx. entre fotogramas y su cambio | 5,1° (Δ 2,3°) | 16,7° (Δ 3,5°) |
| En el suelo · giro máx. y su cambio | 21,7° (Δ 21,7°) | 13,1° (Δ 1,6°) |
| Recuperación · giro máx. y su cambio | 16,1° (Δ 5,6°) | 14,9° (Δ 7,1°) |
| Cuerpo al tumbarse · giro del primer cuadro | 18,7° | 3,3° (máx. 8,3°) |

Cómo leerlas, sin maquillaje:

- **Patinaje 0,00** es sobre el pie que la zancada tiene apoyado en ese cuadro y en el anterior. No cuenta el cuadro en que
  pisa o despega ni los ≈ 8 cuadros de mezcla al cambiar de clip (reposo ↔ andar ↔ correr), donde el pie sí resbala para
  recolocarse. La fila del «pie más bajo» usa un criterio que vale para los dos casos y por eso es más pesimista: incluye la
  llegada del pie, que toca el suelo retrocediendo a un tercio de la velocidad del cuerpo, no a toda (`Stride.Match`; igualarla
  del todo adelantaba la pierna más de lo que da de sí y la rodilla daba un latigazo).
- **Caída: «antes» parece mejor (5,1°) porque no pasaba nada**: el muñeco seguía con su ciclo tumbado. Lo que importa es Δ, el
  cambio del giro de un cuadro al siguiente: un salto de pose da Δ ≈ giro (21,7° al levantarse antes); ahora Δ ≤ 7,1°. Como
  referencia, la propia carrera tiene Δ 21° en el tobillo al pisar.
- La **contrafase** baja de −0,93 a −0,80 porque la pierna ya no es una onda simétrica (apoyo corto, vuelo largo).
- El **retraso de cabeza** es visible (hasta 20° un instante al arrancar a tope). Es un valor `[PROTO]`: si resulta mucho en
  partido, `HeadLag.PerAccel` y `Ballast.TiltPerAccel` lo bajan sin tocar código.
- Los límites que comprueba la herramienta (media de patinaje ≤ 0,1; manopla ≤ 0,03 de media y 0,12 de máximo; giro ≤ 40° y
  Δ ≤ 8° al caer y levantarse; retraso > 0 y acotado) están en `LIM`, al principio del archivo.

Reglas y rig real en Lune (`tests/specs/u14_lastre.spec.luau`, 32 pruebas; `u14_rig.spec.luau`, 9 pruebas con el módulo real
`RagdollVisual.luau` cargado sobre un Blandito de tablas): una fuente por articulación en los 10 estados con todas las fuentes
compitiendo; tobillo de apoyo clavado a 0,01 studs de 3 a 22 studs/s; manopla a ≤ 0,002 studs del contacto en abrazo y de lado,
y a ≤ 0,005 corriendo a 16 studs/s; el torso girado ≥ 0,3 rad antes de `ActAt` y el codo el último; 0 escrituras en las
articulaciones con rótula mientras está caído; al levantarse el lastre se dibuja donde estaba (≤ 0,02 studs) y ninguna
articulación gira más de 30° por cuadro.

## 5. Retraso extra (lámina «Leer un gesto en cuatro tiempos»)

| Molde | Pieza | Qué hace | Medido en carrera |
|---|---|---|---|
| M-03 Turbo | orejas (2) | un segundo muelle, más lento, sigue al de la oreja; lo que le falta comba la malla hacia la punta | punta hasta 0,30 rad; pico a 0,70 s frente a 0,18 s de la base |
| M-06 Axo | branquias (6) | igual, solo adelante-atrás (para no salir de los 3,4 de ancho) | punta hasta 0,25 rad; pico después del de la base |
| M-11 Brasa | pliegue de alas | la abertura visible sigue a la pedida con un muelle; plegadas, los cambios de velocidad las entreabren | máx. 0,05 en juego (tope `WING.maxPlay`) y vuelve a 0 |

La lámina habla de «dos articulaciones adicionales»; la maqueta de la vista previa no las tiene, así que la punta se comba por
vértices. En el rig importado deberían ser dos huesos reales (pendiente de arte). Apagado en gama baja. Parámetros `[PROTO]` en
el propio módulo (`TIP`, `WING`), con el resto del movimiento secundario.

## 6. Evidencia

Tiras de fotogramas, cada una con frente, perfil y cámara de juego, a velocidad normal (1 de cada 4 cuadros) y al 25 % (cuadro
a cuadro), en `docs/personajes/informes/img/`:

- `B4D_anim_carrera_M00.png`, `B4D_anim_carrera_M01.png`
- `B4D_anim_recepcion_M00.png`, `B4D_anim_recepcion_M01.png`
- `B4D_anim_lanzamiento_M00.png`, `B4D_anim_lanzamiento_M01.png`
- `B4D_anim_caida_M00.png`, `B4D_anim_caida_M01.png`
- `B4D_anim_recuperacion_M00.png`, `B4D_anim_recuperacion_M01.png`
- `B4D_anim_carrera_M03.png`, `B4D_anim_carrera_M06.png`, `B4D_anim_carrera_M11.png` (retraso extra)

Límite de las tiras: en recepción y lanzamiento, desde el frente el balón de 8 studs tapa al muñeco casi entero; ahí la
lectura buena es el perfil y la cámara de juego.

## 7. Sin verificar en Studio

Todo `RagdollVisual.luau` está probado solo con un rig simulado. Queda por ver en Studio:

1. **Grabar con dos clientes** (aquí no es posible): que `PassCharge`, `Act`/`ActAt`, `Hand?`, `Carry` y `BodyState` lleguen en
   el orden que se supone; cuánto tarda la marca de suelta con latencia real; y si al levantarse el `CFrame` de la raíz llega
   en otro paquete que el estado (la mezcla del lastre está hecha en el mundo para aguantarlo, pero no se ha visto).
2. **Lectura del ragdoll.** Que `Part0.CFrame`/`Part1.CFrame` reflejen la física con el Motor6D desactivado en el cliente que
   no es dueño, y que la cuerda `Grip L/R` y su `Attachment1` se repliquen.
3. **Balón libre.** Se lee `ball:GetAttribute("Holder")` (lo pone `Physics/Ball`); confirmar que está en el cliente.
4. **Rendimiento** con un partido completo en `MovilBasico`: dos pasadas de `poseStack` por articulación y cuatro extremidades de dos
   huesos por muñeco y cuadro.
5. **Reproducir cada acción al 25 %** en Studio y compararla con las tiras de la vista previa.
6. **Aspecto con el rig importado** (mallas de `MeshBinder`): la zancada hunde la cadera hasta 0,5 studs a media carrera
   porque la pierna mide 1,5; puede pedir pasos más cortos (`Stride.Clips[..].step`).

## 8. Pendientes y decisiones para el propietario

- **A-07/A-08 duran 1,2 s y Levantándose 0,35 s.** Se ha sincronizado la marca «De pie» con el servidor (el clip corre ≈ 3×
  hasta la marca). La alternativa es que el servidor mantenga Levantándose 1,2 s: es un cambio de reglas (`Body.GetUpAnim`,
  fuera de este carril). No está anotado en `DECISION_LOG`/`DOC11_PENDIENTES` para no pisar a quien los edita ahora.
- **Anticipar la suelta en el cliente propio.** El giro hacia atrás (la carga) sí ocurre antes de soltar, pero la suelta solo
  se conoce al llegar `ActAt`: el giro hacia delante del torso (0,08 s de clip) se ve con el balón recién suelto. El cliente
  dueño sabe cuándo suelta el botón y podría adelantarlo: hace falta una llamada desde `Input/InputController` (otro carril).
  En la vista previa los bots sí giran antes, porque su pase está decidido de antemano.
- **Boca arriba o boca abajo.** `FeedbackRelay` elige A-07 o A-08 por la paridad del id, no por cómo ha caído. Con la mezcla
  desde la pose visible se nota menos, pero la elección debería salir de la orientación real.
- **Articulaciones sin rótula al caer** cuelgan hacia el reposo; E-06 prevé simularlas en el cliente.
- **Transiciones de la zancada**: el pie resbala al cambiar de clip (≈ 0,14 s) y al girar en redondo (los apoyos se calculan
  en el marco del cuerpo, no clavados en el mundo).
- **Enganche en la vista previa**: no hizo falta editar `05_render.js`; la capa envuelve `syncActors` desde `05l`. Si se
  prefiere explícito, la línea sería llamar a la capa justo después de `this.syncActors(dt)` en `View.frame`.
- **Otras acciones** (placajes, catapulta, chut de U-09) siguen con sus clips; la regla ya decide su fuente, pero no se han
  rehecho en dos tiempos.
