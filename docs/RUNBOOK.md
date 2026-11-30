# RUNBOOK · Operación en vivo (Vol. III DOC 14)

Equipo de seis personas del canon. Todo lo que aquí se pide está en `Config.LiveOps` y en `scripts/check_release.luau`.

## Semana tipo (§14.1)

| Día (hora del estudio) | Qué pasa | Responsable |
|---|---|---|
| Lunes | Cierra la jornada de clubes (00:00 UTC); informe semanal de métricas | Producto |
| Martes | Rotación de la tienda (cada dos semanas); planificación del parche | Producto, diseño |
| Miércoles | Revisión de denuncias, de comentarios de la comunidad y de equilibrio | Diseño |
| Jueves | **Ventana de publicación** (también martes y miércoles) | Ingeniería |
| Viernes | Congelación: no se publica nada | Todos |
| Sábado y domingo | Copa de Fin de Semana; guardia ligera | Una persona de guardia |

**Regla (D-55):** nunca se publica en viernes, fin de semana ni la víspera de un evento. Un arreglo urgente (SEV1) es
la única excepción.

## Versiones y publicación (§14.2)

| Entorno | Qué es | Quién juega |
|---|---|---|
| Desarrollo | Universo separado para trabajar | Equipo |
| Pruebas | Universo separado con una copia de la configuración real | Equipo y probadores invitados |
| Producción | El juego público | Todos |

Numeración `año.temporada.parche` (p. ej. 1.1.3). La versión de `Config` lleva su propio número y queda en cada
partido (atributo `ConfigVersion`, DOC 02 §2.17).

**Antes de publicar:**

```bash
./scripts/build.sh                                   # incluye la lista automática
lune run scripts/check_release.luau --dia=4          # 1 = lunes … 7 = domingo; --vispera, --sev1
```

La comprobación automática falla si: hay un caso **bloqueante** abierto en `docs/QA.md`; falta algún texto en ES, EN o
PT (o algún aviso N-xx); falta un interruptor del §14.3; la página de la experiencia no tiene sus tres idiomas o dice
algo prohibido; la versión de Config no está en su historial; o no es día de publicación.

Además, a mano:

- [ ] La versión ha pasado al menos **24 h** en el entorno de pruebas.
- [ ] Las migraciones de datos se han probado con **perfiles copiados**.
- [ ] Los interruptores de las funciones nuevas existen y **empiezan apagados** si la función es arriesgada.
- [ ] Hay **nota de cambios** para la comunidad.
- [ ] Se ha **anotado la versión anterior** para poder volver a ella.
- [ ] Hay una persona disponible durante las **2 h** siguientes.

**Volver atrás:** si una versión falla, se vuelve a la anterior desde el historial de versiones del lugar en menos de
10 minutos (procedimiento a verificar: `docs/API_NOTES.md`). Los cambios de datos son compatibles hacia atrás durante
al menos una versión (las migraciones de `PlayerSchema` solo añaden campos).

## Interruptores de emergencia (§14.3, D-56)

Se cambian sin publicar: escribe en el DataStore `TRAPOBALL_LiveConfig_v1`, clave `switches`, una tabla
`{ Tienda = false, … }`. Cada servidor la lee cada **60 s** (`Meta/LiveOps`); si la lectura falla, **no cambia nada**.
Los clientes los ven en `ReplicatedStorage.LiveConfig`.

| Interruptor | Si se apaga… | Aviso al jugador |
|---|---|---|
| `Tienda` | No se puede comprar; lo comprado sigue equipado | N-21 |
| `Ranked` | La cola de Ranked se cierra; los partidos en curso terminan | Banner en la selección de modo |
| `Torneos` | No se abren inscripciones nuevas | Banner |
| `CanonesTejado` | El Tejado sale de la rotación; se juega en Playa y Nieve | — |
| `OlaPlaya` | La ola deja de dispararse | — |
| `Capturas` | Los botones de capturas y compartir desaparecen | N-23 |
| `VideoRecompensado` | El estampado temporal solo se consigue jugando | — |
| `VocesComentaristas` | Solo subtítulos | — |
| `CreacionClubes` | No se crean clubes nuevos; los existentes siguen | Aviso en la pantalla de club |
| `UnirRegiones` | (encendido) se activa la cola global si la población cae | — |

## Incidentes (§14.5, D-57)

| Nivel | Ejemplos | Respuesta | Comunicación |
|---|---|---|---|
| **SEV1** | Cobros erróneos, pérdida de datos, juego inaccesible, riesgo para menores | En 15 min, a cualquier hora | Aviso en el juego y en la comunidad en 30 min |
| **SEV2** | Función clave degradada: cola, física, Ranked | En 1 h en horario laboral | Aviso si dura más de 1 h |
| **SEV3** | Fallo visual o menor | En el siguiente parche | Nota de cambios |

**Flujo:** 1 Detectar (alerta o denuncia) → 2 Clasificar (SEV1/2/3) → 3 **Contener** (interruptor o versión anterior)
→ 4 Comunicar (aviso en 30 min) → 5 Corregir (en el entorno de pruebas) → 6 Publicar (y vigilar 2 h) → 7 Informe (sin
culpables, 5 días). *Contener primero, arreglar después.*

**Roles:** una persona dirige y decide, otra comunica y otra arregla. El Game Director dirige salvo que él mismo esté
arreglando.

## Comunicación con los jugadores (§14.6)

| Situación | Dónde | Plantilla |
|---|---|---|
| Mantenimiento previsto | Banner en el juego y comunidad, 24 h antes | «El {fecha} a las {hora} inflamos los hinchables de nuevo: el juego se detendrá unos {minutos} minutos.» |
| Incidente en curso | Banner y comunidad | «Algo se ha descosido en {función}. Ya lo estamos arreglando; tu progreso está a salvo.» |
| Incidente resuelto | Comunidad | «{Función} vuelve a funcionar. Gracias por la paciencia.» |
| Compensación | Correo del juego (aviso al entrar) | Un cosmético conmemorativo o Retales; **nunca** ventajas de juego |

## Informe tras un incidente (§14.7)

En los cinco días siguientes y sin buscar culpables: qué pasó (cronología), a cuántos jugadores afectó, cómo se
detectó, cómo se contuvo, la causa raíz, qué se cambia para que no vuelva a pasar (con responsable y fecha) y qué
funcionó bien.

## Moderación en operación (§14.8)

- Las denuncias de comportamiento van por el sistema nativo de Roblox; el estudio no modera personas.
- Los nombres de club denunciados se revisan cada miércoles; si incumplen, se aplica la escala del DOC 06 §6.13.
- El personal del estudio nunca contacta con jugadores por mensajes privados; toda comunicación es pública.
- Cualquier señal de riesgo para un menor es **SEV1** y se comunica a Roblox por sus canales oficiales.
