// ═══════════════════════════════════════════════════════════════════════════
// Simulación del partido (reglas del Vol. II con los valores de Config)
// ═══════════════════════════════════════════════════════════════════════════
// [U-06] Alineación de 4: Portero + 3 posiciones del modo arcade (Config.Arcade.Positions).
const ROLES = ARC.Lineup;
const BOT_NAMES = { A: ['Ana', 'Beni', 'Cleo', 'Dani'], B: ['Eli', 'Fran', 'Gus', 'Hugo'] };
const FOUL_KINDS = ['PlacajeFantasma', 'PlacajeEspalda', 'SujecionDoble', 'MurallaAreaPropia', 'SujetarCaido', 'PermanenciaArea'];

function formationSpot(side, role, idx) {
	// Profundidad de cada posición (fracción del medio largo) y carril por su puesto en la alineación (1–3).
	// El círculo central no crece (14 studs): nadie sale dentro de él.
	if (role === 'Ancla') return { x: side * (HL - 10), z: 0 };
	const P = ARC.Positions[role];
	const depth = P ? P.depth : 0.36;
	const lane = [0, -12, 12, 3][idx] !== undefined ? [0, -12, 12, 3][idx] : 0;
	return { x: side * Math.max(HL * depth, F.CenterCircleRadius + 3), z: lane * KZ };
}
const teamOf = (side) => (side < 0 ? 'A' : 'B');
const sideOf = (team) => C.Teams[team].side;
const oppTeam = (team) => (team === 'A' ? 'B' : 'A');

class Player {
	constructor(id, team, role, slot, isBot, name) {
		this.id = id; this.team = team; this.side = sideOf(team); this.role = role; this.slot = slot;
		this.isBot = isBot; this.name = name; this.human = false;
		const sp = formationSpot(this.side, role, slot);
		this.x = sp.x; this.z = sp.z; this.y = 0; this.vx = 0; this.vz = 0; this.vy = 0;
		this.fa = this.side < 0 ? 0 : Math.PI; // mira a la portería rival
		this.state = 'Erguido'; this.stateT = 0; this.downT = 0; this.minDown = 0; this.protectUntil = 0;
		this.stamina = C.Body.Stamina.Max; this.regenAt = 0; this.canSprint = true; this.sprinting = false;
		this.in = { dx: 0, dz: 0, sprint: false };
		this.hands = { L: { kind: 'Libre', target: null, since: 0, seeking: false }, R: { kind: 'Libre', target: null, since: 0, seeking: false } };
		this.heldBy = new Set();
		this.tackleCd = 0; this.lunge = null; this.apartarCd = 0; this.regrabUntil = 0; this.contest = null;
		this.fouls = 0; this.sinBinUntil = 0;
		this.catapult = null; this.launcherCd = 0; this.projCd = 0; this.flight = null;
		this.areaT = 0; this.areaFouled = false; this.doubleHoldT = 0; this.doubleHoldFouled = false;
		this.throwStart = null; this.gesture = null; this.lastHitBy = null; this.lastHitAt = -9; this.impactAt = {};
		this.stats = { goals: 0, trapogoles: 0, ownGoals: 0, tackles: 0, missedTackles: 0, passes: 0, catapults: 0, fouls: 0, falls: 0, timeOnGround: 0, saves: 0, rescues: 0, techniques: 0, shots: 0, abilities: 0, botTime: 0 };
		this.brain = null;
	}
	get fx() { return Math.cos(this.fa); }
	get fz() { return Math.sin(this.fa); }
	get speed() { return hyp(this.vx, this.vz); }
	get down() { return this.state === 'Caido' || this.state === 'Levantandose'; }
	hasBall(sim) { return sim.ball.holder === this; }
}

