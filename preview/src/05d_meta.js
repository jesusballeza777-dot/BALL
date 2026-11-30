// ═══════════════════════════════════════════════════════════════════════════
// Perfil del jugador de la vista previa: progresión, Retales, retos, medallas, récords, historial, Ranked y
// vestidor. Todo se guarda en el navegador (localStorage); si no hay almacenamiento, vive en memoria.
// Valores de la Biblia: curva de XP y recompensas (Config.Progression), Retales y precios (Config.Retales y
// EconomyLogic), retos diarios acumulables (Config.Challenges, ChallengeLogic), Ranked (Config.League) y el
// catálogo real (CatalogDefinitions). NADA de esto da ventaja deportiva: solo es estética (sin pago para ganar).
// ═══════════════════════════════════════════════════════════════════════════
const PROFILE_KEY = 'tb_profile';
const PRG = C.Progression, RET = C.Retales, CH = C.Challenges, LG = C.League;

// EconomyLogic.retalesPrice: Común 600, Poco común 1.500 (solo tienda permanente).
function retalesPrice(item) { return item && item.acq.kind === 'retales' ? (item.rarity === 'Comun' ? RET.Prices.Comun : item.rarity === 'PocoComun' ? RET.Prices.PocoComun : null) : null; }
// [U-08] Gemas (solo se ganan jugando): compran Raro, Épico y Legendario de la tienda de gemas.
function gemPrice(item) { return item && item.acq.kind === 'gemas' ? C.Gems.Prices[item.rarity] || null : null; }
const fmtNum = (n) => Math.round(n).toLocaleString('es-ES');
function acqText(item) {
	const a = item.acq;
	if (a.kind === 'inicial') return 'Inicial';
	if (a.kind === 'nivel') return 'Nivel ' + a.value;
	if (a.kind === 'partidos') return a.value + ' partidos';
	if (a.kind === 'victorias') return a.value + ' victorias';
	if (a.kind === 'logro') return 'Medalla: ' + ((ACH_BY[a.value] && ACH_BY[a.value].name) || a.value);
	if (a.kind === 'retales') return '🧵 ' + fmtNum(retalesPrice(item)) + ' Retales';
	if (a.kind === 'gemas') return '💎 ' + fmtNum(gemPrice(item)) + ' gemas';
	return 'Solo en cofres';
}

// ── Medallas (logros): retos de habilidad con recompensa estética o de Retales ────────────────────────
// Las recompensas en Retales siguen la escala de las medallas de técnica (Config.Retales.Technique 50/100/200).
const TR = RET.Technique;
const ACHIEVEMENTS = [
	{ id: 'primeros_pasos', icon: '🎓', name: 'Primeros pasos', desc: 'Completa la guía de la primera partida', retales: TR.Bronce },
	{ id: 'primer_gol', icon: '⚽', name: 'Primer gol', desc: 'Marca tu primer gol', retales: TR.Bronce },
	{ id: 'primera_victoria', icon: '🏆', name: 'Primera victoria', desc: 'Gana un partido', retales: TR.Bronce },
	{ id: 'hat_trick', icon: '🎩', name: 'Hat-trick', desc: 'Marca 3 goles en un partido', retales: TR.Plata },
	{ id: 'canonazo', icon: '💣', name: 'Cañonazo', desc: 'Marca desde más de 45 studs de la portería', retales: TR.Plata },
	{ id: 'supertiro_gol', icon: '🔥', name: 'Fuego de fieltro', desc: 'Marca con el Supertiro del Delantero', retales: TR.Bronce },
	{ id: 'paradon', icon: '🧤', name: 'Paradón', desc: 'Haz 3 paradas en un partido', retales: TR.Plata },
	{ id: 'placador', icon: '💥', name: 'Placador', desc: 'Haz 6 placajes en un partido', retales: TR.Plata },
	{ id: 'asistente', icon: '🤝', name: 'Asistente', desc: 'Da 4 pases en un partido', retales: TR.Bronce },
	{ id: 'remontada', icon: '🔁', name: 'Remontada', desc: 'Gana un partido que ibas perdiendo por 2', retales: TR.Plata },
	{ id: 'primer_trapogol', icon: '🌀', name: 'Primer Trapogol', desc: 'Marca un Trapogol (gol tras una catapulta)', retales: TR.Plata },
	{ id: 'gol_de_oro', icon: '✨', name: 'Gol de oro', desc: 'Marca el gol de oro', retales: TR.Plata },
	{ id: 'mutante', icon: '🧪', name: 'Balón loco', desc: 'Marca con el balón cambiado', retales: TR.Bronce },
	{ id: 'racha_3', icon: '📈', name: 'En racha', desc: 'Gana 3 partidos seguidos', retales: TR.Plata },
	{ id: 'comodin', icon: '🃏', name: 'Comodín', desc: 'Juega con las 7 posiciones', retales: TR.Oro },
	{ id: 'trotamundos', icon: '🗺️', name: 'Trotamundos', desc: 'Gana en los 6 estadios', retales: TR.Oro },
	{ id: 'aguja', icon: '🪡', name: 'Afilado', desc: 'Gana contra bots de nivel Aguja', retales: TR.Oro },
	{ id: 'partidos_10', icon: '🧶', name: 'Diez partidos', desc: 'Juega 10 partidos', retales: TR.Bronce },
	// [U-07]
	{ id: 'retador', icon: '🎯', name: 'Retador', desc: 'Tu equipo supera 3 retos de la cancha en un partido', retales: TR.Plata },
	{ id: 'tiro_perfecto', icon: '✨', name: 'Tiro perfecto', desc: 'Marca soltando el tiro en la ventana dorada', retales: TR.Bronce },
	{ id: 'de_primera', icon: '👟', name: 'De primera', desc: 'Marca de primera, nada más recibir un pase', retales: TR.Plata },
	{ id: 'campeon_copa', icon: '🏆', name: 'Campeón de la Copa', desc: 'Gana la Copa Trapo', retales: TR.Oro },
	{ id: 'coleccionista', icon: '🃏', name: 'Coleccionista', desc: 'Consigue 10 personajes', retales: TR.Plata },
	{ id: 'muro_que_despeja', icon: '🧤', name: 'Portero líbero', desc: 'Despeja 4 balones de Portero en un partido', retales: TR.Plata },
];
const ACH_BY = Object.fromEntries(ACHIEVEMENTS.map((a) => [a.id, a]));

