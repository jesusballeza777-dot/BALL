// ═══════════════════════════════════════════════════════════════════════════
// Efectos del modo arcade [U-06] cosidos a mano [U-12, prompt 24 «Los del Estante»]: balón, estela, cambios del balón,
// habilidades, obstáculos, portería móvil, viento, géiseres, aceleradores, retos de la cancha y decorado de Luna,
// Volcán, Discoteca, Fondo marino y Selva.
//   · Chispas → retales de fieltro (borde de tijera dentada y pespunte), botones de cuatro agujeros y lentejuelas.
//   · Anillos de impacto → anillos de puntadas (pespunte de hilo con cruces).
//   · Placajes, caídas y botes → soplo de relleno de algodón.
//   · Gol → confeti de retales y botones, lentejuelas y serpentinas de hilo.
//   · Balón rápido, catapultas y vuelos → hilo que se desenrolla (cinta orientada a la cámara, con torsión y rizo).
//   · Postes del evento «Obstáculos» → carretes de pie y alfileteros gigantes: radio o.r y altura o.h exactos.
// Rendimiento (U-09): todo sale de pools creados al construir la vista (InstancedMesh y cintas de geometría fija);
// en cada fotograma solo se escriben matrices, colores y vértices. En LOW_END, la mitad de partículas.
// Legibilidad (U-10, QA-50): durante el juego nada usa mezcla aditiva; el hilo del balón es fino, sale de detrás de
// su superficie y toma el color del equipo que lo tocó; el soplo del bote se queda a ras de suelo.
// ═══════════════════════════════════════════════════════════════════════════

// ── Paleta y medidas de los efectos de tela (arte, sin efecto en el juego) ───────────────────────────
const TFX = {
	k: LOW_END ? 0.5 : 1, // reparto de partículas (modo ligero: la mitad)
	pool: { retal: 200, boton: 72, lentejuela: 96, pelusa: 110, viento: 72 },
	rings: 24,
	hilo: {
		period: 1.6, // studs por vuelta de la torsión del hilo
		ball: { pts: 44, w: 0.8, life: 0.65, minSpeed: 22, wob: 1.6, step: 0.35 },
		fly: { n: 4, pts: 26, w: 0.6, life: 0.5, wob: 1.2, step: 0.4 },
		serp: { n: 8, pts: 40, w: 0.5, life: 1.4, wob: 0.5, step: 0.25, dur: 2.6 },
		teleport: 12, // un salto mayor que esto (saque, gol) corta el hilo
	},
	col: { hilo: '#d9a441', crudo: '#f7ecd2', algodon: '#fffaf0', algodon2: '#efe6d6', madera: '#c99a5e', maderaOscura: '#8a5a2e', metal: '#d8d8e0', tinta: '#2a2420', fuego: '#ff8a1e' },
	fieltro: ['#c0252b', '#2e5e8c', '#e0a93a', '#5fb39a', '#e07a5f', '#8c6bc8', '#f7ecd2'],
	botones: ['#96643a', '#f3ead8', '#c0252b', '#2e5e8c', '#e0a93a'],
	hilos: [['#E0A93A', '#8a5a18'], ['#8C6BC8', '#3d2a66'], ['#E07A5F', '#6e2a18'], ['#5FB39A', '#1f5246']], // los de los carretes de U-12
	cojin: ['#c0252b', '#e07a5f', '#8c6bc8', '#2e5e8c'],
	alfiler: ['#c0252b', '#ffc23c', '#2e5e8c', '#5fb39a', '#f7ecd2', '#8c6bc8'],
	disco: ['#ff4fa3', '#3fe0ff', '#ffcd46', '#b07cff', '#ffffff'],
};
// Colores en caché: ningún THREE.Color nuevo en cada fotograma.
const TFX_COL = {};
const tfxCol = (hex) => TFX_COL[hex] || (TFX_COL[hex] = new THREE.Color(hex));
const tfxPick = (list) => list[(Math.random() * list.length) | 0];
let TFX_TMP = null;
const tfxTmp = () => TFX_TMP || (TFX_TMP = { m: new THREE.Matrix4(), q: new THREE.Quaternion(), q2: new THREE.Quaternion(), e: new THREE.Euler(), p: new THREE.Vector3(), s: new THREE.Vector3(), z: new THREE.Vector3(0, 0, 1) });

