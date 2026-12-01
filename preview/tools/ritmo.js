// [U-16] Analista de ritmo: ¿cuánto y cuándo interrumpe el aleatorio el juego? (petición del propietario, 1-dic-2026:
// «una estadística de qué tanto se están apareciendo los obstáculos, qué tanto está haciendo cada cosa… que no sea tanto
// de golpe… pero que sea competitiva»). Juega partidos de bots (sin navegador) en cada estadio y cancha y mide TODO lo
// que emite el simulador (`sim.on`), agrupado por categoría:
//   · frecuencia por minuto de juego, separación entre interrupciones (mín., p10, mediana), concurrencia (cuántas cosas a
//     la vez), juego limpio (tiempo sin nada especial) y la curva por fases del partido (tramos de 30 s);
//   · efecto en la competición: goles, diferencia, remontadas, goles nacidos de un evento (≤ 3 s después de un empujón
//     de evento sobre el goleador, el portero o el balón), posesiones y tiempo con jugadores caídos o aturdidos.
// Es genérico: cualquier evento nuevo (p. ej. los peligros de 04f_*.js) se clasifica solo:
//   · si su `data.cat` vale una categoría de CATS, se usa esa;
//   · «xxxWarn» abre un aviso, «xxx» lo dispara y «xxxEnd» lo cierra (si no hay End, dura data.duration o VENTANA s);
//   · cualquier otro nombre desconocido cuenta como «Peligro nuevo» y se lista aparte para clasificarlo aquí.
// Uso:
//   node preview/tools/ritmo.js [--n=6] [--estadios=Playa,Tejado] [--canchas=Amplio,Gigante] [--json=ruta.json]
//        [--svg=carpeta --lineas=Playa:Amplio:1,Tejado:Gigante:2] [--comparar=antes.json,despues.json]
//        [--base=docs/estudio/ritmo_base_u15.json] (director y tiempos de U-15) [--auto] (peligros de 04f con su reloj de pruebas)
// (genera preview/_sim.js con `python3 scripts/build_preview.py --sim`; los datos salen de preview/data.json).
'use strict';
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const args = Object.fromEntries(process.argv.slice(2).map((a) => { const m = a.match(/^--([^=]+)(?:=(.*))?$/); return m ? [m[1], m[2] === undefined ? true : m[2]] : [a, true]; }));

// ── Curva objetivo (docs/estudio/ESTADISTICA_ritmo.md §2) ───────────────────────────────────────────────────────
const OBJETIVO = {
	limpioMin: 0.55, // ≥ 55 % del tiempo de juego sin ningún aleatorio activo (aviso, dinámica, peligro, salto o efecto)
	interrMax: 3.5, // ≤ 3,5 interrupciones aleatorias por minuto de juego en total (media; con los peligros del estadio)
	directorMax: 2.5, // ≤ 2,5 por minuto de lo que reparte el director (dinámicas, saltos de obstáculos y artefactos)
	interrMaxTramo: 5.0, // ≤ 5 por minuto en cualquier tramo de 30 s (media de los partidos)
	conc3Max: 0.01, // 3 o más cosas aleatorias a la vez, menos del 1 % del tiempo
	separacionP10: 5, // el 10 % de las separaciones más cortas (sin las recogidas de artefacto), ≥ 5 s: nada «de golpe»
	inicioMax: 1.5, // primer tramo (0–30 s) tranquilo: ≤ 1,5 interrupciones/min
	finalMin: 1.15, // recta final (últimos 30 s): tiempo con dinámica grande ≥ 1,15 × el de la parte central
	eventoGolesMax: 0.15, // < 15 % de los goles nacidos de un evento (empujón al goleador o al portero ≤ 3 s antes)
	simetriaMax: 0.1, // empujones de fuentes neutrales repartidos ±10 % entre equipos (o dentro del ruido: ≤ 2σ)
	caidoMax: 0.02, // ≤ 2 % del tiempo-jugador caído, aturdido o lanzado por el aleatorio
};

if (args.comparar) { comparar(String(args.comparar).split(',')); process.exit(0); }

execFileSync('python3', [path.join(__dirname, '../../scripts/build_preview.py'), '--sim'], { stdio: 'ignore' });
// --base=docs/estudio/ritmo_base_u15.json: mismo motor de hoy, pero con el director (04e) y los tiempos del aleatorio de
// la revisión guardada en el archivo (para comparar antes/después sin mezclar cambios de otros).
function simBase(file) {
	const snap = JSON.parse(fs.readFileSync(file, 'utf8'));
	const src = fs.readFileSync(path.join(__dirname, '../_sim.js'), 'utf8');
	const old = execFileSync('git', ['show', `${snap.rev}:preview/src/04e_director.js`], { cwd: path.join(__dirname, '../..'), encoding: 'utf8' });
	const cur = fs.readFileSync(path.join(__dirname, '../src/04e_director.js'), 'utf8');
	if (!src.includes(cur)) throw new Error('preview/_sim.js no contiene 04e_director.js actual');
	function merge(a, b) { for (const [k, v] of Object.entries(b)) { if (v && typeof v === 'object' && !Array.isArray(v) && a[k] && typeof a[k] === 'object') merge(a[k], v); else a[k] = v; } return a; }
	const out = path.join(__dirname, '../_sim_base.js');
	fs.writeFileSync(out, src.replace(cur, () => old).replace('const window = { TB_DATA: ', () => `const __snap = ${JSON.stringify(snap.config)};\nconst __merge = ${merge.toString()};\nconst window = { TB_DATA: `).replace(/\n(const DATA = window\.TB_DATA;)/, (m, a) => `\n__merge(window.TB_DATA.config, __snap);\n${a}`));
	return out;
}
const { Sim, C } = require(args.base ? simBase(String(args.base)) : '../_sim.js');
const ARC = C.Arcade;

const N = Number(args.n || 6);
const STADIUMS = args.estadios ? String(args.estadios).split(',') : C.Stadiums.Order.slice();
const FIELDS = args.canchas ? String(args.canchas).split(',') : ['Amplio', 'Gigante'];
const DT = 1 / 60;
const VENTANA = 2; // s que dura un impacto instantáneo en la concurrencia
const GOL_VENTANA = 3; // s: gol «nacido de un evento» si el empujón fue como mucho 3 s antes
const TRAMO = 30; // s por tramo de la curva

