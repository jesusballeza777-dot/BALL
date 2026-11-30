# Ficha VR-02 · Colmillo de Hielo (variante del M-05 Lobo) [PROP]

| Campo | Valor |
|---|---|
| Clase (§6.2) | **Cabeza** (compatibilidad total). Mismo esqueleto y misma hitbox que el M-05 |
| Sobre | M-05 Lobo «Colmillo» (su ficha manda en cabeza, melena, orejas, cola, marca de la frente y lienzo) |
| Referencias | REF-39 (lámina de lujo), REF-21/22 como base. **Falta el despiece**: definido por escrito al final (§5.4, C-13) |
| Datos actuales | `Config.Molds.List.VR02` |
| Estado | Borrador A2 · director-de-arte · pendiente de crítica del guardian-de-juego y del animador |
| Oleada | 3 |

> **Marco de medida.** Hoja de modelo: suelo y = 0, mira a −Z. Piernas 0–1,9; torso 1,9–3,9 (2,2 × 1,4; espalda en z = +0,7);
> cabeza esfera de 2,1 de 3,9 a 6,0; hombros x = ±1,35 a 3,45; brazo 2,2; manoplas 0,9. **Frontal** = 2,2 × 2,0 = 4,4 st².
> **Anchura del molde** sin los brazos del cuerpo compartido. **Etiqueta del número** 0,9 × 1,1 a 2,95 y
> **brazalete** de 0,3 a 3,25 (convenciones de la ficha M-00 §1) [PROP].

## 1 · Qué dice la lámina (REF-39)

El mismo lobo gris de REF-21 (melena por capas, ojos ámbar, cicatriz cosida y **rayo** en la frente, cola tupida) con: chaqueta de
punto azul marino y costuras cian, **cuello alto de espiga con cristales cian** facetados que salen por los hombros y la nuca,
huella cian bordada en el pecho izquierdo, camiseta marino con cordón en «X» y galones cian, pantalón corto marino con franja cian,
botas marino con puntera gris. Celebración con los puños arriba y la boca abierta. **Solo cambia la ropa**: el molde es el de REF-21.

Medición sobre REF-39 (cabeza de 2,1 como escala): los cristales abren ≈ 3,4–3,6 y suben hasta ≈ 4,6 junto a la nuca; salen
≈ 0,7 de la silueta de los hombros (C: «pasan de 0,3»).

## 2 · Medidas sobre la hoja de modelo (solo lo que cambia respecto al M-05)

| Pieza | Medida (studs) | Posición | Capa |
|---|---|---|---|
| Puntas de escarcha [PROP] | Pintadas en las puntas de melena, orejas y cola, 0,1–0,2 | Textura | Molde (variante) |
| Chaqueta | Solapas de 0,15 en el frontal; huella de 0,35 en la manga derecha | Torso, hasta 1,9 | Cuerpo |
| Cuello de espiga | Cuello alto de 0,35 | y 3,8–4,15, abierto en V delante | Cuerpo |
| Cristales (completos) | 7 por lado + 3 en la nuca; prismas de 0,25 de base × 0,7 de largo, inclinados 35° hacia arriba; ancho total **3,4** | Hombros y nuca, raíz a 3,9 | Accesorio `cuello` |
| Cristales (partido) | Mismos 17 prismas recortados a **0,3** de largo y casi verticales (60°); ancho total **2,9** | Igual | Accesorio `cuello` (variante estrecha) |
| Camiseta con cordón en «X» y galones | Estampado del frontal | Frontal | Cuerpo |
| Pantalón corto con franja | Franja de 0,18 | Costado | Cuerpo |
| Botas | Puntera gris | Pies | Cuerpo |

## 3 · Envolvente

| Límite | Cifra | Pieza | ¿Cumple? |
|---|---|---|---|
| Altura ≤ 7,2 | **6,50** | Orejas del M-05 (ficha M-05) | Sí |
| Anchura ≤ 3,4 | **3,4** (fuera del partido) · **2,9** (partido) | Cristales (la melena del M-05 mide 2,85) | Sí, justo en el límite fuera del partido |
| Cola ≤ 1,0 | La del M-05 | — | Según su ficha |
| Apéndice | — | — | — |
| Accesorios en partido ≤ 0,3 | **0,3** | Cristales estrechos | Sí |

