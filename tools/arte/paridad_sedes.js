// [U-17] Paridad de la línea de tiempo y de las poses del ambiente entre Roblox (Logic/StadiumSkin.luau) y la vista
// previa (preview/src/05p_sedes.js). Compara el port de JS con las muestras generadas desde el Luau
// (docs/estadios/poses_referencia.json, de `lune run scripts/export_estadios.luau`) y falla si algo difiere más de 1e-6.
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
const bad = [];
let n = 0, worst = 0;
for (const caso of ref.casos) {
	const tl = SEDE.newTimeline();
	SEDE.onWarn(tl, ref.aviso_en, caso.aviso_s);
	SEDE.onWarn(tl, ref.aviso_en, caso.aviso_s); // repetir el aviso (reconexión) no cambia nada
	if (caso.dispara) SEDE.onFire(tl, ref.aviso_en + caso.aviso_s);
	const settle = SEDE.settleOf(caso.nodo), pose = caso.nodo === 'Ola' ? SEDE.olaPose : SEDE.fuellePose;
	const tag = `${caso.nodo} · aviso ${caso.aviso_s} s · ${caso.dispara ? 'dispara' : 'sin disparo'}${caso.quieto ? ' · quieto' : ''}`;
	for (const m of caso.muestras) {
		const [state, u, t] = SEDE.phase(tl, m.now, settle), [x, y] = pose(state, u, t, caso.quieto);
		const d = Math.max(Math.abs(x - m.a), Math.abs(y - m.b));
		worst = Math.max(worst, d); n++;
		if (state !== m.state || d > TOL) bad.push(`${tag} · now ${m.now}: JS ${state} (${x}, ${y}) ≠ Luau ${m.state} (${m.a}, ${m.b})`);
	}
}
for (const m of ref.banderin) {
	const ang = SEDE.banderinAngle(m.now, false), d = Math.abs(ang - m.angle);
	worst = Math.max(worst, d); n++;
	if (d > TOL) bad.push(`banderín · now ${m.now}: JS ${ang} ≠ Luau ${m.angle}`);
}
// Propiedades que el documento fija (p. 7, 11 y 15), leídas del port.
const P = C.StadiumSkins.Presentation, near = (x, y) => Math.abs(x - y) <= TOL;
const fired = (node, warn) => { const tl = SEDE.newTimeline(); SEDE.onWarn(tl, 0, warn); SEDE.onFire(tl, warn); return (dt) => { const [s, u, t] = SEDE.phase(tl, warn + dt, SEDE.settleOf(node)); return (node === 'Ola' ? SEDE.olaPose : SEDE.fuellePose)(s, u, t, false); }; };
const ola = fired('Ola', 3), fuelle = fired('Fuelle', 2);
const checks = [
	['la cresta llega a 0,56 studs a los 0,5 s del disparo', near(ola(P.Ola.rise)[0], P.Ola.crest) && near(P.Ola.crest, 0.56) && near(P.Ola.rise, 0.5)],
	['la cresta está asentada a los 1,5 s', near(ola(P.Ola.settle)[0], 0) && near(P.Ola.settle, 1.5)],
	['el fuelle está al 78 % al final del aviso', near(fuelle(-1e-9)[0], P.Fuelle.compress) && near(P.Fuelle.compress, 0.78)],
	['el fuelle llega al 109 % a los 0,125 s del disparo', near(fuelle(P.Fuelle.expandTime)[0], P.Fuelle.expand) && near(P.Fuelle.expand, 1.09)],
	['el banderín gira +6,3° a 0,5 s y −5,2° a 1,5 s (bucle de 2 s)', near(SEDE.banderinAngle(0.5), 6.3) && near(SEDE.banderinAngle(1.5), -5.2) && near(SEDE.banderinAngle(2.5), 6.3)],
	['un aviso sin disparo caduca solo', (() => { const tl = SEDE.newTimeline(); SEDE.onWarn(tl, 0, 3); return SEDE.phase(tl, 3 + P.ExpireGrace + P.FadeOut + 0.01, 1.5)[0] === 'reposo' && SEDE.phase(tl, 3 + P.ExpireGrace + P.FadeOut / 2, 1.5)[0] === 'caduca'; })()],
	['sin movimiento no se mueve nada', (() => { const tl = SEDE.newTimeline(); SEDE.onWarn(tl, 0, 3); SEDE.onFire(tl, 3); for (let t = -1; t < 6; t += 0.05) { const [s, u, tt] = SEDE.phase(tl, t, 1.5); if (SEDE.olaPose(s, u, tt, true)[0] !== 0 || SEDE.fuellePose(s, u, tt, true)[0] !== 1) return false; } return SEDE.banderinAngle(0.5, true) === 0; })()],
];
for (const [name, ok] of checks) if (!ok) bad.push('propiedad: ' + name);

console.log(`paridad de sedes: ${n} muestras de ${ref.casos.length} casos y del banderín, diferencia máxima ${worst.toExponential(2)} (tolerancia ${TOL}), ${checks.length} propiedades del documento`);
if (bad.length) { console.log(`${bad.length} DIFERENCIAS\n  ` + bad.slice(0, 12).join('\n  ')); process.exit(1); }
console.log('todo coincide');
