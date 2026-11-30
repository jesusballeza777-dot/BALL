# AUD · Moldes del prompt 24 tras la auditoría (30-11-2026)

Artista técnico. Maquetas `PH_` en `preview/src/05j_moldes.js`; datos en `Config.Molds`; reglas puras en
`Logic/MoldRules.luau` (`moldes.spec`). Sin cambios de hitbox, cuerpo común, reglas ni coordenadas.

## Láminas

| Lámina | Qué enseña |
|---|---|
| `img/AUD_moldes_partido_frente.png` / `_espalda.png` | Los 18 en partido (`match: true`), Tomate y Cielo alternos, apéndices plegados |
| `img/AUD_moldes_vestidor_frente.png` / `_espalda.png` | Los 18 fuera del partido (`match: false`): frontal y manoplas de la lámina, apéndices desplegados |
| `img/AUD_moldes_cerca_*.png` | Lo mismo, de cerca y girados 20° (cabezas, sombreros, gorguera, hocico) |

## Hallazgos y arreglos

| # | Hallazgo | Arreglo |
|---|---|---|
| 1 | M-07: número dentro del caparazón | Placas y parche cosidos sobre la superficie del domo (se adaptan a la curva, normal hacia fuera); número en la placa central. Apéndice plegado 1,33 ≤ 1,4 |
| 1 | Dragón y VR-01 | Escudo bordado con el número en la espalda de la casaca, entre las alas plegadas; parche en la capa por delante de la capa recogida o abierta |
| 2 | Colas que tapaban el «7» (M-04, M-05, VR-02, M-11) | Raíz de la cola 0,15 más baja; la del gato sube poco hacia atrás, la del lobo cuelga (REF-21), la del dragón baja y se curva. Puntas por debajo de la etiqueta (2,8); cola ≤ 1,0 |
| 2 | Tinta del número | `inkFor`: la tinta (clara u oscura, `Molds.NumberInk`) con más contraste WCAG; CJ-02 sale en crema sobre marino. Probado en `moldes.spec` (≥ 4,5:1 en todas) |
| 2 | M-00: número diminuto | Etiqueta canónica cruda 3D (`Molds.BackLabel`, 0,9 × 0,65 en la zona plana del torso), por encima de bandoleras |
| 3 | C-17 a medias | Regla única ΔE*ab (CIE76) ≥ 20 frente a `Teams[*].color` y `.colorblind`; paleta `Molds.Neutral`; `matchColors` y `matchAcc`; zigzag del lobo con `markColor`; auriculares del robot y cuerno del bufón pasan a datos. Prueba que recorre los 18 |
| 4 | Fidelidad | Lobo: gorguera de mechones crema hacia abajo; dragón: hocico largo del color de la piel con fosas y colmillos, ribete dorado (solapas, hombreras, puños y bajo); tricornio con ala levantada en tres picos y ribete; reno sin gafas |
| 5 | Frontal siempre del equipo | `look.match = false` pinta `front` (frontal de la lámina) y `gloves`; sin brazalete. `look.match = true` (partido y «Así te verán en el partido») pone frontal, manoplas y brazalete del equipo |
| 6 | El molde pisaba pantalón y botas | C-33: manda el molde con los de salida; los del catálogo del jugador se respetan (`MoldRules.kitOwner`) |
| — | QA-45 rojo por salientes (gafas, gorros, coronas) | El aro de las gafas y el parche se orientaban con `lookAt` en coordenadas del mundo: ahora hacia fuera desde la cabeza. Versiones de partido estrechas de cascos, pompón, corona, tricornio y gorro de bufón: todos ≤ 0,3 |

## ΔE mínimo en partido (C-17, umbral 20)

| Molde | ΔE mín. | Color que lo da | Frente a |
|---|---|---|---|
| M00 | 47,3 | botas `#6E1A26` | Tomate |
| M01 | 35,0 | chaleco `#C9A15A` | Tomate daltonismo |
| M02 | 29,8 | muñequeras `#F2C14E` | Tomate daltonismo |
| M03 | 40,4 | gafa `#7A1622` | Tomate |
| M04 | 31,6 | bufanda `#7A2FB0` | Cielo daltonismo |
| M05 | 21,3 | ojos `#F2A900` | Tomate daltonismo |
| M06 | 28,7 | capucha `#7A3FA0` | Cielo daltonismo |
| M07 | 31,8 | placas `#C9A24A` | Tomate daltonismo |
| M08 | 31,8 | pico `#C9A24A` | Tomate daltonismo |
| M09 | 39,4 | pelaje `#9A6234` | Tomate daltonismo |
| M10 | 29,8 | antena `#F2C14E` | Tomate daltonismo |
| M11 | 20,2 | dorado `#E8A93A` | Tomate daltonismo |
| M12 | 21,9 | parche `#D9A03A` | Tomate daltonismo |
| VR01 | 25,2 | dorado `#E8B23A` | Tomate daltonismo |
| VR02 | 21,3 | ojos `#F2A900` | Tomate daltonismo |
| CJ01 | 22,8 | ribete `#D9A23A` | Tomate daltonismo |
| CJ02 | 38,7 | ribete `#2E3A6A` | Cielo |
| CJ03 | 28,1 | mono `#6A2FA0` | Cielo daltonismo |

## Comprobaciones

`lune run tests/run.luau` 369/369 · `moldtest_anim.js` QA-45 en verde (18 moldes, salientes ≤ 0,3, cola ≤ 1,0, apéndice ≤ 1,4)
· `metatest.js` y `simtest.js` en verde · `./scripts/build.sh` completo.

## Fuera de mi carril (para quien corresponda)

- `05g_figuras.js` `jerseyTex`: la fuente `900 128px Exo 2, Arial Black, sans-serif` va sin comillas y el navegador la descarta
  (el número sale a 10 px) en el dorsal y en el frontal de todas las figuras que no son moldes. Debe ser `"Exo 2"`.
- Ficha M-09: el gesto de presentación «Gafas listas» se queda sin gafas (animador).
