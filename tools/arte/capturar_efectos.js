// [U-12] Capturas y medidas de los efectos de tela de la vista previa (preview/src/05c_fx.js y el balón de 05k).
// Uso:  THREE_JS=/ruta/three.min.js node tools/arte/capturar_efectos.js
//   SALIDA=/ruta/carpeta   carpeta de las capturas (por defecto docs/personajes/informes/img)
//   LIGERO=1               modo ligero (LOW_END: la mitad de partículas)
// Requiere Playwright con Chromium. Antes: python3 scripts/build_preview.py
// Comprueba: balón por defecto BL-01 con contorno (QA-50), tamaño visible de los postes de «Obstáculos» = o.r × o.h,
// presupuesto de los pools (triángulos por pieza) y cero errores de consola.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');
const OUT = process.env.SALIDA || path.join(ROOT, 'docs/personajes/informes/img');
const HTML = fs.readFileSync(path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');

// Funciones que viajan como texto a la página.
const LIB = `
window.__fx = {
	start(st) {
		const G = window.__tb; G.dbg.Profile.data.coach.skipped = true;
		G.startSim(Object.assign({}, G.prefs, { stadium: st, fieldSize: 'Amplio', watch: false }), false);
		G.sim.setReady(); G.paused = false;
	},
	shot(eye, at) {
		const v = window.__tb.view, R = v.renderer, cam = v.camera, gl = R.getContext(), size = new THREE.Vector2();
		const keep = cam.position.clone(), q = cam.quaternion.clone();
		cam.position.set(eye[0], eye[1], eye[2]); cam.lookAt(at[0], at[1], at[2]); cam.updateMatrixWorld();
		if (v.updateTela) v.updateTela(0); // las pelusas y los hilos miran a la cámara de la captura
		R.render(v.scene, cam);
		const info = { tri: R.info.render.triangles, calls: R.info.render.calls };
		R.getDrawingBufferSize(size);
		const W = size.x, H = size.y, px = new Uint8Array(W * H * 4);
		gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px);
		const c = document.createElement('canvas'); c.width = W; c.height = H;
		const g = c.getContext('2d'), im = g.createImageData(W, H);
		for (let y = 0; y < H; y++) im.data.set(px.subarray((H - 1 - y) * W * 4, (H - y) * W * 4), y * W * 4);
		g.putImageData(im, 0, 0);
		cam.position.copy(keep); cam.quaternion.copy(q);
		return { png: c.toDataURL('image/png'), info };
	},
	toPlay() { const s = window.__tb.sim; window.__tb.paused = true; for (let i = 0; i < 900 && s.state !== 'EnJuego'; i++) s.step(1 / 60); this.adv(3); },
	adv(n) { const G = window.__tb; G.paused = true; for (let i = 0; i < n; i++) { G.sim.step(1 / 60); G.view.frame(1 / 60, G.inputState()); } },
	tris(o) { let n = 0; o.traverse((m) => { if (!m.isMesh) return; const g = m.geometry, t = (g.index ? g.index.count : g.attributes.position.count) / 3; n += t * (m.isInstancedMesh ? m.count : 1); }); return Math.round(n); },
	triOf(m) { const g = m.geometry; return Math.round((g.index ? g.index.count : g.attributes.position.count) / 3); },
};`;

(async () => {
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 })).newPage();
	// Por defecto, un ordenador de escritorio (8 núcleos: sin modo ligero). LIGERO=1 mide el modo ligero (LOW_END).
	if (!process.env.LIGERO) await page.addInitScript(() => Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => 8 }));
	const errors = [];
	page.on('console', (m) => { if (m.type() === 'error' || (m.type() === 'warning' && !/GL Driver|GPU stall|swiftshader|software/i.test(m.text()))) errors.push(m.type() + ': ' + m.text()); });
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForTimeout(1500);
	await page.evaluate(LIB);
	fs.mkdirSync(OUT, { recursive: true });
	const save = (name, d) => fs.writeFileSync(path.join(OUT, `U12_fx_${name}.png`), Buffer.from(d.png.split(',')[1], 'base64'));
	const report = {};

	// Todo avanza a 60 Hz fijos (sim.step + view.frame), sin depender de los fotogramas reales de la máquina.
	const adv = (n) => page.evaluate((n) => window.__fx.adv(n), n);
	const start = async (st) => { await page.evaluate((st) => window.__fx.start(st), st); await page.evaluate(() => window.__fx.toPlay()); };

	// 1 · Balón por defecto sobre tres suelos (cámara de juego cercana).
	for (const st of ['Playa', 'Nieve', 'Tejado']) {
		await start(st);
		await page.evaluate(() => { const b = window.__tb.sim.ball; b.x = 12; b.z = 6; b.y = 4; b.vx = b.vy = b.vz = 0; b.holder = null; });
		await adv(2);
		const r = await page.evaluate(() => {
			const G = window.__tb, v = G.view, b = G.sim.ball;
			const s = window.__fx.shot([b.x - 4, 20, b.z + 30], [b.x, b.y, b.z]);
			return { s, design: v.ballDesignId || null, contorno: !!v.ballMesh.getObjectByName('PH_BalonContorno'), brillo: !!v.ballMesh.getObjectByName('PH_BalonBrillo') };
		});
		save('balon_' + st, r.s);
		report['balon_' + st] = { design: r.design, contorno: r.contorno, brillo: r.brillo, tri: r.s.info.tri, calls: r.s.info.calls };
	}

	// 2 · Estela de hilo (tiro raso y largo) y soplo del bote (Playa).
	await start('Playa');
	await page.evaluate(() => {
		const G = window.__tb, s = G.sim, b = s.ball;
		for (const p of s.players) { p.x = Math.sign(p.x || 1) * 90; p.vx = p.vz = 0; } // fuera del plano
		b.holder = null; b.x = -50; b.z = -12; b.y = 6; b.vx = 64; b.vz = 12; b.vy = 7; b.lastTouch = s.players.find((p) => p.team === 'A');
	});
	await adv(26);
	let r = await page.evaluate(() => { const G = window.__tb, b = G.sim.ball, T = G.view.fx2.tela; const s = window.__fx.shot([b.x - 14, 13, b.z + 30], [b.x - 9, b.y - 1, b.z - 1]); s.info.puntosHilo = T.ball[T.ballCur].count; s.info.velocidad = +Math.hypot(b.vx, b.vz).toFixed(1); return s; });
	save('estela', r);
	report.estela = r.info;
	await page.evaluate(() => { const G = window.__tb, b = G.sim.ball; b.x = 0; b.z = 0; b.y = 4.2; b.vx = 1; b.vz = 0; b.vy = 0; G.view.onArcadeEvent('bounce', { v: 22 }); });
	await adv(9);
	r = await page.evaluate(() => { const b = window.__tb.sim.ball; return window.__fx.shot([b.x - 2, 9, b.z + 22], [b.x, 2, b.z]); });
	save('bote', r);

	// 3 · Placaje: soplo de relleno de algodón y un retal de la camiseta.
	await page.evaluate(() => {
		const G = window.__tb, s = G.sim, v = G.view, q = s.players.find((p) => p.team === 'B'), p = s.players.find((x) => x.team === 'A');
		q.x = 14; q.z = 4; q.vx = q.vz = 0; p.x = 10; p.z = 4;
		window.__fx.at = [q.x, q.y, q.z]; // el soplo se queda donde fue el golpe
		v.onArcadeEvent('tackle', { p, q, kind: 'Placaje' }); v.onArcadeEvent('fall', { p: q });
	});
	await adv(10);
	r = await page.evaluate(() => { const a = window.__fx.at; return window.__fx.shot([a[0] - 6, 8, a[2] + 16], [a[0], 2.5, a[2]]); });
	save('placaje', r);

	// 4 · Gol: anillos de puntadas, confeti de retales, botones y lentejuelas, serpentinas de hilo.
	await page.evaluate(() => { const G = window.__tb, v = G.view, HL = G.dbg.HL; v.onArcadeEvent('goal', { team: 'A' }); v.confettiAt(HL - 6, 10, 0, 'A'); });
	await adv(34);
	r = await page.evaluate(() => { const G = window.__tb, HL = G.dbg.HL, HW = G.dbg.HW; return window.__fx.shot([HL - 40, 14, HW * 0.5], [HL - 8, 8, 0]); });
	save('gol', r);
	report.gol = Object.assign({}, r.info, await page.evaluate(() => { const T = window.__tb.view.fx2.tela; return { retales: T.retal.mesh.count, botones: T.boton.mesh.count, serpentinas: T.serp.filter((x) => x.mesh.visible).length, lentejuelasConfeti: window.__tb.view.cf.n }; }));
	await adv(80);
	r = await page.evaluate(() => { const G = window.__tb, HL = G.dbg.HL, HW = G.dbg.HW; return window.__fx.shot([HL - 40, 14, HW * 0.5], [HL - 8, 3, 0]); });
	save('gol_suelo', r);

	// 5 · Evento «Obstáculos»: carretes de pie y alfileteros; el tamaño visible tiene que ser el de la colisión.
	await page.evaluate(() => window.__tb.sim.startEvent('Obstaculos'));
	await adv(40);
	r = await page.evaluate(() => {
		const v = window.__tb.view, fx = v.fx2, out = [];
		for (const [o, e] of fx.obstacles) {
			const a = o.alpha === undefined ? 1 : o.alpha, keep = [e.g.position.y, e.g.scale.clone(), e.g.userData.body.rotation.y];
			e.g.position.y = 0; e.g.scale.set(1, 1, 1); e.g.userData.body.rotation.y = 0; e.g.updateMatrixWorld(true);
			const box = new THREE.Box3().setFromObject(e.g), sz = new THREE.Vector3(); box.getSize(sz);
			out.push({ name: e.g.name, r: o.r, h: o.h, ancho: +(sz.x / 2).toFixed(2), fondo: +(sz.z / 2).toFixed(2), alto: +sz.y.toFixed(2), base: +(box.min.y - e.g.position.y).toFixed(2), alpha: +a.toFixed(2), tri: window.__fx.tris(e.g) });
			e.g.position.y = keep[0]; e.g.scale.copy(keep[1]); e.g.userData.body.rotation.y = keep[2];
		}
		const list = [...fx.obstacles.keys()], o = list[2] || list[0], d = Math.hypot(o.x, o.z) || 1;
		return { out, s: window.__fx.shot([o.x - (o.x / d) * 12, 7, o.z - (o.z / d) * 12 + 3], [o.x, 2.6, o.z]) };
	});
	save('obstaculos', r.s);
	report.obstaculos = r.out;
	r = await page.evaluate(() => { const list = [...window.__tb.view.fx2.obstacles.keys()], o = list[0], d = Math.hypot(o.x, o.z) || 1; return window.__fx.shot([o.x - (o.x / d) * 12, 7, o.z - (o.z / d) * 12 + 3], [o.x, 2.6, o.z]); });
	save('obstaculos_carrete', r);
	r = await page.evaluate(() => window.__fx.shot([0, 110, 150], [0, 0, 0]));
	save('obstaculos_campo', r);
	await page.evaluate(() => window.__tb.sim.endEvent());
	await adv(20);

	// 6 · Viento y porterías móviles (barreras acolchadas).
	await page.evaluate(() => window.__tb.sim.startEvent('Viento'));
	await adv(30);
	r = await page.evaluate(() => window.__fx.shot([0, 26, 60], [0, 4, 0]));
	save('viento', r);
	await page.evaluate(() => { window.__tb.sim.endEvent(); window.__tb.sim.startEvent('PorteriaMovil'); });
	await adv(120);
	r = await page.evaluate(() => { const G = window.__tb, HL = G.dbg.HL, HW = G.dbg.HW; return window.__fx.shot([HL - 34, 20, HW * 0.55], [HL, 3, HW * 0.2]); });
	save('porteria_movil', r);
	await page.evaluate(() => window.__tb.sim.endEvent());

	// 7 · Presupuesto de los pools (triángulos por pieza y por pool lleno).
	report.pools = await page.evaluate(() => {
		const v = window.__tb.view, T = v.fx2.tela, f = window.__fx.triOf;
		const pool = (p) => ({ n: p.n, triPieza: f(p.mesh), triLleno: f(p.mesh) * p.n });
		return { lowEnd: T.retal.n < 150, retal: pool(T.retal), boton: pool(T.boton), lentejuela: pool(T.lentejuela), pelusa: pool(T.pelusa), anillos: { n: v.fx2.rings.length, tri: f(v.fx2.rings[0].m) * v.fx2.rings.length }, hilos: { balon: T.ball.length, vuelos: T.fly.length, serpentinas: T.serp.length, triCinta: (T.ball[0].n - 1) * 2 }, viento: { n: v.fx2.wind.m.count, tri: f(v.fx2.wind.m) * v.fx2.wind.m.count }, barreras: v.fx2.barriers.length };
	});
	// 8 · Unos segundos de juego normal para cazar errores.
	await page.evaluate(() => { window.__tb.paused = false; });
	await page.waitForTimeout(4000);
	report.errores = errors;
	console.log(JSON.stringify(report, null, 1));
	await browser.close();
	const bad = errors.length || report.obstaculos.some((o) => o.ancho > o.r + 0.01 || o.fondo > o.r + 0.01 || o.alto > o.h + 0.06) || ['Playa', 'Nieve', 'Tejado'].some((s) => report['balon_' + s].design !== 'BL01' || !report['balon_' + s].contorno);
	if (bad) process.exitCode = 1;
})();