// ── Texturas de tela pintadas en lienzo (en gris claro: el color de cada pieza las tiñe) ────────────
const tfxCircle = (g, x, y, r) => { g.beginPath(); g.arc(x, y, r, 0, TWO_PI); };
// Borde de tijera dentada (zigzag) alrededor de un polígono o un círculo.
function tfxPinked(g, pts, tooth) {
	g.beginPath();
	for (let s = 0; s < pts.length; s++) {
		const a = pts[s], b = pts[(s + 1) % pts.length], L = Math.hypot(b[0] - a[0], b[1] - a[1]), nx = -(b[1] - a[1]) / L, ny = (b[0] - a[0]) / L;
		const N = Math.max(2, Math.round(L / tooth) & ~1);
		for (let k = 0; k < N; k++) { const t = k / N, o = k % 2 ? tooth * 0.7 : 0; g.lineTo(a[0] + (b[0] - a[0]) * t + nx * o, a[1] + (b[1] - a[1]) * t + ny * o); }
	}
	g.closePath();
}
const tfxRing = (cx, cy, r, n) => Array.from({ length: n }, (_, i) => [cx + Math.cos((i / n) * TWO_PI) * r, cy + Math.sin((i / n) * TWO_PI) * r]);
function tfxFelt(g, w, h, seed, amount) {
	const r = lcg(seed);
	for (let i = 0; i < amount; i++) { g.fillStyle = `rgba(0,0,0,${r() * 0.08})`; g.fillRect(r() * w, r() * h, 2, 2); }
}
const TFX_PAINT = {
	// Retal de fieltro: cuadrado de borde dentado con un pespunte blanco dentro.
	retal: [64, 64, (g, w, h) => {
		const m = 5;
		tfxPinked(g, [[m, m], [w - m, m], [w - m, h - m], [m, h - m]], 5);
		g.fillStyle = '#d2d2d2'; g.fill();
		g.save(); g.clip(); tfxFelt(g, w, h, 11, 260); g.restore();
		g.strokeStyle = '#ffffff'; g.lineWidth = 3; g.lineCap = 'round'; g.setLineDash([5, 5]); g.strokeRect(15, 15, w - 30, h - 30);
	}],
	// Botón de cuatro agujeros con su hilo cruzado (en las tapas del cilindro).
	boton: [64, 64, (g, w) => {
		const c = w / 2;
		g.fillStyle = '#cdcdcd'; tfxCircle(g, c, c, c - 1); g.fill();
		g.strokeStyle = '#ffffff'; g.lineWidth = 5; tfxCircle(g, c, c, c - 6); g.stroke();
		g.strokeStyle = 'rgba(0,0,0,.28)'; g.lineWidth = 2; tfxCircle(g, c, c, c - 10); g.stroke();
		g.strokeStyle = '#fff6dc'; g.lineWidth = 3; g.beginPath(); g.moveTo(c - 8, c - 8); g.lineTo(c + 8, c + 8); g.moveTo(c + 8, c - 8); g.lineTo(c - 8, c + 8); g.stroke();
		g.fillStyle = '#2a2420';
		for (const [dx, dy] of [[-8, -8], [8, -8], [-8, 8], [8, 8]]) { tfxCircle(g, c + dx, c + dy, 4); g.fill(); }
	}],
	// Lentejuela: disco con reflejo y agujero central.
	lentejuela: [32, 32, (g, w) => {
		const c = w / 2, gr = g.createRadialGradient(c * 0.7, c * 0.7, 1, c, c, c);
		gr.addColorStop(0, '#ffffff'); gr.addColorStop(0.55, '#dadada'); gr.addColorStop(1, '#8e8e8e');
		g.fillStyle = gr; tfxCircle(g, c, c, c - 1); g.fill();
		g.fillStyle = '#3a3030'; tfxCircle(g, c, c, c * 0.2); g.fill();
	}],
	// Pelusa de relleno de algodón: copos suaves con fibras sueltas.
	pelusa: [64, 64, (g, w, h) => {
		const r = lcg(5);
		for (let i = 0; i < 8; i++) {
			const x = w / 2 + (r() - 0.5) * w * 0.34, y = h / 2 + (r() - 0.5) * h * 0.3, rad = w * (0.17 + r() * 0.1);
			const gr = g.createRadialGradient(x, y, 0, x, y, rad);
			gr.addColorStop(0, 'rgba(255,255,255,.95)'); gr.addColorStop(0.6, 'rgba(255,255,255,.72)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
			g.fillStyle = gr; g.fillRect(0, 0, w, h);
		}
		g.strokeStyle = 'rgba(255,255,255,.6)'; g.lineWidth = 1;
		for (let i = 0; i < 26; i++) {
			const a = r() * TWO_PI, r0 = w * 0.18, r1 = w * (0.36 + r() * 0.1), b = a + (r() - 0.5) * 0.9;
			g.beginPath(); g.moveTo(w / 2 + Math.cos(a) * r0, h / 2 + Math.sin(a) * r0); g.quadraticCurveTo(w / 2 + Math.cos(b) * r1 * 0.8, h / 2 + Math.sin(b) * r1 * 0.8, w / 2 + Math.cos(a) * r1, h / 2 + Math.sin(a) * r1); g.stroke();
		}
		const sh = g.createLinearGradient(0, h * 0.4, 0, h); sh.addColorStop(0, 'rgba(120,100,80,0)'); sh.addColorStop(1, 'rgba(120,100,80,.16)');
		g.globalCompositeOperation = 'source-atop'; g.fillStyle = sh; g.fillRect(0, 0, w, h); g.globalCompositeOperation = 'source-over';
	}],
	// Anillo de puntadas: pespunte grueso con cruces por dentro.
	puntadas: [256, 256, (g, w) => {
		const c = w / 2;
		g.lineCap = 'round'; g.strokeStyle = '#ffffff'; g.lineWidth = 10; g.setLineDash([18, 12]); tfxCircle(g, c, c, c - 10); g.stroke(); g.setLineDash([]);
		g.globalAlpha = 0.75; g.lineWidth = 4;
		for (let i = 0; i < 28; i++) {
			const a = (i / 28) * TWO_PI, x = c + Math.cos(a) * (c - 32), y = c + Math.sin(a) * (c - 32);
			g.beginPath(); g.moveTo(x - 5, y - 5); g.lineTo(x + 5, y + 5); g.moveTo(x + 5, y - 5); g.lineTo(x - 5, y + 5); g.stroke();
		}
		g.globalAlpha = 1;
	}],
	// Hilo retorcido (se repite a lo largo de la cinta).
	hilo: [64, 16, (g, w, h) => {
		g.fillStyle = '#dcdcdc'; g.fillRect(0, 0, w, h);
		g.lineWidth = 3;
		for (let x = -h; x < w + h; x += 8) {
			g.strokeStyle = '#a4a4a4'; g.beginPath(); g.moveTo(x, 0); g.lineTo(x + h, h); g.stroke();
			g.strokeStyle = '#ffffff'; g.beginPath(); g.moveTo(x + 3, 0); g.lineTo(x + 3 + h, h); g.stroke();
		}
		const e = g.createLinearGradient(0, 0, 0, h); e.addColorStop(0, 'rgba(0,0,0,.25)'); e.addColorStop(0.25, 'rgba(0,0,0,0)'); e.addColorStop(0.75, 'rgba(0,0,0,0)'); e.addColorStop(1, 'rgba(0,0,0,.3)');
		g.fillStyle = e; g.fillRect(0, 0, w, h);
	}, true],
	// Hilo enrollado de un carrete (vueltas horizontales).
	bobina: [128, 64, (g, w, h) => {
		g.fillStyle = '#e2e2e2'; g.fillRect(0, 0, w, h);
		for (let y = 0; y < h; y += 3) { g.strokeStyle = y % 6 ? '#f8f8f8' : '#b8b8b8'; g.lineWidth = 1.4; g.beginPath(); g.moveTo(0, y); g.lineTo(w, y + 1.5); g.stroke(); }
	}, true],
	// Acolchado en rombos con pespunte (barreras y cojines).
	acolchado: [128, 128, (g, w, h) => {
		g.fillStyle = '#d6d6d6'; g.fillRect(0, 0, w, h);
		for (let y = 0; y <= h; y += 32) for (let x = 0; x <= w; x += 32) for (const o of [0, 16]) {
			const gr = g.createRadialGradient(x + o, y + o, 1, x + o, y + o, 15); gr.addColorStop(0, 'rgba(255,255,255,.55)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
			g.fillStyle = gr; g.fillRect(x + o - 16, y + o - 16, 32, 32);
		}
		for (let i = -h; i < w + h; i += 32) {
			g.strokeStyle = 'rgba(0,0,0,.28)'; g.lineWidth = 3; g.setLineDash([]);
			g.beginPath(); g.moveTo(i, 0); g.lineTo(i + h, h); g.moveTo(i + h, 0); g.lineTo(i, h); g.stroke();
			g.strokeStyle = '#ffffff'; g.lineWidth = 2; g.setLineDash([5, 4]);
			g.beginPath(); g.moveTo(i + 3, 0); g.lineTo(i + 3 + h, h); g.moveTo(i + h + 3, 0); g.lineTo(i + 3, h); g.stroke();
		}
		g.setLineDash([]);
	}, true],
	// Cojín del alfiletero: seis gajos con costura hundida.
	cojin: [256, 128, (g, w, h) => {
		const n = 6, gw = w / n;
		for (let i = 0; i < n; i++) {
			const gr = g.createLinearGradient(i * gw, 0, (i + 1) * gw, 0);
			gr.addColorStop(0, '#9a9a9a'); gr.addColorStop(0.5, '#f4f4f4'); gr.addColorStop(1, '#9a9a9a');
			g.fillStyle = gr; g.fillRect(i * gw, 0, gw, h);
		}
		tfxFelt(g, w, h, 23, 900);
		g.strokeStyle = '#fff6dc'; g.lineWidth = 2; g.setLineDash([4, 4]);
		for (let i = 0; i < n; i++) for (const o of [-5, 5]) { g.beginPath(); g.moveTo(i * gw + o, 0); g.lineTo(i * gw + o, h); g.stroke(); }
		g.setLineDash([]);
	}],
	// Tul de las auras de habilidad: red fina con dobladillo pespunteado abajo.
	tul: [64, 128, (g, w, h) => {
		g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = 1.5;
		for (let i = -h; i < w + h; i += 10) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + h * 0.5, h); g.moveTo(i + h * 0.5, 0); g.lineTo(i, h); g.stroke(); }
		g.fillStyle = 'rgba(255,255,255,.75)'; g.fillRect(0, h - 16, w, 16);
		g.strokeStyle = '#ffffff'; g.lineWidth = 3; g.setLineDash([6, 5]); g.beginPath(); g.moveTo(0, h - 8); g.lineTo(w, h - 8); g.stroke(); g.setLineDash([]);
	}, true],
	// Parche de fieltro de los aceleradores: borde dentado, pespunte y rayo cosido.
	parche: [256, 256, (g, w) => {
		const c = w / 2;
		tfxPinked(g, tfxRing(c, c, c - 4, 48), 8); g.fillStyle = '#d4d4d4'; g.fill();
		g.save(); g.clip(); tfxFelt(g, w, w, 31, 1600); g.restore();
		g.strokeStyle = '#ffffff'; g.lineWidth = 5; g.lineCap = 'round'; g.setLineDash([12, 9]); tfxCircle(g, c, c, c - 26); g.stroke();
		const bolt = [[0.08, -0.62], [-0.3, 0.06], [-0.02, 0.06], [-0.1, 0.62], [0.32, -0.1], [0.04, -0.1], [0.16, -0.62]].map(([x, y]) => [c + x * c, c + y * c]);
		g.setLineDash([]); g.beginPath(); bolt.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath();
		g.fillStyle = '#ffffff'; g.fill(); g.strokeStyle = '#9a9a9a'; g.lineWidth = 4; g.setLineDash([8, 6]); g.stroke(); g.setLineDash([]);
	}],
	// Etiqueta de fieltro de la tapa de un carrete.
	etiqueta: [128, 128, (g, w) => {
		const c = w / 2;
		tfxPinked(g, tfxRing(c, c, c - 3, 32), 6); g.fillStyle = '#f0f0f0'; g.fill();
		g.strokeStyle = '#9a9a9a'; g.lineWidth = 4; g.setLineDash([9, 7]); tfxCircle(g, c, c, c - 16); g.stroke(); g.setLineDash([]);
		g.fillStyle = '#6a5a4a'; tfxCircle(g, c, c, c * 0.2); g.fill();
	}],
	// Diana de fieltro: aros dentados con pespunte y un botón en el centro.
	diana: [256, 256, (g, w) => {
		const c = w / 2, cols = ['#c0252b', '#f7ecd2', '#2e5e8c', '#f7ecd2', '#e0a93a'];
		for (let i = 0; i < 5; i++) {
			const r = c - 3 - i * 24;
			tfxPinked(g, tfxRing(c, c, r, 40 - i * 4), 6); g.fillStyle = cols[i]; g.fill();
			g.strokeStyle = i % 2 ? '#c0252b' : '#fff6dc'; g.lineWidth = 3; g.setLineDash([7, 6]); tfxCircle(g, c, c, r - 9); g.stroke(); g.setLineDash([]);
		}
		g.fillStyle = '#96643a'; tfxCircle(g, c, c, 14); g.fill();
		g.fillStyle = '#2a2420'; for (const [dx, dy] of [[-5, -5], [5, -5], [-5, 5], [5, 5]]) { tfxCircle(g, c + dx, c + dy, 2.6); g.fill(); }
	}],
	// Tela tensada del bastidor (reto del aro): lino crudo con una estrella pespunteada.
	tela: [128, 128, (g, w) => {
		const c = w / 2;
		g.fillStyle = '#fbf3e0'; g.fillRect(0, 0, w, w);
		g.globalAlpha = 0.18; g.fillStyle = '#8a6a4a';
		for (let i = 0; i < w; i += 3) { g.fillRect(0, i, w, 1); g.fillRect(i, 0, 1, w); }
		g.globalAlpha = 1; g.strokeStyle = TFX.col.hilo; g.lineWidth = 4; g.lineCap = 'round'; g.setLineDash([7, 5]);
		g.beginPath();
		for (let k = 0; k <= 10; k++) { const r = k % 2 ? c * 0.24 : c * 0.55, a = -Math.PI / 2 + (k * Math.PI) / 5; g.lineTo(c + Math.cos(a) * r, c + Math.sin(a) * r); }
		g.stroke(); g.setLineDash([]);
	}],
	// Columna de relleno del géiser: copos de algodón que suben.
	nube: [128, 256, (g, w, h) => {
		const r = lcg(41);
		for (let i = 0; i < 40; i++) {
			const x = r() * w, y = r() * h, rad = 14 + r() * 20;
			for (const oy of [-h, 0, h]) {
				const gr = g.createRadialGradient(x, y + oy, 0, x, y + oy, rad);
				gr.addColorStop(0, 'rgba(255,255,255,.9)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
				g.fillStyle = gr; g.fillRect(x - rad, y + oy - rad, rad * 2, rad * 2);
			}
		}
	}, true],
};
const TFX_TEX = {};
function tfxTex(kind) {
	if (TFX_TEX[kind]) return TFX_TEX[kind];
	const [w, h, paint, rep] = TFX_PAINT[kind];
	const t = canvasTex(w, h, (g, W, H) => { g.clearRect(0, 0, W, H); paint(g, W, H); });
	if (rep) t.wrapS = t.wrapT = THREE.RepeatWrapping;
	return (TFX_TEX[kind] = t);
}

// Balón por defecto: BL-01 «Estrella Clásica» de lona (05k_balones.js). Si no estuviera, uno de lona sencillo.
function trapoBallTexture() {
	if (typeof ballDesignTexture === 'function') { const t = ballDesignTexture('BL01'); if (t) return t; }
	return canvasTex(512, 256, (g, w, h) => {
		g.fillStyle = '#efe3c6'; g.fillRect(0, 0, w, h);
		for (let i = 0; i < 6; i++) if (i % 2 === 0) { g.fillStyle = '#c0252b'; g.fillRect((i * w) / 6, 0, w / 6, h); }
		g.strokeStyle = '#f7ecd2'; g.lineWidth = 3; g.setLineDash([9, 7]);
		for (let i = 0; i < 6; i++) { g.beginPath(); g.moveTo((i * w) / 6 + 6, 0); g.lineTo((i * w) / 6 + 6, h); g.stroke(); }
		g.setLineDash([]);
	});
}
const MUT_COLORS = { Gigante: '#ffc23c', Mini: '#3fe0ff', Saltarina: '#7cff6b', Flotante: '#b9a7ff', Rapida: '#ff4fa3', Pesada: '#7a5a3a' };
const ABILITY_COLORS = { Gigante: '#ffd54a', PlacajeArea: '#ff5a46', Imparable: '#a0703a', Supersalto: '#5fd3c9', Iman: '#b04bff', Turbo: '#3fe0ff', Supertiro: '#ff8a1e' };

// ── Pool de piezas de tela (una InstancedMesh por forma) ─────────────────────────────────────────────
// Cada pieza vuela con gravedad y rozamiento, gira al caer y, si toca el suelo, se queda tumbada hasta que se encoge.
class TelaPool {
	constructor(scene, geo, mat, n, o) {
		this.n = n; this.bill = !!o.billboard; this.lie = o.lie || null; this.floor = o.floor;
		const m = (this.mesh = new THREE.InstancedMesh(geo, mat, n));
		m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); m.frustumCulled = false; m.name = o.name; m.castShadow = false;
		this.items = [];
		for (let i = 0; i < n; i++) {
			m.setColorAt(i, tfxCol('#ffffff'));
			this.items.push({ on: false, x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, rx: 0, ry: 0, rz: 0, wx: 0, wy: 0, wz: 0, s: 1, t: 0, life: 1, grav: 0, drag: 0, grow: 0, rest: false, c: new THREE.Color() });
		}
		m.instanceColor.setUsage(THREE.DynamicDrawUsage);
		m.count = 0; m.visible = false; scene.add(m); this.cur = 0;
	}
	// Sin objetos nuevos: argumentos sueltos. Si el pool está lleno, se recicla la pieza siguiente.
	spawn(x, y, z, vx, vy, vz, s, life, hex, grav, drag, grow) {
		let q = null;
		for (let k = 0; k < this.n; k++) { const i = (this.cur + k) % this.n; if (!this.items[i].on) { q = this.items[i]; this.cur = (i + 1) % this.n; break; } }
		if (!q) { q = this.items[this.cur]; this.cur = (this.cur + 1) % this.n; }
		q.on = true; q.x = x; q.y = y; q.z = z; q.vx = vx; q.vy = vy; q.vz = vz;
		q.rx = Math.random() * TWO_PI; q.ry = Math.random() * TWO_PI; q.rz = Math.random() * TWO_PI;
		q.wx = (Math.random() - 0.5) * 14; q.wy = (Math.random() - 0.5) * 10; q.wz = (Math.random() - 0.5) * 14;
		q.s = s; q.t = 0; q.life = life; q.grav = grav; q.drag = drag; q.grow = grow || 0; q.rest = false; q.c.copy(tfxCol(hex));
		return q;
	}
	update(dt, camQ) {
		const m = this.mesh, T = tfxTmp();
		let k = 0;
		for (const q of this.items) {
			if (!q.on) continue;
			q.t += dt;
			if (q.t >= q.life) { q.on = false; continue; }
			if (!q.rest) {
				const dmp = Math.exp(-q.drag * dt);
				q.vx *= dmp; q.vz *= dmp; q.vy = q.vy * dmp - q.grav * dt;
				q.x += q.vx * dt; q.y += q.vy * dt; q.z += q.vz * dt;
				q.rx += q.wx * dt; q.ry += q.wy * dt; q.rz += q.wz * dt;
				if (q.y < this.floor) {
					q.y = this.floor;
					if (this.lie) { q.rest = true; if (this.lie === 'plano') { q.rx = -Math.PI / 2; q.ry = 0; } else { q.rx = 0; q.rz = 0; } }
					else { q.vy = Math.max(0, q.vy); }
				}
			}
			const f = Math.min(1, (q.life - q.t) / 0.35), sc = q.s * f * (1 + (q.grow * q.t) / q.life);
			if (this.bill) { T.q2.setFromAxisAngle(T.z, q.rz); T.q.copy(camQ).multiply(T.q2); }
			else { T.e.set(q.rx, q.ry, q.rz); T.q.setFromEuler(T.e); }
			T.m.compose(T.p.set(q.x, q.y, q.z), T.q, T.s.set(sc, sc, sc));
			m.setMatrixAt(k, T.m); m.setColorAt(k, q.c); k++;
		}
		m.count = k; m.visible = k > 0;
		if (k) { m.instanceMatrix.needsUpdate = true; m.instanceColor.needsUpdate = true; }
	}
}

