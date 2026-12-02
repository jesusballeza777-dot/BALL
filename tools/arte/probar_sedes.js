// [U-17] Prueba del ambiente de las sedes en la vista previa (encargo §5): limpieza, paradas y movimiento reducido.
//   A · Limpieza: arranca 6 partidos alternando Playa, Nieve y Tejado; cada cambio de partido se hace EN MITAD DE UN AVISO.
//       Comprueba que renderer.info.memory (geometrías y texturas) y el número de objetos de la escena del partido k + 3
//       no superan a los del partido k (misma sede), que la piel anterior deja de escuchar a su simulación y que al acabar
//       un partido con un aviso vivo la señal se retira sola.
//   B · Paradas: un gol en mitad del aviso no gasta el aviso (sigue a la vista durante toda la parada) y el disparo que
//       llega al reanudar arranca de esa pose, sin saltos; una falta corta reajusta el aviso para acabar con el disparo.
//   C · Movimiento reducido: nada se mueve; la franja de la ola (color de Presentation.Static) se mide en el fotograma y
//       debe contrastar con la arena al menos Presentation.Static.minContrast; la boquilla del fuelle se enciende.
// Uso: node tools/arte/probar_sedes.js [Amplio|Gigante]     (THREE_JS=/ruta/three.min.js sin red; HTML= otra versión)
// Requiere Playwright con Chromium. Antes: python3 scripts/build_preview.py
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');
const SIZE = process.argv[2] || 'Amplio';

// Dentro de la página: estado de la memoria de vídeo y de la escena. three.js sube cada geometría y cada textura la
// primera vez que se dibuja: antes de contar se dibuja la escena entera desde arriba (todo dentro del encuadre), para
// que la cuenta no dependa de hacia dónde miraba la cámara.
function foto() {
	const v = window.__tb.view, R = v.renderer, cam = v.camera, p = cam.position.clone(), q = cam.quaternion.clone(), fov = cam.fov;
	cam.fov = 100; cam.updateProjectionMatrix(); cam.position.set(0, 1100, 1); cam.lookAt(0, 0, 0); R.render(v.scene, cam);
	cam.fov = fov; cam.updateProjectionMatrix(); cam.position.copy(p); cam.quaternion.copy(q);
	let objs = 0, meshes = 0; v.scene.traverse((o) => { objs++; if (o.isMesh) meshes++; });
	return { sede: v.sim.opts.stadium, geometrias: R.info.memory.geometries, texturas: R.info.memory.textures, programas: R.info.programs.length, objetos: objs, mallas: meshes, estado: v.sedes ? Object.assign({}, v.sedes.estado) : null, t: +v.sim.t.toFixed(2) };
}
// Dentro de la página: avanza la simulación (sin reloj de pared) hasta que llegue un evento o pasen `max` segundos.
function hasta(arg) {
	const G = window.__tb, v = G.view, sim = v.sim;
	let hit = !arg.evento;
	if (arg.evento) sim.on((k, d) => { if (k === arg.evento && (d.kind === 'Ola' || d.kind === 'Canon')) hit = true; });
	let n = 0;
	const upd = () => { if (v.updateSedes) v.updateSedes(); }; // (la versión anterior no tiene ambiente propio)
	for (; n < 60 * (arg.max || 120) && !hit; n++) { sim.step(1 / 60); upd(); }
	for (let i = 0; i < Math.round((arg.tras || 0) * 60); i++) { sim.step(1 / 60); upd(); }
	v.frame(1 / 60, G.inputState());
	return { ok: hit, t: sim.t, estado: v.sedes ? Object.assign({}, v.sedes.estado) : null, pose: v.sedes ? Object.assign({}, v.sedes.pose) : null };
}
// Dentro de la página: paso a paso durante `seg` segundos, apuntando estado y pose de un nodo en cada paso de simulación.
function traza(arg) {
	const G = window.__tb, v = G.view, sim = v.sim, out = [];
	if (arg.parada === 'Gol') { sim.setState('Gol'); sim.concede = 'A'; } // celebración + saque: unos 5 s sin jugar
	if (arg.parada === 'Saque') { sim.kickKind = 'freekick'; sim.setState('Saque'); } // saque de falta: 1,2 s sin jugar
	for (let i = 0; i < Math.round(arg.seg * 60); i++) {
		sim.step(1 / 60); v.updateSedes();
		const p = v.sedes.pose[arg.nodo] || [arg.nodo === 'Ola' ? 0 : 1, 0];
		out.push({ t: sim.t, sim: sim.state, estado: v.sedes.estado[arg.nodo] || 'reposo', a: p[0], b: p[1] });
	}
	return out;
}

