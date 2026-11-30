// ═══════════════════════════════════════════════════════════════════════════
// Vestidor: arte procedural de los cosméticos del jugador (cuerpo, cara, accesorios, estela y celebración),
// alta legibilidad (contorno del color del equipo, Config.Kits.HighLegibilityOutline) y las celebraciones de gol.
// Solo es visual: ningún cosmético cambia el tamaño de colisión, la masa ni los tiempos (DOC 12 §12.13, QA-05).
// La zona del equipo (pecho, manoplas y aro) nunca se tapa: así se distingue a todos los equipos.
// ═══════════════════════════════════════════════════════════════════════════
const COS_FACE = {
	cara_sonrisa_cosida: 'sonrisa', cara_botones_curiosos: 'botones', cara_ceno_de_capitan: 'ceno', cara_lengua_fuera: 'lengua',
	cara_guino: 'guino', cara_boca_de_cremallera: 'cremallera', cara_estrellas_en_los_ojos: 'estrellas', cara_lagrima_de_alegria: 'lagrima',
};
const BODY_TEX = {};
function bodyTexture(id) {
	if (BODY_TEX[id] !== undefined) return BODY_TEX[id];
	const draw = {
		cuerpo_calcetin_rayado: (g, w, h) => { g.fillStyle = '#f3ede0'; g.fillRect(0, 0, w, h); g.fillStyle = '#d9454f'; for (let y = 0; y < h; y += 16) g.fillRect(0, y, w, 7); },
		cuerpo_saco_de_patatas: (g, w, h) => { g.fillStyle = '#b89a6a'; g.fillRect(0, 0, w, h); g.strokeStyle = 'rgba(90,64,30,.35)'; g.lineWidth = 2; for (let i = 0; i < w; i += 6) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i, h); g.stroke(); g.beginPath(); g.moveTo(0, i); g.lineTo(w, i); g.stroke(); } g.fillStyle = 'rgba(60,40,20,.55)'; g.font = 'bold 14px sans-serif'; g.fillText('Nº7', 18, 38); },
		cuerpo_toalla_de_playa: (g, w, h) => { g.fillStyle = '#3cc6c9'; g.fillRect(0, 0, w, h); g.fillStyle = '#fff3dc'; for (let x = 0; x < w; x += 20) g.fillRect(x, 0, 8, h); g.fillStyle = '#ffb02e'; g.fillRect(0, h - 8, w, 8); },
		cuerpo_pana_otonal: (g, w, h) => { g.fillStyle = '#a2602f'; g.fillRect(0, 0, w, h); g.fillStyle = 'rgba(255,220,170,.18)'; for (let x = 0; x < w; x += 5) g.fillRect(x, 0, 2, h); },
		cuerpo_vaquero_remendado: (g, w, h) => { g.fillStyle = '#4a6fa5'; g.fillRect(0, 0, w, h); g.strokeStyle = 'rgba(255,255,255,.12)'; for (let i = -h; i < w; i += 4) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + h, h); g.stroke(); } for (const [x, y, c] of [[6, 8, '#d9454f'], [36, 30, '#ffc23c'], [10, 44, '#4bae6e'], [44, 4, '#e2cda0']]) { g.fillStyle = c; g.fillRect(x, y, 14, 12); g.strokeStyle = '#fff'; g.setLineDash([2, 2]); g.strokeRect(x, y, 14, 12); g.setLineDash([]); } },
		cuerpo_punto_de_abuela: (g, w, h) => { const cols = ['#e86a92', '#ffc23c', '#5fb7e8', '#8bd17c']; for (let y = 0; y < h; y += 16) for (let x = 0; x < w; x += 16) { g.fillStyle = '#3a2d2a'; g.fillRect(x, y, 16, 16); g.fillStyle = cols[((x + y) / 16) % 4]; g.fillRect(x + 2, y + 2, 12, 12); g.fillStyle = cols[((x + y) / 16 + 2) % 4]; g.fillRect(x + 5, y + 5, 6, 6); } },
		cuerpo_lona_de_circo: (g, w, h) => { g.fillStyle = '#fff3dc'; g.fillRect(0, 0, w, h); g.fillStyle = '#d93a3a'; for (let x = 0; x < w; x += 16) g.fillRect(x, 0, 8, h); g.fillStyle = '#ffc23c'; g.fillRect(0, h - 5, w, 5); },
		cuerpo_fieltro_arcade: (g, w, h) => { g.fillStyle = '#2b1f4a'; g.fillRect(0, 0, w, h); const cols = ['#ff4fa3', '#3fe0ff', '#ffe14d', '#7cff6b']; for (let i = 0; i < 26; i++) { g.fillStyle = cols[i % 4]; g.fillRect((i * 37) % w, (i * 23) % h, 6, 6); } },
		cuerpo_retal_de_campeon: (g, w, h) => { const cols = ['#e3b23c', '#f4d27a', '#c98f1c', '#fff0b0']; for (let y = 0; y < h; y += 16) for (let x = 0; x < w; x += 21) { g.fillStyle = cols[(x / 21 + y / 16) % 4 | 0]; g.fillRect(x, y, 21, 16); } g.strokeStyle = '#8a5a10'; g.setLineDash([3, 2]); for (let y = 0; y < h; y += 16) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); } },
	}[id];
	BODY_TEX[id] = draw ? canvasTex(64, 64, draw) : null;
	return BODY_TEX[id];
}
const lam = (c, o) => new THREE.MeshLambertMaterial(Object.assign({ color: c }, o || {}));
// Construye el accesorio de una ranura y lo cuelga de su articulación. Devuelve el grupo (para animarlo).
function buildAccessory(m, id) {
	const g = new THREE.Group(), j = m.j;
	const mesh = (geo, mat, x, y, z) => { const o = new THREE.Mesh(geo, mat); o.position.set(x, y, z); o.castShadow = true; g.add(o); return o; };
	const cap = (col, y) => mesh(new THREE.SphereGeometry(1.1, 18, 10, 0, TWO_PI, 0, Math.PI / 2), lam(col), 0, y, 0);
	let parent = j.neck;
	switch (id) {
		case 'acc_gorro_con_pompon': {
			cap('#d9454f', 1.4); mesh(new THREE.TorusGeometry(1.08, 0.2, 8, 22), lam('#fff3dc'), 0, 1.45, 0).rotation.x = Math.PI / 2;
			g.userData.pompon = mesh(new THREE.SphereGeometry(0.38, 10, 8), lam('#fff3dc'), 0, 2.6, 0);
			break;
		}
		case 'acc_diadema_de_sudor': {
			mesh(new THREE.TorusGeometry(1.08, 0.17, 8, 24), lam('#ffffff'), 0, 1.62, 0).rotation.x = Math.PI / 2 - 0.12;
			mesh(new THREE.TorusGeometry(1.1, 0.07, 6, 24), lam('#d9454f'), 0, 1.63, 0).rotation.x = Math.PI / 2 - 0.12;
			break;
		}
		case 'acc_gorra_de_visera': {
			cap('#2f6fd0', 1.38);
			const v = mesh(new THREE.CylinderGeometry(0.95, 0.95, 0.1, 18, 1, false, Math.PI * 0.75, Math.PI * 0.5), lam('#2f6fd0'), 0, 1.42, -0.5); v.scale.set(1, 1, 1.25);
			mesh(new THREE.CylinderGeometry(0.16, 0.16, 0.12, 10), lam('#fff3dc'), 0, 2.48, 0);
			break;
		}
		case 'acc_antenas_de_limpiapipas': {
			for (const sx of [-1, 1]) { const st = mesh(new THREE.CylinderGeometry(0.06, 0.06, 1.3, 6), lam('#7bd34a'), sx * 0.45, 2.75, 0); st.rotation.z = -sx * 0.3; mesh(new THREE.TorusGeometry(0.22, 0.07, 6, 14), lam('#ff4fa3'), sx * 0.66, 3.45, 0); }
			break;
		}
		case 'acc_casco_vikingo_de_fieltro': {
			cap('#8c8c96', 1.36); mesh(new THREE.TorusGeometry(1.1, 0.12, 6, 22), lam('#c89a3c'), 0, 1.4, 0).rotation.x = Math.PI / 2;
			for (const sx of [-1, 1]) { const h = mesh(new THREE.ConeGeometry(0.3, 1.3, 10), lam('#fff3dc'), sx * 1.25, 2.15, 0); h.rotation.z = -sx * 0.9; }
			break;
		}
		case 'acc_helice_de_gorro': {
			cap('#ffc23c', 1.38); mesh(new THREE.CylinderGeometry(0.06, 0.06, 0.4, 6), lam('#444'), 0, 2.62, 0);
			const pr = new THREE.Group(); pr.position.set(0, 2.82, 0); g.add(pr);
			const blade = new THREE.Mesh(new THREE.BoxGeometry(1.9, 0.06, 0.3), lam('#d9454f')); pr.add(blade);
			const b2 = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.06, 1.9), lam('#2f8fe0')); pr.add(b2);
			g.userData.prop = pr;
			break;
		}
		case 'acc_pajarita': {
			parent = j.waist;
			for (const sx of [-1, 1]) { const c = mesh(new THREE.ConeGeometry(0.28, 0.55, 4), lam('#7b4bb7'), sx * 0.3, 1.15, -0.78); c.rotation.z = sx * Math.PI / 2; }
			mesh(new THREE.SphereGeometry(0.13, 8, 6), lam('#ffc23c'), 0, 1.15, -0.8);
			break;
		}
		case 'acc_silbato_colgante': {
			parent = j.waist;
			mesh(new THREE.TorusGeometry(0.62, 0.04, 4, 20, Math.PI), lam('#fff3dc'), 0, 1.3, -0.72).rotation.z = Math.PI;
			const w = mesh(new THREE.CylinderGeometry(0.17, 0.17, 0.42, 10), lam('#ffc23c'), 0, 0.62, -0.84); w.rotation.z = Math.PI / 2;
			break;
		}
		case 'acc_munequeras': {
			g.userData.multi = [];
			for (const s of ['L', 'R']) {
				const w = new THREE.Mesh(new THREE.CylinderGeometry(0.27, 0.27, 0.32, 12), lam('#ffffff'));
				w.position.set(0, -0.7, 0); j['el' + s].add(w);
				const r = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.28, 0.08, 12), lam('#d9454f'));
				r.position.set(0, -0.7, 0); j['el' + s].add(r);
				g.userData.multi.push(w, r);
			}
			return g; // se cuelgan de los dos codos
		}
		case 'acc_mochila_mini': {
			parent = j.waist;
			mesh(new THREE.BoxGeometry(1.5, 1.3, 0.6), lam('#4bae6e'), 0, 0.6, 0.95);
			mesh(new THREE.BoxGeometry(1.2, 0.5, 0.25), lam('#3a8a55'), 0, 0.3, 1.32);
			mesh(new THREE.CylinderGeometry(0.2, 0.2, 0.06, 12), lam('#ffc23c'), 0.4, 0.95, 1.27).rotation.x = Math.PI / 2;
			break;
		}
		case 'acc_cinturon_de_botones': {
			parent = j.hips;
			mesh(new THREE.BoxGeometry(2.08, 0.28, 1.48), lam('#6b3f22'), 0, 0.55, 0);
			for (let i = 0; i < 6; i++) { const a = -0.75 + i * 0.3; const b = mesh(new THREE.CylinderGeometry(0.11, 0.11, 0.06, 10), lam(['#d9454f', '#ffc23c', '#2f8fe0'][i % 3]), a, 0.55, -0.76); b.rotation.x = Math.PI / 2; }
			break;
		}
		default: return null;
	}
	parent.add(g);
	return g;
}
// Aplica el equipo del perfil a un modelo (jugador en el campo o maniquí del vestidor).
function dressBlandito(m, equip) {
	if (!m || !equip) return;
	if (m.cos) for (const g of m.cos) { if (g.userData.multi) g.userData.multi.forEach((o) => o.parent && o.parent.remove(o)); if (g.parent) g.parent.remove(g); }
	m.cos = [];
	const tex = bodyTexture(equip.cuerpo);
	m.mats.cloth.map = tex; m.mats.cloth.color.set(tex ? '#ffffff' : CLOTH.main); m.mats.cloth.needsUpdate = true;
	m.mats.cloth2.map = tex; m.mats.cloth2.color.set(tex ? '#c8c0b4' : CLOTH.second); m.mats.cloth2.needsUpdate = true;
	m.baseFace = COS_FACE[equip.rostro] || null;
	m.faceKind = '';
	for (const slot of ['cabeza', 'cuello', 'munecas', 'espalda', 'cintura']) { const g = equip[slot] && buildAccessory(m, equip[slot]); if (g) m.cos.push(g); }
	m.trail = equip.efecto || null;
	m.cele = equip.celebracion || null;
}
// Alta legibilidad: contorno del color del equipo en cabeza y tronco (Config.Kits.HighLegibilityOutline).
function addOutline(m) {
	const T = C.Teams[m.team], w = C.Kits.HighLegibilityOutline;
	const mat = new THREE.MeshBasicMaterial({ color: T.color, side: THREE.BackSide });
	const head = new THREE.Mesh(new THREE.SphereGeometry(1.05 + w * 1.6, 14, 10), mat); head.position.set(0, 1.2, 0); m.j.neck.add(head);
	const torso = new THREE.Mesh(new THREE.BoxGeometry(2.2 + w * 3, 1.2 + w * 3, 1.4 + w * 3), mat); torso.position.set(0, 0.6, 0); m.j.waist.add(torso);
	m.outline = [head, torso];
}