// ── Retos diarios (ChallengeLogic): 1 al día, reserva de 7, 300 XP + 50 Retales, 1 cambio al día ───────
// Banco adaptado a la vista previa (en Roblox el banco es el del §7.7 con técnicas y clubes).
const CHALLENGES = [
	{ id: 'goles_2', text: 'Marca 2 goles', stat: 'goals', goal: 2 },
	{ id: 'pases_4', text: 'Da 4 pases a compañeros', stat: 'passes', goal: 4 },
	{ id: 'placajes_6', text: 'Haz 6 placajes', stat: 'tackles', goal: 6 },
	{ id: 'habilidad_5', text: 'Usa tu habilidad especial 5 veces', stat: 'abilities', goal: 5 },
	{ id: 'victoria_1', text: 'Gana un partido', stat: 'win', goal: 1 },
	{ id: 'paradas_2', text: 'Haz 2 paradas como Portero', stat: 'savesAncla', goal: 2 },
	{ id: 'tiro_fuerte_3', text: 'Dispara 3 veces con más del 80 % de carga', stat: 'strongShots', goal: 3 },
	{ id: 'gol_nieve', text: 'Marca un gol en Nieve', stat: 'golNieve', goal: 1 },
	{ id: 'muelle_2', text: 'Juega 2 partidos de Muelle', stat: 'partidoMuelle', goal: 2 },
	{ id: 'gol_lejano', text: 'Marca un gol desde más de 35 studs', stat: 'farGoals', goal: 1 },
	{ id: 'cancha_2', text: 'Supera 2 retos de la cancha con tu equipo', stat: 'fieldWins', goal: 2 },
	{ id: 'efecto_1', text: 'Marca un gol con efecto', stat: 'curveGoals', goal: 1 },
	{ id: 'despejes_3', text: 'Despeja 3 balones de Portero', stat: 'clearances', goal: 3 },
];
const CH_BY = Object.fromEntries(CHALLENGES.map((c) => [c.id, c]));
const dayIndex = (ms) => Math.floor((ms || Date.now()) / 86400000);
function hashStr(s) { let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }

// ── Ranked contra bots (Config.League): divisiones, subdivisiones III-II-I, +20 / −16 / 0 PL ─────────────
const DIVS = LG.Divisions, SUBS = LG.Subdivisions;
function rankOf(points) {
	const per = LG.PointsPerSubdivision, idx = Math.min(DIVS.length * SUBS.length - 1, Math.floor(points / per));
	return { div: DIVS[Math.floor(idx / SUBS.length)], sub: SUBS[idx % SUBS.length], pl: points - idx * per, idx };
}
function rankLabel(points) { const r = rankOf(points); return LG.DivisionLabels[r.div] + ' ' + r.sub; }
// Nivel de los rivales según el MMR de la división (Config.Bots.LevelMMR frente a League.DivisionMMR).
function rankedRivalLevel(points) {
	const mmr = LG.DivisionMMR[rankOf(points).div];
	let best = 'Boton';
	for (const l of C.Bots.LevelOrder) if (C.Bots.LevelMMR[l] !== undefined && C.Bots.LevelMMR[l] <= mmr) best = l;
	return best;
}

