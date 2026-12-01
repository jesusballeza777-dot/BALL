# B4D · Fidelidad de M-00 Blandito y M-01 Remiendo a la Biblia 4D (vista previa, three.js r128)

Prompt 24 · artista técnico · lote 1 del propietario · 01-12-2026. Son **maquetas procedurales PH_**, no el modelo final:
el paquete TRAPOBALL_ART_PRODUCTION (.blend / GLB) no está en esta máquina y solo se ha trabajado con las láminas de
`docs/arte/biblia4d/` y la ficha del Blandito maestro del PDF. Todo lo que se afirma aquí sale de la herramienta de
medida o está marcado como lectura a ojo.

## 1 · Resumen

- **Herramienta nueva**: `tools/arte/comparar_biblia.js` (+ `biblia4d_recortes.py` y `biblia4d_vistas.json`). Compara cada
  maqueta con la lámina B (y con las vistas calculadas del GLB) en frente, perfil y dorso, alineando por altura craneal, y
  guarda lado a lado, superposición al 50 %, contornos con cajas, IoU, bandas en studs, triángulos y la cara a tamaño real.
- **M-01 Remiendo mejora en las tres vistas** frente a la lámina B: IoU total 0,660 / 0,663 / 0,643 → 0,729 / 0,802 / 0,746
  y ΔE medio 40,5 / 36,4 / 37,8 → 26,0 / 23,8 / 24,8.
- **M-00 Blandito mejora en cabeza, cara, color y anchos, pero su IoU total BAJA**: 0,657 / 0,813 / 0,658 → 0,623 / 0,755 /
  0,625. La cabeza casa mejor (IoU de cabeza 0,905 → 0,961 de frente) y el ΔE medio baja de 50,0 a 41,6, pero al copiar el
  cuello de la camiseta de la lámina (tapa 0,2 studs de cabeza) la alineación craneal agranda la maqueta un 10 % y el cuerpo
  del rig de 6 studs, que ya era más largo que el de la lámina, se sale más por abajo (alto total 5,82 → 6,35 studs frente a
  5,26 de la lámina). Es una diferencia de proporción del rig común, que no se puede tocar (§6).
- Frente a las **vistas del GLB** el IoU baja en los dos (tabla 3.2): el GLB es un blockout delgado, sin cuello de camiseta
  y con la cabeza del oso esférica; las extremidades gruesas, el cuello y la cabeza ancha que pide la lámina B lo alejan.
- Presupuesto: M-00 3.184 triángulos; M-01 3.642 (3.746 en partido) + bufanda 532 + arnés 396 (antes 3.910 y 5.382).
- Pruebas: `lune run tests/run.luau` 485 correctas; QA-45 (`moldtest_anim.js`) en verde con 18 moldes; `metatest` y
  `simtest` en verde; cero errores de consola en todas las capturas.

## 2 · Método de la comparación

1. **Referencias.** Dos juegos por personaje (`tools/arte/biblia4d_vistas.json`): «B» = lámina B (P00_B: rejilla 3 × 2; P01_B:
   fila de 4) y «glb» = `*_geo_frente/perfil/dorso.jpg`. Las cajas de recorte están puestas a mano para dejar fuera
   rótulos, rejilla y figuras vecinas. De P00_B se usa el «Perfil derecho» (el que enseña el bolsillo del lastre, que la
   Biblia toma como autoridad).
2. **Segmentación del fondo** (`biblia4d_recortes.py`, Pillow + numpy, `python3 -I`). Fondo = mediana del marco del recorte.
   Un píxel es figura si su cromaticidad se aparta del fondo más de 0,030, o es más claro que el fondo en más de 14
   niveles, o es muy oscuro y no neutro. La sombra de contacto conserva la cromaticidad del fondo y queda fuera. Se
   rellena desde el marco (ojos, número y brazalete quedan dentro), se toma la mayor mancha conexa y se abre 1 px.
