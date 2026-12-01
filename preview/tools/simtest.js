// Prueba de humo del simulador de la vista previa (sin navegador): partidos completos de bots con distintos
// estadios y niveles. Comprueba invariantes: ningún NaN, todos terminan, el balón siempre acaba en juego, los
// bots no hacen faltas de área y hay goles y catapultas. Uso: node preview/tools/simtest.js
// (genera preview/_sim.js con `python3 scripts/build_preview.py --sim`).
const path = require('path');
const { execFileSync } = require('child_process');
execFileSync('python3', [path.join(__dirname, '../../scripts/build_preview.py'), '--sim'], { stdio: 'ignore' });
const { Sim, C, world } = require('../_sim.js');

const LEVELS = ['Pelusa', 'Boton', 'Hilo', 'Aguja'], STADIUMS = ['Playa', 'Nieve', 'Tejado', 'Luna', 'Volcan', 'Disco', 'Marino', 'Selva'];
// [U-12] Dos canchas: Amplio (×1,5 la de U-09) y Gigante (×2), 12 partidos en cada una.
const FIELDS = [['Amplio', 12], ['Gigante', 12]]; // [tamaño del campo, partidos]
let failures = 0;
const GW_ = C.Field.GoalWidth / 2, BR2 = C.Ball.Diameter / 2;
const fail = (m) => { failures++; console.log('  ✗ ' + m); };