class Sim {
	constructor(opts) {
		this.opts = Object.assign({ watch: false, humanRole: 'Corredor', level: 'Boton', stadium: 'Playa', halfDur: C.Match.HalfDuration, seed: 7, autoGrab: true, speed: 1 }, opts || {});
		// [U-12] Dos canchas: Amplio (×1,5 la de U-09) y Gigante (×2). Las porterías no cambian.
		const PS = F.PlaySizes;
		this.sizeName = PS && PS[this.opts.fieldSize] ? this.opts.fieldSize : PS ? PS.Default : null;
		setFieldScale(this.sizeName ? PS[this.sizeName].scale : F.PlayScale || 2);
		this.fieldSpeed = this.sizeName ? PS[this.sizeName].speedMult || 1 : 1;
		this.chasers = this.sizeName ? PS[this.sizeName].chasers || 0 : 0;
		this.kickMult = this.sizeName ? PS[this.sizeName].kickMult || 1 : 1;
		this.shotReach = this.sizeName ? PS[this.sizeName].botShotReach || 1 : 1; // [U-12] los bots se atreven a tirar desde más lejos
		this.carryMax = BF.carryMax * (this.sizeName ? PS[this.sizeName].carryMult || 1 : 1); // [U-12] más campo, algo más de tiempo con el balón
		this.rng = mkRng(this.opts.seed);
		this.keysHeld = { L: false, R: false }; this.sticky = { L: false, R: false }; this.humanPitch = 40;
		this.listeners = [];
		this.t = 0; this.state = 'Presentacion'; this.stateT = 0; this.kickKind = 'half'; this.kickTeam = null;
		this.halfDur = this.opts.halfDur;
		this.recta = Math.min(C.Match.RectaFinalDuration, this.halfDur / 2);
		this.clock = { half: 1, elapsed: 0, stoppageUsed: 0 };
		this.golden = false; this.goldenT = 0;
		this.score = { A: 0, B: 0 }; this.maxDeficit = { A: 0, B: 0 };
		this.players = []; this.ready = false; this.respect = null; this.advantage = null; this.pendingFK = null;
		this.proposal = null; this.sessions = []; this.hazards = []; this.fouls = [];
		this.director = new Director(this.rng);
		this.log = { goals: 0, trapogoles: 0, fouls: 0, catapults: 0, tackles: 0, falls: 0, passes: 0, sinBins: 0, neutralDrops: 0, saves: 0 };
		this.ball = { x: 0, y: BR, z: 0, vx: 0, vy: 0, vz: 0, holder: null, lastTouch: null, passer: null, rolled: 0, stuckT: 0, noPickup: {} };
		this.matchEnded = false; this.results = null; this.cardsShown = false;
		this.build();
		this.arcadeInit();
		this.placeFormation(true);
		this.dropBallNeutral();
		this.state = 'Presentacion';
		this.emit('presentation', { cards: this.players.map((p) => ({ id: p.id, name: p.name, team: p.team, role: p.role, isBot: p.isBot })) });
	}
	on(fn) { this.listeners.push(fn); }
	emit(kind, data) { for (const fn of this.listeners) fn(kind, data || {}); }

	build() {
		this.structs = Stadium.structures(this.opts.stadium); // [§3.23] torres, muñecos de nieve, antenas y chimeneas
		let id = 0;
		for (const team of ['A', 'B']) {
			// [U-06] Tomate: la posición del jugador + la alineación por defecto; Cielo: Portero + 3 al azar.
			const humanRole = !this.opts.watch && team === 'A' ? this.opts.humanRole : null;
			const lineup = arcadeLineup(humanRole, team === 'B' || this.opts.watch ? this.rng : null);
			lineup.forEach((role, i) => {
				const human = humanRole !== null && role === humanRole;
				const name = human ? 'Tú' : 'Bot ' + BOT_NAMES[team][i];
				const p = new Player(id++, team, role, i, !human, name);
				p.human = human;
				p.cor = i;
				p.brain = human ? null : { goal: null, queue: [], nextDecide: this.rng() * 0.1, pendingThrow: null, launchAt: null };
				// [P-58] El nivel elegido es el de los RIVALES; tus compañeros bots juegan a nivel fijo (mateLevel) para que
				// la dificultad cambie de verdad el reto. En «Mirar partido» los dos equipos usan el nivel elegido.
				const lvl = team === 'A' && !this.opts.watch ? (this.opts.mateLevel || 'Boton') : this.opts.level;
				p.level = C.Bots.Levels[lvl] || C.Bots.Levels.Boton;
				this.players.push(p);
			});
		}
		this.human = this.players.find((p) => p.human) || null;
	}
	spotOf(p) { return formationSpot(p.side, p.role, p.cor || 0); }

