// ═══════════════════════════════════════════════════════════════════════════
// [U-12] «Autojugador»: un personaje que juega la vista previa como una persona (prompt 24, QA y rendimiento).
// Petición del propietario (30-nov-2026): «genera un personaje para que al jugar vea si realmente se mantienen esos
// obstáculos, esa dinámica se mantiene».
//
// Qué hace
//   1. Referencia sin navegador: partidos de bots contra bots (preview/_sim.js) en la cancha de U-09 (escala 2), en la
//      Amplio (escala 3) y en la Gigante (escala 4), con las mismas medidas que simtest.js.
//   2. Partidos del autojugador en Chromium (Playwright): elige cancha, estadio y posición en las preferencias, pulsa
//      «Jugar» y «Listo» y juega con el TECLADO de la página (W A S D, Shift, Espacio, E, F, V, Q/Z/X/C) y el botón de
//      velocidad ×2/×4 de la barra. Su «cerebro» lee window.__tb (estado del partido) para decidir, pero nunca llama a la
//      lógica del juego: todas sus acciones son teclas o clics. Mientras juega, un medidor de solo lectura engancha
//      sim.step y view.frame para comprobar los obstáculos vivos, la movilidad del balón, al humano y la cámara.
//   3. Rendimiento: FPS, triángulos, llamadas de dibujo y memoria en escritorio (1280 × 720) y en móvil emulado
//      (Pixel 5, con toque) en las dos canchas, y un tramo de juego en el móvil con el joystick táctil (toques reales).
//   4. Capturas en docs/personajes/informes/img/U12_auto_*.png y datos en docs/personajes/informes/U12_autojugador.json.
//   Sale con código 1 si alguna comprobación falla (la lista sale al final).
//
// Uso:  node preview/tools/autojugador.js
//   Variables (todas opcionales):
//     PARTIDOS="Amplio:Playa,Amplio:Volcan,Amplio:Selva,Gigante:Playa,Gigante:Nieve,Gigante:Disco"  canchas y estadios
//                      (PARTIDOS=ninguno ESCALA2=0: solo la fase de rendimiento)
//     ESCALA2=1        añade un partido en la Amplio forzada a escala 2 (la cancha de U-09) para comparar (0 = no)
//     MITAD=60         segundos por mitad (60 = «Corta» de la interfaz)
//     VELOCIDAD=4      velocidad de la simulación con el botón ×1/×2/×4 de la barra (1, 2 o 4). Con SwiftShader
//                      (2–3 FPS) ×4 = una decisión cada 0,4 s de partido; con GPU, ×1 o ×2 dan reflejos humanos.
//     PUBLICO=0        oculta el público mientras juega (solo para ir más rápido con SwiftShader; las capturas y la
//                      fase de rendimiento lo llevan siempre). PUBLICO=1 lo deja visible.
//     RENDIMIENTO=1    fase de rendimiento (0 = no)   MOVIL=1   tramo de juego táctil en el móvil (0 = no)
//     REFERENCIA=1     referencia de bots sin navegador (0 = no)   SEMILLAS=6  partidos de bots por cancha
//     NO_BUILD=1       no regenera preview/trapoball_preview.html (por defecto: python3 scripts/build_preview.py)
//     THREE_JS=/ruta/three.min.js   sirve three.js r128 sin red (si no, se descarga de cdnjs)
//     SALIDA=/carpeta  carpeta de las capturas (por defecto docs/personajes/informes/img)
//     DATOS=/ruta.json archivo de datos (por defecto docs/personajes/informes/U12_autojugador.json)
//   Requiere Playwright con Chromium (require('playwright'); si no lo encuentra: NODE_PATH=$(npm root -g)).
//   Con SwiftShader (sin GPU) la página va a 2–5 FPS: un partido «Corto» tarda 3–5 min. Todo el paso: 30–40 min.
// ═══════════════════════════════════════════════════════════════════════════
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
let playwright;
try { playwright = require('playwright'); } catch (e) { playwright = require(path.join(execFileSync('npm', ['root', '-g']).toString().trim(), 'playwright')); }
const { chromium, devices } = playwright;

const ROOT = path.resolve(__dirname, '..', '..');
const OUT_IMG = process.env.SALIDA || path.join(ROOT, 'docs/personajes/informes/img');
const OUT_JSON = process.env.DATOS || path.join(ROOT, 'docs/personajes/informes/U12_autojugador.json');
const env = (k, d) => (process.env[k] === undefined || process.env[k] === '' ? d : process.env[k]);
const PARTIDOS = env('PARTIDOS', 'Amplio:Playa,Amplio:Volcan,Amplio:Selva,Gigante:Playa,Gigante:Nieve,Gigante:Disco').split(',').filter((s) => s && s !== 'ninguno').map((s) => s.split(':'));
const MITAD = +env('MITAD', 60), VELOCIDAD = +env('VELOCIDAD', 4), PUBLICO = env('PUBLICO', '0') === '1';
const ESCALA2 = env('ESCALA2', '1') === '1', RENDIMIENTO = env('RENDIMIENTO', '1') === '1', MOVIL = env('MOVIL', '1') === '1';
const REFERENCIA = env('REFERENCIA', '1') === '1', SEMILLAS = +env('SEMILLAS', 6);
const ROLE = 'Delantero';

// Umbrales de las comprobaciones (los que no salen del Config).
const U = {
	visualTol: 0.5, // studs: desfase máximo entre la malla y el obstáculo de la simulación
	driftMin: 20, // studs/min: lo mínimo que tiene que derivar una seta
	// [U-17 · P-159] Desde U-16 los saltos los reparte el director, uno por calma (antes cada seta saltaba con su reloj: ~20
	// por partido «Corto»). Se pide una media de al menos uno por partido en la tanda; un partido suelto puede no tener
	// ninguno (en el Tejado los cañones del §3.23 cada 20 s dejan menos calmas libres).
	hopsMin: 1, // saltos de setas por partido «Corto», de media en la tanda
	ballOnScreen: 0.85, // fracción del tiempo de juego con el balón dentro de la pantalla (cámara al balón)
	trapped: 2.0, // s: si el humano empuja contra un obstáculo sin avanzar más de esto, está atrapado
	crowdMax: 3.2, // jugadores a < 12 studs del balón (media), como simtest.js
	overlapPerMatch: 6, // empujones al coserse por partido, como simtest.js
	// QA-51 (Bloqueante, [HIP]): ≥ 30 FPS; ≈ 130.000 triángulos; < 150 MB; < 250 llamadas de dibujo. Se aplica al móvil.
	qa51: { tri: 130000 * 1.15, calls: 250, memMB: 150 },
};

const fails = [];
const fail = (m) => { fails.push(m); console.log('  ✗ ' + m); };
const r1 = (x) => Math.round(x * 10) / 10, r2 = (x) => Math.round(x * 100) / 100;

// ───────────────────────────────────────────────────────────────────────────
// 1. Referencia sin navegador (bots contra bots), mismas medidas que simtest.js
// ───────────────────────────────────────────────────────────────────────────
function referencia() {
	execFileSync('python3', [path.join(ROOT, 'scripts/build_preview.py'), '--sim'], { stdio: 'ignore' });
	delete require.cache[require.resolve('../_sim.js')];
	const { Sim, C } = require('../_sim.js');
	const STADIUMS = ['Playa', 'Nieve', 'Tejado', 'Luna', 'Volcan', 'Disco', 'Marino', 'Selva'];
	const out = {};
	const amplio = C.Field.PlaySizes.Amplio.scale;
	for (const [name, field, scale] of [['U-09 (escala 2)', 'Amplio', 2], ['Amplio (escala 3)', 'Amplio', amplio], ['Gigante (escala 4)', 'Gigante', C.Field.PlaySizes.Gigante.scale]]) {
		C.Field.PlaySizes.Amplio.scale = field === 'Amplio' ? scale : amplio;
		const m = { mins: 0, ballDist: 0, poss: 0, spread: 0, spreadN: 0, crowd: 0, crowdN: 0, goals: 0, hops: 0, padHops: 0, spool: 0, overlap: 0, n: 0 };
		for (let seed = 1; seed <= SEMILLAS; seed++) {
			const sim = new Sim({ watch: true, seed, level: 'Boton', stadium: STADIUMS[seed % 8], halfDur: MITAD, fieldSize: field });
			let lastTeam = null, pbx = sim.ball.x, pbz = sim.ball.z, frames = 0;
			while (sim.state !== 'Resultados' && sim.t < 900) {
				sim.step(1 / 60);
				const b = sim.ball;
				if (sim.playing) {
					frames++; m.ballDist += Math.hypot(b.x - pbx, b.z - pbz);
					if (b.holder && b.holder.team !== lastTeam) { if (lastTeam) m.poss++; lastTeam = b.holder.team; }
					if (frames % 30 === 0) sample(sim, m);
				}
				pbx = b.x; pbz = b.z;
			}
			m.mins += frames / 3600; m.goals += sim.log.goals; m.n++;
			const st = sim.u12Stats; m.hops += st.hops; m.padHops += st.padHops; m.spool += st.spoolHits; m.overlap += st.overlapBad;
		}
		out[name] = { partidos: m.n, balonStudsMin: Math.round(m.ballDist / m.mins), posesionesMin: r1(m.poss / m.mins), companeroCercano: r1(m.spread / Math.max(1, m.spreadN)), cercaBalon: r2(m.crowd / Math.max(1, m.crowdN)), golesPartido: r1(m.goals / m.n), saltosPartido: r1(m.hops / m.n), placasPartido: r1(m.padHops / m.n), carretePartido: r1(m.spool / m.n), empujonesPartido: r1(m.overlap / m.n) };
		console.log(`  ${name.padEnd(20)} ${JSON.stringify(out[name])}`);
	}
	C.Field.PlaySizes.Amplio.scale = amplio;
	return out;
}
// Reparto (igual que simtest.js): distancia al compañero más cercano (sin porteros) y jugadores a < 12 studs del balón.
function sample(sim, m) {
	const b = sim.ball, out = sim.players.filter((p) => p.state !== 'Expulsado' && p.role !== 'Portero' && p.role !== 'Ancla');
	for (const p of out) { let nn = 1e9; for (const q of out) if (q !== p && q.team === p.team) nn = Math.min(nn, Math.hypot(p.x - q.x, p.z - q.z)); if (nn < 1e9) { m.spread += nn; m.spreadN++; } }
	m.crowd += sim.players.filter((p) => Math.hypot(p.x - b.x, p.z - b.z) < 12).length; m.crowdN++;
}

