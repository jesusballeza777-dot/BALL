// [U-17] Capturas pareadas de las tres sedes (Playa, Nieve, Tejado) en el motor de la vista previa (three.js r128),
// siempre con las MISMAS cámaras para comparar antes y después y contra el concepto y el render del modelo
// (docs/arte/estadios/). Cada captura lleva rotulado el motor, la revisión y la cancha.
// Uso:  node tools/arte/capturar_sedes.js <etiqueta> [Amplio|Gigante] [sedes] [carpeta]
//   HTML=/ruta/trapoball_preview.html   página a capturar (por defecto, la del árbol de trabajo)
//   REV=abc1234                          revisión que se rotula (por defecto, git rev-parse --short HEAD)
//   THREE_JS=/ruta/three.min.js          three.js r128 sin red
//   SEMILLA=7                            fija el azar de la página (mismos personajes y mismas jugadas en cada ejecución):
//                                        para comparar triángulos por cámara entre dos versiones sin el ruido del sorteo
//   NUCLEOS=8                            núcleos que ve la página (por defecto, los de la máquina). Con 4 o menos la vista
//                                        previa entra en modo ligero (LOW_END): sin telón lejano y con menos público.
// Requiere Playwright con Chromium (NODE_PATH=$(npm root -g)).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..', '..');
const TAG = process.argv[2] || 'actual';
const SIZE = process.argv[3] || 'Amplio';
const SEDES = (process.argv[4] || 'Playa,Nieve,Tejado').split(',');
const OUT = process.argv[5] || path.join(ROOT, 'docs/estadios/img');

// Cámaras fijas: [posición], [mira a], en función del medio largo (HL) y medio ancho (HW) de la cancha activa.
const VISTAS = {
	general: (HL, HW) => [[-HL * 1.05, HL * 0.5, HW * 1.75], [HL * 0.12, 0, -HW * 0.1]], // tres cuartos elevada, como el concepto
	lateral: (HL, HW) => [[0, HW * 0.75, HW * 2.1], [0, 0, 0]], // cámara de retransmisión desde la banda
	porteria: (HL) => [[-HL + 62, 12, 10], [-HL, 9, 0]], // boca de gol a media altura
	jugador: (HL, HW) => [[-HL + 46, 6, -HW + 40], [-HL - 4, 7, -HW - 4]], // altura de Blandito, hacia la esquina (pieza firma)
	grada: (HL, HW) => [[HL * 0.25, 30, -HW - 34], [-HL * 0.2, 2, HW * 0.4]], // desde la grada de la banda
};