## 4 · Paleta y telas

| Zona | Hex | Tela | Nota |
|---|---|---|---|
| Piel, melena, cola | Los del M-05 (su ficha §2) | Punto grueso | |
| Puntas de escarcha | `#E6F4F8` | Pintado | [PROP] |
| Chaqueta, camiseta, pantalón, botas | `#1C2340` | Punto grueso | `Config` `#1B2550`: vale |
| Costuras, galones, huella, franja | `#4FD0E8` | Hilo y fieltro | `Config` `#3FD6E8`: vale |
| Cristales (fuera del partido) | `#4FD0E8` con aristas `#BFF3FA` | Vinilo translúcido rígido (fieltro prensado en la maqueta) | Sin brillo en el juego activo |
| Cristales (partido, si falla la medida) | `#CFEFF5` escarcha | Igual | Ver B-2 |
| Cuello de espiga | `#2A3358` con espiga `#8A93B0` | Punto | |
| Puntera de las botas | `#8A8790` | Punto | |
| Manoplas (fuera del partido) | `#5E5C66` | Punto | En partido: equipo |

## 5 · Despiece

| Pieza | Capa | Ranura | Suelta en otros moldes |
|---|---|---|---|
| Lobo del M-05 con puntas de escarcha | Molde (variante) | `molde` | No |
| Chaqueta de Hielo, cuello de espiga, camiseta, pantalón, botas | Cuerpo | `cuerpo` | Sí |
| Cuello de Cristales (completo y estrecho) | Accesorio | `cuello` | Sí |

## 6 · Versión de partido

| Pieza | % del frontal | Qué cambia |
|---|---|---|
| Camiseta (cordón y galones) | 0 % (es el frontal) | Color y patrón del equipo; cordón y galones desaparecen |
| Solapas de la chaqueta | **13,6 %** | La huella pasa a la manga derecha |
| Cristales estrechos | 0 % adicional | Solo sobre los hombros (x ≥ 0,95), encima de las solapas: no tapan más frontal |
| Cuello de espiga | 0 % | Abierto en V por encima de 3,9 |
| **Total** | **13,6 %** | ≤ 15 % |

Manoplas: equipo. Brazalete: banda de 0,3 a 3,25 en el brazo superior izquierdo (por eso la huella va a la manga derecha). Número:
etiqueta canónica en la espalda de la chaqueta; los cristales de la nuca acaban a 4,15 y no la tapan. Accesorios en partido: 1.

## 7 · Lienzo de rostro

El del M-05 con sus 5 reacciones automáticas (Espiral, Sorpresa «O», Ceño de Capitán, Estrellas, Dormilón). La marca de la frente es
la que el propietario elija para el M-05 (C-04).

## 8 · Sombreros

Los del M-05 (orejas puntiagudas: **Aplasta**). Los cristales de la nuca no chocan con ningún sombrero (acaban a 4,15).

## 9 · Utilería

No tiene.

## 10 · Personalidad

1. «Colmillo de Hielo no se enfría nunca: solo su chaqueta.»
2. «Cuando aúlla, a la grada se le pone la tela de gallina.»
3. «Es el primero en ofrecer la manopla al rival que se ha caído.»

## 11 · Animaciones firma

| Ranura | Nombre | Duración | Sale de | Intención |
|---|---|---|---|---|
| `celebracion` | «Aullido helado» | 3,0 s | REF-39, panel inferior | Puños arriba, aullido con los ojos cerrados y escarcha de fieltro que cae (efecto de celebración, ≤ 30 partículas) |
| `presentacion` | «Cuello alto» | 2,0 s | REF-39, figura principal | Se sube el cuello de la chaqueta con una manopla y alza el puño |

Comparte con el M-05 su firma «Aullido» (Config `sig = "aullido"`); estas dos son las propias de la variante.

