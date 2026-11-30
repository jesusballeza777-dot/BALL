# Informe B · Animación y rostro (prompt 24, vista previa)

Carril «animación y rostro» del animador sobre las maquetas `PH_` de `preview/src/05j_moldes.js`. Todo es [PROP] y de
blocking: sirve para ver a los personajes en el navegador antes de pasarlos a Roblox.

- Código: `preview/src/05l_anim_moldes.js` (un solo módulo, `MOLD_ANIM`; API de pruebas en `window.__moldAnim`).
- Prueba: `node preview/tools/moldtest_anim.js` (Playwright; `--no-build` para no recompilar; `TB_THREE=` ruta de three r128).

## Qué hace

| Pieza | Regla | Cómo |
|---|---|---|
| Movimiento secundario | §7 B, solo en el cliente, apagado en gama baja | Muelle amortiguado por pieza de `m.sec` (orejas, colas, flecos, cascabeles, antenas, branquias). Lo mueven la velocidad del punto de cosido (arrastre del aire), sus cambios de velocidad (arrancar, frenar, girar, saltar, aterrizar) y la gravedad al tumbarse; reposo vivo (cola que se mece, branquias que respiran, tic de oreja). Las piezas sueltas (pompón, cascabel, fleco) giran sobre su punto de cosido. Con `LOW_END` las piezas quedan en reposo. |
| Envolvente en juego | §6.3, QA-46 | Mientras el apéndice va plegado, cada muelle se recorta para no pasar de 3,4 de ancho, 1,0 de cola ni 1,4 de espalda (medido en el marco de la cabeza, el cuello, el torso o la cadera). |
| Apéndices mayores | §6.7, QA-55 | Plegados en `EnJuego` y `GolDeOro` (y en saque, falta y descanso); desplegados en presentación, gol, celebración, final y escaparate, con 0,45 s de transición. Las alas baten y la capa ondea en su firma. |
| Orejas propias | §7 B | Las tuyas pasan de opacas a 0,25 si la cámara está a menos de 8 → 3,5 studs de tu cabeza (materiales propios: el pelo de la oreja es el de la cabeza). |
| Animaciones firma | §4 | 18 clips `F-*`, uno por molde (VR-02 tiene su F-AULLIDO_HIELO; ver `SIG_VARIANT`), todos de **3,0 s** (la duración de las celebraciones del vestidor, igual a `Match.GoalCelebration`), mezclas 0,12 / 0,25 s, capa de acción. Las hace quien marca si no eligió otra celebración (vacía o la de serie), el equipo ganador al pitar el final (victoria) y el escaparate al pulsar «celebrar». Nunca en el juego activo: si una firma llega a `EnJuego`, se corta. |
| Utilería de mano | §6.9, QA-59 | Mapa (M-07), fuego de hilo con chispas de tela (M-11), sable de tela con punta redonda (CJ-01) y pergamino (CJ-02). Sin sombra, marcados `noCollision`, ocultos por defecto; visibles solo en su tramo de la firma o en el escaparate (el fuego, solo en su firma). Se modelan en el marco del torso con la pose de sostenerlos y se cosen a la mano derecha. |
| Reacciones automáticas | §6.6, §3.18 | Espiral, Sorpresa «O», Ceño de Capitán, Estrellas y Dormilón ya salen de `autoFace` para todos los moldes; la prueba comprueba que cada molde tiene las cinco y el parpadeo A-39, con la cara que pone la vista en partido (regla de `05_render.js`: `ceno` sobre base `ceno` → `fiero`) y cuántos píxeles cambian respecto a la cara base (aviso si < 5 %). En el partido de fondo se carga una catapulta con M-11 y CJ-02 y se comprueba que la vista pone `fiero`. |
| A-16 Escalar | QA-45 | Clip común (bucle 0,7 s, mano sobre mano) portado de `GameplayAnimations.luau`; se registra en `05l` si `05b_anim.js` no lo trae. |
| Salientes en partido | §4, `Molds.MatchProtrusion` | La prueba mide lo que los accesorios de cabeza del look de serie (≤ 3) sobresalen de la cabeza del M-00 (radio 1,06), en reposo y con los muelles en sus topes, y falla si pasa de 0,3. Orejas, astas, antenas, cuernos y branquias son anatomía (envolvente). |

## Animaciones firma (especificación para el animador final)

Duración fija 3,0 s en todas. Tramos en fracción de la firma (u).

