#!/usr/bin/env python3
"""[U-17] ¿Se confunde la decoración de las sedes con los equipos? (encargo §3: «acentos Tomate y Cielo limitados a la
identificación de equipo»).

Mide la distancia de color CIE76 (ΔE*ab, D65) entre los colores de la piel que quedan junto al juego —los dos retales de
la pared acolchada, ya mezclados con el crudo y con el tope de luminancia que les aplica buildWalls (05_render.js), y las
marcas del suelo— y los colores de la equipación de los dos equipos (base y oscuro, de Config.Teams); el tono claro de cada equipo
(confeti y acentos) se da como referencia. Por debajo de 10 dos colores se confunden de un vistazo; aquí se exige 20.

Uso: python3 tools/arte/colores_sedes.py          (lee preview/data.json y la tabla EST.Sedes de 05m_estadios.js)
Sale con 1 si algún color de la piel queda a menos de 20 de un color de equipación.
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
UMBRAL = 20.0
C = json.load(open(RAIZ / 'preview' / 'data.json', encoding='utf-8'))['config']
SRC = (RAIZ / 'preview' / 'src' / '05m_estadios.js').read_text(encoding='utf-8')
RENDER = (RAIZ / 'preview' / 'src' / '05_render.js').read_text(encoding='utf-8')


def rgb(h):
    h = h.lstrip('#')
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def hexa(c):
    return '#' + ''.join('%02x' % round(max(0, min(1, v)) * 255) for v in c)


def mezcla(a, b, k):
    return [x + (y - x) * k for x, y in zip(a, b)]


def lab(c):
    lin = [(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c]
    x = (0.4124 * lin[0] + 0.3576 * lin[1] + 0.1805 * lin[2]) / 0.95047
    y = 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]
    z = (0.0193 * lin[0] + 0.1192 * lin[1] + 0.9505 * lin[2]) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))]


def de(a, b):
    return sum((p - q) ** 2 for p, q in zip(lab(a), lab(b))) ** 0.5


def paleta(sede):
    m = re.search(sede + r": \{([^\n]*?)aux: \{([^}]*)\}", SRC)
    cols = {}
    for part in m.groups():
        for k, v in re.findall(r"(\w+): '(#[0-9a-fA-F]{6})'", part):
            cols[k] = v
    return cols


def tabla(nombre):
    m = re.search(nombre + r": \{ Playa: \[([^\]]*)\], Nieve: \[([^\]]*)\], Tejado: \[([^\]]*)\]", SRC)
    return {s: re.findall(r"'(\w+)'", g) for s, g in zip(['Playa', 'Nieve', 'Tejado'], m.groups())}


# Mismos números que buildWalls: mezcla con el crudo y tope de luminancia (TELA.Pared y TELA.Crudo, 05_render.js).
crudo = rgb(re.search(r"Crudo: '(#[0-9a-fA-F]{6})'", RENDER).group(1))
mezcla_k = float(re.search(r"mezcla: ([0-9.]+)", RENDER).group(1))
luma_max = float(re.search(r"lumaMax: ([0-9.]+)", RENDER).group(1))


def pared(hexcol):
    c = mezcla(rgb(hexcol), crudo, mezcla_k)
    l = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    return [v * luma_max / l for v in c] if l > luma_max else c


# Equipación (color base y oscuro: lo que viste cada jugador) y tono claro (confeti y acentos; se da como referencia).
equipos, claros = {}, {}
for k in ('A', 'B'):
    T = C['Teams'][k]
    for var, nombre in (('color', 'base'), ('dark', 'oscuro')):
        equipos[f"{T['name']} {nombre}"] = rgb(T[var])
    claros[f"{T['name']} claro"] = rgb(T['light'])

P = C['StadiumSkins']['Presentation']
paredes = tabla('Pared')
filas, mal = [], []
for sede in C['StadiumSkins']['Sedes']:
    pal = paleta(sede)
    piezas = {f'pared · {n}': pared(pal[n]) for n in paredes[sede]}
    if sede == 'Playa':
        piezas['franja de aviso (espuma)'] = rgb(P['Ola']['foam'])
        piezas['franja sin movimiento'] = rgb(P['Static']['color'])
    if sede == 'Tejado':
        piezas['chorro y diana (ámbar)'] = rgb(P['Fuelle']['warn'])
        piezas['fuelle (ciruela)'] = rgb(P['Fuelle']['body'])
    if sede == 'Nieve':
        piezas['aro del hielo (denim)'] = rgb(C['StadiumSkins']['IceRim']['color'])
        piezas['hielo'] = rgb(pal['hielo'])
    # [U-17 · auditoría] También las piezas firma que están DENTRO del campo (estructuras agarrables del mapa) y los
    # ribetes de los estandartes de la pared (mismos colores que pinta 05p_sedes.js).
    for n in tabla('Ribete')[sede]:
        piezas[f'ribete de estandarte · {n}'] = rgb(pal[n])
    if sede == 'Playa':
        piezas['torre · bandas (mar)'] = rgb(pal['mar'])
        piezas['torre · flotador (sol)'] = rgb(pal['sol'])
    if sede == 'Nieve':
        piezas['muñeco · gorro y bufanda (denim)'] = rgb(pal['denim'])
        piezas['muñeco · cuerpo (borrega)'] = rgb(pal['borrega'])
    if sede == 'Tejado':
        piezas['antena (pizarra)'] = rgb(pal['pizarra'])
        piezas['chimenea (ciruela y madera)'] = mezcla(rgb(pal['ciruela']), rgb(pal['madera']), 0.5)
        piezas['bobinas (cobre)'] = rgb(pal['cobre'])
    for nombre, col in piezas.items():
        ds = {e: de(col, c) for e, c in equipos.items()}
        dc = {e: de(col, c) for e, c in claros.items()}
        cerca, claro = min(ds, key=ds.get), min(dc, key=dc.get)
        filas.append((sede, nombre, hexa(col), cerca, ds[cerca], claro, dc[claro]))
        if ds[cerca] < UMBRAL:
            mal.append(f'{sede} · {nombre} {hexa(col)} queda a ΔE {ds[cerca]:.1f} de {cerca}')

# Piezas del juego comunes a todos los estadios que están en el campo (05i_u09fx.js): cañón de banda y bandas de goma.
B = C['UI']['Brand']
for nombre, col in (('cañón de banda (verde fieltro)', B['VerdeFieltro']), ('banda de goma (amarillo botón)', B['AmarilloBoton']), ('banda de goma (tinta)', B['Tinta'])):
    col = rgb(col)
    ds = {e: de(col, c) for e, c in equipos.items()}
    dc = {e: de(col, c) for e, c in claros.items()}
    cerca, claro = min(ds, key=ds.get), min(dc, key=dc.get)
    filas.append(('Todos', nombre, hexa(col), cerca, ds[cerca], claro, dc[claro]))
    if ds[cerca] < UMBRAL:
        mal.append(f'Todos · {nombre} {hexa(col)} queda a ΔE {ds[cerca]:.1f} de {cerca}')

print('| Sede | Pieza junto al juego | Color | Equipación más cercana | ΔE*ab | Tono claro más cercano | ΔE*ab |')
print('|---|---|---|---|---|---|---|')
for f in filas:
    print(f'| {f[0]} | {f[1]} | `{f[2]}` | {f[3]} | {f[4]:.1f} | {f[5]} | {f[6]:.1f} |')
print(f'\numbral: {UMBRAL:.0f} · ' + ('todo por encima' if not mal else 'POR DEBAJO:\n  ' + '\n  '.join(mal)))
sys.exit(1 if mal else 0)
