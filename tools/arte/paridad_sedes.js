// [U-17] Paridad de la línea de tiempo y de las poses del ambiente entre Roblox (Logic/StadiumSkin.luau) y la vista
// previa (preview/src/05p_sedes.js). Reproduce con el port de JS los casos generados desde el Luau
// (docs/estadios/poses_referencia.json, de `lune run scripts/export_estadios.luau`) y falla si algo difiere más de 1e-6.
// Cada caso se reproduce como lo generó el Luau: los eventos se entregan cuando el reloj llega a ellos (aviso en
// `aviso_en` con `aviso_s` por delante; disparo en `disparo_en` con onFire(línea, hora, nodo), que apunta la pose de
// partida) y la pose se pide en cada muestra con el `fromA`/`fromB` de la línea.
// Uso: node tools/arte/paridad_sedes.js      (antes: lune run scripts/export_preview.luau, para tener preview/data.json)
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');
const TOL = 1e-6;

const src = fs.readFileSync(path.join(ROOT, 'preview/src/05p_sedes.js'), 'utf8');
const a = src.indexOf('const SEDE = '), b = src.indexOf('// ── FIN DE LA LÓGICA PURA');
if (a < 0 || b < 0) { console.error('No encuentro el bloque de lógica pura en 05p_sedes.js'); process.exit(1); }
const C = JSON.parse(fs.readFileSync(path.join(ROOT, 'preview/data.json'), 'utf8')).config;
// El bloque puro no toca THREE ni el DOM: se evalúa aquí con la misma Config que usa la página.
const SEDE = new Function('C', src.slice(a, b) + '\nreturn SEDE;')(C);

const ref = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs/estadios/poses_referencia.json'), 'utf8'));
const bad = [], porCaso = [];
let n = 0, worst = 0;
for (const caso of ref.casos) {
	const tl = SEDE.newTimeline(), settle = SEDE.settleOf(caso.nodo), fireAt = typeof caso.disparo_en === 'number' ? caso.disparo_en : null;
	let warned = false, fired = false, peor = 0, mal = 0;
	for (const m of caso.muestras) {
		if (!warned && m.now >= ref.aviso_en) { warned = true; SEDE.onWarn(tl, ref.aviso_en, caso.aviso_s); SEDE.onWarn(tl, ref.aviso_en, caso.aviso_s); } // repetir el aviso (reconexión) no cambia nada
		if (fireAt !== null && !fired && m.now >= fireAt) { fired = true; SEDE.onFire(tl, fireAt, caso.nodo); }
		const [state, u, t] = SEDE.phase(tl, m.now, settle);
		const [x, y] = caso.nodo === 'Ola' ? SEDE.olaPose(state, u, t, caso.quieto, tl.fromA, tl.fromB) : SEDE.fuellePose(state, u, t, caso.quieto, tl.fromA, tl.fromB);
		const d = Math.max(Math.abs(x - m.a), Math.abs(y - m.b));
		peor = Math.max(peor, d); n++;
		if (state !== m.state || d > TOL) { mal++; bad.push(`${caso.caso} · now ${m.now}: JS ${state} (${x}, ${y}) ≠ Luau ${m.state} (${m.a}, ${m.b})`); }
	}
	worst = Math.max(worst, peor);
	porCaso.push(`  ${mal ? '✗' : '✓'} ${caso.caso} (${caso.muestras.length} muestras, dif. máx. ${peor.toExponential(1)})`);
}
let peorB = 0;
for (const m of ref.banderin) {
	const ang = SEDE.banderinAngle(m.now, false), d = Math.abs(ang - m.angle);
	peorB = Math.max(peorB, d); n++;
	if (d > TOL) bad.push(`banderín · now ${m.now}: JS ${ang} ≠ Luau ${m.angle}`);
}
worst = Math.max(worst, peorB);
porCaso.push(`  ${peorB > TOL ? '✗' : '✓'} banderín (${ref.banderin.length} muestras, dif. máx. ${peorB.toExponential(1)})`);

