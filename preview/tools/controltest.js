// ═══════════════════════════════════════════════════════════════════════════
// Auditoría de CONTROLES de la vista previa (estudio · QA de controles).
// Petición del propietario: «un agente que detecte si los controles están fallando, si están correctos, no funcionan».
//
// Qué hace
//   Abre la vista previa en Chromium (Playwright), empieza un partido real (Amplio · Playa · Corredor) y prueba cada
//   control con ENTRADAS REALES del navegador: teclas por CDP (page.keyboard), ratón (page.mouse) y toques por CDP
//   (Input.dispatchTouchEvent, varios dedos a la vez). Mira el efecto en la simulación (window.__tb.sim, el humano es
//   sim.human) y en el HUD. Para que cada prueba sea repetible, prepara la jugada antes de pulsar (coloca al humano, el
//   balón, un compañero o un rival y deja quietos a los bots y las dinámicas del campo); el control en sí siempre se
//   acciona con la entrada real, nunca llamando a la lógica del juego.
//
//   1. Teclado (PC, 960 × 540): W A S D relativo a la cámara (en las 3 cámaras), Shift sprint y energía, Espacio (tiro con
//      barra de fuerza, patada al balón suelto y en el aire, fallo sin balón), E (pase directo, pase apuntado, «¡Pásamela!»),
//      F, V, R, Q/Z/X/C y 1–4 (bloqueadas y enfriamiento), T, H, B, [ ], Tab, G, Esc, ×1/×2/×4, ratón (clic izquierdo y
//      derecho, Mayús + arrastrar, botón central, rueda) y los botones de la barra de acciones con el ratón.
//   2. Táctil (móvil emulado 390 × 844 y 844 × 390): tamaños y solapes de botones (≥ 44 px, sin pisar el joystick ni
//      el minimapa, y que el dedo llegue de verdad al botón: elementFromPoint), joystick flotante (dónde aparece, zona
//      muerta y curva de Config.Arcade.Feel, dirección relativa a la cámara, sprint al fondo), mantener para cargar,
//      multitáctil (correr y tirar a la vez), soltar fuera del botón, toque cancelado y botón de sprint.
//   3. Casos límite: dos acciones a la vez, Espacio sin balón, perder el foco con teclas o el ratón pulsados, pausa con la
//      barra cargada (y teclas durante la pausa), gol mientras cargas, reaparición (Desatascar), caído, aturdido,
//      presentación y saque, foco en un botón de la barra + Espacio.
//   4. Latencia: fotogramas desde la tecla/toque hasta el cambio en la simulación y error angular medio entre la dirección
//      pedida y la cámara (y la dirección real del movimiento).
//
//   Resultado: tabla control → ok / falla / dudoso en consola, datos en docs/estudio/QA_controles.json y capturas en
//   docs/estudio/img/controles_*.png. Sale con código 1 si alguna prueba FALLA (dudoso no hace fallar; ESTRICTO=1 sí).
//
// Uso:  node preview/tools/controltest.js
//   NO_BUILD=1          no regenera preview/trapoball_preview.html (por defecto: python3 scripts/build_preview.py)
//   HTML_FILE=/ruta     prueba otro HTML ya generado (p. ej. una copia de antes de un arreglo); implica NO_BUILD
//   DATOS=/ruta.json    dónde guardar los datos (por defecto docs/estudio/QA_controles.json)
//   THREE_JS=/ruta      three.js r128 local (si no, busca el del scratchpad o lo descarga de cdnjs)
//   SOLO=teclado,tactil,limite   grupos a ejecutar (por defecto, todos)
//   ESTRICTO=1          los «dudoso» también hacen fallar
//   PRUEBA=regex        solo las pruebas cuyo nombre case (p. ej. PRUEBA='Pásamela|touchcancel' SOLO=teclado,tactil)
//   Requiere Playwright con Chromium (si no lo encuentra: NODE_PATH=$(npm root -g)). Con SwiftShader (sin GPU) la página
//   va a 3 FPS y cada fotograma avanza 0,1 s de partido (tope de dt): la pasada completa tarda unos 12–18 min.
// ═══════════════════════════════════════════════════════════════════════════
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
let playwright;
try { playwright = require('playwright'); } catch (e) { playwright = require(path.join(execFileSync('npm', ['root', '-g']).toString().trim(), 'playwright')); }
const { chromium } = playwright;

const ROOT = path.resolve(__dirname, '..', '..');
const OUT_IMG = path.join(ROOT, 'docs/estudio/img');
const OUT_JSON = process.env.DATOS || path.join(ROOT, 'docs/estudio/QA_controles.json');
const env = (k, d) => (process.env[k] === undefined || process.env[k] === '' ? d : process.env[k]);
const SOLO = env('SOLO', 'teclado,tactil,limite').split(',');
const ESTRICTO = env('ESTRICTO', '') === '1';
const PRUEBA = env('PRUEBA', '') ? new RegExp(env('PRUEBA', ''), 'i') : null; // solo las pruebas cuyo nombre case
const toca = (nombre) => !PRUEBA || PRUEBA.test(nombre);
const THREE_CANDIDATES = [process.env.THREE_JS, '/tmp/claude-0/-home-user-BALL/d955db30-576c-5b56-8e12-79baac74a2bc/scratchpad/vendor/package/build/three.min.js'].filter(Boolean);

// Umbrales (los que no salen del Config).
const U = {
	angMean: 8, // grados: error medio máximo entre la dirección pedida y la cámara
	angMax: 15, // grados: error máximo en un paso
	velAng: 15, // grados: la velocidad final apunta a donde se pide
	latFrames: 1, // fotogramas: una tecla o un toque se nota en el siguiente fotograma dibujado
	btnMin: 44, // px: tamaño mínimo de un botón táctil (Apple HIG / WCAG 2.5.5)
	sprintTol: 0.6, // s: tolerancia del sprint continuo (≈ 7,5 s)
};

// ───────────────────────────────────────────────────────────────────────────
// Resultados
// ───────────────────────────────────────────────────────────────────────────
const R = [];
const r1 = (x) => (x === null || x === undefined || Number.isNaN(x) ? x : Math.round(x * 10) / 10), r2 = (x) => Math.round(x * 100) / 100;
function rec(grupo, control, estado, medida, nota) {
	R.push({ grupo, control, estado, medida, nota: nota || '' });
	const mark = estado === 'ok' ? '✓' : estado === 'falla' ? '✗' : '?';
	console.log(`  ${mark} [${grupo}] ${control}: ${estado.toUpperCase()} · ${medida}${nota ? ' — ' + nota : ''}`);
}
async function prueba(grupo, control, fn) {
	if (!toca(control)) return;
	try {
		const r = await fn();
		if (r) rec(grupo, control, r.estado, r.medida, r.nota);
	} catch (e) {
		rec(grupo, control, 'falla', 'excepción en la prueba', String(e && e.message || e).split('\n')[0]);
	}
}
const okIf = (cond, medida, nota, dud) => ({ estado: cond ? 'ok' : dud ? 'dudoso' : 'falla', medida, nota: cond ? '' : nota });

