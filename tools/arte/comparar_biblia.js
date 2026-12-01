// [P24 · Biblia 4D] Compara las maquetas de los moldes (vista previa, three.js r128) con las láminas B de la Biblia
// «Master Visual & 4D Production» (docs/arte/biblia4d) y lo MIDE: IoU de siluetas y anchos por bandas en studs.
//
// Uso:  node tools/arte/comparar_biblia.js [M00,M01] [--tag=antes] [--refs=B,glb] [--equipos] [--cara] [--sin-comparar]
//   THREE_JS=/ruta/three.min.js  sirve three.js r128 sin red (si no, se descarga de cdnjs).
//   HTML=/ruta/otra.html         mide otra versión de la vista previa (p. ej., la del commit anterior: línea base).
//   SALIDA=/ruta                 carpeta de PNG y JSON (por defecto docs/personajes/informes/img y …/informes).
//   TRABAJO=/ruta                carpeta temporal de recortes (por defecto <tmp>/trapoball_b4d).
//   --tag=nombre   sufijo de los archivos: B4D_<ID>_<vista>_<tag>.png y B4D_medidas_<tag>.json.
//   --otros=VR01,CJ01  además, hoja de control de otros moldes (frente, fuera del partido y en partido).
//   --equipos      además, hoja de equipos: versión de partido (look.match) en Tomate y Cielo, frente y dorso.
//   --cara         además, la cara a tamaño real: Vestidor (tarjeta y escaparate a 390 y 1280 px) y cámara de partido
//                  (cancha Amplio, 1280 × 720 y móvil 390 × 844), con el alto de la cabeza en píxeles.
// Requiere Playwright con Chromium y Python 3 con Pillow y numpy. Antes: python3 scripts/build_preview.py
//
// MÉTODO
//  0. Dos juegos de referencia por personaje (biblia4d_vistas.json): «B» = lámina B (render conceptual: volumen, material y
//     personalidad) y «glb» = vistas calculadas del GLB entregado (blockout: escala y encaje, con las medidas de la ficha).
//  1. Referencia: tools/arte/biblia4d_recortes.py recorta las vistas (cajas de biblia4d_vistas.json), separa la figura del
//     fondo por cromaticidad (la sombra de contacto conserva la del fondo) y localiza coronilla, barbilla y eje.
//     Altura craneal = de la coronilla a donde la prenda del cuello tapa la cabeza, sobre el eje (sin orejas).
//  2. Maqueta: figura fuera de partido (window.__mk) en la A-pose de la referencia, cámara ORTOGRÁFICA (frente: desde -Z;
//     dorso: desde +Z; perfil: desde ±X), fondo liso y dos luces neutras. La silueta sale de una pasada con material blanco
//     (sin segmentar por color); la cabeza visible, de otra pasada con la cabeza (sin orejas) en blanco y lo demás en negro,
//     con oclusión.
//  3. Alineación por altura craneal EN LA VISTA FRONTAL: se ajusta la escala de la cámara hasta que la cabeza visible de la
//     maqueta mide los mismos píxeles que la de la referencia, y se desplaza hasta que coronilla y eje coinciden (5 pasadas,
//     error ≤ 1 px). Escala común: píxeles por stud = altura craneal de la referencia / 2,1 (cabeza = 2,1 studs). En perfil
//     y dorso se reutiliza esa escala (las tres vistas de cada lámina están dibujadas a la misma: su alto total coincide
//     dentro del 1 %) y solo se casan coronilla y eje: así una bufanda que sube por la nuca no cambia la escala.
//  4. Medidas: IoU de las dos siluetas binarias (total, cabeza y cuerpo); anchos por bandas horizontales en studs. Las
//     bandas del cuerpo son fracciones u de la altura barbilla → suelo DE CADA FIGURA (la lámina y el rig no tienen las
//     mismas proporciones verticales; así «pies» son los pies en las dos): hombros u 0,06–0,14 · torso 0,22–0,36 · cadera
//     0,46–0,60 · piernas 0,72–0,82 · pies 0,90–0,985 (tramo central, mediana); cabeza = ancho máximo entre el 35 % y el
//     80 % de la altura craneal; cuello = mínimo junto a la barbilla; manoplas = ancho medio de los tramos exteriores en la
//     fila de mayor envergadura; piernas y pies = suma de tramos / 2 (de perfil, de delante atrás). Zonas (cara, hombros,
//     accesorios): fracción de silueta que no coincide (XOR / unión) y ΔE*ab medio (CIE76) entre referencia y maqueta donde
//     las dos tienen figura. Además, triángulos de la maqueta (sin el contorno de tinta) y de cada accesorio.
//  5. Salida por personaje y vista: referencia | maqueta | superposición al 50 % | contornos (referencia magenta, maqueta
//     cian, relleno = solo referencia / solo maqueta) con las cajas de las zonas (rojo si divergen: XOR > 15 % o ΔE > 25).
// LIMITACIONES: la lámina B es un render conceptual con perspectiva, sombra, pelusa y vistas que no casan entre sí (la propia
// Biblia lo avisa en «Controles antes de aprobar el maestro»), y es más cabezona que la ficha (cabeza 2,1 de 6 studs): con la
// cabeza alineada, el cuerpo del rig de 6 studs siempre sale más largo. La pose se copia a ojo (ángulos en
// biblia4d_vistas.json, los mismos antes y después). El ΔE mezcla color de tela e iluminación de la lámina: sirve para
// comparar tandas, no como valor absoluto. Las vistas del GLB son un blockout delgado y sin cuello de camiseta.
const { chromium, devices } = require('playwright');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..', '..');
const args = process.argv.slice(2), flags = args.filter((a) => a.startsWith('--'));
const flag = (n) => flags.includes('--' + n), opt = (n, d) => { const f = flags.find((a) => a.startsWith('--' + n + '=')); return f ? f.split('=')[1] : d; };
const CFG = JSON.parse(fs.readFileSync(path.join(__dirname, 'biblia4d_vistas.json'), 'utf8'));
const IDS = (args.find((a) => !a.startsWith('--')) || Object.keys(CFG.personajes).join(',')).split(',');
const TAG = opt('tag', 'actual');
const OUT = process.env.SALIDA || path.join(ROOT, 'docs/personajes/informes');
const IMG = process.env.SALIDA || path.join(OUT, 'img');
const WORK = process.env.TRABAJO || path.join(os.tmpdir(), 'trapoball_b4d');
const HTML_PATH = process.env.HTML || path.join(ROOT, 'preview/trapoball_preview.html');
const HTML = fs.readFileSync(HTML_PATH, 'utf8');
const HEAD = CFG.cabezaStuds;