3. **Cabeza de la referencia.** Eje = punto medio de la silueta al 40 % de la altura craneal; coronilla = primer píxel de
   figura sobre el eje; barbilla = primera fila, bajando por el eje, donde manda el rojo de la prenda del cuello (camiseta
   del Blandito, bufanda del oso). Es la altura craneal **visible**. Única marca manual: coronilla y eje del perfil del oso
   (la oreja tapa la coronilla).
4. **Maqueta.** Figura fuera de partido (`window.__mk`) en la A-pose de la lámina, cámara ortográfica, fondo liso del color
   del fondo de la lámina y dos luces neutras. Silueta = pasada con material blanco; cabeza visible = pasada con la cabeza
   (sin orejas) en blanco y lo demás en negro, con oclusión.
5. **Alineación por altura craneal en la vista frontal**: se ajusta la escala hasta que la cabeza visible de la maqueta mide
   los mismos píxeles que la de la lámina y se casan coronilla y eje (error final 0 px en coronilla, ≤ 0,5 px en eje).
   Píxeles por stud = altura craneal de la lámina / 2,1. En perfil y dorso se reutiliza la escala frontal (las tres vistas
   de cada lámina miden lo mismo de alto, ±1 %) y solo se casan coronilla y eje.
6. **Medidas.** IoU de las dos siluetas binarias (total, cabeza, cuerpo). Bandas: anchos en studs; las del cuerpo son
   fracciones de la altura barbilla → suelo de cada figura (definidas en la cabecera de la herramienta). Zonas: cajas en
   studs sobre cara, hombros y accesorios con la fracción de silueta que no coincide (XOR / unión) y el ΔE*ab medio (CIE76)
   donde las dos tienen figura; se pintan en rojo si XOR > 15 % o ΔE > 25.
7. **Limitaciones.** La lámina B es un render conceptual con perspectiva, sombra y pelusa, y sus vistas no casan entre sí
   (la Biblia lo avisa: el brazalete cambia de muñeca y el bolsillo de lado según la vista). Es más cabezona que su propia
   ficha: con cabeza = 2,1 el Blandito de la lámina mide 5,26 studs y la ficha dice 6. La pose se copia a ojo (ángulos en
   `biblia4d_vistas.json`, los mismos antes y después). El ΔE mezcla color de tela con la iluminación de la lámina: sirve
   para comparar tandas, no como valor absoluto. Con la cabeza visible del oso recortada por la bufanda, la escala depende
   de cuánto tape esta.

Línea base («antes»): vista previa construida desde el commit `4126fd6` (`HTML=` de la herramienta), medida con la misma
configuración que «después».

## 3 · Tabla antes / después

### 3.1 · IoU frente a la lámina B

| Molde | Vista | IoU total | IoU cabeza | IoU cuerpo | ΔE medio de la figura | Alto total (studs): referencia · maqueta |
|---|---|---|---|---|---|---|
| M00 | frente | 0,657 → 0,623 | 0,905 → 0,961 | 0,571 → 0,526 | 50,00 → 41,60 | 5,26 · 5,82 → 6,35 |
| M00 | perfil | 0,813 → 0,755 | 0,957 → 0,970 | 0,708 → 0,628 | 43,60 → 34,70 | 5,23 · 5,82 → 6,33 |
| M00 | dorso | 0,658 → 0,625 | 0,905 → 0,957 | 0,574 → 0,531 | 48,00 → 40,10 | 5,26 · 5,82 → 6,35 |
| M01 | frente | 0,660 → 0,729 | 0,770 → 0,838 | 0,616 → 0,686 | 40,50 → 26,00 | 6,23 · 6,31 → 6,66 |
| M01 | perfil | 0,663 → 0,802 | 0,739 → 0,810 | 0,615 → 0,797 | 36,40 → 23,80 | 6,19 · 5,80 → 6,23 |
| M01 | dorso | 0,643 → 0,746 | 0,768 → 0,831 | 0,597 → 0,714 | 37,80 → 24,80 | 6,22 · 6,31 → 6,66 |

