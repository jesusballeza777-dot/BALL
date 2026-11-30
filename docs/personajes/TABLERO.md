# TABLERO · Prompt 24 «Los del Estante»

Estados: Por hacer · En curso · En revisión · Hecho · Bloqueado. Una tarea pasa a «Hecho» solo con la crítica del director-de-arte
(aspecto) y del guardian-de-juego (reglas).

## Etapa A · Cimientos

| ID | Tarea | Dueño | Estado | Depende de | Resultado |
|---|---|---|---|---|---|
| A1-1 | Inventario del repositorio y APIs de Roblox | Productor | Hecho | — | `PLAN.md` §1–2, `docs/API_NOTES.md` |
| A1-2 | Índice de referencias | Productor | Hecho | — | `docs/arte/referencias/REFERENCIAS.md` |
| A1-3 | Subagentes | Productor | Hecho | — | `.claude/agents/` |
| A1-4 | PLAN, TABLERO, CONFLICTOS, RELEVO, CHANGELOG | Productor | En revisión | — | `docs/personajes/` |
| CP-1 | **Punto de control 1** | Propietario | Por hacer | A1-* | — |
| A2-1 | `tools/arte/paleta.py` (paleta por lámina, ajuste a la paleta del juego si ΔE < 6) | artista-tecnico | Por hacer | CP-1 | |
| A2-2 | Fichas M-00…M-03 | director-de-arte | Por hacer | CP-1, A2-1 | `fichas/` |
| A2-3 | Fichas M-04…M-07 | director-de-arte | Por hacer | CP-1, A2-1 | `fichas/` |
| A2-4 | Fichas M-08…M-12 | director-de-arte | Por hacer | CP-1, A2-1 | `fichas/` |
| A2-5 | Fichas VR-01, VR-02, CJ-01…CJ-03 | director-de-arte | Por hacer | CP-1, A2-1 | `fichas/` |
| A2-6 | Láminas que faltan, por escrito (C-13) | director-de-arte + animador | Por hacer | A2-2…5 | `fichas/` |
| A2-7 | Revisión de parecidos con dos alternativas (QA-57) | director-de-arte | Por hacer | A2-2…5 | `fichas/PARECIDOS.md` |
| A2-8 | Siluetas en negro sobre blanco con Don Relleno | artista-tecnico + director-de-arte | Por hacer | A2-2…5 | `docs/img/siluetas_moldes.svg` |
| A2-9 | Encargos al artista 3D | director-de-arte | Por hacer | A2-2…5 | `encargos/ENC-<ID>.md` |
| A2-10 | Críticas de juego y de animación a las fichas | guardian-de-juego + animador | Por hacer | A2-2…5 | |
| A2-11 | D-62…D-80 en `DECISION_LOG.md` (pendientes) | Productor | Por hacer | A2-10 | |
| CP-2 | **Punto de control 2** | Propietario | Por hacer | A2-* | |
| A3-1 | `Config.Molds`, `MoldDefinitions`, `MoldRules` (3 clases, envolvente, orejas, apéndices, número, compatibilidades, variantes, conjuntos) | artista-tecnico | Por hacer | CP-2 | |
| A3-2 | Ranura `molde` en catálogo e inventario (M-00 por defecto) | artista-tecnico | Por hacer | A3-1 | |
| A3-3 | Migración `PlayerSchema` v2 con ida y vuelta (QA-52) | artista-tecnico + qa-rendimiento | Por hacer | A3-2 | |
| A3-4 | Validación en el servidor (molde poseído, 3 accesorios, compatibilidades, utilería) | artista-tecnico | Por hacer | A3-1 | |
| A3-5 | Tintado de equipo (TintMask) y biblioteca de telas; daltonismo y alta legibilidad | artista-tecnico | Por hacer | A3-1 | |
| A3-6 | Interruptor `moldes_activos` (apagado) y regresión | artista-tecnico + qa-rendimiento | Por hacer | A3-1 | |
| A3-7 | QA-46, QA-47, QA-48, QA-52 en verde; resto esbozadas | qa-rendimiento | Por hacer | A3-1…6 | `tests/specs/moldes.spec.luau` |
| CP-3 | **Punto de control 3** | Propietario | Por hacer | A3-* | |

## Etapa B · Oleadas (cuatro carriles: maqueta → animación y rostro → Vestidor → crítica)

| ID | Oleada | Contenido | Estado |
|---|---|---|---|
| B0 | Común | Movimiento secundario, pantallas del Vestidor, «Así te verán en el partido» | Por hacer |
| B1 | 1 | Oso, Panda, Conejo, Gato | Por hacer |
| CP-4 | **Punto de control 4** | Revisión de la oleada 1 | Por hacer |
| B2 | 2 | Lobo, Ajolote, Reno, Robot | Por hacer |
| B3 | 3 | Tortuga, Dragón, Remiendo Real, Colmillo de Hielo | Por hacer |
| B4 | 4 | Alien, Pirata, Ninja, Bufón | Por hacer |
| B5 | 5 | Pingüino | Por hacer |

## Etapa C · Balones, estadios, importador y cierre

| ID | Tarea | Dueño | Estado |
|---|---|---|---|
| C1 | Balones BL-01…04 y contraste ≥ 3:1 (QA-50) | artista-tecnico + qa-rendimiento | Por hacer |
| C2 | Pieles de estadio con su suelo (arena, fieltro con hielo, lona, césped…) | artista-tecnico + director-de-arte | Por hacer |
| C3 | Importador FBX con prueba correcta y estropeada | artista-tecnico + qa-rendimiento | Por hacer |
| CP-5 | **Punto de control 5** | Propietario | Por hacer |
| C4 | Cierre de calidad e `INFORME_FINAL.md` | Todos | Por hacer |
| CP-6 | **Punto de control 6** | Propietario | Por hacer |
