// Pruebas de la lógica del perfil de la vista previa (sin navegador): curva de XP, recompensas de la Biblia,
// regla de participación, retos acumulables, tienda de Retales (sin pago para ganar), medallas, Ranked y récords.
// Uso: node preview/tools/metatest.js
const path = require('path');
const { execFileSync } = require('child_process');
execFileSync('python3', [path.join(__dirname, '../../scripts/build_preview.py'), '--sim'], { stdio: 'ignore' });
global.localStorage = { s: {}, getItem(k) { return this.s[k] ?? null; }, setItem(k, v) { this.s[k] = String(v); }, removeItem(k) { delete this.s[k]; } };
const M = require('../_sim.js');
const { Profile, C, CATALOG, CATALOG_BY, ROSTER, FIGS, SLOTS, DEFAULT_EQUIP, LOOK, retalesPrice, gemPrice, rankOf, rankedRivalLevel, momentOf, dayIndex, chestOdds, chestPickRarity, chestRange, chestForLevel, medalGems } = M;
let failures = 0, passed = 0;
const eq = (name, got, want) => { if (JSON.stringify(got) === JSON.stringify(want)) passed++; else { failures++; console.log(`  ✗ ${name}: ${JSON.stringify(got)} ≠ ${JSON.stringify(want)}`); } };
const ok = (name, cond) => eq(name, !!cond, true);
const match = (o) => Object.assign({ fieldWins: 0, clearances: 0, perfectGoals: 0, firstTimeGoals: 0, curveGoals: 0, outcome: 'loss', scoreA: 1, scoreB: 2, diff: 1, mvp: false, comeback: false, role: 'Corredor', stadium: 'Playa', rivalLevel: 'Boton', ranked: false, goals: 0, shots: 0, passes: 0, tackles: 0, saves: 0, abilities: 0, fouls: 0, trapogoles: 0, techniques: 0, strongShots: 0, hardShot: 0, longGoal: 0, farGoals: 0, superGoals: 0, mutantGoals: 0, goldenGoal: false, fastGoal: null, botTime: 0, playTime: 300, moments: [] }, o);
const fresh = () => { localStorage.removeItem('tb_profile'); Profile.load(); Profile.data.challenges.reserve = []; return Profile.data; };

