// ═══════════════════════════════════════════════════════════════════════════
// Render 3D (three.js r128): estadio, campo, Blanditos de trapo, balón, porterías, público y cámara
// ═══════════════════════════════════════════════════════════════════════════
const SKINS = {
	Playa: { sky: '#9fe7f5', fog: '#c4f0f6', ground: '#f4d9a0', sun: 0.75, amb: 0.62, trim: ['#ff7a59', '#fff3dc'] },
	Nieve: { sky: '#cfe8f7', fog: '#e4f1fa', ground: '#f3f7fb', sun: 0.7, amb: 0.7, trim: ['#d9454f', '#fff3dc'] },
	Tejado: { sky: '#1e2240', fog: '#272c52', ground: '#2b2f55', sun: 0.7, amb: 0.95, trim: ['#ff4fa3', '#3fe0ff'] },
	// [U-06] Estadios nuevos del modo arcade.
	Luna: { sky: '#10122c', fog: '#1a1d40', ground: '#9a9eab', sun: 0.85, amb: 0.8, trim: ['#7ad3ff', '#e6e8f0'], grass: ['#8fd19e', '#7cc28d'] },
	Volcan: { sky: '#ff9a6a', fog: '#ffb48a', ground: '#5a3a44', sun: 0.9, amb: 0.7, trim: ['#ff5a46', '#ffbe50'], grass: ['#5fcf7a', '#4dbd69'] },
	Disco: { sky: '#2a1450', fog: '#3a1f66', ground: '#1d1238', sun: 0.65, amb: 1.0, trim: ['#ff4fa3', '#ffcd46'], grass: ['#58d68d', '#46c47c'] },
	// [U-08] Mapas del tablero «Proyecto Alejandría».
	Marino: { sky: '#0b5d9e', fog: '#1479b8', ground: '#e6d6a4', sun: 0.8, amb: 0.85, trim: ['#ff7a8c', '#aaf0ff'], grass: ['#4fd1c0', '#3fc1b0'] },
	Selva: { sky: '#7fd68a', fog: '#8fe0a0', ground: '#3a5a2a', sun: 0.75, amb: 0.7, trim: ['#ffd23c', '#3dbf5a'], grass: ['#3fbf4a', '#34ad40'] },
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
function gridLines(w, h, step, color, opacity) {
	const pts = [];
	for (let x = 0; x <= w + 1e-6; x += step) pts.push(x - w / 2, -h / 2, 0, x - w / 2, h / 2, 0);
	for (let y = 0; y <= h + 1e-6; y += step) pts.push(-w / 2, y - h / 2, 0, w / 2, y - h / 2, 0);
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
	return new THREE.LineSegments(g, new THREE.LineBasicMaterial({ color, transparent: true, opacity }));
}

// ═══════════════════════════════════════════════════════════════════════════
// [U-12 · P24] Cancha de tela («Los del Estante», láminas REF-17…19): líneas de pespunte, paredes acolchadas, porterías de
// tubo de tela con red de punto y banderines de fieltro. MAQUETAS (PH_): solo aspecto; la colisión no cambia (paredes en
// |x| = HL y |z| = HW, postes de F.PostThickness, alturas de Config). Lo repetido va fusionado en una geometría por tramo;
// las texturas son canvas pequeños (≤ 256 px) y se guardan entre partidos.
// ═══════════════════════════════════════════════════════════════════════════
const TELA = {
	Hilo: BRAND.CremaHilo, // hilo claro de las líneas del campo
	Brillo: 'rgba(255,255,255,.6)', // brillo de cada puntada
	Sombra: 'rgba(70,45,20,.16)', // sombra bajo cada puntada (relieve del pespunte)
	Ocre: '#c8923a', // hilo ocre de las costuras de las piezas
	Linea: { cordon: 0.8, cordonAlfa: 0.75, ancho: 0.58, puntada: 1.4, hueco: 0.55, sombra: 0.12 }, // studs: cordón de fondo, puntada y relieve
	Boton: { r: 1.6, aro: 0.26, agujero: 0.22, sep: 0.46 }, // botón cosido del saque (studs)
	Retal: 'rgba(255,250,236,.09)', // velo claro de los retales (áreas y círculo central)
	Pared: { grosor: 5.2, almohada: 6, tramos: [3, 2], pellizco: 0.14, mezcla: 0.15, lumaMax: 0.58 }, // acolchado: grosor y largo de cada almohada (studs), tramos por almohada [escritorio, móvil], pellizco de la costura, mezcla con el crudo y luminancia máxima (el campo es lo más claro)
	// Retales de la pared por estadio (tonos medios de tela; sin entrada: los colores del estadio, SKINS.trim).
	Retales: { Playa: ['#ff7a59', '#3fb8b4'], Nieve: ['#d9454f', '#6f9cc8'], Tejado: ['#9a2f3f', '#3d5a8c'], Luna: ['#5a7fb8', '#8a8da6'], Volcan: ['#c8402e', '#d08a2e'], Disco: ['#c23c86', '#c99a2a'], Marino: ['#e0606f', '#3f9fb8'], Selva: ['#d9a62a', '#2f9a48'] },
	Poste: { espiral: BRAND.RojoTrapo, nudo: 0.68 }, // tubo de tela crudo con costura en espiral; nudo en cada esquina
	Red: { celda: 1.6, comba: 0.9, alfa: 0.95 }, // red de punto: celda (studs), comba del fondo y opacidad
	Banderin: { palo: 7.5, alto: 3.2, largo: 4.6 }, // banderines de esquina sobre el puf
	Crudo: '#efe3c8', // tela cruda (mezclas y ribetes)
};
const telaCache = {};
// Textura canvas cacheada; repeat = true la deja lista para repetirse (los UV de cada malla dicen cuántas veces).
function telaTex(key, w, h, draw, repeat) {
	if (telaCache[key]) return telaCache[key];
	const t = canvasTex(w, h, draw);
	if (repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping;
	return (telaCache[key] = t);
}
const telaMix = (a, b, k) => '#' + new THREE.Color(a).lerp(new THREE.Color(b), k).getHexString();
// Oscurece un color hasta una luminancia máxima (luma Rec. 709 sobre los valores del color).
function telaLumaCap(hex, max) { const c = new THREE.Color(hex), l = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; if (l > max) c.multiplyScalar(max / l); return '#' + c.getHexString(); }
function telaUV(geo, u, v) { const a = geo.attributes.uv; for (let i = 0; i < a.count; i++) a.setXY(i, a.getX(i) * u, a.getY(i) * v); a.needsUpdate = true; return geo; }
// Fibras de fieltro sobre un canvas (semilla fija: la misma tela en cada partido).
function telaFelt(g, w, h, n, seed, light, dark) {
	const r = lcg(seed); g.lineWidth = 1;
	for (let i = 0; i < n; i++) { const x = r() * w, y = r() * h, a = r() * Math.PI, l = 1 + r() * 3; g.globalAlpha = 0.2 + r() * 0.35; g.strokeStyle = r() < 0.5 ? light : dark; g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); g.stroke(); }
	g.globalAlpha = 1;
}
// Pespunte con relieve sobre un canvas: cordón suave de fondo (de lejos la línea se lee entera), sombra de cada puntada,
// puntada de hilo claro y su brillo. S = studs → píxeles; path(g) añade los trazos al camino actual.
function telaStitch(g, S, path, o) {
	const L = Object.assign({}, TELA.Linea, o || {}), lw = S(L.ancho), dash = [Math.max(1, S(L.puntada) - lw), S(L.hueco) + lw];
	g.save(); g.lineCap = 'round'; g.lineJoin = 'round';
	g.globalAlpha = L.cordonAlfa; g.strokeStyle = L.color || TELA.Hilo; g.lineWidth = S(L.cordon); g.beginPath(); path(g); g.stroke();
	g.globalAlpha = 1; g.setLineDash(dash); g.lineWidth = lw;
	g.save(); g.translate(S(L.sombra), S(L.sombra)); g.strokeStyle = TELA.Sombra; g.beginPath(); path(g); g.stroke(); g.restore();
	g.strokeStyle = L.color || TELA.Hilo; g.beginPath(); path(g); g.stroke();
	g.strokeStyle = TELA.Brillo; g.lineWidth = lw * 0.32; g.setLineDash([dash[0] * 0.55, dash[1] + dash[0] * 0.45]); g.lineDashOffset = -dash[0] * 0.12;
	g.save(); g.translate(-lw * 0.12, -lw * 0.12); g.beginPath(); path(g); g.stroke(); g.restore();
	g.restore();
}
// Botón cosido con hilo en cruz (centro del campo, pufs, cañones). x, y y r en píxeles.
function telaButton(g, x, y, r, color, thread) {
	const B = TELA.Boton, k = r / B.r;
	g.save();
	g.fillStyle = 'rgba(60,40,20,.28)'; g.beginPath(); g.arc(x + r * 0.08, y + r * 0.1, r, 0, TWO_PI); g.fill();
	g.fillStyle = color; g.beginPath(); g.arc(x, y, r, 0, TWO_PI); g.fill();
	g.strokeStyle = 'rgba(0,0,0,.16)'; g.lineWidth = B.aro * k; g.beginPath(); g.arc(x, y, r - B.aro * k, 0, TWO_PI); g.stroke();
	g.strokeStyle = 'rgba(255,255,255,.35)'; g.lineWidth = B.aro * k * 0.6; g.beginPath(); g.arc(x, y, r - B.aro * k * 1.6, Math.PI * 1.05, Math.PI * 1.6); g.stroke();
	const s = B.sep * k, hr = B.agujero * k;
	g.strokeStyle = thread; g.lineWidth = hr * 1.1; g.lineCap = 'round';
	g.beginPath(); g.moveTo(x - s, y - s); g.lineTo(x + s, y + s); g.moveTo(x + s, y - s); g.lineTo(x - s, y + s); g.stroke();
	g.fillStyle = 'rgba(40,25,10,.55)';
	for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) { g.beginPath(); g.arc(x + dx * s, y + dy * s, hr * 0.55, 0, TWO_PI); g.fill(); }
	g.restore();
}
// Perfil del acolchado de la pared (d = hacia fuera desde la cara interior, y = altura): cara interior casi recta (el balón
// rebota en |z| = HW), lomo redondo y cara exterior. lite = menos vértices (móvil).
function telaQuiltProfile(T, H, lite) {
	return lite ? [[0, 0], [0, H * 0.45], [0.6, H * 0.88], [T / 2, H], [T - 0.6, H * 0.88], [T, H * 0.45], [T, 0]]
		: [[0, 0], [0, H * 0.4], [0.3, H * 0.75], [1.1, H * 0.95], [T / 2, H], [T - 1.1, H * 0.95], [T - 0.3, H * 0.75], [T, H * 0.4], [T, 0]];
}
// Tramo de pared acolchada a lo largo de x (centrado en 0; el perfil crece hacia +z): almohadas con la costura pellizcada.
// u = media almohada por unidad (la textura lleva dos almohadas), v = recorrido del perfil.
function telaQuiltGeo(len, T, H, lite) {
	const P = TELA.Pared, prof = telaQuiltProfile(T, H, lite), puffs = Math.max(1, Math.round(len / P.almohada)), segs = P.tramos[lite ? 1 : 0], n = puffs * segs;
	const acc = [0];
	for (let j = 1; j < prof.length; j++) acc.push(acc[j - 1] + Math.hypot(prof[j][0] - prof[j - 1][0], prof[j][1] - prof[j - 1][1]));
	const tot = acc[acc.length - 1], cx = T / 2, cy = H / 2, pos = [], uv = [], idx = [], m = prof.length;
	for (let i = 0; i <= n; i++) {
		const x = -len / 2 + (len * i) / n, pinch = P.pellizco * Math.cos((Math.PI * (i % segs)) / segs) ** 2;
		prof.forEach(([d, y], j) => { pos.push(x, y - Math.max(0, y - cy) * pinch, d + (cx - d) * pinch); uv.push(i / segs / 2, acc[j] / tot); });
	}
	for (let i = 0; i < n; i++) for (let j = 0; j < m - 1; j++) { const a = i * m + j, b = a + m; idx.push(a, a + 1, b, b, a + 1, b + 1); }
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
	return g;
}
// Tela de la pared: dos almohadas de retal (colores del estadio mezclados con crudo), costura ocre en cada pellizco, pespunte
// a lo largo del lomo y un punto de cruz (el «atado» del edredón) en el centro de cada almohada, por las dos caras.
function telaQuiltTex(c0, c1) {
	return telaTex('pared' + c0 + c1, 256, 128, (g, w, h) => {
		[c0, c1].forEach((c, k) => { g.fillStyle = c; g.fillRect(k * w / 2, 0, w / 2, h); });
		telaFelt(g, w, h, 1400, 41, 'rgba(255,255,255,.5)', 'rgba(0,0,0,.25)');
		g.fillStyle = 'rgba(0,0,0,.08)'; g.fillRect(0, h * 0.47, w, h * 0.06);
		g.strokeStyle = TELA.Ocre; g.lineWidth = 3; g.lineCap = 'round'; g.setLineDash([7, 6]);
		for (const x of [3, w / 2 - 3, w / 2 + 3, w - 3]) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); g.stroke(); }
		g.beginPath(); g.moveTo(0, h * 0.5); g.lineTo(w, h * 0.5); g.stroke();
		g.setLineDash([]); g.lineWidth = 3.5;
		for (let k = 0; k < 2; k++) for (const y of [h * 0.28, h * 0.72]) { const x = (k + 0.5) * w / 2, s = 6; g.beginPath(); g.moveTo(x - s, y - s); g.lineTo(x + s, y + s); g.moveTo(x + s, y - s); g.lineTo(x - s, y + s); g.stroke(); }
	}, true);
}
// Tubo de tela cruda con costura en espiral (postes y larguero): rayas diagonales que dan una vuelta por repetición.
function telaSpiralTex(base, band) {
	return telaTex('espiral' + base + band, 64, 64, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 160, 7, 'rgba(255,255,255,.5)', 'rgba(0,0,0,.2)');
		g.save(); g.beginPath();
		for (const o of [-w, 0, w]) { g.moveTo(o, h); g.lineTo(o + w * 0.38, h); g.lineTo(o + w * 0.38 + w, 0); g.lineTo(o + w, 0); g.closePath(); }
		g.fillStyle = band; g.fill(); g.restore();
		g.strokeStyle = TELA.Ocre; g.lineWidth = 2.5; g.setLineDash([5, 4]); g.lineCap = 'round';
		for (const o of [-w, 0, w]) for (const d of [0, w * 0.38]) { g.beginPath(); g.moveTo(o + d, h); g.lineTo(o + d + w, 0); g.stroke(); }
	}, true);
}
// Red de punto: hilos gruesos en rombo con un nudo en cada cruce, sobre fondo transparente (dos celdas por repetición).
function telaNetTex() {
	return telaTex('red', 128, 128, (g, w, h) => {
		g.clearRect(0, 0, w, h); g.lineCap = 'round';
		const seg = (x0, y0, x1, y1) => { for (const [c, lw, o] of [['rgba(90,70,40,.45)', 7, 1.2], [TELA.Hilo, 5, 0], ['rgba(255,255,255,.7)', 1.6, -1]]) { g.strokeStyle = c; g.lineWidth = lw; g.beginPath(); g.moveTo(x0 + o, y0 + o); g.lineTo(x1 + o, y1 + o); g.stroke(); } };
		for (const o of [-w, 0, w]) { seg(o, 0, o + w, h); seg(o + w, 0, o, h); seg(o + w / 2, 0, o + w * 1.5, h); seg(o - w / 2, 0, o + w / 2, h); }
		g.fillStyle = TELA.Hilo;
		for (const [x, y] of [[0, 0], [w / 2, 0], [w, 0], [0, h / 2], [w / 4, h / 4], [w * 0.75, h / 4], [w / 4, h * 0.75], [w * 0.75, h * 0.75], [w / 2, h / 2], [w, h / 2], [0, h], [w / 2, h], [w, h]]) { g.beginPath(); g.arc(x, y, 4.5, 0, TWO_PI); g.fill(); }
	}, true);
}
// Fieltro con borde pespunteado (banderines y estandartes).
function telaPennantTex(color, key) {
	return telaTex('banderin' + color + (key || ''), 128, 64, (g, w, h) => {
		g.fillStyle = color; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 500, 13, 'rgba(255,255,255,.45)', 'rgba(0,0,0,.25)');
		g.strokeStyle = TELA.Hilo; g.lineWidth = 3; g.setLineDash([7, 5]); g.lineCap = 'round';
		g.beginPath(); g.moveTo(6, 6); g.lineTo(w - 14, h / 2); g.lineTo(6, h - 6); g.closePath(); g.stroke();
		g.setLineDash([]); telaButton(g, w * 0.3, h / 2, 9, BRAND.AmarilloBoton, TELA.Ocre);
	});
}

