// ═══════════════════════════════════════════════════════════════════════════
// [U-15] Director de dinámicas: aleatorio «bien estructurado» (petición del propietario, 1-dic-2026).
// Las cuatro dinámicas grandes (evento del campo, balón que cambia, reto de la cancha y artefacto) van de UNA en UNA,
// con calma entre medias (Config.Arcade.Director), y salen de una bolsa: cada tipo una vez antes de repetir y nunca
// dos seguidas iguales. El contenido de cada tipo también sale de su propia bolsa. Port de ArcadeRules.bagNext y
// ArcadeRules.directorNext (pruebas en tests/specs/u15.spec.luau).
// [U-16] Ritmo (medido con preview/tools/ritmo.js; docs/estudio/ESTADISTICA_ritmo.md):
// · la calma cuenta en tiempo de JUEGO (un gol o el descanso no se la comen);
// · inicio tranquilo (FirstAt) y también el de la 2.ª parte (SecondHalfQuiet); recta final más intensa (Final);
// · los peligros del estadio (§3.23, a su hora fija) entran en la agenda: nada del director avisa ni salta a menos de
//   HazardGap s de uno, y los estadios con muchos peligros estiran la calma (HazardStretch);
// · el salto de obstáculos va en el turno del director: uno por calma, en su parte central (Hops);
// · cualquier aviso de otro sistema («xxxWarn», p. ej. los peligros de 04f_*.js) reserva HazardGap s: se respeta solo.
//   Un sistema nuevo puede además anunciar sus horas con `sim.hazardTimes(desde, hasta)` → [segundos de sim.t] y
//   preguntar `sim.dirQuiet()` antes de lanzar algo opcional.
// ═══════════════════════════════════════════════════════════════════════════
const DIR = ARC.Director;

// ArcadeRules.bagNext: misma lógica (la bolsa se modifica en sitio).
function bagNext(bag, order, last, rng) {
	if (!bag.length) {
		for (const v of order) bag.push(v);
		// [U-16] Con pesos (elementos repetidos) se baraja de nuevo si quedan dos iguales juntos o el primero repite.
		for (let k = 0; k < 16; k++) {
			for (let i = bag.length - 1; i >= 1; i--) { const j = Math.floor(rng() * (i + 1)); const tmp = bag[i]; bag[i] = bag[j]; bag[j] = tmp; }
			let ok = !(bag.length > 1 && bag[bag.length - 1] === last);
			for (let i = 1; i < bag.length; i++) ok = ok && bag[i] !== bag[i - 1];
			if (ok) break;
		}
		if (bag.length > 1 && bag[bag.length - 1] === last) { const j = Math.floor(rng() * (bag.length - 1)); const tmp = bag[bag.length - 1]; bag[bag.length - 1] = bag[j]; bag[j] = tmp; }
	}
	return bag.pop();
}
const directorNext = (endedAt, rng, mult) => endedAt + lerp(DIR.Calm[0], DIR.Calm[1], rng()) * (mult || 1);
// [U-16] Port de ArcadeRules.directorKinds / periodicLoad / periodicFireTimes / calmMult / hopInCalm (u15.spec).
// Tipos de turno del director: los cuatro de siempre y, si el estadio tiene peligros de 04f_peligros.js
// (Config.Arcade.StadiumHazards.ByStadium), «Estadio» con su peso (Director.HazardWeight).
function directorKinds(stadium) {
	const out = DIR.Kinds.slice(), SH2 = ARC.StadiumHazards, list = SH2 && SH2.ByStadium && SH2.ByStadium[stadium];
	if (list && list.length) for (let i = 0; i < (DIR.HazardWeight || 0); i++) out.push('Estadio');
	return out;
}
const DIR_IGNORE = new Set(DIR.HazardIgnore || []);
const periodicElems = (stadium) => (((C.Stadiums[stadium] || {}).elements) || []).filter((e) => e.period > 0 && !DIR_IGNORE.has(e.kind));
const periodicLoad = (stadium) => periodicElems(stadium).reduce((a, e) => a + 60 / e.period, 0);
function periodicFireTimes(stadium, from, to) {
	const out = [];
	for (const e of periodicElems(stadium)) {
		const ph = e.phase || 0;
		for (let k = Math.max(1, Math.ceil((from - ph) / e.period)); ph + k * e.period <= to; k++) out.push(ph + k * e.period);
	}
	return out.sort((a, b) => a - b);
}
function calmMult(matchT, regEnd, load) {
	const S = DIR.HazardStretch || { per: 0, max: 1 }, F2 = DIR.Final;
	let m = Math.min(1 + S.per * load, S.max);
	if (F2 && matchT >= regEnd - F2.last && matchT < regEnd) m *= F2.calmMult;
	return m;
}
const hopInCalm = (calmFrom, calm, rng) => calmFrom + calm * lerp(DIR.Hops.at[0], DIR.Hops.at[1], rng());
const HOP_LEN = () => { const H = ARC.LiveObstacles.Hop; return H.warn + H.fadeOut + H.gone + H.fadeIn; };
// Avisos que ya gestiona el director o que se predicen (el resto reserva HazardGap s al oírlos).
const DIR_OWN_WARNS = new Set(['mutatorWarn', 'eventWarn', 'fieldChallengeWarn', 'hotWarn', 'strikeWarn', 'hazardWarn', 'geyserWarn']);
const simEmit = Sim.prototype.emit;

