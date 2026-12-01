#!/usr/bin/env python3
"""[P24 · Biblia 4D] Recorta de las láminas B (docs/arte/biblia4d) las vistas frontal, perfil y dorso de cada personaje,
separa la figura del fondo y localiza la cabeza (coronilla, barbilla y eje). Lo usa tools/arte/comparar_biblia.js.

Uso:  python3 -I tools/arte/biblia4d_recortes.py <carpeta de trabajo> [M00,M01]
Escribe por juego de referencia (B = lámina B, glb = vistas del GLB) y vista:  ref_<id>_<juego>_<vista>.png (recorte),
…_mask.png (silueta, blanco = figura) y ref.json.

Método (sin retoques a mano salvo las cajas de recorte y las marcas de biblia4d_vistas.json):
 · Fondo: mediana del marco del recorte (8 px). Un píxel es FIGURA si su cromaticidad (r, g, b)/(r+g+b) se aparta del
   fondo más de CROMA, o si es más claro que el fondo en más de CLARO niveles, o si es muy oscuro y no neutro. La sombra
   de contacto conserva la cromaticidad del fondo y solo es más oscura: queda como fondo.
 · Se rellena desde el marco (el fondo es lo que se alcanza desde fuera): ojos, número y brazalete quedan dentro.
 · Se queda la mayor mancha conexa y se limpia con una apertura de 1 px (hilos sueltos del borde, ruido del JPEG).
 · Cabeza: eje = punto medio de la silueta al 40 % de la altura craneal; coronilla = primer píxel de figura sobre el
   eje; barbilla = primera fila, bajando por el eje, en la que manda el ROJO del cuello (camiseta del Blandito, bufanda
   del oso). Se itera dos veces. Es la altura craneal VISIBLE: de la coronilla a donde la prenda del cuello tapa la cabeza.
Limitaciones: la lámina es un render conceptual con perspectiva, sombra y pelusa; el borde tiene ±2 px de incertidumbre.
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = pathlib.Path(__file__).resolve().parent.parent.parent
LAMINAS = RAIZ / "docs" / "arte" / "biblia4d"
CROMA = 0.030  # distancia de cromaticidad al fondo a partir de la cual es figura
CLARO = 14  # niveles por encima del fondo (la sombra nunca aclara)
OSCURO = 70  # por debajo de este nivel y con algo de color: hilo oscuro, brazalete, cuero
BANDA = 0.05  # semiancho de la banda del eje, en fracción de la altura craneal


def croma(a):
    s = a.sum(axis=2, keepdims=True).clip(1)
    return a / s


def segmentar(rgb):
    """Devuelve la silueta (bool) de un recorte RGB."""
    a = np.asarray(rgb).astype(np.float64)
    h, w, _ = a.shape
    marco = np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)])
    fondo = np.median(marco, axis=0)
    lum = a @ np.array([0.2126, 0.7152, 0.0722])
    lf = float(fondo @ np.array([0.2126, 0.7152, 0.0722]))
    dc = np.sqrt(((croma(a) - croma(fondo.reshape(1, 1, 3))) ** 2).sum(axis=2))
    sat = (a.max(axis=2) - a.min(axis=2)) / a.max(axis=2).clip(1)
    satf = float((fondo.max() - fondo.min()) / max(1.0, fondo.max()))
    fig = (dc > CROMA) | (lum > lf + CLARO) | ((lum < OSCURO) & (sat > satf + 0.10))
    # Relleno desde el marco: lo que se alcanza desde fuera sin cruzar figura es fondo.
    im = Image.fromarray((fig * 255).astype(np.uint8)).convert("L")
    pad = Image.new("L", (w + 2, h + 2), 0)
    pad.paste(im, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    lleno = np.asarray(pad)[1:-1, 1:-1] != 128
    # Apertura de 1 px y mayor mancha conexa.
    m = Image.fromarray((lleno * 255).astype(np.uint8))
    m = m.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    return mayor_mancha(np.asarray(m) > 127), fondo


def mayor_mancha(mask):
    """Mayor componente conexa (4 vecinos) con rellenos sucesivos de Pillow."""
    h, w = mask.shape
    im = Image.fromarray((mask * 255).astype(np.uint8)).convert("L")
    mejor, n_mejor, etiqueta = None, 0, 1
    arr = np.asarray(im).copy()
    while True:
        ys, xs = np.nonzero(arr == 255)
        if len(ys) == 0 or etiqueta > 200:
            break
        im = Image.fromarray(arr)
        ImageDraw.floodfill(im, (int(xs[0]), int(ys[0])), etiqueta)
        arr = np.asarray(im).copy()
        n = int((arr == etiqueta).sum())
        if n > n_mejor:
            mejor, n_mejor = etiqueta, n
        etiqueta += 1
    return arr == mejor if mejor else mask


def es_rojo(a):
    r, g, b = a[..., 0].astype(float), a[..., 1].astype(float), a[..., 2].astype(float)
    # Rojo de la prenda del cuello, también en la sombra de la barbilla (rojo oscuro): la felpa cacao y el lino en sombra
    # no pasan de R ≈ 2,2·G.
    return (r >= 28) & (r > 2.6 * g.clip(6)) & (r > 2.6 * b.clip(6))


def tramo_central(fila, x):
    """Extremos del tramo de figura que contiene x (o el más cercano)."""
    xs = np.nonzero(fila)[0]
    if len(xs) == 0:
        return None
    cortes = np.nonzero(np.diff(xs) > 1)[0]
    ini = np.concatenate([[xs[0]], xs[cortes + 1]])
    fin = np.concatenate([xs[cortes], [xs[-1]]])
    k = int(np.argmin(np.where((ini <= x) & (fin >= x), 0, np.minimum(abs(ini - x), abs(fin - x)))))
    return int(ini[k]), int(fin[k])


def cabeza(rgb, mask, marcas):
    """Coronilla, barbilla y eje de la cabeza en píxeles del recorte."""
    a = np.asarray(rgb)
    h, w = mask.shape
    ys, xs = np.nonzero(mask)
    arriba = int(ys.min())
    eje = float(marcas.get("eje", xs[ys < arriba + (ys.max() - arriba) * 0.25].mean()))
    cor, bar = arriba, arriba + int((ys.max() - arriba) * 0.38)
    rojo = es_rojo(a) & mask
    for _ in range(3):
        alto = max(8, bar - cor)
        b = max(2, int(round(alto * BANDA)))
        x0, x1 = int(round(eje - b)), int(round(eje + b)) + 1
        col = mask[:, x0:x1].any(axis=1)
        cor = int(marcas.get("coronilla", np.nonzero(col)[0][0]))
        # Barbilla: primera fila (3 seguidas) con mayoría de rojo en la banda, por debajo del 55 % de la cabeza estimada.
        frac = rojo[:, x0:x1].mean(axis=1)
        y = cor + int(alto * 0.55)
        bar_n = None
        while y < h - 3:
            if frac[y] > 0.6 and frac[y + 1] > 0.6 and frac[y + 2] > 0.6:
                bar_n = y
                break
            y += 1
        bar = int(marcas.get("barbilla", bar_n if bar_n is not None else bar))
        if "eje" not in marcas:
            t = tramo_central(mask[cor + int((bar - cor) * 0.40)], eje)
            if t:
                eje = (t[0] + t[1]) / 2
    return {"coronilla": cor, "barbilla": bar, "eje": round(eje, 1), "pies": int(ys.max())}


def main():
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    cfg = json.loads((pathlib.Path(__file__).parent / "biblia4d_vistas.json").read_text(encoding="utf-8"))
    quiero = sys.argv[2].split(",") if len(sys.argv) > 2 else list(cfg["personajes"])
    res = {}
    for pid in quiero:
        P = cfg["personajes"][pid]
        res[pid] = {}
        for juego, J in P["refs"].items():
            res[pid][juego] = {}
            for vista, V in J["vistas"].items():
                lam = Image.open(LAMINAS / V.get("lamina", J.get("lamina"))).convert("RGB")
                rec = lam.crop(tuple(V["caja"]))
                mask, fondo = segmentar(rec)
                marcas = {k: V[k] for k in ("coronilla", "barbilla", "eje") if k in V}
                L = cabeza(rec, mask, marcas)
                L.update({"w": rec.width, "h": rec.height, "fondo": [int(v) for v in fondo], "area": int(mask.sum()), "manual": sorted(marcas)})
                rec.save(out / f"ref_{pid}_{juego}_{vista}.png")
                Image.fromarray((mask * 255).astype(np.uint8)).save(out / f"ref_{pid}_{juego}_{vista}_mask.png")
                res[pid][juego][vista] = L
                print(pid, juego, vista, L)
    (out / "ref.json").write_text(json.dumps(res, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