// ── Categorías ──────────────────────────────────────────────────────────────────────────────────────────────────
// Aleatorio = lo que el jugador no elige y cambia el juego (cuenta en interrupciones, concurrencia y juego limpio).
const CATS = {
	Dinamica: { label: 'Dinámica grande', random: true },
	Artefacto: { label: 'Artefacto (efecto)', random: true },
	Peligro: { label: 'Peligro fijo del estadio (§3.23, a su hora)', random: true },
	PeligroTurno: { label: 'Peligro de estadio por turno (04f)', random: true },
	Obstaculo: { label: 'Obstáculo salta', random: true },
	Nuevo: { label: 'Peligro nuevo (sin clasificar)', random: true },
	Placa: { label: 'Placa de turbo cambia', random: false }, // sin choque: no interrumpe
	Terreno: { label: 'Terreno (setas, carretes, cañones fijos)', random: false },
	Habilidad: { label: 'Habilidad de un jugador', random: false },
	Balon: { label: 'Balón caliente', random: false },
	Jugadores: { label: 'Juego entre jugadores', random: false },
};
// Eventos del juego normal (no se miden como interrupción).
const NORMAL = new Set(['advantage', 'botRelease', 'botTakeover', 'comment', 'final', 'foul', 'go', 'goal', 'goldenGoal', 'halftime', 'kickoff', 'neutral', 'presentation', 'proposal', 'rectaFinal', 'results', 'sinBinEnd', 'swapped', 'bounce', 'catapult', 'catapultInterrupted', 'catapultStart', 'doubleTackle', 'flightCatch', 'gesture', 'grab', 'kick', 'land', 'pass', 'post', 'save', 'shove', 'steal', 'tackle', 'tackleStart', 'wallBounce', 'clearance', 'hurl', 'pass', 'passRequest', 'shot', 'bigKick', 'whiff', 'xballs', 'boostPad', 'rubberBounce']);
const CONSEC = new Set(['stun', 'fall', 'stumble']); // consecuencias: se atribuyen a su causa
const ART_DUR = (name) => { const D = ARC.Artifacts.List[name] || {}; return D.duration || 1; };
const LO = ARC.LiveObstacles;
const HOP_DUR = LO.Hop.warn + LO.Hop.fadeOut + LO.Hop.gone + LO.Hop.fadeIn;