	// ── Colocación ───────────────────────────────────────────────────────
	placeFormation(full) {
		for (const p of this.players) {
			if (p.state === 'Expulsado') continue;
			const sp = this.spotOf(p);
			this.releaseAll(p, true);
			p.x = sp.x; p.z = sp.z; p.y = 0; p.vx = p.vz = p.vy = 0;
			p.fa = p.side < 0 ? 0 : Math.PI;
			p.state = 'Erguido'; p.stateT = 0; p.lunge = null; p.catapult = null; p.in = { dx: 0, dz: 0, sprint: false };
			if (full) p.stamina = C.Body.Stamina.Max;
			if (p.brain) { p.brain.goal = null; p.brain.queue = []; p.brain.pendingThrow = null; }
		}
		this.sessions = [];
	}
	dropBallNeutral(x = 0, z = 0) {
		const b = this.ball;
		b.holder = null; b.x = x; b.z = z; b.y = BR + (ARC.FieldFeatures ? ARC.FieldFeatures.SkyDrop.height : C.Ball.NeutralDropHeight); b.vx = b.vz = b.vy = 0; b.stuckT = 0; // [U-09] cae del cielo y bota
	}
	startKickoff(kind, team) {
		this.kickKind = kind; this.kickTeam = team || null;
		this.placeFormation(false);
		this.advantage = null; this.respect = null;
		if (kind === 'goal') {
			const kickers = this.players.filter((p) => p.team === team && p.state !== 'Expulsado');
			const k = kickers.find((p) => p.role === 'Corredor') || kickers[0];
			this.ball.x = k.x = team === 'A' ? -3 : 3; this.ball.z = k.z = 0; this.ball.y = BR; this.ball.vx = this.ball.vz = this.ball.vy = 0;
			this.attachBall(k, 'R'); this.attachBall(k, 'L');
			this.respect = { x: 0, z: 0, team, until: this.t + C.Match.KickoffCountdown + C.Match.RespectTime };
		} else {
			this.dropBallNeutral();
		}
		this.setState('Saque');
		this.emit('kickoff', { kind, team, countdown: kind === 'freekick' ? 1.2 : C.Match.KickoffCountdown });
		if (kind === 'half' && this.clock.half === 1 && this.clock.elapsed < 1) this.say('Inicio', {});
	}
	setState(s) { this.state = s; this.stateT = 0; }
	get playing() { return this.state === 'EnJuego' || this.state === 'GolDeOro'; }

	// ── Comentaristas ────────────────────────────────────────────────────
	say(cat, vars, opts) {
		const v = Object.assign({}, vars);
		const r = this.director.offer(cat, this.t, { vars: v, duration: (opts && opts.duration) || 3 });
		if (r) this.emit('comment', { parts: r.line.parts, vars: v, id: r.line.id });
	}

	// ── Bucle principal ──────────────────────────────────────────────────
	step(dt) {
		this.t += dt; this.stateT += dt;
		const playing = this.playing;
		if (playing) { this.stepInactivity(dt); this.botsThink(dt); this.arcadeBots(); }
		else for (const p of this.players) { if (p.brain) p.in = { dx: 0, dz: 0, sprint: false }; }
		if (!playing && this.human) this.human.in = { dx: 0, dz: 0, sprint: false };
		for (const p of this.players) this.updatePlayer(p, dt, playing);
		this.updateSessions(dt);
		this.updateHolds(dt);
		this.updateBall(dt);
		this.collidePlayers(dt);
		this.updateHazards(dt);
		this.arcadeStep(dt);
		if (playing) this.rules(dt);
		this.updateState(dt);
		const line = this.director.update(this.t);
		if (line) this.emit('comment', { parts: line.line.parts, vars: line.vars, id: line.line.id });
		if (playing && this.t - this.director.lastSpoken >= C.Commentary.FillerAfter) this.say('Relleno', {});
	}

