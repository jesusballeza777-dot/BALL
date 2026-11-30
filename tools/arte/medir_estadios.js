// [P24 · C2] Mide las pieles de estadio de la vista previa: triángulos, luminancia del campo frente al resto y capturas.
// Uso:  node tools/arte/medir_estadios.js [Playa,Nieve,…]
//   THREE_JS=/ruta/three.min.js  sirve three.js r128 sin red (si no, se descarga de cdnjs).
//   SALIDA=/ruta/carpeta         carpeta de las capturas (por defecto docs/personajes/informes/img).
// Requiere Playwright con Chromium. Antes: python3 scripts/build_preview.py
// Luminancia = luma Rec. 709 (0–255) de los píxeles del fotograma; el campo se separa con una pasada de máscara (campo en
// blanco y todo lo opaco en negro, para respetar lo que lo tapa). Triángulos: suma de geometrías (cada copia de una
// InstancedMesh cuenta) y renderer.info del fotograma (incluye la pasada de sombras).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');
const OUT = process.env.SALIDA || path.join(ROOT, 'docs/personajes/informes/img');
const LIST = (process.argv[2] || 'Playa,Nieve,Tejado,Luna,Volcan,Disco,Marino,Selva').split(',');
const SAMPLES = 6, SAMPLE_GAP = 700; // muestras de luminancia por estadio y separación (ms)
const HTML = fs.readFileSync(path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');

// Cámaras de detalle por estadio: [x, y, z, mirar x, y, z] (en función de HL y HW).
const DETAIL = (HL, HW) => ({
	Playa: [[-HL + 10, 26, -HW + 8, -HL - 21, 8, -HW - 17], [-30, 22, -HW + 14, -30, 4, -HW - 12]],
	Nieve: [[-HL + 2, 22, -HW + 10, -HL - 21, 8, -HW - 17]],
	Tejado: [[HL - 12, 22, HW - 22, HL + 23, 5, HW + 7.4], [-HL + 12, 22, -HW + 22, -HL - 23, 5, -HW - 7.4], [HL + 6, 30, HW - 10, HL + 30, 24, HW + 26]],
	Luna: [[-HL + 8, 22, -HW + 8, -HL - 21, 6, -HW - 17]],
	Volcan: [[-HL + 8, 22, -HW + 8, -HL - 21, 3, -HW - 17]],
	Disco: [[-HL + 8, 22, -HW + 8, -HL - 21, 7, -HW - 17]],
	Marino: [[-HL + 8, 22, -HW + 8, -HL - 30, 1, -HW - 20]],
	Selva: [[-HL + 8, 22, -HW + 8, -HL - 15, 6, -HW - 10]],
});

function measure(arg) {
	const G = window.__tb, v = G.view, R = v.renderer, sc = v.scene, cam = v.camera, gl = R.getContext();
	const HL = G.dbg.HL, HW = G.dbg.HW, size = new THREE.Vector2();
	R.getDrawingBufferSize(size);
	const W = size.x, H = size.y;
	const grab = () => { const px = new Uint8Array(W * H * 4); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px); return px; };
	const png = (px) => { const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d'), im = g.createImageData(W, H); for (let y = 0; y < H; y++) im.data.set(px.subarray((H - 1 - y) * W * 4, (H - y) * W * 4), y * W * 4); g.putImageData(im, 0, 0); return c.toDataURL('image/png'); };
	// Triángulos por grupos: piel C2, público, jugadores y resto del entorno.
	const crowd = new Set(v.crowd ? [v.crowd.body, v.crowd.head, v.crowd.arms, v.crowd.flags] : []), actors = new Set(), skin = new Set();
	for (const m of v.models.values()) m.root.traverse((o) => actors.add(o));
	if (v.don) v.don.traverse((o) => actors.add(o));
	if (v.ballMesh) actors.add(v.ballMesh);
	if (v.estGroup) v.estGroup.traverse((o) => skin.add(o));
	const tri = { skin: 0, crowd: 0, actors: 0, env: 0 };
	sc.traverse((o) => { if (!o.isMesh) return; const g = o.geometry, t = ((g.index ? g.index.count : g.attributes.position.count) / 3) * (o.isInstancedMesh ? o.count : 1); tri[skin.has(o) ? 'skin' : crowd.has(o) ? 'crowd' : actors.has(o) ? 'actors' : 'env'] += t; });
	// Fotograma de juego, con y sin la piel.
	R.render(sc, cam); const frameWith = R.info.render.triangles, img = grab(), shots = { juego: png(img) };
	if (v.estGroup) v.estGroup.visible = false;
	R.render(sc, cam); const frameWithout = R.info.render.triangles;
	if (v.estGroup) v.estGroup.visible = true;
	// Máscara del campo (un material negro por tipo de objeto: three r128 compila distinto con instanceColor).
	const saved = [], blacks = {}, white = new THREE.MeshBasicMaterial({ color: '#fff', fog: false });
	const blackOf = (o) => { const k = (o.isInstancedMesh ? 'i' : 'm') + (o.instanceColor ? 'c' : '') + (o.isSkinnedMesh ? 's' : ''); return blacks[k] || (blacks[k] = new THREE.MeshBasicMaterial({ color: '#000', fog: false })); };
	const bg = sc.background, fog = sc.fog;
	sc.background = new THREE.Color('#000'); sc.fog = null;
	sc.traverse((o) => { if (!o.material) return; saved.push([o, o.material, o.visible]); const m = Array.isArray(o.material) ? o.material[0] : o.material; if (o === v.fieldMesh) o.material = white; else if (!o.isMesh || (m.transparent && m.opacity < 0.5) || m.blending === THREE.AdditiveBlending) o.visible = false; else o.material = blackOf(o); });
	R.render(sc, cam); const mask = grab();
	for (const [o, m, vis] of saved) { o.material = m; o.visible = vis; }
	sc.background = bg; sc.fog = fog;
	let fs = 0, fn = 0, rs = 0, rn = 0; const rest = [];
	for (let i = 0; i < img.length; i += 4) { const y = 0.2126 * img[i] + 0.7152 * img[i + 1] + 0.0722 * img[i + 2]; if (mask[i] > 127) { fs += y; fn++; } else { rs += y; rn++; rest.push(y); } }
	const field = fs / Math.max(1, fn), restMean = rs / Math.max(1, rn);
	if (arg.lumaOnly) return { field, rest: restMean };
	// Vistas generales y de detalle.
	const keep = cam.position.clone(), q = cam.quaternion.clone();
	const view = (p) => { cam.position.set(p[0], p[1], p[2]); cam.lookAt(p[3], p[4], p[5]); R.render(sc, cam); return png(grab()); };
	shots.general = view([0, 150, 245, 0, 0, -20]);
	shots.diagonal = view([-300, 110, 170, 0, 0, 0]);
	(arg.detail(HL, HW)[v.sim.opts.stadium] || []).forEach((p, i) => { shots['detalle' + (i + 1)] = view(p); });
	cam.position.copy(keep); cam.quaternion.copy(q);
	const r = Math.round;
	return { stats: v.estStats, tri: { skin: r(tri.skin), crowd: r(tri.crowd), actors: r(tri.actors), env: r(tri.env), envWithSkin: r(tri.env + tri.skin) }, frame: { without: frameWithout, with: frameWith }, luma: { field: r(field), rest: r(restMean), scene: r((fs + rs) / (fn + rn)), ratio: +(field / restMean).toFixed(2), restBrighter: +(rest.filter((y) => y > field).length / Math.max(1, rest.length)).toFixed(3), fieldShare: +(fn / (fn + rn)).toFixed(3) }, shots };
}

(async () => {
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 })).newPage();
	const errors = [];
	page.on('console', (m) => { if (m.type() === 'error' || (m.type() === 'warning' && !/GL Driver|GPU stall/i.test(m.text()))) errors.push(m.type() + ': ' + m.text()); });
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForTimeout(1500);
	fs.mkdirSync(OUT, { recursive: true });
	const rows = [];
	for (const st of LIST) {
		await page.evaluate((st) => { const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { stadium: st }), true); }, st); // partido de fondo (cámara lateral)
		await page.waitForTimeout(3500);
		const res = await page.evaluate(`(${measure})({ detail: ${DETAIL} })`); // las funciones viajan como texto
		// Más muestras de luminancia (el campo de la Discoteca cambia de color con el tiempo).
		const smp = [{ field: res.luma.field, rest: res.luma.rest }];
		for (let k = 1; k < SAMPLES; k++) { await page.waitForTimeout(SAMPLE_GAP); smp.push(await page.evaluate(`(${measure})({ lumaOnly: true, detail: ${DETAIL} })`)); }
		const ratios = smp.map((x) => x.field / x.rest);
		res.luma.samples = { n: smp.length, fieldMin: Math.round(Math.min(...smp.map((x) => x.field))), fieldMax: Math.round(Math.max(...smp.map((x) => x.field))), ratioMin: +Math.min(...ratios).toFixed(2), ratioMean: +(ratios.reduce((a, b) => a + b, 0) / ratios.length).toFixed(2) };
		for (const [k, d] of Object.entries(res.shots)) fs.writeFileSync(path.join(OUT, `C2_${st}_${k}.png`), Buffer.from(d.split(',')[1], 'base64'));
		delete res.shots;
		rows.push(Object.assign({ stadium: st }, res));
		console.log(JSON.stringify(rows[rows.length - 1]));
	}
	console.log('errores de consola:', errors.length ? '\n' + errors.join('\n') : 'ninguno');
	await browser.close();
	if (errors.length || rows.some((r) => !r.stats || r.stats.invaders.length || r.tri.skin > 45000 || r.luma.samples.ratioMin <= 1)) process.exitCode = 1;
})();
