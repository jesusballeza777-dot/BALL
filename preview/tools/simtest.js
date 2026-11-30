// Prueba de humo del simulador de la vista previa (sin navegador): partidos completos de bots con distintos
// estadios y niveles. Comprueba invariantes: ningún NaN, todos terminan, el balón siempre acaba en juego, los
// bots no hacen faltas de área y hay goles y catapultas. Uso: node preview/tools/simtest.js
// (genera preview/_sim.js con `python3 scripts/build_preview.py --sim`).
const path = require('path');
const { execFileSync } = require('child_process');
execFileSync('python3', [path.join(__dirname, '../../scripts/build_preview.py'), '--sim'], { stdio: 'ignore' });
const { Sim, C, world } = require('../_sim.js');

const LEVELS = ['Pelusa', 'Boton', 'Hilo', 'Aguja'], STADIUMS = ['Playa', 'Nieve', 'Tejado', 'Luna', 'Volcan', 'Disco', 'Marino', 'Selva'];
const FIELDS = [['Reglamentario', 12], ['Grande', 8], ['Gigante', 4]]; // [tamaño del campo, partidos]
let failures = 0;
const GW_ = C.Field.GoalWidth / 2;
const fail = (m) => { failures++; console.log('  ✗ ' + m); };

for (const [field, count] of FIELDS) {
	const tot = { matches: 0, goals: 0, trap: 0, cat: 0, fouls: 0, area: 0, sin: 0, passes: 0, time: 0 };
	for (let seed = 1; seed <= count; seed++) {
		const sim = new Sim({ watch: true, seed, level: LEVELS[seed % 4], stadium: STADIUMS[seed % 8], field, halfDur: C.Match.HalfDuration });
		const { HL, HW } = world();
		const k = { Reglamentario: 1, Grande: 2, Gigante: 4 }[field];
		if (HL !== (C.Field.Length / 2) * k || HW !== (C.Field.Width / 2) * k) fail(`${field}: el mundo no mide ${C.Field.Length * k} × ${C.Field.Width * k}`);
		const kinds = {};
		sim.on((kk, d) => { if (kk === 'foul') kinds[d.kind] = (kinds[d.kind] || 0) + 1; });
		while (sim.state !== 'Resultados' && sim.t < 900) {
			sim.step(1 / 60);
			let bad = false;
			for (const p of sim.players) if (![p.x, p.y, p.z, p.vx, p.vz].every(Number.isFinite)) { fail(`${field} seed ${seed}: NaN en ${p.name} (t=${sim.t.toFixed(1)})`); bad = true; break; }
			if (bad) break;
			const b = sim.ball;
			if (![b.x, b.y, b.z].every(Number.isFinite)) { fail(`${field} seed ${seed}: NaN en el balón`); break; }
			if (Math.abs(b.x) > HL + C.Field.GoalNetDepth + 1 || Math.abs(b.z) > HW + 1 || b.y > C.Field.CeilingHeight + 1) { fail(`${field} seed ${seed}: balón fuera del mundo (${b.x.toFixed(1)}, ${b.y.toFixed(1)}, ${b.z.toFixed(1)})`); break; }
			for (const p of sim.players) if (Math.abs(p.x) > HL + C.Field.GoalNetDepth + 1 || Math.abs(p.z) > HW + 2 || (Math.abs(p.x) > HL + 2 && Math.abs(p.z) > GW_ + 1)) { fail(`${field} seed ${seed}: ${p.name} fuera del campo (${p.x.toFixed(1)}, ${p.z.toFixed(1)})`); bad = true; break; }
			if (bad) break;
		}
		if (sim.state !== 'Resultados') fail(`${field} seed ${seed}: el partido no termina (estado ${sim.state}, t=${sim.t.toFixed(0)})`);
		if (kinds.PermanenciaArea > 4) fail(`${field} seed ${seed}: ${kinds.PermanenciaArea} faltas de permanencia en el área (los bots deben salir antes de 3 s)`);
		tot.matches++; tot.goals += sim.log.goals; tot.trap += sim.log.trapogoles; tot.cat += sim.log.catapults; tot.fouls += sim.log.fouls; tot.area += kinds.PermanenciaArea || 0; tot.sin += sim.log.sinBins; tot.passes += sim.log.passes; tot.time += sim.t;
	}
	console.log(`${field.padEnd(13)} ${tot.matches} partidos · ${(tot.goals / tot.matches).toFixed(1)} goles · ${(tot.cat / tot.matches).toFixed(1)} catapultas · ${tot.trap} Trapogoles · ${(tot.fouls / tot.matches).toFixed(1)} faltas · ${tot.sin} expulsiones · ${(tot.passes / tot.matches).toFixed(0)} pases · ${(tot.time / tot.matches).toFixed(0)} s de media`);
	if (tot.goals < tot.matches * (field === 'Gigante' ? 1 : 2)) fail(`${field}: hay muy pocos goles: ¿los bots no llevan el balón a la portería?`);
	if (tot.passes < tot.matches * 10) fail(`${field}: hay muy pocos pases`);
	if (tot.fouls / tot.matches > 8) fail(`${field}: demasiadas faltas por partido para unos bots que «nunca hacen faltas»`);
}
console.log(failures ? `✗ ${failures} fallo(s)` : '✓ simulador de la vista previa correcto');
process.exit(failures ? 1 : 0);
