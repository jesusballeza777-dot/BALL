// ═══════════════════════════════════════════════════════════════════════════
// Animación del Blandito (Vol. III DOC 02 §2.21–2.25 y DOC 03 §3.18)
// Rig articulado (cadera, cintura, cuello, hombros, codos, caderas, rodillas, tobillos) y la biblia de animación
// A-01…A-40 con sus duraciones, mezclas de entrada/salida y capas (Config.Animation, exportada del juego).
// Principios: anticipación, rebote al terminar (las extremidades son blandas), peso en el lastre (la cadera baja
// al pisar) y la cabeza un poco por detrás del cuerpo. Las caras cambian solas según el §3.18.
// ═══════════════════════════════════════════════════════════════════════════
const ANIM = C.Animation;
const ease = (x) => { x = clamp(x, 0, 1); return x * x * (3 - 2 * x); };
const backOut = (x) => { x = clamp(x, 0, 1) - 1; const s = 1.70158; return x * x * ((s + 1) * x + s) + 1; };
const JOINTS = ['hips', 'waist', 'neck', 'shL', 'shR', 'elL', 'elR', 'hipL', 'hipR', 'knL', 'knR', 'anL', 'anR'];
// Cada pose: { joint: [rx, ry, rz] } en radianes, más `y` (altura de la cadera respecto a la normal).
const P = (o) => o;

