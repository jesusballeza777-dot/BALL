# Ficha M-07 · Tortuga «Brújula» [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Apéndice mayor** (caparazón). Cuerpos compatibles; la ranura `espalda` queda ocupada |
| Referencias | REF-27 (despiece), REF-28 (poses). **Falta el giro**: definido por escrito al final (§5.4, C-13) |
| Datos actuales | `Config.Molds.List.M07` (hay que corregir colores: ver §4) |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 3 |

> **Marco de medida (igual en todas las fichas).** Hoja de modelo (`Config.ModelSheet`, `BlanditoRig`): suelo y = 0, mira a −Z,
> derecha +X. Piernas 0–1,9; torso 1,9–3,9 (inferior 1,9–2,7 y superior 2,7–3,9; 2,2 de ancho × 1,4 de fondo; espalda en z = +0,7); cabeza esfera de 2,1 de 3,9 a 6,0
> (centro 4,95; cara en z = −1,05); hombros en x = ±1,35 a 3,45; brazo 2,2; manoplas de 0,9 centradas en x = ±1,35, y = 1,4.
> **Frontal** = cara delantera del torso, 2,2 × 2,0 = 4,4 st². **Anchura del molde** = cabeza, apéndices y ropa, sin los brazos del
> cuerpo compartido (el M-00 en reposo ya mide 3,6 con las manoplas, `CosmeticRules.EnvelopeMin/Max`: ver choque B-1).
> **Etiqueta del número** 0,9 × 1,1 centrada a 2,95 y **brazalete** de 0,3 centrado a 3,25 en el brazo superior izquierdo
> (convenciones comunes de la ficha M-00 §1 y de ENC-M-00 §1) [PROP]. Paletas medidas a ojo sobre las láminas; se confirman con
> `tools/arte/paleta.py` (A2-1, aún sin hacer).

## 1 · Qué dicen las láminas

- **REF-27 (despiece):** cabeza de punto verde lima con manchas de fieltro verde oscuro, costura central ocre, cicatriz de cuatro
  puntadas cruzadas en la mejilla, sonrisa marrón. Gafas de montura naranja con lentes ahumadas y correa marrón con una «X» ocre.
  Caparazón de 7 placas hexagonales (verde oliva y ocre) con costura amarilla y reborde marrón; dos asas curvas de cuero rojizo.
  **Peto** acolchado crudo de 3 × 4 celdas. Chaleco de explorador marrón oliva con ribete rojizo, insignia de rosa de los vientos,
  dos bolsillos con botón de latón. Manoplas marrones de punto, rodilleras verdes, botas marrones con costura ocre.
- **REF-28 (poses):** reposo; carrera con el brazo atrás; agachado señalando a un lado; leyendo un mapa de tela; asomándose por el
  borde de una pared; saludo con la manopla en alto. En todas, las gafas **tapan los dos ojos** (choque B-2).
- Primer plano de tela: punto grueso verde (piel), fieltro con costura de hilván amarillo (placas), punto con cicatriz cosida.

## 2 · Medidas sobre la hoja de modelo

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Cabeza | Esfera 2,1 (igual que la hitbox; la lámina es un 8 % más ancha: no se copia para no dar tamaño aparente) | y 3,9–6,0 | Molde |
| Manchas | 6 discos de 0,25–0,4, pintados (sin relieve) | Coronilla y sienes | Molde (textura) |
| Cicatriz cosida | 4 puntadas cruzadas de 0,35, en la textura y el mapa de normales | Mejilla derecha del personaje, y 4,75 | Molde (textura) |
| Costura central | Hilo ocre, puntada 0,15 | Frente → nuca | Molde |
| Peto | 2,0 × 1,9, 3 × 4 celdas acolchadas, relieve 0,06 | Frontal, y 1,95–3,85 | Molde (es el frontal: toma el equipo) |
| Caparazón | Domo 2,6 de ancho × 2,4 de alto × **1,1** de fondo; reborde de 0,12 | y 1,6–4,0; de z +0,7 a +1,8 | Molde (apéndice) |
| Placas | 6 hexágonos de 0,7 alrededor de un parche central de 0,95 × 1,15 (el del número) | Sobre el domo | Molde |
| Asas del caparazón | Cinta de 0,15 × 0,04 | Del borde superior del caparazón, sobre los hombros, bajan bajo las solapas | Molde |
| Chaleco | Ancho 2,4; solapas de 0,15 dentro del frontal; bajo a 1,9 | Torso y flancos | Cuerpo |
| Insignia de brújula | Disco de 0,35 | Hombrera izquierda del chaleco (fuera del frontal) | Cuerpo |
| Bolsillos | 0,45 × 0,4 con botón de 0,1 | Flancos, y 2,1 | Cuerpo |
| Rodilleras | 0,45 × 0,4, relieve 0,05 | Rodillas, y 1,1 | Cuerpo |
| Botas | Pie 0,6 × 0,95, caña hasta 0,55 | Pies | Cuerpo |
| Gafas | Dos óvalos de 0,75 × 0,55, puente 0,15, ancho total 1,75; montura de 0,12; correa de 0,18 | **En la frente**, centro y 5,65 (de 5,375 a 5,925); sobresalen 0,2 | Accesorio `rostro_acc` |
| Mapa | 1,2 × 0,8 abierto, doblado en tres | Manopla derecha | Utilería |