// ── En la página ──────────────────────────────────────────────────────────────────────────────────────
// Estudio propio (no toca el partido de fondo): renderizador, luces neutras y cámara ortográfica.
function setupStudio() {
	const G = window.__tb, THREE = G.dbg.THREE;
	const cv = document.createElement('canvas');
	const R = new THREE.WebGLRenderer({ canvas: cv, antialias: true, preserveDrawingBuffer: true, alpha: false });
	R.setPixelRatio(1);
	const sc = new THREE.Scene();
	sc.add(new THREE.HemisphereLight('#fff6ea', '#8f8376', 0.95));
	const key = new THREE.DirectionalLight('#ffffff', 0.7); sc.add(key); sc.add(key.target);
	const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 200);
	const WHITE = new THREE.MeshBasicMaterial({ color: '#ffffff' }), BLACK = new THREE.MeshBasicMaterial({ color: '#000000' });
	const DIR = { frente: [0, 0, -1], dorso: [0, 0, 1], derecha: [1, 0, 0], izquierda: [-1, 0, 0] };
	const S = window.__b4d = { R, sc, cam, key, cur: null };
	S.clear = () => { if (S.cur) sc.remove(S.cur.root); S.cur = null; };
	// Figura fuera de partido (match = false) o de partido, en la pose dada.
	S.make = (figId, o) => {
		S.clear();
		const FIGS = G.dbg.FIGS, MA = window.__moldAnim;
		const m = window.__mk(FIGS[figId], o.team || 'A'); if (o.match) MA.dress(m, figId, true);
		if (m.ring) m.ring.visible = false;
		const a = (o.pose && o.pose.brazos) || 0, b = (o.pose && o.pose.piernas) || 0;
		MA.poseRig(m, { shL: [0, 0, a], shR: [0, 0, -a], hipL: [0, 0, b], hipR: [0, 0, -b] });
		if (m.appendix) m.appendix.setOpen(0);
		sc.add(m.root); m.root.updateMatrixWorld(true); S.cur = m;
		return m;
	};
	// Coloca la cámara: mira desde `view`, s píxeles por stud, y el punto del mundo (wx, wy) cae en el píxel (px, py).
	S.frame = (view, W, H, s, wx, wy, px, py) => {
		const d = DIR[view];
		R.setSize(W, H, false);
		cam.position.set(d[0] * 60, 0, d[2] * 60); cam.up.set(0, 1, 0); cam.lookAt(0, 0, 0);
		// En el plano de la cámara: derecha = (dz, 0, -dx) para una cámara que mira hacia el origen desde d.
		const cx = wx - (px - W / 2) / s, cy = wy + (py - H / 2) / s; // centro de la vista en coordenadas de cámara
		cam.left = cx - W / 2 / s; cam.right = cx + W / 2 / s; cam.top = cy + H / 2 / s; cam.bottom = cy - H / 2 / s;
		cam.updateProjectionMatrix();
		const r = new THREE.Vector3().crossVectors(new THREE.Vector3(-d[0], 0, -d[2]), new THREE.Vector3(0, 1, 0)); // derecha de la cámara
		key.position.set(d[0] * 30 - r.x * 14, 26, d[2] * 30 - r.z * 14); key.target.position.set(0, 3, 0); key.target.updateMatrixWorld();
	};
	const grab = (W, H) => { const gl = R.getContext(), px = new Uint8Array(W * H * 4); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px); const out = new Uint8ClampedArray(W * H * 4); for (let y = 0; y < H; y++) out.set(px.subarray((H - 1 - y) * W * 4, (H - y) * W * 4), y * W * 4); return out; };
	// Tres pasadas: color, silueta (todo blanco) y cabeza visible (cabeza sin orejas en blanco, el resto en negro).
	S.shoot = (W, H, bg) => {
		const m = S.cur, saved = [];
		sc.background = new THREE.Color(bg); R.render(sc, cam); const color = grab(W, H);
		sc.background = new THREE.Color('#000000');
		const isHead = new Set(); m.headG.traverse((o) => isHead.add(o)); if (m.ears) m.ears.traverse((o) => isHead.delete(o));
		m.root.traverse((o) => { if (o.isMesh || o.isLine || o.isPoints) saved.push([o, o.material]); });
		for (const [o] of saved) o.material = WHITE; R.render(sc, cam); const sil = grab(W, H);
		for (const [o] of saved) o.material = isHead.has(o) ? WHITE : BLACK; R.render(sc, cam); const head = grab(W, H);
		for (const [o, mat] of saved) o.material = mat;
		const bin = (a) => { const b = new Uint8Array(W * H); for (let i = 0; i < b.length; i++) b[i] = a[i * 4] > 127 ? 1 : 0; return b; };
		return { color, sil: bin(sil), head: bin(head) };
	};
	return true;
}