Object.assign(Sim.prototype, {
	emit(kind, data) {
		if (this.dir && kind.length > 4 && kind.endsWith('Warn') && !DIR_OWN_WARNS.has(kind)) this.dir.heldUntil = Math.max(this.dir.heldUntil || 0, this.t + (DIR.HazardGap || 0) + ((data && data.warn) || 2));
		return simEmit.call(this, kind, data);
	},
	// Bolsa por tipo de contenido (eventos, cambios del balón, retos y artefactos).
	bagPick(key, order, last) {
		this.bags = this.bags || {};
		return bagNext(this.bags[key] = this.bags[key] || [], order, last, this.rng);
	},
	// [U-16] Horas (sim.t) de los peligros del estadio en [desde, hasta]: los de Config.Stadiums y, si existe, los que
	// anuncie otro sistema con `this.hazardTimes`.
	dirHazards(from, to) {
		const out = periodicFireTimes(this.opts.stadium, from, to);
		if (typeof this.hazardTimes === 'function') for (const t of this.hazardTimes(from, to) || []) out.push(t);
		return out;
	},
	// ¿Está libre de peligros el tramo [desde, hasta] (con HazardGap de margen a cada lado)?
	dirClear(from, to) {
		const g = DIR.HazardGap || 0, d = this.dir;
		if (d && this.t < (d.heldUntil || 0)) return false;
		return this.dirHazards(from - g, to + g).length === 0;
	},
	// ¿Hay un aviso de dinámica en pantalla? (los obstáculos esperan a que pase)
	// [U-16] También cuando un peligro del estadio está a punto de saltar (04d_u12 lo pregunta antes de mover algo).
	dirWarning() { const d = this.dir; return !!(d && ((d.active && this.t < d.startAt) || this.t < (d.heldUntil || 0) || !this.dirClear(this.t, this.t))); },
	// [U-16] ¿Quiere calma el director ahora? (para sistemas opcionales: aviso en pantalla, peligro cerca o dinámica activa)
	dirQuiet() { const d = this.dir; return !!(d && (d.active || this.dirWarning())); },
	// Un paso del director (solo con el balón en juego).
	dirStep(t) {
		let d = this.dir;
		if (!d) {
			d = this.dir = { active: null, bag: [], last: null, startAt: 0, log: [], play: 0, lastT: t, calmFrom: 0, calmBase: DIR.FirstAt, calmLoad: false,
				hopAt: Infinity, lastHop: -Infinity, lastWarn: -Infinity, h2: null, heldUntil: 0, load: periodicLoad(this.opts.stadium),
				// Con opts.hazardsAuto (pruebas de 04f) los peligros llevan su propio reloj: el director no los reparte.
				kinds: this.opts.hazardsAuto || !this.hazardStart ? DIR.Kinds.slice() : directorKinds(this.opts.stadium) };
		}
		// [U-16] Reloj de juego propio: solo avanza con el balón en juego.
		const dt = t - d.lastT;
		if (dt > 0 && dt < 0.25) d.play += dt;
		d.lastT = t;
		const regEnd = 2 * this.halfDur, mt = this.golden ? regEnd + this.goldenT : this.clock.elapsed;
		if (this.clock.half === 2 && d.h2 === null) d.h2 = d.play;
		const quiet = d.h2 !== null && d.play - d.h2 < (DIR.SecondHalfQuiet || 0);
		const mu = this.mut, ev = this.evt, fc = this.fc, A = this.art;
		const hzBusy = !!(this.hazardBusy && this.hazardBusy());
		const busy = { Balon: !!(mu.name || mu.pending), Evento: !!(ev.name || ev.pending), Reto: !!(fc.name || fc.pending), Artefacto: !!(A && A.item), Estadio: hzBusy };
		// Ningún reloj suelto: todo lo que no esté en marcha espera al director.
		const park = () => {
			if (!busy.Balon) mu.next = Infinity;
			if (!busy.Evento) ev.next = Infinity;
			if (!busy.Reto) fc.next = Infinity;
			if (A && !busy.Artefacto) A.next = Infinity;
		};
		// [U-16] Los saltos de obstáculos solo cuando el director da el turno: setas y postes (u12Turn en 04d_u12) y
		// cañones de las bandas (hzCannonsStep en 04f_peligros) cambian JUNTOS, en un solo momento de la calma.
		const hc = this.hopClock, G = this.hzGuns;
		if (hc) hc.obs = Infinity;
		if (G) G.next = Infinity;
		if (d.active) {
			if (busy[d.active] || t < d.startAt + 0.05) {
				if (!busy[d.active]) {
					// Aún no ha empezado: su reloj es el que puso el director; los demás, parados.
					for (const k of DIR.Kinds) if (k !== d.active && !busy[k]) { if (k === 'Balon') mu.next = Infinity; else if (k === 'Evento') ev.next = Infinity; else if (k === 'Reto') fc.next = Infinity; else if (A) A.next = Infinity; }
				} else park();
				return;
			}
			// Terminó: calma hasta la siguiente (en tiempo de juego) y un salto de obstáculos en su parte central.
			d.last = d.active; d.active = null;
			d.calmFrom = d.play; d.calmBase = directorNext(0, this.rng); d.calmLoad = true; // calma base; calmMult la ajusta cada fotograma
			const H = DIR.Hops;
			d.hopAt = H ? hopInCalm(d.play, d.calmBase * calmMult(mt, regEnd, d.load), this.rng) : Infinity;
		}
		park();
		// La calma se recalcula cada fotograma con la fase del partido (al entrar en la recta final se acorta).
		const due = d.calmFrom + d.calmBase * (d.calmLoad ? calmMult(mt, regEnd, d.load) : 1);
		// [U-16] Salto de obstáculos en la calma (si no toca ya la dinámica, lejos de peligros y fuera de la recta final).
		const H = DIR.Hops;
		if (H && hc && d.play >= d.hopAt) {
			// [U-17 · jugador automático] Los márgenes del salto (primer salto, final tranquilo y arranque de la 2.ª parte)
			// están medidos para mitades de Match.HalfDuration; en un partido «Corto» se escalan con la mitad. Sin esto, con
			// mitades de 60 s casi nunca cabía un salto (0 en 4 partidos del jugador automático).
			const hk = Math.min(1, this.halfDur / C.Match.HalfDuration);
			const late = mt >= regEnd - H.finalQuiet * hk, hopQuiet = d.h2 !== null && d.play - d.h2 < (DIR.SecondHalfQuiet || 0) * hk;
			if (late || this.golden || due - d.play < (DIR.MinGap || 0)) d.hopAt = Infinity; // ya no cabe en esta calma
			else if (d.play >= H.first * hk && !hopQuiet && !hzBusy && d.play - d.lastWarn >= (DIR.MinGap || 0) && this.dirClear(t, t + HOP_LEN())) {
				hc.obs = t; if (G) G.next = t; d.hopAt = Infinity; d.lastHop = d.play;
			}
		}
		if (d.play < due || quiet) return;
		const W0 = DIR.Warning;
		if (hzBusy || !this.dirClear(t, t + W0) || d.play - d.lastHop < (DIR.MinGap || 0) || (this.live || []).some((L) => L.hop && L.kind !== 'pad')) return; // espera a que pase
		const kind = bagNext(d.bag, d.kinds, d.last, this.rng);
		d.active = kind; d.lastWarn = d.play; d.hopAt = Infinity;
		d.log.push({ kind, t });
		if (kind === 'Artefacto') { d.startAt = t; if (A) A.next = t; return; } // aparece ya: es su propio aviso
		if (kind === 'Estadio') { d.startAt = t; if (!this.hazardStart()) d.active = null; return; } // 04f avisa él mismo (StadiumHazards.Warning)
		const W = Math.max(DIR.Warning, kind === 'Balon' ? ARC.BallMutators.Warning : kind === 'Evento' ? ARC.ArenaEvents.Warning : FCH.Warning);
		d.startAt = t + W;
		if (kind === 'Balon') mu.next = d.startAt;
		else if (kind === 'Evento') ev.next = d.startAt;
		else fc.next = d.startAt;
	},
});
