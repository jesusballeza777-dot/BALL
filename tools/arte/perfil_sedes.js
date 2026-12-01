// [U-17] Perfil de las sedes en la vista previa (encargo §6): tiempo de fotograma en reposo, durante el aviso y durante
// el disparo, memoria de vídeo y triángulos, en un partido 4 contra 4, por sede y en las dos canchas.
//
// QUÉ ES Y QUÉ NO ES: un móvil EMULADO (ventana de 390 × 844, táctil, con el modo ligero que la vista previa activa en
// pantallas táctiles) dibujado por SwiftShader, es decir, por la CPU de esta máquina, sin tarjeta gráfica. NO es un
// dispositivo: los milisegundos sirven para comparar el antes con el después y una fase con otra en las mismas
// condiciones, no para decir a cuántos fotogramas irá en un teléfono.
//
// Cómo se mide: partido de espectador (los ocho son bots, cámara lateral, HUD puesto). El tiempo de fotograma es el
// intervalo entre dos requestAnimationFrame seguidos. La fase de cada fotograma sale de los eventos de la simulación
// (`hazardWarn` → aviso; `hazard` → disparo durante lo que tarda en asentarse; lo demás, reposo), igual en cualquier
// versión. Entre ciclo y ciclo la simulación se adelanta sin dibujar hasta poco antes del siguiente aviso.
// Uso:  node tools/arte/perfil_sedes.js [Amplio,Gigante] [Playa,Nieve,Tejado] [salida.json]
//   HTML=/ruta/otra.html  mide otra versión (la línea base);  CICLOS=4  avisos por sede;  THREE_JS=…  three.js sin red
const { chromium } = require('playwright');
const fs = require('fs');
const os = require('os');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');
const SIZES = (process.argv[2] || 'Amplio,Gigante').split(',');
const SEDES = (process.argv[3] || 'Playa,Nieve,Tejado').split(',');
const OUT = process.argv[4] || '';
const CICLOS = +(process.env.CICLOS || 4);
const MOVIL = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, userAgent: 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36' };

const pct = (a, p) => { if (!a.length) return null; const s = a.slice().sort((x, y) => x - y); return +s[Math.min(s.length - 1, Math.floor(p * s.length))].toFixed(1); };