## 3 · Envolvente (§6.3)

| Límite | Cifra | Pieza que la marca | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,0** | Cabeza (las gafas en la frente no la superan) | Sí |
| Anchura ≤ 3,4 | **2,6** | Caparazón (cabeza 2,1; chaleco 2,4; gafas 1,75 + correa 2,15) | Sí |
| Cola ≤ 1,0 | 0 | Sin cola (REF-27 no la tiene) | Sí |
| Apéndice plegado ≤ 1,4 de fondo | **1,1** | Caparazón (igual en todos los estados, §6.7) | Sí |
| Accesorios en partido ≤ 0,3 de la silueta | 0,2 | Gafas | Sí |

## 4 · Paleta y telas (§6.5)

| Zona | Hex | Tela de la biblioteca | Nota |
|---|---|---|---|
| Piel (cabeza, brazos, piernas) | `#8CBF3A` | Punto grueso | `Config` tiene `#8BC34A`: vale (ΔE < 6) |
| Manchas | `#3F7A2A` | Fieltro | |
| Costuras | `#E0A93A` | Hilo | |
| Placas del caparazón | `#6E8B2E` / `#D08A2A` | Fieltro | `Config` tiene `#8D6E3F` / `#C9A66B`: **corregir** a estos |
| Reborde y asas | `#6B3E1F` | Cuero cosido | |
| Peto (fuera del partido) | `#E8D3A8` | Lino acolchado | En partido: color y patrón del equipo |
| Chaleco | `#6B5428` con ribete `#8C3B22` | Lona | `Config.jacket` = `#C9A66B` es demasiado claro: **corregir** |
| Botones e insignia | `#B8893A` | Latón pintado | |
| Manoplas (fuera del partido) | `#5A3420` | Punto grueso | En partido: equipo |
| Botas | `#5A3420`, suela `#3E2414` | Cuero cosido | |
| Gafas (lámina) | `#E0521E`, lentes `#2A2420`, correa `#3A2A20` | Cuero cosido | **Riesgo de parecido**: ver §15 (dos alternativas) |
| Ojos y boca | `#2A2420` (Tinta) / boca `#3A2414` | Bordado | |

## 5 · Despiece: Molde, Cuerpo y Accesorio

| Pieza | Capa | Ranura | Equipable suelta en otros moldes |
|---|---|---|---|
| Cabeza de tortuga, manchas, cicatriz, lienzo de rostro | Molde | `molde` | No |
| Caparazón con asas y parche del número | Molde (apéndice mayor) | `molde` (ocupa `espalda`) | No |
| Peto (patrón de relieve del frontal) | Molde | `molde` | No |
| Chaleco de explorador, rodilleras, botas | Cuerpo | `cuerpo` | Sí (en clase Cabeza; en el pingüino solo si se marca compatible) |
| Gafas de explorador | Accesorio | `rostro_acc` | Sí |
| Mapa de tela | Utilería | — (animación firma) | Solo con su animación |

Con el caparazón, la ranura `espalda` está ocupada: «Mochila Mini» y «Escudo de Almohada» no se pueden equipar y el Vestidor lo dice
(«La tortuga ya lleva su casa a la espalda»).

## 6 · Versión de partido (§6.4, §6.7)

| Pieza | % del frontal tapado | Qué cambia en partido |
|---|---|---|
| Peto | 0 % (es el frontal) | Toma el color y el patrón del equipo; las celdas quedan solo como relieve (mapa de normales) |
| Solapas del chaleco | **13,6 %** (2 × 0,15 × 2,0 = 0,6 st²) | Nada: ya son de 0,15 |
| Insignia de brújula | 0 % | Está en la hombrera |
| Bolsillos | 0 % | En los flancos |
| Asas del caparazón | 0 % adicional | Pasan bajo las solapas |
| **Total** | **13,6 %** | ≤ 15 % (QA-47) |

