// ═══════════════════════════════════════════════════════════════════════════
// Render 3D (three.js r128): estadio, campo, Blanditos de trapo, balón, porterías, público y cámara
// ═══════════════════════════════════════════════════════════════════════════
const CLOTH = { main: '#e2cda0', second: '#c4ac80', ink: '#2a2420' };
const SKINS = {
	Playa: { sky: '#9fe7f5', fog: '#c4f0f6', ground: '#f4d9a0', sun: 0.75, amb: 0.62, trim: ['#ff7a59', '#fff3dc'] },
	Nieve: { sky: '#cfe8f7', fog: '#e4f1fa', ground: '#f3f7fb', sun: 0.7, amb: 0.7, trim: ['#d9454f', '#fff3dc'] },
	Tejado: { sky: '#1e2240', fog: '#272c52', ground: '#2b2f55', sun: 0.7, amb: 0.95, trim: ['#ff4fa3', '#3fe0ff'] },
	// [U-06] Estadios nuevos del modo arcade.
	Luna: { sky: '#10122c', fog: '#1a1d40', ground: '#9a9eab', sun: 0.85, amb: 0.8, trim: ['#7ad3ff', '#e6e8f0'], grass: ['#8fd19e', '#7cc28d'] },
	Volcan: { sky: '#ff9a6a', fog: '#ffb48a', ground: '#5a3a44', sun: 0.9, amb: 0.7, trim: ['#ff5a46', '#ffbe50'], grass: ['#5fcf7a', '#4dbd69'] },
	Disco: { sky: '#2a1450', fog: '#3a1f66', ground: '#1d1238', sun: 0.65, amb: 1.0, trim: ['#ff4fa3', '#ffcd46'], grass: ['#58d68d', '#46c47c'] },
};
const CROWD_COLORS = ['#c8323a', '#ffc23c', '#2e5e8c', '#4bae6e', '#fff3dc', '#e8483b', '#2f8fe0', '#ff7a59'];

function canvasTex(w, h, draw) {
	const c = document.createElement('canvas');
	c.width = w; c.height = h;
	draw(c.getContext('2d'), w, h);
	const t = new THREE.CanvasTexture(c);
	t.anisotropy = 4;
	return t;
}
const ballTexture = () => canvasTex(512, 256, (g, w, h) => {
	g.fillStyle = '#fff3dc'; g.fillRect(0, 0, w, h);
	const cols = ['#c8323a', '#ffc23c', '#2e5e8c', '#4bae6e'];
	for (let i = 0; i < 8; i++) { g.fillStyle = cols[i % 4]; g.fillRect((i * w) / 8, 0, w / 8, h); }
	g.fillStyle = 'rgba(255,243,220,.55)'; g.fillRect(0, h * 0.34, w, h * 0.32);
	g.strokeStyle = '#2a2420'; g.lineWidth = 3; g.setLineDash([9, 7]);
	for (let i = 0; i < 8; i++) { g.beginPath(); g.moveTo((i * w) / 8, 0); g.lineTo((i * w) / 8, h); g.stroke(); }
	g.beginPath(); g.moveTo(0, h * 0.34); g.lineTo(w, h * 0.34); g.moveTo(0, h * 0.66); g.lineTo(w, h * 0.66); g.stroke();
	g.setLineDash([]); g.fillStyle = '#2a2420';
	for (let i = 0; i < 8; i++) { g.beginPath(); g.arc((i * w) / 8 + w / 16, h / 2, 6, 0, TWO_PI); g.fill(); }
});
function patternTex(team) {
	const T = C.Teams[team];
	return canvasTex(128, 96, (g, w, h) => {
		g.fillStyle = T.color; g.fillRect(0, 0, w, h);
		g.fillStyle = 'rgba(255,255,255,.92)';
		if (T.pattern === 'Rayas') for (let y = 10; y < h; y += 24) g.fillRect(0, y, w, 9);
		else for (let y = 14; y < h; y += 26) for (let x = (y / 26) % 2 ? 12 : 28; x < w; x += 32) { g.beginPath(); g.arc(x, y, 7, 0, TWO_PI); g.fill(); }
		g.strokeStyle = 'rgba(0,0,0,.25)'; g.lineWidth = 3; g.strokeRect(1.5, 1.5, w - 3, h - 3);
	});
}
function gridLines(w, h, step, color, opacity) {
	const pts = [];
	for (let x = 0; x <= w + 1e-6; x += step) pts.push(x - w / 2, -h / 2, 0, x - w / 2, h / 2, 0);
	for (let y = 0; y <= h + 1e-6; y += step) pts.push(-w / 2, y - h / 2, 0, w / 2, y - h / 2, 0);
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
	return new THREE.LineSegments(g, new THREE.LineBasicMaterial({ color, transparent: true, opacity }));
}