(async () => {
	const HTML = fs.readFileSync(process.env.HTML || path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');
	const C = JSON.parse(fs.readFileSync(path.join(ROOT, 'preview/data.json'), 'utf8')).config, P = C.StadiumSkins.Presentation;
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const rows = [], errors = [];
	for (const size of SIZES) for (const sede of SEDES) {
		const ctx = await browser.newContext(MOVIL), page = await ctx.newPage();
		page.on('pageerror', (e) => errors.push(`${sede} ${size}: ${e.message}`));
		page.on('console', (m) => { if (m.type() === 'error' && !/GL Driver|GPU stall/.test(m.text())) errors.push(`${sede} ${size}: ${m.text()}`); });
		if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
		await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
		await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
		await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>' + HTML + '</body></html>' }));
		await page.goto('http://tb.local/', { waitUntil: 'load' });
		await page.waitForTimeout(1500);
		const el = (C.Stadiums[sede].elements || []).find((e) => e.period && (e.kind === 'Ola' || e.kind === 'Canon'));
		const settle = el ? (el.kind === 'Ola' ? P.Ola.settle : P.Fuelle.settle) : 0;
		// Partido de espectador y sonda de fotogramas (fase por eventos de la simulación).
		const env = await page.evaluate(([s, z, st]) => {
			const G = window.__tb;
			G.startSim(Object.assign({}, G.prefs, { watch: true, stadium: s, fieldSize: z }), false); G.sim.setReady();
			const sim = G.sim, v = G.view, M = (window.__perfil = { muestras: [], fase: 'reposo', hasta: 0, tris: [], calls: [] });
			sim.on((k, d) => { if (d && (d.kind === 'Ola' || d.kind === 'Canon')) { if (k === 'hazardWarn') { M.fase = 'aviso'; M.hasta = Infinity; } else if (k === 'hazard') { M.fase = 'disparo'; M.hasta = sim.t + st; } } });
			let last = 0;
			const loop = (t) => { if (G.sim !== sim) return; if (M.fase !== 'reposo' && sim.t > M.hasta) M.fase = 'reposo'; if (last && M.on) { M.muestras.push([t - last, M.fase]); M.tris.push(v.renderer.info.render.triangles); M.calls.push(v.renderer.info.render.calls); } last = t; requestAnimationFrame(loop); };
			requestAnimationFrame(loop);
			const gl = v.renderer.getContext();
			return { ligero: v.fieldMesh.material.map.image.width <= 2048, lienzo: [gl.drawingBufferWidth, gl.drawingBufferHeight], dpr: window.devicePixelRatio, pixelRatio: v.renderer.getPixelRatio(), tactil: 'ontouchstart' in window, jugadores: sim.players.length };
		}, [sede, size, settle]);
		await page.waitForTimeout(6000); // presentación y saque
		// Reposo: 5 s de juego normal.
		await page.evaluate(() => { window.__perfil.on = true; });
		await page.waitForTimeout(5000);
		if (el) for (let c = 0; c < CICLOS; c++) {
			// Adelanta sin dibujar hasta 1 s antes del siguiente aviso y deja correr el bucle hasta que el disparo se asienta.
			await page.evaluate(([period, warning]) => {
				const G = window.__tb, sim = G.sim, M = window.__perfil; M.on = false;
				const next = (Math.floor(sim.t / period) + 1) * period - warning - 1;
				let n = 0; while (sim.t < next && n++ < 60 * 40) sim.step(1 / 60);
				M.on = true; M.ciclo = (M.ciclo || 0) + 1;
			}, [el.period, el.warning]);
			const t0 = Date.now();
			for (;;) { await page.waitForTimeout(500); const st = await page.evaluate(() => ({ fase: window.__perfil.fase, n: window.__perfil.muestras.length })); if ((st.fase === 'reposo' && Date.now() - t0 > (el.warning + 2.5) * 1000) || Date.now() - t0 > 60000) break; }
		}
		const res = await page.evaluate(() => { const G = window.__tb, v = G.view, M = window.__perfil; M.on = false; return { muestras: M.muestras, tris: M.tris, calls: M.calls, mem: Object.assign({}, v.renderer.info.memory), programas: v.renderer.info.programs.length, piel: v.estStats ? { tris: v.estStats.tris, mallas: v.estStats.meshes, capas: v.estStats.capas || null } : null, t: G.sim.t }; });
		const by = (f) => res.muestras.filter((m) => m[1] === f).map((m) => m[0]), med = (a) => (a.length ? Math.round(a.slice().sort((x, y) => x - y)[Math.floor(a.length / 2)]) : null);
		const row = { sede, cancha: size, entorno: env, fotogramas: res.muestras.length };
		for (const f of ['reposo', 'aviso', 'disparo']) { const a = by(f); row[f] = { n: a.length, p50: pct(a, 0.5), p95: pct(a, 0.95) }; }
		row.triangulosPorFotograma = med(res.tris); row.llamadas = med(res.calls); row.memoria = res.mem; row.programas = res.programas; row.piel = res.piel;
		rows.push(row);
		console.log(JSON.stringify(row));
		await ctx.close();
	}
	await browser.close();
	const meta = { herramienta: 'tools/arte/perfil_sedes.js', que: 'móvil EMULADO 390 × 844 (táctil, modo ligero) dibujado con SwiftShader en CPU; no es un dispositivo', maquina: `${os.cpus().length} núcleos · ${os.cpus()[0] ? os.cpus()[0].model : '?'} · ${os.platform()} ${os.arch()}`, ciclosPorSede: CICLOS, html: process.env.HTML ? 'otra versión (HTML=…)' : 'preview/trapoball_preview.html' };
	if (OUT) fs.writeFileSync(OUT, JSON.stringify({ meta, filas: rows }, null, 1) + '\n');
	console.log(JSON.stringify(meta));
	if (errors.length) { console.log('ERRORES DE CONSOLA:\n' + errors.slice(0, 8).join('\n')); process.exit(1); }
})();
