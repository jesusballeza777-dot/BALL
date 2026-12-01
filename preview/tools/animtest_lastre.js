// [U-14] «Anima un juguete con lastre» · medidas y tiras de fotogramas de la vista previa. Node + Playwright (Chromium).
// Un jugador de prueba recorre cinco acciones con el simulador real (updatePlayer, updateBall, attachBall, throwBall,
// knockDown) y a cada cuadro se mide LO QUE SE VE (window.__moldAnim.probe):
//  · Carrera: patinaje del pie de apoyo (velocidad del tobillo respecto al suelo mientras apoya), amplitud de manoplas,
//    retraso de cabeza (> 0 y acotado) y asentamiento del lastre al frenar y al aterrizar. La raíz no se toca.
//  · Recepción: distancia entre el centro visible de cada manopla y el punto de agarre del balón que lleva el simulador.
//  · Lanzamiento: el torso gira antes de soltar y el codo completa el arco después.
//  · Caída y recuperación: discontinuidad máxima de ángulo entre fotogramas (cualquier articulación).
//  · Retraso extra: punta de las orejas (M-03), de las branquias (M-06) y pliegue de alas (M-11).
// Cada medida se toma dos veces: «antes» (capa de lastre apagada: la vista de siempre) y «después».
// Tiras: carrera, recepción, lanzamiento, caída y recuperación, a velocidad normal (1 de cada 4 cuadros) y al 25 %
// (cuadro a cuadro), desde frente, perfil y cámara de juego → docs/personajes/informes/img/B4D_anim_*.png
// Uso: node preview/tools/animtest_lastre.js [--no-build] [--no-img]   (three.min.js: como moldtest_anim.js)
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');
let chromium;
try { ({ chromium } = require('playwright')); } catch (e) { console.error('Falta Playwright: npm i -g playwright (o NODE_PATH=$(npm root -g)).'); process.exit(2); }

const ROOT = path.join(__dirname, '..', '..');
const HTML = path.join(ROOT, 'preview', 'trapoball_preview.html');
const IMG = path.join(ROOT, 'docs', 'personajes', 'informes', 'img');
const OUT = path.join(ROOT, 'docs', 'personajes', 'informes', 'B4D_anim_medidas.json');
const NO_IMG = process.argv.includes('--no-img');
if (!process.argv.includes('--no-build')) execFileSync('python3', [path.join(ROOT, 'scripts', 'build_preview.py')], { stdio: 'ignore' });

function findThree() {
	const cands = [process.env.TB_THREE, path.join(__dirname, 'vendor', 'three.min.js')];
	try { cands.push(require.resolve('three/build/three.min.js')); } catch (e) { /* sin paquete */ }
	try { for (const a of fs.readdirSync('/tmp')) { const d1 = path.join('/tmp', a); if (!a.startsWith('claude')) continue; for (const b of fs.readdirSync(d1)) for (const c of fs.readdirSync(path.join(d1, b))) cands.push(path.join(d1, b, c, 'scratchpad', 'vendor', 'package', 'build', 'three.min.js')); } } catch (e) { /* nada */ }
	return cands.find((f) => f && fs.existsSync(f)) || null;
}

// Límites de las comprobaciones (studs, studs/s, grados). Los de «antes» no se comprueban: solo se informan.
const LIM = {
	skateMean: 0.1, skateMax: 0.5, // pie de apoyo en carrera recta (studs/s)
	palmMean: 0.03, palmMax: 0.12, // manopla visible ↔ punto de agarre con el balón sujeto (studs)
	jumpDeg: 40, kickDeg: 8, // giro máx. de una articulación entre dos cuadros de 1/60 s al caer y levantarse, y cambio máx. de ese giro (°)
	headMin: 0.03, // retraso de cabeza al arrancar (rad)
	coil: 0.3, // giro del torso antes de soltar (rad)
};

