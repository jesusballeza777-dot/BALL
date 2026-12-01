# Biblia 4D · Auditoría: qué se dibuja de verdad (lote 1)

Fecha: 01-12-2026 · Rama `claude/juego-volumen-1-0ywc66` · auditoría hecha sobre el commit `4126fd6`.
Encargo: «TRAPOBALL · Encargo de implementación» con la Biblia *Master Visual & 4D Production* (PDF, 173 páginas).

## 0 · Con qué se ha podido trabajar

| Recurso | Estado |
|---|---|
| Biblia 4D (PDF) | Disponible. Láminas de P-00 y P-01 extraídas en `docs/arte/biblia4d/` |
| Paquete `TRAPOBALL_ART_PRODUCTION` (.blend, GLB, `registro.json`, `mediciones.json`) | **No está en la sesión.** No se ha podido comparar con el .blend ni con el GLB: se usan las «vistas calculadas de la geometría» que trae el PDF (`*_geo_*.jpg`) |
| Roblox Studio | **No disponible.** Nada de Roblox se ha visto en pantalla: se verifica con Lune (lógica, medidas e Instances reales sin servicios) |
| Blender | No disponible |
| Motor Three.js (vista previa) | Disponible, con Chromium y Playwright |

## 1 · Camino de un jugador y de un bot, motor por motor

### Roblox (antes de este lote)

```
Perfil (cosmetics.equipped)            Bots.randomLook(rng)
        │ CosmeticRules.encode                 │
        ▼                                       ▼
Meta/Cosmetics.refreshActor ──► atributo "Cosmetics" del modelo ◄── Actors.create(spec.cosmetics)
                                        │ (replicado)
                                        ▼
            CosmeticRenderer.start → escaneo cada 0,25 s → firma distinta → CosmeticRenderer.build(model)
                                        │
                                        ▼
        ArtKit.Bodies[eq.cuerpo] → cajas del rig + frontal y manoplas del equipo + patrón, rostro y accesorios
```

- Vestidor y menú: `Viewport:setLook(encoded, team)` → pone los atributos en un rig local → `buildPreview` → el mismo
  `build` con `forceFull`.
- **No había moldes en Roblox.** `CosmeticRenderer.build` dibujaba siempre el Blandito de cajas. `Config.Molds`,
  `MoldRules` y el interruptor `moldes_activos` existían, pero **ningún código de servidor ni de cliente los leía**
  (`grep`: solo `Config.luau` y `MoldRules.luau`). Tampoco había dorsal: ningún atributo de número.

### Three.js (vista previa)

```
Profile.data.equip.personaje ('fig_m_m00')      botLook(...)
        │ humanLook()                                │
        ▼                                            ▼
buildCosmetics → dressFigura(m, look{ match:true }) → dressMolde(m, moldId, look)   (05e → 05g → 05j)
Vestidor / tarjetas / inicio: Showcase.setLooks → dressFigura(m, look{ match:false })
```

- Aquí sí se dibujan los 18 moldes. `moldes_activos` **tampoco se consulta** en la vista previa: los moldes están
  siempre encendidos (es el banco de pruebas del propietario).

### Diferencia entre la rama viva y esta auditoría

Ninguna en lo auditado: `git status` limpio y `HEAD = 4126fd6` al empezar. La diferencia real era entre **motores**: la
vista previa enseñaba 18 personajes y Roblox ninguno.

## 2 · Captura inicial

`docs/personajes/informes/img/B4D_00_inicial_threejs_4126fd6.png` — motor Three.js r128, commit `4126fd6`, M-00 y M-01,
Tomate y Cielo, frente / perfil / dorso, cámara ortográfica, fuera de partido.

De Roblox **no hay captura**: no hay Studio. La captura equivalente se pide en el paso 3.8 de
`docs/arte/IMPORTAR_EN_STUDIO.md`.

## 3 · Qué cambia en Roblox con este lote

```
Perfil (cosmetics.mold)  ──► Cosmetics.moldFor = AppearanceRules.replicatedMold(molde, interruptor)
Bots: AppearanceRules.botMold(azar, interruptor)                 │
                                                                 ▼
                                     atributo "Mold" ("" con el interruptor apagado) + "Number"
                                                                 │
        CosmeticRenderer.build ──► ¿"Mold" vacío? ── sí ──► camino clásico, sin tocar (regresión)
                                          │ no
                                          ▼
                 AppearanceRules.resolve (el MISMO para partido, Vestidor y menú)
                                          │
              ¿plantilla en ReplicatedStorage/TB_Assets/Moldes?
                 │ sí                                   │ no
                 ▼                                      ▼
        MeshBinder.bind (malla importada)      MoldKit.build (maqueta procedural PH_)
                 └──────────── un único cuerpo por actor ────────────┘
                 + accesorios del catálogo (≤ 3) + dorsal + botón de bot + contorno de alta legibilidad
```

