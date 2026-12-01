// ═══════════════════════════════════════════════════════════════════════════
// [U-16] Peligros de estadio y cañones que cambian de sitio (petición del propietario, 1-dic-2026): «que haya estadios
// donde aparezcan cañones, que en otro aparezcan los relámpagos, que en el de playa aparezca de repente una tormenta de
// agua que empuja a todos… tiburones… muy estructurado… sin que sea tanto de golpe… pero que sea competitiva».
// Biblioteca de 6 tipos (Config.Arcade.StadiumHazards); cada estadio usa 2 con su piel. Port de ArcadeRules.hazard*
// (pruebas en tests/specs/u16_peligros.spec.luau). Reglas D-40: simétricos, anunciados, moderados, neutrales con la
// portería y legibles.
//
// Contrato con los efectos (docs/estudio/PLAN_ESTUDIO.md): sim.hz = { active: [Hazard], next, bag } y
//   Hazard = { id, kind, stadium, skin, label, phase: 'aviso'|'activo'|'fin', t0, warnUntil, until, x, z, r, dir, items }
//   items = piezas en PAREJAS ESPEJO: items[2k + 1] es el espejo (−x, −z) de items[2k]. Campos por tipo:
//   · Ola:      items = [ola A, ola B] { x: 0, z, r (medio ancho), len (medio largo en x), vx, vz, alive }; A nace en la
//               banda −z y va hacia +z, B al revés; rompen en el centro. h.z = z de A, h.dir = { x: 0, z: 1 } (de A),
//               h.r = medio ancho, h.len, h.crest (alto).
//   · Fauna:    criaturas { x, z, r, vx, vz, alive } que van de banda a banda; h.height.
//   · Rayos:    { x, z, r, alive, mark (t de la marca), at (t del impacto), struck }; la marca dura de mark a at, el
//               destello de at a at + flash.
//   · Meteoros: { x, z, r, y (altura), alive, mark, at, struck, puddle: { r, until } | null } (charco tras caer).
//   · Canones:  h.guns = [{ x, z, r, dir: { x, z } (gira hacia el juego mientras carga), fireAt (próximo disparo; brilla
//               desde fireAt − charge), shots }, espejo];
//               h.x, h.z, h.dir = los del primer cañón; h.r = medio ancho del carril; items = balas { x, z, r, vx, vz, alive, gun }.
//   · Laser:    centrado: h.x = h.z = 0, h.r = largo de cada mitad, h.angle, h.dir = { cos, sin }, h.width, h.height;
//               items = [].
// Eventos: hazardWarn2 { h }, hazardStart2 { h }, hazardHit2 { h, p?, ball?, x, z }, hazardEnd2 { h }; cannonHop { c, x, z }.
// API: sim.hazardStart(kind?) (sin kind, el siguiente de la bolsa del estadio) y sim.hazardBusy().
// Cañones fijos (features.cannons): mismas parejas espejo; cada uno lleva alpha, phase, solid y hopTo como las setas.
// ═══════════════════════════════════════════════════════════════════════════
const SH = ARC.StadiumHazards, CNH = FF.Cannons.Hop;
const HZ_BODY = C.Body.RootCapsule.radius;

