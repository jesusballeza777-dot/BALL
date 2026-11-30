#!/usr/bin/env python3
"""QA-50 · Contraste del balón (prompt 24 §6.11 y §8).

Pinta cada balón de diseño de tools/arte/balones.json con la MISMA pintura que preview/src/05k_balones.js
(lienzo equirectangular de 1.024 × 512), calcula su luminancia relativa media (WCAG 2.x, ponderada por el área
de la esfera) y su contraste contra el suelo de los cuatro campos. Pasa si es ≥ 3:1; si no, el diseño debe llevar
contorno oscuro y entonces se mide el contorno contra el campo.

Uso:
  python3 tools/arte/contraste.py                 # mide, comprueba el bloque de datos del JS y sale con 1 si falla
  python3 tools/arte/contraste.py --escribir-js   # copia balones.json al bloque de 05k_balones.js
  python3 tools/arte/contraste.py --informe       # escribe docs/personajes/informes/QA-50_contraste_balones.md
  python3 tools/arte/contraste.py --paridad       # compara píxel a píxel con la pintura JS (necesita node)
  python3 tools/arte/contraste.py --png DIR       # guarda las texturas y una vista de frente de cada balón

Requiere Python 3, Pillow y numpy.
"""
import argparse
import datetime
import json
import math
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

RAIZ = pathlib.Path(__file__).resolve().parents[2]
DATOS = RAIZ / 'tools' / 'arte' / 'balones.json'
JS = RAIZ / 'preview' / 'src' / '05k_balones.js'
INFORME = RAIZ / 'docs' / 'personajes' / 'informes' / 'QA-50_contraste_balones.md'
MARCA_INI, MARCA_FIN = '/* <balones.json>', '/* </balones.json> */'
TAU = 2 * math.pi
DEG = math.pi / 180


def y_lista(xs):
    return xs[0] if len(xs) == 1 else ', '.join(xs[:-1]) + ' y ' + xs[-1]


def num(x, d=None):
    """Número con coma decimal (textos en español)."""
    t = f'{x:.{d}f}' if d is not None else f'{x:g}'
    return t.replace('.', ',')


# ─── Color y luminancia (WCAG 2.x) ────────────────────────────────────────────
def hexrgb(h):
    n = int(h[1:], 16)
    return np.array([(n >> 16) & 255, (n >> 8) & 255, n & 255], dtype=float)