	// [regla 15.1] Sin entrada durante InactivityBotAfter s, un bot toma el control del Blandito; cualquier
	// entrada lo devuelve. El tiempo con el bot al mando se cuenta (botTime) para las recompensas.
	humanActivity() {
		const p = this.human;
		this.idleT = 0;
		if (p && p.botControl) { p.botControl = false; p.brain = null; p.in = { dx: 0, dz: 0, sprint: false }; this.emit('botRelease', { p }); }
	}
	stepInactivity(dt) {
		const p = this.human;
		if (!p) return;
		this.idleT = (this.idleT || 0) + dt;
		if (p.botControl) { p.stats.botTime += dt; return; }
		if (this.idleT >= C.Match.InactivityBotAfter) {
			p.botControl = true;
			p.brain = { goal: null, queue: [], nextDecide: this.t, pendingThrow: null, launchAt: null };
			this.emit('botTakeover', { p });
		}
	}

	// ── Estado del partido ───────────────────────────────────────────────
	tickClock(dt) {
		const c = this.clock;
		const stoppable = (this.state === 'Gol' || this.state === 'Falta' || (this.state === 'Saque' && this.kickKind !== 'half'));
		const advance = (d) => { const lim = c.half * this.halfDur; c.elapsed = Math.min(c.elapsed + d, lim); };
		if (this.state === 'EnJuego') advance(dt);
		else if (stoppable) {
			const rem = C.Match.StoppageCap - c.stoppageUsed;
			if (rem > 0) { const used = Math.min(dt, rem); c.stoppageUsed += used; if (dt > used) advance(dt - used); } else advance(dt);
		}
	}
	get rectaFinal() { return this.clock.half === 2 && this.clock.elapsed >= 2 * this.halfDur - this.recta && this.clock.elapsed < 2 * this.halfDur; }
	updateState(dt) {
		const M = C.Match;
		if (!this.golden) this.tickClock(dt);
		const wasRecta = this._recta;
		this._recta = this.rectaFinal;
		if (this._recta && !wasRecta) { this.emit('rectaFinal', {}); this.say('RectaFinal', {}); }
		switch (this.state) {
			case 'Presentacion':
				if (this.ready || this.opts.watch || this.stateT >= M.PresentationDuration) this.startKickoff('half');
				break;
			case 'Saque': {
				const dur = this.kickKind === 'freekick' ? 1.2 : M.KickoffCountdown;
				if (this.stateT >= dur) { this.setState(this.golden ? 'GolDeOro' : 'EnJuego'); this.emit('go', {}); }
				break;
			}
			case 'EnJuego':
				if (this.clock.elapsed >= this.clock.half * this.halfDur - 1e-6) {
					if (this.clock.half === 1) {
						this.setState('Descanso'); this.advantage = null;
						this.emit('halftime', { duration: M.HalftimeDuration });
						this.proposeSwap();
					} else if (this.score.A === this.score.B) {
						this.golden = true; this.goldenT = 0;
						this.say('GolDeOro', {});
						this.emit('goldenGoal', { duration: M.GoldenGoalDuration });
						this.startKickoff('golden');
					} else this.finish();
				}
				break;
			case 'GolDeOro':
				this.goldenT += dt;
				if (this.goldenT >= M.GoldenGoalDuration) this.finish();
				break;
			case 'Gol':
				if (this.stateT >= M.GoalCelebration) {
					if (this.golden) this.finish();
					else this.startKickoff('goal', this.concede);
				}
				break;
			case 'Falta':
				if (this.stateT >= M.FoulSetup) this.placeFreeKick();
				break;
			case 'Descanso':
				if (this.proposal && this.t >= this.proposal.until) this.proposal = null;
				if (this.stateT >= M.HalftimeDuration) { this.proposal = null; this.clock.half = 2; this.clock.elapsed = this.halfDur; this.startKickoff('half'); }
				break;
			case 'Final':
				if (this.stateT >= M.FinalDuration) { this.setState('Resultados'); this.computeResults(); this.emit('results', this.results); }
				break;
		}
	}
	finish() {
		if (this.state === 'Final' || this.state === 'Resultados') return;
		this.setState('Final'); this.matchEnded = true;
		const d = Math.abs(this.score.A - this.score.B);
		const win = this.score.A === this.score.B ? null : this.score.A > this.score.B ? 'A' : 'B';
		this.emit('final', { scoreA: this.score.A, scoreB: this.score.B, winner: win });
		this.say(win === null ? 'FinalEmpate' : d <= 1 ? 'FinalAjustado' : 'FinalVictoria', { equipo: win ? C.Teams[win].name : '' }, { duration: 4 });
		this.director.finish();
	}

