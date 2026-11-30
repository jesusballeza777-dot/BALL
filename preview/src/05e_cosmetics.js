// ═══════════════════════════════════════════════════════════════════════════
// Cosméticos en acción [U-08]: partículas, estelas al correr y del balón, efectos de gol (corona, fuegos, rayos),
// celebraciones, emotes, el escaparate 3D del menú y las miniaturas de cada artículo.
// Solo es visual: ningún cosmético cambia el tamaño de colisión, la masa ni los tiempos (DOC 12 §12.13, QA-05).
// ═══════════════════════════════════════════════════════════════════════════

// ── Celebraciones de gol (3,0 s) como clips de acción ─────────────────────────────────────────────────
for (const [id, name] of [['C-BRAZOS', 'Brazos al Cielo'], ['C-AVION', 'Avioncito'], ['C-GUSANO', 'Gusano'], ['C-DESMAYO', 'Desmayo Teatral'], ['C-DESLIZADA', 'Deslizada'], ['C-PUNO', 'Puño de Campeón'], ['C-BAILE', 'Baile del Rey'], ['C-CORONA', 'Reverencia Real']]) ANIM.Clips[id] = { name, duration: 3, blend: [0.12, 0.25], layer: 'Accion', type: 'UnaVez' };
CLIPS['C-BRAZOS'] = (t) => { const j = Math.abs(Math.sin(t * 6.5)); return P({ shL: [3.0, 0, 0.35], shR: [3.0, 0, -0.35], elL: [-0.2, 0, 0], elR: [-0.2, 0, 0], waist: [-0.15, 0, 0], neck: [-0.35, 0, 0], knL: [0.5 * (1 - j), 0, 0], knR: [0.5 * (1 - j), 0, 0], hipL: [0.3 * (1 - j), 0, 0], hipR: [0.3 * (1 - j), 0, 0], y: j * 1.6 - 0.3 }); };
CLIPS['C-AVION'] = (t) => { const s = Math.sin(t * 2.4); return P({ shL: [0.1, 0, 1.55], shR: [0.1, 0, -1.55], waist: [0.35, 0, s * 0.45], hips: [0, s * 0.6, 0], neck: [-0.25, 0, -s * 0.2], hipL: [0.4, 0, 0], hipR: [-0.3, 0, 0], knL: [0.5, 0, 0], y: -0.2 }); };
CLIPS['C-GUSANO'] = (t) => { const s = Math.sin(t * 9), c = Math.cos(t * 9); return P({ hipL: [1.4, 0, 0], hipR: [1.4, 0, 0], knL: [1.6, 0, 0], knR: [1.6, 0, 0], waist: [0.9 + s * 0.35, 0, 0], neck: [-0.6 - c * 0.3, 0, 0], shL: [1.2 + c * 0.6, 0, 0.3], shR: [1.2 - c * 0.6, 0, -0.3], y: -1.5 + s * 0.2 }); };
CLIPS['C-DESMAYO'] = (t) => { const p = ease(t / 0.6), k = Math.sin(t * 30) * 0.06 * (t > 0.6 ? Math.max(0, 1 - (t - 0.6) * 2) : 0); return P({ hips: [-1.35 * p, 0, 0], waist: [-0.1, 0, 0], shL: [0.2, 0, 1.4 * p + k], shR: [0.2, 0, -1.4 * p - k], neck: [-0.3 * p, 0, 0], y: -1.9 * p }); };
// De rodillas deslizando por el césped, brazos abiertos.
CLIPS['C-DESLIZADA'] = (t) => { const p = ease(t / 0.35), back = Math.min(1, t / 0.5), end = ease((t - 2.2) / 0.5); const k = p * (1 - end); return P({ hipL: [0.9 * k, 0, 0], hipR: [0.9 * k, 0, 0], knL: [1.9 * k, 0, 0], knR: [1.9 * k, 0, 0], waist: [-0.45 * k, 0, 0], neck: [-0.35 * k, 0, 0], shL: [0.2, 0, 1.4 * k], shR: [0.2, 0, -1.4 * k], y: -1.55 * k, z: 5.2 * ease(t / 1.4) * (1 - end * 0.0) }); };
CLIPS['C-PUNO'] = (t) => { const pump = Math.max(0, Math.sin(t * 7)); return P({ shR: [3.1 - pump * 0.3, 0, -0.25], elR: [-0.2 - pump * 0.9, 0, 0], shL: [0.3, 0, 0.5], elL: [-1.3, 0, 0], waist: [-0.15, 0.3, 0], neck: [-0.4, -0.2, 0], hipL: [0.35, 0, 0], hipR: [-0.2, 0, 0], knL: [0.5, 0, 0], y: pump * 0.7 - 0.2 }); };
CLIPS['C-BAILE'] = (t) => { const s = Math.sin(t * 8), c = Math.cos(t * 8); return P({ hips: [0, 0, s * 0.18], waist: [0.15, s * 0.5, -s * 0.12], neck: [0, -s * 0.3, s * 0.1], shL: [1.4 + c * 1.2, 0, 0.5], shR: [1.4 - c * 1.2, 0, -0.5], elL: [-1.0, 0, 0], elR: [-1.0, 0, 0], hipL: [0.5 * Math.max(0, s), 0, 0.12], hipR: [0.5 * Math.max(0, -s), 0, -0.12], knL: [0.7 * Math.max(0, s), 0, 0], knR: [0.7 * Math.max(0, -s), 0, 0], y: Math.abs(s) * 0.5 - 0.1 }); };
CLIPS['C-CORONA'] = (t) => { const b = ease(Math.min(1, t / 0.5)), bow = Math.sin(clamp((t - 0.9) / 0.9, 0, 1) * Math.PI); return P({ shL: [3.0 * b, 0, 0.55 * b], shR: [3.0 * b, 0, -0.55 * b], elL: [-0.9 * b, 0, 0], elR: [-0.9 * b, 0, 0], waist: [0.7 * bow, 0, 0], neck: [0.2 * bow, 0, 0], y: -0.25 * bow }); };
const CELE_CLIP = { cele_brazos_al_cielo: 'C-BRAZOS', cele_avioncito: 'C-AVION', cele_gusano: 'C-GUSANO', cele_desmayo_teatral: 'C-DESMAYO', cele_deslizada: 'C-DESLIZADA', cele_puno: 'C-PUNO', cele_baile: 'C-BAILE', cele_corona: 'C-CORONA' };