Escala real de la maqueta tras alinear: M-00 81,4 px por stud real (antes 73,7) con 76,7 px por «stud de lámina»; cabeza
visible de la maqueta 1,98 studs (2,12 menos el cuello). M-01: 79,9 px por stud real con 71,9 de lámina; cabeza visible 1,89.

### 3.2 · IoU frente a las vistas del GLB (blockout)

| Molde | Vista | IoU total | IoU cabeza | IoU cuerpo | ΔE medio de la figura | Alto total (studs): referencia · maqueta |
|---|---|---|---|---|---|---|
| M00 | frente | 0,665 → 0,584 | 0,946 → 0,895 | 0,574 → 0,498 | 48,30 → 32,40 | 5,96 · 5,78 → 6,33 |
| M00 | perfil | 0,807 → 0,689 | 0,847 → 0,793 | 0,775 → 0,623 | 47,00 → 31,70 | 5,96 · 5,78 → 6,30 |
| M00 | dorso | 0,665 → 0,584 | 0,944 → 0,893 | 0,576 → 0,498 | 50,20 → 35,70 | 5,96 · 5,78 → 6,33 |
| M01 | frente | 0,660 → 0,586 | 0,885 → 0,641 | 0,580 → 0,563 | 38,00 → 24,50 | 6,40 · 6,27 → 6,63 |
| M01 | perfil | 0,653 → 0,616 | 0,649 → 0,646 | 0,656 → 0,594 | 40,70 → 19,90 | 6,44 · 5,76 → 6,20 |
| M01 | dorso | 0,659 → 0,585 | 0,882 → 0,638 | 0,580 → 0,564 | 37,90 → 22,90 | 6,40 · 6,27 → 6,63 |

El GLB sigue las medidas de la ficha (alto 5,96 con cabeza 2,1) y coincidía con el cuerpo anterior en piernas (0,61) y
pies (0,76): el cuerpo anterior **era** el blockout. Lo que el encargo pide (extremidades gruesas, pies anchos, manoplas
grandes, cuello, cabeza ancha del oso) lo separa de él. Este juego queda en la herramienta para comprobar escala y encaje
cuando llegue el paquete, no como objetivo de silueta.

### 3.3 · Bandas, vista frontal (lámina B, studs con cabeza = 2,1)

| Banda | M00 lámina | M00 maqueta (antes → después) | M00 diferencia | M01 lámina | M01 maqueta (antes → después) | M01 diferencia |
|---|---|---|---|---|---|---|
| cabeza | 2,35 | 2,17 → 2,24 | -0,18 → -0,11 | 3,10 | 2,35 → 3,24 | -0,75 → +0,14 |
| cuello | 1,23 | 0,73 → 1,29 | -0,50 → +0,06 | 2,03 | 1,43 → 2,13 | -0,60 → +0,10 |
| hombros | 2,41 | 2,27 → 1,87 | -0,14 → -0,54 | 3,74 | 2,35 → 3,80 | -1,39 → +0,06 |
| torso | 1,80 | 2,24 → 2,19 | +0,44 → +0,39 | 2,48 | 2,46 → 2,50 | -0,02 → +0,02 |
| cadera | 2,07 | 2,09 → 2,28 | +0,02 → +0,21 | 2,66 | 2,29 → 2,77 | -0,37 → +0,11 |
| envergadura | 4,30 | 5,90 → 5,95 | +1,60 → +1,65 | 4,96 | 6,77 → 6,66 | +1,81 → +1,70 |
| manoplas | 0,85 | 1,02 → 1,03 | +0,17 → +0,18 | 0,99 | 1,10 → 1,24 | +0,11 → +0,25 |
| piernas | 0,85 | 0,61 → 0,90 | -0,24 → +0,05 | 1,18 | 0,66 → 1,17 | -0,52 → -0,01 |
| pies | 1,08 | 0,76 → 1,11 | -0,32 → +0,03 | 1,42 | 0,82 → 1,36 | -0,60 → -0,06 |
| pies total | 2,49 | 1,77 → 2,37 | -0,72 → -0,12 | 3,41 | 2,29 → 3,10 | -1,12 → -0,31 |
| alto cuerpo | 3,14 | 3,70 → 4,24 | +0,56 → +1,10 | 4,12 | 4,20 → 4,55 | +0,08 → +0,43 |
| alto total | 5,26 | 5,82 → 6,35 | +0,56 → +1,09 | 6,23 | 6,31 → 6,66 | +0,08 → +0,43 |