- Manoplas: color del equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo, color del equipo.
- Caparazón: igual que fuera del partido (1,1 de fondo, dentro de 1,4).
- **Número (QA-56):** parche cosido de 0,9 × 1,1 sobre la placa central del caparazón, centro a 2,95 de altura y a z = +1,8, tela
  `#EFE3C8` con costura ocre; el número es dinámico (tamaño y tipografía canónicos). Se lee de espaldas a 40 studs.
- Accesorios en partido: 1 (gafas). El mapa nunca aparece en el juego activo.

## 7 · Lienzo de rostro (§6.6)

- Zona UV frontal de la cabeza entre y 4,35 y 5,35 (las gafas en la frente ocupan 5,375–5,925; el lienzo no las invade).
- Ojos: centros en x = ±0,35, y = 5,02; óvalo base de 0,32 × 0,40. Cejas a 5,28. Boca: centro y 4,55, ancho 0,6.
- Tinta del molde: `#2A2420` (contorno), boca `#3A2414`. La cicatriz es fija y no se mueve con la expresión.
- Reacciones automáticas (las 5 obligatorias):
  - **Espiral** (caído): espirales de tinta de 0,4 en los ojos.
  - **Sorpresa «O»** (lanzado, falta): ojos redondos de 0,4 y boca en «O» de 0,3.
  - **Ceño de Capitán** (carga de catapulta): cejas inclinadas a 5,28, bajo el borde de las gafas.
  - **Estrellas** (gol, 3 s): estrellas Amarillo Botón `#FFC23C` con contorno de tinta.
  - **Dormilón** (expulsado): ojos en arco cerrado y burbuja de tela.
- Las gafas **nunca bajan** sobre los ojos durante una reacción ni en ninguna animación (§3.16).

## 8 · Sombreros (§6.3)

Sin orejas: todos los sombreros van **Por encima**. Con los que bajan hasta la frente (Gorro con Pompón, Orejeras, Casco Vikingo,
tricornio, capucha ninja, gorro de bufón) las gafas se ocultan mientras dure el sombrero. Casco de Burbuja: por encima, con las gafas
dentro. Ninguno es Incompatible.

## 9 · Utilería (§6.9)

**Mapa de tela:** lino crudo `#EADBB8`, 1,2 × 0,8 abierto, con montañas de fieltro verde, un río azul `#6FB7C9`, un camino de hilván
rojo discontinuo y una rosa de los vientos. Sin colisión, sin masa, sin consulta. Solo en la pose firma, en celebración y en el
Vestidor (QA-59).

## 10 · Personalidad

1. «Brújula nunca se pierde: solo toma atajos que todavía no salen en el mapa.»
2. «Lleva su casa a cuestas y siempre le queda sitio para un compañero.»
3. «Antes de cada jugada consulta el mapa, aunque sea el del vestuario.»

## 11 · Animaciones firma (duración fija; solo fuera del juego activo)

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `pose` | «Consultar el mapa» | 2,0 s | REF-28, pose 4 | Saca el mapa (0,3 s), lo abre, gira la cabeza siguiendo el camino, asiente y lo guarda (0,3 s) |
| `entrada` | «Asomarse» | 2,0 s | REF-28, pose 5 | Asoma la cabeza por el borde del túnel, se agarra con las dos manoplas, saluda y sale trotando |
| `gesto` | «¡Por ahí!» | 1,0 s | REF-28, pose 3 | Se agacha y señala con la manopla abierta. Solo torso; se cancela si usa una mano (A-31…A-38) |

Relación del resto de poses con las animaciones compartidas: pose 1 → A-01 Reposo; pose 2 → A-03 Correr; pose 6 → gesto «Saludo».

## 12 · Colección sugerida

**Los del Estante** (§6.15). La rareza y la obtención se deciden al final (decisión del propietario, 30-11-2026).

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | La envolvente pide anchura ≤ 3,4, pero el M-00 en reposo mide 3,6 con las manoplas | Biblia (cuerpo compartido intocable) | Medir los 3,4 sin los brazos del cuerpo compartido (como en esta ficha). Lo confirma el guardian-de-juego |
| B-2 | REF-27/28: las gafas tapan **los dos ojos**; §3.16 dice que el anclaje Rostro «nunca tapa los dos ojos» | Biblia | Gafas subidas en la frente (como el reno de REF-32) en todos los estados |
| B-3 | C-05: gafas naranjas | Revisión de parecidos | Dos alternativas en §15 |
| B-4 | `Config.Molds.List.M07`: colores del caparazón y del chaleco no son los de la lámina | Lámina | Corregir a los hex de §4 (lo hace el artista-tecnico) |

