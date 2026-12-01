// ═══════════════════════════════════════════════════════════════════════════
// [P24 · C2] Pieles de estadio (Vol. III §3.23; prompt 24 §5.3 y §6.14). Láminas: REF-17 Playa, REF-18 Nieve, REF-19 Tejado.
// Las láminas son solo referencia para mejorar los estadios que ya existen (petición del propietario, 30-11-2026):
// cada estadio tiene su propio suelo (césped, arena, lona, hielo…) y su decoración, siempre FUERA del campo
// (|x| > HL o |z| > HW), sin colisiones y sin mover ninguna coordenada de juego.
//  · floorPainter(name, g, w, h, PPS): pinta el suelo propio sobre el canvas del campo, antes de las líneas (buildField).
//  · dressStadium(name, skin): añade la decoración 3D (un grupo PH_PielEstadio_<nombre>) y mide la piel.
// [U-17] Playa, Nieve y Tejado (las sedes del documento «Estadios: modelado y producción») se pintan y se visten en
// 05p_sedes.js, que añade sus entradas a EST_FLOOR, EST_PAINT y EST_DRESS; aquí quedan las utilidades comunes, las
// constantes de arte (EST.Sedes) y los otros cinco estadios.
// Presupuesto (§6.14): ≤ 45.000 triángulos por piel, texturas canvas de ≤ 1.024 px, lo repetido con InstancedMesh.
// El campo sigue siendo la zona más clara de la escena y las líneas se leen: cada suelo es claro y lleva un halo
// suave bajo las líneas. Medidas en docs/personajes/informes/C2_estadios.md.
// ═══════════════════════════════════════════════════════════════════════════
const EST = {
	TexMax: 1024, // lado máximo de una textura canvas de la piel (px)
	TriBudget: 45000, // triángulos máximos de una piel
	TileMax: 256, // lado máximo de un azulejo de trama del suelo (px)
	Corner: { dx: 21, dz: 17 }, // esquina exterior: más allá de las gradas laterales (HL + 15) y de las de fondo (HW + 3)
	Strip: { z: 8.6, x: 11, gap: 24 }, // franja entre la pared (HW + 6) y las gradas (HW + 11,5); hueco del banquillo
	Halo: [[1.9, 0.45], [1.15, 1]], // halo bajo las líneas: [ancho en studs, opacidad relativa]
	FieldLumaMin: 0.78, // luminancia mínima del color del campo cuando late de color (Discoteca y evento «Disco»): colores suaves
	Apron: { y: 0.02, half: [450, 350], tile: 24 }, // suelo exterior: altura, medio tamaño (× KX, como buildGround) y repetición
	Sun: { color: '#fff6e0', dir: [-50, 110, 70] }, // mismo sol que View.build (05_render.js), para compensar el tinte de la luz
	// ── [U-17] Sedes del documento «Estadios: modelado y producción» (Playa, Nieve y Tejado; se visten en 05p_sedes.js).
	// Medidas de arte propias de la vista previa: la piel de Roblox usa Config.StadiumSkins y el GLB del documento.
	Sedes: {
		// Paletas del documento (pp. 4, 8 y 12). `aux` = tonos de apoyo que el documento no nombra (madera, tela cruda…).
		Paleta: {
			Playa: { arena: '#ddb887', menta: '#53b9aa', mar: '#318a97', coral: '#b95346', sol: '#d5a54f', aux: { crudo: '#f3e6cc', madera: '#8f5a36', maderaClara: '#b98352', cobre: '#b67c48' } },
			Nieve: { nieve: '#e8e0cf', hielo: '#9ecfdb', denim: '#557799', humo: '#a3b1c4', borrega: '#fef0de', aux: { ocre: '#c98a3c', gris: '#8a93a3', carbon: '#2a2a30' } },
			Tejado: { noche: '#34445a', ciruela: '#803d49', cobre: '#b67c48', ambar: '#eac479', pizarra: '#665d69', aux: { lona: '#efcb9c', madera: '#6a4530', maderaOscura: '#4a3024', laton: '#c9a04a' } },
		},
		Pared: { Playa: ['menta', 'mar'], Nieve: ['humo', 'denim'], Tejado: ['ciruela', 'pizarra'] }, // retales de la pared acolchada (colores de la paleta)
		Ribete: { Playa: ['sol', 'crudo'], Nieve: ['denim', 'borrega'], Tejado: ['cobre', 'ambar'] }, // SKINS.trim: punta de los estandartes y vivos (en Playa, sol: el coral se confunde con Tomate)
		// Tesela de la puntada del tapiz: lado (px), hilos por tesela (una tesela = Config.StadiumSkins.StitchTile studs),
		// contraste de la trama (0–1) y cuánto queda dentro del disco de hielo (raso: trama fina).
		Tela: { px: 256, hilos: 16, fuerza: 0.4, enHielo: 0.3 },
		Costura: 28, // studs entre las costuras de los paños del tapiz (la rejilla nace en el centro: no se estira)
		// Gradas por módulos de Config.StadiumSkins.ModuleLength studs, sobre los mismos escalones que el público (buildCrowd,
		// 05i_u09fx.js): niveles en banda y en fondo, fondo de cada nivel, alto del primero, subida por nivel, distancia de
		// la pared al frente (banda, fondo), lo que sobresale la grada de banda por cada lado, el lado del atlas (px) y lo que
		// queda el asiento por debajo de los pies del público (para que no se corten).
		Grada: { niveles: [5, 3], fondo: 5, alto0: 3, sube: 2.4, frente: [11.5, 15.5], margen: 10, atlas: 512, hunde: 0.12 },
		Hamaca: { porModulo: 5, ancho: 2.6, alto: 2.6, cae: 1.2, pie: 3.1 }, // Playa: hamacas por nivel y módulo; lona (ancho, alto), lo que se tumba y distancia al frente del nivel
		Sombrilla: { radio: 5.4, alto: 1.9, palo: 7.6, gajos: 8 }, // Playa: una por módulo de banda (y una cada dos en los fondos)
		Marquesina: { vuelo: 6.5, alto: 7.2, cae: 2.2, faldon: 0.8 }, // Tejado: toldo plegado sobre la última fila (no tapa al público)
		Cresta: { ancho: 3, base: 0.6, onda: 0.4, tramo: 3.2, hundida: 0.25 }, // Playa: cordón de la ola sobre la pared (ancho, alto medio, amplitud, tramo de malla, encaje en el lomo)
		Marcador: { ancho: 30, alto: 9, grosor: 0.8, sube: 4 }, // Tejado: marcador de botón sobre la grada de banda
		Chorro: { reposo: 0.22, vivo: 0.9, diana: 0.7 }, // Tejado: opacidad del chorro (ancho 6) en reposo y encendido, y de la diana (radio 4) en reposo
		Ciudad: { tesela: 16, celdas: 4, encendidas: 0.3, filas: [[80, 22, 40], [128, 40, 70], [185, 62, 108]], sur: [100, 16, 30] }, // Tejado: tesela de ventanas (studs, celdas por lado y fracción encendida) y filas escalonadas [distancia a la banda, alto mín., alto máx.]
		Montes: { cerca: [170, 46, 78], lejos: [330, 80, 130] }, // Nieve: dos planos de montañas [distancia a la banda, alto mín., alto máx.]
	},
};
const estCache = { tex: {}, tile: {} };

