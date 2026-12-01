// ═══════════════════════════════════════════════════════════════════════════
// Acciones: movimiento, manos (matriz), placajes, catapulta, balón, bots, peligros
// ═══════════════════════════════════════════════════════════════════════════
const ZERO_IN = () => ({ dx: 0, dz: 0, sprint: false });

Object.assign(Sim.prototype, {
	// ── Jugadores ────────────────────────────────────────────────────────
	handMult(p) {
		const H = C.Hands;
		const L = p.hands.L.kind, R = p.hands.R.kind;
		let m = 1, sprintOK = true;
		if (L === 'Balon' && R === 'Balon') { m = H.HugSpeedMult; sprintOK = false; }
		else if (L === 'Balon' || R === 'Balon') m = H.CarryOneSpeedMult;
		const rivals = (L === 'Rival' ? 1 : 0) + (R === 'Rival' ? 1 : 0);
		if (rivals === 1) { m = Math.min(m, H.HoldRivalSpeedMult); sprintOK = false; }
		if (rivals === 2) m = 0;
		const mates = (L === 'Companero' ? 1 : 0) + (R === 'Companero' ? 1 : 0);
		if (mates === 1) m = Math.min(m, H.TowSpeedMult);
		if (p.catapult && p.catapult.role === 'launcher') m = 0;
		if (p.heldBy.size > 0) m = Math.min(m, H.HeldByRivalSpeedMult);
		return { m, sprintOK };
	},
	canUseHands(p) {
		return (p.state === 'Erguido' || p.state === 'Tambaleo' || p.state === 'Aire') && !p.lunge && !(p.catapult && p.catapult.role === 'projectile');
	},
	isProtected(p) { return this.t < p.protectUntil || p.state === 'Levantandose'; },

	updatePlayer(p, dt, playing) {
		const B = C.Body, now = this.t;
		p.stateT += dt;
		if (p.state === 'Expulsado') { if (now >= p.sinBinUntil) this.endSinBin(p); return; }
		if (p.tackleCd > 0) p.tackleCd -= dt;
		if (p.apartarCd > 0) p.apartarCd -= dt;
		// Estados con temporizador.
		if (p.state === 'Tambaleo' && p.stateT >= B.StumbleDuration) { p.state = 'Erguido'; p.stateT = 0; }
		else if (p.state === 'Caido') {
			p.downT += dt; p.stats.timeOnGround += dt;
			const floor = Math.max(p.minDown, 0);
			if (p.downT >= Math.max(B.GetUpAuto, floor) || (p.wantGetUp && p.downT >= Math.max(B.GetUpMinDown, floor))) { p.state = 'Levantandose'; p.stateT = 0; p.wantGetUp = false; }
		} else if (p.state === 'Levantandose' && p.stateT >= B.GetUpAnim) { p.state = 'Erguido'; p.stateT = 0; p.protectUntil = now + B.GetUpProtection; }

		// Vertical.
		if (!p.pinned && (p.y > 0 || p.vy > 0)) {
			p.vy -= GRAV * this.gMul * dt; p.y += p.vy * dt;
			if (p.y <= 0 && p.vy <= 0) { const impact = -p.vy; p.y = 0; p.vy = 0; this.land(p, impact); }
			if (p.y > F.CeilingHeight - 7) { p.y = F.CeilingHeight - 7; if (p.vy > 0) p.vy = 0; } // techo invisible
		}
		if (p.state === 'Lanzado') this.flightUpdate(p);

		// Entrada y movimiento.
		const inp = playing ? p.in : ZERO_IN();
		let wx = inp.dx, wz = inp.dz, wl = hyp(wx, wz);
		if (wl > 1) { wx /= wl; wz /= wl; wl = 1; }
		const sc = B.StateControl[p.state];
		const ctrl = sc ? sc.control : 1;
		const hm = this.handMult(p);
		if (p.stamina <= 0) p.canSprint = false; else if (p.stamina >= B.Stamina.MinToSprint) p.canSprint = true;
		const sprint = !!inp.sprint && wl > 0.1 && hm.sprintOK && p.canSprint && !p.lunge && ctrl > 0.5;
		p.sprinting = sprint;
		const vmax = (sprint ? B.SprintSpeed : B.RunSpeed) * hm.m * this.speedMult(p);

		if (p.lunge) this.lungeUpdate(p, dt);
		else if (p.pinned) { p.vx = p.vz = 0; }
		else if (p.state === 'Lanzado') { /* conserva la velocidad del vuelo */ }
		else if (p.state === 'Caido' || p.state === 'Levantandose') { const k = Math.exp(-7 * dt); p.vx *= k; p.vz *= k; }
		else {
			const tx = wx * vmax * ctrl, tz = wz * vmax * ctrl;
			let traction = 1;
			const st = C.Stadiums[this.opts.stadium];
			if (st && p.y === 0) for (const e of st.elements) if (e.kind === 'Hielo' && hyp(p.x, p.z) < e.radius) traction = e.traction;
			if (p.y === 0 && this.evt && this.evt.name === 'Hielo') traction = Math.min(traction, ARC.ArenaEvents.List.Hielo.traction); // [U-09]
			const dvx = tx - p.vx, dvz = tz - p.vz, dl = hyp(dvx, dvz);
			const accelerating = hyp(tx, tz) >= p.speed;
			// [U-10] Controles más ágiles (Config.Arcade.Feel): arranca, frena y gira antes; más control en el aire.
			const FE = ARC.Feel;
			const rate = (accelerating ? Math.max(vmax, B.RunSpeed * 0.5) / (B.AccelTime * FE.accelTimeMult) : B.RunSpeed / (B.BrakeTime * FE.brakeTimeMult)) * traction * (p.y > 0 ? FE.airControl : 1);
			const stp = rate * dt;
			if (dl <= stp) { p.vx = tx; p.vz = tz; } else { p.vx += (dvx / dl) * stp; p.vz += (dvz / dl) * stp; }
			// Orientación y giro brusco.
			if (wl > 0.1 && ctrl > 0) {
				const target = Math.atan2(wz, wx);
				const vang = p.speed > 4 ? Math.atan2(p.vz, p.vx) : target;
				if (FE.turnStumble && Math.abs(angDiff(vang, target)) > B.TurnStumbleAngle * RAD && p.speed >= B.SprintSpeed * B.TurnStumbleSpeedFrac && p.state === 'Erguido' && p.y === 0) this.stumble(p, 'giro');
				const maxTurn = FE.turnRateDeg * RAD * dt;
				p.fa += clamp(angDiff(p.fa, target), -maxTurn, maxTurn);
			}
		}
		p.x += p.vx * dt; p.z += p.vz * dt;
		const mz = HW - 1.3;
		// Se puede entrar en la portería con el balón (la red mide 9 studs): el gol es «el balón entero cruza la línea».
		// [U-09] Nadie entra en su PROPIA portería (ni empujado por el balón): evita goles en propia al llevar el balón.
		const pMouth = Math.sign(p.x) !== p.side && (inMouth(Math.sign(p.x), p.z, -1.3) || (p.state === 'Lanzado' && inMouth(Math.sign(p.x), p.z, 1))); // un lanzado fuera de la boca choca con la pared
		const mx = (pMouth ? HL + F.GoalNetDepth : HL) - 1.3;
		if (p.x > mx) { p.x = mx; if (p.vx > 0) p.vx = 0; } else if (p.x < -mx) { p.x = -mx; if (p.vx < 0) p.vx = 0; }
		if (Math.abs(p.x) > HL - 1.3 && !pMouth) { p.x = Math.sign(p.x) * (HL - 1.3); }
		if (p.z > mz) { p.z = mz; if (p.vz > 0) p.vz = 0; } else if (p.z < -mz) { p.z = -mz; if (p.vz < 0) p.vz = 0; }
		// Estructuras del estadio (§3.23): sólidas a ras de suelo.
		for (const st of this.structs || []) {
			const dx = p.x - st.x, dz = p.z - st.z, d = hyp(dx, dz), R = st.radius + 1.3;
			if (d < R && d > 1e-6 && p.y < 8) { p.x = st.x + dx / d * R; p.z = st.z + dz / d * R; }
		}

		// Resistencia (la costura del brazalete).
		const S = B.Stamina;
		let drain = sprint ? S.SprintDrain : 0;
		for (const h of [p.hands.L, p.hands.R]) {
			if (h.kind === 'Rival') drain += S.HandCost.Media * S.RivalHoldMultiplier;
			else if (h.kind === 'Companero') drain += p.catapult ? S.HandCost.Media : S.HandCost.Baja;
		}
		if (drain > 0) { p.stamina = Math.max(0, p.stamina - drain * dt); p.regenAt = now + S.RegenDelay; }
		else if (now >= p.regenAt) p.stamina = Math.min(S.Max, p.stamina + S.Regen * (p.role === 'Corredor' ? 1 + S.CorredorRegenBonus : 1) * dt);
	},
	land(p, impact) {
		if (p.state === 'Aire') { p.state = 'Erguido'; p.stateT = 0; if (impact > C.Body.HardLandingSpeed) this.knockDown(p, 0, 0, C.Body.HardLandingDown, null, 'aterrizaje'); }
		else if (p.state === 'Lanzado') {
			p.state = 'Tambaleo'; p.stateT = 0;
			p.vx *= 0.25; p.vz *= 0.25;
			if (p.flight) p.flight.landedAt = this.t;
			p.projCd = this.t + C.Catapult.ProjectileCooldown;
			this.emit('land', { p });
		}
	},
	stumble(p, why) {
		if (this.isProtected(p) || p.state !== 'Erguido' && p.state !== 'Aire') return;
		p.state = 'Tambaleo'; p.stateT = 0;
		this.emit('stumble', { p, why });
	},
	knockDown(p, ix, iz, minDown, by, why) {
		if (p.state === 'Caido' || p.state === 'Expulsado') return;
		this.cancelSessionsFor(p);
		const hug = p.hands.L.kind === 'Balon' && p.hands.R.kind === 'Balon';
		if (this.ball.holder === p && !hug) {
			p.stats.lostCarry = (p.stats.lostCarry || 0) + 1;
			this.detachBall(ix * 0.6, iz * 0.6, 9);
		}
		this.releaseAll(p, !hug);
		p.state = 'Caido'; p.stateT = 0; p.downT = 0; p.minDown = minDown || 0; p.lunge = null; p.pinned = false;
		p.vx = ix * 0.5; p.vz = iz * 0.5; p.stats.falls++; this.log.falls++;
		this.emit('fall', { p, by, why });
		if (this.playing && this.rng() < 0.5) this.say('Caida', {});
	},

	// ── Balón ────────────────────────────────────────────────────────────
	// Parada: un defensor toca (o agarra) en su área un tiro rival que iba hacia su portería.
	checkSave(p) {
		const b = this.ball, s = b.shotBy;
		if (!s || s.team === p.team || this.t - b.shotAt > 2.5) return;
		b.shotBy = null;
		if (Math.abs(p.x - p.side * HL) > F.AreaDepth + 4 || b.vx * p.side <= 0) return;
		p.stats.saves++;
		this.emit('save', { p, keeper: true });
	},
	attachBall(p, side) {
		const b = this.ball;
		if (b.holder && b.holder !== p) { const h = b.holder; for (const s of ['L', 'R']) if (h.hands[s].kind === 'Balon') h.hands[s].kind = 'Libre'; }
		this.checkSave(p);
		this.arcadeAttach(p, b.passer); // [U-07] tiro de primera y cadena de pases
		b.holder = p; b.lastTouch = p; b.passer = null; b.stuckT = 0;
		p.hands[side].kind = 'Balon'; p.hands[side].target = null; p.hands[side].seeking = false;
		this.emit('grab', { p });
	},
	detachBall(vx, vz, vy) {
		const b = this.ball, h = b.holder;
		if (!h) return;
		for (const s of ['L', 'R']) if (h.hands[s].kind === 'Balon') h.hands[s].kind = 'Libre';
		b.holder = null; b.vx = vx; b.vz = vz; b.vy = vy === undefined ? 5 : vy;
		b.noPickup[h.id] = this.t + 0.25;
	},
	throwBall(p, dx, dz, charge, assist) {
		const b = this.ball;
		if (b.holder !== p || !this.canUseHands(p) && p.state !== 'Erguido') return false;
		const H = C.Hands;
		const frac = clamp((charge - H.PassChargeMin) / (H.PassChargeMax - H.PassChargeMin), 0, 1);
		this.endPull(p);
		const pm = this.passMods(p); // [U-09] fuerza de pase de la posición y Pase bomba
		let range = lerp(H.PassRangeMin, H.PassRangeMax, frac) * passPower(p.role) * pm.range;
		let d = V.unit({ x: dx, z: dz });
		if (d.x === 0 && d.z === 0) d = { x: p.fx, z: p.fz };
		if (assist) {
			let best = null, bestA = H.PassAngleDeg * RAD;
			for (const q of this.players) {
				if (q.team !== p.team || q === p || q.state === 'Expulsado' || q.down) continue;
				const vv = { x: q.x - p.x, z: q.z - p.z }, dd = V.len(vv);
				if (dd < 5 || dd > range + 14) continue;
				const a = Math.acos(clamp(V.dot(V.unit(vv), d), -1, 1));
				if (a < bestA) { best = q; bestA = a; }
			}
			if (best) {
				const tx = best.x + best.vx * 0.4 - p.x, tz = best.z + best.vz * 0.4 - p.z;
				d = V.unit({ x: tx, z: tz });
				range = clamp(hyp(tx, tz), H.PassRangeMin * 0.6, H.PassRangeMax + 6);
			}
		}
		const pitch = 30 * RAD;
		const v = Math.sqrt((range * GRAV) / Math.sin(2 * pitch));
		for (const s of ['L', 'R']) if (p.hands[s].kind === 'Balon') p.hands[s].kind = 'Libre';
		b.holder = null;
		b.x = p.x + d.x * 3; b.z = p.z + d.z * 3; b.y = Math.max(b.y, BR + 1.4);
		b.vx = d.x * v * Math.cos(pitch) + p.vx * 0.3; b.vz = d.z * v * Math.cos(pitch) + p.vz * 0.3; b.vy = v * Math.sin(pitch);
		b.lastTouch = p; b.passer = p; b.noPickup[p.id] = this.t + C.Hands.RegrabCooldown + 0.15;
		p.regrabUntil = this.t + C.Hands.RegrabCooldown + 0.15;
		p.stats.passes++; this.log.passes++;
		p.fa = Math.atan2(d.z, d.x);
		const recv = this.players.filter((q) => q.team === p.team && q !== p && !q.down).sort((u, w) => hyp(u.x - b.x - b.vx * 0.6, u.z - b.z - b.vz * 0.6) - hyp(w.x - b.x - b.vx * 0.6, w.z - b.z - b.vz * 0.6))[0];
		this.afterPass(p, recv || null, (2 * b.vy) / GRAV);
		this.emit('pass', { p, range });
		return true;
	},
	updateBall(dt) {
		const b = this.ball, h = b.holder;
		if (h) {
			const hug = h.hands.L.kind === 'Balon' && h.hands.R.kind === 'Balon';
			const fx = h.fx, fz = h.fz, rx = -fz, rz = fx;
			let tx, tz, ty;
			if (h.catapult && h.catapult.role === 'projectile' || h.state === 'Lanzado') { tx = h.x + fx * 2.2; tz = h.z + fz * 2.2; ty = h.y + 3.8; }
			else if (h.state === 'Caido' || h.state === 'Levantandose') { tx = h.x + fx * 3.1; tz = h.z + fz * 3.1; ty = BR; }
			else if (hug) { tx = h.x + fx * (1.3 + BR * 0.62); tz = h.z + fz * (1.3 + BR * 0.62); ty = h.y + 3.9; }
			else { tx = h.x + fx * 2.3 + rx * 3.1; tz = h.z + fz * 2.3 + rz * 3.1; ty = h.y + 3.6; }
			// El balón llevado también choca con las paredes (solo entra por la boca de la portería).
			const mouth = inMouth(Math.sign(tx), tz);
			const lx = (mouth ? HL + F.GoalNetDepth : HL) - BR;
			tx = clamp(tx, -lx, lx); tz = clamp(tz, -(HW - BR), HW - BR);
			const k = 1 - Math.exp(-32 * dt);
			b.x = lerp(b.x, tx, k); b.z = lerp(b.z, tz, k); b.y = lerp(b.y, Math.max(ty, BR), k);
			b.vx = h.vx; b.vz = h.vz; b.vy = 0; b.lastTouch = h; b.upperTouch = false;
			b.rolled += hyp(h.vx, h.vz) * dt;
			return;
		}
		// Física libre.
		if (!(b.noGravUntil > this.t)) b.vy -= GRAV * this.gMul * this.bm.gravity * dt; // [U-09] Misil: recto un momento
		b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
		let onGround = false;
		if (b.y - BR <= 0) {
			b.y = BR;
			// [U-09] Balón vivo: bota mucho más (BallFeel.restitution) y sigue botando hasta bounceMinVy.
			if (b.vy < -BF.bounceMinVy) { b.vy = -b.vy * this.ballRest(); if (b.vy > 5) this.emit('bounce', { v: b.vy }); } else b.vy = 0;
			onGround = true;
		}
		// [U-16] Techo de goma: rebota, frena y, cerca de una portería, devuelve el balón al campo (tiro fallido).
		if (b.y + BR > F.CeilingHeight) {
			b.y = F.CeilingHeight - BR;
			if (b.vy > 0) { const v = ceilingBounce(b.x, b.vx, b.vy, b.vz, HL); b.vx = v.vx; b.vy = v.vy; b.vz = v.vz; b.upperTouch = true; this.emit('rubberBounce', { kind: 'techo', x: b.x, y: b.y, z: b.z }); }
		}
		if (onGround) b.upperTouch = false; // tras botar en el suelo vuelve a poder ser gol
		const st = C.Stadiums[this.opts.stadium];
		let slip = 1;
		if (st && onGround) for (const e of st.elements) if (e.kind === 'Hielo' && hyp(b.x, b.z) < e.radius) slip = 0.4;
		if (this.evt && this.evt.name === 'Hielo') slip *= ARC.ArenaEvents.List.Hielo.ballDecel;
		const damp = Math.exp(-BF.damping * this.bm.damping * dt);
		b.vx *= damp; b.vz *= damp;
		if (onGround) {
			const sp = hyp(b.vx, b.vz), dec = BF.groundDecel * slip * dt;
			if (sp <= dec) { b.vx = b.vz = 0; } else { b.vx -= (b.vx / sp) * dec; b.vz -= (b.vz / sp) * dec; }
		}
		const sp2 = hyp(b.vx, b.vz);
		const vcap = BF.maxSpeed * this.bm.speed * (this.shotBoostUntil > this.t ? 1.25 : 1);
		if (sp2 > vcap) { b.vx *= vcap / sp2; b.vz *= vcap / sp2; }
		b.rolled += sp2 * dt;
		this.ballWalls();
		this.ballPlayers();
		// Un cuerpo pegado a la pared no puede sacar el balón del recinto al empujarlo.
		if (b.y - BR <= F.WallHeight) {
			if (Math.abs(b.z) + BR > HW) b.z = Math.sign(b.z) * (HW - BR);
			if (Math.abs(b.x) + BR > HL && !inMouth(Math.sign(b.x), b.z)) b.x = Math.sign(b.x) * (HL - BR);
		}
		this.netClamp();
	},
	ballWalls() {
		// [U-09] Cristal sobre las paredes hasta cageHeight: el balón rebota siempre y vuelve al juego.
		const b = this.ball, rest = this.ballRest(), over = b.y - BR > Math.max(F.WallHeight, BF.cageHeight);
		const wallRest = Math.max(rest, BF.wallRestitution) * (this.bouncyUntil > this.t ? ARC.Abilities.Rebote.wallBoost : 1);
		// Paredes de las bandas (z).
		if (Math.abs(b.z) + BR > HW) {
			if (!over) { const s = Math.sign(b.z); b.z = s * (HW - BR); if (b.vz * s > 0) { if (Math.abs(b.vz) > 14) this.emit('wallBounce', { v: Math.abs(b.vz), x: b.x, y: b.y, z: b.z }); b.vz = -b.vz * wallRest; } }
			else if (Math.abs(b.z) > HW + 1) { this.outOfBounds(); return; }
		}
		// Líneas de gol (x): paredes salvo en la boca de la portería.
		const sx = Math.sign(b.x);
		if (Math.abs(b.x) + BR > HL) {
			const bMouth = inMouth(sx, b.z);
			if (!bMouth) {
				if (!over) { b.x = sx * (HL - BR); if (b.vx * sx > 0) { if (Math.abs(b.vx) > 14) this.emit('wallBounce', { v: Math.abs(b.vx), x: b.x, y: b.y, z: b.z }); b.vx = -b.vx * Math.min(wallRest, BF.endWallRestitution * (this.bouncyUntil > this.t ? 1.6 : 1)); } }
				else if (Math.abs(b.x) > HL + 1) { this.outOfBounds(); return; }
			} else if (b.y > mouthOf(sx).h && b.vx * sx > 0) {
				// [U-16] Banda de goma sobre el larguero: el balón vuelve al campo (antes se colaba por debajo o salía).
				b.x = sx * (HL - BR);
				const v = bandBounce(b.vx, b.vy, b.vz, sx); b.vx = v.vx; b.vy = v.vy; b.vz = v.vz; b.upperTouch = true;
				this.emit('rubberBounce', { kind: 'banda', x: b.x, y: b.y, z: b.z });
			}
		}
		// [U-16] Larguero: cilindro a lo largo de la boca; el balón rebota hacia el lado por el que llegó.
		if (Math.abs(Math.abs(b.x) - HL) < BR + 1 && inMouth(sx, b.z)) {
			const mo = mouthOf(sx), r = crossbarBounce(b.x, b.y, b.vx, b.vy, sx * HL, mo.h, BR, F.PostThickness / 2);
			if (r.hit) { b.x = r.x; b.y = r.y; b.vx = r.vx; b.vy = r.vy; this.emit('post', { bar: true }); }
		}
		// Postes.
		for (const px of [-HL, HL]) for (const pz of [mouthOf(-1).z - mouthOf(-1).hw, mouthOf(-1).z + mouthOf(-1).hw, mouthOf(1).z - mouthOf(1).hw, mouthOf(1).z + mouthOf(1).hw].slice(px < 0 ? 0 : 2, px < 0 ? 2 : 4)) {
			if (b.y - BR > mouthOf(px).h) continue;
			const dx = b.x - px, dz = b.z - pz, d = hyp(dx, dz), min = BR + F.PostThickness / 2;
			if (d < min && d > 1e-4) {
				const nx = dx / d, nz = dz / d;
				b.x = px + nx * min; b.z = pz + nz * min;
				const vn = b.vx * nx + b.vz * nz;
				if (vn < 0) { b.vx -= (1 + rest) * vn * nx; b.vz -= (1 + rest) * vn * nz; this.emit('post', {}); }
			}
		}
		this.netClamp();
	},
	// Red elástica detrás de la línea de gol (P-40: 9 studs, el balón entero cabe).
	netClamp() {
		const b = this.ball, sx = Math.sign(b.x);
		const mo = mouthOf(sx);
		if (Math.abs(b.x) > HL && Math.abs(b.z - mo.z) <= mo.hw + 1) {
			const rz = b.z - mo.z;
			if (Math.abs(rz) + BR > mo.hw) { const s = Math.sign(rz); b.z = mo.z + s * (mo.hw - BR); if (b.vz * s > 0) b.vz = -b.vz * 0.15; }
			if (Math.abs(b.x) + BR > HL + F.GoalNetDepth) { b.x = sx * (HL + F.GoalNetDepth - BR); if (b.vx * sx > 0) b.vx = -b.vx * 0.15; }
			// [U-16] El techo de la red solo afecta a un balón que ya está dentro (centro bajo el larguero).
			if (b.y < mo.h && b.y + BR > mo.h) { b.y = mo.h - BR; if (b.vy > 0) b.vy = -b.vy * 0.15; }
		}
	},
	outOfBounds() {
		const b = this.ball;
		if (!this.playing) { b.x = clamp(b.x, -HL + 6, HL - 6); b.z = clamp(b.z, -HW + 6, HW - 6); b.vx = b.vz = 0; return; }
		this.neutralDrop(b.x, b.z, 'fuera');
	},
	ballPlayers() {
		const b = this.ball;
		for (const p of this.players) {
			if (p.state === 'Expulsado' || p.pinned || p.state === 'Lanzado' && p.y > 5) continue;
			if (b.noPickup[p.id] && b.noPickup[p.id] > this.t) continue;
			if (b.y - BR > p.y + 6 || b.y + BR < p.y) continue;
			const dx = b.x - p.x, dz = b.z - p.z, d = hyp(dx, dz), min = BR + C.Body.RootCapsule.radius;
			if (d >= min || d < 1e-4) continue;
			// [U-09] El portero bot atrapa el balón que le toca en su zona (antes solo lo empujaba).
			if (p.role === 'Ancla' && p.brain && !b.holder && this.canCatch(p) && Math.abs(p.x - p.side * HL) < F.AreaDepth * 2.5 && this.t >= p.regrabUntil && p.hands.L.kind === 'Libre' && p.hands.R.kind === 'Libre' && !p.down) { this.attachBall(p, 'R'); this.attachBall(p, 'L'); return; }
			let nx = dx / d, nz = dz / d;
			// [U-09] El portero, con el cuerpo, desvía hacia fuera: nunca empuja el balón hacia su propia portería.
			if (p.role === 'Ancla' && Math.abs(p.x - p.side * HL) < F.AreaDepth * 2.5 && nx * p.side > 0) { nx = -nx; }
			const approach = (p.vx - b.vx) * nx + (p.vz - b.vz) * nz;
			b.x = p.x + nx * min; b.z = p.z + nz * min;
			if (approach > 0.5) {
				const e = this.ballRest(), mB = C.Ball.MassRatio / this.bm.speed;
				const j = ((1 + e) * approach) / (1 + 1 / mB);
				b.vx += (nx * j) / mB; b.vz += (nz * j) / mB;
				p.vx -= nx * j * 0.45; p.vz -= nz * j * 0.45;
				// [U-09] Un tiro rival que se desvía en un defensor sigue siendo del que tiró (no es gol en propia).
				const deflect = b.shotBy && b.shotBy.team !== p.team && this.t - b.shotAt < 2.5 ? b.shotBy : null;
				if (!p.pinned && approach > 3) { this.checkSave(p); b.lastTouch = deflect || p; this.emit('kick', { p, v: approach }); }
				// [U-09] Un choque fuerte levanta el balón (antes, como mucho 6): el balón vuela y bota.
				b.vy = Math.max(b.vy, Math.min(BF.bodyLiftMax, approach * BF.bodyLiftK));
			}
		}
	},

	// ── Manos (matriz de §2.12) ──────────────────────────────────────────
	findGrabTarget(p, only) {
		const b = this.ball, reach = C.Hands.AssistReach, out = [];
		if (!only || only === 'Balon') {
			if (b.holder === p) out.push({ type: 'Balon', score: -1 });
			else if (!(b.holder && b.holder.team === p.team) && !(b.noPickup[p.id] > this.t) && this.t >= p.regrabUntil && this.canCatch(p)) {
				const d = hyp(b.x - p.x, b.z - p.z) - BR;
				if (d <= reach && b.y - BR < p.y + 5.5 && b.y + BR > p.y) {
					const u = V.unit({ x: b.x - p.x, z: b.z - p.z });
					const cosA = u.x * p.fx + u.z * p.fz;
					if (cosA > 0.15 || d < 1) out.push({ type: 'Balon', score: d + (1 - cosA) * 2 });
				}
			}
		}
		if (!only || only !== 'Balon') {
			for (const q of this.players) {
				if (q === p || q.state === 'Expulsado') continue;
				const type = q.team === p.team ? 'Companero' : 'Rival';
				if (only && only !== type) continue;
				const dv = { x: q.x - p.x, z: q.z - p.z };
				const d = V.len(dv) - C.Body.RootCapsule.radius;
				if (d > reach) continue;
				const cosA = V.dot(V.unit(dv), { x: p.fx, z: p.fz });
				if (cosA < Math.cos(60 * RAD)) continue;
				if (type === 'Companero' && (q.catapult || q.state === 'Lanzado' || q.state === 'Caido')) continue;
				if (type === 'Rival' && q.heldBy.size >= C.Hands.MaxRivalHandsOnPlayer) continue;
				out.push({ type, ref: q, score: (type === 'Companero' ? 2.5 : 3) + d + Math.acos(clamp(cosA, -1, 1)) * 0.05 * 57 });
			}
		}
		out.sort((a, c) => a.score - c.score);
		return out[0] || null;
	},
	pressHand(p, side, only) {
		if (!this.canUseHands(p)) return false;
		const h = p.hands[side];
		if (h.kind !== 'Libre') return false;
		const tgt = this.findGrabTarget(p, only);
		if (!tgt) { h.seeking = true; h.since = this.t; h.only = only || null; return false; }
		return this.applyGrab(p, side, tgt);
	},
	applyGrab(p, side, tgt) {
		const h = p.hands[side], o = p.hands[side === 'L' ? 'R' : 'L'], b = this.ball, now = this.t;
		h.seeking = false;
		if (tgt.type === 'Balon') {
			if (b.holder === p) { h.kind = 'Balon'; return true; }
			if (b.holder && b.holder.team !== p.team) {
				if (!p.contest) p.contest = { target: b.holder, until: now + C.Hands.StealContestTime };
				return true;
			}
			if (b.holder) return false;
			this.attachBall(p, side);
			return true;
		}
		const q = tgt.ref;
		if (tgt.type === 'Companero') {
			if (o.kind === 'Balon') { this.handPass(p, q); return true; }
			h.kind = 'Companero'; h.target = q; h.since = now;
			if (o.kind === 'Companero' && o.target === q) this.startCatapult(p, q);
			return true;
		}
		// Rival
		if (o.kind === 'Balon') { this.apartar(p, q); return true; }
		h.kind = 'Rival'; h.target = q; h.since = now; q.heldBy.add(p);
		if (q.state === 'Caido' && q.downT > C.Hands.FallenRivalGrace && this.playing) this.callFoul(p, 'SujetarCaido', { x: q.x, z: q.z }, q);
		return true;
	},
	releaseHand(p, side) {
		const h = p.hands[side], o = p.hands[side === 'L' ? 'R' : 'L'];
		h.seeking = false;
		if (h.kind === 'Balon') {
			h.kind = 'Libre';
			if (o.kind !== 'Balon' && this.ball.holder === p) this.detachBall(p.vx, p.vz, 4);
		} else if (h.kind === 'Rival') { if (h.target) h.target.heldBy.delete(p); h.kind = 'Libre'; h.target = null; }
		else if (h.kind === 'Companero') { h.kind = 'Libre'; h.target = null; if (p.catapult && p.catapult.role === 'launcher') this.cancelSession(p.catapult.session, 'cancelada'); }
	},
	releaseAll(p, dropBall) {
		for (const s of ['L', 'R']) {
			if (p.hands[s].kind === 'Balon' && !dropBall) continue;
			this.releaseHand(p, s);
		}
		p.contest = null;
	},
	handPass(p, q) {
		const b = this.ball;
		for (const s of ['L', 'R']) { if (p.hands[s].kind === 'Balon') p.hands[s].kind = 'Libre'; if (p.hands[s].kind === 'Companero') p.hands[s].kind = 'Libre'; }
		b.holder = null;
		this.attachBall(q, q.hands.R.kind === 'Libre' ? 'R' : 'L');
		b.passer = p; p.regrabUntil = this.t + 0.4; p.stats.passes++; this.log.passes++;
		this.emit('pass', { p, q, hand: true });
	},
	apartar(p, q) {
		if (p.apartarCd > 0) return;
		p.apartarCd = C.Hands.ApartarCooldown;
		const d = V.unit({ x: q.x - p.x, z: q.z - p.z });
		q.vx += d.x * C.Hands.ApartarSpeed; q.vz += d.z * C.Hands.ApartarSpeed;
		this.stumble(q, 'apartar');
		this.emit('shove', { p, q });
	},
	updateHolds(dt) {
		void dt;
		for (const p of this.players) {
			for (const s of ['L', 'R']) {
				const h = p.hands[s];
				if (h.kind === 'Rival') {
					if (!h.target || h.target.state === 'Expulsado' || this.t - h.since > C.Hands.RivalHoldMax || V.dist(p, h.target) > 8) this.releaseHand(p, s);
				} else if (h.kind === 'Companero' && !(p.catapult)) {
					if (!h.target || V.dist(p, h.target) > 9) this.releaseHand(p, s);
				}
			}
			// Robo contestado (0,5 s): el abrazo no se puede quitar con una mano.
			if (p.contest && this.t >= p.contest.until) {
				const c = p.contest; p.contest = null;
				const b = this.ball, hd = c.target;
				if (b.holder === hd && V.dist(p, hd) < 7) {
					const hug = hd.hands.L.kind === 'Balon' && hd.hands.R.kind === 'Balon';
					if (!hug && this.rng() < 0.65) {
						for (const s of ['L', 'R']) if (hd.hands[s].kind === 'Balon') hd.hands[s].kind = 'Libre';
						b.holder = null;
						this.attachBall(p, p.hands.R.kind === 'Libre' ? 'R' : 'L');
						hd.stats.lostCarry = (hd.stats.lostCarry || 0) + 1;
						this.emit('steal', { p, from: hd });
					} else p.regrabUntil = this.t + 0.6;
				}
			}
			// Manos que siguen buscando (botón mantenido).
			for (const s of ['L', 'R']) {
				const h = p.hands[s];
				if (h.seeking && h.kind === 'Libre') {
					if (p.human ? (this.keysHeld[s] || this.sticky[s]) : this.t - h.since < 0.8) this.pressHand(p, s, h.only);
					else h.seeking = false;
				}
			}
		}
	},

	// ── Entrada del humano ──────────────────────────────────────────────
	humanPress(side) {
		const p = this.human;
		if (!p || !this.playing) return;
		this.keysHeld[side] = true;
		if (p.hands[side].kind !== 'Libre') return;
		this.pressHand(p, side);
	},
	humanRelease(side) {
		const p = this.human;
		this.keysHeld[side] = false;
		if (!p) return;
		p.hands[side].seeking = false;
		if (this.opts.stickyGrip) return;
		this.releaseHand(p, side);
	},
	humanThrowDown() { const p = this.human; if (p && this.playing) p.throwStart = this.t; },
	humanThrowUp() {
		const p = this.human;
		if (!p || p.throwStart === null || !this.playing) return;
		const charge = this.t - p.throwStart;
		p.throwStart = null;
		if (p.catapult && p.catapult.role === 'launcher') this.launchSession(p.catapult.session, p.fx, p.fz, this.humanPitch);
		else if (this.ball.holder === p) this.throwBall(p, p.fx, p.fz, charge, true);
	},
	humanTackle() { if (this.human && this.playing) this.doTackle(this.human); },
	humanJump() {
		const p = this.human;
		if (!p || !this.playing) return;
		if (p.state === 'Caido') { p.wantGetUp = true; return; }
		if (p.state === 'Erguido' && p.y === 0 && !p.pinned) { p.vy = C.Body.JumpPower; p.y = 0.01; p.state = 'Aire'; p.stateT = 0; }
	},
	humanAssist() {
		const p = this.human;
		if (!p || !this.opts.autoGrab || !this.playing) return;
		const b = this.ball;
		if (b.holder || !this.canUseHands(p) || this.t < p.regrabUntil || p.kickStart !== null && p.kickStart !== undefined) return;
		for (const s of ['R', 'L']) if (p.hands[s].kind === 'Libre') { if (this.pressHand(p, s, 'Balon')) break; }
	},
	gesture(p, name) {
		p.gesture = { name, until: this.t + C.Gestures.Duration };
		this.emit('gesture', { p, name });
		// Los bots responden: «Lánzame» → el Muelle catapulta; «Aquí» → pase.
		if (!p.human) return;
		if (name === 'Lanzame') {
			const m = this.players.find((q) => q.team === p.team && q.role === 'Muelle' && q.isBot && q.state === 'Erguido');
			if (m && !this.ball.holder || m && this.ball.holder !== m) { if (m) { m.brain.goal = { kind: 'catapult', target: p.id, actor: p }; m.brain.queue = []; m.brain.forceUntil = this.t + 2.5; } }
		} else if (name === 'Aqui') {
			const c = this.ball.holder;
			if (c && c.team === p.team && c.isBot) { c.brain.goal = { kind: 'pass', target: p.id, actor: p }; c.brain.queue = []; c.brain.forceUntil = this.t + 1.5; }
		}
	},

	// ── Placajes ─────────────────────────────────────────────────────────
	doTackle(p) {
		const T = C.Tackle;
		if (p.tackleCd > 0 || p.catapult || p.lunge || !(p.state === 'Erguido' || p.state === 'Aire')) return;
		const kind = p.y > 0.5 ? 'Plancha' : p.speed >= C.Body.SprintSpeed * T.SprintFracRequired ? 'Carrera' : 'Empujon';
		p.tackleCd = T.Cooldown;
		p.stamina = Math.max(0, p.stamina - C.Body.Stamina.TackleCost); p.regenAt = this.t + C.Body.Stamina.RegenDelay;
		p.lunge = { kind, t: 0, dur: kind === 'Empujon' ? 0.18 : kind === 'Carrera' ? T.Window : T.DiveWindow, dx: p.fx, dz: p.fz, spd: kind === 'Empujon' ? 13 : kind === 'Carrera' ? T.LungeSpeed : T.DiveSpeed, hit: false };
		if (kind === 'Plancha') { p.vy = T.DiveUp; }
		this.emit('tackleStart', { p, kind });
	},
	lungeUpdate(p, dt) {
		const L = p.lunge, T = C.Tackle;
		L.t += dt;
		p.vx = L.dx * L.spd; p.vz = L.dz * L.spd;
		if (!L.hit) {
			const R = L.kind === 'Plancha' ? T.HitRange * T.DiveRadiusMult : L.kind === 'Empujon' ? T.PushRange : T.HitRange;
			let best = null, bestS = Infinity;
			for (const q of this.players) {
				if (q.team === p.team || q.state === 'Expulsado' || q.state === 'Caido') continue;
				const dv = { x: q.x - p.x, z: q.z - p.z }, dd = V.len(dv);
				if (dd <= R && V.dot(V.unit(dv), { x: L.dx, z: L.dz }) > 0.1) {
					const sc = dd + (this.ball.holder === q ? -100 : 0); // el portador tiene preferencia
					if (sc < bestS) { best = q; bestS = sc; }
				}
			}
			if (best) this.tackleHit(p, best, L);
		}
		if (L.t >= L.dur) {
			p.lunge = null;
			if (L.kind === 'Plancha') this.knockDown(p, 0, 0, T.DiveDown, null, 'plancha');
			else if (!L.hit && L.kind === 'Carrera') { p.stats.missedTackles++; this.knockDown(p, p.vx, p.vz, T.FailDown, null, 'fallo'); this.say('PlacajeFallido', {}); }
		}
	},
	tackleFoul(kind, carrying, q, p) {
		if (carrying) return null;
		const ballD = hyp(this.ball.x - q.x, this.ball.z - q.z);
		if (ballD > C.Tackle.NonCarrierBallMax) return 'PlacajeFantasma';
		if (kind === 'Carrera') {
			const a = { x: q.fx, z: q.fz }, bv = V.unit({ x: q.x - p.x, z: q.z - p.z });
			if (Math.acos(clamp(V.dot(a, bv), -1, 1)) < (C.Tackle.BehindConeDeg * RAD) / 2) return 'PlacajeEspalda';
		}
		return null;
	},
	tackleHit(p, q, L) {
		if (this.abilityActive(q, 'Imparable')) { this.stumble(p, 'rebote'); return; } // [U-06] Tanque imparable
		const T = C.Tackle, now = this.t;
		L.hit = true;
		const carrying = this.ball.holder === q;
		const hugging = carrying && q.hands.L.kind === 'Balon' && q.hands.R.kind === 'Balon';
		const foul = this.tackleFoul(L.kind, carrying, q, p);
		const dbl = q.lastHitBy && q.lastHitBy !== p && q.lastHitBy.team === p.team && now - q.lastHitAt < T.DoubleWindow;
		q.lastHitBy = p; q.lastHitAt = now;
		const ix = L.dx * T.KnockSpeed, iz = L.dz * T.KnockSpeed;
		this.log.tackles++;
		if (this.isProtected(q)) { q.vx += L.dx * 10; q.vz += L.dz * 10; }
		else if (dbl) {
			this.knockDown(q, ix, iz, 0, p, 'doble');
			if (this.ball.holder === q) { for (const s of ['L', 'R']) if (q.hands[s].kind === 'Balon') q.hands[s].kind = 'Libre'; this.detachBall(ix * 0.5, iz * 0.5, 9); }
			this.emit('doubleTackle', { p, q }); this.say('PlacajeDoble', {});
		} else if (L.kind === 'Empujon') { this.stumble(q, 'empujon'); q.vx += L.dx * 9; q.vz += L.dz * 9; }
		else this.knockDown(q, ix, iz, 0, p, 'placaje');
		if (carrying || foul === null) p.stats.tackles++;
		this.emit('tackle', { p, q, kind: L.kind, carrying, foul });
		if (q.catapult) this.cancelSessionsFor(q);
		if (foul) this.callFoul(p, foul, { x: q.x, z: q.z }, q);
	},

	// ── Choques entre Blanditos (Body.detectImpacts) ────────────────────
	collidePlayers() {
		const B = C.Body, now = this.t, ps = this.players;
		for (let i = 0; i < ps.length; i++) for (let j = i + 1; j < ps.length; j++) {
			const a = ps[i], b = ps[j];
			if (a.state === 'Expulsado' || b.state === 'Expulsado' || a.pinned || b.pinned) continue;
			const dx = b.x - a.x, dz = b.z - a.z, d = hyp(dx, dz), min = B.RootCapsule.radius * 2;
			if (d >= min || d < 1e-4 || Math.abs(a.y - b.y) > 4) continue;
			let linked = false;
			for (const s of ['L', 'R']) { if (a.hands[s].target === b || b.hands[s].target === a) linked = true; }
			const nx = dx / d, nz = dz / d;
			if (!(a.down || b.down)) {
				const ov = min - d;
				a.x -= nx * ov * 0.5; a.z -= nz * ov * 0.5; b.x += nx * ov * 0.5; b.z += nz * ov * 0.5;
			}
			if (a.down || b.down || linked) continue;
			const key = a.id + ':' + b.id;
			if (now - (a.impactAt[key] || -10) < B.ImpactCooldown) continue;
			const closing = (a.vx - b.vx) * nx + (a.vz - b.vz) * nz;
			if (closing < B.StumbleThreshold * 0.9) {
				// Roce suave: se empujan un poco.
				if (closing > 0) { const k = closing * 0.35; a.vx -= nx * k; a.vz -= nz * k; b.vx += nx * k; b.vz += nz * k; }
				continue;
			}
			const speed = closing * (a.team === b.team ? 0.6 : 1);
			const approachA = a.vx * nx + a.vz * nz, approachB = -(b.vx * nx + b.vz * nz);
			let victim = b, aggressor = a, dir = { x: nx, z: nz };
			if (approachB > approachA) { victim = a; aggressor = b; dir = { x: -nx, z: -nz }; }
			a.impactAt[key] = now; b.impactAt[key] = now;
			this.applyImpact(victim, speed, dir, aggressor);
			this.applyImpact(aggressor, speed * 0.5, { x: -dir.x, z: -dir.z }, victim);
		}
	},
	applyImpact(p, speed, dir, by) {
		const B = C.Body;
		if (p.state === 'Lanzado') { p.stumbleOnLanding = true; return; }
		const prot = this.isProtected(p);
		let res = 'none';
		if (speed >= B.FallThreshold) res = 'fall'; else if (speed >= B.StumbleThreshold) res = 'stumble';
		if (prot && res !== 'none') res = 'push';
		if (res === 'push') { p.vx += dir.x * Math.min(speed, 14); p.vz += dir.z * Math.min(speed, 14); }
		else if (res === 'fall') this.knockDown(p, dir.x * speed, dir.z * speed, 0, by, 'impacto');
		else if (res === 'stumble') { this.stumble(p, 'impacto'); p.vx += dir.x * 6; p.vz += dir.z * 6; }
	},

	// ── Catapulta (§2.13) ────────────────────────────────────────────────
	startCatapult(L, P) {
		const now = this.t;
		if (this.ball.holder === L || L.catapult || P.catapult || now < L.launcherCd || now < P.projCd) return false;
		if (P.down || P.state === 'Lanzado' || L.state !== 'Erguido' || P.state === 'Expulsado') return false;
		const s = { launcher: L, projectile: P, start: now, rate: L.role === 'Muelle' ? 1 + C.Catapult.MuelleChargeBonus : 1, done: false };
		L.catapult = { role: 'launcher', session: s }; P.catapult = { role: 'projectile', session: s };
		P.pinned = true; P.vx = P.vz = 0; L.vx = L.vz = 0;
		for (const side of ['L', 'R']) { L.hands[side].kind = 'Companero'; L.hands[side].target = P; }
		this.sessions.push(s);
		this.emit('catapultStart', { L, P });
		return true;
	},
	sessionFrac(s) {
		const e = (this.t - s.start) * s.rate, K = C.Catapult;
		if (e < K.ChargeMin) return null;
		return clamp((e - K.ChargeMin) / (K.ChargeMax - K.ChargeMin), 0, 1);
	},
	updateSessions(dt) {
		void dt;
		for (const s of this.sessions) {
			if (s.done) continue;
			const L = s.launcher, P = s.projectile;
			if (L.down || P.down || L.state === 'Expulsado' || P.state === 'Expulsado' || L.state === 'Tambaleo') { this.cancelSession(s, 'interrumpida'); continue; }
			P.x = L.x; P.z = L.z; P.y = C.Catapult.LiftHeight; P.fa = L.fa;
			if ((this.t - s.start) * s.rate > C.Catapult.ChargeMax + 0.7 && L.brain) this.launchSession(s, L.fx, L.fz, 42);
		}
		this.sessions = this.sessions.filter((s) => !s.done);
	},
	cancelSession(s, why) {
		if (!s || s.done) return;
		s.done = true;
		const L = s.launcher, P = s.projectile;
		L.catapult = null; P.catapult = null; P.pinned = false;
		for (const side of ['L', 'R']) { if (L.hands[side].kind === 'Companero') { L.hands[side].kind = 'Libre'; L.hands[side].target = null; } }
		P.y = P.y > 0 ? P.y : 0; P.vy = 0;
		if (why === 'interrumpida') { this.emit('catapultInterrupted', { L, P }); this.say('CatapultaFallida', {}); if (!P.down) { P.state = 'Aire'; P.vy = 0; } if (!L.down) this.knockDown(L, 0, 0, 0, null, 'interrumpida'); }
		else { P.state = 'Aire'; P.vy = 0; }
	},
	cancelSessionsFor(p) { for (const s of this.sessions) if (!s.done && (s.launcher === p || s.projectile === p)) this.cancelSession(s, 'interrumpida'); },
	launchSession(s, dx, dz, pitchDeg) {
		if (!s || s.done) return;
		const frac = this.sessionFrac(s);
		if (frac === null) { this.cancelSession(s, 'cancelada'); return; }
		if ((this.t - s.start) < C.Catapult.CancelWindow) return;
		const L = s.launcher, P = s.projectile, K = C.Catapult;
		const maxR = K.RangeMax + (L.role === 'Muelle' ? K.MuelleRangeBonus : 0);
		const range = lerp(K.RangeMin, maxR, frac);
		const pitch = clamp(Math.abs(pitchDeg), K.PitchMinDeg, K.PitchMaxDeg) * RAD;
		const sp = Math.sqrt((range * GRAV) / Math.sin(2 * pitch));
		const d = V.unit({ x: dx, z: dz });
		s.done = true;
		L.catapult = null; P.catapult = null; P.pinned = false;
		for (const side of ['L', 'R']) { L.hands[side].kind = 'Libre'; L.hands[side].target = null; }
		P.vx = d.x * sp * Math.cos(pitch); P.vz = d.z * sp * Math.cos(pitch); P.vy = sp * Math.sin(pitch);
		P.y = K.LiftHeight; P.state = 'Lanzado'; P.stateT = 0; P.fa = Math.atan2(d.z, d.x);
		P.flight = { team: P.team, touchedBall: this.ball.holder === P, launchedFromRival: L.x * L.side < 0, landedAt: null, launcher: L };
		L.launcherCd = this.t + K.LauncherCooldown;
		L.stats.catapults++; L.stats.techniques++; this.log.catapults++;
		L.fa = P.fa;
		this.emit('catapult', { L, P, range });
		this.say('Catapulta', {});
	},
	flightUpdate(p) {
		const b = this.ball;
		if (!b.holder && p.y > 0 && V.dist(p, b) < BR + 3.6 && Math.abs(p.y + 3 - b.y) < BR + 3 && !(b.noPickup[p.id] > this.t) && this.canCatch(p)) {
			this.attachBall(p, 'L'); this.attachBall(p, 'R');
			if (p.flight) p.flight.touchedBall = true;
			this.emit('flightCatch', { p });
		}
		if (b.holder === p && p.flight) p.flight.touchedBall = true;
	},

	// ── Peligros del estadio (D-40: simétricos y anunciados) ────────────
	updateHazards() {
		const st = C.Stadiums[this.opts.stadium];
		if (!st || !this.playing) return;
		this.hzClock = this.hzClock || {}; // [U-16] reloj de los peligros con hora fija del §3.23 (this.hz es el estado de 04f_peligros)
		// [U-17 · D-40] Nunca un disparo sin su aviso. Este reloj usa this.t, que sigue corriendo durante un gol o una falta: si
		// la parada se come la ventana del aviso, al reanudar no se avisa con menos de MinWarning ni se dispara sin aviso (ese
		// ciclo se salta, como en el servidor de Roblox con StadiumDefinition.periodicStep). Un aviso dado antes de la parada
		// sí dispara al reanudar: la vista lo mantiene a la vista toda la parada (05p_sedes.js).
		const minW = C.Stadiums.MinWarning || 0;
		st.elements.forEach((e, i) => {
			if (!e.period) return;
			const ph = e.phase || 0, k = Math.floor((this.t - ph) / e.period); // k = último ciclo cuyo disparo ya llegó
			const hs = this.hzClock[i] || (this.hzClock[i] = { warned: -1, announced: -1, fired: -1, skipped: 0, until: 0 });
			const next = (k + 1) * e.period + ph;
			if (this.t >= next - e.warning && hs.warned < k + 1) {
				hs.warned = k + 1;
				if (next - this.t >= Math.min(minW, e.warning) - 0.05) { hs.announced = k + 1; this.emit('hazardWarn', { kind: e.kind, e, jets: e.kind === 'Canon' ? Stadium.cannons(this.opts.stadium) : null }); }
			}
			if (k >= 1 && hs.fired < k) {
				hs.fired = k;
				if (hs.announced !== k) hs.skipped++; // sin aviso (o con uno demasiado corto) no hay disparo
				else {
					hs.until = this.t + (e.duration || 0.2);
					const jets = e.kind === 'Canon' ? Stadium.cannons(this.opts.stadium) : null;
					this.emit('hazard', { kind: e.kind, e, jets });
					if (e.kind === 'Canon') this.fireCannons();
				}
			}
			if (e.kind === 'Ola') { if (this.t < hs.until) this.waveEffect(e); else for (const q of this.players) q.waveHit = false; }
		});
	},
	// [§3.23] Cañones A y B a la vez: lo que esté en su chorro (6 studs) sale con trayectoria fija hasta la zona de
	// aterrizaje de radio 4 en el campo contrario. Lanza, nunca derriba.
	fireCannons() {
		const name = this.opts.stadium;
		for (const p of this.players) {
			if (p.state === 'Expulsado' || p.y > 8) continue;
			const c = Stadium.jetAt(name, p.x, p.z);
			if (!c) continue;
			this.releaseAll(p, true); this.cancelSessionsFor(p);
			const v = Stadium.cannonVelocity(c, p);
			p.vx = v.vx; p.vz = v.vz; p.vy = v.vy; p.y = Math.max(p.y, 0.1); p.state = 'Lanzado'; p.stateT = 0;
		}
		const b = this.ball;
		const c = b.y < 8 && Stadium.jetAt(name, b.x, b.z);
		if (c) { if (b.holder) this.detachBall(0, 0, 0); const v = Stadium.cannonVelocity(c, b); b.vx = v.vx; b.vy = v.vy; b.vz = v.vz; }
	},
	waveEffect(e) {
		for (const p of this.players) {
			if (p.state === 'Expulsado' || Math.abs(p.z) < HW - e.bandWidth) continue;
			const s = -Math.sign(p.z);
			p.vz = s * e.push;
			if (!p.waveHit) { p.waveHit = true; this.stumble(p, 'ola'); }
		}
		// [§3.23] Empuje de 14 u hacia el centro (tambaleo, nunca caída); el balón suelto recibe 6 u.
		const b = this.ball;
		if (!b.holder && Math.abs(b.z) > HW - e.bandWidth && !b.waveHit) { b.waveHit = true; b.vz += -Math.sign(b.z) * e.ballPush; }
		if (Math.abs(b.z) <= HW - e.bandWidth) b.waveHit = false;
		this.waveTick = this.t;
	},
});