## 14 · Lámina que falta: giro de la tortuga (REF-27b, por escrito)

Formato igual que REF-02 y REF-32: cuatro vistas en fila (frente, perfil derecho, espalda, ¾ frontal izquierdo), misma escala,
fondo gris cálido `#B9B2AA`, luz de estudio suave desde arriba a la izquierda, sombra de contacto. Todas con la versión de serie
fuera del partido (peto crudo, manoplas marrones) y las gafas **en la frente**.

1. **Frente.** Cabeza esfera de 2,1 con seis manchas, costura central ocre, gafas subidas (montura de 1,75 centrada a 5,65; lentes
   ahumadas con un brillo), ojos de botón a 5,02, cicatriz en la mejilla derecha del personaje, sonrisa marrón. Asas del
   caparazón asomando sobre los hombros. Chaleco abierto con solapas de 0,15 sobre el peto acolchado (3 × 4 celdas). El
   caparazón asoma 0,2 por cada lado del torso. Brazos verdes en reposo, manoplas marrones, rodilleras verdes, botas marrones.
2. **Perfil derecho.** Caparazón en domo de 1,1 por detrás de la espalda, de 1,6 a 4,0, reborde marrón visible; la correa de las
   gafas rodea la cabeza; bolsillo del chaleco en el flanco; la nuca no toca el caparazón (hueco de 0,1 para que la cabeza gire).
3. **Espalda.** Siete placas; la central es el parche crudo con el número (0,9 × 1,1 a 2,95 de altura); la «X» de la correa queda en
   la nuca, sobre la costura central; sin cola.
4. **¾ frontal izquierdo.** Igual que REF-28, pose 1, con las gafas en la frente: se ven la insignia de brújula en la hombrera
   izquierda y el grosor del caparazón.

Coherencia: mismas telas y costuras que REF-27 y las mismas proporciones que el resto de giros (cabeza 2,1 sobre cuerpo de 6).

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Tortuga antropomórfica con antifaz o gafas de color, caparazón de placas y peto acolchado frente a las
*Tortugas Ninja* (cada una se identifica por el color del antifaz: el naranja es el de una de ellas), Franklin, Koopa Troopa y
Squirtle. El riesgo está en la **combinación** gafas naranjas sobre los ojos + piel verde + peto acolchado + caparazón.

**Qué se cambió.** Las gafas suben a la frente (ya no se leen como antifaz) y no son naranjas; no hay armas ni cinta en la cabeza;
el peto pasa a color de equipo en partido; chaleco de explorador y mapa refuerzan el tema «exploradora», ajeno a esos personajes.

**Alternativas para las gafas (el propietario elige):**

| Opción | Montura | Lentes | Correa | Lectura |
|---|---|---|---|---|
| **A (recomendada)** | Cuero marrón `#8A5A32` con costura ocre | Ámbar `#C98A2E` translúcido | `#3A2A20` con hebilla de latón (sin «X») | Gafas de aviadora vieja; casa con el chaleco y el mapa |
| **B** | Fieltro mostaza `#C9962A` | Ahumadas `#2A2420` con brillo crudo | Lona verde oliva `#6E6A3A` | Más alegre; sigue lejos del naranja del antifaz |

**Pendiente de la revisión legal del estudio.** Confirmar que la combinación tortuga + caparazón + peto + gafas en la frente no se
asocia a una marca registrada; revisar el nombre «Brújula» en las tiendas de Roblox.

Firmado: director-de-arte, 30-11-2026 (borrador; espera la elección del propietario entre A y B).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- **Número dentro del caparazón**: el parche estaba a 0,88 del origen del caparazón y el domo llegaba a 1,32 (por eso no se veía). Ahora las 7 placas y el parche del número se
  cosen **sobre la superficie del domo** (se adaptan a su curva, con la normal hacia fuera y 0,02–0,04 de holgura); el número va en
  la placa central y se ve de espaldas en el partido. Apéndice plegado: 1,33 (≤ 1,4).
- `front = peto`: peto acolchado crudo de 3 × 4 celdas entre el chaleco de explorador.
- **C-17:** placas ocre `#D08A2A` (ΔE 15,6 frente al naranja de daltonismo) → mostaza apagada en partido.