// ── Un partido ──────────────────────────────────────────────────────────────────────────────────────────────────
function jugar(stadium, field, seed) {
	const sim = new Sim({ watch: true, seed, level: ['Pelusa', 'Boton', 'Hilo', 'Aguja'][seed % 4], stadium, halfDur: C.Match.HalfDuration, fieldSize: field, hazardsAuto: !!args.auto });
	const half = sim.halfDur;
	const buf = [];
	sim.on((k, d) => buf.push([k, d]));
	const R = {
		stadium, field, seed, playTime: 0, events: {}, sub: {}, unknown: {}, interr: [], intByCat: {}, windows: [],
		concHist: [0, 0, 0, 0, 0], cleanFrames: 0, frames: 0, cleanRuns: [], goals: [], score: null, maxDeficit: null,
		poss: 0, down: {}, downTeam: { A: 0, B: 0 }, pushes: { A: 0, B: 0 }, pushByCat: {}, ballPush: {}, bins: [], golden: false,
		abil: { A: 0, B: 0 }, pushTeamCat: {}, artTeam: { A: 0, B: 0 }, retoTeam: { A: 0, B: 0 }, hz: [],
	};
	const open = new Map(); // ventanas abiertas: clave → { cat, sub, t0, until }
	let mt = 0; // reloj del partido (0–300 y, en gol de oro, más)
	const openWin = (key, cat, sub, until) => {
		if (!open.has(key)) {
			open.set(key, { cat, sub, t0: mt, until: until === undefined ? Infinity : until });
			if (CATS[cat] && CATS[cat].random) addInterr(cat, sub);
		} else if (until !== undefined) open.get(key).until = Math.max(open.get(key).until === Infinity ? 0 : open.get(key).until, until);
	};
	const closeWin = (key, at) => { const w = open.get(key); if (!w) return; if (at !== undefined && at > mt) { w.until = at; return; } open.delete(key); R.windows.push({ cat: w.cat, sub: w.sub, t0: w.t0, t1: mt }); };
	const addInterr = (cat, sub) => { R.interr.push({ t: mt, cat, sub }); R.intByCat[cat] = (R.intByCat[cat] || 0) + 1; };
	const count = (cat, sub) => { R.events[cat] = (R.events[cat] || 0) + 1; const k = cat + ' · ' + sub; R.sub[k] = (R.sub[k] || 0) + 1; };
	// Último empujón por jugador y al balón: { cat, sub, t }
	const lastPush = new Map(); let ballLast = null;
	const cause = new Map(); // causa del estado actual (caído/aturdido/lanzado) de cada jugador
	let lastHolderTeam = null, cleanRun = 0;
	const keeperOf = (team) => sim.players.find((p) => p.team === team && p.role === 'Ancla');

	// Clasifica un evento: { cat, sub, mode: 'warn'|'start'|'end'|'instant'|'ignore', key }
	function clasifica(k, d, frame) {
		if (d && d.cat && CATS[d.cat]) return { cat: d.cat, sub: d.kind || d.name || k, mode: 'instant', key: d.cat + ':' + k };
		switch (k) {
			case 'mutatorWarn': return { cat: 'Dinamica', sub: 'Balón ' + d.name, mode: 'warn', key: 'Balon' };
			case 'mutator': return { cat: 'Dinamica', sub: 'Balón ' + d.name, mode: 'start', key: 'Balon' };
			case 'mutatorEnd': return { cat: 'Dinamica', sub: 'Balón', mode: 'end', key: 'Balon' };
			case 'eventWarn': return { cat: 'Dinamica', sub: 'Evento ' + d.name, mode: 'warn', key: 'Evento' };
			case 'arenaEvent': return { cat: 'Dinamica', sub: 'Evento ' + d.name, mode: 'start', key: 'Evento' };
			case 'arenaEventEnd': return { cat: 'Dinamica', sub: 'Evento', mode: 'end', key: 'Evento' };
			case 'fieldChallengeWarn': return { cat: 'Dinamica', sub: 'Reto ' + d.name, mode: 'warn', key: 'Reto' };
			case 'fieldChallenge': return { cat: 'Dinamica', sub: 'Reto ' + d.name, mode: 'start', key: 'Reto' };
			case 'fieldChallengeEnd': return { cat: 'Dinamica', sub: 'Reto ' + d.name, mode: 'end', key: 'Reto' };
			case 'artifactSpawn': return { cat: 'Dinamica', sub: 'Artefacto ' + d.name, mode: 'warn', key: 'ArtefactoCampo' };
			case 'artifactGone': return { cat: 'Dinamica', sub: 'Artefacto (nadie lo coge)', mode: 'end', key: 'ArtefactoCampo' };
			case 'artifact': return { cat: 'Artefacto', sub: d.name, mode: 'instant', key: 'ArtefactoEfecto', dur: ART_DUR(d.name) };
			case 'strikeWarn': case 'lavaBurn': case 'lavaBall': return { cat: 'Dinamica', sub: 'efecto ' + k, mode: 'effect' };
			case 'lightning':
				if (d.from) return { cat: 'Habilidad', sub: 'Rayo', mode: 'effect' };
				if (d.ground) return { cat: 'Dinamica', sub: 'efecto rayo (Tormenta)', mode: 'effect' };
				return { cat: 'Artefacto', sub: 'efecto rayo (Tormenta)', mode: 'effect' };
			case 'quake':
				if (d.p) return { cat: 'Habilidad', sub: 'Terremoto', mode: 'effect' };
				return sim.evt && sim.evt.name === 'Terremoto' ? { cat: 'Dinamica', sub: 'efecto Terremoto', mode: 'effect' } : { cat: 'Artefacto', sub: 'efecto Terremoto', mode: 'effect' };
			case 'hazardWarn': if (d.kind === 'Pista' || d.kind === 'Geiser') return { cat: 'Jugadores', sub: 'Pista (decorado)', mode: 'ignore' }; return { cat: 'Peligro', sub: d.kind, mode: 'warn', key: 'Peligro:' + d.kind };
			case 'hazard': if (d.kind === 'Pista' || d.kind === 'Geiser') return { cat: 'Jugadores', sub: 'Pista (decorado)', mode: 'ignore' }; return { cat: 'Peligro', sub: d.kind, mode: 'fire', key: 'Peligro:' + d.kind, dur: Math.max(1.5, (d.e && d.e.duration) || 0) };
			case 'geyserWarn': return { cat: 'Peligro', sub: 'Geiser', mode: 'warn', key: 'Peligro:Geiser' };
			case 'geyser': return { cat: 'Peligro', sub: 'Geiser', mode: 'fire', key: 'Peligro:Geiser', dur: 1.5 };
			// Saltos de obstáculos: los que empiezan en el mismo fotograma (setas + cañones) son UN momento.
			case 'obstacleHop': return d.L && d.L.kind === 'pad' ? { cat: 'Placa', sub: 'placa', mode: 'instant', key: 'Placa', dur: LO.Hop.fadeOut + LO.Hop.fadeIn } : { cat: 'Obstaculo', sub: (d.L && d.L.kind) || 'obstáculo', mode: 'instant', key: 'Hop@' + sim.t.toFixed(4), dur: HOP_DUR };
			case 'cannonHop': return { cat: 'Obstaculo', sub: 'cañón', mode: 'instant', key: 'Hop@' + sim.t.toFixed(4), dur: HOP_DUR };
			// Peligros de estadio de 04f_peligros.js (U-16): aviso → activo → fin, con golpes.
			case 'hazardWarn2': return { cat: 'PeligroTurno', sub: d.h.kind, mode: 'warn', key: 'Peligro2:' + d.h.id };
			case 'hazardStart2': return { cat: 'PeligroTurno', sub: d.h.kind, mode: 'start', key: 'Peligro2:' + d.h.id };
			case 'hazardEnd2': return { cat: 'PeligroTurno', sub: d.h.kind, mode: 'end', key: 'Peligro2:' + d.h.id };
			case 'hazardHit2': return { cat: 'PeligroTurno', sub: 'golpe ' + d.h.kind, mode: 'effect' };
			case 'bumper': return sim.evt && sim.evt.obstacles && sim.evt.obstacles.includes(d.o) ? { cat: 'Dinamica', sub: 'efecto Obstáculos', mode: 'effect' } : { cat: 'Terreno', sub: 'seta', mode: 'effect' };
			case 'spool': return { cat: 'Terreno', sub: 'carrete', mode: 'effect' };
			case 'cannon': return (sim.evCannons || []).some((c) => Math.abs(c.x - d.x) < 1e-6 && Math.abs(c.z - d.z) < 1e-6) ? { cat: 'Dinamica', sub: 'efecto Cañones', mode: 'effect' } : { cat: 'Terreno', sub: 'cañón fijo', mode: 'effect' };
			case 'ability': case 'abilityFail': return { cat: 'Habilidad', sub: d.name, mode: k === 'ability' ? 'effect' : 'ignore' };
			case 'rocket': case 'swap': case 'magicPass': case 'wallBlock': case 'bounceUp': return { cat: 'Habilidad', sub: k, mode: 'effect' };
			case 'hotBall': case 'hotWarn': return { cat: 'Balon', sub: k, mode: k === 'hotBall' ? 'effect' : 'ignore' };
		}
		if (NORMAL.has(k) || CONSEC.has(k)) return { cat: 'Jugadores', sub: k, mode: 'ignore' };
		// Genérico (peligros nuevos de 04f_*.js u otros): Warn / disparo / End.
		R.unknown[k] = (R.unknown[k] || 0) + 1;
		const base = k.replace(/(Warn|Aviso|End|Fin)$/, '');
		if (/(Warn|Aviso)$/.test(k)) return { cat: 'Nuevo', sub: base, mode: 'warn', key: 'Nuevo:' + base };
		if (/(End|Fin)$/.test(k)) return { cat: 'Nuevo', sub: base, mode: 'end', key: 'Nuevo:' + base };
		if (open.has('Nuevo:' + base)) return { cat: 'Nuevo', sub: base, mode: 'fire', key: 'Nuevo:' + base, dur: (d && d.duration) || VENTANA };
		return { cat: 'Nuevo', sub: base, mode: 'instant', key: 'Nuevo:' + base, dur: (d && d.duration) || VENTANA };
	}
	// Causa de una alteración (aturdido / caído / lanzado / tambaleo) de un jugador en este fotograma.
	function causaDe(p, frame) {
		const refs = (d) => d && (d.p === p || d.q === p || d.P === p);
		for (const [k, d, c] of frame) if (refs(d) && !CONSEC.has(k) && c.mode !== 'ignore' && c.cat !== 'Jugadores' && !(c.cat === 'Habilidad' && d.p === p && k !== 'stun')) return c;
		for (const [k, d, c] of frame) {
			if (!refs(d)) continue;
			if (k === 'stun') {
				if (d.kind === 'rayo') { const l = frame.find(([kk]) => kk === 'lightning'); if (l) return l[2]; return { cat: 'Habilidad', sub: 'rayo' }; }
				if (d.kind === 'terremoto') { const q = frame.find(([kk]) => kk === 'quake'); if (q) return q[2]; return { cat: 'Artefacto', sub: 'terremoto' }; }
				if (d.kind === 'hielo') return frame.some(([kk]) => kk === 'artifact') ? { cat: 'Artefacto', sub: 'Copo' } : { cat: 'Habilidad', sub: 'Congelar' };
				if (d.kind === 'peligro') return { cat: 'PeligroTurno', sub: 'peligro' };
				return { cat: 'Habilidad', sub: d.kind };
			}
			if (k === 'fall') {
				if (d.why === 'aterrizaje') { const lp = cause.get(p) || lastPush.get(p); return lp && sim.t - lp.st < 4 ? lp : { cat: 'Jugadores', sub: 'aterrizaje' }; }
				if (['embestida', 'arrollado', 'placaje_area'].includes(d.why)) return { cat: 'Habilidad', sub: d.why };
				return { cat: 'Jugadores', sub: d.why };
			}
			if (k === 'stumble') {
				if (d.why === 'ola') return { cat: 'Peligro', sub: 'Ola' };
				if (d.why === 'peligro') return { cat: 'PeligroTurno', sub: 'peligro' };
				if (d.why === 'seta') return { cat: 'Terreno', sub: 'seta' };
				if (d.why === 'terremoto') { const q = frame.find(([kk]) => kk === 'quake'); return q ? q[2] : { cat: 'Dinamica', sub: 'terremoto' }; }
				return { cat: 'Jugadores', sub: d.why };
			}
			if (c.mode !== 'ignore' && c.cat !== 'Jugadores') return c;
		}
		// Sin referencia directa (géiser, cañones del Tejado, peligros nuevos…): lo que haya pasado en este fotograma.
		const order = ['Peligro', 'PeligroTurno', 'Nuevo', 'Dinamica', 'Artefacto', 'Obstaculo', 'Terreno', 'Habilidad'];
		for (const cat of order) { const f = frame.find(([, , c]) => c.cat === cat && c.mode !== 'ignore' && c.mode !== 'end'); if (f) return f[2]; }
		return { cat: 'Jugadores', sub: 'juego' };
	}

	let prev = sim.players.map((p) => ({ stun: false, down: false, flying: false }));
	let pb = { vx: 0, vy: 0, vz: 0, free: true };
	while (sim.state !== 'Resultados' && sim.t < 900) {
		sim.step(DT);
		const playing = sim.playing;
		mt = sim.golden ? 2 * half + sim.goldenT : sim.clock.elapsed;
		if (sim.golden) R.golden = true;
		// Eventos del fotograma.
		const frame = buf.map(([k, d]) => [k, d, clasifica(k, d)]);
		buf.length = 0;
		for (const [k, d, c] of frame) {
			if (k === 'goal') continue;
			if (c.mode === 'ignore') continue;
			count(c.cat, c.sub);
			if (k === 'ability' && d.p) R.abil[d.p.team]++;
			if (k === 'artifact' && d.p) R.artTeam[d.p.team]++;
			if (k === 'fieldChallengeEnd' && d.done) R.retoTeam[d.team]++;
			if (c.mode === 'warn') openWin(c.key, c.cat, c.sub);
			else if (c.mode === 'start') openWin(c.key, c.cat, c.sub); // ya abierta por el aviso (si lo hubo)
			else if (c.mode === 'end') closeWin(c.key);
			else if (c.mode === 'fire') { if (!open.has(c.key)) openWin(c.key, c.cat, c.sub); closeWin(c.key, mt + c.dur); R.hz.push({ t: mt, sub: c.sub }); }
			else if (c.mode === 'instant') {
				if (c.key === 'ArtefactoEfecto') closeWin('ArtefactoCampo');
				if (CATS[c.cat].random || c.cat === 'Placa') { const w = open.get(c.key); if (w && w.t0 === mt) continue; if (w) closeWin(c.key); openWin(c.key, c.cat, c.sub, mt + c.dur); }
			}
		}
		// Ventanas con hora de cierre.
		for (const [key, w] of [...open]) if (w.until !== Infinity && mt >= w.until) { open.delete(key); R.windows.push({ cat: w.cat, sub: w.sub, t0: w.t0, t1: w.until }); }
		// Alteraciones de cada jugador.
		sim.players.forEach((p, i) => {
			const now = { stun: sim.isStunned(p) || p.state === 'Tambaleo', down: p.down, flying: p.state === 'Lanzado' && !(p.flight && p.flight.launcher) }; // aturdido o tambaleándose · caído · lanzado sin catapulta
			const was = prev[i];
			const started = (now.stun && !was.stun) || (now.down && !was.down) || (now.flying && !was.flying);
			const stumbled = frame.some(([k, d]) => k === 'stumble' && d.p === p);
			if (started || stumbled) {
				const c = Object.assign({ st: sim.t, mt }, causaDe(p, frame));
				if (started) cause.set(p, c);
				if (c.cat !== 'Jugadores' && c.cat !== 'Habilidad' && c.cat !== 'Balon') {
					lastPush.set(p, c);
					R.pushByCat[c.cat] = (R.pushByCat[c.cat] || 0) + 1;
					if (CATS[c.cat].random && c.cat !== 'Artefacto') { R.pushes[p.team]++; const pc = R.pushTeamCat[c.cat + ' ' + c.sub] || (R.pushTeamCat[c.cat + ' ' + c.sub] = { A: 0, B: 0 }); pc[p.team]++; }
				}
			}
			if ((now.stun || now.down || now.flying) && playing) {
				const c = cause.get(p) || { cat: 'Jugadores' };
				R.down[c.cat] = (R.down[c.cat] || 0) + DT;
				if (CATS[c.cat] && CATS[c.cat].random) R.downTeam[p.team] += DT;
			} else if (!(now.stun || now.down || now.flying)) cause.delete(p);
			prev[i] = now;
		});
		// Empujones al balón: cambio brusco de velocidad estando suelto, en un fotograma con un evento no de jugadores.
		const b = sim.ball, free = !b.holder;
		if (free && pb.free && playing) {
			const dv = Math.hypot(b.vx - pb.vx, b.vz - pb.vz, Math.max(0, b.vy - pb.vy) * (b.vy - pb.vy > 4 ? 1 : 0));
			if (dv > 12 && !frame.some(([k]) => ['kick', 'bigKick', 'shot', 'pass', 'clearance', 'save', 'wallBounce', 'post', 'bounce'].includes(k))) {
				const order = ['Peligro', 'PeligroTurno', 'Nuevo', 'Dinamica', 'Artefacto', 'Obstaculo', 'Terreno'];
				for (const cat of order) {
					const f = frame.find(([, , c]) => c.cat === cat && c.mode !== 'ignore' && c.mode !== 'end');
					if (f) { ballLast = Object.assign({ st: sim.t, mt }, f[2]); R.ballPush[cat] = (R.ballPush[cat] || 0) + 1; break; }
				}
			}
		}
		pb = { vx: b.vx, vy: b.vy, vz: b.vz, free };
		// Goles.
		for (const [k, d] of frame) {
			if (k !== 'goal') continue;
			const team = d.team, gk = keeperOf(team === 'A' ? 'B' : 'A');
			const recent = (c) => c && sim.t - c.st <= GOL_VENTANA && CATS[c.cat] && CATS[c.cat].random;
			const recentT = (c) => c && sim.t - c.st <= GOL_VENTANA && c.cat === 'Terreno';
			const sc = d.scorer && !d.own ? lastPush.get(d.scorer) : null, kp = gk ? lastPush.get(gk) : null;
			const activos = [...open.values()].filter((w) => CATS[w.cat] && CATS[w.cat].random && w.cat !== 'Placa').map((w) => w.sub);
			R.goals.push({ t: mt, team, own: !!d.own, scoreA: d.scoreA, scoreB: d.scoreB,
				evento: recent(sc) ? 'goleador:' + sc.sub : recent(kp) ? 'portero:' + kp.sub : null,
				balon: recent(ballLast) ? ballLast.sub : null,
				terreno: recentT(sc) || recentT(kp) || recentT(ballLast) ? 'terreno' : null,
				activos });
		}
		if (!playing) continue;
		// Posesión.
		if (b.holder && b.holder.team !== lastHolderTeam) { if (lastHolderTeam) R.poss++; lastHolderTeam = b.holder.team; }
		// Concurrencia y juego limpio (solo el aleatorio).
		let n = 0;
		for (const w of open.values()) if (CATS[w.cat] && CATS[w.cat].random) n++;
		R.concHist[Math.min(4, n)]++;
		R.frames++; R.playTime += DT;
		if (n === 0) { R.cleanFrames++; cleanRun += DT; } else if (cleanRun > 0) { R.cleanRuns.push(cleanRun); cleanRun = 0; }
		const bi = Math.floor(mt / TRAMO);
		const B = R.bins[bi] || (R.bins[bi] = { time: 0, interr: 0, clean: 0, conc: 0 });
		B.time += DT; if (n === 0) B.clean += DT; B.conc += n * DT;
		for (const w of open.values()) if (w.cat === 'Dinamica' || w.cat === 'PeligroTurno') { B.dyn = (B.dyn || 0) + DT; break; }
	}
	if (cleanRun > 0) R.cleanRuns.push(cleanRun);
	for (const [, w] of open) R.windows.push({ cat: w.cat, sub: w.sub, t0: w.t0, t1: mt });
	for (const it of R.interr) { const bi = Math.floor(it.t / TRAMO), B = R.bins[bi] || (R.bins[bi] = { time: 0, interr: 0, clean: 0, conc: 0 }); B.interr++; B.cats = B.cats || {}; B.cats[it.cat] = (B.cats[it.cat] || 0) + 1; }
	R.score = { A: sim.score.A, B: sim.score.B };
	R.maxDeficit = { A: sim.maxDeficit.A, B: sim.maxDeficit.B };
	R.duration = mt;
	return R;
}

