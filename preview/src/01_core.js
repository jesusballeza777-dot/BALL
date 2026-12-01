// ═══════════════════════════════════════════════════════════════════════════
// TRAPOBALL · vista previa en el navegador
// Datos: Config REAL del juego (v3.0.0), exportada por scripts/export_preview.luau.
// El motor de aquí es una simulación simplificada de las reglas del Vol. II; la física
// definitiva es la de Roblox. Todo valor de diseño sale de DATA.config.
// ═══════════════════════════════════════════════════════════════════════════
const DATA = window.TB_DATA;
const C = DATA.config;
const STR = DATA.strings;
const F = C.Field;
// Medio largo y medio ancho del campo. En el juego son los de Config (56 × 32); la vista previa permite campos más
// grandes (setFieldScale) sin tocar el Config: las porterías, las áreas, el círculo central y los Blanditos no cambian.
let HL = F.Length / 2; // 56
let HW = F.Width / 2; // 32
let KX = 1, KZ = 1; // factor lineal del campo respecto al reglamentario
const ARC = C.Arcade; // [U-06] modo arcade
const BF = ARC.BallFeel; // [U-09] balón vivo
// [U-09] Rendimiento: modo ligero automático en móviles y equipos con pocos núcleos.
const LOW_END = typeof window !== 'undefined' && ('ontouchstart' in window || (typeof navigator !== 'undefined' && (navigator.hardwareConcurrency || 8) <= 4));
// [U-09] Solo existe el campo grande: el mapa base se juega siempre a escala Config.Field.PlayScale (224 × 128).
function setFieldScale(k) { KX = KZ = k; HL = (F.Length / 2) * k; HW = (F.Width / 2) * k; }
// [U-16] Bandas de goma (port de ArcadeRules.ceilingBounce / bandBounce / crossbarBounce).
const RUB = C.Arcade.BallFeel.Rubber;
function ceilingBounce(x, vx, vy, vz, halfLength) {
	let nvx = vx * RUB.ceilingFriction; const nvz = vz * RUB.ceilingFriction, nvy = -Math.abs(vy) * RUB.ceilingRestitution;
	if (x * vx > 0 && Math.abs(x) > halfLength * (1 - RUB.endZone)) nvx = -vx * RUB.backRestitution;
	return { vx: nvx, vy: nvy, vz: nvz };
}
function bandBounce(vx, vy, vz, side) {
	return { vx: vx * side > 0 ? -vx * RUB.bandRestitution : vx, vy: Math.max(vy, -2) + RUB.bandLift, vz: vz * 0.9 };
}
function crossbarBounce(bx, by, vx, vy, barX, barY, ballR, barR) {
	const dx = bx - barX, dy = by - barY, d = Math.sqrt(dx * dx + dy * dy), min = ballR + barR;
	if (d >= min || d < 1e-6) return { x: bx, y: by, vx, vy, hit: false };
	const nx = dx / d, ny = dy / d, vn = vx * nx + vy * ny;
	if (vn < 0) { vx -= (1 + RUB.crossbarRestitution) * vn * nx; vy -= (1 + RUB.crossbarRestitution) * vn * ny; }
	return { x: barX + nx * min, y: barY + ny * min, vx, vy, hit: true };
}
const GW = F.GoalWidth / 2; // 20 (porterías 40 × 21: un tercio más pequeñas que 60 × 31,5, U-09)
// [U-06] Boca de cada portería: centro z y medio ancho. Normalmente centrada y completa; el evento «Portería móvil»
// la estrecha y la desliza. sx = signo de x de la portería (−1 = la de Tomate, +1 = la de Cielo).
const MOUTH = { '-1': { z: 0, hw: GW, h: F.GoalHeight }, '1': { z: 0, hw: GW, h: F.GoalHeight } }; // [U-07] el alto también cambia
const mouthOf = (sx) => MOUTH[sx < 0 ? '-1' : '1'];
const inMouth = (sx, z, pad = 0) => { const m = mouthOf(sx); return Math.abs(z - m.z) <= m.hw + pad; };