	// ── Propuesta de cambio en el descanso (E-09) ───────────────────────
	proposeSwap() {
		if (!this.human || !C.Positions.HalftimeProposal) return;
		const mates = this.players.filter((p) => p.team === 'A' && !p.human && p.role !== this.human.role && p.state !== 'Expulsado');
		if (!mates.length) return;
		const other = mates[Math.floor(this.rng() * mates.length)];
		this.proposal = { with: other, position: other.role, until: this.t + C.Positions.HalftimeProposalTime };
		this.emit('proposal', { name: other.name, position: other.role, seconds: C.Positions.HalftimeProposalTime });
	}
	answerProposal(yes) {
		const pr = this.proposal;
		if (!pr) return;
		this.proposal = null;
		if (yes && this.human) {
			const a = this.human, b = pr.with;
			[a.role, b.role] = [b.role, a.role]; [a.cor, b.cor] = [b.cor, a.cor];
			this.emit('swapped', { a, b });
		}
	}
	setReady() { this.ready = true; }

	// ── Reglas en juego ──────────────────────────────────────────────────
	rules(dt) {
		const b = this.ball;
		this.checkGoal();
		if (!this.playing) return;
		// Permanencia en el área propia (D-17): un defensor que no es el portero, máx. 3 s.
		for (const p of this.players) {
			if (p.state === 'Expulsado') continue;
			const inArea = Math.abs(p.x - p.side * HL) < F.AreaDepth && Math.abs(p.z) < F.AreaWidth / 2;
			if (!inArea) p.areaT = 0; else if (!p.down && !p.lunge) p.areaT += dt;
			if (!inArea) p.areaFouled = false;
			if (p.role !== 'Ancla' && !p.areaFouled && p.areaT > C.Match.OwnAreaMaxTime) {
				p.areaFouled = true;
				this.callFoul(p, 'PermanenciaArea', { x: p.x, z: p.z }, null);
				if (!this.playing) return;
			}
			// Sujeción doble (1,5 s) y sujetar a un caído.
			if (p.hands.L.kind === 'Rival' && p.hands.R.kind === 'Rival') {
				p.doubleHoldT += dt;
				if (!p.doubleHoldFouled && p.doubleHoldT > C.Hands.DoubleHoldFoulAt) {
					p.doubleHoldFouled = true;
					this.callFoul(p, 'SujecionDoble', { x: p.x, z: p.z }, p.hands.L.target);
					if (!this.playing) return;
				}
			} else { p.doubleHoldT = 0; p.doubleHoldFouled = false; }
		}
		// Ley de la ventaja (regla 13.2): 2 s con el balón o tiro libre.
		if (this.advantage) {
			const adv = this.advantage;
			const holder = b.holder;
			const has = holder && holder.team === adv.fk.team;
			if (!has) { this.advantage = null; this.callFreeKick(adv.fk); }
			else if (this.t - adv.start >= C.Match.AdvantageTime) { this.advantage = null; this.emit('advantage', {}); }
		}
		// Respeto: durante 3 s los rivales de quien saca se mantienen a 14 studs.
		if (this.respect && this.t < this.respect.until) {
			for (const p of this.players) {
				if (p.team === this.respect.team || p.state === 'Expulsado') continue;
				const dx = p.x - this.respect.x, dz = p.z - this.respect.z, d = hyp(dx, dz);
				if (d < C.Match.RespectDistance) {
					const k = d < 1e-3 ? 1 : (C.Match.RespectDistance - d + 0.2) / d;
					p.x += dx * k * Math.min(1, dt * 8); p.z += dz * k * Math.min(1, dt * 8);
					if (d < 1e-3) p.x += 0.2;
				}
			}
		}
		// Balón atascado (3 s) en una esquina: bote neutral.
		const ballSpeed = hyp(b.vx, b.vz);
		const nearWall = Math.abs(b.x) > HL - 7 || Math.abs(b.z) > HW - 7;
		if (!b.holder && ballSpeed < C.Ball.StuckSpeed && nearWall) b.stuckT += dt; else b.stuckT = 0;
		if (b.stuckT > C.Ball.StuckTime) this.neutralDrop(b.x, b.z, 'atascado');
	}
	neutralDrop(x, z, why) {
		const b = this.ball, inset = C.Ball.OutOfBoundsInset;
		const nx = clamp(x, -(HL - inset), HL - inset), nz = clamp(z, -(HW - inset), HW - inset);
		this.dropBallNeutral(nx, nz);
		this.log.neutralDrops++;
		this.emit('neutral', { x: nx, z: nz, why });
		b.lastTouch = null;
	}