// ── Utilidades 2D ────────────────────────────────────────────────────────
function estCanvas(w, h, draw) {
	const c = document.createElement('canvas');
	c.width = Math.max(1, Math.min(EST.TexMax, Math.round(w))); c.height = Math.max(1, Math.min(EST.TexMax, Math.round(h)));
	draw(c.getContext('2d'), c.width, c.height);
	return c;
}
// Textura canvas cacheada (se reutiliza entre partidos); repeat = [u, v] activa la repetición.
function estTex(key, w, h, draw, repeat) {
	if (estCache.tex[key]) return estCache.tex[key];
	const t = new THREE.CanvasTexture(estCanvas(w, h, draw));
	t.anisotropy = 4;
	if (repeat) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(repeat[0], repeat[1]); }
	return (estCache.tex[key] = t);
}
function estTile(key, size, draw) {
	const s = Math.max(4, Math.min(EST.TileMax, Math.round(size))), k = key + '@' + s;
	return estCache.tile[k] || (estCache.tile[k] = estCanvas(s, s, draw));
}
function estPattern(g, tile, alpha, w, h) { g.save(); g.globalAlpha = alpha; g.fillStyle = g.createPattern(tile, 'repeat'); g.fillRect(0, 0, w, h); g.restore(); }
function estSpeckle(g, w, h, r, n, cols, size) { for (let i = 0; i < n; i++) { g.fillStyle = cols[i % cols.length]; g.fillRect(r() * w, r() * h, size, size); } }
// Dibuja los rasgos generados en la mitad izquierda y su gemelo: espejo en x o giro de 180° (QA-21).
function estMirror(g, w, h, mode, items, draw) {
	for (const k of [0, 1]) {
		g.save();
		if (k) { if (mode === 'Giro180') { g.translate(w, h); g.rotate(Math.PI); } else { g.translate(w, 0); g.scale(-1, 1); } }
		for (const it of items) draw(g, it);
		g.restore();
	}
}
function estDash(g, color, lw, dash, path) { g.save(); g.strokeStyle = color; g.lineWidth = lw; g.setLineDash(dash); g.lineCap = 'round'; g.beginPath(); path(g); g.stroke(); g.restore(); }
// Trama tejida (arpillera, lona): hilos horizontales y verticales con cruces encima/debajo. size = múltiplo de sp.
function estWeave(sp, light, dark, seed) {
	return (g, w, h) => {
		const r = lcg(seed);
		for (let y = 0; y < h; y += sp) { g.globalAlpha = 0.3 + r() * 0.5; g.fillStyle = r() < 0.5 ? light : dark; g.fillRect(0, y, w, Math.max(1, sp * 0.55)); }
		for (let x = 0; x < w; x += sp) { g.globalAlpha = 0.25 + r() * 0.45; g.fillStyle = r() < 0.5 ? light : dark; g.fillRect(x, 0, Math.max(1, sp * 0.5), h); }
		g.fillStyle = dark; g.globalAlpha = 0.3;
		for (let y = 0; y < h; y += sp) for (let x = 0; x < w; x += sp) if (Math.round((x + y) / sp) % 2 === 0) g.fillRect(x, y, Math.max(1, sp * 0.5), Math.max(1, sp * 0.55));
		g.globalAlpha = 1;
	};
}
// Fieltro: fibras cortas en todas direcciones.
function estFelt(light, dark, n, seed) {
	return (g, w, h) => {
		const r = lcg(seed); g.lineWidth = 1;
		for (let i = 0; i < n; i++) { const x = r() * w, y = r() * h, a = r() * Math.PI, l = 1 + r() * 4; g.globalAlpha = 0.25 + r() * 0.4; g.strokeStyle = r() < 0.5 ? light : dark; g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l); g.stroke(); }
		g.globalAlpha = 1;
	};
}
// Punto (calceta): columnas de uves. base = null deja el fondo transparente.
function estKnit(base, line, hi, cols, rows) {
	return (g, w, h) => {
		if (base) { g.fillStyle = base; g.fillRect(0, 0, w, h); }
		const cw = w / cols, rh = h / rows; g.lineCap = 'round';
		for (let x = 0; x < cols; x++) for (let y = -1; y <= rows; y++) {
			const x0 = x * cw, y0 = y * rh;
			for (const [c, lw, d] of [[line, cw * 0.2, 0], [hi, cw * 0.08, -cw * 0.05]]) {
				if (!c) continue;
				g.strokeStyle = c; g.lineWidth = lw; g.beginPath();
				g.moveTo(x0 + cw * 0.1 + d, y0); g.quadraticCurveTo(x0 + cw * 0.2 + d, y0 + rh * 0.8, x0 + cw * 0.5, y0 + rh * 1.05);
				g.moveTo(x0 + cw * 0.9 + d, y0); g.quadraticCurveTo(x0 + cw * 0.8 + d, y0 + rh * 0.8, x0 + cw * 0.5, y0 + rh * 1.05);
				g.stroke();
			}
		}
	};
}
// Halo bajo las líneas del campo (mismo trazado que buildField): las líneas color crema se leen sobre suelos claros.
function estLineHalo(g, w, h, S, color) {
	const cx = w / 2, cy = h / 2;
	g.save(); g.strokeStyle = color; g.fillStyle = color; g.lineCap = 'round';
	for (const [lw, a] of EST.Halo) {
		g.globalAlpha = a; g.lineWidth = S(lw);
		g.strokeRect(S(0.3), S(0.3), w - S(0.6), h - S(0.6));
		g.beginPath(); g.moveTo(cx, 0); g.lineTo(cx, h); g.stroke();
		g.beginPath(); g.arc(cx, cy, S(F.CenterCircleRadius), 0, TWO_PI); g.stroke();
		g.beginPath(); g.arc(cx, cy, S(0.8 + lw / 2), 0, TWO_PI); g.fill();
		for (const sx of [0, 1]) {
			g.strokeRect(sx ? w - S(F.AreaDepth) : 0, cy - S(F.AreaWidth / 2), S(F.AreaDepth), S(F.AreaWidth));
			g.strokeRect(sx ? w - S(2) : 0, cy - S(F.GoalWidth / 2), S(2), S(F.GoalWidth));
		}
	}
	g.restore();
}
// Radio de la pista de hielo de la Nieve: el mismo que aplica el simulador (03_sim_actions.js: hyp(x, z) < e.radius)
// y el que tiñe buildField, para que lo pintado sea exactamente lo que se juega.
function estIceRadius() { const e = ((C.Stadiums.Nieve && C.Stadiums.Nieve.elements) || []).find((el) => el.kind === 'Hielo'); return e ? e.radius : 0; }
// Neutraliza el tinte de la luz del estadio sobre el suelo: la luz del cielo (hemisférica) y el sol multiplican cada canal
// de la textura por m_c; se multiplica el canvas por min(min(m), 1)/m_c para que la arena se vea arena (y no lima bajo un
// cielo cian) y para que un cielo muy claro no queme el suelo a blanco: así las líneas crema siguen destacando.
// strength (0–1) gradúa la corrección: el Marino conserva parte de su luz de agua.
function estLightComp(name, strength) {
	const sk = SKINS[name], st = strength === undefined ? 1 : strength;
	if (!sk || st <= 0) return null;
	const sky = new THREE.Color(sk.sky), sun = new THREE.Color(EST.Sun.color), d = EST.Sun.dir, ny = d[1] / Math.hypot(d[0], d[1], d[2]);
	const m = ['r', 'g', 'b'].map((c) => sky[c] * sk.amb + sun[c] * sk.sun * ny), lo = Math.min(1, ...m);
	return m.map((v) => Math.round(255 * Math.pow(lo / v, st)));
}
function estSym(name) { return (C.Stadiums[name] && C.Stadiums[name].symmetry) || 'Espejo'; }