### 3.4 · Bandas, perfil (lámina B)

| Banda | M00 lámina | M00 maqueta (antes → después) | M00 diferencia | M01 lámina | M01 maqueta (antes → después) | M01 diferencia |
|---|---|---|---|---|---|---|
| cabeza | 2,24 | 2,17 → 2,27 | -0,07 → +0,03 | 2,57 | 2,39 → 2,63 | -0,18 → +0,06 |
| cuello | 0,97 | 0,77 → 1,20 | -0,20 → +0,23 | 1,72 | 1,43 → 1,84 | -0,29 → +0,12 |
| hombros | 1,21 | 1,54 → 1,36 | +0,33 → +0,15 | 2,16 | 1,67 → 2,16 | -0,49 → +0,00 |
| torso | 1,55 | 1,51 → 1,73 | -0,04 → +0,18 | 1,84 | 1,68 → 1,99 | -0,16 → +0,15 |
| cadera | 1,58 | 1,46 → 1,75 | -0,12 → +0,17 | 1,91 | 2,00 → 2,45 | +0,09 → +0,54 |
| piernas | 0,98 | 0,61 → 0,86 | -0,37 → -0,12 | 1,39 | 0,67 → 1,10 | -0,72 → -0,29 |
| pies | 1,38 | 1,15 → 1,45 | -0,23 → +0,07 | 1,74 | 1,25 → 1,65 | -0,49 → -0,09 |

### 3.5 · Zonas marcadas (lámina B)

| Molde | Vista | Zona | Silueta que no coincide (XOR) | ΔE medio | ¿Marcada en rojo después? |
|---|---|---|---|---|---|
| M00 | frente | cara | 4 % → 1 % | 35,90 → 21,30 | no |
| M00 | frente | hombros | 19 % → 30 % | 44,50 → 40,60 | sí |
| M00 | frente | brazalete | 60 % → 50 % | 60,00 → 45,20 | sí |
| M00 | frente | bolsillo del lastre | 28 % → 30 % | 71,40 → 65,60 | sí |
| M00 | perfil | cara | 3 % → 3 % | 32,30 → 20,20 | no |
| M00 | perfil | hombros | 14 % → 14 % | 43,40 → 44,60 | sí |
| M00 | perfil | bolsillo del lastre | 10 % → 22 % | 61,90 → 61,30 | sí |
| M00 | dorso | costura | 2 % → 1 % | 33,70 → 16,90 | no |
| M00 | dorso | hombros | 20 % → 30 % | 41,20 → 39,30 | sí |
| M00 | dorso | etiqueta dorsal | 0 % → 0 % | 34,80 → 41,50 | sí |
| M00 | dorso | bolsillo del lastre | 7 % → 8 % | 61,70 → 66,20 | sí |
| M00 | dorso | brazalete | 58 % → 49 % | 61,20 → 45,60 | sí |
| M01 | frente | cara | 4 % → 1 % | 30,40 → 26,30 | sí |
| M01 | frente | orejas | 29 % → 13 % | 25,80 → 23,50 | no |
| M01 | frente | bufanda | 24 % → 14 % | 56,80 → 32,20 | sí |
| M01 | frente | hombros | 20 % → 15 % | 60,80 → 31,20 | sí |
| M01 | frente | peto con estrella | 0 % → 0 % | 62,10 → 33,10 | sí |
| M01 | frente | riñoneras | 16 % → 9 % | 40,40 → 26,40 | sí |
| M01 | frente | remiendo verde | 4 % → 0 % | 31,00 → 26,50 | sí |
| M01 | perfil | cara | 20 % → 11 % | 31,70 → 29,70 | sí |
| M01 | perfil | orejas | 14 % → 12 % | 18,80 → 21,30 | no |
| M01 | perfil | bufanda | 28 % → 25 % | 59,30 → 31,10 | sí |
| M01 | perfil | riñoneras | 28 % → 3 % | 29,80 → 17,60 | no |
| M01 | dorso | costura | 1 % → 1 % | 23,30 → 18,20 | no |
| M01 | dorso | orejas | 30 % → 12 % | 20,80 → 18,90 | no |
| M01 | dorso | bufanda | 19 % → 12 % | 58,10 → 33,50 | sí |
| M01 | dorso | hombros | 19 % → 11 % | 59,70 → 32,10 | sí |
| M01 | dorso | etiqueta dorsal | 0 % → 0 % | 55,10 → 49,10 | sí |
| M01 | dorso | riñoneras | 18 % → 11 % | 39,50 → 33,30 | sí |

