// [P24 · U-12] Mide la cancha de tela de la vista previa: triángulos de la cancha y de sus elementos, luminancia del campo
// frente al resto y capturas (cámara de juego, cenital y primeros planos de setas, carretes, porterías y elementos).
// Uso:  node tools/arte/medir_cancha.js [Amplio,Gigante] [Playa,Tejado,…] [--movil] [--capturas] [--partido] [--eventos]
//   THREE_JS=/ruta/three.min.js  sirve three.js r128 sin red (si no, se descarga de cdnjs).
//   SALIDA=/ruta/carpeta         carpeta de las capturas (por defecto docs/personajes/informes/img).
//   VISTAS=juego,fija,cenital,…  guarda solo esas vistas; HTML=/ruta/otra.html mide otra versión (p. ej., la anterior).
//   --movil     emula un móvil (táctil: modo ligero LOW_END) a 844 × 390.
//   --capturas  guarda U12_cancha_<tamaño>_<estadio>_<vista>.png.
//   --partido   además empieza un partido real desde el menú (#play → #ready) y comprueba la consola.
//   --eventos   muestra a la vez lava, cintas, trampolín, muro del portero, artefacto y cañones del evento para la captura.
//   --salto     fuerza el salto U-12 de una pareja de setas y captura el aviso, el deshilachado y el cosido.
//   [U-17] En Playa, Nieve y Tejado mide además la cancha al tamaño activo (medir_u17.js): puntada en studs, porterías,
//   módulos de pared y grada, planos por las dos caras, marcadores de peligro desde las cuatro orillas, superficies
//   coplanares (z-fighting) y, en Nieve, el aro del hielo. Falla si algo no se cumple.
//   --solo-u17  solo esas medidas; --sin-u17 las omite. U17_JSON=/ruta/archivo.json guarda las filas.
// Requiere Playwright con Chromium. Antes: python3 scripts/build_preview.py
// Triángulos: suma de geometrías visibles (cada copia de una InstancedMesh cuenta). «cancha» = todo lo que cuelga de un
// grupo PH_Cancha_* (05_render.js), de las porterías, de los elementos U-09 (05i_u09fx.js) y de los obstáculos U-12
// (05n_u12fx.js). «entorno» = todo menos público, jugadores y piel del estadio (C2), como en medir_estadios.js.
const { chromium, devices } = require('playwright');
const fs = require('fs');
const path = require('path');
const U17 = require('./medir_u17.js');
const ROOT = path.resolve(__dirname, '..', '..');
const OUT = process.env.SALIDA || path.join(ROOT, 'docs/personajes/informes/img');
const args = process.argv.slice(2), flags = new Set(args.filter((a) => a.startsWith('--')));
const pos = args.filter((a) => !a.startsWith('--'));
const SIZES = (pos[0] || 'Amplio,Gigante').split(',');
const LIST = (pos[1] || 'Playa,Tejado,Nieve').split(',');
const VIEWS = process.env.VISTAS ? new Set(process.env.VISTAS.split(',')) : null; // VISTAS=juego,cenital,… guarda solo esas capturas
const HTML = fs.readFileSync(process.env.HTML || path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8'); // HTML= otra versión (p. ej., la anterior, para comparar)

function measure(arg) {
	const G = window.__tb, v = G.view, R = v.renderer, sc = v.scene, cam = v.camera, gl = R.getContext(), sim = v.sim;
	const HL = G.dbg.HL, HW = G.dbg.HW, size = new THREE.Vector2();
	R.getDrawingBufferSize(size);
	const W = size.x, H = size.y;
	const grab = () => { const px = new Uint8Array(W * H * 4); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px); return px; };
	const png = (px) => { const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d'), im = g.createImageData(W, H); for (let y = 0; y < H; y++) im.data.set(px.subarray((H - 1 - y) * W * 4, (H - y) * W * 4), y * W * 4); g.putImageData(im, 0, 0); return c.toDataURL('image/png'); };
	if (arg.events) { // escaparate: un ejemplar de cada elemento del campo, cerca del centro
		const k = 0.5;
		sim.lava = [{ x: -HL * 0.35, z: HW * 0.35, r: 7 }]; sim.belts = [{ x: HL * 0.22, w: 16, dir: 1, speed: 8 }];
		sim.tramps = [{ x: -HL * 0.15, z: -HW * 0.3, r: 4, up: 30, until: sim.t + 99, team: 'A' }];
		sim.walls = [{ team: 'A', side: -1, x: -HL + 12, z: 0, hw: 22, h: 21, until: sim.t + 99 }];
		sim.art = { item: { name: Object.keys(window.TB_DATA.config.Arcade.Artifacts.List)[0], x: HL * 0.1, z: HW * 0.15, until: sim.t + 99 } };
		sim.evCannons = [{ x: HL * k * 0.5, z: -HW * 0.5, r: 3.5, cd: 0 }];
		v.updateU09(1 / 60);
	}
	const crowd = new Set(v.crowd ? [v.crowd.body, v.crowd.head, v.crowd.arms, v.crowd.flags] : []), actors = new Set(), skin = new Set(), field = new Set();
	for (const m of v.models.values()) m.root.traverse((o) => actors.add(o));
	if (v.don) v.don.traverse((o) => actors.add(o));
	if (v.ballMesh) actors.add(v.ballMesh);
	if (v.estGroup) v.estGroup.traverse((o) => skin.add(o));
	const roots = [];
	sc.traverse((o) => { if (o.name && o.name.startsWith('PH_Cancha')) roots.push(o); });
	if (v.goalGroups) roots.push(...Object.values(v.goalGroups));
	if (v.u9) roots.push(v.u9.G); if (v.u12) roots.push(v.u12.G);
	for (const r of roots) r.traverse((o) => field.add(o));
	const seen = (o) => { for (let p = o; p; p = p.parent) if (!p.visible) return false; return true; };
	const tri = { cancha: 0, canchaTodo: 0, entorno: 0 };
	sc.traverse((o) => {
		if (!o.isMesh || skin.has(o) || crowd.has(o) || actors.has(o)) return;
		const g = o.geometry, t = ((g.index ? g.index.count : g.attributes.position.count) / 3) * (o.isInstancedMesh ? o.count : 1);
		if (field.has(o)) { tri.canchaTodo += t; if (seen(o)) tri.cancha += t; }
		if (seen(o)) tri.entorno += t;
	});
	// Luminancia del campo frente al resto con una máscara del campo (como medir_estadios.js); pose = cámara fija o null.
	const lum = (pose) => {
		const keep = cam.position.clone(), q = cam.quaternion.clone();
		if (pose) { cam.position.set(pose[0], pose[1], pose[2]); cam.lookAt(pose[3], pose[4], pose[5]); }
		R.render(sc, cam); const frame = R.info.render.triangles, img = grab();
		const saved = [], blacks = {}, white = new THREE.MeshBasicMaterial({ color: '#fff', fog: false });
		const blackOf = (o) => { const k = (o.isInstancedMesh ? 'i' : 'm') + (o.instanceColor ? 'c' : '') + (o.isSkinnedMesh ? 's' : ''); return blacks[k] || (blacks[k] = new THREE.MeshBasicMaterial({ color: '#000', fog: false })); };
		const bg = sc.background, fog = sc.fog;
		sc.background = new THREE.Color('#000'); sc.fog = null;
		sc.traverse((o) => { if (!o.material) return; saved.push([o, o.material, o.visible]); const m = Array.isArray(o.material) ? o.material[0] : o.material; if (o === v.fieldMesh) o.material = white; else if (!o.isMesh || (m.transparent && m.opacity < 0.5) || m.blending === THREE.AdditiveBlending) o.visible = false; else o.material = blackOf(o); });
		R.render(sc, cam); const mask = grab();
		for (const [o, m, vis] of saved) { o.material = m; o.visible = vis; }
		sc.background = bg; sc.fog = fog;
		let fsum = 0, fn = 0, rs = 0, rn = 0;
		for (let i = 0; i < img.length; i += 4) { const y = 0.2126 * img[i] + 0.7152 * img[i + 1] + 0.0722 * img[i + 2]; if (mask[i] > 127) { fsum += y; fn++; } else { rs += y; rn++; } }
		cam.position.copy(keep); cam.quaternion.copy(q);
		return { frame, img, field: fsum / Math.max(1, fn), rest: rs / Math.max(1, rn) };
	};
	const L0 = lum(null), shots = { juego: png(L0.img) }, frame = L0.frame, lf = L0.field, lr = L0.rest;
	// Cámara fija de juego (detrás de la banda sur, alta): la misma en todas las versiones, para comparar.
	const LF = lum([0, HW * 0.55, HW * 1.15, 0, 0, -HW * 0.15]);
	if (arg.shots) shots.fija = png(LF.img);
	if (arg.shots) {
		const keep = cam.position.clone(), q = cam.quaternion.clone();
		const view = (p) => { cam.position.set(p[0], p[1], p[2]); cam.lookAt(p[3], p[4], p[5]); R.render(sc, cam); return png(grab()); };
		shots.cenital = view([0, Math.max(HL, HW * 1.8) * 1.05, 1, 0, 0, 0]);
		shots.general = view([0, HW * 1.1, HW * 2.1, 0, 0, -HW * 0.1]);
		const bm = (sim.features.bumpers || [])[0], sp = (sim.features.spools || [])[0], cn = (sim.features.cannons || [])[0];
		if (bm) shots.setas = view([bm.x + 9, 9, bm.z + 13, bm.x, 2.5, bm.z]);
		if (sp) shots.carretes = view([sp.x + 10, 8, sp.z + 12, sp.x, 2.5, sp.z]);
		shots.porteria = view([-HL + 26, 14, 34, -HL, 8, 0]);
		if (cn) shots.canon = view([cn.x + Math.sign(-cn.x) * 12, 9, cn.z - Math.sign(cn.z) * 12, cn.x, 3, cn.z]);
		shots.pared = view([HL * 0.3, 7, HW - 16, HL * 0.3 - 18, 3, HW]);
		shots.esquina = view([HL - 16, 13, -HW + 18, HL + 2.6, 6, -HW - 2.6]);
		shots.pared_lejos = view([HL * 0.3, 8, 10, HL * 0.3 - 20, 3, -HW]);
		const pad = (sim.pads || []).find((p) => p.global);
		if (pad) shots.placa = view([pad.x + 6, 8, pad.z + 9, pad.x, 0, pad.z]);
		if (arg.events) {
			shots.lava = view([-HL * 0.35 + 10, 12, HW * 0.35 + 14, -HL * 0.35, 0, HW * 0.35]);
			shots.cinta = view([HL * 0.22 + 14, 14, 18, HL * 0.22, 0, 0]);
			shots.trampolin = view([-HL * 0.15 + 8, 8, -HW * 0.3 + 10, -HL * 0.15, 0.5, -HW * 0.3]);
			shots.artefacto = view([HL * 0.1 + 9, 8, HW * 0.15 + 11, HL * 0.1, 4, HW * 0.15]);
			shots.muro = view([-HL + 40, 12, 30, -HL + 12, 8, 0]);
		}
		cam.position.copy(keep); cam.quaternion.copy(q);
	}
	const r = Math.round;
	return { size: sim.sizeName, HL, HW, lowEnd: v.fieldMesh.material.map.image.width <= 2048, tri: { cancha: r(tri.cancha), canchaTodo: r(tri.canchaTodo), entorno: r(tri.entorno) }, frame, luma: { field: r(lf), rest: r(lr), ratio: +(lf / lr).toFixed(2) }, fija: { field: r(LF.field), rest: r(LF.rest), ratio: +(LF.field / LF.rest).toFixed(2) }, shots };
}

(async () => {
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const ctxOpts = flags.has('--movil') ? Object.assign({}, devices['Pixel 7'], { viewport: { width: 844, height: 390 }, deviceScaleFactor: 1 }) : { viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 };
	const page = await (await browser.newContext(ctxOpts)).newPage();
	// LOW_END (01_core.js) mira el táctil y navigator.hardwareConcurrency ≤ 4: en escritorio se fijan 8 núcleos para medir el
	// modo completo aunque la máquina de pruebas tenga 4; con --movil se fijan 4 (modo ligero).
	await page.addInitScript((n) => Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => n }), flags.has('--movil') ? 4 : 8);
	const errors = [];
	page.on('console', (m) => { if (m.type() === 'error' || (m.type() === 'warning' && !/GL Driver|GPU stall/i.test(m.text()))) errors.push(m.type() + ': ' + m.text()); });
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForTimeout(1500);
	// Calentamiento: el primer partido tras cargar arranca con la cámara de presentación en vuelo; se descarta.
	await page.evaluate(() => { const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { stadium: 'Playa' }), true); });
	await page.waitForTimeout(3000);
	fs.mkdirSync(OUT, { recursive: true });
	const rows = [], tag = (flags.has('--movil') ? 'movil_' : '') + (flags.has('--eventos') ? 'eventos_' : '');
	for (const size of flags.has('--solo-u17') ? [] : SIZES) for (const st of LIST) {
		await page.evaluate(([st, size]) => { const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { stadium: st, fieldSize: size }), true); }, [st, size]);
		await page.waitForTimeout(flags.has('--eventos') ? 1500 : 3500);
		const res = await page.evaluate(`(${measure})({ shots: ${flags.has('--capturas')}, events: ${flags.has('--eventos')}, lowEnd: ${flags.has('--movil')} })`);
		if (flags.has('--capturas')) for (const [k, d] of Object.entries(res.shots)) if (!VIEWS || VIEWS.has(k)) fs.writeFileSync(path.join(OUT, `U12_cancha_${tag}${size}_${st}_${k}.png`), Buffer.from(d.split(',')[1], 'base64'));
		delete res.shots;
		rows.push(Object.assign({ stadium: st }, res));
		console.log(JSON.stringify(rows[rows.length - 1]));
	}
	if (flags.has('--salto')) {
		// Fuerza el salto de la primera pareja de setas y fotografía cada fase desde cerca (sale y llega).
		await page.evaluate(() => { const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { stadium: 'Playa', fieldSize: 'Gigante' }), true); });
		await page.waitForTimeout(2500);
		// Pide el salto hasta que el simulador encuentra sitio (solo salta con el balón en juego).
		for (let k = 0; k < 80; k++) {
			const ok = await page.evaluate(() => { const s = window.__tb.view.sim, L = s.live.find((q) => q.kind === 'seta'); window.__salto = L; if (!L.hop) L.nextHop = s.t; return !!L.hop; });
			if (ok) break;
			await page.waitForTimeout(150);
		}
		for (const [el, name, at] of [[0.6, 'aviso', 'to'], [1.5, 'deshilando', 'from'], [2.9, 'cosiendo', 'from']]) {
			for (let k = 0; k < 60; k++) { const ready = await page.evaluate((el) => { const s = window.__tb.view.sim, L = window.__salto; return !L.hop || s.t - L.hop.t0 >= el; }, el); if (ready) break; await page.waitForTimeout(50); }
			const shot = await page.evaluate(([at]) => {
				const G = window.__tb, v = G.view, R = v.renderer, cam = v.camera, L = window.__salto, o = L.a;
				const M = v.u12.marks.find((m) => m.g.visible), p = at === 'to' && M ? { x: M.g.position.x, z: M.g.position.z } : { x: o.x, z: o.z };
				const keep = cam.position.clone(), q = cam.quaternion.clone();
				cam.position.set(p.x + 8, 9, p.z + 12); cam.lookAt(p.x, 1.5, p.z); R.render(v.scene, cam);
				const gl = R.getContext(), W = gl.drawingBufferWidth, Hh = gl.drawingBufferHeight, px = new Uint8Array(W * Hh * 4); gl.readPixels(0, 0, W, Hh, gl.RGBA, gl.UNSIGNED_BYTE, px);
				const c = document.createElement('canvas'); c.width = W; c.height = Hh; const g = c.getContext('2d'), im = g.createImageData(W, Hh);
				for (let y = 0; y < Hh; y++) im.data.set(px.subarray((Hh - 1 - y) * W * 4, (Hh - y) * W * 4), y * W * 4);
				g.putImageData(im, 0, 0); const url = c.toDataURL('image/png'); cam.position.copy(keep); cam.quaternion.copy(q);
				return { url, phase: o.phase, alpha: o.alpha };
			}, [at]);
			console.log('salto', name, shot.phase, (shot.alpha || 0).toFixed(2));
			if (flags.has('--capturas')) fs.writeFileSync(path.join(OUT, `U12_cancha_${tag}salto_${name}.png`), Buffer.from(shot.url.split(',')[1], 'base64'));
		}
	}
	if (flags.has('--partido')) {
		await page.evaluate(() => { const G = window.__tb; G.prefs.fieldSize = 'Gigante'; G.prefs.stadium = 'Playa'; if (G.dbg.Profile.data.coach) G.dbg.Profile.data.coach.skipped = true; });
		await page.$eval('#play', (b) => b.click()); await page.waitForTimeout(800); // el botón late: clic directo
		if (await page.$('#ready')) await page.$eval('#ready', (b) => b.click()).catch(() => {});
		await page.waitForTimeout(6000);
		const st = await page.evaluate(() => { const v = window.__tb.view; return { size: v.sim.sizeName, stadium: v.sim.opts.stadium, watch: !!v.sim.opts.watch, t: +v.sim.t.toFixed(1) }; });
		console.log('partido real:', JSON.stringify(st));
		if (flags.has('--capturas')) await page.screenshot({ path: path.join(OUT, `U12_cancha_${tag}partido.png`) });
	}
	// [U-17] La cancha de las tres sedes al tamaño activo (encargo §3).
	const u17 = [], fallos = [];
	if (!flags.has('--sin-u17')) {
		const cfg = JSON.parse(fs.readFileSync(path.join(ROOT, 'preview/data.json'), 'utf8')).config;
		const start = (st, size) => page.evaluate(([st, size]) => { const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { watch: true, stadium: st, fieldSize: size }), false); G.sim.setReady(); return { HL: G.dbg.HL, HW: G.dbg.HW }; }, [st, size]);
		for (const size of SIZES) for (const st of LIST.filter((s) => U17.SEDES.includes(s))) {
			const d = await start(st, size);
			await page.waitForTimeout(1500);
			await page.evaluate(() => { window.__tb.paused = true; });
			const row = await page.evaluate(`(${U17.enPagina})(${JSON.stringify({ vistas: U17.vistas(d.HL, d.HW) })})`);
			row.movil = flags.has('--movil');
			const el = (cfg.Stadiums[st].elements || []).find((e) => e.period && (e.kind === 'Ola' || e.kind === 'Canon'));
			if (el) {
				row.peligro = {};
				row.peligro.aviso = await page.evaluate(`(${U17.enPaginaPeligro})(${JSON.stringify({ evento: 'hazardWarn', tras: el.warning * 0.6 })})`);
				row.peligro.disparo = await page.evaluate(`(${U17.enPaginaPeligro})(${JSON.stringify({ evento: 'hazard', tras: 0.3 })})`);
				// Movimiento reducido: otro partido, mismas comprobaciones con la señal quieta.
				await start(st, size); await page.waitForTimeout(400);
				row.peligro.avisoQuieto = await page.evaluate(`(${U17.enPaginaPeligro})(${JSON.stringify({ evento: 'hazardWarn', tras: el.warning * 0.6, quieto: true })})`);
				row.peligro.disparoQuieto = await page.evaluate(`(${U17.enPaginaPeligro})(${JSON.stringify({ evento: 'hazard', tras: 0.3, quieto: true })})`);
				await page.evaluate(() => { window.__tb.view.reduceMotion = !!window.__tb.dbg.Profile.data.settings.reduceMotion; });
			}
			row.fallos = U17.fallosDeFila(row, cfg);
			u17.push(row);
			console.log('U-17 ' + JSON.stringify(row));
			for (const f of row.fallos) fallos.push(`${st} ${size}: ${f}`);
		}
		for (const f of U17.fallosEntreCanchas(u17)) fallos.push(f);
		if (process.env.U17_JSON) fs.writeFileSync(process.env.U17_JSON, JSON.stringify({ filas: u17, fallos }, null, 1));
		console.log('U-17 · cancha al tamaño activo:', fallos.length ? `${fallos.length} fallos\n  ` + fallos.join('\n  ') : 'todo en su sitio');
	}
	console.log('errores de consola:', errors.length ? '\n' + errors.join('\n') : 'ninguno');
	await browser.close();
	if (errors.length || rows.some((r) => r.fija.ratio <= 1) || fallos.length) process.exitCode = 1;
})();