// ── Sistema de partículas sencillo ───────────────────────────────────────────────────────────────────
class Particles {
	constructor(scene) {
		this.scene = scene; this.list = [];
		this.geo = { plane: new THREE.PlaneGeometry(1, 1), sphere: new THREE.SphereGeometry(0.5, 6, 5), disc: new THREE.CylinderGeometry(0.5, 0.5, 0.2, 8), ring: new THREE.RingGeometry(0.62, 0.9, 20), star: new THREE.OctahedronGeometry(0.55, 0), flame: new THREE.ConeGeometry(0.5, 1.6, 5) };
	}
	// [U-09] Rendimiento: las partículas se reciclan (sin crear ni destruir mallas y materiales en cada chispa).
	spawn(o) {
		if (this.list.length > 220) return;
		this.free = this.free || [];
		let m = this.free.pop();
		if (!m) { m = new THREE.Mesh(this.geo.sphere, new THREE.MeshBasicMaterial({ transparent: true, side: THREE.DoubleSide, depthWrite: false })); this.scene.add(m); }
		const mat = m.material;
		m.geometry = this.geo[o.geo || 'sphere']; m.visible = true; m.rotation.set(0, 0, 0);
		mat.color.set(o.color); mat.opacity = o.alpha === undefined ? 1 : o.alpha;
		const bl = o.add ? THREE.AdditiveBlending : THREE.NormalBlending;
		if (mat.blending !== bl) { mat.blending = bl; mat.needsUpdate = true; }
		m.scale.setScalar(o.size || 0.5); m.position.set(o.x, o.y, o.z);
		if (o.look) m.lookAt(m.position.x + o.look.x, m.position.y + o.look.y, m.position.z + o.look.z); else m.rotation.set(Math.random() * 3, Math.random() * 3, 0);
		this.scene.add(m);
		this.list.push({ m, vx: o.vx || 0, vy: o.vy || 0, vz: o.vz || 0, life: o.life || 1, t: 0, grav: o.grav || 0, a0: o.alpha === undefined ? 1 : o.alpha, grow: o.grow || 0, s0: o.size || 0.5, spin: o.spin || 0 });
	}
	update(dt) {
		for (let i = this.list.length - 1; i >= 0; i--) {
			const q = this.list[i]; q.t += dt; q.vy -= q.grav * dt;
			q.m.position.x += q.vx * dt; q.m.position.y = Math.max(0.15, q.m.position.y + q.vy * dt); q.m.position.z += q.vz * dt;
			if (q.spin) q.m.rotation.x += dt * q.spin;
			q.m.material.opacity = q.a0 * (1 - q.t / q.life);
			if (q.grow) q.m.scale.setScalar(q.s0 * (1 + q.grow * q.t / q.life));
			if (q.t >= q.life) { q.m.visible = false; (this.free = this.free || []).push(q.m); this.list[i] = this.list[this.list.length - 1]; this.list.pop(); }
		}
	}
	clear() { for (const q of this.list.concat(this.free || [])) { this.scene.remove(q.m || q); (q.m || q).material.dispose(); } this.list = []; this.free = []; }
}
const TRAIL = {
	confeti: { cols: ['#d9454f', '#ffc23c', '#2f8fe0', '#4bae6e', '#ff4fa3'], geo: 'plane', size: 0.5, up: 2, life: 0.9, grav: 6 },
	pelusa: { cols: ['#ffffff', '#f2ece0'], geo: 'sphere', size: 0.55, up: 1.5, life: 1.0, grav: -1, alpha: 0.75 },
	burbujas: { cols: ['#bfeaff', '#e4f7ff'], geo: 'sphere', size: 0.45, up: 4, life: 1.3, grav: -3, alpha: 0.5 },
	botones: { cols: ['#96643a', '#d9454f', '#2f8fe0'], geo: 'disc', size: 0.4, up: 7, life: 1.0, grav: 22 },
	estrellas: { cols: ['#ffd36a', '#fff3a0', '#ffffff'], geo: 'star', size: 0.5, up: 4, life: 0.9, grav: 3, add: true, spin: 6 },
	cometa: { cols: ['#59c8ff', '#b8ecff', '#2a6aff'], geo: 'sphere', size: 0.6, up: 1, life: 0.6, grav: 0, add: true, alpha: 0.9 },
	fuego: { cols: ['#ff7a2e', '#ffc23c', '#d9454f'], geo: 'flame', size: 0.5, up: 5, life: 0.7, grav: -4, add: true, alpha: 0.85 },
	anillos: { cols: ['#b07cff', '#e0c8ff'], geo: 'ring', size: 0.6, up: 0.5, life: 0.7, grav: 0, add: true, grow: 2.5 },
};
const GOAL_LIGHT_TEX = () => canvasTex(256, 256, (g, w, h) => { g.translate(w / 2, h / 2); for (let i = 0; i < 16; i++) { g.rotate(TWO_PI / 16); const l = g.createLinearGradient(0, 0, w / 2, 0); l.addColorStop(0, 'rgba(255,240,150,.9)'); l.addColorStop(1, 'rgba(255,240,150,0)'); g.fillStyle = l; g.beginPath(); g.moveTo(0, -3); g.lineTo(w / 2, -10 - (i % 2) * 6); g.lineTo(w / 2, 10 + (i % 2) * 6); g.lineTo(0, 3); g.closePath(); g.fill(); } });

