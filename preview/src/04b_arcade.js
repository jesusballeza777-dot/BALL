// ═══════════════════════════════════════════════════════════════════════════
// Modo arcade [U-06] (Config.Arcade): posiciones con habilidad especial, tiro cargado, pase directo, aventar,
// balón que cambia de repente, campo con vida y estadios nuevos (Luna, Volcán, Discoteca).
// Port de Shared/Logic/ArcadeRules.luau.
// ═══════════════════════════════════════════════════════════════════════════
const brainRole = (role) => (role === 'Ancla' || role === 'Muelle' ? role : 'Corredor');
function arcadeLineup(human, r) {
	const out = ['Ancla'];
	let pool = ARC.Positions.Order.filter((p) => p !== 'Ancla' && p !== human);
	if (human && human !== 'Ancla') out.push(human);
	if (r) { for (let i = pool.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [pool[i], pool[j]] = [pool[j], pool[i]]; } }
	else pool = ARC.Lineup.filter((p) => p !== 'Ancla' && p !== human).concat(pool.filter((p) => !ARC.Lineup.includes(p)));
	for (const p of pool) { if (out.length >= 4) break; out.push(p); }
	return out;
}
function arcadeShot(charge, role, supershot) {
	const S = ARC.Shot;
	const f = clamp(charge / S.chargeTime, 0, 1);
	let speed = lerp(S.speedMin, S.speedMax, f) * (ARC.ShotPowerMult[role] || 1);
	if (supershot) speed *= ARC.Abilities.Supertiro.powerMult;
	return { f, speed, pitch: lerp(S.pitchMinDeg, S.pitchMaxDeg, f) };
}
const abilityOf = (role) => (ARC.Positions[role] || {}).ability;