def lineal(c):
    c = np.asarray(c, dtype=float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def luminancia(rgb):
    lin = lineal(rgb)
    return lin[..., 0] * 0.2126 + lin[..., 1] * 0.7152 + lin[..., 2] * 0.0722


def contraste(l1, l2):
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


# ─── Pintura (espejo vectorizado de preview/src/05k_balones.js) ───────────────
def fract(x):
    return x - np.floor(x)


def tri(x):
    return 1 - np.abs(2 * fract(x) - 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def frame(lon_deg, lat_deg, giro_deg, R, reach):
    lo, la, g = lon_deg * DEG, lat_deg * DEG, giro_deg * DEG
    c = np.array([math.cos(la) * math.cos(lo), math.sin(la), math.cos(la) * math.sin(lo)])
    e = np.array([-math.sin(lo), 0.0, math.cos(lo)])
    n = np.array([-math.sin(la) * math.cos(lo), math.cos(la), -math.sin(la) * math.sin(lo)])
    cg, sg = math.cos(g), math.sin(g)
    return {'c': c, 'e': e * cg + n * sg, 'n': n * cg - e * sg, 'R': R, 'cosMax': math.cos(min(math.pi / 2 - 0.05, reach / R))}


def star_pts(n, ro, ri):
    return [((ro if k % 2 == 0 else ri) * math.cos(math.pi / 2 + k * math.pi / n), (ro if k % 2 == 0 else ri) * math.sin(math.pi / 2 + k * math.pi / n)) for k in range(2 * n)]


class Lienzo:
    def __init__(self, D, A, W, H):
        self.D, self.A, self.W, self.H = D, A, W, H
        self.T = A['relieve']
        self.R = A['radioStuds']
        j, i = np.mgrid[0:H, 0:W]
        self.i, self.j = i, j
        self.lat = math.pi / 2 - (j + 0.5) / H * math.pi
        self.lon = (i + 0.5) / W * TAU
        cl = np.cos(self.lat)
        self.p = (cl * np.cos(self.lon), np.sin(self.lat), cl * np.sin(self.lon))
        self.c = np.zeros((H, W, 3))
        self.K = {k: hexrgb(v) for k, v in D['colores'].items()}
        self.hash = fract(np.sin(i * 12.9898 + j * 78.233) * 43758.5453)

    def F(self, f):
        return np.broadcast_to(np.asarray(f, dtype=float), (self.H, self.W))

    def put(self, m, val):
        self.c[m] = val[m]

    def set(self, m, col, f=1.0):
        self.put(m, col[None, None, :] * self.F(f)[..., None])

    def mix(self, m, a, b, t, f=1.0):
        self.put(m, (a[None, None, :] + (b - a)[None, None, :] * self.F(t)[..., None]) * self.F(f)[..., None])

    def mul(self, m, f):
        self.c[m] *= self.F(f)[m][:, None]

    def stitch(self, dist, insets, along):
        half = self.A['hiloGrosorStuds'] / 2
        st = np.zeros((self.H, self.W))
        dash = fract(along / self.A['puntadaStuds'] / 2) < 0.5
        for ins in insets:
            e = np.abs(dist - ins)
            m = (e < half) & dash & (st == 0)
            st[m] = (1 - self.T['hilo'] * (e / half) ** 2)[m]
        return st

    def local(self, Fr):
        p = self.p
        d = p[0] * Fr['c'][0] + p[1] * Fr['c'][1] + p[2] * Fr['c'][2]
        m = d >= Fr['cosMax']
        dd = np.where(m, d, 1.0)
        X = (p[0] * Fr['e'][0] + p[1] * Fr['e'][1] + p[2] * Fr['e'][2]) / dd * Fr['R']
        Y = (p[0] * Fr['n'][0] + p[1] * Fr['n'][1] + p[2] * Fr['n'][2]) / dd * Fr['R']
        return m, X, Y

    @staticmethod
    def polyline(X, Y, pts, closed):
        best = np.full(X.shape, np.inf)
        along = np.zeros(X.shape)
        inside = np.zeros(X.shape, dtype=bool)
        acc = 0.0
        m_ = len(pts) if closed else len(pts) - 1
        with np.errstate(divide='ignore', invalid='ignore'):
            for k in range(m_):
                a, b = pts[k], pts[(k + 1) % len(pts)]
                dx, dy = b[0] - a[0], b[1] - a[1]
                L2 = dx * dx + dy * dy
                L = math.sqrt(L2)
                t = np.clip(((X - a[0]) * dx + (Y - a[1]) * dy) / L2, 0, 1)
                qx, qy = a[0] + dx * t - X, a[1] + dy * t - Y
                d2 = qx * qx + qy * qy
                m = d2 < best
                best = np.where(m, d2, best)
                along = np.where(m, acc + t * L, along)
                acc += L
                if closed:
                    cross = ((a[1] > Y) != (b[1] > Y)) & (X < a[0] + (Y - a[1]) * dx / dy)
                    inside ^= cross
        d = np.sqrt(best)
        return np.where(inside, -d, d), along

    def gore(self, N):
        gw = TAU / N
        k = np.minimum(N - 1, np.floor(self.lon / gw)).astype(int)
        dl = self.lon - (k + 0.5) * gw
        cl = np.cos(self.lat)
        return k, dl * cl * self.R, (gw / 2 - np.abs(dl)) * cl * self.R, self.lat * self.R

    @staticmethod
    def puff(edge, P):
        return 1 - P[0] * (1 - np.minimum(1, edge / P[1])) ** 2

    def cap(self, col, f):
        """Devuelve (máscara, color) del casquete del polo; se aplica al final (en JS corta la pintura)."""
        A, R = self.A, self.R
        dist = (math.pi / 2 - np.abs(self.lat)) * R
        capR = A['casqueteGrados'] * DEG * R
        sub = Lienzo.__new__(Lienzo)
        sub.__dict__.update(self.__dict__)
        sub.c = np.zeros_like(self.c)
        m = np.ones((self.H, self.W), dtype=bool)
        sub.set(m, col, f)
        sub.mul(dist > capR - A['casqueteSurco'], self.T['sombraFuerte'])
        st = sub.stitch(capR - dist, [A['casquetePespunte']], self.lon * dist)
        sub.set(st > 0, hexrgb(A['casqueteHilo']), st)
        return dist < capR, sub.c

    def lona(self):
        par = (((self.i >> 1) + (self.j >> 1)) & 1) == 1
        L = self.T['lona']
        return np.where(par, 1 + L, 1 - L) + L * (self.hash - 0.5)

    def grano(self, a):
        return 1 + a * (self.hash - 0.5)

    def velvet(self):
        T = self.T['terciopelo']
        return 1 + T[0] * np.sin(self.lon * 5 + np.sin(self.lat * 4) * 1.5) * np.sin(self.lat * 6 + self.lon * 2) + T[1] * (self.hash - 0.5)


def pinta_BL01(L):
    D, A, K, T, f = L.D, L.A, L.K, L.T, L.D['forma']
    E = f['estrella']
    w = L.lona()
    cap_m, cap_c = L.cap(K['casquete'], w)
    gk, gx, gedge, galong = L.gore(f['gajos'])
    L.put(gk % 2 == 0, np.broadcast_to(K['rojo'], L.c.shape) * (w * L.puff(gedge, T['acolchado']))[..., None])
    L.put(gk % 2 == 1, np.broadcast_to(K['crudo'], L.c.shape) * (w * L.puff(gedge, T['acolchado']))[..., None])
    L.set(gedge < f['vivo'], K['rojo'], w * 0.9)
    L.set(gedge < f['surco'], K['rojoOscuro'])
    st = L.stitch(gedge, f['pespunte'], galong)
    L.set(st > 0, K['hilo'], st)
    Fr = frame((E['gajo'] + 0.5) * 360 / f['gajos'], 0, E['giro'], L.R, E['radio'] + 0.4)
    m, X, Y = L.local(Fr)
    d, t = L.polyline(X, Y, star_pts(E['puntas'], E['radio'], E['radio'] * E['interior']), True)
    ins = m & (d < 0)
    L.set(ins, K['estrella'], L.grano(T['fieltro']) * (0.82 + 0.18 * np.clip(-d / 0.35, 0, 1)))
    st = L.stitch(-d, E['pespunte'], t)
    L.set(ins & (st > 0), K['hilo'], st)
    L.mul(m & (d >= 0) & (d < E['sombra']), T['sombraSuave'])
    L.put(cap_m, cap_c)


def pinta_BL02(L):
    D, A, K, T, f = L.D, L.A, L.K, L.T, L.D['forma']
    E = f['estrella']
    lon0 = (E['gajo'] + 0.5) * 360 / f['gajos']
    cap_m, cap_c = L.cap(K['casquete'], L.grano(T['nailon']))
    gk, gx, gedge, galong = L.gore(f['gajos'])
    navy = gk % 2 == 1
    pf = L.puff(gedge, T['acolchadoNailon'])
    base = np.where(navy[..., None], K['marino'], K['azul'])
    L.c = base * (L.grano(T['nailon']) * pf)[..., None]
    grid = max(2, round(f['ripstop'] * A['texturaAncho'] / (TAU * L.R)))
    gm = (L.i % grid == 0) | (L.j % grid == 0)
    rej = np.where(navy[..., None], K['rejillaMarino'], K['rejilla'])
    L.put(gm, (base + (rej - base) * 0.6) * pf[..., None])
    L.set(gedge < f['surco'], K['costura'])
    st = L.stitch(gedge, f['pespunte'], galong)
    L.set(st > 0, K['costura'], st)
    g = f['cordon'] / 2
    for b in f['rayos']:
        Fr = frame(lon0 + b['lon'], b['lat'], b['giro'], L.R, 2.2 * b['escala'] + f['cordon'])
        m, X, Y = L.local(Fr)
        d, t = L.polyline(X, Y, [(q[0] * b['escala'], q[1] * b['escala']) for q in f['rayo']], False)
        L.mix(m & (d < g), K['cordon'], K['cordonSombra'], 0.7 * (d / g) ** 2, 0.8 + 0.3 * tri(t / f['trenza'] + (d / g) * 0.6))
        L.mul(m & (d >= g) & (d < g + f['sombra']), T['sombraFuerte'])
    ri = E['radio'] - E['redondeo']
    m, X, Y = L.local(frame(lon0, 0, E['giro'], L.R, E['radio'] + 0.4))
    d, t = L.polyline(X, Y, star_pts(E['puntas'], ri, ri * E['interior']), True)
    sd = d - E['redondeo']
    ins = m & (sd < 0)
    L.set(ins, K['fieltro'], L.grano(T['fieltro']) * (0.85 + 0.15 * np.clip(-sd / 0.4, 0, 1)))
    st = L.stitch(-sd, E['pespunte'], t)
    L.set(ins & (st > 0), K['hilo'], st)
    L.mul(m & (sd >= 0) & (sd < E['sombra']), T['sombraFuerte'])
    L.put(cap_m, cap_c)


def pinta_BL03(L):
    D, A, K, T, f = L.D, L.A, L.K, L.T, L.D['forma']
    R, sc, E = L.R, f['escamas'], f['estrella']
    v = L.velvet()
    L.c = K['granate'][None, None, :] * v[..., None]
    sw = TAU * R / round(TAU * R / sc['ancho'])
    U, V = L.lon * R, L.lat * R
    row = np.floor(V / sc['alto'])
    off = np.mod(row, 2) * (sw / 2)
    cx = np.floor((U + off) / sw)
    lx = U + off - (cx + 0.5) * sw
    ly = V - row * sc['alto']
    r = np.hypot(lx, ly)
    rr = sw / 2
    L.mix(r < rr, K['granate'], K['granateClaro'], 0.45 * (r / rr), v)
    L.set((r < rr) & (rr - r < sc['grosor']), K['escama'], 0.85 + 0.15 * np.sin(np.arctan2(ly, lx) * 40))
    p = L.p
    for b in f['bandas']:
        n = np.array(b['normal'], dtype=float)
        n /= np.linalg.norm(n)
        tt = np.array([0.0, 1.0, 0.0]) if abs(n[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
        b1 = np.cross(n, tt)
        b1 /= np.linalg.norm(b1)
        b2 = np.cross(n, b1)
        half = b['ancho'] / 2
        dn = p[0] * n[0] + p[1] * n[1] + p[2] * n[2]
        dist = np.arcsin(np.clip(np.abs(dn), 0, 1)) * R
        inb = dist < half
        L.set(inb, hexrgb(b['color']), v * (1 - 0.28 * (dist / half) ** 2))
        along = np.arctan2(p[0] * b2[0] + p[1] * b2[1] + p[2] * b2[2], p[0] * b1[0] + p[1] * b1[1] + p[2] * b1[2]) * R
        st = L.stitch(half - dist, [f['bandaPespunte']], along)
        L.set(inb & (st > 0), K['hiloBanda'], st)
        L.mul(~inb & (dist < half + f['sombra']), T['sombraFuerte'])
    m, X, Y = L.local(frame(E['lon'], E['lat'], E['giro'], R, E['radio'] * 1.1 + 0.2))
    q = (np.sqrt(np.abs(X)) + np.sqrt(np.abs(Y))) / math.sqrt(E['radio'])
    satin = 0.9 + 0.1 * np.sin(np.arctan2(Y, X) * 48)
    L.set(m & (q < 1) & (q > E['contorno']), K['estrellaContorno'], satin)
    L.mix(m & (q <= E['contorno']), K['estrellaCentro'], K['estrellaBorde'], smooth(0.25, E['contorno'], q), satin)
    L.mul(m & (q >= 1) & (q < 1.06), T['sombraSuave'])


def pinta_BL04(L):
    D, A, K, T, f = L.D, L.A, L.K, L.T, L.D['forma']
    E = f['estrella']
    rib_px = f['panaPaso'] * A['texturaAncho'] / (TAU * L.R)
    rib = 0.5 + 0.5 * np.sin(((L.i + L.j) * math.sqrt(0.5) / rib_px) * TAU)
    cap_m, cap_c = L.cap(K['casquete'], 0.85 + 0.15 * rib)
    gk, gx, gedge, galong = L.gore(f['gajos'])
    dm = f['damasco']
    row = np.floor(galong / dm['alto'])
    ly = galong - (row + 0.5) * dm['alto']
    ly = np.where(np.mod(row, 2) == 1, -ly, ly)
    lx = np.abs(gx)
    leaf = np.zeros(lx.shape, dtype=bool)
    for h in dm['hojas']:
        c, s = math.cos(h['giro'] * DEG), math.sin(h['giro'] * DEG)
        dx, dy = lx - h['x'], ly - h['y']
        u, w = dx * c + dy * s, -dx * s + dy * c
        bw = h['ancho'] * (0.7 + 0.3 * np.abs(np.sin(u * dm['dientes'])))
        leaf |= (u / h['largo']) ** 2 + (w / bw) ** 2 < 1
    for v in dm['volutas']:
        dx, dy = lx - v['x'], ly - v['y']
        ang = np.arctan2(dy, dx) / DEG
        leaf |= (np.abs(np.hypot(dx, dy) - v['r']) < v['grosor'] / 2) & (ang >= v['desde']) & (ang <= v['hasta'])
    for v in dm['bayas']:
        leaf |= np.hypot(lx - v['x'], ly - v['y']) < v['r']
    dam = gk % 2 == 0
    pf = L.puff(gedge, T['acolchado'])
    L.set(dam & leaf, K['damascoHoja'], L.grano(T['lana']) * pf)
    L.set(dam & ~leaf, K['damascoFondo'], L.grano(T['lana']) * pf)
    L.mix(~dam, K['panaSurco'], K['pana'], 0.35 + 0.65 * rib, pf)
    g = f['cordon'] / 2
    L.mix(gedge < g, K['cordonSombra'], K['cordon'], 0.4 + 0.6 * tri((galong + gedge * 1.5) / f['torsion']))
    L.mul((gedge >= g) & (gedge < g + f['sombra']), T['sombraSuave'])
    m, X, Y = L.local(frame((E['gajo'] + 0.5) * 360 / f['gajos'], 0, E['giro'], L.R, E['radio'] + 0.4))
    d, t = L.polyline(X, Y, star_pts(E['puntas'], E['radio'], E['radio'] * E['interior']), True)
    seg = TAU / E['puntas']
    phi = fract((np.arctan2(Y, X) - math.pi / 2 + seg / 2) / seg) * seg - seg / 2
    raso = m & (d < -E['cordon'])
    L.mix(raso, K['rasoSombra'], K['raso'], np.where(phi < 0, 1.0, 0.55), 0.94 + 0.06 * np.sin(phi * 90))
    L.mix(raso & (np.abs(phi) < 0.04), K['raso'], K['rasoBrillo'], 0.8)
    L.mix(m & (d >= -E['cordon']) & (d < 0), K['cordonSombra'], K['cordon'], 0.4 + 0.6 * tri(t / f['torsion']))
    L.mul(m & (d >= 0) & (d < E['sombra']), T['sombraFuerte'])
    L.put(cap_m, cap_c)


PINTORES = {'BL01': pinta_BL01, 'BL02': pinta_BL02, 'BL03': pinta_BL03, 'BL04': pinta_BL04}


def pinta(datos, did, W=None, H=None):
    A = datos['arte']
    L = Lienzo(datos['disenos'][did], A, W or A['texturaAncho'], H or A['texturaAlto'])
    PINTORES[did](L)
    return np.clip(np.round(L.c), 0, 255).astype(np.uint8)


def luminancia_media(rgb):
    """Media de la luminancia relativa ponderada por el área de la esfera (cos de la latitud)."""
    H = rgb.shape[0]
    lat = math.pi / 2 - (np.arange(H) + 0.5) / H * math.pi
    peso = np.cos(lat)[:, None] * np.ones(rgb.shape[:2])
    return float((luminancia(rgb) * peso).sum() / peso.sum())


# ─── Medida QA-50 ─────────────────────────────────────────────────────────────
def medir(datos):
    q = datos['qa50']
    umbral = q['umbral']
    l_cont = float(luminancia(hexrgb(datos['arte']['contornoColor'])))
    filas = []
    for did, D in datos['disenos'].items():
        L = luminancia_media(pinta(datos, did))
        campos = {}
        for campo, cols in q['campos'].items():
            # Peor caso entre los colores del campo (las dos franjas del césped).
            peor = min(((contraste(L, float(luminancia(hexrgb(c)))), c) for c in cols), key=lambda x: x[0])
            cont = min(contraste(l_cont, float(luminancia(hexrgb(c)))) for c in cols)
            campos[campo] = {'balon': peor[0], 'color': peor[1], 'contorno': cont}
        necesita = any(v['balon'] < umbral for v in campos.values())
        if not necesita:
            estado = 'Pasa'
        elif D['contorno'] and all(v['contorno'] >= umbral for v in campos.values()):
            estado = 'Pasa con contorno'
        else:
            estado = 'FALLA'
        filas.append({'id': did, 'D': D, 'L': L, 'campos': campos, 'necesita': necesita, 'estado': estado})
    return filas, l_cont


# ─── Bloque de datos del JS ───────────────────────────────────────────────────
def bloque_js(datos):
    arte = json.dumps(datos['arte'], ensure_ascii=False)
    dis = ',\n'.join(f'\t{k}: ' + json.dumps(v, ensure_ascii=False) for k, v in datos['disenos'].items())
    return (MARCA_INI + ' Generado por tools/arte/contraste.py --escribir-js desde tools/arte/balones.json: no lo edites a mano. */\n'
            f'const BALL_ART = {arte};\nconst BALL_DESIGNS = {{\n{dis},\n}};\n' + MARCA_FIN)


def bloque_actual(src):
    a = src.index(MARCA_INI)
    b = src.index(MARCA_FIN, a) + len(MARCA_FIN)
    return a, b


# ─── Paridad con la pintura JS ────────────────────────────────────────────────
HARNESS = r"""
const fs = require('fs');
const [src, outDir, ids] = [fs.readFileSync(process.argv[2], 'utf8'), process.argv[3], process.argv[4].split(',')];
const fn = new Function('View', 'THREE', 'canvasTex', 'performance', src + '\nreturn ballDesignPixels;');
const px = fn({ prototype: {} }, {}, () => null, { now: () => 0 });
for (const id of ids) fs.writeFileSync(outDir + '/' + id + '.rgba', Buffer.from(px(id).buffer));
"""


def paridad(datos):
    A = datos['arte']
    W, H = A['texturaAncho'], A['texturaAlto']
    with tempfile.TemporaryDirectory() as tmp:
        h = pathlib.Path(tmp) / 'harness.js'
        h.write_text(HARNESS, encoding='utf-8')
        ids = list(datos['disenos'])
        subprocess.run(['node', str(h), str(JS), tmp, ','.join(ids)], check=True)
        res = {}
        for did in ids:
            js = np.frombuffer((pathlib.Path(tmp) / f'{did}.rgba').read_bytes(), dtype=np.uint8).reshape(H, W, 4)[..., :3].astype(int)
            py = pinta(datos, did).astype(int)
            diff = np.abs(js - py).max(axis=2)
            res[did] = {'distintos': float((diff > 2).mean()), 'max': int(diff.max()),
                        'L_js': luminancia_media(js.astype(np.uint8)), 'L_py': luminancia_media(py.astype(np.uint8))}
        return res


# ─── Vistas PNG ───────────────────────────────────────────────────────────────
def vista_frente(tex, lado=384, lon0=0.0):
    """Esfera vista de frente (proyección ortográfica, luz plana) centrada en la longitud lon0 (grados)."""
    H, W = tex.shape[:2]
    y, x = np.mgrid[0:lado, 0:lado]
    u = (x + 0.5) / lado * 2 - 1
    v = 1 - (y + 0.5) / lado * 2
    r2 = u * u + v * v
    dentro = r2 < 1
    z = np.sqrt(np.clip(1 - r2, 0, 1))
    lat = np.arcsin(np.clip(v, -1, 1))
    lon = (np.arctan2(u, z) + lon0 * DEG) % TAU
    ti = np.clip((lon / TAU * W).astype(int), 0, W - 1)
    tj = np.clip(((math.pi / 2 - lat) / math.pi * H).astype(int), 0, H - 1)
    img = np.full((lado, lado, 3), 40, dtype=np.uint8)
    luz = (0.55 + 0.45 * z)[..., None]
    img[dentro] = (tex[tj, ti] * luz)[dentro].astype(np.uint8)
    return img


def guarda_png(datos, carpeta):
    carpeta = pathlib.Path(carpeta)
    carpeta.mkdir(parents=True, exist_ok=True)
    frentes = {'BL01': 90.0, 'BL02': 22.5, 'BL03': 0.0, 'BL04': 22.5}
    for did in datos['disenos']:
        tex = pinta(datos, did)
        Image.fromarray(tex).save(carpeta / f'{did}_textura.png')
        f = frentes.get(did, 0.0)
        vistas = [vista_frente(tex, lon0=f + a) for a in (0, 90, 180)]
        Image.fromarray(np.concatenate(vistas, axis=1)).save(carpeta / f'{did}_vistas.png')
    print('PNG en', carpeta)


# ─── Informe ──────────────────────────────────────────────────────────────────
def informe(datos, filas, l_cont, par):
    q, A = datos['qa50'], datos['arte']
    campos = list(q['campos'])
    umbral, MARGEN = q['umbral'], q['margenAviso']
    lin = [
        '# QA-50 · Contraste del balón',
        '',
        f'Generado por `python3 tools/arte/contraste.py --informe` el {datetime.date.today().isoformat()}. Prompt 24, §6.11 y §8 (QA-50, bloqueante): '
        f'luminancia del balón frente al suelo de los cuatro campos ≥ {num(umbral)}:1; si un diseño no llega, lleva contorno oscuro '
        f'(`{A["contornoColor"]}`, casco invertido al {round((A["contornoEscala"] - 1) * 100)} % sobre el radio) y se mide el contorno contra el campo.',
        '',
        '## Método',
        '',
        f'- Cada diseño se pinta con la misma pintura que la vista previa (`preview/src/05k_balones.js`), con los colores y las medidas de '
        f'`tools/arte/balones.json`: lienzo equirectangular de {A["texturaAncho"]} × {A["texturaAlto"]} px, tela, costuras y apliques.',
        '- Luminancia relativa WCAG 2.x por píxel (sRGB lineal), media ponderada por el área de la esfera (coseno de la latitud).',
        '- Contraste WCAG `(L1 + 0,05) / (L2 + 0,05)` contra el suelo. Base: peor caso de las dos franjas del césped.',
        '- Es una medida de albedo: la luz del estadio multiplica igual al balón y al suelo, así que la razón se conserva salvo en sombras.',
        '',
        '## Suelos medidos',
        '',
        '| Campo | Color | Luminancia |',
        '|---|---|---|',
    ]
    for campo, cols in q['campos'].items():
        for c in cols:
            lin.append(f'| {campo} | `{c}` | {num(float(luminancia(hexrgb(c))), 3)} |')
    lin.append(f'| (contorno) | `{A["contornoColor"]}` | {num(l_cont, 3)} |')
    lin += ['', '## Resultado', '',
            '| Diseño | Nombre | Luminancia media | ' + ' | '.join(campos) + ' | ¿Contorno? | ' + ' | '.join(f'Contorno vs {c}' for c in campos) + ' | QA-50 |',
            '|' + '---|' * (5 + 2 * len(campos))]
    for f in filas:
        celdas = [f"{num(f['campos'][c]['balon'], 2)}:1" + ('' if f['campos'][c]['balon'] >= umbral else ' ✗') for c in campos]
        cont = [f"{num(f['campos'][c]['contorno'], 2)}:1" if f['D']['contorno'] else '—' for c in campos]
        lin.append(f"| {f['D']['id']} | {f['D']['nombre']} | {num(f['L'], 3)} | " + ' | '.join(celdas) + f" | {'Sí' if f['D']['contorno'] else 'No'} | " + ' | '.join(cont) + f" | {f['estado']} |")
    lin += ['', '✗ = por debajo de 3:1 sin contorno.', '']
    falla = [f for f in filas if f['estado'] == 'FALLA']
    lin.append('**Veredicto: ' + ('FALLA** (' + ', '.join(f['D']['id'] for f in falla) + ').' if falla else 'pasa** en los cuatro campos (QA-50 en verde).'))
    lin.append('')
    lin += ['## Lectura', '']
    for f in filas:
        bajos = [c for c in campos if f['campos'][c]['balon'] < umbral]
        if bajos:
            lin.append(f"- **{f['D']['id']} {f['D']['nombre']}**: no llega a {num(umbral)}:1 en {y_lista(bajos)} (tonos medios: su luminancia "
                       f"{num(f['L'], 3)} cae entre el césped y los suelos claros). Lleva contorno; el contorno da ≥ "
                       f"{num(min(f['campos'][c]['contorno'] for c in campos), 2)}:1 en todos.")
        else:
            mini = min(f['campos'][c]['balon'] for c in campos)
            aviso = (f' Margen corto frente a {min(campos, key=lambda c: f["campos"][c]["balon"])} (< {num(MARGEN * 100, 0)} % sobre el umbral): '
                     'si se aclaran sus colores, hay que volver a medir y, si baja de 3:1, ponerle contorno.') if mini < umbral * (1 + MARGEN) else ''
            lin.append(f"- **{f['D']['id']} {f['D']['nombre']}**: oscuro, pasa sin contorno en los cuatro campos (mínimo {num(mini, 2)}:1).{aviso}")
    if par:
        lin += ['', '## Paridad con la vista previa', '',
                'La pintura de Python y la de `05k_balones.js` (ejecutada en node) se comparan píxel a píxel:', '',
                '| Diseño | Píxeles distintos (> 2 niveles) | Diferencia máxima | Luminancia JS | Luminancia Python |', '|---|---|---|---|---|']
        for did, r in par.items():
            lin.append(f"| {datos['disenos'][did]['id']} | {num(r['distintos'] * 100, 3)} % | {r['max']} | {num(r['L_js'], 4)} | {num(r['L_py'], 4)} |")
    lin += ['', '## Valores pendientes de Config', '',
            'Viven en `tools/arte/balones.json` ([PROTO] hasta que el integrador les dé su línea en `Config`): umbral de QA-50 '
            f'({num(umbral)}), color y escala del contorno ({A["contornoColor"]}, {num(A["contornoEscala"])}), puntada ({num(A["puntadaStuds"])} studs), '
            f'grosor del hilo ({num(A["hiloGrosorStuds"])} studs) y brillo de gol y celebración (escala {num(A["brilloEscala"])}, opacidad {num(A["brilloOpacidad"])}, '
            f'{num(A["brilloPulsoHz"])} Hz).', '']
    INFORME.parent.mkdir(parents=True, exist_ok=True)
    INFORME.write_text('\n'.join(lin), encoding='utf-8')
    print('Informe:', INFORME.relative_to(RAIZ))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--escribir-js', action='store_true')
    ap.add_argument('--informe', action='store_true')
    ap.add_argument('--paridad', action='store_true')
    ap.add_argument('--png')
    a = ap.parse_args()
    datos = json.loads(DATOS.read_text(encoding='utf-8'))
    ok = True

    src = JS.read_text(encoding='utf-8')
    i, j = bloque_actual(src)
    nuevo = bloque_js(datos)
    if a.escribir_js:
        if src[i:j] != nuevo:
            JS.write_text(src[:i] + nuevo + src[j:], encoding='utf-8')
            print('Bloque de datos copiado en', JS.relative_to(RAIZ))
    elif src[i:j] != nuevo:
        print('ERROR: el bloque de datos de 05k_balones.js no coincide con balones.json (ejecuta --escribir-js)')
        ok = False

    filas, l_cont = medir(datos)
    campos = list(datos['qa50']['campos'])
    print(f"{'Diseño':8} {'L':>6} " + ' '.join(f'{c:>8}' for c in campos) + '  contorno  QA-50')
    for f in filas:
        print(f"{f['D']['id']:8} {f['L']:6.3f} " + ' '.join(f"{f['campos'][c]['balon']:7.2f}:1"[-8:] for c in campos)
              + f"  {'sí' if f['D']['contorno'] else 'no':8}  {f['estado']}")
        if f['estado'] == 'FALLA':
            ok = False
        elif f['D']['contorno'] and not f['necesita']:
            print(f"  aviso: {f['D']['id']} lleva contorno sin necesitarlo")

    par = None
    if a.paridad:
        par = paridad(datos)
        for did, r in par.items():
            print(f"paridad {did}: {r['distintos'] * 100:.3f} % píxeles distintos, máx {r['max']}, L js {r['L_js']:.4f} / py {r['L_py']:.4f}")
            if r['distintos'] > 0.001 or abs(r['L_js'] - r['L_py']) > 0.001:
                ok = False
    if a.png:
        guarda_png(datos, a.png)
    if a.informe:
        informe(datos, filas, l_cont, par)
    print('QA-50:', 'pasa' if ok else 'FALLA')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