// ── Suelos ──────────────────────────────────────────────────────────────
// Colores base claros (el campo es lo más claro de la escena); halo = color del halo de las líneas.
const EST_FLOOR = {
	Luna: { base: '#d6d8de', halo: 'rgba(50,54,70,.24)', seed: 21 },
	Volcan: { base: '#cdb9ab', halo: 'rgba(60,34,30,.3)', seed: 22 },
	Disco: { comp: 0, tiles: ['#fbd9e8', '#d2f1fb', '#fff1bd', '#dcf6d8', '#e9e0fc'], halo: 'rgba(70,40,90,.26)', seed: 23, tile: 16 },
	Marino: { comp: 0.35, base: '#f0e3c0', halo: 'rgba(90,70,40,.24)', seed: 24 },
	Selva: { bands: ['#93d77d', '#87cd71'], halo: 'rgba(20,70,20,.3)', seed: 25, flowers: ['#ff8fb4', '#ffe066', '#ffffff', '#c9a6ff', '#ff9e5e'] },
};
const EST_PAINT = {
	// Luna: regolito gris claro con cráteres pintados.
	Luna(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		estPattern(g, estTile('regolito', 128, estFelt('rgba(250,250,255,1)', 'rgba(110,114,128,1)', 1300, 8)), 0.6, w, h);
		const cr = Array.from({ length: 11 }, () => ({ x: r() * w / 2, y: r() * h, rad: S(1.5 + r() * 5.5) }));
		estMirror(g, w, h, 'Espejo', cr, (g, c) => {
			const gr = g.createRadialGradient(c.x + c.rad * 0.15, c.y + c.rad * 0.15, 0, c.x, c.y, c.rad);
			gr.addColorStop(0, 'rgba(150,154,168,.42)'); gr.addColorStop(0.75, 'rgba(170,174,186,.3)'); gr.addColorStop(1, 'rgba(170,174,186,0)');
			g.fillStyle = gr; g.beginPath(); g.arc(c.x, c.y, c.rad, 0, TWO_PI); g.fill();
			g.lineWidth = Math.max(2, c.rad * 0.16); g.lineCap = 'round';
			g.strokeStyle = 'rgba(255,255,255,.45)'; g.beginPath(); g.arc(c.x, c.y, c.rad * 0.92, Math.PI * 0.15, Math.PI * 1.05); g.stroke();
			g.strokeStyle = 'rgba(110,114,130,.4)'; g.beginPath(); g.arc(c.x, c.y, c.rad * 0.92, Math.PI * 1.15, Math.PI * 2.05); g.stroke();
		});
		estSpeckle(g, w, h, r, 2200, ['rgba(255,255,255,.45)', 'rgba(90,94,110,.3)'], Math.max(2, S(0.15)));
	},
	// Volcán: roca media (nunca negra) con vetas de ceniza y grietas cálidas.
	Volcan(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		const slabs = Array.from({ length: 22 }, () => ({ x: r() * w / 2, y: r() * h, rad: S(5 + r() * 9), n: 5 + Math.floor(r() * 3), light: r() < 0.5, rot: r() * TWO_PI }));
		estMirror(g, w, h, 'Espejo', slabs, (g, s) => {
			g.fillStyle = s.light ? 'rgba(236,222,212,.16)' : 'rgba(90,62,58,.1)'; g.beginPath();
			for (let k = 0; k < s.n; k++) { const a = s.rot + (k / s.n) * TWO_PI, rr = s.rad * (0.7 + 0.3 * Math.sin(k * 2.3 + s.rot)); g.lineTo(s.x + Math.cos(a) * rr, s.y + Math.sin(a) * rr); }
			g.closePath(); g.fill();
		});
		estPattern(g, estTile('roca', 128, estFelt('rgba(230,220,214,1)', 'rgba(70,50,48,1)', 1200, 9)), 0.5, w, h);
		const cracks = Array.from({ length: 9 }, () => { const pts = []; let x = S(8) + r() * (w / 2 - S(16)), y = S(6) + r() * (h - S(12)), a = r() * TWO_PI; for (let k = 0; k < 7; k++) { pts.push([x, y]); a += (r() - 0.5) * 1.2; const l = S(1.5 + r() * 2.5); x += Math.cos(a) * l; y += Math.sin(a) * l; } return pts; });
		estMirror(g, w, h, 'Espejo', cracks, (g, pts) => {
			g.lineJoin = g.lineCap = 'round';
			for (const [c, lw] of [['rgba(255,140,60,.16)', S(1.3)], ['rgba(120,44,30,.5)', S(0.42)], ['rgba(255,190,100,.75)', S(0.18)]]) {
				g.strokeStyle = c; g.lineWidth = lw; g.beginPath(); pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.stroke();
			}
		});
		estSpeckle(g, w, h, r, 3000, ['rgba(232,228,224,.45)', 'rgba(70,52,50,.28)'], Math.max(2, S(0.16)));
	},
	// Discoteca: pista de baldosas de tela acolchadas en colores suaves (espejo en x).
	Disco(g, w, h, S, r, P) {
		const T = S(P.tile), nx = Math.round(w / T), nz = Math.round(h / T), tw = w / nx, th = h / nz;
		for (let i = 0; i < nx; i++) for (let j = 0; j < nz; j++) {
			const m = Math.min(i, nx - 1 - i), x = i * tw, y = j * th;
			g.fillStyle = P.tiles[(m * 2 + j * 3) % P.tiles.length]; g.fillRect(x, y, tw, th);
			const gr = g.createRadialGradient(x + tw / 2, y + th / 2, 0, x + tw / 2, y + th / 2, tw * 0.7); gr.addColorStop(0, 'rgba(255,255,255,.35)'); gr.addColorStop(1, 'rgba(120,90,140,.12)');
			g.fillStyle = gr; g.fillRect(x, y, tw, th);
			estDash(g, 'rgba(120,90,140,.45)', S(0.16), [S(0.6), S(0.45)], (g) => g.rect(x + S(0.7), y + S(0.7), tw - S(1.4), th - S(1.4)));
			g.fillStyle = 'rgba(110,80,130,.22)'; g.fillRect(x, y, S(0.25), th); g.fillRect(x, y, tw, S(0.25));
		}
		estPattern(g, estTile('fieltroDisco', 128, estFelt('rgba(255,255,255,1)', 'rgba(120,90,140,1)', 700, 10)), 0.35, w, h);
	},
	// Marino: arena mojada con ondas, manchas húmedas y conchas.
	Marino(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		const wet = Array.from({ length: 12 }, () => ({ x: r() * w / 2, y: r() * h, rad: S(8 + r() * 14) }));
		estMirror(g, w, h, 'Espejo', wet, (g, b) => { const gr = g.createRadialGradient(b.x, b.y, 0, b.x, b.y, b.rad); gr.addColorStop(0, 'rgba(150,124,80,.16)'); gr.addColorStop(1, 'rgba(150,124,80,0)'); g.fillStyle = gr; g.fillRect(b.x - b.rad, b.y - b.rad, b.rad * 2, b.rad * 2); });
		estPattern(g, estTile('arenaMojada', 128, estFelt('rgba(255,250,236,1)', 'rgba(130,104,64,1)', 1100, 11)), 0.45, w, h);
		g.lineCap = 'round';
		for (let y = S(3); y < h; y += S(3.4)) {
			g.strokeStyle = 'rgba(255,248,228,.32)'; g.lineWidth = S(0.22); g.beginPath();
			for (let x = 0; x <= w; x += S(1)) { const yy = y + Math.sin(Math.abs(x - w / 2) / S(4.5) + y * 0.07) * S(0.6); x ? g.lineTo(x, yy) : g.moveTo(x, yy); } // simétrica en espejo
			g.stroke();
		}
		const cols = ['#fff6ec', '#ffd2c4', '#ffe3b0', '#f6c6d8'];
		const shells = Array.from({ length: 18 }, (_, i) => ({ x: S(4) + r() * (w / 2 - S(6)), y: S(4) + r() * (h - S(8)), s: S(0.8 + r() * 0.9), a: r() * TWO_PI, c: cols[i % cols.length], snail: r() < 0.35 }));
		estMirror(g, w, h, 'Espejo', shells, (g, s) => {
			g.save(); g.translate(s.x, s.y); g.rotate(s.a);
			g.fillStyle = 'rgba(90,70,40,.18)'; g.beginPath(); g.arc(S(0.12), S(0.15), s.s, 0, TWO_PI); g.fill();
			g.fillStyle = s.c; g.strokeStyle = 'rgba(150,100,80,.7)'; g.lineWidth = Math.max(1.5, s.s * 0.1);
			if (s.snail) { g.beginPath(); g.arc(0, 0, s.s * 0.8, 0, TWO_PI); g.fill(); g.beginPath(); for (let k = 0; k < 30; k++) { const a = k * 0.45, rr = s.s * 0.75 * (1 - k / 32); g.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); } g.stroke(); }
			else { g.beginPath(); g.moveTo(0, s.s * 0.6); g.arc(0, 0, s.s, Math.PI * 1.15, Math.PI * 1.85); g.closePath(); g.fill(); for (let k = 0; k < 6; k++) { const a = Math.PI * (1.18 + k * 0.13); g.beginPath(); g.moveTo(0, s.s * 0.55); g.lineTo(Math.cos(a) * s.s * 0.95, Math.sin(a) * s.s * 0.95); g.stroke(); } }
			g.restore();
		});
		estSpeckle(g, w, h, r, 2200, ['rgba(255,252,240,.45)', 'rgba(120,96,60,.3)'], Math.max(2, S(0.15)));
	},
	// Selva: césped de punto (franjas de uves) con flores bordadas.
	Selva(g, w, h, S, r, P) {
		const bands = Math.max(10, Math.round((2 * HL) / 11.2 / 2) * 2);
		for (let i = 0; i < bands; i++) { g.fillStyle = P.bands[i % 2]; g.fillRect((i * w) / bands, 0, w / bands + 1, h); }
		const k = Math.max(8, Math.round(S(0.9)));
		estPattern(g, estTile('puntoCesped', k * 8, estKnit(null, 'rgba(40,110,40,.32)', 'rgba(230,255,210,.28)', 8, 8)), 1, w, h);
		const fl = Array.from({ length: 70 }, (_, i) => ({ x: S(2) + r() * (w / 2 - S(3)), y: S(2) + r() * (h - S(4)), s: S(0.45 + r() * 0.45), c: P.flowers[i % P.flowers.length], a: r() * TWO_PI }));
		estMirror(g, w, h, 'Espejo', fl, (g, f) => {
			g.save(); g.translate(f.x, f.y); g.rotate(f.a);
			g.fillStyle = 'rgba(30,80,30,.2)'; g.beginPath(); g.arc(S(0.1), S(0.12), f.s * 1.25, 0, TWO_PI); g.fill();
			g.fillStyle = f.c; g.strokeStyle = 'rgba(255,255,255,.55)'; g.lineWidth = Math.max(1, f.s * 0.12);
			for (let p = 0; p < 5; p++) { g.save(); g.rotate((p / 5) * TWO_PI); g.beginPath(); g.ellipse(0, -f.s * 0.62, f.s * 0.36, f.s * 0.62, 0, 0, TWO_PI); g.fill(); g.beginPath(); g.moveTo(0, -f.s * 0.2); g.lineTo(0, -f.s * 1.05); g.stroke(); g.restore(); }
			g.fillStyle = '#ffcf3a'; g.beginPath(); g.arc(0, 0, f.s * 0.3, 0, TWO_PI); g.fill(); g.restore();
		});
	},
};

