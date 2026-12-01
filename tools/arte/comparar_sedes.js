// [U-17] Lámina comparativa de cada sede a TRES columnas (encargo §1 y §6): concepto original | render del modelo
// entregado (escena Blender del documento) | captura real del motor (vista previa, three.js r128). Las dos primeras
// salen de docs/arte/estadios/ (láminas del documento) y la tercera de docs/estadios/img/ (capturar_sedes.js, con las
// cámaras fijas: lleva rotulados motor, revisión y cancha). No retoca nada: solo coloca las imágenes y las rotula.
// Uso:  node tools/arte/comparar_sedes.js [etiqueta] [sedes]
//   etiqueta = la de las capturas del motor (por defecto «despues_alta»; si no existe, «despues»)
// Guarda docs/estadios/img/<Sede>_comparativa.jpg. Requiere Playwright con Chromium.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');
const DOC = path.join(ROOT, 'docs/arte/estadios'), IMG = path.join(ROOT, 'docs/estadios/img');
const SEDES = (process.argv[3] || 'Playa,Nieve,Tejado').split(',');
const TITULO = { Playa: 'S-01 PLAYA · El club de las mareas', Nieve: 'S-02 NIEVE · El valle de los edredones', Tejado: 'S-03 TEJADO · La azotea del sastre' };
// Filas: [qué se compara, lámina del concepto (o null), lámina del modelo, vista del motor]. La pieza firma y la grada se
// comparan con las capturas de detalle de capturar_ambiente.js (en reposo, de cerca): en las cámaras fijas la pieza firma
// quedaba detrás de un cañón del juego y la «grada» enseñaba sobre todo el campo (auditoría U-17).
const FILAS = [
	['Conjunto', 'concepto', 'render_modelo', 'general'],
	['Pieza firma, a altura de jugador', null, 'firma', 'jugador'],
	['Boca de gol', null, 'porteria', 'porteria'],
	['Gradas', null, 'tribuna', 'grada'],
];
const PROPIA = { jugador: (sede) => `${sede}_detalle_firma.jpg`, grada: (sede) => `${sede}_detalle_grada.jpg` };
const data = (file) => 'data:image/jpeg;base64,' + fs.readFileSync(file).toString('base64');

(async () => {
	const browser = await chromium.launch();
	const page = await (await browser.newContext({ viewport: { width: 1920, height: 1200 }, deviceScaleFactor: 1 })).newPage();
	for (const sede of SEDES) {
		let tag = process.argv[2] || 'despues_alta';
		if (!fs.existsSync(path.join(IMG, `${sede}_general_${tag}.jpg`))) tag = 'despues';
		const fichaPath = path.join(IMG, `capturas_${tag}.json`), ficha = fs.existsSync(fichaPath) ? JSON.parse(fs.readFileSync(fichaPath, 'utf8')) : null;
		const motor = ficha ? `three.js r128 · rev ${ficha.revision} · cancha ${ficha.cancha} ${ficha.largo} × ${ficha.ancho} · ${ficha.modo}` : 'three.js r128 · ver el rótulo de la imagen';
		const cell = (file, cap) => (file && fs.existsSync(file) ? `<figure><img src="${data(file)}"><figcaption>${cap}</figcaption></figure>` : `<figure class="vacio"><div>El concepto no tiene esta vista</div><figcaption>${cap}</figcaption></figure>`);
		const rows = FILAS.map(([que, concepto, modelo, vista]) => `<h2>${que}</h2><div class="fila">
			${cell(concepto && path.join(DOC, `${sede}_${concepto}.jpg`), 'Concepto original (documento de estadios)')}
			${cell(path.join(DOC, `${sede}_${modelo}.jpg`), `Render del modelo entregado · lámina «${modelo}» (escena Blender; no es el motor)`)}
			${PROPIA[vista] && fs.existsSync(path.join(IMG, PROPIA[vista](sede))) ? cell(path.join(IMG, PROPIA[vista](sede)), `Captura real del motor · vista previa · detalle en reposo, de cerca (capturar_ambiente.js) · ${motor.replace(/ · (modo ligero|calidad completa)$/, '')}`) : cell(path.join(IMG, `${sede}_${vista}_${tag}.jpg`), `Captura real del motor · vista previa · cámara fija «${vista}» · ${motor}`)}
		</div>`).join('');
		await page.setContent(`<!doctype html><html><head><meta charset="utf-8"><style>
			body { margin: 0; background: #1c2027; color: #f3ead8; font: 15px/1.35 system-ui, sans-serif; padding: 18px 22px 22px; width: 1876px; }
			h1 { font-size: 24px; margin: 0 0 2px; } p { margin: 0 0 6px; color: #b9c0cc; font-size: 13px; }
			h2 { font-size: 14px; margin: 14px 0 6px; color: #eac479; text-transform: uppercase; letter-spacing: .06em; }
			.fila { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 12px; }
			figure { margin: 0; background: #262b34; border-radius: 8px; overflow: hidden; display: flex; flex-direction: column; }
			img, .vacio div { width: 100%; height: 344px; object-fit: cover; display: block; }
			.vacio div { display: flex; align-items: center; justify-content: center; color: #6f7785; font-style: italic; }
			figcaption { padding: 6px 10px 8px; font-size: 12px; color: #c9cfda; }
		</style></head><body><h1>${TITULO[sede] || sede}</h1><p>Concepto | render del modelo entregado | captura real del motor. Las diferencias que quedan están en docs/estadios/VISTA_PREVIA_U17.md.</p>${rows}</body></html>`);
		await page.waitForTimeout(300);
		const h = await page.evaluate(() => document.body.scrollHeight);
		await page.setViewportSize({ width: 1920, height: h });
		await page.screenshot({ path: path.join(IMG, `${sede}_comparativa.jpg`), type: 'jpeg', quality: 82, fullPage: true });
		console.log(`${sede}: docs/estadios/img/${sede}_comparativa.jpg (capturas del motor «${tag}»)`);
	}
	await browser.close();
})();