// ───────────────────────────────────────────────────────────────────────────
// 2. Medidor de solo lectura (se ejecuta DENTRO de la página): engancha sim.step y view.frame
// ───────────────────────────────────────────────────────────────────────────
// Se pasa como texto a la página: no puede usar nada de fuera.
function instalarMedidor(cfg) {
	const G = window.__tb, sim = G.sim, v = G.view, C = G.dbg.C, THREE = G.dbg.THREE;
	const HL = G.dbg.HL, HW = G.dbg.HW, F = C.Field, LO = C.Arcade.LiveObstacles, BR = C.Ball.Diameter / 2;
	const hyp = Math.hypot;
	const A = window.__aj = {
		cfg, HL, HW, fails: [], failN: {}, shots: {}, shotWant: new Set(cfg.shots || []),
		m: { steps: 0, playSteps: 0, frames: 0, playFrames: 0, ballDist: 0, poss: 0, spread: 0, spreadN: 0, crowd: 0, crowdN: 0,
			drift: { seta: 0, poste: 0 }, driftT: { seta: 0, poste: 0 }, hops: 0, hopsPoste: 0, padHops: 0, padMoved: 0, padMovedMin: 1e9,
			markOk: 0, markMiss: 0, markLead: [], markOff: [], anchorOff: [], passBall: 0, passPlayer: 0, passHuman: 0, solidBall: 0, solidPlayer: 0, bounceMoved: 0, bounceHuman: 0,
			spoolHits: 0, spoolHitsPlayer: 0, spoolFlips: 0, spoolReach: [], onPlayerAtStitch: 0, overlapBad: 0,
			camBall: 0, camHuman: 0, camN: 0, visMax: 0, visBad: 0, visHiddenBad: 0, visChecks: 0,
			touches: 0, chase: [], chaseFail: 0, trapped: 0, trappedMax: 0, stuckWalls: 0, humanBumper: 0, humanSpool: 0,
			tri: 0, calls: 0, infoN: 0, goals: 0 },
	};
	const m = A.m;
	const bad = (k, msg) => { A.failN[k] = (A.failN[k] || 0) + 1; if (A.failN[k] <= 3) A.fails.push(msg + ` (t=${sim.t.toFixed(1)})`); };
	const lim = (r) => ({ x: HL - F.AreaDepth - r + 0.5, z: HW - LO.Hop.edgeMargin / 2 - r + 0.5 });
	const obstOf = () => { const out = []; for (const L of sim.live) if (L.kind !== 'pad') out.push(L.a, L.b); return out; };
	// Eventos (solo se escuchan).
	sim.on((k, d) => {
		if (k === 'bumper' && d && d.o) {
			if (d.o.solid === false) bad('choqueNoSolido', `un obstáculo no sólido (${d.o.phase}) ha rebotado algo`);
			if (d.o._ajMoved) m.bounceMoved++;
			if (d.p && d.p === sim.human) m.humanBumper++;
		}
		if (k === 'spool' && d) { if (d.p) { m.spoolHitsPlayer++; if (d.p === sim.human) m.humanSpool++; } else m.spoolHits++; if (A.shotWant.has('carrete') && !A.shots.carrete && !d.p) A.pendingShot = { name: 'carrete', x: d.x, z: d.z, r: 3.4, until: sim.t + 0.5 }; }
		if (k === 'goal') m.goals++;
	});
	// Estado por obstáculo: { px, pz, ax, az, phase, hop }
	const prev = new Map(), spoolSt = new Map();
	let lastTeam = null, pbx = sim.ball.x, pbz = sim.ball.z, prePlayers = [], chaseT0 = null, trapT = 0, wallT = 0, lastTouchMe = false;
	const step0 = sim.step.bind(sim);
	sim.step = function (dt) {
		prePlayers = sim.players.filter((p) => p.state !== 'Expulsado').map((p) => ({ x: p.x, z: p.z }));
		const r = step0(dt);
		try { medirPaso(dt); } catch (e) { bad('medidor', 'error del medidor: ' + e.message); }
		return r;
	};
	function medirPaso(dt) {
		m.steps++;
		const b = sim.ball, t = sim.t, me = sim.human;
		const playing = sim.playing;
		if (playing) m.playSteps++;
		// ── Obstáculos vivos (también con el juego parado: los saltos siguen su reloj durante un gol o un saque) ──
		for (const L of sim.live) {
			if (Math.abs(L.a.x + L.b.x) > 1e-6 || Math.abs(L.a.z + L.b.z) > 1e-6) bad('espejo', `la pareja ${L.kind} no está en espejo`);
			if (L.kind !== 'pad') {
				const l = lim(L.r);
				if (Math.abs(L.a.x) > l.x) bad('area', `${L.kind} dentro de un área (x=${L.a.x.toFixed(1)})`);
				if (Math.abs(L.a.z) > l.z) bad('banda', `${L.kind} pegado a la banda (z=${L.a.z.toFixed(1)})`);
			}
			let P = prev.get(L);
			if (!P) { P = { x: L.a.x, z: L.a.z, ax: L.ax, az: L.az, hop: null, rec: null, phase: L.a.phase }; prev.set(L, P); }
			// Salto nuevo: el sitio elegido estaba libre (jugadores y balón a clearPlayer + r) y fuera de las áreas.
			if (L.hop && L.hop !== P.hop) {
				const to = L.hop;
				if (L.kind === 'pad') m.padHops++; else if (L.kind === 'poste') m.hopsPoste++; else m.hops++;
				if (L.kind !== 'pad') {
					const need = LO.Hop.clearPlayer + L.r - 1.0; // 1 stud de margen: lo que se mueve un jugador en un paso
					for (const q of prePlayers) for (const s of [1, -1]) if (hyp(q.x - s * to.x, q.z - s * to.z) < need) bad('saltoEncima', `${L.kind} elige un sitio encima de un jugador (${hyp(q.x - s * to.x, q.z - s * to.z).toFixed(1)} studs)`);
					const l = lim(L.r);
					if (Math.abs(to.x) > l.x) bad('saltoArea', `${L.kind} salta dentro de un área (x=${to.x.toFixed(1)})`);
					P.rec = { t0: t, kind: L.kind, seen: { a: null, b: null }, last: { a: null, b: null }, frames: 0 };
					L.a._ajRec = L.b._ajRec = P.rec;
					if (A.shotWant.has('aviso') && !A.shots.aviso && L.kind === 'seta') A.pendingShot = { name: 'aviso', x: to.x, z: to.z, r: L.r, until: t + LO.Hop.warn * 0.8, also: { x: L.a.x, z: L.a.z } };
				}
			}
			P.hop = L.hop;
			// Deriva: lo que se mueve sin contar el salto (el ancla ax/az no cambia).
			if (L.drift && L.ax === P.ax && L.az === P.az) { m.drift[L.kind] = (m.drift[L.kind] || 0) + hyp(L.a.x - P.x, L.a.z - P.z); m.driftT[L.kind] = (m.driftT[L.kind] || 0) + dt; }
			if (L.ax !== P.ax || L.az !== P.az) {
				if (L.kind === 'pad') { const dd = hyp(L.ax - P.ax, L.az - P.az); m.padMoved++; m.padMovedMin = Math.min(m.padMovedMin, dd); }
				else { L.a._ajMoved = L.b._ajMoved = true; }
			}
			// Fases: al empezar a coserse, ¿hay alguien encima? Al volver a sólido, cierra el registro del salto.
			const ph = L.a.phase;
			if (L.kind !== 'pad' && ph !== P.phase) {
				if (ph === 'Cosiendo') {
					// La marca tiene que estar donde sale de verdad (el sitio nuevo más la deriva de ese momento).
					if (P.rec) for (const [k, o] of [['a', L.a], ['b', L.b]]) {
						const q = P.rec.last[k];
						if (!q) continue;
						const d = hyp(o.x - q.x, o.z - q.z), tol = A.cfg.visualTol + Math.SQRT2 * LO.Drift.speed * (t - q.t) + 0.3; // la deriva va como mucho a √2 · speed (x y z a la vez)
						m.markOff.push(d); m.anchorOff.push(hyp(o.x - (k === 'a' ? L.hop.x : -L.hop.x), o.z - (k === 'a' ? L.hop.z : -L.hop.z)));
						if (d > tol) bad('marcaSitio', `${L.kind}: reaparece a ${d.toFixed(1)} studs de su marca de aviso`);
					}
					for (const o of [L.a, L.b]) for (const p of sim.players) if (p.state !== 'Expulsado' && hyp(p.x - o.x, p.z - o.z) < o.r + 0.5) m.onPlayerAtStitch++;
					if (A.shotWant.has('cosiendo') && !A.shots.cosiendo && L.kind === 'seta') A.pendingShot = { name: 'cosiendo', x: L.a.x, z: L.a.z, r: L.r, until: t + LO.Hop.fadeIn * 0.9 };
				}
				if (ph === 'Solido' && P.rec) {
					const R = P.rec;
					const t1 = R.t0 + LO.Hop.warn + LO.Hop.fadeOut + LO.Hop.gone; // empieza a coserse
					if (R.frames >= 2) { if (R.seen.a !== null && R.seen.b !== null) { m.markOk++; m.markLead.push(t1 - Math.max(R.seen.a, R.seen.b)); } else { m.markMiss++; bad('marca', `${L.kind}: no se vio la marca de aviso antes de reaparecer (a: ${R.seen.a !== null}, b: ${R.seen.b !== null})`); } }
					P.rec = null; L.a._ajRec = L.b._ajRec = null;
				}
			}
			P.phase = ph; P.x = L.a.x; P.z = L.a.z; P.ax = L.ax; P.az = L.az;
		}
		// Choques: no sólido = se atraviesa; sólido = nadie se queda dentro (solo con el balón en juego).
		if (playing) for (const o of obstOf()) {
			const db = hyp(b.x - o.x, b.z - o.z), low = !b.holder && b.y - BR < (o.h || 6);
			if (o.solid === false) {
				if (low && db < o.r) { if (!o._ajPassB) { o._ajPassB = true; m.passBall++; } } else o._ajPassB = false;
				for (const p of sim.players) if (p.state !== 'Expulsado' && hyp(p.x - o.x, p.z - o.z) < o.r * 0.8) { const k = '_ajPass' + p.id; if (!o[k]) { o[k] = true; m.passPlayer++; if (p === sim.human) m.passHuman++; } }
			} else {
				for (const p of sim.players) o['_ajPass' + p.id] = false;
				if (o.phase === 'Solido' || o.phase === 'Aviso' || o.phase === undefined) {
					if (low && db < (o.r + BR) * 0.5) bad('dentroBalon', `el balón está dentro de un obstáculo sólido (${db.toFixed(1)} studs)`), m.solidBall++;
					for (const p of sim.players) if (p.state !== 'Expulsado' && p.y < 4 && hyp(p.x - o.x, p.z - o.z) < o.r * 0.5) { bad('dentroJugador', `${p.name} está dentro de un obstáculo sólido`); m.solidPlayer++; }
				}
			}
		}
		// Carretes: de banda a banda, rebotan y siguen en espejo.
		for (const s of sim.features.spools || []) {
			if (s.mirrorOf) { if (Math.abs(s.x + s.mirrorOf.x) > 1e-6 || Math.abs(s.z + s.mirrorOf.z) > 1e-6) bad('espejoCarrete', 'carrete fuera de espejo'); continue; }
			let S = spoolSt.get(s); if (!S) { S = { zmin: s.z, zmax: s.z, dir: s.dir, flips: 0, lim: HW - LO.Hop.edgeMargin - s.r }; spoolSt.set(s, S); }
			S.zmin = Math.min(S.zmin, s.z); S.zmax = Math.max(S.zmax, s.z); if (s.dir !== S.dir) { S.flips++; m.spoolFlips++; S.dir = s.dir; }
			if (!b.holder && b.y - BR < s.r * 2 && hyp(b.x - s.x, b.z - s.z) < (s.r + BR) * 0.5) { bad('dentroCarrete', 'el balón está dentro de un carrete'); m.solidBall++; }
		}
		// ── Movilidad del balón y reparto (como simtest.js) ──
		if (!playing) { pbx = b.x; pbz = b.z; chaseT0 = null; return; }
		m.ballDist += hyp(b.x - pbx, b.z - pbz); pbx = b.x; pbz = b.z;
		if (b.holder && b.holder.team !== lastTeam) { if (lastTeam) m.poss++; lastTeam = b.holder.team; }
		if (m.playSteps % 30 === 0) {
			const out = sim.players.filter((p) => p.state !== 'Expulsado' && p.role !== 'Portero' && p.role !== 'Ancla');
			for (const p of out) { let nn = 1e9; for (const q of out) if (q !== p && q.team === p.team) nn = Math.min(nn, hyp(p.x - q.x, p.z - q.z)); if (nn < 1e9) { m.spread += nn; m.spreadN++; } }
			m.crowd += sim.players.filter((p) => hyp(p.x - b.x, p.z - b.z) < 12).length; m.crowdN++;
		}
		// ── El humano: tiempo hasta tocar el balón disputado y si algo lo atrapa ──
		if (me) {
			// Toque = el balón pasa a sus manos o él pasa a ser el último en tocarlo.
			const touchNow = (b.holder === me && A._holder !== me) || (b.lastTouch === me && A._last !== me);
			A._holder = b.holder; A._last = b.lastTouch;
			if (touchNow) m.touches++;
			// Persecución: empieza cuando el balón queda suelto o lo gana el rival; acaba cuando lo toca él (se mide el
			// tiempo) o cuando lo gana un compañero (no cuenta).
			const disputed = !b.holder || b.holder.team !== me.team;
			if (chaseT0 === null && disputed && !touchNow && b.holder !== me) chaseT0 = t;
			else if (chaseT0 !== null) {
				if (touchNow) { m.chase.push(t - chaseT0); chaseT0 = null; }
				else if (!disputed) { m.chaseFail++; chaseT0 = null; }
			}
			const wants = me.in && hyp(me.in.dx, me.in.dz) > 0.5, slow = me.speed < 1.5 && !me.down && me.state !== 'Lanzado';
			let nearObst = false;
			for (const o of obstOf().concat(sim.features.spools || [])) if (o.solid !== false && hyp(me.x - o.x, me.z - o.z) < o.r + 3.5) nearObst = true;
			if (wants && slow && nearObst) { trapT += dt; if (trapT > A.cfg.trapped && !A._trapCounted) { A._trapCounted = true; m.trapped++; bad('atrapado', `el humano lleva ${trapT.toFixed(1)} s empujando contra un obstáculo sin moverse (${me.x.toFixed(0)}, ${me.z.toFixed(0)})`); } m.trappedMax = Math.max(m.trappedMax, trapT); }
			else { trapT = 0; A._trapCounted = false; }
			const nearWall = Math.abs(me.z) > HW - 3 || Math.abs(me.x) > HL - 3;
			if (wants && slow && nearWall) { wallT += dt; if (wallT > 2 && !A._wallCounted) { A._wallCounted = true; m.stuckWalls++; } } else { wallT = 0; A._wallCounted = false; }
		}
	}
	// ── Cada fotograma: mallas donde está la simulación, marcas de aviso, cámara, renderer.info ──
	const frame0 = v.frame.bind(v), V3 = new THREE.Vector3();
	const onScreen = (x, y, z) => { V3.set(x, y, z).project(v.camera); return V3.z < 1 && Math.abs(V3.x) <= 1 && Math.abs(V3.y) <= 1; };
	v.frame = function (dt, input) {
		frame0(dt, input);
		try { medirFotograma(); } catch (e) { bad('medidor', 'error del medidor (fotograma): ' + e.message); }
	};
	function medirFotograma() {
		m.frames++;
		const info = v.renderer.info.render; m.tri += info.triangles; m.calls += info.calls; m.infoN++;
		const b = sim.ball, me = sim.human;
		if (sim.playing) m.playFrames++;
		if (sim.playing && me && v.camMode !== 'side' && !v.goalCam) { m.camN++; if (onScreen(b.x, b.y, b.z)) m.camBall++; if (onScreen(me.x, me.y + 2, me.z)) m.camHuman++; }
		const chk = (dx, dz, what) => { const d = hyp(dx, dz); m.visChecks++; m.visMax = Math.max(m.visMax, d); if (d > A.cfg.visualTol) { m.visBad++; bad('visual', `${what}: la malla está a ${d.toFixed(2)} studs del obstáculo`); } };
		for (const k of (v.u9 && v.u9.bumpers) || []) {
			const s = k.s; chk(k.g.position.x - s.x, k.g.position.z - s.z, 'seta');
			// No sólida: la malla se encoge con su visibilidad (alpha); ausente, no se ve.
			if (s.solid === false && k.g.visible && k.g.scale.y > Math.max(0.02, s.alpha) + 0.02) { m.visHiddenBad++; bad('visualNoSolido', `seta no sólida (${s.phase}) dibujada más entera (${k.g.scale.y.toFixed(2)}) que su visibilidad (${s.alpha.toFixed(2)})`); }
			if (s.phase === 'Ausente' && k.g.visible && k.g.scale.y > 0.05) { m.visHiddenBad++; bad('visualAusente', 'seta ausente a la vista'); }
			if (s.phase === 'Solido' && s.alpha === 1 && (!k.g.visible || k.g.scale.y < 0.98)) { m.visHiddenBad++; bad('visualSolido', 'seta sólida escondida o aplastada'); }
		}
		for (const k of (v.u9 && v.u9.pads) || []) {
			chk(k.m.position.x - k.pd.x, k.m.position.z - k.pd.z, 'placa');
			if (k.pd.alpha !== undefined && k.pd.alpha < 0.02 && k.m.visible) { m.visHiddenBad++; bad('visualPlaca', 'placa fundida pero visible'); }
		}
		for (const k of (v.u12 && v.u12.spools) || []) chk(k.g.position.x - k.s.x, k.g.position.z - k.s.z, 'carrete');
		if (v.fx2 && v.fx2.obstacles) for (const [o, vv] of v.fx2.obstacles) if (o.alpha !== undefined) {
			chk(vv.g.position.x - o.x, vv.g.position.z - o.z, 'poste');
			if (o.solid === false && vv.g.scale.y > Math.max(0.02, o.alpha) + 0.02) { m.visHiddenBad++; bad('visualPoste', `poste no sólido (${o.phase}) dibujado entero`); }
		}
		// Marcas de puntadas: tienen que verse antes de coserse, cerca del sitio nuevo de cada miembro de la pareja (la
		// marca puede acompañar a la deriva: se busca la más cercana al ancla dentro del alcance de la deriva).
		const marks = ((v.u12 && v.u12.marks) || []).map((mk) => mk.g || mk).filter((g) => g.visible);
		const reach = hyp(HL * LO.Drift.amplitude[0], HW * LO.Drift.amplitude[1]) + 2;
		for (const L of sim.live) {
			if (L.kind === 'pad') continue;
			for (const [k, o] of [['a', L.a], ['b', L.b]]) {
				const R = o._ajRec;
				if (!R || !o.hopTo || !(o.phase === 'Aviso' || o.phase === 'Deshilando' || o.phase === 'Ausente')) continue;
				if (k === 'a') R.frames++;
				let best = null, bd = reach;
				for (const g of marks) { const d = hyp(g.position.x - o.hopTo.x, g.position.z - o.hopTo.z); if (d < bd) { bd = d; best = g; } }
				if (best) { if (R.seen[k] === null) R.seen[k] = sim.t; R.last[k] = { x: best.position.x, z: best.position.z, t: sim.t }; }
			}
		}
		// Capturas pedidas: se dibuja un fotograma extra con una cámara cerca del obstáculo y se recupera la cámara.
		const ps = A.pendingShot;
		if (ps && !A.shots[ps.name]) {
			if (sim.t > ps.until) A.pendingShot = null;
			else { A.shots[ps.name] = A.shoot([ps.x - 20, 15, ps.z + 24, ps.x, 1.5, ps.z]); A.pendingShot = null; }
		}
	}
	// Fotograma extra con otra cámara (con el público a la vista) → PNG en base64.
	A.shoot = (p) => {
		const cam = v.camera, keepP = cam.position.clone(), keepQ = cam.quaternion.clone(), keepF = cam.fov;
		const crowd = v.crowd ? [v.crowd.body, v.crowd.head, v.crowd.arms, v.crowd.flags].filter(Boolean) : [], vis = crowd.map((o) => o.visible);
		crowd.forEach((o) => { o.visible = true; });
		if (p) { cam.position.set(p[0], p[1], p[2]); cam.lookAt(p[3], p[4], p[5]); if (p[6]) { cam.fov = p[6]; cam.updateProjectionMatrix(); } }
		v.renderer.render(v.scene, cam);
		const url = v.renderer.domElement.toDataURL('image/png');
		crowd.forEach((o, i) => { o.visible = vis[i]; });
		cam.position.copy(keepP); cam.quaternion.copy(keepQ); if (cam.fov !== keepF) { cam.fov = keepF; cam.updateProjectionMatrix(); }
		return url;
	};
	A.report = () => {
		const mins = m.playSteps / 3600, st = sim.u12Stats || {};
		const SP = LO.Spools, lap = (2 * (HW - LO.Hop.edgeMargin - SP.radius)) / SP.speed + SP.pause[1]; // s por cruce, con la parada más larga
		const spools = [...spoolSt.values()].map((S) => ({ recorrido: r1(S.zmax - S.zmin), tope: r1(2 * S.lim), giros: S.flips, girosEsperados: Math.floor((m.playSteps / 60) / lap) }));
		const mean = (a) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : null);
		function r1(x) { return Math.round(x * 10) / 10; }
		return {
			HL, HW, minutos: r1(mins), estado: sim.state, marcador: `${sim.score.A}-${sim.score.B}`, goles: m.goals,
			balonStudsMin: Math.round(m.ballDist / Math.max(1e-6, mins)), posesionesMin: r1(m.poss / Math.max(1e-6, mins)),
			companeroCercano: r1(m.spread / Math.max(1, m.spreadN)), cercaBalon: Math.round((m.crowd / Math.max(1, m.crowdN)) * 100) / 100,
			derivaSetaStudsMin: r1(m.drift.seta / Math.max(1e-6, m.driftT.seta / 60)), derivaPosteStudsMin: m.driftT.poste ? r1(m.drift.poste / (m.driftT.poste / 60)) : null,
			saltos: m.hops, saltosPoste: m.hopsPoste, saltosMin: r1(m.hops / Math.max(1e-6, mins)), sinSitio: st.blockedHops || 0, placasMovidas: m.padHops, placaDesplazMin: m.padMoved ? r1(m.padMovedMin) : null,
			marcaVista: m.markOk, marcaPerdida: m.markMiss, marcaAntelacion: mean(m.markLead) === null ? null : r1(mean(m.markLead)),
			marcaDesfaseMax: m.markOff.length ? r1(Math.max(...m.markOff)) : null, anclaDesfaseMedio: m.anchorOff.length ? r1(mean(m.anchorOff)) : null, anclaDesfaseMax: m.anchorOff.length ? r1(Math.max(...m.anchorOff)) : null,
			atraviesaBalon: m.passBall, atraviesaJugador: m.passPlayer, atraviesaHumano: m.passHuman, rebotesEnSetasMovidas: m.bounceMoved,
			dentroSolidoBalon: m.solidBall, dentroSolidoJugador: m.solidPlayer, alguienAlCoser: m.onPlayerAtStitch, empujonesAlCoser: st.overlapBad || 0,
			carretes: spools, carreteGolpesBalon: m.spoolHits, carreteGolpesJugador: m.spoolHitsPlayer,
			toques: m.touches, toquesMin: r1(m.touches / Math.max(1e-6, mins)), llegaAlBalonS: mean(m.chase) === null ? null : r1(mean(m.chase)), llegaAlBalonMediana: m.chase.length ? r1(m.chase.slice().sort((a, b) => a - b)[m.chase.length >> 1]) : null, persecuciones: m.chase.length, persecucionesPerdidas: m.chaseFail,
			atrapado: m.trapped, atrapadoMaxS: r1(m.trappedMax), contraParedes: m.stuckWalls, humanoSetas: m.humanBumper, humanoCarretes: m.humanSpool,
			camaraBalon: m.camN ? Math.round((m.camBall / m.camN) * 1000) / 10 : null, camaraHumano: m.camN ? Math.round((m.camHuman / m.camN) * 1000) / 10 : null,
			visualMaxDesfase: Math.round(m.visMax * 1000) / 1000, visualComprobaciones: m.visChecks, visualMal: m.visBad, visualOcultoMal: m.visHiddenBad,
			fotogramas: m.frames, triangulosMedia: Math.round(m.tri / Math.max(1, m.infoN)), llamadasMedia: Math.round(m.calls / Math.max(1, m.infoN)),
			fallos: A.fails, fallosPorTipo: A.failN,
		};
	};
	return true;
}