// Utilidades de máscara (se evalúan en la página).
function pageLib() {
	const L = {};
	L.runs = (mask, W, y) => { const out = []; let s = -1; for (let x = 0; x < W; x++) { const v = mask[y * W + x]; if (v && s < 0) s = x; if ((!v || x === W - 1) && s >= 0) { out.push([s, v ? x : x - 1]); s = -1; } } return out; };
	L.central = (runs, x) => { let best = null, bd = 1e9; for (const r of runs) { const d = x >= r[0] && x <= r[1] ? 0 : Math.min(Math.abs(r[0] - x), Math.abs(r[1] - x)); if (d < bd) { bd = d; best = r; } } return best; };
	L.bbox = (mask, W, H) => { let x0 = W, x1 = -1, y0 = H, y1 = -1; for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (mask[y * W + x]) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } return { x0, x1, y0, y1 }; };
	// Cabeza de la maqueta: misma regla que la lámina, con la máscara de cabeza visible en vez del rojo del cuello.
	L.headOf = (sil, head, W, H) => {
		const bb = L.bbox(head, W, H);
		let eje = (bb.x0 + bb.x1) / 2, cor = bb.y0, bar = bb.y1;
		for (let it = 0; it < 3; it++) {
			const alto = Math.max(8, bar - cor), b = Math.max(2, Math.round(alto * 0.05)), xa = Math.round(eje - b), xb = Math.round(eje + b);
			let c = -1, d = -1;
			for (let y = 0; y < H && c < 0; y++) for (let x = xa; x <= xb; x++) if (head[y * W + x]) { c = y; break; }
			for (let y = c; y < H; y++) { let any = false; for (let x = xa; x <= xb; x++) if (head[y * W + x]) { any = true; break; } if (any) d = y; else if (d >= 0 && y - d > 3) break; }
			cor = c; bar = d + 1;
			const r = L.central(L.runs(sil, W, cor + Math.round((bar - cor) * 0.4)), eje); if (r) eje = (r[0] + r[1]) / 2;
		}
		return { coronilla: cor, barbilla: bar, eje, pies: L.bbox(sil, W, H).y1 };
	};
	const med = (a) => { if (!a.length) return null; const s = a.slice().sort((p, q) => p - q); return s[Math.floor(s.length / 2)]; };
	// Anchos por bandas (en píxeles). u = fracción de la altura barbilla → suelo de la propia figura.
	L.bands = (mask, W, H, K) => {
		const h = K.barbilla - K.coronilla, body = K.pies - K.barbilla, row = (u) => Math.min(H - 1, Math.round(K.barbilla + u * body));
		const each = (y0, y1, f) => { const out = []; for (let y = Math.max(0, y0); y <= Math.min(H - 1, y1); y++) { const r = L.runs(mask, W, y); if (r.length) { const v = f(r, y); if (v !== null && v !== undefined) out.push(v); } } return out; };
		const cw = (r) => { const c = L.central(r, K.eje); return c[1] - c[0] + 1; }, ext = (r) => r[r.length - 1][1] - r[0][0] + 1;
		const B = {};
		B.cabeza = Math.max(0, ...each(K.coronilla + Math.round(h * 0.35), K.coronilla + Math.round(h * 0.8), cw));
		B.cuello = Math.min(...each(K.barbilla - Math.round(h * 0.04), K.barbilla + Math.round(h * 0.1), cw));
		B.hombros = med(each(row(0.06), row(0.14), cw));
		B.torso = med(each(row(0.22), row(0.36), cw));
		B.cadera = med(each(row(0.46), row(0.6), cw));
		// Manoplas: fila de mayor envergadura con al menos 3 tramos (manopla, cuerpo, manopla) entre u = 0,15 y 0,75.
		let best = null;
		for (let y = row(0.15); y <= row(0.75); y++) { const r = L.runs(mask, W, y); if (r.length >= 3) { const e = ext(r); if (!best || e > best.e) best = { e, y }; } }
		B.envergadura = best ? best.e : null;
		B.manoplas = best ? med(each(best.y - Math.round(body * 0.03), best.y + Math.round(body * 0.03), (r) => (r.length >= 3 ? (r[0][1] - r[0][0] + 1 + r[r.length - 1][1] - r[r.length - 1][0] + 1) / 2 : null))) : null;
		const half = (r) => r.reduce((t, q) => t + q[1] - q[0] + 1, 0) / 2; // ancho medio de cada pierna o pie: suma de tramos / 2 (vale aunque se toquen)
		B.piernas = K.lateral ? med(each(row(0.72), row(0.82), ext)) : med(each(row(0.72), row(0.82), half));
		B.piernas_total = med(each(row(0.72), row(0.82), ext));
		B.pies = K.lateral ? med(each(row(0.9), row(0.985), ext)) : med(each(row(0.9), row(0.985), half));
		B.pies_total = Math.max(0, ...each(row(0.9), row(0.985), ext));
		B.alto_total = K.pies - K.coronilla + 1; B.alto_cuerpo = body;
		return B;
	};
	L.iou = (a, b, W, y0, y1) => { let i = 0, u = 0; for (let y = y0; y <= y1; y++) for (let x = 0; x < W; x++) { const p = a[y * W + x], q = b[y * W + x]; if (p && q) i++; if (p || q) u++; } return u ? i / u : 0; };
	const lin = (u) => (u <= 0.04045 ? u / 12.92 : Math.pow((u + 0.055) / 1.055, 2.4)), f = (t) => (t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116);
	L.lab = (r, g, b) => { r = lin(r / 255); g = lin(g / 255); b = lin(b / 255); const x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047), y = f(0.2126 * r + 0.7152 * g + 0.0722 * b), z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883); return [116 * y - 16, 500 * (x - y), 200 * (y - z)]; };
	L.edge = (mask, W, H) => { const e = new Uint8Array(W * H); for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) { const i = y * W + x; if (mask[i] && (!mask[i - 1] || !mask[i + 1] || !mask[i - W] || !mask[i + W])) e[i] = 1; } return e; };
	window.__b4dL = L;
	return true;
}