// ── Cinta de hilo: tira orientada a la cámara que sigue una cabeza; lo más viejo se riza y se afina ──
class HiloCinta {
	constructor(scene, n, w, step, name) {
		this.n = n; this.w = w; this.step = step; this.count = 0; this.total = 0; this.owner = null;
		this.pts = new Float32Array(n * 3); this.age = new Float32Array(n); this.len = new Float32Array(n);
		this.pos = new Float32Array(n * 6); this.uv = new Float32Array(n * 4);
		const idx = [];
		for (let i = 0; i < n - 1; i++) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
		const g = new THREE.BufferGeometry();
		g.setAttribute('position', new THREE.BufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage));
		g.setAttribute('uv', new THREE.BufferAttribute(this.uv, 2).setUsage(THREE.DynamicDrawUsage));
		g.setIndex(idx); g.setDrawRange(0, 0);
		const tex = tfxTex('hilo');
		this.mat = new THREE.MeshBasicMaterial({ map: tex, color: TFX.col.hilo, side: THREE.DoubleSide, transparent: true, depthWrite: false });
		this.mesh = new THREE.Mesh(g, this.mat); this.mesh.frustumCulled = false; this.mesh.visible = false; this.mesh.name = name;
		this.colHex = TFX.col.hilo;
		scene.add(this.mesh);
	}
	color(hex) { if (hex !== this.colHex) { this.colHex = hex; this.mat.color.copy(tfxCol(hex)); } }
	reset() { this.count = 0; this.mesh.visible = false; }
	push(x, y, z) {
		const P = this.pts;
		if (this.count > 0) {
			const x0 = P[0], y0 = P[1], z0 = P[2], a0 = this.age[0], d = Math.hypot(x - x0, y - y0, z - z0);
			if (d > TFX.hilo.teleport) this.count = 0; // saque o gol: el hilo se corta
			else if (d < this.step && this.count > 1) { P[0] = x; P[1] = y; P[2] = z; return; }
			else {
				// Con pocos fotogramas por segundo, puntos intermedios para que el rizo no se vea a tramos rectos.
				const sub = Math.min(4, Math.floor(d / (this.step * 2)));
				for (let j = 1; j <= sub; j++) { const f = j / (sub + 1); this.add(x0 + (x - x0) * f, y0 + (y - y0) * f, z0 + (z - z0) * f, a0 * (1 - f), d / (sub + 1)); }
				this.add(x, y, z, 0, d / (sub + 1));
				return;
			}
		}
		this.add(x, y, z, 0, 0);
	}
	add(x, y, z, age, dl) {
		const P = this.pts, n = this.n;
		this.total += dl;
		P.copyWithin(3, 0, (n - 1) * 3); this.age.copyWithin(1, 0, n - 1); this.len.copyWithin(1, 0, n - 1);
		P[0] = x; P[1] = y; P[2] = z; this.age[0] = age; this.len[0] = this.total;
		this.count = Math.min(n, this.count + 1);
	}
	update(dt, cam, life, wob) {
		const P = this.pts, A = this.age, L = this.len, pos = this.pos, uv = this.uv;
		for (let i = 0; i < this.count; i++) A[i] += dt;
		while (this.count > 0 && A[this.count - 1] > life) this.count--;
		const c = this.count;
		this.mesh.visible = c >= 2;
		if (c < 2) return;
		const per = TFX.hilo.period;
		for (let i = 0; i < c; i++) {
			const i0 = Math.max(0, i - 1), i1 = Math.min(c - 1, i + 1);
			const tx = P[i0 * 3] - P[i1 * 3], ty = P[i0 * 3 + 1] - P[i1 * 3 + 1], tz = P[i0 * 3 + 2] - P[i1 * 3 + 2];
			const ox = cam.x - P[i * 3], oy = cam.y - P[i * 3 + 1], oz = cam.z - P[i * 3 + 2];
			let sx = ty * oz - tz * oy, sy = tz * ox - tx * oz, sz = tx * oy - ty * ox;
			const sl = Math.hypot(sx, sy, sz) || 1; sx /= sl; sy /= sl; sz /= sl;
			const a = A[i], k = 1 - a / life;
			// Se desenrolla: lo más viejo se riza (desplazamiento lateral y vertical que crece con la edad).
			const ph = a * 11 + L[i] * 0.9, curl = wob * a * Math.sin(ph), lift = wob * a * 0.6 * Math.cos(ph);
			const bx = P[i * 3] + sx * curl, by = P[i * 3 + 1] + sy * curl + lift, bz = P[i * 3 + 2] + sz * curl;
			const hw = (this.w / 2) * Math.min(1, 0.45 + i * 0.3) * Math.pow(Math.max(0, k), 0.6);
			pos[i * 6] = bx + sx * hw; pos[i * 6 + 1] = by + sy * hw; pos[i * 6 + 2] = bz + sz * hw;
			pos[i * 6 + 3] = bx - sx * hw; pos[i * 6 + 4] = by - sy * hw; pos[i * 6 + 5] = bz - sz * hw;
			const u = L[i] / per;
			uv[i * 4] = u; uv[i * 4 + 1] = 0; uv[i * 4 + 2] = u; uv[i * 4 + 3] = 1;
		}
		const g = this.mesh.geometry;
		g.setDrawRange(0, (c - 1) * 6);
		g.attributes.position.needsUpdate = true; g.attributes.uv.needsUpdate = true;
	}
}

// ── Postes del evento «Obstáculos»: piezas compartidas por radio y altura ───────────────────────────
// La silueta es exactamente un cilindro de radio o.r y altura o.h (lo que choca en 04b_arcade.js).
const TFX_OBS = {};
function tfxObsKit(r, h) {
	const key = r + '|' + h;
	if (TFX_OBS[key]) return TFX_OBS[key];
	const fh = Math.min(0.6, h * 0.12);
	const wound = tfxTex('bobina');
	return (TFX_OBS[key] = {
		fh,
		flange: new THREE.CylinderGeometry(r, r, fh, 28),
		core: new THREE.CylinderGeometry(r * 0.84, r * 0.84, 1, 28, 1, true),
		dome: new THREE.SphereGeometry(1, 24, 10, 0, TWO_PI, 0, Math.PI / 2),
		label: new THREE.CircleGeometry(r * 0.6, 24),
		tail: new THREE.BoxGeometry(0.14, 1, 0.14),
		shaft: new THREE.CylinderGeometry(0.06, 0.06, 1, 5),
		head: new THREE.SphereGeometry(0.24, 10, 8),
		wood: lamb(TFX.col.madera), woodDark: lamb(TFX.col.maderaOscura), metal: lamb(TFX.col.metal),
		labelMat: lamb('#f3ead8', { map: tfxTex('etiqueta') }),
		thread: TFX.hilos.map(([base]) => lamb(base, { map: wound })),
		tailMat: TFX.hilos.map(([base]) => lamb(base)),
		cushion: TFX.cojin.map((c) => lamb(c, { map: tfxTex('cojin') })),
		heads: TFX.alfiler.map((c) => lamb(c)),
	});
}