// ───────────────────────────────────────────────────────────────────────────
// Biblioteca que vive en la página (se inyecta antes de cargarla)
// ───────────────────────────────────────────────────────────────────────────
function PAGE_LIB() {
	const L = (window.__ctlib = {});
	const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
	const ct = (window.__ct = { keys: [], touches: [], frames: 0, steps: 0, ev: [], trace: [], cf: { x: 1, z: 0 }, frameMs: [], errors: [] });
	window.addEventListener('error', (e) => ct.errors.push(String(e.message)));
	for (const t of ['keydown', 'keyup']) window.addEventListener(t, (e) => { const s = window.__tb && window.__tb.sim; ct.keys.push({ type: t, code: e.code, rep: e.repeat, s: ct.steps, f: ct.frames, t: s ? s.t : 0, now: performance.now() }); if (ct.keys.length > 400) ct.keys.splice(0, 100); }, true);
	for (const t of ['touchstart', 'touchmove', 'touchend', 'touchcancel']) window.addEventListener(t, (e) => { const s = window.__tb && window.__tb.sim; ct.touches.push({ type: t, ids: [...e.changedTouches].map((x) => x.identifier), s: ct.steps, f: ct.frames, t: s ? s.t : 0 }); if (ct.touches.length > 400) ct.touches.splice(0, 100); }, true);
	const ang = (ax, az, bx, bz) => { const la = Math.hypot(ax, az), lb = Math.hypot(bx, bz); if (la < 1e-6 || lb < 1e-6) return null; return Math.acos(Math.max(-1, Math.min(1, (ax * bx + az * bz) / (la * lb)))) * 180 / Math.PI; };
	L.ang = ang;
	// Engancha el paso de la simulación (traza del humano), los eventos y el dibujo (cuenta fotogramas y guarda hacia dónde
	// mira la cámara en el plano del suelo, que es lo que ve quien juega cuando pulsa).
	L.instalar = function () {
		const G = window.__tb, sim = G.sim, v = G.view;
		if (!ct.frameHooked) {
			const fr = v.frame.bind(v), THREE = G.dbg.THREE, d = new THREE.Vector3();
			let last = performance.now();
			v.frame = function (dt, inp) {
				const r = fr(dt, inp);
				ct.frames++;
				v.camera.getWorldDirection(d); const l = Math.hypot(d.x, d.z) || 1; ct.cf = { x: d.x / l, z: d.z / l };
				const now = performance.now(); ct.frameMs.push(now - last); last = now; if (ct.frameMs.length > 200) ct.frameMs.shift();
				return r;
			};
			ct.frameHooked = true;
		}
		if (ct.sim === sim) return true;
		ct.sim = sim; ct.ev = []; ct.trace = [];
		const st0 = sim.step;
		sim.step = function (dt) {
			st0.call(this, dt);
			ct.steps++;
			const p = this.human;
			if (p) {
				ct.trace.push({ s: ct.steps, f: ct.frames, t: this.t, st: this.state, x: p.x, z: p.z, y: p.y, vy: p.vy, vx: p.vx, vz: p.vz, dx: p.in.dx, dz: p.in.dz, isp: !!p.in.sprint, sp: p.sprinting, sta: p.stamina,
					ps: p.state, ss: p.shootStart, ks: p.kickStart, pa: p.passStart, hold: this.ball.holder === p, cfx: ct.cf.x, cfz: ct.cf.z, cat: p.catapult ? p.catapult.role : null, paused: !!G.paused });
				if (ct.trace.length > 4000) ct.trace.splice(0, 1000);
			}
		};
		sim.on((k, d) => {
			if (['comment', 'bumper', 'wallBounce', 'bounce', 'strikeWarn'].includes(k)) return;
			ct.ev.push({ k, s: ct.steps + 1, f: ct.frames, t: sim.t, me: !!(d && d.p && d.p === sim.human), fq: d && d.f, quality: d && d.quality, aimed: !!(d && d.aimed), direct: !!(d && d.direct), dist: d && d.d, high: !!(d && d.high), name: d && d.name, kind: d && d.kind, toMe: !!(d && d.q && d.q === sim.human), fromMe: !!(d && d.from === sim.human), L: !!(d && d.L === sim.human) });
			if (ct.ev.length > 600) ct.ev.splice(0, 200);
		});
		return true;
	};
	// Bots quietos y campo en calma (sin dinámicas, retos, cambios del balón, saltos de setas ni carretes).
	L.calma = function (on, keepBots) {
		const sim = window.__tb.sim;
		if (on) {
			if (!keepBots) {
				sim.botsThink = function () { this.humanAssist(); for (const p of this.players) if (p.brain) p.in = { dx: 0, dz: 0, sprint: false }; };
				sim.arcadeBots = function () {};
			} else { delete sim.botsThink; delete sim.arcadeBots; }
			sim.dirStep = null;
			if (sim.evt.name && sim.endEvent) sim.endEvent();
			if (sim.mut.name) { sim.mut.name = null; sim.applyMutator(null); }
			sim.mut.pending = null; sim.evt.pending = null; sim.fc.pending = null;
			if (sim.fc.name && sim.fcEnd) sim.fcEnd();
			sim.mut.next = sim.evt.next = sim.fc.next = 1e9; sim.art.next = 1e9;
			if (sim.hopClock) sim.hopClock.obs = sim.hopClock.pad = 1e9;
			for (const s of sim.features.spools || []) s.pauseUntil = 1e9;
			sim.halfDur = 1e5; sim.idleT = 0; sim.storms = []; sim.strikes = []; sim.walls = []; sim.tramps = []; sim.lava = [];
		} else { delete sim.botsThink; delete sim.arcadeBots; }
	};
	L.obstaculos = function () {
		const sim = window.__tb.sim, out = [];
		for (const o of sim.features.bumpers || []) out.push({ x: o.x, z: o.z, r: o.r });
		for (const o of sim.features.cannons || []) out.push({ x: o.x, z: o.z, r: o.r + 4 });
		for (const o of sim.features.spools || []) out.push({ x: o.x, z: o.z, r: o.r });
		for (const o of sim.pads || []) out.push({ x: o.x, z: o.z, r: o.r + 2 });
		for (const o of sim.structs || []) out.push({ x: o.x, z: o.z, r: o.radius });
		for (const o of sim.evt.obstacles || []) out.push({ x: o.x, z: o.z, r: o.r });
		for (const o of sim.geysers || []) out.push({ x: o.x, z: o.z, r: o.r || 6 });
		return out;
	};
	// Punto libre (lejos de obstáculos) en el campo propio del humano; con lane, un carril recto a lo largo de x.
	L.sitio = function (opts) {
		const o = opts || {}, D = window.__tb.dbg, HL = D.HL, HW = D.HW, obs = L.obstaculos(), side = window.__tb.sim.human.side;
		let best = null, bs = -1;
		for (let i = 0; i <= 24; i++) for (let j = 0; j <= 16; j++) {
			const x = side * (12 + (HL * 0.62 - 12) * i / 24), z = -HW * 0.55 + HW * 1.1 * j / 16;
			let c = Infinity;
			for (const q of obs) c = Math.min(c, Math.hypot(q.x - x, q.z - z) - q.r);
			if (o.lane) for (const q of obs) if (Math.abs(q.x - x) < o.lane) c = Math.min(c, Math.abs(q.z - z) - q.r);
			if (c > bs) { bs = c; best = { x, z, clear: c }; }
		}
		return best;
	};
	L.reset = function (p) {
		const sim = window.__tb.sim, C = window.__tb.dbg.C;
		sim.cancelSessionsFor(p); sim.releaseAll(p, true);
		p.state = 'Erguido'; p.stateT = 0; p.vx = p.vz = p.vy = 0; p.y = 0; p.lunge = null; p.catapult = null; p.pinned = false; p.tackleCd = 0;
		p.stamina = C.Body.Stamina.Max; p.canSprint = true; p.shootStart = null; p.kickStart = null; p.passStart = null; p.throwStart = null;
		p.stunUntil = 0; p.stunImmuneUntil = 0; p.wantGetUp = false; p.protectUntil = 0; p.minDown = 0; p.downT = 0; p.superShotUntil = 0; p.act = {}; p.boostUntil = 0;
		p.regrabUntil = 0; p.heldBy && p.heldBy.clear(); p.flight = null; p.contest = null; p.passAskAt = -9;
	};
	// Prepara la jugada. o = { ball: 'mano'|'cerca'|'aire'|'lejos'|'companero', mate: d, rival: d, yaw, fa, lane, cam }
	L.escena = function (o) {
		o = o || {};
		const G = window.__tb, sim = G.sim, v = G.view, p = sim.human, b = sim.ball, D = G.dbg, HL = D.HL, HW = D.HW;
		L.calma(true, o.keepBots);
		if (p.botControl) sim.humanActivity();
		for (const q of sim.players) { if (q.state === 'Expulsado') continue; L.reset(q); }
		if (b.holder) { const h = b.holder; for (const s of ['L', 'R']) if (h.hands[s].kind === 'Balon') h.hands[s].kind = 'Libre'; b.holder = null; }
		b.noPickup = {}; b.curve = null; b.homing = null; b.fireUntil = 0; b.upperTouch = false; b.heldBy = null;
		sim.hurlCharging = false; sim.sessions = []; sim.xballs = [];
		const s = o.spot || L.sitio({ lane: o.lane });
		p.x = s.x; p.z = s.z;
		const yaw = o.yaw !== undefined ? o.yaw : (p.side < 0 ? 0 : Math.PI);
		p.fa = o.fa !== undefined ? o.fa : yaw;
		if (o.cam) v.camMode = o.cam;
		v.yaw = yaw; v.manualYawUntil = o.freeCam ? 0 : v.t + 1e6; v.goalCam = null;
		// Los demás, quietos junto a las bandas y lejos.
		let i = 0;
		const others = sim.players.filter((q) => q !== p && q.state !== 'Expulsado');
		for (const q of others) { const k = i++; q.x = clamp((-0.5 + (k % 4) * 0.33) * HL, -HL + 20, HL - 20); q.z = (k < 4 ? -1 : 1) * (HW - 5); q.vx = q.vz = 0; q.fa = 0; }
		const put = (q, d, lat) => { q.x = p.x + p.fx * d - p.fz * (lat || 0); q.z = p.z + p.fz * d + p.fx * (lat || 0); q.vx = q.vz = 0; q.fa = p.fa + Math.PI; };
		let mate = null, rival = null;
		if (o.mate !== undefined) { mate = others.find((q) => q.team === p.team && q.role !== 'Ancla') || others.find((q) => q.team === p.team); put(mate, o.mate, o.mateLat); }
		if (o.rival !== undefined) { rival = others.find((q) => q.team !== p.team && q.role !== 'Ancla'); put(rival, o.rival, o.rivalLat); }
		b.vx = b.vz = b.vy = 0; b.y = b.r || 2.2;
		if (o.ball === 'mano') { b.x = p.x; b.z = p.z; sim.attachBall(p, 'R'); b.heldAt = sim.t; b.heldBy = p; b.hotWarned = false; }
		else if (o.ball === 'cerca') { b.x = p.x + p.fx * (o.ballD || 4); b.z = p.z + p.fz * (o.ballD || 4); p.regrabUntil = sim.t + 99; b.noPickup[p.id] = sim.t + 99; }
		else if (o.ball === 'aire') { b.x = p.x + p.fx * 4; b.z = p.z + p.fz * 4; b.y = 7; b.vy = 9; p.regrabUntil = sim.t + 99; b.noPickup[p.id] = sim.t + 99; }
		else if (o.ball === 'rival') { b.x = rival.x; b.z = rival.z; sim.attachBall(rival, 'R'); b.heldAt = sim.t; b.heldBy = rival; }
		else if (o.ball === 'companero') { b.x = mate.x; b.z = mate.z; sim.attachBall(mate, 'R'); b.heldAt = sim.t; b.heldBy = mate; mate.brain = mate.brain || { goal: null, queue: [], nextDecide: sim.t + 99, pendingThrow: null, launchAt: null }; }
		else { // lejos: el punto libre más alejado de todos
			let bp = null, bd = -1;
			for (let a = 0; a < 48; a++) for (const rr of [0.3, 0.6, 0.85]) {
				const x = Math.cos(a / 48 * 6.283) * HL * rr, z = Math.sin(a / 48 * 6.283) * HW * rr;
				let m = Infinity; for (const q of sim.players) m = Math.min(m, Math.hypot(q.x - x, q.z - z));
				if (m > bd) { bd = m; bp = { x, z }; }
			}
			b.x = bp.x; b.z = bp.z; for (const q of sim.players) b.noPickup[q.id] = sim.t + 99;
		}
		sim.idleT = 0;
		return { x: p.x, z: p.z, clear: s.clear, mate: mate && { x: mate.x, z: mate.z }, rival: rival && { x: rival.x, z: rival.z }, yaw, ball: { x: b.x, z: b.z } };
	};
	L.estado = function () {
		const G = window.__tb, sim = G.sim, p = sim.human, b = sim.ball, v = G.view;
		return { t: sim.t, st: sim.state, playing: sim.playing, paused: !!G.paused, speed: G.speed, frames: ct.frames, steps: ct.steps, camMode: v.camMode, yaw: v.yaw, pitch: v.pitch, camDist: G.camDist,
			me: { x: p.x, z: p.z, y: p.y, vx: p.vx, vz: p.vz, state: p.state, sta: p.stamina, sp: p.sprinting, ss: p.shootStart, ks: p.kickStart, pa: p.passStart, cat: p.catapult && p.catapult.role, hold: b.holder === p, fa: p.fa, lunge: !!p.lunge, stun: sim.isStunned(p), in: p.in, botControl: !!p.botControl },
			ball: { x: b.x, y: b.y, z: b.z, holder: b.holder ? (b.holder === p ? 'yo' : b.holder.team === p.team ? 'companero' : 'rival') : null } };
	};
	L.marca = function () { return { s: ct.steps, f: ct.frames, ne: ct.ev.length, nk: ct.keys.length, nt: ct.touches.length, t: window.__tb.sim.t }; };
	L.traza = function (s0) { return ct.trace.filter((e) => e.s > s0); };
	L.eventos = function (s0) { return ct.ev.filter((e) => e.s > s0); };
	L.teclas = function (n0) { return ct.keys.slice(Math.max(0, n0 - (ct.keys.length >= 400 ? 0 : 0))); };
	L.proyectar = function (x, y, z) { return window.__tb.view.project(x, y, z); };
	L.rect = function (sel) { const e = document.querySelector(sel); if (!e) return null; const r = e.getBoundingClientRect(); const cs = getComputedStyle(e); return { x: r.left, y: r.top, w: r.width, h: r.height, vis: r.width > 0 && r.height > 0 && cs.display !== 'none' && cs.visibility !== 'hidden' && !e.closest('[hidden]') }; };
	L.fps = function () { const a = ct.frameMs.slice(-30); const m = a.reduce((s, x) => s + x, 0) / Math.max(1, a.length); return { ms: m, fps: 1000 / m }; };
}

// ───────────────────────────────────────────────────────────────────────────
// Navegador
// ───────────────────────────────────────────────────────────────────────────
let HTML = null, THREE_SRC = null;
const CONSOLE = [];
async function abrir(browser, opts, tag) {
	const ctx = await browser.newContext(opts);
	await ctx.addInitScript(`(${PAGE_LIB})()`);
	const page = await ctx.newPage();
	page.on('console', (msg) => { const tx = msg.text(); if (msg.type() === 'error' && !/GL Driver|GPU stall|swiftshader|WebGL-|GroupMarkerNotSet|Automatic fallback/i.test(tx)) CONSOLE.push(`[${tag}] ${tx}`); });
	page.on('pageerror', (e) => CONSOLE.push(`[${tag}] pageerror: ${e.message}`));
	if (THREE_SRC) await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: THREE_SRC }));
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForFunction(() => window.__tb && window.__tb.view && window.__tb.sim, null, { timeout: 90000 });
	return { ctx, page };
}
// Prepara las preferencias como el jugador en «Preparar partida» y pulsa Jugar. Corredor con 1 partido jugado: 2 habilidades
// desbloqueadas (Turbo, Dash) y 2 bloqueadas (Fantasma, Robo).
async function aJugar(page, { ready = true } = {}) {
	await page.evaluate(() => {
		const G = window.__tb;
		Object.assign(G.prefs, { fieldSize: 'Amplio', stadium: 'Playa', role: 'Corredor', length: 'Completa', camMode: 'ball', camSens: 1, camDist: 1 });
		G.dbg.Profile.data.coach.skipped = true;
		G.dbg.Profile.data.positions.Corredor = 1;
	});
	await page.click('#play', { force: true });
	await page.waitForFunction(() => window.__tb.sim && !window.__tb.bg && window.__tb.sim.human, null, { timeout: 30000 });
	await page.evaluate(() => window.__ctlib.instalar());
	await page.waitForSelector('#ready', { timeout: 30000 });
	if (ready) { await page.click('#ready', { force: true }); await esperaJuego(page); }
}
const esperaJuego = (page) => page.waitForFunction(() => window.__tb.sim.playing, null, { timeout: 120000, polling: 100 });
const est = (page) => page.evaluate(() => window.__ctlib.estado());
const marca = (page) => page.evaluate(() => window.__ctlib.marca());
const escena = (page, o) => page.evaluate((o) => window.__ctlib.escena(o), o || {});
const traza = (page, s0) => page.evaluate((s) => window.__ctlib.traza(s), s0);
const eventos = (page, s0) => page.evaluate((s) => window.__ctlib.eventos(s), s0);
async function esperaSim(page, secs) {
	const t0 = await page.evaluate(() => window.__tb.sim.t);
	await page.waitForFunction((t) => window.__tb.sim.t >= t, t0 + secs, { timeout: 120000 + secs * 8000 });
}
async function esperaFrames(page, n) {
	const f0 = await page.evaluate(() => window.__ct.frames);
	await page.waitForFunction((f) => window.__ct.frames >= f, f0 + n, { timeout: 60000 + n * 3000 });
}
async function asentar(page) { await esperaJuego(page); await page.evaluate(() => window.__ctlib.calma(true)); await esperaFrames(page, 6); }
// Teclas: page.keyboard manda Input.dispatchKeyEvent por CDP (lo mismo que un teclado de verdad para la página).
const kd = (page, k) => page.keyboard.down(k), ku = (page, k) => page.keyboard.up(k);
async function mantener(page, keys, secs) { for (const k of keys) await kd(page, k); await esperaSim(page, secs); for (const k of keys.slice().reverse()) await ku(page, k); }
async function pulsar(page, k) { await kd(page, k); await ku(page, k); }
// Primer paso de la traza (desde s0) que cumple fn; latencia en fotogramas dibujados desde la tecla (f de la tecla).
function primero(tr, fn) { for (const e of tr) if (fn(e)) return e; return null; }
const ang = (ax, az, bx, bz) => { const la = Math.hypot(ax, az), lb = Math.hypot(bx, bz); if (la < 1e-6 || lb < 1e-6) return null; return Math.acos(Math.max(-1, Math.min(1, (ax * bx + az * bz) / (la * lb)))) * 180 / Math.PI; };
const mean = (a) => (a.length ? a.reduce((s, x) => s + x, 0) / a.length : null);
// Dirección esperada en el suelo para una combinación de teclas, con la cámara (cf) que se veía.
function dirEsperada(keys, cfx, cfz) {
	const f = { x: cfx, z: cfz }, r = { x: -cfz, z: cfx };
	let mx = 0, mz = 0;
	if (keys.includes('KeyW')) mz += 1; if (keys.includes('KeyS')) mz -= 1; if (keys.includes('KeyD')) mx += 1; if (keys.includes('KeyA')) mx -= 1;
	return { x: f.x * mz + r.x * mx, z: f.z * mz + r.z * mx };
}
const LAT = []; // latencias medidas (fotogramas)

