// ═══════════════════════════════════════════════════════════════════════════
// [P24 §6.11] Balones de diseño BL-01…BL-04: tela pintada en un lienzo equirectangular (1.024 × 512),
// costuras de puntada de 0,15 studs, contorno oscuro cuando QA-50 lo pide y brillo solo en gol y celebración.
// Solo cambia el material y añade dos mallas hijas sin física: radio, geometría, colisión y masa del balón
// siguen siendo los del balón oficial (PH-11).
// Fuente de datos: tools/arte/balones.json (el bloque de abajo lo copia tools/arte/contraste.py, que además
// pinta la misma textura en Python para medir el contraste; si cambias la pintura, cambia las dos).
// ═══════════════════════════════════════════════════════════════════════════
/* <balones.json> Generado por tools/arte/contraste.py --escribir-js desde tools/arte/balones.json: no lo edites a mano. */
const BALL_ART = {"radioStuds": 4, "texturaAncho": 1024, "texturaAlto": 512, "puntadaStuds": 0.15, "hiloGrosorStuds": 0.05, "casqueteGrados": 9, "contornoEscala": 1.06, "contornoColor": "#1a1030", "brilloEscala": 1.14, "brilloOpacidad": 0.45, "brilloPulsoHz": 1.6, "casqueteHilo": "#f7ecd2", "casquetePespunte": 0.1, "casqueteSurco": 0.03, "relieve": {"_nota": "Factores de luz pintados en la textura (relieve de la tela); [PROTO] de arte, sin efecto en el juego.", "lona": 0.05, "fieltro": 0.1, "nailon": 0.03, "terciopelo": [0.1, 0.07], "lana": 0.14, "acolchado": [0.22, 0.9], "acolchadoNailon": [0.35, 1.0], "hilo": 0.3, "sombraFuerte": 0.6, "sombraSuave": 0.72}};
const BALL_DESIGNS = {
	BL01: {"id": "BL-01", "nombre": "Estrella Clásica", "referencia": "REF-13_BL-01_estrella_clasica.jpg", "coleccion": "Clásica de Liga", "rareza": "Común", "contorno": true, "brillo": "#ffe6b0", "brilloMaterial": 10, "colores": {"rojo": "#c0252b", "rojoOscuro": "#7e141b", "crudo": "#efe3c6", "hilo": "#f7ecd2", "estrella": "#c8282d", "casquete": "#c0252b"}, "forma": {"gajos": 6, "vivo": 0.17, "surco": 0.03, "pespunte": [0.1], "estrella": {"gajo": 1, "puntas": 5, "radio": 1.85, "interior": 0.44, "giro": 0, "pespunte": [0.13, 0.25], "sombra": 0.07}}},
	BL02: {"id": "BL-02", "nombre": "Relámpago", "referencia": "REF-14_BL-02_relampago.jpg", "coleccion": "Retales del Espacio", "rareza": "Épico", "contorno": false, "brillo": "#5fe8ff", "brilloMaterial": 45, "colores": {"azul": "#1f4fd8", "marino": "#161c40", "rejilla": "#5b85f5", "rejillaMarino": "#2c3768", "costura": "#0a0d22", "cordon": "#4fdcf0", "cordonSombra": "#1689ad", "fieltro": "#3ab6e6", "hilo": "#9beaf7", "casquete": "#161c40"}, "forma": {"gajos": 8, "surco": 0.05, "pespunte": [0.1], "ripstop": 0.45, "rayo": [[-0.9, 1.9], [0.5, 0.25], [-0.35, 0.1], [0.95, -1.9]], "cordon": 0.4, "trenza": 0.22, "sombra": 0.07, "rayos": [{"lon": 58, "lat": 6, "giro": -18, "escala": 1.15}, {"lon": -58, "lat": -4, "giro": 14, "escala": 1.15}, {"lon": 135, "lat": -18, "giro": 28, "escala": 1.0}, {"lon": -135, "lat": 20, "giro": -24, "escala": 1.0}, {"lon": 180, "lat": -55, "giro": 70, "escala": 0.75}, {"lon": 0, "lat": 55, "giro": -70, "escala": 0.75}], "estrella": {"gajo": 0, "puntas": 5, "radio": 1.6, "interior": 0.5, "redondeo": 0.22, "giro": 0, "pespunte": [0.14], "sombra": 0.08}}},
	BL03: {"id": "BL-03", "nombre": "Escamas", "referencia": "REF-15_BL-03_escamas.jpg", "coleccion": "Monstruos de Tela (conjunto con el Dragón)", "rareza": "Épico", "contorno": false, "brillo": "#ffb030", "brilloMaterial": 4, "colores": {"granate": "#6c1129", "granateClaro": "#8e1d38", "escama": "#f28a1e", "hiloBanda": "#e0606a", "estrellaCentro": "#ffd63c", "estrellaBorde": "#f2701a", "estrellaContorno": "#c8321a"}, "forma": {"escamas": {"ancho": 0.75, "alto": 0.37, "grosor": 0.07}, "bandas": [{"normal": [0.7, 0.7, 0.15], "ancho": 1.35, "color": "#a82a3c"}, {"normal": [0.75, -0.55, 0.35], "ancho": 1.35, "color": "#5c0d22"}, {"normal": [0.65, 0.1, -0.75], "ancho": 1.35, "color": "#b8354a"}, {"normal": [0.7, -0.1, 0.75], "ancho": 1.35, "color": "#7a142e"}], "bandaPespunte": 0.1, "sombra": 0.08, "estrella": {"lon": 0, "lat": 10, "giro": 8, "radio": 2.1, "contorno": 0.9}}},
	BL04: {"id": "BL-04", "nombre": "Damasco de Oro", "referencia": "REF-16_BL-04_damasco_de_oro.jpg", "coleccion": "Torneo de Almohadas", "rareza": "Legendario", "contorno": true, "brillo": "#ffd76a", "brilloMaterial": 30, "colores": {"damascoFondo": "#8f4517", "damascoHoja": "#d08a2c", "pana": "#e3ab3b", "panaSurco": "#b88222", "cordon": "#f3d06c", "cordonSombra": "#9c6c18", "raso": "#f0c24a", "rasoBrillo": "#ffe594", "rasoSombra": "#b88420", "casquete": "#e3ab3b"}, "forma": {"gajos": 8, "cordon": 0.14, "torsion": 0.12, "sombra": 0.05, "panaPaso": 0.16, "damasco": {"alto": 1.7, "dientes": 18, "hojas": [{"x": 0.0, "y": 0.12, "giro": 90, "largo": 0.55, "ancho": 0.17}, {"x": 0.3, "y": -0.34, "giro": -38, "largo": 0.36, "ancho": 0.12}, {"x": 0.0, "y": -0.56, "giro": 90, "largo": 0.3, "ancho": 0.05}], "volutas": [{"x": 0.5, "y": 0.12, "r": 0.24, "grosor": 0.08, "desde": -100, "hasta": 160}, {"x": 0.62, "y": 0.18, "r": 0.09, "grosor": 0.06, "desde": -180, "hasta": 180}], "bayas": [{"x": 0.22, "y": 0.6, "r": 0.07}, {"x": 0.72, "y": -0.45, "r": 0.07}]}, "estrella": {"gajo": 0, "puntas": 5, "radio": 1.45, "interior": 0.45, "giro": 0, "cordon": 0.08, "sombra": 0.07}}},
};
/* </balones.json> */