// Propiedades que fijan el documento (pp. 7, 11 y 15) y el contrato (continuidad del disparo), leídas del port.
const P = C.StadiumSkins.Presentation, near = (x, y, tol) => Math.abs(x - y) <= (tol || TOL);
const run = (node, warn, fireAt) => { const tl = SEDE.newTimeline(); SEDE.onWarn(tl, 0, warn); if (fireAt !== null) SEDE.onFire(tl, fireAt, node); return (now, still) => { const [s, u, t] = SEDE.phase(tl, now, SEDE.settleOf(node)); return (node === 'Ola' ? SEDE.olaPose : SEDE.fuellePose)(s, u, t, !!still, tl.fromA, tl.fromB); }; };
// Sin saltos: la pose justo antes y justo después del disparo coincide, llegue cuando llegue.
const continuo = (node, warn, fireAt) => { const antes = run(node, warn, null)(fireAt - 1e-9), despues = run(node, warn, fireAt)(fireAt + 1e-9); return near(antes[0], despues[0], 1e-6) && (node === 'Fuelle' || near(antes[1], despues[1], 1e-6)); };
const ola = run('Ola', 3, 3), fuelle = run('Fuelle', 2, 2);
const checks = [
	['la cresta llega a 0,56 studs a los 0,5 s del disparo', near(ola(3 + P.Ola.rise)[0], P.Ola.crest) && near(P.Ola.crest, 0.56) && near(P.Ola.rise, 0.5)],
	['la cresta está asentada a los 1,5 s', near(ola(3 + P.Ola.settle)[0], 0) && near(P.Ola.settle, 1.5)],
	['el fuelle está al 78 % al final del aviso', near(fuelle(2 - 1e-9)[0], P.Fuelle.compress, 1e-6) && near(P.Fuelle.compress, 0.78)],
	['el fuelle llega al 109 % a los 0,125 s del disparo', near(fuelle(2 + P.Fuelle.expandTime)[0], P.Fuelle.expand) && near(P.Fuelle.expand, 1.09)],
	['el banderín gira +6,3° a 0,5 s y −5,2° a 1,5 s (bucle de 2 s)', near(SEDE.banderinAngle(0.5), 6.3) && near(SEDE.banderinAngle(1.5), -5.2) && near(SEDE.banderinAngle(2.5), 6.3)],
	['un aviso sin disparo caduca solo', (() => { const tl = SEDE.newTimeline(); SEDE.onWarn(tl, 0, 3); return SEDE.phase(tl, 3 + P.ExpireGrace + P.FadeOut + 0.01, 1.5)[0] === 'reposo' && SEDE.phase(tl, 3 + P.ExpireGrace + P.FadeOut / 2, 1.5)[0] === 'caduca'; })()],
	['el disparo no da saltos: a su hora, adelantado, tardío (aviso caducado) y sin aviso', [['Ola', 3, 3], ['Ola', 3, 1.1], ['Ola', 3, 3.9], ['Ola', 3, 6], ['Fuelle', 2, 2], ['Fuelle', 2, 0.5], ['Fuelle', 2, 2.8], ['Fuelle', 2, 5]].every((c) => continuo(c[0], c[1], c[2]))],
	['sin movimiento no se mueve nada', (() => { const o = run('Ola', 3, 3), f = run('Fuelle', 2, 2); for (let t = -1; t < 6; t += 0.05) if (o(t, true)[0] !== 0 || f(t, true)[0] !== 1) return false; return SEDE.banderinAngle(0.5, true) === 0; })()],
	['sin movimiento la franja usa la opacidad de Static (aviso y disparo)', near(run('Ola', 3, 3)(1, true)[1], P.Static.warnOpacity) && near(run('Ola', 3, 3)(3.1, true)[1], P.Static.fireOpacity)],
];
for (const [name, ok] of checks) if (!ok) bad.push('propiedad: ' + name);

console.log(`paridad de sedes: ${n} muestras de ${ref.casos.length} casos y del banderín, diferencia máxima ${worst.toExponential(2)} (tolerancia ${TOL})`);
console.log(porCaso.join('\n'));
console.log(checks.map(([name, ok]) => `  ${ok ? '✓' : '✗'} ${name}`).join('\n'));
if (bad.length) { console.log(`${bad.length} DIFERENCIAS\n  ` + bad.slice(0, 12).join('\n  ')); process.exit(1); }
console.log('todo coincide');