// ── En la página: banco de pruebas con el simulador real y un solo actor ────────────────────────────────
function harness() {
	const G = window.__tb, MA = window.__moldAnim, C = G.dbg.C, THREE = G.dbg.THREE, DT = 1 / 60;
	const V = G.view, sim = G.sim, HL = G.dbg.HL, HW = G.dbg.HW;
	G.paused = true;
	const drawFrame = V.frame.bind(V); V.frame = () => {}; // el bucle del juego deja de dibujar: aquí se avanza cuadro a cuadro
	// Los efectos de cancha (U-09, U-12) no pintan nada del actor: fuera del banco, para medir solo la animación.
	V.updateU09 = () => {}; V.updateU12 = null;
	const paint = V.renderer.render.bind(V.renderer); V.renderer.render = () => {}; // y solo se pinta en los cuadros de las tiras (GPU por software)
	const P = sim.players[0], others = sim.players.filter((q) => q !== P), b = sim.ball, BR = C.Ball.Diameter / 2;
	sim.human = P; P.brain = null; P.botControl = false; V.camMode = 'follow';
	const TILE = 150, canvas2d = document.createElement('canvas'), ctx = canvas2d.getContext('2d');
	const cam = V.camera, v3 = new THREE.Vector3();
	const T = {
		P, DT,
		reset(figId, on) {
			MA.lastre.on = on;
			const m = V.models.get(P);
			MA.dress(m, figId, true); m._la = null; m.cur = {}; m.loco = m.locoPrev = m.act = m.add = m.gest = null; m.lie = 0; m.prevState = 'Erguido';
			sim.state = 'EnJuego'; sim.stateT = 0;
			Object.assign(P, { x: -30, y: 0, z: 0, vx: 0, vy: 0, vz: 0, fa: 0, state: 'Erguido', stateT: 0, lunge: null, pinned: false, catapult: null, wantGetUp: false, passStart: null, stamina: C.Body.Stamina.Max, regrabUntil: 0, protectUntil: 0 });
			P.in = { dx: 0, dz: 0, sprint: false };
			for (const s of ['L', 'R']) Object.assign(P.hands[s], { kind: 'Libre', target: null, seeking: false });
			b.holder = null; T.useBall = false; T.park();
			T.log = []; T.frames = 0; T.tiles = [];
			for (let i = 0; i < 30; i++) T.step(0, 0); // se asienta
			T.log = []; T.frames = 0;
		},
		park() {
			let i = 0;
			for (const q of others) { q.x = (i % 2 ? 1 : -1) * (HL - 6 - (i >> 1) * 4); q.z = (i % 4 < 2 ? 1 : -1) * (HW - 5); q.vx = q.vz = 0; q.y = 0; q.state = 'Erguido'; for (const s of ['L', 'R']) Object.assign(q.hands[s], { kind: 'Libre', seeking: false }); q.catapult = null; i++; }
			if (!T.useBall) { b.holder = null; b.x = HL - 8; b.z = 0; b.y = BR; b.vx = b.vy = b.vz = 0; }
		},
		// Un cuadro: entrada → simulador real del actor (y del balón) → vista → sonda.
		step(dx, dz, sprint) {
			P.in = { dx, dz, sprint: !!sprint };
			sim.t += DT; sim.updatePlayer(P, DT, true);
			if (T.useBall) sim.updateBall(DT);
			T.park();
			drawFrame(DT, G.inputState());
			const pr = MA.probe(V, P);
			pr.t = T.frames * DT; pr.f = T.frames++; pr.speed = P.speed; pr.fa = P.fa; pr.ball = [b.x, b.y, b.z]; pr.holder = b.holder === P;
			pr.gripRef = { L: MA.gripAt(V, P, 'L'), R: MA.gripAt(V, P, 'R') };
			const m = V.models.get(P);
			pr.modelRoot = [m.root.position.x, m.root.position.y, m.root.position.z];
			if (m._ma) { pr.tips = (m._ma.tips || []).map((x) => [x.shown[0], x.shown[1], x.E.o.x, x.E.o.z]); pr.wing = m._ma.wing ? m._ma.wing[0] : null; pr.open = m._ma.open; }
			T.log.push(pr);
			if (T.shoot && T.shoot.has(pr.f)) T.capture(pr.f);
			return pr;
		},
		run(n, dx, dz, sprint) { for (let i = 0; i < n; i++) T.step(dx, dz, sprint); },
		// Tres cámaras del MISMO cuadro: frente, perfil y la de juego.
		capture(f) {
			const src = V.renderer.domElement, focus = v3.set(P.x, P.y + 3.3, P.z).clone(), fx = Math.cos(P.fa), fz = Math.sin(P.fa);
			const keepP = cam.position.clone(), keepQ = cam.quaternion.clone(), keepF = cam.fov;
			const shot = (name, pos, fov, crop) => {
				if (pos) { cam.position.copy(pos); cam.fov = fov; cam.updateProjectionMatrix(); cam.lookAt(focus); }
				paint(V.scene, cam);
				const c = document.createElement('canvas'); c.width = c.height = TILE;
				const g = c.getContext('2d'), pr = focus.clone().project(cam), sx = (pr.x * 0.5 + 0.5) * src.width, sy = (-pr.y * 0.5 + 0.5) * src.height, half = crop * src.height / 2;
				g.fillStyle = '#20242c'; g.fillRect(0, 0, TILE, TILE);
				g.drawImage(src, sx - half, sy - half, half * 2, half * 2, 0, 0, TILE, TILE);
				T.tiles.push({ f, name, c });
			};
			shot('juego', null, 0, T.useBall ? 0.5 : 0.34);
			const d = T.useBall ? 30 : 15; // con el balón de 8 studs, más lejos: que se vean las manoplas y el balón entero
			if (T.useBall) focus.set(P.x + fx * 2.5, P.y + 4.4, P.z + fz * 2.5);
			shot('frente', new THREE.Vector3(P.x + fx * d, P.y + (T.useBall ? 9 : 4.2), P.z + fz * d), 34, 0.98);
			shot('perfil', new THREE.Vector3(P.x - fz * d, P.y + 4.2, P.z + fx * d), 34, 0.98);
			cam.position.copy(keepP); cam.quaternion.copy(keepQ); cam.fov = keepF; cam.updateProjectionMatrix();
		},
		// Tira: filas = cámara × velocidad; columnas = fotogramas. Devuelve un PNG (data URL).
		strip(title, normal, slow) {
			const rows = [['frente', normal, '1×'], ['frente', slow, '25 %'], ['perfil', normal, '1×'], ['perfil', slow, '25 %'], ['juego', normal, '1×'], ['juego', slow, '25 %']];
			const cols = Math.max(normal.length, slow.length), LBL = 86, HEAD = 34;
			canvas2d.width = LBL + cols * TILE; canvas2d.height = HEAD + rows.length * TILE;
			ctx.fillStyle = '#14171c'; ctx.fillRect(0, 0, canvas2d.width, canvas2d.height);
			ctx.fillStyle = '#f1e6cc'; ctx.font = 'bold 18px sans-serif'; ctx.textBaseline = 'middle'; ctx.fillText(title, 10, HEAD / 2);
			rows.forEach(([name, frames, speed], r) => {
				ctx.fillStyle = '#f1e6cc'; ctx.font = 'bold 15px sans-serif'; ctx.fillText(name, 8, HEAD + r * TILE + TILE / 2 - 10);
				ctx.font = '13px sans-serif'; ctx.fillStyle = speed === '1×' ? '#ffc23c' : '#6fd3ff'; ctx.fillText(speed, 8, HEAD + r * TILE + TILE / 2 + 10);
				frames.forEach((f, k) => {
					const t = T.tiles.find((x) => x.f === f && x.name === name);
					if (t) ctx.drawImage(t.c, LBL + k * TILE, HEAD + r * TILE);
					ctx.fillStyle = 'rgba(0,0,0,0.55)'; ctx.fillRect(LBL + k * TILE, HEAD + r * TILE, 64, 18);
					ctx.fillStyle = '#ffffff'; ctx.font = '12px sans-serif'; ctx.fillText('t ' + (f * DT).toFixed(2) + ' s', LBL + k * TILE + 4, HEAD + r * TILE + 9);
				});
			});
			return canvas2d.toDataURL('image/png');
		},
		plan(normal, slow) { T.shoot = new Set(normal.concat(slow)); T.tiles = []; },
	};
	window.__lt = T;
	return { players: sim.players.length, low: MA.LOW_END, on: MA.lastre.on };
}