// ───────────────────────────────────────────────────────────────────────────
// 1. Teclado y ratón (PC)
// ───────────────────────────────────────────────────────────────────────────
async function pruebasTeclado(browser) {
	console.log('\n1 · Teclado y ratón (PC, 960 × 540)');
	const { ctx, page } = await abrir(browser, { viewport: { width: 960, height: 540 }, deviceScaleFactor: 1 }, 'pc');
	const CB = await page.evaluate(() => { const C = window.__tb.dbg.C; return { run: C.Body.RunSpeed, sprint: C.Body.SprintSpeed, drain: C.Body.Stamina.SprintDrain, max: C.Body.Stamina.Max, min: C.Body.Stamina.MinToSprint, regen: C.Body.Stamina.Regen, regenDelay: C.Body.Stamina.RegenDelay, tap: C.Arcade.AimPass.tapTime, chargeTime: C.Arcade.Shot.chargeTime, perf: [C.Arcade.ShotStyle.perfectFrom, C.Arcade.ShotStyle.perfectTo], tackleCd: C.Tackle.Cooldown, unstuck: C.Match.UnstuckDelay }; });
	await aJugar(page);
	const fps0 = await page.evaluate(() => window.__ctlib.fps());
	console.log(`  (vista previa a ${r1(fps0.fps)} FPS; cada fotograma ≈ ${Math.round(fps0.ms)} ms)`);

	// ── W A S D relativo a la cámara, en las tres cámaras ──
	const camModes = [['ball', [0.35, 2.4]], ['follow', [-0.5]], ['side', [0]]];
	const dirRes = {};
	for (const [mode, yaws] of toca('W A S D') ? camModes : []) {
		const errs = [], vErrs = [], scr = [];
		let lat = [];
		for (const yaw of yaws) {
			for (const keys of [['KeyW'], ['KeyD'], ['KeyS'], ['KeyA'], ['KeyW', 'KeyD']]) {
				const sc = await escena(page, { ball: 'lejos', yaw, cam: mode });
				void sc;
				await asentar(page);
				const p0 = await page.evaluate(() => { const p = window.__tb.sim.human; return window.__ctlib.proyectar(p.x, 0, p.z); });
				const m = await marca(page);
				await mantener(page, keys, 0.55);
				const p1 = await page.evaluate(() => { const p = window.__tb.sim.human; return window.__ctlib.proyectar(p.x, 0, p.z); });
				const tr = await traza(page, m.s);
				const kev = (await page.evaluate((n) => window.__ct.keys.slice(-n), 2 * keys.length));
				const kdown = kev.find((k) => k.type === 'keydown'), klast = kev.filter((k) => k.type === 'keydown').slice(-1)[0], kup = kev.find((k) => k.type === 'keyup') || { s: 1e12 };
				// Solo los pasos con toda la combinación pulsada (entre la última tecla pulsada y la primera soltada).
				const moving = tr.filter((e) => Math.hypot(e.dx, e.dz) > 0.05 && e.s > klast.s && e.s <= kup.s);
				for (const e of moving) { const w = dirEsperada(keys, e.cfx, e.cfz), a = ang(e.dx, e.dz, w.x, w.z); if (a !== null) errs.push(a); }
				const first = primero(tr, (e) => Math.hypot(e.dx, e.dz) > 0.05);
				if (first && kdown) lat.push(first.f - kdown.f + 1);
				const lastMv = moving[moving.length - 1];
				if (lastMv) { const w = dirEsperada(keys, lastMv.cfx, lastMv.cfz), a = ang(lastMv.vx, lastMv.vz, w.x, w.z); if (a !== null) vErrs.push(a); }
				// En pantalla: W = hacia arriba, D = hacia la derecha, S = abajo, A = izquierda.
				const want = { x: (keys.includes('KeyD') ? 1 : 0) - (keys.includes('KeyA') ? 1 : 0), y: (keys.includes('KeyS') ? 1 : 0) - (keys.includes('KeyW') ? 1 : 0) };
				const sa = ang(p1.x - p0.x, p1.y - p0.y, want.x, want.y);
				if (sa !== null) scr.push(sa);
				await esperaSim(page, 0.25);
			}
		}
		LAT.push(...lat.map((x) => ({ control: 'WASD', frames: x })));
		const mE = mean(errs), xE = errs.length ? Math.max(...errs) : null, mV = mean(vErrs), mS = mean(scr), xS = scr.length ? Math.max(...scr) : null;
		dirRes[mode] = { mE, xE, mV, mS, xS, n: errs.length, lat: Math.max(...lat) };
		const label = { ball: 'Balón', follow: 'Detrás', side: 'Lateral' }[mode];
		const ok = mE !== null && mE <= U.angMean && xE <= U.angMax && mV <= U.velAng;
		rec('teclado', `W A S D relativo a la cámara (${label})`, ok ? 'ok' : 'falla', `error medio ${r1(mE)}° (máx ${r1(xE)}°), velocidad ${r1(mV)}°, en pantalla ${r1(mS)}° (máx ${r1(xS)}°), ${errs.length} pasos`,
			ok ? '' : mode === 'side' ? 'con la cámara lateral W no va «hacia arriba» de la pantalla: el movimiento usa view.yaw, que esta cámara no usa (06_ui.js applyInput)' : 'la dirección no sigue a la cámara');
	}
	if (toca('W A S D')) rec('latencia', 'W A S D → entrada en la simulación', Math.max(...LAT.map((l) => l.frames)) <= U.latFrames ? 'ok' : 'falla', `${Math.max(...LAT.map((l) => l.frames))} fotograma(s) (máx.), media ${r1(mean(LAT.map((l) => l.frames)))}`);

	// ── Shift: sprint, gasto de energía y fin del sprint (a ×4 con el botón de velocidad) ──
	await prueba('teclado', 'Shift sprint: más rápido que correr', async () => {
		const v = [];
		for (const keys of [['KeyW'], ['KeyW', 'ShiftLeft']]) {
			await escena(page, { ball: 'lejos', yaw: 0, lane: 30 }); await asentar(page);
			const m = await marca(page);
			await mantener(page, keys, 1.1);
			const tr = await traza(page, m.s);
			// Solo con todas las teclas pulsadas: entre la última pulsada y la primera soltada (con 2–3 FPS puede caer un
			// fotograma entre soltar Shift y soltar W).
			const kev = await page.evaluate((n) => window.__ct.keys.slice(-n), 2 * keys.length);
			const kl = kev.filter((k) => k.type === 'keydown').slice(-1)[0], ku1 = kev.find((k) => k.type === 'keyup');
			const last = tr.filter((e) => e.s > kl.s && e.s <= ku1.s).slice(-12);
			v.push({ spd: mean(last.map((e) => Math.hypot(e.vx, e.vz))), sp: last.every((e) => e.sp), sta: last.length ? last[last.length - 1].sta : null });
		}
		const ratio = v[1].spd / v[0].spd;
		return okIf(v[1].sp && !v[0].sp && Math.abs(ratio - CB.sprint / CB.run) < 0.08, `correr ${r1(v[0].spd)} studs/s, sprint ${r1(v[1].spd)} studs/s (×${r2(ratio)}; esperado ×${r2(CB.sprint / CB.run)}); energía tras 1,1 s de sprint ${r1(v[1].sta)}`, 'Shift no acelera');
	});
	await prueba('teclado', 'Shift sprint continuo: vacía la energía en ≈ 7,5 s y deja de esprintar', async () => {
		await escena(page, { ball: 'lejos', yaw: 0 }); await asentar(page);
		// Botón de velocidad ×1 → ×2 → ×4 (también se comprueba aquí la proporción de tiempo de partido por fotograma).
		const rate = async () => { const a = await est(page); await esperaFrames(page, 8); const b = await est(page); return (b.t - a.t) / (b.frames - a.frames); };
		const k1 = await rate();
		await page.click('#bSpd'); const k2 = await rate(); const s2 = await page.textContent('#bSpd');
		await page.click('#bSpd'); const k4 = await rate(); const s4 = await page.textContent('#bSpd');
		await page.evaluate(() => { const p = window.__tb.sim.human; p.stamina = window.__tb.dbg.C.Body.Stamina.Max; });
		const m = await marca(page);
		// Octógono sin soltar nunca la dirección (la tecla nueva se pulsa antes de soltar la anterior): entrada continua.
		const ring = [['KeyW'], ['KeyW', 'KeyD'], ['KeyD'], ['KeyD', 'KeyS'], ['KeyS'], ['KeyS', 'KeyA'], ['KeyA'], ['KeyA', 'KeyW']];
		await kd(page, 'ShiftLeft');
		let held = [], tEnd = null;
		for (let i = 0; i < 60; i++) {
			const want = ring[i % ring.length];
			for (const k of want) if (!held.includes(k)) await kd(page, k);
			for (const k of held) if (!want.includes(k)) await ku(page, k);
			held = want.slice();
			await esperaSim(page, 0.5);
			const e = await est(page);
			if (e.me.sta <= 0 && tEnd === null) tEnd = e.t;
			if (tEnd !== null && e.t - tEnd > 3.2) break;
		}
		for (const k of held) await ku(page, k);
		await ku(page, 'ShiftLeft');
		await esperaSim(page, 1.0);
		await page.click('#bSpd'); const s1 = await page.textContent('#bSpd');
		const tr = await traza(page, m.s);
		const speedOk = Math.abs(k2 / k1 - 2) < 0.25 && Math.abs(k4 / k1 - 4) < 0.5 && s2 === '×2' && s4 === '×4' && s1 === '×1';
		rec('teclado', 'Botón ×1 / ×2 / ×4', speedOk ? 'ok' : 'falla', `partido por fotograma ×1 ${r2(k1)} s, ×2 ${r2(k2)} s (${r2(k2 / k1)}×), ×4 ${r2(k4)} s (${r2(k4 / k1)}×); vuelve a ${s1}`, speedOk ? '' : 'la velocidad no se multiplica como dice el botón');
		const spStart = primero(tr, (e) => e.sp), empty = primero(tr, (e) => e.sta <= 0);
		// Tiempo esprintando de verdad (pasos con sprint) hasta vaciarse; los pasos sin sprint por medio (un choque, un
		// tambaleo) no gastan y se cuentan aparte.
		const dur = spStart && empty ? tr.filter((e) => e.t >= spStart.t && e.t <= empty.t && e.sp).length / 60 : null;
		const gaps = spStart && empty ? tr.filter((e) => e.t > spStart.t && e.t <= empty.t && !e.sp).length : null;
		const gapStates = spStart && empty ? [...new Set(tr.filter((e) => e.t > spStart.t && e.t <= empty.t && !e.sp).map((e) => e.ps + (Math.hypot(e.dx, e.dz) < 0.1 ? '/sin entrada' : '')))].join(', ') : '';
		const after = empty ? tr.filter((e) => e.t > empty.t && e.isp) : [];
		const stopped = after.filter((e) => e.t <= empty.t + CB.regenDelay && e.sp).length;
		// Con Shift mantenido tras vaciarse: ¿vuelve a esprintar a ratos (histéresis MinToSprint)?
		const re = primero(after, (e) => e.sp);
		let burst = 0; if (re) { for (const e of after) if (e.t >= re.t) { if (e.sp) burst += 1 / 60; else break; } }
		const ok = dur !== null && Math.abs(dur - CB.max / CB.drain) <= 0.25 && stopped === 0;
		rec('teclado', 'Shift mantenido con la energía vacía', re ? 'dudoso' : 'ok', re ? `vuelve a esprintar ${r2(re.t - empty.t)} s después de vaciarse, a tirones de ${r2(burst)} s (MinToSprint = ${CB.min})` : 'no vuelve a esprintar hasta soltar', re ? 'con Shift pegado el sprint va a tirones (se vacía, se corta, recupera 8 y vuelve); por diseño del Config, pero se nota como un fallo' : '');
		return okIf(ok, `sprint continuo de ${r2(dur)} s hasta energía 0 (esperado ${r2(CB.max / CB.drain)} s; ${gaps} pasos sin sprint por medio${gaps ? ': ' + gapStates : ''}, sin gasto); tras vaciarse, pasos con sprint en ${CB.regenDelay} s: ${stopped}`, 'el sprint no dura lo que dice el Config o no se corta al vaciarse');
	});
	await prueba('teclado', 'Shift sin moverse no gasta energía', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		const m = await marca(page);
		await mantener(page, ['ShiftLeft'], 1.0);
		const tr = await traza(page, m.s);
		const minSta = Math.min(...tr.map((e) => e.sta)), anySp = tr.some((e) => e.sp);
		return okIf(minSta >= 99.9 && !anySp, `energía mínima ${r1(minSta)}, sprint ${anySp ? 'sí' : 'no'}`, 'gasta energía parado');
	});

	// ── Espacio con balón: barra de fuerza y tiro ──
	const tiros = [];
	for (const hold of toca('Espacio con balón') ? [0.1, 0.5, 1.0, 2.2] : []) {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'Space');
		await esperaSim(page, hold);
		const meter = await page.evaluate(() => { const sm = document.querySelector('#shotmeter'); return { vis: !sm.hidden, h: parseFloat(sm.querySelector('i').style.height) || 0, txt: document.querySelector('#shotpct').textContent }; });
		await ku(page, 'Space');
		await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'shot' && e.me);
		const keys = await page.evaluate(() => window.__ct.keys.slice(-2));
		const dn = keys.find((k) => k.type === 'keydown' && k.code === 'Space'), up = keys.find((k) => k.type === 'keyup' && k.code === 'Space');
		const tr = await traza(page, m.s);
		const shotStep = ev[0] ? ev[0].s : null;
		const lat = shotStep && up ? (tr.find((e) => e.s === shotStep) || {}).f - up.f + 1 : null;
		const heldSim = up && dn ? up.t - dn.t : null;
		tiros.push({ hold, heldSim, meter, shot: ev[0] || null, lat });
		if (lat !== null) LAT.push({ control: 'Espacio (soltar → tiro)', frames: lat });
	}
	await prueba('teclado', 'Espacio: soltar en la franja dorada = tiro perfecto', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'Space');
		const mid = (CB.perf[0] + CB.perf[1]) / 2 * CB.chargeTime;
		await page.waitForFunction((h) => { const p = window.__tb.sim.human; return p.shootStart !== null && window.__tb.sim.t - p.shootStart >= h; }, mid - 0.06, { timeout: 60000 });
		const txt = await page.evaluate(() => document.querySelector('#shotpct').textContent);
		await ku(page, 'Space'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'shot' && e.me);
		return okIf(ev.length === 1 && ev[0].quality === 'perfecto', `barra «${txt}»; tiro ${ev.length ? ev[0].quality + ' ' + Math.round(ev[0].fq * 100) + ' %' : 'NINGUNO'}`, 'soltando en la franja dorada no sale el tiro perfecto');
	});
	await prueba('teclado', 'Espacio con balón: mantener = barra de fuerza, soltar = tiro', async () => {
		const fired = tiros.filter((x) => x.shot);
		const mono = fired.every((x, i) => i === 0 || x.shot.fq >= fired[i - 1].shot.fq - 1e-6);
		const meterOk = tiros.filter((x) => x.hold >= 0.5).every((x) => x.meter.vis && x.meter.h > 0);
		// La barra que se ve antes de soltar y la fuerza del tiro: como mucho un fotograma de carga de diferencia.
		const gap = Math.max(...fired.filter((x) => x.hold >= 0.5 && x.hold <= 1.0).map((x) => Math.abs(x.shot.fq * 100 - x.meter.h)));
		const perf = tiros.find((x) => x.hold === 1.0), over = tiros.find((x) => x.hold === 2.2);
		const ok = fired.length === tiros.length && mono && meterOk && gap <= 20;
		const med = tiros.map((x) => `${x.hold}s→${x.shot ? Math.round(x.shot.fq * 100) + '% ' + x.shot.quality : 'NADA'} (barra ${Math.round(x.meter.h)}%)`).join(', ');
		void perf;
		const extra = over && over.shot && over.shot.quality !== 'sobrecarga' ? ' · 2,2 s no dio «sobrecarga»' : '';
		return okIf(ok, med + `; barra vs tiro ≤ ${r1(gap)} puntos` + extra, 'la barra no carga o el tiro no sale con la fuerza mostrada');
	});
	if (tiros.length) rec('latencia', 'Espacio soltar → tiro', Math.max(...tiros.map((x) => x.lat || 99)) <= U.latFrames ? 'ok' : 'falla', `${Math.max(...tiros.map((x) => x.lat || 99))} fotograma(s)`);

	// ── Espacio sin balón: patada al balón suelto (en el suelo y en el aire) y fallo lejos ──
	await prueba('teclado', 'Espacio sin balón: patea el balón suelto cercano', async () => {
		await escena(page, { ball: 'cerca', ballD: 5 }); await asentar(page);
		const m = await marca(page);
		await pulsar(page, 'Space');
		await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'bigKick' && e.me);
		const st = await est(page);
		return okIf(ev.length === 1 && st.me.ks === null, `patadas ${ev.length}${ev[0] ? ' (fuerza ' + Math.round(ev[0].fq * 100) + ' %)' : ''}; carga limpia ${st.me.ks === null ? 'sí' : 'NO'}`, 'no patea el balón suelto');
	});
	await prueba('teclado', 'Espacio sin balón: mantener cerca = patada al instante', async () => {
		await escena(page, { ball: 'cerca', ballD: 3 }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'Space'); await esperaSim(page, 0.6);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'bigKick' && e.me);
		await ku(page, 'Space'); await esperaFrames(page, 2);
		const ev2 = (await eventos(page, m.s)).filter((e) => (e.k === 'bigKick' || e.k === 'whiff') && e.me);
		return okIf(ev.length === 1, `patada automática a los ${ev[0] ? r2(ev[0].t - m.t) : '—'} s, eventos al soltar: ${ev2.map((e) => e.k).join(', ')}`, 'manteniendo Espacio junto al balón no patea');
	});
	await prueba('teclado', 'Espacio sin balón: balón en el aire = volea', async () => {
		await escena(page, { ball: 'aire' }); await asentar(page);
		await page.evaluate(() => { const b = window.__tb.sim.ball, p = window.__tb.sim.human; b.x = p.x + p.fx * 4; b.z = p.z + p.fz * 4; b.y = 11; b.vy = 8; b.vx = b.vz = 0; });
		const m = await marca(page);
		await pulsar(page, 'Space');
		await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'bigKick' && e.me);
		return okIf(ev.length === 1 && ev[0].high, ev.length ? `patada ${ev[0].high ? 'en el aire (volea)' : 'baja'}` : 'sin patada', 'no patea el balón en el aire');
	});
	await prueba('teclado', 'Espacio sin balón lejos: no patea y avisa al soltar', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'Space'); await esperaSim(page, 1.2);
		const mid = await est(page);
		const info = await page.evaluate(() => document.querySelector('#shotinfo').textContent);
		await ku(page, 'Space'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && (e.k === 'bigKick' || e.k === 'whiff'));
		const st = await est(page);
		return okIf(mid.me.ks !== null && ev.length === 1 && ev[0].k === 'whiff' && st.me.ks === null, `mientras se mantiene: carga ${mid.me.ks !== null ? 'sí' : 'no'} («${info.trim()}»); al soltar: ${ev.map((e) => e.k).join(', ') || 'nada'}; carga limpia ${st.me.ks === null ? 'sí' : 'NO'}`, 'el fallo sin balón no se limpia o patea');
	});

	// ── E: pase directo, pase apuntado y «¡Pásamela!» ──
	await prueba('teclado', 'E toque = pase directo', async () => {
		await escena(page, { ball: 'mano', mate: 22 }); await asentar(page);
		const m = await marca(page);
		await pulsar(page, 'KeyE'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'pass' && e.me);
		const tr = await traza(page, m.s);
		const up = (await page.evaluate(() => window.__ct.keys.slice(-1)))[0];
		const lat = ev[0] && up ? (tr.find((e) => e.s === ev[0].s) || {}).f - up.f + 1 : null;
		if (lat !== null) LAT.push({ control: 'E toque → pase', frames: lat });
		return okIf(ev.length === 1 && ev[0].direct, ev.length ? `pase ${ev[0].direct ? 'directo' : ev[0].aimed ? 'apuntado' : '?'} en ${lat} fotograma(s)` : 'sin pase', 'el toque de E no pasa');
	});
	await prueba('teclado', 'E mantener = pase apuntado (parábola y metros)', async () => {
		await escena(page, { ball: 'mano', mate: 40 }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'KeyE'); await esperaSim(page, 0.8);
		const mid = await page.evaluate(() => { const tag = document.querySelector('#aimtag'); const v = window.__tb.view; return { tag: !tag.hidden, txt: tag.textContent, arc: !!(v.arc && v.arc.visible), aim: !!window.__tb.sim.aimPreview() }; });
		await page.screenshot({ path: path.join(OUT_IMG, 'controles_pc_pase_apuntado.png') });
		await ku(page, 'KeyE'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'pass' && e.me);
		const after = await page.evaluate(() => ({ tag: !document.querySelector('#aimtag').hidden, aim: !!window.__tb.sim.aimPreview() }));
		return okIf(mid.aim && mid.tag && ev.length === 1 && ev[0].aimed && !after.tag, `mientras: guía ${mid.aim ? 'sí' : 'no'}, etiqueta «${mid.txt.replace(/\s+/g, ' ').trim()}», arco ${mid.arc ? 'sí' : 'no'}; al soltar: pase ${ev[0] ? (ev[0].aimed ? 'apuntado de ' + Math.round(ev[0].dist) + ' studs' : 'directo') : 'NINGUNO'}; la guía se borra ${after.tag ? 'NO' : 'sí'}`, 'el pase apuntado no se ve o no sale');
	});
	await prueba('teclado', 'E sin balón con un compañero con él = «¡Pásamela!»', async () => {
		await escena(page, { ball: 'companero', mate: 18 }); await asentar(page);
		const label = await page.evaluate(() => document.querySelector('.act[data-a=pass] span').textContent);
		const m = await marca(page);
		// La E con el compañero quieto (si piensa antes, a veces pasa solo y no hay nada que pedir); luego vuelve a pensar
		// y tiene que atender la petición.
		await pulsar(page, 'KeyE'); await esperaFrames(page, 1);
		await page.evaluate(() => window.__ctlib.calma(true, true));
		await esperaSim(page, 2.5);
		const ev = await eventos(page, m.s);
		const req = ev.filter((e) => e.k === 'passRequest' && e.me), pass = ev.filter((e) => e.k === 'pass' && e.toMe);
		await page.evaluate(() => window.__ctlib.calma(true));
		return okIf(req.length === 1 && pass.length >= 1, `botón «${label}»; petición ${req.length ? 'sí' : 'no'}; el compañero te la pasa ${pass.length ? 'a los ' + r2(pass[0].t - m.t) + ' s' : 'NO'}`, 'el compañero no atiende la petición', req.length === 1);
	});

	// ── F placaje, V salto, R aventar ──
	await prueba('teclado', 'F placaje (y enfriamiento)', async () => {
		await escena(page, { ball: 'rival', rival: 4 }); await asentar(page); // placaje legal: el rival lleva el balón
		const m = await marca(page);
		await pulsar(page, 'KeyF'); await esperaFrames(page, 2);
		await pulsar(page, 'KeyF'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'tackleStart' && e.me);
		const tr = await traza(page, m.s);
		const k = (await page.evaluate(() => window.__ct.keys.filter((x) => x.code === 'KeyF' && x.type === 'keydown').slice(-2)))[0];
		const lat = ev[0] && k ? (tr.find((e) => e.s === ev[0].s) || {}).f - k.f + 1 : null;
		if (lat !== null) LAT.push({ control: 'F → placaje', frames: lat });
		return okIf(ev.length === 1, `placajes ${ev.length} con 2 pulsaciones seguidas (enfriamiento ${CB.tackleCd} s), latencia ${lat} fotograma(s)`, 'F no placa o ignora el enfriamiento');
	});
	await prueba('teclado', 'V salto (sin doble salto)', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		const m = await marca(page);
		await pulsar(page, 'KeyV');
		await page.waitForFunction(() => window.__tb.sim.human.y > 0.3, null, { timeout: 30000 });
		await pulsar(page, 'KeyV'); // segunda pulsación con el Blandito en el aire
		await esperaSim(page, 1.2);
		const tr = await traza(page, m.s);
		const kv = await page.evaluate(() => window.__ct.keys.filter((x) => x.code === 'KeyV' && x.type === 'keydown').slice(-2));
		const maxY = Math.max(...tr.map((e) => e.y));
		let jumps = 0, air = 0; for (let i = 1; i < tr.length; i++) { if (tr[i].y > 0 && tr[i - 1].y === 0) jumps++; if (tr[i - 1].y > 0.05 && tr[i].y > 0.05 && tr[i].vy - tr[i - 1].vy > 5) air++; } // air = impulso hacia arriba sin tocar el suelo (el aterrizaje no cuenta)
		const at2 = tr.filter((e) => e.s <= kv[1].s).slice(-1)[0];
		const first = primero(tr, (e) => e.y > 0);
		const lat = first ? first.f - kv[0].f + 1 : null;
		if (lat !== null) LAT.push({ control: 'V → salto', frames: lat });
		return okIf(maxY > 2 && jumps === 1 && air === 0, `altura máx. ${r1(maxY)} studs; segunda V pulsada a ${r1(at2 ? at2.y : 0)} studs de altura → saltos en el aire ${air}, despegues ${jumps}; latencia ${lat} fotograma(s)`, 'no salta o salta dos veces');
	});
	await prueba('teclado', 'R mantener junto a un compañero = catapulta; soltar = lanza', async () => {
		await escena(page, { ball: 'lejos', mate: 4 }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'KeyR'); await esperaSim(page, 1.0);
		const mid = await est(page);
		await ku(page, 'KeyR'); await esperaSim(page, 0.4);
		const ev = await eventos(page, m.s);
		const start = ev.filter((e) => e.k === 'catapultStart' && e.L), launch = ev.filter((e) => e.k === 'catapult');
		const st = await est(page);
		return okIf(start.length === 1 && mid.me.cat === 'launcher' && launch.length >= 1 && st.me.cat === null, `empieza ${start.length ? 'sí' : 'no'}, cargando ${mid.me.cat || '—'}, lanzamiento ${launch.length ? 'sí' : 'NO'}`, 'R no catapulta o no suelta');
	});

	// ── Habilidades Q Z X C / 1–4 ──
	await prueba('teclado', 'Q/Z/X/C: desbloqueadas, bloqueadas y enfriamiento', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		const bar = await page.evaluate(() => [...document.querySelectorAll('#abils .ab')].map((b) => ({ icon: b.querySelector('b').textContent, locked: b.classList.contains('locked'), cd: b.querySelector('.cd').textContent, vis: b.style.display !== 'none' })));
		const m = await marca(page);
		await pulsar(page, 'KeyQ'); await esperaFrames(page, 2);
		await pulsar(page, 'KeyQ'); await esperaFrames(page, 2);
		await pulsar(page, 'Digit1'); await esperaFrames(page, 2);
		await pulsar(page, 'KeyZ'); await esperaFrames(page, 2);
		await pulsar(page, 'KeyX'); await esperaFrames(page, 1);
		const nope = await page.evaluate(() => [...document.querySelectorAll('#abils .ab')].map((b) => b.classList.contains('nope')));
		await esperaFrames(page, 1);
		await pulsar(page, 'KeyC'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => (e.k === 'ability' || e.k === 'abilityFail') && e.me);
		const names = ev.map((e) => (e.k === 'abilityFail' ? '✗' : '') + e.name);
		const cd = await page.evaluate(() => document.querySelector('#abils .ab .cd').textContent);
		const notice = await page.evaluate(() => { const n = document.querySelector('#notice'); return n.hidden ? '' : n.textContent; });
		const ok = names.join(',') === 'Turbo,Dash' && bar[2].locked && bar[3].locked && !bar[0].locked && cd !== '';
		const r = okIf(ok, `barra: ${bar.map((b) => b.icon + (b.locked ? '(🔒' + b.cd + ')' : '')).join(' ')}; Q,Q,1,Z,X,C → ${names.join(', ') || 'nada'}; espera mostrada «${cd}»`, 'las habilidades no responden como deben');
		// Pantalla limpia (U-13): una habilidad bloqueada no saca texto; el botón pulsado hace el gesto de «no» y los demás no.
		rec('teclado', 'Habilidad bloqueada: el botón responde al pulsarla', nope[2] && !nope[0] && !nope[1] ? 'ok' : 'dudoso', `gesto «nope» tras pulsar X: ${nope.map((v) => (v ? 'sí' : 'no')).join(', ')}; aviso de texto: «${notice || 'ninguno'}»`, 'pulsar una habilidad bloqueada no da ninguna respuesta');
		return r;
	});

	// ── T, H, B, [ ], Tab, G ──
	await prueba('teclado', 'T emote', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		await page.evaluate(() => { window.__tb.emoteAt = 0; });
		const n0 = await page.evaluate(() => window.__tb.view.emotes.length);
		await pulsar(page, 'KeyT'); await esperaFrames(page, 1);
		const n1 = await page.evaluate(() => window.__tb.view.emotes.length);
		return okIf(n1 > n0, `emotes en pantalla ${n0} → ${n1}`, 'T no muestra el emote');
	});
	await prueba('teclado', 'H ayuda (abre y cierra)', async () => {
		await pulsar(page, 'KeyH'); const a = await page.evaluate(() => !document.querySelector('#help').hidden);
		await pulsar(page, 'KeyH'); const b = await page.evaluate(() => !document.querySelector('#help').hidden);
		return okIf(a && !b, `abre ${a ? 'sí' : 'no'}, cierra ${!b ? 'sí' : 'no'}`, 'H no alterna la ayuda');
	});
	await prueba('teclado', 'B y botón 🎥: cámara Balón → Detrás → Lateral → Balón', async () => {
		await escena(page, { ball: 'lejos', cam: 'ball' }); await asentar(page);
		const seq = [(await est(page)).camMode];
		for (let i = 0; i < 2; i++) { await pulsar(page, 'KeyB'); seq.push((await est(page)).camMode); }
		await page.click('#bCam'); seq.push((await est(page)).camMode);
		return okIf(seq.join('>') === 'ball>follow>side>ball', seq.join(' → '), 'el ciclo de cámaras no es el esperado');
	});
	await prueba('teclado', '[ y ] giran la cámara', async () => {
		await escena(page, { ball: 'lejos', yaw: 0, cam: 'ball' }); await asentar(page);
		const a = await est(page); await mantener(page, ['BracketRight'], 0.5); const b = await est(page); await mantener(page, ['BracketLeft'], 0.5); const c = await est(page);
		return okIf(b.yaw > a.yaw + 0.05 && c.yaw < b.yaw - 0.05, `yaw ${r2(a.yaw)} → ] ${r2(b.yaw)} → [ ${r2(c.yaw)} rad`, 'los corchetes no giran');
	});
	await prueba('teclado', 'Tab marcador (mientras se mantiene)', async () => {
		await kd(page, 'Tab'); await esperaFrames(page, 1); const a = await page.evaluate(() => !document.querySelector('#scoreboard').hidden);
		await ku(page, 'Tab'); await esperaFrames(page, 1); const b = await page.evaluate(() => !document.querySelector('#scoreboard').hidden);
		return okIf(a && !b, `visible al mantener ${a ? 'sí' : 'no'}, se oculta al soltar ${!b ? 'sí' : 'no'}`, 'Tab no muestra el marcador');
	});
	await prueba('teclado', 'G rueda de gestos y 1–8', async () => {
		await page.evaluate(() => { const p = window.__tb.sim.human; p._gt = []; p._silence = 0; });
		await pulsar(page, 'KeyG'); const a = await page.evaluate(() => !document.querySelector('#wheel').hidden);
		const m = await marca(page);
		await pulsar(page, 'Digit2'); await esperaFrames(page, 1);
		const b = await page.evaluate(() => !document.querySelector('#wheel').hidden);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'gesture' && e.me);
		const ab = (await eventos(page, m.s)).filter((e) => e.k === 'ability' && e.me);
		return okIf(a && !b && ev.length === 1 && ab.length === 0, `rueda ${a ? 'abre' : 'NO abre'}, gesto ${ev.length ? ev[0].name : 'ninguno'}, se cierra ${!b ? 'sí' : 'no'}, habilidad disparada por el 2: ${ab.length ? 'SÍ' : 'no'}`, 'la rueda de gestos no funciona');
	});

	// ── Ratón ──
	await prueba('ratón', 'Clic izquierdo = tiro (mantener = carga)', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const m = await marca(page);
		await page.mouse.move(480, 300); await page.mouse.down({ button: 'left' }); await esperaSim(page, 0.6);
		const mid = await est(page);
		await page.mouse.up({ button: 'left' }); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'shot' && e.me);
		return okIf(mid.me.ss !== null && ev.length === 1, `carga ${mid.me.ss !== null ? 'sí' : 'no'}, tiro ${ev.length ? Math.round(ev[0].fq * 100) + ' %' : 'NO'}`, 'el clic izquierdo no tira');
	});
	await prueba('ratón', 'Clic derecho = pase (mantener = apuntado)', async () => {
		await escena(page, { ball: 'mano', mate: 30 }); await asentar(page);
		const m = await marca(page);
		await page.mouse.move(480, 300); await page.mouse.down({ button: 'right' }); await esperaSim(page, 0.7);
		const mid = await page.evaluate(() => !!window.__tb.sim.aimPreview());
		await page.mouse.up({ button: 'right' }); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'pass' && e.me);
		return okIf(mid && ev.length === 1 && ev[0].aimed, `guía ${mid ? 'sí' : 'no'}, pase ${ev.length ? (ev[0].aimed ? 'apuntado' : 'directo') : 'NO'}`, 'el clic derecho no pasa');
	});
	await prueba('ratón', 'Mayús + arrastrar y botón central giran la cámara; la rueda acerca', async () => {
		await escena(page, { ball: 'lejos', yaw: 0, cam: 'ball' }); await asentar(page);
		const a = await est(page);
		await kd(page, 'ShiftLeft'); await page.mouse.move(400, 300); await page.mouse.down(); await page.mouse.move(500, 300, { steps: 4 }); await page.mouse.up(); await ku(page, 'ShiftLeft');
		const b = await est(page);
		await page.mouse.move(400, 300); await page.mouse.down({ button: 'middle' }); await page.mouse.move(300, 300, { steps: 4 }); await page.mouse.up({ button: 'middle' });
		const c = await est(page);
		await page.mouse.move(480, 270); await page.mouse.wheel(0, 300); await esperaFrames(page, 1);
		const d = await est(page);
		await page.mouse.wheel(0, -300); await esperaFrames(page, 1);
		const shotStarted = (await eventos(page, a.steps)).filter((e) => e.k === 'shot' || e.k === 'whiff' || e.k === 'bigKick').length;
		const ok = Math.abs(b.yaw - a.yaw - 0.6) < 0.1 && Math.abs(c.yaw - b.yaw + 0.6) < 0.1 && d.camDist > a.camDist && shotStarted === 0;
		return okIf(ok, `Mayús+arrastrar 100 px: ${r2(b.yaw - a.yaw)} rad; central −100 px: ${r2(c.yaw - b.yaw)} rad; rueda: distancia ${r2(a.camDist)} → ${r2(d.camDist)}; acciones disparadas: ${shotStarted}`, 'arrastrar o la rueda no mueven la cámara');
	});
	await prueba('ratón', 'Botones de la barra con el ratón (Tiro mantener, salir del botón suelta)', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const r = await page.evaluate(() => window.__ctlib.rect('#actions .act.shoot'));
		const m = await marca(page);
		await page.mouse.move(r.x + r.w / 2, r.y + r.h / 2); await page.mouse.down(); await esperaSim(page, 0.5);
		const mid = await est(page);
		await page.mouse.move(r.x - 120, r.y - 120, { steps: 3 }); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.k === 'shot' && e.me);
		await page.mouse.up();
		await esperaFrames(page, 1);
		const ev2 = (await eventos(page, m.s)).filter((e) => e.k === 'shot' && e.me);
		return okIf(mid.me.ss !== null && ev.length === 1 && ev2.length === 1, `carga ${mid.me.ss !== null ? 'sí' : 'no'}; al salir del botón: tiro ${ev.length ? 'sí' : 'no'}; tiros totales ${ev2.length}`, 'el botón de tiro con ratón no carga o no suelta');
	});

	// ── Pausa ──
	await prueba('teclado', 'Esc pausa y reanuda (y botón ⏸)', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		await pulsar(page, 'Escape'); const a = await est(page); await esperaFrames(page, 4); const b = await est(page);
		const ov = await page.evaluate(() => !document.querySelector('#overlay').hidden);
		await pulsar(page, 'Escape'); await esperaFrames(page, 3); const c = await est(page);
		await page.click('#bPause'); const d = await est(page); await esperaFrames(page, 3); const e = await est(page);
		await page.click('#rs'); await esperaFrames(page, 3); const f = await est(page);
		const ok = a.paused && b.t === a.t && ov && !c.paused && c.t > b.t && d.paused && e.t === d.t && !f.paused && f.t > e.t;
		return okIf(ok, `Esc: congelado ${b.t === a.t ? 'sí' : 'no'}, panel ${ov ? 'sí' : 'no'}, reanuda ${c.t > b.t ? 'sí' : 'no'}; ⏸/Seguir ${e.t === d.t && f.t > e.t ? 'sí' : 'no'}`, 'la pausa no congela o no reanuda');
	});

	// ── Foco en un botón de la barra y Espacio ──
	await prueba('teclado', 'Espacio con el foco en un botón de la barra (tras pulsar ❓ o ×1)', async () => {
		await escena(page, { ball: 'lejos' }); await asentar(page);
		await page.click('#bHelp'); // abre la ayuda y deja el foco en el botón
		const h0 = await page.evaluate(() => !document.querySelector('#help').hidden);
		const focused = await page.evaluate(() => document.activeElement && document.activeElement.id);
		await pulsar(page, 'Space'); await esperaFrames(page, 2);
		const h1 = await page.evaluate(() => !document.querySelector('#help').hidden);
		await page.click('#bSpd'); const s0 = await page.textContent('#bSpd');
		await pulsar(page, 'Space'); await esperaFrames(page, 2);
		const s1 = await page.textContent('#bSpd');
		// Deja todo como estaba.
		if (h1) await page.click('#bHelp');
		while ((await page.textContent('#bSpd')) !== '×1') await page.click('#bSpd');
		await page.evaluate(() => document.activeElement && document.activeElement.blur && document.activeElement.blur());
		const ok = h0 === h1 && s0 === s1;
		return okIf(ok, `foco en #${focused}; Espacio: ayuda ${h0 === h1 ? 'igual' : 'SE CIERRA'}; velocidad ${s0} → ${s1}`, 'Espacio además «pulsa» el botón con el foco (06_ui.js: los botones de la barra se quedan con el foco)');
	});

	await page.screenshot({ path: path.join(OUT_IMG, 'controles_pc_partido.png') });
	const out = { dirRes, fps: fps0 };
	await ctx.close();
	return out;
}