// Port 1:1 de ArcadeRules.hazard* / cannonSpotOk / cannonPick (HL y HW son los de la cancha en juego).
const HZR = {
	value(v, size) { if (v && typeof v === 'object') { const x = v[size || 'Amplio']; return x !== undefined ? x : v.Amplio !== undefined ? v.Amplio : v.Gigante; } return v; },
	kinds(stadium) { return (stadium && SH.ByStadium[stadium]) || []; },
	params(stadium, kind) {
		const out = Object.assign({}, SH.Kinds[kind] || {}), sk = stadium && SH.Skins[stadium] && SH.Skins[stadium][kind];
		if (sk) Object.assign(out, sk);
		out.skin = out.skin || kind;
		return out;
	},
	maxX(r) { return HL - F.AreaDepth - SH.AreaMargin - r; },
	spotOk(x, z, r) { return Math.abs(x) <= HZR.maxX(r) + 1e-9 && Math.abs(z) <= HW - SH.EdgeMargin - r + 1e-9 && hyp(x, z) >= r + 1 - 1e-9; },
	clampSpot(x, z, r) {
		const mx = HZR.maxX(r), mz = HW - SH.EdgeMargin - r;
		x = clamp(x, -mx, mx); z = clamp(z, -mz, mz);
		const d = hyp(x, z), rc = r + 1;
		if (d < rc) { if (d < 1e-6) return { x: rc, z: 0 }; x = (x / d) * rc; z = (z / d) * rc; }
		return { x, z };
	},
	strikeSpot(rng, fx, fz, near, r) {
		let x, z;
		if (near && near > 0) { const a = rng() * TWO_PI, d = Math.sqrt(rng()) * near; x = fx + Math.cos(a) * d; z = fz + Math.sin(a) * d; }
		else { x = (rng() * 2 - 1) * HZR.maxX(r); z = (rng() * 2 - 1) * (HW - SH.EdgeMargin - r); }
		return HZR.clampSpot(x, z, r);
	},
	waveZ(el, width, speed) { const z = -HW + width / 2 + speed * Math.max(0, el); return z >= 0 ? { z: 0, done: true } : { z, done: false }; },
	wavePush(px, pz, py, pr, zA, width, push, crest) {
		if (py > crest || Math.abs(px) > HZR.maxX(0)) return 0;
		const h = width / 2 + pr, inA = Math.abs(pz - zA) <= h, inB = Math.abs(pz + zA) <= h;
		return inA && inB ? 0 : inA ? push : inB ? -push : 0;
	},
	faunaLane(rng, r, weave, used, avoid, gap, prefer, spread) {
		const lo = F.CenterCircleRadius + r + weave + 2, hi = HZR.maxX(r + weave);
		if (hi <= lo) return null;
		for (let i = 0; i < 30; i++) {
			let x = (lo + rng() * (hi - lo)) * (rng() < 0.5 ? -1 : 1);
			if (prefer !== undefined && prefer !== null && i < 15) x = clamp(Math.abs(prefer) + (rng() * 2 - 1) * (spread || 0), lo, hi) * (prefer < 0 ? -1 : 1);
			let ok = true;
			for (const u of used) if (Math.min(Math.abs(x - u), Math.abs(x + u)) < gap) ok = false;
			for (const a of avoid || []) if (Math.min(Math.abs(x - a.x), Math.abs(x + a.x)) < (a.radius || 0) + r + weave + 1) ok = false;
			if (ok) return x;
		}
		return null;
	},
	faunaPos(laneX, el, offset, phase, P) {
		const zl = HW - SH.EdgeMargin - P.radius, L = 2 * zl, s = (((P.speed * el + offset) % (2 * L)) + 2 * L) % (2 * L);
		const fwd = s <= L, z = fwd ? -zl + s : zl - (s - L), w = TWO_PI / P.weavePeriod;
		return { x: laneX + P.weave * Math.sin(w * el + phase), z, vx: P.weave * w * Math.cos(w * el + phase), vz: fwd ? P.speed : -P.speed };
	},
	touches(px, pz, py, pr, ix, iz, ir, ih) { return py <= ih && (px - ix) * (px - ix) + (pz - iz) * (pz - iz) <= (ir + pr) * (ir + pr); },
	push(px, pz, cx, cz, f) { const dx = px - cx, dz = pz - cz, d = hyp(dx, dz); return d < 1e-6 ? { x: 0, z: 0 } : { x: (dx / d) * f, z: (dz / d) * f }; },
	// El balón solo recibe empuje de lado (z) y hacia arriba: nunca hacia una portería.
	ballKick(b, sideZ, push, up) { b.vy = Math.max(b.vy, up); b.vz += (sideZ >= 0 ? 1 : -1) * push; },
	meteorY(since, warn, drop) { const f = clamp(since / warn, 0, 1); return drop * (1 - f * f); },
	laserArm() { return Math.min(HZR.maxX(0), HW - SH.Kinds.Laser.armInset); },
	laserAngle(el, a0, spin, w) { return a0 + spin * w * Math.max(0, el); },
	laserHits(px, pz, py, pr, ang, arm, width, height) {
		if (py > height) return false;
		const ux = Math.cos(ang), uz = Math.sin(ang);
		return Math.abs(px * ux + pz * uz) <= arm + pr && Math.abs(-px * uz + pz * ux) <= width / 2 + pr;
	},
	gunAim(gx, gz, tx, tz, maxDeg) {
		const nz = gz > 0 ? -1 : 1, dx = tx - gx, dz = tz - gz;
		let a = Math.atan2(dx, dz * nz);
		if (dz * nz <= 0) a = dx >= 0 ? Math.PI / 2 : -Math.PI / 2;
		const m = maxDeg * RAD;
		a = clamp(a, -m, m);
		return { x: Math.sin(a), z: Math.cos(a) * nz };
	},
	cannonMaxX(r) { return Math.min(HL * CNH.xFrac[1], HL - F.AreaDepth - CNH.areaMargin - r); },
	cannonSpotOk(x, z, r, others) {
		const ax = Math.abs(x), inset = HW - Math.abs(z);
		if (ax < HL * CNH.xFrac[0] - 1e-9 || ax > HZR.cannonMaxX(r) + 1e-9) return false;
		if (inset < CNH.bandInset[0] - 1e-9 || inset > CNH.bandInset[1] + 1e-9) return false;
		for (const o of others || []) if (hyp(o.x - x, o.z - z) < CNH.clear + r) return false;
		return true;
	},
	cannonPick(rng, r, others, from, prefer, spread) {
		const lo = HL * CNH.xFrac[0], hi = HZR.cannonMaxX(r);
		for (let i = 0; i < CNH.tries; i++) {
			let x = (lo + rng() * (hi - lo)) * (rng() < 0.5 ? -1 : 1);
			if (prefer !== undefined && prefer !== null && i < CNH.tries / 2) x = clamp(Math.abs(prefer) + (rng() * 2 - 1) * (spread || 0), lo, hi) * (prefer < 0 ? -1 : 1);
			const inset = CNH.bandInset[0] + rng() * (CNH.bandInset[1] - CNH.bandInset[0]), z = (HW - inset) * (rng() < 0.5 ? -1 : 1);
			const far = !from || Math.min(hyp(x - from.x, z - from.z), hyp(x + from.x, z + from.z)) >= CNH.minMove;
			if (far && HZR.cannonSpotOk(x, z, r, others) && HZR.cannonSpotOk(-x, -z, r, others)) return { x, z };
		}
		return null;
	},
};