// ── Estadística ─────────────────────────────────────────────────────────────────────────────────────────────────
const q = (arr, f) => { if (!arr.length) return NaN; const s = arr.slice().sort((a, b) => a - b); return s[Math.min(s.length - 1, Math.max(0, Math.floor(f * (s.length - 1) + 0.5)))]; };
function gaps(list) { // separación entre interrupciones (las del mismo fotograma cuentan como una)
	const ts = list.map((x) => x.t).sort((a, b) => a - b), out = [];
	for (let i = 1; i < ts.length; i++) { const g = ts[i] - ts[i - 1]; if (g > 0.05) out.push(g); }
	return out;
}
function resumen(rs) {
	const n = rs.length, mins = rs.reduce((a, r) => a + r.playTime, 0) / 60;
	const S = { partidos: n, minutos: +(mins / n).toFixed(2) };
	const byCat = {}; for (const r of rs) for (const [k, v] of Object.entries(r.intByCat)) byCat[k] = (byCat[k] || 0) + v;
	S.interrPorMin = +(rs.reduce((a, r) => a + r.interr.length, 0) / mins).toFixed(2);
	S.interrPorCat = Object.fromEntries(Object.entries(byCat).map(([k, v]) => [k, +(v / mins).toFixed(2)]));
	const ev = {}; for (const r of rs) for (const [k, v] of Object.entries(r.events)) ev[k] = (ev[k] || 0) + v;
	S.eventosPorMin = Object.fromEntries(Object.entries(ev).sort((a, b) => b[1] - a[1]).map(([k, v]) => [k, +(v / mins).toFixed(2)]));
	const sub = {}; for (const r of rs) for (const [k, v] of Object.entries(r.sub)) sub[k] = (sub[k] || 0) + v;
	S.detallePorPartido = Object.fromEntries(Object.entries(sub).sort((a, b) => b[1] - a[1]).map(([k, v]) => [k, +(v / n).toFixed(2)]));
	const g = rs.flatMap((r) => gaps(r.interr));
	S.separacion = { min: +q(g, 0).toFixed(2), p10: +q(g, 0.1).toFixed(2), mediana: +q(g, 0.5).toFixed(2) };
	const g2 = rs.flatMap((r) => gaps(r.interr.filter((x) => x.cat !== 'Artefacto')));
	S.separacionProgramada = { min: +q(g2, 0).toFixed(2), p10: +q(g2, 0.1).toFixed(2), mediana: +q(g2, 0.5).toFixed(2) };
	S.directorPorMin = +(rs.reduce((a, r) => a + r.interr.filter((x) => x.cat === 'Dinamica' || x.cat === 'PeligroTurno' || x.cat === 'Obstaculo' || x.cat === 'Artefacto').length, 0) / mins).toFixed(2);
	const fr = rs.reduce((a, r) => a + r.frames, 0), hist = [0, 1, 2, 3, 4].map((i) => rs.reduce((a, r) => a + r.concHist[i], 0) / fr);
	S.concurrencia = { '0': +hist[0].toFixed(3), '1': +hist[1].toFixed(3), '2': +hist[2].toFixed(3), '3+': +(hist[3] + hist[4]).toFixed(3), max: Math.max(...rs.map((r) => r.concHist.reduce((m, v, i) => (v ? i : m), 0))) };
	S.limpio = +(rs.reduce((a, r) => a + r.cleanFrames, 0) / fr).toFixed(3);
	const runs = rs.flatMap((r) => r.cleanRuns);
	S.rachaLimpia = { mediana: +q(runs, 0.5).toFixed(1), p90: +q(runs, 0.9).toFixed(1) };
	// Curva por tramos de 30 s (reloj del partido).
	const nb = Math.max(...rs.map((r) => r.bins.length));
	S.curva = [];
	for (let i = 0; i < nb; i++) {
		const bs = rs.map((r) => r.bins[i]).filter((b) => b && b.time > 1);
		if (bs.length < n * 0.3) continue;
		const tt = bs.reduce((a, b) => a + b.time, 0);
		S.curva.push({ desde: i * TRAMO, interrPorMin: +(bs.reduce((a, b) => a + b.interr, 0) / (tt / 60)).toFixed(2), limpio: +(bs.reduce((a, b) => a + b.clean, 0) / tt).toFixed(2), conc: +(bs.reduce((a, b) => a + b.conc, 0) / tt).toFixed(2), dinamica: +(bs.reduce((a, b) => a + (b.dyn || 0), 0) / tt).toFixed(2), porCat: Object.fromEntries(Object.keys(CATS).map((k) => [k, +(bs.reduce((a, b) => a + ((b.cats || {})[k] || 0), 0) / (tt / 60)).toFixed(2)]).filter(([, v]) => v > 0)), partidos: bs.length });
	}
	// Competición.
	const goals = rs.flatMap((r) => r.goals);
	S.goles = +(goals.length / n).toFixed(2);
	S.diferencia = +(rs.reduce((a, r) => a + Math.abs(r.score.A - r.score.B), 0) / n).toFixed(2);
	S.empates = +(rs.filter((r) => r.score.A === r.score.B).length / n).toFixed(2);
	S.golDeOro = +(rs.filter((r) => r.golden).length / n).toFixed(2);
	S.ajustados = +(rs.filter((r) => Math.abs(r.score.A - r.score.B) <= 1).length / n).toFixed(2);
	const winners = rs.filter((r) => r.score.A !== r.score.B);
	S.remontadas = +(winners.filter((r) => r.maxDeficit[r.score.A > r.score.B ? 'A' : 'B'] > 0).length / Math.max(1, winners.length)).toFixed(2);
	S.victorias = { A: rs.filter((r) => r.score.A > r.score.B).length, B: rs.filter((r) => r.score.B > r.score.A).length };
	const gE = goals.filter((x) => x.evento), gB = goals.filter((x) => !x.evento && x.balon), gT = goals.filter((x) => !x.evento && !x.balon && x.terreno);
	S.golesEvento = +(gE.length / Math.max(1, goals.length)).toFixed(3); // empujón de evento al goleador o al portero
	S.golesEventoBalon = +((gE.length + gB.length) / Math.max(1, goals.length)).toFixed(3); // …o al balón
	S.golesTerreno = +(gT.length / Math.max(1, goals.length)).toFixed(3);
	S.golesEventoEquipo = { A: gE.filter((x) => x.team === 'A').length, B: gE.filter((x) => x.team === 'B').length };
	S.golesConDinamica = +(goals.filter((x) => x.activos.some((s) => /^(Balón|Evento|Reto)/.test(s))).length / Math.max(1, goals.length)).toFixed(3);
	S.posesiones = +(rs.reduce((a, r) => a + r.poss, 0) / n).toFixed(1);
	const pt = rs.reduce((a, r) => a + r.playTime, 0) * 8; // tiempo-jugador
	const down = {}; for (const r of rs) for (const [k, v] of Object.entries(r.down)) down[k] = (down[k] || 0) + v;
	S.caidoPorPartido = Object.fromEntries(Object.entries(down).sort((a, b) => b[1] - a[1]).map(([k, v]) => [k, +(v / n).toFixed(1)]));
	S.caidoAleatorio = +(Object.entries(down).filter(([k]) => CATS[k] && CATS[k].random).reduce((a, [, v]) => a + v, 0) / pt).toFixed(3);
	S.caidoTotal = +(Object.values(down).reduce((a, v) => a + v, 0) / pt).toFixed(3);
	const pushes = { A: 0, B: 0 }, downT = { A: 0, B: 0 }, ab = { A: 0, B: 0 }, art = { A: 0, B: 0 }, ret = { A: 0, B: 0 };
	for (const r of rs) for (const t of ['A', 'B']) { pushes[t] += r.pushes[t]; downT[t] += r.downTeam[t]; ab[t] += r.abil[t]; art[t] += r.artTeam[t]; ret[t] += r.retoTeam[t]; }
	const ptc = {}; for (const r of rs) for (const [k, v] of Object.entries(r.pushTeamCat)) { ptc[k] = ptc[k] || { A: 0, B: 0 }; ptc[k].A += v.A; ptc[k].B += v.B; }
	S.simetria = { porFuente: ptc, empujones: pushes, caidoEvento: { A: +(downT.A / n).toFixed(1), B: +(downT.B / n).toFixed(1) }, habilidades: ab, artefactos: art, retos: ret };
	const pbc = {}; for (const r of rs) for (const [k, v] of Object.entries(r.pushByCat)) pbc[k] = (pbc[k] || 0) + v;
	S.empujonesPorPartido = Object.fromEntries(Object.entries(pbc).map(([k, v]) => [k, +(v / n).toFixed(1)]));
	const bp = {}; for (const r of rs) for (const [k, v] of Object.entries(r.ballPush)) bp[k] = (bp[k] || 0) + v;
	S.balonEmpujadoPorPartido = Object.fromEntries(Object.entries(bp).map(([k, v]) => [k, +(v / n).toFixed(1)]));
	const unk = {}; for (const r of rs) for (const [k, v] of Object.entries(r.unknown)) unk[k] = (unk[k] || 0) + v;
	S.sinClasificar = unk;
	return S;
}
// ¿Cumple la curva objetivo?
function veredicto(S) {
	const mid = S.curva.filter((c) => (c.desde >= 60 && c.desde < 150) || (c.desde >= 180 && c.desde < 240)); // parte central de cada mitad (sin su primer minuto)
	const midD = mid.reduce((a, c) => a + c.dinamica, 0) / Math.max(1, mid.length);
	const ini = S.curva.find((c) => c.desde === 0), fin = S.curva.find((c) => c.desde === 270);
	const maxTramo = Math.max(...S.curva.filter((c) => c.desde < 300).map((c) => c.interrPorMin));
	const E = S.simetria.empujones, tot = E.A + E.B, asym = tot ? Math.abs(E.A - E.B) / tot : 0, symOk = asym <= OBJETIVO.simetriaMax || Math.abs(E.A - E.B) <= 2 * Math.sqrt(tot);
	return [
		['Juego limpio', `${(S.limpio * 100).toFixed(0)} %`, `≥ ${Math.round(OBJETIVO.limpioMin * 100)} %`, S.limpio >= OBJETIVO.limpioMin],
		['Interrupciones aleatorias / min (total)', S.interrPorMin.toFixed(2), `≤ ${OBJETIVO.interrMax}`, S.interrPorMin <= OBJETIVO.interrMax],
		['…de ellas, del director / min', S.directorPorMin.toFixed(2), `≤ ${OBJETIVO.directorMax}`, S.directorPorMin <= OBJETIVO.directorMax],
		['Peor tramo de 30 s (interr./min)', maxTramo.toFixed(2), `≤ ${OBJETIVO.interrMaxTramo}`, maxTramo <= OBJETIVO.interrMaxTramo],
		['3 o más a la vez (% del tiempo)', `${(S.concurrencia['3+'] * 100).toFixed(1)} %`, `< ${OBJETIVO.conc3Max * 100} %`, S.concurrencia['3+'] < OBJETIVO.conc3Max],
		['Separación p10 (s, sin recogidas)', S.separacionProgramada.p10.toFixed(1), `≥ ${OBJETIVO.separacionP10}`, S.separacionProgramada.p10 >= OBJETIVO.separacionP10],
		['Primer tramo (0–30 s, interr./min)', ini ? ini.interrPorMin.toFixed(2) : '—', `≤ ${OBJETIVO.inicioMax}`, !!ini && ini.interrPorMin <= OBJETIVO.inicioMax],
		['Recta final: dinámica activa / parte central', fin ? (fin.dinamica / midD).toFixed(2) : '—', `≥ ${OBJETIVO.finalMin}`, !!fin && fin.dinamica / midD >= OBJETIVO.finalMin],
		['Goles nacidos de un evento', `${(S.golesEvento * 100).toFixed(1)} %`, `< ${OBJETIVO.eventoGolesMax * 100} %`, S.golesEvento < OBJETIVO.eventoGolesMax],
		['Simetría de empujones neutrales', `${(asym * 100).toFixed(1)} % (${E.A}/${E.B})`, `≤ ${OBJETIVO.simetriaMax * 100} % o ≤ 2σ`, symOk],
		['Tiempo-jugador fuera por el aleatorio', `${(S.caidoAleatorio * 100).toFixed(1)} %`, `≤ ${OBJETIVO.caidoMax * 100} %`, S.caidoAleatorio <= OBJETIVO.caidoMax],
	];
}