// Animación común de un modelo vestido (escaparate y partido): accesorios, llamas del pelo y aura.
function tickCosmetics(m, t, dt, speed, parts) {
	for (const a of m.cos) if (a.tick) a.tick(t, speed, dt);
	if (m.hair) for (const f of m.hair.userData.flames) { f.scale.y = 1 + Math.sin(t * 14 + f.position.x * 6) * 0.14; f.scale.x = 1 + Math.cos(t * 11 + f.position.z * 5) * 0.08; }
	if (m.aura) {
		if (m.aura.tick) m.aura.tick(t, dt);
		const sp = m.aura.spawn;
		if (sp && parts && Math.random() < dt * sp.rate) { const a = Math.random() * TWO_PI, r = 0.8 + Math.random() * 1.1, p = m.root.position; parts.spawn({ x: p.x + Math.cos(a) * r, y: p.y + 0.4 + Math.random() * 3, z: p.z + Math.sin(a) * r, vy: 4 + Math.random() * 4, life: 0.9, size: 0.9 + Math.random() * 0.7, color: sp.color, geo: 'flame', add: true, alpha: 0.75, grav: -2 }); }
	}
}

Object.assign(View.prototype, {
	// Aspecto de cada jugador: el del perfil para el humano; los bots, figuras variadas. El contorno es la «alta legibilidad».
	buildCosmetics(sim) {
		const prof = Profile.data;
		this.parts = new Particles(this.scene); this.fx3 = []; this.emotes = [];
		const used = new Set(), humanFigId = sim.human && prof ? figOf(prof.equip.personaje).id : null;
		if (humanFigId) used.add(humanFigId);
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			dressFigura(m, Object.assign(p.human && prof ? humanLook() : botLook(p, used, humanFigId, p.team), { match: true })); // [U-11] versión de partido (§6.4)
			if (prof && prof.settings.legible) this.addOutline(m);
			// Los bots que no son del equipo llevan su emblema en el pecho igual: ya está en la camiseta.
		}
		const bk = prof && LOOK[prof.equip.balon];
		if (bk && this.ballMesh) { this.ballMesh.material.map = ballSkin(bk.ball); this.ballMesh.material.needsUpdate = true; }
		const rs = prof && LOOK[prof.equip.rastro]; this.ballRastro = rs || { rastro: 'humo', color: '#fff3dc' };
	},
	addOutline(m) {
		const T = C.Teams[m.team], mat = new THREE.MeshBasicMaterial({ color: T.color, side: THREE.BackSide });
		const h = new THREE.Mesh(rb(1.96, 1.96, 1.86, 0.62, 5), mat); h.scale.setScalar(1.075); m.headG.add(h);
		const t = new THREE.Mesh(rb(2.2, 1.3, 1.5, 0.3, 4), mat); t.scale.set(1.06, 1.08, 1.08); t.position.y = 0.62; m.j.waist.add(t);
		m.outline = [h, t];
	},
	spawnTrail(m, kind) {
		const T = TRAIL[kind];
		if (!T) return;
		const p = m.root.position;
		this.parts.spawn({ x: p.x + (Math.random() - 0.5) * 1.6, y: p.y + 0.6 + Math.random(), z: p.z + (Math.random() - 0.5) * 1.6, vx: (Math.random() - 0.5) * 2, vy: T.up * (0.6 + Math.random() * 0.8), vz: (Math.random() - 0.5) * 2, life: T.life, size: T.size * (0.7 + Math.random() * 0.6), color: T.cols[(Math.random() * T.cols.length) | 0], geo: T.geo, alpha: T.alpha, grav: T.grav, add: T.add, spin: T.spin, grow: T.grow, look: T.geo === 'ring' ? { x: Math.cos(m.root.rotation.y), y: 0, z: -Math.sin(m.root.rotation.y) } : null });
	},
	updateCosmetics(dt) {
		const sim = this.sim;
		if (!this.parts) return;
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m || !m.cos) continue;
			tickCosmetics(m, this.t, dt, p.speed, this.parts);
			const tk = m.trail && (LOOK[m.trail] || {}).trail;
			if (tk && p.speed > 7 && p.y < 1 && Math.random() < dt * (p.sprinting ? 26 : 14)) this.spawnTrail(m, tk);
		}
		this.ballTrailFx(dt);
		this.updateFx3(dt);
		this.parts.update(dt);
	},
	// Estela del balón elegida en el vestidor (solo cuando lo ha tocado el jugador).
	ballTrailFx(dt) {
		const sim = this.sim, b = sim.ball, st = this.ballRastro;
		if (!st || !sim.human || b.holder || b.lastTouch !== sim.human) return;
		const sp = hyp(b.vx, b.vz) + Math.abs(b.vy) * 0.4;
		if (sp < 20) return;
		const k = st.rastro, col = st.color, P2 = this.parts;
		if (k === 'cometa') for (let i = 0; i < 2; i++) P2.spawn({ x: b.x - b.vx * 0.02 * i, y: b.y, z: b.z - b.vz * 0.02 * i, vx: -b.vx * 0.08, vy: -b.vy * 0.08, vz: -b.vz * 0.08, life: 0.55, size: BR * (1.3 - i * 0.4), color: i ? '#ffffff' : col, geo: 'sphere', add: true, alpha: 0.8 });
		else if (k === 'fuego') { P2.spawn({ x: b.x, y: b.y, z: b.z, vx: -b.vx * 0.05, vy: 2 + Math.random() * 3, vz: -b.vz * 0.05, life: 0.6, size: BR * 1.1, color: Math.random() < 0.5 ? '#ff7a2e' : '#ffc23c', geo: 'flame', add: true, alpha: 0.85, grav: -3 }); }
		else if (k === 'anillos') { if (this.t - (this.lastRing || 0) > 0.05) { this.lastRing = this.t; P2.spawn({ x: b.x, y: b.y, z: b.z, life: 0.7, size: BR * 1.3, color: col, geo: 'ring', add: true, alpha: 0.9, grow: 2.2, look: { x: b.vx, y: b.vy, z: b.vz } }); } }
		else if (k === 'estrellas') { if (this.t - (this.lastRing || 0) > 0.03) { this.lastRing = this.t; P2.spawn({ x: b.x + (Math.random() - 0.5) * 2, y: b.y + (Math.random() - 0.5) * 2, z: b.z + (Math.random() - 0.5) * 2, vy: -2, life: 0.8, size: 0.55, color: Math.random() < 0.5 ? '#ffd36a' : '#ffffff', geo: 'star', add: true, grav: 4, spin: 8 }); } }
	},
	// Efectos de gol del vestidor: corona de oro, fuegos artificiales y tormenta.
	goalBurst(kind, p) {
		const sc = this.scene, x = p.x, z = p.z;
		if (kind === 'corona') {
			const crown = crownMesh('#ffd23c', '#fff3a0', '#e8322c', 1.1); crown.scale.setScalar(0.1); crown.position.set(x, 8, z); sc.add(crown);
			const rays = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: GOAL_LIGHT_TEX(), transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }));
			rays.scale.setScalar(2); rays.position.set(x, 11, z); sc.add(rays);
			this.fx3.push({ t: 0, life: 3, tick: (e) => { const k = backOut(clamp(e.t / 0.6, 0, 1)); crown.scale.setScalar(0.1 + 2.0 * k); crown.position.y = 8 + e.t * 1.6; crown.rotation.y = e.t * 2.2; rays.scale.setScalar(6 + 26 * ease(clamp(e.t / 0.9, 0, 1))); rays.material.opacity = 1 - clamp((e.t - 1.6) / 1.4, 0, 1); rays.position.y = crown.position.y + 1.5; rays.lookAt(this.camera.position); rays.rotation.z += e.t * 0.02; }, done: () => { sc.remove(crown); sc.remove(rays); } });
			for (let i = 0; i < 40; i++) { const a = Math.random() * TWO_PI, v = 8 + Math.random() * 16; this.parts.spawn({ x, y: 9, z, vx: Math.cos(a) * v, vy: 4 + Math.random() * 14, vz: Math.sin(a) * v, life: 1.6, size: 0.5, color: ['#ffd23c', '#fff3a0', '#ffffff'][i % 3], geo: 'star', add: true, grav: 12, spin: 6 }); }
			this.flash = Math.max(this.flash, 0.5);
		} else if (kind === 'fuegos') {
			for (let i = 0; i < 6; i++) this.fx3.push({ t: -i * 0.32, life: 0.05, once: true, tick: () => {}, done: () => { const cx = x + (Math.random() - 0.5) * 40, cy = 16 + Math.random() * 14, cz = z + (Math.random() - 0.5) * 30, col = ['#ff4fa3', '#3fe0ff', '#ffd23c', '#7cff6b', '#b07cff'][(Math.random() * 5) | 0]; for (let k = 0; k < 40; k++) { const a = Math.random() * TWO_PI, e = Math.acos(2 * Math.random() - 1), v = 14 + Math.random() * 6; this.parts.spawn({ x: cx, y: cy, z: cz, vx: Math.sin(e) * Math.cos(a) * v, vy: Math.cos(e) * v, vz: Math.sin(e) * Math.sin(a) * v, life: 1.2, size: 0.55, color: col, geo: 'sphere', add: true, grav: 10 }); } } });
		} else if (kind === 'rayos') {
			const bolts = [];
			for (let i = 0; i < 6; i++) {
				const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(10 * 3), 3));
				const l = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: '#e8d8ff', blending: THREE.AdditiveBlending, depthWrite: false })); l.frustumCulled = false; sc.add(l); bolts.push({ l, x: x + (Math.random() - 0.5) * 50, z: z + (Math.random() - 0.5) * 36, at: i * 0.18 });
			}
			this.fx3.push({ t: 0, life: 2.2, tick: (e) => { for (const b of bolts) { const on = e.t > b.at && e.t < b.at + 0.22; b.l.visible = on && Math.random() < 0.85; if (!on) continue; const p = b.l.geometry.attributes.position; for (let i = 0; i < 10; i++) { const k = i / 9; p.setXYZ(i, b.x + (i > 0 && i < 9 ? (Math.random() - 0.5) * 3.4 : 0), lerp(70, 0, k), b.z + (i > 0 && i < 9 ? (Math.random() - 0.5) * 3.4 : 0)); } p.needsUpdate = true; if (e.t - b.at < 0.05) { this.flash = Math.max(this.flash, 0.45); this.parts.spawn({ x: b.x, y: 0.4, z: b.z, life: 0.5, size: 2, color: '#e8d8ff', geo: 'ring', add: true, grow: 3, look: { x: 0, y: 1, z: 0 } }); } } }, done: () => { for (const b of bolts) { sc.remove(b.l); b.l.geometry.dispose(); } } });
		}
	},
	updateFx3(dt) {
		for (let i = this.fx3.length - 1; i >= 0; i--) {
			const e = this.fx3[i]; e.t += dt;
			if (e.t >= 0) e.tick(e);
			if (e.t >= e.life) { e.done(); this.fx3.splice(i, 1); }
		}
	},
	showEmote(p, kind) {
		const m = this.models.get(p);
		if (!m) return;
		const tex = canvasTex(128, 128, (g, w) => drawEmote(g, w, kind));
		const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false }));
		s.scale.set(0.1, 0.1, 1); this.scene.add(s);
		this.emotes.push({ s, p, t: 0 });
	},
	updateEmotes(dt) {
		for (let i = this.emotes.length - 1; i >= 0; i--) {
			const e = this.emotes[i]; e.t += dt;
			const k = backOut(clamp(e.t / 0.35, 0, 1)), fade = 1 - clamp((e.t - 1.6) / 0.5, 0, 1);
			e.s.scale.set(4.4 * k, 4.4 * k, 1); e.s.material.opacity = fade; e.s.position.set(e.p.x, e.p.y + 9.2 + e.t * 0.8, e.p.z);
			if (e.t > 2.1) { this.scene.remove(e.s); e.s.material.map.dispose(); e.s.material.dispose(); this.emotes.splice(i, 1); }
		}
	},
});
const _frame0 = View.prototype.frame;
View.prototype.frame = function (dt, input) { _frame0.call(this, dt, input); if (this.emotes) this.updateEmotes(dt); };

