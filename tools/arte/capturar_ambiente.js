// [U-17] Capturas del ambiente sincronizado de las sedes (encargo §5 y §6): reposo, aviso y disparo de la ola de Playa y de
// los fuelles del Tejado, con movimiento y con «Reducir movimiento», más el hielo de Nieve. La simulación se avanza paso a
// paso hasta el evento (sin esperar con el reloj de pared), así que cada captura cae en el mismo instante en cada ejecución.
// Uso:  node tools/arte/capturar_ambiente.js [Amplio|Gigante] [carpeta]
//   REV=abc1234   revisión que se rotula (por defecto, git rev-parse --short HEAD)
//   THREE_JS=…    three.js r128 sin red;  NUCLEOS=8  calidad completa (con 4 núcleos o menos, modo ligero)
// Guarda <Sede>_<fase>[_quieto]_<vista>[_gigante].jpg y escribe por la salida la pose de cada captura; además, en reposo,
// <Sede>_detalle_{firma,grada,porteria_oeste,porteria_este}[_gigante].jpg (pieza firma, grada y las dos porterías).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..', '..');
const SIZE = process.argv[2] || 'Amplio';
const OUT = process.argv[3] || path.join(ROOT, 'docs/estadios/img');

// Cámaras [posición], [mira a] en función de HL y HW, y de dónde están los fuelles (c = primer cañón del mapa).
const VISTAS = {
	Playa: {
		banda: (HL, HW) => [[HL * 0.42, 34, HW * 0.2], [HL * 0.1, 0, -HW * 0.95]], // las dos señales de la banda norte: franja y cresta
		dos_bandas: (HL, HW) => [[-HL * 1.12, HW * 0.62, 0], [0, 0, 0]], // desde el fondo oeste: las DOS bandas a la vez
		cresta: (HL, HW) => [[HL * 0.3 + 20, 9.5, -HW + 22], [HL * 0.3, 6.4, -HW - 2.6]], // de cerca: el cordón sobre la pared
	},
	Tejado: {
		fuelle: (HL, HW, c) => [[c.origin.x + c.dir.x * 22 - c.dir.z * 12, 9, c.origin.z + c.dir.z * 22 + c.dir.x * 12], [c.origin.x + c.dir.x * 2, 3, c.origin.z + c.dir.z * 2]], // de cerca: zócalo, pliegues y boquilla
		chorros: (HL, HW) => [[0, HW * 1.05, HW * 1.5], [0, 0, -HW * 0.05]], // los dos chorros y las dos dianas
	},
	Nieve: {
		hielo: () => [[26, 24, 34], [0, 0, 2]], // disco de hielo, aro y círculo de saque
	},
};
// Fases: evento que se espera y segundos después (fracción del aviso o del asentamiento).
const fases = (el, P, nodo) => [
	['reposo', null, 0],
	['aviso', 'hazardWarn', el.warning * 0.7],
	['disparo', 'hazard', nodo === 'Ola' ? P.Ola.rise : P.Fuelle.expandTime],
];