const BL_TAU = Math.PI * 2;
const BL_DEG = Math.PI / 180;
// Relieve de la tela: factores de luz pintados en la textura (balones.json → arte.relieve).
const BL_TEX = BALL_ART.relieve;

const blHex = (h) => {
	const n = parseInt(h.slice(1), 16);
	return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
};
const blHash = (i, j) => {
	const s = Math.sin(i * 12.9898 + j * 78.233) * 43758.5453;
	return s - Math.floor(s);
};
const blClamp = (x, a, b) => (x < a ? a : x > b ? b : x);
const blFract = (x) => x - Math.floor(x);
const blTri = (x) => 1 - Math.abs(2 * blFract(x) - 1);
const blSmooth = (a, b, x) => {
	const t = blClamp((x - a) / (b - a), 0, 1);
	return t * t * (3 - 2 * t);
};
const blSet = (s, c, f) => {
	s.c[0] = c[0] * f; s.c[1] = c[1] * f; s.c[2] = c[2] * f;
};
const blMix = (s, a, b, t, f) => {
	for (let k = 0; k < 3; k++) s.c[k] = (a[k] + (b[k] - a[k]) * t) * f;
};
const blMul = (s, f) => {
	s.c[0] *= f; s.c[1] *= f; s.c[2] *= f;
};
// Hilo de pespunte: devuelve 0 si no hay puntada aquí, o el factor de luz del hilo (más oscuro en sus bordes).
function blStitch(dist, insets, along, A) {
	const half = A.hiloGrosorStuds / 2;
	for (const ins of insets) {
		const e = Math.abs(dist - ins);
		if (e < half && blFract(along / A.puntadaStuds / 2) < 0.5) return 1 - BL_TEX.hilo * (e / half) * (e / half);
	}
	return 0;
}
// Marco tangente en (lon, lat) girado `giro` grados; la proyección gnomónica da coordenadas en studs.
function blFrame(lonDeg, latDeg, giroDeg, R, reach) {
	const lo = lonDeg * BL_DEG, la = latDeg * BL_DEG, g = giroDeg * BL_DEG;
	const c = [Math.cos(la) * Math.cos(lo), Math.sin(la), Math.cos(la) * Math.sin(lo)];
	const e = [-Math.sin(lo), 0, Math.cos(lo)];
	const n = [-Math.sin(la) * Math.cos(lo), Math.cos(la), -Math.sin(la) * Math.sin(lo)];
	const cg = Math.cos(g), sg = Math.sin(g);
	return {
		c, R, cosMax: Math.cos(Math.min(Math.PI / 2 - 0.05, reach / R)),
		e: [e[0] * cg + n[0] * sg, e[1] * cg + n[1] * sg, e[2] * cg + n[2] * sg],
		n: [n[0] * cg - e[0] * sg, n[1] * cg - e[1] * sg, n[2] * cg - e[2] * sg],
	};
}
function blLocal(F, s) {
	const p = s.p, d = p[0] * F.c[0] + p[1] * F.c[1] + p[2] * F.c[2];
	if (d < F.cosMax) return false;
	s.X = ((p[0] * F.e[0] + p[1] * F.e[1] + p[2] * F.e[2]) / d) * F.R;
	s.Y = ((p[0] * F.n[0] + p[1] * F.n[1] + p[2] * F.n[2]) / d) * F.R;
	return true;
}
function blStarPts(n, ro, ri) {
	const pts = [];
	for (let k = 0; k < 2 * n; k++) {
		const r = k % 2 === 0 ? ro : ri, a = Math.PI / 2 + (k * Math.PI) / n;
		pts.push([r * Math.cos(a), r * Math.sin(a)]);
	}
	return pts;
}
// Distancia a una polilínea (cerrada: con signo, negativa dentro) y posición a lo largo de ella (para las puntadas).
function blPolyline(X, Y, pts, closed, Q) {
	let best = Infinity, along = 0, acc = 0, inside = false;
	const m = closed ? pts.length : pts.length - 1;
	for (let k = 0; k < m; k++) {
		const a = pts[k], b = pts[(k + 1) % pts.length];
		const dx = b[0] - a[0], dy = b[1] - a[1], L2 = dx * dx + dy * dy, L = Math.sqrt(L2);
		const t = blClamp(((X - a[0]) * dx + (Y - a[1]) * dy) / L2, 0, 1);
		const qx = a[0] + dx * t - X, qy = a[1] + dy * t - Y, d2 = qx * qx + qy * qy;
		if (d2 < best) { best = d2; along = acc + t * L; }
		acc += L;
		if (closed && a[1] > Y !== b[1] > Y && X < a[0] + ((Y - a[1]) * dx) / dy) inside = !inside;
	}
	Q.d = inside ? -Math.sqrt(best) : Math.sqrt(best);
	Q.t = along;
}
// Gajos: índice, distancia a la costura (studs) y posición a lo largo del meridiano.
function blGore(s, N, R) {
	const gw = BL_TAU / N, k = Math.min(N - 1, Math.floor(s.lon / gw)), dl = s.lon - (k + 0.5) * gw, cl = Math.cos(s.lat);
	s.gk = k; s.gx = dl * cl * R; s.gedge = (gw / 2 - Math.abs(dl)) * cl * R; s.galong = s.lat * R;
}
const blPuff = (edge, P) => 1 - P[0] * Math.pow(1 - Math.min(1, edge / P[1]), 2);
// Casquete del polo, donde se juntan los gajos: disco con un pespunte en redondo.
function blCap(s, col, A, f) {
	const R = A.radioStuds, dist = (Math.PI / 2 - Math.abs(s.lat)) * R, capR = A.casqueteGrados * BL_DEG * R;
	if (dist >= capR) return false;
	blSet(s, col, f);
	if (dist > capR - A.casqueteSurco) blMul(s, BL_TEX.sombraFuerte);
	const st = blStitch(capR - dist, [A.casquetePespunte], s.lon * dist, A);
	if (st) blSet(s, blHex(A.casqueteHilo), st);
	return true;
}
const blLona = (s) => (((s.i >> 1) + (s.j >> 1)) & 1 ? 1 + BL_TEX.lona : 1 - BL_TEX.lona) + BL_TEX.lona * (blHash(s.i, s.j) - 0.5);
const blGrano = (s, a) => 1 + a * (blHash(s.i, s.j) - 0.5);
const blVelvet = (s) => 1 + BL_TEX.terciopelo[0] * Math.sin(s.lon * 5 + Math.sin(s.lat * 4) * 1.5) * Math.sin(s.lat * 6 + s.lon * 2) + BL_TEX.terciopelo[1] * (blHash(s.i, s.j) - 0.5);