async function main() {
	const HTML = fs.readFileSync(process.env.HTML || path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');
	const REV = process.env.REV || execSync('git rev-parse --short HEAD', { cwd: ROOT }).toString().trim();
	fs.mkdirSync(OUT, { recursive: true });
	const ficha = { herramienta: 'tools/arte/capturar_sedes.js', etiqueta: TAG, revision: REV, motor: 'three.js r128 (vista previa)', cancha: SIZE, semilla: +(process.env.SEMILLA || 0) || null, sedes: {} };
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const errors = [];
	for (const sede of SEDES) {
		const ctx = await browser.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 });
		const page = await ctx.newPage();
		if (process.env.NUCLEOS) await page.addInitScript((n) => Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => n }), +process.env.NUCLEOS);
		page.on('pageerror', (e) => errors.push(`${sede}: ${e.message}`));
		page.on('console', (m) => { if (m.type() === 'error' && !/GL Driver|GPU stall/.test(m.text())) errors.push(`${sede}: ${m.text()}`); });
		if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
		await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
		await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
		await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"></head><body>' + HTML + '</body></html>' }));
		await page.goto('http://tb.local/', { waitUntil: 'load' });
		await page.waitForTimeout(1200);
		// Partido de fondo (bots) en la sede y la cancha pedidas; se congela en la formación del saque.
		const dims = await page.evaluate(([s, z, seed]) => {
			const G = window.__tb;
			if (seed) { let a = seed >>> 0; Math.random = () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
			Object.assign(G.prefs, { stadium: s, fieldSize: z });
			G.startSim(Object.assign({}, G.prefs, { watch: true, stadium: s, fieldSize: z }), true);
			return { HL: G.dbg.HL, HW: G.dbg.HW };
		}, [sede, SIZE, +(process.env.SEMILLA || 0)]);
		await page.waitForTimeout(900);
		const info = await page.evaluate(() => {
			const G = window.__tb, v = G.view;
			G.paused = true;
			for (const el of document.body.querySelectorAll('#app > *:not(canvas), #menu, #hud, #overlay')) if (el.tagName !== 'CANVAS') el.style.visibility = 'hidden';
			const cv = document.querySelector('canvas'); if (cv) cv.style.visibility = 'visible';
			v.updateCamera = () => {};
			return { HL: G.dbg.HL, HW: G.dbg.HW, tris: v.renderer.info.render.triangles, calls: v.renderer.info.render.calls, est: v.estStats || null, ligero: v.fieldMesh.material.map.image.width <= 2048 };
		});
		const HL = info.HL || dims.HL, HW = info.HW || dims.HW;
		// Triángulos y llamadas de dibujo de cada cámara fija (con la pasada de sombras). El dato «triangulos_fotograma» de
		// arriba es el del último fotograma del bucle, con la cámara de presentación todavía en vuelo: cambia de una
		// ejecución a otra; estos no.
		const porVista = {};
		for (const [name, fn] of Object.entries(VISTAS)) {
			const [pos, look] = fn(HL, HW);
			porVista[name] = await page.evaluate(([p, l, text]) => {
				const v = window.__tb.view, c = v.camera;
				c.fov = 50; c.updateProjectionMatrix();
				c.position.set(p[0], p[1], p[2]); c.lookAt(l[0], l[1], l[2]);
				v.renderer.render(v.scene, c);
				let tag = document.getElementById('__rotulo');
				if (!tag) { tag = document.createElement('div'); tag.id = '__rotulo'; tag.style.cssText = 'position:fixed;left:10px;bottom:8px;z-index:99999;font:600 13px sans-serif;color:#fff;background:rgba(20,26,34,.72);padding:4px 9px;border-radius:6px;visibility:visible'; document.body.appendChild(tag); }
				tag.textContent = text;
				return { triangulos: v.renderer.info.render.triangles, llamadas: v.renderer.info.render.calls };
			}, [pos, look, `${sede} · ${name} · motor three.js r128 (vista previa) · rev ${REV} · cancha ${SIZE} ${2 * HL} × ${2 * HW} · ${TAG}${process.env.NUCLEOS ? (info.ligero ? ' · modo ligero' : ' · calidad completa') : ''}`]);
			await page.waitForTimeout(250);
			await page.screenshot({ path: path.join(OUT, `${sede}_${name}_${TAG}.jpg`), type: 'jpeg', quality: 84 });
		}
		Object.assign(ficha, { largo: 2 * HL, ancho: 2 * HW, modo: info.ligero ? 'modo ligero' : 'calidad completa' });
		ficha.sedes[sede] = { por_vista: porVista, piel: info.est };
		console.log(JSON.stringify({ sede, cancha: SIZE, largo: 2 * HL, ancho: 2 * HW, triangulos_fotograma: info.tris, llamadas: info.calls, modo_ligero: info.ligero, por_vista: porVista, piel: info.est }));
		await ctx.close();
	}
	await browser.close();
	// Ficha de la tanda (revisión, cancha, modo y triángulos por cámara): la usan comparar_sedes.js y el informe.
	if (SEDES.length === 3) fs.writeFileSync(path.join(OUT, `capturas_${TAG}.json`), JSON.stringify(ficha, null, 1) + '\n');
	if (errors.length) { console.log('ERRORES DE CONSOLA:\n' + errors.slice(0, 8).join('\n')); process.exit(1); }
}
// Las mismas cámaras sirven a medir_u17.js (visibilidad desde los dos lados y parpadeo) y a comparar_sedes.js.
module.exports = { VISTAS };
if (require.main === module) main();