// Las cinco acciones. Devuelven el registro de sondas y los cuadros clave.
const SCENES = {
	carrera: () => { const T = window.__lt, C = window.__tb.dbg.C, k = {};
		T.run(20, 0, 0); k.go = T.frames; T.run(110, 1, 0); k.brake = T.frames; T.run(45, 0, 0); k.sprint = T.frames; T.run(70, 1, 0, true); k.stop = T.frames; T.run(40, 0, 0);
		k.jump = T.frames; T.P.vy = C.Body.JumpPower; T.P.y = 0.01; T.P.state = 'Aire'; T.P.stateT = 0;
		for (let i = 0; i < 200 && (T.P.y > 0 || i < 3); i++) T.step(0, 0); k.land = T.frames; T.run(50, 0, 0); k.end = T.frames; return { k, log: T.log }; },
	recepcion: () => { const T = window.__lt, G = window.__tb, sim = G.sim, b = sim.ball, P = T.P, C = G.dbg.C, BR = C.Ball.Diameter / 2, k = {};
		T.useBall = true; // el balón llega de frente a media altura
		b.holder = null; b.x = P.x + 34; b.z = P.z; b.y = BR + 3; b.vx = -30; b.vz = 0; b.vy = 9; b.noPickup = {};
		P.hands.L.seeking = P.hands.R.seeking = true; k.seek = T.frames;
		for (let i = 0; i < 240; i++) { T.step(0, 0); const d = Math.hypot(b.x - (P.x + P.fx * (1.3 + BR * 0.62)), b.z - P.z, b.y - (P.y + 3.9)); if (d < 2.4 || b.x < P.x + 4) break; }
		sim.attachBall(P, 'R'); sim.attachBall(P, 'L'); k.catch = T.frames;
		T.run(30, 0, 0); k.go = T.frames; T.run(70, 1, 0); k.turn = T.frames; T.run(60, 0.5, 0.86); T.run(40, 0, 0); k.end = T.frames; return { k, log: T.log }; },
	lanzamiento: () => { const T = window.__lt, G = window.__tb, sim = G.sim, P = T.P, k = {};
		T.useBall = true; sim.attachBall(P, 'R'); sim.attachBall(P, 'L'); T.run(40, 0, 0);
		k.charge = T.frames; P.passStart = sim.t; T.run(26, 0, 0); // carga de 0,43 s
		k.release = T.frames; const charge = sim.t - P.passStart; P.passStart = null; sim.throwBall(P, P.fx, P.fz, charge, false);
		T.run(60, 0, 0); k.end = T.frames; return { k, log: T.log }; },
	caida: () => { const T = window.__lt, G = window.__tb, sim = G.sim, P = T.P, k = {};
		T.run(60, 1, 0); k.fall = T.frames; sim.knockDown(P, P.vx * 1.2, 0, 0, null, 'placaje');
		for (let i = 0; i < 300 && P.state === 'Caido'; i++) T.step(0, 0);
		k.up = T.frames; for (let i = 0; i < 300 && P.state !== 'Erguido'; i++) T.step(0, 0);
		k.stand = T.frames; T.run(20, 0, 0); T.run(50, 1, 0); k.end = T.frames; return { k, log: T.log }; },
};

// ── Medidas (en Node, sobre el registro de sondas) ───────────────────────────────────────────────────────
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], len = (a) => Math.hypot(a[0], a[1], a[2]);
const stats = (xs) => (xs.length ? { n: xs.length, mean: xs.reduce((a, b) => a + b, 0) / xs.length, max: Math.max(...xs) } : { n: 0, mean: 0, max: 0 });
const qAngle = (a, b) => { const d = Math.min(1, Math.abs(a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3])); return (2 * Math.acos(d) * 180) / Math.PI; };
const yawOf = (q) => Math.atan2(2 * (q[3] * q[1] + q[0] * q[2]), 1 - 2 * (q[1] * q[1] + q[0] * q[0])); // giro en Y (orden XYZ, giros pequeños en X y Z)
const flexOf = (q) => 2 * Math.atan2(q[0], q[3]); // giro en X de codos y rodillas
const DT = 1 / 60;