| Firma | Molde | Lámina | Intención y tramos | Extras del cliente |
|---|---|---|---|---|
| F-SALTO_ESTRELLA | M-00 | REF-01 | Dos saltos de estrella (0,04–0,42 y 0,44–0,84) con agachada antes y después; brazos en V al final | — |
| F-ABRAZO_OSO | M-01 | REF-04 | Brazos de par en par (0–0,18), abrazo con balanceo cruzando el pecho (0,24–0,92), se suelta | Orejas que se menean |
| F-BAILE_CASCOS | M-02 | REF-07 | Mano al casco, el otro brazo marca el ritmo a 120 ppm; cabeceo y caderas | Orejas que botan |
| F-REMOLINO_OREJAS | M-03 | REF-10 | Saltitos saludando; puños arriba al final | Oreja izquierda en hélice (0,12–0,88) |
| F-SALUDO_BIGOTES | M-04 | REF-20 | Se estira los bigotes (0–0,5) y saludo militar con la otra mano en la cadera (0,48–1) | Cola que barre |
| F-AULLIDO | M-05 | REF-23 | Se recoge (0–0,3), arquea y aúlla mirando arriba (0,24–0,9), puño | Cola alta, orejas atrás |
| F-AULLIDO_HIELO | VR-02 | REF-39 | Tirita frotándose los brazos (0–0,26), abre los brazos como si sacudiera la chaqueta de cristales y aúlla (0,22–0,86), acaba de brazos cruzados con la cabeza ladeada y un escalofrío (0,82–1) | Escarcha que cae del cuello (0,26–0,84) con estallido al empezar; cola alta, orejas que tiritan |
| F-OLA_BRANQUIAS | M-06 | REF-26 | Ola con brazos y cuerpo; manos en la mejilla al final | Branquias en onda |
| F-MAPA | M-07 | REF-28 | Abre el mapa, lo lee girando la cabeza (0,12–0,62) y señala «¡por allí!» con un saltito | Mapa (0–0,97) |
| F-DESLIZAR | M-08 | REF-31 | Carrerilla, tripa al suelo y desliza 2,5 studs con las aletas atrás; se levanta y vuelve anadeando | Pompón y bufanda; nieve |
| F-CASCABELEO | M-09 | REF-34 | Sacudida como si tuviera nieve (0–0,58) y manos a las astas | Astas y cola; nieve |
| F-BAILE_ROBOT | M-10 | REF-40 | Ocho posturas secas con «pop» (una cada 0,375 s) y la «V» final | Antena que rebota |
| F-ALIENTO_HILO | M-11 | REF-42 | Coge aire (0–0,28), echa el aliento de hilo (0,26–0,82) en guardia, brazos abiertos | Fuego de hilo + chispas; alas batiendo |
| F-FLOTAR | M-12 | (falta REF-46) | Flota 0,8 studs con las piernas cruzadas y da una vuelta | Antenas |
| F-CORONACION | VR-01 | REF-38 | Se ajusta la corona, saludo real y reverencia | Capa que ondea, estrellas |
| F-ABORDAJE | CJ-01 | REF-47/48 | Desenvaina, en guardia con floreos en el aire (sable siempre alto, nunca una estocada), sable en alto | Sable de tela (0–1) |
| F-HUMO_HILO | CJ-02 | REF-51 | Palmas juntas, se agacha y desaparece girando en una nube de hilo; reaparece con el pergamino | Pergamino (0,56–1); nube |
| F-VOLTERETA | CJ-03 | REF-53 | Se agacha, voltereta adelante con las piernas recogidas, «¡tachán!» con reverencia | Cascabeles |

## QA-45 (resultado de `moldtest_anim.js`)

18 moldes × A-01…A-40 (228 muestras de pose por molde, A-16 incluido): todas las articulaciones, 0 NaN y desviación 0
frente al M-00 en todos. Envolvente en versión de partido con los muelles en sus topes: ancho máx. 3,30 (CJ-03), apéndice
plegado máx. 1,40 (M-11), cola máx. 1,00 (M-04, M-05, VR-02), alas abiertas 5,55 (≤ 6). Firmas: 18, todas distintas y de
3 s, sin NaN. Utilería: oculta en juego, visible en firma y escaparate. Partido de fondo: juego activo sin utilería y con
apéndices plegados; gol con firma, apéndice desplegado y utilería; vuelta al juego con todo plegado; Ceño de Capitán →
`fiero` en M-11 y CJ-02. Gama baja: 0 piezas fuera de reposo. Sin errores de consola.

**La prueba sale en rojo por los salientes** (`Molds.MatchProtrusion` = 0,3; lo estrecha el artista técnico en
`05j_moldes.js`). Versión de partido, accesorios de cabeza, studs por encima de la cabeza del M-00 (los muelles no lo empeoran):