// Lo que el cerebro necesita saber (lectura): posiciones, balón, obstáculos y la cámara.
function leerEstado() {
	const G = window.__tb, s = G.sim, v = G.view;
	if (!s || !s.human) return null;
	const me = s.human, b = s.ball, hold = b.holder;
	const pl = (p) => ({ x: p.x, z: p.z, vx: p.vx, vz: p.vz, down: p.down || p.state === 'Expulsado', role: p.role });
	const obs = [];
	for (const L of s.live || []) if (L.kind !== 'pad') for (const o of [L.a, L.b]) obs.push({ x: o.x, z: o.z, r: o.r, solid: o.solid !== false, phase: o.phase || 'Solido' });
	for (const o of (s.features && s.features.spools) || []) obs.push({ x: o.x, z: o.z, r: o.r, solid: true, phase: 'Carrete', vz: o.moving ? o.dir * 6 : 0 });
	const prop = document.querySelector('#proposal');
	return {
		st: s.state, t: s.t, playing: s.playing, frames: v.renderer.info.render.frame, yaw: v.yaw, speed: G.speed, paused: G.paused, HL: G.dbg.HL, HW: G.dbg.HW,
		gw: G.dbg.C.Field.GoalWidth / 2, carryMax: G.dbg.C.Arcade.BallFeel.carryMax, proposal: !!(prop && !prop.hidden),
		me: Object.assign(pl(me), { side: me.side, team: me.team, state: me.state, stamina: me.stamina / G.dbg.C.Body.Stamina.Max, hasBall: hold === me, heldFor: hold === me && b.heldAt !== undefined ? s.t - b.heldAt : 0 }),
		ball: { x: b.x, y: b.y, z: b.z, vx: b.vx, vz: b.vz, free: !hold, mine: !!hold && hold.team === me.team, holder: hold ? { x: hold.x, z: hold.z } : null },
		mates: s.players.filter((p) => p !== me && p.team === me.team).map(pl),
		opps: s.players.filter((p) => p.team !== me.team).map(pl),
		obs,
	};
}

