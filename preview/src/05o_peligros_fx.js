// ═══════════════════════════════════════════════════════════════════════════
// [U-16] Peligros de estadio en pantalla (petición del propietario, 1-12-2026). Lee el estado del simulador
// (04f_peligros.js: sim.hz = { active: [Hazard] }) y dibuja cada peligro con la piel de su estadio:
//   Ola: TormentaAgua (Playa, ola de tela turquesa con espuma) · Corriente (Marino, corriente de burbujas).
//   Fauna: Tiburones (Playa, aletas que cortan la arena) · Medusas (Marino) · Monos (Selva) · Pinguinos (Nieve, de barriga).
//   Rayos: TormentaElectrica (Tejado) · TormentaVolcanica (Volcán) · TormentaTropical (Selva, con lluvia).
//   Meteoros: RocasLava (Volcán, charco de lava viva) · Meteoritos (Luna, cráter) · BolasNieve (Nieve, montón de nieve).
//   Canones: Fuelle (Tejado) · Lanzacohetes (Luna) · Confeti (Disco).   Laser: LaserDisco (Disco).
// El aviso en el suelo es siempre una marca de puntadas que se llena (VfxMarks de 05i_u09fx.js) o, para lo que ocupa una
// franja (olas, carriles de los cañones, el láser), una franja pespunteada que se llena. Si sim.hz no existe, no se dibuja
// nada. Todo se construye una vez por partido (pools por piel, al primer uso como mucho); cada fotograma solo se mueven,
// escalan y funden las mallas. Menos detalle con LOW_END. Nada tapa el balón: las piezas altas son translúcidas o bajas.
// ═══════════════════════════════════════════════════════════════════════════
const PGFX = {
	Marks: 14, // marcas redondas a la vez (rayos y meteoros en parejas, criaturas al salir)
	Strips: 6, // franjas pespunteadas a la vez (2 olas, 2 carriles, 2 mitades del láser)
	Color: { Ola: '#3fe0d0', Fauna: '#ffb03c', Rayos: '#ffe14a', Meteoros: '#ff7a2a', Canones: '#ff4fa3', Laser: '#ff3fd0' },
	SkinColor: { Corriente: '#7fe8ff', Medusas: '#d08aff', Pinguinos: '#3f8cff', Monos: '#ffc23c', TormentaVolcanica: '#ff9a3a', TormentaTropical: '#b8ffcf', BolasNieve: '#3f8cff', Meteoritos: '#c8d0ff', Lanzacohetes: '#9fe0ff', Confeti: '#ffd24a' },
	// Rayos por piel: [resplandor, luz del destello, ancho].
	Bolt: { TormentaElectrica: ['#8fb8ff', '#dbe7ff', 1.15], TormentaVolcanica: ['#ff7a3a', '#ffc08a', 1.15], TormentaTropical: ['#b8ffcf', '#eafff0', 1.1] },
	Beam: 46, // alto de la columna de luz de las marcas de rayo (se ven de lejos)
	Wave: { seg: 56, segLite: 28, rows: 9, crest: 1.5, ripple: 0.12, foam: 12 }, // ola: tramos, filas, alto visual (× cresta del sim), ondulación y espuma por segundo
	Bubbles: { n: 70, nLite: 34, size: [0.35, 0.9] }, // corriente: burbujas por ola y su tamaño
	Fauna: 4, // criaturas por piel a la vez
	Gun: 1.6, // escala de los cañones del peligro (se leen desde lejos)
	Meteor: { pool: 8, trail: 6, slant: 0.35 }, // meteoros a la vez, bolas de la estela y caída inclinada (studs en x/z por stud de altura)
	Puddles: 8,
	Bullets: 8,
	Laser: { y: 0.8, core: 0.3, glow: 1.05, ground: 5, colorA: '#ff2f6a', colorB: '#ff7af0' }, // alto del haz, radios del núcleo y del resplandor, ancho del brillo en el suelo y colores
	Rain: { n: 320, nLite: 140, box: [170, 70, 120], speed: 90, len: 2.4 },
};

// Perfil de la ola (de la espalda al frente, una fila por punto): [avance relativo al medio ancho, alto relativo a la cresta];
// el labio vuelca hacia delante.
const PG_WAVE_PROF = [[-1, 0.02], [-0.7, 0.22], [-0.35, 0.55], [0, 0.85], [0.3, 1.02], [0.55, 1.08], [0.75, 0.95], [0.88, 0.62], [0.96, 0.28], [1, 0.02]];
// Texturas propias (se crean una vez).
const pgTex = {
	// Pespunte de franja: puntadas blancas en una cinta (se repite a lo largo; el color lo pone el material).
	stitch: () => vfxOnce('pgStitch', () => { const t = canvasTex(64, 16, (g, w, h) => { g.fillStyle = 'rgba(255,255,255,.28)'; g.fillRect(0, 2, w, h - 4); g.fillStyle = 'rgba(40,20,10,.5)'; g.fillRect(6, 6, 30, 6); g.fillStyle = '#ffffff'; g.fillRect(4, 4, 30, 6); }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; }),
	// Ola de fieltro turquesa: cuerpo con fibras, banda de espuma blanca cosida bajo la cresta (v = fila del perfil).
	wave: (a, b) => vfxOnce('pgOla' + a + b, () => { const t = canvasTex(128, 128, (g, w, h) => {
		const gr = g.createLinearGradient(0, h, 0, 0); gr.addColorStop(0, b); gr.addColorStop(0.55, a); gr.addColorStop(1, a); g.fillStyle = gr; g.fillRect(0, 0, w, h);
		telaFelt(g, w, h, 900, 29, 'rgba(255,255,255,.4)', 'rgba(0,40,60,.3)');
		const y0 = h * 0.22, y1 = h * 0.42; g.fillStyle = '#f4fffd'; g.beginPath(); g.moveTo(0, y1); for (let x = 0; x <= w; x += 8) g.lineTo(x, y0 + Math.sin(x * 0.2) * 5); g.lineTo(w, y1); for (let x = w; x >= 0; x -= 8) g.lineTo(x, y1 + Math.sin(x * 0.15 + 1) * 4); g.closePath(); g.fill();
		g.strokeStyle = TELA.Ocre; g.lineWidth = 2; g.setLineDash([5, 4]); g.beginPath(); g.moveTo(0, y1 + 6); g.lineTo(w, y1 + 6); g.stroke();
		g.strokeStyle = 'rgba(255,255,255,.7)'; g.beginPath(); g.moveTo(0, h * 0.75); g.lineTo(w, h * 0.75); g.stroke();
	}); t.wrapS = THREE.RepeatWrapping; return t; }),
	// Corriente: rayas de agua clara en forma de flecha (se desplazan hacia donde empuja).
	flow: () => vfxOnce('pgFlow', () => { const t = canvasTex(64, 64, (g, w, h) => { g.clearRect(0, 0, w, h); g.strokeStyle = 'rgba(255,255,255,.9)'; g.lineWidth = 5; g.lineCap = 'round'; for (const x of [16, 48]) { g.beginPath(); g.moveTo(x - 10, 40); g.lineTo(x, 26); g.lineTo(x + 10, 40); g.stroke(); } }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; }),
	// Piel de tiburón de fieltro: gris azulado con el borde de ataque claro y pespunte.
	fin: () => vfxOnce('pgAleta', () => canvasTex(64, 64, (g, w, h) => { g.fillStyle = '#5d7d9a'; g.fillRect(0, 0, w, h); telaFelt(g, w, h, 400, 33, 'rgba(255,255,255,.35)', 'rgba(0,20,40,.3)'); g.fillStyle = '#9fc0d8'; g.fillRect(0, 0, w, h * 0.18); g.strokeStyle = BRAND.CremaHilo; g.lineWidth = 2; g.setLineDash([4, 3]); g.beginPath(); g.moveTo(0, h * 0.2); g.lineTo(w, h * 0.2); g.stroke(); })),
	// Cohete: blanco con franjas rojas.
	rocket: () => vfxOnce('pgCohete', () => canvasTex(64, 64, (g, w, h) => { g.fillStyle = '#f4f2ec'; g.fillRect(0, 0, w, h); g.fillStyle = BRAND.RojoTrapo; g.fillRect(0, h * 0.2, w, h * 0.12); g.fillRect(0, h * 0.62, w, h * 0.12); g.strokeStyle = TELA.Ocre; g.lineWidth = 2; g.setLineDash([4, 3]); g.beginPath(); g.moveTo(0, h * 0.5); g.lineTo(w, h * 0.5); g.stroke(); })),
	// Cañón de confeti: rayas en espiral de colores.
	popper: () => vfxOnce('pgPopper', () => { const t = canvasTex(64, 64, (g, w, h) => { const cols = ['#ff4fa3', '#ffd24a', '#3fe0ff', '#7cff6b']; for (let i = -4; i < 8; i++) { g.fillStyle = cols[(i + 8) % 4]; g.beginPath(); g.moveTo(i * 16, h); g.lineTo(i * 16 + 16, h); g.lineTo(i * 16 + 48, 0); g.lineTo(i * 16 + 32, 0); g.closePath(); g.fill(); } telaFelt(g, w, h, 300, 5, 'rgba(255,255,255,.4)', 'rgba(0,0,0,.2)'); }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; }),
	// Bala de fieltro con su costura.
	ball: () => vfxOnce('pgBala', () => canvasTex(64, 32, (g, w, h) => { g.fillStyle = '#3a3448'; g.fillRect(0, 0, w, h); telaFelt(g, w, h, 300, 9, 'rgba(255,255,255,.3)', 'rgba(0,0,0,.3)'); g.strokeStyle = BRAND.CremaHilo; g.lineWidth = 2; g.setLineDash([4, 3]); g.beginPath(); g.moveTo(0, h / 2); g.lineTo(w, h / 2); g.stroke(); })),
};

// Franjas pespunteadas (pool): relleno que crece desde un extremo y dos pespuntes a lo largo de los bordes.
// put(cx, cz, len, wid, ang, k, color, t): centro, largo (a lo largo de ang), ancho, ángulo (rad, desde +x hacia +z),
// cuánto se ha llenado (0–1, desde el extremo «de salida»), color y reloj.
class PgStrips {
	constructor(parent, n) {
		this.list = []; this.i = 0;
		for (let k = 0; k < n; k++) {
			const g = new THREE.Group(); g.name = 'PH_Peligro_Franja'; g.visible = false;
			const fill = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: vfxTex.warnFill(), transparent: true, opacity: 0.4, depthWrite: false })); fill.rotation.x = -Math.PI / 2; fill.position.y = 0.13; g.add(fill);
			const edges = [0, 1, 2, 3].map((j) => { const tx = pgTex.stitch().clone(); tx.needsUpdate = true; const m = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: tx, transparent: true, depthWrite: false })); m.rotation.set(-Math.PI / 2, 0, j < 2 ? 0 : Math.PI / 2); m.position.y = 0.15; g.add(m); return m; });
			parent.add(g); this.list.push({ g, fill, edges, col: '' });
		}
	}
	begin() { this.i = 0; }
	put(cx, cz, len, wid, ang, k, color, t) {
		const S = this.list[this.i++];
		if (!S) return;
		S.g.visible = true; S.g.position.set(cx, 0, cz); S.g.rotation.y = -ang;
		if (S.col !== color) { S.col = color; S.fill.material.color.set(color); for (const e of S.edges) e.material.color.set(color); }
		const pulse = Math.abs(Math.sin(t * (5 + k * 10))), f = Math.max(0.02, k);
		S.fill.scale.set(len * f, wid, 1); S.fill.position.x = -len / 2 + (len * f) / 2; S.fill.material.opacity = 0.25 + 0.3 * k;
		S.edges.forEach((e, j) => { const along = j < 2, L = along ? len : wid; e.scale.set(L, 0.7, 1); e.position.set(along ? 0 : (j === 2 ? -1 : 1) * len / 2, 0.15, along ? (j ? 1 : -1) * wid / 2 : 0); e.material.map.repeat.set(L / 4, 1); e.material.map.offset.x = -t * 0.6; e.material.opacity = 0.6 + 0.4 * pulse; });
	}
	end() { for (; this.i < this.list.length; this.i++) this.list[this.i].g.visible = false; }
}