// ── Clips (t = tiempo local, d = duración) ──────────────────────────────────
function stride(ph, leg, arm, lean, bob, knee) {
	const s = Math.sin(ph * TWO_PI), c = Math.cos(ph * TWO_PI);
	return P({
		hipL: [s * leg, 0, 0], hipR: [-s * leg, 0, 0],
		knL: [Math.max(0, -s) * leg * knee, 0, 0], knR: [Math.max(0, s) * leg * knee, 0, 0],
		anL: [-Math.max(0, s) * 0.3, 0, 0], anR: [-Math.max(0, -s) * 0.3, 0, 0],
		shL: [-s * arm, 0, 0.16 + arm * 0.15], shR: [s * arm, 0, -0.16 - arm * 0.15],
		elL: [-(0.25 + arm * 0.5), 0, 0], elR: [-(0.25 + arm * 0.5), 0, 0],
		waist: [lean, s * 0.14 * (arm + 0.2), 0],
		neck: [-lean * 0.55 + Math.abs(c) * 0.04, -s * 0.09, 0],
		hips: [0, 0, s * 0.05],
		y: Math.abs(c) * bob - bob * 0.5,
	});
}
const CLIPS = {
	'A-01': (t, d) => { const b = Math.sin(t / d * TWO_PI), w = Math.sin(t / d * Math.PI); return P({ waist: [0.03 + b * 0.025, w * 0.05, 0], neck: [-0.02 - b * 0.02, -w * 0.08, b * 0.03], shL: [b * 0.04, 0, 0.14 + b * 0.03], shR: [b * 0.04, 0, -0.14 - b * 0.03], elL: [-0.15, 0, 0], elR: [-0.15, 0, 0], y: b * 0.04 }); },
	'A-02': (t, d) => stride(t / d, 0.45, 0.35, 0.06, 0.16, 1.0),
	'A-03': (t, d) => stride(t / d, 0.75, 0.75, 0.16, 0.3, 1.2),
	'A-04': (t, d) => { const p = stride(t / d, 0.95, 1.05, 0.32, 0.38, 1.35); p.elL = [-1.0, 0, 0]; p.elR = [-1.0, 0, 0]; return p; },
	'A-05': (t, d) => { const k = 1 - ease(t / d); return P({ shL: [Math.sin(t * 16) * 1.5 * k, 0, 0.9 * k + 0.15], shR: [Math.cos(t * 16) * 1.5 * k, 0, -0.9 * k - 0.15], waist: [Math.sin(t * 10) * 0.28 * k, 0, Math.cos(t * 8) * 0.32 * k], neck: [0, Math.sin(t * 12) * 0.4 * k, Math.sin(t * 7) * 0.15 * k], hipL: [Math.sin(t * 9) * 0.3 * k, 0, 0.15 * k], hipR: [-Math.sin(t * 9) * 0.3 * k, 0, -0.15 * k], hips: [0, 0, Math.sin(t * 10) * 0.12 * k], y: -0.2 * k }); },
	'A-07': (t, d) => { const p = t / d, up = ease((p - 0.35) / 0.5), sit = ease(p / 0.35); return P({ waist: [0.9 * sit * (1 - up), 0, 0], hipL: [1.5 * (1 - up), 0, 0], hipR: [1.5 * (1 - up), 0, 0], knL: [1.7 * sit * (1 - up), 0, 0], knR: [1.7 * sit * (1 - up), 0, 0], shL: [-0.7 * (1 - up), 0, 0.5], shR: [-0.7 * (1 - up), 0, -0.5], y: -1.6 * (1 - up) }); },
	'A-08': (t, d) => { const p = t / d, press = ease(p / 0.4), tuck = ease((p - 0.35) / 0.35), up = ease((p - 0.65) / 0.3); return P({ waist: [0.6 * tuck * (1 - up), 0, 0], shL: [1.5 * (1 - up), 0, 0.2], shR: [1.5 * (1 - up), 0, -0.2], elL: [-1.2 * (1 - press), 0, 0], elR: [-1.2 * (1 - press), 0, 0], hipL: [1.7 * tuck * (1 - up), 0, 0], hipR: [1.7 * tuck * (1 - up), 0, 0], knL: [1.9 * tuck * (1 - up), 0, 0], knR: [1.9 * tuck * (1 - up), 0, 0], y: -1.6 * (1 - up) }); },
	'A-09': (t, d) => { const p = t / d, up = backOut(p / 0.85); return P({ shL: [2.1 * (1 - p), 0, 0.3], waist: [0.5 * (1 - up), 0, 0], knL: [0.8 * (1 - up), 0, 0], knR: [0.8 * (1 - up), 0, 0], y: -1.2 * (1 - up) + Math.sin(clamp(p, 0, 1) * Math.PI) * 0.3 }); },
	'A-10': (t, d) => { const k = 1 - t / d; return P({ waist: [0, Math.sin(t * 48) * 0.18 * k, Math.sin(t * 40) * 0.08 * k], neck: [0, -Math.sin(t * 48) * 0.25 * k, 0], shL: [0, 0, Math.sin(t * 44) * 0.2 * k], shR: [0, 0, -Math.sin(t * 44) * 0.2 * k] }); },
	'A-11': (t, d) => { const p = backOut(t / d); return P({ shR: [1.55 * p, 0, -0.1], elR: [-0.05, 0, 0], waist: [0.08 * p, -0.15 * p, 0] }); },
	'A-12': (t, d) => { const s = Math.sin(t / d * TWO_PI); return P({ shR: [0.6, 0, -0.95], elR: [-1.4, 0, 0], shL: [s * 0.5, 0, 0.35], waist: [0.05, 0, 0.12 + s * 0.03] }); },
	'A-13': (t, d) => { const s = Math.sin(t / d * TWO_PI); return P({ shL: [1.4, 0, -0.38], shR: [1.4, 0, 0.38], elL: [-0.8 - s * 0.05, 0, 0], elR: [-0.8 + s * 0.05, 0, 0], waist: [0.22, 0, s * 0.04], neck: [-0.25, 0, 0] }); },
	'A-14': (t, d) => { const s = Math.sin(t / d * TWO_PI); return P({ waist: [0.1, s * 0.35, s * 0.1], shL: [0.7 + s * 0.4, 0, 0.5], shR: [0.7 - s * 0.4, 0, -0.5], neck: [-0.1, -s * 0.3, 0], hips: [0, 0, s * 0.06], y: -0.25 }); },
	'A-15': (t, d) => { const s = Math.sin(t / d * TWO_PI); return P({ shL: [3.0, 0, 0.12], shR: [3.0, 0, -0.12], hipL: [s * 0.4, 0, 0], hipR: [Math.sin(t / d * TWO_PI + 0.5) * 0.4, 0, 0], knL: [0.35, 0, 0], knR: [0.35, 0, 0] }); },
	'A-17': (t, d) => { const p = t / d, wind = ease(p / 0.45), fl = backOut((p - 0.45) / 0.55), arm = -0.52 * wind * (1 - fl) + 1.9 * fl; return P({ shL: [arm, 0, 0.2], shR: [arm, 0, -0.2], elL: [-0.6 * (1 - fl), 0, 0], elR: [-0.6 * (1 - fl), 0, 0], waist: [-0.15 * wind * (1 - fl) + 0.25 * fl, 0, 0] }); },
	'A-18': (t) => { const tr = Math.sin(t * 42) * 0.06; return P({ shL: [2.85 + tr, 0, 0.18], shR: [2.85 - tr, 0, -0.18], knL: [0.6, 0, 0], knR: [0.6, 0, 0], hipL: [-0.35, 0, 0.15], hipR: [-0.35, 0, -0.15], waist: [-0.12, 0, 0], y: -0.45 }); },
	'A-19': (t, d) => { const p = backOut(t / d); return P({ shL: [2.85 - 1.05 * p, 0, 0.18], shR: [2.85 - 1.05 * p, 0, -0.18], waist: [-0.12 + 0.45 * p, 0, 0], knL: [0.6 * (1 - p), 0, 0], knR: [0.6 * (1 - p), 0, 0], y: -0.45 * (1 - p) + 0.3 * p }); },
	'A-20': (t, d) => { const s = Math.sin(t / d * TWO_PI); return P({ hipL: [1.85 + s * 0.15, 0, 0], hipR: [1.85 - s * 0.15, 0, 0], knL: [2.0, 0, 0], knR: [2.0, 0, 0], shL: [2.0 + s * 0.3, 0, -0.7], shR: [2.0 - s * 0.3, 0, 0.7], waist: [0.5, 0, 0], neck: [-0.3, 0, 0] }); },
	'A-21': (t, d) => { const p = t / d, w = ease(p / 0.45), h = backOut((p - 0.45) / 0.55); return P({ shL: [0.7 * w + 0.9 * h, 0, 0.25], shR: [0.7 * w + 0.9 * h, 0, -0.25], elL: [-1.4 * (1 - h), 0, 0], elR: [-1.4 * (1 - h), 0, 0], waist: [-0.1 * w + 0.3 * h, 0, 0] }); },
	'A-22': (t, d) => { const p = t / d, load = ease(p / 0.22), dr = ease((p - 0.22) / 0.5), rc = ease((p - 0.78) / 0.22), k = dr * (1 - rc); return P({ waist: [0.55 * k - 0.1 * load * (1 - dr), -0.4 * k, 0], shR: [1.2 * k, 0, -0.26], shL: [-0.7 * k, 0, 0.6], elR: [-1.7 * k, 0, 0], hipL: [-0.5 * k, 0, 0], hipR: [0.7 * k, 0, 0], y: -0.35 * load * (1 - rc) }); },
	'A-23': (t, d) => { const p = t / d, dv = ease(p / 0.33); return P({ hips: [1.4 * dv, 0, 0], shL: [3.0 * dv, 0, 0.1], shR: [3.0 * dv, 0, -0.1], hipL: [-0.3 * dv, 0, 0], hipR: [-0.3 * dv, 0, 0], neck: [-0.5 * dv, 0, 0], y: -1.6 * dv }); },
	'A-24': (t, d) => { const p = backOut(t / d); return P({ shL: [1.2, 0, 1.2 - 1.55 * p], waist: [0, 0.44 * p, 0] }); },
	'A-25': (t, d) => { const p = t / d, cr = ease(p / 0.27) * (1 - ease((p - 0.27) / 0.2)), tk = ease((p - 0.4) / 0.6); return P({ knL: [0.9 * cr + 0.7 * tk, 0, 0], knR: [0.9 * cr + 0.7 * tk, 0, 0], hipL: [-0.4 * cr - 0.5 * tk, 0, 0], hipR: [-0.4 * cr - 0.5 * tk, 0, 0], shL: [-0.6 * cr + 2.2 * tk, 0, 0.4], shR: [-0.6 * cr + 2.2 * tk, 0, -0.4], y: -0.5 * cr }); },
	'A-26': (t, d) => { const p = t / d, k = Math.sin(clamp(p, 0, 1) * Math.PI) * (1 - p * 0.3); return P({ knL: [0.8 * k, 0, 0], knR: [0.8 * k, 0, 0], hipL: [-0.35 * k, 0, 0], hipR: [-0.35 * k, 0, 0], shL: [0, 0, 0.5 * k], shR: [0, 0, -0.5 * k], y: -0.45 * k }); },
	'A-27': (t, d) => { const p = t / d, sq = ease(p / 0.3) * (1 - ease((p - 0.6) / 0.4)); return P({ waist: [0.6 * sq, 0, 0], knL: [1.4 * sq, 0, 0], knR: [1.4 * sq, 0, 0], hipL: [-0.9 * sq, 0, 0.3], hipR: [-0.9 * sq, 0, -0.3], shL: [0.4, 0, 1.0 * sq], shR: [0.4, 0, -1.0 * sq], y: -1.4 * sq }); },
	'A-28': (t, d) => { const k = 1 - t / d; return P({ waist: [-Math.sin(t * 30) * 0.12 * k, 0, 0], neck: [0.2 * k, 0, 0] }); },
	'A-29': (t, d) => { const k = 1 - t / d; return P({ waist: [-0.35 * k - Math.sin(t * 26) * 0.15 * k, Math.sin(t * 20) * 0.2 * k, 0], neck: [0.45 * k, 0, Math.sin(t * 22) * 0.2 * k], shL: [0, 0, 0.6 * k], shR: [0, 0, -0.6 * k] }); },
	'A-30': (t, d) => { const p = t / d, cv = ease(p / 0.2) * (1 - ease((p - 0.85) / 0.15)); return P({ shL: [2.35 * cv, 0, -0.6 * cv], shR: [2.35 * cv, 0, 0.6 * cv], elL: [-1.9 * cv, 0, 0], elR: [-1.9 * cv, 0, 0], neck: [-0.3 * cv, Math.sin(t * 4) * 0.25 * cv, 0], waist: [0.2 * cv, 0, 0] }); },
};
// Gestos de la rueda (A-31…A-38), 1,0 s, capa del torso.
const gestureClip = (fn) => (t, d) => { const e = ease(t / (d * 0.15)) * (1 - ease((t - d * 0.8) / (d * 0.2))); return fn(t, e); };
CLIPS['A-31'] = gestureClip((t, e) => P({ shL: [2.8 * e, 0, 0.3], shR: [2.8 * e, 0, -0.3], y: Math.abs(Math.sin(t * 10)) * 0.4 * e }));
CLIPS['A-32'] = gestureClip((t, e) => P({ shL: [0.35 * e, 0, 1.4 * e], shR: [0.35 * e, 0, -1.4 * e] }));
CLIPS['A-33'] = gestureClip((t, e) => P({ shR: [-1.05 * e, 0, -0.5 * e], neck: [0, 0.9 * e, 0], waist: [0, 0.35 * e, 0] }));
CLIPS['A-34'] = gestureClip((t, e) => P({ shR: [2.7 * e, 0, -(0.3 + Math.sin(t * 14) * 0.35) * e] }));
CLIPS['A-35'] = gestureClip((t, e) => P({ shR: [1.4 * e, 0, -0.1], elR: [-1.6 * e, 0, 0], y: Math.abs(Math.sin(t * 6)) * 0.15 * e }));
CLIPS['A-36'] = gestureClip((t, e) => P({ shL: [1.05 * e, 0, -0.45 * e], shR: [1.05 * e, 0, 0.45 * e], neck: [-0.4 * e, Math.sin(t * 3) * 0.1 * e, 0], waist: [0.15 * e, 0, 0] }));
CLIPS['A-37'] = gestureClip((t, e) => P({ shR: [2.5 * e, 0, -(0.4 + Math.sin(t * 12) * 0.3) * e], neck: [0, -0.2 * e, 0] }));
CLIPS['A-38'] = gestureClip((t, e) => P({ shL: [2.85 * e, 0, 0.4 + Math.sin(t * 12) * 0.2], shR: [2.85 * e, 0, -0.4 - Math.sin(t * 12) * 0.2], y: Math.abs(Math.sin(t * 9)) * 0.5 * e }));
const GESTURE_CLIP = { Lanzame: 'A-31', Cadena: 'A-32', Atras: 'A-33', Aqui: 'A-34', Bien: 'A-35', Perdon: 'A-36', Saludo: 'A-37', Celebrar: 'A-38' };