class View {
	constructor(canvas) {
		this.canvas = canvas;
		this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
		this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.6)); // más fluido en pantallas densas
		this.renderer.shadowMap.enabled = true;
		this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
		this.scene = new THREE.Scene();
		this.camera = new THREE.PerspectiveCamera(C.Camera.FOV, 16 / 9, 0.5, 900);
		this.camMode = 'follow';
		this.yaw = 0; this.pitch = -35; this.camPos = new THREE.Vector3(0, 30, 60); this.camLook = new THREE.Vector3();
		this.models = new Map(); this.sim = null; this.t = 0; this.shake = 0; this.confetti = []; this.flash = 0;
		this.camera.position.copy(this.camPos);
		this.resize();
	}
	resize() {
		const w = this.canvas.clientWidth || window.innerWidth, h = this.canvas.clientHeight || window.innerHeight;
		this.renderer.setSize(w, h, false);
		this.camera.aspect = w / h;
		// En pantallas verticales sube el FOV vertical para mantener el ancho de la escena.
		this.camera.fov = h > w ? C.Camera.FOV * Math.min(1.7, (16 / 9) / (w / h)) : C.Camera.FOV;
		this.camera.updateProjectionMatrix();
		this.w = w; this.h = h;
	}

	// ── Construcción de la escena ───────────────────────────────────────
	build(sim) {
		this.sim = sim;
		sim.on((k, d) => this.onSimEvent(k, d));
		const sc = this.scene;
		while (sc.children.length) sc.remove(sc.children[0]);
		this.models.clear();
		const skin = SKINS[sim.opts.stadium];
		const st = C.Stadiums[sim.opts.stadium];
		sc.background = new THREE.Color(skin.sky);
		const big = Math.max(1, KX);
		sc.fog = new THREE.Fog(skin.fog, 160 * big, 520 * big);
		this.camera.far = 900 * big + 200; this.camera.updateProjectionMatrix();
		sc.add(new THREE.HemisphereLight(skin.sky, skin.ground, skin.amb));
		const sun = new THREE.DirectionalLight('#fff6e0', skin.sun);
		sun.position.set(-50, 110, 70);
		sun.castShadow = true;
		this.shadowFollow = KX > 1; // en campos grandes la sombra sigue a la acción (ventana de ±110 studs)
		sun.shadow.mapSize.set(this.shadowFollow ? 3072 : 2048, this.shadowFollow ? 3072 : 2048);
		const sh = sun.shadow.camera;
		if (this.shadowFollow) { sh.left = -115; sh.right = 115; sh.top = 85; sh.bottom = -85; } else { sh.left = -85; sh.right = 85; sh.top = 60; sh.bottom = -60; }
		sh.near = 10; sh.far = 340;
		sun.shadow.bias = -0.0006;
		sc.add(sun); sc.add(sun.target);
		this.sun = sun; this.sunFocus = new THREE.Vector3();
		this.buildGround(skin, st);
		this.buildField(sim.opts.stadium, st);
		this.buildWalls(skin);
		this.buildGoals();
		this.buildBenches();
		this.buildCrowd(skin);
		this.buildScenery(sim.opts.stadium, st);
		this.buildStructures(sim.opts.stadium);
		this.buildBall();
		this.buildActors();
		this.buildFX();
		this.buildArcade(sim); // [U-06] estadios nuevos, obstáculos, estelas, auras
		this.buildCosmetics(sim); // vestidor del jugador y alta legibilidad
	}
	buildGround(skin) {
		const g = new THREE.Mesh(new THREE.PlaneGeometry(900 * Math.max(1, KX), 700 * Math.max(1, KX)), new THREE.MeshLambertMaterial({ color: skin.ground }));
		g.rotation.x = -Math.PI / 2; g.position.y = -0.05; g.receiveShadow = true;
		this.scene.add(g);
	}
	buildField(name, st) {
		const PPS = Math.min(14, 4096 / (2 * HL)); // píxeles por stud (la textura nunca pasa de 4096 px)
		const tex = canvasTex(Math.round(2 * HL * PPS), Math.round(2 * HW * PPS), (g, w, h) => {
			const bands = Math.max(10, Math.round((2 * HL) / 11.2 / 2) * 2);
			const gr = (SKINS[name] && SKINS[name].grass) || ['#52b874', '#5cc47f']; // césped más vivo y saturado
			for (let i = 0; i < bands; i++) { g.fillStyle = gr[i % 2]; g.fillRect((i * w) / bands, 0, w / bands, h); }
			// Fieltro: motas.
			for (let i = 0; i < 9000 * KX * KX; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,255,255,.035)' : 'rgba(0,0,0,.035)'; g.fillRect(Math.random() * w, Math.random() * h, 2, 2); }
			const S = (v) => v * PPS, cx = w / 2, cy = h / 2;
			if (name === 'Nieve') {
				const el = st.elements[0];
				const gr = g.createRadialGradient(cx, cy, 0, cx, cy, S(el.radius));
				gr.addColorStop(0, 'rgba(155,211,242,.95)'); gr.addColorStop(0.85, 'rgba(155,211,242,.85)'); gr.addColorStop(1, 'rgba(155,211,242,.0)');
				g.fillStyle = gr; g.beginPath(); g.arc(cx, cy, S(el.radius), 0, TWO_PI); g.fill();
				g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = 3;
				for (let k = 0; k < 9; k++) { g.beginPath(); g.moveTo(cx + (Math.random() - 0.5) * S(30), cy + (Math.random() - 0.5) * S(24)); g.lineTo(cx + (Math.random() - 0.5) * S(30), cy + (Math.random() - 0.5) * S(24)); g.stroke(); }
			}
			if (name === 'Playa') {
				g.fillStyle = 'rgba(95,211,201,.22)';
				g.fillRect(0, 0, w, S(8)); g.fillRect(0, h - S(8), w, S(8));
				g.strokeStyle = 'rgba(255,255,255,.35)'; g.lineWidth = 2; g.setLineDash([10, 10]);
				g.beginPath(); g.moveTo(0, S(8)); g.lineTo(w, S(8)); g.moveTo(0, h - S(8)); g.lineTo(w, h - S(8)); g.stroke(); g.setLineDash([]);
			}
			g.strokeStyle = BRAND.CremaHilo; g.lineWidth = S(0.55); g.lineCap = 'round';
			g.strokeRect(S(0.3), S(0.3), w - S(0.6), h - S(0.6));
			g.beginPath(); g.moveTo(cx, 0); g.lineTo(cx, h); g.stroke();
			g.beginPath(); g.arc(cx, cy, S(F.CenterCircleRadius), 0, TWO_PI); g.stroke();
			g.fillStyle = BRAND.CremaHilo; g.beginPath(); g.arc(cx, cy, S(0.8), 0, TWO_PI); g.fill();
			for (const sx of [0, 1]) {
				const x0 = sx ? w - S(F.AreaDepth) : 0;
				g.strokeRect(x0, cy - S(F.AreaWidth / 2), S(F.AreaDepth), S(F.AreaWidth));
				g.strokeRect(sx ? w - S(2) : 0, cy - S(F.GoalWidth / 2), S(2), S(F.GoalWidth));
			}
			g.fillStyle = 'rgba(255,243,220,.5)'; g.font = `bold ${S(5)}px Fredoka, sans-serif`; g.textAlign = 'center';
			g.save(); g.translate(S(F.AreaDepth + 4), cy); g.rotate(-Math.PI / 2); g.fillText(C.Teams.A.name.toUpperCase(), 0, 0); g.restore();
			g.save(); g.translate(w - S(F.AreaDepth + 4), cy); g.rotate(Math.PI / 2); g.fillText(C.Teams.B.name.toUpperCase(), 0, 0); g.restore();
		});
		const m = new THREE.Mesh(new THREE.PlaneGeometry(2 * HL, 2 * HW), new THREE.MeshLambertMaterial({ map: tex, emissive: '#000000' }));
		m.rotation.x = -Math.PI / 2; m.receiveShadow = true;
		this.fieldMesh = m; // [U-06] el campo cambia de color y late
		this.scene.add(m);
		this.hazardFx = new THREE.Group();
		this.scene.add(this.hazardFx);
	}
	buildWalls(skin) {
		const R = 3, len = 8, cols = skin.trim;
		const wallGroup = new THREE.Group();
		const mats = cols.map((c) => new THREE.MeshLambertMaterial({ color: c }));
		const mkTube = (x, z, alongX, l, i) => {
			const m = new THREE.Mesh(new THREE.CylinderGeometry(R, R, l, 14), mats[i % 2]);
			m.position.set(x, R, z);
			if (alongX) m.rotation.z = Math.PI / 2; else m.rotation.x = Math.PI / 2;
			m.castShadow = true; m.receiveShadow = true;
			wallGroup.add(m);
		};
		for (const sz of [-1, 1]) for (let i = 0; i < Math.round((2 * HL) / len); i++) mkTube(-HL + len * (i + 0.5), sz * (HW + R), true, len, i);
		for (const sx of [-1, 1]) {
			const segLen = HW - GW; // desde el poste hasta la esquina
			for (const sz of [-1, 1]) for (let i = 0; i < Math.round(segLen / len); i++) mkTube(sx * (HL + R), sz * (GW + (i + 0.5) * (segLen / Math.round(segLen / len))), false, segLen / Math.round(segLen / len), i + (sx > 0 ? 1 : 0));
		}
		for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
			const s = new THREE.Mesh(new THREE.SphereGeometry(R, 12, 10), mats[0]);
			s.position.set(sx * (HL + R), R, sz * (HW + R)); wallGroup.add(s);
		}
		this.scene.add(wallGroup);
	}
	buildGoals() {
		this.goalGroups = {};
		const post = new THREE.MeshLambertMaterial({ color: BRAND.CremaHilo }), red = new THREE.MeshLambertMaterial({ color: BRAND.RojoTrapo });
		const net = new THREE.Group();
		const D = F.GoalNetDepth, H = F.GoalHeight;
		for (const sx of [-1, 1]) {
			const g = new THREE.Group();
			const cyl = (r, l, mat) => new THREE.Mesh(new THREE.CylinderGeometry(r, r, l, 10), mat);
			for (const sz of [-1, 1]) {
				const p = cyl(F.PostThickness / 2, H, post); p.position.set(sx * HL, H / 2, sz * GW); p.castShadow = true; g.add(p);
				const b = cyl(F.PostThickness / 2 + 0.05, 1.6, red); b.position.set(sx * HL, 4, sz * GW); g.add(b);
				const b2 = cyl(F.PostThickness / 2 + 0.05, 1.6, red); b2.position.set(sx * HL, 9, sz * GW); g.add(b2);
				const back = cyl(0.25, H, post); back.position.set(sx * (HL + D), H / 2, sz * GW); g.add(back);
			}
			const bar = cyl(F.PostThickness / 2, F.GoalWidth, post); bar.rotation.x = Math.PI / 2; bar.position.set(sx * HL, H, 0); g.add(bar);
			const bar2 = cyl(0.25, F.GoalWidth, post); bar2.rotation.x = Math.PI / 2; bar2.position.set(sx * (HL + D), H, 0); g.add(bar2);
			// Redes: cuadrícula + velo translúcido.
			const back = gridLines(F.GoalWidth, H, 1.25, '#ffffff', 0.55); back.rotation.y = Math.PI / 2; back.position.set(sx * (HL + D), H / 2, 0); g.add(back);
			const veil = new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.07, side: THREE.DoubleSide, depthWrite: false });
			const vb = new THREE.Mesh(new THREE.PlaneGeometry(F.GoalWidth, H), veil); vb.rotation.y = Math.PI / 2; vb.position.copy(back.position); g.add(vb);
			for (const sz of [-1, 1]) {
				const side = gridLines(D, H, 1.25, '#ffffff', 0.45); side.position.set(sx * (HL + D / 2), H / 2, sz * GW); g.add(side);
				const vs = new THREE.Mesh(new THREE.PlaneGeometry(D, H), veil); vs.position.copy(side.position); g.add(vs);
			}
			const top = gridLines(D, F.GoalWidth, 1.25, '#ffffff', 0.45); top.rotation.x = Math.PI / 2; top.rotation.z = Math.PI / 2; top.position.set(sx * (HL + D / 2), H, 0); g.add(top);
			net.add(g);
			(this.goalGroups = this.goalGroups || {})[sx] = g; // [U-06] la portería móvil desplaza y estrecha cada una
		}
		this.scene.add(net);
	}
	buildBenches() {
		for (const [team, sx] of [['A', -1], ['B', 1]]) {
			const T = C.Teams[team];
			const g = new THREE.Group();
			const seat = new THREE.Mesh(new THREE.BoxGeometry(17, 0.9, 3), new THREE.MeshLambertMaterial({ color: T.dark }));
			seat.position.set(0, 1.6, 0); seat.castShadow = true; g.add(seat);
			const back = new THREE.Mesh(new THREE.BoxGeometry(17, 3.2, 0.6), new THREE.MeshLambertMaterial({ color: T.color }));
			back.position.set(0, 3.4, 1.7); g.add(back);
			for (const x of [-7, 7]) { const l = new THREE.Mesh(new THREE.BoxGeometry(0.8, 1.6, 2.6), new THREE.MeshLambertMaterial({ color: '#2a2420' })); l.position.set(x, 0.8, 0); g.add(l); }
			g.position.set(sx * 11, 0, HW + 8.5);
			this.scene.add(g);
		}
	}
	buildCrowd(skin) {
		const stands = new THREE.Group();
		const mat = new THREE.MeshLambertMaterial({ color: skin.sky === '#1e2240' ? '#3a3f6b' : '#d8c9a8' });
		const seats = [];
		const tiers = 4;
		for (const sz of [-1, 1]) for (let i = 0; i < tiers; i++) {
			const b = new THREE.Mesh(new THREE.BoxGeometry(2 * HL + 20, 3 + i * 2.4, 5), mat);
			b.position.set(0, (3 + i * 2.4) / 2, sz * (HW + 14 + i * 5));
			b.receiveShadow = true;
			stands.add(b);
			for (let x = -HL - 6; x <= HL + 6; x += 2.6) seats.push({ x: x + (i % 2) * 1.3, y: 3 + i * 2.4 + 0.9, z: sz * (HW + 14 + i * 5 - 0.6) });
		}
		for (const sx of [-1, 1]) for (let i = 0; i < 3; i++) {
			const b = new THREE.Mesh(new THREE.BoxGeometry(5, 3 + i * 2.4, 2 * HW + 6), mat);
			b.position.set(sx * (HL + 18 + i * 5), (3 + i * 2.4) / 2, 0);
			stands.add(b);
			for (let z = -HW; z <= HW; z += 2.6) seats.push({ x: sx * (HL + 18 + i * 5 - 0.6), y: 3 + i * 2.4 + 0.9, z: z + (i % 2) * 1.3 });
		}
		this.scene.add(stands);
		const geo = new THREE.SphereGeometry(0.8, 8, 6);
		const fans = new THREE.InstancedMesh(geo, new THREE.MeshLambertMaterial({ color: '#ffffff' }), seats.length);
		const m4 = new THREE.Matrix4(), col = new THREE.Color();
		seats.forEach((s, i) => { m4.makeTranslation(s.x, s.y, s.z); fans.setMatrixAt(i, m4); col.set(CROWD_COLORS[(i * 7 + (i % 3)) % CROWD_COLORS.length]); fans.setColorAt(i, col); });
		fans.instanceColor.needsUpdate = true;
		this.fans = { mesh: fans, seats, m4 };
		this.scene.add(fans);
	}
	buildScenery(name) {
		const sc = this.scene;
		const dz = HW - 32; // lo que ha crecido el campo a lo ancho
		// Las instalaciones se reparten alrededor del campo: x escala con el largo, z se aparta lo que crece el ancho.
		const pt = (x, z) => [x * KX, z + (z < 0 ? -dz : dz)];
		const big = Math.max(1, KX);
		if (name === 'Playa') {
			const sea = new THREE.Mesh(new THREE.PlaneGeometry(900 * big, 260 * big), new THREE.MeshLambertMaterial({ color: '#5fd3c9', transparent: true, opacity: 0.9 }));
			sea.rotation.x = -Math.PI / 2; sea.position.set(0, 0.2, -250 * big - dz); sc.add(sea);
			const sun = new THREE.Mesh(new THREE.SphereGeometry(18 * big, 20, 14), new THREE.MeshBasicMaterial({ color: '#fff2a8' }));
			sun.position.set(-120 * big, 110 * big, -330 * big - dz); sc.add(sun);
			const palms = [[-70, -78], [70, -78], [-84, 84], [88, 80], [0, -92]];
			if (KX > 1) for (let i = 0; i < 6 * KX; i++) palms.push([-110 + (i * 220) / (6 * KX - 1), i % 2 ? -82 : 82]);
			for (const [px, pz] of palms) {
				const [x, z] = pt(px, pz);
				const trunk = new THREE.Mesh(new THREE.CylinderGeometry(1, 1.5, 22, 8), new THREE.MeshLambertMaterial({ color: '#8a5a33' }));
				trunk.position.set(x, 11, z); trunk.rotation.z = 0.12; sc.add(trunk);
				for (let i = 0; i < 6; i++) {
					const leaf = new THREE.Mesh(new THREE.ConeGeometry(2.4, 14, 5), new THREE.MeshLambertMaterial({ color: '#2f9e57' }));
					const a = (i / 6) * TWO_PI; leaf.position.set(x + Math.cos(a) * 6, 22, z + Math.sin(a) * 6); leaf.rotation.z = Math.PI / 2 + 0.6; leaf.rotation.y = -a; sc.add(leaf);
				}
			}
			for (const [px, pz, c] of [[-40, 74, '#ff7a59'], [46, 76, '#ffc23c'], [-30, -74, '#2f8fe0'], [58, -72, '#ff7a59']]) {
				const [x, z] = pt(px, pz);
				const u = new THREE.Mesh(new THREE.ConeGeometry(9, 4, 12), new THREE.MeshLambertMaterial({ color: c })); u.position.set(x, 12, z); sc.add(u);
				const p = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 12), new THREE.MeshLambertMaterial({ color: '#fff3dc' })); p.position.set(x, 6, z); sc.add(p);
			}
		} else if (name === 'Nieve') {
			const [ix, iz] = pt(-95, -62);
			const ig = new THREE.Mesh(new THREE.SphereGeometry(16, 20, 12, 0, TWO_PI, 0, Math.PI / 2), new THREE.MeshLambertMaterial({ color: '#e8f1fa' }));
			ig.position.set(ix, 0, iz); ig.castShadow = true; sc.add(ig);
			const door = new THREE.Mesh(new THREE.CylinderGeometry(4.5, 4.5, 10, 12, 1, false, 0, Math.PI), new THREE.MeshLambertMaterial({ color: '#7fb7de' }));
			door.rotation.z = Math.PI / 2; door.rotation.y = Math.PI / 2; door.position.set(ix + 14, 3, iz); sc.add(door);
			const men = [[78, -70], [-60, 80], [92, 70]];
			if (KX > 1) for (let i = 0; i < 5 * KX; i++) men.push([-100 + (i * 200) / (5 * KX - 1), i % 2 ? -76 : 76]);
			for (const [px, pz] of men) {
				const [x, z] = pt(px, pz);
				const m = new THREE.MeshLambertMaterial({ color: '#ffffff' });
				for (const [y, r] of [[3.5, 4.5], [9.2, 3.4], [13.6, 2.4]]) { const b = new THREE.Mesh(new THREE.SphereGeometry(r, 14, 10), m); b.position.set(x, y, z); b.castShadow = true; sc.add(b); }
				const nose = new THREE.Mesh(new THREE.ConeGeometry(0.5, 3, 6), new THREE.MeshLambertMaterial({ color: '#ff7a59' })); nose.rotation.x = Math.PI / 2; nose.position.set(x, 13.7, z + 3); sc.add(nose);
				const scarf = new THREE.Mesh(new THREE.TorusGeometry(2.6, 0.7, 8, 16), new THREE.MeshLambertMaterial({ color: '#d9454f' })); scarf.rotation.x = Math.PI / 2; scarf.position.set(x, 11.4, z); sc.add(scarf);
			}
			// La nevada es un volumen de 300 × 240 studs que acompaña a la cámara (en los campos grandes no se reparte por todo el campo).
			const n = 900, pos = new Float32Array(n * 3);
			for (let i = 0; i < n; i++) { pos[i * 3] = (Math.random() - 0.5) * 300; pos[i * 3 + 1] = Math.random() * 90; pos[i * 3 + 2] = (Math.random() - 0.5) * 240; }
			const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
			this.snow = new THREE.Points(g, new THREE.PointsMaterial({ color: '#ffffff', size: 1.1, transparent: true, opacity: 0.9, depthWrite: false, map: canvasTex(32, 32, (c, w, h) => { const gr = c.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.55, 'rgba(255,255,255,.9)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = gr; c.fillRect(0, 0, w, h); }) }));
			sc.add(this.snow);
		} else if (name === 'Tejado') {
			const r = mkRng(5), N = Math.round(44 * KX);
			for (let i = 0; i < N; i++) {
				const w = 14 + r() * 22, h = 30 + r() * 90, x = -260 * KX + i * 12 + r() * 6, z = -150 - r() * 60 - dz;
				const b = new THREE.Mesh(new THREE.BoxGeometry(w, h, 14), new THREE.MeshLambertMaterial({ color: '#171a33', emissive: '#0c0f22' }));
				b.position.set(x, h / 2, z); sc.add(b);
				for (let k = 0; k < 7; k++) {
					const win = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 3), new THREE.MeshBasicMaterial({ color: r() < 0.5 ? '#ffc56b' : '#3fe0ff' }));
					win.position.set(x + (r() - 0.5) * (w - 4), 6 + r() * (h - 10), z + 7.1); sc.add(win);
				}
			}
			const signs = [[-50, '#ff4fa3'], [50, '#3fe0ff']];
			if (KX > 1) for (let i = 1; i < KX * 2; i++) signs.push([-50 * KX + (i * 100 * KX) / (KX * 2), i % 2 ? '#ff4fa3' : '#3fe0ff']);
			for (const [px, c] of signs) {
				const x = signs.length > 2 ? px : px * KX;
				const s2 = new THREE.Mesh(new THREE.BoxGeometry(34, 8, 1), new THREE.MeshBasicMaterial({ color: c })); s2.position.set(x, 60, -140 - dz); sc.add(s2);
				if (sc.children.filter((o) => o.isPointLight).length < 8) { const L = new THREE.PointLight(c, 0.9, 260); L.position.set(x, 40, -100 - dz); sc.add(L); }
			}
			for (const px of [-30, 36]) { const [x, z] = pt(px, 92); const ch = new THREE.Mesh(new THREE.BoxGeometry(5, 14, 5), new THREE.MeshLambertMaterial({ color: '#5a4a52' })); ch.position.set(x, 7, z); sc.add(ch); }
			const [ax, az] = pt(-92, 70);
			const ant = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 40, 6), new THREE.MeshLambertMaterial({ color: '#cfd3e6' })); ant.position.set(ax, 20, az); sc.add(ant);
			const line = new THREE.Mesh(new THREE.BoxGeometry(120 * KX, 0.12, 0.12), new THREE.MeshBasicMaterial({ color: '#fff3dc' })); line.position.set(0, 24, 96 + dz); sc.add(line);
			for (let i = 0; i < 9 * KX; i++) { const cl = new THREE.Mesh(new THREE.PlaneGeometry(4, 6), new THREE.MeshLambertMaterial({ color: CROWD_COLORS[i % 8], side: THREE.DoubleSide })); cl.position.set(-48 * KX + i * 12, 20.6, 96 + dz); sc.add(cl); }
			const moon = new THREE.Mesh(new THREE.SphereGeometry(14 * big, 16, 12), new THREE.MeshBasicMaterial({ color: '#f3efd8' })); moon.position.set(140 * big, 160 * big, -320 * big - dz); sc.add(moon);
		}
	}
	// [Vol. III §3.23] Estructuras agarrables y cañones en las coordenadas del mapa (StadiumDefinition).
	buildStructures(name) {
		const sc = this.scene;
		const mk = (geo, color, x, y, z, opts) => { const m = new THREE.Mesh(geo, new THREE.MeshLambertMaterial(Object.assign({ color }, opts || {}))); m.position.set(x, y, z); m.castShadow = true; sc.add(m); return m; };
		for (const s of Stadium.structures(name)) {
			if (s.kind === 'FlotadorTorre') {
				mk(new THREE.CylinderGeometry(s.radius, s.radius * 1.1, 10, 18), C.Stadiums.Playa.colors ? '#f6e7c8' : '#ffffff', s.x, 5, s.z);
				const f = mk(new THREE.TorusGeometry(s.radius + 0.7, 0.7, 10, 22), '#ff7a59', s.x, 3.2, s.z);
				f.rotation.x = Math.PI / 2;
				mk(new THREE.ConeGeometry(s.radius * 1.15, 3, 18), '#5fd3c9', s.x, 11.5, s.z);
			} else if (s.kind === 'MunecoNieve') {
				mk(new THREE.SphereGeometry(s.radius, 16, 12), '#f3f7fb', s.x, s.radius, s.z);
				mk(new THREE.SphereGeometry(s.radius * 0.7, 14, 10), '#f3f7fb', s.x, s.radius * 2.4, s.z);
				const sc2 = mk(new THREE.TorusGeometry(s.radius * 0.6, 0.25, 8, 16), '#d9454f', s.x, s.radius * 1.75, s.z); sc2.rotation.x = Math.PI / 2;
				mk(new THREE.ConeGeometry(0.25, 1.2, 6), '#ff7a59', s.x, s.radius * 2.45, s.z - s.radius * 0.7).rotation.x = -Math.PI / 2;
			} else if (s.kind === 'Antena') {
				mk(new THREE.CylinderGeometry(0.25, 0.3, 9, 8), '#cfd3e6', s.x, 4.5, s.z);
				mk(new THREE.SphereGeometry(0.6, 10, 8), '#ff4fa3', s.x, 9.2, s.z, { emissive: '#ff4fa3', emissiveIntensity: 0.6 });
			} else if (s.kind === 'Chimenea') {
				mk(new THREE.BoxGeometry(s.radius * 2, 7, s.radius * 2), '#8e4a3c', s.x, 3.5, s.z);
				mk(new THREE.BoxGeometry(s.radius * 2.3, 0.6, s.radius * 2.3), '#5a4a52', s.x, 7.2, s.z);
			}
		}
		// Cañones A y B: cuerpo, chorro de 6 studs hasta la zona de aterrizaje y la diana de radio 4.
		this.cannonFx = [];
		for (const c of Stadium.cannons(name)) {
			const yaw = Math.atan2(c.dir.x, c.dir.z);
			const body = mk(new THREE.CylinderGeometry(2, 2.6, 4.5, 16), '#ff4fa3', c.origin.x, 2.2, c.origin.z, { emissive: '#3a0a22' });
			body.rotation.set(Math.PI / 2 - 0.5, yaw, 0, 'YXZ');
			const len = c.length - c.landingRadius;
			const jet = new THREE.Mesh(new THREE.PlaneGeometry(c.width, len), new THREE.MeshBasicMaterial({ color: '#9aa3c7', transparent: true, opacity: 0.22, depthWrite: false }));
			jet.rotation.set(-Math.PI / 2, yaw, 0, 'YXZ'); // tumbado y orientado del cañón a la diana
			jet.position.set(c.origin.x + c.dir.x * len / 2, 0.11, c.origin.z + c.dir.z * len / 2);
			sc.add(jet);
			const ring = new THREE.Mesh(new THREE.RingGeometry(c.landingRadius - 0.4, c.landingRadius, 32), new THREE.MeshBasicMaterial({ color: '#ffc56b', transparent: true, opacity: 0.8, side: THREE.DoubleSide, depthWrite: false }));
			ring.rotation.x = -Math.PI / 2; ring.position.set(c.target.x, 0.12, c.target.z); sc.add(ring);
			const light = mk(new THREE.SphereGeometry(0.7, 10, 8), '#550000', c.origin.x, 5.2, c.origin.z, { emissive: '#000000' });
			this.cannonFx.push({ c, body, jet, ring, light });
		}
	}
	buildBall() {
		const tex = trapoBallTexture(); // [U-06] balón de fútbol de trapo (ya no de playa)
		this.ballMesh = new THREE.Mesh(new THREE.SphereGeometry(BR, 32, 24), new THREE.MeshPhongMaterial({ map: tex, shininess: 28, specular: '#3a3a3a', emissive: '#000000' }));
		this.ballMesh.castShadow = true;
		this.scene.add(this.ballMesh);
		this.ballShadow = new THREE.Mesh(new THREE.CircleGeometry(BR * 0.95, 20), new THREE.MeshBasicMaterial({ color: '#000', transparent: true, opacity: 0.28, depthWrite: false }));
		this.ballShadow.rotation.x = -Math.PI / 2;
		this.scene.add(this.ballShadow);
	}
	buildActors() {
		this.patterns = { A: patternTex('A'), B: patternTex('B') };
		for (const p of this.sim.players) {
			const m = this.makeBlandito(p);
			this.models.set(p, m);
			this.scene.add(m.root);
		}
		this.don = this.makeDon();
		this.don.position.set(0, 0, HW + 10.5);
		this.don.rotation.y = Math.PI; // mira al campo desde el banquillo
		this.scene.add(this.don);
	}
	// Blandito articulado (hoja de modelo F-01: 6 studs, cabeza 2,1, brazo 2,2 con manopla 0,9, piernas 1,9).
	makeBlandito(p) {
		const T = C.Teams[p.team];
		const root = new THREE.Group();
		const flip = new THREE.Group(); flip.position.y = 3; root.add(flip);
		const body = new THREE.Group(); body.position.y = -3; flip.add(body);
		const cloth = new THREE.MeshLambertMaterial({ color: CLOTH.main }), cloth2 = new THREE.MeshLambertMaterial({ color: CLOTH.second });
		const teamMat = new THREE.MeshLambertMaterial({ color: T.color });
		const add = (parent, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = true; parent.add(m); return m; };
		const joint = (parent, x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); parent.add(g); return g; };
		// Cadera (lastre de arena, centro de masa a 1,9) → cintura → cuello.
		const hips = joint(body, 0, 1.9, 0);
		add(hips, new THREE.BoxGeometry(2.0, 0.8, 1.4), cloth, 0, 0.2, 0);
		const patchMat = new THREE.MeshLambertMaterial({ color: '#d8c49a' }); // parche cosido del lastre (perfil y espalda)
		add(hips, new THREE.CylinderGeometry(0.32, 0.32, 0.06, 12), patchMat, 0, 0.2, 0.71).rotation.x = Math.PI / 2;
		const waist = joint(hips, 0, 0.6, 0);
		const front = new THREE.MeshLambertMaterial({ map: this.patterns[p.team] });
		add(waist, new THREE.BoxGeometry(2.2, 1.2, 1.4), [cloth, cloth, cloth, cloth, cloth, front], 0, 0.6, 0);
		const neck = joint(waist, 0, 1.25, 0);
		add(neck, new THREE.SphereGeometry(1.05, 18, 14), cloth, 0, 1.2, 0);
		// Costura central de la cabeza (seña de identidad, §3.16).
		const seam = new THREE.Mesh(new THREE.TorusGeometry(1.06, 0.035, 4, 24, Math.PI), new THREE.MeshBasicMaterial({ color: '#8a6a4a' }));
		seam.position.set(0, 1.2, 0); seam.rotation.y = Math.PI / 2; neck.add(seam);
		const faceMat = new THREE.MeshBasicMaterial({ map: faceTexture('sonrisa', false), transparent: true });
		const face = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 1.3), faceMat);
		face.position.set(0, 1.15, -1.02); face.rotation.y = Math.PI; neck.add(face);
		if (p.isBot) { // botón cosido: los bots se distinguen a simple vista (§4.7)
			const btn = add(waist, new THREE.CylinderGeometry(0.28, 0.28, 0.12, 12), new THREE.MeshLambertMaterial({ color: '#96643a' }), -0.62, 0.9, -0.74);
			btn.rotation.x = Math.PI / 2;
		}
		const j = { hips, waist, neck };
		for (const [side, sx] of [['L', -1], ['R', 1]]) {
			const sh = joint(waist, sx * 1.35, 0.95, 0);
			add(sh, new THREE.BoxGeometry(0.44, 0.95, 0.44), cloth, 0, -0.45, 0);
			const el = joint(sh, 0, -0.9, 0);
			add(el, new THREE.BoxGeometry(0.42, 0.85, 0.42), cloth, 0, -0.4, 0);
			add(el, new THREE.SphereGeometry(0.46, 12, 10), teamMat, 0, -1.15, 0); // manopla (zona reservada al equipo)
			const deco = T.pattern === 'Rayas'
				? new THREE.Mesh(new THREE.CylinderGeometry(0.47, 0.47, 0.1, 12), new THREE.MeshLambertMaterial({ color: '#ffffff' }))
				: new THREE.Mesh(new THREE.SphereGeometry(0.13, 6, 5), new THREE.MeshLambertMaterial({ color: '#ffffff' }));
			if (T.pattern === 'Rayas') deco.position.set(0, -1.15, 0); else deco.position.set(0, -1.1, -0.4);
			el.add(deco);
			const hip = joint(hips, sx * 0.5, 0, 0);
			add(hip, new THREE.BoxGeometry(0.65, 0.85, 0.65), cloth2, 0, -0.42, 0);
			const kn = joint(hip, 0, -0.85, 0);
			add(kn, new THREE.BoxGeometry(0.6, 0.7, 0.6), cloth2, 0, -0.32, 0);
			const an = joint(kn, 0, -0.65, 0);
			add(an, new THREE.BoxGeometry(0.55, 0.4, 0.85), cloth2, 0, -0.2, -0.15);
			j['sh' + side] = sh; j['el' + side] = el; j['hip' + side] = hip; j['kn' + side] = kn; j['an' + side] = an;
		}
		// Aro del equipo bajo los pies (ayuda de lectura de la vista previa).
		const ring = new THREE.Mesh(new THREE.RingGeometry(1.5, 2.0, 24), new THREE.MeshBasicMaterial({ color: T.light, transparent: true, opacity: 0.85, side: THREE.DoubleSide, depthWrite: false }));
		ring.rotation.x = -Math.PI / 2; ring.position.y = 0.06; root.add(ring);
		return {
			root, flip, body, j, ring, faceMat, faceKind: 'sonrisa', mats: { cloth, cloth2 }, team: p.team, blinkAt: 2 + Math.random() * 3, blinkUntil: 0,
			cur: {}, loco: null, locoPrev: null, act: null, add: null, gest: null, look: 0, pulseAt: -1,
			lie: 0, lieDir: 1, spin: 0, wasDown: false, prevState: 'Erguido', prevY: 0, prevVy: 0, ev: {},
		};
	}
	// Dispara un clip de acción (capa de acción/torso) o aditivo sobre un jugador.
	playClip(p, id) {
		const m = this.models.get(p);
		const c = m && ANIM.Clips[id];
		if (!c) return;
		if (c.type === 'Aditiva') m.add = { id, t0: this.t };
		else if (c.gesture) m.gest = { id, t0: this.t };
		else m.act = { id, t0: this.t };
	}
	// [§2.21] Realce local: el cuerpo afectado se infla un 5 % durante 0,1 s (solo la capa visual).
	pulse(p) { const m = this.models.get(p); if (m) m.pulseAt = this.t; }
	onSimEvent(k, d) {
		const sim = this.sim;
		this.onArcadeEvent(k, d);
		switch (k) {
			case 'tackleStart': this.playClip(d.p, d.kind === 'Plancha' ? 'A-23' : d.kind === 'Empujon' ? 'A-21' : 'A-22'); break;
			case 'tackle': if (d.q) { this.playClip(d.q, 'A-29'); this.pulse(d.q); } break;
			case 'shove': this.playClip(d.p, 'A-24'); if (d.q) this.playClip(d.q, 'A-28'); break;
			case 'pass': this.playClip(d.p, 'A-17'); break;
			case 'grab': this.playClip(d.p, 'A-11'); break;
			case 'catapult': this.playClip(d.L, 'A-19'); break;
			case 'fall': this.pulse(d.p); break;
			case 'land': this.playClip(d.p, 'A-27'); break;
			case 'gesture': { const id = GESTURE_CLIP[d.name]; if (id) this.playClip(d.p, id); break; }
			case 'goal': {
				if (d.scorer) { const m = this.models.get(d.scorer); if (m) m.ev.gol = sim.t; }
				for (const q of sim.players) {
					if (d.own && q === d.scorer) this.playClip(q, 'A-30');
					else if (q === d.scorer && this.models.get(q) && CELE_CLIP[this.models.get(q).cele]) this.playClip(q, CELE_CLIP[this.models.get(q).cele]); // celebración del vestidor
					else if (q.team === d.team) this.playClip(q, 'A-38');
				}
				break;
			}
			case 'foul': if (d.offender) { const m = this.models.get(d.offender); if (m) m.ev.falta = sim.t; } break;
			default: break;
		}
	}
	makeDon() {
		const g = new THREE.Group();
		const k = C.DonRelleno.Height / 9;
		const pana = new THREE.MeshLambertMaterial({ color: '#8c5c36' }), clara = new THREE.MeshLambertMaterial({ color: '#cda06e' });
		const chand = new THREE.MeshLambertMaterial({ color: BRAND.AzulVaquero });
		const add = (geo, mat, x, y, z, sx, sy, sz) => { const m = new THREE.Mesh(geo, mat); m.position.set(x * k, y * k, z * k); if (sx) m.scale.set(sx, sy, sz); m.castShadow = true; g.add(m); return m; };
		add(new THREE.SphereGeometry(1, 20, 14), chand, 0, 3.6, 0, 2.3, 2.2, 2.0);
		for (const sx of [-1, 1]) {
			add(new THREE.SphereGeometry(1, 12, 10), pana, sx * 1.3, 0.65, -0.3, 0.95, 0.65, 1.1);
			add(new THREE.CylinderGeometry(0.65, 0.65, 1.7, 10), chand, sx * 1.3, 1.5, 0, 1, 1, 1);
			add(new THREE.SphereGeometry(1, 12, 10), chand, sx * 2.6, 4.0, -0.3, 0.75, 1.2, 0.75);
			add(new THREE.SphereGeometry(0.6, 10, 8), pana, sx * 3.0, 2.9, -0.5, 1, 1, 1);
			add(new THREE.SphereGeometry(0.6, 10, 8), pana, sx * 1.45, 8.1, 0.1, 1, 1, 0.5);
		}
		add(new THREE.SphereGeometry(1.7, 20, 14), pana, 0, 6.9, 0, 1, 1, 1);
		add(new THREE.SphereGeometry(0.75, 12, 10), clara, 0, 6.5, -1.5, 1, 0.8, 0.9);
		add(new THREE.SphereGeometry(0.27, 8, 6), new THREE.MeshLambertMaterial({ color: '#281e1e' }), 0, 6.75, -2.15, 1, 1, 1);
		add(new THREE.CylinderGeometry(0.3, 0.3, 0.2, 10), new THREE.MeshLambertMaterial({ color: '#191920' }), -0.65, 7.35, -1.55).rotation.x = Math.PI / 2;
		add(new THREE.CylinderGeometry(0.42, 0.42, 0.2, 10), new THREE.MeshLambertMaterial({ color: '#3c82dc' }), 0.7, 7.4, -1.5).rotation.x = Math.PI / 2;
		add(new THREE.SphereGeometry(1.6, 16, 10, 0, TWO_PI, 0, Math.PI / 2), new THREE.MeshLambertMaterial({ color: BRAND.RojoTrapo }), 0, 7.6, 0, 1, 0.9, 1);
		add(new THREE.BoxGeometry(2, 0.15, 1.2), new THREE.MeshLambertMaterial({ color: BRAND.RojoTrapo }), 0, 7.7, -1.8);
		const patch = add(new THREE.CircleGeometry(0.8, 16), new THREE.MeshBasicMaterial({ map: canvasTex(64, 64, (c, w, h) => { c.fillStyle = BRAND.CremaHilo; c.fillRect(0, 0, w, h); c.fillStyle = BRAND.RojoTrapo; c.font = 'bold 48px Fredoka, sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('R', w / 2, h / 2 + 3); }) }), 0, 3.3, -1.98);
		patch.rotation.y = Math.PI;
		add(new THREE.CylinderGeometry(0.2, 0.2, 0.8, 8), new THREE.MeshLambertMaterial({ color: BRAND.AmarilloBoton }), 0.5, 4.3, -1.9).rotation.z = Math.PI / 2;
		return g;
	}
	buildFX() {
		// Confeti.
		const n = 220;
		this.cf = { n, pos: new Float32Array(n * 3), col: new Float32Array(n * 3), vel: new Float32Array(n * 3), life: 0 };
		const g = new THREE.BufferGeometry();
		g.setAttribute('position', new THREE.BufferAttribute(this.cf.pos, 3));
		g.setAttribute('color', new THREE.BufferAttribute(this.cf.col, 3));
		this.cf.pts = new THREE.Points(g, new THREE.PointsMaterial({ size: 1.1, vertexColors: true, transparent: true, depthWrite: false }));
		this.cf.pts.visible = false; this.cf.pts.frustumCulled = false;
		this.scene.add(this.cf.pts);
		// Anillo de objetivo para el agarre y arco de lanzamiento.
		this.targetRing = new THREE.Mesh(new THREE.RingGeometry(2.2, 2.9, 28), new THREE.MeshBasicMaterial({ color: BRAND.AmarilloBoton, transparent: true, opacity: 0.9, side: THREE.DoubleSide, depthWrite: false }));
		this.targetRing.rotation.x = -Math.PI / 2; this.targetRing.visible = false; this.scene.add(this.targetRing);
		const ag = new THREE.BufferGeometry(); ag.setAttribute('position', new THREE.BufferAttribute(new Float32Array(24 * 3), 3));
		this.arc = new THREE.Line(ag, new THREE.LineDashedMaterial({ color: BRAND.AmarilloBoton, dashSize: 1.4, gapSize: 1 }));
		this.arc.visible = false; this.arc.frustumCulled = false; this.scene.add(this.arc);
		this.jets = [];
	}
	confettiAt(x, y, z, teamKey) {
		const c = this.cf, T = C.Teams[teamKey];
		const palette = [T.color, T.light, '#ffffff', '#ffc23c', '#4bae6e'].map((h) => new THREE.Color(h));
		for (let i = 0; i < c.n; i++) {
			c.pos[i * 3] = x; c.pos[i * 3 + 1] = y; c.pos[i * 3 + 2] = z;
			const a = Math.random() * TWO_PI, s = 10 + Math.random() * 30;
			c.vel[i * 3] = Math.cos(a) * s; c.vel[i * 3 + 1] = 25 + Math.random() * 40; c.vel[i * 3 + 2] = Math.sin(a) * s;
			const col = palette[i % palette.length]; c.col[i * 3] = col.r; c.col[i * 3 + 1] = col.g; c.col[i * 3 + 2] = col.b;
		}
		c.life = 2.6; c.pts.visible = true;
		c.pts.geometry.attributes.color.needsUpdate = true;
	}
	hazardVisual(kind, e, phase, jets) {
		const grp = this.hazardFx;
		while (grp.children.length) grp.remove(grp.children[0]);
		this.jets = [];
		if (!phase) return;
		const op = phase === 'warn' ? 0.28 : 0.7;
		if (kind === 'Ola') {
			for (const sz of [-1, 1]) {
				const m = new THREE.Mesh(new THREE.PlaneGeometry(2 * HL, e.bandWidth), new THREE.MeshBasicMaterial({ color: phase === 'warn' ? '#ffc23c' : '#5fd3c9', transparent: true, opacity: op, depthWrite: false }));
				m.rotation.x = -Math.PI / 2; m.position.set(0, 0.12, sz * (HW - e.bandWidth / 2)); grp.add(m);
			}
		} else if (kind === 'Canon') {
			// Aviso de 2 s: luz roja en los cañones; disparo: el chorro se ilumina (los dos a la vez).
			for (const f of this.cannonFx || []) {
				if (phase === 'warn') { f.light.material.color.set('#ff2030'); f.light.material.emissive.set('#ff2030'); }
				else {
					f.light.material.color.set('#550000'); f.light.material.emissive.set('#000000');
					const plume = f.jet.clone(); plume.material = new THREE.MeshBasicMaterial({ color: '#e6f3ff', transparent: true, opacity: 0.6, depthWrite: false }); plume.position.y = 0.3; grp.add(plume); this.jets.push(plume);
				}
			}
		}
	}

	// ── Cuadro a cuadro ─────────────────────────────────────────────────
	frame(dt, input) {
		const sim = this.sim;
		if (!sim) return;
		this.t += dt;
		this.syncActors(dt);
		this.syncBall(dt);
		this.updateFX(dt);
		this.updateArcade(dt);
		this.updateCosmetics(dt);
		this.updateCamera(dt, input);
		this.renderer.render(this.scene, this.camera);
	}
	syncActors(dt) {
		const sim = this.sim, t = this.t, b = sim.ball;
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			m.root.position.set(p.x, p.y, p.z);
			m.root.rotation.y = Math.atan2(-p.fx, -p.fz);
			const st = p.state, sp = p.speed;
			// Saltos y aterrizajes detectados por el estado (A-25, A-26).
			if (st === 'Aire' && m.prevState !== 'Aire') this.playClip(p, 'A-25');
			if (m.prevState === 'Aire' && st === 'Erguido') this.playClip(p, 'A-26');
			if (m.prevState === 'Caido' && st === 'Levantandose') this.playClip(p, p.helpedUp ? 'A-09' : (p.id % 2 ? 'A-07' : 'A-08'));
			m.prevState = st;
			// ── Capa de locomoción con mezcla entre clips ──
			const pose = {};
			let id = locomotionClip(st, sp, p.sprinting);
			if (st === 'Aire') id = null;
			if (id && (!m.loco || m.loco.id !== id)) { m.locoPrev = m.loco && { id: m.loco.id, ph: m.loco.ph }; m.loco = { id, ph: 0, t0: t }; }
			if (id) {
				const ref = id === 'A-04' ? C.Body.SprintSpeed : STRIDE_REF[id] || 0;
				const rate = ref ? clamp(sp / ref, 0.6, 1.6) : 1;
				m.loco.ph += dt * rate;
				blendInto(pose, clipPose(id, m.loco.ph), 1);
				if (m.locoPrev) {
					const w = clipWeight(id, t - m.loco.t0);
					const prev = {}; blendInto(prev, clipPose(m.locoPrev.id, m.locoPrev.ph), 1);
					const mixed = {}; blendInto(mixed, prev, 1); blendInto(mixed, pose, w);
					for (const k in mixed) pose[k] = mixed[k];
					if (w >= 1) m.locoPrev = null;
				}
			} else {
				blendInto(pose, P({ shL: [2.6, 0, 0.5], shR: [2.6, 0, -0.5], hipL: [0.6, 0, 0], hipR: [-0.3, 0, 0], knL: [0.6, 0, 0], knR: [0.4, 0, 0] }), 1); // en el aire
			}
			// ── Capa del torso: manos, abrazo y catapulta ──
			const hL = p.hands.L.kind, hR = p.hands.R.kind;
			const hug = hL === 'Balon' && hR === 'Balon';
			if (hug) blendInto(pose, clipPose('A-13', t), 1);
			else if (hL === 'Balon' || hR === 'Balon') blendInto(pose, clipPose('A-12', t), 1);
			if (!hug) {
				if (hL === 'Companero' || hL === 'Rival') blendInto(pose, P({ shL: [1.4, 0, 0.05], elL: [-0.15, 0, 0] }), 1);
				if (hR === 'Companero' || hR === 'Rival') blendInto(pose, P({ shR: [1.4, 0, -0.05], elR: [-0.15, 0, 0] }), 1);
				if (p.hands.L.seeking && hL === 'Libre') blendInto(pose, P({ shL: [1.5 + Math.sin(t * 20) * 0.06, 0, 0.05] }), 1);
				if (p.hands.R.seeking && hR === 'Libre') blendInto(pose, P({ shR: [1.5 + Math.sin(t * 20 + 1) * 0.06, 0, -0.05] }), 1);
			}
			if (st === 'Agarrado' || p.pinned) blendInto(pose, clipPose('A-14', t), 0.8);
			if (p.catapult && p.catapult.role === 'launcher') blendInto(pose, clipPose('A-18', t), 1);
			if (p.catapult && p.catapult.role === 'projectile') blendInto(pose, clipPose('A-20', t), 1);
			if (st === 'Expulsado') blendInto(pose, P({ hipL: [1.45, 0, 0], hipR: [1.45, 0, 0], knL: [1.45, 0, 0], knR: [1.45, 0, 0], shL: [1.1, 0, -0.6], shR: [1.1, 0, 0.6], elL: [-1.7, 0, 0], elR: [-1.7, 0, 0], neck: [0.25 + Math.sin(t * 0.8) * 0.05, 0, 0], y: -0.8 }), 1);
			// ── Capa de acción (sellada por el evento) ──
			if (m.act) {
				const el = t - m.act.t0, c = ANIM.Clips[m.act.id];
				const w = clipWeight(m.act.id, el);
				if (el > c.duration + (c.blend ? c.blend[1] : 0)) m.act = null; else blendInto(pose, clipPose(m.act.id, el), w);
			}
			// Gestos A-31…A-38: ceden si se usa una mano en juego.
			if (m.gest) {
				const el = t - m.gest.t0;
				const busy = sim.playing && (hL !== 'Libre' || hR !== 'Libre' || p.hands.L.seeking || p.hands.R.seeking);
				if (el > 1.2 || busy) m.gest = null; else blendInto(pose, clipPose(m.gest.id, el), clipWeight(m.gest.id, el));
			}
			// Aditivas (golpes, sacudirse): se suman encima.
			if (m.add) {
				const el = t - m.add.t0, c = ANIM.Clips[m.add.id];
				if (el > c.duration) m.add = null; else blendInto(pose, clipPose(m.add.id, el), 1, true);
			}
			// A-40: la cabeza mira al balón (±60°), con retraso.
			if (st !== 'Caido' && st !== 'Lanzado') {
				const dx = b.x - p.x, dz = b.z - p.z;
				const rel = angDiff(Math.atan2(p.fz, p.fx), Math.atan2(dz, dx));
				m.look = lerp(m.look, clamp(-rel, -1.05, 1.05), 1 - Math.exp(-5 * dt));
				const n = pose.neck || (pose.neck = [0, 0, 0]); n[1] += m.look * 0.8;
			}
			// ── Aplicar con extremidades blandas (interpolación con retardo) ──
			const kAlpha = 1 - Math.exp(-18 * dt);
			for (const name of JOINTS) {
				const target = pose[name] || [0, 0, 0];
				const cur = m.cur[name] || (m.cur[name] = [0, 0, 0]);
				for (let k = 0; k < 3; k++) cur[k] = lerp(cur[k], target[k], kAlpha);
				const g = m.j[name];
				if (name === 'shL' || name === 'shR' || name === 'hipL' || name === 'hipR') g.rotation.set(cur[0], cur[1], -cur[2]);
				else if (name === 'elL' || name === 'elR' || name === 'knL' || name === 'knR') g.rotation.set(-cur[0], 0, 0);
				else if (name === 'anL' || name === 'anR') g.rotation.set(cur[0], 0, 0);
				else if (name === 'waist' || name === 'neck' || name === 'hips') g.rotation.set(-cur[0], cur[1], cur[2]);
			}
			// ── Cuerpo: caída, voltereta del lanzado y realce local ──
			let lieTarget = 0;
			if (st === 'Caido' || st === 'Levantandose') lieTarget = st === 'Caido' ? 1 : Math.max(0, 1 - p.stateT / C.Body.GetUpAnim);
			if (st === 'Caido' && !m.wasDown) { const d = p.vx * p.fx + p.vz * p.fz; m.lieDir = d >= 0 ? -1 : 1; if (Math.abs(d) < 0.5) m.lieDir = Math.random() < 0.5 ? 1 : -1; }
			m.wasDown = st === 'Caido';
			m.lie = lerp(m.lie, lieTarget, 1 - Math.exp(-14 * dt));
			if (st === 'Lanzado') m.spin += dt * 9; else m.spin = lerp(m.spin, 0, 1 - Math.exp(-10 * dt));
			const lieAng = m.lie * (Math.PI / 2) * m.lieDir;
			m.flip.rotation.x = lieAng + (st === 'Lanzado' ? -m.spin : 0);
			const yOff = (m.cur.y = lerp(m.cur.y || 0, pose.y || 0, kAlpha));
			m.flip.position.y = lerp(3 + yOff, 0.95, m.lie);
			let sc = 1;
			if (m.pulseAt >= 0) { const e = t - m.pulseAt, P2 = C.Feedback.Pulse; if (e <= P2.duration) sc = 1 + (P2.scale - 1) * Math.sin(Math.PI * e / P2.duration); else m.pulseAt = -1; }
			m.body.scale.setScalar(sc);
			// ── Cara automática (§3.18) y parpadeo A-39 ──
			let kind = autoFace(p, m.ev, sim.t);
			if (kind === 'sonrisa' && m.baseFace) kind = m.baseFace;
			let blink = false;
			if (t >= m.blinkAt) { blink = true; if (t >= m.blinkAt + ANIM.Clips['A-39'].duration) { m.blinkAt = t + 3 + Math.random() * 2; } }
			if (kind === 'espiral' || kind === 'dormilon' || kind === 'estrellas' || kind === 'guino' || kind === 'lagrima') blink = false;
			const want = kind + (blink ? '_b' : '');
			if (want !== m.faceKind) { m.faceKind = want; m.faceMat.map = faceTexture(kind, blink); m.faceMat.needsUpdate = true; }
			m.ring.visible = st !== 'Expulsado' && p.y < 0.5;
			m.ring.material.opacity = p.human ? 1 : 0.8;
			m.root.visible = true;
			m.sx = p.x; m.sz = p.z;
		}
	}
	syncBall(dt) {
		const b = this.sim.ball, bm = this.ballMesh;
		bm.position.set(b.x, b.y, b.z);
		const sp = hyp(b.vx, b.vz);
		if (sp > 0.05) {
			const axis = new THREE.Vector3(b.vz, 0, -b.vx).normalize();
			bm.rotateOnWorldAxis(axis, (sp * dt) / BR);
		}
		if (b.curve) bm.rotateOnWorldAxis(new THREE.Vector3(0, 1, 0), dt * 22 * Math.sign(b.curve.ax * b.vz - b.curve.az * b.vx || 1)); // [U-07] efecto
		const h = Math.max(0, b.y - BR);
		this.ballShadow.position.set(b.x, 0.1, b.z);
		this.ballShadow.scale.setScalar(1 / (1 + h * 0.04));
		this.ballShadow.material.opacity = 0.3 / (1 + h * 0.06);
	}
	updateFX(dt) {
		const c = this.cf;
		if (c.life > 0) {
			c.life -= dt;
			for (let i = 0; i < c.n; i++) {
				c.vel[i * 3 + 1] -= 70 * dt;
				c.pos[i * 3] += c.vel[i * 3] * dt; c.pos[i * 3 + 1] = Math.max(0.2, c.pos[i * 3 + 1] + c.vel[i * 3 + 1] * dt); c.pos[i * 3 + 2] += c.vel[i * 3 + 2] * dt;
			}
			c.pts.geometry.attributes.position.needsUpdate = true;
			if (c.life <= 0) c.pts.visible = false;
		}
		// Público: salta más cuando hay gol o en la Recta final.
		const f = this.fans;
		if (f) {
			const excite = (this.sim.state === 'Gol' ? 1 : 0) + (this.sim.rectaFinal ? 0.4 : 0) + 0.12;
			const m4 = f.m4;
			for (let i = 0; i < f.seats.length; i += 1) {
				const s = f.seats[i];
				const y = s.y + Math.max(0, Math.sin(this.t * (3 + (i % 5) * 0.6) + i)) * excite * 1.4;
				m4.makeTranslation(s.x, y, s.z);
				f.mesh.setMatrixAt(i, m4);
			}
			f.mesh.instanceMatrix.needsUpdate = true;
		}
		if (this.snow) {
			if (KX > 1) this.snow.position.set(this.camLook.x, 0, this.camLook.z);
			const a = this.snow.geometry.attributes.position;
			for (let i = 0; i < a.count; i++) { let y = a.getY(i) - dt * (6 + (i % 5)); if (y < 0) y = 90; a.setY(i, y); }
			a.needsUpdate = true;
		}
		if (this.targetRing.visible) this.targetRing.rotation.z += dt * 2;
		for (const j of this.jets) j.material.opacity = 0.25 + 0.2 * Math.sin(this.t * 30);
		this.shake = Math.max(0, this.shake - dt * 2.5);
	}
	setArc(points) {
		if (!points) { this.arc.visible = false; return; }
		const a = this.arc.geometry.attributes.position;
		for (let i = 0; i < 24; i++) { const p = points[Math.min(i, points.length - 1)]; a.setXYZ(i, p.x, p.y, p.z); }
		a.needsUpdate = true;
		this.arc.computeLineDistances();
		this.arc.visible = true;
	}
	updateCamera(dt, input) {
		const sim = this.sim, cam = this.camera, K = C.Camera;
		const b = sim.ball;
		let pos, look;
		if (this.camMode === 'side' || !sim.human) {
			// Cámara lateral de retransmisión (Config.Camera.SideHeight / SideDistance). En el campo reglamentario enseña todo
			// el campo; en los grandes sigue al balón con la misma altura y distancia.
			if (KX > 1) {
				const tx = clamp(b.x, -(HL - 70), HL - 70), tz = clamp(b.z * 0.5, -(HW - 34), HW - 34);
				pos = new THREE.Vector3(tx, K.SideHeight * 1.25, tz + K.SideDistance * 1.3);
				look = new THREE.Vector3(tx, 0, tz - 3);
			} else {
				const tx = clamp(b.x * 0.22, -14, 14);
				pos = new THREE.Vector3(tx, K.SideHeight * 1.28, K.SideDistance * 1.32);
				look = new THREE.Vector3(tx, 0, -2);
			}
		} else {
			const p = sim.human;
			const S = K.States;
			const st = p.state === 'Caido' || p.state === 'Levantandose' ? S.Caido : p.state === 'Lanzado' ? S.Lanzado : sim.ball.holder === p ? S.ConBalon : S.Normal;
			const dist = st.distance * (input && input.camDist || 1);
			let pitchDeg = input && input.pitchOverride !== undefined ? input.pitchOverride : this.pitch;
			if (sim.ball.holder === p) pitchDeg = Math.min(pitchDeg, -46); // con el balón, cámara más alta: el balón no tapa el campo
			const pitch = pitchDeg * RAD;
			const f = { x: Math.cos(this.yaw), z: Math.sin(this.yaw) };
			let fx = p.x, fz = p.z;
			// El encuadre se desplaza un 30 % hacia el balón si está a menos de 40 studs.
			const bd = hyp(b.x - p.x, b.z - p.z);
			if (bd < K.BallFramingRange) { fx += (b.x - p.x) * K.BallFramingShift; fz += (b.z - p.z) * K.BallFramingShift; }
			look = new THREE.Vector3(fx, 3 + p.y * 0.5, fz);
			pos = new THREE.Vector3(p.x - f.x * dist * Math.cos(pitch), Math.max(4, -Math.sin(pitch) * dist + 2), p.z - f.z * dist * Math.cos(pitch));
		}
		// Cámara de gol: gira despacio alrededor de quien marcó durante la celebración (se desactiva con «Reducir movimiento»).
		const gc = this.goalCam;
		if (gc && this.t < gc.until && !this.reduceMotion && sim.state === 'Gol') {
			const a = gc.a0 + (this.t - gc.t0) * 0.55, r = 17 - Math.min(3, (this.t - gc.t0) * 1.5);
			pos = new THREE.Vector3(gc.x + Math.cos(a) * r, 8, gc.z + Math.sin(a) * r);
			look = new THREE.Vector3(gc.x, 3.2, gc.z);
		} else if (gc) this.goalCam = null;
		// La cámara nunca atraviesa las paredes: se acota al recinto (Camera.clampToWalls del juego).
		if (this.camMode === 'follow' && sim.human) {
			pos.x = clamp(pos.x, -(HL + 6), HL + 6); pos.z = clamp(pos.z, -(HW + 2), HW + 2);
			pos.y = Math.max(pos.y, 6);
		}
		const k = 1 - Math.exp(-(this.camMode === 'side' || !sim.human ? 4 : 9) * dt);
		this.camPos.lerp(pos, k);
		this.camLook.lerp(look, k);
		const wantFov = (this.camMode === 'side' || !sim.human) ? 40 : K.FOV;
		const portrait = this.h > this.w ? Math.min(1.7, (16 / 9) / (this.w / this.h)) : 1;
		if (Math.abs(cam.fov - wantFov * portrait) > 0.05) { cam.fov = lerp(cam.fov, wantFov * portrait, 1 - Math.exp(-6 * dt)); cam.updateProjectionMatrix(); }
		cam.position.copy(this.camPos);
		if (this.shake > 0 && !this.reduceMotion) cam.position.add(new THREE.Vector3((Math.random() - 0.5) * this.shake * 2.2, (Math.random() - 0.5) * this.shake * 2.2, (Math.random() - 0.5) * this.shake * 2.2));
		cam.lookAt(this.camLook);
		if (this.shadowFollow && this.sun) {
			this.sunFocus.lerp(new THREE.Vector3(this.camLook.x, 0, this.camLook.z), 1 - Math.exp(-5 * dt));
			this.sun.target.position.copy(this.sunFocus);
			this.sun.position.set(this.sunFocus.x - 50, 110, this.sunFocus.z + 70);
			this.sun.target.updateMatrixWorld();
		}
	}
	project(x, y, z) {
		const v = new THREE.Vector3(x, y, z).project(this.camera);
		return { x: (v.x * 0.5 + 0.5) * this.w, y: (-v.y * 0.5 + 0.5) * this.h, behind: v.z > 1 };
	}
}