// ───────────────────────────────────────────────────────────────────────────
// 2. Casos límite (PC)
// ───────────────────────────────────────────────────────────────────────────
async function pruebasLimite(browser) {
	console.log('\n3 · Casos límite (PC)');
	const { ctx, page } = await abrir(browser, { viewport: { width: 960, height: 540 }, deviceScaleFactor: 1 }, 'limite');
	// Presentación y saque: las teclas no hacen nada raro, los controles táctiles no salen y la W mantenida arranca al «¡Ya!».
	await aJugar(page, { ready: false });
	await prueba('límite', 'Teclas durante la presentación', async () => {
		const a = await est(page);
		for (const k of ['Space', 'KeyE', 'KeyF', 'KeyQ', 'KeyV', 'KeyR']) await pulsar(page, k);
		await kd(page, 'Space'); await esperaFrames(page, 3); await ku(page, 'Space');
		const b = await est(page);
		const errs = await page.evaluate(() => window.__ct.errors.length);
		return okIf(a.st === 'Presentacion' && b.st === 'Presentacion' && b.me.ss === null && b.me.ks === null && b.me.pa === null && errs === 0, `estado ${b.st}; cargas ${[b.me.ss, b.me.ks, b.me.pa].map((x) => (x === null ? '—' : 'SÍ')).join('/')}; errores ${errs}`, 'una tecla en la presentación deja algo cargado');
	});
	await prueba('límite', 'W mantenida desde el saque: se mueve al «¡Ya!»', async () => {
		await page.click('#ready', { force: true });
		await page.waitForFunction(() => window.__tb.sim.state === 'Saque', null, { timeout: 60000 });
		await page.evaluate(() => window.__ctlib.calma(true));
		const m = await marca(page);
		await kd(page, 'KeyW'); await kd(page, 'Space');
		await esperaJuego(page); await esperaSim(page, 0.5);
		const mid = await est(page);
		await ku(page, 'Space'); await ku(page, 'KeyW');
		const tr = await traza(page, m.s);
		const go = primero(tr, (e) => e.st === 'EnJuego'), mv = primero(tr, (e) => e.st === 'EnJuego' && Math.hypot(e.dx, e.dz) > 0.05);
		const movedInSaque = tr.filter((e) => e.st === 'Saque' && Math.hypot(e.vx, e.vz) > 0.5).length;
		const ev = (await eventos(page, m.s)).filter((e) => e.me && ['shot', 'bigKick', 'whiff'].includes(e.k));
		const ok = go && mv && mv.s - go.s <= 1 && movedInSaque === 0;
		return okIf(ok, `se mueve ${mv && go ? mv.s - go.s : '—'} paso(s) tras el «¡Ya!»; quieto en el saque ${movedInSaque === 0 ? 'sí' : 'NO'}; Espacio mantenido desde el saque: carga ${mid.me.ss !== null || mid.me.ks !== null ? 'sí' : 'no'}, acciones al soltar ${ev.map((e) => e.k).join(',') || 'ninguna'}`, 'la W mantenida no arranca al empezar');
	});
	if (toca('Espacio mantenido desde el saque')) rec('límite', 'Espacio mantenido desde el saque', 'dudoso', 'no empieza a cargar al «¡Ya!»: hay que volver a pulsar', 'por diseño (humanShootDown solo carga en juego); sin estado colgado');

	// Dos acciones a la vez.
	await prueba('límite', 'Espacio + E a la vez con balón', async () => {
		await escena(page, { ball: 'mano', mate: 20 }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'Space'); await kd(page, 'KeyE'); await esperaSim(page, 0.5);
		await ku(page, 'KeyE'); await esperaFrames(page, 1); await ku(page, 'Space'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && ['shot', 'pass', 'whiff', 'bigKick'].includes(e.k));
		const st = await est(page);
		const meter = await page.evaluate(() => !document.querySelector('#shotmeter').hidden);
		const clean = st.me.ss === null && st.me.ks === null && st.me.pa === null && !meter;
		return okIf(ev.length >= 1 && clean, `acciones: ${ev.map((e) => e.k + (e.aimed ? '(apuntado)' : '')).join(', ')}; estado limpio ${clean ? 'sí' : 'NO'}`, 'queda una carga colgada');
	});
	await prueba('límite', 'W + D + Espacio + Shift a la vez (correr, girar y tirar)', async () => {
		await escena(page, { ball: 'mano', yaw: 0 }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'KeyW'); await kd(page, 'ShiftLeft'); await kd(page, 'KeyD'); await kd(page, 'Space'); await esperaSim(page, 0.6);
		const mid = await est(page);
		await ku(page, 'Space'); await esperaFrames(page, 2); await ku(page, 'KeyD'); await ku(page, 'ShiftLeft'); await ku(page, 'KeyW');
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		return okIf(mid.me.sp && mid.me.ss !== null && ev.length === 1, `esprinta ${mid.me.sp ? 'sí' : 'no'} mientras carga ${mid.me.ss !== null ? 'sí' : 'no'}; tiro ${ev.length ? 'sí' : 'no'}`, 'no se puede correr y cargar a la vez');
	});

	// Perder el foco con teclas y ratón pulsados.
	const blur = async () => page.evaluate(() => { window.dispatchEvent(new Event('blur')); });
	await prueba('límite', 'Perder el foco (blur) con W + Espacio pulsados (con balón)', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		await kd(page, 'KeyW'); await kd(page, 'Space'); await esperaSim(page, 0.4);
		await blur();
		// Al volver, el navegador ya no manda el keyup de lo que se soltó fuera.
		await esperaSim(page, 1.2);
		const st = await est(page);
		const meter = await page.evaluate(() => ({ vis: !document.querySelector('#shotmeter').hidden, txt: document.querySelector('#shotpct').textContent }));
		const moving = Math.hypot(st.me.in.dx, st.me.in.dz) > 0.05;
		// Limpieza (lo que haría el jugador al volver: pulsar y soltar) para no contaminar lo siguiente.
		await page.keyboard.up('KeyW').catch(() => {}); await page.keyboard.up('Space').catch(() => {});
		await page.evaluate(() => { const p = window.__tb.sim.human; p.shootStart = p.kickStart = p.passStart = null; });
		return okIf(!moving && st.me.ss === null && !meter.vis, `se sigue moviendo ${moving ? 'SÍ' : 'no'}; carga del tiro colgada ${st.me.ss !== null ? 'SÍ' : 'no'}; barra visible ${meter.vis ? 'SÍ («' + meter.txt + '»)' : 'no'}`, 'tras perder el foco la barra de tiro se queda cargando para siempre (06_ui.js: el blur solo vacía this.keys)');
	});
	await prueba('límite', 'Perder el foco con E mantenida (pase apuntado)', async () => {
		await escena(page, { ball: 'mano', mate: 30 }); await asentar(page);
		await kd(page, 'KeyE'); await esperaSim(page, 0.5); await blur(); await esperaSim(page, 1.0);
		const st = await est(page); const aim = await page.evaluate(() => !document.querySelector('#aimtag').hidden);
		await page.keyboard.up('KeyE').catch(() => {});
		await page.evaluate(() => { const p = window.__tb.sim.human; p.shootStart = p.kickStart = p.passStart = null; });
		return okIf(st.me.pa === null && !aim, `guía del pase colgada ${aim ? 'SÍ' : 'no'} (passStart ${st.me.pa === null ? '—' : 'puesto'})`, 'la parábola del pase apuntado se queda en pantalla tras perder el foco');
	});
	await prueba('límite', 'Perder el foco con el ratón pulsado (clic izquierdo) y volver', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const m = await marca(page);
		await page.mouse.move(480, 300); await page.mouse.down(); await esperaSim(page, 0.4);
		await blur();
		await esperaSim(page, 0.6);
		// El botón se suelta fuera de la ventana: Chromium no manda el mouseup. El jugador vuelve y pulsa ❓.
		await page.evaluate(() => { const G = window.__tb; G.__mouseActBefore = G.mouseAct; });
		await page.click('#bHelp'); await esperaFrames(page, 2); await page.click('#bHelp');
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		const before = await page.evaluate(() => window.__tb.__mouseActBefore || null);
		await page.evaluate(() => { const p = window.__tb.sim.human; p.shootStart = p.kickStart = p.passStart = null; window.__tb.mouseAct = null; document.activeElement && document.activeElement.blur(); });
		return okIf(!before && ev.length === 0, `acción del ratón colgada tras el blur: ${before || 'ninguna'}; tiros al pulsar ❓ al volver: ${ev.length}`, 'el clic que quedó pulsado dispara un tiro al volver a hacer clic en cualquier sitio');
	});

	// Pausa con la barra cargada y teclas durante la pausa.
	await prueba('límite', 'Pausa con la barra de tiro cargada', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const m = await marca(page);
		await kd(page, 'Space'); await esperaSim(page, 0.5);
		await pulsar(page, 'Escape');
		await ku(page, 'Space'); await esperaFrames(page, 3);
		const inPause = await est(page);
		const evPause = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		await pulsar(page, 'Escape'); await esperaFrames(page, 3);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		const st = await est(page);
		await page.evaluate(() => { const p = window.__tb.sim.human; p.shootStart = p.kickStart = p.passStart = null; });
		return okIf(evPause.length === 0 && ev.length === 0 && st.me.ss === null, `tiros durante la pausa: ${evPause.length}; al reanudar: ${ev.length}; carga colgada ${st.me.ss !== null ? 'SÍ' : 'no'} (en pausa sim.t ${r2(inPause.t)})`, 'soltar Espacio en la pausa dispara el tiro (la acción se ejecuta con el partido congelado)');
	});
	await prueba('límite', 'Teclas de acción durante la pausa (F, Q, V)', async () => {
		await escena(page, { ball: 'lejos', rival: 4 }); await asentar(page);
		const m = await marca(page);
		await pulsar(page, 'Escape');
		await pulsar(page, 'KeyF'); await pulsar(page, 'KeyQ'); await pulsar(page, 'KeyV'); await esperaFrames(page, 2);
		const st = await est(page);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && ['tackleStart', 'ability'].includes(e.k));
		await pulsar(page, 'Escape'); await esperaFrames(page, 2);
		return okIf(ev.length === 0 && !st.me.lunge && st.me.y === 0, `en pausa: ${ev.map((e) => e.k + (e.name ? ':' + e.name : '')).join(', ') || 'nada'}${st.me.y > 0 ? ', salto' : ''}`, 'las acciones se ejecutan con el partido en pausa (06_ui.js actionDown no mira this.paused)');
	});

	// Gol mientras cargas.
	await prueba('límite', 'Gol mientras cargas el tiro (Espacio mantenido hasta después del saque)', async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		await kd(page, 'Space'); await esperaSim(page, 0.3);
		// Un gol cualquiera mientras tanto (el balón entra en la portería rival).
		await page.evaluate(() => { const G = window.__tb, sim = G.sim, b = sim.ball, p = sim.human, D = G.dbg, mo = D.mouthOf(-p.side); const h = b.holder; if (h) { for (const s of ['L', 'R']) if (h.hands[s].kind === 'Balon') h.hands[s].kind = 'Libre'; b.holder = null; } b.x = -p.side * (D.HL + 4); b.z = mo.z; b.y = 3; b.vx = -p.side * 10; b.vz = 0; b.vy = 0; b.lastTouch = p; b.upperTouch = false; });
		await page.waitForFunction(() => window.__tb.sim.state === 'Gol', null, { timeout: 60000 });
		const inGoal = await est(page);
		await page.waitForFunction(() => window.__tb.sim.playing, null, { timeout: 120000 });
		await page.evaluate(() => window.__ctlib.calma(true));
		// Sigue con Espacio mantenido y le llega el balón (sin tocar nada más del humano): ¿la barra empieza llena?
		await page.evaluate(() => { const sim = window.__tb.sim, b = sim.ball, p = sim.human, h = b.holder; if (h && h !== p) { for (const s of ['L', 'R']) if (h.hands[s].kind === 'Balon') h.hands[s].kind = 'Libre'; b.holder = null; } if (b.holder !== p) { b.x = p.x; b.z = p.z; b.vx = b.vy = b.vz = 0; sim.attachBall(p, 'R'); } b.heldAt = sim.t; b.heldBy = p; });
		await esperaFrames(page, 2);
		const after = await page.evaluate(() => ({ meter: !document.querySelector('#shotmeter').hidden, txt: document.querySelector('#shotpct').textContent, ss: window.__tb.sim.human.shootStart, t: window.__tb.sim.t }));
		const m = await marca(page);
		await ku(page, 'Space'); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		await page.evaluate(() => { const p = window.__tb.sim.human; p.shootStart = p.kickStart = p.passStart = null; });
		const stale = after.ss !== null;
		return okIf(!stale && ev.length === 0, `en el gol la carga ${inGoal.me.ss !== null ? 'sigue puesta' : 'se borra'}; tras el saque, con Espacio aún pulsado y el balón: barra ${after.meter ? '«' + after.txt + '»' : 'oculta'}; al soltar: ${ev.length ? 'tiro de ' + Math.round(ev[0].fq * 100) + ' % ' + ev[0].quality : 'nada'}`, 'la carga de antes del gol sobrevive al saque y dispara un tiro con fuerza vieja', !stale);
	});

	// Reaparición (Desatascar) con W mantenida.
	await prueba('límite', 'Desatascar (pausa) y reaparición con W mantenida', async () => {
		await escena(page, { ball: 'lejos', yaw: 0 }); await asentar(page);
		await page.evaluate(() => { window.__tb.sim.human.unstuckAt = 0; });
		await pulsar(page, 'Escape'); await page.click('#us');
		const t0 = (await est(page)).t;
		await kd(page, 'KeyW');
		await page.waitForFunction(() => { const p = window.__tb.sim.human; return !p.unstuckDue; }, null, { timeout: 120000, polling: 50 }).catch(() => {}); // reaparece en un hueco libre de su línea
		const tp = await est(page);
		await esperaSim(page, 0.5);
		const st = await est(page);
		await ku(page, 'KeyW');
		const moved = Math.hypot(st.me.x - tp.me.x, st.me.z - tp.me.z);
		const delay = await page.evaluate(() => window.__tb.dbg.C.Match.UnstuckDelay);
		// La espera se cuenta en tiempo de partido (un fotograma de margen a la velocidad de la prueba).
		const D = await page.evaluate(() => { const p = window.__tb.sim.human, s = window.__tb.sim; return { HL: window.__tb.dbg.HL, side: p.side, near: Math.min(...s.players.filter((q) => q !== p).map((q) => Math.hypot(q.x - p.x, q.z - p.z))) }; });
		const enSitio = Math.abs(tp.me.x - D.side * (D.HL - 8)) < 6 && Math.abs(tp.me.z) < 30;
		const enHora = tp.t - t0 >= delay - 0.15 && tp.t - t0 <= delay + 0.5 && enSitio; // un fotograma de margen
		return okIf(moved > 2 && enHora, `reaparece a los ${r2(tp.t - t0)} s de partido (Desatascar = ${delay} s, contados en tiempo de partido); con W mantenida avanza ${r1(moved)} studs en 0,5 s`, enHora ? 'tras reaparecer, la tecla mantenida no mueve' : 'la reaparición no llega a su hora de partido', true);
	});

	// Caído y aturdido.
	await prueba('límite', 'Caído: Espacio levanta antes', async () => {
		const tiempos = [];
		for (const press of [false, true]) {
			await escena(page, { ball: 'lejos' }); await asentar(page);
			const m = await marca(page);
			await page.evaluate(() => { const s = window.__tb.sim; s.knockDown(s.human, 0, 0, 0, null, 'prueba'); });
			if (press) { await esperaFrames(page, 1); await pulsar(page, 'Space'); }
			await page.waitForFunction(() => window.__tb.sim.human.state === 'Erguido', null, { timeout: 60000 });
			const tr = await traza(page, m.s);
			const down = primero(tr, (e) => e.ps === 'Caido'), up = primero(tr, (e) => e.ps === 'Levantandose');
			tiempos.push(down && up ? up.t - down.t : null);
		}
		const kick = (await eventos(page, 0)).filter((e) => e.me && e.k === 'whiff').length;
		void kick;
		return okIf(tiempos[1] !== null && tiempos[1] < tiempos[0] - 0.2, `en el suelo ${r2(tiempos[0])} s sin pulsar, ${r2(tiempos[1])} s pulsando Espacio`, 'Espacio no ayuda a levantarse');
	});
	await prueba('límite', 'Aturdido: no se mueve ni usa habilidades; vuelve a responder', async () => {
		await escena(page, { ball: 'lejos', yaw: 0 }); await asentar(page);
		await page.evaluate(() => { const s = window.__tb.sim; s.stun(s.human, 1.2, 'rayo'); });
		const m = await marca(page);
		await kd(page, 'KeyW'); await pulsar(page, 'KeyQ'); await esperaSim(page, 0.8);
		await esperaSim(page, 1.0);
		const st = await est(page);
		await ku(page, 'KeyW');
		const tr = await traza(page, m.s);
		const movedStun = tr.filter((e) => e.t < m.t + 1.1).reduce((a, e) => Math.max(a, Math.hypot(e.vx, e.vz)), 0);
		const ab = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'ability');
		const after = Math.hypot(st.me.vx, st.me.vz);
		return okIf(movedStun < 1 && ab.length === 0 && after > 5, `velocidad máx. aturdido ${r1(movedStun)}; habilidad ${ab.length ? 'SÍ' : 'no'}; al pasar el aturdimiento corre a ${r1(after)} con la W aún pulsada`, 'el aturdimiento no bloquea o no se recupera el control');
	});
	await ctx.close();
}