	// ── Goles ────────────────────────────────────────────────────────────
	checkGoal() {
		const b = this.ball;
		if (Math.abs(b.x) < HL + BR || !inMouth(Math.sign(b.x), b.z) || b.y + BR > mouthOf(Math.sign(b.x)).h + 0.01) return;
		if (b.upperTouch) return; // [U-16] viene rebotado del techo o de la banda: hasta tocar suelo o jugador no es gol
		const goalSide = Math.sign(b.x); // lado de la portería donde entró
		const defending = teamOf(goalSide);
		const scoring = oppTeam(defending);
		const scorer = b.lastTouch;
		const own = scorer && scorer.team === defending;
		let trap = false;
		if (scorer && !own && scorer.flight) {
			const f = scorer.flight;
			trap = f.touchedBall && f.team === scoring && f.launchedFromRival && (f.landedAt == null || this.t - f.landedAt <= C.Catapult.FlightGrace);
		}
		const pts = trap ? C.Match.TrapogolPoints : C.Match.GoalPoints;
		this.score[scoring] += pts;
		this.maxDeficit.A = Math.max(this.maxDeficit.A, this.score.B - this.score.A);
		this.maxDeficit.B = Math.max(this.maxDeficit.B, this.score.A - this.score.B);
		this.concede = defending;
		this.log.goals++;
		if (trap) this.log.trapogoles++;
		if (scorer) { if (own) scorer.stats.ownGoals++; else { scorer.stats.goals++; if (trap) scorer.stats.trapogoles++; } }
		if (b.holder) this.detachBall(0, 0);
		this.advantage = null;
		this.setState('Gol');
		this.emit('goal', { team: scoring, scorer, own, trapogol: trap, points: pts, scoreA: this.score.A, scoreB: this.score.B });
		const eq = C.Teams[scoring].name;
		this.say(trap ? 'Trapogol' : own ? 'Propia' : 'Gol', { equipo: eq }, { duration: 3.5 });
	}