function measureRun(log, k) {
	// Patinaje: velocidad horizontal del tobillo del pie de apoyo (el que la zancada tiene en el suelo en este cuadro y
	// en el anterior) respecto al suelo. Con la capa apagada no hay pie de apoyo definido: ver el criterio amplio.
	const down = (pr, s) => pr.contact && pr.contact[s] && Math.abs(pr.ankle[s][1] - (pr.root[1] + pr.ankleY)) < 0.02;
	const skate = (a, b2) => { const xs = []; for (let i = Math.max(1, a); i < b2; i++) for (const s of ['L', 'R']) if (down(log[i - 1], s) && down(log[i], s)) xs.push(Math.hypot(log[i].ankle[s][0] - log[i - 1].ankle[s][0], log[i].ankle[s][2] - log[i - 1].ankle[s][2]) / DT); return stats(xs); };
	const steady = [k.go + 40, k.brake], sprint = [k.sprint + 35, k.stop];
	// Criterio amplio (vale también para el ciclo antiguo, que no tenía apoyo definido): el tobillo más bajo de cada cuadro.
	const low = (a, b2) => { const xs = []; for (let i = Math.max(1, a); i < b2; i++) { const s = log[i].ankle.L[1] <= log[i].ankle.R[1] ? 'L' : 'R'; if (log[i].ankle[s][1] - (log[i].root[1] + log[i].ankleY) < 0.06) xs.push(Math.hypot(log[i].ankle[s][0] - log[i - 1].ankle[s][0], log[i].ankle[s][2] - log[i - 1].ankle[s][2]) / DT); } return stats(xs); };
	// Manoplas: recorrido adelante-atrás respecto al pecho (el actor corre hacia +X) y separación lateral del eje del cuerpo.
	const fore = { L: [], R: [] }, side = [];
	for (let i = steady[0]; i < steady[1]; i++) for (const s of ['L', 'R']) { const d = sub(log[i].glove[s], log[i].chest); fore[s].push(d[0]); side.push(Math.abs(d[2])); }
	const amp = (xs) => Math.max(...xs) - Math.min(...xs);
	// Contrafase: correlación entre manopla y tobillo del mismo lado (negativa = brazo y pierna opuestos).
	const corr = (s) => { const a = [], c = []; for (let i = steady[0]; i < steady[1]; i++) { a.push(log[i].glove[s][0] - log[i].chest[0]); c.push(log[i].ankle[s][0] - log[i].hips[0]); } const ma = a.reduce((x, y) => x + y, 0) / a.length, mc = c.reduce((x, y) => x + y, 0) / c.length; let n = 0, da = 0, dc = 0; for (let i = 0; i < a.length; i++) { n += (a[i] - ma) * (c[i] - mc); da += (a[i] - ma) ** 2; dc += (c[i] - mc) ** 2; } return n / Math.sqrt(da * dc || 1); };
	// Retraso de cabeza al arrancar: cuándo llega el cuerpo al 90 % de su velocidad y cuándo la cabeza.
	const vTop = Math.max(...log.slice(k.go, k.brake).map((p) => p.speed));
	const speedOf = (key, i) => Math.hypot(log[i][key][0] - log[i - 1][key][0], log[i][key][2] - log[i - 1][key][2]) / DT;
	const reach = (key) => { for (let i = k.go + 1; i < k.brake; i++) if (speedOf(key, i) >= 0.9 * vTop) return (i - k.go) * DT; return null; };
	const headBack = (i) => { const d = sub(log[i].head, log[i].neck); return -d[0]; }; // cabeza por detrás del cuello (studs, hacia −X)
	const base = headBack(k.go - 1);
	const lagS = log.slice(k.go, k.go + 60).map((p, i) => headBack(k.go + i) - base);
	const nod = log.slice(k.brake, k.brake + 45).map((p, i) => headBack(k.brake + i) - headBack(k.brake - 1));
	const spring = log.slice(k.go, k.brake).map((p) => p.headLag[0]);
	const drop = log.slice(k.land - 2, k.land + 40).map((p) => p.ballast[0]);
	const hipsLand = log.slice(k.land - 2, k.land + 40).map((p) => p.hips[1] - p.root[1]);
	const rootMoved = Math.max(...log.map((p) => len(sub(p.modelRoot, p.root))));
	return {
		skate: skate(...steady), skateSprint: skate(...sprint), skateAll: skate(k.go, k.stop), low: low(...steady), lowAll: low(k.go, k.stop),
		gloveAmp: { L: amp(fore.L), R: amp(fore.R) }, gloveSideMin: Math.min(...side), contra: { L: corr('L'), R: corr('R') },
		head: { bodyT90: reach('root'), headT90: reach('head'), lagMax: Math.max(...lagS), lagAt: lagS.indexOf(Math.max(...lagS)) * DT, nodMax: -Math.min(...nod), springMax: Math.max(...spring), springRun: spring[spring.length - 1] },
		ballast: { dropMax: Math.max(...drop), hipsMin: Math.min(...hipsLand), hipsRest: log[k.jump - 1].hips[1] - log[k.jump - 1].root[1] },
		rootMoved, vTop,
	};
}
function measureCatch(log, k) {
	const hold = [], surf = [], pre = [];
	for (let i = k.catch + 8; i < k.end; i++) for (const s of ['L', 'R']) {
		const pr = log[i];
		hold.push(len(sub(pr.glove[s], pr.gripRef[s].p))); // manopla visible ↔ punto de agarre del simulador
		surf.push(Math.abs(len(sub(pr.glove[s], pr.ball)) - (4 + pr.palm))); // ↔ superficie del balón
	}
	for (let i = k.catch - 6; i < k.catch; i++) for (const s of ['L', 'R']) pre.push(len(sub(log[i].glove[s], log[i].gripRef[s].p)));
	// Los 8 cuadros del contacto (el simulador tira del balón hacia el pecho): ¿sigue la manopla en su punto?
	let snap = 0;
	for (let i = k.catch; i < k.catch + 8; i++) for (const s of ['L', 'R']) snap = Math.max(snap, len(sub(log[i].glove[s], log[i].gripRef[s].p)));
	const src = log[k.end - 1].src;
	return { hold: stats(hold), surface: stats(surf), preContact: stats(pre), snap, miss: Math.max(...log.slice(k.catch + 8, k.end).map((p) => Math.max(p.gripRef.L.miss, p.gripRef.R.miss))), src: { shL: src.shL, elR: src.elR, waist: src.waist, knL: src.knL } };
}
function measureThrow(log, k) {
	const yaw = log.map((p) => yawOf(p.q.waist)), el = log.map((p) => flexOf(p.q.elR)), rest = yaw[k.charge - 1];
	const coil = yaw[k.release - 1] - rest; // giro del torso justo antes de soltar
	const after = yaw.slice(k.release, k.release + 30), peak = Math.max(...after), tTorso = after.findIndex((y) => y >= rest + coil + 0.9 * (peak - rest - coil));
	const elA = el.slice(k.release, k.release + 30), elEnd = elA[20], elStart = Math.max(...elA.slice(0, 6)), tElbow = elA.findIndex((e, i) => i > 0 && Math.abs(e - elEnd) <= 0.1 * Math.abs(elStart - elEnd) + 1e-3);
	const palmsOnBall = stats(log.slice(k.charge, k.release).flatMap((p) => ['L', 'R'].map((s) => len(sub(p.glove[s], p.gripRef[s].p)))));
	return { coil, swing: peak - (rest + coil), tTorso: tTorso * DT, tElbow: tElbow * DT, elbowAtRelease: elStart, elbowEnd: elEnd, palmsOnBall, srcCharge: log[k.release - 1].src.waist, srcArm: log[k.release - 1].src.shR, srcAfter: log[k.release + 4].src.shR };
}
function measureFall(log, k) {
	// deg = giro máximo de una articulación entre dos cuadros; kick = cambio máximo de ese giro de un cuadro al siguiente
	// (un salto de pose se ve como un giro grande que aparece de golpe: kick ≈ deg; un movimiento rápido pero continuo, no).
	const jump = (a, b2) => { let worst = 0, who = '', kick = 0; for (let i = Math.max(2, a); i < b2; i++) { for (const n of Object.keys(log[i].q)) { const d = qAngle(log[i].q[n], log[i - 1].q[n]), d0 = qAngle(log[i - 1].q[n], log[i - 2].q[n]); if (d > worst) { worst = d; who = n + ' @' + (i * DT).toFixed(2); } kick = Math.max(kick, Math.abs(d - d0)); } } return { deg: worst, who, kick }; };
	const flip = (a, b2) => { let w = 0; for (let i = Math.max(1, a); i < b2; i++) w = Math.max(w, Math.abs(log[i].flip[0] - log[i - 1].flip[0]) * 180 / Math.PI); return w; };
	const flipKick = (a, b2) => { let w = 0; for (let i = Math.max(2, a); i < b2; i++) w = Math.max(w, Math.abs((log[i].flip[0] - log[i - 1].flip[0]) - (log[i - 1].flip[0] - log[i - 2].flip[0])) * 180 / Math.PI); return w; };
	return { runRef: jump(k.fall - 30, k.fall), fall: jump(k.fall, k.fall + 12), down: jump(k.fall + 12, k.up), recover: jump(k.up, k.stand + 20), flipFall: flip(k.fall, k.fall + 30), flipUp: flip(k.up, k.stand + 20), flipKick: Math.max(flipKick(k.fall, k.fall + 30), flipKick(k.up, k.stand + 20)), downFor: (k.up - k.fall) * DT, upFor: (k.stand - k.up) * DT, srcDown: log[k.up - 2].src.shL, srcUp: log[k.up + 1].src.hips };
}

