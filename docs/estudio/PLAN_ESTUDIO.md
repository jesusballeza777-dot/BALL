# Estudio TRAPOBALL · U-16 (1-12-2026)

Petición del propietario: arreglar los disparos altos; diseños más 3D y vivos y efectos más llamativos (rayos, lava, setas,
rocas, cañones); peligros **propios de cada estadio** añadidos «de manera muy estructurada… con coherencia»; agentes por
especialidad (visual, jugabilidad, controles, estadística del aleatorio) y partidas de prueba con un agente que juega;
auditoría y corrección de errores.

## Equipo y propiedad de archivos

| Rol | Agente | Escribe en | Entrega |
|---|---|---|---|
| Productor (integra, decide, prueba, sube) | principal | `03_sim_actions.js` (física del balón), `04e_director.js` (integración final), `Config` (bandas de goma), Roblox | Arreglo del disparo (U-16 A), integración, informe |
| Jugabilidad por estadio | general-purpose «diseñador de juego» | `preview/src/04f_peligros.js`, `Config.Arcade.StadiumHazards`, `Config.Arcade.FieldFeatures.Cannons` (posiciones), `ArcadeRules` (funciones `hazard*`), `tests/specs/u16_peligros.spec.luau`, `simtest.js` (bloque U-16) | Peligros por estadio y cañones que cambian de sitio |
| Efectos visuales | artista-tecnico | `preview/src/05i_u09fx.js`, `05c_fx.js`, `05n_u12fx.js`, `05o_peligros_fx.js` (nuevo), `05m_estadios.js` (rocas) | Rayos, lava, setas, rocas, cañones, bandas de goma y los peligros nuevos |
| Controles | qa-rendimiento | `preview/tools/controltest.js`, arreglos pequeños en `06_ui.js` | `docs/estudio/QA_controles.md` |
| Estadística y ritmo | qa-rendimiento | `preview/tools/ritmo.js`, `Config.Arcade.Director` y tiempos, `04e_director.js` | `docs/estudio/ESTADISTICA_ritmo.md` |
| Jugador de prueba | qa-rendimiento (autojugador) | `preview/tools/autojugador.js` | Partidas por estadio y lista de problemas |
| Auditor | auditor | — | Auditoría final con retroalimentación |

Biblia 4D, lote 1 (en paralelo, sus propios archivos): fidelidad de M00/M01 (`05j_moldes.js`, `05g_figuras.js`,
`Config.Molds`) y animación con lastre (`RagdollVisual/`, `AnimationRules`, `Config.Animation`, `05l_anim_moldes.js`).

## Contrato de los peligros de estadio (simulador ↔ efectos)

Reglas de diseño (D-40 del Vol. III, siguen valiendo): **simétricos** (ningún equipo sale beneficiado), **anunciados**
(≥ 2 s de aviso visible en el suelo), **moderados** (empujan, tambalean o aturden poco; nunca derriban ni deciden un gol por
sí solos), **neutrales con la portería** (nada nace ni empuja dentro de un área) y **legibles** (se ven venir).

Estado en el simulador: `sim.hz` = `{ active: [Hazard], next, bag }` con

```
Hazard = {
  id, kind, stadium,            // kind ∈ HazardKinds (abajo)
  phase: 'aviso' | 'activo' | 'fin',
  t0, warnUntil, until,          // tiempos de la simulación (s)
  x, z, r,                       // centro y radio de la zona (studs, espacio local de la cancha)
  dir: { x, z } | null,          // dirección (olas, corrientes, láseres)
  items: [ { x, z, r, vx, vz, alive } ]   // piezas móviles (tiburones, meteoros, rayos…)
}
```

Eventos (`sim.emit`): `hazardWarn2 { h }` al empezar el aviso, `hazardStart2 { h }`, `hazardHit2 { h, p?, ball?, x, z }` cuando
afecta a alguien o al balón, `hazardEnd2 { h }`. API: `sim.hazardStart(kind)` (para el director), `sim.hazardBusy()`.

Tipos (biblioteca reutilizable; cada estadio usa 2–3 con su piel):

| kind | Qué hace (sim) | Piel por estadio |
|---|---|---|
| `Ola` | Una banda de agua cruza la cancha de banda a banda empujando a jugadores y balón (velocidad y ancho en Config) | Playa: ola de tela turquesa; Marino: corriente de burbujas |
| `Fauna` | 2–4 criaturas recorren una zona (fuera de áreas); tocar = tambaleo corto; el balón rebota | Playa: aletas de tiburón; Marino: medusas; Selva: monos; Nieve: pingüinos deslizándose |
| `Rayos` | Caen N rayos en sitios marcados (aviso 1,5 s en el suelo); aturden en su radio; el balón da un salto | Tejado: tormenta eléctrica; Selva: tormenta tropical |
| `Meteoros` | Caen bolas desde el cielo en sitios marcados; empujan y dejan un charco/cráter temporal | Volcán: rocas de lava (charco de lava realista); Luna: meteoritos; Nieve: bolas de nieve |
| `Canones` | Aparecen 2 cañones (pareja espejo) en sitios nuevos de las bandas y disparan al que se ponga delante | Tejado: cañones de fuelle; Luna: lanzacohetes; Disco: cañones de confeti |
| `Laser` | Un haz gira lento alrededor del centro; hay que saltarlo (tambalea si te toca en el suelo) | Disco |

Reparto por estadio (2 por estadio, coherente con su tema):

| Estadio | Peligros |
|---|---|
| Playa | `Ola` (tormenta de agua), `Fauna` (tiburones) |
| Nieve | `Meteoros` (bolas de nieve), `Fauna` (pingüinos) |
| Tejado | `Rayos` (tormenta), `Canones` (cañones de fuelle por toda la azotea) |
| Luna | `Meteoros` (meteoritos), `Canones` (lanzacohetes) |
| Volcán | `Meteoros` (rocas de lava + charcos), `Rayos` (tormenta volcánica) |
| Disco | `Laser`, `Canones` (confeti) |
| Marino | `Ola` (corriente), `Fauna` (medusas) |
| Selva | `Fauna` (monos), `Rayos` (tormenta tropical) |

Ritmo: el director (U-15) añade un quinto tipo, «Estadio», a su bolsa. Mientras haya un peligro de estadio no hay otra
dinámica grande, y al revés. Los peligros con hora fija del §3.23 (olas de Playa cada 30 s, géiseres…) se conservan.

## Bandas de goma (U-16 A, ya hecho en la simulación)

Evento `rubberBounce { kind: 'techo' | 'banda', x, y, z }`. Las bandas están en la pared del fondo, del larguero al techo
(40 studs), en todo el ancho. El techo es de goma en toda la cancha.
