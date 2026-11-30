# Revisión de experiencia de TRAPOBALL (30-11-2026)

Versión revisada: vista previa jugable (`preview/trapoball_preview.html`), commit de partida `878845f`.
Método: un jugador automático controla al Blandito humano con **eventos de teclado reales** (los mismos que un
teclado) en Chromium; además, pruebas de flujo con toques reales en móvil, 7 resoluciones y pruebas sin navegador.
Todo lo que sigue marcado como **observado** se ejecutó de verdad; lo marcado como **hipótesis** no se pudo medir.

## 1. Diagnóstico inicial (observado)

| Partida | Ajustes | Resultado | Qué pasó |
|---|---|---|---|
| Novato (no conoce los controles) | Playa, Reglamentario, Corredor, Botón, 2×1:00 | 6-3 | 9 goles en 2 min; primer toque a los 19,9 s; 2,8 s con el balón; lo perdió 9 veces; tiros al 0–17 % |
| Experto | Igual, Delantero | 8-5 | 13 goles; 4 suyos y 12 placajes; el MVP fue el portero rival |
| Difícil | Volcán, Grande, Ancla, **Aguja**, 2×2:30 | 10-9 | 19 goles; 2,5 s con el balón en 5 min |
| **Sin tocar nada** | Discoteca, Reglamentario, Tanque, Hilo | **7-6 victoria** | +140 XP y +15 Retales completos |
| Móvil 390×844 y 844×390 | — | — | Botones táctiles encima del panel de manos; «Saltar» duplicado; teclas de PC en móvil; JUGAR tras 7 secciones |

Rendimiento: 0,06 ms por paso de simulación, 245 llamadas de dibujo, 98 k triángulos, 0 errores de consola.

**Cinco problemas principales**
1. **Progresión falsa**: la pantalla de resultados enseñaba XP y Retales que no se guardaban en ningún sitio. No había
   razones para volver a jugar.
2. **Poca agencia**: el jugador tenía el balón 2–3 s por partido; un jugador quieto ganaba con la recompensa entera
   (la regla 15.1 de inactividad no estaba en la vista previa).
3. **La dificultad no hacía nada**: el nivel se aplicaba también a tus compañeros bots.
4. **Ritmo**: con la boca de 60 × 31,5 (U-04) hay un gol cada ~14 s en el campo reglamentario; los goles no tenían
   un momento propio.
5. **Lectura y móvil**: equipos casi indistinguibles (cuerpos beige iguales), controles táctiles encima de otros
   elementos, la barra de acciones visible detrás de los resultados.

## 2. Visión

Mantener la identidad (muñecos de trapo torpes que ganan en equipo, humor de los comentaristas, el reglamento) y
añadir lo que faltaba para que cada partido **cuente**: progreso real, objetivos cortos/medios/largos, momentos
memorables y una interfaz que deje jugar en un toque. Sin cambiar reglas, sin pago para ganar y sin presión diaria.

## 3. Cambios implementados

| Prioridad | Cambio | Dónde |
|---|---|---|
| P0 | Perfil persistente (navegador) con XP, nivel, Retales, estadísticas, récords e historial, con los valores de la Biblia | `05d_meta.js` |
| P0 | Regla 15.1: un bot toma el control a los 30 s sin entrada; sin recompensa si jugó más de la mitad (P-61) | `02_sim.js`, `05d_meta.js` |
| P0 | Dificultad real: el nivel elegido es el de los rivales (P-58) | `02_sim.js` |
| P0 | Móvil: controles táctiles que no tapan nada (presentación, pausa, resultados), manos en los botones, sin teclas de PC, botones contextuales; 7 resoluciones sin solapes | `06_ui.js`, `template.html` |
| P1 | «¡Pásamela!» (P-59) y portero bot que intercepta (P-60) | `04b_arcade.js` |
| P1 | Alta legibilidad por defecto: contorno del color del equipo (P-65) | `05e_cosmetics.js` |
| P1 | Cámara de gol, jugadas con nombre, ¡Paradón!, ¡Robo! y celebración elegida (P-66) | `05_render.js`, `06b_screens.js` |
| P1 | Inicio nuevo (JUGAR siempre a la vista), preparar partida, resultados con barra de XP animada, desbloqueos, medallas, retos y récords | `06b_screens.js` |
| P2 | Retos diarios acumulables, 18 medallas, Ranked contra bots (nivel 10 y 20 partidos) | `05d_meta.js` |
| P2 | Vestidor con maniquí 3D y Tienda de Retales con el catálogo real (DOC 12) | `05e_cosmetics.js`, `06b_screens.js` |
| P2 | Guía de la primera partida (5 pasos hechos de verdad; regalo: Silbato Colgante, T-12) | `06b_screens.js` |
| P3 | Música sintetizada (menú, partido, Recta final), sonidos de recompensa y peligro, volúmenes por canal | `01_core.js`, `05f_music.js` |
| P3 | Ajustes: volúmenes, agarre, alta legibilidad, reducir movimiento | `06b_screens.js` |