// Curva de XP (Progression.xpForLevel; §7.6: nivel 10 = 5.040 XP acumulada).
fresh();
let tot = 0; for (let n = 1; n < 10; n++) tot += Profile.xpForLevel(n);
eq('XP acumulada hasta el nivel 10', tot, 5040);
// Recompensas del partido (100 base, +40 victoria, +20 MVP; Retales 10 +5).
let d = fresh();
let r = Profile.applyMatch(match({ outcome: 'win', mvp: true, scoreA: 3, scoreB: 1, diff: 2 }));
eq('XP de victoria con MVP', r.xp.reduce((s, x) => s + x[1], 0), C.Progression.XPBase + C.Progression.XPWin + C.Progression.XPMVP);
eq('Retales de victoria', r.retales.reduce((s, x) => s + x[1], 0), C.Retales.PerMatch + C.Retales.WinBonus);
ok('primera victoria da medalla', r.ach.includes('primera_victoria'));
eq('primer partido: sin récords anunciados', r.records.length, 0);
// Regla de participación: el bot jugó más de la mitad → sin recompensas.
d = fresh();
r = Profile.applyMatch(match({ outcome: 'win', botTime: 200, playTime: 300 }));
ok('partido inactivo sin recompensas', r.inactive && d.totalXP === 0 && d.retales === 0 && d.matches === 1);
// Subida de nivel y desbloqueos por nivel del catálogo (Calcetín Rayado = nivel 3).
d = fresh();
const ups = Profile.addXP(Profile.xpForLevel(1) + Profile.xpForLevel(2) + 5);
eq('dos subidas de nivel', ups, [2, 3]);
const got = []; Profile.checkEarned(got);
ok('nivel 3 desbloquea Calcetín Rayado', got.includes('cuerpo_calcetin_rayado') && !got.includes('cuerpo_pana_otonal'));
// Retos: 1 al día, reserva máxima de 7, no caducan; 300 XP + 50 Retales; 1 cambio al día.
d = fresh(); d.challenges.lastDay = dayIndex() - 10; Profile.grantDaily();
eq('reserva máxima de retos', d.challenges.reserve.length, C.Challenges.ReserveMax);
d = fresh(); d.challenges.reserve = [{ id: 'goles_2', progress: 0 }];
r = Profile.applyMatch(match({ goals: 1 }));
eq('reto avanza entre partidos', d.challenges.reserve[0].progress, 1);
r = Profile.applyMatch(match({ goals: 1 }));
ok('reto completado da 300 XP y 50 Retales', r.challenges[0].done && r.xp.some((x) => x[1] === C.Challenges.XP) && r.retales.some((x) => x[1] === C.Challenges.Retales) && d.challenges.reserve.length === 0);
d = fresh(); d.challenges.reserve = [{ id: 'goles_2', progress: 0 }, { id: 'pases_4', progress: 0 }];
ok('primer cambio del día', Profile.reroll(0)); ok('segundo cambio bloqueado', !Profile.reroll(1));
// Tienda: solo Común (600) y Poco común (1.500) de la tienda permanente; lo de Roblox no se vende con Retales.
eq('precio Común', retalesPrice(CATALOG.find((x) => x.id === 'cuerpo_toalla_de_playa')), C.Retales.Prices.Comun);
eq('precio Poco común', retalesPrice(CATALOG.find((x) => x.id === 'acc_mochila_mini')), C.Retales.Prices.PocoComun);
eq('lo de Roblox no tiene precio en Retales', retalesPrice(CATALOG.find((x) => x.id === 'cuerpo_lona_de_circo')), null);
ok('ningún artículo Raro o superior se vende por Retales', CATALOG.filter((x) => retalesPrice(x) !== null).every((x) => x.rarity === 'Comun' || x.rarity === 'PocoComun'));
d = fresh(); d.retales = 599;
ok('sin Retales suficientes no compra', !Profile.buy('cuerpo_toalla_de_playa'));
d.retales = 600; ok('compra con Retales justos', Profile.buy('cuerpo_toalla_de_playa') && d.retales === 0 && Profile.owns('cuerpo_toalla_de_playa'));
ok('no se equipa lo que no tienes', !Profile.equip('cabeza', 'acc_gorra_de_visera'));
ok('ningún artículo tiene efecto de juego', CATALOG.every((x) => Object.keys(x).sort().join() === 'acq,design,id,name,rarity,slot'));
ok('ningún artículo del catálogo lleva números de juego en su diseño', CATALOG.every((x) => !/velocidad|fuerza|masa|colisi/i.test(x.design) || x.slot === 'titulo'));
// Medallas con artículo: Primer Trapogol → Estrellas en los Ojos (logro del catálogo).
d = fresh(); r = Profile.applyMatch(match({ trapogoles: 1, goals: 1 }));
ok('Trapogol da su cara del catálogo', r.items.includes('cara_estrellas_en_los_ojos'));
// Ranked (+20 / −16; no bajas de la división alcanzada) y nivel de los rivales por división.
d = fresh(); d.ranked.points = 290;
r = Profile.applyMatch(match({ ranked: true, outcome: 'win' }));
eq('ascenso a Lana III', rankOf(d.ranked.points).div + ' ' + rankOf(d.ranked.points).sub, 'Lana III');
r = Profile.applyMatch(match({ ranked: true, outcome: 'loss' }));
eq('protección de división', d.ranked.points, 300);
eq('rivales de Algodón', rankedRivalLevel(0), 'Boton');
eq('rivales de Seda', rankedRivalLevel(1200), 'Aguja');
// Récords: solo se anuncian cuando se mejora uno anterior.
d = fresh(); Profile.applyMatch(match({ goals: 1 })); r = Profile.applyMatch(match({ goals: 2 }));
ok('récord mejorado anunciado', r.records.some((t) => t.startsWith('Más goles')));
// [U-07] Retos de la cancha, tiros con estilo y despejes.
d = fresh(); d.challenges.reserve = [{ id: 'cancha_2', progress: 0 }, { id: 'despejes_3', progress: 0 }];
r = Profile.applyMatch(match({ fieldWins: 3, clearances: 4, perfectGoals: 1, firstTimeGoals: 1, goals: 2 }));
ok('retos de la cancha dan Retales', r.retales.some((x) => x[0].startsWith('Retos de la cancha') && x[1] === 3 * C.Arcade.FieldChallenges.Reward.retales));
ok('medallas Retador, Tiro perfecto, De primera y Portero líbero', ['retador', 'tiro_perfecto', 'de_primera', 'muro_que_despeja'].every((id) => r.ach.includes(id)));
ok('retos diarios de cancha y despejes completados', r.challenges.filter((c) => c.done).length === 2);
eq('tiro perfecto con nombre', momentOf({ shot: { quality: 'perfecto' }, goals: 1, dist: 20, since: 30 }).title, '✨ ¡TIRO PERFECTO!');