// ───────────────────────────────────────────────────────────────────────────
// 3. El cerebro (en Node): decide teclas a partir del estado. Juega de Delantero.
// ───────────────────────────────────────────────────────────────────────────
const hyp = Math.hypot;
function cerebro(S, mem) {
	const me = S.me, b = S.ball, atk = -me.side, gx = atk * S.HL, t = S.t;
	const act = { move: null, sprint: false, taps: [], shoot: null };
	const dB = hyp(b.x - me.x, b.z - me.z);
	const myDist = (p) => hyp(b.x - p.x, b.z - p.z);
	const nearerMates = S.mates.filter((p) => !p.down && p.role !== 'Ancla' && myDist(p) < dB).length;
	// Carga de tiro en curso: suelta cuando llega a la fuerza elegida.
	if (mem.shootFrom !== null) {
		if (!me.hasBall && !mem.kicking) { act.shoot = 'up'; mem.shootFrom = null; }
		else if (t - mem.shootFrom >= mem.shootHold) { act.shoot = 'up'; mem.shootFrom = null; mem.kicking = false; }
	}
	let tx = me.x, tz = me.z, sprint = false, probe = null;
	if (me.hasBall) {
		const dg = hyp(gx - me.x, 0 - me.z);
		const oppNear = S.opps.filter((p) => !p.down && hyp(p.x - me.x, p.z - me.z) < 9).length;
		tx = gx; tz = Math.max(-S.gw * 0.5, Math.min(S.gw * 0.5, me.z * 0.4));
		sprint = me.stamina > 0.35;
		const inRange = dg < Math.min(85, S.HL * 0.45) && Math.abs(me.z) < S.gw + 30;
		if (mem.shootFrom === null && (inRange || (me.heldFor > S.carryMax - 1.3 && dg < S.HL * 0.7))) { act.shoot = 'down'; mem.shootFrom = t; mem.shootHold = 0.55 + Math.random() * 0.35; if (t - mem.lastAbility > 6) { act.taps.push('KeyQ'); mem.lastAbility = t; } }
		else if (mem.shootFrom === null && (me.heldFor > S.carryMax - 1.3 || (oppNear && me.heldFor > 0.6))) {
			// Pase: toque corto (pase directo al mejor colocado).
			act.taps.push('KeyE');
		}
	} else if (b.free || !b.mine) {
		// Balón suelto o del rival: voy si soy de los dos más cercanos de mi equipo o está cerca; si no, me abro.
		const chase = nearerMates < 2 || dB < 35;
		if (chase) {
			const lead = Math.min(1.2, dB / 28);
			tx = b.x + b.vx * lead; tz = b.z + b.vz * lead;
			sprint = dB > 10 && me.stamina > 0.2;
			if (!b.free && b.holder && hyp(b.holder.x - me.x, b.holder.z - me.z) < 4.5 && t - mem.lastTackle > 1.4) { act.taps.push('KeyF'); mem.lastTackle = t; }
			// Balón suelto al alcance y alto o rápido: patada (Espacio).
			if (b.free && dB < 6.5 && mem.shootFrom === null && (b.y > 4 || hyp(b.vx, b.vz) > 25) && t - mem.lastKick > 0.8) { act.shoot = 'down'; mem.shootFrom = t; mem.shootHold = 0.2; mem.kicking = true; mem.lastKick = t; }
		} else {
			tx = b.x + atk * 30; tz = (b.z > 0 ? -1 : 1) * S.HW * 0.35;
		}
	} else {
		// Lo lleva un compañero: desmarque por delante del balón y por el lado contrario (sin amontonarse).
		tx = Math.max(-S.HL + 20, Math.min(S.HL - 20, b.x + atk * 38));
		tz = (b.z > 0 ? -1 : 1) * S.HW * 0.4;
		sprint = hyp(tx - me.x, tz - me.z) > 25 && me.stamina > 0.5;
		if (dB > 25 && t - mem.lastCall > 4) { act.taps.push('KeyE'); mem.lastCall = t; } // «¡Pásamela!»
	}
	// Curiosidad de probador: si el balón está lejos, atraviesa una seta que se está deshilando o ya no está (debe
	// dejarle pasar sin rebote). Solo las que ya no chocan: ir a por una en «Aviso» le hace rebotar y caer.
	if (!me.hasBall && dB > 30) {
		let best = null, bd = 26;
		for (const o of S.obs) if (o.phase === 'Deshilando' || o.phase === 'Ausente') { const d = hyp(o.x - me.x, o.z - me.z); if (d < bd) { bd = d; best = o; } }
		if (best) { probe = best; tx = best.x; tz = best.z; sprint = true; mem.probes++; }
	}
	// Habilidades de vez en cuando cerca del balón (las bloqueadas no hacen nada).
	if (dB < 20 && t - mem.lastAbility > 9) { act.taps.push(['KeyZ', 'KeyX', 'KeyC'][Math.floor(Math.random() * 3)]); mem.lastAbility = t; }
	// Esquiva: los obstáculos sólidos (o que van a serlo) que se cruzan en el camino se rodean como haría una persona.
	let dx = tx - me.x, dz = tz - me.z;
	const L = hyp(dx, dz);
	if (L > 1.2) {
		let ux = dx / L, uz = dz / L; const nx = -uz, nz = ux;
		let sx = 0, sz = 0;
		for (const o of S.obs) {
			if (o === probe || o.phase === 'Ausente' || o.phase === 'Deshilando') continue;
			const rx = o.x - me.x, rz = o.z - me.z, along = rx * ux + rz * uz;
			if (along < -1 || along > Math.min(L + o.r, 16)) continue;
			const lat = rx * nx + rz * nz, clear = o.r + 3;
			if (Math.abs(lat) < clear) { const side = Math.abs(lat) < 0.3 ? (me.z * nx + me.x * nx < 0 ? 1 : -1) : -Math.sign(lat); const w = ((clear - Math.abs(lat)) / clear) * 2.2; sx += nx * side * w; sz += nz * side * w; }
		}
		dx = ux + sx; dz = uz + sz;
		act.move = { dx, dz };
	}
	act.sprint = sprint;
	return act;
}
// Dirección del mundo → teclas W A S D según el giro de la cámara (06_ui.js: f = (cos yaw, sin yaw), r = (−f.z, f.x)).
function teclasDe(move, yaw) {
	if (!move) return [];
	const l = hyp(move.dx, move.dz); if (l < 1e-3) return [];
	const dx = move.dx / l, dz = move.dz / l, fx = Math.cos(yaw), fz = Math.sin(yaw);
	const mz = dx * fx + dz * fz, mx = -dx * fz + dz * fx;
	const a = Math.atan2(mx, mz), sec = ((Math.round(a / (Math.PI / 4)) % 8) + 8) % 8;
	return [['KeyW'], ['KeyW', 'KeyD'], ['KeyD'], ['KeyS', 'KeyD'], ['KeyS'], ['KeyS', 'KeyA'], ['KeyA'], ['KeyW', 'KeyA']][sec];
}

