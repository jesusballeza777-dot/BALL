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
// ── [U-07] Port de ArcadeRules: tiros con estilo, porterías que cambian, despeje, reparto y retos de cancha ──
const STY = ARC.ShotStyle, CLR = ARC.Clearance, SPC = ARC.Spacing, FCH = ARC.FieldChallenges;
function shotQuality(charge) {
	const f = charge / ARC.Shot.chargeTime;
	if (f >= STY.perfectFrom && f <= STY.perfectTo) return 'perfecto';
	if (charge > ARC.Shot.chargeTime + STY.overHold) return 'sobrecarga';
	return 'normal';
}
function styleShot(charge, role, supershot, ctx) {
	const quality = shotQuality(charge);
	const firstTime = !!(ctx && ctx.firstTime), volley = !!(ctx && ctx.airborne);
	const s = arcadeShot(firstTime ? Math.max(charge, STY.firstTimeMinCharge * ARC.Shot.chargeTime) : charge, role, supershot);
	if (quality === 'perfecto') s.speed *= STY.perfectMult;
	if (firstTime) s.speed *= STY.firstTimeMult;
	if (volley) { s.speed *= STY.volleyMult; s.pitch = Math.max(0, s.pitch - STY.volleyPitchDeg); }
	return Object.assign(s, { quality, firstTime, volley, errorDeg: quality === 'sobrecarga' ? STY.overErrorDeg : 0 });
}
function curveAccel(d, inp) { const side = clamp(d.x * inp.z - d.z * inp.x, -1, 1), a = STY.curveAccel * side; return { ax: -d.z * a, az: d.x * a, side }; }
function goalSize(variant, side, leaderSide, maxHalf) {
	const V = ARC.ArenaEvents.List.PorteriaTamano.Variants;
	let v = V[variant], w = 1, h = 1;
	if (variant === 'Lider') { if (leaderSide === null) { w = V.Gigantes.width; h = V.Gigantes.height; } else if (side === leaderSide) { w = v.width; h = v.height; } else { w = v.loserWidth; h = v.loserHeight; } }
	else if (v) { w = v.width; h = v.height; }
	return { hw: Math.min(GW * w, maxHalf), h: F.GoalHeight * h };
}
function clearanceTarget(k, mates, rivals, halfWidth) {
	const fwd = -k.side;
	let best = null, bestAdv = -Infinity;
	for (const m of mates) {
		const adv = (m.x - k.x) * fwd;
		if (adv < CLR.passMinAdvance * KX || adv > ARC.Pass.maxRange * 1.6 * KX) continue;
		if (rivals.some((r) => hyp(r.x - m.x, r.z - m.z) < CLR.openRadius)) continue;
		if (adv > bestAdv) { best = m; bestAdv = adv; }
	}
	if (best) return { kind: 'pase', q: best };
	let left = 0, right = 0;
	for (const r of rivals) if ((r.x - k.x) * fwd > 0) { if (r.z < 0) left++; else right++; }
	const sz = left < right ? -1 : right < left ? 1 : k.z < 0 ? -1 : 1;
	return { kind: 'despeje', x: k.x + fwd * 60 * KX, z: sz * halfWidth * CLR.sideZ };
}
function ringHit(prevX, b, ring, r) { return (prevX - ring.x) * (b.x - ring.x) <= 0 && prevX !== b.x && hyp(b.y - ring.y, b.z - ring.z) <= r; }
function dianaHit(b, br, tg, r) { return Math.abs(b.z) + br >= HW - 0.5 && Math.sign(b.z) === Math.sign(tg.z) && hyp(b.x - tg.x, b.y - tg.y) <= r + br; }

