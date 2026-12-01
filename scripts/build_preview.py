#!/usr/bin/env python3
"""Ensambla preview/trapoball_preview.html (un solo archivo) y, con --sim, preview/_sim.js para probar el simulador en Node.
   Los datos (preview/data.json) los genera `lune run scripts/export_preview.luau` a partir de la Config real."""
import json, sys, pathlib
root = pathlib.Path(__file__).resolve().parent.parent / 'preview'
data = json.load(open(root / 'data.json', encoding='utf-8'))
order = ['01_core.js', '02_sim.js', '03_sim_actions.js', '04_bots.js', '04b_arcade.js', '04c_u09.js', '04d_u12.js', '04e_director.js', '04f_peligros.js', '05b_anim.js', '05_render.js', '05c_fx.js', '05d_catalog.js', '05d_meta.js', '05h_icons.js', '05g_figuras.js', '05e_cosmetics.js', '05i_u09fx.js', '05j_moldes.js', '05k_balones.js', '05l_anim_moldes.js', '05m_estadios.js', '05n_u12fx.js', '05o_peligros_fx.js', '05p_sedes.js', '05f_music.js', '06_ui.js', '06b_screens.js', '07_boot.js']
sim_only = '--sim' in sys.argv
# --sim: simulación (prefijo ≤ 04) y la lógica del perfil (05d_meta.js, sin DOM) para las pruebas en Node.
parts = [f for f in order if (root / 'src' / f).exists() and (not sim_only or int(f[:2]) <= 4 or f in ('05d_catalog.js', '05d_meta.js'))]
code = '\n'.join((root / 'src' / f).read_text(encoding='utf-8') for f in parts)
if sim_only:
    out = 'const window = { TB_DATA: ' + json.dumps(data, ensure_ascii=False) + ' };\n' + code + '\nmodule.exports = { Sim, C, DATA, BotBrain, Director, world: () => ({ HL, HW }), Profile, MatchTracker, CATALOG, CATALOG_BY, ROSTER, FIGS, SLOTS, DEFAULT_EQUIP, LOOK, ACHIEVEMENTS, CHALLENGES, retalesPrice, gemPrice, rankOf, rankedRivalLevel, momentOf, dayIndex, chestOdds, chestPickRarity, chestRange, chestForLevel, medalGems };\n'
    (root / '_sim.js').write_text(out, encoding='utf-8')
    print('preview/_sim.js', len(out) // 1024, 'KB')
else:
    tpl = (root / 'template.html').read_text(encoding='utf-8')
    js = "(function(){\n'use strict';\n" + code + "\n})();"
    html = tpl.replace('/*__DATA__*/', 'window.TB_DATA = ' + json.dumps(data, ensure_ascii=False, separators=(',', ':')) + ';').replace('/*__GAME__*/', js.replace('</script>', '<\\/script>'))
    (root / 'trapoball_preview.html').write_text(html, encoding='utf-8')
    print('preview/trapoball_preview.html', len(html) // 1024, 'KB')