(async () => {
	const three = findThree();
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext({ viewport: { width: 960, height: 540 } })).newPage();
	const errors = [];
	page.on('console', (m) => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	await page.addInitScript(() => { Object.defineProperty(Navigator.prototype, 'hardwareConcurrency', { get: () => 8 }); });
	if (three) await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: fs.readFileSync(three, 'utf8') }));
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	const body = '<!doctype html><html><head><meta charset="utf-8"></head><body>' + fs.readFileSync(HTML, 'utf8') + '</body></html>';
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForFunction(() => window.__moldAnim && window.__tb && window.__tb.dbg && window.__tb.sim && window.__tb.view && window.__tb.view.models.size > 0, null, { timeout: 60000 });
	const info = await page.evaluate(harness);
	const early = errors.splice(0); // lo que falle antes de montar el banco es del partido de fondo, no de esta prueba: se avisa y sigue
	if (!info.on) { console.error('La capa de lastre no está activa (faltan datos de Config.Animation: regenera preview/data.json).'); process.exit(1); }

	const MEASURE = { carrera: measureRun, recepcion: measureCatch, lanzamiento: measureThrow, caida: measureFall };
	// Cuadros de las tiras: velocidad normal = 1 de cada 4 cuadros; 25 % = cuadro a cuadro alrededor del momento clave.
	const PLAN = {
		carrera: (k) => ({ normal: Array.from({ length: 8 }, (_, i) => k.go + i * 4), slow: Array.from({ length: 8 }, (_, i) => k.go + 60 + i) }),
		recepcion: (k) => ({ normal: Array.from({ length: 8 }, (_, i) => k.catch - 12 + i * 4), slow: Array.from({ length: 8 }, (_, i) => k.catch - 4 + i) }),
		lanzamiento: (k) => ({ normal: Array.from({ length: 8 }, (_, i) => k.charge + i * 5), slow: Array.from({ length: 8 }, (_, i) => k.release - 3 + i) }),
		caida: (k) => ({ normal: Array.from({ length: 8 }, (_, i) => k.fall - 2 + i * 4), slow: Array.from({ length: 8 }, (_, i) => k.fall - 1 + i) }),
		recuperacion: (k) => ({ normal: Array.from({ length: 8 }, (_, i) => k.up - 6 + i * 4), slow: Array.from({ length: 8 }, (_, i) => k.up - 2 + i) }),
	};
	const TITLE = { carrera: 'Carrera', recepcion: 'Recepción', lanzamiento: 'Lanzamiento', caida: 'Caída', recuperacion: 'Recuperación' };
	const runScene = async (fig, scene, on, shots) => {
		await page.evaluate(([fig, on]) => window.__lt.reset(fig, on), [fig, on]);
		if (shots) await page.evaluate(([n, s]) => window.__lt.plan(n, s), [shots.flatMap((x) => x.normal), shots.flatMap((x) => x.slow)]);
		else await page.evaluate(() => { window.__lt.shoot = null; });
		return page.evaluate(SCENES[scene]);
	};
	const res = {}, fails = [];
	const dump = (process.argv.find((a) => a.startsWith('--dump=')) || '').slice(7); // --dump=escena:articulación → traza cuadro a cuadro y sale
	if (dump) {
		const [scene, joint] = dump.split(':'), r = await runScene('m_m00', scene, true, null);
		console.log(JSON.stringify(r.k));
		for (const p of r.log) console.log([p.f, p.t.toFixed(3), p.state, p.src[joint], 'flex ' + flexOf(p.q[joint]).toFixed(3), 'yaw ' + yawOf(p.q[joint]).toFixed(3), 'gaitW ' + p.gaitW.toFixed(2), 'mix ' + p.gaitMix.toFixed(2), 'lie ' + p.lieS.toFixed(3), 'v ' + p.speed.toFixed(1), 'ankL ' + p.ankle.L.map((x) => x.toFixed(2)).join(',')].join('  '));
		await browser.close(); return;
	}
	if (!NO_IMG) fs.mkdirSync(IMG, { recursive: true });
	for (const fig of ['m_m00', 'm_m01']) {
		const id = fig.slice(2).toUpperCase(); res[id] = {};
		for (const scene of Object.keys(SCENES)) {
			const before = await runScene(fig, scene, false, null);
			let after = await runScene(fig, scene, true, null);
			res[id][scene] = { antes: MEASURE[scene](before.log, before.k), despues: MEASURE[scene](after.log, after.k), k: after.k };
			if (NO_IMG) continue;
			// Segunda pasada con las cámaras (los cuadros clave son los mismos: el simulador del actor es determinista).
			const names = scene === 'caida' ? ['caida', 'recuperacion'] : [scene], plans = names.map((n) => PLAN[n](after.k));
			after = await runScene(fig, scene, true, plans);
			for (const [i, n] of names.entries()) {
				const url = await page.evaluate(([t, a, b2]) => window.__lt.strip(t, a, b2), [TITLE[n] + ' · ' + id + ' · frente, perfil y cámara de juego · 1× (cada 4 cuadros) y 25 % (cuadro a cuadro)', plans[i].normal, plans[i].slow]);
				fs.writeFileSync(path.join(IMG, 'B4D_anim_' + n + '_' + id + '.png'), Buffer.from(url.split(',')[1], 'base64'));
			}
		}
	}
	// Retraso extra: orejas (M-03), branquias (M-06) y pliegue de alas (M-11) en la carrera.
	res.extra = {};
	for (const fig of ['m_m03', 'm_m06', 'm_m11']) {
		const id = fig.slice(2).toUpperCase();
		let r = await runScene(fig, 'carrera', true, null);
		const tips = r.log.map((p) => (p.tips || []).reduce((a, x) => Math.max(a, Math.abs(x[0]), Math.abs(x[1])), 0)), base = r.log.map((p) => (p.tips || []).reduce((a, x) => Math.max(a, Math.abs(x[2]), Math.abs(x[3])), 0));
		const win = (a, b2, xs) => xs.slice(a, b2), peakAt = (xs) => xs.indexOf(Math.max(...xs));
		const tb = win(r.k.go, r.k.go + 60, base), tt = win(r.k.go, r.k.go + 60, tips), wing = r.log.map((p) => (p.wing === null || p.wing === undefined ? 0 : p.wing));
		res.extra[id] = { pieces: (r.log[0].tips || []).length, tipMax: Math.max(...tips), baseMax: Math.max(...base), basePeakT: peakAt(tb) * DT, tipPeakT: peakAt(tt) * DT, wingMax: Math.max(...wing), wingEnd: wing[wing.length - 1], open: Math.max(...r.log.map((p) => p.open || 0)) };
		if (!NO_IMG) {
			const plan = PLAN.carrera(r.k);
			r = await runScene(fig, 'carrera', true, [plan]);
			const url = await page.evaluate(([t, a, b2]) => window.__lt.strip(t, a, b2), ['Carrera con retraso extra · ' + id + ' · 1× y 25 %', plan.normal, plan.slow]);
			fs.writeFileSync(path.join(IMG, 'B4D_anim_carrera_' + id + '.png'), Buffer.from(url.split(',')[1], 'base64'));
		}
	}
	await browser.close();
	// Las tiras pesan: si hay Pillow, se pasan a paleta de 256 colores (≈ 4 veces menos) sin cambiar de formato.
	if (!NO_IMG) try { execFileSync('python3', ['-c', "import glob,sys\nfrom PIL import Image\nfor f in glob.glob(sys.argv[1]+'/B4D_anim_*.png'):\n    Image.open(f).convert('RGB').quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(f, optimize=True)", IMG], { stdio: 'ignore' }); } catch (e) { /* sin Pillow: se quedan como están */ }

	// ── Comprobaciones (sobre «después») ──
	const f2 = (x) => (x === null || x === undefined ? '-' : x.toFixed(2)), f3 = (x) => x.toFixed(3);
	const C = JSON.parse(fs.readFileSync(path.join(ROOT, 'preview', 'data.json'), 'utf8'));
	const A = (C.C || C.config || C).Animation;
	for (const id of ['M00', 'M01']) {
		const R = res[id], F = (m) => fails.push(id + ': ' + m);
		const c = R.carrera.despues, r = R.recepcion.despues, t = R.lanzamiento.despues, d = R.caida.despues;
		if (c.skate.n < 20) F('carrera: pocos cuadros de apoyo medidos (' + c.skate.n + ')');
		if (c.skate.mean > LIM.skateMean || c.skate.max > LIM.skateMax) F('carrera: el pie de apoyo patina ' + f2(c.skate.mean) + ' de media y ' + f2(c.skate.max) + ' de máximo (studs/s)');
		if (c.skateSprint.mean > LIM.skateMean || c.skateSprint.max > LIM.skateMax) F('sprint: el pie de apoyo patina ' + f2(c.skateSprint.mean) + ' / ' + f2(c.skateSprint.max));
		if (c.gloveAmp.R < 0.6 || c.gloveAmp.R > 3 || c.gloveAmp.L < 0.6 || c.gloveAmp.L > 3) F('carrera: amplitud de manoplas fuera de 0,6–3 studs (' + f2(c.gloveAmp.L) + ' / ' + f2(c.gloveAmp.R) + ')');
		if (c.contra.L > -0.3 || c.contra.R > -0.3) F('carrera: manoplas sin contrafase con los pies (' + f2(c.contra.L) + ' / ' + f2(c.contra.R) + ')');
		if (!(c.head.springMax > LIM.headMin)) F('carrera: la cabeza no se retrasa al arrancar (' + f3(c.head.springMax) + ' rad)');
		if (c.head.springMax > A.HeadLag.Max * 1.4) F('carrera: retraso de cabeza sin acotar (' + f3(c.head.springMax) + ' rad)');
		if (!(c.head.lagMax > 0.03) || c.head.lagMax > 1.0) F('carrera: la cabeza queda ' + f2(c.head.lagMax) + ' studs por detrás al arrancar (se espera > 0,03 y ≤ 1,0)');
		if (!(c.head.lagAt > 0.03)) F('carrera: el retraso de cabeza es instantáneo');
		if (!(c.head.nodMax > 0.03)) F('frenada: la cabeza no cabecea (' + f2(c.head.nodMax) + ' studs)');
		if (!(c.ballast.dropMax > 0.05) || c.ballast.dropMax > A.Ballast.MaxDrop * 1.4) F('aterrizaje: el lastre se hunde ' + f2(c.ballast.dropMax) + ' studs (se espera > 0,05 y acotado)');
		if (c.rootMoved > 1e-6) F('la raíz del modelo no coincide con la del simulador (' + c.rootMoved + ')');
		if (r.hold.mean > LIM.palmMean || r.hold.max > LIM.palmMax) F('recepción: manopla a ' + f3(r.hold.mean) + ' de media y ' + f3(r.hold.max) + ' de máximo del punto de agarre');
		if (r.src.shL !== 'Agarre' || r.src.elR !== 'Agarre') F('recepción: los brazos no son de la fuente Agarre (' + JSON.stringify(r.src) + ')');
		if (t.coil > -LIM.coil) F('lanzamiento: el torso no gira antes de soltar (' + f2(t.coil) + ' rad)');
		if (!(t.swing > 0.5)) F('lanzamiento: el torso no gira hacia delante al soltar (' + f2(t.swing) + ' rad)');
		if (!(t.tElbow > t.tTorso)) F('lanzamiento: el codo no completa el arco después del torso (torso ' + f2(t.tTorso) + ' s, codo ' + f2(t.tElbow) + ' s)');
		if (t.srcCharge !== 'Lanzar' || t.srcArm !== 'Agarre') F('lanzamiento: fuentes en la carga ' + t.srcCharge + ' / ' + t.srcArm);
		// La carrera ya mueve las piernas deprisa: caer no puede ser más brusco que correr (ni levantarse más que LIM).
		const kickLim = Math.max(LIM.kickDeg, d.runRef.kick * 1.25);
		for (const [name, x, lim] of [['caída', d.fall, kickLim], ['en el suelo', d.down, LIM.kickDeg], ['recuperación', d.recover, LIM.kickDeg]]) if (x.deg > LIM.jumpDeg || x.kick > lim) F(name + ': giro de ' + f2(x.deg) + '° entre fotogramas (cambio ' + f2(x.kick) + '°) en ' + x.who);
		if (d.flipKick > LIM.kickDeg) F('el cuerpo se tumba o se levanta a tirones (' + f2(d.flipKick) + '° de cambio entre cuadros)');
		if (d.srcDown !== 'Ragdoll') F('caída: la fuente no es Ragdoll (' + d.srcDown + ')');
	}
	const X = res.extra;
	if (!(X.M03.pieces >= 2 && X.M03.tipMax > 0.02)) fails.push('M03: la punta de las orejas no se retrasa (' + JSON.stringify(X.M03) + ')');
	if (!(X.M06.pieces >= 2 && X.M06.tipMax > 0.01)) fails.push('M06: la punta de las branquias no se retrasa (' + JSON.stringify(X.M06) + ')');
	if (!(X.M11.wingMax > 0.005) || X.M11.wingMax > 0.0501 || X.M11.open > 0.01) fails.push('M11: pliegue de alas fuera de lo esperado (' + JSON.stringify(X.M11) + ')');
	fs.writeFileSync(OUT, JSON.stringify({ limites: LIM, medidas: Object.fromEntries(Object.entries(res).map(([k2, v]) => [k2, v])) }, null, 1));

	// ── Informe por consola ──
	const row = (name, a, d, unit) => console.log('  ' + name.padEnd(46) + String(a).padStart(16) + String(d).padStart(16) + '  ' + (unit || ''));
	for (const id of ['M00', 'M01']) {
		const R = res[id];
		console.log('\n' + id + ' · «antes» = capa de lastre apagada; «después» = encargo U-14'.padEnd(40));
		row('medida', 'antes', 'después');
		const c0 = R.carrera.antes, c1 = R.carrera.despues;
		row('carrera · patinaje pie de apoyo (media / máx.)', c0.skate.n ? f2(c0.skate.mean) + ' / ' + f2(c0.skate.max) : 'sin apoyo', f2(c1.skate.mean) + ' / ' + f2(c1.skate.max), 'studs/s · ' + c1.skate.n + ' cuadros');
		row('sprint · patinaje pie de apoyo (media / máx.)', c0.skateSprint.n ? f2(c0.skateSprint.mean) + ' / ' + f2(c0.skateSprint.max) : 'sin apoyo', f2(c1.skateSprint.mean) + ' / ' + f2(c1.skateSprint.max), 'studs/s');
		row('arranque a parada · patinaje (media / máx.)', f2(c0.skateAll.mean) + ' / ' + f2(c0.skateAll.max), f2(c1.skateAll.mean) + ' / ' + f2(c1.skateAll.max), 'studs/s · ' + c1.skateAll.n + ' cuadros (sin los de mezcla entre clips)');
		row('carrera · pie más bajo cerca del suelo (media / máx.)', f2(c0.low.mean) + ' / ' + f2(c0.low.max) + ' (' + c0.low.n + ')', f2(c1.low.mean) + ' / ' + f2(c1.low.max) + ' (' + c1.low.n + ')', 'studs/s (cuadros)');
		row('manoplas · recorrido adelante-atrás (I / D)', f2(c0.gloveAmp.L) + ' / ' + f2(c0.gloveAmp.R), f2(c1.gloveAmp.L) + ' / ' + f2(c1.gloveAmp.R), 'studs');
		row('manoplas · contrafase con el pie (I / D)', f2(c0.contra.L) + ' / ' + f2(c0.contra.R), f2(c1.contra.L) + ' / ' + f2(c1.contra.R), 'correlación');
		row('cabeza · por detrás del cuello al arrancar', f2(c0.head.lagMax), f2(c1.head.lagMax) + ' a ' + f2(c1.head.lagAt) + ' s', 'studs');
		row('cabeza · muelle (máx. / en carrera)', '-', f3(c1.head.springMax) + ' / ' + f3(c1.head.springRun), 'rad (tope ' + A.HeadLag.Max + ')');
		row('cabeza · 90 % de la velocidad (cuerpo / cabeza)', f2(c0.head.bodyT90) + ' / ' + f2(c0.head.headT90), f2(c1.head.bodyT90) + ' / ' + f2(c1.head.headT90), 's');
		row('cabeza · cabeceo al frenar', f2(c0.head.nodMax), f2(c1.head.nodMax), 'studs');
		row('lastre · hundimiento al aterrizar', f2(c0.ballast.dropMax), f2(c1.ballast.dropMax), 'studs (tope ' + A.Ballast.MaxDrop + ')');
		row('raíz del modelo − raíz del simulador (máx.)', c0.rootMoved.toExponential(1), c1.rootMoved.toExponential(1), 'studs');
		const r0 = R.recepcion.antes, r1 = R.recepcion.despues;
		row('recepción · manopla ↔ punto de agarre (media / máx.)', f3(r0.hold.mean) + ' / ' + f3(r0.hold.max), f3(r1.hold.mean) + ' / ' + f3(r1.hold.max), 'studs · ' + r1.hold.n + ' medidas');
		row('recepción · manopla ↔ superficie del balón', f3(r0.surface.mean) + ' / ' + f3(r0.surface.max), f3(r1.surface.mean) + ' / ' + f3(r1.surface.max), 'studs');
		row('recepción · 6 cuadros antes del contacto', f2(r0.preContact.mean), f2(r1.preContact.mean), 'studs');
		row('recepción · manopla ↔ agarre en los 8 cuadros del contacto', f2(r0.snap), f2(r1.snap), 'studs (máx.)');
		const t0 = R.lanzamiento.antes, t1 = R.lanzamiento.despues;
		row('lanzamiento · giro del torso antes de soltar', f2(t0.coil), f2(t1.coil), 'rad');
		row('lanzamiento · giro hacia delante tras soltar', f2(t0.swing), f2(t1.swing), 'rad');
		row('lanzamiento · torso al 90 % / codo al 90 %', f2(t0.tTorso) + ' / ' + f2(t0.tElbow), f2(t1.tTorso) + ' / ' + f2(t1.tElbow), 's tras soltar');
		row('lanzamiento · codo al soltar → al final', f2(t0.elbowAtRelease) + ' → ' + f2(t0.elbowEnd), f2(t1.elbowAtRelease) + ' → ' + f2(t1.elbowEnd), 'rad');
		row('lanzamiento · palmas en el balón durante la carga', f3(t0.palmsOnBall.mean) + ' / ' + f3(t0.palmsOnBall.max), f3(t1.palmsOnBall.mean) + ' / ' + f3(t1.palmsOnBall.max), 'studs');
		const d0 = R.caida.antes, d1 = R.caida.despues;
		const jj = (x) => f2(x.deg) + '° (Δ ' + f2(x.kick) + '°)';
		row('carrera previa (referencia) · giro máx. (y su cambio)', jj(d0.runRef), jj(d1.runRef), d1.runRef.who);
		row('caída · giro máx. entre fotogramas (y su cambio)', jj(d0.fall), jj(d1.fall), d1.fall.who);
		row('en el suelo · giro máx. (y su cambio)', jj(d0.down), jj(d1.down), d1.down.who);
		row('recuperación · giro máx. (y su cambio)', jj(d0.recover), jj(d1.recover), d1.recover.who);
		row('cuerpo (tumbarse / levantarse) · giro máx.', f2(d0.flipFall) + '° / ' + f2(d0.flipUp) + '°', f2(d1.flipFall) + '° / ' + f2(d1.flipUp) + '°', 'por cuadro');
		row('cuerpo · cambio máx. del giro entre cuadros', f2(d0.flipKick) + '°', f2(d1.flipKick) + '°');
	}
	console.log('\nRetraso extra (carrera, después):');
	for (const id of ['M03', 'M06', 'M11']) console.log('  ' + id + ' · ' + JSON.stringify(res.extra[id]));
	if (early.length) console.log('\n(aviso) errores del partido de fondo antes de montar el banco (' + early.length + '): ' + early[0].slice(0, 160));
	if (!NO_IMG) console.log('\nTiras: ' + path.relative(ROOT, IMG) + '/B4D_anim_*.png · medidas: ' + path.relative(ROOT, OUT));
	const all = fails.concat(errors);
	if (all.length) { console.log('\nFALLOS:'); for (const x of all) console.log('  ✗ ' + x); process.exit(1); }
	console.log('\n✓ Animación con lastre en verde (M-00 y M-01; retraso extra en M-03, M-06 y M-11), sin errores de consola.');
})().catch((e) => { console.error(e); process.exit(1); });
