// ═══════════════════════════════════════════════════════════════════════════
// Render 3D (three.js r128): estadio, campo, Blanditos de trapo, balón, porterías, público y cámara
// ═══════════════════════════════════════════════════════════════════════════
const CLOTH = { main: '#e2cda0', second: '#c4ac80', ink: '#2a2420' };
const SKINS = {
	Playa: { sky: '#9fe7f5', fog: '#c4f0f6', ground: '#f4d9a0', sun: 0.75, amb: 0.62, trim: ['#ff7a59', '#fff3dc'] },
	Nieve: { sky: '#cfe8f7', fog: '#e4f1fa', ground: '#f3f7fb', sun: 0.7, amb: 0.7, trim: ['#d9454f', '#fff3dc'] },
	Tejado: { sky: '#1e2240', fog: '#272c52', ground: '#2b2f55', sun: 0.7, amb: 0.95, trim: ['#ff4fa3', '#3fe0ff'] },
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
const faceTex = () => canvasTex(128, 112, (g, w, h) => {
	g.clearRect(0, 0, w, h);
	for (const x of [38, 90]) {
		g.fillStyle = '#2a2420'; g.beginPath(); g.ellipse(x, 40, 14, 17, 0, 0, TWO_PI); g.fill();
		g.fillStyle = '#9a948c';
		for (const [dx, dy] of [[-5, -6], [5, -6], [-5, 6], [5, 6]]) { g.beginPath(); g.arc(x + dx, 40 + dy, 2.4, 0, TWO_PI); g.fill(); }
	}
	g.strokeStyle = '#2a2420'; g.lineWidth = 4; g.setLineDash([7, 5]); g.lineCap = 'round';
	g.beginPath(); g.moveTo(34, 78); g.quadraticCurveTo(64, 100, 94, 78); g.stroke();
});
const FACE = { tex: null, tex2: null };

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
		this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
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
		this.buildBall();
		this.buildActors();
		this.buildFX();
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
			for (let i = 0; i < bands; i++) { g.fillStyle = i % 2 ? '#47a468' : BRAND.VerdeFieltro; g.fillRect((i * w) / bands, 0, w / bands, h); }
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
		const m = new THREE.Mesh(new THREE.PlaneGeometry(2 * HL, 2 * HW), new THREE.MeshLambertMaterial({ map: tex }));
		m.rotation.x = -Math.PI / 2; m.receiveShadow = true;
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
		} else {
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
	buildBall() {
		const tex = ballTexture();
		this.ballMesh = new THREE.Mesh(new THREE.SphereGeometry(BR, 28, 20), new THREE.MeshLambertMaterial({ map: tex }));
		this.ballMesh.castShadow = true;
		this.scene.add(this.ballMesh);
		this.ballShadow = new THREE.Mesh(new THREE.CircleGeometry(BR * 0.95, 20), new THREE.MeshBasicMaterial({ color: '#000', transparent: true, opacity: 0.28, depthWrite: false }));
		this.ballShadow.rotation.x = -Math.PI / 2;
		this.scene.add(this.ballShadow);
	}
	buildActors() {
		FACE.tex = FACE.tex || faceTex();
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
	makeBlandito(p) {
		const T = C.Teams[p.team];
		const root = new THREE.Group();
		const flip = new THREE.Group(); flip.position.y = 3; root.add(flip);
		const body = new THREE.Group(); body.position.y = -3; flip.add(body);
		const cloth = new THREE.MeshLambertMaterial({ color: CLOTH.main }), cloth2 = new THREE.MeshLambertMaterial({ color: CLOTH.second });
		const teamMat = new THREE.MeshLambertMaterial({ color: T.color });
		const add = (parent, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = true; parent.add(m); return m; };
		add(body, new THREE.BoxGeometry(2.0, 0.8, 1.4), cloth, 0, 2.1, 0);
		const front = new THREE.MeshLambertMaterial({ map: this.patterns[p.team] });
		add(body, new THREE.BoxGeometry(2.2, 1.2, 1.4), [cloth, cloth, cloth, cloth, cloth, front], 0, 3.1, 0);
		add(body, new THREE.SphereGeometry(1.05, 18, 14), cloth, 0, 4.95, 0);
		const face = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 1.3), new THREE.MeshBasicMaterial({ map: FACE.tex, transparent: true }));
		face.position.set(0, 4.9, -1.02); face.rotation.y = Math.PI; body.add(face);
		if (p.isBot) { // botón cosido: los bots se distinguen a simple vista (§4.7)
			const btn = add(body, new THREE.CylinderGeometry(0.28, 0.28, 0.12, 12), new THREE.MeshLambertMaterial({ color: '#96643a' }), -0.62, 3.4, -0.74);
			btn.rotation.x = Math.PI / 2;
		}
		const arms = {}, legs = {};
		for (const [side, sx] of [['L', -1], ['R', 1]]) {
			const a = new THREE.Group(); a.position.set(sx * 1.35, 3.45, 0); body.add(a);
			add(a, new THREE.BoxGeometry(0.44, 1.7, 0.44), cloth, 0, -0.85, 0);
			const mitt = add(a, new THREE.SphereGeometry(0.46, 12, 10), teamMat, 0, -2.05, 0);
			const deco = T.pattern === 'Rayas'
				? new THREE.Mesh(new THREE.CylinderGeometry(0.47, 0.47, 0.1, 12), new THREE.MeshLambertMaterial({ color: '#ffffff' }))
				: new THREE.Mesh(new THREE.SphereGeometry(0.13, 6, 5), new THREE.MeshLambertMaterial({ color: '#ffffff' }));
			if (T.pattern === 'Rayas') deco.position.set(0, -2.05, 0); else deco.position.set(0, -2.0, -0.4);
			a.add(deco);
			arms[side] = { pivot: a, mitt };
			const l = new THREE.Group(); l.position.set(sx * 0.5, 1.9, 0); body.add(l);
			add(l, new THREE.BoxGeometry(0.65, 1.5, 0.65), cloth2, 0, -0.75, 0);
			add(l, new THREE.BoxGeometry(0.55, 0.4, 0.85), cloth2, 0, -1.7, -0.15);
			legs[side] = l;
		}
		// Aro del equipo bajo los pies (ayuda de lectura de la vista previa).
		const ring = new THREE.Mesh(new THREE.RingGeometry(1.5, 2.0, 24), new THREE.MeshBasicMaterial({ color: T.light, transparent: true, opacity: 0.85, side: THREE.DoubleSide, depthWrite: false }));
		ring.rotation.x = -Math.PI / 2; ring.position.y = 0.06; root.add(ring);
		return { root, flip, body, arms, legs, ring, ph: Math.random() * 6, lie: 0, lieDir: 1, spin: 0, wasDown: false, tilt: 0 };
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
		} else if (kind === 'Canon' && jets) {
			for (const j of jets) {
				if (phase === 'warn') {
					const r = new THREE.Mesh(new THREE.RingGeometry(1.4, 3.2, 24), new THREE.MeshBasicMaterial({ color: '#ff4fa3', transparent: true, opacity: 0.8, side: THREE.DoubleSide, depthWrite: false }));
					r.rotation.x = -Math.PI / 2; r.position.set(j.x, 0.15, j.z); grp.add(r);
				} else {
					const c = new THREE.Mesh(new THREE.CylinderGeometry(e.jetWidth / 2, e.jetWidth / 2 + 0.4, 46, 16, 1, true), new THREE.MeshBasicMaterial({ color: '#cfe9ff', transparent: true, opacity: 0.45, depthWrite: false, side: THREE.DoubleSide }));
					c.position.set(j.x, 23, j.z); grp.add(c); this.jets.push(c);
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
		this.updateCamera(dt, input);
		this.renderer.render(this.scene, this.camera);
	}
	syncActors(dt) {
		const sim = this.sim, t = this.t;
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			m.root.position.set(p.x, p.y, p.z);
			m.root.rotation.y = Math.atan2(-p.fz, -p.fx) + Math.PI / 2 * 0; // el rig mira a −Z
			m.root.rotation.y = Math.atan2(-p.fx, -p.fz);
			const sp = p.speed, amp = clamp(sp / C.Body.SprintSpeed, 0, 1);
			m.ph += dt * (2 + sp * 0.62);
			const sw = Math.sin(m.ph);
			const L = m.arms.L.pivot, R = m.arms.R.pivot;
			let lx = 0, rx = 0, lz = 0, rz = 0, legL = 0, legR = 0, lean = 0, flipX = 0, lieTarget = 0, py = 3, tilt = 0;
			const st = p.state;
			if (st === 'Caido' || st === 'Levantandose') lieTarget = st === 'Caido' ? 1 : Math.max(0, 1 - p.stateT / C.Body.GetUpAnim);
			if (st === 'Caido' && !m.wasDown) { const d = p.vx * p.fx + p.vz * p.fz; m.lieDir = d >= 0 ? -1 : 1; if (Math.abs(d) < 0.5) m.lieDir = Math.random() < 0.5 ? 1 : -1; }
			m.wasDown = st === 'Caido';
			m.lie = lerp(m.lie, lieTarget, 1 - Math.exp(-14 * dt));
			if (st === 'Expulsado') { legL = legR = -1.45; lx = rx = 0.2; lz = 0.2; rz = -0.2; py = 2.2; }
			else if (lieTarget > 0 || m.lie > 0.05) { lx = 1.0 + Math.sin(t * 5 + p.id) * 0.15; rx = 0.6; lz = -1.1; rz = 1.1; legL = 0.25; legR = -0.25; }
			else {
				legL = sw * 0.9 * amp; legR = -sw * 0.9 * amp;
				lx = -sw * 0.75 * amp; rx = sw * 0.75 * amp;
				lean = sprintLean(p, amp);
				const hL = p.hands.L.kind, hR = p.hands.R.kind;
				const hug = hL === 'Balon' && hR === 'Balon';
				if (hug) { lx = rx = 1.35; lz = 0.35; rz = -0.35; }
				else {
					if (hR === 'Balon') { rx = 1.1; rz = -0.2; }
					if (hL === 'Balon') { lx = 1.1; lz = 0.2; }
					if (hL === 'Companero' || hL === 'Rival') { lx = 1.35; }
					if (hR === 'Companero' || hR === 'Rival') { rx = 1.35; }
					if (p.hands.L.seeking && hL === 'Libre') lx = 1.3 + Math.sin(t * 20) * 0.08;
					if (p.hands.R.seeking && hR === 'Libre') rx = 1.3 + Math.sin(t * 20 + 1) * 0.08;
				}
				if (p.catapult && p.catapult.role === 'launcher') { lx = rx = 2.9; lz = 0.2; rz = -0.2; legL = legR = 0.3; }
				if (p.catapult && p.catapult.role === 'projectile') { lx = rx = 1.4; legL = legR = 1.5; flipX = 0.3; }
				if (st === 'Lanzado') { legL = legR = 1.5; lx = rx = 1.4; flipX = 0; m.spin += dt * 9; }
				else m.spin = lerp(m.spin, 0, 1 - Math.exp(-10 * dt));
				if (st === 'Aire') { lx = rx = 2.6; lz = 0.5; rz = -0.5; legL = 0.6; legR = -0.3; }
				if (st === 'Tambaleo') { lx = Math.sin(t * 14 + p.id) * 1.6; rx = Math.cos(t * 14 + p.id) * 1.6; lz = 0.8; rz = -0.8; tilt = Math.sin(t * 10 + p.id) * 0.28; }
				if (p.lunge) { lx = rx = 2.5; legL = 1.1; legR = -1.1; lean = 0.8; }
			}
			// Gestos: brazo en alto.
			if (p.gesture && p.gesture.until > sim.t && st !== 'Caido') { rx = 2.9 + Math.sin(t * 14) * 0.3; rz = -0.3; }
			L.rotation.x = lerp(L.rotation.x, lx, 1 - Math.exp(-20 * dt)); R.rotation.x = lerp(R.rotation.x, rx, 1 - Math.exp(-20 * dt));
			L.rotation.z = lerp(L.rotation.z, lz, 1 - Math.exp(-14 * dt)); R.rotation.z = lerp(R.rotation.z, rz, 1 - Math.exp(-14 * dt));
			m.legs.L.rotation.x = lerp(m.legs.L.rotation.x, legL, 1 - Math.exp(-20 * dt)); m.legs.R.rotation.x = lerp(m.legs.R.rotation.x, legR, 1 - Math.exp(-20 * dt));
			// Cuerpo: inclinación al correr, caída, voltereta de la catapulta.
			const lieAng = m.lie * (Math.PI / 2) * m.lieDir;
			const spinAng = (st === 'Lanzado' ? -m.spin : m.spin * 0) + flipX;
			m.flip.rotation.x = -lean + lieAng + spinAng;
			m.flip.rotation.z = tilt;
			m.flip.position.y = lerp(py, 0.95, m.lie) + (st === 'Corriendo' ? 0 : 0) + Math.abs(Math.cos(m.ph)) * 0.22 * amp * (1 - m.lie);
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
			const pitch = (input && input.pitchOverride !== undefined ? input.pitchOverride : this.pitch) * RAD;
			const f = { x: Math.cos(this.yaw), z: Math.sin(this.yaw) };
			let fx = p.x, fz = p.z;
			// El encuadre se desplaza un 30 % hacia el balón si está a menos de 40 studs.
			const bd = hyp(b.x - p.x, b.z - p.z);
			if (bd < K.BallFramingRange) { fx += (b.x - p.x) * K.BallFramingShift; fz += (b.z - p.z) * K.BallFramingShift; }
			look = new THREE.Vector3(fx, 3 + p.y * 0.5, fz);
			pos = new THREE.Vector3(p.x - f.x * dist * Math.cos(pitch), Math.max(4, -Math.sin(pitch) * dist + 2), p.z - f.z * dist * Math.cos(pitch));
		}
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
		if (this.shake > 0) cam.position.add(new THREE.Vector3((Math.random() - 0.5) * this.shake * 2.2, (Math.random() - 0.5) * this.shake * 2.2, (Math.random() - 0.5) * this.shake * 2.2));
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
const sprintLean = (p, amp) => (p.sprinting ? 0.32 : 0.12) * amp;