// ── Línea de tiempo (SVG) ───────────────────────────────────────────────────────────────────────────────────────
function svg(r) {
	const W = 1200, X0 = 170, end = Math.max(300, Math.ceil(r.duration / 30) * 30), sx = (t) => X0 + ((W - X0 - 20) * t) / end;
	const rows = [['Dinamica', 'Dinámica grande', '#7b4fd6'], ['PeligroTurno', 'Peligro por turno', '#b0306a'], ['Artefacto', 'Artefacto (efecto)', '#e08a00'], ['Peligro', 'Peligro fijo (§3.23)', '#d33'], ['Nuevo', 'Peligro nuevo', '#a0a'], ['Obstaculo', 'Obstáculo salta', '#2a8'], ['Placa', 'Placa cambia', '#7cc']];
	const H = 40 + rows.length * 28 + 110;
	let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" font-family="sans-serif" font-size="12">`;
	s += `<rect width="${W}" height="${H}" fill="#fff"/><text x="10" y="20" font-size="14" font-weight="bold">${r.stadium} · ${r.field} · semilla ${r.seed} — ${r.score.A}–${r.score.B}${r.golden ? ' (gol de oro)' : ''}</text>`;
	for (let t = 0; t <= end; t += 30) s += `<line x1="${sx(t)}" y1="30" x2="${sx(t)}" y2="${H - 20}" stroke="#eee"/><text x="${sx(t) - 8}" y="${H - 6}" fill="#666">${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}</text>`;
	s += `<line x1="${sx(150)}" y1="30" x2="${sx(150)}" y2="${H - 20}" stroke="#999" stroke-dasharray="4 3"/>`;
	rows.forEach(([cat, label, col], i) => {
		const y = 40 + i * 28;
		s += `<text x="10" y="${y + 14}">${label}</text>`;
		for (const w of r.windows.filter((w) => w.cat === cat)) {
			const x0 = sx(w.t0), x1 = Math.max(x0 + 2, sx(Math.min(w.t1, end)));
			s += `<rect x="${x0.toFixed(1)}" y="${y}" width="${(x1 - x0).toFixed(1)}" height="20" fill="${col}" fill-opacity="0.75"><title>${w.sub} ${w.t0.toFixed(0)}–${w.t1.toFixed(0)} s</title></rect>`;
			if (x1 - x0 > 40 && cat === 'Dinamica') s += `<text x="${x0 + 3}" y="${y + 14}" fill="#fff" font-size="10">${w.sub.replace(/^(Balón|Evento|Reto|Artefacto) /, '')}</text>`;
		}
	});
	// Concurrencia (escalera) y goles.
	const y0 = 40 + rows.length * 28 + 10;
	s += `<text x="10" y="${y0 + 30}">Cosas a la vez</text>`;
	const pts = [];
	for (let t = 0; t <= r.duration; t += 0.5) { const n = r.windows.filter((w) => CATS[w.cat].random && w.t0 <= t && w.t1 > t).length; pts.push(`${sx(t).toFixed(1)},${(y0 + 50 - n * 14).toFixed(1)}`); }
	s += `<polyline points="${pts.join(' ')}" fill="none" stroke="#333" stroke-width="1.5"/>`;
	for (let k = 0; k <= 3; k++) s += `<text x="${X0 - 14}" y="${y0 + 54 - k * 14}" fill="#999" font-size="9">${k}</text>`;
	s += `<text x="10" y="${y0 + 82}">Goles</text>`;
	for (const g of r.goals) s += `<circle cx="${sx(g.t)}" cy="${y0 + 78}" r="7" fill="${g.team === 'A' ? '#e2483d' : '#3d8ee2'}" stroke="${g.evento ? '#000' : 'none'}" stroke-width="2"><title>${g.scoreA}–${g.scoreB}${g.evento ? ' · evento: ' + g.evento : ''}</title></circle>`;
	s += `<text x="${X0}" y="${y0 + 100}" fill="#666" font-size="10">rojo = Tomate (A) · azul = Cielo (B) · borde negro = gol nacido de un evento</text>`;
	return s + '</svg>';
}

