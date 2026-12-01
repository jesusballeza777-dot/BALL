// ═══════════════════════════════════════════════════════════════════════════
// [U-15] Director de dinámicas: aleatorio «bien estructurado» (petición del propietario, 1-dic-2026).
// Las cuatro dinámicas grandes (evento del campo, balón que cambia, reto de la cancha y artefacto) van de UNA en UNA,
// con calma entre medias (Config.Arcade.Director), y salen de una bolsa: cada tipo una vez antes de repetir y nunca
// dos seguidas iguales. El contenido de cada tipo también sale de su propia bolsa. Port de ArcadeRules.bagNext y
// ArcadeRules.directorNext (pruebas en tests/specs/u15.spec.luau).
// ═══════════════════════════════════════════════════════════════════════════
const DIR = ARC.Director;

// ArcadeRules.bagNext: misma lógica (la bolsa se modifica en sitio).
function bagNext(bag, order, last, rng) {
	if (!bag.length) {
		for (const v of order) bag.push(v);
		for (let i = bag.length - 1; i >= 1; i--) { const j = Math.floor(rng() * (i + 1)); const tmp = bag[i]; bag[i] = bag[j]; bag[j] = tmp; }
		if (bag.length > 1 && bag[bag.length - 1] === last) { const j = Math.floor(rng() * (bag.length - 1)); const tmp = bag[bag.length - 1]; bag[bag.length - 1] = bag[j]; bag[j] = tmp; }
	}
	return bag.pop();
}
const directorNext = (endedAt, rng) => endedAt + lerp(DIR.Calm[0], DIR.Calm[1], rng());

Object.assign(Sim.prototype, {
	// Bolsa por tipo de contenido (eventos, cambios del balón, retos y artefactos).
	bagPick(key, order, last) {
		this.bags = this.bags || {};
		return bagNext(this.bags[key] = this.bags[key] || [], order, last, this.rng);
	},
	// ¿Hay un aviso de dinámica en pantalla? (los obstáculos esperan a que pase)
	dirWarning() { const d = this.dir; return !!(d && d.active && this.t < d.startAt); },
	// Un paso del director (solo con el balón en juego).
	dirStep(t) {
		let d = this.dir;
		if (!d) d = this.dir = { active: null, next: t + DIR.FirstAt, bag: [], last: null, startAt: 0, log: [] };
		const mu = this.mut, ev = this.evt, fc = this.fc, A = this.art;
		const busy = { Balon: !!(mu.name || mu.pending), Evento: !!(ev.name || ev.pending), Reto: !!(fc.name || fc.pending), Artefacto: !!(A && A.item) };
		// Ningún reloj suelto: todo lo que no esté en marcha espera al director.
		const park = () => {
			if (!busy.Balon) mu.next = Infinity;
			if (!busy.Evento) ev.next = Infinity;
			if (!busy.Reto) fc.next = Infinity;
			if (A && !busy.Artefacto) A.next = Infinity;
		};
		if (d.active) {
			if (busy[d.active] || t < d.startAt + 0.05) {
				if (!busy[d.active]) {
					// Aún no ha empezado: su reloj es el que puso el director; los demás, parados.
					for (const k of DIR.Kinds) if (k !== d.active && !busy[k]) { if (k === 'Balon') mu.next = Infinity; else if (k === 'Evento') ev.next = Infinity; else if (k === 'Reto') fc.next = Infinity; else if (A) A.next = Infinity; }
				} else park();
				return;
			}
			// Terminó: calma hasta la siguiente.
			d.last = d.active; d.active = null; d.next = directorNext(t, this.rng);
		}
		park();
		if (t < d.next) return;
		const kind = bagNext(d.bag, DIR.Kinds, d.last, this.rng);
		d.active = kind;
		d.log.push({ kind, t });
		if (kind === 'Artefacto') { d.startAt = t; if (A) A.next = t; return; } // aparece ya: es su propio aviso
		const W = Math.max(DIR.Warning, kind === 'Balon' ? ARC.BallMutators.Warning : kind === 'Evento' ? ARC.ArenaEvents.Warning : FCH.Warning);
		d.startAt = t + W;
		if (kind === 'Balon') mu.next = d.startAt;
		else if (kind === 'Evento') ev.next = d.startAt;
		else fc.next = d.startAt;
	},
});