Object.assign(Sim.prototype, {
	arcadeInit() {
		this.bm = { scale: 1, speed: 1, gravity: 1, restitution: null, damping: 1 };
		this.gMul = 1;
		const st = C.Stadiums[this.opts.stadium];
		for (const e of (st && st.elements) || []) if (e.kind === 'Gravedad') this.gMul = e.gravity;
		this.mut = { name: null, until: 0, next: ARC.BallMutators.FirstAt, pending: null, last: null };
		this.evt = { name: null, until: 0, next: ARC.ArenaEvents.FirstAt, pending: null, last: null, obstacles: [], wind: null, t0: 0 };
		this.shotBoostUntil = 0;
		this.pads = []; this.geysers = []; this.geyserT = {};
		for (const e of (st && st.elements) || []) {
			if (e.kind === 'Acelerador') this.pads = e.pads.map((at) => Object.assign({ r: e.radius, boost: e.boost, dur: e.duration }, Stadium.toLocal(at)));
			if (e.kind === 'Geiser') this.geysers = e.geysers.map((at) => Object.assign({ r: e.radius, up: e.up, period: e.period, warning: e.warning }, Stadium.toLocal(at)));
		}
		for (const p of this.players) { p.ab = { activeUntil: -1e9, readyAt: 0, name: abilityOf(p.role) }; p.boostUntil = 0; p.shootStart = null; p.superShotUntil = 0; }
		MOUTH['-1'].z = MOUTH['1'].z = 0; MOUTH['-1'].hw = MOUTH['1'].hw = GW;
		BR = C.Ball.Diameter / 2;
	},
	ballRest() { return this.bm.restitution !== null && this.bm.restitution !== undefined ? this.bm.restitution : C.Ball.Restitution; },
	abilityActive(p, name) { return p.ab && p.ab.name === name && this.t < p.ab.activeUntil; },
	speedMult(p) {
		let m = 1;
		if (this.abilityActive(p, 'Turbo')) m *= ARC.Abilities.Turbo.speedMult;
		if (p.boostUntil > this.t) m *= 1.5;
		if (this.abilityActive(p, 'Gigante')) m *= 0.85;
		return m;
	},
	giantScale(p) { return this.abilityActive(p, 'Gigante') ? ARC.Abilities.Gigante.scale : 1; },

	// ── Habilidades ────────────────────────────────────────────────────
	useAbility(p) {
		if (!p.ab || !p.ab.name || this.t < p.ab.readyAt || p.state === 'Expulsado' || p.down) return false;
		const name = p.ab.name, A = ARC.Abilities[name];
		p.ab.activeUntil = this.t + A.duration; p.ab.readyAt = this.t + A.cooldown;
		if (name === 'PlacajeArea') {
			for (const q of this.players) {
				if (q.team === p.team || q.state === 'Expulsado' || this.isProtected(q) || this.abilityActive(q, 'Imparable')) continue;
				const dx = q.x - p.x, dz = q.z - p.z, d = hyp(dx, dz);
				if (d <= A.radius && d > 0.01) this.knockDown(q, (dx / d) * A.knock, (dz / d) * A.knock, 0.9, p, 'placaje_area');
			}
		} else if (name === 'Supersalto') {
			if (p.y === 0 && !p.pinned) { p.vy = C.Body.JumpPower * A.jumpMult; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
		} else if (name === 'Supertiro') p.superShotUntil = this.t + A.duration;
		p.stats.abilities++;
		this.emit('ability', { p, name });
		return true;
	},
	humanAbility() { if (this.human && this.playing) this.useAbility(this.human); },

	// ── Tiro cargado: más fuerte y más alto cuanto más se mantiene ────────
	humanShootDown() { const p = this.human; if (p && this.playing && this.ball.holder === p) p.shootStart = this.t; },
	humanShootUp() {
		const p = this.human;
		if (!p || p.shootStart === null || !this.playing) { if (p) p.shootStart = null; return; }
		const charge = this.t - p.shootStart; p.shootStart = null;
		this.shoot(p, charge);
	},
	shotCharge(p) { return p && p.shootStart !== null ? clamp((this.t - p.shootStart) / ARC.Shot.chargeTime, 0, 1) : 0; },
	shoot(p, charge, dirOverride) {
		const b = this.ball;
		if (b.holder !== p) return false;
		const supershot = p.superShotUntil > this.t;
		const s = arcadeShot(charge, p.role, supershot);
		let d = dirOverride || { x: p.fx, z: p.fz };
		// Ayuda de puntería: si miras más o menos a la portería rival, el tiro se corrige hacia la boca.
		const gx = -p.side * HL, mo = mouthOf(-p.side);
		const tg = V.unit({ x: gx - p.x, z: mo.z - p.z });
		if (Math.acos(clamp(V.dot(V.unit(d), tg), -1, 1)) < ARC.Shot.autoAimDeg * RAD) d = V.unit({ x: lerp(d.x, tg.x, 0.6), z: lerp(d.z, tg.z, 0.6) });
		d = V.unit(d);
		const speed = s.speed * this.bm.speed, pitch = s.pitch * RAD;
		for (const side of ['L', 'R']) if (p.hands[side].kind === 'Balon') p.hands[side].kind = 'Libre';
		b.holder = null;
		b.x = p.x + d.x * (BR + 1.6); b.z = p.z + d.z * (BR + 1.6); b.y = Math.max(b.y, BR + 1.2);
		b.vx = d.x * speed * Math.cos(pitch) + p.vx * 0.2; b.vz = d.z * speed * Math.cos(pitch) + p.vz * 0.2; b.vy = speed * Math.sin(pitch);
		b.lastTouch = p; b.passer = null; b.noPickup[p.id] = this.t + 0.4; b.shotBy = p; b.shotAt = this.t;
		p.regrabUntil = this.t + 0.4;
		this.shotBoostUntil = this.t + 1.2; // un tiro fuerte puede superar la velocidad máxima normal un momento
		if (supershot) { p.superShotUntil = 0; b.fireUntil = this.t + 1.5; }
		p.fa = Math.atan2(d.z, d.x);
		p.stats.shots++;
		this.emit('shot', { p, f: s.f, speed, supershot, x: p.x, z: p.z });
		return true;
	},

	// ── Pase directo al compañero mejor colocado ─────────────────────────
	passDirect(p, toQ) {
		const b = this.ball;
		if (b.holder !== p) return false;
		const P = ARC.Pass, f = { x: p.fx, z: p.fz };
		let best = null, bestS = Infinity, near = null, nearD = Infinity;
		for (const q of this.players) {
			if (q.team !== p.team || q === p || q.state === 'Expulsado' || q.down) continue;
			const dx = q.x - p.x, dz = q.z - p.z, d = hyp(dx, dz);
			if (d < 1e-3 || d > P.maxRange * KX) continue;
			if (d < nearD) { near = q; nearD = d; }
			const ang = Math.acos(clamp((dx * f.x + dz * f.z) / d, -1, 1)) / RAD;
			if (ang <= P.coneDeg && ang + d * 0.3 < bestS) { best = q; bestS = ang + d * 0.3; }
		}
		const q = toQ && !toQ.down && toQ.state !== 'Expulsado' ? toQ : best || near;
		if (!q) return false;
		const tx = q.x + q.vx * P.lead - p.x, tz = q.z + q.vz * P.lead - p.z, dist = hyp(tx, tz);
		const d = V.unit({ x: tx, z: tz });
		const flight = clamp(dist / P.speed, 0.25, 1.4);
		const vy = (GRAV * this.gMul * this.bm.gravity) * flight / 2 * 0.6;
		for (const side of ['L', 'R']) if (p.hands[side].kind === 'Balon') p.hands[side].kind = 'Libre';
		b.holder = null;
		b.x = p.x + d.x * (BR + 1.6); b.z = p.z + d.z * (BR + 1.6); b.y = Math.max(b.y, BR + 1);
		b.vx = d.x * dist / flight; b.vz = d.z * dist / flight; b.vy = vy;
		b.lastTouch = p; b.passer = p; b.noPickup[p.id] = this.t + 0.4; p.regrabUntil = this.t + 0.4;
		q.passIncoming = this.t + flight + 0.6;
		p.stats.passes++; this.log.passes++;
		p.fa = Math.atan2(d.z, d.x);
		this.emit('pass', { p, q, direct: true });
		return true;
	},
	humanPass() {
		const p = this.human;
		if (!p || !this.playing) return;
		if (this.ball.holder === p) { this.passDirect(p); return; }
		this.requestPass(p);
	},
	// [P-59] «¡Pásamela!»: sin balón, el botón Pasar pide el pase al compañero bot que lo lleva (si estás a tiro).
	requestPass(p) {
		const h = this.ball.holder;
		if (!h || h === p || h.team !== p.team || !h.brain || p.down) return false;
		if (V.dist(h, p) > ARC.Pass.maxRange * KX || (p.passAskAt && this.t - p.passAskAt < 1)) return false;
		p.passAskAt = this.t;
		h.brain.passTo = { q: p, at: this.t + Math.max(0.15, h.level.reaction * 0.6) };
		this.emit('passRequest', { p, from: h });
		return true;
	},

	// ── Aventar: lanza al compañero (catapulta) o avienta al rival que tienes agarrado ──
	humanHurlDown() {
		const p = this.human;
		if (!p || !this.playing) return;
		for (const s of ['L', 'R']) {
			const h = p.hands[s];
			if (h.kind === 'Rival' && h.target) { this.hurlRival(p, h.target); return; }
		}
		if (p.catapult) return;
		let best = null, bd = 7;
		for (const q of this.players) {
			if (q.team !== p.team || q === p || q.down || q.state === 'Expulsado') continue;
			const d = V.dist(p, q);
			if (d < bd) { best = q; bd = d; }
		}
		if (best && this.startCatapult(p, best)) { p.throwStart = this.t; this.hurlCharging = true; }
	},
	humanHurlUp() {
		const p = this.human;
		if (!p || !this.hurlCharging) return;
		this.hurlCharging = false;
		if (p.catapult && p.catapult.role === 'launcher') this.launchSession(p.catapult.session, p.fx, p.fz, this.humanPitch || 40);
		p.throwStart = null;
	},
	hurlRival(p, q) {
		this.releaseAll(p, false);
		const T = ARC.Throw;
		this.knockDown(q, p.fx * T.rivalSpeed, p.fz * T.rivalSpeed, 0.8, p, 'aventado');
		q.vy = T.rivalUp; q.y = Math.max(q.y, 0.1);
		this.emit('hurl', { p, q });
	},

	// ── Balón que cambia y campo con vida ──────────────────────────────
	arcadeStep(dt) {
		const t = this.t;
		if (this.playing) {
			// Cambios del balón.
			const M = ARC.BallMutators, mu = this.mut;
			if (mu.name && t >= mu.until) { mu.last = mu.name; mu.name = null; this.applyMutator(null); this.emit('mutatorEnd', {}); }
			if (!mu.name && !mu.pending && t >= mu.next - M.Warning) {
				const opts = M.Order.filter((n) => n !== mu.last);
				mu.pending = opts[Math.floor(this.rng() * opts.length)];
				this.emit('mutatorWarn', { name: mu.pending, label: M.List[mu.pending].label });
			}
			if (mu.pending && t >= mu.next) {
				mu.name = mu.pending; mu.pending = null; mu.until = t + M.Duration;
				mu.next = t + M.Duration + lerp(M.Every[0], M.Every[1], this.rng());
				this.applyMutator(mu.name);
				this.emit('mutator', { name: mu.name, label: M.List[mu.name].label });
			}
			// Eventos del campo.
			const E = ARC.ArenaEvents, ev = this.evt;
			if (ev.name && t >= ev.until) { this.endEvent(); }
			if (!ev.name && !ev.pending && t >= ev.next - E.Warning) {
				const opts = E.Order.filter((n) => n !== ev.last);
				ev.pending = opts[Math.floor(this.rng() * opts.length)];
				this.emit('eventWarn', { name: ev.pending, label: E.List[ev.pending].label });
			}
			if (ev.pending && t >= ev.next) this.startEvent(ev.pending);
		}
		const ev = this.evt;
		if (ev.name === 'PorteriaMovil') {
			const W = ARC.ArenaEvents.List.PorteriaMovil, room = HW - W.width / 2, k = clamp((t - ev.t0) / 1, 0, 1);
			const off = room * Math.sin(2 * Math.PI * (t - ev.t0) / W.period) * k;
			MOUTH['-1'].hw = MOUTH['1'].hw = lerp(GW, W.width / 2, k);
			MOUTH['-1'].z = off; MOUTH['1'].z = -off; // simetría por giro de 180°
		}
		if (ev.name === 'Viento' && ev.wind && this.playing) {
			const b = this.ball, F2 = ev.wind.force;
			if (!b.holder) { b.vx += ev.wind.x * F2 * dt; b.vz += ev.wind.z * F2 * dt; }
			for (const p of this.players) if (!p.down && p.y === 0 && p.state !== 'Expulsado') { p.vx += ev.wind.x * F2 * 0.25 * dt; p.vz += ev.wind.z * F2 * 0.25 * dt; }
		}
		// Obstáculos: cuerpos y balón rebotan.
		for (const o of ev.obstacles) {
			for (const p of this.players) {
				const dx = p.x - o.x, dz = p.z - o.z, d = hyp(dx, dz), R = o.r + 1.3;
				if (d < R && d > 1e-6 && p.y < o.h) { p.x = o.x + dx / d * R; p.z = o.z + dz / d * R; const vn = p.vx * dx / d + p.vz * dz / d; if (vn < 0) { p.vx -= 1.6 * vn * dx / d; p.vz -= 1.6 * vn * dz / d; } }
			}
			const b = this.ball, dx = b.x - o.x, dz = b.z - o.z, d = hyp(dx, dz), R = o.r + BR;
			if (!b.holder && d < R && d > 1e-6 && b.y - BR < o.h) {
				b.x = o.x + dx / d * R; b.z = o.z + dz / d * R;
				const vn = b.vx * dx / d + b.vz * dz / d;
				if (vn < 0) { b.vx -= 2 * vn * dx / d; b.vz -= 2 * vn * dz / d; this.emit('bumper', { o }); }
			}
		}
		// Estadios nuevos: aceleradores (Discoteca) y géiseres (Volcán).
		for (const pad of this.pads) for (const p of this.players) if (p.y === 0 && !p.down && hyp(p.x - pad.x, p.z - pad.z) < pad.r) { if (p.boostUntil < t) this.emit('boostPad', { p }); p.boostUntil = t + pad.dur; }
		if (this.geysers.length && this.playing) {
			const g0 = this.geysers[0], k = Math.floor(t / g0.period);
			if (t >= (k + 1) * g0.period - g0.warning && this.geyserT.warn !== k) { this.geyserT.warn = k; this.emit('geyserWarn', {}); }
			if (k >= 1 && this.geyserT.fire !== k && t - k * g0.period < 0.3) {
				this.geyserT.fire = k;
				for (const g of this.geysers) {
					for (const p of this.players) if (hyp(p.x - g.x, p.z - g.z) < g.r + 1 && p.state !== 'Expulsado') { this.releaseAll(p, true); p.vy = g.up * Math.sqrt(this.gMul); p.y = Math.max(p.y, 0.1); p.state = 'Lanzado'; p.stateT = 0; }
					const b = this.ball;
					if (hyp(b.x - g.x, b.z - g.z) < g.r + BR) { if (b.holder) this.detachBall(0, 0, 0); b.vy = g.up * 0.9; }
				}
				this.emit('geyser', {});
			}
		}
		// Imán (Organizador): atrae el balón suelto.
		for (const p of this.players) {
			if (this.abilityActive(p, 'Iman') && !this.ball.holder) {
				const A = ARC.Abilities.Iman, b = this.ball, dx = p.x - b.x, dz = p.z - b.z, d = hyp(dx, dz);
				if (d < A.radius && d > 2) { b.vx = lerp(b.vx, dx / d * A.pull, 0.12); b.vz = lerp(b.vz, dz / d * A.pull, 0.12); b.vy = Math.max(b.vy, 2); }
			}
			// Imparable (Tanque): arrolla a los rivales con los que choca.
			if (this.abilityActive(p, 'Imparable')) {
				for (const q of this.players) {
					if (q.team === p.team || q.down || q.state === 'Expulsado' || this.isProtected(q)) continue;
					const dx = q.x - p.x, dz = q.z - p.z, d = hyp(dx, dz);
					if (d < 2.8 && d > 0.01 && p.speed > 6) this.knockDown(q, dx / d * ARC.Abilities.Imparable.knock, dz / d * ARC.Abilities.Imparable.knock, 0.7, p, 'arrollado');
				}
			}
			// Portero gigante: tapa más portería (el balón rebota en un cuerpo el doble de grande).
			if (this.abilityActive(p, 'Gigante')) {
				const b = this.ball, dx = b.x - p.x, dz = b.z - p.z, d = hyp(dx, dz), R = BR + C.Body.RootCapsule.radius * 2.2;
				if (!b.holder && d < R && d > 1e-4 && b.y < 12) {
					b.x = p.x + dx / d * R; b.z = p.z + dz / d * R;
					const vn = b.vx * dx / d + b.vz * dz / d;
					if (vn < 0) { b.vx -= 1.8 * vn * dx / d; b.vz -= 1.8 * vn * dz / d; p.stats.saves++; b.shotBy = null; this.emit('save', { p }); }
				}
			}
		}
	},
	applyMutator(name) {
		const m = name ? ARC.BallMutators.List[name] : null;
		this.bm = { scale: (m && m.scale) || 1, speed: (m && m.speed) || 1, gravity: (m && m.gravity) || 1, restitution: m && m.restitution !== undefined ? m.restitution : null, damping: (m && m.damping) || 1 };
		BR = (C.Ball.Diameter / 2) * this.bm.scale;
		const b = this.ball;
		if (b && !b.holder) b.y = Math.max(b.y, BR);
	},
	startEvent(name) {
		const E = ARC.ArenaEvents, ev = this.evt, D = E.List[name];
		ev.name = name; ev.pending = null; ev.t0 = this.t; ev.until = this.t + D.duration;
		ev.next = this.t + D.duration + lerp(E.Every[0], E.Every[1], this.rng());
		ev.obstacles = [];
		if (name === 'Obstaculos') {
			const n = Math.floor(D.count / 2);
			for (let i = 0; i < n; i++) {
				const x = (12 + this.rng() * (HL - 30)) * (this.rng() < 0.5 ? 1 : -1), z = (this.rng() * 2 - 1) * (HW - 10);
				ev.obstacles.push({ x, z, r: D.radius, h: D.height }, { x: -x, z: -z, r: D.radius, h: D.height }); // simétricos
			}
		}
		if (name === 'Viento') { const a = this.rng() < 0.5 ? Math.PI / 2 : -Math.PI / 2; ev.wind = { x: Math.cos(a), z: Math.sin(a), force: D.force }; } // de banda a banda: neutral con las porterías
		this.emit('arenaEvent', { name, label: D.label });
	},
	endEvent() {
		const ev = this.evt;
		ev.last = ev.name; ev.name = null; ev.obstacles = []; ev.wind = null;
		MOUTH['-1'].z = MOUTH['1'].z = 0; MOUTH['-1'].hw = MOUTH['1'].hw = GW;
		this.emit('arenaEventEnd', {});
	},

	// ── Bots: tiran, pasan y usan su habilidad ──────────────────────────
	keeperIntercept(p) {
		const b = this.ball, side = p.side, lineX = side * (HL - 2);
		const vToward = b.vx * side;
		if (vToward < 12 || (lineX - b.x) * side < 0) return false;
		const tc = (lineX - b.x) / b.vx;
		if (tc <= 0 || tc > 1.6) return false;
		const mo = mouthOf(side), g = GRAV * this.gMul * this.bm.gravity;
		const zc = b.z + b.vz * tc, yc = b.y + b.vy * tc - 0.5 * g * tc * tc;
		if (Math.abs(zc - mo.z) > mo.hw + 6 || yc > F.GoalHeight + 4) return false;
		const err = (p.level.aimErrorDeg || 8) * 0.12 * (p.cor % 2 ? 1 : -1);
		const target = { x: side * (HL - 4), z: clamp(zc + err, mo.z - mo.hw + 2, mo.z + mo.hw - 2) };
		this.steer(p, target, true);
		if (yc > 7 && V.dist(p, target) < 9 && p.state === 'Erguido' && p.y === 0 && !p.pinned) { p.vy = C.Body.JumpPower; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
		return true;
	},
	arcadeBots() {
		const b = this.ball;
		for (const p of this.players) {
			if (!p.brain || p.down || p.state === 'Expulsado' || !this.playing) continue;
			const gx = -p.side * HL, dGoal = hyp(gx - p.x, mouthOf(-p.side).z - p.z);
			const holder = b.holder;
			// [P-60] Portero bot: si el balón vuela hacia su portería, va al punto por donde cruzará la línea
			// (dentro de la boca) y salta si llega alto. Reacciona según su nivel (aimErrorDeg = imprecisión).
			if (p.role === 'Ancla' && !holder && this.keeperIntercept(p)) continue;
			// «¡Pásamela!»: el compañero que lleva el balón atiende la petición tras su tiempo de reacción.
			if (p.brain.passTo) {
				const rq = p.brain.passTo;
				if (holder !== p || this.t > rq.at + 1.5) p.brain.passTo = null;
				else if (this.t >= rq.at) { p.brain.passTo = null; if (this.passDirect(p, rq.q)) continue; }
			}
			// Tiro: con el balón y a tiro de portería.
			if (holder === p) {
				if (p.shootStart === null && dGoal < 46 + 10 * KX && this.rng() < 0.05) p.shootStart = this.t;
				if (p.shootStart !== null && this.t - p.shootStart >= clamp(dGoal / 60, 0.15, 1.1)) {
					const tg = V.unit({ x: gx - p.x, z: mouthOf(-p.side).z + (this.rng() * 2 - 1) * mouthOf(-p.side).hw * 0.6 - p.z });
					const aimErr = (p.level.aimErrorDeg || 6) * RAD * (this.rng() * 2 - 1), ca = Math.cos(aimErr), sa = Math.sin(aimErr);
					this.shoot(p, this.t - p.shootStart, { x: tg.x * ca - tg.z * sa, z: tg.x * sa + tg.z * ca });
					p.shootStart = null;
				}
			} else p.shootStart = null;
			if (!p.ab || this.t < p.ab.readyAt || this.rng() > 0.08) continue;
			const name = p.ab.name;
			const rivalCarrier = holder && holder.team !== p.team ? holder : null;
			const dBall = V.dist(p, b);
			const ownGoal = { x: p.side * HL, z: 0 };
			let use = false;
			if (name === 'Gigante') use = !holder || rivalCarrier ? V.dist(b, ownGoal) < 26 && b.vx * p.side > 4 || (rivalCarrier && V.dist(rivalCarrier, ownGoal) < 24) : false;
			else if (name === 'PlacajeArea') use = !!rivalCarrier && V.dist(p, rivalCarrier) < ARC.Abilities.PlacajeArea.radius * 0.8;
			else if (name === 'Turbo') use = holder === p || (!holder && dBall > 14 && dBall < 40);
			else if (name === 'Imparable') use = holder === p && dGoal < 60;
			else if (name === 'Iman') use = !holder && dBall < ARC.Abilities.Iman.radius && dBall > 6;
			else if (name === 'Supertiro') use = holder === p && dGoal < 50;
			else if (name === 'Supersalto') use = !holder && b.y > 10 && dBall < 12;
			if (use) this.useAbility(p);
		}
	},
});
