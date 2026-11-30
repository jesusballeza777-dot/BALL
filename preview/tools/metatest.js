// Pruebas de la lógica del perfil de la vista previa (sin navegador): curva de XP, recompensas de la Biblia,
// regla de participación, retos acumulables, tienda de Retales (sin pago para ganar), medallas, Ranked y récords.
// Uso: node preview/tools/metatest.js
const path = require('path');
const { execFileSync } = require('child_process');
execFileSync('python3', [path.join(__dirname, '../../scripts/build_preview.py'), '--sim'], { stdio: 'ignore' });
global.localStorage = { s: {}, getItem(k) { return this.s[k] ?? null; }, setItem(k, v) { this.s[k] = String(v); }, removeItem(k) { delete this.s[k]; } };
const M = require('../_sim.js');
const { Profile, C, CATALOG, retalesPrice, rankOf, rankedRivalLevel, momentOf, dayIndex } = M;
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
// Jugadas con nombre.
eq('gol de oro', momentOf({ golden: true }).title, '✨ ¡GOL DE ORO!');
eq('cañonazo', momentOf({ dist: 50, goals: 1, since: 20 }).title, '💣 ¡CAÑONAZO!');
console.log(failures ? `✗ ${failures} pruebas del perfil fallan (${passed} bien)` : `✓ perfil de la vista previa correcto (${passed} comprobaciones)`);
process.exit(failures ? 1 : 0);