| Molde | Accesorio | Saliente | Piezas fuera (studs) | Causa y arreglo propuesto |
|---|---|---|---|---|
| M-02 | cascos_balon | **0,31** | auricular (esfera 0,42 × 0,6) 0,31 | Por 0,01: acercar las copas (x 1,12 → 1,11) o aplanarlas a 0,55. |
| M-03 | gafa_una | **0,47** | aro 0,47; lente 0,35 | `lookAt(p*3)` recibe un punto local de la cabeza como si fuera de mundo: el aro queda inclinado. Orientado en tangente (`lookAt(headG.localToWorld(p*3))` o `quaternion.setFromUnitVectors(Z, p.normalize())`) queda en ≈ 0,24 y la lente ≈ 0,15. |
| M-04, M-07, M-09 | gafas_aviador | **0,47** | aro 0,47; lente 0,35 | El mismo `lookAt`. |
| M-08 | gorro_pompon | **0,63** | pompón (r 0,34 en y 1,35) 0,63 | En partido, pompón de r 0,2 apoyado en el gorro (y ≈ 1,2) o sin pompón. |
| VR-01 | corona_terciopelo | **0,44** | bolas de terciopelo (r 0,26) 0,44; estrella 0,31 | Corona más baja (y 0,88 → 0,75) y bolas de r 0,16 en partido. |
| CJ-01 | tricornio | **0,68** | agujas 0,68; copa (r 0,95) 0,66; botón 0,63; ala (r 1,19) 0,44 | La copa está 0,77 por encima del centro: bajarla a y ≈ 0,3 y ala ≤ r 1,05 en partido (o una versión de partido «pañuelo + ala corta»). |
| CJ-01 | parche | **0,31** | parche 0,31 | El mismo `lookAt`; orientado queda en ≈ 0,07. |
| CJ-03 | gorro_bufon | **1,03** | puntas (cono 1,2) 1,03; cascabeles 0,78 | Aun con `k2` = 0,8 sobresale más de 1 stud: en partido, puntas caídas pegadas a la cabeza (≤ 0,3) o gorro sin puntas. |
| CJ-01 | panuelo_cabeza | 0,28 | — | Dentro. |
| CJ-02 | capucha_ninja | 0,08 | — | Dentro. |

Sin accesorios de cabeza: M-00, M-01, M-05, M-06, M-10, M-11, M-12 y VR-02 (0,00). No se miden la escarcha de VR-02, la
melena del lobo ni la capucha del ajolote (son pelo o anatomía del molde) ni los accesorios del cuello.

**Cola baja.** La prueba baja la cola 0,3 y 0,6 studs (columna «Cola baja») y repite la envolvente con los muelles en sus
topes: 1,00 como máximo (M-04, M-05, VR-02) y el mismo ancho. El recorte de los muelles se calcula con la geometría que tenga
la cola al vestir el molde, así que sirve para cualquier altura; si la maqueta nueva ya se pasara en reposo, los muelles
solo impiden que empeore.

## Pendiente y avisos

1. **Salientes**: los diez de la tabla de arriba (artista técnico, `05j_moldes.js`).
2. **Ceño de Capitán en CJ-02**: el enganche de `05_render.js` funciona en partido (M-11 y CJ-02 pasan a `fiero` al cargar
   la catapulta, y en M-11 la cara cambia un 13,7 %), pero en CJ-02 la máscara tapa la boca y `fiero` solo cambia un 2,4 %
   de la cara (el resto de reacciones, ≥ 6,9 % en todos los moldes). Propuesta [PROP], una de las dos:
   a) en `05_render.js`, `kind = m.eyeColor.includes('mold:ninja') ? 'picaro' : 'fiero'` (ojos entornados, 6,3 %; `poker`
      daría 9 % pero se lee como cara inexpresiva);
   b) en `moldFaceTexture` (`05j_moldes.js`), para el estilo `ninja` y `fiero`, ojos entornados con las cejas más bajas y
      gruesas encima de la máscara.
   Si se cambia la regla, hay que copiar el cambio en `gameFace` de `moldtest_anim.js`.
3. **Contorno de tinta**: la envolvente se mide sin él (es un efecto de la vista previa). Con él, M-07 y M-11 marcan 1,43 y
   1,48 de espalda.
4. **Al límite** (maqueta): cola del lobo 0,98 en reposo, espalda del dragón 1,40, altura del conejo 7,13 y del reno 7,15.
   Los muelles no los empeoran.
5. **Config** [PROTO] para el paso a Roblox: `Animation.Signature = { duration = 3, blend = { 0.12, 0.25 } }` y
   `Animation.Secondary` con la tabla `SEC` (f, z, kick, drag, grav, max, idle), `AppendixTime = 0.45` y
   `EarFade = { near = 3.5, far = 8, min = 0.25 }`. Hoy la duración se lee de la celebración C-BRAZOS. Además,
   `Molds.List.VR02.sig = "aullido_hielo"` (hoy la variante se elige en `SIG_VARIANT` de `05l`).
6. **REF-46** (poses del alien) sigue sin entregar: F-FLOTAR es una propuesta escrita.
7. La celebración de firma se elige poniendo `m.cele = 'firma:<sig>'` en el modelo (nunca en el perfil); `CELE_CLIP`
   tiene esas claves. Si otro código lee `m.cele` esperando un id del catálogo, debe tenerlo en cuenta.