// Compara una vista: devuelve medidas y el PNG compuesto.
async function compareView(a) {
	const S = window.__b4d, L = window.__b4dL, HEADS = a.headStuds;
	const load = (url) => new Promise((ok, ko) => { const im = new Image(); im.onload = () => ok(im); im.onerror = ko; im.src = url; });
	const ref = await load(a.refUrl), refMask = await load(a.maskUrl), K = a.ref;
	// Lienzo común: el recorte con margen para que quepa la maqueta (más alta respecto a su cabeza que la lámina).
	const mx = Math.round(ref.width * 0.18), mt = 24, mb = Math.round(ref.height * 0.34), W = ref.width + 2 * mx, H = ref.height + mt + mb;
	const cv = document.createElement('canvas'); cv.width = W; cv.height = H; const g = cv.getContext('2d');
	const bg = `rgb(${K.fondo.join(',')})`;
	g.fillStyle = bg; g.fillRect(0, 0, W, H); g.drawImage(ref, mx, mt); const refPx = g.getImageData(0, 0, W, H).data;
	g.fillStyle = '#000'; g.fillRect(0, 0, W, H); g.drawImage(refMask, mx, mt); const rm = g.getImageData(0, 0, W, H).data;
	const A = new Uint8Array(W * H); for (let i = 0; i < A.length; i++) A[i] = rm[i * 4] > 127 ? 1 : 0;
	const KR = { coronilla: K.coronilla + mt, barbilla: K.barbilla + mt, eje: K.eje + mx, pies: K.pies + mt };
	const hRef = KR.barbilla - KR.coronilla, pps = a.escala ? a.escala.pps : hRef / HEADS; // píxeles por stud de la lámina (los de la vista frontal)
	// Maqueta: escala y posición hasta casar la cabeza visible.
	S.make(a.fig, { pose: a.pose, team: 'A' });
	let s = a.escala ? a.escala.s : pps * 0.95, wx = 0, wy = 5.96, px = KR.eje, py = KR.coronilla, shot, KM;
	for (let it = 0; it < 5; it++) {
		S.frame(a.camara, W, H, s, wx, wy, px, py); shot = S.shoot(W, H, bg); KM = L.headOf(shot.sil, shot.head, W, H);
		const hM = KM.barbilla - KM.coronilla;
		if (!a.escala) s *= hRef / hM; // la escala se fija en la vista frontal; en perfil y dorso solo se casan coronilla y eje
		px += KR.eje - KM.eje; py += KR.coronilla - KM.coronilla;
	}
	S.frame(a.camara, W, H, s, wx, wy, px, py); shot = S.shoot(W, H, bg); KM = L.headOf(shot.sil, shot.head, W, H);
	const B = shot.sil;
	// Medidas.
	const st = (v) => (v === null || v === undefined || !isFinite(v) ? null : +(v / pps).toFixed(2));
	KR.lateral = KM.lateral = a.camara === 'derecha' || a.camara === 'izquierda'; // de perfil, piernas y pies se miden de delante atrás
	const bR = L.bands(A, W, H, KR), bM = L.bands(B, W, H, KM), bandas = {};
	for (const k of Object.keys(bR)) bandas[k] = { lamina: st(bR[k]), maqueta: st(bM[k]), dif: st(bR[k]) === null || st(bM[k]) === null ? null : +(st(bM[k]) - st(bR[k])).toFixed(2) };
	const iou = { total: L.iou(A, B, W, 0, H - 1), cabeza: L.iou(A, B, W, 0, KR.barbilla), cuerpo: L.iou(A, B, W, KR.barbilla + 1, H - 1) };
	// Zonas: cajas en studs respecto al eje y la coronilla de la lámina.
	const zonas = {};
	for (const [name, z] of Object.entries(a.zonas || {})) {
		const x0 = Math.max(0, Math.round(KR.eje + z[0] * pps)), y0 = Math.max(0, Math.round(KR.coronilla + z[1] * pps)), x1 = Math.min(W - 1, Math.round(KR.eje + z[2] * pps)), y1 = Math.min(H - 1, Math.round(KR.coronilla + z[3] * pps));
		let xo = 0, un = 0, n = 0, de = 0;
		for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
			const i = y * W + x, p = A[i], q = B[i];
			if (p || q) un++; if (p !== q) xo++;
			if (p && q) { const u = L.lab(refPx[i * 4], refPx[i * 4 + 1], refPx[i * 4 + 2]), v = L.lab(shot.color[i * 4], shot.color[i * 4 + 1], shot.color[i * 4 + 2]); de += Math.hypot(u[0] - v[0], u[1] - v[1], u[2] - v[2]); n++; }
		}
		const xor = un ? xo / un : 0, dE = n ? de / n : null;
		zonas[name] = { xor: +xor.toFixed(3), deltaE: dE === null ? null : +dE.toFixed(1), diverge: xor > a.umbral.xor || (dE !== null && dE > a.umbral.deltaE), caja: [x0, y0, x1, y1] };
	}
	// ΔE medio de toda la figura (donde coinciden) y de la cabeza.
	let n = 0, de = 0, nh = 0, deh = 0;
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (A[i] && B[i]) { const u = L.lab(refPx[i * 4], refPx[i * 4 + 1], refPx[i * 4 + 2]), v = L.lab(shot.color[i * 4], shot.color[i * 4 + 1], shot.color[i * 4 + 2]), d = Math.hypot(u[0] - v[0], u[1] - v[1], u[2] - v[2]); de += d; n++; if (y <= KR.barbilla) { deh += d; nh++; } } }
	// Lámina compuesta: 4 paneles.
	const out = document.createElement('canvas'); out.width = W * 4; out.height = H + 46; const o = out.getContext('2d');
	o.fillStyle = '#f4efe6'; o.fillRect(0, 0, out.width, out.height);
	const put = (px4, k) => { const im = new ImageData(new Uint8ClampedArray(px4), W, H); o.putImageData(im, W * k, 46); };
	const refFull = new Uint8ClampedArray(refPx), mod = new Uint8ClampedArray(shot.color);
	put(refFull, 0); put(mod, 1);
	const half = new Uint8ClampedArray(W * H * 4); for (let i = 0; i < W * H * 4; i++) half[i] = i % 4 === 3 ? 255 : (refFull[i] + mod[i]) >> 1; put(half, 2);
	const eA = L.edge(A, W, H), eB = L.edge(B, W, H), con = new Uint8ClampedArray(W * H * 4);
	for (let i = 0; i < W * H; i++) {
		let c = [250, 248, 244];
		if (A[i] && B[i]) c = [226, 226, 226]; else if (A[i]) c = [255, 190, 235]; else if (B[i]) c = [180, 240, 250];
		if (eA[i]) c = [214, 0, 150]; if (eB[i]) c = eA[i] ? [60, 60, 60] : [0, 150, 200];
		con[i * 4] = c[0]; con[i * 4 + 1] = c[1]; con[i * 4 + 2] = c[2]; con[i * 4 + 3] = 255;
	}
	put(con, 3);
	// Líneas de cabeza y cajas.
	o.lineWidth = 1; o.setLineDash([4, 3]);
	for (const k of [0, 1, 2, 3]) { o.strokeStyle = 'rgba(0,120,60,.8)'; for (const y of [KR.coronilla, KR.barbilla]) { o.beginPath(); o.moveTo(W * k, 46 + y + 0.5); o.lineTo(W * (k + 1), 46 + y + 0.5); o.stroke(); } }
	o.setLineDash([]);
	o.font = '600 12px Arial, sans-serif'; o.textBaseline = 'top';
	for (const [name, z] of Object.entries(zonas)) {
		const [x0, y0, x1, y1] = z.caja; o.strokeStyle = z.diverge ? '#d81e1e' : '#1e9a4a'; o.lineWidth = z.diverge ? 2 : 1.2;
		o.strokeRect(W * 3 + x0 + 0.5, 46 + y0 + 0.5, x1 - x0, y1 - y0);
		const t = `${name} · XOR ${(z.xor * 100).toFixed(0)} %` + (z.deltaE === null ? '' : ` · ΔE ${z.deltaE.toFixed(0)}`), tw = o.measureText(t).width + 6;
		const tx = Math.min(W * 4 - tw - 2, Math.max(W * 3 + 2, W * 3 + x0)), ty = 46 + Math.max(0, y0 - 15);
		o.fillStyle = z.diverge ? 'rgba(216,30,30,.92)' : 'rgba(30,154,74,.92)'; o.fillRect(tx, ty, tw, 15); o.fillStyle = '#fff'; o.fillText(t, tx + 3, ty + 2);
	}
	o.fillStyle = '#22313a'; o.font = '700 15px Arial, sans-serif';
	const titles = ['Biblia 4D · ' + a.juegoNombre + ' (' + a.rotulo + ')', 'Maqueta three.js · ortográfica · ' + a.tag, 'Superposición al 50 %', 'Contornos: lámina magenta · maqueta cian'];
	titles.forEach((t, k) => o.fillText(t, W * k + 8, 6));
	o.font = '500 12px Arial, sans-serif';
	o.fillText(`${a.id} · ${a.vista} · ${a.escala ? 'escala de la vista frontal' : 'cabeza ' + hRef + ' px = ' + HEADS + ' studs'} (${pps.toFixed(1)} px/stud) · IoU total ${iou.total.toFixed(3)} · cabeza ${iou.cabeza.toFixed(3)} · cuerpo ${iou.cuerpo.toFixed(3)}`, 8, 26);
	o.fillText(`alto total: lámina ${bandas.alto_total.lamina} · maqueta ${bandas.alto_total.maqueta} studs · escala real de la maqueta ${s.toFixed(1)} px/stud`, W * 2 + 8, 26);
	return {
		png: out.toDataURL('image/png'),
		s, pps, res: { vista: a.vista, escalaDe: a.escala ? 'frente' : 'propia', cabezaPx: hRef, cabezaMaquetaPx: KM.barbilla - KM.coronilla, pxPorStud: +pps.toFixed(2), escalaMaqueta: +s.toFixed(2), cabezaVisibleMaquetaStuds: +(hRef / s).toFixed(3), errorAlineacionPx: { coronilla: KM.coronilla - KR.coronilla, eje: +(KM.eje - KR.eje).toFixed(1), alto: a.escala ? null : KM.barbilla - KM.coronilla - hRef }, iou: { total: +iou.total.toFixed(4), cabeza: +iou.cabeza.toFixed(4), cuerpo: +iou.cuerpo.toFixed(4) }, deltaE: { figura: n ? +(de / n).toFixed(1) : null, cabeza: nh ? +(deh / nh).toFixed(1) : null }, bandas, zonas },
	};
}