// ── Informe en consola ──────────────────────────────────────────────────────────────────────────────────────────
function imprime(titulo, S) {
	console.log(`\n## ${titulo} (${S.partidos} partidos, ${S.minutos} min de juego por partido)`);
	console.log(`interrupciones aleatorias ${S.interrPorMin}/min · ${JSON.stringify(S.interrPorCat)}`);
	console.log(`separación mín ${S.separacion.min} s · p10 ${S.separacion.p10} s · mediana ${S.separacion.mediana} s · sin recogidas de artefacto: mín ${S.separacionProgramada.min} s, p10 ${S.separacionProgramada.p10} s · director ${S.directorPorMin}/min`);
	console.log(`a la vez: 0=${(S.concurrencia['0'] * 100).toFixed(0)} % 1=${(S.concurrencia['1'] * 100).toFixed(0)} % 2=${(S.concurrencia['2'] * 100).toFixed(0)} % 3+=${(S.concurrencia['3+'] * 100).toFixed(1)} % (máx ${S.concurrencia.max}) · juego limpio ${(S.limpio * 100).toFixed(0)} % · rachas limpias mediana ${S.rachaLimpia.mediana} s, p90 ${S.rachaLimpia.p90} s`);
	console.log(`curva: ${S.curva.map((c) => `${c.desde}s ${c.interrPorMin}/min ${Math.round(c.limpio * 100)}% din ${Math.round(c.dinamica * 100)}%`).join(' | ')}`);
	console.log(`goles ${S.goles} · dif ${S.diferencia} · ajustados ${(S.ajustados * 100).toFixed(0)} % · empates ${(S.empates * 100).toFixed(0)} % · remontadas ${(S.remontadas * 100).toFixed(0)} % · victorias ${JSON.stringify(S.victorias)}`);
	console.log(`goles de evento ${(S.golesEvento * 100).toFixed(1)} % (con balón ${(S.golesEventoBalon * 100).toFixed(1)} %, terreno ${(S.golesTerreno * 100).toFixed(1)} %) ${JSON.stringify(S.golesEventoEquipo)} · con dinámica activa ${(S.golesConDinamica * 100).toFixed(0)} % · posesiones ${S.posesiones}`);
	console.log(`fuera de juego (s/partido): ${JSON.stringify(S.caidoPorPartido)} · aleatorio ${(S.caidoAleatorio * 100).toFixed(1)} % · total ${(S.caidoTotal * 100).toFixed(1)} %`);
	console.log(`empujones/partido ${JSON.stringify(S.empujonesPorPartido)} · balón empujado ${JSON.stringify(S.balonEmpujadoPorPartido)} · simetría ${JSON.stringify(S.simetria)}`);
	if (Object.keys(S.sinClasificar).length) console.log(`SIN CLASIFICAR: ${JSON.stringify(S.sinClasificar)}`);
}