// ── Escaparate 3D: uno o varios personajes en un lienzo propio ───────────────────────────────────────
class Showcase {
	constructor(opts) {
		this.opts = Object.assign({ cam: 'single', spin: true }, opts || {});
		this.canvas = document.createElement('canvas'); this.canvas.className = 'showcase';
		try { this.renderer = new THREE.WebGLRenderer({ canvas: this.canvas, antialias: true, alpha: true }); } catch (e) { this.renderer = null; return; }
		this.renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
		this.scene = new THREE.Scene();
		this.scene.add(new THREE.HemisphereLight('#fff4e8', '#6a5a8a', 0.95));
		const sun = new THREE.DirectionalLight('#ffffff', 0.75); sun.position.set(-4, 10, -8); this.scene.add(sun);
		const l1 = new THREE.PointLight('#3fe0ff', 0.9, 40); l1.position.set(-8, 5, 6); this.scene.add(l1);
		const l2 = new THREE.PointLight('#ff4fa3', 0.8, 40); l2.position.set(8, 4, 6); this.scene.add(l2);
		this.camera = new THREE.PerspectiveCamera(opts && opts.fov || 28, 1, 0.1, 120);
		this.items = []; this.parts = new Particles(this.scene); this.yaw = 0; this.t = 0; this.raf = 0; this.drag = null;
		this.canvas.addEventListener('pointerdown', (e) => { this.drag = e.clientX; });
		window.addEventListener('pointerup', () => { this.drag = null; });
		this.canvas.addEventListener('pointermove', (e) => { if (this.drag !== null && this.opts.cam === 'single') { this.yaw += (e.clientX - this.drag) * 0.012; this.drag = e.clientX; this.userSpin = performance.now(); } });
	}
	// looks: [{ look, team }]
	setLooks(list) {
		for (const it2 of this.items) this.scene.remove(it2.pod);
		this.items = [];
		const n = list.length, gap = this.opts.cam === 'lineup' ? 4.2 : 0;
		list.forEach((e, i) => {
			const m = makeFigura({ team: e.team || 'A', isBot: false });
			dressFigura(m, e.look);
			if (this.opts.outline !== false && Profile.data.settings.legible) View.prototype.addOutline.call(null, m);
			const pod = new THREE.Group(), x = (i - (n - 1) / 2) * gap, mid = Math.abs(i - (n - 1) / 2) < 0.6;
			pod.position.set(x, 0, mid && n > 1 ? -1.2 : 0); pod.add(m.root); this.scene.add(pod);
			const col = e.glow || C.Teams[e.team || 'A'].color;
			const disc = new THREE.Mesh(new THREE.CylinderGeometry(2.8, 3.0, 0.35, 32), new THREE.MeshLambertMaterial({ color: '#1a1840', emissive: col, emissiveIntensity: 0.35 })); disc.position.y = -0.18; pod.add(disc);
			const halo = new THREE.Mesh(new THREE.RingGeometry(2.7, 3.2, 40), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.75, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, depthWrite: false })); halo.rotation.x = -Math.PI / 2; halo.position.y = 0.05; pod.add(halo);
			this.items.push({ m, pod, ph: i * 1.7, baseYaw: n > 1 ? (x < -0.1 ? 0.35 : x > 0.1 ? -0.35 : 0) : 0, cele: -9 });
		});
		this.frameCamera();
	}
	frameCamera() {
		const n = this.items.length, c = this.camera;
		if (this.opts.cam === 'lineup') { c.fov = 30; c.position.set(0, 4.4, -16); c.lookAt(0, 3.6, 0); }
		else { c.fov = 26; c.position.set(0, 4.4, -19); c.lookAt(0, 3.2, 0); }
		c.updateProjectionMatrix();
	}
	celebrate(i) { const it2 = this.items[i === undefined ? Math.floor(this.items.length / 2) : i]; if (it2) it2.cele = 0; }
	resize() {
		if (!this.renderer) return;
		const r = this.canvas.parentElement && this.canvas.parentElement.getBoundingClientRect(), w = Math.max(120, r ? r.width : 300), h = Math.max(160, r ? r.height : 400);
		this.renderer.setSize(w, h, false); this.camera.aspect = w / h;
		// Con poco ancho (móvil) se aleja la cámara para que quepan todos.
		this.camera.updateProjectionMatrix();
		if (this.opts.cam === 'lineup') { const n = this.items.length, W = (n - 1) * 4.2 + 5.8; this.camera.position.z = -Math.max(15, W / (2 * Math.tan(15 * RAD) * this.camera.aspect)); }
	}
	start() {
		if (!this.renderer) return;
		cancelAnimationFrame(this.raf);
		let last = performance.now();
		const loop = (now) => {
			if (!this.canvas.isConnected) return;
			this.raf = requestAnimationFrame(loop);
			const dt = Math.min(0.05, (now - last) / 1000); last = now; this.frame(dt);
		};
		this.raf = requestAnimationFrame(loop);
	}
	stop() { cancelAnimationFrame(this.raf); this.parts.clear(); }
	frame(dt) {
		this.t += dt;
		if (this.opts.spin && this.opts.cam === 'single' && (!this.userSpin || performance.now() - this.userSpin > 2500)) this.yaw += dt * 0.5;
		for (const it2 of this.items) {
			const m = it2.m, t = this.t + it2.ph;
			m.root.rotation.y = this.opts.cam === 'single' ? this.yaw : it2.baseYaw + Math.sin(t * 0.6) * 0.1;
			const pose = {}; let cl = null;
			if (it2.cele >= 0 && it2.cele < 3) { cl = CELE_CLIP[m.cele] || 'C-BRAZOS'; it2.cele += dt; }
			if (cl) { blendInto(pose, clipPose(cl, it2.cele), clipWeight(cl, it2.cele)); } else { it2.cele = -9; blendInto(pose, clipPose('A-01', t % 2.4), 1); }
			poseRig(m, pose);
			const kind = m.baseFace || 'alegre';
			if (m.faceKind !== kind) { m.faceKind = kind; m.faceMat.map = faceTexture(kind, false, m.eyeColor); m.faceMat.needsUpdate = true; }
			m.root.position.set(0, 0, 0);
			tickCosmetics(m, t, dt, 0, this.parts);
			const tk = m.trail && (LOOK[m.trail] || {}).trail;
			if (tk && it2.cele >= 0 && Math.random() < dt * 14) View.prototype.spawnTrail.call({ parts: this.parts }, m, tk);
		}
		this.parts.update(dt);
		this.renderer.render(this.scene, this.camera);
	}
	dispose() { this.stop(); if (this.renderer) { this.renderer.dispose(); this.renderer.forceContextLoss && this.renderer.forceContextLoss(); } }
}