// ── Cofres [U-08] (port de Logic/ChestLogic.luau) ─────────────────────────────────────────────────────
const CHESTS = C.Chests;
const chestOdds = (tier) => { const w = CHESTS.Tiers[tier].weights, t = Object.values(w).reduce((a, b) => a + b, 0), o = {}; for (const k in w) o[k] = w[k] / t; return o; };
function chestPickRarity(tier, available, r) {
	const w = CHESTS.Tiers[tier].weights, live = RARITY_ORDER.filter((k) => w[k] && (available[k] || 0) > 0);
	if (!live.length) return null;
	const total = live.reduce((a, k) => a + w[k], 0);
	let acc = 0; const x = r * total;
	for (const k of live) { acc += w[k]; if (x < acc) return k; }
	return live[live.length - 1];
}
const chestRange = (rg, r) => rg[0] + Math.floor(r * (rg[1] - rg[0] + 1));
function chestForLevel(level) { const S = CHESTS.Sources; return level % 25 === 0 ? S.Level25 : level % 10 === 0 ? S.Level10 : level % 5 === 0 ? S.Level5 : S.LevelUp; }
function medalGems(ret) { const T = C.Retales.Technique, G = C.Gems.PerMedal; return ret >= T.Oro ? G.Oro : ret >= T.Plata ? G.Plata : G.Bronce; }

