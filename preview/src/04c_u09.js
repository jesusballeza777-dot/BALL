// ═══════════════════════════════════════════════════════════════════════════
// [U-09] Balón vivo y campo con mucha más vida (petición del propietario, 30-nov-2026):
// · patada al balón suelto desde cualquier parte (mantener Tiro cerca del balón), balón caliente si se lleva mucho;
// · 4 habilidades por posición (la 1.ª desde el principio, las otras 3 se desbloquean jugando esa posición);
// · artefactos en el campo (tormenta, terremoto, gigante, congelar, turbo);
// · modos del campo nuevos (lava, terremoto, dos balones, cañones, tormenta, hielo, cintas);
// · elementos fijos: cañones en las esquinas, setas de pinball, placas de turbo y saque desde el cielo;
// · pase apuntado con parábola y distancia.
// Port de Shared/Logic/ArcadeRules.luau (funciones U-09) con los valores de Config.Arcade.
// ═══════════════════════════════════════════════════════════════════════════
const AB = ARC.Abilities, ART = ARC.Artifacts, FF = ARC.FieldFeatures, AEV = ARC.ArenaEvents.List, AIM = ARC.AimPass;
const abilitiesOf = (role) => ((ARC.Positions[role] || {}).abilities || [abilityOf(role)]).slice(0, 4);
// Cuántas habilidades tiene desbloqueadas quien ha jugado `plays` partidos en esa posición (al menos la primera).
function unlockedAbilities(plays) { let n = 0; for (const k of ARC.AbilityUnlock) if ((plays || 0) >= k) n++; return Math.max(1, n); }
// Partidos que faltan para la siguiente (o null si ya están todas).
function nextUnlockAt(plays) { for (const k of ARC.AbilityUnlock) if ((plays || 0) < k) return k; return null; }
const passPower = (role) => ARC.PassPowerMult[role] || 1;
function aimPassDistance(hold, role) { const f = clamp(hold / AIM.fillTime, 0, 1); return lerp(AIM.minRange, AIM.maxRange * passPower(role), f); }
// Velocidad de salida para que el balón caiga a (dx, dz) con una parábola de altura apex·d, teniendo en cuenta el
// frenado del aire k (v(t) = v0·e^(−k t) ⇒ distancia = v0 (1 − e^(−k T)) / k).
function lobVelocity(dx, dz, g, k) {
	const d = Math.max(1e-3, hyp(dx, dz)), h = Math.max(AIM.apexMin, AIM.apex * d);
	const vy = Math.sqrt(2 * g * h), T = (2 * vy) / g;
	const vh = k > 1e-6 ? (d * k) / (1 - Math.exp(-k * T)) : d / T;
	return { vx: (dx / d) * vh, vz: (dz / d) * vh, vy, T, h };
}
// Patada al balón suelto: más carga = más fuerte y más alta.
function kickSpeed(charge, role) {
	const f = clamp(charge / ARC.Shot.chargeTime, 0, 1);
	return { f, speed: lerp(BF.kickSpeedMin, BF.kickSpeedMax, f) * (ARC.ShotPowerMult[role] || 1), pitch: lerp(BF.kickPitchMinDeg, BF.kickPitchMaxDeg, f) };
}
const inKickReach = (p, o, reach, height) => hyp(o.x - p.x, o.z - p.z) - (o.r || BR) <= reach && o.y - (o.r || BR) <= p.y + height && o.y + (o.r || BR) >= p.y - 1;
const OLD_BOT_ABILITIES = new Set(['Gigante', 'PlacajeArea', 'Turbo', 'Imparable', 'Iman', 'Supertiro', 'Supersalto']);

