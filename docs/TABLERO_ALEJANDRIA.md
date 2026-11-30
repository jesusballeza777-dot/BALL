# Tablero «Proyecto Alejandría»: qué de las dos láminas está en el juego

Origen: las dos láminas «TRAPOBALL · Biblia de Diseño Integral · Volumen III» entregadas el 30-11-2026. Petición: «que lo
que viene en estas imágenes sea realidad en el juego, sobre todo la parte visual; los accesorios y personajes me gustan; todo
menos los monstruos». Decisiones: `docs/DECISION_LOG.md` §7 (U-08) y §10 (P-67…P-74). Todo está en la vista previa
(`preview/`); lo que falta en Roblox, en `docs/DOC11_PENDIENTES.md`.

| Sección de la lámina | En el juego | Dónde |
|---|---|---|
| Personajes (26 figuras) | 26 personajes con peinado, color de pelo, piel y ojos propios; 5 de salida y el resto por nivel, victorias, medallas, gemas o cofres | `05d_catalog.js` (`ROSTER`), `05g_figuras.js` |
| Expresiones y emociones | 13 expresiones (alegre, guiño, enfadado, corazones, estrellas, lágrimas de risa, llorón, fiero…) más las automáticas (espiral al caer, sorpresa, estrellas al marcar) | `05g_figuras.js` (`drawFigFace`) |
| Accesorios y aura | 5 coronas, 5 auriculares y gorras, 2 halos, 4 gafas, 5 alas (ángel, energía, oro, nebulosa, brasa), 8 auras (aros, orbes, cristales, llamas, escarcha, rayos) | `05g_figuras.js` (`buildAcc`, `buildAura`) |
| Ropa y equipación | 19 camisetas con dorsal personalizable y escudo, 6 pantalones, 6 botas | `05g_figuras.js` (`jerseyTex`), `05d_catalog.js` |
| Trofeos y recompensas | Copa de oro, plata e invicta (Copa Trapo) y los escudos con estrella, corona, balón y rayo | `05h_icons.js`, `06b_screens.js` |
| El mundo: estadios y entornos | 8 estadios con estandartes de la corona en las bandas | `05_render.js` (`buildBanners`), `05c_fx.js` |
| Mapas y escenarios | Ciudad = Tejado, Montaña = Nieve, Espacio = Luna, Dragones = Volcán, y **nuevos**: Fondo marino y Selva | `Config.Stadiums`, `05c_fx.js` |
| Interfaz de juego | Estilo neón: perfil con nivel, Retales y gemas, **JUGAR** dorado, modos (rápida, Ranked, Copa, mirar), Inventario, Tienda, Misiones, Cofres, Ranking, Club, Código y Ajustes | `template.html`, `06b_screens.js` |
| Colecciones (huevos, mascotas) | **Excluido** (monstruos) | — |
| Colecciones y más (cartas, estandarte) | Las cartas son las tarjetas de personaje del Inventario (con candado y rareza); el estandarte, los de las bandas | `06b_screens.js` |
| Animaciones | 8 celebraciones de gol además de las 40 clips A-01…A-40 | `05e_cosmetics.js` |
| Efectos y VFX | Estelas del balón (cometa, fuego, anillos, estrellas) y estelas al correr | `05e_cosmetics.js` |
| Animaciones especiales | Efectos de gol: estallido de corona, fuegos artificiales y tormenta; emotes | `05e_cosmetics.js` |
| Otras recompensas | Emotes (GG, pulgar, estrella, fuego, corona), medallas y títulos | `05h_icons.js`, `05d_meta.js` |
| Objetos y recompensas | 5 balones (trapo, neón, corona, galaxia, oro), 4 cofres con probabilidades visibles, monedas y gemas | `05g_figuras.js` (`ballSkin`), `06b_screens.js` |
| Modos de juego y mapas | Partida rápida, Ranked, **Copa Trapo** (en lugar de «Torneo»). **Fuera**: «Amigos» y «Clubes» con otros jugadores (necesitan red) | `06b_screens.js` |
| Efectos y auras | Auras y estelas descritas arriba | `05g_figuras.js` |
| Monstruos | **Excluido** (petición expresa) | — |

**Sin pago para ganar.** Nada de esto cambia velocidad, tamaño de choque, fuerza ni tiempos: lo comprueba
`preview/tools/metatest.js` (el catálogo no puede llevar números de juego) y las gemas solo se ganan jugando.