// ───────────────────────────────────────────────────────────────────────────
// Página
// ───────────────────────────────────────────────────────────────────────────
let HTML = null;
const CONSOLE = { errors: [], warnings: [] };
async function abrir(browser, ctxOpts, tag) {
	const { __desktop, ...opts } = ctxOpts;
	const ctx = await browser.newContext(opts);
	if (__desktop) await ctx.addInitScript(() => { Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => 8 }); }); // escritorio de verdad (si no, «modo ligero»)
	const page = await ctx.newPage();
	page.on('console', (msg) => {
		const tx = msg.text();
		if (/GL Driver|GPU stall|swiftshader|WebGL-|GroupMarkerNotSet|Automatic fallback to software/i.test(tx)) return;
		if (msg.type() === 'error') CONSOLE.errors.push(`[${tag}] ${tx}`); else if (msg.type() === 'warning') CONSOLE.warnings.push(`[${tag}] ${tx}`);
	});
	page.on('pageerror', (e) => CONSOLE.errors.push(`[${tag}] pageerror: ${e.message}`));
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForFunction(() => window.__tb && window.__tb.view && window.__tb.sim, null, { timeout: 60000 });
	return { ctx, page };
}
// Prepara las preferencias (lo que el jugador elegiría en «Preparar partida»), pulsa Jugar y Listo.
async function empezar(page, { field, stadium, scale2, mitad, shots }) {
	await page.evaluate(({ field, stadium, scale2 }) => {
		const G = window.__tb;
		if (scale2) G.dbg.C.Field.PlaySizes.Amplio.scale = 2; // la cancha de U-09 (solo en esta página)
		Object.assign(G.prefs, { fieldSize: field, stadium, role: 'Delantero', length: 'Corta', camMode: 'ball' });
		G.dbg.Profile.data.coach.skipped = true;
		G.dbg.Profile.data.positions.Delantero = Math.max(G.dbg.Profile.data.positions.Delantero || 0, 6); // las 4 habilidades, como alguien con 6 partidos de Delantero
	}, { field, stadium, scale2 });
	await page.click('#play', { force: true });
	await page.waitForFunction(() => window.__tb.sim && !window.__tb.bg && window.__tb.sim.human, null, { timeout: 30000 });
	if (mitad && mitad !== 60) await page.evaluate((h) => { const s = window.__tb.sim; s.halfDur = h; s.recta = Math.min(30, h / 2); }, mitad);
	await page.evaluate(`(${instalarMedidor})(${JSON.stringify({ visualTol: U.visualTol, trapped: U.trapped, shots: shots || [] })})`);
	await page.waitForSelector('#ready', { timeout: 30000 });
	await page.click('#ready', { force: true });
}
async function guardarCapturas(page, prefix) {
	const shots = await page.evaluate(() => { const s = window.__aj.shots; const out = {}; for (const k of Object.keys(s)) if (s[k] && !s[k].saved) { out[k] = s[k]; s[k] = { saved: true }; } return out; });
	for (const [k, d] of Object.entries(shots)) if (typeof d === 'string') { fs.writeFileSync(path.join(OUT_IMG, `U12_auto_${prefix}_${k}.png`), Buffer.from(d.split(',')[1], 'base64')); console.log(`    captura: U12_auto_${prefix}_${k}.png`); }
}
async function vistaGeneral(page, prefix) {
	const d = await page.evaluate(() => { const A = window.__aj, HL = A.HL, HW = A.HW; return A.shoot([0, HL * 0.95, HW * 1.75, 0, 0, -HW * 0.08, 50]); });
	fs.writeFileSync(path.join(OUT_IMG, `U12_auto_${prefix}_general.png`), Buffer.from(d.split(',')[1], 'base64'));
	console.log(`    captura: U12_auto_${prefix}_general.png`);
}