### 3.6 · Triángulos (sin el contorno, que es un efecto de la vista previa)

| Molde | Antes (serie / partido) | Después: molde con su look (serie / partido) | Accesorios de serie | Presupuesto |
|---|---|---|---|---|
| M-00 | 3.910 / 3.966 | 3.184 / 3.184 | — | ≤ 4.000 |
| M-01 | 5.382 / 5.534 (con accesorios) | 3.642 / 3.746 | bufanda 532 · arnés con riñoneras 396 (364 en partido) | ≤ 4.000 y ≤ 600 por accesorio |

Texturas: azulejos de tela de 128 px, estampado de equipo de 128 × 256 y 256 × 256, puntada de 32 × 64, rostro de 384 px,
dorsal de 216 × 264, parches de 160 px (todas ≤ 512 px).

## 4 · Qué se ha corregido

### Los tres errores más visibles, primero

**M-00 Blandito**
1. **Cara y cabeza.** Lino galleta `#C29460` con trama de tafetán horneada (color + normales); ojos ovalados negros bordados
   con un brillo; sonrisa cosida que nace del nudo de reparación (tres puntadas mostaza en la comisura, cada una con sus dos
   agujeros); costura central de puntadas que da la vuelta de la barbilla a la nuca. Medida: zona «cara» ΔE 35,9 → 21,3;
   zona «costura» (dorso) ΔE 33,7 → 16,9; IoU de cabeza 0,905 → 0,961.
2. **Ropa.** Camiseta del equipo con mangas a rayas y cuello redondo con pespunte, pantalón corto de sarga índigo `#30384D`,
   piernas de lino, botas crema anchas y redondas, brazalete oscuro en la muñeca derecha del personaje, bolsillo del lastre
   miel detrás y a la derecha de la cadera, etiqueta dorsal crema con el número. Fuera: pantalón y botas rojos, cuello en V,
   escudo y número delante.
3. **Proporción de peluche.** Piernas 0,61 → 0,90 de ancho (lámina 0,85), pies 0,76 → 1,11 (lámina 1,08), cuello 0,73 →
   1,29 (lámina 1,23), manoplas con pulgar, brazo de 2,2 con manopla de 0,9 (ficha).

**M-01 Remiendo**
1. **Cuerpo de felpa cacao `#77482D`** (fuera el chaleco amarillo y el pantalón tostado): arnés de cuero con correas cruzadas
   a la espalda, peto rojo con estrella, riñoneras con solapa y botón, pantalón con remiendo verde con «x», puños crema,
   botas de felpa con costura de suela. Medida: ΔE medio 40,5 → 26,0 (frente); zona «peto con estrella» ΔE 62,1 → 33,1.
2. **Cara.** Hocico de borrega crema en volumen con nariz, ojo derecho de fieltro negro con ceja inclinada, parche de
   estrella mostaza cosido sobre el ojo izquierdo del personaje (C-34: es un parche de fieltro, no un botón), dos cruces
   en la frente, orejas de dos piezas con interior claro y ribete, cabeza ancha (2,35 → 3,24; lámina 3,10). Zona «orejas»
   XOR 29 % → 13 %.