// Hoja de equipos: versión de partido en Tomate y Cielo (frente y dorso), cámara ortográfica.
async function teamSheet(a) {
	const S = window.__b4d, G = window.__tb, FIGS = G.dbg.FIGS, MA = window.__moldAnim;
	const W = 400, H = 470, s = 58, cols = [['A', 'frente'], ['A', 'dorso'], ['B', 'frente'], ['B', 'dorso'], ['A', 'derecha'], ['B', 'derecha']];
	const out = document.createElement('canvas'); out.width = W * cols.length; out.height = H + 40; const o = out.getContext('2d');
	o.fillStyle = '#ece8e1'; o.fillRect(0, 0, out.width, out.height);
	let k = 0;
	for (const [team, view] of cols) {
		S.clear();
		const m = window.__mk(FIGS[a.fig], team); MA.dress(m, a.fig, true);
		if (m.ring) m.ring.visible = false;
		MA.poseRig(m, { shL: [0, 0, a.pose.brazos * 0.6], shR: [0, 0, -a.pose.brazos * 0.6] });
		if (m.appendix) m.appendix.setOpen(0);
		S.sc.add(m.root); m.root.updateMatrixWorld(true); S.cur = m;
		S.frame(view, W, H, s, 0, 3.05, W / 2, H / 2); const shot = S.shoot(W, H, '#ece8e1');
		o.putImageData(new ImageData(new Uint8ClampedArray(shot.color), W, H), W * k, 40);
		o.fillStyle = '#22313a'; o.font = '600 13px Arial, sans-serif'; o.textBaseline = 'top';
		o.fillText(`${a.id} · ${team === 'A' ? 'Tomate' : 'Cielo'} · ${view} · partido`, W * k + 8, 14);
		k++;
	}
	S.clear();
	return out.toDataURL('image/png');
}

// Triángulos de la maqueta (sin el contorno de tinta, que es un efecto de la vista previa): molde con su look y cada
// accesorio de serie por separado (grupos con userData.acc), fuera del partido y en partido.
function countTris(a) {
	const S = window.__b4d, out = {};
	for (const match of [false, true]) {
		const m = S.make(a.fig, { match, pose: {} }), r = { total: 0, accesorios: {} };
		m.root.traverse((o) => {
			if (!o.isMesh || o.userData.ink) return; for (let p = o; p; p = p.parent) if (!p.visible) return;
			const g = o.geometry, t = (g.index ? g.index.count : g.attributes.position.count) / 3; let acc = null;
			for (let p = o; p; p = p.parent) if (p.userData && p.userData.acc) { acc = p.userData.acc; break; }
			if (acc) r.accesorios[acc] = (r.accesorios[acc] || 0) + t; else r.total += t;
		});
		out[match ? 'partido' : 'serie'] = r;
	}
	S.clear();
	return out;
}