// ── Estadios como datos (Vol. III DOC 03 §3.23): coordenadas del mapa 0–112 × 0–64 → espacio local ───
// En los campos grandes de la vista previa las posiciones se reparten en proporción; los radios no cambian.
const Stadium = {
	toLocal(at) { return { x: (at[0] - F.Length / 2) * KX, z: (at[1] - F.Width / 2) * KZ }; },
	structures(name) {
		const st = C.Stadiums[name];
		const list = st && Array.isArray(st.structures) ? st.structures : [];
		return list.map((s) => Object.assign({ kind: s.kind, radius: s.radius }, Stadium.toLocal(s.at)));
	},
	cannons(name) {
		const out = [];
		const st = C.Stadiums[name];
		for (const e of (st && st.elements) || []) {
			if (e.kind !== 'Canon') continue;
			for (const c of e.cannons) {
				const o = Stadium.toLocal(c.origin), t = Stadium.toLocal(c.target);
				const dx = t.x - o.x, dz = t.z - o.z, len = hyp(dx, dz);
				out.push({ id: c.id, origin: o, target: t, dir: { x: dx / len, z: dz / len }, length: len, width: e.jetWidth, landingRadius: e.landingRadius, flightTime: e.flightTime });
			}
		}
		return out;
	},
	jetAt(name, x, z) {
		for (const c of Stadium.cannons(name)) {
			const px = x - c.origin.x, pz = z - c.origin.z;
			const along = px * c.dir.x + pz * c.dir.z, across = Math.abs(-px * c.dir.z + pz * c.dir.x);
			if (along >= -1 && along <= c.length - c.landingRadius && across <= c.width / 2) return c;
		}
		return null;
	},
	// Trayectoria fija: siempre el mismo tiempo de vuelo hasta la diana del cañón.
	cannonVelocity(c, from) {
		const T = c.flightTime;
		return { vx: (c.target.x - from.x) / T, vy: GRAV * T / 2, vz: (c.target.z - from.z) / T };
	},
};
let BR = C.Ball.Diameter / 2; // 4 (el balón cambia de tamaño en el modo arcade)
const GRAV = C.Physics.Gravity;
const RAD = Math.PI / 180;
const TWO_PI = Math.PI * 2;
const BRAND = C.UI.Brand;