3. **Bufanda de punto rojo `#CB393D`** gruesa, en dos vueltas sujetas al cuello, con un cabo con flecos a la derecha del
   personaje; solo la punta lleva muelle. Cuello 1,43 → 2,13 (lámina 2,03); zona «bufanda» ΔE 56,8 → 32,2.

### El resto

- **Hilo rematado y surco**: cada costura es una cinta con un azulejo de una puntada; el hilo sale de un agujero y entra en
  otro, con los dos extremos hundidos y en sombra (color y mapa de normales). La costura principal de la cabeza lleva además
  el surco oscuro y hundido con los dos labios de tela.
- **Relieve horneado**: cada tela (lino, algodón, sarga, lona, felpa, punto, borrega, cuero, fieltro) es un azulejo de color
  más alturas → mapa de normales. Rostro y dorsal van en texturas aparte. En geometría solo queda lo que cambia la silueta.
  En gama baja (`LOW_END`) no hay mapas de normales.
- **Estampado del equipo a su medida**: las UV de las piezas están en studs; rayas de 0,4 con hueco de 0,6 y lunares de 0,4
  en rejilla de 1 stud salen de `Config.Kits` y `Config.Teams`.
- Contorno craneal, hocico, orejas, volumen de cadera, manoplas, anchura del pie y grosor de la bufanda: tablas 3.3 y 3.4.
- Sin tinta gruesa ni tres tonos en estos dos moldes: fuera del partido no llevan contorno; en partido, uno fino (1,035) del
  color del hilo oscuro.

## 5 · Reglas del proyecto que no cambian

- **En partido** (`look.match`): M-00, camiseta, mangas, manoplas y brazalete del equipo; M-01, panel frontal del equipo con
  su estampado (la correa del pecho y el peto solo fuera del partido), manoplas y brazalete del equipo, bufanda granate
  (`matchAcc`). Número dinámico en la etiqueta dorsal. Capturas: `B4D_M00_equipos_despues.png`, `B4D_M01_equipos_despues.png`.
  La paleta de daltonismo está cableada (`look.colorblind`), pero la vista previa no tiene todavía ese ajuste: no se ha
  podido capturar.
- **ΔE ≥ 20** (`moldes.spec`): todos los colores nuevos de primer nivel cumplen; el M-00 ya no necesita versión neutra.
- **QA-45 en verde**: 18 moldes, articulaciones idénticas, M-00 ancho 2,41 y M-01 3,40 (en el límite de 3,4, recortado por
  los muelles), cola 0,69, sin salientes de cabeza.
- **Cuerpo común**: no se tocan `m.j.*`, `m.mats.*` ni las mallas del cuerpo común; se ocultan y encima se cosen las piezas
  del peluche. Los otros 16 moldes no cambian de cuerpo. C-33 (pantalón y botas del catálogo) sigue mandando.
- Avisos no bloqueantes de QA-45: las reacciones del M-01 (y de VR-01, que lo hereda) cambian menos del 5 % de los píxeles
  del lienzo (1,1 %–3,1 %): con un ojo tapado por el parche solo cambian un ojo, la ceja y la boca. Es un aviso nuevo.

## 6 · La cara a tamaño real

Alto de la cabeza en píxeles de pantalla (proyección de coronilla y barbilla):

| Dónde | 1280 × 720 | 390 × 844 |
|---|---|---|
| Vestidor · escaparate | 66,9 px | 56,7 px |
| Vestidor · tarjeta | 29,3 px | 24,6 px |
| Partido (cancha Amplio) · tu jugador | 38,5 px | 28,5 px |
| Partido · los demás jugadores a la vista | mínimo 4,9 px · mediana 7,4–8,6 px | mínimo 3,5 px · mediana 6,3–7,2 px |

Tu jugador se ve **de espaldas** con la cámara de juego: lo que se lee es la costura y el dorsal. Para juzgar la cara se
planta a su lado una figura igual, en versión de partido, mirando a la cámara. Lectura a ojo de los recortes
(`B4D_M00_cara_recortes_despues.png`, `B4D_M01_cara_recortes_despues.png`; los de partido, ampliados ×4 sin suavizar):