Object.assign(Sim.prototype, {
	// Estado de los peligros (se crea en el primer paso: los cañones fijos ya existen).
	hzEnsure() {
		if (this.hz && this.hz.active) return this.hz;
		// (Los peligros con hora fija del §3.23 llevan su propio reloj, this.hzClock, en updateHazards de 03_sim_actions.)
		this.hz = Object.assign(this.hz || {}, { active: [], next: Infinity, bag: [], last: null, seq: 0 });
		if (this.opts.hazardsAuto) this.hz.next = this.t + SH.AutoFirst;
		this.hzStats = { started: {}, hits: {}, ballHits: {}, stumbles: 0, stuns: 0, downTime: 0, maxPerPlayer: 0, dodges: 0 };
		this.hzCannonsInit();
		return this.hz;
	},
	hazardKinds() { return HZR.kinds(this.opts.stadium); },
	// ¿Hay un peligro en marcha (avisando o activo)? El director no lanza otra dinámica grande mientras tanto.
	hazardBusy() { return !!(this.hz && this.hz.active && this.hz.active.some((h) => h.phase !== 'fin')); },
	hzWarning() { return !!(this.hz && this.hz.active && this.hz.active.some((h) => h.phase === 'aviso')); },
	// Lanza un peligro (sin kind: el siguiente de la bolsa de su estadio; todos salen antes de repetir). Devuelve el
	// peligro o null (balón parado, ya hay uno, o el estadio no tiene).
	hazardStart(kind) {
		const hz = this.hzEnsure();
		if (!this.playing || this.hazardBusy()) return null;
		const fromBag = !kind;
		if (!kind) { const list = this.hazardKinds(); if (!list.length) return null; kind = bagNext(hz.bag, list, hz.last, this.rng); }
		if (!SH.Kinds[kind]) return null;
		const t = this.t, P = HZR.params(this.opts.stadium, kind);
		const h = { id: ++hz.seq, kind, stadium: this.opts.stadium, skin: P.skin, label: P.label, phase: 'aviso', t0: t, warnUntil: t + SH.Warning, until: t + SH.Warning, x: 0, z: 0, r: 0, dir: null, items: [], P, hits: {}, marks: {}, dodge: {}, dodged: {}, ballAt: -9 };
		this['hzSetup' + kind](h, P);
		// [U-17 · auditoría] De uno en uno: un peligro de U-16 dura 6–15 s y el director solo miraba los primeros segundos.
		// Si en todo su tramo (más el aviso del peligro con hora fija y el margen HazardGap) cae un disparo del §3.23, no
		// empieza; lo que había salido de la bolsa vuelve a ella. Las pruebas de 04f (hazardsAuto) no pasan por aquí.
		if (!this.opts.hazardsAuto) {
			const g = ARC.Director.HazardGap || 0, warnMax = periodicElems(this.opts.stadium).reduce((a, e) => Math.max(a, e.warning || 0), 0);
			if (periodicFireTimes(this.opts.stadium, t - g, h.until + warnMax + g).length) { if (fromBag) hz.bag.push(kind); return null; }
		}
		hz.active.push(h); hz.last = kind; hz.next = Infinity;
		this.hzStats.started[kind] = (this.hzStats.started[kind] || 0) + 1;
		this.emit('hazardWarn2', { h });
		return h;
	},

	// ── Preparación (durante el aviso las piezas ya están en su sitio para que se dibujen) ──
	hzSetupOla(h, P) {
		const w = HZR.value(P.width, this.sizeName), sp = HZR.value(P.speed, this.sizeName), half = w / 2, len = HZR.maxX(0), z0 = -HW + half;
		Object.assign(h, { x: 0, z: z0, r: half, len, width: w, speed: sp, crest: P.crest, dir: { x: 0, z: 1 } });
		h.items = [{ x: 0, z: z0, r: half, len, vx: 0, vz: 0, alive: true }, { x: 0, z: -z0, r: half, len, vx: 0, vz: 0, alive: true }];
		h.until = h.warnUntil + (HW - half) / sp + P.linger;
	},
	hzSetupFauna(h, P) {
		const n = Math.max(2, HZR.value(P.count, this.sizeName)), used = [], zl = HW - SH.EdgeMargin - P.radius;
		for (let i = 0; i < n / 2; i++) {
			const lane = HZR.faunaLane(this.rng, P.radius, P.weave, used, this.structs || [], P.laneGap, i === 0 ? this.ball.x : null, P.nearBall);
			if (lane === null) break;
			used.push(lane);
			const offset = (i % 2) * 2 * zl, phase = this.rng() * TWO_PI, q = HZR.faunaPos(lane, 0, offset, phase, P);
			const a = { x: q.x, z: q.z, r: P.radius, vx: 0, vz: 0, alive: true, lane, offset, phase, hit: -9 };
			h.items.push(a, { x: -q.x, z: -q.z, r: P.radius, vx: 0, vz: 0, alive: true, lane: -lane, offset, phase, hit: -9 });
		}
		h.height = P.height;
		h.until = h.warnUntil + P.duration;
	},
	hzSetupRayos(h, P) {
		h.n = Math.max(1, Math.floor(HZR.value(P.strikes, this.sizeName) / 2)); h.made = 0; h.rad = HZR.value(P.radius, this.sizeName); h.r = h.rad;
		h.until = h.warnUntil + (h.n - 1) * P.every + P.warn + P.flash;
	},
	hzSetupMeteoros(h, P) {
		h.n = Math.max(1, Math.floor(HZR.value(P.count, this.sizeName) / 2)); h.made = 0; h.rad = HZR.value(P.radius, this.sizeName); h.r = h.rad;
		h.until = h.warnUntil + (h.n - 1) * P.every + P.warn + P.puddle.life;
	},
	hzSetupCanones(h, P) {
		const fixed = (this.features.cannons || []).map((c) => ({ x: c.x, z: c.z })), st = (this.structs || []).map((s) => ({ x: s.x, z: s.z }));
		const at = HZR.cannonPick(this.rng, P.gunRadius, fixed.concat(st), null, this.ball.x, P.nearBall) || { x: HL * 0.5 * (this.rng() < 0.5 ? -1 : 1), z: -(HW - P.bandInset) };
		const dz = at.z > 0 ? -1 : 1, first = h.warnUntil + P.charge;
		h.guns = [{ x: at.x, z: at.z, r: P.gunRadius, dir: { x: 0, z: dz }, fireAt: first, shots: 0 }, { x: -at.x, z: -at.z, r: P.gunRadius, dir: { x: 0, z: -dz }, fireAt: first, shots: 0 }];
		Object.assign(h, { x: at.x, z: at.z, r: P.radius, dir: h.guns[0].dir, charge: P.charge, height: P.height });
		h.travel = (2 * HW - 2 * P.bandInset) / P.speed;
		h.until = first + (P.shots - 1) * P.every + h.travel;
	},
	hzSetupLaser(h, P) {
		const a0 = this.rng() * Math.PI;
		Object.assign(h, { x: 0, z: 0, r: HZR.laserArm(), angle0: a0, angle: a0, spin: this.rng() < 0.5 ? -1 : 1, omega: P.omega, width: P.width, height: P.height, dir: { x: Math.cos(a0), z: Math.sin(a0) } });
		h.until = h.warnUntil + P.duration;
	},

	// ── Paso de cada fotograma (desde arcadeStep) ──
	hzStep(dt) {
		const hz = this.hzEnsure(), t = this.t, playing = this.playing;
		this.hzCannonsStep(dt);
		// Con el balón parado (gol, falta, descanso, saque) no hay peligros: nada en el círculo central durante un saque.
		if (!playing) for (const h of hz.active) if (h.phase !== 'fin') this.hzFinish(h);
		// Pruebas: opts.hazardsAuto lanza uno cada AutoEvery s (espera si el director tiene una dinámica en marcha).
		if (playing && this.opts.hazardsAuto && t >= hz.next) {
			const d = this.dir;
			if (this.hazardBusy() || (d && d.active)) hz.next = t + 2;
			else if (!this.hazardStart()) hz.next = t + 2;
		}
		for (const h of hz.active) {
			if (h.phase === 'aviso' && t >= h.warnUntil) { h.phase = 'activo'; this.emit('hazardStart2', { h }); }
			if (h.phase === 'activo') { this['hzStep' + h.kind](h, dt); if (t >= h.until) this.hzFinish(h); }
		}
		if (hz.active.length) hz.active = hz.active.filter((h) => !(h.phase === 'fin' && t >= h.endAt + SH.EndFade));
		// Medida: tiempo tambaleándose o aturdido por un peligro.
		for (const p of this.players) if (p._hzCause) { if (p.state === 'Tambaleo' || p.stunUntil > t) this.hzStats.downTime += dt; else p._hzCause = null; }
	},
	hzFinish(h) {
		h.phase = 'fin'; h.endAt = this.t; h.until = Math.min(h.until, this.t);
		for (const it of h.items) it.alive = false;
		if (this.opts.hazardsAuto && this.hz) this.hz.next = this.t + lerp(SH.AutoEvery[0], SH.AutoEvery[1], this.rng());
		this.emit('hazardEnd2', { h });
	},
	// Efecto sobre un jugador (una vez cada HitCooldown s por peligro): tambaleo o aturdimiento corto y un empujón.
	hzHitPlayer(h, p, fx) {
		const t = this.t;
		if (t < (h.hits[p.id] || -9)) return false;
		h.hits[p.id] = t + SH.HitCooldown;
		if (fx.vx !== undefined) { p.vx = fx.vx; p.vz = fx.vz; }
		let hurt = false;
		if (fx.stun) hurt = this.stun(p, fx.stun, fx.stunKind || 'peligro');
		else if (fx.stumble !== false) { this.stumble(p, 'peligro'); hurt = p.state === 'Tambaleo'; }
		const S = this.hzStats;
		if (hurt) { p._hzCause = h.kind; if (fx.stun) S.stuns++; else S.stumbles++; }
		S.hits[h.kind] = (S.hits[h.kind] || 0) + 1;
		h.count = h.count || {}; h.count[p.id] = (h.count[p.id] || 0) + 1;
		S.maxPerPlayer = Math.max(S.maxPerPlayer, h.count[p.id]);
		this.emit('hazardHit2', { h, p, x: p.x, z: p.z });
		return true;
	},
	hzHitBall(h, x, z) {
		if (this.t - h.ballAt < 0.3) return;
		h.ballAt = this.t; this.hzBallAt = this.t;
		this.hzStats.ballHits[h.kind] = (this.hzStats.ballHits[h.kind] || 0) + 1;
		this.emit('hazardHit2', { h, ball: true, x, z });
	},
	hzUp(v) { return v * Math.sqrt(this.gMul * this.bm.gravity); }, // en la Luna, el mismo salto en altura
	hzCanTouch(p) { return p.state !== 'Expulsado' && p.state !== 'Lanzado'; },

	// ── Ola: dos olas desde las bandas hacia el centro ──
	hzStepOla(h, dt) {
		const P = h.P, w = HZR.waveZ(this.t - h.warnUntil, h.width, h.speed), A = h.items[0], B = h.items[1], b = this.ball;
		A.z = w.z; B.z = -w.z; A.vz = w.done ? 0 : h.speed; B.vz = -A.vz; h.z = A.z;
		if (w.done) { A.alive = B.alive = false; return; } // rompió en el centro: espuma (linger)
		for (const p of this.players) {
			if (!this.hzCanTouch(p)) continue;
			// Primer contacto con el frente de cada ola: si estás en el aire (has saltado), no tropiezas.
			for (const [k, s] of [[0, 1], [1, -1]]) {
				const front = h.items[k].z + s * h.r, key = p.id + ':' + k;
				if (h.marks[key] || Math.abs(p.x) > h.len || (front - p.z) * s < -HZ_BODY) continue;
				h.marks[key] = p.y > P.crest * 0.5 ? 'salto' : 'ola';
				if (h.marks[key] === 'ola') this.hzHitPlayer(h, p, { stumble: true });
			}
			const push = HZR.wavePush(p.x, p.z, p.y, HZ_BODY, A.z, h.width, P.push, P.crest);
			if (push > 0 ? p.vz < push : push < 0 && p.vz > push) p.vz = push; // te arrastra hacia el centro (de lado)
		}
		if (!b.holder) {
			const bp = HZR.wavePush(b.x, b.z, b.y - BR, BR, A.z, h.width, P.ballCarry, P.crest);
			if (bp) { if (bp > 0 ? b.vz < bp : b.vz > bp) b.vz = bp; this.hzHitBall(h, b.x, b.z); }
		}
	},
	// ── Fauna: criaturas de banda a banda ──
	hzStepFauna(h, dt) {
		const P = h.P, el = this.t - h.warnUntil, b = this.ball, t = this.t;
		for (let i = 0; i + 1 < h.items.length; i += 2) {
			const a = h.items[i], m = h.items[i + 1], q = HZR.faunaPos(a.lane, el, a.offset, a.phase, P);
			a.x = q.x; a.z = q.z; a.vx = q.vx; a.vz = q.vz;
			m.x = -q.x; m.z = -q.z; m.vx = -q.vx; m.vz = -q.vz;
		}
		for (const c of h.items) {
			for (const p of this.players) {
				if (!this.hzCanTouch(p) || !HZR.touches(p.x, p.z, p.y, HZ_BODY, c.x, c.z, c.r, P.height)) continue;
				// Nunca atrapado: se le saca del cuerpo de la criatura.
				const u = HZR.push(p.x, p.z, c.x, c.z, 1), ux = u.x || 1, uz = u.z, R = c.r + HZ_BODY;
				p.x = c.x + ux * R; p.z = clamp(c.z + uz * R, -HW + 1.3, HW - 1.3);
				const sp = hyp(c.vx, c.vz) || 1;
				this.hzHitPlayer(h, p, { stumble: true, vx: (ux * 0.5 + (c.vx / sp) * 0.5) * P.knock, vz: (uz * 0.5 + (c.vz / sp) * 0.5) * P.knock });
			}
			if (!b.holder && HZR.touches(b.x, b.z, b.y - BR, BR, c.x, c.z, c.r, P.height)) {
				const u = HZR.push(b.x, b.z, c.x, c.z, 1), ux = u.x || 1, uz = u.z, vn = b.vx * ux + b.vz * uz;
				b.x = c.x + ux * (c.r + BR); b.z = clamp(c.z + uz * (c.r + BR), -HW + BR, HW - BR);
				if (vn < 0) { b.vx -= 2 * vn * ux; b.vz -= 2 * vn * uz; } // rebote (sin añadir fuerza hacia la portería)
				if (t - c.hit > 0.3) { HZR.ballKick(b, c.vz, P.ballPush, this.hzUp(P.ballUp)); this.hzHitBall(h, c.x, c.z); }
				c.hit = t;
			}
		}
	},
	// Rayos y meteoros: parejas que se marcan en el suelo (la mitad cerca del balón) y caen al acabar su aviso.
	hzSpawnStrikes(h, P, extra) {
		const t = this.t, b = this.ball;
		while (h.made < h.n && t >= h.warnUntil + h.made * P.every) {
			// Las «cercanas» apuntan a donde estará el balón al caer (se ve venir: hay que cambiar de rumbo).
			const f = b.holder || b, fx = f.x + f.vx * P.warn * P.lead, fz = f.z + f.vz * P.warn * P.lead;
			const s = HZR.strikeSpot(this.rng, fx, fz, (h.made % 3) / 3 < P.nearShare ? P.near : 0, h.rad);
			const it = Object.assign({ x: s.x, z: s.z, r: h.rad, vx: 0, vz: 0, alive: true, mark: t, at: t + P.warn, struck: false }, extra);
			h.items.push(it, Object.assign({}, it, { x: -s.x, z: -s.z }));
			h.made++;
		}
	},
	hzStepRayos(h, dt) {
		const P = h.P, t = this.t, b = this.ball;
		this.hzSpawnStrikes(h, P, {});
		for (const it of h.items) {
			if (!it.alive) continue;
			if (!it.struck && t >= it.at) {
				it.struck = true;
				for (const p of this.players) if (this.hzCanTouch(p) && HZR.touches(p.x, p.z, p.y, 0, it.x, it.z, it.r, 14)) this.hzHitPlayer(h, p, { stun: P.stun, stunKind: 'rayo' });
				if (!b.holder && HZR.touches(b.x, b.z, b.y - BR, BR, it.x, it.z, it.r, 12)) { HZR.ballKick(b, b.z - it.z, P.ballPush, this.hzUp(P.ballUp)); this.hzHitBall(h, it.x, it.z); }
			}
			if (it.struck && t >= it.at + P.flash) it.alive = false;
		}
	},
	hzStepMeteoros(h, dt) {
		const P = h.P, t = this.t, b = this.ball, k = Math.exp(-P.puddle.ballDrag * dt);
		this.hzSpawnStrikes(h, P, { y: P.dropHeight, puddle: null });
		for (const it of h.items) {
			if (!it.alive) continue;
			if (!it.struck) {
				it.y = HZR.meteorY(t - it.mark, P.warn, P.dropHeight);
				if (t < it.at) continue;
				it.struck = true; it.y = 0; it.puddle = { r: P.puddle.radius, until: t + P.puddle.life };
				for (const p of this.players) {
					if (!this.hzCanTouch(p) || !HZR.touches(p.x, p.z, p.y, 0, it.x, it.z, it.r, 6)) continue;
					const v = HZR.push(p.x, p.z, it.x, it.z, P.knock);
					this.hzHitPlayer(h, p, { stumble: true, vx: v.x, vz: v.z });
				}
				if (!b.holder && HZR.touches(b.x, b.z, b.y - BR, BR, it.x, it.z, it.r, 6)) { HZR.ballKick(b, b.z - it.z, P.ballPush, this.hzUp(P.ballUp)); this.hzHitBall(h, it.x, it.z); }
				continue;
			}
			// Charco: frena a quien lo pisa (y al balón que rueda por él); no derriba.
			if (t >= it.puddle.until) { it.alive = false; continue; }
			for (const p of this.players) if (p.y === 0 && this.hzCanTouch(p) && hyp(p.x - it.x, p.z - it.z) < it.puddle.r) { p.x -= p.vx * dt * (1 - P.puddle.slow); p.z -= p.vz * dt * (1 - P.puddle.slow); }
			if (!b.holder && b.y - BR < 0.5 && hyp(b.x - it.x, b.z - it.z) < it.puddle.r) { b.vx *= k; b.vz *= k; }
		}
	},
	// ── Cañones del peligro: una pareja en las bandas dispara balas de banda a banda ──
	hzStepCanones(h, dt) {
		const P = h.P, t = this.t, b = this.ball;
		const g0 = h.guns[0], f = b.holder || b;
		// Mientras carga, el cañón gira hacia donde está el juego (como mucho maxAim grados); su pareja, en espejo.
		if (g0.shots < P.shots && t >= g0.fireAt - P.charge) {
			const d = HZR.gunAim(g0.x, g0.z, f.x, f.z, P.maxAim);
			g0.dir = d; h.guns[1].dir = { x: -d.x, z: -d.z }; h.dir = d;
		}
		if (g0.shots < P.shots && t >= g0.fireAt) h.guns.forEach((g, gi) => {
			h.items.push({ x: g.x + g.dir.x * (g.r + P.radius), z: g.z + g.dir.z * (g.r + P.radius), r: P.radius, vx: g.dir.x * P.speed, vz: g.dir.z * P.speed, alive: true, gun: gi, born: t });
			g.shots++; g.fireAt = g.shots < P.shots ? g.fireAt + P.every : Infinity;
		});
		const lim = HW - SH.EdgeMargin;
		for (const it of h.items) {
			if (t - it.born > h.travel || Math.abs(it.z) + it.r > lim || Math.abs(it.x) > HZR.maxX(it.r)) { it.alive = false; continue; }
			it.x += it.vx * dt; it.z += it.vz * dt; // las dos balas de cada pareja se mueven siempre (la pareja sigue en espejo)
			if (!it.alive) continue;
			for (const p of this.players) {
				if (!this.hzCanTouch(p) || !HZR.touches(p.x, p.z, p.y, HZ_BODY, it.x, it.z, it.r, P.height)) continue;
				if (this.hzHitPlayer(h, p, { stumble: true, vx: (it.vx / P.speed) * P.knock, vz: (it.vz / P.speed) * P.knock })) { it.alive = false; break; }
			}
			if (it.alive && !b.holder && HZR.touches(b.x, b.z, b.y - BR, BR, it.x, it.z, it.r, P.height)) { HZR.ballKick(b, it.vz, P.ballPush, this.hzUp(P.ballUp)); this.hzHitBall(h, it.x, it.z); it.alive = false; }
		}
	},
	// ── Láser: un haz gira alrededor del centro; hay que saltarlo ──
	hzStepLaser(h, dt) {
		const P = h.P, b = this.ball;
		h.angle = HZR.laserAngle(this.t - h.warnUntil, h.angle0, h.spin, h.omega);
		const ux = Math.cos(h.angle), uz = Math.sin(h.angle); h.dir = { x: ux, z: uz };
		for (const p of this.players) {
			if (!this.hzCanTouch(p) || !HZR.laserHits(p.x, p.z, p.y, HZ_BODY, h.angle, h.r, h.width, h.height)) continue;
			const s = (p.x * ux + p.z * uz >= 0 ? 1 : -1) * h.spin; // empuja en el sentido del giro
			this.hzHitPlayer(h, p, { stumble: true, vx: -uz * s * P.knock, vz: ux * s * P.knock });
		}
		if (!b.holder && HZR.laserHits(b.x, b.z, b.y - BR, BR, h.angle, h.r, h.width, h.height) && this.t - h.ballAt > 0.6) { b.vy = Math.max(b.vy, this.hzUp(P.ballUp)); this.hzHitBall(h, b.x, b.z); }
	},

	// ── Cañones fijos que cambian de sitio por las bandas (por turnos, parejas espejo, con el aviso de las setas) ──
	hzCannonsInit() {
		const cs = (this.features && this.features.cannons) || [], pairs = [], used = new Set();
		for (const a of cs) {
			if (used.has(a)) continue;
			const b = cs.find((q) => q !== a && !used.has(q) && Math.abs(q.x + a.x) < 0.5 && Math.abs(q.z + a.z) < 0.5);
			if (!b) continue;
			used.add(a); used.add(b); pairs.push({ a, b, hop: null });
		}
		for (const c of cs) Object.assign(c, { alpha: 1, phase: 'Solido', solid: true, hopTo: null });
		this.hzGuns = { pairs, next: this.t + lerp(CNH.first[0], CNH.first[1], this.rng()), last: null, hops: 0, blocked: 0 };
	},
	hzCannonOthers(skip) {
		const out = this.u12Others ? this.u12Others(null) : [];
		for (const P of this.hzGuns.pairs) if (P !== skip) for (const c of [P.a, P.b]) { out.push({ x: c.x, z: c.z }); if (P.hop) out.push({ x: P.hop.x, z: P.hop.z }, { x: -P.hop.x, z: -P.hop.z }); }
		for (const s of this.structs || []) out.push({ x: s.x, z: s.z });
		return out;
	},
	hzCannonsStep() {
		const G = this.hzGuns;
		if (!G || !G.pairs.length) return;
		const t = this.t, hopping = G.pairs.some((P) => P.hop);
		if (!this.playing) { if (!hopping && G.next < t + 2) G.next = t + 2 + this.rng() * 3; } // fuera del juego el reloj no corre
		else if (t >= G.next && !hopping) {
			if ((this.dirWarning && this.dirWarning()) || this.hzWarning()) G.next = t + ARC.Director.HopHold; // no encima de otro aviso
			else {
				const cands = G.pairs.length > 1 ? G.pairs.filter((P) => P !== G.last) : G.pairs, P = cands[Math.floor(this.rng() * cands.length)];
				const to = HZR.cannonPick(this.rng, P.a.r, this.hzCannonOthers(P), { x: P.a.x, z: P.a.z });
				if (to) { P.hop = { t0: t, x: to.x, z: to.z }; G.hops++; G.last = P; this.emit('cannonHop', { c: P.a, x: to.x, z: to.z }); }
				else G.blocked++;
				G.next = t + lerp(CNH.every[0], CNH.every[1], this.rng());
			}
		}
		for (const P of G.pairs) {
			let solid = true, alpha = 1, ph = 'Solido';
			if (P.hop) {
				const el = t - P.hop.t0, st = U12.phase(el);
				ph = st.name; solid = st.solid; alpha = U12.alpha(el);
				if (st.moved && P.a.x !== P.hop.x) { P.a.x = P.hop.x; P.a.z = P.hop.z; P.b.x = -P.hop.x; P.b.z = -P.hop.z; }
				if (st.name === 'Solido') { P.hop = null; for (const c of [P.a, P.b]) c.cd = Math.max(c.cd, t + FF.Cannons.cooldown); } // no dispara nada más reaparecer
			}
			for (const c of [P.a, P.b]) {
				c.solid = solid; c.alpha = alpha; c.phase = ph;
				c.hopTo = P.hop ? { x: c === P.a ? P.hop.x : -P.hop.x, z: c === P.a ? P.hop.z : -P.hop.z } : null;
				if (!solid) c.cd = Math.max(c.cd, t + 0.1); // deshilándose, ausente o cosiéndose: no dispara
			}
		}
	},

	// ── Bots: esquivan lo que se ve venir (según su nivel, SH.BotDodge) ──
	hzDodges(p, h) {
		if (h.dodge[p.id] === undefined) {
			const name = Object.keys(C.Bots.Levels).find((k) => C.Bots.Levels[k] === p.level) || 'Boton';
			h.dodge[p.id] = this.rng() < (SH.BotDodge[name] !== undefined ? SH.BotDodge[name] : 0.5);
		}
		return h.dodge[p.id];
	},
	hzBots() {
		const t = this.t;
		for (const p of this.players) {
			if (!p.brain || p.down || p.state === 'Expulsado' || p.state === 'Lanzado' || p.catapult) continue;
			let rx = 0, rz = 0, jump = false;
			const away = (x, z, w) => { const d = hyp(p.x - x, p.z - z) || 1; rx += ((p.x - x) / d) * w; rz += ((p.z - z) / d) * w; };
			for (const h of this.hz.active) {
				if (h.phase === 'fin' || !this.hzDodges(p, h)) continue;
				const rx0 = rx, rz0 = rz, j0 = jump;
				if (h.kind === 'Ola' && h.phase === 'activo' && Math.abs(p.x) <= h.len) {
					for (const [k, s] of [[0, 1], [1, -1]]) { const gap = (p.z - (h.items[k].z + s * h.r)) * s - HZ_BODY; if (!h.marks[p.id + ':' + k] && gap > 0 && gap < h.speed * 0.14) jump = true; }
				} else if (h.kind === 'Laser' && h.phase === 'activo') {
					const ahead = HZR.laserAngle(t + 0.12 - h.warnUntil, h.angle0, h.spin, h.omega);
					if (!HZR.laserHits(p.x, p.z, 0, HZ_BODY, h.angle, h.r, h.width, h.height) && HZR.laserHits(p.x, p.z, 0, HZ_BODY, ahead, h.r, h.width, h.height)) jump = true;
					// Cerca del centro el haz va despacio: se le deja atrás andando en su sentido.
					const rho = hyp(p.x, p.z), soon = HZR.laserAngle(t + 0.8 - h.warnUntil, h.angle0, h.spin, h.omega);
					if (rho < 26 && HZR.laserHits(p.x, p.z, 0, HZ_BODY + 2, soon, h.r, h.width, h.height)) { const s = (p.x * h.dir.x + p.z * h.dir.z >= 0 ? 1 : -1) * h.spin; rx += -h.dir.z * s * 1.5; rz += h.dir.x * s * 1.5; }
				} else if (h.kind === 'Rayos' || h.kind === 'Meteoros') {
					for (const it of h.items) {
						if (!it.alive) continue;
						if (!it.struck && hyp(p.x - it.x, p.z - it.z) < it.r + 2.5) away(it.x, it.z, 2);
						else if (it.puddle && hyp(p.x - it.x, p.z - it.z) < it.puddle.r + 1) away(it.x, it.z, 0.6);
					}
				} else if (h.kind === 'Fauna' && h.phase === 'activo') {
					for (const c of h.items) { const fx = c.x + c.vx * 0.5, fz = c.z + c.vz * 0.5; if (hyp(p.x - fx, p.z - fz) < c.r + 4.5) away(fx, fz, 1.5); }
				} else if (h.kind === 'Canones') {
					for (const it of h.items) {
						if (!it.alive) continue;
						const ahead = (p.z - it.z) * Math.sign(it.vz);
						if (Math.abs(p.x - it.x) < it.r + HZ_BODY + 1.5 && ahead > 0 && ahead < 30) rx += (p.x >= it.x ? 1 : -1) * 2;
					}
				}
				if ((rx !== rx0 || rz !== rz0 || jump !== j0) && !h.dodged[p.id]) { h.dodged[p.id] = true; this.hzStats.dodges++; } // medida: lo vio venir
			}
			if (jump && p.state === 'Erguido' && p.y === 0 && !p.pinned) { p.vy = C.Body.JumpPower; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
			if (hyp(rx, rz) > 1e-3) {
				const dx = (p.in ? p.in.dx : 0) + rx, dz = (p.in ? p.in.dz : 0) + rz, l = hyp(dx, dz) || 1;
				p.in = { dx: dx / l, dz: dz / l, sprint: p.stamina > 30 };
			}
		}
	},
});

// Los bots esquivan después de decidir (arcadeBots es lo último que fija su entrada antes de moverse).
const _hzArcadeBots = Sim.prototype.arcadeBots;
Sim.prototype.arcadeBots = function () { _hzArcadeBots.call(this); if (this.playing && this.hz && this.hz.active && this.hz.active.length) this.hzBots(); };