Se retiraron el menú y los resultados antiguos (sin código muerto). Ningún valor de `Config` cambió.

## 4. Mejoras de jugabilidad (observado, mismas partidas antes y después)

| Medida | Antes | Después |
|---|---|---|
| Goles, novato (Reglamentario, Botón) | 9 | 7 |
| Goles, experto (Reglamentario, Botón) | 13 | 10 |
| Partido quieto | victoria con +140 XP | bot al mando a los 30 s; **sin recompensa** |
| Aguja frente a Pelusa (experto, Grande) | 10-9 (Aguja); el nivel no influía | 8-7 contra Aguja (29 caídas, 21 balones perdidos) y 13-6 contra Pelusa (17 caídas, 10 perdidos) |
| Tiempo con el balón, experto en 5 min | 2,5 s | 5,9–9,2 s |
| Bots, 6 partidos simulados | 119 goles, 177 paradas | 109 goles, 196 paradas |

## 5. Progresión y personalización

- XP: 100 por partido, +40 victoria, +20 MVP, +300 por reto; curva `400 + 40 × (n − 1)` (nivel 10 = 5.040 XP).
- Retales (solo se ganan jugando): 10 + 5 por partido, 50 por reto, 50/100/200 por medalla.
- Objetivos: cortos (guía, retos, medallas fáciles), medios (niveles 3–10 con artículos del catálogo, tienda),
  largos (Ranked desde el nivel 10, Comodín y Trotamundos, 50 victorias, títulos de nivel 30 y 50).
- Vestidor: 10 ranuras (cuerpo, cara, cabeza, cuello, muñecas, espalda, cintura, estela, celebración, título).
  **Sin pago para ganar**: nada cambia velocidad, tamaño de choque ni fuerza; los colores del equipo nunca se tapan.

## 6. Pruebas

- 291 pruebas Lune, selene 0/0, lista de publicación en verde, 3 lugares de Rojo.
- `simtest.js` (24 partidos de bots en 3 campos) y `metatest.js` (29 comprobaciones del perfil).
- Flujo en móvil con toques reales: 24/24 (habilidad táctil, resultados, revancha, abandonar por la pausa,
  vestidor, tienda, retos, ajustes, Ranked, cosméticos en el campo, regla 15.1, consola sin errores).
- Resoluciones sin solapes ni desplazamiento horizontal: 320×568, 360×640, 390×844, 667×375, 844×390, 1280×720, 1920×1080.
- **Hipótesis (no medido)**: la música y los sonidos se comprobaron solo por su planificación, no se escucharon;
  el rendimiento se midió con GPU de software (4–8 fps no representativos).

## 7. Pendientes

- Decisión del propietario sobre el tamaño de la portería (U-04): ver la tensión anotada en `DECISION_LOG.md` §9.
- Portar P-58…P-66 a Roblox (`docs/DOC11_PENDIENTES.md`).
- Probar con personas: sensación, audio y si la guía basta a un novato (el novato automático sigue tirando al 8–17 %).
- Medir rendimiento en móviles reales (contornos: +16 llamadas de dibujo).
- El perfil vive en un solo navegador.

## 8. Evaluación (1–10, antes → después)

| Criterio | Antes | Después |
|---|---|---|
| Diversión | 5 | 6,5 |
| Originalidad | 7 | 7,5 |
| Jugabilidad | 5 | 6,5 |
| Controles | 6 | 7 |
| Diseño visual | 6 | 6,5 |
| Animaciones | 6,5 | 7 |
| Interfaz | 5 | 7,5 |
| Ritmo | 5 | 5,5 |
| Progresión | 1 | 7 |
| Rejugabilidad | 4 | 6,5 |
| Retención potencial | 2 | 6 |
| Calidad técnica | 6,5 | 7,5 |
| Potencial comercial | 4 | 5,5 |

## 9. Oportunidades de crecimiento

1. **Copa de Trapo semanal**: estadio y cambios del balón fijos durante una semana, con clasificación por club en Roblox.
2. **Jugar con amigos**: grupos de 4 contra bots o contra otro grupo, con celebraciones conjuntas (la Coreografía de Club ya está en el catálogo).
3. **Temporadas cosméticas**: el pase de temporada y la tienda de Roblox con artículos solo estéticos y la «jugada de la semana» compartible.
