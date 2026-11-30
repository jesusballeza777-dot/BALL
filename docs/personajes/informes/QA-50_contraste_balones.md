# QA-50 · Contraste del balón

Generado por `python3 tools/arte/contraste.py --informe` el 2026-11-30. Prompt 24, §6.11 y §8 (QA-50, bloqueante): luminancia del balón frente al suelo de los cuatro campos ≥ 3:1; si un diseño no llega, lleva contorno oscuro (`#1a1030`, casco invertido al 6 % sobre el radio) y se mide el contorno contra el campo.

## Método

- Cada diseño se pinta con la misma pintura que la vista previa (`preview/src/05k_balones.js`), con los colores y las medidas de `tools/arte/balones.json`: lienzo equirectangular de 1024 × 512 px, tela, costuras y apliques.
- Luminancia relativa WCAG 2.x por píxel (sRGB lineal), media ponderada por el área de la esfera (coseno de la latitud).
- Contraste WCAG `(L1 + 0,05) / (L2 + 0,05)` contra el suelo. Base: peor caso de las dos franjas del césped.
- Es una medida de albedo: la luz del estadio multiplica igual al balón y al suelo, así que la razón se conserva salvo en sombras.

## Suelos medidos

| Campo | Color | Luminancia |
|---|---|---|
| Base | `#52b874` | 0,373 |
| Base | `#5cc47f` | 0,433 |
| Playa | `#E8D3A2` | 0,664 |
| Nieve | `#EFE6CF` | 0,794 |
| Tejado | `#D9C3A0` | 0,563 |
| (contorno) | `#1a1030` | 0,008 |

## Resultado

| Diseño | Nombre | Luminancia media | Base | Playa | Nieve | Tejado | ¿Contorno? | Contorno vs Base | Contorno vs Playa | Contorno vs Nieve | Contorno vs Tejado | QA-50 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| BL-01 | Estrella Clásica | 0,381 | 1,02:1 ✗ | 1,66:1 ✗ | 1,96:1 ✗ | 1,42:1 ✗ | Sí | 7,29:1 | 12,29:1 | 14,55:1 | 10,57:1 | Pasa con contorno |
| BL-02 | Relámpago | 0,081 | 3,24:1 | 5,46:1 | 6,47:1 | 4,70:1 | No | — | — | — | — | Pasa |
| BL-03 | Escamas | 0,083 | 3,18:1 | 5,37:1 | 6,35:1 | 4,61:1 | No | — | — | — | — | Pasa |
| BL-04 | Damasco de Oro | 0,259 | 1,37:1 ✗ | 2,31:1 ✗ | 2,74:1 ✗ | 1,99:1 ✗ | Sí | 7,29:1 | 12,29:1 | 14,55:1 | 10,57:1 | Pasa con contorno |

✗ = por debajo de 3:1 sin contorno.

**Veredicto: pasa** en los cuatro campos (QA-50 en verde).

## Lectura

- **BL-01 Estrella Clásica**: no llega a 3:1 en Base, Playa, Nieve y Tejado (tonos medios: su luminancia 0,381 cae entre el césped y los suelos claros). Lleva contorno; el contorno da ≥ 7,29:1 en todos.
- **BL-02 Relámpago**: oscuro, pasa sin contorno en los cuatro campos (mínimo 3,24:1). Margen corto frente a Base (< 10 % sobre el umbral): si se aclaran sus colores, hay que volver a medir y, si baja de 3:1, ponerle contorno.
- **BL-03 Escamas**: oscuro, pasa sin contorno en los cuatro campos (mínimo 3,18:1). Margen corto frente a Base (< 10 % sobre el umbral): si se aclaran sus colores, hay que volver a medir y, si baja de 3:1, ponerle contorno.
- **BL-04 Damasco de Oro**: no llega a 3:1 en Base, Playa, Nieve y Tejado (tonos medios: su luminancia 0,259 cae entre el césped y los suelos claros). Lleva contorno; el contorno da ≥ 7,29:1 en todos.

## Paridad con la vista previa

La pintura de Python y la de `05k_balones.js` (ejecutada en node) se comparan píxel a píxel:

| Diseño | Píxeles distintos (> 2 niveles) | Diferencia máxima | Luminancia JS | Luminancia Python |
|---|---|---|---|---|
| BL-01 | 0,000 % | 0 | 0,3807 | 0,3807 |
| BL-02 | 0,000 % | 0 | 0,0806 | 0,0806 |
| BL-03 | 0,000 % | 0 | 0,0830 | 0,0830 |
| BL-04 | 0,000 % | 0 | 0,2586 | 0,2586 |

## Valores pendientes de Config

Viven en `tools/arte/balones.json` ([PROTO] hasta que el integrador les dé su línea en `Config`): umbral de QA-50 (3), color y escala del contorno (#1a1030, 1,06), puntada (0,15 studs), grosor del hilo (0,05 studs) y brillo de gol y celebración (escala 1,14, opacidad 0,45, 1,6 Hz).