// ── Perfil ───────────────────────────────────────────────────────────────────────────────────────────
const Profile = {
	data: null,
	fresh() {
		return {
			v: 1, created: Date.now(), level: 1, xp: 0, totalXP: 0, retales: 0, gems: 0,
			matches: 0, wins: 0, draws: 0, losses: 0, streak: 0, bestStreak: 0, noFoulRun: 0,
			totals: { goals: 0, shots: 0, passes: 0, tackles: 0, saves: 0, abilities: 0, trapogoles: 0, mvps: 0 },
			records: { goalsMatch: 0, bigWin: 0, longGoal: 0, fastGoal: null, hardShot: 0 },
			positions: {}, stadiumWins: {}, history: [], ach: {}, owned: {}, equip: Object.assign({}, DEFAULT_EQUIP), newItems: {},
			challenges: { reserve: [], lastDay: null, rerollDay: null },
			ranked: { points: 0, matches: 0, floor: 0 },
			coach: { done: {}, finished: false, skipped: false },
			chests: { Madera: 0, Plata: 0, Oro: 0, Violeta: 0 }, codes: {}, dorsal: 10, club: { name: 'Trapo FC' },
			cup: { active: false, round: 0, results: [], conceded: 0 }, cups: { oro: 0, plata: 0, morada: 0 },
			settings: { master: 0.8, music: 0.5, sfx: 0.9, voices: 0.7, legible: true, reduceMotion: false },
		};
	},
	load() {
		let d = null;
		try { d = JSON.parse(localStorage.getItem(PROFILE_KEY) || 'null'); } catch (e) { d = null; }
		const base = this.fresh();
		if (d && d.v === 1) {
			for (const k in base) if (d[k] === undefined) d[k] = base[k];
			for (const k of ['totals', 'records', 'settings', 'equip', 'challenges', 'ranked', 'coach', 'chests', 'club', 'cup', 'cups']) d[k] = Object.assign({}, base[k], d[k]);
		} else d = base;
		this.data = d;
		for (const x of CATALOG) if (x.acq.kind === 'inicial') d.owned[x.id] = true;
		if (!CATALOG_BY[d.equip.personaje]) d.equip.personaje = DEFAULT_EQUIP.personaje; // [U-11] las figuras de U-08 pasan al personaje de serie
		for (const slot in d.equip) { const id = d.equip[slot]; if (id && (!d.owned[id] || slotOf(id) !== slot)) d.equip[slot] = DEFAULT_EQUIP[slot] || null; }
		for (const s of SLOTS) if (s.req && !d.equip[s.id]) d.equip[s.id] = DEFAULT_EQUIP[s.id];
		this.grantDaily();
		this.save();
		return d;
	},
	save() { try { localStorage.setItem(PROFILE_KEY, JSON.stringify(this.data)); } catch (e) { /* sin almacenamiento: el perfil vive en memoria */ } },
	reset() { this.data = null; try { localStorage.removeItem(PROFILE_KEY); } catch (e) { /* nada */ } this.load(); },
	// Progression.xpForLevel: pasar del nivel n al n+1 cuesta 400 + 40 × (n − 1).
	xpForLevel(n) { return PRG.XPCurveBase + (n - 1) * PRG.XPCurveStep; },
	addXP(amount) {
		const d = this.data, ups = [];
		d.xp += amount; d.totalXP += amount;
		while (d.level < PRG.MaxLevel && d.xp >= this.xpForLevel(d.level)) { d.xp -= this.xpForLevel(d.level); d.level++; ups.push(d.level); }
		if (d.level >= PRG.MaxLevel) d.xp = Math.min(d.xp, this.xpForLevel(d.level));
		return ups;
	},
	owns(id) { return !!this.data.owned[id]; },
	grant(id, out) { if (!id || this.owns(id)) return false; this.data.owned[id] = true; this.data.newItems[id] = true; if (out) out.push(id); return true; },
	// Artículos que se ganan por nivel, partidos o victorias (comprueba todo el catálogo cada vez).
	checkEarned(out) {
		const d = this.data;
		for (const x of CATALOG) {
			const a = x.acq;
			if ((a.kind === 'nivel' && d.level >= a.value) || (a.kind === 'partidos' && d.matches >= a.value) || (a.kind === 'victorias' && d.wins >= a.value)) this.grant(x.id, out);
		}
	},
	unlockAch(id, out, items) {
		const d = this.data;
		if (d.ach[id] || !ACH_BY[id]) return false;
		d.ach[id] = Date.now();
		d.retales += ACH_BY[id].retales || 0;
		d.gems += medalGems(ACH_BY[id].retales || 0);
		this.addChest(CHESTS.Sources.Medal);
		out.push(id);
		for (const x of CATALOG) if (x.acq.kind === 'logro' && x.acq.value === id) this.grant(x.id, items);
		return true;
	},
	// Compra con Retales (Común y Poco común) o con gemas (Raro, Épico y Legendario), nunca con dinero.
	buy(id) {
		const x = CATALOG_BY[id], rp = retalesPrice(x), gp = gemPrice(x), d = this.data;
		if (!x || this.owns(id)) return false;
		if (rp !== null && d.retales >= rp) d.retales -= rp;
		else if (gp !== null && d.gems >= gp) d.gems -= gp;
		else return false;
		this.grant(id); this.lastAch = []; this.checkCollection(this.lastAch); this.save();
		return true;
	},
	// Ponerse un artículo. Las ranuras opcionales se pueden dejar vacías (id = null); las obligatorias no.
	equip(slot, id) {
		if (id && (!this.owns(id) || CATALOG_BY[id].slot !== slot)) return false;
		if (!id && isReq(slot)) return false;
		this.data.equip[slot] = id || null;
		delete this.data.newItems[id];
		this.save();
		return true;
	},
	setDorsal(n) { this.data.dorsal = clamp(Math.round(n), 0, 99); this.save(); },
	setClub(name) { const t = String(name || '').replace(/[^\p{L}\p{N} ·.\-]/gu, '').trim().slice(0, 16); if (t.length < 3) return false; this.data.club.name = t; this.save(); return true; },
	checkCollection(out) {
		const n = ROSTER.filter((f) => this.owns('fig_' + f[0]) && f[7].kind !== 'inicial').length; // [U-11] los de salida no cuentan (economía pendiente)
		if (n >= 10) this.unlockAch('coleccionista', out || [], []);
		return n;
	},
	// ── Cofres: llegan jugando, nunca se compran ─────────────────────────────────────────────────────
	addChest(tier, n = 1) { if (this.data.chests[tier] !== undefined) this.data.chests[tier] += n; },
	chestCount() { return Object.values(this.data.chests).reduce((a, b) => a + b, 0); },
	// Abre un cofre: artículos que aún no tienes (rareza según los pesos), Retales y gemas. rnd = () => 0..1 (pruebas).
	openChest(tier, rnd = Math.random) {
		const d = this.data, T = CHESTS.Tiers[tier];
		if (!T || !(d.chests[tier] > 0)) return null;
		d.chests[tier]--;
		const res = { tier, items: [], coins: chestRange(T.coins, rnd()), gems: chestRange(T.gems, rnd()), converted: 0 };
		for (let i = 0; i < T.items; i++) {
			const pool = {};
			for (const x of CATALOG) if (!this.owns(x.id) && x.acq.kind !== 'inicial' && T.weights[x.rarity]) (pool[x.rarity] = pool[x.rarity] || []).push(x);
			const avail = {}; for (const k in pool) avail[k] = pool[k].length;
			const rar = chestPickRarity(tier, avail, rnd());
			if (!rar) { res.converted += 100; continue; }
			const x = pool[rar][Math.floor(rnd() * pool[rar].length)];
			this.grant(x.id); res.items.push(x.id);
		}
		d.retales += res.coins + res.converted; d.gems += res.gems;
		this.lastAch = []; this.checkCollection(this.lastAch); this.save();
		return res;
	},
	// ── Códigos (un solo uso) ──────────────────────────────────────────────────────────────────────
	redeem(code) {
		const k = String(code || '').trim().toUpperCase(), c = C.Codes[k], d = this.data;
		if (!c) return { ok: false, text: 'Ese código no existe.' };
		if (d.codes[k]) return { ok: false, text: 'Ya canjeaste este código.' };
		d.codes[k] = Date.now();
		const parts = [];
		if (c.retales) { d.retales += c.retales; parts.push('🧵 ' + fmtNum(c.retales) + ' Retales'); }
		if (c.gems) { d.gems += c.gems; parts.push('💎 ' + fmtNum(c.gems) + ' gemas'); }
		if (c.chest) { this.addChest(c.chest); parts.push('un ' + CHESTS.Tiers[c.chest].label.toLowerCase()); }
		this.save();
		return { ok: true, text: '¡Canjeado! Recibes ' + parts.join(' y ') + '.' };
	},
	// ── Copa Trapo: eliminatoria de tres rondas contra bots ──────────────────────────────────────────
	cupRound() { return C.Cup.Rounds[this.data.cup.round]; },
	startCup() { this.data.cup = { active: true, round: 0, results: [], conceded: 0 }; this.save(); },
	// Resultado de un partido de la Copa. Devuelve { state: 'next' | 'champion' | 'out', ... }
	cupMatchDone(m) {
		const d = this.data, cup = d.cup, rep = { state: 'next', rewards: null, chests: [], cup: null };
		cup.conceded += m.scoreB;
		const won = m.outcome === 'win' || (m.outcome === 'draw' && m.shots > 0 && m.wonShootout);
		cup.results.push({ round: cup.round, score: m.scoreA + '–' + m.scoreB, won });
		const R = C.Cup.Rewards;
		if (won && cup.round < C.Cup.Rounds.length - 1) { cup.round++; this.save(); return rep; }
		cup.active = false;
		let r = R.Participation, kind = null;
		if (won) { rep.state = 'champion'; r = R.Champion; kind = cup.conceded === 0 ? 'morada' : 'oro'; }
		else { rep.state = 'out'; if (cup.round === C.Cup.Rounds.length - 1) { r = R.Finalist; kind = 'plata'; } }
		d.retales += r.retales; d.gems += r.gems; rep.rewards = r;
		if (kind) { d.cups[kind]++; rep.cup = kind; }
		const S = CHESTS.Sources, tier = kind === 'morada' ? S.CupUnbeaten : kind === 'oro' ? S.CupChampion : kind === 'plata' ? S.CupFinalist : null;
		if (tier) { this.addChest(tier); rep.chests.push(tier); }
		if (won) this.unlockAch('campeon_copa', [], []);
		this.save();
		return rep;
	},
	// Retos: se añade uno por día hasta la reserva máxima; no caducan («sin presión diaria»).
	grantDaily(now) {
		const c = this.data.challenges, day = dayIndex(now);
		if (c.lastDay === null) c.lastDay = day - 1;
		let added = 0;
		while (c.lastDay < day && c.reserve.length < CH.ReserveMax) {
			c.lastDay++;
			const id = this.pickChallenge(c.lastDay, String(added));
			if (id) { c.reserve.push({ id, progress: 0 }); added++; }
		}
		c.lastDay = day;
		return added;
	},
	pickChallenge(day, salt) {
		const taken = new Set(this.data.challenges.reserve.map((r) => r.id));
		const pool = CHALLENGES.filter((x) => !taken.has(x.id));
		if (!pool.length) return null;
		return pool[hashStr(this.data.created + ':' + day + ':' + salt) % pool.length].id;
	},
	canReroll() { return this.data.challenges.rerollDay !== dayIndex(); },
	reroll(i) {
		const c = this.data.challenges;
		if (!this.canReroll() || !c.reserve[i]) return false;
		const id = this.pickChallenge(dayIndex(), 'r' + i + c.reserve[i].id);
		if (!id) return false;
		c.reserve[i] = { id, progress: 0 };
		c.rerollDay = dayIndex();
		this.save();
		return true;
	},
	rankedUnlocked() { return this.data.level >= LG.RankedMinLevel && this.data.matches >= LG.RankedMinMatches; },

	// ── Aplicar un partido ───────────────────────────────────────────────────────────────────────────
	// m = resumen del MatchTracker. Devuelve el informe para la pantalla de resultados.
	applyMatch(m) {
		const d = this.data, rep = { xp: [], retales: [], levelUps: [], items: [], ach: [], challenges: [], records: [], ranked: null, inactive: false, gems: 0, chests: [] };
		const won = m.outcome === 'win', lost = m.outcome === 'loss';
		// Regla de participación [P-61]: si el bot jugó por ti más de la mitad del tiempo, el partido no da recompensas.
		if (m.botTime > m.playTime * 0.5) {
			rep.inactive = true;
			d.matches++; d.history.unshift({ at: Date.now(), score: m.scoreA + '–' + m.scoreB, outcome: m.outcome, stadium: m.stadium, role: m.role, goals: m.goals, xp: 0, inactive: true });
			d.history.length = Math.min(d.history.length, 12);
			this.save();
			return rep;
		}
		// XP (Progression.matchRewards): base + técnicas (máx. 30) + victoria + MVP.
		rep.xp.push(['Partido jugado', PRG.XPBase]);
		if (m.techniques) rep.xp.push(['Técnicas', Math.min(m.techniques * PRG.XPPerTechnique, PRG.XPTechniqueCap)]);
		if (won) rep.xp.push(['Victoria', PRG.XPWin]);
		if (m.mvp) rep.xp.push(['MVP', PRG.XPMVP]);
		rep.retales.push(['Partido jugado', RET.PerMatch]);
		if (won) rep.retales.push(['Victoria', RET.WinBonus]);
		if (m.fieldWins) rep.retales.push(['Retos de la cancha × ' + m.fieldWins, m.fieldWins * ARC.FieldChallenges.Reward.retales]);
		// Estadísticas, rachas y récords.
		d.matches++; if (won) { d.wins++; d.streak++; } else { if (lost) d.losses++; else d.draws++; d.streak = 0; }
		d.bestStreak = Math.max(d.bestStreak, d.streak);
		d.noFoulRun = m.fouls === 0 ? d.noFoulRun + 1 : 0;
		const T = d.totals;
		T.goals += m.goals; T.shots += m.shots; T.passes += m.passes; T.tackles += m.tackles; T.saves += m.saves; T.abilities += m.abilities; T.trapogoles += m.trapogoles; if (m.mvp) T.mvps++;
		// [U-09] Jugar una posición desbloquea sus habilidades (Config.Arcade.AbilityUnlock).
		const unlockedBefore = unlockedAbilities(d.positions[m.role] || 0);
		d.positions[m.role] = (d.positions[m.role] || 0) + 1;
		const unlockedNow = unlockedAbilities(d.positions[m.role]);
		if (unlockedNow > unlockedBefore) rep.abilityUnlock = { role: m.role, name: abilitiesOf(m.role)[unlockedNow - 1] };
		if (won) d.stadiumWins[m.stadium] = (d.stadiumWins[m.stadium] || 0) + 1;
		const R = d.records, rec = (key, val, label, better) => { if (val !== null && val !== undefined && (R[key] === null || better(val, R[key]))) { const had = R[key] !== null && R[key] !== 0; R[key] = val; if (had) rep.records.push(label); } };
		rec('goalsMatch', m.goals, 'Más goles en un partido: ' + m.goals, (a, b) => a > b);
		if (won) rec('bigWin', m.diff, 'Mayor goleada: +' + m.diff, (a, b) => a > b);
		if (m.longGoal) rec('longGoal', m.longGoal, 'Gol más lejano: ' + m.longGoal + ' studs', (a, b) => a > b);
		if (m.fastGoal !== null) rec('fastGoal', m.fastGoal, 'Gol más rápido tras un saque: ' + m.fastGoal.toFixed(1) + ' s', (a, b) => a < b);
		if (m.hardShot) rec('hardShot', m.hardShot, 'Tiro más fuerte: ' + m.hardShot + ' studs/s', (a, b) => a > b);
		// Medallas.
		const A = (id, cond) => { if (cond) this.unlockAch(id, rep.ach, rep.items); };
		A('primer_gol', m.goals > 0); A('primera_victoria', won); A('hat_trick', m.goals >= 3); A('canonazo', m.longGoal > 45);
		A('supertiro_gol', m.superGoals > 0); A('paradon', m.saves >= 3); A('placador', m.tackles >= 6); A('asistente', m.passes >= 4);
		A('remontada', won && m.comeback); A('primer_trapogol', m.trapogoles > 0); A('gol_de_oro', m.goldenGoal); A('mutante', m.mutantGoals > 0);
		A('racha_3', d.streak >= 3); A('comodin', ARC.Positions.Order.every((r) => d.positions[r])); A('trotamundos', C.Stadiums.Order.every((s) => d.stadiumWins[s]));
		A('aguja', won && m.rivalLevel === 'Aguja'); A('partidos_10', d.matches >= 10);
		A('retador', m.fieldWins >= 3); A('tiro_perfecto', m.perfectGoals > 0); A('de_primera', m.firstTimeGoals > 0); A('muro_que_despeja', m.clearances >= 4);
		// Retos diarios: progreso acumulado entre partidos.
		const counters = { goals: m.goals, passes: m.passes, tackles: m.tackles, abilities: m.abilities, win: won ? 1 : 0, savesAncla: m.role === 'Ancla' ? m.saves : 0, strongShots: m.strongShots, golNieve: m.stadium === 'Nieve' ? m.goals : 0, partidoMuelle: m.role === 'Muelle' ? 1 : 0, farGoals: m.farGoals, fieldWins: m.fieldWins || 0, curveGoals: m.curveGoals || 0, clearances: m.clearances || 0 };
		const keep = [];
		for (const r of d.challenges.reserve) {
			const def = CH_BY[r.id];
			if (!def) continue;
			const before = r.progress;
			r.progress = Math.min(def.goal, r.progress + (counters[def.stat] || 0));
			if (r.progress >= def.goal) { rep.challenges.push({ id: r.id, text: def.text, done: true }); rep.xp.push(['Reto: ' + def.text, CH.XP]); rep.retales.push(['Reto completado', CH.Retales]); }
			else { if (r.progress > before) rep.challenges.push({ id: r.id, text: def.text, progress: r.progress, goal: def.goal }); keep.push(r); }
		}
		d.challenges.reserve = keep;
		// Ranked: +20 / −16 / 0 PL; nunca bajas de la división que ya alcanzaste (protección simplificada).
		if (m.ranked) {
			const rk = d.ranked, before = rk.points;
			rk.matches++;
			rk.points = Math.max(rk.floor, rk.points + (won ? LG.WinPL : lost ? LG.LossPL : LG.DrawPL));
			const per = LG.PointsPerSubdivision * SUBS.length;
			rk.floor = Math.max(rk.floor, Math.floor(rk.points / per) * per);
			rep.ranked = { before, after: rk.points, delta: rk.points - before, up: rankOf(rk.points).idx > rankOf(before).idx };
		}
		// Sumar XP y Retales; subir de nivel desbloquea artículos del catálogo.
		const xpSum = rep.xp.reduce((s, x) => s + x[1], 0);
		rep.levelBefore = d.level; rep.xpBefore = d.xp;
		rep.levelUps = this.addXP(xpSum);
		for (const lv of rep.levelUps) { d.gems += C.Gems.PerLevel; rep.gems += C.Gems.PerLevel; const tier = chestForLevel(lv); this.addChest(tier); rep.chests.push(tier); }
		if (rep.ranked && rep.ranked.up) { this.addChest(CHESTS.Sources.RankedPromotion); rep.chests.push(CHESTS.Sources.RankedPromotion); }
		d.retales += rep.retales.reduce((s, x) => s + x[1], 0);
		this.checkEarned(rep.items);
		this.checkCollection(rep.ach);
		for (const id of rep.ach) { rep.gems += medalGems(ACH_BY[id].retales || 0); rep.chests.push(CHESTS.Sources.Medal); } // las medallas ya los pusieron en el perfil
		rep.xpSum = xpSum; rep.retSum = rep.retales.reduce((s, x) => s + x[1], 0) + rep.ach.reduce((s, id) => s + (ACH_BY[id].retales || 0), 0);
		d.history.unshift({ at: Date.now(), score: m.scoreA + '–' + m.scoreB, outcome: m.outcome, stadium: m.stadium, role: m.role, goals: m.goals, xp: xpSum, ranked: !!m.ranked });
		d.history.length = Math.min(d.history.length, 12);
		this.save();
		return rep;
	},
};