// Peso de un clip por sus mezclas (entrada y salida), como Logic/AnimationRules.weight.
function clipWeight(id, el) {
	const c = ANIM.Clips[id];
	if (!c) return 0;
	const bin = (c.blend && c.blend[0]) || 0, bout = (c.blend && c.blend[1]) || 0;
	let w = bin <= 0 ? 1 : clamp(el / bin, 0, 1);
	if (c.type === 'UnaVez' || c.type === 'Aditiva') { const over = el - (c.duration || 0); if (over > 0) w *= bout <= 0 ? 0 : clamp(1 - over / bout, 0, 1); }
	return w;
}
function clipPose(id, el) {
	const c = ANIM.Clips[id], f = CLIPS[id];
	if (!c || !f) return null;
	const d = c.duration || 1;
	const lt = c.type === 'Bucle' ? el % d : Math.min(el, d);
	return f(lt, d);
}
function blendInto(out, pose, w, additive) {
	if (!pose || w <= 0) return;
	for (const j of JOINTS) {
		const v = pose[j];
		if (!v) continue;
		const o = out[j] || (out[j] = [0, 0, 0]);
		for (let k = 0; k < 3; k++) o[k] = additive ? o[k] + v[k] * w : lerp(o[k], v[k], w);
	}
	if (pose.y !== undefined) out.y = additive ? (out.y || 0) + pose.y * w : lerp(out.y || 0, pose.y, w);
}