function comparar([a, b]) {
	const A = JSON.parse(fs.readFileSync(a, 'utf8')), B = JSON.parse(fs.readFileSync(b, 'utf8'));
	const rowsOf = (S) => veredicto(S);
	console.log('| Medida | Antes | Después | Objetivo |\n|---|---|---|---|');
	const ra = rowsOf(A.total), rb = rowsOf(B.total);
	ra.forEach((r, i) => console.log(`| ${r[0]} | ${r[1]} ${r[3] ? '✓' : '✗'} | ${rb[i][1]} ${rb[i][3] ? '✓' : '✗'} | ${r[2]} |`));
	const extra = [['Goles por partido', (S) => S.goles], ['Diferencia media', (S) => S.diferencia], ['Partidos ajustados (≤ 1)', (S) => `${(S.ajustados * 100).toFixed(0)} %`], ['Remontadas', (S) => `${(S.remontadas * 100).toFixed(0)} %`], ['Posesiones', (S) => S.posesiones], ['Goles con evento o balón empujado', (S) => `${(S.golesEventoBalon * 100).toFixed(1)} %`], ['Goles con dinámica grande activa', (S) => `${(S.golesConDinamica * 100).toFixed(0)} %`], ['Separación mediana (s)', (S) => S.separacion.mediana], ['Racha limpia mediana (s)', (S) => S.rachaLimpia.mediana], ['Máx. a la vez', (S) => S.concurrencia.max], ['2 a la vez', (S) => `${(S.concurrencia['2'] * 100).toFixed(1)} %`]];
	for (const [l, f] of extra) console.log(`| ${l} | ${f(A.total)} | ${f(B.total)} | |`);
	console.log('\n| Tramo | Antes interr./min · limpio | Después interr./min · limpio |\n|---|---|---|');
	A.total.curva.forEach((c, i) => { const d = B.total.curva[i]; if (d) console.log(`| ${Math.floor(c.desde / 60)}:${String(c.desde % 60).padStart(2, '0')} | ${c.interrPorMin} · ${Math.round(c.limpio * 100)} % | ${d.interrPorMin} · ${Math.round(d.limpio * 100)} % |`); });
	console.log('\n| Estadio | Antes interr./min · limpio · goles evento | Después |\n|---|---|---|');
	for (const k of Object.keys(A.porEstadio)) { const x = A.porEstadio[k], y = B.porEstadio[k]; if (y) console.log(`| ${k} | ${x.interrPorMin} · ${Math.round(x.limpio * 100)} % · ${(x.golesEvento * 100).toFixed(0)} % | ${y.interrPorMin} · ${Math.round(y.limpio * 100)} % · ${(y.golesEvento * 100).toFixed(0)} % |`); }
}