// ───────────────────────────────────────────────────────────────────────────
// 3. Táctil (móvil emulado)
// ───────────────────────────────────────────────────────────────────────────
async function pruebasTactil(browser, w, h) {
	const tag = `${w}×${h}`;
	console.log(`\n2 · Táctil (móvil emulado ${tag})`);
	const { ctx, page } = await abrir(browser, { viewport: { width: w, height: h }, deviceScaleFactor: 1, isMobile: true, hasTouch: true }, `movil ${tag}`);
	const cdp = await ctx.newCDPSession(page);
	const T = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts.map((p) => ({ x: Math.round(p.x), y: Math.round(p.y), id: p.id, radiusX: 6, radiusY: 6, force: 1 })) });
	const FE = await page.evaluate(() => { const C = window.__tb.dbg.C; return { dz: C.Arcade.Feel.joyDeadZone, curve: C.Arcade.Feel.joyCurve, sprintT: C.Controls.MobileSprintThreshold, run: C.Body.RunSpeed }; });
	await aJugar(page, { ready: false });
	const pres = await page.evaluate(() => !document.querySelector('#touch').hidden);
	await page.click('#ready', { force: true }); await esperaJuego(page);
	await esperaFrames(page, 3);
	const vis = await page.evaluate(() => ({ touch: !document.querySelector('#touch').hidden, cls: document.querySelector('#app').classList.contains('touch') }));
	rec('táctil', `Controles táctiles visibles tras la presentación (${tag})`, !pres && vis.touch && vis.cls ? 'ok' : 'falla', `en la presentación ${pres ? 'SÍ' : 'no'}; en juego ${vis.touch ? 'sí' : 'NO'}`);

	// ── Disposición: tamaños, solapes y si el dedo llega al botón ──
	await escena(page, { ball: 'mano' }); await asentar(page);
	const lay = await page.evaluate(() => {
		const R = (e) => { const r = e.getBoundingClientRect(); return { x: r.left, y: r.top, w: r.width, h: r.height }; };
		const vis = (e) => { const r = e.getBoundingClientRect(), cs = getComputedStyle(e); return r.width > 0 && r.height > 0 && cs.display !== 'none' && cs.visibility !== 'hidden' && !e.closest('[hidden]'); };
		const btns = [];
		for (const b of document.querySelectorAll('#actions .act')) if (vis(b)) btns.push({ id: 'acción ' + b.dataset.a, kind: 'accion', r: R(b), el: b });
		document.querySelectorAll('#abils .ab').forEach((b, i) => { if (vis(b)) btns.push({ id: 'habilidad ' + ['Q', 'Z', 'X', 'C'][i], kind: 'accion', r: R(b), el: b }); });
		for (const b of document.querySelectorAll('#toolbar button')) if (vis(b)) btns.push({ id: 'barra ' + b.id, kind: 'barra', r: R(b), el: b });
		const zones = { joyzone: R(document.querySelector('#joyzone')), joy: R(document.querySelector('#joy')), radar: vis(document.querySelector('#radar')) ? R(document.querySelector('#radar')) : null };
		const inter = (a, b) => Math.max(0, Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x)) * Math.max(0, Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y));
		const out = [];
		for (const b of btns) {
			const r = b.r, pts = [[0.5, 0.5], [0.2, 0.2], [0.8, 0.2], [0.2, 0.8], [0.8, 0.8]];
			let hits = 0, cover = null;
			for (const [fx, fy] of pts) { const e = document.elementFromPoint(r.x + r.w * fx, r.y + r.h * fy); if (e && (e === b.el || b.el.contains(e))) hits++; else if (!cover && e) cover = e.id || e.className || e.tagName; }
			const ov = [];
			let ovMax = 0;
			for (const [k, z] of Object.entries(zones)) if (z && inter(r, z) > 4) { ov.push(k + ' ' + Math.round(inter(r, z)) + ' px²'); ovMax = Math.max(ovMax, inter(r, z) / (r.w * r.h)); }
			for (const o of btns) if (o !== b && inter(r, o.r) > 1) { ov.push(o.id); ovMax = 1; }
			const inView = r.x >= 0 && r.y >= 0 && r.x + r.w <= innerWidth && r.y + r.h <= innerHeight;
			out.push({ id: b.id, kind: b.kind, w: Math.round(r.w), h: Math.round(r.h), hits, cover, ov, ovMax, inView, cx: r.x + r.w / 2, cy: r.y + r.h / 2 });
		}
		return { out, zones };
	});
	await page.screenshot({ path: path.join(OUT_IMG, `controles_movil_${w}x${h}.png`) });
	// Captura con las zonas pintadas (joystick en azul, botones en verde, lo tapado en rojo).
	await page.evaluate((lay) => {
		const box = document.createElement('div'); box.id = '__ctbox'; box.style.cssText = 'position:fixed;inset:0;pointer-events:none;z-index:99999';
		const add = (r, c, t) => { const d = document.createElement('div'); d.style.cssText = `position:absolute;left:${r.x}px;top:${r.y}px;width:${r.w}px;height:${r.h}px;border:2px solid ${c};background:${c}22;font:700 9px sans-serif;color:${c}`; d.textContent = t || ''; box.appendChild(d); };
		add(lay.zones.joyzone, '#3aa0ff', 'zona del joystick'); add(lay.zones.joy, '#3aa0ff');
		if (lay.zones.radar) add(lay.zones.radar, '#ffc23c', 'minimapa');
		for (const b of lay.out) add({ x: b.cx - b.w / 2, y: b.cy - b.h / 2, w: b.w, h: b.h }, b.hits < 5 ? '#ff3030' : '#30d050');
		document.body.appendChild(box);
	}, lay);
	await page.screenshot({ path: path.join(OUT_IMG, `controles_movil_${w}x${h}_zonas.png`) });
	await page.evaluate(() => document.querySelector('#__ctbox').remove());
	const small = lay.out.filter((b) => b.kind === 'accion' && (b.w < U.btnMin || b.h < U.btnMin));
	const smallBar = lay.out.filter((b) => b.kind === 'barra' && (b.w < U.btnMin || b.h < U.btnMin));
	const covered = lay.out.filter((b) => b.hits < 5);
	const overl = lay.out.filter((b) => b.kind === 'accion' && b.ov.length);
	const outV = lay.out.filter((b) => !b.inView);
	rec('táctil', `Botones de acción ≥ ${U.btnMin} px (${tag})`, small.length ? 'falla' : 'ok', `${lay.out.filter((b) => b.kind === 'accion').length} botones; el menor ${Math.min(...lay.out.filter((b) => b.kind === 'accion').map((b) => Math.min(b.w, b.h)))} px` + (small.length ? '; pequeños: ' + small.map((b) => `${b.id} ${b.w}×${b.h}`).join(', ') : ''));
	rec('táctil', `Botones de la barra superior ≥ ${U.btnMin} px (${tag})`, smallBar.length ? 'dudoso' : 'ok', smallBar.length ? smallBar.map((b) => `${b.id} ${b.w}×${b.h}`).join(', ') : 'todos ≥ 44 px', smallBar.length ? 'por debajo de 44 px (no son de acción, pero se pulsan en partido: pausa, cámara…)' : '');
	const overlBad = overl.filter((b) => b.ovMax > 0.02 || b.hits < 5);
	rec('táctil', `Botones sin solapes con el joystick, el minimapa ni entre sí (${tag})`, overlBad.length ? 'falla' : overl.length ? 'dudoso' : 'ok', overl.length ? overl.map((b) => `${b.id} ↔ ${b.ov.join(', ')} (${r1(b.ovMax * 100)} % del recuadro del botón)`).join('; ') : 'sin solapes', overl.length && !overlBad.length ? 'roce en la esquina del recuadro (el botón es redondo y recibe el toque en sus 5 puntos: el HUD queda por encima de la zona del joystick)' : '');
	rec('táctil', `El dedo llega al botón (elementFromPoint en el centro y 4 esquinas) (${tag})`, covered.length ? 'falla' : 'ok', covered.length ? covered.map((b) => `${b.id}: ${b.hits}/5 puntos, lo tapa «${b.cover}»`).join('; ') : 'todos los botones reciben el toque en sus 5 puntos', covered.length ? 'la zona del joystick flotante (#joyzone, encima del HUD) se come los toques de esos botones' : '');
	if (outV.length) rec('táctil', `Botones dentro de la pantalla (${tag})`, 'falla', outV.map((b) => b.id).join(', '));
	const B = Object.fromEntries(lay.out.map((b) => [b.id, b]));
	const Z = lay.zones.joyzone;
	const J = { x: Z.x + Z.w * 0.45, y: Z.y + Z.h * 0.55 };

	// ── Joystick flotante ──
	await prueba('táctil', `Joystick flotante: aparece donde pones el dedo (${tag})`, async () => {
		await escena(page, { ball: 'lejos', yaw: 0.3 }); await asentar(page);
		await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await esperaFrames(page, 1);
		const r = await page.evaluate(() => window.__ctlib.rect('#joy'));
		await T('touchEnd', [{ x: J.x, y: J.y, id: 1 }]); await esperaFrames(page, 1);
		const r2_ = await page.evaluate(() => ({ r: window.__ctlib.rect('#joy'), stick: window.__tb.stick }));
		const off = Math.hypot(r.x + r.w / 2 - J.x, r.y + r.h / 2 - J.y);
		return okIf(off < 3 && !r2_.stick && Math.abs(r2_.r.x - lay.zones.joy.x) < 2, `centro a ${r1(off)} px del dedo; al soltar vuelve a su sitio ${Math.abs(r2_.r.x - lay.zones.joy.x) < 2 ? 'sí' : 'no'}`, 'el joystick no se centra en el dedo');
	});
	const joyDirs = [];
	await prueba('táctil', `Joystick: zona muerta (${tag})`, async () => {
		await escena(page, { ball: 'lejos', yaw: 0.3 }); await asentar(page);
		const R0 = lay.zones.joy.w / 2, px = FE.dz * R0;
		const m = await marca(page);
		await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x, y: J.y - px * 0.6, id: 1 }]); await esperaSim(page, 0.4);
		const a = await est(page);
		await T('touchMove', [{ x: J.x, y: J.y - px * 2.5, id: 1 }]); await esperaSim(page, 0.4);
		const b = await est(page);
		await T('touchEnd', [{ x: J.x, y: J.y, id: 1 }]); await esperaSim(page, 0.3);
		void m;
		return okIf(Math.hypot(a.me.in.dx, a.me.in.dz) < 1e-6 && Math.hypot(b.me.in.dx, b.me.in.dz) > 0.01, `${r1(px * 0.6)} px (dentro de la zona muerta ${Math.round(FE.dz * 100)} % = ${r1(px)} px): entrada ${r2(Math.hypot(a.me.in.dx, a.me.in.dz))}; ${r1(px * 2.5)} px: ${r2(Math.hypot(b.me.in.dx, b.me.in.dz))}`, 'la zona muerta no funciona');
	});
	await prueba('táctil', `Joystick: curva de respuesta y velocidad (${tag})`, async () => {
		const R0 = lay.zones.joy.w / 2, rows = [];
		for (const frac of [0.35, 0.6]) {
			await escena(page, { ball: 'lejos', yaw: 0.3 }); await asentar(page);
			await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x, y: J.y - frac * R0, id: 1 }]); await esperaSim(page, 0.7);
			const s = await est(page);
			await T('touchEnd', [{ x: J.x, y: J.y, id: 1 }]); await esperaSim(page, 0.3);
			const want = Math.pow((frac - FE.dz) / (1 - FE.dz), FE.curve), got = Math.hypot(s.me.in.dx, s.me.in.dz), spd = Math.hypot(s.me.vx, s.me.vz);
			rows.push({ frac, want, got, spd, sp: s.me.sp });
		}
		const ok = rows.every((r) => Math.abs(r.got - r.want) < 0.03) && rows[1].spd > rows[0].spd * 1.4 && !rows.some((r) => r.sp);
		return okIf(ok, rows.map((r) => `${Math.round(r.frac * 100)} % del radio → entrada ${r2(r.got)} (curva ${r2(r.want)}), ${r1(r.spd)} studs/s`).join('; '), 'la curva no es la del Config o la velocidad no escala');
	});
	await prueba('táctil', `Joystick: dirección relativa a la cámara (${tag})`, async () => {
		const R0 = lay.zones.joy.w / 2, errs = [], vErr = [], lat = [];
		for (const yaw of [0.3, 2.1]) for (const [dx, dy, nm] of [[0, -1, 'arriba'], [1, 0, 'derecha'], [0, 1, 'abajo'], [-1, 0, 'izquierda']]) {
			await escena(page, { ball: 'lejos', yaw }); await asentar(page);
			const m = await marca(page);
			await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x + dx * R0 * 0.8, y: J.y + dy * R0 * 0.8, id: 1 }]); await esperaSim(page, 0.5);
			await T('touchEnd', [{ x: J.x, y: J.y, id: 1 }]);
			const tr = await traza(page, m.s);
			const tch = await page.evaluate((n) => window.__ct.touches.slice(n), m.nt);
			const ts = tch.find((x) => x.type === 'touchmove') || tch.find((x) => x.type === 'touchstart');
			const mv = tr.filter((e) => Math.hypot(e.dx, e.dz) > 0.05);
			for (const e of mv) { const f = { x: e.cfx, z: e.cfz }, r = { x: -e.cfz, z: e.cfx }; const want = { x: f.x * -dy + r.x * dx, z: f.z * -dy + r.z * dx }; errs.push(ang(e.dx, e.dz, want.x, want.z)); }
			const lm = mv[mv.length - 1]; if (lm) { const f = { x: lm.cfx, z: lm.cfz }, r = { x: -lm.cfz, z: lm.cfx }; vErr.push(ang(lm.vx, lm.vz, f.x * -dy + r.x * dx, f.z * -dy + r.z * dx)); }
			if (mv[0] && ts) lat.push(mv[0].f - ts.f + 1);
			void nm;
			await esperaSim(page, 0.25);
		}
		LAT.push(...lat.map((x) => ({ control: `joystick (${tag})`, frames: x })));
		const mE = mean(errs), xE = Math.max(...errs), mV = mean(vErr);
		joyDirs.push({ tag, mE, xE, mV, lat: Math.max(...lat) });
		return okIf(mE <= U.angMean && xE <= U.angMax && mV <= U.velAng, `error medio ${r1(mE)}° (máx ${r1(xE)}°), velocidad ${r1(mV)}°; latencia ${Math.max(...lat)} fotograma(s)`, 'el joystick no sigue a la cámara');
	});
	await prueba('táctil', `Joystick al fondo = sprint (> ${Math.round(FE.sprintT * 100)} %) (${tag})`, async () => {
		const R0 = lay.zones.joy.w / 2;
		await escena(page, { ball: 'lejos', yaw: 0.3 }); await asentar(page);
		await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x, y: J.y - R0 * 1.4, id: 1 }]); await esperaSim(page, 0.6);
		const s = await est(page);
		await T('touchMove', [{ x: J.x, y: J.y - R0 * 0.7, id: 1 }]); await esperaSim(page, 0.3);
		const s2 = await est(page);
		await T('touchEnd', [{ x: J.x, y: J.y, id: 1 }]); await esperaSim(page, 0.6);
		const s3 = await est(page);
		return okIf(s.me.sp && !s2.me.sp && Math.hypot(s3.me.vx, s3.me.vz) < 1, `al fondo esprinta ${s.me.sp ? 'sí' : 'no'} (${r1(Math.hypot(s.me.vx, s.me.vz))} studs/s); al 70 % ${s2.me.sp ? 'SÍ' : 'no'}; al soltar se para ${Math.hypot(s3.me.vx, s3.me.vz) < 1 ? 'sí' : 'no'}`, 'el sprint del joystick no funciona');
	});

	// ── Botones: mantener para cargar, multitáctil, soltar fuera, toque cancelado ──
	const S = B['acción shoot'], P = B['acción pass'];
	await prueba('táctil', `Tiro: mantener para cargar, soltar para tirar (${tag})`, async () => {
		const res = [];
		for (const hold of [0.1, 0.8]) {
			await escena(page, { ball: 'mano' }); await asentar(page);
			const m = await marca(page);
			await T('touchStart', [{ x: S.cx, y: S.cy, id: 2 }]); await esperaSim(page, hold);
			const mid = await est(page);
			await T('touchEnd', [{ x: S.cx, y: S.cy, id: 2 }]); await esperaFrames(page, 2);
			const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
			const tr = await traza(page, m.s);
			const te = (await page.evaluate((n) => window.__ct.touches.slice(n), m.nt)).find((x) => x.type === 'touchend');
			if (ev[0] && te) LAT.push({ control: `botón Tiro (${tag})`, frames: (tr.find((e) => e.s === ev[0].s) || {}).f - te.f + 1 });
			res.push({ hold, charging: mid.me.ss !== null, shot: ev[0] });
		}
		const ok = res.every((r) => r.shot) && res[1].shot.fq > res[0].shot.fq && res[1].charging;
		return okIf(ok, res.map((r) => `${r.hold} s → ${r.shot ? Math.round(r.shot.fq * 100) + ' %' : 'NADA'}`).join(', '), 'el botón de tiro no carga o no tira');
	});
	await prueba('táctil', `Multitáctil: correr con el joystick y cargar el tiro a la vez (${tag})`, async () => {
		const R0 = lay.zones.joy.w / 2;
		await escena(page, { ball: 'mano', yaw: 0.3 }); await asentar(page);
		const m = await marca(page);
		await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x, y: J.y - R0 * 0.8, id: 1 }]); await esperaSim(page, 0.3);
		await T('touchStart', [{ x: J.x, y: J.y - R0 * 0.8, id: 1 }, { x: S.cx, y: S.cy, id: 2 }]); await esperaSim(page, 0.6);
		const mid = await est(page);
		await T('touchEnd', [{ x: S.cx, y: S.cy, id: 2 }]); await esperaSim(page, 0.4);
		const after = await est(page);
		await T('touchEnd', [{ x: J.x, y: J.y - R0 * 0.8, id: 1 }]); await esperaSim(page, 0.4);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		const ok = Math.hypot(mid.me.vx, mid.me.vz) > 5 && mid.me.ss !== null && ev.length === 1 && Math.hypot(after.me.in.dx, after.me.in.dz) > 0.3;
		return okIf(ok, `cargando corre a ${r1(Math.hypot(mid.me.vx, mid.me.vz))} studs/s con la carga ${mid.me.ss !== null ? 'puesta' : 'NO puesta'}; tiro ${ev.length ? Math.round(ev[0].fq * 100) + ' %' : 'NO'}; tras soltar el tiro el joystick sigue ${Math.hypot(after.me.in.dx, after.me.in.dz) > 0.3 ? 'sí' : 'NO'}`, 'dos dedos a la vez no funcionan');
	});
	await prueba('táctil', `Soltar el dedo fuera del botón de tiro (${tag})`, async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		const m = await marca(page);
		await T('touchStart', [{ x: S.cx, y: S.cy, id: 2 }]); await esperaSim(page, 0.5);
		await T('touchMove', [{ x: w * 0.5, y: h * 0.4, id: 2 }]); await esperaFrames(page, 1);
		await T('touchEnd', [{ x: w * 0.5, y: h * 0.4, id: 2 }]); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'shot');
		const st = await est(page);
		return okIf(ev.length === 1 && st.me.ss === null, `tiro ${ev.length ? 'sí' : 'NO'}; carga limpia ${st.me.ss === null ? 'sí' : 'NO'}`, 'al soltar fuera del botón la carga se queda colgada');
	});
	await prueba('táctil', `Toque cancelado por el sistema (touchcancel) en el botón de tiro (${tag})`, async () => {
		await escena(page, { ball: 'mano' }); await asentar(page);
		await T('touchStart', [{ x: S.cx, y: S.cy, id: 2 }]); await esperaSim(page, 0.4);
		await T('touchCancel', []); await esperaSim(page, 1.0);
		const st = await est(page);
		const meter = await page.evaluate(() => !document.querySelector('#shotmeter').hidden);
		const on = await page.evaluate(() => document.querySelector('#actions .act.shoot').classList.contains('on'));
		await page.evaluate(() => { const p = window.__tb.sim.human; p.shootStart = p.kickStart = p.passStart = null; document.querySelector('#actions .act.shoot').classList.remove('on'); });
		return okIf(st.me.ss === null && !meter && !on, `carga colgada ${st.me.ss !== null ? 'SÍ' : 'no'}; barra ${meter ? 'VISIBLE' : 'oculta'}; botón hundido ${on ? 'SÍ' : 'no'}`, 'una llamada o notificación (touchcancel) deja el tiro cargando para siempre: los botones no escuchan touchcancel (06_ui.js buildHUD)');
	});
	await prueba('táctil', `Pase: toque y mantener (${tag})`, async () => {
		await escena(page, { ball: 'mano', mate: 22 }); await asentar(page);
		let m = await marca(page);
		await Promise.all([T('touchStart', [{ x: P.cx, y: P.cy, id: 2 }]), T('touchEnd', [{ x: P.cx, y: P.cy, id: 2 }])]); await esperaFrames(page, 2);
		const a = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'pass');
		const tt = await page.evaluate((n) => window.__ct.touches.slice(n), m.nt);
		const tapHeld = (tt.find((x) => x.type === 'touchend') || { t: 0 }).t - (tt.find((x) => x.type === 'touchstart') || { t: 0 }).t;
		const tapTime = await page.evaluate(() => window.__tb.dbg.C.Arcade.AimPass.tapTime);
		await escena(page, { ball: 'mano', mate: 40 }); await asentar(page);
		m = await marca(page);
		await T('touchStart', [{ x: P.cx, y: P.cy, id: 2 }]); await esperaSim(page, 0.8);
		const aim = await page.evaluate(() => !!window.__tb.sim.aimPreview());
		await T('touchEnd', [{ x: P.cx, y: P.cy, id: 2 }]); await esperaFrames(page, 2);
		const b = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'pass');
		const tapOk = a.length === 1 && (tapHeld <= tapTime ? a[0].direct : a[0].aimed);
		return okIf(tapOk && aim && b.length === 1 && b[0].aimed, `toque de ${r2(tapHeld)} s de partido (toque < ${tapTime} s): ${a.length ? (a[0].direct ? 'directo' : 'apuntado') : 'NADA'}; mantener: guía ${aim ? 'sí' : 'no'}, ${b.length ? (b[0].aimed ? 'apuntado' : 'directo') : 'NADA'}`, 'el botón de pase no funciona');
	});
	await prueba('táctil', `Habilidad Q con el dedo (${tag})`, async () => {
		const Q = B['habilidad Q'];
		await escena(page, { ball: 'lejos' }); await asentar(page);
		const m = await marca(page);
		await T('touchStart', [{ x: Q.cx, y: Q.cy, id: 3 }]); await T('touchEnd', [{ x: Q.cx, y: Q.cy, id: 3 }]); await esperaFrames(page, 2);
		const ev = (await eventos(page, m.s)).filter((e) => e.me && e.k === 'ability');
		const st = await est(page);
		await escena(page, { ball: 'lejos' }); await esperaFrames(page, 1);
		return okIf(ev.length === 1, `habilidad ${ev.length ? ev[0].name : 'NINGUNA'}${ev.length ? '' : '; el toque fue al joystick: ' + (Math.hypot(st.me.in.dx, st.me.in.dz) > 0 ? 'mueve' : 'no mueve')}`, 'tocar el botón Q no activa la habilidad');
	});
	await prueba('táctil', `Botón Sprint: alterna y esprinta con el joystick a medias (${tag})`, async () => {
		const R0 = lay.zones.joy.w / 2, SP = B['acción sprint'];
		await escena(page, { ball: 'lejos', yaw: 0.3 }); await asentar(page);
		await T('touchStart', [{ x: SP.cx, y: SP.cy, id: 4 }]); await T('touchEnd', [{ x: SP.cx, y: SP.cy, id: 4 }]);
		await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x, y: J.y - R0 * 0.5, id: 1 }]); await esperaSim(page, 0.5);
		const a = await est(page);
		const lit = await page.evaluate(() => document.querySelector('#actions .act.sprint').classList.contains('lit'));
		await T('touchStart', [{ x: J.x, y: J.y - R0 * 0.5, id: 1 }, { x: SP.cx, y: SP.cy, id: 4 }]); await T('touchEnd', [{ x: SP.cx, y: SP.cy, id: 4 }]); await esperaSim(page, 0.4);
		const b = await est(page);
		await T('touchEnd', [{ x: J.x, y: J.y - R0 * 0.5, id: 1 }]); await esperaSim(page, 0.3);
		return okIf(a.me.sp && lit && !b.me.sp, `encendido: esprinta ${a.me.sp ? 'sí' : 'no'} (botón iluminado ${lit ? 'sí' : 'no'}); apagado: ${b.me.sp ? 'SIGUE' : 'no'}`, 'el botón de sprint no alterna');
	});
	// Cambio de pestaña con el dedo en el joystick: ¿se queda corriendo?
	await prueba('táctil', `Perder el foco con el dedo en el joystick (${tag})`, async () => {
		const R0 = lay.zones.joy.w / 2;
		await escena(page, { ball: 'lejos', yaw: 0.3 }); await asentar(page);
		await T('touchStart', [{ x: J.x, y: J.y, id: 1 }]); await T('touchMove', [{ x: J.x, y: J.y - R0 * 0.8, id: 1 }]); await esperaSim(page, 0.3);
		await page.evaluate(() => window.dispatchEvent(new Event('blur'))); await esperaSim(page, 0.5);
		const st = await est(page);
		await T('touchCancel', []); await esperaSim(page, 0.3);
		const st2 = await est(page);
		return okIf(Math.hypot(st.me.in.dx, st.me.in.dz) < 0.05 || Math.hypot(st2.me.in.dx, st2.me.in.dz) < 0.05, `tras blur: entrada ${r2(Math.hypot(st.me.in.dx, st.me.in.dz))}; tras touchcancel: ${r2(Math.hypot(st2.me.in.dx, st2.me.in.dz))}`, 'el joystick se queda empujado', true);
	});
	await ctx.close();
	return { joyDirs, lay };
}