// ── Texturas de la decoración (todas ≤ 1.024 px) ─────────────────────────
const EST_T = {
	knit: (key, base, line, hi, rep) => estTex('knit_' + key, 64, 64, estKnit(base, line, hi, 4, 5), rep || [1, 1]),
	wave: (light, mid, dark) => estTex('ola_' + light, 128, 128, (g, w, h) => {
		g.fillStyle = dark; g.fillRect(0, 0, w, h); g.fillStyle = mid; g.fillRect(0, 0, w, h * 0.62); g.fillStyle = light; g.fillRect(0, 0, w, h * 0.24);
		for (const y of [h * 0.24, h * 0.62]) estDash(g, '#fff3dc', 3, [9, 7], (g) => { g.moveTo(0, y + 5); g.lineTo(w, y + 5); });
		estPattern(g, estTile('fieltroOla', 64, estFelt('rgba(255,255,255,1)', 'rgba(0,60,70,1)', 300, 12)), 0.25, w, h);
	}, [1, 1]),
	fleece: () => estTex('borreguillo', 128, 128, (g, w, h) => {
		g.fillStyle = '#f7f1e2'; g.fillRect(0, 0, w, h); const r = lcg(13);
		for (let i = 0; i < 260; i++) { const x = r() * w, y = r() * h, rr = 2 + r() * 4; g.strokeStyle = r() < 0.5 ? 'rgba(255,255,255,.95)' : 'rgba(190,178,150,.55)'; g.lineWidth = 1.6; g.beginPath(); g.arc(x, y, rr, r() * TWO_PI, r() * TWO_PI + 4); g.stroke(); }
	}, [1, 1]),
	button: (key, base, rim) => estTex('boton_' + key, 128, 128, (g, w, h) => {
		g.fillStyle = rim; g.fillRect(0, 0, w, h); g.fillStyle = base; g.beginPath(); g.arc(w / 2, h / 2, w * 0.42, 0, TWO_PI); g.fill();
		g.strokeStyle = 'rgba(0,0,0,.25)'; g.lineWidth = 6; g.beginPath(); g.arc(w / 2, h / 2, w * 0.34, 0, TWO_PI); g.stroke();
		g.fillStyle = 'rgba(60,40,20,.75)'; for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) { g.beginPath(); g.arc(w / 2 + dx * 14, h / 2 + dy * 14, 7, 0, TWO_PI); g.fill(); }
		g.strokeStyle = '#fff3dc'; g.lineWidth = 4; g.beginPath(); g.moveTo(w / 2 - 14, h / 2 - 14); g.lineTo(w / 2 + 14, h / 2 + 14); g.moveTo(w / 2 + 14, h / 2 - 14); g.lineTo(w / 2 - 14, h / 2 + 14); g.stroke();
	}),
	thread: () => estTex('hilo', 64, 64, (g, w, h) => { g.fillStyle = '#e6e6e6'; g.fillRect(0, 0, w, h); for (let y = 0; y < h; y += 3) { g.fillStyle = y % 6 ? 'rgba(255,255,255,.6)' : 'rgba(0,0,0,.18)'; g.fillRect(0, y, w, 1.5); } }, [3, 2]),
	thimble: () => estTex('dedal', 128, 128, (g, w, h) => { g.fillStyle = '#d4d4da'; g.fillRect(0, 0, w, h); for (let y = 10; y < h; y += 14) for (let x = 6 + ((y / 14) % 2) * 7; x < w; x += 14) { g.fillStyle = 'rgba(70,70,84,.55)'; g.beginPath(); g.arc(x, y, 4, 0, TWO_PI); g.fill(); g.fillStyle = 'rgba(255,255,255,.6)'; g.beginPath(); g.arc(x - 1, y - 1.5, 1.6, 0, TWO_PI); g.fill(); } }, [3, 1]),
	speaker: () => estTex('bafle', 128, 256, (g, w, h) => {
		g.fillStyle = '#3a2a5a'; g.fillRect(0, 0, w, h); estDash(g, '#ffcd46', 3, [8, 6], (g) => g.rect(6, 6, w - 12, h - 12));
		for (const [y, rr] of [[h * 0.3, 40], [h * 0.72, 48]]) { g.fillStyle = '#f2e6ff'; g.beginPath(); g.arc(w / 2, y, rr, 0, TWO_PI); g.fill(); g.fillStyle = '#ff4fa3'; g.beginPath(); g.arc(w / 2, y, rr * 0.72, 0, TWO_PI); g.fill(); g.fillStyle = '#2a1d40'; g.beginPath(); g.arc(w / 2, y, rr * 0.3, 0, TWO_PI); g.fill(); }
	}),
	flag: () => estTex('banderaLuna', 128, 64, (g, w, h) => {
		g.fillStyle = '#2e5e8c'; g.fillRect(0, 0, w, h); g.fillStyle = '#ffc23c'; g.beginPath();
		for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + (k * Math.PI) / 5, rr = k % 2 ? 9 : 20; g.lineTo(w / 2 + Math.cos(a) * rr, h / 2 + Math.sin(a) * rr); }
		g.fill(); estDash(g, '#fff3dc', 2, [6, 5], (g) => g.rect(5, 5, w - 10, h - 10));
	}),
	flower: (c) => estTex('flor_' + c, 128, 128, (g, w, h) => {
		g.translate(w / 2, h / 2); g.fillStyle = c; g.strokeStyle = 'rgba(255,255,255,.7)'; g.lineWidth = 3;
		for (let p = 0; p < 6; p++) { g.save(); g.rotate((p / 6) * TWO_PI); g.beginPath(); g.ellipse(0, -32, 17, 30, 0, 0, TWO_PI); g.fill(); g.beginPath(); g.moveTo(0, -10); g.lineTo(0, -56); g.stroke(); g.restore(); }
		g.fillStyle = '#ffcf3a'; g.beginPath(); g.arc(0, 0, 16, 0, TWO_PI); g.fill(); estDash(g, '#b0781a', 2, [4, 4], (g) => g.arc(0, 0, 11, 0, TWO_PI));
	}),
	apron: (key, base, light, dark, seed) => estTex('fuera_' + key, 256, 256, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		estWeave(4, light, dark, seed)(g, w, h);
		g.globalAlpha = 1; const r = lcg(seed + 1); estSpeckle(g, w, h, r, 900, [light, dark], 2);
	}),
	shell: () => estTex('concha', 64, 64, (g, w, h) => { g.fillStyle = '#ffffff'; g.fillRect(0, 0, w, h); g.fillStyle = 'rgba(160,110,90,.35)'; for (let x = 0; x < w; x += 8) g.fillRect(x, 0, 3, h); }, [1, 1]),
};

