// ═══════════════════════════════════════════════════════════════════════════
// Bots (port de Shared/Logic/BotBrain.luau) y su ejecución (Match/Bots.luau)
// Mismas decisiones por utilidad y los mismos umbrales de Config.Bots / Config.Hands.
// ═══════════════════════════════════════════════════════════════════════════
const BotBrain = (() => {
	const dist = (a, b) => hyp(a.x - b.x, a.z - b.z);
	function behind(look, from, to) {
		const a = look, b = V.sub(to, from);
		if (V.len(a) < 1e-3 || V.len(b) < 1e-3) return false;
		return V.dot(V.unit(a), V.unit(b)) > Math.cos(45 * RAD);
	}
	function legalTackle(target, ballPos, attackerPos, running) {
		if (target.carrying) return true;
		if (dist(target.pos, ballPos) > C.Tackle.NonCarrierBallMax) return false;
		if (running && behind(target.look || { x: 1, z: 0 }, attackerPos, target.pos)) return false;
		return true;
	}
	function nearest(list, point, filter) {
		let best = null, bd = Infinity;
		for (const a of list) if (!filter || filter(a)) { const d = dist(a.pos, point); if (d < bd) { best = a; bd = d; } }
		return best;
	}
	function blocked(rivals, from, to, width) {
		const seg = V.sub(to, from), len = V.len(seg);
		if (len < 1e-3) return false;
		const dir = V.mul(seg, 1 / len);
		for (const r of rivals) {
			if (r.down) continue;
			const rel = V.sub(r.pos, from), along = V.dot(rel, dir);
			if (along > 0 && along < len && V.len(V.sub(rel, V.mul(dir, along))) < width) return true;
		}
		return false;
	}
	function chaser(team, ballPos) {
		const b = nearest(team, ballPos, (a) => a.position !== 'Ancla' && !a.down);
		return b ? b.id : null;
	}
	function decide(view) {
		const me = view.me, ball = view.ball, pos = me.pos, holder = ball.holder;
		const useTech = (view.roll || 0) < (view.technique || 0);
		const Bo = C.Bots, Ha = C.Hands;
		if (me.catapult === 'launcher') return { kind: 'launch', range: dist(pos, view.theirGoal) + 2 };
		if (me.catapult === 'projectile') return { kind: 'ride' };
		if (me.carrying) {
			if (me.position === 'Ancla' && view.inOwnArea) {
				const mate = nearest(view.mates, view.theirGoal, (a) => !a.down);
				if (mate) return { kind: 'pass', target: mate.id, point: mate.pos };
			}
			const toGoal = V.sub(view.theirGoal, pos);
			let pressure = false;
			for (const r of view.rivals) if (!r.down && dist(r.pos, pos) < Bo.PassPressureRange && V.dot(V.sub(r.pos, pos), toGoal) > 0) pressure = true;
			if (pressure && useTech) {
				const mate = nearest(view.mates, pos, (a) => !a.down && a.position !== 'Ancla');
				if (mate && dist(mate.pos, pos) <= Ha.HandPassMaxDistance + 1) return { kind: 'handPass', target: mate.id, point: mate.pos };
				if (mate && dist(mate.pos, pos) <= Ha.PassRangeMax && !blocked(view.rivals, pos, mate.pos, 3)) return { kind: 'pass', target: mate.id, point: mate.pos };
			}
			return { kind: 'carry', point: view.theirGoal, sprint: !pressure, hug: pressure };
		}
		if (holder && holder.team === me.team) {
			const carrier = view.mates.find((m) => m.id === holder.id) || null;
			if (me.position === 'Ancla') return { kind: 'move', point: V.add(view.myGoal, V.mul(V.unit(V.sub(view.theirGoal, view.myGoal)), 5)) };
			if (me.position === 'Muelle' && carrier && useTech) {
				const inRival = dist(carrier.pos, view.myGoal) > dist(view.theirGoal, view.myGoal) / 2;
				const close = dist(carrier.pos, pos) < Bo.MuelleCatapultPartner;
				if (inRival && close && blocked(view.rivals, carrier.pos, view.theirGoal, 4)) return { kind: 'catapult', target: carrier.id, point: carrier.pos };
				if (inRival) return { kind: 'move', point: carrier.pos, sprint: true };
			}
			if (carrier) {
				const side = me.id % 2 === 0 ? 1 : -1;
				const ahead = V.add(V.add(carrier.pos, V.mul(V.unit(V.sub(view.theirGoal, carrier.pos)), 8)), { x: 0, z: side * 7 * KZ });
				if (useTech && me.position === 'Corredor' && dist(carrier.pos, pos) < Ha.ReachOutRange) return { kind: 'reach', target: carrier.id, point: carrier.pos };
				return { kind: 'move', point: ahead, sprint: true };
			}
		}
		if (holder && holder.team !== me.team) {
			const carrier = view.rivals.find((r) => r.id === holder.id) || null;
			if (me.position === 'Ancla') {
				for (const r of view.rivals) if (r.charging) return { kind: 'hangBar', point: view.myGoal };
				const point = V.add(view.myGoal, carrier ? V.mul(V.unit(V.sub(carrier.pos, view.myGoal)), 4) : { x: 0, z: 0 });
				if (carrier && view.ballInOwnArea) return { kind: 'tackle', target: carrier.id, point: carrier.pos };
				return { kind: 'move', point };
			}
			if (carrier) {
				if (me.position === 'Corredor' && dist(carrier.pos, pos) < Bo.CorredorTackleRange) return { kind: 'tackle', target: carrier.id, point: carrier.pos };
				return { kind: 'move', point: carrier.pos, sprint: true };
			}
		}
		if (view.chaserId === me.id || (me.position === 'Ancla' && view.ballInOwnArea)) return { kind: 'fetch', point: ball.pos, sprint: true };
		if (me.position === 'Ancla') return { kind: 'move', point: V.add(view.myGoal, V.mul(V.unit(V.sub(ball.pos, view.myGoal)), 4)) };
		if (me.position === 'Muelle') {
			const mid = { x: (view.myGoal.x + view.theirGoal.x) / 2, z: 0 };
			return { kind: 'move', point: { x: lerp(mid.x, view.theirGoal.x, 0.3), z: (me.id % 2 === 0 ? 8 : -8) * KZ } };
		}
		const side = me.id % 2 === 0 ? 1 : -1;
		return { kind: 'move', point: { x: lerp(ball.pos.x, view.theirGoal.x, 0.3), z: lerp(ball.pos.z, view.theirGoal.z, 0.3) + side * 10 * KZ } };
	}
	function passCharge(d) {
		const H = C.Hands;
		const f = clamp((d - H.PassRangeMin) / (H.PassRangeMax - H.PassRangeMin), 0, 1);
		return H.PassChargeMin + f * (H.PassChargeMax - H.PassChargeMin);
	}
	function catapultCharge(range, position, rate) {
		const K = C.Catapult, maxR = K.RangeMax + (position === 'Muelle' ? K.MuelleRangeBonus : 0);
		const f = clamp((range - K.RangeMin) / (maxR - K.RangeMin), 0, 1);
		return (K.ChargeMin + f * (K.ChargeMax - K.ChargeMin)) / rate;
	}
	function aim(dir, errDeg, roll) {
		const a = errDeg * clamp(roll, -1, 1) * RAD, c = Math.cos(a), s = Math.sin(a);
		return { x: dir.x * c - dir.z * s, z: dir.x * s + dir.z * c };
	}
	return { decide, chaser, legalTackle, passCharge, catapultCharge, aim, nearest, blocked };
})();