// Clip de locomoción por estado y velocidad (AnimationRules.locomotion).
function locomotionClip(st, speed, sprint) {
	if (st === 'Tambaleo') return 'A-05';
	if (st === 'Lanzado') return 'A-20';
	if (speed < ANIM.IdleBelow) return 'A-01';
	if (sprint) return 'A-04';
	return speed < ANIM.WalkBelow ? 'A-02' : 'A-03';
}
const STRIDE_REF = { 'A-02': 6, 'A-03': 12 };

// ── Caras (§3.18): sonrisa cosida, espiral, sorpresa «O», ceño, estrellas y dormilón ──
function drawFace(kind, blink) {
	return canvasTex(128, 112, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		const ink = '#2a2420';
		g.strokeStyle = ink; g.fillStyle = ink; g.lineCap = 'round';
		const eyes = (fn) => { for (const x of [38, 90]) fn(x, 40); };
		if (blink || kind === 'dormilon') {
			g.lineWidth = 5; eyes((x, y) => { g.beginPath(); g.arc(x, y + 2, 12, 0.15 * Math.PI, 0.85 * Math.PI); g.stroke(); });
		} else if (kind === 'espiral') {
			g.lineWidth = 3.5; eyes((x, y) => { g.beginPath(); for (let a = 0; a < 5.5 * Math.PI; a += 0.2) { const r = 1 + a * 0.95; g.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); } g.stroke(); });
		} else if (kind === 'botones') {
			g.fillStyle = ink; g.beginPath(); g.arc(38, 40, 12, 0, TWO_PI); g.fill(); g.beginPath(); g.arc(90, 38, 17, 0, TWO_PI); g.fill();
			g.fillStyle = '#9a948c'; for (const [x, y, r] of [[34, 37, 2.5], [42, 43, 2.5], [85, 33, 3.2], [95, 43, 3.2]]) { g.beginPath(); g.arc(x, y, r, 0, TWO_PI); g.fill(); }
		} else if (kind === 'guino') {
			g.fillStyle = ink; g.beginPath(); g.ellipse(38, 40, 14, 17, 0, 0, TWO_PI); g.fill();
			g.lineWidth = 5; g.beginPath(); g.moveTo(80, 30); g.lineTo(100, 50); g.moveTo(100, 30); g.lineTo(80, 50); g.stroke();
		} else if (kind === 'estrellas') {
			g.fillStyle = '#ffc23c'; g.strokeStyle = ink; g.lineWidth = 2.5;
			eyes((x, y) => { g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? 7 : 17; g.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); } g.closePath(); g.fill(); g.stroke(); });
		} else {
			eyes((x, y) => { g.fillStyle = ink; g.beginPath(); g.ellipse(x, y, 14, 17, 0, 0, TWO_PI); g.fill(); g.fillStyle = '#9a948c'; for (const [dx, dy] of [[-5, -6], [5, -6], [-5, 6], [5, 6]]) { g.beginPath(); g.arc(x + dx, y + dy, 2.4, 0, TWO_PI); g.fill(); } });
			if (kind === 'ceno') { g.lineWidth = 6; g.beginPath(); g.moveTo(22, 16); g.lineTo(52, 26); g.moveTo(106, 16); g.lineTo(76, 26); g.stroke(); }
		}
		g.strokeStyle = ink; g.fillStyle = ink;
		if (kind === 'lengua') { g.lineWidth = 4; g.beginPath(); g.moveTo(38, 78); g.quadraticCurveTo(64, 96, 90, 78); g.stroke(); g.fillStyle = '#e0607a'; g.beginPath(); g.ellipse(70, 92, 11, 13, 0.2, 0, TWO_PI); g.fill(); g.stroke(); }
		else if (kind === 'cremallera') { g.lineWidth = 4; g.strokeRect(36, 78, 56, 14); g.lineWidth = 2.5; for (let x = 40; x < 92; x += 6) { g.beginPath(); g.moveTo(x, 78); g.lineTo(x + 3, 92); g.stroke(); } g.fillStyle = '#c8a040'; g.fillRect(90, 80, 8, 12); }
		else if (kind === 'lagrima') { g.lineWidth = 4; g.setLineDash([7, 5]); g.beginPath(); g.moveTo(34, 78); g.quadraticCurveTo(64, 100, 94, 78); g.stroke(); g.setLineDash([]); g.fillStyle = '#3fa8ff'; g.beginPath(); g.moveTo(92, 58); g.quadraticCurveTo(84, 72, 92, 76); g.quadraticCurveTo(100, 72, 92, 58); g.fill(); }
		else if (kind === 'sorpresa') { g.lineWidth = 5; g.beginPath(); g.ellipse(64, 86, 10, 13, 0, 0, TWO_PI); g.stroke(); }
		else if (kind === 'estrellas') { g.fillStyle = '#c8323a'; g.beginPath(); g.moveTo(36, 76); g.quadraticCurveTo(64, 112, 92, 76); g.closePath(); g.fill(); }
		else if (kind === 'dormilon') { g.lineWidth = 3; g.beginPath(); g.ellipse(98, 82, 9, 9, 0, 0, TWO_PI); g.stroke(); g.lineWidth = 4; g.setLineDash([6, 5]); g.beginPath(); g.moveTo(44, 84); g.lineTo(80, 84); g.stroke(); g.setLineDash([]); }
		else if (kind === 'ceno') { g.lineWidth = 5; g.beginPath(); g.moveTo(40, 86); g.lineTo(88, 86); g.stroke(); }
		else { g.lineWidth = 4; g.setLineDash([7, 5]); g.beginPath(); g.moveTo(34, 78); g.quadraticCurveTo(64, 100, 94, 78); g.stroke(); g.setLineDash([]); }
	});
}
const FACES = {};
function faceTexture(kind, blink) {
	const key = kind + (blink ? '_b' : '');
	return FACES[key] || (FACES[key] = drawFace(kind, blink));
}
// §3.18: cara automática según el estado (prioridad: expulsado, caído, lanzado, gol, falta, carga).
function autoFace(p, ev, simT) {
	if (p.state === 'Expulsado') return 'dormilon';
	if (p.state === 'Caido' || p.state === 'Levantandose') return 'espiral';
	if (p.state === 'Lanzado' || (p.catapult && p.catapult.role === 'projectile')) return 'sorpresa';
	if (ev.gol !== undefined && simT - ev.gol < C.Expressions.Auto.Gol.duration) return 'estrellas';
	if (ev.falta !== undefined && simT - ev.falta < C.Expressions.Auto.Falta.duration) return 'sorpresa';
	if (p.catapult && p.catapult.role === 'launcher') return 'ceno';
	return 'sonrisa';
}
