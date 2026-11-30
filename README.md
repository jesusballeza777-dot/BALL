# TRAPOBALL · Volúmenes I, II y III

> «Soy un muñeco torpe, pero con mi equipo hacemos la jugada imposible.»

Deporte físico **4v4** de **5 minutos** para Roblox con muñecos de trapo (**Blanditos**), **dos manos
independientes**, catapulta y cadenas, un **balón gigante** que se lleva con el cuerpo, autoridad del
servidor, liga con MMR, clubes y torneos. Implementación de la *Biblia de Diseño Integral*:
**Volumen I** (DOC 01–12, estructura del DOC 10), **Volumen II** (ampliaciones, PH-01…PH-77 y la
**Fe de erratas E-01…E-15, que prevalece sobre el Vol. I**) y **Volumen III** (atlas visual, sensación de juego,
primera experiencia, marca y operación en vivo; erratas E-16…E-18 y decisiones D-43…D-61).

112 archivos de Luau · **291 pruebas automáticas** · 3 lugares de Roblox construidos · Config 3.0.0.
Todas las medidas en **studs** (1 stud = 28 cm, E-01). Todos los valores viven en `Shared/Config.luau`.

---

## Verlo ya, sin Roblox Studio

Abre **`preview/trapoball_preview.html`** en cualquier navegador: es una vista previa **jugable** (3D, teclado y ratón,
o táctil en móvil) con los mismos valores de `Config`, las reglas del Vol. II, los bots de `BotBrain` y los
comentaristas reales. Es una simulación simplificada, no sustituye a Studio. Detalles y límites en
[`preview/README.md`](preview/README.md).

## Probarlo en 1 minuto

1. Abre **`build/TRAPOBALL.rbxlx`** en Roblox Studio (lugar único: vestuario + partidos).
2. Pulsa **Play**. La primera vez empieza el **tutorial** con **Don Relleno** (oso de pana de 9 studs):
   coges un cojín, llevas el balón a una cesta, un bot te catapulta, túnel y partido contra bots.
3. En el **Vestuario** (sala de 24, patio de prácticas con dianas, carril de cadena y muñecos):
   elige **Casual / Ranked / Entreno**, ordena tus 3 posiciones preferidas y pulsa **JUGAR**
   (o siéntate en el banquillo). En Studio la cola se rellena con bots a los 3 s (en producción, a los 45 s).

Opcional:
- *Game Settings → Security → Enable Studio Access to API Services* para guardar datos de verdad
  (si no, el juego usa memoria; nunca sobrescribe un perfil real).
- Saltar el tutorial al probar: `Config.Dev.StudioSkipTutorial = true`.
- Prueba de red: *Test → Clients and Servers* con **8 clientes** y **150 ms / 2 %** en *Network Simulation*.

Con Rojo: `rojo serve` y conecta el plugin.

## Controles (DOC 05 §5.8, E-07)

| Acción | PC | Móvil | Mando |
|---|---|---|---|
| Mover | WASD | Joystick (sprint al empujar > 85 %) | Stick izquierdo |
| Sprint | **Shift** | Automático > 85 % | Clic del stick / empuje total |
| Mano izquierda / derecha | Clic izquierdo / derecho (agarre fijo opcional) | Botones I / D de 72 px (agarre fijo por defecto) | LT / RT |
| Lanzar (pase, catapulta) | **E** (mantener = cargar) | Botón Lanzar | X |
| Placaje | **F** | 💥 | B |
| Salto / levantarse | Espacio | ⤒ | A |
| Gestos (sustituyen al chat) | G (+ 1–8); mantener mirando al balón = marcarlo | 💬 | Cruceta |
| Marcador / menú | Tab / Esc (menú ≡ con **Desatascar**) | ≡ | Select / Start |

Todas las teclas se pueden reasignar en **Ajustes** (aviso de conflicto). Dos manos en el **mismo
compañero** = **catapulta** (alcance 15–50 studs según la carga, Muelle hasta 55; ángulo según la cámara,
25°–60°). Balón en una mano y compañero en la otra = **pase de mano a mano**. Mano sobre un rival
mientras llevas el balón = **Apartar**.

## Modo arcade (petición del propietario)

- **Porterías de 60 × 31,5**; **pase** directo al compañero mejor colocado y **tiro cargado** (cuanto más mantienes,
  más fuerte y más alto, con medidor de fuerza y altura).