// ── Celebraciones de gol (3,0 s, DOC 12) como clips de acción ─────────────────
ANIM.Clips['C-BRAZOS'] = { name: 'Brazos al Cielo', duration: 3, blend: [0.12, 0.25], layer: 'Accion', type: 'UnaVez' };
ANIM.Clips['C-AVION'] = { name: 'Avioncito', duration: 3, blend: [0.12, 0.25], layer: 'Accion', type: 'UnaVez' };
ANIM.Clips['C-GUSANO'] = { name: 'Gusano', duration: 3, blend: [0.12, 0.25], layer: 'Accion', type: 'UnaVez' };
ANIM.Clips['C-DESMAYO'] = { name: 'Desmayo Teatral', duration: 3, blend: [0.08, 0.3], layer: 'Accion', type: 'UnaVez' };
CLIPS['C-BRAZOS'] = (t) => { const j = Math.abs(Math.sin(t * 6.5)); return P({ shL: [3.0, 0, 0.35], shR: [3.0, 0, -0.35], elL: [-0.2, 0, 0], elR: [-0.2, 0, 0], waist: [-0.15, 0, 0], neck: [-0.35, 0, 0], knL: [0.5 * (1 - j), 0, 0], knR: [0.5 * (1 - j), 0, 0], hipL: [0.3 * (1 - j), 0, 0], hipR: [0.3 * (1 - j), 0, 0], y: j * 1.6 - 0.3 }); };
CLIPS['C-AVION'] = (t) => { const s = Math.sin(t * 2.4); return P({ shL: [0.1, 0, 1.55], shR: [0.1, 0, -1.55], waist: [0.35, 0, s * 0.45], hips: [0, s * 0.6, 0], neck: [-0.25, 0, -s * 0.2], hipL: [0.4, 0, 0], hipR: [-0.3, 0, 0], knL: [0.5, 0, 0], y: -0.2 }); };
CLIPS['C-GUSANO'] = (t) => { const s = Math.sin(t * 9), c = Math.cos(t * 9); return P({ hipL: [1.4, 0, 0], hipR: [1.4, 0, 0], knL: [1.6, 0, 0], knR: [1.6, 0, 0], waist: [0.9 + s * 0.35, 0, 0], neck: [-0.6 - c * 0.3, 0, 0], shL: [1.2 + c * 0.6, 0, 0.3], shR: [1.2 - c * 0.6, 0, -0.3], y: -1.5 + s * 0.2 }); };
CLIPS['C-DESMAYO'] = (t, d) => { const p = ease(t / 0.6), k = Math.sin(t * 30) * 0.06 * (t > 0.6 ? Math.max(0, 1 - (t - 0.6) * 2) : 0); return P({ hips: [-1.35 * p, 0, 0], waist: [-0.1, 0, 0], shL: [0.2, 0, 1.4 * p + k], shR: [0.2, 0, -1.4 * p - k], neck: [-0.3 * p, 0, 0], y: -1.9 * p }); };
const CELE_CLIP = { cele_brazos_al_cielo: 'C-BRAZOS', cele_avioncito: 'C-AVION', cele_gusano: 'C-GUSANO', cele_desmayo_teatral: 'C-DESMAYO' };