	// ── Tiros libres y faltas ────────────────────────────────────────────
	callFoul(offender, kind, pos, victim) {
		if (!this.playing) return;
		offender.fouls++;
		offender.stats.fouls++;
		this.log.fouls++;
		const awarded = oppTeam(offender.team);
		let sinBin = false;
		if (offender.fouls >= C.Match.FoulsForSinBin) { sinBin = true; offender.fouls = 0; }
		const holder = this.ball.holder;
		const adv = !!holder && holder.team === awarded && holder !== victim;
		const fk = { team: awarded, x: pos.x, z: pos.z };
		this.emit('foul', { kind, offender, awardedTo: awarded, sinBin, count: sinBin ? C.Match.FoulsForSinBin : offender.fouls, advantage: adv });
		this.say(sinBin ? 'Expulsion' : 'Falta', { equipo: C.Teams[awarded].name });
		if (sinBin) this.sendToBench(offender);
		if (adv) { this.advantage = { fk, start: this.t }; return; }
		this.callFreeKick(fk);
	}
	callFreeKick(fk) {
		if (!this.playing) return;
		this.pendingFK = fk; this.advantage = null;
		this.setState('Falta');
	}
	placeFreeKick() {
		const fk = this.pendingFK;
		this.pendingFK = null;
		const side = sideOf(fk.team);
		const [sx, sz] = freeKickSpot(fk.x, fk.z, side);
		const cands = this.players.filter((p) => p.team === fk.team && p.state !== 'Expulsado');
		cands.sort((a, b) => hyp(a.x - sx, a.z - sz) - hyp(b.x - sx, b.z - sz));
		const k = cands.find((p) => !p.down) || cands[0];
		for (const p of this.players) { if (p.state !== 'Expulsado') { this.releaseAll(p, true); if (p.state === 'Caido' || p.state === 'Tambaleo' || p.state === 'Levantandose' || p.state === 'Lanzado') { p.state = 'Erguido'; p.stateT = 0; } p.vx = p.vz = 0; p.lunge = null; } }
		this.sessions = [];
		k.fa = Math.atan2(0 - sz, -side * HL - sx);
		k.x = clamp(sx - Math.cos(k.fa) * 3.6, -HL + 2, HL - 2); k.z = clamp(sz - Math.sin(k.fa) * 3.6, -HW + 2, HW - 2);
		this.ball.x = sx; this.ball.z = sz; this.ball.y = BR; this.ball.vx = this.ball.vz = this.ball.vy = 0;
		this.attachBall(k, 'R'); this.attachBall(k, 'L');
		// Los rivales a ≥ 14 studs de la pelota (distancia de respeto).
		for (const p of this.players) {
			if (p.team === fk.team || p.state === 'Expulsado') continue;
			const dx = p.x - sx, dz = p.z - sz, d = hyp(dx, dz);
			if (d < C.Match.RespectDistance) {
				const u = d < 1e-3 ? { x: side, z: 0 } : { x: dx / d, z: dz / d };
				p.x = clamp(sx + u.x * (C.Match.RespectDistance + 1), -HL + 2, HL - 2);
				p.z = clamp(sz + u.z * (C.Match.RespectDistance + 1), -HW + 2, HW - 2);
			}
		}
		this.respect = { x: sx, z: sz, team: fk.team, until: this.t + 1.2 + C.Match.RespectTime };
		this.kickKind = 'freekick';
		this.setState('Saque');
		this.emit('kickoff', { kind: 'freekick', team: fk.team, countdown: 1.2 });
	}
	sendToBench(p) {
		this.log.sinBins++;
		this.releaseAll(p, true);
		if (this.ball.lastTouch === p) this.ball.lastTouch = null;
		p.state = 'Expulsado'; p.stateT = 0; p.sinBinUntil = this.t + C.Match.SinBinDuration;
		p.x = (p.team === 'A' ? -12 : 12) + (p.id % 4) * 2.6 * (p.team === 'A' ? 1 : -1); p.z = HW + 7; p.y = 0; p.vx = p.vz = p.vy = 0;
		p.fa = -Math.PI / 2;
		p.lunge = null; p.catapult = null;
		this.sessions = this.sessions.filter((s) => s.launcher !== p && s.projectile !== p);
	}
	endSinBin(p) {
		const sp = this.spotOf(p);
		p.state = 'Erguido'; p.stateT = 0; p.x = p.side * (HL - 6); p.z = 0; p.fa = p.side < 0 ? 0 : Math.PI;
		p.fouls = 0; p.protectUntil = this.t + 0.5;
		this.emit('sinBinEnd', { p });
		void sp;
	}
}

// Lugar del tiro libre (FoulRules.freeKickSpot): dentro del área rival, el balón sale del borde del área.
function freeKickSpot(x, z, side) {
	const rivalGoalX = -side * HL;
	const inRivalArea = Math.abs(x - rivalGoalX) <= F.AreaDepth && Math.abs(z) <= F.AreaWidth / 2;
	if (inRivalArea) x = rivalGoalX + side * (F.AreaDepth + C.Match.FreeKickAreaEdgeInset);
	return [clamp(x, -(HL - 2), HL - 2), clamp(z, -(HW - 2), HW - 2)];
}