// ───────────────────────────────────────────────────────────────────────────
(async () => {
	fs.mkdirSync(OUT_IMG, { recursive: true });
	if (!env('NO_BUILD', '') && !env('HTML_FILE', '')) execFileSync('python3', [path.join(ROOT, 'scripts/build_preview.py')], { stdio: 'ignore' });
	HTML = fs.readFileSync(env('HTML_FILE', path.join(ROOT, 'preview/trapoball_preview.html')), 'utf8');
	for (const c of THREE_CANDIDATES) if (fs.existsSync(c)) { THREE_SRC = fs.readFileSync(c, 'utf8'); break; }
	const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const datos = { fecha: new Date().toISOString(), umbrales: U, resultados: R, latencias: LAT, consola: CONSOLE };
	const t0 = Date.now();
	try {
		if (SOLO.includes('teclado')) datos.teclado = await pruebasTeclado(browser);
		if (SOLO.includes('tactil')) { datos.tactil = []; for (const [w, h] of [[390, 844], [844, 390]]) datos.tactil.push(await pruebasTactil(browser, w, h)); }
		if (SOLO.includes('limite')) await pruebasLimite(browser);
	} finally { await browser.close(); }
	if (LAT.length) {
		const by = {};
		for (const l of LAT) (by[l.control] = by[l.control] || []).push(l.frames);
		console.log('\nLatencia (fotogramas dibujados desde la entrada hasta el cambio en la simulación):');
		for (const [k, a] of Object.entries(by)) console.log(`  ${k}: máx ${Math.max(...a)}, media ${r1(mean(a))} (${a.length} medidas)`);
	}
	if (CONSOLE.length) { console.log('\nErrores de la consola:'); for (const c of CONSOLE.slice(0, 20)) console.log('  ' + c); rec('general', 'Errores de JavaScript durante las pruebas', 'falla', CONSOLE.length + ' error(es)', CONSOLE[0]); }
	datos.duracionS = Math.round((Date.now() - t0) / 1000);
	fs.writeFileSync(OUT_JSON, JSON.stringify(datos, null, 1));
	const nF = R.filter((r) => r.estado === 'falla').length, nD = R.filter((r) => r.estado === 'dudoso').length, nO = R.filter((r) => r.estado === 'ok').length;
	console.log(`\nResumen: ${nO} ok · ${nF} falla · ${nD} dudoso (${datos.duracionS} s). Datos: ${path.relative(ROOT, OUT_JSON)}`);
	for (const r of R.filter((x) => x.estado !== 'ok')) console.log(`  ${r.estado === 'falla' ? '✗' : '?'} [${r.grupo}] ${r.control}: ${r.medida}${r.nota ? ' — ' + r.nota : ''}`);
	process.exit(nF || (ESTRICTO && nD) ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(2); });