// Hoja de control de otros moldes (los que heredan del M-00 y del M-01): frente fuera del partido y en partido.
async function othersSheet(a) {
	const S = window.__b4d, W = 300, H = 440, s = 54, out = document.createElement('canvas'); out.width = W * a.figs.length; out.height = (H + 26) * 2; const o = out.getContext('2d');
	o.fillStyle = '#ece8e1'; o.fillRect(0, 0, out.width, out.height);
	a.figs.forEach((fig, k) => [false, true].forEach((match, r) => {
		const m = S.make(fig, { match, pose: { brazos: 0.3 } }); void m;
		S.frame('frente', W, H, s, 0, 3.4, W / 2, H / 2); const shot = S.shoot(W, H, '#ece8e1');
		o.putImageData(new ImageData(new Uint8ClampedArray(shot.color), W, H), W * k, (H + 26) * r + 26);
		o.fillStyle = '#22313a'; o.font = '600 13px Arial, sans-serif'; o.textBaseline = 'top'; o.fillText(fig.replace('m_', '').toUpperCase() + (match ? ' · partido (Tomate)' : ' · fuera del partido'), W * k + 8, (H + 26) * r + 7);
	}));
	S.clear();
	return out.toDataURL('image/png');
}

async function launch(ctxOpts, cores) {
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext(ctxOpts)).newPage();
	await page.addInitScript((n) => Object.defineProperty(Navigator.prototype, 'hardwareConcurrency', { get: () => n }), cores);
	const errors = [];
	page.on('console', (m) => { if (m.type() === 'error' || (m.type() === 'warning' && !/GL Driver|GPU stall|WebGL|willReadFrequently/i.test(m.text()))) errors.push(m.type() + ': ' + m.text()); });
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	if (process.env.THREE_JS) { const three = fs.readFileSync(process.env.THREE_JS, 'utf8'); await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: three })); }
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head><body>' + HTML + '</body></html>' }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForFunction(() => window.__moldAnim && window.__mk && window.__tb && window.__tb.dbg, null, { timeout: 30000 });
	return { browser, page, errors };
}
const savePng = (file, url) => fs.writeFileSync(file, Buffer.from(url.split(',')[1], 'base64'));
const dataUrl = (file) => 'data:image/png;base64,' + fs.readFileSync(file).toString('base64');