| Pieza | Archivo | Qué hace |
|---|---|---|
| Resolvedor único | `Shared/Logic/AppearanceRules.luau` | Molde, versión de partido o de serie, accesorios, fuente del cuerpo, firma; montaje de mallas (asignación de piezas, palma ↔ agarre, reposo) |
| Registro de activos | `Shared/AssetRegistry.luau` | Equivalencias Biblia ↔ proyecto, nombres de plantilla, candidatos; `Imported` vacío (sin IDs) |
| Maqueta procedural | `CosmeticRenderer/MoldKit.luau` | M-00 y M-01 según P-00 y P-01; genérico para el resto |
| Malla importada | `CosmeticRenderer/MeshBinder.luau` | Segmentos rígidos o huesos; saneado; medidas del montaje |
| Renderizador | `CosmeticRenderer/CosmeticRenderer.luau` | `buildMold`, rastro en atributos de `TB_Visual`, huesos en el bucle único |
| Vistas | `UI/Viewport.luau`, `Screens/Vestidor.luau`, `Screens/Menu.luau` | `setLook(…, mold, matchView, number)`; selector de personaje con el interruptor encendido |
| Servidor | `Meta/Cosmetics.luau`, `Meta/LiveOps.luau`, `Physics/Actors.luau`, `Match/Bots.luau` | Petición `equipMold` (R-07), atributo `Mold` y `Number`, cambio en caliente del interruptor |
| Perfil | `Logic/PlayerSchema.luau` | `cosmetics.mold` (campo aparte: no toca el inventario) |
| Rojo | `*.project.json` | `$ignoreUnknownInstances` en `ReplicatedStorage` para conservar `TB_Assets` |

`moldes_activos` se consume ahora en **un solo sitio**: el servidor (`Cosmetics.moldsOn`). El cliente no decide: dibuja
lo que diga el atributo. Apagado (valor por defecto), todo queda como antes.

## 4 · Tabla de equivalencias Biblia 4D ↔ proyecto

| Biblia | Nombre | Proyecto | Clase | Nota |
|---|---|---|---|---|
| P-00 | Blandito | M00 | Cabeza | Patrón maestro |
| P-01 | Osito | M01 Remiendo | Cabeza | Ojo de estrella: C-34 |
| P-02 | Pandi | M02 Bafle | Cabeza | |
| P-03 | Conejo | M03 Turbo | Cabeza | Retraso de orejas |
| P-04 | Lobo | **M05** Colmillo | Cabeza | Numeración cruzada con el gato |
| P-05 | Gato | **M04** Ovillo | Cabeza | |
| P-06 | Ajoli | M06 Axo | Cabeza | Retraso de branquias |
| P-07 | Tortu | M07 Brújula | Apéndice | Caparazón |
| P-08 | Pingo | M08 Pompón | Completo | |
| P-09 | Reno | M09 Cascabel | Cabeza | |
| P-10 | Roboto | M10 Tuerca | Cabeza | |
| P-11 | Pirata | CJ01 Capitán Botón | Conjunto sobre M00 | |
| P-12 | Ninja | CJ02 Hilván | Conjunto sobre M00 | |
| P-13 | Payaso | CJ03 Pirueta | Conjunto sobre M00 | |
| P-14 | Alien | M12 Órbita | Cabeza | |
| P-15 | Dragón | M11 Brasa | Apéndice | Pliegue de alas |
| EL-01 | Oso Élite | VR01 Remiendo Real | Apéndice | |
| EL-02 | Lobo Élite | VR02 Colmillo de Hielo | Cabeza | |
| EL-03 | Dragón Élite | **candidato `VR03`** | — | Nuevo: clave explícita, fuera de `Config.Molds` y de los inventarios |
| B-01 | Clásico | BL01 Estrella Clásica | — | Verificado por nombre y aspecto (gajos rojo y crudo, estrella roja) |
| B-02 | Eléctrico | BL02 Relámpago | — | Verificado (azul y marino, rayos cian, estrella de fieltro) |
| B-03 | Galáctico | **candidato `BL05`** | — | Nuevo (terciopelo morado con constelación) |
| B-04 | Élite | BL04 Damasco de Oro | — | Verificado (damasco ocre, estrella dorada) |
| B-05 | Dracónico | BL03 Escamas | — | Verificado (granate con escamas, estrella de cuatro puntas) |
| S-01 / S-02 / S-03 | Playa / Nieve / Tejado | los mismos | — | Las maquetas de 112 × 64 son referencia de arte; el juego usa su constructor |

## 5 · Qué se ha verificado en cada motor

| Comprobación | Roblox | Three.js |
|---|---|---|
| Camino del equipamiento hasta el dibujo | Leído en el código y trazado | Leído y ejecutado |
| Interruptor apagado = juego como antes | Prueba en Lune (`""` → camino clásico intacto) | No aplica (no hay interruptor) |
| Resolvedor único para partido y vistas | 9 pruebas en Lune | — |
| Maqueta M-00 / M-01: se construye, cabe en la envolvente, no se hunde, manopla centrada en la mano física | Lune (modo de medición) | Ver `B4D_fidelidad_M00_M01.md` |
| Montaje de malla: soldaduras, saneado, palma → agarre, limpieza | Lune con Instances reales y plantilla falsa | — |
| Aspecto en pantalla | **Sin verificar (no hay Studio)** | Capturas reales |
| Izquierda / derecha con gesto asimétrico | **Sin verificar** | Ver `B4D_animacion_lastre.md` |
| Rendimiento con 8 actores | **Sin verificar** | Ver informe final |
| Dos clientes | **Sin verificar** | No aplica |

Salida de las pruebas: `lune run tests/run.luau` → 393 correctas, 0 fallidas (24 nuevas en `appearance.spec`);
`selene src` → 0 errores, 0 avisos; `python3 scripts/check_refs.py` → 0 referencias rotas.