const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const hyp = (x, z) => Math.sqrt(x * x + z * z);
const angDiff = (a, b) => {
	let d = (b - a) % TWO_PI;
	if (d > Math.PI) d -= TWO_PI;
	if (d < -Math.PI) d += TWO_PI;
	return d;
};
function mkRng(seed) {
	let a = seed >>> 0;
	return () => {
		a = (a + 0x6d2b79f5) | 0;
		let t = Math.imul(a ^ (a >>> 15), 1 | a);
		t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}
function T(key, params) {
	let s = STR[key];
	if (s === undefined) s = key;
	if (params) s = s.replace(/\{(\w+)\}/g, (_, k) => (params[k] !== undefined ? params[k] : '{' + k + '}'));
	return s;
}
const fmtTime = (s) => {
	s = Math.max(0, Math.floor(s));
	return Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0');
};

// ── Vectores 2D en el plano del campo (x = largo, z = ancho) ───────────────
const V = {
	sub: (a, b) => ({ x: a.x - b.x, z: a.z - b.z }),
	add: (a, b) => ({ x: a.x + b.x, z: a.z + b.z }),
	mul: (a, k) => ({ x: a.x * k, z: a.z * k }),
	len: (a) => hyp(a.x, a.z),
	dist: (a, b) => hyp(a.x - b.x, a.z - b.z),
	dot: (a, b) => a.x * b.x + a.z * b.z,
	unit: (a) => {
		const l = hyp(a.x, a.z);
		return l < 1e-6 ? { x: 0, z: 0 } : { x: a.x / l, z: a.z / l };
	},
};

// ── Director de comentaristas (port de Logic/CommentaryDirector.luau) ─────
const FAMILY = {
	Trapogol: 'Trapogol', Gol: 'Gol', GolDeOro: 'Gol', Club: 'Gol', Propia: 'Propia',
	Catapulta: 'Catapulta', CatapultaFallida: 'Catapulta', Latigo: 'Catapulta', Muralla: 'Catapulta',
	MurallaRota: 'Catapulta', Cadena: 'Catapulta', Rescate: 'Catapulta', PlacajeDoble: 'Catapulta',
	Remontada: 'Catapulta', Falta: 'Falta', Expulsion: 'Falta', Caida: 'Caida', PlacajeFallido: 'Caida',
	Relleno: 'Relleno', Inicio: 'Momento', RectaFinal: 'Momento', Tiros: 'Momento', Torneo: 'Momento',
	FinalVictoria: 'Momento', FinalEmpate: 'Momento', FinalAjustado: 'Momento',
};
const heardMatches = []; // ids oídos en los últimos partidos (no se repiten mientras haya alternativas)
class Director {
	constructor(rng) {
		this.cfg = C.Commentary;
		this.rng = rng;
		this.used = new Set();
		this.usedList = [];
		this.count = 0;
		this.lastSpoken = -1e9;
		this.current = null;
		this.pending = null;
		this.donUntil = -1e9;
		this.blocked = new Set(heardMatches.flat());
	}
	priority(cat) {
		const fam = FAMILY[cat] || cat;
		if (fam === 'Momento') return 4;
		return this.cfg.Priority[fam] || 0;
	}
	pick(cat, vars) {
		const pool = DATA.commentary[cat];
		if (!pool || !pool.length) return null;
		const usable = pool.filter((l) => !this.used.has(l.id) && (Array.isArray(l.needs) ? l.needs : Object.keys(l.needs || {})).every((k) => vars && vars[k]));
		if (!usable.length) return null;
		const fresh = usable.filter((l) => !this.blocked.has(l.id));
		const from = fresh.length ? fresh : usable;
		return from[Math.floor(this.rng() * from.length)];
	}
	offer(cat, now, opts) {
		const cfg = this.cfg;
		if (this.count >= cfg.MaxPerMatch) return null;
		if (now < this.donUntil) return null;
		const fam = FAMILY[cat] || cat;
		const prio = this.priority(cat);
		if (fam === 'Relleno' && now - this.lastSpoken < cfg.FillerAfter) return null;
		const exempt = cfg.CooldownExempt[fam] === true;
		const cooled = now - this.lastSpoken >= cfg.Cooldown;
		const canInterrupt = this.current && prio > this.current.prio && now - this.current.start >= cfg.InterruptAfter;
		const busy = this.current && this.current.endsAt && now < this.current.endsAt;
		if ((exempt && (!busy || canInterrupt)) || (cooled && (!busy || canInterrupt))) return this._speak(cat, now, opts);
		if (!this.pending || prio > this.priority(this.pending.cat)) this.pending = { cat, t: now, opts };
		return null;
	}
	update(now) {
		const cfg = this.cfg;
		if (this.current && this.current.endsAt && now >= this.current.endsAt) this.current = null;
		if (!this.pending) return null;
		if (now - this.pending.t > cfg.PendingTTL) { this.pending = null; return null; }
		if (now < this.donUntil || this.count >= cfg.MaxPerMatch) return null;
		if (now - this.lastSpoken >= cfg.Cooldown && !this.current) {
			const p = this.pending;
			this.pending = null;
			return this._speak(p.cat, now, p.opts);
		}
		return null;
	}
	_speak(cat, now, opts) {
		const line = this.pick(cat, opts && opts.vars);
		if (!line) return null;
		this.used.add(line.id);
		this.usedList.push(line.id);
		this.count++;
		this.lastSpoken = now;
		this.current = { cat, start: now, prio: this.priority(cat), endsAt: now + ((opts && opts.duration) || 2.5) };
		return { line, vars: (opts && opts.vars) || {} };
	}
	finish() {
		heardMatches.push(this.usedList);
		while (heardMatches.length > this.cfg.NoRepeatMatches) heardMatches.shift();
	}
}

// ── Audio sintetizado (sin recursos externos; arranca tras la primera pulsación) ─
const Sound = {
	ctx: null,
	on: true,
	vol: { master: 0.8, music: 0.5, sfx: 0.9, voices: 0.7 },
	// Canales (Config.Audio.Buses): general → música, efectos y voces, cada uno con su volumen.
	init() {
		if (this.ctx) { if (this.ctx.state === 'suspended') this.ctx.resume(); return; }
		try {
			const AC = window.AudioContext || window.webkitAudioContext;
			if (AC) this.ctx = new AC();
		} catch (e) { this.ctx = null; }
		if (!this.ctx) return;
		const g = () => this.ctx.createGain();
		this.master = g(); this.master.connect(this.ctx.destination);
		this.buses = { sfx: g(), music: g(), voice: g() };
		for (const k in this.buses) this.buses[k].connect(this.master);
		this.applyVolumes();
		if (this.onReady) this.onReady();
	},
	setVolumes(v) { Object.assign(this.vol, v); this.applyVolumes(); },
	applyVolumes() {
		if (!this.ctx) return;
		const t = this.ctx.currentTime;
		this.master.gain.setTargetAtTime(this.on ? this.vol.master : 0, t, 0.05);
		this.buses.sfx.gain.setTargetAtTime(this.vol.sfx, t, 0.05);
		this.buses.music.gain.setTargetAtTime(this.vol.music, t, 0.05);
		this.buses.voice.gain.setTargetAtTime(this.vol.voices, t, 0.05);
	},
	out(bus) { return (this.buses && this.buses[bus || 'sfx']) || this.ctx.destination; },
	tone(freq, dur, type = 'sine', vol = 0.12, slide = 0, delay = 0, bus) {
		if (!this.on || !this.ctx) return;
		try {
			const t0 = this.ctx.currentTime + delay;
			const o = this.ctx.createOscillator();
			const g = this.ctx.createGain();
			o.type = type;
			o.frequency.setValueAtTime(freq, t0);
			if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(30, freq + slide), t0 + dur);
			g.gain.setValueAtTime(vol, t0);
			g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
			o.connect(g).connect(this.out(bus));
			o.start(t0);
			o.stop(t0 + dur + 0.02);
		} catch (e) { /* sin audio */ }
	},
	noise(dur, vol = 0.08, delay = 0, bus) {
		if (!this.on || !this.ctx) return;
		try {
			const n = Math.floor(this.ctx.sampleRate * dur);
			const buf = this.ctx.createBuffer(1, n, this.ctx.sampleRate);
			const d = buf.getChannelData(0);
			for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / n);
			const s = this.ctx.createBufferSource();
			const g = this.ctx.createGain();
			g.gain.value = vol;
			s.buffer = buf;
			s.connect(g).connect(this.out(bus));
			s.start(this.ctx.currentTime + delay);
		} catch (e) { /* sin audio */ }
	},
	whistle() { this.tone(1900, 0.18, 'sine', 0.1); this.tone(2100, 0.25, 'sine', 0.1, 0, 0.2); },
	longWhistle() { this.tone(1800, 0.7, 'sine', 0.1, 150); },
	goal() { [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.25, 'triangle', 0.12, 0, i * 0.12)); this.noise(1.2, 0.06); },
	trapogol() { [392, 523, 659, 784, 1046, 1318].forEach((f, i) => this.tone(f, 0.22, 'square', 0.07, 0, i * 0.09)); this.noise(1.6, 0.08); },
	boing() { this.tone(180, 0.35, 'sine', 0.16, 420); },
	thud() { this.tone(110, 0.16, 'sine', 0.18, -60); this.noise(0.08, 0.05); },
	grab() { this.tone(640, 0.05, 'triangle', 0.06); },
	throw() { this.tone(300, 0.18, 'sawtooth', 0.04, 500); },
	click() { this.tone(820, 0.05, 'triangle', 0.07); },
	tick() { this.tone(1000, 0.06, 'square', 0.04); },
	bounce() { this.tone(150, 0.1, 'sine', 0.1, -50); },
	// Recompensas y momentos: subida de nivel, desbloqueo, medalla, reto, peligro y fin de partido.
	levelUp() { [523, 659, 784, 1046, 1318].forEach((f, i) => this.tone(f, 0.3, 'triangle', 0.1, 0, i * 0.08)); this.tone(1568, 0.6, 'sine', 0.06, 0, 0.45); },
	unlock() { [784, 988, 1175, 1568].forEach((f, i) => this.tone(f, 0.18, 'square', 0.05, 0, i * 0.06)); },
	coin() { this.tone(988, 0.08, 'square', 0.05); this.tone(1319, 0.18, 'square', 0.05, 0, 0.07); },
	horn() { this.tone(196, 0.32, 'square', 0.05); this.tone(247, 0.42, 'square', 0.05, 0, 0.3); }, // [U-17] bocina de la ola (§3.23)
	danger() { this.tone(220, 0.22, 'sawtooth', 0.05, -40); this.tone(208, 0.22, 'sawtooth', 0.05, -40, 0.25); },
	victory() { [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.35, 'triangle', 0.11, 0, i * 0.15)); [1046, 1318, 1568].forEach((f) => this.tone(f, 0.9, 'sine', 0.05, 0, 0.62)); },
	defeat() { [392, 370, 349, 262].forEach((f, i) => this.tone(f, 0.4, 'triangle', 0.09, 0, i * 0.22)); },
	swoosh() { this.tone(500, 0.18, 'sine', 0.05, 900); this.noise(0.15, 0.03); },
	// [U-09] Balón vivo y campo con vida.
	kick(f) { this.tone(90 + f * 40, 0.12, 'sine', 0.2 + f * 0.08, -40); this.noise(0.06 + f * 0.05, 0.06 + f * 0.05); },
	wall(f) { this.tone(70, 0.14, 'sine', 0.08 + f * 0.12, -20); this.noise(0.05, 0.03 + f * 0.04); },
	thunder() { this.noise(0.7, 0.13); this.tone(60, 0.5, 'sawtooth', 0.05, -25); },
	quake() { this.tone(45, 0.8, 'sawtooth', 0.08, -10); this.noise(0.9, 0.07); },
	cannon() { this.tone(80, 0.25, 'square', 0.1, -40); this.noise(0.3, 0.1); this.tone(400, 0.4, 'sine', 0.04, 600, 0.05); },
	bumper() { this.tone(660, 0.08, 'square', 0.05); this.tone(990, 0.1, 'square', 0.04, 0, 0.05); },
};