// ── Montaje 3D ───────────────────────────────────────────────────────────
const estLam = (color, o) => new THREE.MeshLambertMaterial(Object.assign({ color }, o || {}));
const estPhong = (color, o) => new THREE.MeshPhongMaterial(Object.assign({ color, shininess: 40 }, o || {}));
const estFace = (x, z) => Math.atan2(-x, -z); // giro para que el +z local mire al centro del campo
// Monta piezas repetidas con una InstancedMesh por pieza: anchors = [{x, z, y?, ry?, s?, c?}] (dónde va cada copia) y
// parts = [{geo, mat, at: [{x, y, z, rx, ry, rz, s, sx, sy, sz, c}], tint}] (piezas en el espacio local, +z hacia el campo).
function estAssemble(G, name, anchors, parts) {
	const o = new THREE.Object3D(), A = new THREE.Matrix4(), M = new THREE.Matrix4(), col = new THREE.Color(), out = [];
	parts.forEach((p, pi) => {
		const at = p.at || [{}], n = anchors.length * at.length;
		if (!n) return;
		const im = new THREE.InstancedMesh(p.geo, p.mat, n);
		im.name = `PH_${name}_${p.name || pi}`;
		let i = 0;
		for (const a of anchors) {
			o.position.set(a.x, a.y || 0, a.z); o.rotation.set(a.rx || 0, a.ry || 0, 0, 'YXZ'); o.scale.set(a.sx || a.s || 1, a.sy || a.s || 1, a.sz || a.s || 1); o.updateMatrix(); A.copy(o.matrix);
			for (const q of at) {
				o.position.set(q.x || 0, q.y || 0, q.z || 0); o.rotation.set(q.rx || 0, q.ry || 0, q.rz || 0, 'YXZ'); o.scale.set(q.sx || q.s || 1, q.sy || q.s || 1, q.sz || q.s || 1); o.updateMatrix();
				M.multiplyMatrices(A, o.matrix); im.setMatrixAt(i, M);
				if (p.tint) im.setColorAt(i, col.set(q.c || a.c || '#ffffff'));
				i++;
			}
		}
		im.instanceMatrix.needsUpdate = true;
		if (im.instanceColor) im.instanceColor.needsUpdate = true;
		im.frustumCulled = false; // las copias están repartidas por todo el estadio
		G.add(im); out.push(im);
	});
	return out;
}
// Copias simétricas: «Espejo» refleja x; «Giro180» gira 180° alrededor del centro. list = anclas de la mitad x < 0.
function estPair(list, mode) {
	const out = [];
	for (const a of list) {
		out.push(a);
		const b = Object.assign({}, a, { x: -a.x });
		if (mode === 'Giro180') { b.z = -a.z; b.ry = (a.ry || 0) + Math.PI; } else b.ry = -(a.ry || 0);
		out.push(b);
	}
	return out;
}
const estCorners = () => [-1, 1].flatMap((sx) => [-1, 1].map((sz) => { const x = sx * (HL + EST.Corner.dx), z = sz * (HW + EST.Corner.dz); return { x, z, ry: estFace(x, z) }; }));
// Puntos a lo largo del perímetro, por fuera de la pared: bandas (sin el hueco del banquillo) y fondos (fuera de la red).
function estRim(step, endStep) {
	const out = [], S = EST.Strip;
	for (const sz of [-1, 1]) for (let x = S.gap; x <= HL + 4; x += step) for (const sx of [-1, 1]) out.push({ x: sx * x, z: sz * (HW + S.z), ry: estFace(0, sz) });
	for (const sx of [-1, 1]) for (let z = GW + 6; z <= HW + 4; z += endStep) for (const sz of [-1, 1]) out.push({ x: sx * (HL + S.x), z: sz * z, ry: estFace(sx, 0) });
	return out;
}
// Dispersión determinista por fuera de todo (fondos detrás de las gradas, laterales y esquinas), en espejo.
function estScatter(r, n, mode) {
	const half = [];
	for (let i = 0; i < n; i++) {
		const k = r();
		if (k < 0.4) half.push({ x: -(HL + 34 + r() * 50), z: (r() * 2 - 1) * (HW + 30) });
		else if (k < 0.8) half.push({ x: -(r() * (HL + 40)), z: -(HW + 40 + r() * 40) });
		else half.push({ x: -(HL + EST.Corner.dx - 1 + r() * 8), z: (r() < 0.5 ? -1 : 1) * (HW + EST.Corner.dz + 6 + r() * 10) });
	}
	return estPair(half.map((a) => Object.assign(a, { ry: r() * TWO_PI, s: 0.6 + r() * 0.8 })), mode);
}
const EST_DRESS = {
	// (Playa, Nieve y Tejado: 05p_sedes.js)
	// Luna: rocas de fieltro gris y banderas de fieltro en las esquinas.
	// [U-16] Piedras facetadas con color por cara (más claras arriba) y, en una de cada tres, un racimo de cristales azules.
	Luna(G, v) {
		const rocks = estScatter(lcg(211), 26, 'Espejo').map((a) => Object.assign(a, { s: a.s * 3.2 }));
		estAssemble(G, 'Luna_Roca', rocks, [{ name: 'Roca', geo: vfxRockGeo(211, 1, VFX.Rocas.Luna), mat: estLam('#ffffff', { vertexColors: true }), at: [{ y: 0.18 }] }]);
		const cr = VFX.Rocas.Luna.accent;
		estAssemble(G, 'Luna_Cristal', rocks.filter((a, i) => i % 3 === 0), [{ name: 'Cristal', geo: new THREE.OctahedronGeometry(1, 0), mat: estPhong(cr, { emissive: cr, emissiveIntensity: 0.5, flatShading: true, shininess: 120, specular: '#ffffff' }), at: [{ y: 0.85, sx: 0.22, sy: 0.6, sz: 0.22, rz: 0.3 }, { x: 0.3, y: 0.7, sx: 0.18, sy: 0.45, sz: 0.18, rz: -0.5 }, { x: -0.25, y: 0.72, z: 0.2, sx: 0.16, sy: 0.4, sz: 0.16, rx: 0.5 }] }]);
		estAssemble(G, 'Luna_Bandera', estCorners(), [
			{ name: 'Mastil', geo: new THREE.CylinderGeometry(0.22, 0.22, 14, 6), mat: estLam('#e6e8f0'), at: [{ y: 7 }] },
			{ name: 'Tela', geo: new THREE.PlaneGeometry(6, 3.2), mat: estLam('#ffffff', { map: EST_T.flag(), side: THREE.DoubleSide }), at: [{ x: 3.1, y: 12.2, ry: Math.PI / 2 }] },
		]);
	},
	// Volcán: rocas oscuras alrededor, charcas de lava y chimeneas humeantes fuera del campo.
	Volcan(G, v) {
		// [U-16] Basalto facetado (abajo, el reflejo de la lava) con esquirlas de obsidiana brillante en una de cada tres.
		const rocks = estScatter(lcg(221), 24, 'Espejo').map((a) => Object.assign(a, { s: a.s * 3 }));
		estAssemble(G, 'Volcan_Roca', rocks, [{ name: 'Roca', geo: vfxRockGeo(221, 1, Object.assign({}, VFX.Rocas.Volcan, { low: '#a8401a' })), mat: estLam('#ffffff', { vertexColors: true }), at: [{ y: 0.18 }] }]);
		estAssemble(G, 'Volcan_Obsidiana', rocks.filter((a, i) => i % 3 === 1), [{ name: 'Esquirla', geo: new THREE.OctahedronGeometry(1, 0), mat: estPhong('#1c1418', { shininess: 140, specular: '#ff9a60', flatShading: true }), at: [{ x: 0.2, y: 0.8, sx: 0.2, sy: 0.65, sz: 0.2, rz: -0.4 }, { x: -0.3, y: 0.65, z: 0.1, sx: 0.16, sy: 0.5, sz: 0.16, rz: 0.5 }] }]);
		const pools = estCorners().map((a) => Object.assign(a, { s: 1 }));
		const glow = new THREE.MeshBasicMaterial({ color: '#ff8a3c' });
		// [U-16] Charcas con la misma lava viva que el modo «El suelo es lava» (corteza agrietada que late).
		pools.forEach((a, i) => { const m = new THREE.Mesh(vfxGeo.disc(), vfxLavaMat(5.3 + i * 2.1)); m.name = 'PH_Volcan_CharcaLava'; m.rotation.x = -Math.PI / 2; m.position.set(a.x, 0.06, a.z); m.scale.setScalar(4.5); G.add(m); v.deco.push((dt, t) => { m.material.uniforms.uTime.value = t + i * 7; }); });
		estAssemble(G, 'Volcan_Charca', pools, [
			{ name: 'Chimenea', geo: new THREE.ConeGeometry(2.4, 5, 7, 1, true), mat: estPhong('#4a3038', { flatShading: true }), at: [{ x: 6, y: 2.5, z: -3 }] },
			{ name: 'Brasa', geo: new THREE.CircleGeometry(0.9, 8), mat: new THREE.MeshBasicMaterial({ color: '#ffbe50' }), at: [{ x: 6, y: 4.6, z: -3, rx: -Math.PI / 2 }] },
		]);
		v.deco.push((dt, t) => glow.color.setHSL(0.06, 1, 0.55 + 0.06 * Math.sin(t * 2.4)));
	},
	// Discoteca: bafles de fieltro en las esquinas que laten con la música y luces de botón de colores suaves.
	Disco(G, v) {
		const mat = estLam('#ffffff', { map: EST_T.speaker(), emissive: '#2a1040' });
		estAssemble(G, 'Disco_Bafle', estCorners(), [
			{ name: 'Caja', geo: new THREE.BoxGeometry(7, 14, 6), mat, at: [{ y: 7 }] },
			{ name: 'Tapa', geo: new THREE.BoxGeometry(7.6, 0.8, 6.6), mat: estLam('#ffcd46'), at: [{ y: 14.4 }] },
		]);
		estButtonLights(G, v, ['#ff9fcf', '#9fe9ff', '#ffe08a'], 0.3);
		v.deco.push((dt, t) => mat.emissive.setHSL((t * 0.1) % 1, 0.6, 0.06 + 0.05 * Math.max(0, Math.sin(t * 8))));
	},
	// Marino: estrellas de mar y conchas por fuera del campo, sobre la arena.
	Marino(G, v) {
		estApron(G, 'Marino', EST_T.apron('marino', '#a8946c', 'rgba(230,214,170,.4)', 'rgba(80,64,40,.35)', 33), 0.5);
		const star = new THREE.Shape();
		for (let k = 0; k < 10; k++) { const a = (k / 10) * TWO_PI, rr = k % 2 ? 0.45 : 1.2; k ? star.lineTo(Math.cos(a) * rr, Math.sin(a) * rr) : star.moveTo(Math.cos(a) * rr, Math.sin(a) * rr); }
		const sg = new THREE.ExtrudeGeometry(star, { depth: 0.35, bevelEnabled: false }), cols = ['#ff7a8c', '#ffb04a', '#ff5a6e', '#c85aff'];
		estAssemble(G, 'Marino_Estrella', estScatter(lcg(241), 18, 'Espejo').map((a, i) => Object.assign(a, { s: a.s * 2.2, c: cols[i % cols.length] })), [{ name: 'Estrella', geo: sg, mat: estLam('#ffffff'), tint: true, at: [{ y: 0.05, rx: -Math.PI / 2 }] }]);
		estAssemble(G, 'Marino_Concha', estScatter(lcg(242), 18, 'Espejo').map((a, i) => Object.assign(a, { s: a.s * 2, c: ['#fff1e6', '#ffd2c4', '#ffe3b0'][i % 3] })), [{ name: 'Concha', geo: new THREE.SphereGeometry(1, 8, 4, 0, TWO_PI, 0, Math.PI / 2), mat: estLam('#ffffff', { map: EST_T.shell() }), tint: true, at: [{ sy: 0.45 }] }]);
	},
	// Selva: flores de fieltro gigantes y helechos por fuera de las bandas y en las esquinas.
	Selva(G, v) {
		const r = lcg(251), half = [];
		for (let x = EST.Strip.gap; x <= HL + 4; x += 14) for (const sz of [-1, 1]) half.push({ x: -x, z: sz * (HW + 8.6), s: 0.8 + r() * 0.5 });
		for (const sz of [-1, 1]) for (let k = 0; k < 4; k++) half.push({ x: -(HL + EST.Corner.dx + (r() - 0.5) * 10), z: sz * (HW + EST.Corner.dz + r() * 8), s: 1.2 + r() * 0.6 });
		const all = estPair(half.map((a) => Object.assign(a, { ry: estFace(a.x, a.z) })), 'Espejo');
		const cols = ['#ff8fb4', '#ffe066', '#c9a6ff'], byCol = [[], [], []];
		all.forEach((a, i) => byCol[i % 3].push(a));
		estAssemble(G, 'Selva_Tallo', all, [{ name: 'Tallo', geo: new THREE.CylinderGeometry(0.25, 0.32, 7, 5), mat: estLam('#2f8a3a'), at: [{ y: 3.5 }] }, { name: 'Hoja', geo: new THREE.ConeGeometry(0.9, 3, 4), mat: estLam('#3dbf5a'), at: [{ x: 0.9, y: 3, rz: -0.9 }] }]);
		cols.forEach((c, k) => estAssemble(G, 'Selva_Flor', byCol[k], [{ name: c, geo: new THREE.CircleGeometry(2.6, 10), mat: estLam('#ffffff', { map: EST_T.flower(c), transparent: true, alphaTest: 0.5, side: THREE.DoubleSide }), at: [{ y: 7.4, z: 0.3, rx: -0.5 }] }]));
		estAssemble(G, 'Selva_Helecho', estScatter(lcg(252), 20, 'Espejo').map((a) => Object.assign(a, { s: a.s * 1.6 })), [{ name: 'Helecho', geo: new THREE.ConeGeometry(1.6, 6, 5, 1, true), mat: estLam('#2fa04a', { side: THREE.DoubleSide }), at: [{ y: 3, rz: 0.25 }, { y: 3, rz: -0.25, ry: 2 }] }]);
	},
};
// Escala las coordenadas de textura de una geometría (repetición sin clonar la textura).
// La v se ancla arriba (v = 1 en el borde superior), para que el remate de la textura quede siempre en lo alto.
function estUV(geo, u, v) { const a = geo.attributes.uv; for (let i = 0; i < a.count; i++) a.setXY(i, a.getX(i) * u, 1 - (1 - a.getY(i)) * v); a.needsUpdate = true; }
// Suelo exterior (marco de cuatro planos alrededor del campo, nunca debajo de él): más oscuro que el campo, para que el
// campo siga siendo lo más claro de la escena. comp = corrección de la luz del estadio (como el suelo del campo).
function estApron(G, name, map, comp) {
	const A = EST.Apron, big = Math.max(1, KX), X = A.half[0] * big, Z = A.half[1] * big, k = estLightComp(name, comp);
	const mat = estLam('#ffffff', { map });
	if (k) mat.color.setRGB(k[0] / 255, k[1] / 255, k[2] / 255);
	const plane = (w, d, x, z) => { const p = new THREE.Mesh(new THREE.PlaneGeometry(w, d), mat); estUV(p.geometry, w / A.tile, d / A.tile); p.rotation.x = -Math.PI / 2; p.position.set(x, A.y, z); p.name = 'PH_' + name + '_SueloExterior'; G.add(p); };
	for (const sz of [-1, 1]) plane(2 * X, Z - HW, 0, (sz * (Z + HW)) / 2);
	for (const sx of [-1, 1]) plane(X - HL, 2 * HW, (sx * (X + HL)) / 2, 0);
}
// Luces de botón en postes alrededor del campo (por fuera de la pared), con halo que parpadea suave.
function estButtonLights(G, v, cols, haloOp) {
	const rim = estRim(16, 14).map((a, i) => Object.assign(a, { c: cols[i % cols.length] }));
	const halo = new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: haloOp, depthWrite: false, blending: THREE.AdditiveBlending });
	estAssemble(G, 'LuzBoton', rim, [
		{ name: 'Poste', geo: new THREE.CylinderGeometry(0.3, 0.36, 4.6, 5, 1, true), mat: estPhong('#b8913e', { shininess: 60 }), at: [{ y: 2.3 }] },
		{ name: 'Boton', geo: new THREE.CylinderGeometry(1.1, 1.1, 0.5, 10), mat: new THREE.MeshBasicMaterial({ color: '#ffffff', map: EST_T.button('luz', '#fff3c8', '#e0a848') }), tint: true, at: [{ y: 5.2, rx: Math.PI / 2 }] },
		{ name: 'Halo', geo: new THREE.CircleGeometry(2.2, 10), mat: halo, tint: true, at: [{ y: 5.2, z: 0.35 }, { y: 5.2, z: -0.35, ry: Math.PI }] },
	]);
	v.deco.push((dt, t) => { halo.opacity = haloOp * (0.75 + 0.25 * Math.sin(t * 2.2)); });
}
// El campo de la Discoteca (y el evento «Disco») cambia de color cada fotograma (updateArcade, 05c_fx.js) con saturación
// alta: en los tonos azules quedaba más oscuro que la grada. Justo antes de dibujarlo, se sube su luminancia hasta
// EST.FieldLumaMin mezclando con blanco (conserva el tono): baldosas de colores suaves y campo siempre lo más claro.
function estFieldFloor(v) {
	const fm = v.fieldMesh;
	if (!fm || fm.userData.estFloor) return;
	fm.userData.estFloor = true;
	const white = new THREE.Color(1, 1, 1);
	fm.onBeforeRender = () => {
		const c = fm.material.color, l = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
		if (l < EST.FieldLumaMin) c.lerp(white, (EST.FieldLumaMin - l) / (1 - l));
	};
}
// Triángulos de un grupo (las InstancedMesh cuentan una vez por copia).
function estTris(G) {
	let n = 0;
	G.traverse((o) => { if (!o.isMesh) return; const g = o.geometry, t = (g.index ? g.index.count : g.attributes.position.count) / 3; n += t * (o.isInstancedMesh ? o.count : 1); });
	return Math.round(n);
}
// Comprueba que nada de la piel entra en el campo (|x| ≤ HL y |z| ≤ HW): devuelve los nombres que invaden.
function estInvaders(G) {
	const bad = [], box = new THREE.Box3(), M = new THREE.Matrix4();
	G.updateMatrixWorld(true);
	const hit = (b) => b.max.x > -HL && b.min.x < HL && b.max.z > -HW && b.min.z < HW;
	const inside = (o) => { for (let p = o; p && p !== G.parent; p = p.parent) if (p.userData && p.userData.dentro) return true; return false; };
	G.traverse((o) => {
		if (!o.isMesh || inside(o)) return; // [U-17] las piezas firma y los nodos animados van en las coordenadas del mapa
		if (!o.geometry.boundingBox) o.geometry.computeBoundingBox();
		if (o.isInstancedMesh) { for (let i = 0; i < o.count; i++) { o.getMatrixAt(i, M); M.premultiply(o.matrixWorld); if (hit(box.copy(o.geometry.boundingBox).applyMatrix4(M))) { bad.push(o.name + '#' + i); break; } } }
		else if (hit(box.copy(o.geometry.boundingBox).applyMatrix4(o.matrixWorld))) bad.push(o.name);
	});
	return bad;
}