(async () => {
	const HTML = fs.readFileSync(process.env.HTML || path.join(ROOT, 'preview/trapoball_preview.html'), 'utf8');
	const C = JSON.parse(fs.readFileSync(path.join(ROOT, 'preview/data.json'), 'utf8')).config, P = C.StadiumSkins.Presentation;
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 })).newPage();
	const errors = [], bad = [];
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	page.on('console', (m) => { if ((m.type() === 'error' || m.type() === 'warning') && !/GL Driver|GPU stall/i.test(m.text())) errors.push(m.type() + ': ' + m.text()); });
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForTimeout(1500);
	// Cada partido arranca con la misma semilla: mismos personajes y mismos adornos al azar, para que dos partidos de la
	// misma sede sean iguales y la cuenta de memoria se pueda comparar pieza a pieza.
	const start = (sede) => page.evaluate(([s, z]) => {
		let a = 20261201; Math.random = () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
		const G = window.__tb; G.startSim(Object.assign({}, G.prefs, { watch: true, stadium: s, fieldSize: z }), true); G.paused = true; G.view.reduceMotion = false; G.view.frame(1 / 60, G.inputState());
	}, [sede, SIZE]);
	const run = (fn, arg) => page.evaluate(`(${fn})(${JSON.stringify(arg || {})})`);
	const check = (ok, msg) => { console.log(`  ${ok ? '✓' : '✗'} ${msg}`); if (!ok) bad.push(msg); };

	// ── A · Limpieza ──
	console.log(`A · limpieza: 6 partidos alternando sedes (cancha ${SIZE}); cada cambio, en mitad de un aviso`);
	const orden = ['Playa', 'Nieve', 'Tejado', 'Playa', 'Nieve', 'Tejado'], fotos = [], soloA = process.argv.includes('--solo-limpieza');
	for (let i = 0; i < orden.length; i++) {
		await start(orden[i]);
		// La simulación anterior queda apuntada para comprobar luego que su piel ya no la escucha.
		const f = await run(foto);
		const aviso = orden[i] === 'Nieve' ? { ok: true, estado: {} } : await run(hasta, { evento: 'hazardWarn', tras: 1 });
		f.avisoAlSalir = aviso.estado; fotos.push(f);
		console.log(`  partido ${i + 1} · ${f.sede}: ${f.geometrias} geometrías, ${f.texturas} texturas, ${f.objetos} objetos (${f.mallas} mallas), ${f.programas} programas${orden[i] === 'Nieve' || !aviso.estado ? '' : ' · se cambia con el aviso en «' + Object.values(aviso.estado).join() + '»'}`);
		if (orden[i] !== 'Nieve' && !soloA) check(aviso.ok && Object.values(aviso.estado).includes('aviso'), `partido ${i + 1}: el aviso está vivo al cambiar de partido`);
	}
	for (let i = 0; i + 3 < fotos.length; i++) {
		const a = fotos[i], b = fotos[i + 3];
		check(b.geometrias <= a.geometrias && b.texturas <= a.texturas && b.objetos <= a.objetos, `${a.sede}: partido ${i + 4} no supera al ${i + 1} (geometrías ${a.geometrias} → ${b.geometrias}, texturas ${a.texturas} → ${b.texturas}, objetos ${a.objetos} → ${b.objetos})`);
	}
	if (soloA) { // (para medir una versión anterior, que no tiene ambiente propio: solo la memoria partido a partido)
		console.log('errores de consola:', errors.length ? '\n' + errors.join('\n') : 'ninguno');
		await browser.close();
		process.exit(bad.length || errors.length ? 1 : 0);
	}
	// Una piel desmontada no escucha: se guarda la simulación de un partido, se cambia de sede y se le hace emitir.
	await start('Playa');
	const sordo = await page.evaluate(([z]) => {
		const G = window.__tb, v = G.view, vieja = v.sim, antes = v.sedes, tl = antes.lineas.Ola.tl, nodo = antes.lineas.Ola.nodos[0].cresta;
		G.startSim(Object.assign({}, G.prefs, { watch: true, stadium: 'Tejado', fieldSize: z }), true); G.paused = true;
		vieja.emit('hazardWarn', { kind: 'Ola', e: window.__tb.dbg.C.Stadiums.Playa.elements[0] });
		let enEscena = false; for (let p = nodo; p; p = p.parent) if (p === v.scene) enEscena = true;
		return { avisoViejo: tl.warnAt, enEscena, sedeNueva: v.sedes.sede, lineasNuevas: Object.keys(v.sedes.lineas) };
	}, [SIZE]);
	check(sordo.avisoViejo === null || sordo.avisoViejo === -Infinity || !isFinite(sordo.avisoViejo), 'la piel desmontada ya no escucha a su simulación (el aviso de la vieja no deja marca)');
	check(!sordo.enEscena && sordo.sedeNueva === 'Tejado' && sordo.lineasNuevas.join() === 'Fuelle', 'los nodos de la sede anterior ya no están en la escena y la nueva solo tiene los suyos');
	// Cambio de estado: el partido se acaba con un aviso vivo y la señal se retira sola (sin disparo).
	await start('Playa');
	await run(hasta, { evento: 'hazardWarn', tras: 0.5 });
	const fin = await page.evaluate(([grace]) => {
		const G = window.__tb, v = G.view, sim = v.sim; sim.finish();
		const seq = []; for (let i = 0; i < Math.round((sim.opts ? 3 : 3) * 60 + grace * 60); i++) { sim.step(1 / 60); v.updateSedes(); seq.push(v.sedes.estado.Ola); }
		const foam = v.sedes.lineas.Ola.nodos.map((n) => n.espuma.visible);
		return { estados: [...new Set(seq)], final: v.sedes.estado.Ola, espumaVisible: foam.some(Boolean), cresta: v.sedes.lineas.Ola.nodos[0].cresta.position.y - v.sedes.lineas.Ola.nodos[0].y0, sim: sim.state };
	}, [P.ExpireGrace + P.FadeOut + 1]);
	check(fin.final === 'reposo' && !fin.espumaVisible && Math.abs(fin.cresta) < 1e-9 && fin.estados.includes('caduca') && !fin.estados.includes('disparo'), `fin del partido con aviso vivo: la señal caduca sola (${fin.estados.join(' → ')}; simulación en «${fin.sim}»)`);

	// ── B · Paradas ──
	console.log('B · paradas: el aviso no se gasta mientras no se juega y el disparo arranca de la pose que se ve');
	for (const [sede, nodo, parada, tras] of [['Playa', 'Ola', 'Gol', 1], ['Tejado', 'Fuelle', 'Gol', 1], ['Playa', 'Ola', 'Saque', 1], ['Tejado', 'Fuelle', 'Saque', 0.3]]) {
		await start(sede);
		const w = await run(hasta, { evento: 'hazardWarn', tras });
		const tr = await run(traza, { nodo, parada, seg: 14 });
		const iPlay = tr.findIndex((s) => s.sim === 'EnJuego' || s.sim === 'GolDeOro'), parados = tr.slice(0, iPlay < 0 ? tr.length : iPlay), iFire = tr.findIndex((s) => s.estado === 'disparo');
		const enParada = [...new Set(parados.map((s) => s.estado))];
		let salto = 0; for (let i = 1; i < tr.length; i++) salto = Math.max(salto, Math.abs(tr[i].a - tr[i - 1].a));
		// Cuánto puede cambiar la pose en un paso de 1/60 s: la cresta sube 0,56 en 0,5 s y el fuelle pasa de 0,78 a 1,09 en 0,125 s.
		const tope = nodo === 'Ola' ? (P.Ola.crest / P.Ola.rise) * (2 / 60) * 1.05 : ((P.Fuelle.expand - P.Fuelle.compress) / P.Fuelle.expandTime) * (1 / 60) * 1.05;
		const dur = parados.length / 60, antes = iFire > 0 ? tr[iFire - 1] : null;
		check(w.ok && parados.length > 30 && enParada.length === 1 && enParada[0] === 'aviso', `${sede} · ${parada.toLowerCase()} en mitad del aviso: sigue en «aviso» durante los ${dur.toFixed(1)} s de parada (${enParada.join(', ')})`);
		check(iFire > 0 && antes.estado === 'aviso', `${sede} · ${parada.toLowerCase()}: el disparo llega con el aviso a la vista (antes: «${antes ? antes.estado : '—'}», a los ${iFire > 0 ? (tr[iFire].t - w.t).toFixed(2) : '—'} s del aviso)`);
		// Parada corta: al reanudar, el aviso se reajusta para acabar justo cuando dispara la simulación (llega completo).
		// En modo ligero (como LOW_END: táctil o ≤ 4 núcleos) la franja de la ola es la de Static (P-160): llega a warnOpacity.
		const ligero = await page.evaluate(() => 'ontouchstart' in window || (navigator.hardwareConcurrency || 8) <= 4);
		if (parada === 'Saque') { const fin = nodo === 'Ola' ? antes.b : antes.a, pleno = nodo === 'Ola' ? (ligero ? P.Static.warnOpacity : 0.75) : P.Fuelle.compress; check(Math.abs(fin - pleno) < 0.03, `${sede} · ${parada.toLowerCase()}: el aviso reanudado llega completo al disparo (${nodo === 'Ola' ? 'espuma' : 'longitud'} ${fin.toFixed(3)}, completo ${pleno})`); }
		check(salto <= tope, `${sede} · ${parada.toLowerCase()}: sin saltos de pose (cambio máximo por paso ${salto.toFixed(4)}, tope ${tope.toFixed(4)})`);
	}

	// ── C · Movimiento reducido ──
	console.log('C · movimiento reducido: nada se mueve; franja oscura y boquilla encendida');
	await start('Playa');
	await page.evaluate(() => { window.__tb.view.reduceMotion = true; });
	const qa = await run(hasta, { evento: 'hazardWarn', tras: 1.5 });
	const franja = await page.evaluate(() => {
		const G = window.__tb, v = G.view, R = v.renderer, sc = v.scene, gl = R.getContext(), HW = G.dbg.HW, HL = G.dbg.HL, L = v.sedes.lineas.Ola, bw = G.dbg.C.Stadiums.Playa.elements[0].bandWidth;
		const W = gl.drawingBufferWidth, H = gl.drawingBufferHeight, pxs = 24, others = sc.children.filter((o) => o !== v.fieldMesh && o !== v.estGroup && !o.isLight), vis = others.map((o) => o.visible), fog = sc.fog;
		others.forEach((o) => { o.visible = false; }); sc.fog = null;
		const lin = (u) => { u /= 255; return u <= 0.03928 ? u / 12.92 : Math.pow((u + 0.055) / 1.055, 2.4); }, lum = (c) => 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2]);
		const out = {};
		for (const [lado, sz] of [['Norte', -1], ['Sur', 1]]) {
			const cx = HL * 0.3, cz = sz * (HW - bw), oc = new THREE.OrthographicCamera(-W / pxs / 2, W / pxs / 2, H / pxs / 2, -H / pxs / 2, 1, 200);
			oc.position.set(cx, 60, cz); oc.up.set(0, 0, -1); oc.lookAt(cx, 0, cz); R.render(sc, oc);
			const px = new Uint8Array(W * H * 4); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px);
			const mean = (dz) => { const s = [0, 0, 0]; let n = 0; const y = Math.round(H / 2 - dz * pxs); for (let yy = y - 20; yy <= y + 20; yy++) for (let x = 40; x < W - 40; x += 3) { const i = (yy * W + x) * 4; s[0] += px[i]; s[1] += px[i + 1]; s[2] += px[i + 2]; n++; } return s.map((q) => q / n); };
			const banda = mean(sz * bw * 0.5), arena = mean(-sz * bw * 0.6), la = lum(banda), lb = lum(arena);
			out[lado] = { banda: banda.map(Math.round), arena: arena.map(Math.round), contraste: (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05) };
		}
		others.forEach((o, i) => { o.visible = vis[i]; }); sc.fog = fog;
		const n0 = L.nodos[0];
		return { lados: out, material: n0.espuma.material === L.mats.quieto, color: '#' + L.mats.quieto.color.getHexString(), opacidad: L.mats.quieto.opacity, cresta: n0.cresta.position.y - n0.y0, visibles: L.nodos.filter((n) => n.espuma.visible).length, nodos: L.nodos.length };
	});
	check(qa.ok && qa.estado.Ola === 'aviso' && franja.material && franja.color === P.Static.color && Math.abs(franja.opacidad - P.Static.warnOpacity) < 1e-9 && franja.cresta === 0 && franja.visibles === franja.nodos, `Playa: franja fija del color ${franja.color} al ${Math.round(franja.opacidad * 100)} % en los ${franja.nodos} tramos de las dos bandas; la cresta no se mueve`);
	for (const lado of ['Norte', 'Sur']) check(franja.lados[lado].contraste >= P.Static.minContrast, `Playa · banda ${lado}: contraste medido en el fotograma ${franja.lados[lado].contraste.toFixed(2)} : 1 (mínimo ${P.Static.minContrast}) — franja rgb(${franja.lados[lado].banda}), arena rgb(${franja.lados[lado].arena})`);
	const qf = await run(hasta, { evento: 'hazard', tras: 0.2 });
	check(qf.ok && qf.pose.Ola[0] === 0 && Math.abs(qf.pose.Ola[1] - P.Static.fireOpacity) < 1e-9, `Playa: en el disparo la franja pasa al ${Math.round(P.Static.fireOpacity * 100)} % y la cresta sigue quieta`);
	await start('Tejado');
	await page.evaluate(() => { window.__tb.view.reduceMotion = true; });
	const qt = await run(hasta, { evento: 'hazardWarn', tras: 1 });
	const fu = await page.evaluate(() => { const L = window.__tb.view.sedes.lineas.Fuelle; return { largo: L.nodos.map((n) => n.cuerpo.scale.z / n.largo), brillo: '#' + L.mats.brillo.color.getHexString(), apagado: '#' + L.mats.apagado.getHexString(), chorro: L.mats.chorro.opacity, diana: L.mats.diana.opacity, banderin: window.__tb.view.sedes.banderin }; });
	check(qt.ok && fu.largo.every((k) => k === 1) && fu.brillo !== fu.apagado && fu.banderin === 0, `Tejado: los ${fu.largo.length} fuelles no se mueven, la boquilla pasa de ${fu.apagado} a ${fu.brillo}, chorro al ${Math.round(fu.chorro * 100)} % y diana al ${Math.round(fu.diana * 100)} %; banderines quietos`);

	console.log('errores de consola:', errors.length ? '\n' + errors.join('\n') : 'ninguno');
	await browser.close();
	if (bad.length || errors.length) { console.log(`\n${bad.length} comprobaciones fallidas`); process.exit(1); }
	console.log('\nambiente de las sedes: todo correcto');
})();