(async () => {
	const HTML = fs.readFileSync(process.env.HTML || path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');
	const REV = process.env.REV || execSync('git rev-parse --short HEAD', { cwd: ROOT }).toString().trim();
	const C = JSON.parse(fs.readFileSync(path.join(ROOT, 'preview/data.json'), 'utf8')).config, P = C.StadiumSkins.Presentation;
	fs.mkdirSync(OUT, { recursive: true });
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 })).newPage();
	if (process.env.NUCLEOS) await page.addInitScript((n) => Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => n }), +process.env.NUCLEOS);
	const errors = [];
	page.on('pageerror', (e) => errors.push(e.message));
	page.on('console', (m) => { if (m.type() === 'error' && !/GL Driver|GPU stall/.test(m.text())) errors.push(m.text()); });
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForTimeout(1200);
	const suf = SIZE === 'Amplio' ? '' : '_' + SIZE.toLowerCase();
	const start = (sede, quieto) => page.evaluate(([s, z, q]) => {
		const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { watch: true, stadium: s, fieldSize: z }), true); G.paused = true; G.view.reduceMotion = q;
		for (const el of document.body.querySelectorAll('#app > *:not(canvas), #menu, #hud, #overlay')) if (el.tagName !== 'CANVAS') el.style.visibility = 'hidden';
		G.view.updateCamera = () => {};
		const c = (G.dbg.C.Stadiums[s].elements || []).find((e) => e.kind === 'Canon');
		return { HL: G.dbg.HL, HW: G.dbg.HW, canon: c ? (() => { const k = c.cannons[0], F = G.dbg.C.Field, sx = (2 * G.dbg.HL) / F.Length, sz = (2 * G.dbg.HW) / F.Width, o = { x: (k.origin[0] - F.Length / 2) * sx, z: (k.origin[1] - F.Width / 2) * sz }, t = { x: (k.target[0] - F.Length / 2) * sx, z: (k.target[1] - F.Width / 2) * sz }, l = Math.hypot(t.x - o.x, t.z - o.z); return { origin: o, dir: { x: (t.x - o.x) / l, z: (t.z - o.z) / l } }; })() : null };
	}, [sede, SIZE, quieto]);
	const avanza = (evento, tras) => page.evaluate(([ev, tr]) => {
		const G = window.__tb, v = G.view, sim = v.sim;
		let hit = !ev; if (ev) sim.on((k, d) => { if (k === ev && (d.kind === 'Ola' || d.kind === 'Canon')) hit = true; });
		for (let i = 0; i < 60 * 120 && !hit; i++) { sim.step(1 / 60); v.updateSedes(); }
		for (let i = 0; i < Math.round(tr * 60); i++) { sim.step(1 / 60); v.updateSedes(); }
		if (!ev) for (let i = 0; i < 30; i++) sim.step(1 / 60);
		v.frame(1 / 60, G.inputState());
		return { ok: hit, t: +sim.t.toFixed(2), estado: v.sedes ? Object.assign({}, v.sedes.estado) : null, pose: v.sedes ? Object.assign({}, v.sedes.pose) : null };
	}, [evento, tras]);
	const disparo = (name, pos, look, text) => page.evaluate(([p, l, t]) => {
		const v = window.__tb.view, c = v.camera;
		c.fov = 50; c.updateProjectionMatrix(); c.position.set(p[0], p[1], p[2]); c.lookAt(l[0], l[1], l[2]); v.renderer.render(v.scene, c);
		let tag = document.getElementById('__rotulo');
		if (!tag) { tag = document.createElement('div'); tag.id = '__rotulo'; tag.style.cssText = 'position:fixed;left:10px;bottom:8px;z-index:99999;font:600 13px sans-serif;color:#fff;background:rgba(20,26,34,.72);padding:4px 9px;border-radius:6px;visibility:visible'; document.body.appendChild(tag); }
		tag.textContent = t;
	}, [pos, look, text]).then(() => page.waitForTimeout(200)).then(() => page.screenshot({ path: path.join(OUT, name), type: 'jpeg', quality: 86 }));

	for (const sede of ['Playa', 'Tejado']) {
		const el = C.Stadiums[sede].elements.find((e) => e.kind === 'Ola' || e.kind === 'Canon'), nodo = el.kind === 'Ola' ? 'Ola' : 'Fuelle';
		for (const quieto of [false, true]) {
			const d = await start(sede, quieto);
			for (const [fase, evento, tras] of fases(el, P, nodo)) {
				if (quieto && fase === 'reposo') continue;
				const st = await avanza(evento, tras), pose = st.pose && st.pose[nodo];
				for (const [vista, fn] of Object.entries(VISTAS[sede])) {
					const [pos, look] = fn(d.HL, d.HW, d.canon);
					const txt = `${sede} · ${fase}${quieto ? ' · movimiento reducido' : ''} · ${vista} · t = ${st.t} s${pose ? (nodo === 'Ola' ? ` · cresta ${pose[0].toFixed(2)} studs, franja ${Math.round(pose[1] * 100)} %` : ` · fuelle ${Math.round(pose[0] * 100)} %, boquilla ${Math.round(pose[1] * 100)} %`) : ''} · three.js r128 (vista previa) · rev ${REV} · ${SIZE} ${2 * d.HL} × ${2 * d.HW}`;
					await disparo(`${sede}_${fase}${quieto ? '_quieto' : ''}_${vista}${suf}.jpg`, pos, look, txt);
				}
				console.log(JSON.stringify({ sede, cancha: SIZE, fase, quieto, t: st.t, estado: st.estado, pose }));
			}
		}
	}
	const d = await start('Nieve', false); await avanza(null, 0);
	for (const [vista, fn] of Object.entries(VISTAS.Nieve)) { const [pos, look] = fn(d.HL, d.HW); await disparo(`Nieve_${vista}${suf}.jpg`, pos, look, `Nieve · ${vista} · hielo fijo de radio 18, aro denim y círculo de saque (radio 14) encima · three.js r128 (vista previa) · rev ${REV} · ${SIZE} ${2 * d.HL} × ${2 * d.HW}`); }
	// [U-17 · auditoría] Detalle de cada sede en reposo para las láminas: la pieza firma de cerca (las cámaras fijas de
	// capturar_sedes.js la dejan detrás de un cañón del juego), la grada vista desde el campo y las DOS porterías.
	const FIRMA = { Playa: 'FlotadorTorre', Nieve: 'MunecoNieve', Tejado: 'Antena' };
	for (const sede of ['Playa', 'Nieve', 'Tejado']) {
		const dd = await start(sede, false); await avanza(null, 0);
		const F = C.Field, sx = (2 * dd.HL) / F.Length, sz = (2 * dd.HW) / F.Width;
		const st = C.Stadiums[sede].structures.find((q) => q.kind === FIRMA[sede]), o = { x: (st.at[0] - F.Length / 2) * sx, z: (st.at[1] - F.Width / 2) * sz };
		const lx = -Math.sign(o.x), lz = -Math.sign(o.z), fy = sede === 'Tejado' ? 9 : 4;
		const vistas = {
			firma: [[o.x + lx * 14, 6, o.z + lz * 9], [o.x, fy, o.z]],
			grada: [[dd.HL * 0.18, 6, -(dd.HW - 16)], [dd.HL * 0.18 + 6, 15, -(dd.HW + 22)]],
			porteria_oeste: [[-dd.HL + 70, 12, 10], [-dd.HL, 9, 0]],
			porteria_este: [[dd.HL - 70, 12, -10], [dd.HL, 9, 0]],
		};
		for (const [vista, [pos, look]] of Object.entries(vistas)) await disparo(`${sede}_detalle_${vista}${suf}.jpg`, pos, look, `${sede} · ${vista.replace('_', ' ')} · reposo · three.js r128 (vista previa) · rev ${REV} · ${SIZE} ${2 * dd.HL} × ${2 * dd.HW}`);
	}
	await browser.close();
	if (errors.length) { console.log('ERRORES DE CONSOLA:\n' + errors.slice(0, 8).join('\n')); process.exit(1); }
})();