// Un partido completo jugado con el teclado.
async function jugarPartido(browser, spec) {
	const tag = `${spec.label}:${spec.stadium}`;
	const { ctx, page } = await abrir(browser, { viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 }, tag); // sin forzar núcleos: en esta máquina (4) la página va en «modo ligero», como en un portátil modesto
	const prefix = `${spec.label}_${spec.stadium}`;
	const t0 = Date.now();
	await empezar(page, { field: spec.field, stadium: spec.stadium, scale2: spec.scale2, mitad: MITAD, shots: spec.shots });
	if (!PUBLICO) await page.evaluate(() => { const v = window.__tb.view; if (v.crowd) for (const k of ['body', 'head', 'arms', 'flags']) if (v.crowd[k]) v.crowd[k].visible = false; });
	// Teclas reales por CDP (Input.dispatchKeyEvent, lo mismo que usa page.keyboard) pero enviadas todas a la vez: con
	// SwiftShader cada evento esperado por separado costaría un fotograma entero.
	const cdp = await ctx.newCDPSession(page);
	const held = new Set();
	const send = (type, k) => cdp.send('Input.dispatchKeyEvent', Object.assign({ type }, KEYS[k]));
	const setKeys = async (want, taps = []) => {
		const ops = [];
		for (const k of [...held]) if (!want.has(k)) { ops.push(send('keyUp', k)); held.delete(k); }
		for (const k of want) if (!held.has(k)) { ops.push(send('keyDown', k)); held.add(k); }
		for (const k of taps) if (!held.has(k)) { ops.push(send('keyDown', k)); ops.push(send('keyUp', k)); }
		await Promise.all(ops);
	};
	const mem = { shootFrom: null, shootHold: 0, kicking: false, lastTackle: -9, lastAbility: -9, lastCall: -9, lastKick: -9, probes: 0, decisions: 0 };
	let lastFrame = -1, generalDone = false, juegoDone = false, lastLog = 0, simT0 = null;
	while (true) {
		const S = await page.evaluate(leerEstado);
		if (!S) { await page.waitForTimeout(100); continue; }
		if (S.st === 'Resultados' || S.st === 'Final') break;
		if (Date.now() - t0 > 25 * 60 * 1000) { fail(`${tag}: el partido no termina en 25 min (estado ${S.st}, t=${S.t.toFixed(0)})`); break; }
		if (S.proposal) { await page.click('#propNo', { force: true }).catch(() => {}); continue; } // propuesta del descanso: «Rechazar»
		if (!S.paused && S.speed !== VELOCIDAD && S.st !== 'Presentacion') { await page.click('#bSpd', { force: true }); continue; } // botón ×1/×2/×4
		if (S.frames === lastFrame) { await page.waitForTimeout(25); continue; }
		lastFrame = S.frames;
		if (simT0 === null && S.playing) simT0 = S.t;
		if (Date.now() - lastLog > 30000) { lastLog = Date.now(); console.log(`    ${tag} · ${S.st} · t=${S.t.toFixed(0)} s · ${((Date.now() - t0) / 1000).toFixed(0)} s reales`); }
		if (!S.playing) { await setKeys(new Set()); if (mem.shootFrom !== null) { mem.shootFrom = null; } continue; }
		if (!generalDone && S.t - simT0 > 4) { generalDone = true; await vistaGeneral(page, prefix); }
		if (!juegoDone && S.t - simT0 > 20 && spec.shots && spec.shots.length) { // captura de la pantalla real (HUD incluido), con el público
			juegoDone = true;
			await page.evaluate(() => new Promise((res) => { const v = window.__tb.view; if (v.crowd) for (const k of ['body', 'head', 'arms', 'flags']) if (v.crowd[k]) v.crowd[k].visible = true; requestAnimationFrame(() => requestAnimationFrame(res)); }));
			await page.screenshot({ path: path.join(OUT_IMG, `U12_auto_${prefix}_juego.png`) }); console.log(`    captura: U12_auto_${prefix}_juego.png`);
			if (!PUBLICO) await page.evaluate(() => { const v = window.__tb.view; if (v.crowd) for (const k of ['body', 'head', 'arms', 'flags']) if (v.crowd[k]) v.crowd[k].visible = false; });
		}
		const a = cerebro(S, mem); mem.decisions++;
		const want = new Set(teclasDe(a.move, S.yaw));
		if (a.sprint) want.add('ShiftLeft');
		if (me_caido(S)) want.add('KeyV');
		if (a.shoot === 'down') want.add('Space');
		else if (mem.shootFrom !== null) want.add('Space');
		await setKeys(want, a.taps);
		await guardarCapturas(page, prefix);
	}
	await setKeys(new Set());
	const res = await page.evaluate(() => window.__aj.report());
	res.decisiones = mem.decisions; res.pruebasAtravesar = mem.probes; res.segundosReales = Math.round((Date.now() - t0) / 1000);
	await guardarCapturas(page, prefix);
	await ctx.close();
	return res;
}
const me_caido = (S) => S.me.state === 'Caido';
// Teclas que usa el autojugador (code, key y código virtual de Windows, como las manda Playwright).
const KEYS = Object.fromEntries([['KeyW', 'w', 87], ['KeyA', 'a', 65], ['KeyS', 's', 83], ['KeyD', 'd', 68], ['KeyE', 'e', 69], ['KeyF', 'f', 70], ['KeyV', 'v', 86],
	['KeyQ', 'q', 81], ['KeyZ', 'z', 90], ['KeyX', 'x', 88], ['KeyC', 'c', 67], ['Space', ' ', 32], ['ShiftLeft', 'Shift', 16]].map(([code, key, vk]) => [code, { code, key, windowsVirtualKeyCode: vk, nativeVirtualKeyCode: vk, location: code === 'ShiftLeft' ? 1 : 0 }]));