Object.assign(View.prototype, {
	// Suelo propio de cada estadio, pintado sobre el canvas del campo antes de las líneas (buildField). PPS = px por stud.
	floorPainter(name, g, w, h, PPS) {
		const P = EST_FLOOR[name], paint = EST_PAINT[name];
		if (!P || !paint) return;
		const S = (v) => v * PPS;
		g.save();
		paint(g, w, h, S, lcg(P.seed), P, name);
		g.restore();
		const k = estLightComp(name, P.comp);
		if (k) { g.save(); g.globalCompositeOperation = 'multiply'; g.fillStyle = `rgb(${k[0]},${k[1]},${k[2]})`; g.fillRect(0, 0, w, h); g.restore(); }
		estLineHalo(g, w, h, S, P.halo);
	},
	// Decoración 3D de la piel: todo dentro de un grupo, fuera del campo y sin colisiones (la simulación no la ve).
	dressStadium(name, skin) {
		const G = new THREE.Group();
		G.name = 'PH_PielEstadio_' + name;
		this.scene.add(G);
		this.estGroup = G;
		const dress = EST_DRESS[name];
		const extra = (dress && dress(G, this, skin)) || null; // [U-17] las sedes devuelven sus módulos y sus nodos animados
		let meshes = 0;
		G.traverse((o) => { if (o.isMesh) { meshes++; o.castShadow = !!o.userData.sombra; o.receiveShadow = false; } });
		estFieldFloor(this);
		if (this.sedeMontar) this.sedeMontar(name, extra); // [U-17] tesela del tapiz y ambiente de la sede (05p_sedes.js)
		const tris = estTris(G), invaders = estInvaders(G), capas = {};
		for (const g of G.children) if (g.isGroup && g.name.startsWith('PH_Capa_')) capas[g.name.slice(8)] = estTris(g);
		this.estStats = { name, tris, meshes, invaders, capas, modulos: extra ? extra.modulos : null, nativasOcultas: extra ? extra.nativasOcultas : 0 };
		if (tris > EST.TriBudget || invaders.length) console.warn('[P24 · C2] piel fuera de las reglas', this.estStats);
	},
});
