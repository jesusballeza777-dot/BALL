// ═══════════════════════════════════════════════════════════════════════════
// [P24 · C2] Pieles de estadio (Vol. III §3.23; prompt 24 §5.3 y §6.14). Láminas: REF-17 Playa, REF-18 Nieve, REF-19 Tejado.
// Las láminas son solo referencia para mejorar los estadios que ya existen (petición del propietario, 30-11-2026):
// cada estadio tiene su propio suelo (césped, arena, lona, hielo…) y su decoración, siempre FUERA del campo
// (|x| > HL o |z| > HW), sin colisiones y sin mover ninguna coordenada de juego.
//  · floorPainter(name, g, w, h, PPS): pinta el suelo propio sobre el canvas del campo, antes de las líneas (buildField).
//  · dressStadium(name, skin): añade la decoración 3D (un grupo PH_PielEstadio_<nombre>) y mide la piel.
// Presupuesto (§6.14): ≤ 45.000 triángulos por piel, texturas canvas de ≤ 1.024 px, lo repetido con InstancedMesh.
// El campo sigue siendo la zona más clara de la escena y las líneas se leen: cada suelo es claro y lleva un halo
// suave bajo las líneas. Medidas en docs/personajes/informes/C2_estadios.md.
// ═══════════════════════════════════════════════════════════════════════════
const EST = {
	TexMax: 1024, // lado máximo de una textura canvas de la piel (px)
	TriBudget: 45000, // triángulos máximos de una piel
	TileMax: 256, // lado máximo de un azulejo de trama del suelo (px)
	Stand: { depth: 5, seatInset: 0.6, sideExtra: 30, endExtra: 6 }, // mismo trazado que buildCrowd (05i_u09fx.js)
	Corner: { dx: 21, dz: 17 }, // esquina exterior: más allá de las gradas laterales (HL + 15) y de las de fondo (HW + 3)
	Strip: { z: 8.6, x: 11, gap: 24 }, // franja entre la pared (HW + 6) y las gradas (HW + 11,5); hueco del banquillo
	Pocket: { x: 23, z: 7.6, s: 1.3 }, // hueco de la esquina entre las gradas de fondo (z ≤ HW + 3) y las laterales (x ≤ HL + 15): cañones de fuelle
	Wave: { z: 6.6, len: 18, seg: 2.25, far: [5.6, 2.2], near: [4.4, 1.6] }, // ola de fieltro: distancia, longitud de onda, tramo y alto (base, amplitud)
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
		Ribete: { Playa: ['coral', 'crudo'], Nieve: ['denim', 'borrega'], Tejado: ['cobre', 'ambar'] }, // SKINS.trim: punta de los estandartes y vivos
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
		Cresta: { ancho: 3, base: 0.6, onda: 0.4, tramo: 2, hundida: 0.25 }, // Playa: cordón de la ola sobre la pared (ancho, alto medio, amplitud, tramo de malla, encaje en el lomo)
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
	Playa: { base: '#f2dcab', halo: 'rgba(120,82,40,.22)', seed: 17 },
	Nieve: { base: '#efe5ca', halo: 'rgba(80,96,130,.2)', seed: 18, ice: ['#d6ecf9', '#a8d3f0'] },
	Tejado: { base: '#e9dabb', halo: 'rgba(90,64,36,.24)', seed: 19 },
	Luna: { base: '#d6d8de', halo: 'rgba(50,54,70,.24)', seed: 21 },
	Volcan: { base: '#cdb9ab', halo: 'rgba(60,34,30,.3)', seed: 22 },
	Disco: { comp: 0, tiles: ['#fbd9e8', '#d2f1fb', '#fff1bd', '#dcf6d8', '#e9e0fc'], halo: 'rgba(70,40,90,.26)', seed: 23, tile: 16 },
	Marino: { comp: 0.35, base: '#f0e3c0', halo: 'rgba(90,70,40,.24)', seed: 24 },
	Selva: { bands: ['#93d77d', '#87cd71'], halo: 'rgba(20,70,20,.3)', seed: 25, flowers: ['#ff8fb4', '#ffe066', '#ffffff', '#c9a6ff', '#ff9e5e'] },
};
const EST_PAINT = {
	// REF-17: arena de arpillera con trama visible y dunas suaves.
	Playa(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		const dunes = Array.from({ length: 16 }, () => ({ x: r() * w / 2, y: r() * h, rad: S(8 + r() * 20), a: (r() - 0.5) * 0.8, light: r() < 0.55 }));
		estMirror(g, w, h, 'Espejo', dunes, (g, d) => {
			g.save(); g.translate(d.x, d.y); g.rotate(d.a); g.scale(1, 0.42);
			const c = d.light ? '255,247,226' : '178,134,76', gr = g.createRadialGradient(0, 0, 0, 0, 0, d.rad);
			gr.addColorStop(0, `rgba(${c},${d.light ? 0.3 : 0.15})`); gr.addColorStop(1, `rgba(${c},0)`);
			g.fillStyle = gr; g.beginPath(); g.arc(0, 0, d.rad, 0, TWO_PI); g.fill(); g.restore();
		});
		const sp = Math.max(3, Math.round(S(0.32)));
		estPattern(g, estTile('arpillera', sp * 48, estWeave(sp, 'rgba(255,248,230,1)', 'rgba(150,108,58,1)', 5)), 0.2, w, h);
		estSpeckle(g, w, h, r, 2600, ['rgba(255,250,236,.5)', 'rgba(150,110,60,.32)'], Math.max(2, S(0.16)));
	},
	// REF-18: fieltro crema y, en el centro, la base de raso azul de la pista (buildField la tiñe encima; el brillo y
	// el borde de borreguillo se cosen después, en estIcePost).
	Nieve(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		const blobs = Array.from({ length: 14 }, () => ({ x: r() * w / 2, y: r() * h, rad: S(10 + r() * 18), light: r() < 0.6 }));
		estMirror(g, w, h, 'Espejo', blobs, (g, b) => {
			const c = b.light ? '255,252,242' : '196,182,150', gr = g.createRadialGradient(b.x, b.y, 0, b.x, b.y, b.rad);
			gr.addColorStop(0, `rgba(${c},${b.light ? 0.35 : 0.14})`); gr.addColorStop(1, `rgba(${c},0)`); g.fillStyle = gr; g.fillRect(b.x - b.rad, b.y - b.rad, b.rad * 2, b.rad * 2);
		});
		estPattern(g, estTile('fieltroCrema', 128, estFelt('rgba(255,255,250,1)', 'rgba(170,150,110,1)', 900, 6)), 0.55, w, h);
		const cx = w / 2, cy = h / 2, R = S(estIceRadius());
		if (R > 0) { const gr = g.createRadialGradient(cx - R * 0.3, cy - R * 0.3, 0, cx, cy, R); gr.addColorStop(0, P.ice[0]); gr.addColorStop(1, P.ice[1]); g.fillStyle = gr; g.beginPath(); g.arc(cx, cy, R, 0, TWO_PI); g.fill(); }
	},
	// REF-19: lona clara con costuras, pequeños remiendos (simétricos por un giro de 180°) y ojales de latón.
	Tejado(g, w, h, S, r, P, name) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		const sp = Math.max(2, Math.round(S(0.2)));
		estPattern(g, estTile('lona', sp * 64, estWeave(sp, 'rgba(255,250,236,1)', 'rgba(140,110,70,1)', 7)), 0.2, w, h);
		const folds = Array.from({ length: 10 }, () => ({ x: r() * w / 2, y: r() * h, l: S(10 + r() * 16), a: (r() - 0.5) * 1.2 }));
		estMirror(g, w, h, estSym(name), folds, (g, f) => {
			g.save(); g.translate(f.x, f.y); g.rotate(f.a); g.lineCap = 'round';
			g.strokeStyle = 'rgba(150,118,76,.13)'; g.lineWidth = S(0.9); g.beginPath(); g.moveTo(-f.l / 2, 0); g.quadraticCurveTo(0, S(1.2), f.l / 2, 0); g.stroke();
			g.strokeStyle = 'rgba(255,250,236,.2)'; g.lineWidth = S(0.5); g.beginPath(); g.moveTo(-f.l / 2, -S(0.5)); g.quadraticCurveTo(0, S(0.7), f.l / 2, -S(0.5)); g.stroke(); g.restore();
		});
		for (const k of [-1, 1]) for (const d of [40, 80]) { // costuras a lo ancho, simétricas
			const x = w / 2 + k * S(d);
			g.fillStyle = 'rgba(140,110,70,.16)'; g.fillRect(x - S(0.35), 0, S(0.7), h);
			for (const o of [-0.75, 0.75]) estDash(g, 'rgba(120,90,55,.5)', S(0.18), [S(0.7), S(0.55)], (g) => { g.moveTo(x + S(o), 0); g.lineTo(x + S(o), h); });
		}
		const tones = ['#dcc69e', '#d3bb90', '#f1e5ca', '#c9cfcf', '#e2cfa8'];
		const patches = Array.from({ length: 5 }, (_, i) => ({ x: S(14) + r() * (w / 2 - S(28)), y: S(8) + r() * (h - S(16)), pw: S(4 + r() * 5), ph: S(3.5 + r() * 4), a: (r() - 0.5) * 0.4, c: tones[i % tones.length] }));
		estMirror(g, w, h, estSym(name), patches, (g, p) => {
			g.save(); g.translate(p.x, p.y); g.rotate(p.a);
			g.fillStyle = 'rgba(90,64,36,.15)'; g.fillRect(-p.pw / 2 + S(0.15), -p.ph / 2 + S(0.2), p.pw, p.ph);
			g.fillStyle = p.c; g.fillRect(-p.pw / 2, -p.ph / 2, p.pw, p.ph);
			estDash(g, 'rgba(110,80,48,.75)', S(0.16), [S(0.55), S(0.4)], (g) => g.rect(-p.pw / 2 + S(0.4), -p.ph / 2 + S(0.4), p.pw - S(0.8), p.ph - S(0.8)));
			g.restore();
		});
		const ring = (x, y) => { g.fillStyle = '#b48a3c'; g.beginPath(); g.arc(x, y, S(0.5), 0, TWO_PI); g.fill(); g.fillStyle = 'rgba(70,50,30,.75)'; g.beginPath(); g.arc(x, y, S(0.24), 0, TWO_PI); g.fill(); };
		for (let x = S(4); x < w - S(2); x += S(8)) { ring(x, S(1.6)); ring(w - x, h - S(1.6)); }
		for (let y = S(4); y < h - S(2); y += S(8)) { ring(S(1.6), y); ring(w - S(1.6), h - y); }
		estSpeckle(g, w, h, r, 1800, ['rgba(255,250,236,.4)', 'rgba(140,110,70,.25)'], Math.max(2, S(0.14)));
	},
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
	stripes: (c) => estTex('rayas_' + c, 64, 64, (g, w, h) => { for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? '#f8f1e4' : c; g.fillRect((i * w) / 8, 0, w / 8, h); } estPattern(g, estTile('tramaHamaca', 8, estWeave(2, 'rgba(255,255,255,1)', 'rgba(0,0,0,1)', 3)), 0.12, w, h); }),
	patchwork: () => estTex('retales', 512, 256, (g, w, h) => {
		const pw = w / 8, styles = ['#c8323a', '#2e5e8c', '#fff3dc', '#ffc23c', '#c8323a', '#1f3f75', '#f6efe2', '#3f78b8'];
		for (let i = 0; i < 8; i++) {
			const x = i * pw; g.fillStyle = styles[i]; g.fillRect(x, 0, pw, h);
			g.save(); g.beginPath(); g.rect(x, 0, pw, h); g.clip();
			if (i === 0 || i === 5) { g.fillStyle = '#fff3dc'; for (let y = 8; y < h; y += 22) for (let xx = x + 8 + ((y / 22) % 2) * 10; xx < x + pw; xx += 20) { g.beginPath(); g.arc(xx, y, 4, 0, TWO_PI); g.fill(); } }
			if (i === 4) { g.fillStyle = 'rgba(255,243,220,.6)'; for (let k = 0; k < pw; k += 16) { g.fillRect(x + k, 0, 8, h); } for (let y = 0; y < h; y += 16) g.fillRect(x, y, pw, 8); }
			if (i === 1 || i === 7) { g.strokeStyle = 'rgba(255,255,255,.18)'; g.lineWidth = 2; for (let k = -h; k < pw; k += 6) { g.beginPath(); g.moveTo(x + k, h); g.lineTo(x + k + h, 0); g.stroke(); } }
			if (i === 3) { g.strokeStyle = 'rgba(200,50,58,.6)'; g.lineWidth = 5; for (let k = 6; k < pw; k += 18) { g.beginPath(); g.moveTo(x + k, 0); g.lineTo(x + k, h); g.stroke(); } }
			g.restore();
			estDash(g, '#fff8ea', 3, [8, 6], (g) => { g.moveTo(x + 3, 0); g.lineTo(x + 3, h); });
		}
		estDash(g, '#fff8ea', 3, [8, 6], (g) => { g.moveTo(0, h - 10); g.lineTo(w, h - 10); });
	}),
	rope: () => estTex('cuerdaTorre', 256, 256, (g, w, h) => {
		g.fillStyle = '#d9bf8c'; g.fillRect(0, 0, w, h);
		const rh = 14;
		for (let y = 0; y < h; y += rh) {
			const band = y < h * 0.16 || (y > h * 0.62 && y < h * 0.78);
			g.fillStyle = band ? '#c8323a' : '#d9bf8c'; g.fillRect(0, y, w, rh);
			g.strokeStyle = band ? 'rgba(255,240,230,.45)' : 'rgba(120,86,40,.55)'; g.lineWidth = 2;
			for (let x = -rh; x < w; x += 7) { g.beginPath(); g.moveTo(x, y + rh); g.lineTo(x + rh, y); g.stroke(); }
			g.fillStyle = 'rgba(80,50,20,.35)'; g.fillRect(0, y + rh - 2, w, 2);
		}
	}, [2, 1]),
	buoy: () => estTex('flotador', 256, 64, (g, w, h) => {
		for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? '#f6efe2' : '#d8343c'; g.fillRect((i * w) / 8, 0, w / 8, h); }
		for (const y of [6, h - 6]) estDash(g, 'rgba(255,255,255,.8)', 2, [6, 5], (g) => { g.moveTo(0, y); g.lineTo(w, y); });
	}),
	wave: (light, mid, dark) => estTex('ola_' + light, 128, 128, (g, w, h) => {
		g.fillStyle = dark; g.fillRect(0, 0, w, h); g.fillStyle = mid; g.fillRect(0, 0, w, h * 0.62); g.fillStyle = light; g.fillRect(0, 0, w, h * 0.24);
		for (const y of [h * 0.24, h * 0.62]) estDash(g, '#fff3dc', 3, [9, 7], (g) => { g.moveTo(0, y + 5); g.lineTo(w, y + 5); });
		estPattern(g, estTile('fieltroOla', 64, estFelt('rgba(255,255,255,1)', 'rgba(0,60,70,1)', 300, 12)), 0.25, w, h);
	}, [1, 1]),
	quilt: () => estTex('edredon', 512, 512, (g, w, h) => {
		const n = 4, s = w / n, cols = ['#6f8fc4', '#f4f2ec', '#a9c0e2', '#dfe7f3', '#4f6fa6', '#f8f6f0'];
		for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
			const x = i * s, y = j * s, c = cols[(i * 3 + j * 2) % cols.length], dark = c === '#6f8fc4' || c === '#4f6fa6';
			g.fillStyle = c; g.fillRect(x, y, s, s);
			if ((i + j) % 3 === 1) { g.strokeStyle = 'rgba(80,110,170,.35)'; g.lineWidth = 6; for (let k = 10; k < s; k += 26) { g.beginPath(); g.moveTo(x + k, y); g.lineTo(x + k, y + s); g.moveTo(x, y + k); g.lineTo(x + s, y + k); g.stroke(); } }
			const gr = g.createRadialGradient(x + s / 2, y + s / 2, 0, x + s / 2, y + s / 2, s * 0.72); gr.addColorStop(0, 'rgba(255,255,255,.22)'); gr.addColorStop(1, 'rgba(40,60,100,.28)'); g.fillStyle = gr; g.fillRect(x, y, s, s);
			if ((i + 2 * j) % 2 === 0) { // copo bordado
				g.save(); g.translate(x + s / 2, y + s / 2); g.strokeStyle = dark ? '#f4f6fb' : '#5a7db8'; g.lineWidth = 4; g.lineCap = 'round';
				for (let k = 0; k < 6; k++) { g.rotate(Math.PI / 3); g.beginPath(); g.moveTo(0, 0); g.lineTo(0, -s * 0.32); g.moveTo(0, -s * 0.18); g.lineTo(-s * 0.07, -s * 0.25); g.moveTo(0, -s * 0.18); g.lineTo(s * 0.07, -s * 0.25); g.stroke(); }
				g.restore();
			}
			estDash(g, dark ? 'rgba(240,244,252,.8)' : 'rgba(90,120,170,.7)', 3, [7, 6], (g) => g.rect(x + 9, y + 9, s - 18, s - 18));
		}
	}, [1, 1]),
	fleece: () => estTex('borreguillo', 128, 128, (g, w, h) => {
		g.fillStyle = '#f7f1e2'; g.fillRect(0, 0, w, h); const r = lcg(13);
		for (let i = 0; i < 260; i++) { const x = r() * w, y = r() * h, rr = 2 + r() * 4; g.strokeStyle = r() < 0.5 ? 'rgba(255,255,255,.95)' : 'rgba(190,178,150,.55)'; g.lineWidth = 1.6; g.beginPath(); g.arc(x, y, rr, r() * TWO_PI, r() * TWO_PI + 4); g.stroke(); }
	}, [1, 1]),
	planks: (key, base, line) => estTex('tablas_' + key, 256, 64, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h); const r = lcg(14);
		for (let y = 0; y < h; y += 16) { g.fillStyle = 'rgba(0,0,0,.2)'; g.fillRect(0, y, w, 2); for (let x = r() * 80; x < w; x += 90 + r() * 60) g.fillRect(x, y, 2, 16); g.strokeStyle = line; g.globalAlpha = 0.4; g.lineWidth = 1; g.beginPath(); g.moveTo(0, y + 6 + r() * 6); g.bezierCurveTo(w / 3, y + 4 + r() * 8, (2 * w) / 3, y + 4 + r() * 8, w, y + 8); g.stroke(); g.globalAlpha = 1; }
	}, [1, 1]),
	burlapRail: () => estTex('arpilleraGrada', 256, 128, (g, w, h) => {
		g.fillStyle = '#d2ae74'; g.fillRect(0, 0, w, h);
		estPattern(g, estTile('arpilleraGrada', 32, estWeave(4, 'rgba(255,240,210,1)', 'rgba(120,84,40,1)', 15)), 0.55, w, h);
		g.fillStyle = '#a5784a'; g.fillRect(0, 0, w, 18); g.fillStyle = 'rgba(255,240,210,.3)'; g.fillRect(0, 3, w, 3);
		estDash(g, '#fff3dc', 2, [7, 6], (g) => { g.moveTo(0, 26); g.lineTo(w, 26); });
	}, [1, 1]),
	trunks: () => estTex('baules', 512, 128, (g, w, h) => {
		const r = lcg(16), cols = ['#7b2e2e', '#a3763d', '#5a3a2a', '#3e4a6b', '#8c5a3c', '#6b2f4a'];
		g.fillStyle = '#3a2a24'; g.fillRect(0, 0, w, h);
		for (let x = 0, i = 0; x < w; i++) {
			const bw = Math.min(w - x, 60 + Math.floor(r() * 50)), top = 10 + r() * 22;
			g.fillStyle = cols[i % cols.length]; g.fillRect(x + 2, top, bw - 4, h - top);
			g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(x + 2, top, bw - 4, 12);
			g.fillStyle = '#d8b04a'; g.fillRect(x + bw / 2 - 6, top + 8, 12, 14); g.fillRect(x + 2, top, 7, 7); g.fillRect(x + bw - 9, top, 7, 7);
			g.fillStyle = 'rgba(255,255,255,.08)'; g.fillRect(x + 10, top + 16, 5, h - top - 20); g.fillRect(x + bw - 15, top + 16, 5, h - top - 20);
			x += bw;
		}
	}, [1, 1]),
	button: (key, base, rim) => estTex('boton_' + key, 128, 128, (g, w, h) => {
		g.fillStyle = rim; g.fillRect(0, 0, w, h); g.fillStyle = base; g.beginPath(); g.arc(w / 2, h / 2, w * 0.42, 0, TWO_PI); g.fill();
		g.strokeStyle = 'rgba(0,0,0,.25)'; g.lineWidth = 6; g.beginPath(); g.arc(w / 2, h / 2, w * 0.34, 0, TWO_PI); g.stroke();
		g.fillStyle = 'rgba(60,40,20,.75)'; for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) { g.beginPath(); g.arc(w / 2 + dx * 14, h / 2 + dy * 14, 7, 0, TWO_PI); g.fill(); }
		g.strokeStyle = '#fff3dc'; g.lineWidth = 4; g.beginPath(); g.moveTo(w / 2 - 14, h / 2 - 14); g.lineTo(w / 2 + 14, h / 2 + 14); g.moveTo(w / 2 + 14, h / 2 - 14); g.lineTo(w / 2 - 14, h / 2 + 14); g.stroke();
	}),
	thread: () => estTex('hilo', 64, 64, (g, w, h) => { g.fillStyle = '#e6e6e6'; g.fillRect(0, 0, w, h); for (let y = 0; y < h; y += 3) { g.fillStyle = y % 6 ? 'rgba(255,255,255,.6)' : 'rgba(0,0,0,.18)'; g.fillRect(0, y, w, 1.5); } }, [3, 2]),
	thimble: () => estTex('dedal', 128, 128, (g, w, h) => { g.fillStyle = '#d4d4da'; g.fillRect(0, 0, w, h); for (let y = 10; y < h; y += 14) for (let x = 6 + ((y / 14) % 2) * 7; x < w; x += 14) { g.fillStyle = 'rgba(70,70,84,.55)'; g.beginPath(); g.arc(x, y, 4, 0, TWO_PI); g.fill(); g.fillStyle = 'rgba(255,255,255,.6)'; g.beginPath(); g.arc(x - 1, y - 1.5, 1.6, 0, TWO_PI); g.fill(); } }, [3, 1]),
	grille: () => estTex('rejilla', 64, 64, (g, w, h) => { g.fillStyle = '#4a3a2a'; g.fillRect(0, 0, w, h); g.strokeStyle = '#c9a04a'; g.lineWidth = 2; for (let k = 0; k < w; k += 6) { g.beginPath(); g.moveTo(k, 0); g.lineTo(k, h); g.moveTo(0, k); g.lineTo(w, k); g.stroke(); } g.lineWidth = 6; g.beginPath(); g.arc(w / 2, h / 2, w / 2 - 3, 0, TWO_PI); g.stroke(); }),
	lattice: () => estTex('celosia', 64, 128, (g, w, h) => { g.strokeStyle = '#c08a4a'; g.lineWidth = 5; g.beginPath(); g.moveTo(2, 0); g.lineTo(2, h); g.moveTo(w - 2, 0); g.lineTo(w - 2, h); for (let y = 0; y < h; y += 32) { g.moveTo(0, y); g.lineTo(w, y + 32); g.moveTo(w, y); g.lineTo(0, y + 32); g.moveTo(0, y); g.lineTo(w, y); } g.stroke(); }, [2, 6]),
	city: (key, body, edge, seed) => estTex('ciudad_' + key, 1024, 256, (g, w, h) => {
		const r = lcg(seed);
		for (let x = -10; x < w;) {
			const bw = 40 + r() * 70, bh = h * (0.3 + r() * 0.55), y0 = h - bh;
			g.fillStyle = body; g.fillRect(x, y0, bw, bh);
			const roof = r();
			g.beginPath();
			if (roof < 0.3) { g.moveTo(x - 3, y0); g.lineTo(x + bw / 2, y0 - bw * 0.45); g.lineTo(x + bw + 3, y0); }
			else if (roof < 0.45) { g.arc(x + bw / 2, y0, bw * 0.32, Math.PI, 0); }
			else if (roof < 0.6) { g.rect(x + bw * 0.3, y0 - bh * 0.25, bw * 0.4, bh * 0.25); g.moveTo(x + bw * 0.3, y0 - bh * 0.25); g.lineTo(x + bw / 2, y0 - bh * 0.25 - 26); g.lineTo(x + bw * 0.7, y0 - bh * 0.25); }
			else { g.rect(x + bw * 0.62, y0 - 14, 8, 14); }
			g.fill();
			g.strokeStyle = edge; g.lineWidth = 2; g.strokeRect(x + 1, y0 + 1, bw - 2, bh); // canto del cartón
			for (let wy = y0 + 10; wy < h - 14; wy += 18) for (let wx = x + 7; wx < x + bw - 12; wx += 15) if (r() < 0.55) { g.fillStyle = r() < 0.8 ? '#ffd27a' : '#ffefb8'; g.fillRect(wx, wy, 7, 9); }
			x += bw + 2 + r() * 8;
		}
	}),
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
// Ola de fieltro: cinta ondulada (la textura sigue la cresta porque v crece con la altura local).
function estWaveGeo(x0, x1, z, base, amp, len, ph) {
	const n = Math.max(2, Math.ceil((x1 - x0) / EST.Wave.seg)), rows = 1, pos = [], uv = [], idx = [];
	for (let i = 0; i <= n; i++) {
		const x = x0 + ((x1 - x0) * i) / n, top = base + amp * Math.sin((x / len) * TWO_PI + ph);
		for (let j = 0; j <= rows; j++) { const v = j / rows; pos.push(x, top * v, z + Math.sin((x / len) * Math.PI + ph) * 0.4); uv.push((x - x0) / len, v); }
	}
	for (let i = 0; i < n; i++) for (let j = 0; j < rows; j++) { const a = i * (rows + 1) + j, b = a + rows + 1; idx.push(a, b, a + 1, b, b + 1, a + 1); }
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
	return g;
}
// Hamaca: respaldo de tela inclinado (dos triángulos; el asiento queda bajo el aficionado), mirando a +z.
// sitting = true añade el asiento (hamacas sueltas en la arena).
function estChairGeo(sitting) {
	const w = 1.05, P = sitting ? [[1.0, 0.55], [-0.4, 0.2], [-1.3, 2.6]] : [[-0.4, 0.2], [-1.3, 2.6]], vs = sitting ? [0, 0.35, 1] : [0, 1], pos = [], uv = [], idx = [];
	P.forEach(([z, y], k) => { pos.push(-w, y, z, w, y, z); uv.push(0, vs[k], 1, vs[k]); });
	for (let k = 0; k < P.length - 1; k++) { const a = k * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
	return g;
}
// Fuelle cuadrado en acordeón (cilindro de 4 lados con los anillos alternos metidos hacia dentro).
function estBellowsGeo(r, len, folds) {
	const g = new THREE.CylinderGeometry(r, r, len, 4, folds * 2, true, Math.PI / 4), p = g.attributes.position;
	for (let i = 0; i < p.count; i++) { const k = Math.round(((p.getY(i) + len / 2) / len) * folds * 2); if (k % 2) { p.setX(i, p.getX(i) * 0.8); p.setZ(i, p.getZ(i) * 0.8); } }
	g.computeVertexNormals();
	return g;
}

const EST_DRESS = {
	// REF-17: torres de socorrista de cuerda con flotador, sombrillas de retales, hamacas de rayas, ola de fieltro turquesa
	// a lo largo de las bandas y valla de cuerda con postes.
	Playa(G, v) {
		estApron(G, 'Playa', EST_T.apron('playa', '#d6b07a', 'rgba(250,232,196,.45)', 'rgba(140,100,52,.35)', 31));
		const wood = estLam('#c99a5e'), rope = estLam('#d9c08f'), patch = estLam('#ffffff', { map: EST_T.patchwork(), side: THREE.DoubleSide });
		estAssemble(G, 'Playa_Torre', estCorners(), [
			{ name: 'Base', geo: new THREE.CylinderGeometry(4.4, 4.8, 1.2, 14), mat: wood, at: [{ y: 0.6 }] },
			{ name: 'Cuerpo', geo: new THREE.CylinderGeometry(3.3, 3.5, 9, 14, 1, true), mat: estLam('#ffffff', { map: EST_T.rope() }), at: [{ y: 5.7 }] },
			{ name: 'Puesto', geo: new THREE.CylinderGeometry(4.4, 4.4, 0.8, 14), mat: wood, at: [{ y: 10.6 }] },
			{ name: 'Baranda', geo: new THREE.TorusGeometry(3.9, 0.2, 3, 14), mat: rope, at: [{ y: 12.6, rx: Math.PI / 2 }] },
			{ name: 'Postes', geo: new THREE.CylinderGeometry(0.28, 0.28, 5.2, 4, 1, true), mat: wood, at: [0, 1, 2, 3].map((k) => ({ x: Math.cos(k * Math.PI / 2 + Math.PI / 4) * 3.9, y: 13.5, z: Math.sin(k * Math.PI / 2 + Math.PI / 4) * 3.9 })) },
			{ name: 'Sombrilla', geo: new THREE.ConeGeometry(6, 2.8, 8, 1, true), mat: patch, at: [{ y: 17.4 }] },
			{ name: 'Remate', geo: new THREE.SphereGeometry(0.6, 6, 4), mat: estLam('#c8323a'), at: [{ y: 19 }] },
			{ name: 'Flotador', geo: new THREE.TorusGeometry(1.9, 0.65, 6, 12), mat: estLam('#ffffff', { map: EST_T.buoy() }), at: [{ y: 6.4, z: 3.9 }] },
		]);
		// Ola de fieltro turquesa por fuera de las bandas: alta al fondo (asoma sobre la pared) y baja en la banda de la cámara.
		const W = EST.Wave, wmat = (l, m, d) => estLam('#ffffff', { map: EST_T.wave(l, m, d), side: THREE.DoubleSide });
		const back = wmat('#b4f0e8', '#5fd3c9', '#2fb2b0'), front = wmat('#8fe3dc', '#3cc0be', '#1d9aa2');
		for (const sz of [-1, 1]) {
			const [base, amp] = sz < 0 ? W.far : W.near, z = sz * (HW + W.z);
			const spans = sz > 0 ? [[-(HL + 6), -EST.Strip.gap], [EST.Strip.gap, HL + 6]] : [[-(HL + 6), HL + 6]];
			for (const [x0, x1] of spans) {
				const a = new THREE.Mesh(estWaveGeo(x0, x1, z + sz * 0.9, base + 1.2, amp, W.len, 0), back), b = new THREE.Mesh(estWaveGeo(x0, x1, z, base, amp, W.len, Math.PI / 2), front);
				a.name = 'PH_Playa_Ola'; b.name = 'PH_Playa_Ola'; G.add(a); G.add(b);
				v.deco.push((dt, t) => { a.position.y = Math.sin(t * 1.3) * 0.25; b.position.y = Math.sin(t * 1.3 + 1) * 0.25; });
			}
		}
		// Gradas de hamacas: una hamaca de rayas detrás de cada aficionado, más unas sueltas junto a las sombrillas.
		const seats = ((v.crowd && v.crowd.seats) || []).filter((s) => !s.end), chair = estChairGeo(false), seat = estChairGeo(true), r = lcg(171);
		const loose = estPair(Array.from({ length: 8 }, (_, i) => ({ x: -(HL + 36 + (i % 4) * 4.5), y: 0, z: -HW + 8 + Math.floor(i / 4) * 30 + (i % 4) * 1.5, ry: Math.PI / 2, s: 1.4 })), 'Espejo');
		const onStand = seats.map((s) => ({ x: s.x, y: s.y, z: s.z - s.face * 0.9, ry: s.face > 0 ? 0 : Math.PI })); // gradas laterales (las de fondo se ven de canto)
		const pick = (list) => { const g = [[], [], []]; list.forEach((a, i) => g[(i + (r() < 0.25 ? 1 : 0)) % 3].push(a)); return g; }, gs = pick(onStand), gl = pick(loose);
		['#c8323a', '#2e5e8c', '#ffc23c'].forEach((c, k) => { const mat = estLam('#ffffff', { map: EST_T.stripes(c), side: THREE.DoubleSide }); estAssemble(G, 'Playa_Hamaca', gs[k], [{ name: c, geo: chair, mat }]); estAssemble(G, 'Playa_HamacaSuelta', gl[k], [{ name: c, geo: seat, mat }]); });
		estStands(G, v, estLam('#ffffff', { map: EST_T.burlapRail() }), estLam('#ffffff', { map: EST_T.planks('playa', '#b98a55', '#6a4020') }), [12, 3.2], [16, 4]);
		// Sombrillas de retales: detrás de la grada del fondo (asoman por encima), en los fondos y junto a las torres.
		const um = [];
		for (let x = 12; x <= HL; x += 26) um.push({ x: -x, z: -(HW + 42 + (x % 3) * 2), h: 18 });
		for (let z = -HW + 4; z <= HW - 4; z += 32) um.push({ x: -(HL + 44), z, h: 12 });
		um.push({ x: -(HL + 30), z: -(HW + 24), h: 10 }, { x: -(HL + 30), z: HW + 24, h: 10 });
		const umb = estPair(um.map((u) => ({ x: u.x, z: u.z, sy: u.h, ry: (u.x * 7) % TWO_PI, h: u.h })), 'Espejo');
		estAssemble(G, 'Playa_SombrillaPalo', umb.map((u) => ({ x: u.x, z: u.z, sy: u.h })), [{ name: 'Palo', geo: new THREE.CylinderGeometry(0.25, 0.25, 1, 5), mat: estLam('#f6efe2'), at: [{ y: 0.5 }] }]);
		estAssemble(G, 'Playa_Sombrilla', umb.map((u) => ({ x: u.x, z: u.z, y: u.h, ry: u.ry })), [{ name: 'Tela', geo: new THREE.ConeGeometry(6, 2.4, 8, 1, true), mat: patch }]);
		// Valla de cuerda con postes alrededor de todo el recinto.
		const posts = [], ropes = [], X = HL + 48, Z = HW + 48, step = 14;
		const edge = (x0, z0, x1, z1) => { const n = Math.round(Math.hypot(x1 - x0, z1 - z0) / step); for (let i = 0; i < n; i++) { const t0 = i / n, t1 = (i + 1) / n, ax = x0 + (x1 - x0) * t0, az = z0 + (z1 - z0) * t0, bx = x0 + (x1 - x0) * t1, bz = z0 + (z1 - z0) * t1; posts.push({ x: ax, z: az }); for (const y of [3.4]) ropes.push({ x: (ax + bx) / 2, y, z: (az + bz) / 2, ry: Math.atan2(bx - ax, bz - az), sz: Math.hypot(bx - ax, bz - az) }); } };
		edge(-X, -Z, X, -Z); edge(X, -Z, X, Z); edge(X, Z, -X, Z); edge(-X, Z, -X, -Z);
		estAssemble(G, 'Playa_VallaPoste', posts, [{ name: 'Poste', geo: new THREE.CylinderGeometry(0.45, 0.55, 4.4, 5, 1, true), mat: wood, at: [{ y: 2.2 }] }]);
		estAssemble(G, 'Playa_VallaCuerda', ropes, [{ name: 'Cuerda', geo: new THREE.CylinderGeometry(0.16, 0.16, 1, 4, 1, true), mat: rope, at: [{ rx: Math.PI / 2 }] }]);
	},
	// REF-18: muñecos de nieve de punto (gorro y bufanda azules) en las cuatro esquinas, montañas de punto al fondo, gradas de
	// edredones con copos bordados, borde de borreguillo y la pista de hielo de raso con brillo.
	Nieve(G, v) {
		estApron(G, 'Nieve', EST_T.knit('suelo', '#a7b7cf', '#8798b4', '#c3d0e3', [1, 1]), 1);
		const cream = estLam('#ffffff', { map: EST_T.knit('crema', '#f6f1e4', '#d9cfbd', '#ffffff') }), blue = estLam('#ffffff', { map: EST_T.knit('azul', '#5f86bf', '#3f679f', '#8fb0dc') });
		estAssemble(G, 'Nieve_Muneco', estCorners().map((a) => Object.assign(a, { s: 1.15 })), [
			{ name: 'Cuerpo', geo: new THREE.SphereGeometry(4.4, 12, 9), mat: cream, at: [{ y: 4.2 }] },
			{ name: 'Cabeza', geo: new THREE.SphereGeometry(3.1, 12, 9), mat: cream, at: [{ y: 10.4 }] },
			{ name: 'Brazos', geo: new THREE.TorusGeometry(1.7, 0.55, 6, 12), mat: cream, at: [{ x: -4.9, y: 5.4 }, { x: 4.9, y: 5.4 }] },
			{ name: 'Ojos', geo: new THREE.SphereGeometry(0.38, 6, 5), mat: estLam('#2a2420'), at: [{ x: -1.1, y: 11, z: 2.75 }, { x: 1.1, y: 11, z: 2.75 }] },
			{ name: 'Nariz', geo: new THREE.ConeGeometry(0.45, 2.2, 6), mat: estLam('#ff7a2e'), at: [{ y: 10.3, z: 3.9, rx: Math.PI / 2 }] },
			{ name: 'Gorro', geo: new THREE.CylinderGeometry(2.3, 3.1, 2.8, 12), mat: blue, at: [{ y: 13.5 }] },
			{ name: 'Vuelta', geo: new THREE.TorusGeometry(3.05, 0.55, 6, 14), mat: blue, at: [{ y: 12.3, rx: Math.PI / 2 }] },
			{ name: 'Bufanda', geo: new THREE.TorusGeometry(3.1, 0.75, 6, 14), mat: blue, at: [{ y: 7.9, rx: Math.PI / 2 }] },
			{ name: 'Punta', geo: new THREE.BoxGeometry(1.4, 4, 0.5), mat: blue, at: [{ x: 1.5, y: 5.8, z: 3.6, rz: 0.15 }] },
			{ name: 'Pompon', geo: new THREE.SphereGeometry(1.2, 8, 6), mat: estLam('#a9c6ec'), at: [{ y: 15.5 }] },
		]);
		// Montañas de punto al fondo y a los lados, con la cumbre nevada de punto crema.
		const r = lcg(181), mts = [];
		for (let i = 0; i < 6; i++) mts.push({ x: -(30 + i * 75 + r() * 20), z: -(HW + 300 + r() * 90), r: 60 + r() * 30, h: 60 + r() * 50 });
		for (let i = 0; i < 2; i++) mts.push({ x: -(HL + 280 + r() * 40), z: -60 + i * 130, r: 55 + r() * 20, h: 55 + r() * 35 });
		const mm = estPair(mts.map((m) => ({ x: m.x, z: m.z, sx: m.r, sy: m.h, sz: m.r, ry: r() * TWO_PI })), 'Espejo');
		estAssemble(G, 'Nieve_Montana', mm, [
			{ name: 'Ladera', geo: new THREE.ConeGeometry(1, 1, 10, 1, true), mat: estLam('#ffffff', { map: EST_T.knit('monte', '#7f9ccc', '#5c7bb0', '#a5bde3', [10, 6]) }), at: [{ y: 0.5 }] },
			{ name: 'Cumbre', geo: new THREE.ConeGeometry(1, 1, 10, 1, true), mat: estLam('#ffffff', { map: EST_T.knit('cumbre', '#f7f3ea', '#ddd5c4', '#ffffff', [6, 2]) }), at: [{ y: 1 - 0.21, sx: 0.44, sy: 0.42, sz: 0.44 }] },
		]);
		// Gradas de edredones: frente y asiento de cada grada acolchados, con un rulo de edredón en el borde.
		const quilt = estLam('#ffffff', { map: EST_T.quilt() });
		estStands(G, v, quilt, quilt, [10, 10], [10, 10], estLam('#ffffff', { map: EST_T.knit('rulo', '#eef2f8', '#b9c9e2', '#ffffff', [40, 1]) }));
		// Borde de borreguillo: franja de forro polar entre la pared y las gradas.
		const fleece = estLam('#ffffff', { map: EST_T.fleece() }), strip = (w, d, x, z) => { const p = new THREE.Mesh(new THREE.PlaneGeometry(w, d), fleece); estUV(p.geometry, w / 6, d / 6); p.rotation.x = -Math.PI / 2; p.position.set(x, EST.Apron.y + 0.06, z); p.name = 'PH_Nieve_Borreguillo'; G.add(p); };
		for (const sz of [-1, 1]) strip(2 * HL + 30, 5.4, 0, sz * (HW + 8.75));
		for (const sx of [-1, 1]) strip(5.4, 2 * HW + 11, sx * (HL + 12.4), 0);
		estIcePost(v);
	},
	// REF-19: cañones de fuelle (dos, simétricos por un giro de 180°), antenas con bobinas de cobre, carretes de hilo y dedal
	// gigantes, luces de botón alrededor, gradas de baúles y cajas y ciudad de cartón morada con ventanas encendidas.
	Tejado(G, v) {
		const P = EST.Pocket, a = 0.21, cx = HL + P.x, cz = HW + P.z, ryB = Math.atan2(-Math.cos(a), -Math.sin(a)); // B apunta hacia −x (y un poco hacia −z); A es su giro de 180°
		const brass = estPhong('#c9a04a', { shininess: 70, specular: '#ffe9b0' }), woodD = estLam('#7a5236'), woodL = estLam('#c79a5a');
		estAssemble(G, 'Tejado_CanonFuelle', [{ x: -cx, z: -cz, ry: ryB + Math.PI, s: P.s, c: '#b8323e' }, { x: cx, z: cz, ry: ryB, s: P.s, c: '#2f8a8c' }], [
			{ name: 'Base', geo: new THREE.BoxGeometry(5, 3, 8), mat: woodD, at: [{ y: 1.5 }] },
			{ name: 'Marcos', geo: new THREE.BoxGeometry(5.2, 5.2, 0.7), mat: woodL, at: [{ y: 5, z: -3.6 }, { y: 5, z: 2.6 }] },
			{ name: 'Fuelle', geo: estBellowsGeo(2.6, 5.6, 5), mat: estPhong('#ffffff', { flatShading: true, shininess: 12 }), tint: true, at: [{ y: 5, z: -0.5, rx: Math.PI / 2 }] },
			{ name: 'Boca', geo: new THREE.CylinderGeometry(1.7, 1.9, 1.6, 14, 1, true), mat: brass, at: [{ y: 5, z: 3.6, rx: Math.PI / 2 }] },
			{ name: 'Rejilla', geo: new THREE.CircleGeometry(1.65, 14), mat: estLam('#ffffff', { map: EST_T.grille() }), at: [{ y: 5, z: 4.35 }] },
			{ name: 'Boton', geo: new THREE.CylinderGeometry(1.3, 1.3, 0.4, 16), mat: estLam('#ffffff', { map: EST_T.button('ocre', '#d9a441', '#9a6a28') }), at: [{ x: -2.6, y: 1.6, rz: Math.PI / 2 }, { x: 2.6, y: 1.6, rz: Math.PI / 2 }] },
		]);
		// Antenas de celosía con bobinas de cobre y luz de botón (cuatro esquinas: simétricas por el giro).
		const ant = [-1, 1].flatMap((sx) => [-1, 1].map((sz) => ({ x: sx * (HL + 26), z: sz * (HW + 24), ry: estFace(sx, sz) })));
		const copper = estPhong('#c8773a', { shininess: 80, specular: '#ffd0a0', emissive: '#3a1a08' });
		estAssemble(G, 'Tejado_Antena', ant, [
			{ name: 'Pie', geo: new THREE.BoxGeometry(5, 1, 5), mat: estLam('#4a3a40'), at: [{ y: 0.5 }] },
			{ name: 'Celosia', geo: new THREE.CylinderGeometry(0.5, 2.4, 26, 4, 1, true), mat: estLam('#ffffff', { map: EST_T.lattice(), transparent: true, alphaTest: 0.5, side: THREE.DoubleSide }), at: [{ y: 13.5 }] },
			{ name: 'Mastil', geo: new THREE.CylinderGeometry(0.22, 0.22, 10, 5), mat: brass, at: [{ y: 31 }] },
			{ name: 'Bobinas', geo: new THREE.TorusGeometry(1.5, 0.32, 4, 10), mat: copper, at: [0, 1, 2, 3, 4].map((k) => ({ y: 27 + k * 1.3, rx: Math.PI / 2, s: 1 - k * 0.08 })) },
			{ name: 'Brazo', geo: new THREE.BoxGeometry(0.25, 0.25, 11), mat: brass, at: [{ y: 34 }] },
			{ name: 'Varillas', geo: new THREE.BoxGeometry(5, 0.18, 0.18), mat: brass, at: [-4, -2, 0, 2, 4].map((z) => ({ y: 34, z, sx: 1 - Math.abs(z) * 0.08 })) },
			{ name: 'Luz', geo: new THREE.SphereGeometry(0.9, 10, 8), mat: new THREE.MeshBasicMaterial({ color: '#ffd27a' }), at: [{ y: 36.4 }] },
		]);
		// Carretes de hilo y dedales gigantes (parejas giradas 180°).
		const spools = estPair([{ x: -(HL + 40), z: -20, s: 1.6, c: '#c8323a' }, { x: -(HL + 42), z: 26, s: 1.3, c: '#2e5e8c' }, { x: -60, z: -(HW + 44), s: 2.2, c: '#c8323a' }, { x: -(HL + 36), z: HW + 14, s: 1.2, c: '#ffc23c' }], 'Giro180');
		estAssemble(G, 'Tejado_Carrete', spools, [
			{ name: 'Alas', geo: new THREE.CylinderGeometry(3.2, 3.2, 0.8, 10), mat: estLam('#d8ae72'), at: [{ y: 0.4 }, { y: 7.6 }] },
			{ name: 'Hilo', geo: new THREE.CylinderGeometry(2.5, 2.5, 6.4, 10, 1, true), mat: estLam('#ffffff', { map: EST_T.thread() }), tint: true, at: [{ y: 4 }] },
		]);
		const thimbles = estPair([{ x: -(HL + 40), z: 44, s: 1.5 }, { x: 40, z: -(HW + 44), s: 2 }], 'Giro180');
		const steel = estPhong('#ffffff', { map: EST_T.thimble(), shininess: 90, specular: '#ffffff' });
		estAssemble(G, 'Tejado_Dedal', thimbles, [
			{ name: 'Cuerpo', geo: new THREE.CylinderGeometry(2.3, 2.7, 6, 12, 1, true), mat: steel, at: [{ y: 3 }] },
			{ name: 'Copa', geo: new THREE.SphereGeometry(2.3, 12, 4, 0, TWO_PI, 0, Math.PI / 2), mat: steel, at: [{ y: 6 }] },
		]);
		estButtonLights(G, v, ['#ffd27a'], 0.28);
		estStands(G, v, estLam('#ffffff', { map: EST_T.trunks() }), estLam('#ffffff', { map: EST_T.planks('tejado', '#8a6448', '#3a2418') }), [22, 5.4], [16, 4]);
		// Ciudad de cartón morada: siluetas con ventanas encendidas, en capas (impostores 2D: dos triángulos cada una).
		const layers = [['delante', '#685cae', '#9a8ed8', 191, -(HW + 92), 820, 92], ['medio', '#4d4796', '#7a74c0', 192, -(HW + 122), 980, 115], ['fondo', '#353374', '#55539c', 193, -(HW + 152), 1150, 135]];
		for (const [k, body, edge, seed, z, w, h] of layers) {
			const p = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: EST_T.city(k, body, edge, seed), transparent: true, alphaTest: 0.4, fog: false }));
			p.position.set(0, h / 2 - 2, z); p.name = 'PH_Tejado_Ciudad_' + k; G.add(p);
		}
		for (const sx of [-1, 1]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(420, 90), new THREE.MeshBasicMaterial({ map: EST_T.city('lado', '#5d539f', '#8a80c8', 194), transparent: true, alphaTest: 0.4, fog: false })); p.rotation.y = -sx * Math.PI / 2; p.position.set(sx * (HL + 120), 43, 0); p.name = 'PH_Tejado_Ciudad_lado'; G.add(p); }
	},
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
// Viste las gradas de buildCrowd (05i_u09fx.js): frente y asiento de cada escalón; roll = rulo opcional en el borde.
// frontTile y topTile = [ancho, alto] en studs de una repetición de la textura.
function estStands(G, v, frontMat, topMat, frontTile, topTile, rollMat) {
	const seats = (v.crowd && v.crowd.seats) || [], tiers = new Map(), D = EST.Stand;
	for (const s of seats) { const key = (s.end ? 'x' : 'z') + Math.round((s.end ? s.x : s.z) * 10); if (!tiers.has(key)) tiers.set(key, { end: !!s.end, pos: s.end ? s.x : s.z, h: s.y, face: s.face }); }
	for (const t of tiers.values()) {
		const len = t.end ? 2 * HW + D.endExtra : 2 * HL + D.sideExtra, front = t.pos + t.face * (D.depth / 2 - D.seatInset), center = t.pos - t.face * D.seatInset;
		const ry = t.end ? (t.face > 0 ? Math.PI / 2 : -Math.PI / 2) : (t.face > 0 ? 0 : Math.PI);
		const f = new THREE.Mesh(new THREE.PlaneGeometry(len, t.h), frontMat); estUV(f.geometry, len / frontTile[0], t.h / frontTile[1]);
		f.rotation.y = ry; f.position.set(t.end ? front + t.face * 0.05 : 0, t.h / 2, t.end ? 0 : front + t.face * 0.05); f.name = 'PH_Grada_Frente'; G.add(f);
		const top = new THREE.Mesh(new THREE.PlaneGeometry(len, D.depth), topMat); estUV(top.geometry, len / topTile[0], D.depth / topTile[1]);
		top.rotation.set(-Math.PI / 2, t.end ? Math.PI / 2 : 0, 0, 'YXZ'); top.position.set(t.end ? center : 0, t.h + 0.04, t.end ? 0 : center); top.name = 'PH_Grada_Asiento'; G.add(top);
		if (rollMat) { const rl = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, len, 8, 1, true), rollMat); if (t.end) rl.rotation.x = Math.PI / 2; else rl.rotation.z = Math.PI / 2; rl.position.set(t.end ? front + t.face * 0.6 : 0, t.h, t.end ? 0 : front + t.face * 0.6); rl.name = 'PH_Grada_Rulo'; G.add(rl); }
	}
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
// Nieve: brillo del raso y borde de borreguillo con pespunte, cosidos sobre la textura final del campo.
function estIcePost(v) {
	const tex = v.fieldMesh && v.fieldMesh.material.map, c = tex && tex.image;
	if (!c || !c.getContext) return;
	const g = c.getContext('2d'), PPS = c.width / (2 * HL), S = (x) => x * PPS, cx = c.width / 2, cy = c.height / 2, R = S(estIceRadius());
	if (R <= 0) return;
	g.save(); g.beginPath(); g.arc(cx, cy, R, 0, TWO_PI); g.clip(); g.lineCap = 'round';
	for (let k = 0; k < 5; k++) { g.strokeStyle = `rgba(255,255,255,${0.16 + (k % 2) * 0.08})`; g.lineWidth = S(0.8 + (k % 3) * 0.5); g.beginPath(); g.arc(cx - R * 0.55, cy - R * 0.7, R * (0.6 + k * 0.17), 0.15, 1.25); g.stroke(); }
	g.restore();
	g.save(); g.strokeStyle = '#fbf6ea'; g.lineWidth = S(1.1); g.beginPath(); g.arc(cx, cy, R, 0, TWO_PI); g.stroke();
	g.fillStyle = '#fffaf0'; for (let a = 0; a < TWO_PI; a += 0.06) { g.beginPath(); g.arc(cx + Math.cos(a) * R, cy + Math.sin(a) * R, S(0.42), 0, TWO_PI); g.fill(); }
	estDash(g, '#6fa3cf', S(0.16), [S(0.6), S(0.45)], (g) => g.arc(cx, cy, R - S(1.0), 0, TWO_PI));
	g.restore();
	tex.needsUpdate = true;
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