## 12 · Colección sugerida

**Los del Estante** (variante). Rareza y obtención: al final.

## 13 · Choques con la Biblia y propuestas

| ID | Choque | Gana | Propuesta |
|---|---|---|---|
| B-1 | Cristales que salen ≈ 0,7 de la silueta (> 0,3) | §4 | Variante estrecha de 0,3 en partido; completa (≤ 3,4) fuera |
| B-2 | Mucho cian `#4FD0E8` junto al azul de Cielo `#2F8FE0`: un lobo del equipo Tomate podría leerse como Cielo (US-64, QA-48) | Biblia | Medir; si confunde, en partido los cristales pasan a escarcha `#CFEFF5` y las costuras a crudo `#E8DCC0` |
| B-3 | REF-39 solo cambia la ropa: no hay variante de molde | §6.15 (VR = variante sobre el molde) | **Opción A:** la variante añade puntas de escarcha al pelo (textura) y es VR-02. **Opción B:** se registra como conjunto sobre el M-05 (como los CJ). Decide el propietario |
| B-4 | Rayo en la frente también en REF-39 | C-04 | Hereda la alternativa que se elija para el M-05 (la de `Config` es `zigzag_mejilla`) |

## 14 · Lámina que falta: despiece de Colmillo de Hielo (REF-39b, por escrito)

Formato igual que REF-22: personaje en ¾ a la izquierda con la pose de REF-39; piezas planas en el centro sobre fondo crema
`#F3E6D2`; patrones de papel abajo a la izquierda; relleno; tres primeros planos a la derecha.

1. **Fila 1 · Molde:** las piezas de la cabeza y la melena del M-05 con las **puntas de escarcha** pintadas; cola con escarcha.
2. **Fila 2 · Chaqueta:** delanteros con solapa de 0,15 (versión de partido) y, al lado, en silueta, el delantero ancho de la lámina;
   espalda; mangas con la huella cian en la derecha; cuello de espiga.
3. **Fila 3 · Cristales:** las dos tiras de cristales (completa de 0,7 y estrecha de 0,3) con sus 17 prismas numerados.
4. **Fila 4 · Cuerpo:** camiseta con cordón en «X» y galones, pantalón con franja, botas con puntera gris, etiqueta del número.
5. **Primeros planos:** cristal de vinilo con su costura de anclaje; espiga del cuello; costura cian sobre punto marino.

## 15 · Revisión de parecidos (QA-57)

**Qué se comparó.** Los lobos de hielo de juegos y series (lobos de escarcha de fantasía), Ghost (*Juego de Tronos*), personajes con
chaqueta y cuello de cristales (estética de héroe de hielo de cómic), y el propio M-05 frente a Don Relleno.

**Qué se cambió.** Cristales de vinilo cosido con costura visible (objeto de trapo, no hielo real); sin rayo en la frente si el
propietario aprueba la alternativa del M-05.

**Riesgo restante: bajo.** Alternativas si la revisión lo pide: A) cristales en forma de copo de nieve de fieltro en lugar de prismas;
B) cuello de borrego blanco con tres cristales pequeños.

**Pendiente de la revisión legal del estudio.** La marca de la frente (C-04).

Firmado: director-de-arte, 30-11-2026 (borrador; espera la decisión B-3).

## Revisión del auditor (30-11-2026) · aplicada en la maqueta y en `Config.Molds`

- Fuera del partido (Vestidor, tarjetas, escaparate) el frontal es el de la lámina (`front`) y las manoplas las de serie (`gloves`); en partido, frontal, manoplas y brazalete del equipo.
- Número: etiqueta 3D sobre la espalda (por encima de correas y bandoleras), tinta elegida por contraste ≥ 4,5:1 (`Molds.NumberInk`).
- `front = galones`: camiseta marino con galones cian y cordón en «X».
- Hereda del lobo la gorguera crema, la cola colgante y el zigzag mostaza en partido (las versiones de partido se heredan campo a
  campo; las de los colores que la variante redefine, como el ribete cian → plata, son suyas).