// ── Miniaturas: una captura 3D por artículo, generada poco a poco (una por cuadro) ───────────────────
const Snap = {
	cache: {}, queue: [], r: null,
	init() {
		if (this.r || this.failed) return;
		const canvas = document.createElement('canvas'); canvas.width = 168; canvas.height = 200;
		try { this.r = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true }); } catch (e) { this.failed = true; return; }
		this.r.setSize(168, 200, false); this.r.setPixelRatio(1);
		this.scene = new THREE.Scene();
		this.scene.add(new THREE.HemisphereLight('#fff4e8', '#6a5a8a', 1.0));
		const sun = new THREE.DirectionalLight('#ffffff', 0.7); sun.position.set(-4, 10, -8); this.scene.add(sun);
		const l1 = new THREE.PointLight('#3fe0ff', 0.9, 40); l1.position.set(-8, 5, -6); this.scene.add(l1);
		const l2 = new THREE.PointLight('#ff4fa3', 0.8, 40); l2.position.set(8, 4, -6); this.scene.add(l2);
		this.cam = new THREE.PerspectiveCamera(26, 168 / 200, 0.1, 100);
		this.m = makeFigura({ team: 'A', isBot: false }); this.scene.add(this.m.root);
	},
	// Encuadre por ranura: [altura del objetivo, distancia, giro (rad), fov]
	VIEW: { personaje: [4.6, 14.5, 0, 28], rostro: [5.0, 11.5, 0, 22], cabeza: [5.6, 11.5, 0, 24], gafas: [4.9, 10.5, 0, 20], cuello: [4.2, 9.5, 0, 22], munecas: [2.4, 10, 0.5, 26], espalda: [3.2, 17, Math.PI, 30], cintura: [2.6, 11, 0, 26], aura: [3.2, 20, 0.4, 32], efecto: [3.0, 20, 0.5, 32], cuerpo: [3.8, 12, 0, 26], pantalon: [2.0, 13.5, 0.3, 26], botas: [0.9, 9, 0.5, 26], celebracion: [3.0, 19, 0.3, 30], emote: [3.2, 17, 0, 28], default: [3.2, 18, 0.3, 28] },
	look(slot, id, baseFig) {
		const eq = Object.assign({}, DEFAULT_EQUIP);
		eq.rostro = slot === 'rostro' ? id : 'cara_sonrisa_cosida';
		if (slot !== 'personaje') eq[slot] = id; else eq.personaje = id;
		return { fig: slot === 'personaje' ? figOf(id) : (baseFig || FIGS.rayo), equip: eq, number: 10, club: 'TRAPO' };
	},
	render(slot, id, baseFig) {
		this.init();
		if (!this.r) return null;
		const m = this.m, v = this.VIEW[slot] || this.VIEW.default;
		dressFigura(m, this.look(slot, id, baseFig));
		m.root.rotation.y = v[2];
		const pose = {}; blendInto(pose, clipPose('A-01', 0.6), 1);
		const cl = slot === 'celebracion' ? CELE_CLIP[id] : null; if (cl) blendInto(pose, clipPose(cl, 0.9), 1);
		poseRig(m, pose);
		m.faceMat.map = faceTexture(m.baseFace, false, m.eyeColor); m.faceMat.needsUpdate = true;
		m.root.position.set(0, 0, 0);
		tickCosmetics(m, 0.6, 0.016, 0, null);
		this.cam.fov = v[3]; this.cam.updateProjectionMatrix();
		const yaw = v[2]; this.cam.position.set(-Math.sin(yaw) * v[1] * 0.0, v[0] + 0.6, -v[1]); this.cam.lookAt(0, v[0], 0);
		if (yaw === Math.PI) { this.cam.position.set(0, v[0] + 0.6, -v[1]); m.root.rotation.y = Math.PI; } // alas: de espaldas
		this.r.render(this.scene, this.cam);
		return this.r.domElement.toDataURL('image/png');
	},
	key(slot, id, baseFig) { return slot + '|' + id + '|' + (baseFig ? baseFig.id : ''); },
	// Rellena las <img data-snap="slot|id"> de un contenedor, una por cuadro.
	attach(root, baseFig) {
		for (const img of root.querySelectorAll('img[data-snap]')) {
			const [slot, id] = img.dataset.snap.split('|'), k = this.key(slot, id, slot === 'personaje' ? null : baseFig);
			if (this.cache[k]) { img.src = this.cache[k]; continue; }
			this.queue.push({ img, slot, id, k, baseFig: slot === 'personaje' ? null : baseFig });
		}
		this.pump();
	},
	pump() {
		if (this.pumping) return;
		this.pumping = true;
		const step = () => {
			// Varias miniaturas por cuadro mientras quepan en ~10 ms (siempre al menos una).
			const t0 = performance.now();
			do {
				const job = this.queue.shift();
				if (!job) { this.pumping = false; return; }
				if (job.img.isConnected) { const url = this.cache[job.k] || (this.cache[job.k] = this.render(job.slot, job.id, job.baseFig)); if (url) job.img.src = url; }
			} while (this.queue.length && performance.now() - t0 < 10);
			requestAnimationFrame(step);
		};
		requestAnimationFrame(step);
	},
};