Object.assign(Sim.prototype, {
	buildView(p, chasers) {
		const mates = [], rivals = [];
		for (const o of this.players) {
			if (o === p || o.state === 'Expulsado') continue;
			const e = { id: o.id, pos: { x: o.x, z: o.z }, look: { x: o.fx, z: o.fz }, position: brainRole(o.role), carrying: this.ball.holder === o, down: o.down || o.state === 'Lanzado', charging: !!(o.catapult && o.catapult.role === 'launcher') };
			(o.team === p.team ? mates : rivals).push(e);
		}
		const myGoal = { x: p.side * HL, z: 0 }, theirGoal = { x: -p.side * (HL + 4), z: 0 }; // el objetivo está dentro de la red
		const holder = this.ball.holder;
		return {
			me: { id: p.id, team: p.team, position: brainRole(p.role), pos: { x: p.x, z: p.z }, look: { x: p.fx, z: p.fz }, carrying: holder === p, stamina: p.stamina, catapult: p.catapult ? (p.catapult.role === 'launcher' ? 'launcher' : 'projectile') : null },
			ball: { pos: { x: this.ball.x, z: this.ball.z }, holder: holder ? { id: holder.id, team: holder.team } : null },
			mates, rivals, myGoal, theirGoal,
			inOwnArea: Math.abs(p.x - myGoal.x) < F.AreaDepth && Math.abs(p.z) < F.AreaWidth / 2,
			ballInOwnArea: Math.abs(this.ball.x - myGoal.x) < F.AreaDepth && Math.abs(this.ball.z) < F.AreaWidth / 2,
			chaserId: chasers[p.team], technique: p.level.techniqueUse, roll: this.rng(),
		};
	},
	botsThink() {
		const now = this.t;
		const chasers = {};
		for (const team of ['A', 'B']) {
			const list = this.players.filter((q) => q.team === team && q.state !== 'Expulsado').map((q) => ({ id: q.id, pos: { x: q.x, z: q.z }, position: brainRole(q.role), down: q.down || q.state === 'Lanzado' }));
			chasers[team] = BotBrain.chaser(list, { x: this.ball.x, z: this.ball.z });
		}
		this.humanAssist();
		for (const p of this.players) {
			if (!p.brain || p.state === 'Expulsado') continue;
			const br = p.brain;
			if (!(br.forceUntil && now < br.forceUntil)) {
				if (now >= br.nextDecide) {
					br.nextDecide = now + 1 / C.Bots.DecisionHz;
					br.queue.push({ t: now, d: BotBrain.decide(this.buildView(p, chasers)) });
					if (br.queue.length > 12) br.queue.shift();
				}
				while (br.queue.length && br.queue[0].t <= now - p.level.reaction) br.goal = br.queue.shift().d;
				if (br.goal && br.goal.target !== undefined) br.goal.actor = this.players.find((q) => q.id === br.goal.target) || null;
			}
			this.act(p);
		}
	},
	steer(p, point, sprint) {
		const dx = point.x - p.x, dz = point.z - p.z, d = hyp(dx, dz);
		if (d < 1.5) { p.in = ZERO_IN(); return; }
		let ux = dx / d, uz = dz / d;
		// Separación con los compañeros para no apelotonarse.
		for (const o of this.players) {
			if (o === p || o.team !== p.team || o.state === 'Expulsado') continue;
			const ox = p.x - o.x, oz = p.z - o.z, od = hyp(ox, oz);
			if (od < 3.2 && od > 0.01) { ux += (ox / od) * 0.6; uz += (oz / od) * 0.6; }
		}
		const l = hyp(ux, uz) || 1;
		ux /= l; uz /= l;
		// Sin giros bruscos: si va a más de 17 studs/s y quiere dar la vuelta, frena primero (evita el tambaleo del giro > 120°).
		const sp = p.speed;
		if (sp > 17 && (ux * p.vx + uz * p.vz) / sp < -0.2) { p.in = ZERO_IN(); return; }
		p.in = { dx: ux, dz: uz, sprint: !!sprint && p.stamina > 30 };
	},
	act(p) {
		const br = p.brain, now = this.t, ball = this.ball, H = C.Hands;
		let g = br.goal;
		if (p.catapult) g = { kind: p.catapult.role === 'launcher' ? 'launch' : 'ride', range: g && g.range };
		else br.launchAt = null;
		if (br.pendingThrow) {
			p.in = ZERO_IN();
			if (now >= br.pendingThrow.at) {
				const t = br.pendingThrow;
				br.pendingThrow = null;
				if (ball.holder === p) this.throwBall(p, t.dir.x, t.dir.z, t.charge, false);
			}
			return;
		}
		// Sin faltas (§4.15): un defensor que no es el portero sale del área antes de los 3 s (regla 12).
		if (p.role !== 'Ancla' && p.areaT > 1.6 && !p.catapult) {
			const out = { x: p.side * (HL - F.AreaDepth - 5), z: clamp(p.z, -HW + 6, HW - 6) };
			this.steer(p, out, true);
			return;
		}
		if (!g) { p.in = ZERO_IN(); return; }
		// Manos que siguen buscando sin objetivo se sueltan (lo hace updateHolds a los 0,8 s).
		switch (g.kind) {
			case 'move': this.steer(p, g.point, g.sprint); break;
			case 'fetch': {
				this.steer(p, { x: ball.x, z: ball.z }, true);
				if (!ball.holder && V.dist(p, ball) - BR < H.AssistReach + 0.5) for (const s of ['R', 'L']) if (p.hands[s].kind === 'Libre') { this.pressHand(p, s, 'Balon'); break; }
				break;
			}
			case 'carry': {
				this.steer(p, g.point, g.sprint);
				const both = p.hands.L.kind === 'Balon' && p.hands.R.kind === 'Balon';
				if (ball.holder === p) {
					if (g.hug && !both) { const free = p.hands.L.kind === 'Libre' ? 'L' : 'R'; if (p.hands[free].kind === 'Libre') this.pressHand(p, free, 'Balon'); }
					else if (!g.hug && both && p.role !== 'Ancla') this.releaseHand(p, 'L');
				}
				break;
			}
			case 'pass': case 'handPass': {
				const t = g.actor;
				if (!t || t.state === 'Expulsado' || ball.holder !== p) { br.goal = null; return; }
				const dv = { x: t.x - p.x, z: t.z - p.z }, d = V.len(dv);
				this.steer(p, t, false);
				if (g.kind === 'handPass') {
					if (d < H.HandPassMaxDistance + 2.5) {
						if (p.hands.L.kind === 'Balon' && p.hands.R.kind === 'Balon') this.releaseHand(p, 'L');
						const free = p.hands.L.kind === 'Libre' ? 'L' : p.hands.R.kind === 'Libre' ? 'R' : null;
						if (free && this.pressHand(p, free, 'Companero')) { br.goal = null; return; }
					}
					break;
				}
				if (d <= H.PassRangeMax) {
					const aim = BotBrain.aim(V.unit(dv), p.level.aimErrorDeg, this.rng() * 2 - 1);
					br.pendingThrow = { at: now + BotBrain.passCharge(d), dir: aim, charge: BotBrain.passCharge(d) };
					br.goal = null;
				}
				break;
			}
			case 'tackle': {
				const t = g.actor;
				if (!t || t.state === 'Expulsado') { br.goal = null; return; }
				const d = V.dist(p, t);
				const running = p.speed >= C.Body.SprintSpeed * C.Tackle.SprintFracRequired;
				const view = { carrying: ball.holder === t, pos: { x: t.x, z: t.z }, look: { x: t.fx, z: t.fz } };
				const legal = BotBrain.legalTackle(view, { x: ball.x, z: ball.z }, { x: p.x, z: p.z }, running);
				if (!legal && !view.carrying) { this.steer(p, { x: t.x + t.fx * 7, z: t.z + t.fz * 7 }, true); return; }
				this.steer(p, { x: t.x + t.vx * 0.25, z: t.z + t.vz * 0.25 }, true);
				if (legal && (d < 4 || (d < C.Bots.CorredorTackleRange * 0.5 && running))) this.doTackle(p);
				break;
			}
			case 'catapult': {
				const t = g.actor;
				if (!t || t.down || t.state === 'Expulsado' || t.state === 'Lanzado') { br.goal = null; return; }
				this.steer(p, t, true);
				// Sin rivales encima: una catapulta interrumpida deja a los dos en el suelo (QA-15).
				if (this.players.some((q) => q.team !== p.team && q.state !== 'Expulsado' && !q.down && V.dist(q, p) < 6.5)) break;
				if (V.dist(p, t) < 5.5) { p.vx *= 0.3; p.vz *= 0.3; if (this.startCatapult(p, t)) br.goal = null; }
				break;
			}
			case 'launch': {
				p.in = ZERO_IN();
				const s = p.catapult && p.catapult.session;
				if (!s) break;
				if (br.launchAt === null || br.launchAt === undefined) {
					const maxR = C.Catapult.RangeMax + (p.role === 'Muelle' ? C.Catapult.MuelleRangeBonus : 0);
					const range = Math.min(g.range || maxR, maxR);
					br.launchAt = s.start + Math.max(BotBrain.catapultCharge(range, p.role, s.rate), C.Catapult.CancelWindow + 0.05);
				}
				if (now >= br.launchAt) {
					const goal = { x: -p.side * HL, z: 0 };
					const dir = BotBrain.aim(V.unit({ x: goal.x - p.x, z: goal.z - p.z }), p.level.aimErrorDeg, this.rng() * 2 - 1);
					this.launchSession(s, dir.x, dir.z, 45);
					br.launchAt = null;
				}
				break;
			}
			case 'ride': p.in = ZERO_IN(); break;
			case 'reach': case 'hangBar': this.steer(p, g.point, false); break;
			default: p.in = ZERO_IN();
		}
	},

	// ── Resultados (P-08) ────────────────────────────────────────────────
	computeResults() {
		const mvpValue = (s) => s.goals * 3 + s.trapogoles * 5 + s.tackles + s.catapults * 2 + s.passes + s.rescues * 1.5 + s.saves * 2 + s.techniques * 0.5 - s.fouls * 1.5 - s.ownGoals;
		let best = null;
		for (const p of this.players) {
			const v = mvpValue(p.stats);
			if (!best || v > best.v || (v === best.v && p.stats.timeOnGround < best.p.stats.timeOnGround)) best = { p, v };
		}
		const me = this.human || this.players.find((p) => p.team === 'A');
		const sa = this.score.A, sb = this.score.B;
		const winner = sa === sb ? null : sa > sb ? 'A' : 'B';
		const outcome = winner === null ? 'draw' : winner === me.team ? 'win' : 'loss';
		const P = C.Progression, R = C.Retales;
		const won = outcome === 'win';
		const xp = P.XPBase + Math.min(me.stats.techniques * P.XPPerTechnique, P.XPTechniqueCap) + (won ? P.XPWin : 0) + (best.p === me ? P.XPMVP : 0);
		const retales = R.PerMatch + (won ? R.WinBonus : 0);
		const s = me.stats, total = Math.max(1, this.clock.elapsed);
		let advice = { key: 'consejo_bien', params: {} };
		if (s.timeOnGround > 60) advice = { key: 'consejo_ayuda', params: { pct: Math.round((s.timeOnGround / total) * 100) } };
		else if ((s.lostCarry || 0) >= 3) advice = { key: 'consejo_abrazo', params: {} };
		else if (s.missedTackles >= 3) advice = { key: 'consejo_placaje', params: {} };
		else if (s.fouls >= 3) advice = { key: 'consejo_faltas', params: { n: s.fouls } };
		else if (s.catapults === 0) advice = { key: 'consejo_catapulta', params: {} };
		this.results = {
			scoreA: sa, scoreB: sb, winner, outcome, mvp: best.p, me, xp, retales, advice,
			comeback: won && this.maxDeficit[me.team] >= 2,
			rows: this.players.map((p) => ({ p, name: p.name, team: p.team, role: p.role, stats: p.stats, v: mvpValue(p.stats) })),
			watch: this.opts.watch,
		};
	},
});