Object.assign(View.prototype, {
	buildArcade(sim) {
		const sc = this.scene, name = sim.opts.stadium;
		this.deco = [];
		const fx = (this.fx2 = { rings: [], obstacles: new Map(), barriers: [], auras: new Map(), fc: null, tela: null, wind: null });
		this.buildTela();
		// Halo del balón cuando cambia.
		this.ballHalo = new THREE.Mesh(new THREE.SphereGeometry(1, 20, 14), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0, depthWrite: false, side: THREE.BackSide }));
		sc.add(this.ballHalo);
		// Barreras que cierran la línea de gol fuera de la boca cuando la portería se mueve: cojines acolchados en
		// mostaza con un vivo de hilo crudo arriba (la textura se repite según el largo, sin estirarse).
		const pipGeo = new THREE.CylinderGeometry(0.7, 0.7, 1, 10), pipMat = lamb(TFX.col.crudo, { map: tfxTex('hilo') });
		for (const sx of [-1, 1]) for (let k = 0; k < 2; k++) {
			const tex = tfxTex('acolchado').clone(); tex.needsUpdate = true;
			const m = new THREE.Group(); m.name = 'PH_BarreraAcolchada';
			const panel = new THREE.Mesh(new THREE.BoxGeometry(1.2, 6, 1), lamb('#e0a93a', { map: tex })); panel.castShadow = true; m.add(panel);
			const pip = new THREE.Mesh(pipGeo, pipMat); pip.rotation.x = Math.PI / 2; pip.position.y = 3; m.add(pip);
			m.visible = false; sc.add(m); fx.barriers.push({ m, sx, k, tex });
		}
		// Viento: hilos sueltos y rizados que cruzan el campo dando vueltas (una InstancedMesh).
		const nw = Math.round(TFX.pool.viento * TFX.k), curl = [];
		for (let i = 0; i <= 8; i++) { const u = i / 8; curl.push(new THREE.Vector3((u - 0.5) * 5, Math.sin(u * TWO_PI * 1.5) * 0.35, Math.cos(u * TWO_PI * 1.5) * 0.35)); }
		const wm = new THREE.InstancedMesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(curl), 10, 0.14, 3, false), lamb('#ffffff'), nw);
		wm.instanceMatrix.setUsage(THREE.DynamicDrawUsage); wm.frustumCulled = false; wm.visible = false; wm.name = 'PH_HilosViento';
		for (let i = 0; i < nw; i++) wm.setColorAt(i, tfxCol(i % 3 === 0 ? TFX.col.hilo : i % 3 === 1 ? TFX.col.crudo : TFX.fieltro[i % TFX.fieltro.length]));
		sc.add(wm);
		fx.wind = { m: wm, seeds: Array.from({ length: nw }, () => ({ x: (Math.random() * 2 - 1) * HL, y: 1 + Math.random() * 10, z: (Math.random() * 2 - 1) * HW, ph: Math.random() * TWO_PI, spin: 2 + Math.random() * 4 })) };
		// Rocas (Luna, Volcán).
		for (const s of Stadium.structures(name)) if (s.kind === 'Roca') {
			if (name === 'Selva') { // tocón de árbol con musgo
				const t = new THREE.Mesh(new THREE.CylinderGeometry(s.radius, s.radius * 1.15, 3.2, 14), new THREE.MeshLambertMaterial({ color: '#6e4628' })); t.position.set(s.x, 1.6, s.z); t.castShadow = true; sc.add(t);
				const top = new THREE.Mesh(new THREE.CylinderGeometry(s.radius * 0.95, s.radius * 0.95, 0.2, 14), new THREE.MeshLambertMaterial({ color: '#58c05a' })); top.position.set(s.x, 3.25, s.z); sc.add(top);
				continue;
			}
			// [U-16] Piedra facetada con el color y el acento de su estadio (cristales, coral, obsidiana y brasa): 05i_u09fx.js.
			this.vfxRock(s, name);
		}
		// Géiseres (Volcán): cojín acolchado con vivo de hilo y columna de relleno de algodón que sube.
		this.geyserMeshes = [];
		const cotton = tfxTex('nube');
		for (const g of sim.geysers || []) {
			const base = new THREE.Mesh(new THREE.CylinderGeometry(g.r, g.r * 1.3, 0.8, 24), lamb('#e07a5f', { map: tfxTex('acolchado') }));
			base.position.set(g.x, 0.4, g.z); base.name = 'PH_GeiserCojin'; sc.add(base);
			const rim = new THREE.Mesh(new THREE.TorusGeometry(g.r, 0.28, 6, 28), lamb(TFX.col.hilo)); rim.rotation.x = Math.PI / 2; rim.position.set(g.x, 0.8, g.z); sc.add(rim);
			const jet = new THREE.Mesh(new THREE.CylinderGeometry(g.r * 0.7, g.r, 30, 18, 1, true), new THREE.MeshBasicMaterial({ map: cotton, color: '#fff6ea', transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide }));
			jet.position.set(g.x, 15, g.z); sc.add(jet);
			this.geyserMeshes.push({ base, jet, t: -9, g });
		}
		// Aceleradores (Discoteca, Selva): parche de fieltro con un rayo cosido y un anillo de puntadas que gira.
		this.padMeshes = [];
		for (const p of (sim.pads || []).filter((q) => !q.global)) { // las placas globales (U-09) las dibuja 05i y U-12 las mueve
			const m = new THREE.Mesh(new THREE.CircleGeometry(p.r, 28), new THREE.MeshBasicMaterial({ map: tfxTex('parche'), color: name === 'Selva' ? '#7cff6b' : '#3fe0ff', transparent: true, opacity: 0.85, depthWrite: false }));
			m.rotation.x = -Math.PI / 2; m.position.set(p.x, 0.14, p.z); m.name = 'PH_ParcheTurbo'; sc.add(m);
			const arrow = new THREE.Mesh(new THREE.PlaneGeometry(p.r * 2, p.r * 2), new THREE.MeshBasicMaterial({ map: tfxTex('puntadas'), color: '#ffffff', transparent: true, opacity: 0.9, depthWrite: false }));
			arrow.rotation.x = -Math.PI / 2; arrow.position.set(p.x, 0.18, p.z); sc.add(arrow);
			this.padMeshes.push({ m, arrow });
		}
		// Decorado de los estadios nuevos.
		const big = Math.max(1, KX), dz = HW - 32;
		if (name === 'Luna') {
			const earth = new THREE.Mesh(new THREE.SphereGeometry(40 * big, 32, 24), new THREE.MeshLambertMaterial({ color: '#4696e6', emissive: '#0c2a55' }));
			earth.position.set(-140 * big, 120 * big, -300 * big - dz); sc.add(earth);
			const sp = new Float32Array(1500 * 3);
			for (let i = 0; i < 1500; i++) { const a = Math.random() * TWO_PI, b = Math.random() * Math.PI * 0.45, r = 600 * big; sp[i * 3] = Math.cos(a) * Math.cos(b) * r; sp[i * 3 + 1] = Math.sin(b) * r + 20; sp[i * 3 + 2] = Math.sin(a) * Math.cos(b) * r; }
			const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(sp, 3));
			sc.add(new THREE.Points(g, new THREE.PointsMaterial({ color: '#ffffff', size: 1.6, sizeAttenuation: false })));
			for (let i = 0; i < 18; i++) { const c = new THREE.Mesh(new THREE.TorusGeometry(4 + Math.random() * 6, 1.2, 6, 18), new THREE.MeshLambertMaterial({ color: '#8e92a0' })); c.rotation.x = Math.PI / 2; const a = Math.random() * TWO_PI, r = (HL + 40 + Math.random() * 120) * 1; c.position.set(Math.cos(a) * r, 0.3, Math.sin(a) * (HW + 40 + Math.random() * 80)); sc.add(c); }
		} else if (name === 'Volcan') {
			for (const sx of [-1, 1]) {
				const v = new THREE.Mesh(new THREE.ConeGeometry(70 * big, 110 * big, 20, 1, true), new THREE.MeshPhongMaterial({ color: '#5a3a44', flatShading: true, shininess: 5 }));
				v.position.set(sx * 150 * big, 40 * big, -190 * big - dz); sc.add(v);
				const lava = new THREE.Mesh(new THREE.CircleGeometry(16 * big, 20), new THREE.MeshBasicMaterial({ color: '#ff5a46' }));
				lava.rotation.x = -Math.PI / 2; lava.position.set(sx * 150 * big, 95 * big, -190 * big - dz); sc.add(lava);
			}
			const sea = new THREE.Mesh(new THREE.PlaneGeometry(1400 * big, 1400 * big), new THREE.MeshBasicMaterial({ color: '#ff7a59' }));
			sea.rotation.x = -Math.PI / 2; sea.position.y = -0.3; sc.add(sea);
			this.lavaSea = sea;
		} else if (name === 'Disco') {
			this.discoLights = [];
			for (let i = 0; i < 6; i++) {
				const col = ['#ff4fa3', '#3fe0ff', '#ffcd46'][i % 3];
				const L = new THREE.PointLight(col, 1.1, 140); L.position.set((i - 2.5) * 30 * KX, 30, (i % 2 ? 1 : -1) * 20); sc.add(L);
				const ball = new THREE.Mesh(new THREE.SphereGeometry(3, 16, 12), new THREE.MeshBasicMaterial({ color: col })); ball.position.copy(L.position); sc.add(ball);
				this.discoLights.push({ L, ball, ph: i });
			}
			// Bola de lentejuelas (la de espejos, cosida).
			const mirror = new THREE.Mesh(new THREE.IcosahedronGeometry(7, 1), new THREE.MeshPhongMaterial({ color: '#e8e8f0', map: tfxTex('lentejuela'), shininess: 120, flatShading: true, emissive: '#333333' }));
			mirror.position.set(0, 42, 0); sc.add(mirror); this.mirrorBall = mirror;
		} else if (name === 'Marino') this.buildMarino(big, dz);
		else if (name === 'Selva') this.buildSelva(big, dz);
		if (this.applyDefaultBall) this.applyDefaultBall(sim); // [U-12] balón de tela por defecto (05k_balones.js)
	},
	// ── Pools de tela: piezas, anillos de puntadas, hilos y serpentinas (una vez por partido) ─────────
	buildTela() {
		const sc = this.scene, fx = this.fx2, K = TFX.k, P = TFX.pool, H = TFX.hilo;
		const felt = lamb('#ffffff', { map: tfxTex('retal'), alphaTest: 0.5, side: THREE.DoubleSide });
		const side = lamb('#ffffff'), cap = lamb('#ffffff', { map: tfxTex('boton') });
		const seq = new THREE.MeshPhongMaterial({ color: '#ffffff', map: tfxTex('lentejuela'), alphaTest: 0.5, side: THREE.DoubleSide, shininess: 90, specular: '#ffffff' });
		const fluff = new THREE.MeshBasicMaterial({ color: '#ffffff', map: tfxTex('pelusa'), transparent: true, depthWrite: false });
		const T = (fx.tela = {
			retal: new TelaPool(sc, new THREE.PlaneGeometry(1, 1), felt, Math.round(P.retal * K), { name: 'PH_TelaRetales', lie: 'plano', floor: 0.1 }),
			boton: new TelaPool(sc, new THREE.CylinderGeometry(0.5, 0.5, 0.14, 12), [side, cap, cap], Math.round(P.boton * K), { name: 'PH_TelaBotones', lie: 'boton', floor: 0.1 }),
			lentejuela: new TelaPool(sc, new THREE.CircleGeometry(0.5, 10), seq, Math.round(P.lentejuela * K), { name: 'PH_TelaLentejuelas', lie: 'plano', floor: 0.08 }),
			pelusa: new TelaPool(sc, new THREE.PlaneGeometry(1, 1), fluff, Math.round(P.pelusa * K), { name: 'PH_TelaPelusa', billboard: true, floor: 0.3 }),
			ball: [0, 1].map(() => new HiloCinta(sc, H.ball.pts, H.ball.w, H.ball.step, 'PH_HiloBalon')), ballCur: 0, ballOn: false, unroll: 0,
			fly: Array.from({ length: H.fly.n }, () => new HiloCinta(sc, H.fly.pts, H.fly.w, H.fly.step, 'PH_HiloVuelo')), flyMap: new Map(),
			serp: Array.from({ length: Math.max(2, Math.round(H.serp.n * K)) }, () => Object.assign(new HiloCinta(sc, H.serp.pts, H.serp.w, H.serp.step, 'PH_Serpentina'), { head: { on: false, x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, t: 0, ph: 0, R: 1 } })),
		});
		// Anillos de puntadas (pool fijo: antes se creaba una malla por anillo).
		const rg = new THREE.PlaneGeometry(2, 2), rt = tfxTex('puntadas');
		for (let i = 0; i < TFX.rings; i++) {
			const m = new THREE.Mesh(rg, new THREE.MeshBasicMaterial({ map: rt, transparent: true, depthWrite: false, side: THREE.DoubleSide }));
			m.rotation.x = -Math.PI / 2; m.visible = false; m.name = 'PH_AnilloPuntadas'; sc.add(m);
			fx.rings.push({ m, r0: 1, r1: 1, dur: 1, t: 0, on: false, spin: 0 });
		}
		// Tul de las auras.
		fx.auraGeo = new THREE.CylinderGeometry(2.2, 2.6, 7, 20, 1, true);
		tfxTex('tul').repeat.set(5, 1);
		// El confeti del gol (05_render.js) pasa a ser de lentejuelas: mismo reparto, otra forma.
		if (this.cf && this.cf.pts) {
			const old = this.cf.pts.material;
			this.cf.pts.material = new THREE.PointsMaterial({ size: 0.9, map: tfxTex('lentejuela'), vertexColors: true, transparent: true, alphaTest: 0.4, depthWrite: false });
			old.dispose();
		}
		return T;
	},
	ring(x, z, color, r0, r1, dur, y = 0.25) {
		const R = this.fx2 && this.fx2.rings;
		if (!R || !R.length) return;
		let s = null, old = null;
		for (const q of R) { if (!q.on) { s = q; break; } if (!old || q.t / q.dur > old.t / old.dur) old = q; }
		s = s || old;
		s.on = true; s.t = 0; s.r0 = r0; s.r1 = r1; s.dur = dur; s.spin = (Math.random() < 0.5 ? -1 : 1) * (1.5 + Math.random());
		s.m.position.set(x, y, z); s.m.material.color.copy(tfxCol(color)); s.m.material.opacity = 0.95; s.m.scale.setScalar(Math.max(0.01, r0)); s.m.visible = true;
	},
	// Las «chispas» de siempre, ahora de tela: retales del color pedido (y alguno crudo), botones y lentejuelas.
	sparks(x, y, z, color, n = 18, speed = 18) {
		const T = this.fx2 && this.fx2.tela;
		if (!T) return;
		const N = Math.max(1, Math.round(n * TFX.k));
		for (let i = 0; i < N; i++) {
			const a = Math.random() * TWO_PI, e = Math.random() * 0.8 + 0.2, vx = Math.cos(a) * speed * e, vy = 8 + Math.random() * speed, vz = Math.sin(a) * speed * e, roll = Math.random();
			if (roll < 0.55) T.retal.spawn(x, y, z, vx, vy, vz, 0.7 + Math.random() * 0.6, 0.9 + Math.random() * 0.5, i % 3 === 2 ? TFX.col.crudo : color, 30, 1.6);
			else if (roll < 0.8) T.boton.spawn(x, y, z, vx, vy, vz, 0.55 + Math.random() * 0.3, 1.0 + Math.random() * 0.4, i % 2 ? color : tfxPick(TFX.botones), 40, 0.6);
			else T.lentejuela.spawn(x, y, z, vx, vy, vz, 0.45, 0.9 + Math.random() * 0.3, color, 26, 1.2);
		}
	},
	// Soplo de relleno de algodón (placajes, caídas, catapultas, géiseres).
	puff(x, y, z, n, r = 1.5, up = 3, size = 1.2) {
		const T = this.fx2 && this.fx2.tela;
		if (!T) return;
		const N = Math.max(1, Math.round(n * TFX.k));
		for (let i = 0; i < N; i++) {
			const a = Math.random() * TWO_PI, d = Math.random() * r, s = 2 + Math.random() * 4;
			T.pelusa.spawn(x + Math.cos(a) * d, y + (Math.random() - 0.3) * up * 0.3, z + Math.sin(a) * d, Math.cos(a) * s, up * (0.4 + Math.random() * 0.8), Math.sin(a) * s, size * (0.7 + Math.random() * 0.6), 0.7 + Math.random() * 0.35, Math.random() < 0.5 ? TFX.col.algodon : TFX.col.algodon2, -1.5, 2.6, 0.9);
		}
	},
	// Soplo del bote: corona de pelusa a ras de suelo, fuera de la silueta del balón.
	bouncePuff(x, z, v) {
		const T = this.fx2 && this.fx2.tela;
		if (!T) return;
		const N = Math.max(3, Math.round(clamp(v / 4, 4, 9) * TFX.k));
		for (let i = 0; i < N; i++) {
			const a = (i / N) * TWO_PI + Math.random() * 0.5, r0 = BR * 0.95, s = 4 + v * 0.3 + Math.random() * 3, sz = 1.2 + Math.random() * 0.6;
			T.pelusa.spawn(x + Math.cos(a) * r0, sz * 0.45, z + Math.sin(a) * r0, Math.cos(a) * s, 1 + Math.random() * 1.5, Math.sin(a) * s, sz, 0.55 + Math.random() * 0.2, Math.random() < 0.6 ? TFX.col.algodon : TFX.col.algodon2, 2, 3.2, 0.8);
		}
	},
	// Confeti de gol: retales y botones del equipo y serpentinas de hilo que caen rizándose.
	telaConfeti(x, y, z, teamKey, k = 1) {
		const T = this.fx2 && this.fx2.tela;
		if (!T) return;
		const Tm = C.Teams[teamKey] || C.Teams.A, pal = [Tm.color, Tm.light, TFX.col.crudo, '#e0a93a', BRAND.VerdeFieltro];
		const nR = Math.round(70 * k * TFX.k), nB = Math.round(26 * k * TFX.k);
		for (let i = 0; i < nR; i++) { const a = Math.random() * TWO_PI, s = (8 + Math.random() * 26) * k; T.retal.spawn(x, y, z, Math.cos(a) * s, (22 + Math.random() * 34) * k, Math.sin(a) * s, 1.4 + Math.random() * 1.0, 3.4 + Math.random(), pal[i % pal.length], 26, 1.3); }
		for (let i = 0; i < nB; i++) { const a = Math.random() * TWO_PI, s = (8 + Math.random() * 22) * k; T.boton.spawn(x, y, z, Math.cos(a) * s, (20 + Math.random() * 30) * k, Math.sin(a) * s, 1.0 + Math.random() * 0.5, 3.2, i % 2 ? pal[0] : tfxPick(TFX.botones), 34, 0.7); }
		let ns = Math.max(2, Math.round((k >= 1 ? 6 : 3) * TFX.k)), i = 0;
		for (const R of T.serp) {
			if (ns <= 0) break;
			const h = R.head;
			if (h.on) continue;
			const a = Math.random() * TWO_PI, s = (6 + Math.random() * 12) * k;
			h.on = true; h.t = 0; h.x = x + (Math.random() - 0.5) * 6; h.y = y + 2; h.z = z + (Math.random() - 0.5) * 6;
			h.vx = Math.cos(a) * s; h.vy = (18 + Math.random() * 16) * Math.max(0.5, k); h.vz = Math.sin(a) * s; h.ph = Math.random() * TWO_PI; h.R = 0.8 + Math.random() * 0.8;
			R.reset(); R.color(i++ % 2 ? pal[0] : TFX.col.hilo); ns--;
		}
	},
	// Carrete de pie o alfiletero gigante (por parejas simétricas). Raíz: el grupo que mueve U-12 (05n_u12fx.js).
	obstacleModel(o, idx) {
		const K = tfxObsKit(o.r, o.h), r = o.r, h = o.h, pair = Math.floor(idx / 2), pin = pair % 2 === 1;
		const g = new THREE.Group(), body = new THREE.Group(); g.add(body); g.userData.body = body; g.name = pin ? 'PH_Alfiletero' : 'PH_CarreteDePie';
		const add = (geo, mat, y, sy, shadow) => { const m = new THREE.Mesh(geo, mat); m.position.y = y; if (sy) m.scale.y = sy; m.castShadow = !!shadow; body.add(m); return m; };
		const fh = K.fh, top = pin ? h * 0.5 : h, ti = pair % K.thread.length, coreH = top - 2 * fh;
		add(K.flange, K.wood, fh / 2, 0, true);
		add(K.core, K.thread[ti], fh + coreH / 2, coreH, true);
		add(K.flange, K.wood, top - fh / 2, 0, true);
		const tl = add(K.tail, K.tailMat[ti], fh + coreH * 0.45, coreH * 0.55); tl.position.x = r * 0.86; // cabo suelto del hilo
		if (!pin) { const lb = add(K.label, K.labelMat, h + 0.005); lb.rotation.x = -Math.PI / 2; return g; }
		// Cojín de gajos y alfileres clavados: las cabezas nunca pasan de o.h ni de o.r.
		const R = r * 0.96, L0 = 0.75, hr = 0.24, dh = h - top - L0 - hr - 0.05;
		const dome = add(K.dome, K.cushion[pair % K.cushion.length], top, 0, true); dome.scale.set(R, dh, R);
		const up = new THREE.Vector3(0, 1, 0), n = new THREE.Vector3();
		[[0, 0], [0.75, 0.3], [0.75, 1.9], [0.75, 3.5], [0.75, 5.1], [0.45, 2.6]].forEach(([th, az], i) => {
			const st = Math.sin(th), ct = Math.cos(th), sx = R * st * Math.cos(az), sz = R * st * Math.sin(az), sy = top + dh * ct;
			n.set((st / R) * Math.cos(az), ct / dh, (st / R) * Math.sin(az)).normalize();
			let len = L0;
			while (len > 0.2 && (Math.hypot(sx + n.x * len, sz + n.z * len) + hr > r || sy + n.y * len + hr > h)) len -= 0.05;
			const sh = new THREE.Mesh(K.shaft, K.metal); sh.scale.y = len; sh.position.set(sx + (n.x * len) / 2, sy + (n.y * len) / 2, sz + (n.z * len) / 2); sh.quaternion.setFromUnitVectors(up, n); body.add(sh);
			const hd = new THREE.Mesh(K.head, K.heads[(pair + i) % K.heads.length]); hd.position.set(sx + n.x * len, sy + n.y * len, sz + n.z * len); body.add(hd);
		});
		return g;
	},
	onArcadeEvent(k, d) {
		if (!this.fx2) return;
		const sim = this.sim;
		if (k === 'ability') {
			const p = d.p, col = ABILITY_COLORS[d.name] || '#ffffff';
			if (d.name === 'PlacajeArea') { this.ring(p.x, p.z, col, 1, ARC.Abilities.PlacajeArea.radius, 0.45); this.ring(p.x, p.z, TFX.col.crudo, 1, ARC.Abilities.PlacajeArea.radius * 0.8, 0.35); this.puff(p.x, 1, p.z, 10, ARC.Abilities.PlacajeArea.radius * 0.5, 2, 1.3); if (p.human) this.shake = Math.max(this.shake, 0.6); }
			else this.ring(p.x, p.z, col, 1.5, 7, 0.5);
			this.sparks(p.x, 3, p.z, col, 16, 14);
		} else if (k === 'shot') {
			const p = d.p;
			this.ring(p.x, p.z, d.supershot ? '#ff8a1e' : '#ffffff', 1, 4 + d.f * 6, 0.3);
			// [U-07] Cada tipo de tiro se ve distinto: perfecto (oro), de primera (azul), volea (blanco), sobrecarga (pelusa).
			if (d.quality === 'perfecto') { this.ring(p.x, p.z, '#ffc23c', 2, 14, 0.5); this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, '#ffc23c', 22, 22); this.flash = Math.max(this.flash || 0, 0.12); }
			if (d.quality === 'sobrecarga') this.puff(p.x, 2, p.z, 8, 1.2, 2, 1);
			if (d.firstTime) this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, '#3fe0ff', 16, 18);
			if (d.volley) this.ring(sim.ball.x, sim.ball.z, '#ffffff', 1, 9, 0.35);
			if (p.human) { this.kick = 0.12 + d.f * 0.18 + (d.quality === 'perfecto' ? 0.12 : 0); this.shake = Math.max(this.shake, 0.15 + d.f * 0.35); }
		} else if (k === 'clearance') {
			this.ring(d.p.x, d.p.z, '#3fa8ff', 1.5, 10, 0.4); this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, '#bfeaff', 14, 16);
		} else if (k === 'fieldChallengeEnd' && d.done && d.data) {
			const col = C.Teams[d.team].color, x = d.data.x || sim.ball.x, z = d.data.z !== undefined ? d.data.z : sim.ball.z;
			this.ring(x, clamp(z, -HW + 1, HW - 1), '#ffc23c', 2, 16, 0.7); this.sparks(x, d.data.y || 3, clamp(z, -HW + 1, HW - 1), col, 30, 22);
			for (const p of sim.players) if (p.team === d.team) this.ring(p.x, p.z, '#3fe0ff', 1, 5, 0.4);
		} else if (k === 'mutator') {
			this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, MUT_COLORS[d.name] || '#ffffff', 30, 20);
			this.ring(sim.ball.x, sim.ball.z, MUT_COLORS[d.name] || '#ffffff', 2, 14, 0.6);
		} else if (k === 'bumper') {
			this.sparks(d.o.x, d.o.h, d.o.z, TFX.col.hilo, 8, 10);
		} else if (k === 'hurl') {
			this.sparks(d.q.x, 3, d.q.z, '#ff5a46', 14, 16);
		} else if (k === 'geyser') {
			for (const g of this.geyserMeshes) { g.t = this.t; this.puff(g.g.x, 2, g.g.z, 10, g.g.r * 0.6, 14, 1.8); }
		} else if (k === 'boostPad') {
			this.ring(d.p.x, d.p.z, '#3fe0ff', 1, 5, 0.3);
		} else if (k === 'goal') {
			const col = C.Teams[d.team].color, gx = d.team === 'A' ? HL : -HL, gz = mouthOf(d.team === 'A' ? 1 : -1).z;
			this.ring(gx, gz, col, 2, 30, 0.9, 0.3); this.ring(gx, gz, TFX.col.crudo, 2, 22, 0.75, 0.32);
			this.flash = 0.6;
		} else if (k === 'bounce') {
			this.bouncePuff(sim.ball.x, sim.ball.z, d.v || 6);
			if ((d.v || 0) > 16) this.ring(sim.ball.x, sim.ball.z, TFX.col.crudo, BR * 0.6, BR * 1.6, 0.3, 0.12);
		} else if (k === 'post') {
			this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, TFX.col.crudo, 5, 12);
		} else if (k === 'tackle' && d.q) {
			const q = d.q;
			this.puff(q.x, q.y + 2.6, q.z, d.foul ? 14 : 11, 1.6, 4, 2.2);
			this.sparks(q.x, q.y + 3, q.z, C.Teams[q.team].color, 3, 8); // un retal de la camiseta
		} else if (k === 'doubleTackle' && d.q) {
			this.puff(d.q.x, d.q.y + 2.6, d.q.z, 18, 2.2, 5, 2); this.ring(d.q.x, d.q.z, TFX.col.crudo, 1, 6, 0.4);
		} else if (k === 'fall' && d.p) this.puff(d.p.x, 0.6, d.p.z, 7, 2, 2, 1.5);
		else if (k === 'land' && d.p) this.puff(d.p.x, 0.4, d.p.z, 4, 1.4, 1.4, 1.2);
		else if (k === 'shove' && d.q) this.puff(d.q.x, d.q.y + 3, d.q.z, 5, 1.2, 2.5, 1.2);
		else if (k === 'stumble' && d.p) this.puff(d.p.x, 0.5, d.p.z, 3, 1, 1.5, 0.8);
		else if (k === 'catapult' && d.L) { this.puff(d.L.x, 0.5, d.L.z, 8, 2, 3, 1.2); this.ring(d.L.x, d.L.z, TFX.col.hilo, 1, 6, 0.35); }
	},
	// Hilos (balón, vuelos y serpentinas) y piezas de tela, cada fotograma.
	updateTela(dt) {
		const T = this.fx2.tela, sim = this.sim, b = sim.ball, cam = this.camera, H = TFX.hilo;
		// Balón rápido: el hilo se desenrolla desde detrás de su superficie, girando con él.
		const sp = hyp(b.vx, b.vz) + Math.abs(b.vy) * 0.5, emit = !b.holder && sp > H.ball.minSpeed;
		if (emit && !T.ballOn) { T.ballCur = 1 - T.ballCur; T.ball[T.ballCur].reset(); } // nueva tirada: la anterior se apaga sola
		T.ballOn = emit;
		if (emit) {
			const v = Math.hypot(b.vx, b.vy, b.vz) || 1, ux = b.vx / v, uy = b.vy / v, uz = b.vz / v;
			let ex = -uz, ey = 0, ez = ux, el = Math.hypot(ex, ez);
			if (el < 0.2) { ex = 1; ez = 0; el = 1; }
			ex /= el; ez /= el;
			const gx = uy * ez - uz * ey, gy = uz * ex - ux * ez, gz = ux * ey - uy * ex; // segundo eje perpendicular
			T.unroll += (dt * sp) / BR;
			const ca = Math.cos(T.unroll), sa = Math.sin(T.unroll), cb = 0.64, sb = 0.77;
			const dx = -ux * cb + (ex * ca + gx * sa) * sb, dy = -uy * cb + (ey * ca + gy * sa) * sb, dz = -uz * cb + (ez * ca + gz * sa) * sb;
			const R = T.ball[T.ballCur];
			R.push(b.x + dx * BR, b.y + dy * BR, b.z + dz * BR);
			const mut = sim.mut && sim.mut.name;
			R.color(b.fireUntil > sim.t ? TFX.col.fuego : mut ? MUT_COLORS[mut] : b.lastTouch && C.Teams[b.lastTouch.team] ? C.Teams[b.lastTouch.team].color : TFX.col.hilo);
		}
		for (const R of T.ball) R.update(dt, cam.position, H.ball.life, H.ball.wob);
		// Catapultas y vuelos: hilo del color del equipo desde la cintura del que vuela.
		for (const p of sim.players) {
			const fl = p.state === 'Lanzado';
			let R = T.flyMap.get(p);
			if (fl && !R) {
				for (const q of T.fly) if (!q.owner && q.count === 0) { R = q; break; }
				if (R) { R.owner = p; R.reset(); R.color(C.Teams[p.team].color); T.flyMap.set(p, R); }
			}
			if (R) { if (fl) R.push(p.x, p.y + 3, p.z); else { R.owner = null; T.flyMap.delete(p); } }
		}
		for (const R of T.fly) R.update(dt, cam.position, H.fly.life, H.fly.wob);
		// Serpentinas del gol: una cabeza que cae rizándose y deja la cinta detrás.
		for (const R of T.serp) {
			const h = R.head;
			if (h.on) {
				h.t += dt;
				if (h.t > H.serp.dur) h.on = false;
				else {
					const dmp = Math.exp(-1.6 * dt);
					h.vx *= dmp; h.vz *= dmp; h.vy = h.vy * dmp - 16 * dt;
					h.x += h.vx * dt; h.y = Math.max(0.2, h.y + h.vy * dt); h.z += h.vz * dt;
					const a = h.t * 9 + h.ph;
					R.push(h.x + Math.cos(a) * h.R, h.y + Math.sin(a * 0.5) * 0.3, h.z + Math.sin(a) * h.R);
				}
			}
			R.update(dt, cam.position, H.serp.life, H.serp.wob);
		}
		const q = cam.quaternion;
		T.retal.update(dt, q); T.boton.update(dt, q); T.lentejuela.update(dt, q); T.pelusa.update(dt, q);
	},
	updateArcade(dt) {
		const sim = this.sim, t = this.t, b = sim.ball, fx = this.fx2;
		if (!fx) return;
		// Balón: tamaño, halo del cambio y fuego del supertiro.
		const k = BR / (C.Ball.Diameter / 2);
		this.ballMesh.scale.setScalar(k); this.ballShadow.scale.multiplyScalar(k);
		const mut = sim.mut && sim.mut.name;
		const halo = this.ballHalo;
		halo.position.copy(this.ballMesh.position); halo.scale.setScalar(BR * (1.18 + Math.sin(t * 8) * 0.05));
		halo.material.opacity = mut ? 0.35 : (sim.mut && sim.mut.pending ? 0.2 + 0.2 * Math.sin(t * 20) : 0);
		halo.material.color.copy(tfxCol(mut ? MUT_COLORS[mut] : '#ffffff'));
		this.ballMesh.material.emissive.copy(tfxCol(b.fireUntil > sim.t ? '#ff5a00' : mut ? MUT_COLORS[mut] : '#000000'));
		this.ballMesh.material.emissiveIntensity = b.fireUntil > sim.t ? 0.9 : mut ? 0.25 : 0;
		// Jugadores: portero gigante, auras de tul de las habilidades.
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			const gs = sim.giantScale(p);
			const cur = m.root.scale.x; const nk = lerp(cur, gs, 1 - Math.exp(-10 * dt)); m.root.scale.setScalar(nk);
			const active = p.ab && sim.t < p.ab.activeUntil ? p.ab.name : (p.boostUntil > sim.t ? 'Turbo' : null);
			let aura = fx.auras.get(p);
			if (active && !aura) {
				aura = new THREE.Mesh(fx.auraGeo, new THREE.MeshBasicMaterial({ map: tfxTex('tul'), color: ABILITY_COLORS[active] || '#ffffff', transparent: true, opacity: 0.35, depthWrite: false, side: THREE.DoubleSide }));
				aura.name = 'PH_AuraTul'; this.scene.add(aura); fx.auras.set(p, aura);
			}
			if (!aura) continue;
			aura.visible = !!active;
			if (!active) continue;
			aura.material.color.copy(tfxCol(ABILITY_COLORS[active] || '#ffffff'));
			aura.position.set(p.x, p.y + 3.5 * nk, p.z); aura.scale.set(nk, nk, nk);
			aura.rotation.y += dt * 4; aura.material.opacity = 0.3 + 0.15 * Math.sin(t * 14);
			if ((active === 'Turbo' || active === 'Supertiro') && Math.random() < dt * 14) this.sparks(p.x - p.vx * 0.05, 1 + Math.random() * 4, p.z - p.vz * 0.05, ABILITY_COLORS[active], 1, 3);
		}
		for (const d of this.deco) d(dt, t);
		// Anillos de puntadas: crecen girando y se desvanecen.
		for (const r of fx.rings) {
			if (!r.on) continue;
			r.t += dt;
			const f = r.t / r.dur;
			if (f >= 1) { r.on = false; r.m.visible = false; continue; }
			r.m.scale.setScalar(Math.max(0.01, lerp(r.r0, r.r1, Math.sqrt(f)))); r.m.material.opacity = 0.95 * (1 - f); r.m.rotation.z += r.spin * dt;
		}
		// Obstáculos: carretes de pie y alfileteros; se cosen de golpe desde el suelo y se hunden al terminar.
		const obs = (sim.evt && sim.evt.obstacles) || [];
		for (let i = 0; i < obs.length; i++) {
			const o = obs[i];
			if (fx.obstacles.has(o)) continue;
			const g = this.obstacleModel(o, i);
			g.position.set(o.x, -o.h, o.z); this.scene.add(g); fx.obstacles.set(o, { g, born: t });
			this.sparks(o.x, 0.5, o.z, TFX.col.hilo, 6, 8); this.ring(o.x, o.z, TFX.col.crudo, o.r, o.r * 2.2, 0.45, 0.14);
		}
		for (const [o, v] of fx.obstacles) {
			if (obs.indexOf(o) < 0) { v.g.position.y -= dt * 30; if (v.g.position.y < -o.h - 1) { this.scene.remove(v.g); fx.obstacles.delete(o); } continue; }
			const f = clamp((t - v.born) / 0.35, 0, 1); v.g.position.y = lerp(-o.h, 0, backOut(f)); v.g.userData.body.rotation.y += dt * 0.5;
		}
		// Porterías móviles: cada boca se desplaza y estrecha; cojines acolchados cierran el resto de la línea de gol.
		const moving = !!(sim.evt && (sim.evt.name === 'PorteriaMovil' || sim.evt.name === 'PorteriaTamano'));
		for (const sx of [-1, 1]) {
			const g = this.goalGroups && this.goalGroups[sx];
			if (!g) continue;
			const mo = mouthOf(sx), kk = 1 - Math.exp(-12 * dt);
			g.position.z = mo.z; g.scale.z = lerp(g.scale.z, mo.hw / GW, kk); g.scale.y = lerp(g.scale.y, mo.h / F.GoalHeight, kk); // [U-07] el tamaño cambia
		}
		for (const br of fx.barriers) {
			const mo = mouthOf(br.sx);
			const z0 = br.k === 0 ? -HW : mo.z + mo.hw, z1 = br.k === 0 ? mo.z - mo.hw : HW;
			const len = Math.max(0.01, z1 - z0);
			br.m.visible = moving && len > 0.5;
			br.m.scale.z = len; br.m.position.set(br.sx * (HL + 0.6), 3, (z0 + z1) / 2);
			br.tex.repeat.x = Math.max(1, len / 6);
		}
		this.updateFieldChallenge(dt);
		// Campo con vida: late suavemente; en la fiesta (o en la Discoteca) cambia de color.
		const fm = this.fieldMesh && this.fieldMesh.material;
		const discoEvt = !!(sim.evt && sim.evt.name === 'Disco');
		if (fm) {
			const disco = discoEvt || sim.opts.stadium === 'Disco';
			if (disco) { const h = (t * 0.25) % 1; fm.color.setHSL(h, 0.9, 0.58); fm.emissive.setHSL((h + 0.5) % 1, 0.8, 0.08 + 0.06 * Math.max(0, Math.sin(t * 8))); }
			else { fm.color.setRGB(1, 1, 1); fm.emissive.setRGB(0.02 + 0.02 * Math.sin(t * 1.2), 0.03 + 0.02 * Math.sin(t * 1.2 + 1), 0.01); }
		}
		// Fiesta: llueven lentejuelas despacio cerca de la acción.
		if (discoEvt && fx.tela && Math.random() < dt * 12 * TFX.k) {
			const L = this.camLook;
			fx.tela.lentejuela.spawn(L.x + (Math.random() - 0.5) * 120, 22 + Math.random() * 6, clamp(L.z + (Math.random() - 0.5) * 80, -HW, HW), (Math.random() - 0.5) * 2, -2, (Math.random() - 0.5) * 2, 0.6 + Math.random() * 0.3, 5, tfxPick(TFX.disco), 6, 0.6);
		}
		if (this.discoLights) for (const d of this.discoLights) { d.L.intensity = 0.6 + 0.6 * Math.max(0, Math.sin(t * 6 + d.ph)); d.ball.position.y = 30 + Math.sin(t * 2 + d.ph) * 4; }
		if (this.mirrorBall) this.mirrorBall.rotation.y += dt * 0.8;
		if (this.lavaSea) this.lavaSea.material.color.setHSL(0.03, 1, 0.55 + 0.05 * Math.sin(t * 2));
		// Géiseres (la columna de relleno sube) y aceleradores (el anillo de puntadas gira).
		for (const g of this.geyserMeshes || []) { const e = t - g.t; g.jet.material.opacity = e < 0.8 ? 0.75 * (1 - e / 0.8) : 0; g.jet.scale.y = e < 0.8 ? 0.4 + e : 1; g.jet.material.map.offset.y = -t * 0.8; }
		for (const p of this.padMeshes || []) { p.m.material.opacity = 0.7 + 0.2 * Math.sin(t * 6); p.arrow.rotation.z += dt * 3; }
		// Viento: hilos rizados que cruzan dando vueltas y copos de pelusa.
		const wind = sim.evt && sim.evt.wind, W = fx.wind;
		W.m.visible = !!wind;
		if (wind) {
			const T = tfxTmp(), yaw = Math.atan2(-wind.z, wind.x), Lx = HL + 10, Lz = HW + 10;
			for (let i = 0; i < W.seeds.length; i++) {
				const s = W.seeds[i];
				s.x += wind.x * 60 * dt; s.z += wind.z * 60 * dt;
				if (s.x > Lx) s.x = -Lx; if (s.x < -Lx) s.x = Lx; if (s.z > Lz) s.z = -Lz; if (s.z < -Lz) s.z = Lz;
				T.e.set(t * s.spin + s.ph, yaw, 0, 'YXZ'); T.q.setFromEuler(T.e);
				T.m.compose(T.p.set(s.x, s.y + Math.sin(t * 2 + s.ph) * 0.6, s.z), T.q, T.s.set(1, 1, 1));
				W.m.setMatrixAt(i, T.m);
			}
			W.m.instanceMatrix.needsUpdate = true;
			if (fx.tela && Math.random() < dt * 16 * TFX.k) {
				const L = this.camLook, sz = -Math.sign(wind.z || 1), sx = -Math.sign(wind.x) || 0;
				fx.tela.pelusa.spawn(sx ? sx * (HL + 4) : L.x + (Math.random() - 0.5) * 100, 1 + Math.random() * 6, sx ? L.z + (Math.random() - 0.5) * 60 : sz * (HW + 4), wind.x * 40, 0.5, wind.z * 40, 1 + Math.random() * 0.6, 3.4, TFX.col.algodon, -0.3, 0.2, 0.3);
			}
		}
		if (fx.tela) this.updateTela(dt);
		// Golpe de cámara al disparar (micro-zoom).
		if (this.kick > 0) { this.kick = Math.max(0, this.kick - dt); this.camera.fov = lerp(this.camera.fov, C.Camera.FOV * (1 - this.kick * 0.5), 0.5); this.camera.updateProjectionMatrix(); }
	},
	// ── [U-07] Retos de la cancha: bastidor de bordar, zona pespunteada y diana de fieltro ─────
	updateFieldChallenge(dt) {
		const sim = this.sim, fc = sim.fc, fx = this.fx2, t = this.t;
		const want = fc && fc.name && fc.data && fc.name !== 'Pases' ? fc : null;
		if (fx.fc && (!want || fx.fc.data !== want.data)) { this.scene.remove(fx.fc.g); fx.fc = null; }
		if (want && !fx.fc) {
			const g = new THREE.Group(), d = want.data;
			if (want.name === 'Aro') {
				// Bastidor de bordar: dos aros de madera con su tornillo y la tela tensada (se ve el balón a través).
				const hoop = new THREE.Group(); hoop.name = 'PH_Bastidor';
				const outer = new THREE.Mesh(new THREE.TorusGeometry(d.r + 0.2, 0.3, 8, 48), lamb(TFX.col.madera)); hoop.add(outer);
				const inner = new THREE.Mesh(new THREE.TorusGeometry(d.r - 0.15, 0.24, 8, 48), lamb('#b5824a')); hoop.add(inner);
				const clampB = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.9, 0.9), lamb(TFX.col.madera)); clampB.position.y = d.r + 0.7; hoop.add(clampB);
				const screw = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.2, 1.6, 8), lamb(TFX.col.metal)); screw.rotation.x = Math.PI / 2; screw.position.y = d.r + 0.7; hoop.add(screw);
				hoop.rotation.y = Math.PI / 2; g.add(hoop); g.userData.spin = hoop;
				const veil = new THREE.Mesh(new THREE.CircleGeometry(d.r - 0.15, 40), new THREE.MeshBasicMaterial({ map: tfxTex('tela'), transparent: true, opacity: 0.32, side: THREE.DoubleSide, depthWrite: false }));
				veil.rotation.y = Math.PI / 2; g.add(veil);
				const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, d.y - d.r, 6), lamb(TFX.col.maderaOscura)); pole.position.y = -(d.y - d.r) / 2 - d.r; g.add(pole);
				g.position.set(d.x, d.y, d.z);
			} else if (want.name === 'Zona') {
				const edge = new THREE.Mesh(new THREE.PlaneGeometry(d.r * 2, d.r * 2), new THREE.MeshBasicMaterial({ map: tfxTex('puntadas'), color: '#ffc23c', transparent: true, opacity: 0.9, side: THREE.DoubleSide, depthWrite: false }));
				edge.rotation.x = -Math.PI / 2; g.add(edge); g.userData.edge = edge;
				const fill = new THREE.Mesh(new THREE.CircleGeometry(d.r - 0.9, 40), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.38, side: THREE.DoubleSide, depthWrite: false }));
				fill.rotation.x = -Math.PI / 2; fill.position.y = 0.02; fill.scale.setScalar(0.01); g.add(fill); g.userData.fill = fill;
				g.position.set(d.x, 0.12, d.z);
			} else if (want.name === 'Diana') {
				const disc = new THREE.Mesh(new THREE.CircleGeometry(d.r, 40), new THREE.MeshBasicMaterial({ map: tfxTex('diana'), side: THREE.DoubleSide }));
				disc.name = 'PH_DianaFieltro'; g.add(disc); g.position.set(d.x, d.y, d.z - Math.sign(d.z) * 0.4);
				const halo = new THREE.Mesh(new THREE.TorusGeometry(d.r + 0.3, 0.3, 6, 40), lamb('#e0a93a')); halo.position.z = -Math.sign(d.z) * 0.01; g.add(halo);
			}
			g.userData.born = t;
			this.scene.add(g); fx.fc = { g, data: want.data, name: want.name };
			this.sparks(want.data.x, want.data.y || 1, clamp(want.data.z, -HW + 1, HW - 1), '#ffc23c', 18, 14);
		}
		if (!fx.fc) return;
		const g = fx.fc.g, e = t - g.userData.born, left = fc.until - sim.t;
		g.scale.setScalar(backOut(clamp(e / 0.4, 0, 1)) * (left < 3 ? 0.9 + 0.1 * Math.sin(t * 18) : 1));
		if (fx.fc.name === 'Aro') g.userData.spin.rotation.x += dt * 0.8;
		if (fx.fc.name === 'Zona') {
			const pr = fc.data.prog, team = pr.A >= pr.B ? 'A' : 'B', f = clamp(Math.max(pr.A, pr.B) / FCH.List.Zona.hold, 0, 1);
			g.userData.fill.scale.setScalar(Math.max(0.01, f)); g.userData.fill.material.color.copy(tfxCol(C.Teams[team].color));
			g.userData.edge.material.opacity = 0.6 + 0.35 * Math.sin(t * 6); g.userData.edge.rotation.z += dt * 0.6;
		}
	},
	// ── [U-08] Fondo marino: corales, algas, peces, burbujas y rayos de sol ──────────────────────────
	buildMarino(big, dz) {
		const sc = this.scene, r = lcg(7), spread = (n, f) => Array.from({ length: n }, (_, i) => f(i));
		const away = (k) => (r() < 0.85 ? -(HW + 26 + r() * 70 * k) : HW + 120 + r() * 60); // la banda de la cámara queda libre
		const corals = ['#ff7a8c', '#ffb04a', '#c85aff', '#4ad8c0', '#ff4fa3'];
		for (let i = 0; i < 26 * big; i++) {
			const g = new THREE.Group(), col = corals[i % corals.length], x = (r() * 2 - 1) * (HL + 90 * big), z = away(big);
			for (let k = 0; k < 4; k++) { const c = new THREE.Mesh(new THREE.ConeGeometry(1.4 + r() * 1.4, 7 + r() * 12, 7), new THREE.MeshLambertMaterial({ color: col })); c.position.set((r() - 0.5) * 5, 3.5 + r() * 3, (r() - 0.5) * 5); c.rotation.set((r() - 0.5) * 0.5, 0, (r() - 0.5) * 0.5); g.add(c); }
			g.position.set(x, 0, z); sc.add(g);
		}
		const weeds = spread(30 * big, () => { const w = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.6, 26 + r() * 22, 6), new THREE.MeshLambertMaterial({ color: '#2fbf6a' })); w.position.set((r() * 2 - 1) * (HL + 100 * big), 13, away(big)); sc.add(w); return { w, ph: r() * 6 }; });
		this.deco.push((dt, t) => { for (const k of weeds) { k.w.rotation.z = Math.sin(t * 0.9 + k.ph) * 0.12; k.w.rotation.x = Math.cos(t * 0.7 + k.ph) * 0.08; } });
		for (let i = 0; i < 7; i++) { const sh = new THREE.Mesh(new THREE.ConeGeometry(14 + r() * 10, 140, 16, 1, true), new THREE.MeshBasicMaterial({ color: '#aaf0ff', transparent: true, opacity: 0.1, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide })); sh.position.set((r() * 2 - 1) * HL * 1.4, 70, away(0.6)); sh.rotation.z = (r() - 0.5) * 0.3; sc.add(sh); }
		const fishes = spread(9, (i) => {
			const g = new THREE.Group(), col = ['#ffa02e', '#3fb8ff', '#ff4fa3', '#ffe14d'][i % 4];
			const body = new THREE.Mesh(new THREE.SphereGeometry(1.5, 10, 8), new THREE.MeshLambertMaterial({ color: col })); body.scale.set(1.8, 1, 0.7); g.add(body);
			const tail = new THREE.Mesh(new THREE.ConeGeometry(1.1, 2.2, 4), new THREE.MeshLambertMaterial({ color: col })); tail.rotation.z = Math.PI / 2; tail.position.x = -3.3; g.add(tail);
			const eye = new THREE.Mesh(new THREE.SphereGeometry(0.28, 6, 5), new THREE.MeshBasicMaterial({ color: '#111' })); eye.position.set(1.9, 0.4, 0.9); g.add(eye);
			g.scale.setScalar(1.3 + r() * 1.2); sc.add(g);
			return { g, tail, x: (r() * 2 - 1) * HL * 1.6, y: 14 + r() * 34, z: -(HW + 30 + r() * 50), sp: 5 + r() * 7, dir: r() < 0.5 ? 1 : -1, ph: r() * 6 };
		});
		this.deco.push((dt, t) => { for (const f of fishes) { f.x += f.dir * f.sp * dt; if (Math.abs(f.x) > HL * 1.8) f.dir *= -1; f.g.position.set(f.x, f.y + Math.sin(t * 1.3 + f.ph) * 2, f.z); f.g.rotation.y = f.dir > 0 ? 0 : Math.PI; f.tail.rotation.y = Math.sin(t * 9 + f.ph) * 0.5; } });
		const nb = LOW_END ? 60 : 96, bp = new Float32Array(nb * 3), seed = spread(nb, () => ({ x: (r() * 2 - 1) * (HL + 40), z: (r() * 2 - 1) * (HW + 40), s: 3 + r() * 5, y: r() * 90 }));
		const bg = new THREE.BufferGeometry(); bg.setAttribute('position', new THREE.BufferAttribute(bp, 3));
		const bubbles = new THREE.Points(bg, new THREE.PointsMaterial({ color: '#e8fbff', map: vfxTex.soft(), size: 2, transparent: true, opacity: 0.75, depthWrite: false, sizeAttenuation: true })); bubbles.frustumCulled = false; sc.add(bubbles); // [U-16] burbujas redondas
		this.deco.push((dt, t) => { for (let i = 0; i < nb; i++) { const b = seed[i]; b.y += b.s * dt; if (b.y > 100) b.y = 0; bp[i * 3] = b.x + Math.sin(t + i) * 1.2; bp[i * 3 + 1] = b.y; bp[i * 3 + 2] = b.z; } bg.attributes.position.needsUpdate = true; });
	},
	// ── [U-08] Selva: árboles gigantes, lianas, antorchas y luciérnagas ──────────────────────────────
	buildSelva(big, dz) {
		const sc = this.scene, r = lcg(11), away = (k) => (r() < 0.85 ? -(HW + 22 + r() * 60 * k) : HW + 120 + r() * 60);
		const greens = ['#2f9a46', '#3dbf5a', '#238a3c', '#58d070'];
		for (let i = 0; i < 24 * big; i++) {
			const h = 36 + r() * 36, x = (r() * 2 - 1) * (HL + 80 * big), z = away(big), g = new THREE.Group();
			const trunk = new THREE.Mesh(new THREE.CylinderGeometry(2.2, 3.4, h, 9), new THREE.MeshLambertMaterial({ color: '#6e4628' })); trunk.position.y = h / 2; g.add(trunk);
			for (let k = 0; k < 3; k++) { const cn = new THREE.Mesh(new THREE.SphereGeometry(11 - k * 2.4, 12, 9), new THREE.MeshLambertMaterial({ color: greens[(i + k) % 4] })); cn.position.set((r() - 0.5) * 6, h - 2 + k * 5, (r() - 0.5) * 6); cn.scale.y = 0.75; g.add(cn); }
			const vine = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.2, h * 0.6, 4), new THREE.MeshLambertMaterial({ color: '#2f8a3a' })); vine.position.set(5, h * 0.6, 0); g.add(vine);
			g.position.set(x, 0, z); sc.add(g);
		}
		for (const sx of [-1, 1]) for (let k = 0; k < 4; k++) { // antorchas a lo largo de las bandas
			const x = (k - 1.5) * (HL / 2) * 0.9, z = sx * (HW + 4.5), pole = new THREE.Mesh(new THREE.CylinderGeometry(0.25, 0.3, 9, 6), new THREE.MeshLambertMaterial({ color: '#6e4628' })); pole.position.set(x, 4.5, z); sc.add(pole);
			const fl = new THREE.Mesh(new THREE.ConeGeometry(0.9, 2.6, 6), new THREE.MeshBasicMaterial({ color: '#ffb02e' })); fl.position.set(x, 10.2, z); sc.add(fl); this.deco.push((dt, t) => { fl.scale.set(1 + Math.sin(t * 13 + x) * 0.12, 1 + Math.sin(t * 9 + z) * 0.2, 1); });
		}
		// [U-16] Luciérnagas redondas (antes se veían como cuadrados blancos) y solo por fuera del juego: bandas, fondos y gradas.
		const nf = LOW_END ? 40 : 64, fp = new Float32Array(nf * 3), seed = Array.from({ length: nf }, () => { const side = r() < 0.7; return { x: side ? (r() * 2 - 1) * (HL + 20) : (r() < 0.5 ? -1 : 1) * (HL + 4 + r() * 18), y: 3 + r() * 14, z: side ? (r() < 0.5 ? -1 : 1) * (HW + 3 + r() * 16) : (r() * 2 - 1) * HW, ph: r() * 6 }; });
		const fg = new THREE.BufferGeometry(); fg.setAttribute('position', new THREE.BufferAttribute(fp, 3));
		const flies = new THREE.Points(fg, new THREE.PointsMaterial({ color: '#fff3a0', map: vfxTex.soft(), size: 2.2, transparent: true, opacity: 0.9, depthWrite: false, blending: THREE.AdditiveBlending })); flies.frustumCulled = false; sc.add(flies);
		this.deco.push((dt, t) => { for (let i = 0; i < nf; i++) { const b = seed[i]; fp[i * 3] = b.x + Math.sin(t * 0.6 + b.ph) * 6; fp[i * 3 + 1] = b.y + Math.sin(t * 1.1 + b.ph) * 2; fp[i * 3 + 2] = b.z + Math.cos(t * 0.5 + b.ph) * 6; } fg.attributes.position.needsUpdate = true; flies.material.opacity = 0.65 + 0.3 * Math.sin(t * 3); });
	},
});

// El confeti del gol de 05_render.js (ahora lentejuelas) se acompaña de retales, botones y serpentinas de hilo.
const _tfxConfettiAt = View.prototype.confettiAt;
View.prototype.confettiAt = function (x, y, z, teamKey, k = 1) {
	_tfxConfettiAt.call(this, x, y, z, teamKey, k);
	if (this.fx2 && this.fx2.tela) this.telaConfeti(x, y, z, teamKey, k);
};