const BL_PAINT = {
	// BL-01 Estrella Clásica: gajos rojo y crudo de lona, vivo rojo con doble pespunte y estrella de fieltro cosida.
	BL01: {
		prep(D, A) {
			const f = D.forma, E = f.estrella, R = A.radioStuds;
			return { E, F: blFrame(((E.gajo + 0.5) * 360) / f.gajos, 0, E.giro, R, E.radio + 0.4), pts: blStarPts(E.puntas, E.radio, E.radio * E.interior) };
		},
		px(s, K, P, D, A) {
			const f = D.forma;
			if (blCap(s, K.casquete, A, blLona(s))) return;
			blGore(s, f.gajos, A.radioStuds);
			const w = blLona(s);
			blSet(s, s.gk % 2 === 0 ? K.rojo : K.crudo, w * blPuff(s.gedge, BL_TEX.acolchado));
			if (s.gedge < f.vivo) blSet(s, K.rojo, w * 0.9);
			if (s.gedge < f.surco) blSet(s, K.rojoOscuro, 1);
			let st = blStitch(s.gedge, f.pespunte, s.galong, A);
			if (st) blSet(s, K.hilo, st);
			if (!blLocal(P.F, s)) return;
			blPolyline(s.X, s.Y, P.pts, true, s.Q);
			if (s.Q.d < 0) {
				blSet(s, K.estrella, blGrano(s, BL_TEX.fieltro) * (0.82 + 0.18 * blClamp(-s.Q.d / 0.35, 0, 1)));
				st = blStitch(-s.Q.d, P.E.pespunte, s.Q.t, A);
				if (st) blSet(s, K.hilo, st);
			} else if (s.Q.d < P.E.sombra) blMul(s, BL_TEX.sombraSuave);
		},
	},
	// BL-02 Relámpago: gajos de nailon azul y marino con cuadrícula ripstop, rayos de cordón trenzado y estrella de fieltro.
	BL02: {
		prep(D, A) {
			const f = D.forma, E = f.estrella, R = A.radioStuds, lon0 = ((E.gajo + 0.5) * 360) / f.gajos;
			const bolts = f.rayos.map((b) => ({
				F: blFrame(lon0 + b.lon, b.lat, b.giro, R, 2.2 * b.escala + f.cordon),
				pts: f.rayo.map((q) => [q[0] * b.escala, q[1] * b.escala]),
			}));
			const ri = E.radio - E.redondeo;
			return { E, bolts, grid: Math.max(2, Math.round((f.ripstop * A.texturaAncho) / (BL_TAU * R))), F: blFrame(lon0, 0, E.giro, R, E.radio + 0.4), pts: blStarPts(E.puntas, ri, ri * E.interior) };
		},
		px(s, K, P, D, A) {
			const f = D.forma;
			if (blCap(s, K.casquete, A, blGrano(s, BL_TEX.nailon))) return;
			blGore(s, f.gajos, A.radioStuds);
			const navy = s.gk % 2 === 1;
			blSet(s, navy ? K.marino : K.azul, blGrano(s, BL_TEX.nailon) * blPuff(s.gedge, BL_TEX.acolchadoNailon));
			if (s.i % P.grid === 0 || s.j % P.grid === 0) blMix(s, navy ? K.marino : K.azul, navy ? K.rejillaMarino : K.rejilla, 0.6, blPuff(s.gedge, BL_TEX.acolchadoNailon));
			if (s.gedge < f.surco) blSet(s, K.costura, 1);
			let st = blStitch(s.gedge, f.pespunte, s.galong, A);
			if (st) blSet(s, K.costura, st);
			const g = f.cordon / 2;
			for (const b of P.bolts) {
				if (!blLocal(b.F, s)) continue;
				blPolyline(s.X, s.Y, b.pts, false, s.Q);
				const d = s.Q.d;
				if (d < g) blMix(s, K.cordon, K.cordonSombra, 0.7 * (d / g) * (d / g), 0.8 + 0.3 * blTri(s.Q.t / f.trenza + (d / g) * 0.6));
				else if (d < g + f.sombra) blMul(s, BL_TEX.sombraFuerte);
			}
			if (!blLocal(P.F, s)) return;
			blPolyline(s.X, s.Y, P.pts, true, s.Q);
			const sd = s.Q.d - P.E.redondeo;
			if (sd < 0) {
				blSet(s, K.fieltro, blGrano(s, BL_TEX.fieltro) * (0.85 + 0.15 * blClamp(-sd / 0.4, 0, 1)));
				st = blStitch(-sd, P.E.pespunte, s.Q.t, A);
				if (st) blSet(s, K.hilo, st);
			} else if (sd < P.E.sombra) blMul(s, BL_TEX.sombraFuerte);
		},
	},
	// BL-03 Escamas: terciopelo granate con bandas cruzadas cosidas, escamas bordadas y estrella de cuatro puntas.
	BL03: {
		prep(D, A) {
			const f = D.forma, R = A.radioStuds, E = f.estrella;
			const bands = f.bandas.map((b) => {
				const l = Math.hypot(b.normal[0], b.normal[1], b.normal[2]), n = b.normal.map((v) => v / l);
				const t = Math.abs(n[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0];
				let b1 = [n[1] * t[2] - n[2] * t[1], n[2] * t[0] - n[0] * t[2], n[0] * t[1] - n[1] * t[0]];
				const l1 = Math.hypot(b1[0], b1[1], b1[2]); b1 = b1.map((v) => v / l1);
				const b2 = [n[1] * b1[2] - n[2] * b1[1], n[2] * b1[0] - n[0] * b1[2], n[0] * b1[1] - n[1] * b1[0]];
				return { n, b1, b2, half: b.ancho / 2, col: blHex(b.color) };
			});
			const cols = Math.round((BL_TAU * R) / f.escamas.ancho);
			return { bands, E, sw: (BL_TAU * R) / cols, F: blFrame(E.lon, E.lat, E.giro, R, E.radio * 1.1 + 0.2) };
		},
		px(s, K, P, D, A) {
			const f = D.forma, R = A.radioStuds, sc = f.escamas, v = blVelvet(s);
			blSet(s, K.granate, v);
			// Escamas: arcos bordados en filas desplazadas medio paso.
			const U = s.lon * R, V = s.lat * R, row = Math.floor(V / sc.alto), off = (((row % 2) + 2) % 2) * (P.sw / 2);
			const cx = Math.floor((U + off) / P.sw), lx = U + off - (cx + 0.5) * P.sw, ly = V - row * sc.alto, r = Math.hypot(lx, ly), rr = P.sw / 2;
			if (r < rr) {
				blMix(s, K.granate, K.granateClaro, 0.45 * (r / rr), v);
				if (rr - r < sc.grosor) blSet(s, K.escama, 0.85 + 0.15 * Math.sin(Math.atan2(ly, lx) * 40));
			}
			for (const b of P.bands) {
				const p = s.p, dn = p[0] * b.n[0] + p[1] * b.n[1] + p[2] * b.n[2], dist = Math.asin(blClamp(Math.abs(dn), 0, 1)) * R;
				if (dist < b.half) {
					blSet(s, b.col, v * (1 - 0.28 * (dist / b.half) * (dist / b.half)));
					const along = Math.atan2(p[0] * b.b2[0] + p[1] * b.b2[1] + p[2] * b.b2[2], p[0] * b.b1[0] + p[1] * b.b1[1] + p[2] * b.b1[2]) * R;
					const st = blStitch(b.half - dist, [f.bandaPespunte], along, A);
					if (st) blSet(s, K.hiloBanda, st);
				} else if (dist < b.half + f.sombra) blMul(s, BL_TEX.sombraFuerte);
			}
			if (!blLocal(P.F, s)) return;
			const q = (Math.sqrt(Math.abs(s.X)) + Math.sqrt(Math.abs(s.Y))) / Math.sqrt(P.E.radio);
			if (q < 1) {
				const satin = 0.9 + 0.1 * Math.sin(Math.atan2(s.Y, s.X) * 48);
				if (q > P.E.contorno) blSet(s, K.estrellaContorno, satin);
				else blMix(s, K.estrellaCentro, K.estrellaBorde, blSmooth(0.25, P.E.contorno, q), satin);
			} else if (q < 1.06) blMul(s, BL_TEX.sombraSuave);
		},
	},
	// BL-04 Damasco de Oro: gajos de damasco ocre con hojas y de pana dorada, cordón dorado y estrella de raso.
	BL04: {
		prep(D, A) {
			const f = D.forma, E = f.estrella, R = A.radioStuds;
			const leaves = f.damasco.hojas.map((h) => ({ x: h.x, y: h.y, c: Math.cos(h.giro * BL_DEG), s: Math.sin(h.giro * BL_DEG), a: h.largo, b: h.ancho }));
			const ribPx = (f.panaPaso * A.texturaAncho) / (BL_TAU * R);
			return { E, leaves, ribPx, F: blFrame(((E.gajo + 0.5) * 360) / f.gajos, 0, E.giro, R, E.radio + 0.4), pts: blStarPts(E.puntas, E.radio, E.radio * E.interior) };
		},
		px(s, K, P, D, A) {
			const f = D.forma;
			const rib = 0.5 + 0.5 * Math.sin((((s.i + s.j) * Math.SQRT1_2) / P.ribPx) * BL_TAU);
			if (blCap(s, K.casquete, A, 0.85 + 0.15 * rib)) return;
			blGore(s, f.gajos, A.radioStuds);
			if (s.gk % 2 === 0) {
				const dm = f.damasco, row = Math.floor(s.galong / dm.alto);
				let ly = s.galong - (row + 0.5) * dm.alto;
				if (((row % 2) + 2) % 2 === 1) ly = -ly;
				const lx = Math.abs(s.gx);
				let leaf = false;
				for (const h of P.leaves) {
					const dx = lx - h.x, dy = ly - h.y, u = dx * h.c + dy * h.s, w = -dx * h.s + dy * h.c;
					const bw = h.b * (0.7 + 0.3 * Math.abs(Math.sin(u * dm.dientes)));
					if ((u / h.a) * (u / h.a) + (w / bw) * (w / bw) < 1) leaf = true;
				}
				for (const v of dm.volutas) {
					const dx = lx - v.x, dy = ly - v.y, ang = Math.atan2(dy, dx) / BL_DEG;
					if (Math.abs(Math.hypot(dx, dy) - v.r) < v.grosor / 2 && ang >= v.desde && ang <= v.hasta) leaf = true;
				}
				for (const v of dm.bayas) if (Math.hypot(lx - v.x, ly - v.y) < v.r) leaf = true;
				blSet(s, leaf ? K.damascoHoja : K.damascoFondo, blGrano(s, BL_TEX.lana) * blPuff(s.gedge, BL_TEX.acolchado));
			} else blMix(s, K.panaSurco, K.pana, 0.35 + 0.65 * rib, blPuff(s.gedge, BL_TEX.acolchado));
			const g = f.cordon / 2;
			if (s.gedge < g) blMix(s, K.cordonSombra, K.cordon, 0.4 + 0.6 * blTri((s.galong + s.gedge * 1.5) / f.torsion), 1);
			else if (s.gedge < g + f.sombra) blMul(s, BL_TEX.sombraSuave);
			if (!blLocal(P.F, s)) return;
			blPolyline(s.X, s.Y, P.pts, true, s.Q);
			const d = s.Q.d;
			if (d < -P.E.cordon) {
				const seg = BL_TAU / P.E.puntas, phi = blFract((Math.atan2(s.Y, s.X) - Math.PI / 2 + seg / 2) / seg) * seg - seg / 2;
				blMix(s, K.rasoSombra, K.raso, phi < 0 ? 1 : 0.55, 0.94 + 0.06 * Math.sin(phi * 90));
				if (Math.abs(phi) < 0.04) blMix(s, K.raso, K.rasoBrillo, 0.8, 1);
			} else if (d < 0) blMix(s, K.cordonSombra, K.cordon, 0.4 + 0.6 * blTri(s.Q.t / f.torsion), 1);
			else if (d < P.E.sombra) blMul(s, BL_TEX.sombraFuerte);
		},
	},
};

// Pinta el diseño en RGBA (sin DOM: también lo usa la prueba de paridad de tools/arte/contraste.py).
function ballDesignPixels(id, W, H) {
	const D = BALL_DESIGNS[id], A = BALL_ART, painter = BL_PAINT[id];
	if (!D || !painter) return null;
	W = W || A.texturaAncho; H = H || A.texturaAlto;
	const K = {};
	for (const k in D.colores) K[k] = blHex(D.colores[k]);
	const P = painter.prep(D, A);
	const out = new Uint8ClampedArray(W * H * 4);
	const s = { i: 0, j: 0, lon: 0, lat: 0, p: [0, 0, 0], c: [0, 0, 0], X: 0, Y: 0, gk: 0, gx: 0, gedge: 0, galong: 0, Q: { d: 0, t: 0 } };
	for (let j = 0; j < H; j++) {
		const lat = Math.PI / 2 - ((j + 0.5) / H) * Math.PI, cl = Math.cos(lat), sl = Math.sin(lat);
		for (let i = 0; i < W; i++) {
			const lon = ((i + 0.5) / W) * BL_TAU;
			s.i = i; s.j = j; s.lon = lon; s.lat = lat;
			s.p[0] = cl * Math.cos(lon); s.p[1] = sl; s.p[2] = cl * Math.sin(lon);
			painter.px(s, K, P, D, A);
			const o = (j * W + i) * 4;
			out[o] = s.c[0]; out[o + 1] = s.c[1]; out[o + 2] = s.c[2]; out[o + 3] = 255;
		}
	}
	return out;
}

const BL_TEX_CACHE = {};
function ballDesignTexture(id) {
	if (BL_TEX_CACHE[id]) return BL_TEX_CACHE[id];
	const W = BALL_ART.texturaAncho, H = BALL_ART.texturaAlto, px = ballDesignPixels(id, W, H);
	if (!px) return null;
	const tex = canvasTex(W, H, (g) => {
		const img = g.createImageData(W, H);
		img.data.set(px);
		g.putImageData(img, 0, 0);
	});
	BL_TEX_CACHE[id] = tex;
	return tex;
}

// Viste el balón con un diseño. Sin cambiar radio ni geometría (misma colisión y masa): solo el mapa del material,
// el contorno oscuro de QA-50 (casco invertido un 6 % mayor, hijo del balón) y el brillo apagado.
View.prototype.applyBallDesign = function (id) {
	const bm = this.ballMesh, D = BALL_DESIGNS[id], A = BALL_ART;
	if (!bm || !D) return false;
	const tex = ballDesignTexture(id);
	if (!tex) return false;
	for (const name of ['PH_BalonContorno', 'PH_BalonBrillo']) {
		const old = bm.getObjectByName(name);
		if (old) { bm.remove(old); old.material.dispose(); }
	}
	bm.material.map = tex;
	bm.material.shininess = D.brilloMaterial;
	bm.material.needsUpdate = true;
	if (D.contorno) {
		const o = new THREE.Mesh(bm.geometry, new THREE.MeshBasicMaterial({ color: A.contornoColor, side: THREE.BackSide }));
		o.name = 'PH_BalonContorno';
		o.scale.setScalar(A.contornoEscala);
		bm.add(o);
	}
	const glow = new THREE.Mesh(bm.geometry, new THREE.MeshBasicMaterial({ color: D.brillo, side: THREE.BackSide, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false }));
	glow.name = 'PH_BalonBrillo';
	glow.scale.setScalar(A.brilloEscala);
	glow.visible = false;
	glow.onBeforeRender = () => {
		glow.material.opacity = A.brilloOpacidad * (0.7 + 0.3 * Math.sin((performance.now() / 1000) * A.brilloPulsoHz * BL_TAU));
	};
	bm.add(glow);
	this.ballDesignId = id;
	return true;
};

// Brillo cosmético del balón de diseño: solo para entrada, gol y celebración (§6.11, QA-49). Lo enciende y apaga
// quien orquesta esos momentos; nunca durante el juego activo.
View.prototype.ballDesignGlow = function (on) {
	const glow = this.ballMesh && this.ballMesh.getObjectByName('PH_BalonBrillo');
	if (!glow) return false;
	glow.visible = !!on;
	return glow.visible;
};

// [U-12] Balón por defecto: si el partido no trae un diseño (sim.opts.ballDesign) y el jugador lleva el balón de
// serie del vestidor (o ninguno), el balón es BL-01 «Estrella Clásica» de tela, con su contorno de QA-50 y el brillo
// de gol. Si eligió otro balón del catálogo, se respeta. Lo llama buildArcade (05c_fx.js) al construir la vista.
const BL_DEFAULT = 'BL01';
View.prototype.applyDefaultBall = function (sim) {
	if (!sim || (sim.opts && sim.opts.ballDesign)) return false;
	const prof = typeof Profile !== 'undefined' && Profile.data, eq = prof && prof.equip;
	const serie = typeof DEFAULT_EQUIP !== 'undefined' ? DEFAULT_EQUIP.balon : 'bal_trapo';
	if (eq && eq.balon && eq.balon !== serie) return false;
	return this.applyBallDesign(BL_DEFAULT);
};