| Rasgo | Escaparate (57–67 px) | Tarjeta (25–29 px) | Partido de frente (38,6 px) | Partido de frente (28,5 px) |
|---|---|---|---|---|
| M-00 ojos | sí | sí | sí | sí |
| M-00 sonrisa | sí | apenas | sí | apenas |
| M-00 nudo de reparación | marca mostaza; no se cuentan las tres puntadas | no | no | no |
| M-00 costura | sí | sí | sí | sí |
| M-01 ojo con ceja | sí | mancha oscura | mancha oscura | mancha oscura |
| M-01 parche de estrella | sí | sí | sí | sí |
| M-01 hocico y nariz | sí | sí | sí | sí |
| M-01 boca | sí | no | no | no |
| M-01 cruces de la frente | sí | no | dos motas | no |

**Ajuste hecho**: en partido el rostro se dibuja con trazo 1,6 veces más grueso (sonrisa de 0,040 a 0,064 studs: de 0,7 a
1,2 px con la cabeza a 38,6 px). Antes del ajuste la sonrisa del M-00 apenas se intuía a 28,5 px. El nudo y la boca del oso no
se distinguen a distancia de partido ni con el trazo grueso; a los 4–9 px de los demás jugadores no se distingue ningún
rasgo de la cara (solo color de cabeza, estampado y manoplas).

## 7 · Diferencias visibles que quedan

**De proporción (rig común, no tocable en este encargo)**
- Con la cabeza alineada, el cuerpo de la maqueta es más largo: barbilla → suelo 4,24 studs frente a 3,14 (M-00) y 4,55
  frente a 4,12 (M-01). Por eso el IoU de cuerpo del M-00 es 0,526.
- Los hombros del rig están a ±1,35 del eje: envergadura +1,65 (M-00) y +1,70 (M-01) sobre la lámina, y la banda de hombros
  del M-00 sale −0,54 (en la lámina la manga nace pegada al cuello).

**M-00**
- IoU total por debajo de la línea base en las tres vistas (tabla 3.1).
- Rayas blancas (regla del equipo) y dos en el torso; la lámina las pinta crema y son tres.
- Torso +0,39 y manoplas +0,18 más anchos que la lámina; cadera +0,21.
- Etiqueta dorsal de 0,9 × 1,1 (`Molds.BackLabel`); en la lámina mide en torno a la mitad.
- Bolsillo del lastre: detrás y a la derecha (57° desde la espalda). De frente asoma menos que en la lámina y de espaldas
  queda más al borde; las tres zonas «bolsillo del lastre» siguen en rojo.
- Brazalete: zona en rojo en frente y dorso porque el brazo de la maqueta cae más abajo y más abierto.
- De perfil los ojos quedan en el borde de la silueta; el «perfil» de la lámina los enseña más centrados.
- El nudo de reparación solo se lee como tal de cerca.

**M-01**
- La bufanda no vuela hacia un lado como en la lámina: el cabo cuelga corto para caber en los 3,4 de ancho (zona «bufanda»
  XOR 12 %–25 % según la vista).
- Brazos más largos que los de la lámina (ficha: 2,2); manoplas +0,25.
- Cadera de perfil 2,45 frente a 1,91: la cola de bola (dato del proyecto) y el pantalón abultan más por detrás; la lámina
  no enseña cola.
- Orejas simplificadas (disco de felpa, interior claro y ribete): no son dos medias lunas cosidas con grosor.
- Las correas del arnés contrastan poco con la felpa; las riñoneras son cajas redondeadas; el peto es plano.
- Etiqueta dorsal crema y grande; la de la lámina es más pequeña y tostada.
- La felpa no tiene pelo: es un azulejo de punto con relieve de normales.

**Comunes**
- Sombreado difuso sin pelusa ni luz que atraviese la tela; siluetas facetadas a 10–12 segmentos (botas, manoplas).
- En el Vestidor y en las tarjetas las luces de color del escaparate (cian y rosa) tiñen la tela, y el contorno de «alta
  legibilidad» dibuja un halo de caja roja detrás de la cabeza redonda. Los dos están en `05e_cosmetics.js`, fuera de este
  encargo.
