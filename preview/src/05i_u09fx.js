// ═══════════════════════════════════════════════════════════════════════════
// [U-09] Efectos 3D del balón vivo y del campo con vida: cristal de las paredes, cañones, setas, placas de turbo,
// artefactos, lava, cintas, hielo, trampolines, muros, segundo balón, rayos, terremotos, aturdidos, escudos,
// pase apuntado y un público vivo (cuerpos, brazos, bufandas, banderas y la ola).
// Todo se construye una vez por partido (pools) y se actualiza sin crear objetos nuevos cada fotograma.
// ═══════════════════════════════════════════════════════════════════════════
const U9 = {
	glow: (color, op) => new THREE.MeshBasicMaterial({ color, transparent: true, opacity: op === undefined ? 1 : op, depthWrite: false, blending: THREE.AdditiveBlending }),
	text(txt, size, color) {
		return canvasTex(128, 128, (g, w, h) => { g.font = `${size || 84}px "Segoe UI Emoji","Apple Color Emoji",sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = color || '#fff'; g.fillText(txt, w / 2, h / 2 + 6); });
	},
	// ── [U-12 · P24] Texturas de tela de los elementos del campo («Los del Estante») ──
	beltTile: 64, // studs de cinta métrica por cada repetición de su textura (128 × 512 px: 8 px por stud)
	// Placa de turbo: parche de fieltro azul con borde en zigzag y tres flechas de fieltro crudo cosidas (punta arriba).
	patch: () => canvasTex(128, 128, (g, w, h) => {
		const c = w / 2, R = w / 2 - 3;
		g.save(); g.beginPath(); g.arc(c, c, R, 0, TWO_PI); g.clip();
		const gr = g.createRadialGradient(c, c, 6, c, c, R); gr.addColorStop(0, '#8ae9ff'); gr.addColorStop(1, '#2f86e0');
		g.fillStyle = gr; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 700, 51, 'rgba(255,255,255,.45)', 'rgba(0,30,80,.3)');
		g.restore();
		g.strokeStyle = BRAND.CremaHilo; g.lineWidth = 2.5; g.lineJoin = 'round'; g.beginPath();
		for (let k = 0; k <= 80; k++) { const a = (k / 80) * TWO_PI, rr = R - 4 - (k % 2) * 5; g.lineTo(c + Math.cos(a) * rr, c + Math.sin(a) * rr); }
		g.stroke();
		for (const y of [32, 58, 84]) {
			const path = () => { g.beginPath(); g.moveTo(34, y + 18); g.lineTo(64, y - 8); g.lineTo(94, y + 18); g.lineTo(82, y + 24); g.lineTo(64, y + 8); g.lineTo(46, y + 24); g.closePath(); };
			g.save(); g.translate(2, 3); path(); g.fillStyle = 'rgba(10,30,80,.35)'; g.fill(); g.restore();
			path(); g.fillStyle = '#fff6e0'; g.fill();
			g.strokeStyle = TELA.Ocre; g.lineWidth = 2; g.setLineDash([4, 3]); path(); g.stroke(); g.setLineDash([]);
		}
	}),
	// Lava: charco de fieltro en capas (granate, naranja, ámbar y amarillo) con borde ondulado que nunca pasa del radio
	// (lo que se ve quema), pespunte en cada capa y brillos.
	lava: () => canvasTex(256, 256, (g, w, h) => {
		const c = w / 2, R = w / 2 - 2;
		const blob = (k, amp, ph, n) => { g.beginPath(); for (let i = 0; i <= 72; i++) { const a = (i / 72) * TWO_PI, rr = R * k * (1 - amp + amp * (0.5 + 0.5 * Math.sin(a * n + ph))); if (i) g.lineTo(c + Math.cos(a) * rr, c + Math.sin(a) * rr); else g.moveTo(c + Math.cos(a) * rr, c + Math.sin(a) * rr); } g.closePath(); };
		const layers = [[1, 0.06, 0, 5, '#a3241a', '#5a120c'], [0.8, 0.1, 1.3, 6, '#ec5a1c', '#8a2a10'], [0.56, 0.14, 2.1, 4, '#ffa424', '#b85a12'], [0.3, 0.22, 0.4, 3, '#ffe27a', '#d0901e']];
		for (const [k, amp, ph, n, col] of layers) { blob(k, amp, ph, n); g.fillStyle = col; g.fill(); }
		g.save(); blob(1, 0.06, 0, 5); g.clip(); telaFelt(g, w, h, 2200, 71, 'rgba(255,240,180,.5)', 'rgba(90,10,0,.4)'); g.restore();
		g.lineWidth = 3; g.lineCap = 'round'; g.setLineDash([8, 6]);
		for (const [k, amp, ph, n, , th] of layers) { g.strokeStyle = th; blob(k * 0.94, amp, ph, n); g.stroke(); }
		g.setLineDash([]); g.fillStyle = 'rgba(255,255,235,.55)';
		for (const [x, y, rx, ry] of [[0.36, 0.34, 0.1, 0.05], [0.6, 0.3, 0.05, 0.03], [0.3, 0.62, 0.06, 0.03]]) { g.beginPath(); g.ellipse(x * w, y * h, rx * w, ry * h, -0.6, 0, TWO_PI); g.fill(); }
	}),
	// Cinta métrica de costurera: amarilla, con ribete rojo, rayas de medida, números y flechas de fieltro rojo cosidas
	// (punta arriba en el canvas: el código gira cada cinta para que apunten hacia donde empuja).
	belt: () => { const t = canvasTex(128, 512, (g, w, h) => {
		g.fillStyle = '#f3d35a'; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 900, 81, 'rgba(255,255,255,.5)', 'rgba(120,80,0,.25)');
		g.fillStyle = BRAND.RojoTrapo; g.fillRect(0, 0, 7, h); g.fillRect(w - 7, 0, 7, h);
		g.strokeStyle = BRAND.CremaHilo; g.lineWidth = 1.5; g.setLineDash([5, 4]); g.beginPath(); g.moveTo(3.5, 0); g.lineTo(3.5, h); g.moveTo(w - 3.5, 0); g.lineTo(w - 3.5, h); g.stroke(); g.setLineDash([]);
		g.fillStyle = '#2a2420';
		for (let y = 0; y < h; y += 8) { const L = y % 64 === 0 ? 20 : y % 32 === 0 ? 14 : 7; g.fillRect(7, y, L, 2); g.fillRect(w - 7 - L, y, L, 2); }
		g.font = 'bold 13px Arial, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
		for (let y = 0; y < h; y += 64) { g.save(); g.translate(36, y + 14); g.rotate(Math.PI / 2); g.fillText(String(10 + (y / 64) * 5), 0, 0); g.restore(); }
		for (let y = 0; y < h; y += 128) {
			const path = () => { g.beginPath(); g.moveTo(50, y + 96); g.lineTo(74, y + 56); g.lineTo(98, y + 96); g.lineTo(86, y + 98); g.lineTo(74, y + 78); g.lineTo(62, y + 98); g.closePath(); };
			path(); g.fillStyle = BRAND.RojoTrapo; g.fill();
			g.strokeStyle = BRAND.CremaHilo; g.lineWidth = 2; g.setLineDash([4, 3]); path(); g.stroke(); g.setLineDash([]);
		}
	}); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; },
	// Muro del portero: cortina de organza (pliegues verticales translúcidos) con dobladillo pespunteado y lunares bordados.
	organza: () => canvasTex(128, 128, (g, w, h) => {
		for (let x = 0; x < w; x++) { const k = 0.5 + 0.5 * Math.sin((x / w) * TWO_PI * 4); g.fillStyle = `rgba(190,235,255,${0.14 + 0.24 * k})`; g.fillRect(x, 0, 1, h); }
		g.strokeStyle = 'rgba(255,255,255,.95)'; g.lineWidth = 3; g.setLineDash([7, 5]); g.lineCap = 'round';
		g.strokeRect(5, 5, w - 10, h - 10); g.setLineDash([]);
		g.fillStyle = 'rgba(255,255,255,.75)';
		for (let y = 22; y < h - 10; y += 21) for (let x = 18 + ((y / 21) % 2) * 11; x < w - 10; x += 22) { g.beginPath(); g.arc(x, y, 2.2, 0, TWO_PI); g.fill(); }
	}),
	// Sombrero de la seta: fieltro con lunares crudos cosidos. v va de la punta (y = 0) al borde (y = h); cada lunar se ensancha
	// en u (0,5 / sen θ) para verse redondo sobre la cúpula.
	capDots: (base) => canvasTex(256, 128, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 1500, 61, 'rgba(255,255,255,.35)', 'rgba(60,0,10,.3)');
		g.fillStyle = 'rgba(255,255,255,.18)'; g.fillRect(0, 0, w, h * 0.12);
		for (const [v, n, ph] of [[0.2, 3, 0.1], [0.5, 5, 0.45], [0.82, 7, 0.2]]) for (let i = 0; i < n; i++) {
			const th = (v * Math.PI) / 2, ry = h * 0.095, rx = Math.min(w / n / 2.4, (ry * 0.5) / Math.max(0.25, Math.sin(th))), y = v * h, x0 = ((i + ph) / n) * w;
			for (const x of [x0, x0 - w, x0 + w]) {
				g.fillStyle = 'rgba(70,0,10,.3)'; g.beginPath(); g.ellipse(x + 1.5, y + 2, rx, ry, 0, 0, TWO_PI); g.fill();
				g.fillStyle = '#fff6e4'; g.beginPath(); g.ellipse(x, y, rx, ry, 0, 0, TWO_PI); g.fill();
				g.strokeStyle = TELA.Ocre; g.lineWidth = 1.6; g.setLineDash([3, 2.5]); g.beginPath(); g.ellipse(x, y, rx * 0.8, ry * 0.8, 0, 0, TWO_PI); g.stroke(); g.setLineDash([]);
			}
		}
	}),
	// Láminas de debajo del sombrero: fieltro crudo con costuras radiales.
	gills: () => canvasTex(128, 128, (g, w, h) => {
		g.fillStyle = '#efd9bc'; g.fillRect(0, 0, w, h);
		g.strokeStyle = 'rgba(140,90,40,.55)'; g.lineWidth = 2; g.setLineDash([4, 3]);
		for (let k = 0; k < 28; k++) { const a = (k / 28) * TWO_PI; g.beginPath(); g.moveTo(w / 2 + Math.cos(a) * 14, h / 2 + Math.sin(a) * 14); g.lineTo(w / 2 + Math.cos(a) * 62, h / 2 + Math.sin(a) * 62); g.stroke(); }
	}),
	// Ovillo: hebras de lana enrolladas en varias direcciones.
	yarn: (base) => canvasTex(128, 128, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		const r = lcg(91), c = new THREE.Color(base), hi = '#' + c.clone().lerp(new THREE.Color('#ffffff'), 0.45).getHexString(), lo = '#' + c.clone().multiplyScalar(0.55).getHexString();
		g.lineCap = 'round';
		for (let k = 0; k < 26; k++) {
			const a = r() * Math.PI, ox = r() * w, oy = r() * h, amp = 4 + r() * 6;
			for (const [col, lw, d] of [[lo, 4.5, 1.2], [hi, 2.4, 0]]) { g.strokeStyle = col; g.lineWidth = lw; g.beginPath(); for (let t = -w; t <= w; t += 6) { const x = ox + Math.cos(a) * t - Math.sin(a) * Math.sin(t / 9) * amp + d, y = oy + Math.sin(a) * t + Math.cos(a) * Math.sin(t / 9) * amp + d; if (t === -w) g.moveTo(x, y); else g.lineTo(x, y); } g.stroke(); }
		}
	}),
	// Bastidor de bordar (trampolín): vichy rosa con una estrella bordada en el centro (mapa plano de la tapa del cilindro).
	hoop: () => canvasTex(128, 128, (g, w, h) => {
		g.fillStyle = '#ffd2e6'; g.fillRect(0, 0, w, h);
		g.fillStyle = 'rgba(255,79,163,.35)'; for (let k = 0; k < w; k += 16) { g.fillRect(k, 0, 8, h); g.fillRect(0, k, w, 8); }
		g.save(); g.translate(w / 2, h / 2); g.beginPath();
		for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + (i * Math.PI) / 5, rr = i % 2 ? 14 : 34; g.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); }
		g.closePath(); g.fillStyle = '#ff4fa3'; g.fill(); g.strokeStyle = BRAND.CremaHilo; g.lineWidth = 2.5; g.setLineDash([4, 3]); g.stroke(); g.restore();
	}),
	// Rejilla de latón de la boca del cañón (mapa plano del círculo).
	grille: () => canvasTex(64, 64, (g, w, h) => {
		g.fillStyle = '#3a2a1a'; g.fillRect(0, 0, w, h);
		g.strokeStyle = '#e0b04a'; g.lineWidth = 2;
		for (let k = 4; k < w; k += 8) { g.beginPath(); g.moveTo(k, 0); g.lineTo(k, h); g.moveTo(0, k); g.lineTo(w, k); g.stroke(); }
	}),
	// Anillo de puntadas (para RingGeometry: uv plano = x / exterior). k = interior / exterior.
	ring: (k) => canvasTex(128, 128, (g, w, h) => {
		const rm = ((1 + k) / 2) * (w / 2), lw = (1 - k) * (w / 2);
		g.strokeStyle = 'rgba(255,255,255,.35)'; g.lineWidth = lw; g.beginPath(); g.arc(w / 2, h / 2, rm, 0, TWO_PI); g.stroke();
		g.strokeStyle = '#ffffff'; g.lineWidth = lw * 0.6; g.lineCap = 'round'; g.setLineDash([lw * 0.9, lw * 0.9]); g.beginPath(); g.arc(w / 2, h / 2, rm, 0, TWO_PI); g.stroke();
	}),
	// Fuelle redondo en acordeón: los anillos alternos se meten hacia dentro (pliegues).
	bellowsGeo(r, len, folds, radial) {
		const g = new THREE.CylinderGeometry(r, r * 1.12, len, radial, folds * 2, true), p = g.attributes.position;
		for (let i = 0; i < p.count; i++) { const k = Math.round(((p.getY(i) + len / 2) / len) * folds * 2); if (k % 2) { p.setX(i, p.getX(i) * 0.8); p.setZ(i, p.getZ(i) * 0.8); } }
		g.computeVertexNormals();
		return g;
	},
};

// ═══════════════════════════════════════════════════════════════════════════
// [U-16] Efectos más vivos y con volumen (petición del propietario, 1-12-2026): rayos ramificados que iluminan la escena,
// lava con corteza agrietada animada, setas con volumen, piedras facetadas por estadio, cañones que cambian de sitio y
// bandas de goma en los fondos. Sigue siendo tela («Los del Estante»): pespuntes, fieltro y botones, con más brillo,
// contraste y movimiento. Radios y tiempos los fija el simulador: aquí solo se dibujan. Todo con pools (nada nuevo
// por fotograma) y menos detalle con LOW_END.
// ═══════════════════════════════════════════════════════════════════════════
const VFX = {
	// Rayo: puntos del tronco, ramas y puntos por rama, ancho del tronco y de las ramas (studs), vida (s), altura del cielo,
	// paso del zigzag (studs por punto) y rayos a la vez.
	Bolt: { trunk: 22, branches: 4, branchPts: 7, width: 3.6, branchWidth: 1.6, life: 0.6, top: 84, wander: 2.8, pool: 8, restrike: 0.11 },
	// Destello: luz puntual breve (color, alcance, intensidad máxima y caída por segundo) y aclarado del cielo.
	Flash: { color: '#dbe7ff', dist: 260, peak: 3.4, decay: 6, sky: 0.3, y: 26 },
	// Tormenta: cuánto se oscurece la escena (0–1), color del cielo cargado y velocidad del cambio.
	Storm: { dim: 0.34, sky: '#2a2a46', rate: 1.5 },
	// Nubes de guata: altura de la nube que sigue al balón, altura y escala de las nubes del cielo, cuántas de cada.
	Cloud: { follow: 30, sky: 54, skyScale: 2.2, n: 3, skyN: 3, speed: 1.4 },
	// Marca chamuscada del impacto: pool, vida (s) y tamaño respecto al radio del rayo.
	Scorch: { n: 10, life: 5, scale: 1.45 },
	// Charcos de lava: pool, piedras del borde, burbujas y velocidad de aparecer/apagarse.
	Lava: { pools: 8, rocks: 11, bubbles: 3, fade: 2.4 },
	// Setas por estadio: [sombrero, lunares, brillo del golpe, brillo de los lunares (0 = sin brillo)].
	Setas: {
		Playa: ['#ff3d4f', '#fff4dc', '#ff5a6e', 0], Nieve: ['#3f8cff', '#ffffff', '#7ab8ff', 0.15], Tejado: ['#ff3fa6', '#fff1fb', '#ff7ac4', 0.25],
		Luna: ['#8a5cff', '#d8f4ff', '#b08aff', 0.6], Volcan: ['#ff6a12', '#ffe6a8', '#ffa040', 0.2], Disco: ['#ff2fd0', '#fff6a8', '#ff7ae4', 0.55],
		Marino: ['#ff6fa6', '#fff0f6', '#ff9ac4', 0.2], Selva: ['#ff2b3a', '#fff6e4', '#ff5a64', 0],
	},
	// Piedras por estadio: base, cara de arriba, parte de abajo y acento (cristales, coral, brasas).
	Rocas: {
		Luna: { base: '#a29fbe', top: '#e2e0f2', low: '#5b5874', accent: '#62d2ff', kind: 'cristal' },
		Marino: { base: '#d9765e', top: '#f0a07e', low: '#7a3c34', accent: '#ff5a8a', kind: 'coral' },
		Volcan: { base: '#4c3434', top: '#7a524a', low: '#9a3a18', accent: '#ff6a1a', kind: 'brasa' },
		Selva: { base: '#7c7a62', top: '#5fbf5a', low: '#3e3a2c', accent: '#3dbf5a', kind: 'musgo' },
	},
	Coral: ['#ff5a8a', '#ffb04a', '#c85aff', '#ff7a5a'],
	// Cañones: salto que ya no es deriva (studs), tiempos de esconderse y de salir (s), inclinación del cañón (rad).
	Canon: { jump: 1.5, out: 0.28, in: 0.42, tilt: 0.55, show: 3 },
	// Bandas de goma del fondo: cordones (escritorio / móvil), tramo (studs), ancho del cordón, amortiguación, velocidad de la
	// onda, número de onda, amplitud (studs), alcance a lo ancho, vida de un golpe (s), tiras de anclaje y opacidad.
	Bandas: { cords: 5, cordsLite: 3, seg: 4, width: 0.42, decay: 3.4, speed: 34, k: 0.32, amp: 2.4, span: 30, life: 1.8, straps: 5, opacity: 0.62 },
	// Onda del techo de goma: anillos, radio final (studs), duración (s) y opacidad.
	Techo: { rings: 4, r1: 16, dur: 0.85, alpha: 0.32 },
	Marks: 16, // marcas de aviso del suelo (rayos, cañones que saltan)
};
const VFXT = {}; // texturas y geometrías compartidas entre partidos (se crean una vez)
const vfxOnce = (key, make) => VFXT[key] || (VFXT[key] = make());
const vfxTex = {
	// Halo redondo suave (destellos, humo, luciérnagas, burbujas).
	soft: () => vfxOnce('soft', () => canvasTex(64, 64, (g, w) => { const r = g.createRadialGradient(w / 2, w / 2, 0, w / 2, w / 2, w / 2); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(0.3, 'rgba(255,255,255,.6)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, w, w); })),
	// Perfil del rayo a lo ancho: núcleo blanco y resplandor del color pedido.
	bolt: (glow) => vfxOnce('bolt' + glow, () => canvasTex(64, 4, (g, w, h) => {
		const c = new THREE.Color(glow), rgb = `${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)}`;
		const a = g.createLinearGradient(0, 0, w, 0); a.addColorStop(0, `rgba(${rgb},0)`); a.addColorStop(0.28, `rgba(${rgb},.22)`); a.addColorStop(0.42, `rgba(${rgb},.75)`); a.addColorStop(0.58, `rgba(${rgb},.75)`); a.addColorStop(0.72, `rgba(${rgb},.22)`); a.addColorStop(1, `rgba(${rgb},0)`);
		g.fillStyle = a; g.fillRect(0, 0, w, h);
		const b = g.createLinearGradient(0, 0, w, 0); b.addColorStop(0.4, 'rgba(255,255,255,0)'); b.addColorStop(0.47, 'rgba(255,255,255,1)'); b.addColorStop(0.53, 'rgba(255,255,255,1)'); b.addColorStop(0.6, 'rgba(255,255,255,0)');
		g.fillStyle = b; g.fillRect(0, 0, w, h);
	})),
	// Marca chamuscada: tela quemada en estrella con ceniza clara en el centro y brasas en el borde.
	scorch: () => vfxOnce('scorch', () => canvasTex(128, 128, (g, w) => {
		const c = w / 2, r = lcg(301);
		g.fillStyle = 'rgba(20,12,10,.7)'; g.beginPath();
		for (let i = 0; i <= 28; i++) { const a = (i / 28) * TWO_PI, rr = c * (i % 2 ? 0.5 + r() * 0.2 : 0.8 + r() * 0.18); if (i) g.lineTo(c + Math.cos(a) * rr, c + Math.sin(a) * rr); else g.moveTo(c + Math.cos(a) * rr, c + Math.sin(a) * rr); }
		g.closePath(); g.fill();
		const gr = g.createRadialGradient(c, c, 0, c, c, c * 0.55); gr.addColorStop(0, 'rgba(70,50,40,.9)'); gr.addColorStop(1, 'rgba(20,12,10,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, w);
		for (let i = 0; i < 26; i++) { const a = r() * TWO_PI, rr = c * (0.4 + r() * 0.42); g.fillStyle = i % 3 ? 'rgba(255,140,40,.9)' : 'rgba(255,230,140,.95)'; g.beginPath(); g.arc(c + Math.cos(a) * rr, c + Math.sin(a) * rr, 1 + r() * 2.2, 0, TWO_PI); g.fill(); }
		g.strokeStyle = 'rgba(255,200,120,.55)'; g.lineWidth = 2; g.setLineDash([5, 5]); g.beginPath(); g.arc(c, c, c * 0.66, 0, TWO_PI); g.stroke(); // pespunte medio quemado
	})),
	// Marca de aviso: banda suave y puntadas blancas (el color lo pone el material) con su sombra.
	warnRing: () => vfxOnce('warnRing', () => canvasTex(256, 256, (g, w) => {
		const c = w / 2, R = c * 0.86;
		g.lineCap = 'round';
		g.strokeStyle = 'rgba(255,255,255,.3)'; g.lineWidth = 30; g.beginPath(); g.arc(c, c, R, 0, TWO_PI); g.stroke();
		g.setLineDash([22, 14]);
		g.strokeStyle = 'rgba(40,20,10,.55)'; g.lineWidth = 15; g.beginPath(); g.arc(c + 2.5, c + 3, R, 0, TWO_PI); g.stroke();
		g.strokeStyle = '#ffffff'; g.beginPath(); g.arc(c, c, R, 0, TWO_PI); g.stroke();
		g.setLineDash([10, 8]); g.lineWidth = 5; g.strokeStyle = 'rgba(255,255,255,.85)'; g.beginPath(); g.arc(c, c, R - 24, 0, TWO_PI); g.stroke();
		for (let k = 0; k < 4; k++) { const a = (k / 4) * TWO_PI + Math.PI / 4; g.save(); g.translate(c + Math.cos(a) * (R - 44), c + Math.sin(a) * (R - 44)); g.rotate(a + Math.PI / 2); g.fillStyle = '#ffffff'; g.beginPath(); g.moveTo(-11, -8); g.lineTo(11, -8); g.lineTo(0, 10); g.closePath(); g.fill(); g.restore(); } // flechas hacia dentro
	})),
	// Relleno de la marca: más opaco junto al borde (se lee aunque sea pequeño).
	warnFill: () => vfxOnce('warnFill', () => canvasTex(128, 128, (g, w) => { const r = g.createRadialGradient(w / 2, w / 2, 0, w / 2, w / 2, w / 2); r.addColorStop(0, 'rgba(255,255,255,.35)'); r.addColorStop(0.8, 'rgba(255,255,255,.7)'); r.addColorStop(0.95, 'rgba(255,255,255,.95)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, w, w); })),
	// Cordón elástico trenzado (amarillo botón y tinta). [U-17 · auditoría] Antes rojo y crudo: junto a las porterías se
	// confundía con la equipación de Tomate; el amarillo y la tinta de la marca son neutros para los dos equipos.
	cord: () => vfxOnce('cord', () => { const t = canvasTex(64, 8, (g, w, h) => { g.fillStyle = BRAND.AmarilloBoton; g.fillRect(0, 0, w, h); g.fillStyle = BRAND.Tinta; for (let x = -8; x < w; x += 16) { g.beginPath(); g.moveTo(x, h); g.lineTo(x + 8, 0); g.lineTo(x + 14, 0); g.lineTo(x + 6, h); g.closePath(); g.fill(); } g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(0, h - 2, w, 2); }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; }),
	// Fieltro del sombrero de la seta: color con fibras, brillo arriba (lathe: v = 0 abajo del canvas = punta).
	cap: (base) => vfxOnce('cap' + base, () => canvasTex(128, 128, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 1300, 63, 'rgba(255,255,255,.35)', 'rgba(60,0,20,.3)');
		const gr = g.createLinearGradient(0, h, 0, 0); gr.addColorStop(0, 'rgba(255,255,255,.4)'); gr.addColorStop(0.35, 'rgba(255,255,255,0)'); gr.addColorStop(0.85, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(40,0,10,.35)');
		g.fillStyle = gr; g.fillRect(0, 0, w, h);
		g.strokeStyle = 'rgba(255,246,228,.75)'; g.lineWidth = 2; g.setLineDash([5, 4]); g.beginPath(); g.moveTo(0, h * 0.12); g.lineTo(w, h * 0.12); g.stroke(); // pespunte del borde
	})),
	// Rayas de fieltro del fuelle del cañón (una raya por pliegue).
	stripes: (a, b) => vfxOnce('rayas' + a + b, () => { const t = canvasTex(64, 128, (g, w, h) => { for (let y = 0; y < h; y += 32) { g.fillStyle = a; g.fillRect(0, y, w, 16); g.fillStyle = b; g.fillRect(0, y + 16, w, 16); } telaFelt(g, w, h, 500, 17, 'rgba(255,255,255,.35)', 'rgba(0,0,0,.25)'); g.strokeStyle = TELA.Ocre; g.lineWidth = 2; g.setLineDash([4, 3]); for (let y = 16; y < h; y += 16) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); } }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; }),
	// Rueda de madera con radios (mapa plano del disco; lo transparente se recorta).
	spokes: () => vfxOnce('radios', () => canvasTex(128, 128, (g, w) => {
		const c = w / 2; g.clearRect(0, 0, w, w); g.lineCap = 'round';
		g.strokeStyle = '#8a5a33'; g.lineWidth = 10; for (let k = 0; k < 6; k++) { const a = (k / 6) * Math.PI; g.beginPath(); g.moveTo(c - Math.cos(a) * c * 0.9, c - Math.sin(a) * c * 0.9); g.lineTo(c + Math.cos(a) * c * 0.9, c + Math.sin(a) * c * 0.9); g.stroke(); }
		g.strokeStyle = '#b07a44'; g.lineWidth = 4; for (let k = 0; k < 6; k++) { const a = (k / 6) * Math.PI; g.beginPath(); g.moveTo(c - Math.cos(a) * c * 0.88, c - Math.sin(a) * c * 0.88); g.lineTo(c + Math.cos(a) * c * 0.88, c + Math.sin(a) * c * 0.88); g.stroke(); }
		telaButton(g, c, c, c * 0.24, BRAND.AmarilloBoton, TELA.Ocre);
	})),
};
const vfxGeo = {
	disc: () => vfxOnce('gDisc', () => new THREE.CircleGeometry(1, 40)),
	quad: () => vfxOnce('gQuad', () => new THREE.PlaneGeometry(1, 1)),
	beam: () => vfxOnce('gBeam', () => { const g = new THREE.CylinderGeometry(1, 1, 1, 10, 1, true); g.translate(0, 0.5, 0); return g; }),
	ring: () => vfxOnce('gRing', () => new THREE.RingGeometry(0.86, 1, 48)),
};
// Piedra facetada: icosaedro abollado (cada vértice se desplaza igual en todas sus caras), base plana y color por cara:
// arriba más claro, abajo más oscuro y algo de variación. o = { base, top, low, jag, flat }.
function vfxRockGeo(seed, detail, o) {
	const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes.position, r = lcg(seed), jag = o.jag === undefined ? 0.34 : o.jag, flat = o.flat || 0.8, d = new Map();
	for (let i = 0; i < p.count; i++) {
		const x = p.getX(i), y = p.getY(i), z = p.getZ(i), key = Math.round(x * 97) * 1e6 + Math.round(y * 97) * 1e3 + Math.round(z * 97);
		let k = d.get(key); if (k === undefined) { k = 1 - jag / 2 + r() * jag; d.set(key, k); }
		let ny = y * k * flat; if (ny < -0.22) ny = -0.22 + (ny + 0.22) * 0.12; // base casi plana: se apoya en el suelo
		p.setXYZ(i, x * k, ny, z * k);
	}
	g.computeVertexNormals(); // sin índice: normales por cara (facetas)
	const n = g.attributes.normal, col = new Float32Array(p.count * 3), c0 = new THREE.Color(o.base), c1 = new THREE.Color(o.top), c2 = new THREE.Color(o.low), c = new THREE.Color();
	for (let f = 0; f < p.count; f += 3) {
		const ny = (n.getY(f) + n.getY(f + 1) + n.getY(f + 2)) / 3, y = (p.getY(f) + p.getY(f + 1) + p.getY(f + 2)) / 3;
		c.copy(c0).lerp(c1, clamp(ny, 0, 1) * 0.85).lerp(c2, clamp(-y * 3, 0, 1) * 0.75).multiplyScalar(0.86 + r() * 0.28);
		for (let k = 0; k < 3; k++) { col[(f + k) * 3] = c.r; col[(f + k) * 3 + 1] = c.g; col[(f + k) * 3 + 2] = c.b; }
	}
	g.setAttribute('color', new THREE.BufferAttribute(col, 3));
	g.computeBoundingSphere();
	return g;
}
// Lava: corteza oscura en placas (Voronoi que se mueve despacio) con grietas incandescentes que laten, centro fundido,
// borde irregular que NUNCA pasa del radio (lo que se ve quema) y un dobladillo de puntadas (sigue siendo tela).
const VFX_LAVA_VS = 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }';
const VFX_LAVA_FS = `
uniform float uTime; uniform float uSeed; uniform float uHeat; uniform float uAlpha;
varying vec2 vUv;
#ifdef LITE
#define OCT 3
#else
#define OCT 4
#endif
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < OCT; i++) { v += a * vn(p); p = p * 2.03 + 17.1; a *= 0.5; } return v; }
vec2 vor(vec2 p) {
	vec2 n = floor(p), f = fract(p); float d1 = 8.0, d2 = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = vec2(h21(n + g + uSeed), h21(n + g + uSeed + 7.31));
		o = 0.5 + 0.38 * sin(uTime * 0.4 + 6.2831 * o);
		vec2 r = g + o - f; float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return vec2(sqrt(d1), sqrt(d2) - sqrt(d1));
}
void main() {
	vec2 p = vUv * 2.0 - 1.0;
	float r = length(p);
	vec2 ac = p / max(r, 1e-4);
	float R = 0.8 + 0.2 * fbm(ac * 1.7 + uSeed * 3.1);
	if (r > R) discard;
	float rn = r / R;
	vec2 q = p * 2.6 + uSeed;
	q += 0.55 * vec2(fbm(q + uTime * 0.11), fbm(q.yx - uTime * 0.09));
	vec2 v = vor(q);
	float n = fbm(q * 1.9 - uTime * 0.07);
	float pulse = 0.72 + 0.28 * sin(uTime * 2.4 + n * 7.0);
	float crack = 1.0 - smoothstep(0.02, 0.1 + 0.12 * (1.0 - rn), v.y);
	float molten = 1.0 - smoothstep(0.12, 0.7, rn + 0.3 * (n - 0.5));
	vec3 crust = mix(vec3(0.09, 0.045, 0.04), vec3(0.34, 0.16, 0.1), clamp(n * n * 1.6, 0.0, 1.0));
	crust *= 0.75 + 0.5 * smoothstep(0.05, 0.5, v.x);
	vec3 hot = mix(vec3(0.95, 0.24, 0.03), vec3(1.0, 0.88, 0.4), clamp(n * 1.3 * pulse, 0.0, 1.0));
	float g = clamp(crack * (0.55 + 0.45 * pulse) + molten * (0.5 + 0.45 * n), 0.0, 1.0) * uHeat;
	vec3 col = mix(crust, hot, g);
	float rim = smoothstep(0.82, 1.0, rn);
	col = mix(col, vec3(0.14, 0.06, 0.045), rim * 0.9);
	col += vec3(1.0, 0.42, 0.1) * (smoothstep(0.64, 0.82, rn) - smoothstep(0.84, 0.94, rn)) * 0.5 * pulse * uHeat;
	float ang = atan(p.y, p.x);
	float st = step(0.5, fract(ang * 5.093 + 0.25)) * (smoothstep(0.9, 0.915, rn) - smoothstep(0.945, 0.96, rn));
	col = mix(col, vec3(0.93, 0.76, 0.48), st * 0.8);
	gl_FragColor = vec4(col, uAlpha * (1.0 - smoothstep(0.975, 1.0, rn)));
}`;
function vfxLavaMat(seed) {
	return new THREE.ShaderMaterial({ uniforms: { uTime: { value: 0 }, uSeed: { value: seed }, uHeat: { value: 1 }, uAlpha: { value: 1 } }, vertexShader: VFX_LAVA_VS, fragmentShader: VFX_LAVA_FS, defines: LOW_END ? { LITE: 1 } : {}, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });
}

// Marcas de aviso en el suelo (pool): anillo de puntadas que gira y late cada vez más rápido, relleno que crece del
// centro al borde a medida que se acaba el aviso («marca de puntadas que se llena») y, si se pide, una columna de luz
// fina que se ve de lejos. Uso por fotograma: begin(), put(…) por cada marca y end().
class VfxMarks {
	constructor(parent, n, name) {
		this.list = []; this.i = 0;
		for (let k = 0; k < n; k++) {
			const g = new THREE.Group(); g.name = name || 'PH_MarcaAviso'; g.visible = false;
			const fill = new THREE.Mesh(vfxGeo.disc(), new THREE.MeshBasicMaterial({ map: vfxTex.warnFill(), transparent: true, depthWrite: false, opacity: 0.5 })); fill.rotation.x = -Math.PI / 2; fill.position.y = 0.13; g.add(fill);
			const ring = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: vfxTex.warnRing(), transparent: true, depthWrite: false })); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.15; g.add(ring);
			const beam = new THREE.Mesh(vfxGeo.beam(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, opacity: 0 })); beam.visible = false; g.add(beam);
			parent.add(g); this.list.push({ g, fill, ring, beam, col: '' });
		}
	}
	begin() { this.i = 0; }
	// k ∈ [0, 1]: cuánto se ha llenado; t: reloj (s); beamH: alto de la columna (0 = sin columna).
	put(x, z, r, k, color, t, beamH) {
		const M = this.list[this.i++];
		if (!M) return null;
		M.g.visible = true; M.g.position.set(x, 0, z);
		if (M.col !== color) { M.col = color; M.fill.material.color.set(color); M.ring.material.color.set(color); M.beam.material.color.set(color); }
		const pulse = Math.abs(Math.sin(t * (5 + k * 12)));
		M.ring.scale.setScalar(r * 2.3 * (1 + 0.05 * pulse)); M.ring.rotation.z = t * 0.9;
		M.ring.material.opacity = 0.65 + 0.35 * pulse;
		M.fill.scale.setScalar(Math.max(0.04, r * k)); M.fill.material.opacity = 0.35 + 0.35 * k;
		M.beam.visible = !!beamH;
		if (beamH) { M.beam.scale.set(0.5 + k * 0.5, beamH, 0.5 + k * 0.5); M.beam.material.opacity = (0.18 + 0.4 * k) * (0.7 + 0.3 * pulse); }
		return M;
	}
	end() { for (; this.i < this.list.length; this.i++) this.list[this.i].g.visible = false; }
}

// Rayos (pool): cinta de dos caras orientada a la cámara que sigue un zigzag (puente browniano del cielo al suelo, así
// siempre acaba en el punto exacto) con ramas que se afinan. Parpadea como un rayo de verdad (golpe, apagón, re-golpe
// con otro zigzag y desvanecido). Una sola malla por rayo.
class VfxBolts {
	constructor(parent, n) {
		const B = VFX.Bolt;
		this.T = B.trunk; this.BP = B.branchPts; this.NB = B.branches;
		this.P = this.T + 1 + this.NB * (this.BP + 1);
		const idx = [], quad = (a) => idx.push(a * 2, a * 2 + 1, a * 2 + 2, a * 2 + 1, a * 2 + 3, a * 2 + 2);
		this.start = new Int16Array(this.P); this.end = new Int16Array(this.P);
		for (let i = 0; i <= this.T; i++) { this.start[i] = 0; this.end[i] = this.T; if (i < this.T) quad(i); }
		for (let b = 0; b < this.NB; b++) { const s = this.T + 1 + b * (this.BP + 1); for (let j = 0; j <= this.BP; j++) { this.start[s + j] = s; this.end[s + j] = s + this.BP; if (j < this.BP) quad(s + j); } }
		this.walk = new Float32Array((this.T + 1) * 2);
		this.list = [];
		for (let k = 0; k < n; k++) {
			const g = new THREE.BufferGeometry(), pos = new Float32Array(this.P * 6), uv = new Float32Array(this.P * 4);
			for (let i = 0; i < this.P; i++) { uv[i * 4 + 2] = 1; }
			g.setAttribute('position', new THREE.BufferAttribute(pos, 3).setUsage(THREE.DynamicDrawUsage));
			g.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); g.setIndex(idx);
			const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ map: vfxTex.bolt('#8fb8ff'), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }));
			m.frustumCulled = false; m.visible = false; m.name = 'PH_Rayo'; m.renderOrder = 5; parent.add(m);
			this.list.push({ m, pos, pts: new Float32Array(this.P * 3), w: new Float32Array(this.P), age: 0, life: 0, re: false, x0: 0, y0: 0, z0: 0, x1: 0, z1: 0, width: 1 });
		}
	}
	path(b) {
		const B = VFX.Bolt, T = this.T, P = b.pts, W = b.w, Wk = this.walk, rnd = Math.random, len = b.y0;
		let wx = 0, wz = 0;
		for (let i = 0; i <= T; i++) { Wk[i * 2] = wx; Wk[i * 2 + 1] = wz; const s = B.wander * (len / B.top) * (1.4 - (i / T) * 0.6); wx += (rnd() - 0.5) * 2 * s; wz += (rnd() - 0.5) * 2 * s; }
		const ex = Wk[T * 2], ez = Wk[T * 2 + 1];
		for (let i = 0; i <= T; i++) {
			const k = i / T;
			P[i * 3] = lerp(b.x0, b.x1, k) + Wk[i * 2] - ex * k; P[i * 3 + 1] = lerp(b.y0, 0.15, k); P[i * 3 + 2] = lerp(b.z0, b.z1, k) + Wk[i * 2 + 1] - ez * k;
			W[i] = b.width * lerp(1, 0.7, k);
		}
		for (let n = 0; n < this.NB; n++) {
			const s0 = this.T + 1 + n * (this.BP + 1), at = Math.floor(T * (0.15 + rnd() * 0.55)), a = rnd() * TWO_PI, L = len * (0.12 + rnd() * 0.14), dx = Math.cos(a) * 0.75, dz = Math.sin(a) * 0.75, dy = -(0.55 + rnd() * 0.4);
			for (let j = 0; j <= this.BP; j++) {
				const kk = j / this.BP, jit = j ? L * 0.09 : 0;
				P[(s0 + j) * 3] = P[at * 3] + dx * L * kk + (rnd() - 0.5) * jit; P[(s0 + j) * 3 + 1] = Math.max(0.3, P[at * 3 + 1] + dy * L * kk); P[(s0 + j) * 3 + 2] = P[at * 3 + 2] + dz * L * kk + (rnd() - 0.5) * jit;
				W[s0 + j] = VFX.Bolt.branchWidth * (b.width / B.width) * (1 - kk * 0.85);
			}
		}
	}
	// Lanza un rayo de (x0, y0, z0) a (x1, 0, z1); glow = color del resplandor; k = escala del ancho.
	fire(x0, y0, z0, x1, z1, glow, k) {
		let b = null;
		for (const q of this.list) if (q.life <= 0) { b = q; break; }
		if (!b) { b = this.list[0]; for (const q of this.list) if (q.age > b.age) b = q; }
		b.x0 = x0; b.y0 = y0; b.z0 = z0; b.x1 = x1; b.z1 = z1; b.width = VFX.Bolt.width * (k || 1);
		b.age = 0; b.life = VFX.Bolt.life; b.re = false;
		const tex = vfxTex.bolt(glow || '#8fb8ff');
		if (b.m.material.map !== tex) { b.m.material.map = tex; b.m.material.needsUpdate = true; }
		this.path(b); b.m.visible = true;
		return b;
	}
	update(dt, cam) {
		const cx = cam.x, cy = cam.y, cz = cam.z;
		for (const b of this.list) {
			if (b.life <= 0) continue;
			b.age += dt;
			if (b.age >= b.life) { b.life = 0; b.m.visible = false; continue; }
			const e = b.age, L = b.life, R = VFX.Bolt.restrike;
			if (!b.re && e > R) { b.re = true; this.path(b); }
			b.m.material.opacity = e < R * 0.55 ? 1 : e < R ? 0.28 : e < R * 2 ? 1 : Math.max(0, 1 - (e - R * 2) / (L - R * 2));
			const P = b.pts, pos = b.pos;
			for (let i = 0; i < this.P; i++) {
				const i0 = Math.max(this.start[i], i - 1), i1 = Math.min(this.end[i], i + 1);
				const tx = P[i1 * 3] - P[i0 * 3], ty = P[i1 * 3 + 1] - P[i0 * 3 + 1], tz = P[i1 * 3 + 2] - P[i0 * 3 + 2];
				const ox = cx - P[i * 3], oy = cy - P[i * 3 + 1], oz = cz - P[i * 3 + 2];
				let sx = ty * oz - tz * oy, sy = tz * ox - tx * oz, sz = tx * oy - ty * ox;
				const sl = (Math.hypot(sx, sy, sz) || 1) / (b.w[i] / 2); sx /= sl; sy /= sl; sz /= sl;
				pos[i * 6] = P[i * 3] + sx; pos[i * 6 + 1] = P[i * 3 + 1] + sy; pos[i * 6 + 2] = P[i * 3 + 2] + sz;
				pos[i * 6 + 3] = P[i * 3] - sx; pos[i * 6 + 4] = P[i * 3 + 1] - sy; pos[i * 6 + 5] = P[i * 3 + 2] - sz;
			}
			b.m.geometry.attributes.position.needsUpdate = true;
		}
	}
}

Object.assign(View.prototype, {
	// ── Construcción ──────────────────────────────────────────────────
	buildU09(sim) {
		const sc = this.scene, G = new THREE.Group(); sc.add(G);
		const u = this.u9 = { G, cannons: [], evCannons: [], bumpers: [], pads: [], lava: [], belts: [], tramps: [], walls: [], xballs: [], clouds: [], warns: [], bolts: [], stun: new Map(), shields: new Map(), ghost: new Set(), rings: [], art: null, beltTex: null, t: 0 };
		const lite = LOW_END;
		// Cristal sobre las paredes (el balón rebota en él): paneles muy sutiles. [U-12 · P24] El marco es un cordón de hilo
		// crudo tensado (pespunte discontinuo) por arriba y en vertical cada 28 studs.
		const glassH = BF.cageHeight - F.WallHeight, gm = new THREE.MeshBasicMaterial({ color: '#f4ecdc', transparent: true, opacity: 0.04, side: THREE.DoubleSide, depthWrite: false });
		for (const sz of [-1, 1]) {
			const p = new THREE.Mesh(new THREE.PlaneGeometry(2 * HL, glassH), gm); p.position.set(0, F.WallHeight + glassH / 2, sz * HW); G.add(p);
		}
		for (const sx of [-1, 1]) {
			const p = new THREE.Mesh(new THREE.PlaneGeometry(2 * HW, glassH), gm); p.rotation.y = Math.PI / 2; p.position.set(sx * HL, F.WallHeight + glassH / 2, 0); G.add(p);
		}
		const fp = [];
		const top = BF.cageHeight;
		for (const sz of [-1, 1]) fp.push(-HL, top, sz * HW, HL, top, sz * HW);
		for (const sx of [-1, 1]) fp.push(sx * HL, top, -HW, sx * HL, top, HW);
		for (let x = -HL; x <= HL + 0.1; x += 28) for (const sz of [-1, 1]) fp.push(x, F.WallHeight, sz * HW, x, top, sz * HW);
		for (const sx of [-1, 1]) for (const sz of [-1, 1]) fp.push(sx * HL, F.WallHeight, sz * HW, sx * HL, top, sz * HW);
		const fg = new THREE.BufferGeometry(); fg.setAttribute('position', new THREE.BufferAttribute(new Float32Array(fp), 3));
		const cord = new THREE.LineSegments(fg, new THREE.LineDashedMaterial({ color: '#f6e6c4', dashSize: 1.4, gapSize: 0.7, transparent: true, opacity: 0.45 }));
		cord.computeLineDistances(); cord.name = 'PH_Cancha_Cordon'; G.add(cord);
		// Cañones de las esquinas.
		for (const c of sim.features.cannons) u.cannons.push(this.u9Cannon(c, false));
		for (let i = 0; i < 4; i++) { const k = this.u9Cannon({ x: 0, z: 0, r: AEV.Canones.radius }, true); k.g.visible = false; u.evCannons.push(k); }
		// [U-12 · P24] Setas de fieltro con lunares cosidos: el sombrero mide exactamente el radio con el que chocan (s.r) y
		// el tallo es un muelle de tela (se lee «rebota»). Materiales propios por seta (se vuelven translúcidas por separado).
		// [U-16] Más volumen y viveza: sombrero abombado (torno) con el borde algo vuelto, lunares de fieltro en relieve (una
		// malla instanciada), tallo de tela con barriga y algo curvado, falda bajo el sombrero y color saturado por estadio.
		// Al golpe: «squash and stretch» (aplasta y estira con rebote) y brillo. El borde del sombrero sigue siendo s.r.
		const SC = VFX.Setas[sim.opts.stadium] || VFX.Setas.Selva, stemTex = telaSpiralTex(TELA.Crudo, '#e9b85c'), gillTex = U9.gills(), bumpRing = U9.ring((FF.Bumpers.radius + 0.3) / (FF.Bumpers.radius + 1.1));
		const capProf = [[0, 1], [0.28, 0.98], [0.52, 0.9], [0.72, 0.74], [0.87, 0.52], [0.97, 0.27], [1, 0.1], [0.97, 0], [0.88, -0.02]];
		const dotGeo = new THREE.SphereGeometry(1, lite ? 6 : 8, lite ? 4 : 5), dotMat = lamb(SC[1], { emissive: SC[2], emissiveIntensity: SC[3] });
		for (const s of sim.features.bumpers) {
			const g = new THREE.Group(); g.name = 'PH_Cancha_Seta'; g.position.set(s.x, 0, s.z);
			const body = new THREE.Group(); g.add(body);
			const sh = 2.7, capH = s.r * 0.78, seg = lite ? 14 : 20;
			// Tallo: barriga suave y un poco de curva (se mueve con el muelle del golpe).
			const stemGeo = new THREE.LatheGeometry([[0.5, 0], [0.56, 0.14], [0.54, 0.42], [0.46, 0.74], [0.44, 0.94], [0.5, 1.02]].map(([x, y]) => new THREE.Vector2(x * s.r, y * sh)), lite ? 10 : 14);
			const sp = stemGeo.attributes.position; for (let i = 0; i < sp.count; i++) { const k = 1 - sp.getY(i) / sh; sp.setX(i, sp.getX(i) - 0.4 * k * k); } // el pie se va de lado; arriba, centrado stemGeo.computeVertexNormals();
			telaUV(stemGeo, 1, 3);
			const stem = new THREE.Mesh(stemGeo, lamb('#ffffff', { map: stemTex })); stem.castShadow = true; body.add(stem);
			const skirt = new THREE.Mesh(new THREE.TorusGeometry(s.r * 0.5, 0.22, 4, lite ? 12 : 16), lamb(TELA.Crudo, { map: fabricTex('punto') })); skirt.rotation.x = Math.PI / 2; skirt.position.set(0, sh * 0.78, 0); body.add(skirt);
			const capG = new THREE.Group(); capG.position.set(0, sh - 0.15, 0); body.add(capG);
			const capGeo = new THREE.LatheGeometry(capProf.map(([x, y]) => new THREE.Vector2(x * s.r, y * capH)), seg);
			const cap = new THREE.Mesh(capGeo, new THREE.MeshToonMaterial({ map: vfxTex.cap(SC[0]), gradientMap: TOON_GRAD, emissive: SC[2], emissiveIntensity: 0, side: THREE.DoubleSide })); cap.castShadow = true; capG.add(cap);
			const gills = new THREE.Mesh(new THREE.CircleGeometry(s.r * 0.9, seg), lamb('#ffffff', { map: gillTex })); gills.rotation.x = Math.PI / 2; gills.position.y = 0.01; capG.add(gills);
			// Lunares en relieve: uno arriba y dos coronas, cada uno tumbado sobre la superficie del sombrero.
			const spots = [[0.05, 0, 0.2]];
			for (let i = 0; i < 5; i++) spots.push([0.42, (i / 5) * TWO_PI + 0.3, 0.17]);
			for (let i = 0; i < (lite ? 6 : 8); i++) spots.push([0.75, (i / (lite ? 6 : 8)) * TWO_PI, 0.14]);
			const dots = new THREE.InstancedMesh(dotGeo, dotMat, spots.length), o = new THREE.Object3D(), up = new THREE.Vector3(0, 1, 0), nrm = new THREE.Vector3();
			spots.forEach(([u0, a, sz], i) => {
				const f = u0 * (capProf.length - 3), j = Math.min(capProf.length - 4, Math.floor(f)), t = f - j, p0 = capProf[j], p1 = capProf[j + 1];
				const rx = lerp(p0[0], p1[0], t) * s.r, ry = lerp(p0[1], p1[1], t) * capH, dx = (p1[0] - p0[0]) * s.r, dy = (p1[1] - p0[1]) * capH;
				nrm.set(-dy * Math.sin(a), dx, -dy * Math.cos(a)).normalize(); if (nrm.y < 0) nrm.negate();
				if (u0 < 0.1) nrm.set(0, 1, 0);
				o.position.set(rx * Math.sin(a), ry, rx * Math.cos(a)); o.quaternion.setFromUnitVectors(up, nrm); o.scale.set(s.r * sz, s.r * 0.06, s.r * sz); o.updateMatrix(); dots.setMatrixAt(i, o.matrix);
			});
			dots.instanceMatrix.needsUpdate = true; capG.add(dots);
			const ring = new THREE.Mesh(new THREE.RingGeometry(s.r + 0.3, s.r + 1.1, 32), U9.glow(SC[2], 0.3)); ring.material.map = bumpRing; ring.rotation.x = -Math.PI / 2; ring.position.y = 0.12; g.add(ring);
			G.add(g); u.bumpers.push({ s, g, body, cap, capG, ring, hit: -9, ph: s.x * 0.37 });
		}
		// [U-12 · P24] Placas de turbo: parches de fieltro con flechas cosidas; el borde del parche es su radio (pd.r).
		const patchTex = U9.patch();
		for (const pd of sim.pads.filter((q) => q.global)) {
			const m = new THREE.Mesh(new THREE.CircleGeometry(pd.r * 1.05, 28), new THREE.MeshBasicMaterial({ map: patchTex, transparent: true, depthWrite: false })); m.name = 'PH_Cancha_Parche'; m.rotation.x = -Math.PI / 2; m.rotation.z = Math.atan2(-pd.x, 0.0001) > 0 ? 0 : Math.PI; m.position.set(pd.x, 0.1, pd.z); G.add(m);
			const halo = new THREE.Mesh(new THREE.CylinderGeometry(pd.r * 1.05, pd.r * 1.05, 2.4, 24, 1, true), U9.glow('#3fd8ff', 0.16)); halo.position.set(pd.x, 1.2, pd.z); G.add(halo);
			u.pads.push({ m, halo, pd });
		}
		// [U-12 · P24] Artefacto: ovillo mágico de lana atravesado por dos agujas de tejer, con su icono, un halo y una columna de luz.
		{
			const g = new THREE.Group(); g.visible = false; g.name = 'PH_Cancha_Ovillo';
			const glowMat = { emissive: '#7a3cff', emissiveIntensity: 0.35 };
			const gem = new THREE.Mesh(new THREE.SphereGeometry(1.6, lite ? 12 : 16, lite ? 8 : 12), lamb('#ffffff', Object.assign({ map: U9.yarn('#b07cff') }, glowMat))); gem.position.y = 4.2; g.add(gem);
			const wrap = lamb('#e6d4ff', glowMat), wrapGeo = new THREE.TorusGeometry(1.63, 0.1, 4, lite ? 16 : 24);
			for (let k = 0; k < 3; k++) { const w = new THREE.Mesh(wrapGeo, wrap); w.rotation.set(k * 1.05 + 0.3, k * 0.8, 0); gem.add(w); }
			const needle = lamb('#d9dde6'), knob = lamb(BRAND.AmarilloBoton), nGeo = new THREE.CylinderGeometry(0.1, 0.1, 4.8, 5), kGeo = new THREE.SphereGeometry(0.28, 6, 4);
			for (const [rx, rz] of [[0.5, 0.7], [-0.4, -0.6]]) { const n = new THREE.Mesh(nGeo, needle); n.rotation.set(rx, 0, rz); const kn = new THREE.Mesh(kGeo, knob); kn.position.y = 2.4; n.add(kn); gem.add(n); }
			const tail = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([new THREE.Vector3(1.5, -0.5, 0.3), new THREE.Vector3(2.3, -1.2, 0.8), new THREE.Vector3(2.0, -2.2, 1.6), new THREE.Vector3(2.6, -3.2, 1.9)]), 10, 0.09, 4), wrap); gem.add(tail);
			const halo = new THREE.Mesh(new THREE.SphereGeometry(2.6, 18, 12), U9.glow('#b07cff', 0.14)); halo.position.y = 4.2; g.add(halo); // halo suave: que se vea la lana
			const beam = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 2.2, 60, 16, 1, true), U9.glow('#d0b0ff', 0.13)); beam.position.y = 30; g.add(beam);
			const ring = new THREE.Mesh(new THREE.RingGeometry(ART.Radius, ART.Radius + 0.8, 32), U9.glow('#e6d4ff', 0.6)); ring.material.map = U9.ring(ART.Radius / (ART.Radius + 0.8)); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.15; g.add(ring);
			const icon = new THREE.Sprite(new THREE.SpriteMaterial({ map: U9.text('⛈'), depthWrite: false })); icon.scale.set(4.2, 4.2, 1); icon.position.y = 8.4; g.add(icon);
			G.add(g); u.art = { g, gem, halo, beam, ring, icon, name: null };
		}
		// [U-12 · P24] Charcos de lava de fieltro (pool): el borde del charco es su radio (lo que se ve quema).
		// [U-16] Lava de verdad: corteza oscura agrietada con grietas incandescentes que laten (shader), piedras en el borde,
		// burbujas que revientan, humo y calor. Lo que se ve sigue sin pasar del radio.
		for (let i = 0; i < VFX.Lava.pools; i++) u.lava.push(this.vfxLavaPool(G, i));
		// [U-12 · P24] Cintas transportadoras como cinta métrica de costurera (pool); 8 px por stud en los dos ejes.
		u.beltTex = U9.belt();
		for (let i = 0; i < 4; i++) { const m = new THREE.Mesh(new THREE.PlaneGeometry(16, 2 * HW), new THREE.MeshBasicMaterial({ map: u.beltTex.clone(), transparent: true, opacity: 0.92, depthWrite: false })); m.name = 'PH_Cancha_CintaMetrica'; m.material.map.needsUpdate = true; m.material.map.repeat.set(1, (2 * HW) / U9.beltTile); m.rotation.x = -Math.PI / 2; m.position.y = 0.08; m.visible = false; G.add(m); u.belts.push(m); }
		// Trampolines (bastidores de bordar), muros del portero (cortina de organza) y balones extra (pools).
		const hoopTex = U9.hoop(), wood = lamb('#c99a5e', { side: THREE.DoubleSide }), R0 = AB.Trampolin.radius;
		for (let i = 0; i < 6; i++) {
			const g = new THREE.Group(); g.visible = false; g.name = 'PH_Cancha_Bastidor';
			const base = new THREE.Mesh(new THREE.CylinderGeometry(R0, R0 * 1.04, 0.7, lite ? 18 : 24, 1, true), wood); base.position.y = 0.35; g.add(base);
			const rim = new THREE.Mesh(new THREE.TorusGeometry(R0, 0.26, 5, lite ? 18 : 24), wood); rim.rotation.x = Math.PI / 2; rim.position.y = 0.72; g.add(rim);
			const clasp = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.9, 0.9), lamb('#e0b04a')); clasp.position.set(R0 + 0.3, 0.55, 0); g.add(clasp);
			const pad = new THREE.Mesh(new THREE.CylinderGeometry(R0 * 0.94, R0 * 0.94, 0.2, lite ? 18 : 24), lamb('#ffffff', { map: hoopTex, emissive: '#ff4fa3', emissiveIntensity: 0.15 })); pad.position.y = 0.8; g.add(pad);
			G.add(g); u.tramps.push({ g, pad });
		}
		const orgTex = U9.organza();
		for (let i = 0; i < 2; i++) { const m = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial({ map: orgTex, transparent: true, opacity: 0.8, depthWrite: false, side: THREE.DoubleSide })); m.name = 'PH_Cancha_Organza'; m.visible = false; G.add(m); u.walls.push(m); }
		for (let i = 0; i < 2; i++) {
			const m = new THREE.Mesh(new THREE.SphereGeometry(1, 24, 16), this.ballMesh.material.clone()); m.material.emissive = new THREE.Color('#3fd8ff'); m.material.emissiveIntensity = 0.35; m.castShadow = true; m.visible = false; G.add(m);
			const halo = new THREE.Mesh(new THREE.SphereGeometry(1.35, 16, 10), U9.glow('#3fd8ff', 0.25)); m.add(halo);
			u.xballs.push(m);
		}
		// Nubes de tormenta, avisos de rayo y rayos (pools).
		// [U-16] Nubes de guata (las que siguen al balón con la tormenta del artefacto o de la habilidad, y nubes grandes del
		// cielo para el modo Tormenta y los peligros de rayos), marcas de aviso que se llenan, rayos ramificados, marcas
		// chamuscadas y el destello (una luz puntual breve que ilumina la escena y aclara el cielo).
		const CL = VFX.Cloud;
		for (let i = 0; i < CL.n + CL.skyN; i++) u.clouds.push(this.vfxCloud(G, i, i >= CL.n));
		u.marks = new VfxMarks(G, VFX.Marks, 'PH_Cancha_MarcaAviso');
		u.boltFx = new VfxBolts(G, VFX.Bolt.pool);
		u.scorch = [];
		for (let i = 0; i < VFX.Scorch.n; i++) { const m = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: vfxTex.scorch(), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -1 })); m.name = 'PH_Cancha_Chamuscado'; m.rotation.x = -Math.PI / 2; m.position.y = 0.11 + i * 0.002; m.visible = false; G.add(m); u.scorch.push({ m, life: 0 }); }
		u.flashL = new THREE.PointLight(VFX.Flash.color, 0, VFX.Flash.dist); u.flashL.position.y = VFX.Flash.y; G.add(u.flashL);
		u.flash = 0; u.dim = 0; u.skyHz = -1; u.skyNext = 0; u.lit = false;
		u.sky0 = sc.background && sc.background.isColor ? sc.background.clone() : null; u.fog0 = sc.fog ? sc.fog.color.clone() : null;
		u.hemi = sc.children.find((o) => o.isHemisphereLight) || null; u.hemi0 = u.hemi ? u.hemi.intensity : 0; u.sun0 = this.sun ? this.sun.intensity : 0;
		u.stormSky = new THREE.Color(VFX.Storm.sky); u.white = new THREE.Color('#ffffff');
		this.u9BuildBands(); // [U-16] bandas de goma del fondo y onda del techo
		// Ondas (patadas, rebotes, terremotos, cañones).
		for (let i = 0; i < 12; i++) { const m = new THREE.Mesh(new THREE.RingGeometry(0.8, 1, 40), U9.glow('#ffffff', 0.8)); m.visible = false; G.add(m); u.rings.push({ m, life: 0, dur: 0.4, r0: 1, r1: 6 }); }
		// Pase apuntado: punto de caída.
		this.aimRing = new THREE.Group(); this.aimRing.visible = false;
		const ar = new THREE.Mesh(new THREE.RingGeometry(2.6, 3.3, 36), new THREE.MeshBasicMaterial({ color: '#ffc23c', transparent: true, opacity: 0.95, side: THREE.DoubleSide, depthWrite: false })); ar.rotation.x = -Math.PI / 2;
		const ad = new THREE.Mesh(new THREE.CircleGeometry(2.6, 36), new THREE.MeshBasicMaterial({ color: '#ffc23c', transparent: true, opacity: 0.22, depthWrite: false })); ad.rotation.x = -Math.PI / 2;
		const ax = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 6, 6), new THREE.MeshBasicMaterial({ color: '#ffc23c', transparent: true, opacity: 0.6 })); ax.position.y = 3;
		this.aimRing.add(ar, ad, ax); this.aimRing.position.y = 0.16; sc.add(this.aimRing); this.aimRingParts = [ar, ad, ax];
		// Halo del balón caliente.
		this.hotHalo = new THREE.Mesh(new THREE.SphereGeometry(1, 18, 12), U9.glow('#ff4a10', 0)); sc.add(this.hotHalo);
		this.buildReadability(sim);
		// Hielo (modo): una capa brillante sobre el césped.
		this.iceSheet = new THREE.Mesh(new THREE.PlaneGeometry(2 * HL, 2 * HW), new THREE.MeshBasicMaterial({ color: '#cfefff', transparent: true, opacity: 0, depthWrite: false })); this.iceSheet.rotation.x = -Math.PI / 2; this.iceSheet.position.y = 0.06; sc.add(this.iceSheet);
	},
	// [U-12 · P24] Cañón de fuelle de tela (lámina REF-19): tambor de madera del radio que dispara (c.r) con aro de latón y
	// botón, fuelle de fieltro en acordeón (verde fieltro; morado en el modo Cañones) y boca de latón con rejilla. [U-17 ·
	// auditoría] Antes a rayas rojas y crema: el patrón «Rayas» de Tomate en mitad del campo. Mismo contrato:
	// { g, pivot, barrel, glow, c, kick } (updateU09 hunde el pivote al disparar y hace latir el anillo de puntadas).
	// [U-16] Más 3D y vistoso: dos ruedas de madera con radios, fuelle a rayas de fieltro con aros de latón, mecha con
	// chispa cuando está listo, boca que brilla por dentro y el fuelle que se aplasta al disparar. Mira siempre hacia donde
	// dispara (cambia de sitio: lo mueven otros sistemas) y aparece/desaparece con una animación. Contrato ampliado:
	// { g, body, yaw, pivot, barrel, glow, mouthGlow, spark, c, kick, vis, move }.
	u9Cannon(c, ev) {
		const u = this.u9, lite = LOW_END, R = c.r;
		const T = u.cannonTex || (u.cannonTex = { grille: U9.grille(), ring: U9.ring(R / (R + 0.9)), btn: telaTex('botonCanon', 64, 64, (g, w) => { g.fillStyle = '#b07a44'; g.fillRect(0, 0, w, w); telaButton(g, w / 2, w / 2, w * 0.46, BRAND.AmarilloBoton, TELA.Ocre); }) });
		const g = new THREE.Group(); g.name = 'PH_Cancha_CanonFuelle'; g.position.set(c.x, 0, c.z);
		const body = new THREE.Group(); g.add(body);
		const brass = lamb('#d8a840', { emissive: '#ffb000', emissiveIntensity: 0.12 });
		const base = new THREE.Mesh(new THREE.CylinderGeometry(R * 0.95, R, 1.2, lite ? 14 : 20), cloth('#b07a44', 'lona')); base.position.y = 0.6; base.castShadow = true; body.add(base);
		const ring = new THREE.Mesh(new THREE.TorusGeometry(R * 0.92, 0.25, 4, lite ? 14 : 20), brass); ring.rotation.x = Math.PI / 2; ring.position.y = 1.25; body.add(ring);
		const yaw = new THREE.Group(); yaw.position.y = 1.25; body.add(yaw);
		// Ruedas a los lados (eje a lo largo de z local): llanta de madera y disco de radios con su botón.
		const wr = R * 0.62, rim = lamb('#7a5236'), disc = lamb('#ffffff', { map: vfxTex.spokes(), alphaTest: 0.5, side: THREE.DoubleSide });
		for (const sz of [-1, 1]) {
			const w = new THREE.Group(); w.position.set(-R * 0.2, wr - 1.25, sz * (R + 0.2)); yaw.add(w);
			const t = new THREE.Mesh(new THREE.TorusGeometry(wr, 0.26, 5, lite ? 14 : 18), rim); t.castShadow = true; w.add(t);
			const d = new THREE.Mesh(new THREE.CircleGeometry(wr * 0.95, lite ? 12 : 16), disc); w.add(d);
		}
		const pivot = new THREE.Group(); pivot.position.y = 0.35; yaw.add(pivot);
		const barrel = new THREE.Mesh(U9.bellowsGeo(R * 0.62, R * 1.8, lite ? 4 : 6, lite ? 10 : 14), cloth('#ffffff', 'fieltro', { map: vfxTex.stripes(ev ? '#8a3cff' : BRAND.VerdeFieltro, ev ? '#f2c040' : '#ecd9b8'), side: THREE.DoubleSide }));
		barrel.geometry.translate(0, R * 0.9, 0); barrel.castShadow = true; pivot.add(barrel);
		for (const [y, s] of [[0.15, 1.12], [1.0, 0.96]]) { const b = new THREE.Mesh(new THREE.TorusGeometry(R * 0.62 * s, 0.2, 4, lite ? 12 : 16), brass); b.rotation.x = Math.PI / 2; b.position.y = R * y; barrel.add(b); }
		const mouth = new THREE.Mesh(new THREE.CylinderGeometry(R * 0.6, R * 0.66, R * 0.45, lite ? 12 : 16, 1, true), lamb('#e0b04a', { side: THREE.DoubleSide })); mouth.position.y = R * 2.05; pivot.add(mouth);
		const lip = new THREE.Mesh(new THREE.TorusGeometry(R * 0.6, 0.26, 4, lite ? 12 : 16), brass); lip.rotation.x = Math.PI / 2; lip.position.y = R * 2.28; pivot.add(lip);
		const grille = new THREE.Mesh(new THREE.CircleGeometry(R * 0.58, lite ? 12 : 16), lamb('#ffffff', { map: T.grille })); grille.rotation.x = -Math.PI / 2; grille.position.y = R * 2.12; pivot.add(grille);
		const mouthGlow = new THREE.Mesh(vfxGeo.disc(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), color: '#ffb040', transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending })); mouthGlow.rotation.x = -Math.PI / 2; mouthGlow.position.y = R * 2.2; mouthGlow.scale.setScalar(R * 0.9); pivot.add(mouthGlow);
		// Mecha detrás, con su chispa (sprite) cuando el cañón está listo.
		const fuse = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([new THREE.Vector3(-R * 0.6, R * 0.35, 0), new THREE.Vector3(-R * 0.95, R * 0.55, 0.2), new THREE.Vector3(-R * 1.05, R * 0.95, -0.1)]), 6, 0.1, 4), lamb('#3a2a1a')); pivot.add(fuse);
		const spark = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: '#ffd040', transparent: true, depthWrite: false, blending: THREE.AdditiveBlending })); spark.position.set(-R * 1.05, R * 0.98, -0.1); spark.scale.setScalar(1.4); pivot.add(spark);
		pivot.rotation.z = -VFX.Canon.tilt; // inclinado hacia +x local (yaw apunta +x local hacia donde dispara)
		const btn = new THREE.Mesh(new THREE.CylinderGeometry(0.5, 0.5, 0.22, 12), lamb('#ffffff', { map: T.btn })); btn.rotation.z = Math.PI / 2; btn.position.set(R * 0.98 + 0.05, -0.63, 0); yaw.add(btn);
		const glow = new THREE.Mesh(new THREE.RingGeometry(R, R + 0.9, 32), U9.glow('#ffc23c', 0.5)); glow.material.map = T.ring; glow.rotation.x = -Math.PI / 2; glow.position.y = 0.12; g.add(glow);
		u.G.add(g);
		const k = { g, body, yaw, pivot, barrel, glow, mouthGlow, spark, c, kick: 0, vis: ev ? 0 : 1, move: null };
		this.vfxAimCannon(k, c);
		return k;
	},
	// Apunta el cañón (yaw) hacia donde lanza el simulador: al campo contrario (04c_u09.js).
	vfxAimCannon(k, c) {
		const tx = -Math.sign(c.x || 1) * HL * FF.Cannons.reach, tz = c.z * 0.25;
		k.yaw.rotation.y = Math.atan2(-(tz - c.z), tx - c.x);
	},
	// Sigue al cañón cada fotograma: deriva suave; si salta de sitio, se esconde girando, se teletransporta y sale con un
	// bote (soplo de algodón y anillo); con alpha (fase de las setas: deshilarse/coserse) escala con ella. want = 0 lo esconde.
	vfxCannonTick(k, c, want, dt, t, ready) {
		const V = VFX.Canon, sim = this.sim;
		if (c) {
			k.c = c;
			const far = hyp(k.g.position.x - c.x, k.g.position.z - c.z) > V.jump;
			if (far && !k.move && k.vis > 0.05) k.move = { t: 0, done: false }; // salto a la vista: se esconde y sale en el sitio nuevo
			else if (far && !k.move && k.seen) { this.u9Ring(c.x, 0.3, c.z, '#ffc23c', 1, c.r * 3, 0.45); if (this.puff) this.puff(c.x, 1, c.z, 8, 2.5, 4, 1.6); } // ya escondido (fase de las setas): solo el soplo
			if (!k.move) { k.g.position.x = c.x; k.g.position.z = c.z; }
			k.seen = true;
			if (c.hopTo && c.phase !== 'Cosiendo' && this.u9.marks) this.u9.marks.put(c.hopTo.x, c.hopTo.z, c.r, clamp(1 - (c.alpha === undefined ? 1 : c.alpha), 0.15, 1), '#ffc23c', t, 0);
		}
		let ms = 1;
		if (k.move) {
			const m = k.move; m.t += dt;
			if (m.t < V.out) { ms = 1 - clamp(m.t / V.out, 0, 1); k.body.rotation.y += dt * 14; }
			else {
				if (!m.done) { m.done = true; if (k.c) { k.g.position.x = k.c.x; k.g.position.z = k.c.z; } this.u9Ring(k.g.position.x, 0.3, k.g.position.z, '#ffc23c', 1, k.c ? k.c.r * 3 : 8, 0.45); if (this.puff) this.puff(k.g.position.x, 1, k.g.position.z, 10, 2.5, 4, 1.8); }
				const f = clamp((m.t - V.out) / V.in, 0, 1); ms = backOut(f); k.body.rotation.y *= Math.exp(-dt * 10);
				if (f >= 1) k.move = null;
			}
		} else k.body.rotation.y *= Math.exp(-dt * 10);
		const up = want >= k.vis;
		k.vis = up ? Math.min(want, k.vis + dt * V.show) : Math.max(want, k.vis - dt * V.show);
		const s = (up ? backOut(k.vis) : k.vis) * ms; // aparece con un bote; se va encogiendo
		k.g.visible = s > 0.01;
		if (!k.g.visible) return;
		k.body.scale.setScalar(Math.max(0.01, s)); k.glow.scale.setScalar(Math.max(0.01, s));
		if (k.c) this.vfxAimCannon(k, k.c);
		k.kick = Math.max(0, k.kick - dt * 3);
		const sq = Math.sin(k.kick * Math.PI) * 0.35; // el fuelle se aplasta y vuelve
		k.pivot.position.y = 0.35 - k.kick * 0.6; k.barrel.scale.set(1 + sq * 0.5, 1 - sq, 1 + sq * 0.5);
		k.glow.material.opacity = ready ? 0.35 + 0.25 * Math.sin(t * 5) : 0.1;
		k.mouthGlow.material.opacity = ready ? 0.35 + 0.3 * Math.abs(Math.sin(t * 4)) : k.kick * 0.9;
		k.spark.visible = ready; if (ready) k.spark.scale.setScalar(1 + 0.6 * Math.random());
		void sim;
	},

	// ── Cada fotograma ─────────────────────────────────────────────────
	updateU09(dt) {
		const u = this.u9, sim = this.sim;
		if (!u) return;
		u.t += dt;
		const t = u.t;
		if (u.marks) u.marks.begin(); // [U-16] marcas de aviso de este fotograma (rayos y cañones que saltan)
		// Cañones: siguen su sitio (cambian de lugar), apuntan, retroceden al disparar y laten cuando están listos.
		u.cannons.forEach((k, i) => { const c = sim.features.cannons[i]; this.vfxCannonTick(k, c, c ? (c.alpha === undefined ? 1 : c.alpha) : 0, dt, t, !!c && sim.t >= c.cd && c.solid !== false); });
		u.evCannons.forEach((k, i) => { const c = sim.evCannons[i]; this.vfxCannonTick(k, c || null, c ? 1 : 0, dt, t, !!c && sim.t >= c.cd); });
		const cp = this.camera.position;
		for (const b of u.bumpers) {
			// [U-16] Golpe: aplasta y estira con rebote amortiguado; respira un poco en reposo.
			const e = t - b.hit, k = clamp(1 - e / 0.35, 0, 1), sq = e < 0.9 ? Math.exp(-e * 6) * Math.cos(e * 22) : 0;
			b.cap.material.emissiveIntensity = k * 0.9; b.ring.material.opacity = 0.18 + k * 0.6 + 0.06 * Math.sin(t * 4);
			b.body.scale.set(1 + sq * 0.2, 1 - sq * 0.3 + 0.02 * Math.sin(t * 2.2 + b.ph), 1 + sq * 0.2);
			b.capG.rotation.z = sq * 0.08 * Math.sin(e * 9);
			// Si la seta queda entre la cámara y la acción, se vuelve translúcida para no tapar.
			const near = hyp(cp.x - b.s.x, cp.z - b.s.z) < 22;
			if (near !== !!b.faded) { b.faded = near; b.g.traverse((o) => { if (o.material && o !== b.ring) { o.material.transparent = near; o.material.opacity = near ? 0.25 : 1; o.material.needsUpdate = true; } }); }
		}
		for (const p of u.pads) { p.halo.material.opacity = 0.05 + 0.04 * Math.sin(t * 6 + p.pd.x); p.m.position.y = 0.1 + 0.02 * Math.sin(t * 8); } // [U-16] halo más discreto: el campo se lee mejor
		// Artefacto.
		const it = sim.art && sim.art.item, A = u.art;
		A.g.visible = !!it;
		if (it) {
			if (A.name !== it.name) { A.name = it.name; A.icon.material.map = U9.text(ART.List[it.name].icon); A.icon.material.needsUpdate = true; }
			A.g.position.set(it.x, 0, it.z);
			A.gem.rotation.y += dt * 1.8; A.gem.rotation.x += dt * 0.7; A.gem.position.y = 4.2 + Math.sin(t * 2.4) * 0.6;
			A.halo.position.y = A.gem.position.y; A.halo.scale.setScalar(1 + Math.sin(t * 6) * 0.1);
			const left = it.until - sim.t; A.g.scale.setScalar(left < 3 ? 0.6 + 0.4 * Math.abs(Math.sin(t * 8)) : 1);
			A.ring.rotation.z += dt; A.icon.position.y = 8.4 + Math.sin(t * 2.4) * 0.4;
			if (this.parts && Math.random() < dt * 12) this.parts.spawn({ x: it.x + (Math.random() - 0.5) * 3, y: 1, z: it.z + (Math.random() - 0.5) * 3, vy: 5 + Math.random() * 4, life: 0.9, size: 0.35, color: '#e2c8ff', geo: 'star', add: true, grav: -1, spin: 4 });
		}
		// Lava.
		u.lava.forEach((L, i) => { const p = sim.lava[i]; this.vfxLavaTick(L, p ? p.x : 0, p ? p.z : 0, p ? p.r : 0, !!p, dt, t); });
		// Cintas.
		// [U-12 · P24] Las flechas de la cinta métrica apuntan hacia donde empuja (dir > 0: +z) y avanzan con ella.
		u.belts.forEach((m, i) => { const b = sim.belts[i]; m.visible = !!b; if (b) { m.position.set(b.x, 0.08, 0); m.rotation.z = b.dir > 0 ? Math.PI : 0; m.material.map.offset.y -= (b.speed * dt) / U9.beltTile; } });
		// Hielo.
		const ice = sim.evt && sim.evt.name === 'Hielo';
		this.iceSheet.material.opacity = lerp(this.iceSheet.material.opacity, ice ? 0.32 + 0.05 * Math.sin(t * 3) : 0, 1 - Math.exp(-4 * dt));
		this.iceSheet.visible = this.iceSheet.material.opacity > 0.01;
		// Trampolines y muros.
		u.tramps.forEach((T, i) => { const tr = sim.tramps[i]; T.g.visible = !!tr; if (tr) { T.g.position.set(tr.x, 0, tr.z); T.pad.position.y = 0.8 + Math.max(0, Math.sin(t * 9)) * 0.15; } });
		u.walls.forEach((m, i) => { const w = sim.walls[i]; m.visible = !!w; if (w) { m.position.set(w.x, w.h / 2, w.z); m.scale.set(1.2, w.h, w.hw * 2); m.material.opacity = 0.55 + 0.2 * Math.sin(t * 6) * (w.until - sim.t < 1 ? 1 : 0.3); } });
		// Balones extra.
		u.xballs.forEach((m, i) => { const o = sim.xballs[i]; m.visible = !!o; if (o) { m.position.set(o.x, o.y, o.z); m.scale.setScalar(o.r); const sp = hyp(o.vx, o.vz); if (sp > 0.05) m.rotateOnWorldAxis(new THREE.Vector3(o.vz, 0, -o.vx).normalize(), (sp * dt) / o.r); } });
		// [U-16] Nubes, cielo de tormenta, avisos de rayo que se llenan, rayos, marcas chamuscadas y destello.
		if (u.boltFx) this.vfxStormTick(dt, t);
		if (sim.quake && !this.reduceMotion) this.shake = Math.max(this.shake, 0.08);
		if (u.marks) { for (let i = u.warns.length - 1; i >= 0; i--) { const w = u.warns[i], left = w.until - sim.t; if (left <= 0) { u.warns.splice(i, 1); continue; } u.marks.put(w.x, w.z, w.r, 1 - left / w.dur, '#ffe14a', t, 46); } u.marks.end(); }
		this.u9UpdateBands(dt);
		for (const r of u.rings) { if (r.life <= 0) continue; r.life -= dt; const k = 1 - r.life / r.dur; r.m.scale.setScalar(lerp(r.r0, r.r1, k)); r.m.material.opacity = (1 - k) * r.a; if (r.life <= 0) r.m.visible = false; }
		// Jugadores: aturdidos (estrellas o bloque de hielo), escudo y fantasma.
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			const stunned = sim.isStunned(p);
			let s = u.stun.get(p);
			if (stunned && !s) s = this.u9StunFx(p);
			if (s) {
				const ice2 = p.stunKind === 'hielo';
				s.g.visible = stunned; s.ice.visible = stunned && ice2; s.stars.visible = stunned && !ice2;
				if (stunned) { s.g.position.set(p.x, p.y, p.z); s.stars.rotation.y += dt * 6; }
			}
			const shield = sim.abilityActive(p, 'Escudo');
			let sh = u.shields.get(p);
			if (shield && !sh) { sh = new THREE.Mesh(new THREE.SphereGeometry(AB.Escudo.radius, 28, 18), new THREE.MeshBasicMaterial({ color: C.Teams[p.team].color, transparent: true, opacity: 0.1, depthWrite: false, side: THREE.DoubleSide, wireframe: false })); this.scene.add(sh); u.shields.set(p, sh); }
			if (sh) { sh.visible = shield; if (shield) { sh.position.set(p.x, 0, p.z); sh.material.opacity = 0.08 + 0.05 * Math.sin(t * 5); } }
			const ghost = sim.abilityActive(p, 'Fantasma');
			if (ghost !== u.ghost.has(p)) { this.u9Ghost(m, ghost); if (ghost) u.ghost.add(p); else u.ghost.delete(p); }
			// Embestida, Dash y cohete: estela de velocidad.
			if (this.parts && (sim.abilityActive(p, 'Embestida') || sim.abilityActive(p, 'Dash') || (p.state === 'Lanzado' && !p.catapult)) && Math.random() < dt * 40) this.parts.spawn({ x: p.x, y: p.y + 2 + Math.random() * 2, z: p.z, vx: -p.vx * 0.1, vz: -p.vz * 0.1, life: 0.35, size: 0.9, color: C.Teams[p.team].light || '#ffffff', geo: 'sphere', add: true, alpha: 0.7, grow: 1 });
		}
		// Balón caliente: brilla en rojo los últimos segundos antes de quemar.
		const b = sim.ball;
		const heat = b.holder && b.heldAt !== undefined && sim.playing ? clamp((sim.t - b.heldAt - ((sim.carryMax || BF.carryMax) - BF.carryWarn)) / BF.carryWarn, 0, 1) : 0;
		this.hotHalo.position.copy(this.ballMesh.position); this.hotHalo.scale.setScalar(BR * (1.35 + heat * 0.4 + Math.sin(t * 20) * 0.08 * heat));
		this.hotHalo.material.opacity = heat * 0.55;
		if (heat > 0) { this.ballMesh.material.emissive.set('#ff3a00'); this.ballMesh.material.emissiveIntensity = Math.max(this.ballMesh.material.emissiveIntensity, heat * (0.6 + 0.3 * Math.sin(t * 24))); if (this.parts && Math.random() < heat * dt * 30) this.parts.spawn({ x: b.x, y: b.y + BR, z: b.z, vy: 4, life: 0.5, size: 0.6, color: '#ff8a20', geo: 'flame', add: true, grav: -3 }); }
		if (this.aimRing.visible) { this.aimRingParts[0].rotation.z += dt * 2; this.aimRingParts[1].material.opacity = 0.18 + 0.08 * Math.sin(t * 8); }
		this.updateReadability(dt);
		this.updateCrowd(dt);
	},
	// ── [U-10] Leer el balón y encontrarte siempre ─────────────────────────
	buildReadability(sim) {
		const sc = this.scene, R = this.rd = {};
		const radial = canvasTex(128, 128, (g, w) => { const r = g.createRadialGradient(64, 64, 8, 64, 64, 64); r.addColorStop(0, 'rgba(255,255,255,0)'); r.addColorStop(0.55, 'rgba(255,255,255,0)'); r.addColorStop(0.68, 'rgba(255,255,255,.95)'); r.addColorStop(0.8, 'rgba(255,255,255,.35)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, w, w); });
		// Halo del balón: nunca se ve más pequeño que minBallPixels (a lo lejos sigue siendo fácil de seguir).
		R.halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: radial, color: '#fff6c8', transparent: true, depthWrite: false, depthTest: false, opacity: 0.85 })); R.halo.renderOrder = 998; sc.add(R.halo);
		// Línea de altura (del balón al suelo) y anillo bajo el balón.
		const lg = new THREE.BufferGeometry(); lg.setAttribute('position', new THREE.BufferAttribute(new Float32Array(6), 3));
		R.line = new THREE.Line(lg, new THREE.LineDashedMaterial({ color: '#ffffff', dashSize: 0.8, gapSize: 0.6, transparent: true, opacity: 0.75 })); R.line.frustumCulled = false; sc.add(R.line);
		R.under = new THREE.Mesh(new THREE.RingGeometry(0.85, 1, 36), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.8, depthWrite: false, side: THREE.DoubleSide })); R.under.rotation.x = -Math.PI / 2; sc.add(R.under);
		// Dónde va a caer.
		R.land = new THREE.Group();
		const l1 = new THREE.Mesh(new THREE.RingGeometry(0.78, 1, 40), new THREE.MeshBasicMaterial({ color: '#ffd23c', transparent: true, opacity: 0.9, depthWrite: false, side: THREE.DoubleSide })); l1.rotation.x = -Math.PI / 2;
		const l2 = new THREE.Mesh(new THREE.CircleGeometry(1, 40), new THREE.MeshBasicMaterial({ color: '#ffd23c', transparent: true, opacity: 0.18, depthWrite: false })); l2.rotation.x = -Math.PI / 2;
		const l3 = new THREE.Mesh(new THREE.RingGeometry(0.2, 0.32, 20), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.95, depthWrite: false, side: THREE.DoubleSide })); l3.rotation.x = -Math.PI / 2;
		R.land.add(l1, l2, l3); R.landParts = [l1, l2, l3]; R.land.position.y = 0.13; sc.add(R.land);
		// Al alcance de tu patada: anillo verde alrededor del balón.
		R.kick = new THREE.Mesh(new THREE.TorusGeometry(1, 0.08, 6, 36), new THREE.MeshBasicMaterial({ color: '#5fe08a', transparent: true, opacity: 0.95, depthWrite: false, depthTest: false })); R.kick.renderOrder = 997; sc.add(R.kick);
		// Tu marcador: flecha sobre la cabeza que se ve a través de todo, y flecha en el suelo hacia donde miras.
		const me = sim.human;
		const col = me ? (C.Teams[me.team].light || C.Teams[me.team].color) : '#ffffff';
		R.mark = new THREE.Group();
		const cone = new THREE.Mesh(new THREE.ConeGeometry(0.9, 1.6, 4), new THREE.MeshBasicMaterial({ color: col, depthTest: false, transparent: true })); cone.rotation.x = Math.PI; cone.renderOrder = 999;
		const rim = new THREE.Mesh(new THREE.ConeGeometry(1.15, 2.0, 4), new THREE.MeshBasicMaterial({ color: '#1a1030', depthTest: false, transparent: true })); rim.rotation.x = Math.PI; rim.renderOrder = 998; rim.position.y = 0.12;
		R.mark.add(rim, cone); sc.add(R.mark);
		const arrowShape = new THREE.Shape(); arrowShape.moveTo(0, 1.4); arrowShape.lineTo(0.9, 0); arrowShape.lineTo(0.3, 0.15); arrowShape.lineTo(0, -0.2); arrowShape.lineTo(-0.3, 0.15); arrowShape.lineTo(-0.9, 0); arrowShape.closePath();
		R.face = new THREE.Mesh(new THREE.ShapeGeometry(arrowShape), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.85, depthWrite: false, side: THREE.DoubleSide })); R.face.rotation.x = -Math.PI / 2; sc.add(R.face);
		R.meRing = new THREE.Mesh(new THREE.RingGeometry(2.4, 2.9, 40), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.9, depthWrite: false, side: THREE.DoubleSide })); R.meRing.rotation.x = -Math.PI / 2; sc.add(R.meRing);
		R.mark.visible = false; // la etiqueta «★ Tú» ya te marca (una flecha alta parecía señalar al balón)
		for (const o of [R.face, R.meRing]) o.visible = !!me;
	},
	// Trayectoria del balón (gravedad y frenado del aire) hasta tocar el suelo: punto y tiempo de caída.
	predictLanding(b, sim) {
		let x = b.x, y = b.y, z = b.z, vx = b.vx, vy = b.vy, vz = b.vz, t = 0;
		const g = GRAV * sim.gMul * sim.bm.gravity, k = Math.exp(-BF.damping * sim.bm.damping / 30), dt = 1 / 30;
		while (t < 3) {
			if (!(b.noGravUntil > sim.t + t)) vy -= g * dt;
			x += vx * dt; y += vy * dt; z += vz * dt; vx *= k; vz *= k; t += dt;
			if (Math.abs(z) > HW - BR) { z = Math.sign(z) * (HW - BR); vz = -vz * BF.wallRestitution; }
			if (Math.abs(x) > HL - BR && !inMouth(Math.sign(x), z)) { x = Math.sign(x) * (HL - BR); vx = -vx * BF.endWallRestitution; }
			if (y <= BR && vy < 0) return { x, z, t };
		}
		return null;
	},
	updateReadability(dt) {
		const R = this.rd, sim = this.sim, b = sim.ball, t = this.t;
		if (!R) return;
		const free = !b.holder, h = b.y - BR, cam = this.camera;
		// Halo con tamaño mínimo en pantalla.
		const dCam = cam.position.distanceTo(this.ballMesh.position);
		const perPx = (2 * dCam * Math.tan((cam.fov * RAD) / 2)) / Math.max(1, this.h);
		const size = Math.max(BR * 2.9, ARC.Camera.minBallPixels * perPx * 2.2);
		R.halo.position.copy(this.ballMesh.position); R.halo.scale.set(size, size, 1);
		R.halo.material.opacity = free ? 0.18 + 0.6 * clamp((dCam - 35) / 70, 0, 1) : 0.12; // casi invisible de cerca, muy visible de lejos
		// Línea de altura y anillo bajo el balón.
		const air = free && h > 1.5;
		R.line.visible = air; R.under.visible = free;
		if (air) { const a = R.line.geometry.attributes.position; a.setXYZ(0, b.x, b.y - BR, b.z); a.setXYZ(1, b.x, 0.15, b.z); a.needsUpdate = true; R.line.computeLineDistances(); }
		if (free) { R.under.position.set(b.x, 0.12, b.z); const r = BR * (1.05 + Math.min(h, 30) * 0.05); R.under.scale.set(r, r, 1); R.under.material.opacity = 0.45 + 0.4 * clamp(1 - h / 30, 0, 1); }
		// Dónde va a caer (solo si vuela de verdad).
		let land = null;
		if (ARC.Camera.landingMarker && free && sim.playing && (h > 3 || b.vy > 6)) land = this.predictLanding(b, sim);
		R.land.visible = !!(land && land.t > 0.15);
		if (R.land.visible) {
			R.land.position.set(land.x, 0.13, land.z);
			const r = BR * (1.2 + Math.min(1.4, land.t) * 1.1);
			R.land.scale.set(r, r, r);
			R.landParts[1].material.opacity = 0.12 + 0.12 * Math.abs(Math.sin(t * 6));
		}
		// Al alcance de tu patada.
		const me = sim.human;
		const kick = !!(me && free && sim.state !== 'Presentacion' && sim.kickableBall(me) === b);
		R.kick.visible = kick;
		if (kick) { R.kick.position.copy(this.ballMesh.position); R.kick.lookAt(cam.position); const s2 = BR * (1.45 + 0.08 * Math.sin(t * 14)); R.kick.scale.setScalar(s2); }
		// Tu marcador y hacia dónde miras.
		if (me && R.mark.visible !== undefined) {
			const m = this.models.get(me), base = m ? m.root.position : me;
			R.mark.position.set(base.x, base.y + 10.2 + Math.sin(t * 4) * 0.35, base.z); R.mark.rotation.y += dt * 2.2;
			R.meRing.position.set(me.x, 0.1, me.z); R.meRing.material.opacity = 0.6 + 0.3 * Math.sin(t * 5);
			R.face.visible = me.state === 'Erguido' || me.state === 'Aire';
			R.face.position.set(me.x + me.fx * 3.6, 0.14, me.z + me.fz * 3.6); R.face.rotation.z = Math.atan2(-me.fx, -me.fz);
		}
	},
	// ── [U-16] Lava, nubes, rayos, piedras y bandas de goma ─────────────────────────
	// Charco de lava (pool): disco con el shader de lava, halo de calor en el suelo, columna de calor, piedras en el borde
	// (con el reflejo naranja abajo) y burbujas que crecen y revientan. Lo reutilizan los meteoros de 05o_peligros_fx.js.
	vfxLavaPool(parent, i) {
		const lite = LOW_END, g = new THREE.Group(); g.name = 'PH_Cancha_Lava'; g.visible = false; parent.add(g);
		const mat = vfxLavaMat(1.7 + i * 3.31);
		const disc = new THREE.Mesh(vfxGeo.disc(), mat); disc.rotation.x = -Math.PI / 2; disc.position.y = 0.1; disc.renderOrder = 1; g.add(disc);
		const halo = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), color: '#ff5a14', transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending })); halo.rotation.x = -Math.PI / 2; halo.position.y = 0.07; g.add(halo);
		const glow = new THREE.Mesh(vfxOnce('gLavaGlow', () => new THREE.CylinderGeometry(1, 1.15, 1, 24, 1, true)), U9.glow('#ff6a20', 0)); g.add(glow);
		const rocks = new THREE.InstancedMesh(vfxOnce('gLavaRock', () => vfxRockGeo(41, 0, { base: '#3a2624', top: '#5e3c34', low: '#ff6a20', jag: 0.5 })), vfxOnce('mLavaRock', () => lamb('#ffffff', { vertexColors: true })), VFX.Lava.rocks); rocks.frustumCulled = false; g.add(rocks);
		const bubbles = [], bGeo = vfxOnce('gBurbuja', () => new THREE.SphereGeometry(1, 10, 6, 0, TWO_PI, 0, Math.PI / 2)), bMat = vfxOnce('mBurbuja', () => lamb('#ffb040', { emissive: '#ff5a10', emissiveIntensity: 0.95 }));
		for (let k = 0; k < (lite ? 2 : VFX.Lava.bubbles); k++) { const m = new THREE.Mesh(bGeo, bMat); m.visible = false; g.add(m); bubbles.push({ m, t: 9, dur: 1, s: 0.5 }); }
		return { g, disc, mat, halo, glow, rocks, bubbles, r: 0, k: 0, x: 0, z: 0, seed: i, rng: lcg(91 + i * 7) };
	},
	vfxLavaPlaceRocks(L) {
		const o = new THREE.Object3D(), n = L.rocks.count, rr = L.rng, s0 = clamp(L.r / 9, 0.55, 1.2);
		for (let j = 0; j < n; j++) {
			const a = (j / n) * TWO_PI + rr() * 0.4, d = L.r * (0.84 + rr() * 0.1), s = (0.55 + rr() * 0.7) * s0;
			o.position.set(Math.cos(a) * d, s * 0.12, Math.sin(a) * d); o.rotation.set(rr() * 0.4, rr() * TWO_PI, 0); o.scale.set(s * 1.2, s, s); o.updateMatrix(); L.rocks.setMatrixAt(j, o.matrix);
		}
		L.rocks.instanceMatrix.needsUpdate = true;
	},
	// on = el charco existe en la simulación; al apagarse se enfría (las grietas se apagan) y se funde con el suelo.
	vfxLavaTick(L, x, z, r, on, dt, t) {
		L.k = clamp(L.k + (on ? 1 : -1) * dt * VFX.Lava.fade, 0, 1);
		L.g.visible = L.k > 0.002;
		if (!L.g.visible) return;
		if (on) { L.x = x; L.z = z; if (Math.abs(r - L.r) > 0.01) { L.r = r; this.vfxLavaPlaceRocks(L); } }
		const e = 1 - Math.pow(1 - L.k, 3), R = L.r; // crece sin pasarse del radio
		L.g.position.set(L.x, 0, L.z);
		L.disc.scale.setScalar(R * e);
		const U = L.mat.uniforms; U.uTime.value = t + L.seed * 11; U.uHeat.value = on ? 1 : L.k * 0.5; U.uAlpha.value = Math.min(1, L.k * 1.6);
		L.halo.scale.setScalar(R * 2.25 * e); L.halo.material.opacity = 0.22 * L.k * (0.85 + 0.15 * Math.sin(t * 3 + L.seed));
		L.glow.position.y = 1.8; L.glow.scale.set(R * e, 3.6, R * e); L.glow.material.opacity = (0.06 + 0.035 * Math.sin(t * 5 + L.seed)) * L.k;
		L.rocks.scale.setScalar(e);
		for (const b of L.bubbles) {
			b.t += dt;
			if (b.t >= b.dur) {
				if (b.m.visible && this.parts && on) for (let q = 0; q < 3; q++) this.parts.spawn({ x: L.x + b.m.position.x, y: 0.5, z: L.z + b.m.position.z, vx: (Math.random() - 0.5) * 6, vy: 5 + Math.random() * 6, vz: (Math.random() - 0.5) * 6, life: 0.6, size: 0.35, color: q ? '#ffb020' : '#ffe27a', geo: 'flame', add: true, grav: 14 });
				const a = L.rng() * TWO_PI, d = Math.sqrt(L.rng()) * R * 0.62;
				b.t = 0; b.dur = 0.7 + L.rng() * 0.9; b.s = (0.35 + L.rng() * 0.5) * clamp(R / 9, 0.6, 1.2); b.m.position.set(Math.cos(a) * d, 0.08, Math.sin(a) * d);
			}
			const f = b.t / b.dur;
			b.m.visible = on && L.k > 0.6;
			b.m.scale.setScalar(Math.max(0.01, b.s * (f < 0.85 ? f / 0.85 : 1 + (f - 0.85) * 2.5)));
		}
		if (on && this.parts && Math.random() < dt * 5) { const a = Math.random() * TWO_PI, d = Math.random() * R * 0.75; this.parts.spawn({ x: L.x + Math.cos(a) * d, y: 0.4, z: L.z + Math.sin(a) * d, vy: 3 + Math.random() * 5, life: 0.8, size: 0.4 + Math.random() * 0.4, color: Math.random() < 0.5 ? '#ffb020' : '#ff5010', geo: 'sphere', add: true, grav: 6 }); }
		const T = this.fx2 && this.fx2.tela; // humo oscuro que sube y se abre
		if (on && T && Math.random() < dt * (LOW_END ? 0.8 : 1.6)) { const a = Math.random() * TWO_PI, d = Math.random() * R * 0.6; T.pelusa.spawn(L.x + Math.cos(a) * d, 1.2, L.z + Math.sin(a) * d, (Math.random() - 0.5) * 1.5, 2.5 + Math.random() * 2, (Math.random() - 0.5) * 1.5, 2.2 + Math.random() * 1.4, 1.8 + Math.random() * 0.8, Math.random() < 0.5 ? '#5a4844' : '#7a625a', -1.2, 0.8, 1.4); }
	},
	// Nube de guata: bolas de fieltro, más oscuras abajo, con un resplandor dentro que se enciende cuando suelta un rayo.
	vfxCloud(parent, i, sky) {
		const g = new THREE.Group(); g.name = sky ? 'PH_NubeCielo' : 'PH_NubeGuata'; g.visible = false; parent.add(g);
		const top = cloth('#7c76a0', 'fieltro', { emissive: '#1c1632' }), low = cloth('#44405e', 'fieltro', { emissive: '#120c22' }); // propios: cada nube se funde sola
		const geo = vfxOnce('gNube', () => new THREE.SphereGeometry(1, LOW_END ? 9 : 12, LOW_END ? 6 : 8)), r = lcg(71 + i * 13), n = LOW_END ? 6 : 9;
		for (let k = 0; k < n; k++) {
			const under = k < n * 0.55, s = 3.2 + r() * 2.6, m = new THREE.Mesh(geo, under ? low : top);
			m.position.set((r() - 0.5) * 15, under ? -0.8 + r() * 0.6 : 1 + r() * 1.8, (r() - 0.5) * 9); m.scale.set(s, s * (under ? 0.55 : 0.85), s);
			m.castShadow = sky && !LOW_END; g.add(m);
		}
		const glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: '#d8e6ff', transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending })); glow.scale.set(30, 18, 1); g.add(glow);
		const j = i - VFX.Cloud.n;
		return { g, glow, sky, mats: [top, low], op: 1, on: 0, flash: 0, x: 0, z: 0, tx: sky ? (j - 1) * HL * 0.4 : 0, tz: sky ? (j % 2 ? 1 : -1) * HW * 0.25 : 0 };
	},
	// Una nube del cielo se va hacia donde va a caer un rayo (se ve venir).
	vfxStormSpot(x, z) {
		const u = this.u9, sky = u && u.clouds.filter((c) => c.sky);
		if (!sky || !sky.length) return;
		const c = sky[u.skyNext++ % sky.length];
		c.tx = x; c.tz = z;
	},
	// De dónde sale un rayo: de la nube visible más cercana (que se ilumina por dentro) o de lo alto del cielo.
	vfxBoltFrom(x, z) {
		const u = this.u9;
		let best = null, bd = Infinity;
		for (const c of u.clouds) { if (!c.g.visible || c.on < 0.5) continue; const d = hyp(c.x - x, c.z - z); if (d < bd) { bd = d; best = c; } }
		if (best && bd < 60 * (best.sky ? VFX.Cloud.skyScale : 1)) { best.flash = 1; return { x: lerp(best.x, x, 0.35), y: best.g.position.y - 2, z: lerp(best.z, z, 0.35) }; }
		return { x: x + (Math.random() - 0.5) * 16, y: VFX.Bolt.top, z: z + (Math.random() - 0.5) * 10 };
	},
	// Impacto de un rayo: marca chamuscada (dura unos segundos), dos ondas, chispas de luz, retales encendidos, humo y temblor.
	vfxImpact(x, z, r, glow) {
		const u = this.u9;
		let sc = u.scorch[0];
		for (const q of u.scorch) { if (q.life <= 0) { sc = q; break; } if (q.life < sc.life) sc = q; }
		sc.life = VFX.Scorch.life; sc.m.visible = true; sc.m.position.x = x; sc.m.position.z = z; sc.m.scale.setScalar(r * 2 * VFX.Scorch.scale); sc.m.rotation.z = Math.random() * TWO_PI; sc.m.material.opacity = 0.9;
		this.u9Ring(x, 0.3, z, '#fff6d0', 1, r * 3.4, 0.5, true, 0.95);
		this.u9Ring(x, 0.35, z, glow, 1, r * 1.9, 0.32, true, 0.9);
		if (this.parts) for (let i = 0; i < (LOW_END ? 8 : 16); i++) { const a = Math.random() * TWO_PI, v = 8 + Math.random() * 18; this.parts.spawn({ x, y: 0.6, z, vx: Math.cos(a) * v, vy: 6 + Math.random() * 16, vz: Math.sin(a) * v, life: 0.55, size: 0.38, color: i % 3 ? '#fff6c0' : glow, geo: 'star', add: true, grav: 34 }); }
		if (this.sparks) this.sparks(x, 1, z, '#ffe9a0', 6, 14);
		if (this.puff) this.puff(x, 0.8, z, 6, r * 0.5, 3, 1.6);
		const cp = this.camera.position, d = hyp(cp.x - x, cp.z - z);
		if (!this.reduceMotion && d < 90) this.shake = Math.max(this.shake, 0.3 * (1 - d / 90));
	},
	// Cada fotograma: nubes (siguen al balón o a los rayos), rayos, marcas chamuscadas, destello y cielo cargado.
	vfxStormTick(dt, t) {
		const u = this.u9, sim = this.sim, CL = VFX.Cloud, c0 = sim.ball.holder || sim.ball;
		const skyWant = !!(sim.evt && sim.evt.name === 'Tormenta') || u.skyHz > sim.t;
		u.clouds.forEach((c, i) => {
			const want = c.sky ? skyWant : !!sim.storms[i];
			const was = c.on;
			c.on = clamp(c.on + (want ? dt : -dt) * 1.6, 0, 1);
			c.g.visible = c.on > 0.01;
			if (!c.g.visible) return;
			const k = 1 - Math.exp(-(c.sky ? CL.speed : 3) * dt);
			if (c.sky) { if (was === 0) { c.x = c.tx; c.z = c.tz; } c.tx += Math.sin(t * 0.13 + i) * dt * 3; c.x = lerp(c.x, c.tx, k); c.z = lerp(c.z, clamp(c.tz, -HW, HW), k); }
			else { if (was === 0) { c.x = c0.x; c.z = c0.z; } c.x = lerp(c.x, c0.x, k); c.z = lerp(c.z, c0.z, k); }
			c.g.position.set(c.x, (c.sky ? CL.sky : CL.follow) + Math.sin(t * 1.1 + i) * 1.2, c.z);
			c.g.rotation.y += dt * 0.05;
			const e = 1 - Math.pow(1 - c.on, 2);
			c.g.scale.setScalar((c.sky ? CL.skyScale : 1) * (0.25 + 0.75 * e));
			c.flash = Math.max(0, c.flash - dt * 3.5); c.glow.material.opacity = c.flash * (0.6 + 0.4 * Math.random());
			// Nunca tapa: si la cámara está cerca o la nube queda entre la cámara y el balón, se vuelve casi transparente.
			const R = (c.sky ? CL.skyScale : 1) * 10, cam = this.camera.position, bp = this.ballMesh.position, gp = c.g.position;
			const sx = bp.x - cam.x, sy = bp.y - cam.y, sz = bp.z - cam.z, L2 = sx * sx + sy * sy + sz * sz || 1, k2 = clamp(((gp.x - cam.x) * sx + (gp.y - cam.y) * sy + (gp.z - cam.z) * sz) / L2, 0, 1);
			const dSeg = Math.hypot(cam.x + sx * k2 - gp.x, cam.y + sy * k2 - gp.y, cam.z + sz * k2 - gp.z), dCam = cam.distanceTo(gp);
			const op = Math.min(clamp((dCam - R) / R, 0, 1), dSeg < R ? 0.2 : 1);
			c.op = lerp(c.op, op, 1 - Math.exp(-6 * dt));
			const tr = c.op < 0.98;
			for (const m of c.mats) { if (m.transparent !== tr) { m.transparent = tr; m.depthWrite = !tr; m.needsUpdate = true; } m.opacity = c.op; }
		});
		u.boltFx.update(dt, this.camera.position);
		for (const s of u.scorch) { if (s.life <= 0) continue; s.life -= dt; s.m.material.opacity = clamp(s.life / 1.5, 0, 1) * 0.9; if (s.life <= 0) s.m.visible = false; }
		// Destello (con «Reducir movimiento», mucho más suave) y cielo de tormenta (la escena se oscurece un poco).
		u.flash = Math.max(0, u.flash - dt * VFX.Flash.decay);
		const fl = u.flash * (this.reduceMotion ? 0.3 : 1);
		u.flashL.intensity = VFX.Flash.peak * fl;
		const dimWant = skyWant ? 1 : sim.storms.length ? 0.5 : 0;
		u.dim = dimWant > u.dim ? Math.min(dimWant, u.dim + dt * VFX.Storm.rate) : Math.max(dimWant, u.dim - dt * VFX.Storm.rate);
		if (u.dim > 0.001 || fl > 0.001 || u.lit) {
			const D = VFX.Storm.dim * u.dim, sc = this.scene;
			if (u.hemi) u.hemi.intensity = u.hemi0 * (1 - D) + fl * 0.35;
			if (this.sun) this.sun.intensity = u.sun0 * (1 - D * 1.3);
			if (u.sky0 && sc.background && sc.background.isColor) sc.background.copy(u.sky0).lerp(u.stormSky, D * 1.6).lerp(u.white, VFX.Flash.sky * Math.min(1, fl));
			if (u.fog0 && sc.fog) sc.fog.color.copy(u.fog0).lerp(u.stormSky, D * 1.6).lerp(u.white, VFX.Flash.sky * Math.min(1, fl));
			u.lit = u.dim > 0.001 || fl > 0.001;
		}
	},
	// Piedra del campo (estructura «Roca»): facetada, con el color de su estadio y su acento (cristales en la Luna, coral en
	// el Marino, esquirlas de obsidiana y brasa en el Volcán). Ocupa lo mismo que su radio de choque.
	vfxRock(s, name) {
		const R = VFX.Rocas[name] || VFX.Rocas.Luna, sc = this.scene, g = new THREE.Group(), rr = lcg(Math.round(Math.abs(s.x * 13 + s.z * 7)) + 5), lite = LOW_END;
		g.name = 'PH_Roca_' + name; g.position.set(s.x, 0, s.z); sc.add(g);
		const rock = new THREE.Mesh(vfxRockGeo(Math.round(Math.abs(s.x) * 3 + Math.abs(s.z)) + 11, 1, R), lamb('#ffffff', { vertexColors: true }));
		rock.scale.set(s.radius * 1.12, s.radius * 1.05, s.radius * 1.12); rock.position.y = s.radius * 0.2; rock.rotation.y = rr() * TWO_PI; rock.castShadow = true; rock.receiveShadow = true; g.add(rock);
		if (R.kind === 'cristal') {
			const m = new THREE.MeshPhongMaterial({ color: R.accent, emissive: R.accent, emissiveIntensity: 0.45, shininess: 120, specular: '#ffffff', flatShading: true, transparent: true, opacity: 0.92 }), geo = vfxOnce('gCristal', () => new THREE.OctahedronGeometry(1, 0));
			for (let k = 0; k < 4; k++) { const c = new THREE.Mesh(geo, m), a = (k / 4) * TWO_PI + rr(); c.position.set(Math.cos(a) * s.radius * 0.35, s.radius * (0.85 + rr() * 0.25), Math.sin(a) * s.radius * 0.35); c.scale.set(0.32 * s.radius, (0.7 + rr() * 0.5) * s.radius, 0.32 * s.radius); c.rotation.set(Math.cos(a) * 0.5, rr(), -Math.sin(a) * 0.5); g.add(c); }
			const halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: R.accent, transparent: true, opacity: 0.35, depthWrite: false, blending: THREE.AdditiveBlending })); halo.position.y = s.radius * 1.3; halo.scale.setScalar(s.radius * 3); g.add(halo);
			if (this.deco) this.deco.push((dt, t) => { halo.material.opacity = 0.25 + 0.12 * Math.sin(t * 2 + s.x); });
		} else if (R.kind === 'coral') {
			const geo = vfxOnce('gCoral', () => new THREE.CylinderGeometry(0.12, 0.22, 1, 6)), tip = vfxOnce('gCoralTip', () => new THREE.SphereGeometry(0.24, 8, 6));
			for (let k = 0; k < (lite ? 2 : 3); k++) {
				const col = VFX.Coral[(k + Math.round(Math.abs(s.x))) % VFX.Coral.length], m = lamb(col, { emissive: col, emissiveIntensity: 0.15 }), a = (k / 3) * TWO_PI + rr(), b = new THREE.Group();
				b.position.set(Math.cos(a) * s.radius * 0.4, s.radius * 0.85, Math.sin(a) * s.radius * 0.4); b.rotation.set(Math.cos(a) * 0.35, 0, -Math.sin(a) * 0.35); g.add(b);
				for (let j = 0; j < 3; j++) { const L = s.radius * (0.7 + rr() * 0.5), br = new THREE.Mesh(geo, m), ang = (j - 1) * 0.55; br.scale.set(s.radius, L, s.radius); br.position.set(Math.sin(ang) * L * 0.5, L * 0.5 * Math.cos(ang), 0); br.rotation.z = -ang; b.add(br); const tp = new THREE.Mesh(tip, m); tp.scale.setScalar(s.radius); tp.position.set(Math.sin(ang) * L, L * Math.cos(ang), 0); b.add(tp); }
			}
		} else if (R.kind === 'brasa') {
			const m = new THREE.MeshPhongMaterial({ color: '#1c1418', shininess: 140, specular: '#ff9a60', flatShading: true }), geo = vfxOnce('gCristal', () => new THREE.OctahedronGeometry(1, 0));
			for (let k = 0; k < 3; k++) { const c = new THREE.Mesh(geo, m), a = (k / 3) * TWO_PI + rr(); c.position.set(Math.cos(a) * s.radius * 0.5, s.radius * 0.7, Math.sin(a) * s.radius * 0.5); c.scale.set(0.25 * s.radius, 0.75 * s.radius, 0.25 * s.radius); c.rotation.set(Math.cos(a) * 0.6, 0, -Math.sin(a) * 0.6); g.add(c); }
			const lava = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), color: R.accent, transparent: true, opacity: 0.55, depthWrite: false, blending: THREE.AdditiveBlending })); lava.rotation.x = -Math.PI / 2; lava.position.y = 0.06; lava.scale.setScalar(s.radius * 3.4); g.add(lava);
			if (this.deco) this.deco.push((dt, t) => { lava.material.opacity = 0.6 + 0.2 * Math.sin(t * 2.6 + s.z); if (this.parts && Math.random() < dt * 1.2) this.parts.spawn({ x: s.x + (Math.random() - 0.5) * s.radius, y: s.radius * 1.4, z: s.z + (Math.random() - 0.5) * s.radius, vy: 3 + Math.random() * 3, life: 0.9, size: 0.3, color: '#ff9a30', geo: 'sphere', add: true, grav: -1 }); });
		}
		return g;
	},
	// Bandas de goma en las dos paredes del fondo: cordones elásticos trenzados, del larguero (mouthOf(sx).h) al techo
	// (F.CeilingHeight) y en todo el ancho, con tiras de anclaje. Vibran con rubberBounce { kind: 'banda' } (onda que se
	// abre desde el golpe y se amortigua). El techo de goma enseña una onda sutil con rubberBounce { kind: 'techo' }.
	u9BuildBands() {
		const u = this.u9, V = VFX.Bandas, n = LOW_END ? V.cordsLite : V.cords, segs = Math.ceil((2 * HW) / V.seg), P = segs + 1;
		const mat = new THREE.MeshBasicMaterial({ map: vfxTex.cord(), transparent: true, opacity: V.opacity, side: THREE.DoubleSide, depthWrite: false });
		const strap = lamb('#c8923a', { map: fabricTex('lona') }), strapGeo = vfxOnce('gTira', () => { const g = new THREE.BoxGeometry(0.3, 1, 0.9); g.translate(0, 0.5, 0); return g; });
		u.bands = [];
		for (const sx of [-1, 1]) {
			const pos = new Float32Array(n * P * 2 * 3), uv = new Float32Array(n * P * 2 * 2), idx = [];
			for (let j = 0; j < n; j++) for (let i = 0; i < P; i++) {
				const v = (j * P + i) * 2, z = -HW + (2 * HW * i) / segs;
				uv[v * 2] = (z + HW) / 6; uv[v * 2 + 1] = 0; uv[v * 2 + 2] = (z + HW) / 6; uv[v * 2 + 3] = 1;
				if (i < segs) idx.push(v, v + 1, v + 2, v + 1, v + 3, v + 2);
			}
			const geo = new THREE.BufferGeometry();
			geo.setAttribute('position', new THREE.BufferAttribute(pos, 3).setUsage(THREE.DynamicDrawUsage)); geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); geo.setIndex(idx);
			const mesh = new THREE.Mesh(geo, mat); mesh.name = 'PH_Cancha_BandaGoma'; mesh.frustumCulled = false; u.G.add(mesh);
			const straps = new THREE.InstancedMesh(strapGeo, strap, V.straps); straps.name = 'PH_Cancha_BandaAnclaje'; straps.frustumCulled = false; u.G.add(straps); // una sola malla por fondo
			u.bands.push({ sx, mesh, pos, n, P, segs, hits: [], h: -1, straps, rest: false });
		}
		u.ceil = [];
		for (let i = 0; i < VFX.Techo.rings; i++) { const m = new THREE.Mesh(vfxGeo.ring(), new THREE.MeshBasicMaterial({ color: '#eef8ff', transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending })); m.rotation.x = -Math.PI / 2; m.position.y = F.CeilingHeight - 0.2; m.visible = false; m.name = 'PH_Cancha_OndaTecho'; u.G.add(m); u.ceil.push({ m, t: 9, r1: 1 }); }
	},
	u9BandHit(d) {
		const u = this.u9;
		if (!u || !u.bands) return;
		if (d.kind === 'techo') {
			for (const [delay, k] of [[0, 1], [0.12, 0.6]]) { const c = u.ceil.find((q) => q.t >= VFX.Techo.dur) || u.ceil[0]; c.t = -delay; c.r1 = VFX.Techo.r1 * k; c.m.position.x = d.x; c.m.position.z = d.z; }
			return;
		}
		const B = u.bands.find((q) => q.sx === (Math.sign(d.x) || 1));
		if (!B) return;
		if (B.hits.length >= 3) B.hits.shift();
		B.hits.push({ z: d.z, y: d.y, t: 0 }); B.rest = false;
		this.u9Ring(Math.sign(d.x) * (HL - 0.3), d.y, d.z, '#ffe8c0', 0.6, 5, 0.35, false, 0.6);
	},
	u9UpdateBands(dt) {
		const u = this.u9, V = VFX.Bandas, top = F.CeilingHeight - 0.6;
		if (!u.bands) return;
		for (const B of u.bands) {
			const h = mouthOf(B.sx).h + 1.2;
			for (const q of B.hits) q.t += dt;
			while (B.hits.length && B.hits[0].t > V.life) B.hits.shift();
			if (Math.abs(h - B.h) < 0.01 && !B.hits.length && B.rest) continue;
			B.h = h; B.rest = !B.hits.length;
			const pos = B.pos, x0 = B.sx * (HL + 0.15), hw = V.width / 2;
			for (let j = 0; j < B.n; j++) {
				const y = h + ((top - h) * (j + 0.5)) / B.n;
				for (let i = 0; i < B.P; i++) {
					const z = -HW + (2 * HW * i) / B.segs;
					let dx = 0;
					for (const q of B.hits) { const dz = Math.abs(z - q.z), dy = (y - q.y) / 10; dx += V.amp * Math.exp(-q.t * V.decay) * Math.exp(-dz / V.span) * Math.exp(-dy * dy) * Math.sin(q.t * V.speed * V.k - dz * V.k); }
					const v = (j * B.P + i) * 6, x = x0 + B.sx * dx;
					pos[v] = x; pos[v + 1] = y - hw; pos[v + 2] = z; pos[v + 3] = x; pos[v + 4] = y + hw; pos[v + 5] = z;
				}
			}
			B.mesh.geometry.attributes.position.needsUpdate = true;
			const o = tfxTmp();
			for (let k = 0; k < V.straps; k++) { o.p.set(B.sx * (HL + 0.2), h - 0.6, -HW + (2 * HW * k) / (V.straps - 1)); o.q.set(0, 0, 0, 1); o.s.set(1, top - h + 1.2, 1); o.m.compose(o.p, o.q, o.s); B.straps.setMatrixAt(k, o.m); }
			B.straps.instanceMatrix.needsUpdate = true;
		}
		for (const c of u.ceil) {
			if (c.t >= VFX.Techo.dur) continue;
			c.t += dt;
			const k = clamp(c.t / VFX.Techo.dur, 0, 1);
			c.m.visible = c.t > 0 && k < 1;
			c.m.scale.setScalar(Math.max(0.01, lerp(1, c.r1, Math.sqrt(k)))); c.m.material.opacity = VFX.Techo.alpha * (1 - k);
		}
	},
	u9StunFx(p) {
		const g = new THREE.Group();
		const ice = new THREE.Mesh(new THREE.BoxGeometry(4.2, 7.4, 4.2), new THREE.MeshPhongMaterial({ color: '#bfeaff', transparent: true, opacity: 0.45, shininess: 120, specular: '#ffffff', depthWrite: false })); ice.position.y = 3.6; g.add(ice);
		const stars = new THREE.Group(); stars.position.y = 7.6; g.add(stars);
		for (let i = 0; i < 4; i++) { const s = new THREE.Mesh(new THREE.OctahedronGeometry(0.45, 0), new THREE.MeshBasicMaterial({ color: i % 2 ? '#ffe14a' : '#ffffff' })); const a = i / 4 * TWO_PI; s.position.set(Math.cos(a) * 1.6, 0, Math.sin(a) * 1.6); stars.add(s); }
		this.scene.add(g);
		const o = { g, ice, stars };
		this.u9.stun.set(p, o);
		return o;
	},
	u9Ghost(m, on) {
		m.root.traverse((o) => { if (!o.material || o.userData.ghostSkip) return; const ms = Array.isArray(o.material) ? o.material : [o.material]; for (const mt of ms) { if (on) { if (mt.userData.op0 === undefined) { mt.userData.op0 = mt.opacity; mt.userData.tr0 = mt.transparent; } mt.transparent = true; mt.opacity = Math.min(mt.userData.op0, 0.35); } else if (mt.userData.op0 !== undefined) { mt.opacity = mt.userData.op0; mt.transparent = mt.userData.tr0; } mt.needsUpdate = true; } });
	},
	u9Ring(x, y, z, color, r0, r1, dur, flat, alpha) {
		const r = this.u9.rings.find((q) => q.life <= 0) || this.u9.rings[0];
		r.m.material.color.set(color); r.m.position.set(x, y, z); r.m.rotation.set(flat === false ? 0 : -Math.PI / 2, 0, 0);
		if (flat === false) r.m.lookAt(this.camera.position);
		r.life = r.dur = dur; r.r0 = r0; r.r1 = r1; r.a = alpha || 0.85; r.m.visible = true; r.m.scale.setScalar(r0);
	},
	// [U-16] Rayo grande y ramificado desde la nube más cercana (o desde lo alto del cielo) hasta (x, z), con destello que
	// ilumina la escena e impacto (anillos, chispas, humo y marca chamuscada). o = { glow, light, k (ancho), r (radio) }.
	u9Bolt(x, z, team, o) {
		const u = this.u9;
		if (!u || !u.boltFx) return;
		o = o || {};
		const glow = o.glow || (team && C.Teams[team] ? C.Teams[team].light || '#8fb8ff' : '#8fb8ff');
		const from = this.vfxBoltFrom(x, z);
		u.boltFx.fire(from.x, from.y, from.z, x, z, glow, o.k || 1);
		u.flash = Math.min(1.25, u.flash + 1); u.flashL.position.set(x, VFX.Flash.y, z); u.flashL.color.set(o.light || VFX.Flash.color);
		this.vfxImpact(x, z, o.r || 4, glow);
	},
	setAimRing(x, z, snapped) {
		if (x === null || x === undefined) { this.aimRing.visible = false; return; }
		this.aimRing.visible = true; this.aimRing.position.set(x, 0.16, z);
		const col = snapped ? '#5fe08a' : '#ffc23c';
		for (const m of this.aimRingParts) m.material.color.set(col);
	},
	setArc(points, color) {
		if (!points) { this.arc.visible = false; return; }
		const a = this.arc.geometry.attributes.position;
		for (let i = 0; i < 24; i++) { const p = points[Math.min(i, points.length - 1)]; a.setXYZ(i, p.x, p.y, p.z); }
		a.needsUpdate = true;
		this.arc.computeLineDistances();
		if (color) this.arc.material.color.set(color);
		this.arc.visible = true;
	},

	// ── Sucesos del simulador ──────────────────────────────────────────
	u09Fx(kind, d) {
		const u = this.u9;
		if (!u) return;
		const sim = this.sim;
		switch (kind) {
			case 'bigKick': {
				const f = d.f || 0.5;
				this.u9Ring(d.x, d.y, d.z, d.special ? '#ffc23c' : '#ffffff', 0.6, 4 + f * 6, 0.32, false, 0.9);
				if (this.parts) for (let i = 0; i < 6 + f * 8; i++) this.parts.spawn({ x: d.x, y: d.y, z: d.z, vx: (Math.random() - 0.5) * 16, vy: (Math.random() - 0.2) * 12, vz: (Math.random() - 0.5) * 16, life: 0.35, size: 0.28, color: f > 0.75 ? '#ffd23c' : '#ffffff', geo: 'star', add: true, grav: 10 });
				if (f > 0.8 && !this.reduceMotion) this.shake = Math.max(this.shake, 0.18);
				break;
			}
			case 'wallBounce': if ((d.v || 0) > 25) this.u9Ring(d.x, Math.max(d.y, 2), d.z, '#9fe3ff', 1, 3 + (d.v || 30) / 14, 0.35, false, 0.7); break;
			case 'wallBlock': this.u9Ring(d.x, d.y, d.z, '#bff3ff', 1, 6, 0.35, false); break;
			case 'lightning': this.u9Bolt(d.x, d.z, d.team, { r: d.ground ? AEV.Tormenta.radius : 3.5 }); break;
			case 'strikeWarn': if (u.warns.length < VFX.Marks) u.warns.push({ x: d.x, z: d.z, r: d.r, dur: d.warn, until: sim.t + d.warn }); this.vfxStormSpot(d.x, d.z); break;
			case 'rubberBounce': this.u9BandHit(d); break; // [U-16] bandas de goma y techo
			case 'cannonHop': break; // [U-16] el salto se dibuja solo (vfxCannonTick sigue la fase y el sitio)
			case 'hazardWarn2': case 'hazardStart2': case 'hazardHit2': case 'hazardEnd2': if (this.pgEvent) this.pgEvent(kind, d); break; // [U-16] 05o_peligros_fx.js
			case 'quake': {
				const x = d.global ? (sim.ball.x) : d.x, z = d.global ? sim.ball.z : d.z;
				this.u9Ring(x, 0.3, z, '#c98f5a', 2, d.r || 30, 0.6, true, 0.8);
				if (this.parts) for (let i = 0; i < 16; i++) { const a = Math.random() * TWO_PI, r = Math.random() * (d.r || 20); this.parts.spawn({ x: x + Math.cos(a) * r, y: 0.5, z: z + Math.sin(a) * r, vy: 4 + Math.random() * 6, life: 0.8, size: 0.9 + Math.random(), color: '#b89a7a', geo: 'sphere', alpha: 0.6, grav: 10, grow: 1 }); }
				break;
			}
			case 'cannon': {
				const k = u.cannons.concat(u.evCannons).find((q) => Math.abs(q.c.x - d.x) < 0.1 && Math.abs(q.c.z - d.z) < 0.1);
				if (k) k.kick = 1;
				this.u9Ring(d.x, 0.3, d.z, '#ffc23c', 1, 9, 0.45);
				// [U-16] Bocanada de algodón desde la boca, chispas de la mecha y retales del color del fuelle.
				if (k) { const yw = k.yaw.rotation.y, dx = Math.cos(yw), dz = -Math.sin(yw), mx = d.x + dx * k.c.r * 1.2, mz = d.z + dz * k.c.r * 1.2; if (this.puff) this.puff(mx, k.c.r * 2.6, mz, 12, 1.5, 6, 2); if (this.sparks) this.sparks(mx, k.c.r * 2.6, mz, '#ffd24a', 10, 14); }
				if (this.parts) for (let i = 0; i < 12; i++) this.parts.spawn({ x: d.x, y: 4, z: d.z, vx: (Math.random() - 0.5) * 10, vy: 6 + Math.random() * 10, vz: (Math.random() - 0.5) * 10, life: 0.9, size: 1.2, color: '#e8e2d8', geo: 'sphere', alpha: 0.55, grow: 1.5, grav: -2 });
				if (!this.reduceMotion) this.shake = Math.max(this.shake, 0.2);
				break;
			}
			case 'bumper': { const k = u.bumpers.find((q) => q.s === d.o); if (k) k.hit = u.t; break; }
			case 'artifact': {
				this.u9Ring(d.x, 0.3, d.z, '#d0b0ff', 1, 16, 0.6);
				if (this.parts) for (let i = 0; i < 24; i++) this.parts.spawn({ x: d.x, y: 3, z: d.z, vx: (Math.random() - 0.5) * 24, vy: 4 + Math.random() * 14, vz: (Math.random() - 0.5) * 24, life: 0.9, size: 0.45, color: i % 2 ? '#d0b0ff' : '#ffffff', geo: 'star', add: true, grav: 18, spin: 6 });
				break;
			}
			case 'lavaBurn': if (this.parts && d.p) for (let i = 0; i < 12; i++) this.parts.spawn({ x: d.p.x, y: 1, z: d.p.z, vx: (Math.random() - 0.5) * 10, vy: 8 + Math.random() * 10, vz: (Math.random() - 0.5) * 10, life: 0.7, size: 0.6, color: Math.random() < 0.5 ? '#ff8a20' : '#ffd040', geo: 'flame', add: true, grav: 14 }); break;
			case 'stun': if (d.kind === 'hielo' && this.parts) for (let i = 0; i < 10; i++) this.parts.spawn({ x: d.p.x, y: 3, z: d.p.z, vx: (Math.random() - 0.5) * 12, vy: 4 + Math.random() * 8, vz: (Math.random() - 0.5) * 12, life: 0.6, size: 0.4, color: '#dff6ff', geo: 'star', add: true, grav: 16 }); break;
			case 'swap': this.u9Ring(d.from.x, 0.3, d.from.z, '#9a5cf0', 1, 7, 0.4); this.u9Ring(d.p.x, 0.3, d.p.z, '#9a5cf0', 1, 7, 0.4); break;
			case 'steal': this.u9Ring(d.p.x, 3, d.p.z, '#ffffff', 1, 5, 0.3, false); break;
			case 'ability': if (d.p) { const col = C.Teams[d.p.team].light || '#ffffff'; this.u9Ring(d.p.x, 0.25, d.p.z, col, 1, 8, 0.45); if (d.name === 'Muro' || d.name === 'Escudo') this.u9Ring(d.p.x, 0.25, d.p.z, '#bff3ff', 2, 14, 0.6); } break;
			case 'hotBall': this.u9Ring(sim.ball.x, sim.ball.y, sim.ball.z, '#ff6a20', 1, 8, 0.4, false); break;
			case 'bounceUp': this.u9Ring(d.x, 0.4, d.z, '#ff4fa3', 1, 6, 0.35); break;
			case 'magicPass': break;
			default: break;
		}
	},

	// ── Público vivo: cuerpo, cabeza, brazos, bufandas y banderas; la ola, saltos con el gol y ánimo por cercanía ──
	buildCrowd(skin) {
		const stands = new THREE.Group();
		const night = skin.sky === '#1e2240' || skin.sky === '#10122c' || skin.sky === '#2a1450';
		const mat = lamb(night ? '#3a3f6b' : '#d8c9a8');
		const rail = lamb(night ? '#ff4fa3' : '#c8323a');
		const seats = [];
		// [U-12 / QA-51] el público no crece con el perímetro de la cancha; en móviles, más espaciado.
		const tiers = 5, gap = 2.8 * Math.max(1, KX / 2) * (LOW_END ? 1.6 : 1);
		for (const sz of [-1, 1]) for (let i = 0; i < tiers; i++) {
			const h = 3 + i * 2.4, b = new THREE.Mesh(new THREE.BoxGeometry(2 * HL + 30, h, 5), mat);
			b.position.set(0, h / 2, sz * (HW + 14 + i * 5)); b.receiveShadow = true; stands.add(b);
			const r = new THREE.Mesh(new THREE.BoxGeometry(2 * HL + 30, 0.35, 0.35), rail); r.position.set(0, h + 0.1, sz * (HW + 14 + i * 5 - 2.4)); stands.add(r);
			for (let x = -HL - 10; x <= HL + 10; x += gap) seats.push({ x: x + (i % 2) * gap / 2, y: h, z: sz * (HW + 14 + i * 5 - 0.6), face: -sz, side: x < 0 ? 'A' : 'B', ring: (x + HL) / (2 * HL) * 0.5 + (sz < 0 ? 0 : 0.5) });
		}
		for (const sx of [-1, 1]) for (let i = 0; i < 3; i++) {
			const h = 3 + i * 2.4, b = new THREE.Mesh(new THREE.BoxGeometry(5, h, 2 * HW + 6), mat);
			b.position.set(sx * (HL + 18 + i * 5), h / 2, 0); stands.add(b);
			for (let z = -HW; z <= HW; z += gap) seats.push({ x: sx * (HL + 18 + i * 5 - 0.6), y: h, z: z + (i % 2) * gap / 2, face: -sx, side: sx < 0 ? 'A' : 'B', ring: sx < 0 ? 0 : 0.5, end: true });
		}
		// Focos en las esquinas.
		for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
			const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.6, 0.9, 46, 8), lamb('#4a4f66')); pole.position.set(sx * (HL + 34), 23, sz * (HW + 40)); stands.add(pole);
			const lamp = new THREE.Mesh(new THREE.BoxGeometry(8, 4, 2), new THREE.MeshBasicMaterial({ color: '#fffbe6' })); lamp.position.set(sx * (HL + 34), 47, sz * (HW + 40)); lamp.lookAt(0, 0, 0); stands.add(lamp);
			const halo = new THREE.Mesh(new THREE.SphereGeometry(6, 12, 8), U9.glow('#fff3c0', night ? 0.22 : 0.1)); halo.position.copy(lamp.position); stands.add(halo);
		}
		this.scene.add(stands);
		const n = seats.length;
		const skins = ['#f2c9a0', '#e0ac7e', '#c68a5c', '#8d5a3b', '#f6d8b8'];
		const shirtCol = (s, i) => { const T = C.Teams[s.side]; return i % 5 === 0 ? '#fff3dc' : i % 7 === 0 ? CROWD_COLORS[i % CROWD_COLORS.length] : (i % 2 ? T.color : (T.dark || T.color)); };
		const body = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.7, 0.95, 2.2, 6), lamb('#ffffff'), n);
		const head = new THREE.InstancedMesh(new THREE.SphereGeometry(0.72, 7, 5), lamb('#ffffff'), n);
		const arms = new THREE.InstancedMesh(new THREE.CylinderGeometry(0.22, 0.22, 1.7, 4, 1, true), lamb('#ffffff'), n * 2);
		const col = new THREE.Color();
		seats.forEach((s, i) => {
			const sc = shirtCol(s, i);
			body.setColorAt(i, col.set(sc)); head.setColorAt(i, col.set(skins[(i * 13) % skins.length]));
			arms.setColorAt(i * 2, col.set(sc)); arms.setColorAt(i * 2 + 1, col.set(sc));
			s.ph = (i * 0.618) % 1 * TWO_PI; s.temp = 0.6 + ((i * 37) % 10) / 15; // cada aficionado tiene su energía
		});
		for (const m of [body, head, arms]) { m.instanceColor.needsUpdate = true; m.frustumCulled = false; this.scene.add(m); }
		// Banderas: una de cada 9 aficionados, con los colores de su equipo.
		const flagSeats = seats.filter((s, i) => i % 9 === 4);
		const flags = new THREE.InstancedMesh(new THREE.PlaneGeometry(3, 1.9), new THREE.MeshLambertMaterial({ color: '#ffffff', side: THREE.DoubleSide }), flagSeats.length);
		flagSeats.forEach((s, i) => flags.setColorAt(i, col.set(i % 3 ? C.Teams[s.side].color : '#fff3dc')));
		flags.instanceColor.needsUpdate = true; flags.frustumCulled = false; this.scene.add(flags);
		this.fans = null; // el público antiguo (bolitas) ya no existe
		this.crowd = { seats, body, head, arms, flags, flagSeats, o: new THREE.Object3D(), acc: 0, wave: { at: 4, x: 0 }, cheer: { A: 0, B: 0 } };
	},
	updateCrowd(dt) {
		const cr = this.crowd, sim = this.sim;
		if (!cr) return;
		cr.acc += dt;
		if (cr.acc < (LOW_END ? 1 / 15 : 1 / 30)) return; // 30 Hz bastan para el público (15 Hz en modo ligero)
		const step = cr.acc; cr.acc = 0;
		const t = this.t, o = cr.o, b = sim.ball;
		// Ánimo: la afición de cada equipo se levanta cuando su equipo ataca o marca.
		const goal = sim.state === 'Gol', scorer = goal && sim.concede ? oppTeam(sim.concede) : null;
		for (const tm of ['A', 'B']) {
			const attack = b.holder && b.holder.team === tm && Math.sign(b.x) === -sideOf(tm) ? 0.5 : 0;
			const want = goal ? (scorer === tm ? 1.6 : 0.05) : 0.22 + attack + (sim.rectaFinal ? 0.3 : 0);
			cr.cheer[tm] = lerp(cr.cheer[tm], want, 1 - Math.exp(-3 * step));
		}
		// La ola: cada ~25 s da la vuelta al estadio.
		const W = cr.wave;
		if (t > W.at && !goal) { W.x += step * 0.16; if (W.x > 1) { W.x = 0; W.at = t + 20 + Math.random() * 12; } }
		const waveOn = t > W.at;
		for (let i = 0; i < cr.seats.length; i++) {
			const s = cr.seats[i], ex = cr.cheer[s.side] * s.temp;
			const near = hyp(b.x - s.x, b.z - s.z) < 60 ? 0.25 : 0;
			let jump = Math.max(0, Math.sin(t * (4 + s.temp * 2) + s.ph)) * (ex + near) * 1.2;
			let up = clamp(ex * 0.8 + near, 0, 1);
			if (waveOn) { const d = Math.abs(((s.ring - W.x) % 1 + 1.5) % 1 - 0.5); if (d < 0.04) { const k = 1 - d / 0.04; jump = Math.max(jump, k * 1.6); up = Math.max(up, k); } }
			const y = s.y + jump;
			o.position.set(s.x, y + 1.1, s.z); o.rotation.set(0, 0, 0); o.scale.set(1, 1, 1); o.updateMatrix(); cr.body.setMatrixAt(i, o.matrix);
			o.position.set(s.x, y + 2.75, s.z); o.updateMatrix(); cr.head.setMatrixAt(i, o.matrix);
			const sw = Math.sin(t * 9 + s.ph) * 0.35 * up;
			for (const k of [-1, 1]) {
				const a = lerp(0.35, 2.7, up) + (k > 0 ? sw : -sw);
				o.position.set(s.x + k * 0.95 * (s.end ? 0 : 1), y + 1.8, s.z + k * 0.95 * (s.end ? 1 : 0));
				if (s.end) o.rotation.set(k * a, 0, 0); else o.rotation.set(0, 0, -k * a);
				o.updateMatrix(); cr.arms.setMatrixAt(i * 2 + (k > 0 ? 1 : 0), o.matrix);
			}
		}
		cr.flagSeats.forEach((s, i) => {
			const ex = cr.cheer[s.side] * s.temp, jump = Math.max(0, Math.sin(t * (4 + s.temp * 2) + s.ph)) * ex * 1.2;
			o.position.set(s.x + (s.end ? 0 : 1.6), s.y + jump + 4.2, s.z + (s.end ? 1.6 : 0));
			o.rotation.set(0, (s.end ? Math.PI / 2 : 0) + Math.sin(t * 3 + s.ph) * 0.5 * (0.4 + ex), Math.sin(t * 5 + s.ph) * 0.12);
			o.updateMatrix(); cr.flags.setMatrixAt(i, o.matrix);
		});
		cr.body.instanceMatrix.needsUpdate = cr.head.instanceMatrix.needsUpdate = cr.arms.instanceMatrix.needsUpdate = cr.flags.instanceMatrix.needsUpdate = true;
	},
});