// ───────────────────────────────────────────────────────────────────────────
// 4. Rendimiento: escritorio y móvil emulado, en las dos canchas
// ───────────────────────────────────────────────────────────────────────────
function medirRender() {
	return new Promise((res) => {
		const G = window.__tb, v = G.view, R = v.renderer;
		let n = 0, tri = 0, calls = 0, worst = 0, last = performance.now();
		const t0 = last;
		const f = () => {
			const now = performance.now(); worst = Math.max(worst, now - last); last = now;
			n++; tri += R.info.render.triangles; calls += R.info.render.calls;
			if (now - t0 < 6000) requestAnimationFrame(f);
			else {
				// Triángulos de la escena por grupos (como tools/arte/medir_estadios.js): público, jugadores, piel del estadio y resto.
				const crowd = new Set(v.crowd ? [v.crowd.body, v.crowd.head, v.crowd.arms, v.crowd.flags] : []), actors = new Set(), skin = new Set(), u12 = new Set();
				for (const m of v.models.values()) m.root.traverse((o) => actors.add(o));
				if (v.estGroup) v.estGroup.traverse((o) => skin.add(o));
				if (v.u12) v.u12.G.traverse((o) => u12.add(o));
				const g = { publico: 0, jugadores: 0, piel: 0, u12: 0, resto: 0 }, mallas = { publico: 0, jugadores: 0, piel: 0, u12: 0, resto: 0 };
				// Mallas visibles por grupo (≈ llamadas de dibujo de la pasada principal; las sombras suman las que proyectan).
				const shown = (o) => { for (let q = o; q; q = q.parent) if (!q.visible) return false; return true; };
				v.scene.traverse((o) => { if (!o.isMesh || !shown(o)) return; const geo = o.geometry, tt = ((geo.index ? geo.index.count : geo.attributes.position.count) / 3) * (o.isInstancedMesh ? o.count : 1), k = crowd.has(o) ? 'publico' : actors.has(o) ? 'jugadores' : skin.has(o) ? 'piel' : u12.has(o) ? 'u12' : 'resto'; g[k] += tt; mallas[k]++; });
				for (const k of Object.keys(g)) g[k] = Math.round(g[k]);
				g.mallas = mallas;
				// Público: copias y triángulos por copia de cada malla instanciada (para dimensionar el recorte).
				const pub = {};
				for (const k of ['body', 'head', 'arms', 'flags']) { const o = v.crowd && v.crowd[k]; if (o && o.geometry) { const geo = o.geometry; pub[k] = { copias: o.count, triPorCopia: Math.round((geo.index ? geo.index.count : geo.attributes.position.count) / 3) }; } }
				g.publicoDetalle = pub;
				const mem = performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1048576) : null;
				res({ fps: Math.round((n / ((now - t0) / 1000)) * 10) / 10, peorFotogramaMs: Math.round(worst), triangulos: Math.round(tri / n), llamadas: Math.round(calls / n), memoriaMB: mem, pixelRatio: R.getPixelRatio(), lienzo: `${R.domElement.width}×${R.domElement.height}`, grupos: g, modoLigero: 'ontouchstart' in window || (navigator.hardwareConcurrency || 8) <= 4 });
			}
		};
		requestAnimationFrame(f);
	});
}
async function rendimiento(browser) {
	const out = [];
	const pixel = devices['Pixel 5'];
	for (const [dev, opts] of [['escritorio', { viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1, __desktop: true }], ['movil', Object.assign({}, pixel)]]) {
		for (const field of ['Amplio', 'Gigante']) {
			const tag = `rend:${dev}:${field}`;
			const { ctx, page } = await abrir(browser, opts, tag);
			await empezar(page, { field, stadium: 'Playa', mitad: MITAD, shots: [] });
			await page.waitForFunction(() => window.__tb.sim.playing, null, { timeout: 120000 });
			await page.waitForTimeout(2500);
			const r = await page.evaluate(medirRender);
			r.dispositivo = dev; r.cancha = field;
			console.log(`  ${dev.padEnd(10)} ${field.padEnd(8)} ${JSON.stringify(r)}`);
			out.push(r);
			if (dev === 'movil' && field === 'Gigante') { await page.screenshot({ path: path.join(OUT_IMG, `U12_auto_movil_${field}.png`) }); console.log(`    captura: U12_auto_movil_${field}.png`); }
			if (dev === 'movil' && MOVIL) r.tactil = await jugarTactil(page, field);
			await ctx.close();
		}
	}
	return out;
}
// Tramo de juego en el móvil con toques reales (CDP Input.dispatchTouchEvent): joystick flotante y botón de tiro.
async function jugarTactil(page, field) {
	const cdp = await page.context().newCDPSession(page);
	const zone = await page.evaluate(() => { const r = document.querySelector('#joyzone').getBoundingClientRect(); const s = document.querySelector('#actions .act.shoot'); const q = s && s.getBoundingClientRect(); return { x: r.left + r.width * 0.45, y: r.top + r.height * 0.6, shoot: q && q.width ? { x: q.left + q.width / 2, y: q.top + q.height / 2 } : null }; });
	const touch = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
	await touch('touchStart', [{ x: zone.x, y: zone.y, id: 1 }]);
	const t0 = await page.evaluate(() => window.__tb.sim.t);
	let n = 0, toward = 0, moved = 0, touchesBall = 0, dmin = 1e9;
	const mem = { shootFrom: null, shootHold: 0, kicking: false, lastTackle: -9, lastAbility: 1e9, lastCall: 1e9, lastKick: -9, probes: 0 };
	let prev = null;
	while (true) {
		const S = await page.evaluate(leerEstado);
		if (!S || S.t - t0 > 30 || S.st === 'Resultados') break;
		if (!S.playing) { prev = null; await page.waitForTimeout(60); continue; }
		const a = cerebro(S, mem);
		let jx = 0, jy = 0;
		if (a.move) { const l = hyp(a.move.dx, a.move.dz), dx = a.move.dx / l, dz = a.move.dz / l, fx = Math.cos(S.yaw), fz = Math.sin(S.yaw); const mz = dx * fx + dz * fz, mx = -dx * fz + dz * fx; jx = mx * 60; jy = -mz * 60; }
		await touch('touchMove', [{ x: zone.x + jx, y: zone.y + jy, id: 1 }]);
		// Tiro: segundo dedo en el botón; al soltar se levantan los dos (CDP: touchEnd no lleva puntos) y el pulgar vuelve
		// a apoyarse en la zona del joystick, como hace una persona.
		if (a.shoot === 'down' && zone.shoot) {
			await touch('touchStart', [{ x: zone.x + jx, y: zone.y + jy, id: 1 }, { x: zone.shoot.x, y: zone.shoot.y, id: 2 }]);
			await page.waitForTimeout(250);
			await touch('touchEnd', []);
			await touch('touchStart', [{ x: zone.x, y: zone.y, id: 1 }]);
			mem.shootFrom = null; prev = null; n++; continue;
		}
		// ¿Se mueve hacia donde se le pide? Desplazamiento frente a la dirección pedida, solo en tramos con la misma
		// petición (menos de 25° de cambio): así no cuentan la inercia de los giros ni los choques.
		if (prev && a.move) {
			const l = hyp(a.move.dx, a.move.dz), steady = (a.move.dx / l) * prev.mdx + (a.move.dz / l) * prev.mdz > Math.cos(25 * Math.PI / 180);
			const ddx = S.me.x - prev.x, ddz = S.me.z - prev.z, dd = hyp(ddx, ddz);
			if (steady && dd > 0.3 && S.me.state === 'Erguido') { moved++; if ((ddx * prev.mdx + ddz * prev.mdz) / dd > 0.5) toward++; }
		}
		prev = a.move ? { x: S.me.x, z: S.me.z, mdx: a.move.dx / hyp(a.move.dx, a.move.dz), mdz: a.move.dz / hyp(a.move.dx, a.move.dz) } : null;
		dmin = Math.min(dmin, hyp(S.ball.x - S.me.x, S.ball.z - S.me.z));
		if (S.me.hasBall) touchesBall++;
		n++;
		await page.waitForTimeout(30);
	}
	await touch('touchEnd', []).catch(() => {});
	const r = { decisiones: n, movimientos: moved, haciaDondeSePide: moved ? Math.round((toward / moved) * 100) : null, conBalon: touchesBall, distanciaMinBalon: Math.round(dmin) };
	console.log(`    táctil (${field}): ${JSON.stringify(r)}`);
	if (moved >= 5 && toward / moved < 0.75) fail(`móvil ${field}: el Blandito no va hacia donde apunta el joystick (${r.haciaDondeSePide} %)`);
	if (moved < 5) fail(`móvil ${field}: el joystick táctil no mueve al Blandito`);
	return r;
}

