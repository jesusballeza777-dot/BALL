# TRAPOBALL · Volumen I

> «Soy un muñeco torpe, pero con mi equipo hacemos la jugada imposible.»

Deporte físico **4v4** de **5 minutos** para Roblox con muñecos de trapo (**Blanditos**), **dos manos
independientes**, catapulta y cadenas, un **balón gigante** que se lleva con el cuerpo, autoridad del
servidor y liga de clubes. Implementación del **Volumen I** de la *Biblia de Diseño Integral*
(documentos 01–12), siguiendo el handoff del DOC 10 al pie de la letra.

~21.000 líneas de Luau · 76 módulos + 2 scripts de arranque · 149 pruebas automáticas · 3 lugares de Roblox construidos.

---

## Probarlo en 1 minuto

1. Abre **`build/TRAPOBALL.rbxlx`** en Roblox Studio (lugar único: vestuario + partidos).
2. Pulsa **Play**. La primera vez empieza el **tutorial de los primeros cinco minutos** (Don Relleno
   te lanza un cojín, llevas el balón a una cesta, un bot te catapulta, túnel y partido contra bots).
3. Después, en el vestuario: elige **Casual / Ranked / Entreno** y pulsa **JUGAR**. En Studio la cola se
   rellena con bots a los 3 s (en producción, a los 45 s como dice DOC 04).

Opcional:
- *Game Settings → Security → Enable Studio Access to API Services* para guardar datos de verdad
  (si no, el juego usa memoria y avisa en la consola; no se rompe nada).
- Para saltar el tutorial al probar: `Config.Dev.StudioSkipTutorial = true`.
- Prueba de la **Definition of Done**: *Test → Clients and Servers* con **8 clientes** y, en
  *Network Simulation*, **150 ms** de latencia y **2 %** de pérdida.

Con Rojo (para editar el código y verlo en vivo en Studio): `rojo serve` y conecta el plugin de Rojo.

## Controles (DOC 05)

| Acción | PC | Móvil | Mando |
|---|---|---|---|
| Mover | WASD | Joystick | Stick izquierdo |
| Mano izquierda / derecha (mantener) | Clic izquierdo / derecho | Botones I / D (72 px) | LT / RT |
| Placaje (en una cadena: muralla) | Shift | 💥 | B |
| Salto / levantarse | Espacio | ⤒ | A |
| Lanzar | Soltar la mano moviéndote | Deslizar el botón de la mano | Soltar el gatillo con el stick |
| Gestos (sustituyen al chat) | G (+ 1–8) | 💬 | Cruceta |
| Girar cámara | Q / E · rueda = zoom | Arrastrar a la derecha | Stick derecho |

El **sprint es por inercia**: corre unos 0,6 s en la misma dirección. Un giro de más de 120° a toda
velocidad te hace tambalear. Las dos manos sobre el **mismo compañero** = **catapulta** (carga 0,4–1,2 s
con el arco visible). Balón en una mano + compañero con la otra = **pase de mano a mano**.

## Qué incluye

**Partido (DOC 02 y 04)**
- Cuerpo con los 7 estados del diagrama, inercia, levantarse (botón / 1,2 s / 0,4 s con ayuda), resistencia en la «costura del brazalete».
- Dos manos con la **matriz completa** (llevar de lado, abrazo, remolcar, forcejeo, colgarse, pase de mano a mano, anclarse, cadena, muralla activa, ancla de cadena, escalar).
- Placajes: empujón, en carrera (ventana 0,25 s), en plancha y **doble**.
- Catapulta (propuesta cancelable en 0,3 s, carga, vuelo, interrupción, rebote en colchoneta) y **Trapogol** (2 puntos a ≤ 15 m).
- Cadena de 2–4, **muralla** (4 s, 1,5× de drenaje, rota por placaje doble) y **látigo**.
- Reglamento completo: 2 × 2:30, paradas hasta 30 s, saque a 8 m, las **5 faltas**, tiro libre a 10 m, banquillo de 20 s, minuto de oro, **gol de oro** y **tiros 1v1**, área de 3 s, desconexión con bot en 5 s y vuelta en 60 s.
- **Bots** por posición (Ancla, Muelle, Corredores) que usan técnicas y evitan faltas.
- Estadios **Playa** (ola cada 30 s, mar de gelatina), **Nieve** (pista de hielo fija, iglús de goma) y **Tejado** (cañón de aire cada 20 s), construidos con el módulo base de 60×36.
- **Calcetines comentaristas** (Rayas y Rombo) en ES/EN/PT con sus reglas (prioridad, 8 s, 12 por partido, sin repetir en 3 partidos) y **Don Relleno**.
- **Repeticiones** locales sin coste de red (gol y repetición final de 10 s).