class View {
	constructor(canvas) {
		this.canvas = canvas;
		this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
		this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, LOW_END ? 1.25 : 1.6)); // más fluido en pantallas densas (modo ligero: 1,25)
		this.renderer.shadowMap.enabled = true;
		this.renderer.shadowMap.type = LOW_END ? THREE.PCFShadowMap : THREE.PCFSoftShadowMap;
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
		const shadowRes = LOW_END ? 1536 : this.shadowFollow ? 3072 : 2048;
		sun.shadow.mapSize.set(shadowRes, shadowRes);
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
		this.buildBanners(skin);
		this.buildScenery(sim.opts.stadium, st);
		this.buildStructures(sim.opts.stadium);
		this.buildBall();
		this.buildActors();
		this.buildFX();
		this.buildArcade(sim); // [U-06] estadios nuevos, obstáculos, estelas, auras
		this.buildCosmetics(sim); // vestidor del jugador y alta legibilidad
		this.buildU09(sim); // [U-09] cañones, setas, placas, artefactos, lava, rayos, segundo balón y público vivo
		if (this.buildU12) this.buildU12(sim); // [U-12] obstáculos vivos y carretes (05n_u12fx.js)
		if (this.buildPeligros) this.buildPeligros(sim); // [U-16] peligros de estadio (05o_peligros_fx.js)
		if (this.dressStadium) this.dressStadium(sim.opts.stadium, skin); // [P24] piel del estadio (05m_estadios.js)
		if (sim.opts.ballDesign && this.applyBallDesign) this.applyBallDesign(sim.opts.ballDesign); // [P24] balón de diseño (05k_balones.js)
	}
	buildGround(skin) {
		const g = new THREE.Mesh(new THREE.PlaneGeometry(900 * Math.max(1, KX), 700 * Math.max(1, KX)), new THREE.MeshLambertMaterial({ color: skin.ground }));
		g.rotation.x = -Math.PI / 2; g.position.y = -0.05; g.receiveShadow = true;
		this.scene.add(g);
	}
	buildField(name, st) {
		const PPS = Math.min(14, (LOW_END ? 2048 : 4096) / (2 * HL)); // píxeles por stud (nunca más de 4096 px; 2048 en móviles, U-12)
		const tex = canvasTex(Math.round(2 * HL * PPS), Math.round(2 * HW * PPS), (g, w, h) => {
			const bands = Math.max(10, Math.round((2 * HL) / 11.2 / 2) * 2);
			const gr = (SKINS[name] && SKINS[name].grass) || ['#52b874', '#5cc47f']; // césped más vivo y saturado
			for (let i = 0; i < bands; i++) { g.fillStyle = gr[i % 2]; g.fillRect((i * w) / bands, 0, w / bands, h); }
			// Fieltro: motas.
			for (let i = 0; i < 9000 * KX * KX; i++) { g.fillStyle = Math.random() < 0.5 ? 'rgba(255,255,255,.035)' : 'rgba(0,0,0,.035)'; g.fillRect(Math.random() * w, Math.random() * h, 2, 2); }
			if (this.floorPainter) this.floorPainter(name, g, w, h, PPS); // [P24] suelo propio de cada estadio (05m_estadios.js)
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
			// [U-12 · P24] Líneas cosidas: el mismo trazado de siempre, como pespunte de hilo claro sobre un cordón suave.
			// Las áreas y el círculo central son retales (un velo claro) y el punto del saque, un botón cosido.
			const R0 = S(F.CenterCircleRadius);
			g.fillStyle = TELA.Retal;
			g.beginPath(); g.arc(cx, cy, R0, 0, TWO_PI); g.fill();
			for (const sx of [0, 1]) g.fillRect(sx ? w - S(F.AreaDepth) : 0, cy - S(F.AreaWidth / 2), S(F.AreaDepth), S(F.AreaWidth));
			telaStitch(g, S, (p) => {
				p.rect(S(0.3), S(0.3), w - S(0.6), h - S(0.6));
				p.moveTo(cx, 0); p.lineTo(cx, h);
				p.moveTo(cx + R0, cy); p.arc(cx, cy, R0, 0, TWO_PI);
				for (const sx of [0, 1]) {
					p.rect(sx ? w - S(F.AreaDepth) : 0, cy - S(F.AreaWidth / 2), S(F.AreaDepth), S(F.AreaWidth));
					p.rect(sx ? w - S(2) : 0, cy - S(F.GoalWidth / 2), S(2), S(F.GoalWidth));
				}
			});
			telaButton(g, cx, cy, S(TELA.Boton.r), BRAND.CremaHilo, TELA.Ocre);
			// Nombres bordados: relleno suave y contorno de pespunte.
			g.font = `bold ${S(5)}px Fredoka, sans-serif`; g.textAlign = 'center'; g.lineJoin = 'round';
			for (const [x, rot, name] of [[S(F.AreaDepth + 4), -Math.PI / 2, C.Teams.A.name], [w - S(F.AreaDepth + 4), Math.PI / 2, C.Teams.B.name]]) {
				g.save(); g.translate(x, cy); g.rotate(rot);
				g.fillStyle = 'rgba(255,243,220,.4)'; g.fillText(name.toUpperCase(), 0, 0);
				g.strokeStyle = 'rgba(255,243,220,.8)'; g.lineWidth = S(0.16); g.setLineDash([S(0.5), S(0.3)]); g.strokeText(name.toUpperCase(), 0, 0);
				g.restore();
			}
		});
		const m = new THREE.Mesh(new THREE.PlaneGeometry(2 * HL, 2 * HW), new THREE.MeshLambertMaterial({ map: tex, emissive: '#000000' }));
		m.rotation.x = -Math.PI / 2; m.receiveShadow = true;
		this.fieldMesh = m; // [U-06] el campo cambia de color y late
		this.scene.add(m);
		this.hazardFx = new THREE.Group();
		this.scene.add(this.hazardFx);
	}
	// [U-12 · P24] Paredes como bandas acolchadas de edredón: almohadas de retal con la costura pellizcada, la cara interior
	// en |z| = HW y |x| = HL (donde rebota el balón) y la altura de la pared (F.WallHeight). En cada esquina, un puf con su
	// botón y un banderín de fieltro del equipo que defiende ese lado.
	buildWalls(skin) {
		const P = TELA.Pared, T = P.grosor, H = F.WallHeight, lite = LOW_END;
		const wallGroup = new THREE.Group(); wallGroup.name = 'PH_Cancha_Paredes';
		const cols = (TELA.Retales[this.sim.opts.stadium] || skin.trim).map((c) => telaLumaCap(telaMix(c, TELA.Crudo, P.mezcla), P.lumaMax));
		// Lambert (no toon): el sombreado suave dibuja el abombado de cada almohada y no aclara la banda (el campo manda).
		const mat = new THREE.MeshLambertMaterial({ map: telaQuiltTex(cols[0], cols[1]) });
		const bind = new THREE.MeshLambertMaterial({ color: telaMix(cols[0], '#5a3a22', 0.35), side: THREE.DoubleSide }); // ribete de las tapas
		const prof = telaQuiltProfile(T, H, lite), capShape = new THREE.Shape(prof.map(([d, y]) => new THREE.Vector2(d, y)));
		const capGeo = new THREE.ShapeGeometry(capShape);
		const run = (len, x, z, ry, name) => {
			const g = new THREE.Group(); g.name = 'PH_Cancha_Pared_' + name; g.position.set(x, 0, z); g.rotation.y = ry;
			const m = new THREE.Mesh(telaQuiltGeo(len, T, H, lite), mat); m.castShadow = true; m.receiveShadow = true; g.add(m);
			for (const e of [-1, 1]) { const c = new THREE.Mesh(capGeo, bind); c.rotation.y = -Math.PI / 2; c.position.x = (e * len) / 2; g.add(c); } // el perfil (d, y) pasa a (z, y)
			wallGroup.add(g);
		};
		// Bandas: de esquina a esquina (cubren el hueco de la esquina); fondos: del poste a la banda.
		for (const sz of [-1, 1]) run(2 * (HL + T), 0, sz * HW, sz > 0 ? 0 : Math.PI, sz > 0 ? 'BandaSur' : 'BandaNorte');
		const segLen = HW - GW;
		for (const sx of [-1, 1]) for (const sz of [-1, 1]) run(segLen, sx * HL, sz * (GW + segLen / 2), sx > 0 ? Math.PI / 2 : -Math.PI / 2, (sx > 0 ? 'FondoEste' : 'FondoOeste') + (sz > 0 ? 'Sur' : 'Norte'));
		// Pufs de esquina con botón y banderín.
		const B = TELA.Banderin, pufR = T * 0.62;
		const pufGeo = new THREE.SphereGeometry(pufR, lite ? 10 : 14, lite ? 6 : 8), pufMat = new THREE.MeshLambertMaterial({ map: telaQuiltTex(cols[0], cols[0]) });
		const btnGeo = new THREE.CylinderGeometry(1.1, 1.1, 0.4, 12), btnMat = lamb('#ffffff', { map: telaTex('botonPuf', 64, 64, (g, w) => { g.fillStyle = TELA.Crudo; g.fillRect(0, 0, w, w); telaButton(g, w / 2, w / 2, w * 0.48, BRAND.AmarilloBoton, TELA.Ocre); }) });
		const stick = new THREE.CylinderGeometry(0.16, 0.16, B.palo, 6), stickMat = lamb('#c99a5e');
		const flagShape = new THREE.Shape([new THREE.Vector2(0, 0), new THREE.Vector2(B.largo, -B.alto / 2), new THREE.Vector2(0, -B.alto)]);
		const flagGeo = new THREE.ShapeGeometry(flagShape); telaUV(flagGeo, 1 / B.largo, 1 / B.alto);
		const fixUV = flagGeo.attributes.uv; for (let i = 0; i < fixUV.count; i++) fixUV.setY(i, 1 + fixUV.getY(i)); // y de la forma en [−alto, 0] → v en [0, 1]
		for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
			const g = new THREE.Group(); g.name = 'PH_Cancha_Puf'; g.position.set(sx * (HL + T / 2), 0, sz * (HW + T / 2));
			const puf = new THREE.Mesh(pufGeo, pufMat); puf.scale.y = (H * 1.05) / (2 * pufR); puf.position.y = H * 0.52; puf.castShadow = true; g.add(puf);
			const btn = new THREE.Mesh(btnGeo, btnMat); btn.position.y = H * 1.07; g.add(btn);
			const st = new THREE.Mesh(stick, stickMat); st.position.y = H + B.palo / 2; g.add(st);
			const team = sideOf('A') === sx ? 'A' : 'B';
			const fl = new THREE.Mesh(flagGeo, lamb('#ffffff', { map: telaPennantTex(C.Teams[team].color), side: THREE.DoubleSide }));
			fl.position.set(0.1, H + B.palo - 0.2, 0); fl.rotation.y = sx > 0 ? Math.PI : 0; g.add(fl);
			wallGroup.add(g);
		}
		this.scene.add(wallGroup);
	}
	// [U-12 · P24] Porterías de tubo de tela acolchado (crudo con costura en espiral y nudos en las esquinas) y red de punto
	// que cuelga con algo de comba. Los postes miden F.PostThickness (lo mismo con lo que choca el balón).
	buildGoals() {
		this.goalGroups = {};
		const N = TELA.Red, D = F.GoalNetDepth, H = F.GoalHeight, r0 = F.PostThickness / 2, lite = LOW_END, W = F.GoalWidth;
		const post = lamb('#ffffff', { map: telaSpiralTex(TELA.Crudo, TELA.Poste.espiral) });
		const thin = lamb('#ffffff', { map: telaSpiralTex(TELA.Crudo, telaMix(TELA.Poste.espiral, TELA.Crudo, 0.5)) });
		const knotGeo = new THREE.SphereGeometry(TELA.Poste.nudo, 8, 6), knotMat = lamb(TELA.Poste.espiral);
		const netMat = lamb('#ffffff', { map: telaNetTex(), transparent: true, opacity: N.alfa, side: THREE.DoubleSide, depthWrite: false });
		const veil = new THREE.MeshBasicMaterial({ color: TELA.Hilo, transparent: true, opacity: 0.06, side: THREE.DoubleSide, depthWrite: false });
		// Tubo con la espiral a 45°: una vuelta de textura por cada perímetro de largo.
		const tube = (r, l, mat) => new THREE.Mesh(telaUV(new THREE.CylinderGeometry(r, r, l, lite ? 8 : 12, 1), 1, l / (TWO_PI * r)), mat);
		const netPlane = (w, h, sw, sh) => telaUV(new THREE.PlaneGeometry(w, h, sw, sh), w / (2 * N.celda), h / (2 * N.celda));
		const net = new THREE.Group(); net.name = 'PH_Cancha_Porterias';
		for (const sx of [-1, 1]) {
			const g = new THREE.Group(); g.name = 'PH_Cancha_Porteria' + (sx < 0 ? 'Oeste' : 'Este');
			for (const sz of [-1, 1]) {
				const p = tube(r0, H, post); p.position.set(sx * HL, H / 2, sz * GW); p.castShadow = true; g.add(p);
				const back = tube(0.25, H, thin); back.position.set(sx * (HL + D), H / 2, sz * GW); g.add(back);
				for (const x of [HL, HL + D]) { const k = new THREE.Mesh(knotGeo, knotMat); k.position.set(sx * x, H, sz * GW); k.scale.setScalar(x === HL ? 1 : 0.6); g.add(k); }
			}
			const bar = tube(r0, W, post); bar.rotation.x = Math.PI / 2; bar.position.set(sx * HL, H, 0); bar.castShadow = true; g.add(bar);
			const bar2 = tube(0.25, W, thin); bar2.rotation.x = Math.PI / 2; bar2.position.set(sx * (HL + D), H, 0); g.add(bar2);
			// Red de punto: el fondo cuelga hacia fuera (comba); los lados y el techo, tensos. Velo crudo muy suave detrás.
			const bg = netPlane(W, H, lite ? 4 : 8, lite ? 3 : 5), bp = bg.attributes.position;
			for (let i = 0; i < bp.count; i++) { const u = bp.getX(i) / W + 0.5, v = bp.getY(i) / H + 0.5; bp.setZ(i, sx * N.comba * Math.sin(Math.PI * u) * Math.sin(Math.PI * v)); }
			bg.computeVertexNormals();
			const back = new THREE.Mesh(bg, netMat); back.rotation.y = Math.PI / 2; back.position.set(sx * (HL + D), H / 2, 0); g.add(back);
			const vb = new THREE.Mesh(new THREE.PlaneGeometry(W, H), veil); vb.rotation.y = Math.PI / 2; vb.position.copy(back.position); g.add(vb);
			for (const sz of [-1, 1]) {
				const side = new THREE.Mesh(netPlane(D, H, 1, 1), netMat); side.position.set(sx * (HL + D / 2), H / 2, sz * GW); g.add(side);
				const vs = new THREE.Mesh(new THREE.PlaneGeometry(D, H), veil); vs.position.copy(side.position); g.add(vs);
			}
			const top = new THREE.Mesh(netPlane(D, W, 1, 1), netMat); top.rotation.x = -Math.PI / 2; top.position.set(sx * (HL + D / 2), H, 0); g.add(top);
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
	// [U-08] Estandartes con la corona del tablero, colgados de mástiles a lo largo de las dos bandas.
	// [U-12 · P24] De fieltro azul noche con borde pespunteado en ocre y punta de banderín; el mástil es una aguja de tejer.
	buildBanners(skin) {
		const tex = canvasTex(128, 256, (g, w, h) => {
			g.fillStyle = '#23246a'; g.fillRect(0, 0, w, h);
			telaFelt(g, w, h, 1600, 29, 'rgba(160,170,255,.35)', 'rgba(0,0,20,.4)');
			g.fillStyle = skin.trim[0]; g.beginPath(); g.moveTo(0, h - 46); g.lineTo(w / 2, h - 14); g.lineTo(w, h - 46); g.lineTo(w, h); g.lineTo(0, h); g.closePath(); g.fill();
			g.strokeStyle = TELA.Ocre; g.lineWidth = 4; g.setLineDash([9, 6]); g.lineCap = 'round'; g.strokeRect(9, 9, w - 18, h - 70);
			g.setLineDash([5, 5]); g.lineWidth = 2.5; g.strokeStyle = TELA.Hilo; g.beginPath(); g.moveTo(6, h - 52); g.lineTo(w / 2, h - 22); g.lineTo(w - 6, h - 52); g.stroke(); g.setLineDash([]);
			drawCrown(g, w / 2, h * 0.42, w * 0.6); g.fillStyle = '#ffe27a'; g.font = '800 17px Exo 2, Arial, sans-serif'; g.textAlign = 'center'; g.fillText('TRAPOBALL', w / 2, h * 0.64);
		});
		const mat = new THREE.MeshBasicMaterial({ map: tex, side: THREE.DoubleSide }), pole = lamb('#c99a5e'), knob = lamb(BRAND.AmarilloBoton);
		const n = 4 + Math.round(KX * 2), g = new THREE.Group(); g.name = 'PH_Cancha_Estandartes';
		const poleGeo = new THREE.CylinderGeometry(0.22, 0.12, 16, 6), knobGeo = new THREE.SphereGeometry(0.55, 8, 6), flagGeo = new THREE.PlaneGeometry(5, 10);
		for (const side of [-1, 1]) for (let i = 0; i < n; i++) {
			const x = ((i + 0.5) / n - 0.5) * 2 * (HL - 8), z = side * (HW + 5.5);
			const p = new THREE.Mesh(poleGeo, pole); p.position.set(x, 8, z); g.add(p);
			const k = new THREE.Mesh(knobGeo, knob); k.position.set(x, 16.2, z); g.add(k);
			const b = new THREE.Mesh(flagGeo, mat); b.position.set(x + 0.2, 11, z - side * 0.3); b.rotation.y = side > 0 ? Math.PI : 0; g.add(b);
		}
		this.scene.add(g);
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
	confettiAt(x, y, z, teamKey, k = 1) {
		const c = this.cf, T = C.Teams[teamKey];
		const palette = [T.color, T.light, '#ffffff', '#ffc23c', '#4bae6e'].map((h) => new THREE.Color(h));
		for (let i = 0; i < c.n; i++) {
			c.pos[i * 3] = x; c.pos[i * 3 + 1] = y; c.pos[i * 3 + 2] = z;
			const a = Math.random() * TWO_PI, s = (10 + Math.random() * 30) * k;
			c.vel[i * 3] = Math.cos(a) * s; c.vel[i * 3 + 1] = (25 + Math.random() * 40) * k; c.vel[i * 3 + 2] = Math.sin(a) * s;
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
		this.updateU09(dt);
		if (this.updateU12) this.updateU12(dt, sim); // [U-12]
		if (this.updatePeligros) this.updatePeligros(dt, sim); // [U-16] peligros de estadio
		if (this.updateMoldAnim) this.updateMoldAnim(dt); // [P24] movimiento secundario y animaciones firma (05l_anim_moldes.js)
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
			m.flip.position.z = lerp(m.flip.position.z, -(pose.z || 0), kAlpha); // deslizarse hacia delante (celebración)
			let sc = 1;
			if (m.pulseAt >= 0) { const e = t - m.pulseAt, P2 = C.Feedback.Pulse; if (e <= P2.duration) sc = 1 + (P2.scale - 1) * Math.sin(Math.PI * e / P2.duration); else m.pulseAt = -1; }
			m.body.scale.setScalar(sc);
			// ── Cara automática (§3.18) y parpadeo A-39 ──
			let kind = autoFace(p, m.ev, sim.t);
			if (kind === 'alegre' && m.baseFace) kind = m.baseFace;
			else if (kind === 'ceno' && m.baseFace === 'ceno') kind = 'fiero'; // [P24] el Ceño de Capitán se nota aunque el molde ya frunza el ceño
			let blink = false;
			if (t >= m.blinkAt) { blink = true; if (t >= m.blinkAt + ANIM.Clips['A-39'].duration) { m.blinkAt = t + 3 + Math.random() * 2; } }
			if (['espiral', 'dormilon', 'dormido', 'estrellas', 'guino', 'risa', 'lengua', 'corazones'].includes(kind)) blink = false;
			const want = kind + (blink ? '_b' : '');
			if (want !== m.faceKind) { m.faceKind = want; m.faceMat.map = faceTexture(kind, blink, m.eyeColor); m.faceMat.needsUpdate = true; }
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
			// [U-09] El balón vuela lejos y alto: la cámara se aleja y encuadra más hacia el balón cuando está lejos.
			const bd0 = hyp(b.x - p.x, b.z - p.z), far = clamp((bd0 - 18) / 90, 0, 1);
			const dist = st.distance * (input && input.camDist || 1) * (1 + 0.45 * far + clamp((b.y - 10) / 60, 0, 0.25));
			let pitchDeg = input && input.pitchOverride !== undefined ? input.pitchOverride : this.pitch;
			if (sim.ball.holder === p) pitchDeg = Math.min(pitchDeg, -46); // con el balón, cámara más alta: el balón no tapa el campo
			const pitch = pitchDeg * RAD;
			this.autoYaw(dt, p, b);
			const f = { x: Math.cos(this.yaw), z: Math.sin(this.yaw) };
			let fx = p.x, fz = p.z;
			// El encuadre se desplaza un 30 % hacia el balón si está a menos de 40 studs.
			const bd = hyp(b.x - p.x, b.z - p.z);
			if (bd < K.BallFramingRange) { fx += (b.x - p.x) * K.BallFramingShift; fz += (b.z - p.z) * K.BallFramingShift; }
			else if (bd < 130) { const k = 0.42 * (1 - (bd - K.BallFramingRange) / (130 - K.BallFramingRange)) + 0.18; fx += (b.x - p.x) * k; fz += (b.z - p.z) * k; } // [U-09]
			look = new THREE.Vector3(fx, 3 + p.y * 0.5 + clamp(b.y - 8, 0, 18) * 0.35, fz);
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
		if (this.camMode !== 'side' && sim.human) {
			pos.x = clamp(pos.x, -(HL + 6), HL + 6); pos.z = clamp(pos.z, -(HW + 2), HW + 2);
			pos.y = Math.max(pos.y, 6);
		}
		const k = 1 - Math.exp(-(this.camMode === 'side' || !sim.human ? 4 : 9) * dt);
		this.camPos.lerp(pos, k);
		this.camLook.lerp(look, k);
		const wantFov = (this.camMode === 'side' || !sim.human) ? 40 : (this.fovFollow || K.FOV); // [U-10] campo de visión elegido en Ajustes
		const portrait = this.h > this.w ? Math.min(1.7, (16 / 9) / (this.w / this.h)) : 1;
		const fovT = Math.min(96, wantFov * portrait); // [U-10] en vertical, como mucho 96° (más, y todo se ve lejano y diminuto)
		if (Math.abs(cam.fov - fovT) > 0.05) { cam.fov = lerp(cam.fov, fovT, 1 - Math.exp(-6 * dt)); cam.updateProjectionMatrix(); }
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
	// [U-10] Giro automático de la cámara. «ball»: mira del jugador hacia el balón (o hacia la portería rival si lo
	// llevas), con zona muerta y suavizado; «follow»: como el DOC 05 §5.9, nunca más de 30° del eje de ataque.
	autoYaw(dt, p, b) {
		const AC = ARC.Camera, now = this.t;
		if (this.manualYawUntil && now < this.manualYawUntil) return;
		const base = p.side < 0 ? 0 : Math.PI;
		let target;
		if (b.holder === p) { const mo = mouthOf(-p.side); target = Math.atan2(mo.z - p.z, -p.side * HL - p.x); }
		else {
			const px = b.x + b.vx * 0.25, pz = b.z + b.vz * 0.25, d = hyp(px - p.x, pz - p.z);
			if (d < AC.ballCamMinDist) return;
			target = Math.atan2(pz - p.z, px - p.x);
		}
		if (this.camMode === 'follow') { const lim = C.Camera.MaxAutoRotateDeg * RAD; target = base + clamp(angDiff(base, target), -lim, lim); }
		else if (this.camMode !== 'ball') return;
		const diff = angDiff(this.yaw, target);
		if (Math.abs(diff) < AC.ballCamDeadDeg * RAD) return;
		this.yaw += diff * (1 - Math.exp(-AC.ballCamRate * dt));
	}
	project(x, y, z) {
		const v = new THREE.Vector3(x, y, z).project(this.camera);
		return { x: (v.x * 0.5 + 0.5) * this.w, y: (-v.y * 0.5 + 0.5) * this.h, behind: v.z > 1 };
	}
}