for (const [field, count] of FIELDS) {
	const u12 = { big: 0, spoolOverlap: 0, obsOverlap: 0, hops: 0, padHops: 0, blocked: 0, spool: 0, overlap: 0, ballDist: 0, spread: 0, spreadN: 0, crowd: 0, crowdN: 0, poss: 0 };
	const tot = { matches: 0, goals: 0, trap: 0, cat: 0, fouls: 0, area: 0, sin: 0, passes: 0, time: 0, kicks: 0, art: 0, abil: 0, own: 0, air: 0, frames: 0 };
	for (let seed = 1; seed <= count; seed++) {
		const sim = new Sim({ watch: true, seed, level: LEVELS[seed % 4], stadium: STADIUMS[seed % 8], halfDur: C.Match.HalfDuration, fieldSize: field });
		const { HL, HW } = world();
		const k = C.Field.PlaySizes[field].scale;
		let lastHolderTeam = null, pbx = sim.ball.x, pbz = sim.ball.z;
		// [U-15] Director: las dinámicas grandes van de una en una y con calma entre medias.
		const bigStarts = [];
		// [U-16] Los peligros de estadio (04f) también son un turno del director.
		sim.on((kk) => { if (kk === 'mutator' || kk === 'arenaEvent' || kk === 'fieldChallenge' || kk === 'artifactSpawn' || kk === 'hazardWarn2') bigStarts.push(sim.t); });
		if (HL !== (C.Field.Length / 2) * k || HW !== (C.Field.Width / 2) * k) fail(`${field}: el mundo no mide ${C.Field.Length * k} × ${C.Field.Width * k}`);
		const kinds = {};
		sim.on((kk, d) => { if (kk === 'foul') kinds[d.kind] = (kinds[d.kind] || 0) + 1; if (kk === 'bigKick') tot.kicks++; if (kk === 'artifact') tot.art++; if (kk === 'ability') tot.abil++; if (kk === 'goal' && d.own) tot.own++; });
		while (sim.state !== 'Resultados' && sim.t < 900) {
			sim.step(1 / 60);
			let bad = false;
			for (const p of sim.players) if (![p.x, p.y, p.z, p.vx, p.vz].every(Number.isFinite)) { fail(`${field} seed ${seed}: NaN en ${p.name} (t=${sim.t.toFixed(1)})`); bad = true; break; }
			if (bad) break;
			const b = sim.ball;
			if (![b.x, b.y, b.z].every(Number.isFinite)) { fail(`${field} seed ${seed}: NaN en el balón`); break; }
			if (Math.abs(b.x) > HL + C.Field.GoalNetDepth + 1 || Math.abs(b.z) > HW + 1 || b.y > C.Field.CeilingHeight + 1) { fail(`${field} seed ${seed}: balón fuera del mundo (${b.x.toFixed(1)}, ${b.y.toFixed(1)}, ${b.z.toFixed(1)})`); break; }
			// [U-16] Con «Las porterías se mueven» la boca llega a la esquina: dentro de la red se puede estar junto a la banda.
			const movil = sim.evt && sim.evt.name === 'PorteriaMovil';
			for (const p of sim.players) if (Math.abs(p.x) > HL + C.Field.GoalNetDepth + 1 || Math.abs(p.z) > HW + 2 || (!movil && Math.abs(p.x) > HL + 2 && Math.abs(p.z) > GW_ * 1.6 + 1)) { fail(`${field} seed ${seed}: ${p.name} fuera del campo (${p.x.toFixed(1)}, ${p.z.toFixed(1)})`); bad = true; break; }
			if (bad) break;
			// [U-09] Nadie se mete en su propia portería (evita goles en propia llevando el balón).
			for (const p of sim.players) if (Math.sign(p.x) === p.side && Math.abs(p.x) > HL + 0.5) { fail(`${field} seed ${seed}: ${p.name} dentro de su propia portería (${p.x.toFixed(1)})`); bad = true; break; }
			if (bad) break;
			for (const o of sim.xballs) if (![o.x, o.y, o.z].every(Number.isFinite) || Math.abs(o.z) > HW + 1 || o.y > C.Field.CeilingHeight + 1) { fail(`${field} seed ${seed}: el balón extra se escapa`); bad = true; break; }
			if (bad) break;
			if (sim.playing) { tot.frames++; if (!b.holder && b.y > BR2 * 2.2) tot.air++; }
			// [U-12] Obstáculos vivos: parejas espejo, nunca dentro de un área; el balón se mueve y nadie se amontona.
			for (const L of sim.live) {
				if (Math.abs(L.a.x + L.b.x) > 1e-6 || Math.abs(L.a.z + L.b.z) > 1e-6) { fail(`${field} seed ${seed}: la pareja ${L.kind} no es espejo`); bad = true; break; }
				if (L.kind !== 'pad' && Math.abs(L.a.x) > HL - C.Field.AreaDepth - L.r + 0.5) { fail(`${field} seed ${seed}: ${L.kind} dentro de un área (x=${L.a.x.toFixed(1)})`); bad = true; break; }
				if (L.kind !== 'pad' && Math.hypot(L.a.x, L.a.z) < C.Field.CenterCircleRadius + L.r - 0.01) { fail(`${field} seed ${seed}: ${L.kind} dentro del círculo central`); bad = true; break; }
			}
			if (bad) break;
			// [auditoría] los carretes no atraviesan obstáculos sólidos ni estructuras; los obstáculos no se solapan entre sí.
			const solids = []; for (const L of sim.live) if (L.kind !== 'pad' && L.a.solid !== false) solids.push(L.a, L.b);
			for (const s of sim.features.spools) for (const o of solids) if (Math.hypot(o.x - s.x, o.z - s.z) < o.r + s.r - 0.6) u12.spoolOverlap++;
			for (let i = 0; i < solids.length; i++) for (let j = i + 1; j < solids.length; j++) if (Math.hypot(solids[i].x - solids[j].x, solids[i].z - solids[j].z) < solids[i].r + solids[j].r - 0.6) u12.obsOverlap++;
			if (sim.playing) {
				u12.ballDist += Math.hypot(b.x - pbx, b.z - pbz);
				if (b.holder && b.holder.team !== lastHolderTeam) { if (lastHolderTeam) u12.poss++; lastHolderTeam = b.holder.team; }
				if (tot.frames % 30 === 0) {
					const out = sim.players.filter((p) => p.state !== 'Expulsado' && p.role !== 'Portero' && p.role !== 'Ancla');
					for (const p of out) { let nn = 1e9; for (const q of out) if (q !== p && q.team === p.team) nn = Math.min(nn, Math.hypot(p.x - q.x, p.z - q.z)); if (nn < 1e9) { u12.spread += nn; u12.spreadN++; } }
					u12.crowd += sim.players.filter((p) => Math.hypot(p.x - b.x, p.z - b.z) < 12).length; u12.crowdN++;
				}
			}
			pbx = b.x; pbz = b.z;
		}
		if (sim.state !== 'Resultados') fail(`${field} seed ${seed}: el partido no termina (estado ${sim.state}, t=${sim.t.toFixed(0)})`);
		if (kinds.PermanenciaArea > 4) fail(`${field} seed ${seed}: ${kinds.PermanenciaArea} faltas de permanencia en el área (los bots deben salir antes de 3 s)`);
		// [U-16] En la recta final la calma se acorta (Director.Final.calmMult): ese es el mínimo.
		const calmMin = C.Arcade.Director.Calm[0] * (C.Arcade.Director.Final ? C.Arcade.Director.Final.calmMult : 1);
		for (let i = 1; i < bigStarts.length; i++) if (bigStarts[i] - bigStarts[i - 1] < calmMin) { fail(`${field} seed ${seed}: dos dinámicas grandes a ${(bigStarts[i] - bigStarts[i - 1]).toFixed(1)} s (calma mínima ${calmMin.toFixed(1)} s)`); break; }
		u12.big += bigStarts.length;
		const st = sim.u12Stats; u12.hops += st.hops; u12.padHops += st.padHops; u12.blocked += st.blockedHops; u12.spool += st.spoolHits; u12.overlap += st.overlapBad;
		tot.matches++; tot.goals += sim.log.goals; tot.trap += sim.log.trapogoles; tot.cat += sim.log.catapults; tot.fouls += sim.log.fouls; tot.area += kinds.PermanenciaArea || 0; tot.sin += sim.log.sinBins; tot.passes += sim.log.passes; tot.time += sim.t;
	}
	console.log(`${field.padEnd(13)} ${tot.matches} partidos · ${(tot.goals / tot.matches).toFixed(1)} goles · ${(tot.cat / tot.matches).toFixed(1)} catapultas · ${tot.trap} Trapogoles · ${(tot.fouls / tot.matches).toFixed(1)} faltas · ${tot.sin} expulsiones · ${(tot.passes / tot.matches).toFixed(0)} pases · ${(tot.time / tot.matches).toFixed(0)} s de media`);
	if (tot.goals < tot.matches * 2) fail(`${field}: hay muy pocos goles: ¿los bots no llevan el balón a la portería?`);
	if (tot.passes < tot.matches * 10) fail(`${field}: hay muy pocos pases`);
	if (tot.fouls / tot.matches > 8) fail(`${field}: demasiadas faltas por partido para unos bots que «nunca hacen faltas»`);
	console.log(`              U-09 · ${(tot.kicks / tot.matches).toFixed(0)} patadas · ${(tot.abil / tot.matches).toFixed(0)} habilidades · ${(tot.art / tot.matches).toFixed(1)} artefactos · ${(tot.own / tot.matches).toFixed(2)} goles en propia · balón en el aire ${(100 * tot.air / tot.frames).toFixed(0)} %`);
	if (tot.kicks < tot.matches * 10) fail(`${field}: casi nadie patea el balón suelto`);
	// [U-15] salen ~1,5 por partido; [U-16] con los peligros del estadio en la bolsa del director (2 de cada 6 turnos),
	// ~1 por partido y en la Gigante cuesta llegar: basta con que uno de cada cuatro partidos alguien lo coja.
	if (tot.art < tot.matches * 0.25) fail(`${field}: casi nadie coge los artefactos`);
	console.log(`              U-15 · ${(u12.big / tot.matches).toFixed(1)} dinámicas grandes por partido (de una en una)`);
	if (u12.big < tot.matches * 4 || u12.big > tot.matches * 9) fail(`${field}: ritmo de dinámicas fuera de lo previsto (${(u12.big / tot.matches).toFixed(1)} por partido)`);
	if (tot.own > tot.matches * 0.5) fail(`${field}: demasiados goles en propia (${tot.own})`);
	// [U-15] Con menos dinámicas (y más energía para correr con el balón) en la Gigante el balón rueda algo más.
	if (tot.air < tot.frames * (field === 'Gigante' ? 0.17 : 0.2)) fail(`${field}: el balón casi nunca va por el aire`);
	const n = tot.matches, mins = tot.frames / 60 / 60;
	console.log(`              U-12 · ${(u12.hops / n).toFixed(1)} saltos de obstáculos · ${(u12.padHops / n).toFixed(1)} placas movidas · ${(u12.blocked / n).toFixed(1)} sin sitio · ${(u12.spool / n).toFixed(1)} golpes de carrete · ${(u12.overlap / n).toFixed(1)} empujones al coserse`);
	console.log(`              balón ${(u12.ballDist / mins).toFixed(0)} studs/min · ${(u12.poss / n).toFixed(0)} cambios de posesión · ${(u12.spread / Math.max(1, u12.spreadN)).toFixed(1)} studs al compañero más cercano · ${(u12.crowd / Math.max(1, u12.crowdN)).toFixed(2)} jugadores a < 12 del balón`);
	// [U-16] Un salto por calma, en el turno del director (antes 2,4 por minuto, ahora ~1): mínimo 3 por partido.
	if (u12.hops < n * 3) fail(`${field}: los obstáculos casi no cambian de sitio`);
	if (u12.padHops < n * 2) fail(`${field}: las placas de turbo no cambian de sitio`);
	if ((C.Arcade.LiveObstacles.Spools.count[field] || 0) && u12.spool < n) fail(`${field}: nadie choca con los carretes`);
	if (u12.overlap > n * 6) fail(`${field}: demasiados jugadores atrapados al reaparecer un obstáculo`);
	if (u12.crowd / Math.max(1, u12.crowdN) > 3.2) fail(`${field}: se amontonan alrededor del balón`);
	console.log(`              solapes: carrete-obstáculo ${u12.spoolOverlap} fotogramas · obstáculo-obstáculo ${u12.obsOverlap}`);
	if (u12.spoolOverlap > n * 20) fail(`${field}: los carretes atraviesan obstáculos (${u12.spoolOverlap} fotogramas)`);
	if (u12.obsOverlap > n * 20) fail(`${field}: los obstáculos se solapan entre sí (${u12.obsOverlap} fotogramas)`);
}
// ── [U-16] Peligros de estadio: cada estadio juega con los suyos (opts.hazardsAuto) en las dos canchas ──
// Invariantes: nada nace ni empuja dentro de un área, todo en parejas espejo (o centrado), nada con el balón parado,
// nadie atrapado y ningún NaN. Medidas: golpes por peligro, goles nacidos de un peligro y tiempo tambaleándose/aturdido.
{
	const SH = C.Arcade.StadiumHazards, CH = C.Arcade.FieldFeatures.Cannons;
	const HZ_SEEDS = 2, AREA = C.Field.AreaDepth, rows = [];
	let hzBad = 0;
	const hzFail = (m) => { if (hzBad++ < 12) fail(m); else failures++; };
	const all = { dodges: 0, hz: 0, hits: 0, ball: 0, goals: 0, hzGoals: 0, hzGoalsP: 0, down: 0, mins: 0, hops: 0, blocked: 0 };
	for (const st of STADIUMS) {
		const row = { st, started: {}, hits: 0, ball: 0, goals: 0, hzGoals: 0, hzGoalsP: 0, down: 0, mins: 0, maxPer: 0, maxRun: 0 };
		for (const field of ['Amplio', 'Gigante']) for (let seed = 1; seed <= HZ_SEEDS; seed++) {
			const sim = new Sim({ watch: true, seed: 100 + seed, level: LEVELS[seed % 4], stadium: st, halfDur: C.Match.HalfDuration, fieldSize: field, hazardsAuto: true });
			const { HL, HW } = world();
			const tag = `U-16 ${st} ${field} seed ${seed}`;
			let lastHitP = { A: -99, B: -99 }, frames = 0, wasPlaying = true;
			const run = new Map();
			sim.on((k, d) => {
				if (k === 'hazardHit2' && d.p) lastHitP[d.p.team] = sim.t;
				if (k === 'goal') {
					row.goals++;
					if (sim.t - (sim.hzBallAt === undefined ? -99 : sim.hzBallAt) < 5) row.hzGoals++;
					else if (sim.t - lastHitP[d.team === 'A' ? 'B' : 'A'] < 5) row.hzGoalsP++; // el que encaja acababa de tropezar
				}
			});
			while (sim.state !== 'Resultados' && sim.t < 900) {
				sim.step(1 / 60);
				const nowPlaying = sim.playing;
				if (nowPlaying) frames++;
				let bad = false;
				for (const h of (sim.hz && sim.hz.active) || []) {
					if (!sim.playing && !wasPlaying && h.phase !== 'fin') { // (el corte llega en el paso siguiente al gol)
						 hzFail(`${tag}: ${h.kind} sigue en «${h.phase}» con el balón parado (${sim.state})`); bad = true; break; }
					const it = h.items;
					for (let i = 0; i < it.length; i++) {
						const a = it[i];
						if (![a.x, a.z].every(Number.isFinite)) { hzFail(`${tag}: NaN en una pieza de ${h.kind}`); bad = true; break; }
						if (h.kind !== 'Ola' && Math.abs(a.x) + a.r > HL - AREA + 1e-6) { hzFail(`${tag}: pieza de ${h.kind} dentro de un área (x=${a.x.toFixed(1)})`); bad = true; break; }
						if (Math.abs(a.z) + a.r > HW + 1e-6) { hzFail(`${tag}: pieza de ${h.kind} fuera de la cancha (z=${a.z.toFixed(1)})`); bad = true; break; }
						if (i % 2 === 1 && (Math.abs(a.x + it[i - 1].x) > 1e-6 || Math.abs(a.z + it[i - 1].z) > 1e-6)) { hzFail(`${tag}: las piezas de ${h.kind} no son pareja espejo`); bad = true; break; }
					}
					if (bad) break;
					if (h.kind === 'Ola' && h.len > HL - AREA) { hzFail(`${tag}: la ola entra en un área`); bad = true; }
					if (h.kind === 'Laser' && h.r > Math.min(HL - AREA, HW)) { hzFail(`${tag}: el láser entra en un área o pasa de la banda`); bad = true; }
					if (h.kind === 'Canones') for (const g of h.guns) if (Math.abs(g.x) + g.r > HL - AREA || Math.abs(g.x + h.guns[0].x * (g === h.guns[0] ? -1 : 1)) > 1e-6) { hzFail(`${tag}: cañón del peligro mal colocado`); bad = true; break; }
					if (bad) break;
				}
				if (bad) break;
				// Cañones fijos: parejas espejo, siempre fuera de las áreas.
				for (const P of (sim.hzGuns && sim.hzGuns.pairs) || []) {
					if (Math.abs(P.a.x + P.b.x) > 1e-6 || Math.abs(P.a.z + P.b.z) > 1e-6) { hzFail(`${tag}: los cañones fijos no son pareja espejo`); bad = true; break; }
					if (Math.abs(P.a.x) + P.a.r > HL - AREA) { hzFail(`${tag}: cañón fijo dentro de un área (x=${P.a.x.toFixed(1)})`); bad = true; break; }
				}
				if (bad) break;
				// Nadie atrapado: tiempo seguido tambaleándose o aturdido por peligros.
				for (const p of sim.players) {
					if (![p.x, p.z].every(Number.isFinite)) { hzFail(`${tag}: NaN en ${p.name}`); bad = true; break; }
					const r0 = p._hzCause && (p.state === 'Tambaleo' || p.stunUntil > sim.t) ? (run.get(p) || 0) + 1 / 60 : 0;
					run.set(p, r0); row.maxRun = Math.max(row.maxRun, r0);
				}
				if (bad) break;
				wasPlaying = nowPlaying;
			}
			if (sim.state !== 'Resultados') hzFail(`${tag}: el partido no termina`);
			const S = sim.hzStats || { started: {}, hits: {}, ballHits: {}, downTime: 0, maxPerPlayer: 0 };
			for (const k in S.started) row.started[k] = (row.started[k] || 0) + S.started[k];
			for (const k in S.hits) row.hits += S.hits[k];
			for (const k in S.ballHits) row.ball += S.ballHits[k];
			row.down += S.downTime; row.mins += frames / 3600; all.dodges += S.dodges || 0; row.maxPer = Math.max(row.maxPer, S.maxPerPlayer);
			all.hops += sim.hzGuns ? sim.hzGuns.hops : 0; all.blocked += sim.hzGuns ? sim.hzGuns.blocked : 0;
		}
		const kinds = C.Arcade.StadiumHazards.ByStadium[st];
		for (const k of kinds) if (!row.started[k]) hzFail(`U-16 ${st}: el peligro ${k} no ha salido nunca`);
		for (const k in row.started) if (!kinds.includes(k)) hzFail(`U-16 ${st}: ha salido ${k}, que no es de este estadio`);
		if (row.maxRun > 3) hzFail(`U-16 ${st}: alguien estuvo ${row.maxRun.toFixed(1)} s seguidos tambaleándose/aturdido por peligros`);
		if (row.maxPer > 4) hzFail(`U-16 ${st}: un mismo peligro tocó ${row.maxPer} veces al mismo jugador`);
		const nHz = Object.values(row.started).reduce((a, b) => a + b, 0);
		rows.push(row);
		all.hz += nHz; all.hits += row.hits; all.ball += row.ball; all.goals += row.goals; all.hzGoals += row.hzGoals; all.hzGoalsP += row.hzGoalsP; all.down += row.down; all.mins += row.mins;
		console.log(`U-16 ${st.padEnd(7)} ${kinds.map((k) => `${k} ×${row.started[k] || 0}`).join(' · ').padEnd(26)} ${(row.hits / nHz).toFixed(1)} golpes y ${(row.ball / nHz).toFixed(1)} al balón por peligro · goles del peligro ${row.hzGoals}+${row.hzGoalsP}/${row.goals} · ${(row.down / row.mins).toFixed(1)} s caído/aturdido por min · racha máx ${row.maxRun.toFixed(1)} s`);
	}
	const share = (all.hzGoals + all.hzGoalsP) / Math.max(1, all.goals);
	console.log(`U-16 total   ${all.hz} peligros · ${(all.hits / all.hz).toFixed(1)} golpes por peligro · ${(all.ball / all.hz).toFixed(1)} al balón · ${(all.dodges / all.hz).toFixed(1)} esquivas de bots · ${(100 * share).toFixed(0)} % de los goles nace de un peligro (${all.hzGoals} balón + ${all.hzGoalsP} rival tocado) · ${(all.down / all.mins).toFixed(1)} s caído/aturdido por minuto de juego · cañones fijos: ${(all.hops / (STADIUMS.length * 2 * HZ_SEEDS)).toFixed(1)} cambios de sitio por partido (${all.blocked} sin sitio)`);
	if (share > 0.2) hzFail(`U-16: demasiados goles nacen de un peligro (${(100 * share).toFixed(0)} %): deciden partidos`);
	if (all.hits / all.hz < 0.5) hzFail('U-16: los peligros casi no tocan a nadie (no se notan)');
	// [U-16 ritmo] Los cañones cambian de sitio en el turno del director, a la vez que las setas (uno por calma): ~4 por
	// partido, algo menos con los peligros automáticos de esta prueba ocupando la calma.
	if (all.hops < STADIUMS.length * 2 * HZ_SEEDS * 3) hzFail('U-16: los cañones fijos casi no cambian de sitio');
}
console.log(failures ? `✗ ${failures} fallo(s)` : '✓ simulador de la vista previa correcto');
process.exit(failures ? 1 : 0);