- **Siete posiciones con habilidad especial**: Portero (se hace gigante 3 s; 15 s de espera), Defensor (placaje de
  área), Tanque (imparable), Muelle (supersalto), Organizador (imán), Corredor (turbo) y Delantero (más potencia y
  supertiro de fuego).
- **El balón cambia de repente** (gigante, mini, saltarín, flotante, rápido, pesado) y **el campo tiene vida**
  (fiesta de colores, obstáculos que salen del suelo, porterías que se mueven, viento).
- **Estadios nuevos**: Luna (gravedad baja), Volcán (géiseres) y Discoteca (suelo de colores y aceleradores).
- Botones grandes y claros: Disparar, Pasar, Placaje, Habilidad, Aventar y Saltar.
- Todo jugable en la vista previa; en Roblox, datos, lógica y habilidades en el servidor (lo que falta:
  `docs/DOC11_PENDIENTES.md`).

## Novedades del Volumen III

- **Estadios como datos** (§3.23): ola de Playa en z 0–8 y 56–64 (14 u, balón 6 u), hielo de Nieve de radio 18 al 25 %
  de fricción, cañones A y B del Tejado con trayectoria fija hasta su zona de aterrizaje, y torres, muñecos de nieve,
  antenas y chimeneas en sus coordenadas, con prueba de simetría.
- **Porterías de 60 × 31,5** (a petición del propietario; área a todo el ancho).
- **Técnicas** con las condiciones exactas del §2.20 (una cuenta cada 10 s, solo en Casual, Ranked y torneos) y
  **Patio de Entreno** con nueve ejercicios, medallas y el título «Graduado del Patio».
- **Sensación de juego**: realce local sin pausas, 21 eventos con sonido, efecto, cámara y vibración, efectos V-01…V-16
  con presupuesto de 300 partículas, «reducir movimiento» y vibración 0–100 %.
- **Animaciones A-01…A-40** por capas, con mezclas y marcas sincronizadas con el servidor, y caras automáticas (§3.18).
- **Tutorial T-01…T-12** (partido de entrenamiento de 3 min, ayudas, «Ya sé jugar»), **avisos N-01…N-24** en tres
  idiomas y **desbloqueo progresivo** (la tienda llega tras el tercer partido).
- **Operación en vivo**: interruptores de emergencia leídos cada 60 s, alertas, comprobación previa a la publicación
  (`scripts/check_release.luau`) y `docs/RUNBOOK.md`.

## Qué incluye

**Partido (DOC 02 y 04)**
- Blandito de 6 studs con 16 partes y 14 articulaciones, lastre bajo, **11 estados**, protección de 0,5 s al levantarse.
- **Matriz de dos manos de 16 filas**, pases cargados, catapulta por alcance con niveles (básica, con balón, rebote, triple), cadena de 2–4, **muralla automática** (< 4 studs/s, 4 s, 3 s de enfriamiento) y **látigo** (1,5× sprint).
- **Reglamento de 18 reglas**: campo de 112 × 64 con paredes hinchables y porterías de 60 × 31,5, 2 × 2:30 con paradas de hasta 30 s, **Recta final** (sin cambios de reglas), **6 faltas** (incluida la permanencia en el área), **ventaja de 2 s**, tiro libre al borde del área, expulsión de 20 s a la tercera falta, gol de oro de 60 s y **tiros 1v1** solo en Ranked y torneos.
- Posiciones Portero-Ancla, Muelle y 2 Corredores; **propuesta de cambio en el descanso** (5 s).
- **Bots por utilidad** con 4 niveles (Pelusa, Botón, Hilo, Aguja) que nunca hacen faltas.
- Estadios **Playa**, **Nieve** y **Tejado** con elementos simétricos y anunciados.
- **Rayas y Rombo** (120 líneas en ES/EN/PT, elegidas en cada cliente) y **Don Relleno** con consejos basados en datos.
- **Repeticiones** de 12 s a 30 Hz en el cliente, Jugada del partido con «Guardar clip / Compartir».