// ── La cara a tamaño real: Vestidor y cámara de partido ───────────────────────────────────────────────
// Mide el alto de la cabeza en píxeles de pantalla (proyección de la coronilla y la barbilla de la cabeza del molde) en la
// tarjeta del Vestidor, en su escaparate y en un partido real (cancha Amplio, cámara de juego), y guarda la captura y un
// recorte de cada cabeza (los de partido, ampliados ×4 sin suavizar) para ver qué rasgos se distinguen a ese tamaño.
async function faceShots(id, P, tag, rows) {
	const figId = P.fig, crops = [];
	for (const [name, ctx, cores] of [['1280', { viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 }, 8], ['390', Object.assign({}, devices['Pixel 7'], { viewport: { width: 390, height: 844 }, deviceScaleFactor: 1 }), 4]]) {
		const { browser, page, errors } = await launch(ctx, cores);
		const clip = async (r, file) => { const vp = page.viewportSize(), x = Math.max(0, Math.round(r.x)), y = Math.max(0, Math.round(r.y)), w = Math.min(vp.width - x, Math.round(r.w)), h = Math.min(vp.height - y, Math.round(r.h)); if (w < 4 || h < 4) return null; await page.screenshot({ path: file, clip: { x, y, width: w, height: h } }); return file; };
		// (a) Vestidor: tarjeta y escaparate.
		await page.evaluate((figId) => { const G = window.__tb, D = G.dbg.Profile.data; D.equip.personaje = 'fig_' + figId; if (D.coach) D.coach.skipped = true; G.lockerTab = 'personajes'; G.vPick = figId; G.showScreen('vestidor'); }, figId);
		await page.waitForTimeout(3500);
		await page.evaluate(() => { const sc = window.__tb.sc; if (sc) { sc.opts.spin = false; sc.yaw = 0; } });
		await page.waitForTimeout(700);
		const file = path.join(IMG, `B4D_${id}_cara_vestidor_${name}_${tag}.png`);
		const info = await page.evaluate((figId) => {
			const G = window.__tb, THREE = G.dbg.THREE, out = {}, sc = G.sc;
			if (sc && sc.items && sc.items[0]) {
				const m = sc.items[0].m, cv = sc.canvas.getBoundingClientRect(); m.root.updateMatrixWorld(true); sc.camera.updateMatrixWorld(true);
				const c = new THREE.Vector3().setFromMatrixPosition(m.headG.matrixWorld), top = c.clone().add(new THREE.Vector3(0, 1.06, 0)).project(sc.camera), bot = c.clone().add(new THREE.Vector3(0, -1.06, 0)).project(sc.camera);
				const hp = (Math.abs(top.y - bot.y) * cv.height) / 2, cx = cv.x + ((top.x + 1) * cv.width) / 2, cy = cv.y + ((1 - (top.y + bot.y) / 2) * cv.height) / 2;
				out.escaparate = { cabezaPx: +hp.toFixed(1), lienzo: [Math.round(cv.width), Math.round(cv.height)], rect: { x: cx - hp * 0.95, y: cy - hp * 0.8, w: hp * 1.9, h: hp * 1.6 } };
			}
			const img = [...document.querySelectorAll('img[data-snap]')].find((i) => (i.dataset.snap || '') === 'personaje|fig_' + figId);
			if (img) { img.scrollIntoView({ block: 'end' }); const r = img.getBoundingClientRect(), v = G.dbg.Snap.VIEW.personaje, pps = 200 / (2 * v[1] * Math.tan((v[3] * Math.PI) / 360)); out.tarjeta = { cabezaPx: +((2.12 * pps * r.height) / 200).toFixed(1), img: [Math.round(r.width), Math.round(r.height)], rect: { x: r.x, y: r.y, w: r.width, h: r.height } }; }
			return out;
		}, figId);
		await page.waitForTimeout(400);
		if (info.tarjeta) info.tarjeta.rect = await page.evaluate((figId) => { const r = [...document.querySelectorAll('img[data-snap]')].find((i) => (i.dataset.snap || '') === 'personaje|fig_' + figId).getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height }; }, figId);
		await page.screenshot({ path: file });
		for (const k of ['tarjeta', 'escaparate']) if (info[k]) { const f = await clip(info[k].rect, path.join(WORK, `cara_${id}_${k}_${name}.png`)); if (f) crops.push({ file: f, label: `${k} · ${name} px · cabeza ${info[k].cabezaPx} px`, zoom: 1 }); delete info[k].rect; }
		rows.push({ id, donde: 'Vestidor', pantalla: name, archivo: path.basename(file), medidas: info });
		// (b) Partido real: cancha Amplio, cámara de juego; el jugador lleva el molde (versión de partido).
		await page.evaluate(() => { const G = window.__tb; G.prefs.fieldSize = 'Amplio'; G.prefs.stadium = 'Playa'; G.play(false); });
		await page.waitForTimeout(900);
		if (await page.$('#ready')) await page.$eval('#ready', (b) => b.click()).catch(() => {});
		await page.waitForFunction(() => window.__tb.sim && window.__tb.sim.state === 'EnJuego', null, { timeout: 60000 }).catch(() => {});
		await page.waitForTimeout(1500);
		const fileM = path.join(IMG, `B4D_${id}_cara_partido_${name}_${tag}.png`);
		// Tu jugador se ve de espaldas: para juzgar la cara se planta a su lado, a la misma distancia de la cámara, una figura
		// igual (versión de partido) mirando a la cámara. No la gobierna el simulador.
		await page.evaluate((figId) => {
			const G = window.__tb, V = G.view, THREE = G.dbg.THREE, cam = V.camera, me = [...V.models.entries()].find(([p]) => p.human);
			if (!me) return;
			const x = window.__moldAnim.mk(figId, true), right = new THREE.Vector3(1, 0, 0).applyQuaternion(cam.quaternion); right.y = 0; right.normalize();
			x.root.position.copy(me[1].root.position).addScaledVector(right, 5); x.root.position.y = 0;
			x.root.rotation.y = Math.atan2(-(cam.position.x - x.root.position.x), -(cam.position.z - x.root.position.z));
			if (x.ring) x.ring.visible = false; V.scene.add(x.root); window.__b4dFront = x;
		}, figId);
		await page.waitForTimeout(700);
		const mm = await page.evaluate(() => {
			const G = window.__tb, V = G.view, THREE = G.dbg.THREE, cam = V.camera, cv = V.renderer.domElement.getBoundingClientRect(), out = { lienzo: [Math.round(cv.width), Math.round(cv.height)], cancha: V.sim.sizeName, cabezas: [] };
			V.scene.updateMatrixWorld(true); cam.updateMatrixWorld(true);
			const list = [...V.models.entries()].map(([p, m]) => { const c = new THREE.Vector3().setFromMatrixPosition(m.headG.matrixWorld), top = c.clone().add(new THREE.Vector3(0, 1.06, 0)).project(cam), bot = c.clone().add(new THREE.Vector3(0, -1.06, 0)).project(cam), hp = (Math.abs(top.y - bot.y) * cv.height) / 2; return { quien: p.human ? 'tú' : 'otro', equipo: p.team, molde: m.moldId, cabezaPx: +hp.toFixed(1), dist: +cam.position.distanceTo(c).toFixed(1), cx: cv.x + ((top.x + 1) * cv.width) / 2, cy: cv.y + ((1 - (top.y + bot.y) / 2) * cv.height) / 2, vis: top.z < 1 && Math.abs(top.x) < 0.95 && Math.abs(top.y) < 0.95 }; }).filter((h) => h.vis);
			const me = list.find((h) => h.quien === 'tú'); if (me) out.cabezas.push(me);
			if (window.__b4dFront) { const m = window.__b4dFront, c = new THREE.Vector3().setFromMatrixPosition(m.headG.matrixWorld), top = c.clone().add(new THREE.Vector3(0, 1.06, 0)).project(cam), bot = c.clone().add(new THREE.Vector3(0, -1.06, 0)).project(cam), hp = (Math.abs(top.y - bot.y) * cv.height) / 2; out.cabezas.push({ quien: 'de frente', molde: m.moldId, cabezaPx: +hp.toFixed(1), dist: +cam.position.distanceTo(c).toFixed(1), cx: cv.x + ((top.x + 1) * cv.width) / 2, cy: cv.y + ((1 - (top.y + bot.y) / 2) * cv.height) / 2 }); }
			const same = list.filter((h) => h.quien !== 'tú' && me && h.molde === me.molde).sort((a, b) => a.dist - b.dist); if (same.length) out.cabezas.push(same[same.length - 1]); // el más lejano con el mismo molde
			const px = list.map((h) => h.cabezaPx).sort((a, b) => a - b); out.todas = { n: px.length, min: px[0], mediana: px[px.length >> 1], max: px[px.length - 1] };
			return out;
		});
		await page.screenshot({ path: fileM });
		for (const h of mm.cabezas) { const hp = Math.max(10, h.cabezaPx), f = await clip({ x: h.cx - hp * 1.3, y: h.cy - hp * 1.0, w: hp * 2.6, h: hp * 2.6 }, path.join(WORK, `cara_${id}_partido_${name}_${h.quien === 'tú' ? 'yo' : h.quien === 'de frente' ? 'frente' : 'otro'}.png`)); if (f) crops.push({ file: f, label: `partido ${name} px · ${h.quien} · cabeza ${h.cabezaPx} px`, zoom: 4 }); delete h.cx; delete h.cy; delete h.vis; }
		rows.push({ id, donde: 'partido · cancha Amplio', pantalla: name, archivo: path.basename(fileM), medidas: mm });
		if (errors.length) rows.push({ id, pantalla: name, errores: errors });
		await browser.close();
	}
	// Tira de recortes (Pillow): cada cabeza a su tamaño real y, las de partido, ampliadas ×4 sin suavizar.
	const strip = path.join(IMG, `B4D_${id}_cara_recortes_${tag}.png`);
	execFileSync('python3', ['-I', '-c', `
import json, sys
from PIL import Image, ImageDraw
items = json.loads(sys.argv[1]); cells = []
for it in items:
    im = Image.open(it['file']).convert('RGB'); z = it['zoom']
    if z != 1: im = im.resize((im.width * z, im.height * z), Image.NEAREST)
    cell = Image.new('RGB', (max(im.width, 250), im.height + 22), '#f4efe6'); cell.paste(im, (0, 22)); ImageDraw.Draw(cell).text((4, 5), it['label'] + (' (x%d)' % z if z != 1 else ''), fill='#22313a'); cells.append(cell)
W = sum(c.width + 8 for c in cells) + 8; H = max(c.height for c in cells) + 16
out = Image.new('RGB', (W, H), '#f4efe6'); x = 8
for c in cells: out.paste(c, (x, 8)); x += c.width + 8
out.save(sys.argv[2])
`, JSON.stringify(crops), strip]);
	rows.push({ id, recortes: path.basename(strip) });
}