// ───────────────────────────────────────────────────────────────────────────
// Comprobaciones de cada partido
// ───────────────────────────────────────────────────────────────────────────
function comprobar(tag, r, spec) {
	for (const f of r.fallos) fail(`${tag}: ${f}`);
	if (r.estado !== 'Resultados' && r.estado !== 'Final') fail(`${tag}: el partido no ha terminado (${r.estado})`);
	if (r.derivaSetaStudsMin < U.driftMin) fail(`${tag}: las setas casi no derivan (${r.derivaSetaStudsMin} studs/min)`);
	if (r.placasMovidas < 1) fail(`${tag}: las placas de turbo no cambian de sitio`);
	if (r.placaDesplazMin !== null && r.placaDesplazMin < 1) fail(`${tag}: una placa «salta» al mismo sitio (${r.placaDesplazMin} studs)`);
	for (const s of r.carretes) {
		if (s.giros < Math.max(1, Math.floor(s.girosEsperados * 0.7))) fail(`${tag}: un carrete no rebota en las bandas (${s.giros} giros de ${s.girosEsperados} esperados)`);
		if (s.girosEsperados >= 1 && s.recorrido < s.tope - 1) fail(`${tag}: un carrete no va de banda a banda (${s.recorrido} de ${s.tope} studs)`);
	}
	// sim.u12Stats.overlapBad: Blanditos que el simulador aparta por estar dentro de una seta sólida (al coserse, al
	// aterrizar de un cañón o al recolocarse para el saque, el descanso o tras un gol).
	if (r.empujonesAlCoser > U.overlapPerMatch) fail(`${tag}: ${r.empujonesAlCoser} Blanditos apartados por estar dentro de una seta (al coserse ${r.alguienAlCoser}; el resto, al aterrizar o al recolocarse)`);
	if (r.cercaBalon > U.crowdMax) fail(`${tag}: se amontonan alrededor del balón (${r.cercaBalon})`);
	if (r.camaraBalon !== null && r.camaraBalon < U.ballOnScreen * 100) fail(`${tag}: la cámara pierde el balón (${r.camaraBalon} % del tiempo en pantalla)`);
	if (r.visualComprobaciones < 50) fail(`${tag}: casi no se han comprobado las mallas (${r.visualComprobaciones})`);
	if (r.toques < 3) fail(`${tag}: el humano casi no toca el balón (${r.toques} toques)`);
}

// ───────────────────────────────────────────────────────────────────────────
(async () => {
	const datos = { fecha: new Date().toISOString(), mitad: MITAD, velocidad: VELOCIDAD, publico: PUBLICO, referencia: null, partidos: [], rendimiento: null, consola: null, fallos: null };
	fs.mkdirSync(OUT_IMG, { recursive: true });
	if (!env('NO_BUILD', '')) execFileSync('python3', [path.join(ROOT, 'scripts/build_preview.py')], { stdio: 'ignore' });
	HTML = fs.readFileSync(path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');
	if (REFERENCIA) { console.log(`1 · Referencia sin navegador (bots contra bots, ${SEMILLAS} partidos por cancha, mitades de ${MITAD} s)`); datos.referencia = referencia(); }
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	try {
		console.log(`2 · Partidos del autojugador (${ROLE}, mitades de ${MITAD} s, velocidad ×${VELOCIDAD}${PUBLICO ? '' : ', público oculto mientras juega'})`);
		const list = PARTIDOS.map(([field, stadium], i) => ({ field, stadium, label: field, shots: PARTIDOS.findIndex((p) => p[0] === field) === i ? ['aviso', 'cosiendo', 'carrete'] : [] }));
		if (ESCALA2) list.push({ field: 'Amplio', stadium: 'Playa', label: 'Escala2', scale2: true, shots: [] });
		for (const spec of list) {
			const tag = `${spec.label}/${spec.stadium}`;
			console.log(`  ▸ ${tag}`);
			const r = await jugarPartido(browser, spec);
			r.cancha = spec.label; r.estadio = spec.stadium;
			const show = Object.assign({}, r); delete show.fallos; delete show.fallosPorTipo;
			console.log('    ' + JSON.stringify(show));
			comprobar(tag, r, spec);
			datos.partidos.push(r);
			fs.writeFileSync(OUT_JSON, JSON.stringify(datos, null, '\t'));
		}
		const jugados = datos.partidos.filter((r) => r.saltos !== undefined), saltos = jugados.reduce((a, r) => a + r.saltos, 0);
		if (jugados.length && saltos < U.hopsMin * jugados.length) fail(`solo ${saltos} saltos de setas en ${jugados.length} partidos (se pide de media ${U.hopsMin} por partido)`);
		if (RENDIMIENTO) { console.log('3 · Rendimiento (SwiftShader: los FPS son de CPU, solo sirven para comparar)'); datos.rendimiento = await rendimiento(browser); }
		for (const r of datos.rendimiento || []) if (r.dispositivo === 'movil') {
			if (r.triangulos > U.qa51.tri) fail(`QA-51 (móvil ${r.cancha}): ${r.triangulos} triángulos por fotograma (presupuesto ≈ 130.000)`);
			if (r.llamadas > U.qa51.calls) fail(`QA-51 (móvil ${r.cancha}): ${r.llamadas} llamadas de dibujo (presupuesto < 250)`);
			if (r.memoriaMB !== null && r.memoriaMB > U.qa51.memMB) fail(`QA-51 (móvil ${r.cancha}): ${r.memoriaMB} MB de memoria JS (presupuesto < 150)`);
		}
	} catch (e) {
		fail('el autojugador se ha roto: ' + (e.stack || e.message));
	} finally {
		await browser.close();
	}
	console.log('4 · Consola: ' + (CONSOLE.errors.length ? CONSOLE.errors.length + ' errores' : 'sin errores') + (CONSOLE.warnings.length ? ` · ${CONSOLE.warnings.length} avisos` : ''));
	for (const e of CONSOLE.errors.slice(0, 20)) console.log('    ' + e);
	for (const w of [...new Set(CONSOLE.warnings)].slice(0, 10)) console.log('    aviso: ' + w);
	if (CONSOLE.errors.length) fail(`${CONSOLE.errors.length} errores de consola`);
	datos.consola = { errores: CONSOLE.errors.slice(0, 50), avisos: [...new Set(CONSOLE.warnings)].slice(0, 50) };
	datos.fallos = fails;
	fs.writeFileSync(OUT_JSON, JSON.stringify(datos, null, '\t'));
	console.log(`datos: ${path.relative(ROOT, OUT_JSON)}`);
	console.log(fails.length ? `✗ ${fails.length} fallo(s)` : '✓ autojugador: obstáculos vivos, movilidad, cámara y rendimiento correctos');
	process.exit(fails.length ? 1 : 0);
})();