Object.assign(View.prototype, {
	// ── Construcción (una vez por partido) ──
	buildPeligros(sim) {
		this.pg = null;
		const SH = ARC.StadiumHazards;
		if (!SH || !SH.ByStadium) return;
		const st = sim.opts.stadium, G = new THREE.Group(); G.name = 'PH_Peligros'; this.scene.add(G);
		const P = (this.pg = { G, st, t: 0, skins: {}, seen: new WeakSet(), struck: new WeakSet(), shots: new WeakMap(), marks: new VfxMarks(G, PGFX.Marks, 'PH_Peligro_Marca'), strips: new PgStrips(G, PGFX.Strips), rain: null });
		// Las pieles del estadio se preparan ya (sin tirones al empezar el primer peligro).
		for (const kind of SH.ByStadium[st] || []) this.pgSkin(kind, this.pgSkinName(st, kind));
		return P;
	},
	pgSkinName(st, kind) { const S = ARC.StadiumHazards.Skins, s = S && S[st] && S[st][kind]; return (s && s.skin) || kind; },
	pgSkin(kind, name) {
		const P = this.pg, key = kind + ':' + name;
		if (P.skins[key] !== undefined) return P.skins[key];
		const make = this['pgBuild' + kind];
		return (P.skins[key] = make ? make.call(this, name) : null);
	},
	pgColor(h) { return PGFX.SkinColor[h.skin] || PGFX.Color[h.kind] || '#ffe14a'; },
	// Cuánto se ve el peligro: entra con el aviso y se va en la fase «fin» (EndFade).
	pgFade(h, sim) { if (h.phase !== 'fin') return 1; const E = ARC.StadiumHazards.EndFade || 0.8; return clamp(1 - (sim.t - (h.endAt === undefined ? sim.t : h.endAt)) / E, 0, 1); },
	pgWarnK(h, sim) { return clamp((sim.t - h.t0) / Math.max(0.01, h.warnUntil - h.t0), 0, 1); },

	// ── Cada fotograma ──
	updatePeligros(dt, sim) {
		const P = this.pg;
		if (!P) return;
		P.t += dt;
		const t = P.t, hz = sim.hz, list = hz && Array.isArray(hz.active) ? hz.active : null;
		P.marks.begin(); P.strips.begin();
		for (const k in P.skins) if (P.skins[k]) P.skins[k].used = false;
		if (list) for (const h of list) {
			const sk = this.pgSkin(h.kind, h.skin || this.pgSkinName(P.st, h.kind));
			if (!sk) continue;
			sk.used = true;
			sk.tick(h, dt, t, sim);
			if ((h.kind === 'Rayos' || h.skin === 'TormentaAgua') && h.phase !== 'fin' && this.u9) this.u9.skyHz = sim.t + 0.6; // nubes y cielo cargado
		}
		for (const k in P.skins) { const sk = P.skins[k]; if (sk && !sk.used && sk.idle) sk.idle(dt, t, sim); }
		this.pgRainTick(dt, list);
		P.marks.end(); P.strips.end();
	},
	// Golpes del peligro: chispazo del color de la piel en quien recibe (y en el balón).
	pgEvent(kind, d) {
		const P = this.pg;
		if (!P || !d || !d.h) return;
		if (kind === 'hazardHit2') {
			const col = this.pgColor(d.h), x = d.x === undefined ? (d.p ? d.p.x : 0) : d.x, z = d.z === undefined ? (d.p ? d.p.z : 0) : d.z;
			this.u9Ring(x, d.ball ? 2 : 0.3, z, col, 1, d.ball ? 7 : 5, 0.35, !d.ball, 0.85);
			if (this.sparks) this.sparks(x, d.p ? 3 : 2, z, col, d.p ? 6 : 4, 10);
		}
	},

	// ── Ola ─────────────────────────────────────────────────────────────
	pgBuildOla(name) {
		const P = this.pg, G = new THREE.Group(); G.name = 'PH_Peligro_' + name; P.G.add(G);
		const W = PGFX.Wave, lite = LOW_END, waves = [];
		if (name === 'Corriente') {
			const n = lite ? PGFX.Bubbles.nLite : PGFX.Bubbles.n, geo = vfxOnce('pgBurbuja', () => new THREE.SphereGeometry(1, lite ? 6 : 8, lite ? 4 : 6));
			const mat = new THREE.MeshPhongMaterial({ color: '#e4fbff', emissive: '#2a8aa0', emissiveIntensity: 0.25, shininess: 110, specular: '#ffffff', transparent: true, opacity: 0.55, depthWrite: false });
			for (let i = 0; i < 2; i++) {
				const g = new THREE.Group(); g.visible = false; G.add(g);
				const bub = new THREE.InstancedMesh(geo, mat, n); bub.frustumCulled = false; bub.instanceMatrix.setUsage(THREE.DynamicDrawUsage); g.add(bub);
				const tx = pgTex.flow().clone(); tx.needsUpdate = true;
				const flow = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: tx, color: '#aef4ff', transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending })); flow.rotation.x = -Math.PI / 2; flow.position.y = 0.16; g.add(flow);
				const veil = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ color: '#3fc8e0', transparent: true, opacity: 0, depthWrite: false })); veil.rotation.x = -Math.PI / 2; veil.position.y = 0.12; g.add(veil);
				const seeds = Array.from({ length: n }, () => ({ u: Math.random() * 2 - 1, v: Math.random() * 2 - 1, y: Math.random(), s: lerp(PGFX.Bubbles.size[0], PGFX.Bubbles.size[1], Math.random()), sp: 0.6 + Math.random() * 0.8, ph: Math.random() * 6 }));
				waves.push({ g, bub, flow, veil, seeds, vis: 0 });
			}
		} else {
			// Ola de tela: rejilla (tramos a lo largo de x × filas del perfil) que se recalcula cada fotograma (ondula y rompe).
			const segs = lite ? W.segLite : W.seg, rows = W.rows, mat = lamb('#ffffff', { map: pgTex.wave('#55e0d6', '#1f9fb0'), side: THREE.DoubleSide, transparent: true, opacity: 0.92 });
			for (let i = 0; i < 2; i++) {
				const pos = new Float32Array((segs + 1) * (rows + 1) * 3), uv = new Float32Array((segs + 1) * (rows + 1) * 2), idx = [];
				for (let a = 0; a <= segs; a++) for (let b = 0; b <= rows; b++) { const v = a * (rows + 1) + b; uv[v * 2] = (a / segs) * 8; uv[v * 2 + 1] = b / rows; if (a < segs && b < rows) idx.push(v, v + rows + 1, v + 1, v + 1, v + rows + 1, v + rows + 2); }
				const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(pos, 3).setUsage(THREE.DynamicDrawUsage)); geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2)); geo.setIndex(idx);
				// Normales una sola vez con una ola tipo (cada fotograma solo cambian alto y ondulación: nada nuevo por fotograma).
				for (let a = 0; a <= segs; a++) for (let b = 0; b <= rows; b++) { const q = PG_WAVE_PROF[b], v = (a * (rows + 1) + b) * 3; pos[v] = -50 + (100 * a) / segs; pos[v + 1] = q[1] * 4; pos[v + 2] = (i ? -1 : 1) * q[0] * 7; }
				geo.computeVertexNormals();
				const m = new THREE.Mesh(geo, mat); m.frustumCulled = false; m.visible = false; m.castShadow = !lite; m.name = 'PH_Peligro_OlaTela'; G.add(m);
				waves.push({ m, pos, segs, rows, vis: 0, spray: 0 });
			}
		}
		const prof = PG_WAVE_PROF;
		const S = {
			tick: (h, dt, t, sim) => {
				const f = this.pgFade(h, sim), wk = this.pgWarnK(h, sim), col = this.pgColor(h), aviso = h.phase === 'aviso';
				h.items.forEach((it, i) => {
					const w = waves[i];
					if (!w) return;
					const s = i === 0 ? 1 : -1, len = it.len || h.len || HL * 0.5, r = it.r || h.r || 7;
					if (aviso) P.strips.put(0, it.z, 2 * r, 2 * len, s > 0 ? Math.PI / 2 : -Math.PI / 2, wk, col, t); // franja de salida junto a la banda: se llena hacia el centro
					const want = aviso ? 0.35 * wk : it.alive ? 1 : 0.5 * f; // al romper en el centro baja
					w.vis = lerp(w.vis, want * f, 1 - Math.exp(-6 * dt));
					if (name === 'Corriente') this.pgCurrent(w, it, s, len, r, h, dt, t);
					else this.pgWave(w, it, s, len, r, h, prof, dt, t, sim);
				});
			},
			idle: () => { for (const w of waves) { w.vis = 0; if (w.m) w.m.visible = false; if (w.g) w.g.visible = false; } },
		};
		return S;
	},
	pgWave(w, it, s, len, r, h, prof, dt, t, sim) {
		const W = PGFX.Wave, crest = (h.crest || 3) * W.crest * w.vis, pos = w.pos, segs = w.segs, rows = w.rows;
		w.m.visible = w.vis > 0.02;
		if (!w.m.visible) return;
		const broke = !it.alive;
		for (let a = 0; a <= segs; a++) {
			const x = -len + (2 * len * a) / segs, e = Math.min(1, (len - Math.abs(x)) / 8), end = e * e * (3 - 2 * e); // los extremos bajan redondeados
			const rip = 1 + W.ripple * Math.sin(x * 0.17 + t * 4) + (broke ? 0.25 * Math.sin(x * 0.5 + t * 9) : 0), dz = Math.sin(x * 0.07 + t * 2.2) * 0.8;
			for (let b = 0; b <= rows; b++) {
				const q = prof[Math.min(prof.length - 1, Math.round((b / rows) * (prof.length - 1)))], v = (a * (rows + 1) + b) * 3;
				pos[v] = x; pos[v + 1] = Math.max(0.05, q[1] * crest * rip * end); pos[v + 2] = it.z + s * (q[0] * r + dz * q[1]);
			}
		}
		w.m.geometry.attributes.position.needsUpdate = true;
		// Espuma: pelusa blanca que salta de la cresta (y mucha al romper en el centro).
		const T = this.fx2 && this.fx2.tela;
		if (T && w.vis > 0.3) {
			w.spray += dt * (broke ? W.foam * 3 : W.foam) * (LOW_END ? 0.5 : 1);
			while (w.spray >= 1) { w.spray -= 1; const x = (Math.random() * 2 - 1) * len * 0.95; T.pelusa.spawn(x, crest * 0.9, it.z + s * r * 0.6, (Math.random() - 0.5) * 3, 3 + Math.random() * 4, s * (4 + Math.random() * 6), 1.2 + Math.random() * 1.2, 0.7 + Math.random() * 0.4, Math.random() < 0.7 ? '#ffffff' : '#c8fff8', 9, 1.5, 0.8); }
		}
		void sim;
	},
	pgCurrent(w, it, s, len, r, h, dt, t) {
		w.g.visible = w.vis > 0.02;
		if (!w.g.visible) return;
		const o = tfxTmp(), crest = (h.crest || 3) * 1.6;
		w.flow.scale.set(2 * len, 2 * r, 1); w.flow.position.z = it.z; w.flow.rotation.z = s > 0 ? Math.PI : 0; w.flow.material.opacity = 0.45 * w.vis;
		w.flow.material.map.repeat.set((2 * len) / 8, (2 * r) / 8); w.flow.material.map.offset.y -= dt * 2.2;
		w.veil.scale.set(2 * len, 2 * r, 1); w.veil.position.z = it.z; w.veil.material.opacity = 0.18 * w.vis;
		w.seeds.forEach((q, i) => {
			q.y += dt * q.sp * 0.45; if (q.y > 1) { q.y = 0; q.u = Math.random() * 2 - 1; }
			q.v += dt * s * 0.9 * q.sp; if (q.v > 1) q.v -= 2; if (q.v < -1) q.v += 2;
			const sz = q.s * w.vis * (q.y < 0.1 ? q.y / 0.1 : q.y > 0.85 ? (1 - q.y) / 0.15 : 1);
			o.p.set(q.u * len + Math.sin(t * 2 + q.ph) * 0.6, 0.4 + q.y * crest, it.z + q.v * r);
			o.q.set(0, 0, 0, 1); o.s.set(sz, sz, sz); o.m.compose(o.p, o.q, o.s); w.bub.setMatrixAt(i, o.m);
		});
		w.bub.instanceMatrix.needsUpdate = true;
	},

	// ── Fauna ───────────────────────────────────────────────────────────
	pgBuildFauna(name) {
		const P = this.pg, G = new THREE.Group(); G.name = 'PH_Peligro_' + name; P.G.add(G);
		const list = [];
		const skinCol = PGFX.SkinColor[name] || PGFX.Color.Fauna;
		for (let i = 0; i < PGFX.Fauna; i++) {
			const c = this['pgCreature' + name] ? this['pgCreature' + name](i) : this.pgCreatureTiburones(i); c.g.visible = false; G.add(c.g);
			// Anillo en el suelo con el radio de choque: se ve venir (y se lee desde arriba).
			const ring = new THREE.Mesh(vfxGeo.ring(), U9.glow(skinCol, 0.5)); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.13; ring.scale.setScalar(3); c.g.add(ring);
			list.push(Object.assign(c, { vis: 0, yaw: 0, it: null, trail: 0, ring }));
		}
		const S = {
			tick: (h, dt, t, sim) => {
				const f = this.pgFade(h, sim), wk = this.pgWarnK(h, sim), col = this.pgColor(h), aviso = h.phase === 'aviso';
				list.forEach((c, i) => {
					const it = h.items[i];
					if (!it) { c.vis = Math.max(0, c.vis - dt * 3); c.g.visible = c.vis > 0.01; return; }
					if (aviso) this.pg.marks.put(it.x, it.z, (it.r || 3) * 1.5, wk, col, t, 0);
					const want = aviso ? 0 : f;
					c.vis = want > c.vis ? Math.min(want, c.vis + dt * 3) : Math.max(want, c.vis - dt * 3);
					c.g.visible = c.vis > 0.01;
					if (!c.g.visible) return;
					c.g.position.set(it.x, 0, it.z);
					const sp = hyp(it.vx || 0, it.vz || 0);
					if (sp > 0.5) { const y = Math.atan2(it.vx, it.vz); c.yaw += angDiff(c.yaw, y) * (1 - Math.exp(-8 * dt)); }
					c.g.rotation.y = c.yaw;
					c.g.scale.setScalar(Math.max(0.01, backOut(c.vis)) * (it.r || 3) / 3);
					c.ring.material.opacity = 0.35 + 0.2 * Math.sin(t * 6 + i);
					c.anim(dt, t + i * 1.7, sp, it);
				});
			},
			idle: (dt) => { for (const c of list) { c.vis = Math.max(0, c.vis - dt * 3); c.g.visible = c.vis > 0.01; if (c.g.visible) c.g.scale.multiplyScalar(0.92); } },
		};
		return S;
	},
	// Aleta de tiburón de fieltro que corta la arena (un surco de arena y espuma detrás) y la sombra del cuerpo debajo.
	pgCreatureTiburones() {
		const g = new THREE.Group(), body = new THREE.Group(); g.add(body);
		const sh = new THREE.Shape(); sh.moveTo(-1.6, 0); sh.quadraticCurveTo(-0.9, 1.6, 0.9, 3.4); sh.quadraticCurveTo(0.6, 1.6, 1.5, 0); sh.closePath();
		const fin = new THREE.Mesh(vfxOnce('pgAletaGeo', () => { const e = new THREE.ExtrudeGeometry(sh, { depth: 0.8, bevelEnabled: true, bevelThickness: 0.25, bevelSize: 0.22, bevelSegments: 2, curveSegments: 8 }); e.translate(0, 0, -0.4); e.rotateY(Math.PI / 2); return e; /* la punta, hacia atrás */ }), lamb('#ffffff', { map: pgTex.fin() })); fin.castShadow = true; body.add(fin);
		const shadow = new THREE.Mesh(vfxGeo.disc(), new THREE.MeshBasicMaterial({ color: '#1d3550', transparent: true, opacity: 0.22, depthWrite: false })); shadow.rotation.x = -Math.PI / 2; shadow.position.set(0, 0.11, -0.4); shadow.scale.set(1.8, 3.2, 1); g.add(shadow);
		const skin = lamb('#ffffff', { map: pgTex.fin() });
		const back = new THREE.Mesh(vfxOnce('pgLomo', () => new THREE.SphereGeometry(1, 14, 8, 0, TWO_PI, 0, Math.PI / 2)), skin); back.scale.set(1.4, 0.85, 2.8); back.position.set(0, -0.15, -0.2); back.castShadow = true; body.add(back);
		const tail = new THREE.Mesh(vfxOnce('pgColaTib', () => { const t = new THREE.ConeGeometry(0.9, 2, 4); t.rotateX(-Math.PI / 2); t.scale(0.35, 1, 1); return t; }), skin); tail.position.set(0, 0.45, -3.2); body.add(tail);
		const mound = new THREE.Mesh(vfxOnce('pgMontonArena', () => { const t = new THREE.TorusGeometry(1, 0.45, 5, 16); t.rotateX(Math.PI / 2); t.scale(1, 0.5, 1); return t; }), lamb('#e8c88c', { map: fabricTex('fieltro') })); mound.scale.set(1.8, 1, 3.1); mound.position.set(0, 0.05, -0.2); g.add(mound);
		const c = { g, body };
		c.anim = (dt, t, sp, it) => {
			body.position.y = Math.sin(t * 3) * 0.25 - 0.1; body.rotation.z = Math.sin(t * 2.4) * 0.12; tail.rotation.y = Math.sin(t * 7) * 0.5;
			const T = this.fx2 && this.fx2.tela; c.trail += dt * (LOW_END ? 6 : 12);
			while (T && c.trail >= 1) { c.trail -= 1; const back = -1.8; T.pelusa.spawn(it.x + Math.sin(c.yaw) * back + (Math.random() - 0.5), 0.4, it.z + Math.cos(c.yaw) * back + (Math.random() - 0.5), -it.vx * 0.15 + (Math.random() - 0.5) * 3, 1.5 + Math.random() * 2, -it.vz * 0.15 + (Math.random() - 0.5) * 3, 0.9 + Math.random() * 0.8, 0.6, Math.random() < 0.5 ? '#f4dca8' : '#ffffff', 6, 2, 0.6); }
		};
		return c;
	},
	// Medusa: campana translúcida que late, brillo por dentro y tentáculos que ondulan.
	pgCreatureMedusas(i) {
		const g = new THREE.Group(), body = new THREE.Group(); body.position.y = 3; g.add(body);
		const col = ['#d08aff', '#ff8ad0'][i % 2];
		const bell = new THREE.Mesh(vfxOnce('pgCampana', () => new THREE.LatheGeometry([[0, 1.6], [0.9, 1.5], [1.6, 1.05], [1.95, 0.4], [2, 0], [1.75, -0.12]].map(([x, y]) => new THREE.Vector2(x, y)), LOW_END ? 12 : 18)), new THREE.MeshPhongMaterial({ color: col, emissive: col, emissiveIntensity: 0.35, shininess: 90, specular: '#ffffff', transparent: true, opacity: 0.6, side: THREE.DoubleSide, depthWrite: false })); body.add(bell);
		const core = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: col, transparent: true, opacity: 0.8, depthWrite: false, blending: THREE.AdditiveBlending })); core.position.y = 0.7; core.scale.setScalar(3.4); body.add(core);
		const tents = [], tg = vfxOnce('pgTentaculo', () => { const c = new THREE.CylinderGeometry(0.1, 0.04, 3, 4, 3, true); c.translate(0, -1.5, 0); return c; }), tm = lamb(col, { transparent: true, opacity: 0.75 });
		for (let k = 0; k < 6; k++) { const a = (k / 6) * TWO_PI, m = new THREE.Mesh(tg, tm); m.position.set(Math.cos(a) * 1.2, 0, Math.sin(a) * 1.2); body.add(m); tents.push({ m, a }); }
		const glow = new THREE.Mesh(vfxGeo.disc(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), color: col, transparent: true, opacity: 0.35, depthWrite: false, blending: THREE.AdditiveBlending })); glow.rotation.x = -Math.PI / 2; glow.position.y = 0.12; glow.scale.setScalar(3.4); g.add(glow);
		return { g, body, anim: (dt, t) => { const p = Math.sin(t * 3.2); body.position.y = 2.6 + Math.sin(t * 1.6) * 0.5; bell.scale.set(1 - p * 0.08, 1 + p * 0.12, 1 - p * 0.08); core.material.opacity = 0.6 + 0.3 * Math.max(0, p); for (const q of tents) { q.m.rotation.x = Math.sin(t * 3 + q.a) * 0.35; q.m.rotation.z = Math.cos(t * 2.6 + q.a) * 0.35; } } };
	},
	// Mono de fieltro que corre a saltos: cuerpo, tripa, cabeza con cara clara, orejas, brazos que bracean y cola en espiral.
	pgCreatureMonos() {
		const g = new THREE.Group(), body = new THREE.Group(); g.add(body);
		const fur = cloth('#8a5a33', 'fieltro'), face = lamb('#f0c89a'), dark = lamb('#2a1a10'), sph = vfxOnce('pgEsfera', () => new THREE.SphereGeometry(1, 10, 8));
		const add = (geo, mat, x, y, z, sx, sy, sz, par) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.scale.set(sx, sy, sz); m.castShadow = true; (par || body).add(m); return m; };
		add(sph, fur, 0, 2.1, 0, 1.25, 1.4, 1.1);
		add(sph, face, 0, 1.9, 0.75, 0.8, 0.9, 0.5);
		const head = new THREE.Group(); head.position.set(0, 3.7, 0.3); body.add(head);
		add(sph, fur, 0, 0, 0, 1.05, 1, 1, head);
		add(sph, face, 0, -0.1, 0.62, 0.75, 0.65, 0.5, head);
		for (const sx of [-1, 1]) { add(sph, face, sx * 1.05, 0.15, 0, 0.42, 0.42, 0.2, head); add(sph, dark, sx * 0.3, 0.2, 0.95, 0.13, 0.17, 0.1, head); }
		const arms = [-1, 1].map((sx) => { const a = new THREE.Group(); a.position.set(sx * 1.15, 2.8, 0); body.add(a); add(vfxOnce('pgBrazo', () => { const c = new THREE.CylinderGeometry(0.28, 0.24, 2.2, 6); c.translate(0, -1.1, 0); return c; }), fur, 0, 0, 0, 1, 1, 1, a); return a; });
		const legs = [-1, 1].map((sx) => add(sph, fur, sx * 0.6, 0.6, 0, 0.45, 0.6, 0.55));
		const tail = new THREE.Mesh(vfxOnce('pgCola', () => new THREE.TorusGeometry(0.9, 0.18, 5, 12, Math.PI * 1.4)), fur); tail.position.set(0, 2.2, -1.5); tail.rotation.set(0, Math.PI / 2, 0); body.add(tail);
		return { g, body, anim: (dt, t, sp) => { const run = sp > 0.5 ? 1 : 0.3, ph = t * 10; body.position.y = Math.abs(Math.sin(ph)) * 1.1 * run; body.rotation.x = 0.15 * run; arms[0].rotation.x = Math.sin(ph) * 1.2 * run - 0.3; arms[1].rotation.x = -Math.sin(ph) * 1.2 * run - 0.3; legs[0].position.z = Math.sin(ph) * 0.5; legs[1].position.z = -Math.sin(ph) * 0.5; head.rotation.z = Math.sin(t * 3) * 0.15; tail.rotation.z = Math.sin(t * 4) * 0.3; } };
	},
	// Pingüino que se desliza de barriga: cuerpo negro, tripa blanca, pico y patas naranjas, aletas abiertas y polvo de nieve.
	pgCreaturePinguinos() {
		const g = new THREE.Group(), body = new THREE.Group(); body.rotation.x = Math.PI / 2 - 0.25; body.position.y = 1.1; g.add(body);
		const blk = cloth('#2a2c3a', 'fieltro'), wht = lamb('#f6f8ff'), org = lamb('#ff9a2a'), sph = vfxOnce('pgEsfera', () => new THREE.SphereGeometry(1, 10, 8));
		const add = (geo, mat, x, y, z, sx, sy, sz, rx) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.scale.set(sx, sy, sz); if (rx) m.rotation.x = rx; m.castShadow = true; body.add(m); return m; };
		add(sph, blk, 0, 0, 0, 1.25, 2.1, 1.05);
		add(sph, wht, 0, -0.1, 0.45, 0.95, 1.7, 0.7);
		add(sph, blk, 0, 2.1, 0.1, 0.95, 0.9, 0.9);
		add(sph, wht, 0, 2.0, 0.55, 0.65, 0.6, 0.45);
		add(vfxOnce('pgPico', () => new THREE.ConeGeometry(0.28, 0.8, 6)), org, 0, 2.6, 0.55, 1, 1, 1);
		for (const sx of [-1, 1]) add(sph, blk, sx * 1.4, 0.4, 0, 0.25, 1.3, 0.5).rotation.z = sx * 0.9;
		for (const sx of [-1, 1]) add(sph, org, sx * 0.45, -2.1, 0.2, 0.35, 0.45, 0.18);
		for (const sx of [-1, 1]) add(sph, lamb('#14141c'), sx * 0.4, 2.4, -0.62, 0.12, 0.14, 0.09); // ojos arriba (el pingüino va tumbado)
		const c = { g, body, trail: 0 };
		c.anim = (dt, t, sp, it) => {
			body.rotation.z = Math.sin(t * 6) * 0.12;
			const T = this.fx2 && this.fx2.tela; c.trail += dt * (LOW_END ? 7 : 14);
			while (T && c.trail >= 1) { c.trail -= 1; T.pelusa.spawn(it.x - Math.sin(c.yaw) * 2.4 + (Math.random() - 0.5), 0.5, it.z - Math.cos(c.yaw) * 2.4 + (Math.random() - 0.5), (Math.random() - 0.5) * 4, 2 + Math.random() * 3, (Math.random() - 0.5) * 4, 0.8 + Math.random() * 0.7, 0.55, '#ffffff', 8, 2, 0.6); }
		};
		return c;
	},

	// ── Rayos ───────────────────────────────────────────────────────────
	pgBuildRayos(name) {
		const P = this.pg, B = PGFX.Bolt[name] || PGFX.Bolt.TormentaElectrica;
		const S = {
			tick: (h, dt, t, sim) => {
				const col = this.pgColor(h), lite = name === 'TormentaVolcanica';
				for (const it of h.items) {
					if (!P.seen.has(it)) { P.seen.add(it); this.vfxStormSpot(it.x, it.z); }
					if (!it.struck && sim.t < it.at) { const k = clamp((sim.t - (it.mark === undefined ? h.warnUntil : it.mark)) / Math.max(0.01, it.at - (it.mark === undefined ? h.warnUntil : it.mark)), 0, 1); P.marks.put(it.x, it.z, it.r || h.r || 6, k, col, t, PGFX.Beam); continue; }
					if (!P.struck.has(it)) { P.struck.add(it); this.u9Bolt(it.x, it.z, null, { glow: B[0], light: B[1], k: B[2], r: it.r || h.r || 6 }); if (lite && this.puff) this.pgAsh(it.x, it.z); }
				}
			},
		};
		return S;
	},
	// Ceniza del volcán: algodón gris oscuro que sube tras el rayo.
	pgAsh(x, z) {
		const T = this.fx2 && this.fx2.tela;
		if (!T) return;
		for (let i = 0; i < (LOW_END ? 4 : 8); i++) T.pelusa.spawn(x + (Math.random() - 0.5) * 4, 1, z + (Math.random() - 0.5) * 4, (Math.random() - 0.5) * 4, 4 + Math.random() * 4, (Math.random() - 0.5) * 4, 2 + Math.random() * 1.5, 1.6, Math.random() < 0.5 ? '#4a3c3a' : '#6a5a54', -1, 1, 1.4);
	},
	// Lluvia de la tormenta tropical y de la tormenta de agua: trazos que caen alrededor de lo que mira la cámara.
	pgRainTick(dt, list) {
		const P = this.pg;
		let want = false;
		if (list) for (const h of list) if ((h.skin === 'TormentaTropical' || h.skin === 'TormentaAgua') && h.phase !== 'fin') want = true;
		if (!want && !P.rain) return;
		if (!P.rain) {
			const R = PGFX.Rain, n = LOW_END ? R.nLite : R.n, pos = new Float32Array(n * 6), geo = new THREE.BufferGeometry();
			geo.setAttribute('position', new THREE.BufferAttribute(pos, 3).setUsage(THREE.DynamicDrawUsage));
			const m = new THREE.LineSegments(geo, new THREE.LineBasicMaterial({ color: '#cfe9ff', transparent: true, opacity: 0, depthWrite: false })); m.frustumCulled = false; m.name = 'PH_Peligro_Lluvia'; P.G.add(m);
			P.rain = { m, pos, n, seeds: Array.from({ length: n }, () => ({ x: Math.random() - 0.5, y: Math.random(), z: Math.random() - 0.5 })), a: 0 };
		}
		const Rn = P.rain, R = PGFX.Rain, L = this.camLook;
		Rn.a = clamp(Rn.a + (want ? dt : -dt) * 1.5, 0, 1);
		Rn.m.visible = Rn.a > 0.01;
		if (!Rn.m.visible) return;
		Rn.m.material.opacity = 0.5 * Rn.a;
		for (let i = 0; i < Rn.n; i++) {
			const q = Rn.seeds[i];
			q.y -= (dt * R.speed) / R.box[1]; if (q.y < 0) { q.y += 1; q.x = Math.random() - 0.5; q.z = Math.random() - 0.5; }
			const x = L.x + q.x * R.box[0], y = q.y * R.box[1], z = L.z + q.z * R.box[2], v = i * 6;
			Rn.pos[v] = x; Rn.pos[v + 1] = y; Rn.pos[v + 2] = z; Rn.pos[v + 3] = x + 0.4; Rn.pos[v + 4] = y + R.len; Rn.pos[v + 5] = z;
		}
		Rn.m.geometry.attributes.position.needsUpdate = true;
	},

	// ── Meteoros ────────────────────────────────────────────────────────
	pgBuildMeteoros(name) {
		const P = this.pg, G = new THREE.Group(); G.name = 'PH_Peligro_' + name; P.G.add(G);
		const M = PGFX.Meteor, lava = name === 'RocasLava', snow = name === 'BolasNieve';
		const trailCol = lava ? ['#ffd040', '#ff6a1a'] : snow ? ['#ffffff', '#cfefff'] : ['#e0f0ff', '#7ab8ff'];
		const rockGeo = snow ? vfxOnce('pgBolaNieve', () => new THREE.IcosahedronGeometry(1, 2)) : vfxRockGeo(lava ? 77 : 78, 1, lava ? { base: '#3a2422', top: '#ff8a30', low: '#1a1010', jag: 0.4 } : { base: '#8a8aa0', top: '#c8c8dc', low: '#4a4a5e', jag: 0.4 });
		const rockMat = snow ? lamb('#ffffff', { map: fabricTex('punto'), emissive: '#bfe8ff', emissiveIntensity: 0.2 }) : lamb('#ffffff', { vertexColors: true, emissive: lava ? '#ff4a10' : '#3a5aa0', emissiveIntensity: lava ? 0.55 : 0.25 });
		const meteors = [];
		for (let i = 0; i < M.pool; i++) {
			const g = new THREE.Group(); g.visible = false; G.add(g);
			const rock = new THREE.Mesh(rockGeo, rockMat); rock.castShadow = true; g.add(rock);
			const trail = [];
			for (let k = 0; k < M.trail; k++) { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: trailCol[k % 2], transparent: true, depthWrite: false, blending: snow ? THREE.NormalBlending : THREE.AdditiveBlending, opacity: 0.8 * (1 - k / M.trail) })); g.add(s); trail.push(s); }
			meteors.push({ g, rock, trail, it: null });
		}
		// Lo que deja: charco de lava viva, cráter de polvo o montón de nieve.
		const puddles = [];
		for (let i = 0; i < PGFX.Puddles; i++) {
			if (lava) { puddles.push({ L: this.vfxLavaPool(G, 20 + i), it: null }); continue; }
			const g = new THREE.Group(); g.visible = false; G.add(g);
			if (snow) {
				const pile = new THREE.Mesh(vfxOnce('pgMonton', () => { const s = vfxRockGeo(91, 2, { base: '#f4f8ff', top: '#ffffff', low: '#c8dcf0', jag: 0.25, flat: 0.45 }); return s; }), lamb('#ffffff', { vertexColors: true })); pile.castShadow = true; g.add(pile);
				for (let k = 0; k < 3; k++) { const b = new THREE.Mesh(vfxOnce('pgBolaNieve', () => new THREE.IcosahedronGeometry(1, 2)), lamb('#ffffff', { map: fabricTex('punto') })); const a = k * 2.1; b.position.set(Math.cos(a) * 0.95, 0.2, Math.sin(a) * 0.95); b.scale.setScalar(0.22); g.add(b); }
				puddles.push({ g, pile, it: null, k: 0 });
			} else {
				const rim = new THREE.Mesh(vfxOnce('pgCraterRim', () => { const t = new THREE.TorusGeometry(1, 0.22, 6, 24); t.rotateX(Math.PI / 2); t.scale(1, 0.6, 1); return t; }), lamb('#a8a6b8', { map: fabricTex('fieltro') })); rim.castShadow = true; g.add(rim);
				const hole = new THREE.Mesh(vfxGeo.disc(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), color: '#2a2a40', transparent: true, opacity: 0.75, depthWrite: false })); hole.rotation.x = -Math.PI / 2; hole.position.y = 0.1; hole.scale.setScalar(1.15); g.add(hole);
				const core = new THREE.Mesh(rockGeo, rockMat); core.scale.setScalar(0.28); core.position.y = 0.15; g.add(core);
				puddles.push({ g, rim, it: null, k: 0 });
			}
		}
		const S = {
			tick: (h, dt, t, sim) => {
				const col = this.pgColor(h);
				let mi = 0, pi = 0;
				for (const it of h.items) {
					const R = it.r || h.r || 6;
					if (!it.struck) {
						const k = clamp((sim.t - (it.mark === undefined ? h.warnUntil : it.mark)) / Math.max(0.01, (it.at || h.warnUntil) - (it.mark === undefined ? h.warnUntil : it.mark)), 0, 1);
						P.marks.put(it.x, it.z, R, k, col, t, 0);
						const m = meteors[mi++];
						if (m) this.pgMeteor(m, it, R, dt, t, lava, snow);
						continue;
					}
					if (!P.struck.has(it)) { P.struck.add(it); this.pgMeteorImpact(it.x, it.z, R, lava, snow); }
					const p = puddles[pi++];
					if (p && it.puddle) this.pgPuddle(p, it, lava, snow, it.alive && sim.t < it.puddle.until, dt, t);
				}
				for (; mi < meteors.length; mi++) meteors[mi].g.visible = false;
				for (; pi < puddles.length; pi++) this.pgPuddle(puddles[pi], null, lava, snow, false, dt, t);
			},
			idle: (dt, t) => { for (const m of meteors) m.g.visible = false; for (const p of puddles) this.pgPuddle(p, null, lava, snow, false, dt, t); },
		};
		return S;
	},
	// Meteoro cayendo (it.y lo da el simulador): llega inclinado, gira y deja una estela de bolas de luz (o de nieve).
	pgMeteor(m, it, R, dt, t, lava, snow) {
		const M = PGFX.Meteor, y = it.y === undefined ? 0 : it.y, sx = M.slant * Math.sign(it.x || 1), sz = M.slant * 0.5;
		m.g.visible = y > 0.2;
		if (!m.g.visible) return;
		m.g.position.set(it.x + y * sx, y, it.z + y * sz);
		const s = R * 0.42; m.rock.scale.setScalar(s); m.rock.rotation.x += dt * 5; m.rock.rotation.y += dt * 3;
		m.trail.forEach((q, k) => { const d = (k + 1) * s * 1.1; q.position.set(sx * d, d, sz * d); q.scale.setScalar(s * (2.4 - k * 0.3)); q.material.opacity = (snow ? 0.55 : 0.85) * (1 - k / M.trail) * (0.8 + 0.2 * Math.random()); });
		if (lava && this.parts && Math.random() < dt * 20) this.parts.spawn({ x: m.g.position.x, y: y + s, z: m.g.position.z, vx: (Math.random() - 0.5) * 4, vy: 2, vz: (Math.random() - 0.5) * 4, life: 0.5, size: 0.5, color: '#ffb020', geo: 'flame', add: true, grav: -2 });
	},
	pgMeteorImpact(x, z, R, lava, snow) {
		const col = lava ? '#ff8a30' : snow ? '#ffffff' : '#c8d0ff';
		this.u9Ring(x, 0.3, z, col, 1, R * 2.6, 0.5, true, 0.9);
		this.u9Ring(x, 0.3, z, lava ? '#ffe27a' : '#e8f4ff', 1, R * 1.5, 0.3, true, 0.8);
		const T = this.fx2 && this.fx2.tela;
		if (T) for (let i = 0; i < (LOW_END ? 8 : 16); i++) { const a = Math.random() * TWO_PI, v = 6 + Math.random() * 10; T.pelusa.spawn(x, 1, z, Math.cos(a) * v, 3 + Math.random() * 5, Math.sin(a) * v, 1.4 + Math.random() * 1.2, 0.8 + Math.random() * 0.5, snow ? '#ffffff' : lava ? (Math.random() < 0.5 ? '#5a4844' : '#ff9a50') : '#b8b6c8', 6, 2.2, 1); }
		if (this.parts) for (let i = 0; i < (LOW_END ? 6 : 12); i++) { const a = Math.random() * TWO_PI, v = 6 + Math.random() * 12; this.parts.spawn({ x, y: 0.8, z, vx: Math.cos(a) * v, vy: 8 + Math.random() * 10, vz: Math.sin(a) * v, life: 0.6, size: 0.45, color: lava ? '#ffb020' : snow ? '#ffffff' : '#e0e8ff', geo: lava ? 'flame' : snow ? 'sphere' : 'star', add: !snow, grav: 30 }); }
		const cp = this.camera.position, d = hyp(cp.x - x, cp.z - z);
		if (!this.reduceMotion && d < 80) this.shake = Math.max(this.shake, 0.35 * (1 - d / 80));
	},
	pgPuddle(p, it, lava, snow, on, dt, t) {
		if (lava) { this.vfxLavaTick(p.L, it ? it.x : 0, it ? it.z : 0, it && it.puddle ? it.puddle.r : 0, on, dt, t); return; }
		p.k = clamp(p.k + (on ? 3 : -1.5) * dt, 0, 1);
		p.g.visible = p.k > 0.01;
		if (!p.g.visible) return;
		if (it && on) { p.g.position.set(it.x, 0, it.z); p.r = it.puddle.r; }
		const e = on ? backOut(p.k) : p.k, R = p.r || 5;
		if (snow) p.g.scale.set(R * e, R * 0.9 * p.k, R * e);
		else p.g.scale.set(R * e, R * e, R * e);
	},

	// ── Cañones del peligro ─────────────────────────────────────────────
	pgBuildCanones(name) {
		const P = this.pg, G = new THREE.Group(); G.name = 'PH_Peligro_' + name; P.G.add(G);
		const guns = [0, 1].map(() => this.pgGun(G, name)), bullets = [];
		const bGeo = vfxOnce('pgBalaGeo', () => new THREE.SphereGeometry(1, 14, 10));
		for (let i = 0; i < PGFX.Bullets; i++) {
			const g = new THREE.Group(); g.visible = false; G.add(g);
			let body;
			if (name === 'Lanzacohetes') {
				body = new THREE.Group();
				const tube = new THREE.Mesh(vfxOnce('pgCoheteGeo', () => { const c = new THREE.CylinderGeometry(0.45, 0.45, 2.6, 10); c.rotateX(Math.PI / 2); return c; }), lamb('#ffffff', { map: pgTex.rocket() })); body.add(tube);
				const nose = new THREE.Mesh(vfxOnce('pgPunta', () => { const c = new THREE.ConeGeometry(0.45, 1, 10); c.rotateX(Math.PI / 2); c.translate(0, 0, 1.8); return c; }), lamb(BRAND.RojoTrapo)); body.add(nose);
				for (let k = 0; k < 3; k++) { const f = new THREE.Mesh(vfxOnce('pgAletaC', () => { const b = new THREE.BoxGeometry(0.08, 0.7, 0.8); b.translate(0, 0.55, -1.0); return b; }), lamb(BRAND.RojoTrapo)); f.rotation.z = (k / 3) * TWO_PI; body.add(f); }
			} else body = new THREE.Mesh(bGeo, name === 'Confeti' ? new THREE.MeshPhongMaterial({ color: '#ffffff', map: tfxTex('lentejuela'), shininess: 120, specular: '#ffffff', emissive: '#553366' }) : lamb('#ffffff', { map: pgTex.ball() }));
			body.castShadow = true; g.add(body);
			const glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: name === 'Lanzacohetes' ? '#ffb040' : name === 'Confeti' ? '#ff9af0' : '#fff1dc', transparent: true, opacity: 0.6, depthWrite: false, blending: THREE.AdditiveBlending })); g.add(glow);
			bullets.push({ g, body, glow, trail: 0 });
		}
		const S = {
			tick: (h, dt, t, sim) => {
				const f = this.pgFade(h, sim), wk = this.pgWarnK(h, sim), col = this.pgColor(h), aviso = h.phase === 'aviso', gl = h.guns || [];
				gl.forEach((gn, i) => {
					const K = guns[i];
					if (!K) return;
					const want = aviso ? wk : f;
					K.vis = want > K.vis ? Math.min(want, K.vis + dt * 2.5) : Math.max(want, K.vis - dt * 2.5);
					K.g.visible = K.vis > 0.01;
					K.g.position.set(gn.x, 0, gn.z);
					const dz = gn.dir ? gn.dir.z : -Math.sign(gn.z || 1), dx = gn.dir ? gn.dir.x : 0;
					K.yaw.rotation.y = Math.atan2(dx, dz);
					K.body.scale.setScalar(Math.max(0.01, aviso ? backOut(K.vis) : K.vis) * PGFX.Gun);
					// Carril: de la boca a la otra banda (lo que recorre la bala), con el ancho de la bala.
					const lim = HW - (ARC.StadiumHazards.EdgeMargin || 6), z0 = gn.z + dz * (gn.r || 3), z1 = dz > 0 ? lim : -lim, len = Math.abs(z1 - z0);
					const charging = !aviso && sim.t >= (gn.fireAt || Infinity) - (h.charge || 0.6) && gn.shots < (h.P ? h.P.shots : 3);
					if (h.phase !== 'fin' && (aviso || charging)) P.strips.put(gn.x, (z0 + z1) / 2, len, 2 * (h.r || 2.4), dz > 0 ? Math.PI / 2 : -Math.PI / 2, aviso ? wk : clamp(1 - ((gn.fireAt || 0) - sim.t) / (h.charge || 0.6), 0, 1), col, t);
					K.charge = lerp(K.charge, charging ? 1 : 0, 1 - Math.exp(-10 * dt));
					const prev = P.shots.get(gn) || 0;
					if ((gn.shots || 0) > prev) { P.shots.set(gn, gn.shots); K.kick = 1; this.pgMuzzle(name, gn.x + dx * (gn.r || 3), gn.z + dz * (gn.r || 3), dx, dz); }
					this.pgGunTick(K, dt, t);
				});
				for (let i = gl.length; i < guns.length; i++) guns[i].g.visible = false;
				let bi = 0;
				for (const it of h.items) { if (!it.alive) continue; const B = bullets[bi++]; if (B) this.pgBullet(B, it, name, dt, t); }
				for (; bi < bullets.length; bi++) bullets[bi].g.visible = false;
			},
			idle: (dt) => { for (const K of guns) { K.vis = Math.max(0, K.vis - dt * 3); K.g.visible = K.vis > 0.01; if (K.g.visible) K.body.scale.setScalar(K.vis * PGFX.Gun); } for (const B of bullets) B.g.visible = false; },
		};
		return S;
	},
	// Cañón del peligro por piel: Fuelle (el de fuelle a rayas), Lanzacohetes (tubo en trípode) o Confeti (cono de fiesta).
	pgGun(G, name) {
		const g = new THREE.Group(); g.visible = false; G.add(g);
		const body = new THREE.Group(); g.add(body);
		const yaw = new THREE.Group(); body.add(yaw);
		const brass = lamb('#e8b84a', { emissive: '#ffb000', emissiveIntensity: 0.3 });
		let mouthY = 3, mouthZ = 2.5;
		const base = new THREE.Mesh(vfxOnce('pgBaseCanon', () => new THREE.CylinderGeometry(2.6, 3, 1, 16)), cloth(name === 'Confeti' ? '#3a1f66' : name === 'Lanzacohetes' ? '#5a6078' : '#b07a44', 'lona')); base.position.y = 0.5; base.castShadow = true; body.add(base);
		if (name === 'Lanzacohetes') {
			for (let k = 0; k < 3; k++) { const a = (k / 3) * TWO_PI, l = new THREE.Mesh(vfxOnce('pgPata', () => new THREE.CylinderGeometry(0.15, 0.15, 3.4, 5)), lamb('#c8ccd8')); l.position.set(Math.cos(a) * 0.9, 2.2, Math.sin(a) * 0.9); l.rotation.set(Math.sin(a) * 0.35, 0, -Math.cos(a) * 0.35); yaw.add(l); }
			const tube = new THREE.Mesh(vfxOnce('pgTubo', () => { const c = new THREE.CylinderGeometry(1.1, 1.1, 5, 14, 1, true); c.rotateX(Math.PI / 2); return c; }), lamb('#ffffff', { map: pgTex.rocket(), side: THREE.DoubleSide })); tube.position.set(0, 3.6, 0.4); tube.rotation.x = -0.25; tube.castShadow = true; yaw.add(tube);
			mouthY = 4.2; mouthZ = 2.9;
		} else if (name === 'Confeti') {
			const cone = new THREE.Mesh(vfxOnce('pgCono', () => { const c = new THREE.CylinderGeometry(1.8, 0.6, 4.4, 16, 1, true); c.rotateX(Math.PI / 2); return c; }), lamb('#ffffff', { map: pgTex.popper(), side: THREE.DoubleSide })); cone.position.set(0, 2.8, 0.6); cone.rotation.x = -0.35; cone.castShadow = true; yaw.add(cone);
			const rim = new THREE.Mesh(vfxOnce('pgAroConfeti', () => new THREE.TorusGeometry(1.8, 0.22, 5, 18)), new THREE.MeshPhongMaterial({ color: '#ffd24a', emissive: '#aa7a10', shininess: 100 })); rim.position.set(0, 3.55, 2.75); rim.rotation.x = -0.35; yaw.add(rim);
			mouthY = 3.6; mouthZ = 2.9;
		} else {
			const bel = new THREE.Mesh(vfxOnce('pgFuelle', () => { const b = U9.bellowsGeo(1.4, 4.2, LOW_END ? 4 : 6, LOW_END ? 10 : 14); b.rotateX(Math.PI / 2); return b; }), cloth('#ffffff', 'fieltro', { map: vfxTex.stripes('#2f8a8c', '#fff1dc'), side: THREE.DoubleSide })); bel.position.set(0, 2.6, 0.4); bel.rotation.x = -0.3; bel.castShadow = true; yaw.add(bel);
			const lip = new THREE.Mesh(vfxOnce('pgLabio', () => new THREE.TorusGeometry(1.35, 0.25, 4, 16)), brass); lip.position.set(0, 3.25, 2.5); lip.rotation.x = -0.3; yaw.add(lip);
			for (const sx of [-1, 1]) { const w = new THREE.Mesh(vfxOnce('pgRueda', () => new THREE.TorusGeometry(1.2, 0.24, 5, 14)), lamb('#7a5236')); w.position.set(sx * 2.2, 1.2, -0.3); w.rotation.y = Math.PI / 2; yaw.add(w); const d = new THREE.Mesh(vfxOnce('pgRuedaDisco', () => new THREE.CircleGeometry(1.15, 14)), lamb('#ffffff', { map: vfxTex.spokes(), alphaTest: 0.5, side: THREE.DoubleSide })); d.position.copy(w.position); d.rotation.y = Math.PI / 2; yaw.add(d); }
			mouthY = 3.25; mouthZ = 2.6;
		}
		const glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: name === 'Confeti' ? '#ff7ae4' : name === 'Lanzacohetes' ? '#9fe0ff' : '#ffb040', transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending })); glow.position.set(0, mouthY, mouthZ); glow.scale.setScalar(4); yaw.add(glow);
		const ring = new THREE.Mesh(vfxGeo.ring(), U9.glow(PGFX.Color.Canones, 0.4)); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.14; ring.scale.setScalar(3.6); body.add(ring);
		return { g, body, yaw, glow, ring, vis: 0, kick: 0, charge: 0 };
	},
	pgGunTick(K, dt, t) {
		K.kick = Math.max(0, K.kick - dt * 3);
		K.yaw.position.z = -Math.sin(K.kick * Math.PI) * 0.8; K.yaw.scale.set(1 + K.kick * 0.1, 1 - K.kick * 0.12, 1 + K.kick * 0.1);
		K.glow.material.opacity = Math.min(1, K.charge * (0.6 + 0.4 * Math.abs(Math.sin(t * 18))) + K.kick);
		K.ring.material.opacity = 0.25 + 0.35 * K.charge;
	},
	pgMuzzle(name, x, z, dx, dz) {
		const T = this.fx2 && this.fx2.tela;
		if (name === 'Confeti') { if (this.telaConfeti) this.telaConfeti(x, 5.5, z, Math.random() < 0.5 ? 'A' : 'B', 0.35); this.u9Ring(x, 3.6, z, '#ff7ae4', 1, 6, 0.35, false, 0.8); return; }
		if (T) for (let i = 0; i < (LOW_END ? 6 : 12); i++) T.pelusa.spawn(x, 3.4, z, dx * (6 + Math.random() * 8) + (Math.random() - 0.5) * 4, 2 + Math.random() * 3, dz * (6 + Math.random() * 8) + (Math.random() - 0.5) * 4, 1.4 + Math.random(), 0.8, name === 'Lanzacohetes' ? '#d8dce8' : '#fff6ea', 2, 2.5, 1.2);
		if (this.sparks) this.sparks(x, 3.4, z, name === 'Lanzacohetes' ? '#9fe0ff' : '#ffd24a', 8, 12);
		this.u9Ring(x, 3.4, z, '#ffffff', 1, 5, 0.3, false, 0.7);
	},
	pgBullet(B, it, name, dt, t) {
		B.g.visible = true;
		const r = it.r || 2.4, y = name === 'Lanzacohetes' ? 2.2 : r * 0.9;
		B.g.position.set(it.x, y + Math.sin(t * 8 + it.x) * 0.15, it.z);
		if (name === 'Lanzacohetes') { B.body.rotation.y = Math.atan2(it.vx || 0, it.vz || 1); B.body.rotation.z += dt * 8; B.body.scale.setScalar(r / 1.6); }
		else { B.body.scale.setScalar(r); B.body.rotation.x += dt * Math.sign(it.vz || 1) * 9; }
		B.glow.scale.setScalar(r * 2.6); B.glow.position.z = -Math.sign(it.vz || 1) * r * (name === 'Lanzacohetes' ? 1.3 : 0.3); B.glow.material.opacity = 0.45 + 0.25 * Math.random();
		const T = this.fx2 && this.fx2.tela;
		B.trail += dt * (LOW_END ? 8 : 16);
		while (T && B.trail >= 1) {
			B.trail -= 1;
			const bz = it.z - Math.sign(it.vz || 1) * r * 1.2;
			if (name === 'Confeti') T.retal.spawn(it.x + (Math.random() - 0.5) * r, y, bz, (Math.random() - 0.5) * 6, 2 + Math.random() * 4, (Math.random() - 0.5) * 6, 0.7 + Math.random() * 0.4, 1.2, tfxPick(TFX.disco), 16, 1.5);
			else T.pelusa.spawn(it.x + (Math.random() - 0.5) * 0.6, y, bz, (Math.random() - 0.5) * 2, 0.5 + Math.random(), -(it.vz || 0) * 0.05, 0.8 + Math.random() * 0.6, 0.5, name === 'Lanzacohetes' ? '#ffcf8a' : '#f0eadc', -1, 2, 1.3);
		}
	},

	// ── Láser de la pista ───────────────────────────────────────────────
	pgBuildLaser(name) {
		const P = this.pg, L = PGFX.Laser, G = new THREE.Group(); G.name = 'PH_Peligro_' + name; G.visible = false; P.G.add(G);
		const beamGeo = vfxOnce('pgHaz', () => { const c = new THREE.CylinderGeometry(1, 1, 1, 10, 1, true); c.rotateZ(Math.PI / 2); return c; });
		const core = new THREE.Mesh(beamGeo, new THREE.MeshBasicMaterial({ color: '#fff0f6', transparent: true, opacity: 0.95, depthWrite: false, blending: THREE.AdditiveBlending })); G.add(core);
		const glow = new THREE.Mesh(beamGeo, new THREE.MeshBasicMaterial({ color: L.colorA, transparent: true, opacity: 0.45, depthWrite: false, blending: THREE.AdditiveBlending })); G.add(glow);
		const floor = new THREE.Mesh(vfxGeo.quad(), new THREE.MeshBasicMaterial({ map: vfxTex.soft(), color: L.colorA, transparent: true, opacity: 0.6, depthWrite: false, blending: THREE.AdditiveBlending })); floor.rotation.x = -Math.PI / 2; floor.position.y = 0.12; G.add(floor);
		// Emisor: prisma de lentejuelas que gira sobre un cojín en el centro (bajo: no tapa el balón).
		const em = new THREE.Group(); G.add(em);
		const cush = new THREE.Mesh(vfxOnce('pgCojin', () => new THREE.CylinderGeometry(1.6, 1.9, 0.7, 16)), lamb('#3a1f66', { map: fabricTex('fieltro') })); cush.position.y = 0.35; em.add(cush);
		const prism = new THREE.Mesh(vfxOnce('pgPrisma', () => new THREE.OctahedronGeometry(1.1, 0)), new THREE.MeshPhongMaterial({ color: '#ffffff', map: tfxTex('lentejuela'), shininess: 140, specular: '#ffffff', emissive: '#aa3a88', flatShading: true })); prism.position.y = 1.7; em.add(prism);
		const tips = [-1, 1].map(() => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: vfxTex.soft(), color: L.colorB, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending })); G.add(s); return s; });
		let vis = 0;
		const S = {
			tick: (h, dt, t, sim) => {
				const f = this.pgFade(h, sim), wk = this.pgWarnK(h, sim), aviso = h.phase === 'aviso', R = h.r || HW - 6;
				const ang = h.angle !== undefined ? h.angle : Math.atan2(h.dir ? h.dir.z : 0, h.dir ? h.dir.x : 1);
				vis = lerp(vis, aviso ? 0 : f, 1 - Math.exp(-8 * dt));
				G.visible = true; G.position.set(h.x || 0, 0, h.z || 0);
				// Aviso: el haz se dibuja en el suelo como dos franjas pespunteadas que se llenan desde el centro.
				if (aviso) for (const s of [1, -1]) { const a = ang + (s < 0 ? Math.PI : 0); P.strips.put((h.x || 0) + Math.cos(a) * R / 2, (h.z || 0) + Math.sin(a) * R / 2, R, Math.max(2, h.width || 1.5) * 1.6, a, wk, PGFX.Color.Laser, t); }
				const show = vis > 0.02, w = (h.width || 1.5) / 1.5, hh = Math.min(L.y, (h.height || 1.4) * 0.6);
				for (const m of [core, glow, floor]) { m.visible = show; m.rotation.y = -ang; }
				floor.rotation.set(-Math.PI / 2, 0, -ang);
				for (const s of tips) s.visible = show;
				em.rotation.y += dt * 2; prism.rotation.y -= dt * 5; prism.position.y = 1.7 + Math.sin(t * 3) * 0.2; em.scale.setScalar(Math.max(0.01, aviso ? wk : f));
				if (!show) return;
				const flick = 0.85 + 0.15 * Math.sin(t * 40), hue = (t * 0.15) % 1;
				core.position.y = glow.position.y = hh; core.scale.set(2 * R, L.core * w * vis, L.core * w * vis); glow.scale.set(2 * R, L.glow * w * vis * flick, L.glow * w * vis * flick);
				glow.material.color.setHSL(0.93 + 0.07 * Math.sin(hue * TWO_PI), 1, 0.6);
				floor.scale.set(2 * R, L.ground * w, 1); floor.material.opacity = 0.8 * vis * flick;
				tips.forEach((s, i) => { const a = ang + (i ? Math.PI : 0); s.position.set(Math.cos(a) * R, hh, Math.sin(a) * R); s.scale.setScalar(3 + Math.random() * 1.5); s.material.opacity = vis; });
				if (this.parts && Math.random() < dt * 24 * vis) { const s = (Math.random() * 2 - 1) * R; this.parts.spawn({ x: (h.x || 0) + Math.cos(ang) * s, y: hh, z: (h.z || 0) + Math.sin(ang) * s, vy: 1 + Math.random() * 2, life: 0.5, size: 0.25, color: Math.random() < 0.5 ? L.colorB : '#ffffff', geo: 'star', add: true, grav: 2 }); }
			},
			idle: (dt) => { vis = Math.max(0, vis - dt * 4); G.visible = vis > 0.01; if (G.visible) { core.scale.y = core.scale.z = L.core * vis; glow.scale.y = glow.scale.z = L.glow * vis; } },
		};
		return S;
	},
});
