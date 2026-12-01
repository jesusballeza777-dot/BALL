// ═══════════════════════════════════════════════════════════════════════════
// [U-12] Canchas Amplio (×1,5) y Gigante (×2) y obstáculos vivos (petición del propietario, 30-nov-2026):
// «que no solo estén estáticos… que puedan moverse poco a poco; de repente aparece, desaparece y aparece en otro lado».
// Reglas puras en Shared/Logic/ArcadeRules (u12.spec). Aquí: setas que derivan y saltan, placas de turbo que cambian
// de sitio, postes del evento Obstáculos que se deslizan y carretes que ruedan de banda a banda. Siempre en parejas
// espejo (x, z) ↔ (−x, −z): ningún equipo sale beneficiado.
// ═══════════════════════════════════════════════════════════════════════════
const LO = ARC.LiveObstacles;

// Port 1:1 de ArcadeRules.driftOffset / hopPhase / hopSpotOk / pickHop.
const U12 = {
	drift(t, phase, period) {
		const D = LO.Drift, w = (2 * Math.PI) / period;
		const ax = Math.min(HL * D.amplitude[0], D.speed / w, D.maxAmp), az = Math.min(HW * D.amplitude[1], D.speed / (2 * w), D.maxAmp);
		return { x: ax * Math.sin(w * t + phase), z: az * Math.sin(2 * w * t + phase) };
	},
	hopDur() { const H = LO.Hop; return H.warn + H.fadeOut + H.gone + H.fadeIn; },
	phase(el) {
		const H = LO.Hop;
		if (el < H.warn) return { name: 'Aviso', solid: true, moved: false };
		if (el < H.warn + H.fadeOut) return { name: 'Deshilando', solid: false, moved: false };
		if (el < H.warn + H.fadeOut + H.gone) return { name: 'Ausente', solid: false, moved: false };
		if (el < U12.hopDur()) return { name: 'Cosiendo', solid: false, moved: true };
		return { name: 'Solido', solid: true, moved: true };
	},
	spotOk(x, z, r, occ, others) {
		const H = LO.Hop;
		if (Math.abs(z) > HW - H.edgeMargin - r) return false;
		if (Math.abs(x) > HL - F.AreaDepth - H.areaMargin - r) return false;
		if (hyp(x, z) < F.CenterCircleRadius + r + H.centerMargin) return false; // nunca en el círculo central
		for (const o of occ) if (hyp(o.x - x, o.z - z) < H.clearPlayer + r) return false;
		for (const o of others) if (hyp(o.x - x, o.z - z) < (o.far || H.clearOther)) return false;
		return true;
	},
	pick(rng, r, occ, others) {
		for (let i = 0; i < LO.Hop.tries; i++) {
			const x = (rng() * 2 - 1) * HL, z = (rng() * 2 - 1) * HW;
			if (U12.spotOk(x, z, r, occ, others) && U12.spotOk(-x, -z, r, occ, others)) return { x, z };
		}
		return null;
	},
	// La deriva nunca mete un obstáculo en un área ni en la banda (ArcadeRules.clampObstacle).
	clamp(x, z, r) {
		const mx = HL - F.AreaDepth - r - 1, mz = HW - LO.Hop.edgeMargin / 2 - r;
		x = clamp(x, -mx, mx); z = clamp(z, -mz, mz);
		const d = hyp(x, z), rc = F.CenterCircleRadius + r + 1; // fuera del círculo central (empuje radial, simétrico)
		if (d < rc) { if (d < 1e-6) return { x: rc, z: 0 }; x = (x / d) * rc; z = (z / d) * rc; }
		return { x, z };
	},
	// Visibilidad (0–1) para el render: se deshilacha y se vuelve a coser.
	alpha(el) {
		const H = LO.Hop;
		if (el < H.warn) return 1;
		if (el < H.warn + H.fadeOut) return 1 - (el - H.warn) / H.fadeOut;
		if (el < H.warn + H.fadeOut + H.gone) return 0;
		if (el < U12.hopDur()) return (el - H.warn - H.fadeOut - H.gone) / H.fadeIn;
		return 1;
	},
};