// ── Estelas (ranura «efecto»): partículas al correr ──────────────────────────
const TRAIL = {
	efx_confeti_de_retales: { cols: ['#d9454f', '#ffc23c', '#2f8fe0', '#4bae6e', '#ff4fa3'], geo: 'plane', size: 0.5, rise: 2, life: 0.9, grav: 6 },
	efx_pelusa: { cols: ['#ffffff', '#f2ece0'], geo: 'sphere', size: 0.55, rise: 1.5, life: 1.0, grav: -1, alpha: 0.75 },
	efx_burbujas: { cols: ['#bfeaff', '#e4f7ff'], geo: 'sphere', size: 0.45, rise: 4, life: 1.3, grav: -3, alpha: 0.5 },
	efx_botones_saltarines: { cols: ['#96643a', '#d9454f', '#2f8fe0'], geo: 'disc', size: 0.4, rise: 7, life: 1.0, grav: 22 },
	efx_fuegos_de_fieltro: { cols: ['#ff7a2e', '#ffc23c', '#d9454f'], geo: 'sphere', size: 0.5, rise: 5, life: 0.7, grav: -4, alpha: 0.85 },
};
Object.assign(View.prototype, {
	buildCosmetics(sim) {
		const prof = Profile.data;
		this.trailParts = [];
		const geos = { plane: new THREE.PlaneGeometry(1, 1), sphere: new THREE.SphereGeometry(0.5, 6, 5), disc: new THREE.CylinderGeometry(0.5, 0.5, 0.2, 8) };
		this.trailGeos = geos;
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			if (prof && prof.settings.legible) addOutline(m);
			if (p.human && prof) dressBlandito(m, prof.equip);
		}
	},
	spawnTrail(m, kind) {
		const T = TRAIL[kind];
		if (!T || this.trailParts.length > 60) return;
		const mat = new THREE.MeshBasicMaterial({ color: T.cols[(Math.random() * T.cols.length) | 0], transparent: true, opacity: T.alpha || 1, side: THREE.DoubleSide, depthWrite: false });
		const o = new THREE.Mesh(this.trailGeos[T.geo], mat);
		o.scale.setScalar(T.size * (0.7 + Math.random() * 0.6));
		o.position.set(m.root.position.x + (Math.random() - 0.5) * 1.6, m.root.position.y + 0.6 + Math.random(), m.root.position.z + (Math.random() - 0.5) * 1.6);
		o.rotation.set(Math.random() * 3, Math.random() * 3, 0);
		this.scene.add(o);
		this.trailParts.push({ o, vy: T.rise * (0.6 + Math.random() * 0.8), vx: (Math.random() - 0.5) * 2, vz: (Math.random() - 0.5) * 2, life: T.life, t: 0, grav: T.grav, a0: T.alpha || 1 });
	},
	updateCosmetics(dt) {
		const sim = this.sim;
		if (!this.trailParts) return;
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m || !m.cos) continue;
			for (const g of m.cos) {
				if (g.userData.pompon) g.userData.pompon.position.y = 2.6 + Math.abs(Math.sin(this.t * 9)) * Math.min(0.35, p.speed * 0.03);
				if (g.userData.prop) g.userData.prop.rotation.y += dt * (2 + p.speed * 2.2);
			}
			if (m.trail && p.speed > 7 && p.y < 1 && Math.random() < dt * (p.sprinting ? 26 : 14)) this.spawnTrail(m, m.trail);
		}
		for (let i = this.trailParts.length - 1; i >= 0; i--) {
			const q = this.trailParts[i];
			q.t += dt; q.vy -= q.grav * dt;
			q.o.position.x += q.vx * dt; q.o.position.y = Math.max(0.15, q.o.position.y + q.vy * dt); q.o.position.z += q.vz * dt;
			q.o.rotation.x += dt * 3;
			q.o.material.opacity = q.a0 * (1 - q.t / q.life);
			if (q.t >= q.life) { this.scene.remove(q.o); q.o.material.dispose(); this.trailParts.splice(i, 1); }
		}
	},
});