Object.assign(Sim.prototype, {
	arcadeInit() {
		this.bm = { scale: 1, speed: 1, gravity: 1, restitution: null, damping: 1 };
		this.gMul = 1;
		const st = C.Stadiums[this.opts.stadium];
		for (const e of (st && st.elements) || []) if (e.kind === 'Gravedad') this.gMul = e.gravity;
		this.mut = { name: null, until: 0, next: ARC.BallMutators.FirstAt, pending: null, last: null };
		this.evt = { name: null, until: 0, next: ARC.ArenaEvents.FirstAt, pending: null, last: null, obstacles: [], wind: null, t0: 0 };
		this.shotBoostUntil = 0;
		this.fc = { name: null, until: 0, next: FCH.FirstAt, pending: null, last: null, data: null };
		this.passChain = { team: null, n: 0 };
		this.pads = []; this.geysers = []; this.geyserT = {};
		for (const e of (st && st.elements) || []) {
			if (e.kind === 'Acelerador') this.pads = e.pads.map((at) => Object.assign({ r: e.radius, boost: e.boost, dur: e.duration }, Stadium.toLocal(at)));
			if (e.kind === 'Geiser') this.geysers = e.geysers.map((at) => Object.assign({ r: e.radius, up: e.up, period: e.period, warning: e.warning }, Stadium.toLocal(at)));
		}
		for (const p of this.players) { p.ab = { activeUntil: -1e9, readyAt: 0, name: abilityOf(p.role) }; p.boostUntil = 0; p.shootStart = null; p.superShotUntil = 0; }
		this.resetMouths();
		BR = C.Ball.Diameter / 2;
	},
	resetMouths() { for (const k of ['-1', '1']) { MOUTH[k].z = 0; MOUTH[k].hw = GW; MOUTH[k].h = F.GoalHeight; } },
	// [U-07] Quien recibe un pase puede tirar «de primera»; la cadena de pases cuenta para el reto «Pases».
	arcadeAttach(p, passer) {
		if (passer && passer !== p && passer.team === p.team) {
			p.recvAt = this.t;
			const pc = this.passChain;
			if (pc.team === p.team) pc.n++; else { pc.team = p.team; pc.n = 1; }
			if (this.fc && this.fc.name === 'Pases' && pc.n >= FCH.List.Pases.count) this.fcComplete(p.team);
		} else if (!this.passChain.team || this.passChain.team !== p.team) { this.passChain.team = p.team; this.passChain.n = 0; }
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
		if (this.inClearZone(p) && this.ball.holder === p) { this.clearBall(p, charge, charge < 0.25 ? null : { x: p.fx, z: p.fz }); return; }
		this.shoot(p, charge);
	},
	shotCharge(p) { return p && p.shootStart !== null ? clamp((this.t - p.shootStart) / ARC.Shot.chargeTime, 0, 1) : 0; },
	shoot(p, charge, dirOverride) {
		const b = this.ball;
		if (b.holder !== p) return false;
		const supershot = p.superShotUntil > this.t;
		// [U-07] Tiro perfecto / sobrecarga, de primera (tras recibir un pase) y volea (en el aire).
		const s = styleShot(charge, p.role, supershot, { firstTime: p.recvAt !== undefined && this.t - p.recvAt <= STY.firstTimeWindow, airborne: p.y > 1 });
		let d = dirOverride || { x: p.fx, z: p.fz };
		// Ayuda de puntería: si miras más o menos a la portería rival, el tiro se corrige hacia la boca.
		// Con el tiro perfecto, la ayuda es mayor y apunta al palo lejos del portero.
		const gx = -p.side * HL, mo = mouthOf(-p.side);
		let tz = mo.z;
		if (s.quality === 'perfecto') {
			const keeper = this.players.find((q) => q.team !== p.team && q.role === 'Ancla' && q.state !== 'Expulsado');
			const away = keeper ? (keeper.z > mo.z ? -1 : 1) : (p.z > mo.z ? -1 : 1);
			tz = mo.z + away * mo.hw * 0.65;
		}
		const tg = V.unit({ x: gx - p.x, z: tz - p.z });
		if (Math.acos(clamp(V.dot(V.unit(d), tg), -1, 1)) < ARC.Shot.autoAimDeg * RAD) { const k = s.quality === 'perfecto' ? STY.perfectAim : 0.6; d = V.unit({ x: lerp(d.x, tg.x, k), z: lerp(d.z, tg.z, k) }); }
		if (s.errorDeg) { const e = s.errorDeg * RAD * (this.rng() < 0.5 ? -1 : 1) * (0.6 + this.rng() * 0.4), c = Math.cos(e), sn = Math.sin(e); d = { x: d.x * c - d.z * sn, z: d.x * sn + d.z * c }; }
		d = V.unit(d);
		// Efecto: el movimiento lateral al soltar curva el balón.
		const inp = p.in || { dx: 0, dz: 0 }, cv = curveAccel(d, { x: inp.dx || 0, z: inp.dz || 0 });
		this.launchBall(p, d, s.speed * this.bm.speed, s.pitch);
		b.shotBy = p; b.shotAt = this.t;
		b.curve = Math.abs(cv.side) > 0.25 ? { ax: cv.ax, az: cv.az, until: this.t + STY.curveTime } : null;
		this.shotBoostUntil = this.t + 1.2; // un tiro fuerte puede superar la velocidad máxima normal un momento
		if (supershot) { p.superShotUntil = 0; b.fireUntil = this.t + 1.5; }
		if (s.quality === 'perfecto') b.fireUntil = Math.max(b.fireUntil || 0, this.t + 0.8);
		p.recvAt = undefined;
		p.stats.shots++;
		this.emit('shot', { p, f: s.f, speed: s.speed * this.bm.speed, supershot, x: p.x, z: p.z, quality: s.quality, firstTime: s.firstTime, volley: s.volley, curve: !!b.curve });
		return true;
	},
	// Suelta el balón con dirección, velocidad y ángulo (tiros y despejes).
	launchBall(p, d, speed, pitchDeg) {
		const b = this.ball, pitch = pitchDeg * RAD;
		for (const side of ['L', 'R']) if (p.hands[side].kind === 'Balon') p.hands[side].kind = 'Libre';
		b.holder = null;
		b.x = p.x + d.x * (BR + 1.6); b.z = p.z + d.z * (BR + 1.6); b.y = Math.max(b.y, BR + 1.2);
		b.vx = d.x * speed * Math.cos(pitch) + p.vx * 0.2; b.vz = d.z * speed * Math.cos(pitch) + p.vz * 0.2; b.vy = speed * Math.sin(pitch);
		b.lastTouch = p; b.passer = null; b.noPickup[p.id] = this.t + 0.4; b.curve = null;
		p.regrabUntil = this.t + 0.4;
		p.fa = Math.atan2(d.z, d.x);
	},
	// ── [U-07] Despeje del portero: aleja el peligro ────────────────────
	inClearZone(p) { return p.role === 'Ancla' && Math.abs(p.x - p.side * HL) <= CLR.zoneDepth * Math.max(1, KX * 0.75); },
	clearBall(p, charge, dirOverride) {
		const b = this.ball;
		if (b.holder !== p) return false;
		let kind = 'despeje', d, f;
		if (dirOverride) { d = V.unit(dirOverride); f = clamp(charge / ARC.Shot.chargeTime, 0, 1); }
		else {
			const mates = this.players.filter((q) => q.team === p.team && q !== p && !q.down && q.state !== 'Expulsado');
			const rivals = this.players.filter((q) => q.team !== p.team && q.state !== 'Expulsado');
			const tg = clearanceTarget(p, mates, rivals, HW);
			if (tg.kind === 'pase' && this.passDirect(p, tg.q)) { this.emit('clearance', { p, kind: 'pase', q: tg.q }); return true; }
			d = V.unit({ x: tg.x - p.x, z: tg.z - p.z }); f = 0.6 + this.rng() * 0.4;
		}
		if (d.x * -p.side < 0.2) d = V.unit({ x: -p.side * 0.6, z: d.z || (p.z < 0 ? -0.5 : 0.5) }); // nunca hacia su propia portería
		this.launchBall(p, d, lerp(CLR.speedMin, CLR.speedMax, f) * Math.sqrt(KX) * this.bm.speed, lerp(CLR.pitchMinDeg, CLR.pitchMaxDeg, f));
		this.shotBoostUntil = this.t + 1.2;
		this.emit('clearance', { p, kind });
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
			// [U-07] Retos de la cancha.
			const fc = this.fc;
			if (fc.name && t >= fc.until) { this.emit('fieldChallengeEnd', { name: fc.name, done: false }); this.fcEnd(); }
			if (!fc.name && !fc.pending && t >= fc.next - FCH.Warning) {
				const opts = FCH.Order.filter((n) => n !== fc.last);
				fc.pending = opts[Math.floor(this.rng() * opts.length)];
				this.emit('fieldChallengeWarn', { name: fc.pending, label: FCH.List[fc.pending].label });
			}
			if (fc.pending && t >= fc.next) this.fcStart(fc.pending);
			if (fc.name) this.fcStep(dt);
		}
		// [U-07] Efecto del balón: curva mientras vuela.
		const bl = this.ball;
		if (bl.curve) { if (bl.holder || t > bl.curve.until) bl.curve = null; else { bl.vx += bl.curve.ax * dt; bl.vz += bl.curve.az * dt; } }
		this.fcPrevX = bl.x;
		const ev = this.evt;
		if (ev.name === 'PorteriaMovil') {
			const W = ARC.ArenaEvents.List.PorteriaMovil, room = HW - W.width / 2, k = clamp((t - ev.t0) / 1, 0, 1);
			const off = room * Math.sin(2 * Math.PI * (t - ev.t0) / W.period) * k;
			MOUTH['-1'].hw = MOUTH['1'].hw = lerp(GW, W.width / 2, k);
			MOUTH['-1'].z = off; MOUTH['1'].z = -off; // simetría por giro de 180°
		}
		if (ev.name === 'PorteriaTamano') {
			const W = ARC.ArenaEvents.List.PorteriaTamano, k = clamp((t - ev.t0) / W.grow, 0, 1);
			const lead = this.score.A === this.score.B ? null : sideOf(this.score.A > this.score.B ? 'A' : 'B');
			for (const sx of [-1, 1]) {
				const g = goalSize(ev.variant, sx, lead, HW - 1), m = mouthOf(sx);
				m.hw = lerp(GW, g.hw, k); m.h = lerp(F.GoalHeight, g.h, k); m.z = 0;
			}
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
		if (name === 'PorteriaTamano') {
			const V = D.Variants, lead = this.score.A !== this.score.B;
			const opts = D.Order.filter((v) => v !== 'Lider' || lead);
			ev.variant = opts[Math.floor(this.rng() * opts.length)];
			this.emit('arenaEvent', { name, label: V[ev.variant].label, variant: ev.variant });
			return;
		}
		if (name === 'Viento') { const a = this.rng() < 0.5 ? Math.PI / 2 : -Math.PI / 2; ev.wind = { x: Math.cos(a), z: Math.sin(a), force: D.force }; } // de banda a banda: neutral con las porterías
		this.emit('arenaEvent', { name, label: D.label });
	},
	endEvent() {
		const ev = this.evt;
		ev.last = ev.name; ev.name = null; ev.obstacles = []; ev.wind = null; ev.variant = null;
		this.resetMouths();
		this.emit('arenaEventEnd', {});
	},

	// ── [U-07] Retos de la cancha ───────────────────────────────────────
	fcStart(name) {
		const fc = this.fc, D = FCH.List[name], r = () => this.rng();
		fc.name = name; fc.pending = null; fc.t0 = this.t; fc.until = this.t + FCH.Duration;
		fc.next = this.t + FCH.Duration + lerp(FCH.Every[0], FCH.Every[1], r());
		const x = (r() * 2 - 1) * HL * 0.5, z = (r() * 2 - 1) * (HW - 14);
		if (name === 'Aro') fc.data = { x, y: D.height, z, r: D.radius };
		else if (name === 'Zona') fc.data = { x, z, r: D.radius * Math.sqrt(KX), prog: { A: 0, B: 0 } };
		else if (name === 'Diana') fc.data = { x: (r() * 2 - 1) * HL * 0.6, y: D.height, z: (r() < 0.5 ? -1 : 1) * HW, r: D.radius };
		else { fc.data = {}; this.passChain = { team: null, n: 0 }; }
		this.emit('fieldChallenge', { name, label: D.label, data: fc.data });
	},
	fcStep(dt) {
		const fc = this.fc, b = this.ball, d = fc.data;
		if (fc.name === 'Aro' && !b.holder && b.lastTouch && this.fcPrevX !== undefined && ringHit(this.fcPrevX, b, d, d.r)) this.fcComplete(b.lastTouch.team);
		else if (fc.name === 'Diana' && !b.holder && b.lastTouch && dianaHit(b, BR, d, d.r)) this.fcComplete(b.lastTouch.team);
		else if (fc.name === 'Zona') {
			const h = b.holder, inside = h && hyp(h.x - d.x, h.z - d.z) <= d.r;
			for (const tm of ['A', 'B']) d.prog[tm] = inside && h.team === tm ? d.prog[tm] + dt : 0;
			if (inside && d.prog[h.team] >= FCH.List.Zona.hold) this.fcComplete(h.team);
		}
	},
	fcComplete(team) {
		const fc = this.fc;
		if (!fc.name) return;
		const name = fc.name, R = FCH.Reward;
		for (const p of this.players) if (p.team === team && p.state !== 'Expulsado') { if (p.ab) p.ab.readyAt = Math.min(p.ab.readyAt, this.t); p.boostUntil = this.t + R.boost; }
		this.emit('fieldChallengeEnd', { name, done: true, team, data: fc.data });
		this.fcEnd();
	},
	fcEnd() { const fc = this.fc; fc.last = fc.name; fc.name = null; fc.data = null; },
	// Puntería de un bot hacia un punto a cierta altura: la carga que deja el balón más cerca de esa altura.
	chargeFor(p, tx, tz, ty) {
		const dist = hyp(tx - p.x, tz - p.z), g = GRAV * this.gMul * this.bm.gravity;
		let best = 0.3, err = Infinity;
		for (let c = 0.05; c <= ARC.Shot.chargeTime; c += 0.05) {
			const s = arcadeShot(c, p.role, false), v = s.speed * this.bm.speed, pr = s.pitch * RAD, tt = dist / (v * Math.cos(pr));
			const y = BR + 1.2 + v * Math.sin(pr) * tt - 0.5 * g * tt * tt, e = Math.abs(y - ty);
			if (e < err) { err = e; best = c; }
		}
		return best;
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
		if (Math.abs(zc - mo.z) > mo.hw + 6 || yc > mo.h + 4) return false;
		const err = (p.level.aimErrorDeg || 8) * 0.12 * (p.cor % 2 ? 1 : -1);
		const target = { x: side * (HL - 4), z: clamp(zc + err, mo.z - mo.hw + 2, mo.z + mo.hw - 2) };
		this.steer(p, target, true);
		if (yc > 7 && V.dist(p, target) < 9 && p.state === 'Erguido' && p.y === 0 && !p.pinned) { p.vy = C.Body.JumpPower; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
		return true;
	},
	// [U-07] Que no se amontonen: por equipo, solo `chasers` van a por el balón; el resto guarda su zona
	// (defendiendo, entre el balón y su portería; atacando, abiertos a las bandas para recibir).
	spreadBots() {
		const b = this.ball, set = new Set();
		for (const tm of ['A', 'B']) {
			const list = this.players.filter((q) => q.team === tm && q.role !== 'Ancla' && !q.down && q.state !== 'Expulsado').sort((u, v) => hyp(u.x - b.x, u.z - b.z) - hyp(v.x - b.x, v.z - b.z));
			list.slice(0, SPC.chasers).forEach((q) => set.add(q));
		}
		const lanes = [-1, 1, 0];
		for (const p of this.players) {
			if (!p.brain || set.has(p) || p.role === 'Ancla' || p.down || p.state === 'Expulsado' || b.holder === p) continue;
			const g = p.brain.goal;
			if (g && !['move', 'fetch', 'tackle'].includes(g.kind)) continue;
			const attacking = b.holder && b.holder.team === p.team;
			const ownX = p.side * HL, theirX = -p.side * HL;
			const x = attacking ? lerp(b.x, theirX, SPC.attackMix) : lerp(ownX, b.x, SPC.coverMix);
			const z = clamp(lanes[(p.cor + 2) % 3] * SPC.laneZ * HW * (attacking ? 1.2 : 1) + b.z * 0.3, -HW + 4, HW - 4);
			this.steer(p, { x, z }, attacking);
		}
	},
	arcadeBots() {
		const b = this.ball;
		if (this.playing) this.spreadBots();
		const fc = this.fc;
		for (const p of this.players) {
			if (!p.brain || p.down || p.state === 'Expulsado' || !this.playing) continue;
			const gx = -p.side * HL, dGoal = hyp(gx - p.x, mouthOf(-p.side).z - p.z);
			const holder = b.holder;
			// [U-07] Portero con el balón en su zona: despeja (antes, si hay un rival encima).
			if (holder === p && p.role === 'Ancla') {
				if (this.inClearZone(p)) {
					if (p.clearAt === undefined) p.clearAt = this.t + lerp(CLR.holdMin, CLR.holdMax, this.rng());
					if (this.players.some((q) => q.team !== p.team && !q.down && V.dist(q, p) < CLR.panicRadius)) p.clearAt = Math.min(p.clearAt, this.t);
					if (this.t >= p.clearAt) { p.clearAt = undefined; this.clearBall(p, 0, null); continue; }
				}
			} else p.clearAt = undefined;
			// [U-07] Retos de la cancha: el que lleva el balón lo intenta si le queda cerca.
			if (holder === p && fc.name && p.role !== 'Ancla') {
				const d = fc.data;
				if (fc.name === 'Zona' && hyp(d.x - p.x, d.z - p.z) < 40 * KX && dGoal > 40) { this.steer(p, d, true); }
				else if ((fc.name === 'Aro' || fc.name === 'Diana') && this.rng() < 0.04) {
					const tx = d.x, tz = fc.name === 'Diana' ? d.z : d.z, dist = hyp(tx - p.x, tz - p.z);
					if (dist > 10 && dist < 38) { this.shoot(p, this.chargeFor(p, tx, tz, d.y), { x: tx - p.x, z: tz - p.z }); continue; }
				} else if (fc.name === 'Pases' && this.rng() < 0.03 && this.passDirect(p)) continue;
			}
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