**Meta (DOC 04, 06, 07, 12)**
- Persistencia con bloqueo de sesión y migraciones (Jugador v1).
- **Catálogo completo de DOC 12** (105 artículos + 5 colecciones + 5 conjuntos), con **arte procedural** para cada pieza y **animaciones** de duración fija. Vestidor con vista 3D, comparar, 6 conjuntos y favoritos.
- **Clubes** (rangos, nombre filtrado, emblema combinatorio 40/12/16/10, invitaciones sin chat) y **liga** individual y de clubes.
- **Tienda sin presión** (70 % permanente, rotación con calendario público y retorno ≤ 12 semanas), **pase de temporada** de 40 niveles, kit de club, compras **idempotentes**.
- Emparejamiento Casual/Ranked/Entreno con **grupos**, local o entre servidores (MemoryStore + servidor reservado).
- Telemetría con todos los eventos de DOC 08.

## Estructura (DOC 10)

```
src/
  ServerScriptService/        Main.server.luau + {Match, Physics, Meta}
  ReplicatedStorage/Shared/   Config, Types, CatalogDefinitions, BlanditoRig, Net
                              Logic/ (reglas puras y probadas) · Content/ (textos) · Util/
  StarterPlayerScripts/       Main.client.luau + {Input, Camera, UI, RagdollVisual, CosmeticRenderer, Audio}
default.project.json          Lugar único (Studio / pruebas)
lobby.project.json            Lugar «Vestuario» (producción)
match.project.json            Lugar «Partido» (producción, servidores reservados)
tests/                        Pruebas en Lune (QA-01…QA-06, diagrama, catálogo, arte…)
docs/                         DOC11_PENDIENTES · QA · TRAZABILIDAD
```

Contrato respetado: las **fuentes de verdad** son DOC 04 (reglas), DOC 02 + `Config.luau` (física) y DOC 12
(catálogo). **El código no cambia reglas ni identidad**: todo lo que el documento no fija o contradice está en
[`docs/DOC11_PENDIENTES.md`](docs/DOC11_PENDIENTES.md) con su línea de `Config` para cerrarlo.

## Verificación

```bash
./scripts/build.sh          # todo: sintaxis, referencias entre módulos, lint, 149 pruebas y los 3 lugares
lune run tests/run.luau     # solo las pruebas
lune run scripts/inspect_place.luau build/TRAPOBALL.rbxlx   # estructura del lugar construido
```

Herramientas: [Rojo](https://rojo.space) 7.x, [Lune](https://lune-org.github.io/docs) 0.11, [Selene](https://github.com/Kampfkarren/selene) (con `roblox_lite.yml`).

## Estado honesto

- **Verificado aquí**: toda la lógica de reglas (149 pruebas), la sintaxis de todo el código, que cada llamada
  entre módulos existe, el lint y la estructura de los lugares construidos.
- **No verificado aquí**: este entorno no ejecuta Roblox Studio, así que la **sensación física** (ragdoll,
  agarres entre jugadores, catapulta) y el **rendimiento en móvil** hay que medirlos en Studio. Es exactamente la
  **prueba técnica de las semanas 1–2** del DOC 06: `Config.Net.AuthorityOption` permite comparar las opciones
  **Hybrid (B, por defecto)**, **C** y **SA** sin tocar el resto del código.
- Los sonidos usan los incluidos en Roblox como provisionales (paso 14 «Arte»).

## Antes de publicar

1. Crear los lugares Vestuario y Partido y poner sus IDs en `Config.Places`.
2. Crear 8 Developer Products (uno por precio) y poner sus IDs en `Config.Shop.Products`.
3. Revisar `Config.Stadiums.Tejado.enabled` (lanzamiento = Playa y Nieve; Tejado llega en el Mes 1, DOC 07). Las compras simuladas (`Config.Dev.StudioFreePurchases`) solo actúan dentro de Studio.
4. Activar `Config.Ads.Enabled` solo al cumplir los requisitos (creador +13 con DNI y 2.000 visitantes/mes) y tras decidir P-18.
5. Prueba técnica de Server Authority: en Studio, `Workspace.AuthorityMode = Server` y `Config.Net.AuthorityOption = "SA"`; comparar con "Hybrid" y "C" según los criterios de DOC 06 §6.1.