// ── Registro del partido del jugador (escucha los eventos de la simulación) ─────────────────────────────
class MatchTracker {
	constructor(sim, opts) {
		this.sim = sim; this.opts = opts;
		this.shots = 0; this.strongShots = 0; this.hardShot = 0; this.lastShot = null; this.goals = 0; this.longGoal = 0; this.farGoals = 0;
		this.superGoals = 0; this.mutantGoals = 0; this.goldenGoal = false; this.trapogoles = 0; this.fastGoal = null; this.kickT = 0;
		this.moments = []; this.playTime = 0;
		this.fieldWins = 0; this.clearances = 0; this.perfectGoals = 0; this.firstTimeGoals = 0; this.curveGoals = 0; // [U-07]
		sim.on((k, d) => this.on(k, d));
	}
	on(k, d) {
		const sim = this.sim, me = sim.human;
		if (!me) return;
		if (k === 'go') this.kickT = sim.t;
		if (k === 'shot' && d.p === me) {
			this.shots++; if (d.f >= 0.8) this.strongShots++;
			this.hardShot = Math.max(this.hardShot, Math.round(d.speed));
			this.lastShot = { t: sim.t, x: d.x, z: d.z, supershot: d.supershot, f: d.f, quality: d.quality, firstTime: d.firstTime, volley: d.volley, curve: d.curve };
		}
		if (k === 'fieldChallengeEnd' && d.done && d.team === me.team) this.fieldWins++;
		if (k === 'clearance' && d.p === me) this.clearances++;
		if (k === 'goal' && d.scorer === me && !d.own) {
			this.goals++;
			const shot = this.lastShot && sim.t - this.lastShot.t < 4 ? this.lastShot : null;
			const dist = shot ? Math.round(Math.abs(-me.side * HL - shot.x)) : 0;
			this.longGoal = Math.max(this.longGoal, dist);
			if (dist > 35) this.farGoals++;
			if (shot && shot.supershot) this.superGoals++;
			if (shot && shot.quality === 'perfecto') this.perfectGoals++;
			if (shot && shot.firstTime) this.firstTimeGoals++;
			if (shot && shot.curve) this.curveGoals++;
			if (sim.mutator) this.mutantGoals++;
			if (d.trapogol) this.trapogoles++;
			if (sim.golden) this.goldenGoal = true;
			const since = sim.t - this.kickT;
			if (this.fastGoal === null || since < this.fastGoal) this.fastGoal = since;
			const m = momentOf({ dist, shot, goals: this.goals, golden: sim.golden, mutated: !!sim.mutator, trapogol: d.trapogol, since });
			this.moments.push(m);
			if (this.onMoment) this.onMoment(m);
		}
	}
	tick(dt) { if (this.sim.playing) this.playTime += dt; }
	// En la Copa un empate tras el gol de oro se decide por tiros a puerta (y, si siguen empatados, a cara o cruz).
	shootoutWon() {
		const sim = this.sim, me = sim.human;
		if (!me || sim.results.outcome !== 'draw') return false;
		const sum = (team) => sim.players.filter((p) => p.team === team).reduce((a, p) => a + p.stats.shots, 0), a = sum(me.team), b = sum(me.team === 'A' ? 'B' : 'A');
		return a !== b ? a > b : sim.rng() < 0.5;
	}
	summary() {
		const sim = this.sim, me = sim.human, r = sim.results, s = me.stats;
		return {
			outcome: r.outcome, scoreA: r.scoreA, scoreB: r.scoreB, diff: Math.abs(r.scoreA - r.scoreB), mvp: r.mvp === me, comeback: r.comeback,
			role: me.role, stadium: sim.opts.stadium, rivalLevel: sim.opts.level, ranked: !!this.opts.ranked,
			goals: this.goals, shots: s.shots, passes: s.passes, tackles: s.tackles, saves: s.saves, abilities: s.abilities, fouls: s.fouls,
			trapogoles: this.trapogoles, techniques: s.techniques || 0, strongShots: this.strongShots, hardShot: this.hardShot, longGoal: this.longGoal, farGoals: this.farGoals,
			superGoals: this.superGoals, mutantGoals: this.mutantGoals, goldenGoal: this.goldenGoal, fastGoal: this.fastGoal,
			botTime: s.botTime || 0, playTime: Math.max(1, this.playTime), moments: this.moments, cup: !!this.opts.cup, wonShootout: this.shootoutWon(),
			fieldWins: this.fieldWins, clearances: this.clearances, perfectGoals: this.perfectGoals, firstTimeGoals: this.firstTimeGoals, curveGoals: this.curveGoals,
		};
	}
}
// Jugada con nombre para el momento del gol (texto grande sobre la pantalla).
function momentOf(g) {
	if (g.golden) return { title: '✨ ¡GOL DE ORO!', sub: 'Se acabó el partido', tier: 3 };
	if (g.trapogol) return { title: '🌀 ¡TRAPOGOL!', sub: 'Catapulta y gol', tier: 3 };
	if (g.goals === 3) return { title: '🎩 ¡HAT-TRICK!', sub: 'Tres goles tuyos', tier: 3 };
	if (g.shot && g.shot.supershot) return { title: '🔥 ¡SUPERTIRO!', sub: g.dist + ' studs', tier: 2 };
	if (g.shot && g.shot.quality === 'perfecto') return { title: '✨ ¡TIRO PERFECTO!', sub: 'Al palo lejano', tier: 2 };
	if (g.shot && g.shot.volley) return { title: '🦵 ¡VOLEA!', sub: 'Sin dejarla caer', tier: 2 };
	if (g.shot && g.shot.firstTime) return { title: '👟 ¡DE PRIMERA!', sub: 'Nada más recibir', tier: 2 };
	if (g.shot && g.shot.curve) return { title: '↪️ ¡CON EFECTO!', sub: 'Curvado a la red', tier: 1 };
	if (g.dist > 45) return { title: '💣 ¡CAÑONAZO!', sub: 'Desde ' + g.dist + ' studs', tier: 2 };
	if (g.since < 6) return { title: '⚡ ¡RELÁMPAGO!', sub: 'A los ' + g.since.toFixed(1) + ' s del saque', tier: 2 };
	if (g.mutated) return { title: '🧪 ¡GOL LOCO!', sub: 'Con el balón cambiado', tier: 2 };
	if (g.goals === 2) return { title: '✌️ ¡DOBLETE!', sub: 'Dos goles tuyos', tier: 1 };
	if (g.shot && g.shot.f > 0.85) return { title: '💥 ¡GOLAZO!', sub: 'Tiro cargado al ' + Math.round(g.shot.f * 100) + ' %', tier: 1 };
	return { title: '⚽ ¡GOL!', sub: g.dist ? 'Desde ' + g.dist + ' studs' : '', tier: 0 };
}

// ── Guía de la primera partida (onboarding) ─────────────────────────────────────────────────────────────
// Cinco pasos que se completan haciéndolos de verdad; recompensa: el Silbato Colgante (T-12 del Vol. III).
const COACH_STEPS = [
	{ id: 'mover', text: 'Muévete con <kbd>W A S D</kbd> o el joystick', touch: 'Muévete con el joystick' },
	{ id: 'agarrar', text: 'Acércate al balón: se agarra solo', touch: 'Acércate al balón: se agarra solo' },
	{ id: 'disparar', text: 'Mantén <kbd>Espacio</kbd> y suelta para disparar: más tiempo = más fuerte', touch: 'Mantén 🦶 Disparar y suelta: más tiempo = más fuerte' },
	{ id: 'pasar', text: 'Pulsa <kbd>E</kbd> para pasar (sin balón: «¡Pásamela!»)', touch: 'Toca 🤝 Pasar (sin balón: «¡Pásamela!»)' },
	{ id: 'habilidad', text: 'Pulsa <kbd>Q</kbd> para tu habilidad especial', touch: 'Toca la habilidad especial (botón morado)' },
];