// ═══ [U-08] Tablero «Proyecto Alejandría» ═══
// [U-11] Catálogo: los 18 personajes de las láminas (Config.Molds), ranuras con valor por defecto y su dibujo.
eq('18 personajes de las láminas', ROSTER.length, C.Molds.Order.length);
eq('18 personajes en el catálogo', CATALOG.filter((x) => x.slot === 'personaje').length, C.Molds.Order.length);
ok('ids de personaje únicos', new Set(ROSTER.map((f) => f[0])).size === C.Molds.Order.length);
ok('cada personaje es un molde', ROSTER.every((f) => !!FIGS[f[0]].mold && !!C.Molds.List[FIGS[f[0]].mold]));
ok('todo personaje inicial es Común', CATALOG.filter((x) => x.slot === 'personaje' && x.acq.kind === 'inicial').every((x) => x.rarity === 'Comun'));
ok('economía pendiente: los 18 personajes están disponibles', CATALOG.filter((x) => x.slot === 'personaje' && x.acq.kind === 'inicial').length === C.Molds.Order.length);
ok('los ids del catálogo no se repiten', new Set(CATALOG.map((x) => x.id)).size === CATALOG.length);
ok('cada ranura obligatoria tiene un artículo inicial puesto por defecto', SLOTS.filter((s) => s.req).every((s) => CATALOG_BY[DEFAULT_EQUIP[s.id]] && CATALOG_BY[DEFAULT_EQUIP[s.id]].acq.kind === 'inicial' && CATALOG_BY[DEFAULT_EQUIP[s.id]].slot === s.id));
ok('todo artículo con dibujo parametrizado tiene sus parámetros en LOOK', CATALOG.filter((x) => ['cuerpo', 'pantalon', 'botas', 'rostro', 'balon', 'rastro', 'gol', 'emote', 'emblema', 'aura', 'efecto'].includes(x.slot) || (x.slot === 'espalda' && x.id.startsWith('acc_alas'))).every((x) => LOOK[x.id] !== undefined));
// Monedas: gemas solo para Raro, Épico y Legendario; Retales para Común y Poco común; nunca las dos.
ok('las gemas solo compran Raro o superior', CATALOG.filter((x) => gemPrice(x) !== null).every((x) => ['Raro', 'Epico', 'Legendario'].includes(x.rarity)));
ok('ningún artículo se vende por las dos monedas', CATALOG.every((x) => !(retalesPrice(x) !== null && gemPrice(x) !== null)));
ok('los Legendarios no se compran: solo medallas, niveles, victorias o cofres', CATALOG.filter((x) => x.rarity === 'Legendario').every((x) => x.acq.kind !== 'gemas' && x.acq.kind !== 'retales'));
d = fresh(); d.gems = 149; ok('sin gemas suficientes no compra', !Profile.buy('acc_gafas_azules'));
d.gems = 150; ok('compra con gemas justas', Profile.buy('acc_gafas_azules') && d.gems === 0 && Profile.owns('acc_gafas_azules'));
// Ranuras obligatorias no se pueden dejar vacías; las opcionales, sí.
d = fresh(); Profile.grant('acc_gorra_roja'); Profile.equip('cabeza', 'acc_gorra_roja');
ok('ranura opcional se vacía', Profile.equip('cabeza', null) && d.equip.cabeza === null);
ok('ranura obligatoria no se vacía', !Profile.equip('cuerpo', null) && d.equip.cuerpo === 'cuerpo_lona_de_entreno');
ok('no se equipa un artículo en otra ranura', !Profile.equip('botas', 'acc_gorra_roja'));
// Dorsal y club.
d = fresh(); Profile.setDorsal(120); eq('el dorsal se limita a 99', d.dorsal, 99); Profile.setDorsal(-4); eq('el dorsal no baja de 0', d.dorsal, 0);
ok('nombre de club válido', Profile.setClub('  Las Estrellas  ') && d.club.name === 'Las Estrellas');
ok('nombre de club demasiado corto', !Profile.setClub('ab'));
// Cofres: port de ChestLogic.
for (const t of C.Chests.Order) eq('probabilidades de ' + t + ' suman 1', +Object.values(chestOdds(t)).reduce((a, b) => a + b, 0).toFixed(9), 1);
eq('cofre del nivel 3', chestForLevel(3), 'Madera'); eq('cofre del nivel 10', chestForLevel(10), 'Oro'); eq('cofre del nivel 25', chestForLevel(25), 'Violeta');
eq('rareza con r=0 en Madera', chestPickRarity('Madera', { Comun: 3, PocoComun: 3 }, 0), 'Comun');
eq('sin Comunes baja a Poco común', chestPickRarity('Madera', { PocoComun: 3 }, 0), 'PocoComun');
eq('medalla de 200 Retales da 25 gemas', medalGems(200), 25);
d = fresh(); Profile.addChest('Violeta');
ok('un cofre violeta nunca da Comunes ni Poco comunes', (() => { for (let i = 0; i < 30; i++) { Profile.addChest('Violeta'); const r = Profile.openChest('Violeta'); if (r.items.some((id) => ['Comun', 'PocoComun'].includes(CATALOG_BY[id].rarity))) return false; } return true; })());
d = fresh(); Profile.addChest('Oro');
const before = { r: d.retales, g: d.gems }, res = Profile.openChest('Oro');
ok('abrir un cofre da 2 artículos nuevos, Retales y gemas', res.items.length === 2 && res.items.every((id) => Profile.owns(id)) && d.retales === before.r + res.coins + res.converted && d.gems === before.g + res.gems && d.chests.Oro === 0);
ok('no se abre un cofre que no se tiene', Profile.openChest('Plata') === null);
d = fresh(); for (const x of CATALOG) d.owned[x.id] = true; Profile.addChest('Oro'); const dup = Profile.openChest('Oro');
ok('si ya lo tienes todo, el cofre se convierte en Retales', dup.items.length === 0 && dup.converted === 200);
// Cofres por subir de nivel y por medallas (y gemas por nivel).
d = fresh();
r = Profile.applyMatch(match({ outcome: 'win', goals: 1 }));
ok('una medalla da gemas y un cofre de plata', r.ach.includes('primer_gol') && d.gems >= C.Gems.PerMedal.Bronce && d.chests.Plata >= 1 && r.gems >= C.Gems.PerMedal.Bronce && r.chests.includes('Plata'));
d = fresh(); d.xp = Profile.xpForLevel(1) - 1; const lv = Profile.applyMatch(match({}));
ok('subir de nivel da gemas y el cofre del nivel', lv.levelUps.length >= 1 && lv.gems >= C.Gems.PerLevel && lv.chests.includes('Madera'));
// Personajes por nivel: Hielo (nivel 3).
d = fresh(); Profile.addXP(Profile.xpForLevel(1) + Profile.xpForLevel(2) + 5); const got2 = []; Profile.checkEarned(got2);
ok('subir de nivel no regala personajes (todos de salida)', !got2.some((id) => CATALOG_BY[id].slot === 'personaje'));
// Coleccionista: 10 personajes.
d = fresh(); for (const f of ROSTER.slice(0, 10)) Profile.grant('fig_' + f[0]); const col = []; Profile.checkCollection(col);
ok('los personajes de salida no dan la medalla Coleccionista', !col.includes('coleccionista'));
// Códigos.
d = fresh();
ok('código desconocido', !Profile.redeem('NOEXISTE').ok);
const c1 = Profile.redeem('trapoball'); ok('código en minúsculas canjea Retales', c1.ok && d.retales === C.Codes.TRAPOBALL.retales);
ok('el código solo se canjea una vez', !Profile.redeem('TRAPOBALL').ok && d.retales === C.Codes.TRAPOBALL.retales);
Profile.redeem('CORONA'); eq('código de gemas', d.gems, C.Codes.CORONA.gems);
Profile.redeem('ALEJANDRIA'); eq('código de cofre', d.chests.Oro, 1);
// Copa Trapo.
d = fresh(); Profile.startCup();
const win = (o) => match(Object.assign({ outcome: 'win', scoreA: 2, scoreB: 0 }, o || {}));
let cr = Profile.cupMatchDone(win()); eq('gana la ronda 1 y pasa', cr.state + d.cup.round, 'next1');
cr = Profile.cupMatchDone(win({ scoreB: 1 })); eq('gana la ronda 2 y pasa', cr.state + d.cup.round, 'next2');
cr = Profile.cupMatchDone(win({ scoreB: 1 }));
ok('campeón con goles encajados: copa de oro, cofre de oro y premio', cr.state === 'champion' && cr.cup === 'oro' && d.cups.oro === 1 && cr.chests.includes('Oro') && cr.rewards.retales === C.Cup.Rewards.Champion.retales && !d.cup.active && !!d.ach.campeon_copa);
d = fresh(); Profile.startCup(); Profile.cupMatchDone(win()); Profile.cupMatchDone(win()); cr = Profile.cupMatchDone(win());
ok('campeón sin encajar ningún gol: copa invicta y cofre violeta', cr.cup === 'morada' && d.cups.morada === 1 && cr.chests.includes('Violeta'));
d = fresh(); Profile.startCup(); Profile.cupMatchDone(win()); Profile.cupMatchDone(win()); cr = Profile.cupMatchDone(match({ outcome: 'loss', scoreA: 0, scoreB: 1 }));
ok('perder la final da la copa de plata y cofre de plata', cr.state === 'out' && cr.cup === 'plata' && cr.chests.includes('Plata'));
d = fresh(); Profile.startCup(); cr = Profile.cupMatchDone(match({ outcome: 'loss', scoreA: 0, scoreB: 2 }));
ok('perder en cuartos: sin copa, solo participación', cr.state === 'out' && cr.cup === null && cr.rewards.retales === C.Cup.Rewards.Participation.retales && !d.cup.active);
d = fresh(); Profile.startCup(); cr = Profile.cupMatchDone(match({ outcome: 'draw', scoreA: 1, scoreB: 1, shots: 3, wonShootout: true }));
ok('un empate se decide por tiros a puerta', cr.state === 'next');
// Migración: un perfil guardado antes de U-08 (sin gemas, cofres ni ranuras nuevas) se completa y sigue válido.
localStorage.setItem('tb_profile', JSON.stringify({ v: 1, created: 1, level: 7, xp: 5, totalXP: 100, retales: 300, matches: 4, wins: 2, owned: { cuerpo_lona_de_entreno: true, cuerpo_pana_otonal: true }, equip: { cuerpo: 'cuerpo_pana_otonal', rostro: 'cara_sonrisa_cosida', cabeza: null }, challenges: { reserve: [], lastDay: null, rerollDay: null }, settings: { master: 0.5 } }));
Profile.load(); d = Profile.data;
ok('perfil antiguo: conserva nivel, Retales y camiseta', d.level === 7 && d.retales === 300 && d.equip.cuerpo === 'cuerpo_pana_otonal');
ok('perfil antiguo: gana gemas, cofres, escudo y personaje', d.gems === 0 && d.chests.Oro === 0 && d.equip.emblema === 'emb_estrella_oro' && d.equip.personaje === 'fig_m_m00' && d.dorsal === 10);

// Jugadas con nombre.
eq('gol de oro', momentOf({ golden: true }).title, '✨ ¡GOL DE ORO!');
eq('cañonazo', momentOf({ dist: 50, goals: 1, since: 20 }).title, '💣 ¡CAÑONAZO!');
console.log(failures ? `✗ ${failures} pruebas del perfil fallan (${passed} bien)` : `✓ perfil de la vista previa correcto (${passed} comprobaciones)`);
process.exit(failures ? 1 : 0);