// ── Maniquí del vestidor: un Blandito girando en un lienzo propio ─────────────
const Mannequin = {
	renderer: null, scene: null, camera: null, m: null, canvas: null, raf: 0, yaw: 0.4, celeT: -9,
	mount(host) {
		if (!this.renderer) {
			this.canvas = document.createElement('canvas'); this.canvas.className = 'manikin';
			try { this.renderer = new THREE.WebGLRenderer({ canvas: this.canvas, antialias: true, alpha: true }); } catch (e) { this.renderer = null; return; }
			this.renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
			this.scene = new THREE.Scene();
			this.scene.add(new THREE.HemisphereLight('#fff7e8', '#8a7a60', 0.9));
			const sun = new THREE.DirectionalLight('#ffffff', 0.7); sun.position.set(-4, 10, -6); this.scene.add(sun);
			this.camera = new THREE.PerspectiveCamera(30, 1, 0.1, 100);
			this.camera.position.set(0, 4.6, -15); this.camera.lookAt(0, 3.4, 0);
			const disc = new THREE.Mesh(new THREE.CylinderGeometry(3.2, 3.4, 0.4, 32), new THREE.MeshLambertMaterial({ color: '#c8323a' }));
			disc.position.y = -0.2; this.scene.add(disc);
			const fake = { patterns: { A: patternTex('A'), B: patternTex('B') } };
			this.m = View.prototype.makeBlandito.call(fake, { team: 'A', isBot: false });
			this.m.ring.visible = false;
			this.scene.add(this.m.root);
			let drag = null;
			this.canvas.addEventListener('pointerdown', (e) => { drag = e.clientX; });
			window.addEventListener('pointerup', () => { drag = null; });
			this.canvas.addEventListener('pointermove', (e) => { if (drag !== null) { this.yaw += (e.clientX - drag) * 0.012; drag = e.clientX; } });
		}
		host.appendChild(this.canvas);
		this.resize();
		this.dress(Profile.data.equip);
		cancelAnimationFrame(this.raf);
		let last = performance.now();
		const loop = (now) => {
			if (!this.canvas.isConnected) return;
			this.raf = requestAnimationFrame(loop);
			const dt = Math.min(0.05, (now - last) / 1000); last = now;
			this.frame(dt);
		};
		this.raf = requestAnimationFrame(loop);
	},
	resize() { if (!this.renderer) return; const r = this.canvas.parentElement.getBoundingClientRect(); const w = Math.max(120, r.width), h = Math.max(160, r.height); this.renderer.setSize(w, h, false); this.camera.aspect = w / h; this.camera.updateProjectionMatrix(); },
	dress(equip) { if (this.m) { dressBlandito(this.m, equip); } },
	celebrate() { this.celeT = 0; },
	frame(dt) {
		const m = this.m, t = performance.now() / 1000;
		if (!m) return;
		this.yaw += dt * 0.35;
		m.root.rotation.y = this.yaw;
		const pose = {};
		const cl = this.celeT >= 0 && this.celeT < 3 ? CELE_CLIP[m.cele] : null;
		if (cl) { this.celeT += dt; blendInto(pose, clipPose(cl, this.celeT), 1); } else { this.celeT = -9; blendInto(pose, clipPose('A-01', t % 2.4), 1); }
		for (const name of JOINTS) {
			const c = pose[name] || [0, 0, 0], g = m.j[name];
			if (name === 'shL' || name === 'shR' || name === 'hipL' || name === 'hipR') g.rotation.set(c[0], c[1], -c[2]);
			else if (name === 'elL' || name === 'elR' || name === 'knL' || name === 'knR') g.rotation.set(-c[0], 0, 0);
			else if (name === 'anL' || name === 'anR') g.rotation.set(c[0], 0, 0);
			else g.rotation.set(-c[0], c[1], c[2]);
		}
		m.flip.position.y = 3 + (pose.y || 0);
		for (const g of m.cos || []) { if (g.userData.pompon) g.userData.pompon.position.y = 2.6 + Math.abs(Math.sin(t * 4)) * 0.12; if (g.userData.prop) g.userData.prop.rotation.y += dt * 4; }
		const kind = m.baseFace || 'sonrisa';
		if (m.faceKind !== kind) { m.faceKind = kind; m.faceMat.map = faceTexture(kind, false); m.faceMat.needsUpdate = true; }
		this.renderer.render(this.scene, this.camera);
	},
};