**Meta (DOC 04, 06, 07, 12)**
- Perfil v1 con migración desde el Vol. I, sesión bloqueada y guardado inmediato de resultados.
- **Liga** con MMR Elo oculto (K 48/32/20, Seda 16), PL +20/−16 ±6, subdivisiones III/II/I, 5 de colocación, protección de 3, Ranked desde nivel 10 y 20 partidas; **liga de clubes** (10/15 puntos, máx. 150 por jornada).
- **Clubes** Abierto / Solicitud / Cerrado con permisos, nivel y puntadas, emblema combinatorio e invitaciones seguras.
- **Torneos**: Copa de Fin de Semana de 8 equipos con cuadro en vivo.
- **Retales**, **retos diarios acumulables** (hasta 7, 300 XP + 50 Retales), **pase de 40 × 600 XP** (impares gratis), conjuntos con la regla del 75 %, **precios en tiempo real**, variantes de color.
- Catálogo de 127 artículos (105 iniciales + 22 del pase T1) con arte procedural y animaciones.
- Telemetría con el catálogo de eventos de DOC 08 §8.6 y sanciones de DOC 06 §6.13.

## Estructura (DOC 10)

```
src/
  ServerScriptService/        Main.server.luau + {Match, Physics, Meta}
  ReplicatedStorage/Shared/   Config (v2.0.0), Types, CatalogDefinitions, BlanditoRig, Net
                              Logic/ (reglas puras y probadas) · Content/ (textos) · Util/
  StarterPlayerScripts/       Main.client.luau + {Input, Camera, UI, RagdollVisual, CosmeticRenderer, Audio}
default.project.json          Lugar único (Studio / pruebas)
lobby.project.json            Lugar «Vestuario» (producción)
match.project.json            Lugar «Partido» (producción, servidores reservados)
tests/                        Pruebas en Lune (QA-01…QA-44 automatizables, diagrama, catálogo, arte…)
docs/                         DECISION_LOG · VOL2/VOL3_IMPACTO · BIBLIA_TRAPOBALL_Vol3 · QA · TRAZABILIDAD
                              DOC11_PENDIENTES · RUNBOOK · ALERTAS · API_NOTES
```

Contrato: el código **no cambia reglas ni identidad**. La Fe de erratas y las decisiones del Vol. II
aplicadas están en [`docs/DECISION_LOG.md`](docs/DECISION_LOG.md); lo que sigue abierto, en
[`docs/DOC11_PENDIENTES.md`](docs/DOC11_PENDIENTES.md).

## Verificación

```bash
./scripts/build.sh          # sintaxis, referencias, rutas de Config, Selene, 291 pruebas, lista de publicación,
                            # vista previa y los 3 lugares
lune run tests/run.luau     # solo las pruebas
lune run scripts/inspect_place.luau build/TRAPOBALL.rbxlx   # estructura del lugar construido
```

Herramientas: [Rojo](https://rojo.space) 7.x, [Lune](https://lune-org.github.io/docs) 0.11, [Selene](https://github.com/Kampfkarren/selene) (con `roblox_lite.yml`), StyLua.

## Estado honesto

- **Verificado aquí**: toda la lógica de reglas y meta (291 pruebas, incluida una simulación de 200
  partidos de bots y otra de 500 tickets de emparejamiento), la sintaxis, que cada llamada entre módulos y
  cada ruta de Config existen, el lint y los lugares construidos.
- **No verificado aquí**: este entorno no ejecuta Roblox Studio. La **sensación física**, la red con 8
  clientes y el **rendimiento en móvil** se miden en Studio y en dispositivos (ver `docs/QA.md`).
  `Config.Net.AuthorityOption` permite comparar las opciones de autoridad del DOC 06.
- Los sonidos y las voces usan recursos incluidos en Roblox como provisionales.

## Antes de publicar

1. Crear los lugares Vestuario y Partido y poner sus IDs en `Config.Places`.
2. Crear los Developer Products de cada tramo de precio (`Config.Shop.Tiers`) y poner sus IDs en
   `Config.Shop.Products`; el pase en `Config.Shop.PassProduct` y el kit de club en `Config.Shop.ClubKitProduct`.
   La tienda muestra el precio real de cada producto (el que se cobra).
3. Revisar `Config.Stadiums.Tejado.enabled` (DOC 07 lo publica en el Mes 1).
4. Activar `Config.Ads.Enabled` solo al cumplir los requisitos de Roblox para anuncios.
5. Verificar en la documentación vigente de Roblox las API marcadas `[DEV verificar]` (voz, CaptureService,
   PolicyService), como pide el DOC 11 §11.3.