Object.assign(Sim.prototype, {
	u09Init() {
		const t = this.t, toL = (at) => Stadium.toLocal(at);
		this.bouncyUntil = 0; this.walls = []; this.tramps = []; this.storms = []; this.strikes = []; this.quake = null;
		this.xballs = []; this.lava = []; this.evCannons = []; this.belts = [];
		this.art = { item: null, next: ART.FirstAt, last: null };
		this.features = {
			cannons: FF.Cannons.at.map((at) => Object.assign({ r: FF.Cannons.radius, cd: 0, fixed: true }, toL(at))),
			bumpers: FF.Bumpers.at.map((at) => Object.assign({ r: FF.Bumpers.radius, hit: 0 }, toL(at))),
		};
		for (const at of FF.BoostPads.at) this.pads.push(Object.assign({ r: FF.BoostPads.radius, dur: FF.BoostPads.duration, global: true }, toL(at)));
		const levelName = (lv) => Object.keys(C.Bots.Levels).find((k) => C.Bots.Levels[k] === lv) || 'Boton';
		for (const p of this.players) {
			const all = abilitiesOf(p.role);
			const n = p.human ? clamp(this.opts.abilityCount === undefined ? all.length : this.opts.abilityCount, 1, all.length) : clamp(ARC.BotAbilities[levelName(p.level)] || 2, 1, all.length);
			p.abs = all.slice(0, n).map((name) => ({ name, readyAt: 0 }));
			p.locked = all.slice(n);
			p.ab = p.abs[0]; // compatibilidad: la habilidad principal
			p.act = {}; p.stunUntil = 0; p.kickStart = null; p.passStart = null;
		}
		void t;
		if (this.u12Init) this.u12Init(); // [U-12] obstáculos vivos y carretes
	},
	ballRest() {
		if (this.bm.restitution !== null && this.bm.restitution !== undefined) return this.bm.restitution;
		return this.bouncyUntil > this.t ? AB.Rebote.restitution : BF.restitution;
	},
	abilityActive(p, name) { return !!(p.act && p.act[name] > this.t); },
	isStunned(p) { return p.stunUntil > this.t; },
	// Atraer e Imán terminan cuando el jugador suelta el balón (patada, tiro, pase): si no, se lo devolverían.
	endPull(p) { if (p.act) { p.act.Atraer = 0; p.act.Iman = 0; } },
	shielded(p) {
		for (const q of this.players) if (q.team === p.team && this.abilityActive(q, 'Escudo') && hyp(q.x - p.x, q.z - p.z) <= AB.Escudo.radius) return true;
		return false;
	},
	isProtected(p) { return this.t < p.protectUntil || p.state === 'Levantandose' || this.abilityActive(p, 'Fantasma') || this.shielded(p); },
	speedMult(p) {
		if (this.isStunned(p)) return 0;
		let m = this.fieldSpeed || 1; // [U-12] en las canchas grandes todos corren un poco más
		if (this.abilityActive(p, 'Turbo')) m *= AB.Turbo.speedMult;
		if (p.boostUntil > this.t) m *= FF.BoostPads.mult;
		if (this.abilityActive(p, 'Gigante')) m *= 0.85;
		if (this.abilityActive(p, 'Dash')) m *= AB.Dash.speedMult;
		if (this.abilityActive(p, 'Embestida')) m *= AB.Embestida.speedMult;
		if (this.abilityActive(p, 'Fantasma')) m *= AB.Fantasma.speedMult;
		return m;
	},
	// Un balón muy rápido no se agarra: rebota en el cuerpo (el portero sí lo para; con Atraer, también).
	canCatch(p) {
		if (this.isStunned(p) || p.kickStart !== null && p.kickStart !== undefined) return false;
		if (p.role === 'Ancla' || this.abilityActive(p, 'Atraer') || this.abilityActive(p, 'Iman')) return true;
		const b = this.ball;
		return Math.sqrt(b.vx * b.vx + b.vz * b.vz + b.vy * b.vy) <= BF.catchMaxSpeed;
	},
	stun(q, dur, kind) {
		if (!q || q.state === 'Expulsado' || this.abilityActive(q, 'Fantasma') || this.t < (q.stunImmuneUntil || 0)) return false;
		const b = this.ball;
		if (b.holder === q) { this.detachBall((this.rng() * 2 - 1) * 8, (this.rng() * 2 - 1) * 8, 16); b.noPickup[q.id] = this.t + dur; }
		this.releaseAll(q, true);
		q.stunUntil = Math.max(q.stunUntil || 0, this.t + dur); q.stunKind = kind;
		q.stunImmuneUntil = this.t + dur + 2.5; // nadie encadena aturdimientos: tras uno, 2,5 s de respiro
		q.vx *= 0.2; q.vz *= 0.2;
		this.emit('stun', { p: q, kind, dur });
		return true;
	},
	nearestRival(p, from, range, preferCarrier) {
		const b = this.ball;
		if (preferCarrier && b.holder && b.holder.team !== p.team && hyp(b.holder.x - p.x, b.holder.z - p.z) <= range) return b.holder;
		let best = null, bd = Infinity;
		for (const q of this.players) {
			if (q.team === p.team || q.state === 'Expulsado' || this.isStunned(q)) continue;
			if (hyp(q.x - p.x, q.z - p.z) > range) continue;
			const d = hyp(q.x - from.x, q.z - from.z);
			if (d < bd) { bd = d; best = q; }
		}
		return best;
	},

	// ── Habilidades (4 por posición) ────────────────────────────────────
	useAbility(p, slot) {
		const a = p.abs && p.abs[slot || 0];
		if (!a || this.t < a.readyAt || p.state === 'Expulsado' || p.down || this.isStunned(p)) return false;
		const A = AB[a.name];
		if (!this.abilityEffect(p, a.name, A)) { this.emit('abilityFail', { p, name: a.name }); return false; }
		a.readyAt = this.t + A.cooldown;
		if (A.duration > 0) p.act[a.name] = this.t + A.duration;
		p.stats.abilities++;
		this.emit('ability', { p, name: a.name, slot: slot || 0 });
		return true;
	},
	humanAbility(slot) { if (this.human && this.playing) this.useAbility(this.human, slot || 0); },
	abilityInfo(p) {
		if (!p || !p.abs) return [];
		const out = p.abs.map((a) => ({ name: a.name, ready: AB[a.name].cooldown ? clamp(1 - (a.readyAt - this.t) / AB[a.name].cooldown, 0, 1) : 1, left: Math.max(0, a.readyAt - this.t), active: this.abilityActive(p, a.name), locked: false }));
		for (const n of p.locked || []) out.push({ name: n, ready: 0, left: 0, active: false, locked: true });
		return out;
	},
	abilityEffect(p, name, A) {
		const b = this.ball, t = this.t;
		switch (name) {
			case 'PlacajeArea':
				for (const q of this.players) {
					if (q.team === p.team || q.state === 'Expulsado' || this.isProtected(q) || this.abilityActive(q, 'Imparable')) continue;
					const dx = q.x - p.x, dz = q.z - p.z, d = hyp(dx, dz);
					if (d <= A.radius && d > 0.01) this.knockDown(q, (dx / d) * A.knock, (dz / d) * A.knock, 0.9, p, 'placaje_area');
				}
				return true;
			case 'Supersalto':
				if (p.y === 0 && !p.pinned) { p.vy = C.Body.JumpPower * A.jumpMult; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
				return true;
			case 'Supertiro': p.superShotUntil = t + A.duration; return true;
			case 'Atraer': {
				const h = b.holder;
				if (h && h.team !== p.team && hyp(h.x - p.x, h.z - p.z) <= A.steal) { this.detachBall(0, 0, 8); b.noPickup[h.id] = t + 1; return true; }
				return !h && hyp(b.x - p.x, b.z - p.z) <= A.radius;
			}
			case 'Patadon': {
				const fwd = { x: -p.side, z: 0 };
				let d = { x: p.fx, z: p.fz };
				if (V.dot(d, fwd) < 0.3) d = V.unit({ x: -p.side, z: p.z < 0 ? -0.45 : 0.45 });
				if (b.holder === p) { this.launchBall(p, d, A.speed * this.bm.speed, A.pitchDeg); this.shotBoostUntil = t + 1.2; this.emit('clearance', { p, kind: 'patadon' }); return true; }
				if (!b.holder && inKickReach(p, b, A.reach, 10)) { this.kickLoose(p, ARC.Shot.chargeTime, d, b, { speed: A.speed, pitch: A.pitchDeg, noAim: true }); this.emit('clearance', { p, kind: 'patadon' }); return true; }
				return false;
			}
			case 'Muro': {
				const mo = mouthOf(p.side);
				this.walls.push({ team: p.team, side: p.side, x: p.side * (HL - A.offset), z: mo.z, hw: Math.max(A.width / 2, mo.hw + 2), h: Math.max(A.height, mo.h), until: t + A.duration });
				return true;
			}
			case 'Robo': {
				const h = b.holder;
				if (!h || h.team === p.team || hyp(h.x - p.x, h.z - p.z) > A.range || this.isProtected(h)) return false;
				const u = V.unit({ x: p.x - h.x, z: p.z - h.z });
				p.x = h.x + u.x * 2.6; p.z = h.z + u.z * 2.6; p.fa = Math.atan2(-u.z, -u.x);
				this.detachBall(0, 0, 0); b.noPickup[h.id] = t + 0.8;
				this.attachBall(p, 'R');
				this.stumble(h, 'robo');
				this.emit('steal', { p, q: h });
				return true;
			}
			case 'Congelar': {
				const q = this.nearestRival(p, p, A.range, true);
				return q ? this.stun(q, A.duration, 'hielo') : false;
			}
			case 'Terremoto': {
				let hit = false;
				if (hyp(b.x - p.x, b.z - p.z) <= A.radius) {
					if (b.holder && b.holder.team !== p.team) this.detachBall(0, 0, 0);
					if (!b.holder) { b.vy = Math.max(b.vy, A.up); b.vx += (this.rng() * 2 - 1) * 14; b.vz += (this.rng() * 2 - 1) * 14; hit = true; }
				}
				for (const q of this.players) if (q.team !== p.team && q.state !== 'Expulsado' && q.y === 0 && hyp(q.x - p.x, q.z - p.z) <= A.radius) { this.stun(q, A.stun, 'terremoto'); q.vy = 10; q.y = 0.05; hit = true; }
				this.emit('quake', { x: p.x, z: p.z, r: A.radius, p });
				void hit;
				return true;
			}
			case 'Rebote': this.bouncyUntil = t + A.duration; return true;
			case 'Chilena': {
				if (b.holder || !inKickReach(p, b, A.reach, A.height)) return false;
				if (p.y === 0) { p.vy = C.Body.JumpPower * 1.1; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
				const gx = -p.side * HL, mo = mouthOf(-p.side);
				this.kickLoose(p, ARC.Shot.chargeTime, { x: gx - b.x, z: mo.z - b.z }, b, { speed: A.speed, pitch: A.pitchDeg, special: 'chilena' });
				return true;
			}
			case 'Trampolin': this.tramps.push({ x: p.x + p.fx * 4, z: p.z + p.fz * 4, r: A.radius, up: A.up, until: t + A.duration, team: p.team }); return true;
			case 'Cohete': {
				if (p.y > 0.5 || p.pinned) return false;
				let tx, tz;
				const free = !b.holder || b.holder.team !== p.team;
				const tgt = b.holder ? b.holder : b;
				if (free && hyp(tgt.x - p.x, tgt.z - p.z) <= A.range) { tx = tgt.x + (tgt.vx || 0) * A.flightTime * 0.5; tz = tgt.z + (tgt.vz || 0) * A.flightTime * 0.5; }
				else { tx = p.x + p.fx * A.range * 0.7; tz = p.z + p.fz * A.range * 0.7; }
				tx = clamp(tx, -HL + 3, HL - 3); tz = clamp(tz, -HW + 3, HW - 3);
				this.releaseAll(p, false); this.cancelSessionsFor(p);
				const T = A.flightTime, g = GRAV * this.gMul;
				p.vx = (tx - p.x) / T; p.vz = (tz - p.z) / T; p.vy = (g * T) / 2; p.y = 0.1; p.state = 'Lanzado'; p.stateT = 0;
				p.fa = Math.atan2(p.vz, p.vx);
				p.flight = { team: p.team, touchedBall: b.holder === p, launchedFromRival: false, landedAt: null, launcher: null };
				this.emit('rocket', { p });
				return true;
			}
			case 'Intercambio': {
				let best = null, adv = 12;
				for (const q of this.players) {
					if (q.team !== p.team || q === p || q.state === 'Expulsado' || q.down) continue;
					const a2 = (q.x - p.x) * -p.side;
					if (a2 > adv) { adv = a2; best = q; }
				}
				if (!best) return false;
				const fx = p.x, fz = p.z;
				p.x = best.x; p.z = best.z; best.x = fx; best.z = fz;
				p.vx = p.vz = best.vx = best.vz = 0;
				if (b.holder === p) { b.x = p.x; b.z = p.z; }
				this.emit('swap', { p, q: best, from: { x: fx, z: fz } });
				return true;
			}
			case 'Dash': p.vx += p.fx * 26; p.vz += p.fz * 26; return true;
			case 'Volea': {
				if (b.holder || !inKickReach(p, b, A.reach, A.height)) return false;
				const gx = -p.side * HL, mo = mouthOf(-p.side);
				this.kickLoose(p, ARC.Shot.chargeTime, { x: gx - b.x, z: mo.z - b.z }, b, { speed: BF.kickSpeedMax * 1.1, pitch: 9, special: 'volea' });
				return true;
			}
			case 'Rayo': {
				let q = this.nearestRival(p, b.holder || b, A.range, true);
				if (q && q !== b.holder && hyp(q.x - b.x, q.z - b.z) > 20) q = this.nearestRival(p, p, A.range, false);
				if (!q) return false;
				this.stun(q, A.stun, 'rayo');
				this.emit('lightning', { x: q.x, z: q.z, from: p, team: p.team });
				return true;
			}
			case 'Tormenta': this.storms.push({ team: p.team, until: t + A.duration, radius: A.radius, every: A.every, next: t + 0.2, stun: A.stun }); return true;
			default: return true; // habilidades de duración: Gigante, Turbo, Imparable, Iman, Escudo, Embestida, Fantasma, Efecto, Misil, PaseBomba, PaseMagico
		}
	},

	// ── Patada al balón suelto (desde cualquier parte del campo) ────────
	// opts: speed/pitch fijos (habilidades), noAim (sin ayuda de puntería), special (nombre para los efectos).
	kickLoose(p, charge, dirOverride, ball, opts) {
		const b = ball || this.ball, o = opts || {};
		if (b.holder) return false;
		const k = kickSpeed(charge, p.role), t = this.t;
		k.speed = Math.min(BF.maxSpeed, k.speed * (this.kickMult || 1)); // [U-12] en las canchas grandes la patada llega más lejos
		this.endPull(p);
		let d = V.unit(dirOverride || { x: p.fx, z: p.fz });
		const gx = -p.side * HL, mo = mouthOf(-p.side), tg = V.unit({ x: gx - b.x, z: mo.z - b.z });
		if (!o.noAim && Math.acos(clamp(V.dot(d, tg), -1, 1)) < ARC.Shot.autoAimDeg * RAD) d = V.unit({ x: lerp(d.x, tg.x, 0.6), z: lerp(d.z, tg.z, 0.6) });
		const high = b.y - (b.r || BR) > 2.5;
		let pitch = o.pitch !== undefined ? o.pitch : high ? Math.max(3, k.pitch - STY.volleyPitchDeg - 8) : k.pitch;
		let speed = (o.speed || k.speed * (high ? STY.volleyMult : 1)) * this.bm.speed;
		if (p.superShotUntil > t) { speed *= AB.Supertiro.powerMult; p.superShotUntil = 0; b.fireUntil = t + 1.5; }
		const m = this.shotMods(p, d, speed, pitch);
		const pr = m.pitch * RAD;
		b.vx = m.d.x * m.speed * Math.cos(pr) + p.vx * 0.2; b.vz = m.d.z * m.speed * Math.cos(pr) + p.vz * 0.2; b.vy = Math.max(m.speed * Math.sin(pr), b.vy * 0.3);
		b.y = Math.max(b.y, (b.r || BR) + 0.3);
		b.lastTouch = p; b.passer = null; b.noPickup[p.id] = t + 0.35; b.curve = m.curve; b.homing = null; b.upperTouch = false;
		if (m.noGrav) b.noGravUntil = t + m.noGrav;
		if (b === this.ball) this.shotBoostUntil = t + 0.9;
		p.fa = Math.atan2(m.d.z, m.d.x);
		const toGoal = V.dot(m.d, tg) > 0.75 && hyp(gx - b.x, mo.z - b.z) < 125;
		if (toGoal && b === this.ball) { b.shotBy = p; b.shotAt = t; p.stats.shots++; }
		this.emit('bigKick', { p, x: b.x, y: b.y, z: b.z, f: k.f, speed: m.speed, high, special: o.special || null, toGoal, extra: b !== this.ball });
		if (toGoal && b === this.ball) this.emit('shot', { p, f: k.f, speed: m.speed, supershot: !!b.fireUntil && b.fireUntil > t, x: p.x, z: p.z, quality: 'normal', firstTime: false, volley: high, curve: !!m.curve, kick: true, special: o.special || null });
		return true;
	},
	// Efecto (curva de plátano) y Misil (recto, sin gravedad un momento): modifican el siguiente tiro o patada.
	shotMods(p, d, speed, pitch) {
		const out = { d, speed, pitch, curve: null, noGrav: 0 };
		if (this.abilityActive(p, 'Misil')) {
			const A = AB.Misil; p.act.Misil = 0;
			out.speed = speed * A.speedMult; out.pitch = 1.5; out.noGrav = A.noGravity;
		}
		if (this.abilityActive(p, 'Efecto')) {
			const A = AB.Efecto; p.act.Efecto = 0;
			const s = this.rng() < 0.5 ? -1 : 1, a = s * A.angleDeg * RAD, c = Math.cos(a), sn = Math.sin(a);
			const d2 = { x: d.x * c - d.z * sn, z: d.x * sn + d.z * c };
			const dot = V.dot(d, d2), lat = V.unit({ x: d.x - dot * d2.x, z: d.z - dot * d2.z });
			out.d = d2; out.curve = { ax: lat.x * A.accel, az: lat.z * A.accel, until: this.t + A.time };
		}
		return out;
	},
	// Pases: Pase bomba (más lejos y más rápido) y Pase mágico (persigue al compañero; los rivales no lo cortan).
	passMods(p) { const bomb = this.abilityActive(p, 'PaseBomba'); if (bomb) p.act.PaseBomba = 0; return { range: bomb ? AB.PaseBomba.rangeMult : 1, speed: bomb ? AB.PaseBomba.speedMult : 1, bomb }; },
	afterPass(p, q, T) {
		const b = this.ball;
		if (this.abilityActive(p, 'PaseMagico') && q) {
			p.act.PaseMagico = 0;
			b.homing = { q, until: this.t + T + 0.8 };
			for (const r of this.players) if (r.team !== p.team) b.noPickup[r.id] = this.t + T + 0.4;
			this.emit('magicPass', { p, q });
		}
	},

	// ── Pase apuntado (mantener Pasar): parábola y distancia, como en el fútbol americano ──
	humanPassDown() {
		const p = this.human;
		if (!p || !this.playing) return;
		if (this.ball.holder === p) { p.passStart = this.t; return; }
		this.requestPass(p);
	},
	humanPassUp() {
		const p = this.human;
		if (!p || p.passStart === null || p.passStart === undefined) return;
		const hold = this.t - p.passStart; p.passStart = null;
		if (!this.playing || this.ball.holder !== p) return;
		if (hold < AIM.tapTime) { this.passDirect(p); return; }
		this.aimPass(p, hold);
	},
	aimTarget(p, hold) {
		const mods = this.abilityActive(p, 'PaseBomba') ? AB.PaseBomba.rangeMult : 1;
		const dist = aimPassDistance(hold, p.role) * mods;
		let x = clamp(p.x + p.fx * dist, -HL + 4, HL - 4), z = clamp(p.z + p.fz * dist, -HW + 4, HW - 4);
		const g = GRAV * this.gMul * this.bm.gravity;
		let lv = lobVelocity(x - p.x, z - p.z, g, BF.damping * this.bm.damping);
		let q = null, bd = AIM.snapRadius;
		for (const m of this.players) {
			if (m.team !== p.team || m === p || m.down || m.state === 'Expulsado') continue;
			const lx = m.x + m.vx * lv.T * 0.8, lz = m.z + m.vz * lv.T * 0.8, dd = hyp(lx - x, lz - z);
			if (dd < bd) { bd = dd; q = m; }
		}
		if (q) {
			x = clamp(q.x + q.vx * lv.T * 0.8, -HL + 4, HL - 4); z = clamp(q.z + q.vz * lv.T * 0.8, -HW + 4, HW - 4);
			lv = lobVelocity(x - p.x, z - p.z, g, BF.damping * this.bm.damping);
		}
		return { x, z, q, d: hyp(x - p.x, z - p.z), T: lv.T, h: lv.h, lv };
	},
	// Lo que la interfaz dibuja mientras se mantiene Pasar.
	aimPreview() {
		const p = this.human;
		if (!p || p.passStart === null || p.passStart === undefined || this.ball.holder !== p) return null;
		const hold = this.t - p.passStart;
		if (hold < AIM.tapTime * 0.6) return null;
		const a = this.aimTarget(p, hold);
		return { from: { x: p.x, y: 4, z: p.z }, to: { x: a.x, z: a.z }, h: a.h, d: a.d, q: a.q, frac: clamp(hold / AIM.fillTime, 0, 1) };
	},
	aimPass(p, hold) {
		const b = this.ball;
		if (b.holder !== p) return false;
		const a = this.aimTarget(p, hold), mods = this.passMods(p);
		this.endPull(p);
		for (const side of ['L', 'R']) if (p.hands[side].kind === 'Balon') p.hands[side].kind = 'Libre';
		b.holder = null;
		const u = V.unit({ x: a.x - p.x, z: a.z - p.z });
		b.x = p.x + u.x * (BR + 1.4); b.z = p.z + u.z * (BR + 1.4); b.y = Math.max(b.y, BR + 1);
		const lv = lobVelocity(a.x - b.x, a.z - b.z, GRAV * this.gMul * this.bm.gravity, BF.damping * this.bm.damping);
		b.vx = lv.vx * (mods.bomb ? 1.04 : 1); b.vz = lv.vz * (mods.bomb ? 1.04 : 1); b.vy = lv.vy;
		b.lastTouch = p; b.passer = p; b.upperTouch = false; b.noPickup[p.id] = this.t + 0.45; p.regrabUntil = this.t + 0.45; b.curve = null;
		p.stats.passes++; this.log.passes++;
		p.fa = Math.atan2(u.z, u.x);
		// Quien está más cerca del punto corre a por el balón.
		let q = a.q;
		if (!q) { let bd = Infinity; for (const m of this.players) if (m.team === p.team && m !== p && !m.down && m.state !== 'Expulsado') { const dd = hyp(m.x - a.x, m.z - a.z); if (dd < bd) { bd = dd; q = m; } } }
		if (q) {
			q.passIncoming = this.t + lv.T + 0.6;
			if (q.brain) { q.brain.goal = { kind: 'move', point: { x: a.x, z: a.z }, sprint: true }; q.brain.forceUntil = this.t + lv.T + 0.2; }
		}
		this.afterPass(p, q, lv.T);
		this.emit('pass', { p, q, aimed: true, d: a.d, x: a.x, z: a.z });
		return true;
	},

	// ── Tiro / patada: Espacio con balón = tiro cargado; sin balón = patada al balón suelto ──
	humanShootDown() {
		const p = this.human;
		if (!p || !this.playing) return;
		if (this.ball.holder === p) p.shootStart = this.t;
		else if (!this.isStunned(p)) p.kickStart = this.t;
	},
	humanShootUp() {
		const p = this.human;
		if (!p) return;
		if (p.kickStart !== null && p.kickStart !== undefined) {
			const charge = this.t - p.kickStart; p.kickStart = null;
			if (!this.playing) return;
			const o = this.kickableBall(p);
			if (o) this.kickLoose(p, Math.max(charge, 0.15), null, o);
			else this.emit('whiff', { p });
			return;
		}
		if (p.shootStart === null || !this.playing) { p.shootStart = null; return; }
		const charge = this.t - p.shootStart; p.shootStart = null;
		if (this.inClearZone(p) && this.ball.holder === p) { this.clearBall(p, charge, charge < 0.25 ? null : { x: p.fx, z: p.fz }); return; }
		this.shoot(p, charge);
	},
	shotCharge(p) {
		if (!p) return 0;
		const s = p.shootStart !== null && p.shootStart !== undefined ? p.shootStart : p.kickStart !== null && p.kickStart !== undefined ? p.kickStart : null;
		return s === null ? 0 : clamp((this.t - s) / ARC.Shot.chargeTime, 0, 1);
	},
	kickableBall(p) {
		let best = null, bd = Infinity;
		for (const o of [this.ball].concat(this.xballs)) {
			if (o.holder || !inKickReach(p, o, BF.kickReach + ARC.Feel.kickReachBonus, BF.kickHeight)) continue; // [U-10] ayuda de patada
			const d = hyp(o.x - p.x, o.z - p.z);
			if (d < bd) { bd = d; best = o; }
		}
		return best;
	},

	// ── Paso de cada fotograma ─────────────────────────────────────────
	u09Step(dt) {
		const t = this.t, b = this.ball, g = GRAV * this.gMul;
		const prevX = this._bpx === undefined ? b.x : this._bpx;
		if (this.u12Step) this.u12Step(dt); // [U-12] setas que derivan y saltan, placas que cambian de sitio, carretes
		// Balón caliente: quien lo lleva más de carryMax s lo pierde (sale disparado hacia delante).
		if (b.holder && this.playing) {
			const h = b.holder;
			if (b.heldBy !== h) { b.heldBy = h; b.heldAt = t; b.hotWarned = false; }
			const held = t - b.heldAt;
			if (!b.hotWarned && held >= this.carryMax - BF.carryWarn) { b.hotWarned = true; this.emit('hotWarn', { p: h }); }
			if (held >= this.carryMax && h.state !== 'Lanzado') {
				this.detachBall(h.fx * BF.hotPop.speed + h.vx * 0.3, h.fz * BF.hotPop.speed + h.vz * 0.3, BF.hotPop.up);
				b.noPickup[h.id] = t + 0.7; b.lastTouch = h; b.heldBy = null;
				this.emit('hotBall', { p: h });
			}
		} else b.heldBy = null;
		// Patada humana automática: con Tiro mantenido y el balón al alcance, golpea al instante.
		const hu = this.human;
		if (hu && this.playing && hu.kickStart !== null && hu.kickStart !== undefined && t - hu.kickStart > 0.12) {
			const o = this.kickableBall(hu);
			if (o && hyp(o.x - hu.x, o.z - hu.z) - (o.r || BR) < BF.kickReach * 0.6) { const c = t - hu.kickStart; hu.kickStart = null; this.kickLoose(hu, c, null, o); }
		}
		if (!this.playing) {
			if (this.xballs.length && this.state === 'Gol') { this.xballs = []; this.emit('xballs', {}); }
			this._bpx = b.x;
			return;
		}
		// Imán fuerte del portero (Atraer).
		for (const p of this.players) {
			if (this.abilityActive(p, 'Atraer') && !b.holder && !this.isStunned(p)) {
				const A = AB.Atraer, dx = p.x - b.x, dz = p.z - b.z, d = hyp(dx, dz);
				if (d < A.radius && d > 6) { b.vx = lerp(b.vx, (dx / d) * A.pull, 0.3); b.vz = lerp(b.vz, (dz / d) * A.pull, 0.3); b.vy = lerp(b.vy, (p.y + 4 - b.y) * 4, 0.3); b.noPickup = Object.assign(b.noPickup, Object.fromEntries(this.players.filter((q) => q.team !== p.team).map((q) => [q.id, t + 0.1]))); }
			}
			// Embestida: arrolla a los rivales con los que choca.
			if (this.abilityActive(p, 'Embestida')) {
				for (const q of this.players) {
					if (q.team === p.team || q.down || q.state === 'Expulsado' || this.isProtected(q)) continue;
					const dx = q.x - p.x, dz = q.z - p.z, d = hyp(dx, dz);
					if (d < 3 && d > 0.01) this.knockDown(q, (dx / d) * AB.Embestida.knock, (dz / d) * AB.Embestida.knock, 0.7, p, 'embestida');
				}
			}
		}
		// Pase mágico: el balón persigue al compañero.
		if (b.homing) {
			const hm = b.homing;
			if (b.holder || t > hm.until || hm.q.down) b.homing = null;
			else { const dx = hm.q.x - b.x, dz = hm.q.z - b.z, d = hyp(dx, dz), sp = Math.max(hyp(b.vx, b.vz), 30); if (d < 5) b.homing = null; else { const k = Math.min(1, AB.PaseMagico.steer * dt); b.vx = lerp(b.vx, (dx / d) * sp, k); b.vz = lerp(b.vz, (dz / d) * sp, k); } }
		}
		// Muro de cristal del portero.
		this.walls = this.walls.filter((w) => w.until > t);
		for (const w of this.walls) {
			// De un solo sentido: frena lo que va hacia su portería; lo que sale (despejes) lo atraviesa.
			if (b.holder || Math.abs(b.z - w.z) > w.hw || b.y - BR > w.h || b.vx * w.side <= 0) continue;
			const crossed = (prevX - w.x) * (b.x - w.x) <= 0 || Math.abs(b.x - w.x) < BR + 0.6;
			if (crossed && (prevX - w.x) * w.side < 0) { b.x = w.x - w.side * (BR + 0.6); b.vx = -b.vx * BF.wallRestitution; this.emit('wallBlock', { w, x: b.x, y: b.y, z: b.z }); }
		}
		// Trampolines.
		this.tramps = this.tramps.filter((tr) => tr.until > t);
		for (const tr of this.tramps) {
			for (const p of this.players) if (p.y === 0 && !p.down && p.state !== 'Expulsado' && hyp(p.x - tr.x, p.z - tr.z) < tr.r) { p.vy = tr.up; p.y = 0.05; p.state = 'Aire'; p.stateT = 0; this.emit('bounceUp', { p, x: tr.x, z: tr.z }); }
			if (!b.holder && b.y - BR < 1 && hyp(b.x - tr.x, b.z - tr.z) < tr.r + BR * 0.5) { b.vy = tr.up * 0.9; this.emit('bounceUp', { ball: true, x: tr.x, z: tr.z }); }
		}
		// Tormentas (habilidad o artefacto): rayos sobre los rivales cerca del balón.
		this.storms = this.storms.filter((s) => s.until > t);
		for (const s of this.storms) {
			if (t < s.next) continue;
			s.next = t + s.every;
			const c = b.holder || b;
			let best = null, bd = s.radius;
			for (const q of this.players) { if (q.team === s.team || q.state === 'Expulsado' || this.isStunned(q)) continue; const d = hyp(q.x - c.x, q.z - c.z); if (d < bd) { bd = d; best = q; } }
			if (best) { this.stun(best, s.stun, 'rayo'); this.emit('lightning', { x: best.x, z: best.z, team: s.team }); }
			else { const a = this.rng() * TWO_PI, r = this.rng() * s.radius; this.emit('lightning', { x: clamp(c.x + Math.cos(a) * r, -HL, HL), z: clamp(c.z + Math.sin(a) * r, -HW, HW), team: s.team, miss: true }); }
		}
		// Terremoto (artefacto o modo): el balón salta por todas partes.
		const qk = this.quake;
		if (qk) {
			if (t > qk.until) this.quake = null;
			else if (t >= qk.next) {
				qk.next = t + qk.every;
				if (b.holder && (!qk.team || b.holder.team !== qk.team) && this.rng() < 0.5) this.detachBall(0, 0, 0);
				if (!b.holder) { b.vy = Math.max(b.vy, qk.up); b.vx += (this.rng() * 2 - 1) * 22; b.vz += (this.rng() * 2 - 1) * 22; }
				for (const o of this.xballs) { o.vy = Math.max(o.vy, qk.up); o.vx += (this.rng() * 2 - 1) * 22; o.vz += (this.rng() * 2 - 1) * 22; }
				for (const p of this.players) {
					if (p.state === 'Expulsado' || p.y > 0 || qk.team && p.team === qk.team) continue;
					p.vx += (this.rng() * 2 - 1) * qk.wobble; p.vz += (this.rng() * 2 - 1) * qk.wobble;
					if (qk.stun) this.stun(p, qk.stun, 'terremoto'); else if (this.rng() < 0.3) this.stumble(p, 'terremoto');
				}
				this.emit('quake', { global: true });
			}
		}
		// Artefactos del campo.
		const A = this.art;
		if (!A.item && t >= A.next) {
			const name = this.bagPick ? this.bagPick('art', ART.Order, A.last) : ART.Order[Math.floor(this.rng() * ART.Order.length)]; // [U-15]
			// [U-15] Aparece cerca del juego (a ≤ NearBall del balón, fuera de las áreas): ahora sale menos veces y tiene que verse.
			const nb = ART.NearBall || HL;
			A.item = { name, x: clamp(this.ball.x + (this.rng() * 2 - 1) * nb, -HL * 0.6, HL * 0.6), z: clamp(this.ball.z + (this.rng() * 2 - 1) * nb, -(HW - 14), HW - 14), until: t + ART.Life, t0: t };
			this.emit('artifactSpawn', { name, label: ART.List[name].label, icon: ART.List[name].icon, x: A.item.x, z: A.item.z });
		}
		if (A.item) {
			const it = A.item;
			if (t > it.until) { A.last = it.name; A.item = null; A.next = t + lerp(ART.Every[0], ART.Every[1], this.rng()); this.emit('artifactGone', {}); }
			else for (const p of this.players) {
				if (p.down || p.state === 'Expulsado' || p.y > 5 || hyp(p.x - it.x, p.z - it.z) > ART.Radius + 1.3) continue;
				this.artifactEffect(p, it.name);
				A.last = it.name; A.item = null; A.next = t + lerp(ART.Every[0], ART.Every[1], this.rng());
				this.emit('artifact', { p, name: it.name, label: ART.List[it.name].label, icon: ART.List[it.name].icon, x: it.x, z: it.z });
				break;
			}
		}
		// Modos del campo.
		const ev = this.evt;
		if (ev.name === 'Lava') {
			const D = AEV.Lava;
			for (const pool of this.lava) {
				for (const p of this.players) {
					if (p.y > 0 || p.state === 'Expulsado' || p.state === 'Lanzado' || this.abilityActive(p, 'Fantasma') || hyp(p.x - pool.x, p.z - pool.z) > pool.r) continue;
					if (b.holder === p) this.detachBall(0, 0, D.ballUp * 0.6);
					this.releaseAll(p, true);
					const u = V.unit({ x: p.x - pool.x, z: p.z - pool.z });
					p.vx = u.x * 14; p.vz = u.z * 14; p.vy = D.up; p.y = 0.1; p.state = 'Lanzado'; p.stateT = 0; p.flight = null;
					this.emit('lavaBurn', { p });
				}
				if (!b.holder && b.y - BR < 0.6 && hyp(b.x - pool.x, b.z - pool.z) < pool.r) { b.vy = D.ballUp; this.emit('lavaBall', { x: b.x, z: b.z }); }
				for (const o of this.xballs) if (o.y - o.r < 0.6 && hyp(o.x - pool.x, o.z - pool.z) < pool.r) o.vy = D.ballUp;
			}
		}
		if (ev.name === 'Tormenta') {
			const D = AEV.Tormenta;
			if (!ev.nextStrike || t >= ev.nextStrike) {
				ev.nextStrike = t + D.every;
				const near = this.rng() < 0.55, c = b.holder || b;
				const x = near ? clamp(c.x + (this.rng() * 2 - 1) * 14, -HL + 4, HL - 4) : (this.rng() * 2 - 1) * (HL - 10);
				const z = near ? clamp(c.z + (this.rng() * 2 - 1) * 14, -HW + 4, HW - 4) : (this.rng() * 2 - 1) * (HW - 6);
				this.strikes.push({ x, z, r: D.radius, at: t + D.warn });
				this.emit('strikeWarn', { x, z, r: D.radius, warn: D.warn });
			}
		}
		for (const s of this.strikes) {
			if (t < s.at || s.done) continue;
			s.done = true;
			for (const p of this.players) if (p.state !== 'Expulsado' && hyp(p.x - s.x, p.z - s.z) <= s.r) this.stun(p, AEV.Tormenta.stun, 'rayo');
			if (!b.holder && hyp(b.x - s.x, b.z - s.z) <= s.r + BR) { b.vy = Math.max(b.vy, 30); b.vx += (this.rng() * 2 - 1) * 16; b.vz += (this.rng() * 2 - 1) * 16; }
			this.emit('lightning', { x: s.x, z: s.z, ground: true });
		}
		this.strikes = this.strikes.filter((s) => !s.done);
		if (ev.name === 'Cintas') {
			for (const bt of this.belts) {
				for (const p of this.players) if (p.y === 0 && p.state !== 'Expulsado' && Math.abs(p.x - bt.x) < bt.w / 2) p.z = clamp(p.z + bt.dir * bt.speed * dt, -HW + 1.3, HW - 1.3);
				if (!b.holder && b.y - BR < 0.6 && Math.abs(b.x - bt.x) < bt.w / 2) b.vz = lerp(b.vz, bt.dir * bt.speed * 1.4, Math.min(1, 3 * dt));
			}
		}
		// Cañones (fijos en las esquinas + los del modo Cañones): te dispara al campo contrario.
		for (const c of this.features.cannons.concat(this.evCannons)) {
			if (t < c.cd) continue;
			const T = c.fixed ? FF.Cannons.flightTime : AEV.Canones.flightTime;
			const tx = -Math.sign(c.x || 1) * HL * FF.Cannons.reach, tz = c.z * 0.25;
			for (const p of this.players) {
				if (p.y > 0.5 || p.down || p.state === 'Expulsado' || p.state === 'Lanzado' || p.pinned || hyp(p.x - c.x, p.z - c.z) > c.r) continue;
				this.releaseAll(p, false); this.cancelSessionsFor(p);
				p.vx = (tx - p.x) / T; p.vz = (tz - p.z) / T; p.vy = (g * T) / 2; p.y = 0.1; p.state = 'Lanzado'; p.stateT = 0;
				p.fa = Math.atan2(p.vz, p.vx);
				p.flight = { team: p.team, touchedBall: b.holder === p, launchedFromRival: false, landedAt: null, launcher: null };
				if (b.holder === p) b.heldAt = t;
				c.cd = t + FF.Cannons.cooldown;
				this.emit('cannon', { p, x: c.x, z: c.z });
				break;
			}
			if (t >= c.cd && !b.holder && b.y - BR < 2 && hyp(b.x - c.x, b.z - c.z) < c.r) {
				b.vx = (tx - b.x) / T; b.vz = (tz - b.z) / T; b.vy = (GRAV * this.gMul * this.bm.gravity * T) / 2;
				c.cd = t + FF.Cannons.cooldown; this.emit('cannon', { ball: true, x: c.x, z: c.z });
			}
		}
		// Setas de pinball: devuelven el balón con más fuerza y apartan a los jugadores.
		for (const s of this.features.bumpers) {
			if (s.solid === false) continue; // [U-12] deshilándose o ausente: no choca
			const dx = b.x - s.x, dz = b.z - s.z, d = hyp(dx, dz), R = s.r + BR;
			if (!b.holder && d < R && d > 1e-4 && b.y - BR < 6) {
				const nx = dx / d, nz = dz / d, vn = b.vx * nx + b.vz * nz;
				b.x = s.x + nx * R; b.z = s.z + nz * R;
				if (vn < 0) { b.vx -= 2 * vn * nx; b.vz -= 2 * vn * nz; }
				const sp = hyp(b.vx, b.vz), want = clamp(Math.max(sp * FF.Bumpers.ballBoost, 34), 0, BF.maxSpeed);
				if (sp > 1e-3) { b.vx *= want / sp; b.vz *= want / sp; } else { b.vx = nx * want; b.vz = nz * want; }
				b.vy = Math.max(b.vy, 10);
				if (t - s.hit > 0.15) this.emit('bumper', { o: s, x: s.x, z: s.z });
				s.hit = t;
			}
			for (const p of this.players) {
				const px = p.x - s.x, pz = p.z - s.z, pd = hyp(px, pz), PR = s.r + 1.3;
				if (pd < PR && pd > 1e-4 && p.y < 6 && p.state !== 'Expulsado') {
					p.x = s.x + (px / pd) * PR; p.z = s.z + (pz / pd) * PR;
					p.vx = (px / pd) * FF.Bumpers.playerKnock; p.vz = (pz / pd) * FF.Bumpers.playerKnock;
					if (t - s.hit > 0.15) { if (p.speed > 15) this.stumble(p, 'seta'); this.emit('bumper', { o: s, x: s.x, z: s.z, p }); s.hit = t; }
				}
			}
		}
		// Balones extra (modo Dos balones).
		for (const o of this.xballs) this.stepXBall(o, dt);
		this._bpx = b.x;
	},
	// Balón extra: misma física que el principal, sin manos (solo patadas y choques).
	stepXBall(o, dt) {
		const t = this.t;
		o.vy -= GRAV * this.gMul * dt;
		o.x += o.vx * dt; o.y += o.vy * dt; o.z += o.vz * dt;
		if (o.y - o.r <= 0) { o.y = o.r; if (o.vy < -BF.bounceMinVy) o.vy = -o.vy * BF.restitution; else o.vy = 0; const sp = hyp(o.vx, o.vz), dec = BF.groundDecel * dt; if (sp <= dec) o.vx = o.vz = 0; else { o.vx -= (o.vx / sp) * dec; o.vz -= (o.vz / sp) * dec; } }
		if (o.y + o.r > F.CeilingHeight) { o.y = F.CeilingHeight - o.r; if (o.vy > 0) o.vy = -o.vy * BF.wallRestitution; }
		const damp = Math.exp(-BF.damping * dt); o.vx *= damp; o.vz *= damp;
		if (Math.abs(o.z) + o.r > HW) { const s = Math.sign(o.z); o.z = s * (HW - o.r); if (o.vz * s > 0) o.vz = -o.vz * BF.wallRestitution; }
		const sx = Math.sign(o.x) || 1, mo = mouthOf(sx);
		if (Math.abs(o.x) + o.r > HL) {
			const inM = Math.abs(o.z - mo.z) <= mo.hw - o.r * 0.3 && o.y + o.r <= mo.h;
			if (!inM) { o.x = sx * (HL - o.r); if (o.vx * sx > 0) o.vx = -o.vx * BF.wallRestitution; }
			else if (Math.abs(o.x) > HL + o.r) {
				// ¡Gol con el balón extra! Usa la misma regla de gol que el balón principal.
				const main = this.ball;
				this.ball = { x: sx * (HL + BR + 0.5), y: BR, z: clamp(o.z, mo.z - mo.hw + BR, mo.z + mo.hw - BR), holder: null, lastTouch: o.lastTouch, noPickup: {} };
				this.checkGoal();
				this.ball = main;
				o.dead = true;
			}
		}
		for (const p of this.players) {
			if (p.state === 'Expulsado' || o.y - o.r > p.y + 6 || o.y + o.r < p.y) continue;
			const dx = o.x - p.x, dz = o.z - p.z, d = hyp(dx, dz), min = o.r + C.Body.RootCapsule.radius;
			if (d >= min || d < 1e-4) continue;
			const nx = dx / d, nz = dz / d, approach = (p.vx - o.vx) * nx + (p.vz - o.vz) * nz;
			o.x = p.x + nx * min; o.z = p.z + nz * min;
			if (approach > 0.5) { o.vx += nx * approach * 1.5; o.vz += nz * approach * 1.5; o.vy = Math.max(o.vy, Math.min(BF.bodyLiftMax, approach * BF.bodyLiftK)); o.lastTouch = p; }
		}
		this.xballs = this.xballs.filter((x) => !x.dead);
		void t;
	},
	artifactEffect(p, name) {
		const D = ART.List[name], t = this.t;
		if (name === 'Tormenta') this.storms.push({ team: p.team, until: t + D.duration, radius: D.radius, every: D.every, next: t + 0.25, stun: D.stun });
		else if (name === 'Terremoto') this.quake = { team: p.team, until: t + D.duration, every: D.every, next: t, up: D.up, stun: D.stun, wobble: 4 };
		else if (name === 'Gigante') p.act.Gigante = t + D.duration;
		else if (name === 'Copo') { for (const q of this.players) if (q.team !== p.team && hyp(q.x - p.x, q.z - p.z) <= D.radius) this.stun(q, D.duration, 'hielo'); }
		else if (name === 'Turbo') { for (const q of this.players) if (q.team === p.team) q.boostUntil = t + D.duration; }
	},
	// Preparación de los modos del campo nuevos (después de la de 04b).
	u09StartEvent(name) {
		const r = () => this.rng();
		this.lava = []; this.evCannons = []; this.belts = []; this.strikes = [];
		if (name === 'Lava') {
			const D = AEV.Lava;
			for (let i = 0; i < D.pools / 2; i++) {
				const x = (14 + r() * (HL - 40)) * (r() < 0.5 ? 1 : -1), z = (r() * 2 - 1) * (HW - 14);
				this.lava.push({ x, z, r: D.radius }, { x: -x, z: -z, r: D.radius });
			}
		} else if (name === 'Terremoto') {
			const D = AEV.Terremoto;
			this.quake = { team: null, until: this.t + D.duration, every: D.every, next: this.t + 0.5, up: D.up, stun: 0, wobble: D.wobble };
		} else if (name === 'Multibalon') {
			const D = AEV.Multibalon;
			this.xballs = [{ x: 0, z: (r() < 0.5 ? -1 : 1) * HW * 0.4, y: 30, vx: 0, vy: 0, vz: 0, r: BR * D.scale, lastTouch: null, holder: null, noPickup: {} }];
			this.emit('xballs', {});
		} else if (name === 'Canones') {
			const D = AEV.Canones;
			for (let i = 0; i < D.count / 2; i++) {
				const x = (HL * (0.25 + r() * 0.4)) * (i % 2 ? 1 : -1), z = (r() * 2 - 1) * (HW - 16);
				this.evCannons.push({ x, z, r: D.radius, cd: 0 }, { x: -x, z: -z, r: D.radius, cd: 0 });
			}
		} else if (name === 'Cintas') {
			const D = AEV.Cintas, xs = [-0.62, -0.22, 0.22, 0.62].slice(0, D.bands);
			xs.forEach((k, i) => this.belts.push({ x: k * HL, w: 16, dir: i % 2 ? 1 : -1, speed: D.speed }));
		}
	},
	u09EndEvent(name) {
		if (name === 'Multibalon') { this.xballs = []; this.emit('xballs', {}); }
		if (name === 'Terremoto') this.quake = null;
		this.lava = []; this.evCannons = []; this.belts = []; this.strikes = [];
	},

	// ── Bots: patean el balón suelto, juegan el balón extra y usan sus 4 habilidades ──
	u09Bots() {
		const b = this.ball, t = this.t;
		if (!this.playing) return;
		for (const p of this.players) {
			if (!p.brain || p.down || p.state === 'Expulsado' || this.isStunned(p)) continue;
			const gx = -p.side * HL, mo = mouthOf(-p.side), dGoal = hyp(gx - p.x, mo.z - p.z);
			// Patada al balón suelto (volea, despeje, tiro lejano o pase largo).
			if (!b.holder && inKickReach(p, b, BF.kickReach, BF.kickHeight) && !(p.kickAt > t)) {
				p.kickAt = t + 0.6;
				const high = b.y - BR > 3, fast = hyp(b.vx, b.vz) > 30;
				const ownDanger = Math.abs(b.x - p.side * HL) < HL * 0.55;
				// El portero atrapa lo que viene a su portería; solo despeja de patada los balones lentos o que se alejan.
				const coming = b.vx * p.side > 12;
				const prob = p.role === 'Ancla' ? (coming ? 0 : ownDanger ? 0.6 : 0.2) : high ? 0.5 : fast ? 0.3 : ownDanger ? 0.35 : dGoal < 110 * this.shotReach ? 0.3 : 0.08;
				if (this.rng() < prob) {
					let dir, ch;
					if (!ownDanger && dGoal < 120 * this.shotReach) { const err = (p.level.aimErrorDeg || 8) * RAD * (this.rng() * 2 - 1); const tg = V.unit({ x: gx - b.x, z: mo.z + (this.rng() * 2 - 1) * mo.hw * 0.6 - b.z }); dir = { x: tg.x * Math.cos(err) - tg.z * Math.sin(err), z: tg.x * Math.sin(err) + tg.z * Math.cos(err) }; ch = this.chargeFor({ x: b.x, z: b.z, role: p.role }, gx, mo.z, mo.h * (high ? 0.35 : 0.45), true) * (0.95 + this.rng() * 0.1); }
					else { dir = V.unit({ x: -p.side, z: (b.z < 0 ? -0.35 : 0.35) + (this.rng() - 0.5) * 0.5 }); ch = ARC.Shot.chargeTime * (0.7 + this.rng() * 0.3); }
					this.kickLoose(p, ch, dir, b, { noAim: true });
					continue;
				}
			}
			// Con el balón: antes de que queme, pasa (o tira si está a tiro); y busca al compañero desmarcado por delante.
			if (b.holder === p && p.role !== 'Ancla' && b.heldAt !== undefined) {
				const held = t - b.heldAt;
				if (held >= this.carryMax - BF.carryWarn * 0.8) {
					if (dGoal < 105 * this.shotReach) { if (p.shootStart === null) { p.shootStart = t - 0.6; p.shootWant = 0.6; } }
					else if (this.passDirect(p)) continue;
				} else if (held > 0.7 && !(p.passLookAt > t)) {
					p.passLookAt = t + 0.5;
					const open = this.players.some((q) => q.team === p.team && q !== p && !q.down && (q.x - p.x) * -p.side > 18 && !this.players.some((r) => r.team !== p.team && !r.down && hyp(r.x - q.x, r.z - q.z) < 10));
					const pressed = this.players.some((r) => r.team !== p.team && !r.down && hyp(r.x - p.x, r.z - p.z) < 9);
					if ((open && this.rng() < 0.35) || (pressed && this.rng() < 0.5)) { if (this.passDirect(p)) continue; }
				}
			}
			// Habilidades nuevas (las clásicas de la ranura 1 las sigue usando arcadeBots).
			if (!p.abs || this.rng() > 0.06) continue;
			for (let i = 0; i < p.abs.length; i++) {
				const a = p.abs[i];
				if (t < a.readyAt || i === 0 && OLD_BOT_ABILITIES.has(a.name)) continue;
				if (this.botWants(p, a.name, dGoal)) { this.useAbility(p, i); break; }
			}
		}
		// Balón extra: el bot más cercano de cada equipo que no persigue el principal va a por él y lo patea a portería.
		for (const o of this.xballs) {
			for (const tm of ['A', 'B']) {
				let best = null, bd = 70;
				for (const p of this.players) {
					if (p.team !== tm || !p.brain || p.down || p.role === 'Ancla' || b.holder === p || p.state === 'Expulsado') continue;
					const d = hyp(o.x - p.x, o.z - p.z), dm = hyp(b.x - p.x, b.z - p.z);
					if (d < bd && d < dm) { bd = d; best = p; }
				}
				if (!best) continue;
				this.steer(best, { x: o.x + best.side * 2, z: o.z }, true);
				if (inKickReach(best, o, BF.kickReach, BF.kickHeight) && !(best.kickAt > t)) {
					best.kickAt = t + 0.35;
					const gx = -best.side * HL, mo = mouthOf(-best.side);
					this.kickLoose(best, ARC.Shot.chargeTime * 0.8, { x: gx - o.x, z: mo.z - o.z }, o, { noAim: true });
				}
			}
		}
		// A veces, un bot sin balón usa un cañón de su campo para plantarse en ataque.
		for (const p of this.players) {
			if (!p.brain || p.down || p.role === 'Ancla' || b.holder === p || p.state === 'Expulsado' || this.rng() > 0.004) continue;
			if ((b.x - p.x) * -p.side < 40) continue;
			const c = this.features.cannons.find((cn) => Math.sign(cn.x) === p.side && hyp(cn.x - p.x, cn.z - p.z) < 40 && t >= cn.cd);
			if (c) { p.brain.goal = { kind: 'move', point: { x: c.x, z: c.z }, sprint: true }; p.brain.forceUntil = t + 2.2; }
		}
	},
	botWants(p, name, dGoal) {
		const b = this.ball, h = b.holder, rc = h && h.team !== p.team ? h : null;
		const dBall = hyp(b.x - p.x, b.z - p.z), ownGoal = { x: p.side * HL, z: 0 };
		const rivalNear = (r) => this.players.some((q) => q.team !== p.team && !q.down && q.state !== 'Expulsado' && hyp(q.x - p.x, q.z - p.z) < r);
		switch (name) {
			case 'Atraer': return !h && dBall < AB.Atraer.radius && dBall > 8 && V.dist(b, ownGoal) < 55 && b.vx * p.side > 15;
			case 'Patadon': return h === p ? V.dist(p, ownGoal) < 80 || rivalNear(10) : !h && inKickReach(p, b, AB.Patadon.reach, 10) && V.dist(b, ownGoal) < 90;
			case 'Muro': return (rc && V.dist(rc, ownGoal) < 55) || (!h && V.dist(b, ownGoal) < 60 && b.vx * p.side > 20);
			case 'Robo': case 'Congelar': return !!rc && V.dist(p, rc) < AB[name].range;
			case 'Escudo': return !!h && h.team === p.team && h !== p && V.dist(h, p) < AB.Escudo.radius && rivalNear(18);
			case 'Embestida': return !!rc && V.dist(p, rc) < 14;
			case 'Terremoto': return dBall < AB.Terremoto.radius * 0.6 && (!h || !!rc);
			case 'Rebote': return h === p && dGoal < 130;
			case 'Chilena': return !h && inKickReach(p, b, AB.Chilena.reach, AB.Chilena.height) && b.y > 5 && dGoal < 160;
			case 'Trampolin': return !h && dBall < 8 && b.y < 6;
			case 'Cohete': return (!h || !!rc) && dBall > 26 && dBall < AB.Cohete.range && b.y < 20;
			case 'PaseMagico': case 'PaseBomba': return h === p && dGoal > 60;
			case 'Intercambio': return h === p && (p.x - p.side * HL) * -p.side < HL * 0.7 && this.players.some((q) => q.team === p.team && q !== p && (q.x - p.x) * -p.side > 40);
			case 'Dash': return h === p ? rivalNear(9) : !h && dBall > 10 && dBall < 28;
			case 'Fantasma': return h === p && rivalNear(11);
			case 'Volea': return !h && inKickReach(p, b, AB.Volea.reach, AB.Volea.height) && dGoal < 150;
			case 'Efecto': case 'Misil': return h === p && dGoal < 120;
			case 'Rayo': return !!rc && V.dist(p, rc) < AB.Rayo.range && V.dist(rc, { x: p.side * HL, z: 0 }) < 120; // solo si el rival amenaza su portería
			case 'Tormenta': return !!rc && V.dist(p, rc) < 36 && V.dist(rc, { x: -rc.side * HL, z: 0 }) < 110;
			default: return false;
		}
	},
});