- VR-01 y CJ-01…03 heredan cabeza de tela, costura y rostro cosido, pero conservan el cuerpo anterior con tinta: mezcla de
  estilos hasta su lote (`B4D_otros_despues.png`).

## 8 · Qué comprobar contra el .blend / GLB cuando llegue

1. Diámetro real de la cabeza y cuánto la tapa el cuello de la camiseta o la bufanda (aquí 0,2 y 0,3 studs, leídos de la lámina).
2. Posición de la articulación del hombro (en las vistas del GLB, a unos ±1,0 del eje; en el rig, ±1,35) y largo del brazo.
3. Forma de la cabeza del oso: esférica de 2,1 con orejas pequeñas en el GLB; ancha (3,1) en la lámina B.
4. Lado del parche de estrella: las vistas del GLB lo ponen sobre el ojo **derecho** del personaje; C-34 y las láminas A y B,
   sobre el izquierdo.
5. Lado del bolsillo del lastre (el GLB lo enseña detrás y a la izquierda) y muñeca del brazalete.
6. Cuerpo del oso en el GLB: lleva pantalón índigo, brazalete y bolsillo del cuerpo base; confirmar si es marcador o diseño.
7. Los siete marcadores (cabeza 6,0; rostro 4,95; cuello 3,9; espalda 2,9; muñeca 2,35; cintura 1,9) frente a las
   articulaciones del rig (cuello a 3,75; muñeca de la maqueta a 2,15).
8. Triángulos y UV reales, paso del estampado en la UV, rugosidades (0,90 / 0,88 / 0,83 / 0,72) y tamaño de la etiqueta dorsal.

## 9 · Datos, efectos sobre otros y pendientes

- `Config.Molds.List.M00` y `.M01`: colores de la Biblia y campos nuevos (`body`, `cloth`, `plush`, `rough`, `thread`,
  `threadDark`, `cuff`, `pocket`, `braceletSide`, `earCut`, `earTrim`, `headScale`, `eyePatch`, `starPatch`, `patchBack`,
  `brow`, `marks`, `strap`, `pouch`, `patch`). Los nombres `cuff`, `pocket`, `strap`, `starPatch` y `patch` son los que ya lee
  `MoldKit.luau` en Roblox, que por tanto ahora recibe estos colores en vez de sus valores por defecto. `ears` sigue siendo
  `"redondas"` para no dejar al oso sin orejas en Roblox.
- `M01.jacket` pasa a ser del color de la felpa: VR-01 lo hereda y su torso y mangas dejan de ser amarillos.
- `tests/specs/moldes.spec.luau`: la prueba que fijaba `#D9B98A` ahora comprueba la regla contra `M.List.M00.fur` y fija el
  lino `#C29460`.
- `05g_figuras.js`: una línea para que sombreros y gafas del catálogo sigan a la cabeza ancha (`headScale`).
- Pendiente de otros carriles: actualizar las fichas M-00, M-01 y VR-01 (ojos, colores, C-34); decidir el halo de «alta
  legibilidad» y las luces de color del escaparate para los moldes de tela.

## 10 · Cómo repetir las medidas

```bash
python3 scripts/build_preview.py
export NODE_PATH=$(npm root -g) THREE_JS=/ruta/three.min.js
node tools/arte/comparar_biblia.js --tag=despues --equipos --cara --otros=VR01,CJ01,CJ02,CJ03
HTML=/ruta/a/la/version/anterior.html node tools/arte/comparar_biblia.js --tag=antes --equipos
```

Salida: `docs/personajes/informes/B4D_medidas_<tag>.json` y `docs/personajes/informes/img/B4D_<ID>_[glb_]<vista>_<tag>.png`,
`B4D_<ID>_equipos_<tag>.png`, `B4D_<ID>_cara_*_<tag>.png` y `B4D_otros_<tag>.png`.