// ── Principal ───────────────────────────────────────────────────────────────────────────────────────────────────
const all = [], lineas = new Set(String(args.lineas || '').split(',').filter(Boolean));
const t0 = Date.now();
for (const field of FIELDS) for (const st of STADIUMS) for (let s = 1; s <= N; s++) {
	const r = jugar(st, field, s);
	all.push(r);
	// --pares: lista las interrupciones (sin recogidas de artefacto) a menos de 3 s una de otra.
	if (args.pares) { const L = r.interr.filter((x) => x.cat !== 'Artefacto'); for (let i = 1; i < L.length; i++) if (L[i].t - L[i - 1].t < 3 && L[i].t - L[i - 1].t > 0.05) console.log(`  ${st} ${field} ${s} · ${L[i - 1].t.toFixed(1)} ${L[i - 1].cat}/${L[i - 1].sub} → +${(L[i].t - L[i - 1].t).toFixed(1)} s ${L[i].cat}/${L[i].sub}`); }
	if (args.svg && lineas.has(`${st}:${field}:${s}`)) { fs.mkdirSync(String(args.svg), { recursive: true }); fs.writeFileSync(path.join(String(args.svg), `ritmo_${args.etiqueta || 'linea'}_${st}_${field}_${s}.svg`), svg(r)); }
}
const total = resumen(all);
const porCancha = Object.fromEntries(FIELDS.map((f) => [f, resumen(all.filter((r) => r.field === f))]));
const porEstadio = Object.fromEntries(STADIUMS.map((s) => [s, resumen(all.filter((r) => r.stadium === s))]));
for (const f of FIELDS) imprime(`Cancha ${f}`, porCancha[f]);
imprime('TOTAL', total);
console.log('\n### Por estadio');
for (const s of STADIUMS) { const S = porEstadio[s]; console.log(`${s.padEnd(7)} ${S.interrPorMin}/min · limpio ${(S.limpio * 100).toFixed(0)} % · 3+ ${(S.concurrencia['3+'] * 100).toFixed(1)} % · p10 ${S.separacion.p10} s · goles ${S.goles} · evento ${(S.golesEvento * 100).toFixed(0)} % · fuera aleatorio ${(S.caidoAleatorio * 100).toFixed(1)} % · ${JSON.stringify(S.interrPorCat)}`); }
console.log('\n### Curva objetivo');
for (const [l, v, o, ok] of veredicto(total)) console.log(`${ok ? '✓' : '✗'} ${l}: ${v} (objetivo ${o})`);
console.log(`\n${all.length} partidos en ${((Date.now() - t0) / 1000).toFixed(0)} s`);
if (args.json) { fs.mkdirSync(path.dirname(String(args.json)), { recursive: true }); fs.writeFileSync(String(args.json), JSON.stringify({ fecha: new Date().toISOString(), n: N, total, porCancha, porEstadio, objetivo: OBJETIVO }, null, 1)); }