Object.assign(Sim.prototype, {
	u12Init() {
		const rng = this.rng, between = (a) => lerp(a[0], a[1], rng());
		this.live = []; // parejas vivas: { kind, a, b, r, ax, az, phase, period, nextHop, hop, drift }
		const toL = (at) => Stadium.toLocal(at);
		// Setas extra según la cancha (parejas espejo de la lista del Config).
		const PS = F.PlaySizes, size = PS && PS[this.sizeName];
		const extra = (size && size.extraBumpers) || 0;
		for (let i = 0; i < extra && i < (FF.ExtraBumpers || []).length; i++) {
			const p = toL(FF.ExtraBumpers[i]);
			this.features.bumpers.push(Object.assign({ r: FF.Bumpers.radius, hit: 0 }, p), Object.assign({ r: FF.Bumpers.radius, hit: 0 }, { x: -p.x, z: -p.z }));
		}
		const pairUp = (list, kind, drift) => {
			const used = new Set();
			for (const a of list) {
				if (used.has(a)) continue;
				const b = list.find((q) => q !== a && !used.has(q) && Math.abs(q.x + a.x) < 0.5 && Math.abs(q.z + a.z) < 0.5);
				if (!b) continue;
				used.add(a); used.add(b);
				this.live.push({ kind, a, b, r: a.r, ax: a.x, az: a.z, phase: rng() * TWO_PI, period: between(LO.Drift.period), drift,
					nextHop: Infinity, hop: null }); // [U-15] el turno lo da el reloj común (u12Turn)
			}
		};
		pairUp(this.features.bumpers, 'seta', true);
		pairUp(this.pads.filter((q) => q.global), 'pad', false);
		// Carretes: parejas en sus carriles; ruedan en z y paran un poco en la banda.
		this.features.spools = [];
		const nPairs = Math.floor(((LO.Spools.count || {})[this.sizeName] || 0) / 2);
		for (let i = 0; i < nPairs && i < LO.Spools.lanes.length; i++) {
			let x = -HL * LO.Spools.lanes[i];
			// [auditoría] el carril no puede cruzar una estructura del estadio (torres, rocas…): se corre hacia el centro.
			for (let k = 0; k < 12 && (this.structs || []).some((st) => Math.abs(Math.abs(st.x) - Math.abs(x)) < st.radius + LO.Spools.radius + 2); k++) x *= 0.94;
			const z0 = (HW - LO.Hop.edgeMargin - LO.Spools.radius) * (i % 2 ? 1 : -1);
			const a = { x, z: z0, r: LO.Spools.radius, dir: i % 2 ? -1 : 1, pauseUntil: 0, hit: -9, roll: 0, solid: true };
			const b = { x: -x, z: -z0, r: LO.Spools.radius, dir: -a.dir, pauseUntil: 0, hit: -9, roll: 0, solid: true, mirrorOf: a };
			this.features.spools.push(a, b);
		}
		// [U-15] Reloj común de saltos: una pareja cada tanto (por turnos), no todas a la vez.
		this.hopClock = { obs: this.t + between(LO.Hop.every), pad: this.t + between(LO.Pads.every), lastObs: null, lastPad: null };
		this.u12Stats = { hops: 0, padHops: 0, blockedHops: 0, spoolHits: 0, overlapBad: 0 };
	},
	// Puntos que el sitio nuevo tiene que evitar: los demás obstáculos y los carriles de los carretes.
	u12Others(skip) {
		const out = [];
		for (const L of this.live) if (L !== skip && L.kind !== 'pad') { out.push({ x: L.ax, z: L.az }, { x: -L.ax, z: -L.az }); if (L.hop) out.push({ x: L.hop.x, z: L.hop.z }, { x: -L.hop.x, z: -L.hop.z }); }
		for (const s of this.features.spools || []) if (!s.mirrorOf) for (let z = -HW; z <= HW; z += 8) out.push({ x: s.x, z }, { x: -s.x, z: -z });
		for (const st of this.structs || []) out.push({ x: st.x, z: st.z });
		if (skip && skip.kind === 'pad') for (const L of this.live) if (L !== skip && L.kind === 'pad') out.push({ x: L.ax, z: L.az }, { x: -L.ax, z: -L.az });
		return out;
	},
	// [U-15] Turnos de salto: cada tanto le toca a UNA pareja de obstáculos y a UNA de placas; nunca a la misma dos
	// veces seguidas y nunca mientras se avisa de una dinámica grande (esperan Director.HopHold s).
	u12Turn(t) {
		const hc = this.hopClock;
		if (!hc) return;
		const warn = this.dirWarning && this.dirWarning();
		for (const [key, isPad, every] of [['obs', false, LO.Hop.every], ['pad', true, LO.Pads.every]]) {
			if (t < hc[key]) continue;
			if (warn) { hc[key] = t + ARC.Director.HopHold; continue; }
			const last = key === 'obs' ? hc.lastObs : hc.lastPad;
			let cands = this.live.filter((L) => (L.kind === 'pad') === isPad && !L.hop);
			if (cands.length > 1) cands = cands.filter((L) => L !== last);
			if (cands.length) {
				const L = cands[Math.floor(this.rng() * cands.length)];
				L.nextHop = t;
				if (key === 'obs') hc.lastObs = L; else hc.lastPad = L;
			}
			hc[key] = t + lerp(every[0], every[1], this.rng());
		}
	},
	// Sitio para un poste nuevo del evento Obstáculos (04b_arcade): libre de jugadores, obstáculos y carriles.
	u12Pick(r, extra) {
		const b = this.ball, occ = this.players.filter((p) => p.state !== 'Expulsado').map((p) => ({ x: p.x, z: p.z }));
		occ.push({ x: b.x, z: b.z });
		return U12.pick(this.rng, r, occ, this.u12Others(null).concat(extra || []));
	},
	// ¿Choca un carrete en (x, z) con un obstáculo sólido o una estructura del estadio?
	u12SpoolBlocked(s, x, z) {
		for (const L of this.live) if (L.kind !== 'pad') for (const o of [L.a, L.b]) if (o.solid !== false && hyp(o.x - x, o.z - z) < o.r + s.r + 0.5) return true;
		for (const st of this.structs || []) if (hyp(st.x - x, st.z - z) < st.radius + s.r + 0.5) return true;
		return false;
	},
	u12Step(dt) {
		const t = this.t, b = this.ball;
		const occ = this.players.filter((p) => p.state !== 'Expulsado').map((p) => ({ x: p.x, z: p.z }));
		occ.push({ x: b.x, z: b.z });
		// Postes del evento Obstáculos: se emparejan al aparecer y se deslizan como las setas.
		const ev = this.evt;
		if (ev && ev.obstacles && ev.obstacles.length && !ev.obstacles.u12) {
			ev.obstacles.u12 = true;
			for (let i = 0; i + 1 < ev.obstacles.length; i += 2) {
				const a = ev.obstacles[i], bb = ev.obstacles[i + 1];
				this.live.push({ kind: 'poste', a, b: bb, r: a.r, ax: a.x, az: a.z, phase: this.rng() * TWO_PI, period: lerp(LO.Drift.period[0], LO.Drift.period[1], this.rng()), drift: true, nextHop: Infinity, hop: null, ev: ev.obstacles });
			}
		}
		this.live = this.live.filter((L) => L.kind !== 'poste' || (ev && L.ev === ev.obstacles));
		const playing = this.playing;
		if (playing) this.u12Turn(t);
		for (const L of this.live) {
			// Fuera del juego el reloj de saltos no corre: al reanudar no saltan todos a la vez.
			if (!playing && !L.hop && L.nextHop < t + 2) L.nextHop = t + 2 + this.rng() * 4;
			// ¿Toca saltar?
			if (playing && !L.hop && t >= L.nextHop) {
				const away = L.kind === 'pad' ? [{ x: L.ax, z: L.az, far: LO.Pads.minMove }, { x: -L.ax, z: -L.az, far: LO.Pads.minMove }] : [];
				const to = U12.pick(this.rng, L.r, L.kind === 'pad' ? [] : occ, this.u12Others(L).concat(away));
				if (to) { L.hop = { t0: t, x: to.x, z: to.z }; if (L.kind === 'pad') this.u12Stats.padHops++; else this.u12Stats.hops++; this.emit('obstacleHop', { L, x: to.x, z: to.z }); }
				else this.u12Stats.blockedHops++;
				L.nextHop = Infinity; // [U-15] hasta su próximo turno
			}
			let solid = true, alpha = 1, phaseName = 'Solido';
			if (L.hop) {
				const el = t - L.hop.t0, ph = U12.phase(el);
				if (L.kind === 'pad') { // las placas no chocan: cambian de sitio con un fundido corto, sin aviso
					if (el >= LO.Hop.fadeOut && L.ax !== L.hop.x) { L.ax = L.hop.x; L.az = L.hop.z; }
					alpha = el < LO.Hop.fadeOut ? 1 - el / LO.Hop.fadeOut : Math.min(1, (el - LO.Hop.fadeOut) / LO.Hop.fadeIn);
					if (el >= LO.Hop.fadeOut + LO.Hop.fadeIn) L.hop = null;
				} else {
					solid = ph.solid; alpha = U12.alpha(el); phaseName = ph.name;
					if (ph.moved && L.ax !== L.hop.x) { L.ax = L.hop.x; L.az = L.hop.z; }
					if (ph.name === 'Solido') {
						// [autojugador] Si alguien pisa el sitio al coserse, espera un poco (hasta sewRetries veces) en vez
						// de empujarle; si sigue ahí, se cose y se le aparta con suavidad (nunca se queda atrapado).
						const dd = L.drift ? U12.drift(L.clock || 0, L.phase, L.period) : { x: 0, z: 0 }, q = U12.clamp(L.ax + dd.x, L.az + dd.z, L.r);
						const busy = this.players.some((pp) => pp.state !== 'Expulsado' && (hyp(pp.x - q.x, pp.z - q.z) < L.r + 1.3 || hyp(pp.x + q.x, pp.z + q.z) < L.r + 1.3));
						if (busy && (L.hop.waits || 0) < LO.Hop.sewRetries) { L.hop.waits = (L.hop.waits || 0) + 1; L.hop.t0 += LO.Hop.sewWait; solid = false; alpha = 0.95; phaseName = 'Cosiendo'; }
						else L.hop = null;
					}
				}
			}
			L.clock = (L.clock || 0) + (playing ? dt : 0); // [autojugador] con el juego parado (saque, descanso, gol) no derivan
			const d = L.drift ? U12.drift(L.clock, L.phase, L.period) : { x: 0, z: 0 };
			const c = U12.clamp(L.ax + d.x, L.az + d.z, L.r), x = c.x, z = c.z;
			L.a.x = x; L.a.z = z; L.b.x = -x; L.b.z = -z;
			for (const o of [L.a, L.b]) { o.solid = solid; o.alpha = alpha; o.phase = phaseName; o.hopTo = L.hop && L.kind !== 'pad' ? { x: o === L.a ? L.hop.x : -L.hop.x, z: o === L.a ? L.hop.z : -L.hop.z } : null; }
			// Si al volver a ser sólido hay alguien encima, se le empuja hacia fuera (sin daño).
			if (solid && L.kind !== 'pad') for (const o of [L.a, L.b]) for (const p of this.players) {
				const dx = p.x - o.x, dz = p.z - o.z, dd = hyp(dx, dz), R = o.r + 1.3;
				if (dd < R * 0.6) { const ux = dd > 1e-4 ? dx / dd : 1, uz = dd > 1e-4 ? dz / dd : 0; p.x = o.x + ux * R; p.z = o.z + uz * R; if (!(p._u12Push > t - 0.5)) this.u12Stats.overlapBad++; p._u12Push = t; }
			}
		}
		// Carretes.
		const SP = LO.Spools;
		for (const s of this.features.spools || []) {
			if (s.mirrorOf) { s.x = -s.mirrorOf.x; s.z = -s.mirrorOf.z; s.roll = s.mirrorOf.roll; s.moving = s.mirrorOf.moving; continue; }
			const lim = HW - LO.Hop.edgeMargin - s.r;
			s.moving = playing && t >= s.pauseUntil;
			if (s.moving) {
				const nz = s.z + s.dir * SP.speed * dt;
				if (this.u12SpoolBlocked(s, s.x, nz) || this.u12SpoolBlocked(s, -s.x, -nz)) { s.dir = -s.dir; s.pauseUntil = t + 0.4; continue; } // [auditoría] no atraviesa obstáculos
				s.z = nz; s.roll += (s.dir * SP.speed * dt) / s.r;
				if (Math.abs(s.z) >= lim) { s.z = Math.sign(s.z) * lim; s.dir = -s.dir; s.pauseUntil = t + lerp(SP.pause[0], SP.pause[1], this.rng()); }
			}
		}
		for (const s of this.features.spools || []) {
			const dx = b.x - s.x, dz = b.z - s.z, d = hyp(dx, dz), R = s.r + BR;
			if (!b.holder && d < R && d > 1e-4 && b.y - BR < s.r * 2) {
				const nx = dx / d, nz = dz / d, vn = b.vx * nx + b.vz * nz;
				b.x = s.x + nx * R; b.z = s.z + nz * R;
				if (vn < 0) { b.vx -= 2 * vn * nx; b.vz -= 2 * vn * nz; }
				const sp = hyp(b.vx, b.vz), want = clamp(Math.max(sp * SP.ballBoost, 26), 0, BF.maxSpeed);
				if (sp > 1e-3) { b.vx *= want / sp; b.vz *= want / sp; }
				if (t - s.hit > 0.15) { this.emit('spool', { s, x: s.x, z: s.z }); this.u12Stats.spoolHits++; }
				s.hit = t;
			}
			for (const p of this.players) {
				const px = p.x - s.x, pz = p.z - s.z, pd = hyp(px, pz), PR = s.r + 1.3;
				if (pd < PR && pd > 1e-4 && p.y < s.r * 2 && p.state !== 'Expulsado') {
					p.x = s.x + (px / pd) * PR; p.z = s.z + (pz / pd) * PR;
					p.vx = (px / pd) * SP.playerKnock; p.vz = (pz / pd) * SP.playerKnock;
					if (t - s.hit > 0.15) { this.emit('spool', { s, x: s.x, z: s.z, p }); s.hit = t; }
				}
			}
		}
	},
});