(async () => {
	fs.mkdirSync(IMG, { recursive: true }); fs.mkdirSync(WORK, { recursive: true });
	execFileSync('python3', ['-I', path.join(__dirname, 'biblia4d_recortes.py'), WORK, IDS.join(',')], { stdio: ['ignore', 'ignore', 'inherit'] });
	const REF = JSON.parse(fs.readFileSync(path.join(WORK, 'ref.json'), 'utf8'));
	const { browser, page, errors } = await launch({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 }, 8);
	await page.evaluate(`(${setupStudio})()`); await page.evaluate(`(${pageLib})()`);
	const all = { tag: TAG, fecha: new Date().toISOString(), html: path.relative(ROOT, HTML_PATH), cabezaStuds: HEAD, metodo: 'tools/arte/comparar_biblia.js (cabecera)', personajes: {} };
	const JUEGOS = { B: 'lámina B', glb: 'vistas del GLB' }, ONLY = opt('refs', 'B,glb').split(',');
	if (!flag('sin-comparar')) for (const id of IDS) {
		const P = CFG.personajes[id]; all.personajes[id] = {};
		for (const [juego, J] of Object.entries(P.refs)) {
			if (!ONLY.includes(juego)) continue;
			const vistas = all.personajes[id][juego] = {}; let escala = null;
			for (const [vista, V] of Object.entries(J.vistas)) { // «frente» va primero: fija la escala común
				const base = `ref_${id}_${juego}_${vista}`, name = `B4D_${id}_${juego === 'B' ? '' : juego + '_'}${vista}_${TAG}.png`;
				const r = await page.evaluate(`(${compareView})(${JSON.stringify({ id, vista, tag: TAG, fig: P.fig, camara: V.camara, pose: J.pose, ref: REF[id][juego][vista], headStuds: HEAD, escala, juegoNombre: JUEGOS[juego] || juego, zonas: (J.zonas || {})[vista] || {}, umbral: { xor: 0.15, deltaE: 25 }, rotulo: V.rotulo || vista, refUrl: dataUrl(path.join(WORK, base + '.png')), maskUrl: dataUrl(path.join(WORK, base + '_mask.png')) })})`);
				savePng(path.join(IMG, name), r.png);
				if (vista === 'frente') escala = { s: r.s, pps: r.pps };
				r.res.marcasReferencia = REF[id][juego][vista]; r.res.archivo = name;
				vistas[vista] = r.res;
				const b = r.res.bandas;
				console.log(`${id} ${juego.padEnd(3)} ${vista.padEnd(6)} IoU ${r.res.iou.total.toFixed(3)} (cabeza ${r.res.iou.cabeza.toFixed(3)}, cuerpo ${r.res.iou.cuerpo.toFixed(3)}) · ΔE ${r.res.deltaE.figura} · alto ${b.alto_total.lamina}/${b.alto_total.maqueta} · ` + ['cabeza', 'cuello', 'hombros', 'torso', 'cadera', 'manoplas', 'piernas', 'pies'].map((k) => `${k} ${b[k].lamina}/${b[k].maqueta}`).join(' · '));
			}
		}
	}
	for (const id of IDS) { const t = await page.evaluate(`(${countTris})(${JSON.stringify({ fig: CFG.personajes[id].fig })})`); (all.personajes[id] = all.personajes[id] || {}).triangulos = t; console.log(id, 'triángulos', JSON.stringify(t)); }
	if (flag('equipos')) for (const id of IDS) { const P = CFG.personajes[id]; savePng(path.join(IMG, `B4D_${id}_equipos_${TAG}.png`), await page.evaluate(`(${teamSheet})(${JSON.stringify({ id, fig: P.fig, pose: P.refs.B.pose })})`)); console.log(id, 'hoja de equipos guardada'); }
	if (opt('otros', '')) { savePng(path.join(IMG, `B4D_otros_${TAG}.png`), await page.evaluate(`(${othersSheet})(${JSON.stringify({ figs: opt('otros', '').split(',').map((x) => 'm_' + x.toLowerCase()) })})`)); console.log('hoja de otros moldes guardada'); }
	await browser.close();
	if (flag('cara')) { all.cara = []; for (const id of IDS) await faceShots(id, CFG.personajes[id], TAG, all.cara); console.log(JSON.stringify(all.cara, null, 1)); }
	all.erroresConsola = errors;
	fs.writeFileSync(path.join(OUT, `B4D_medidas_${TAG}.json`), JSON.stringify(all, null, 1));
	console.log('errores de consola:', errors.length ? '\n' + errors.join('\n') : 'ninguno');
	if (errors.length) process.exitCode = 1;
})().catch((e) => { console.error(e); process.exit(1); });
