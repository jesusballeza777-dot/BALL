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
	chevrons: () => canvasTex(128, 128, (g, w, h) => {
		const gr = g.createRadialGradient(w / 2, h / 2, 4, w / 2, h / 2, w / 2); gr.addColorStop(0, 'rgba(80,230,255,.95)'); gr.addColorStop(1, 'rgba(20,90,255,.15)');
		g.fillStyle = gr; g.beginPath(); g.arc(w / 2, h / 2, w / 2 - 2, 0, TWO_PI); g.fill();
		g.strokeStyle = '#ffffff'; g.lineWidth = 9; g.lineJoin = 'round';
		for (const y of [34, 62, 90]) { g.beginPath(); g.moveTo(34, y + 14); g.lineTo(64, y - 10); g.lineTo(94, y + 14); g.stroke(); }
	}),
	lava: () => canvasTex(256, 256, (g, w, h) => {
		const gr = g.createRadialGradient(w / 2, h / 2, 10, w / 2, h / 2, w / 2); gr.addColorStop(0, '#fff2a0'); gr.addColorStop(0.35, '#ffb020'); gr.addColorStop(0.75, '#ff4a10'); gr.addColorStop(1, 'rgba(120,10,0,0)');
		g.fillStyle = gr; g.fillRect(0, 0, w, h);
		for (let i = 0; i < 40; i++) { g.fillStyle = `rgba(90,10,0,${0.15 + Math.random() * 0.3})`; g.beginPath(); g.arc(w / 2 + (Math.random() - 0.5) * w * 0.7, h / 2 + (Math.random() - 0.5) * h * 0.7, 4 + Math.random() * 16, 0, TWO_PI); g.fill(); }
	}),
	belt: () => { const t = canvasTex(64, 256, (g, w, h) => { g.fillStyle = '#2b2f3a'; g.fillRect(0, 0, w, h); g.fillStyle = '#ffc23c'; for (let y = 0; y < h; y += 64) { g.beginPath(); g.moveTo(8, y + 44); g.lineTo(32, y + 14); g.lineTo(56, y + 44); g.lineTo(46, y + 44); g.lineTo(32, y + 28); g.lineTo(18, y + 44); g.fill(); } }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; },
	hex: () => canvasTex(128, 128, (g, w, h) => { g.fillStyle = 'rgba(120,220,255,.18)'; g.fillRect(0, 0, w, h); g.strokeStyle = 'rgba(190,245,255,.9)'; g.lineWidth = 3; const r = 16; for (let y = 0; y < h + r; y += r * 1.5) for (let x = 0; x < w + r; x += r * 1.732) { const ox = (Math.round(y / (r * 1.5)) % 2) * r * 0.866; g.beginPath(); for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3 + Math.PI / 6; g.lineTo(x + ox + Math.cos(a) * r, y + Math.sin(a) * r); } g.closePath(); g.stroke(); } }),
	dots: (base) => canvasTex(256, 128, (g, w, h) => { g.fillStyle = base; g.fillRect(0, 0, w, h); g.fillStyle = '#fff6e0'; for (let i = 0; i < 14; i++) { g.beginPath(); g.arc(Math.random() * w, Math.random() * h * 0.8, 8 + Math.random() * 10, 0, TWO_PI); g.fill(); } }),
};

Object.assign(View.prototype, {
	// ── Construcción ──────────────────────────────────────────────────
	buildU09(sim) {
		const sc = this.scene, G = new THREE.Group(); sc.add(G);
		const u = this.u9 = { G, cannons: [], evCannons: [], bumpers: [], pads: [], lava: [], belts: [], tramps: [], walls: [], xballs: [], clouds: [], warns: [], bolts: [], stun: new Map(), shields: new Map(), ghost: new Set(), rings: [], art: null, beltTex: null, t: 0 };
		// Cristal sobre las paredes (el balón rebota en él): paneles muy sutiles con marco luminoso.
		const glassH = BF.cageHeight - F.WallHeight, gm = new THREE.MeshBasicMaterial({ color: '#bfe9ff', transparent: true, opacity: 0.05, side: THREE.DoubleSide, depthWrite: false });
		const frame = new THREE.LineBasicMaterial({ color: '#9fe3ff', transparent: true, opacity: 0.35 });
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
		G.add(new THREE.LineSegments(fg, frame));
		// Cañones de las esquinas.
		for (const c of sim.features.cannons) u.cannons.push(this.u9Cannon(c, false));
		for (let i = 0; i < 4; i++) { const k = this.u9Cannon({ x: 0, z: 0, r: AEV.Canones.radius }, true); k.g.visible = false; u.evCannons.push(k); }
		// Setas de pinball.
		const capTex = U9.dots('#e8344a');
		for (const s of sim.features.bumpers) {
			const g = new THREE.Group(); g.position.set(s.x, 0, s.z);
			const stem = new THREE.Mesh(new THREE.CylinderGeometry(s.r * 0.55, s.r * 0.7, 3.6, 18), lamb('#fff3dc')); stem.position.y = 1.8; stem.castShadow = true; g.add(stem);
			const cap = new THREE.Mesh(new THREE.SphereGeometry(s.r * 1.25, 24, 14, 0, TWO_PI, 0, Math.PI / 2), new THREE.MeshToonMaterial({ map: capTex, gradientMap: TOON_GRAD, emissive: '#ff2040', emissiveIntensity: 0 })); cap.position.y = 3.4; cap.castShadow = true; g.add(cap);
			const ring = new THREE.Mesh(new THREE.RingGeometry(s.r + 0.4, s.r + 1.1, 32), U9.glow('#ff5070', 0.5)); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.12; g.add(ring);
			G.add(g); u.bumpers.push({ s, g, cap, ring, hit: -9 });
		}
		// Placas de turbo repartidas por el campo.
		const chev = U9.chevrons();
		for (const pd of sim.pads.filter((q) => q.global)) {
			const m = new THREE.Mesh(new THREE.CircleGeometry(pd.r * 1.15, 32), new THREE.MeshBasicMaterial({ map: chev, transparent: true, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.rotation.z = Math.atan2(-pd.x, 0.0001) > 0 ? 0 : Math.PI; m.position.set(pd.x, 0.1, pd.z); G.add(m);
			const halo = new THREE.Mesh(new THREE.CylinderGeometry(pd.r * 1.15, pd.r * 1.15, 2.4, 24, 1, true), U9.glow('#3fd8ff', 0.16)); halo.position.set(pd.x, 1.2, pd.z); G.add(halo);
			u.pads.push({ m, halo, pd });
		}
		// Artefacto: cristal flotante con su icono y una columna de luz.
		{
			const g = new THREE.Group(); g.visible = false;
			const gem = new THREE.Mesh(new THREE.IcosahedronGeometry(1.6, 0), new THREE.MeshPhongMaterial({ color: '#b07cff', emissive: '#7a3cff', emissiveIntensity: 0.6, shininess: 90, flatShading: true })); gem.position.y = 4.2; g.add(gem);
			const halo = new THREE.Mesh(new THREE.SphereGeometry(2.6, 18, 12), U9.glow('#b07cff', 0.22)); halo.position.y = 4.2; g.add(halo);
			const beam = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 2.2, 60, 16, 1, true), U9.glow('#d0b0ff', 0.13)); beam.position.y = 30; g.add(beam);
			const ring = new THREE.Mesh(new THREE.RingGeometry(ART.Radius, ART.Radius + 0.8, 32), U9.glow('#e6d4ff', 0.6)); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.15; g.add(ring);
			const icon = new THREE.Sprite(new THREE.SpriteMaterial({ map: U9.text('⛈'), depthWrite: false })); icon.scale.set(4.2, 4.2, 1); icon.position.y = 8.4; g.add(icon);
			G.add(g); u.art = { g, gem, halo, beam, ring, icon, name: null };
		}
		// Charcos de lava (pool).
		const lavaTex = U9.lava();
		for (let i = 0; i < 8; i++) {
			const m = new THREE.Mesh(new THREE.CircleGeometry(1, 40), new THREE.MeshBasicMaterial({ map: lavaTex, transparent: true, depthWrite: false })); m.rotation.x = -Math.PI / 2; m.position.y = 0.09; m.visible = false; G.add(m);
			const glow = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, 3, 24, 1, true), U9.glow('#ff6a20', 0.18)); glow.visible = false; G.add(glow);
			u.lava.push({ m, glow });
		}
		// Cintas transportadoras (pool).
		u.beltTex = U9.belt();
		for (let i = 0; i < 4; i++) { const m = new THREE.Mesh(new THREE.PlaneGeometry(16, 2 * HW), new THREE.MeshBasicMaterial({ map: u.beltTex.clone(), transparent: true, opacity: 0.85, depthWrite: false })); m.material.map.needsUpdate = true; m.material.map.repeat.set(1, (2 * HW) / 16); m.rotation.x = -Math.PI / 2; m.position.y = 0.08; m.visible = false; G.add(m); u.belts.push(m); }
		// Trampolines, muros de cristal y balones extra (pools).
		for (let i = 0; i < 6; i++) {
			const g = new THREE.Group(); g.visible = false;
			const base = new THREE.Mesh(new THREE.CylinderGeometry(AB.Trampolin.radius, AB.Trampolin.radius * 1.05, 0.7, 24), lamb('#2a2f6a')); base.position.y = 0.35; g.add(base);
			const pad = new THREE.Mesh(new THREE.CylinderGeometry(AB.Trampolin.radius * 0.85, AB.Trampolin.radius * 0.85, 0.2, 24), lamb('#ff4fa3', { emissive: '#ff4fa3', emissiveIntensity: 0.35 })); pad.position.y = 0.8; g.add(pad);
			G.add(g); u.tramps.push({ g, pad });
		}
		const hexTex = U9.hex();
		for (let i = 0; i < 2; i++) { const m = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial({ map: hexTex, transparent: true, opacity: 0.8, depthWrite: false, side: THREE.DoubleSide })); m.visible = false; G.add(m); u.walls.push(m); }
		for (let i = 0; i < 2; i++) {
			const m = new THREE.Mesh(new THREE.SphereGeometry(1, 24, 16), this.ballMesh.material.clone()); m.material.emissive = new THREE.Color('#3fd8ff'); m.material.emissiveIntensity = 0.35; m.castShadow = true; m.visible = false; G.add(m);
			const halo = new THREE.Mesh(new THREE.SphereGeometry(1.35, 16, 10), U9.glow('#3fd8ff', 0.25)); m.add(halo);
			u.xballs.push(m);
		}
		// Nubes de tormenta, avisos de rayo y rayos (pools).
		for (let i = 0; i < 3; i++) {
			const g = new THREE.Group(); g.visible = false;
			const cm = lamb('#3a3550', { emissive: '#1a1030', transparent: true, opacity: 0.92 });
			for (let k = 0; k < 7; k++) { const s = new THREE.Mesh(new THREE.SphereGeometry(3 + Math.random() * 2.5, 12, 8), cm); s.position.set((Math.random() - 0.5) * 12, (Math.random() - 0.5) * 2, (Math.random() - 0.5) * 8); g.add(s); }
			G.add(g); u.clouds.push(g);
		}
		for (let i = 0; i < 8; i++) { const m = new THREE.Mesh(new THREE.RingGeometry(0.82, 1, 36), U9.glow('#ffe14a', 0.7)); m.rotation.x = -Math.PI / 2; m.position.y = 0.14; m.visible = false; G.add(m); u.warns.push({ m, until: 0, r: 1 }); }
		for (let i = 0; i < 6; i++) {
			const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(14 * 3), 3));
			const l = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: '#fff6c0', transparent: true, opacity: 1, blending: THREE.AdditiveBlending, depthWrite: false })); l.frustumCulled = false; l.visible = false; G.add(l);
			const flash = new THREE.Mesh(new THREE.SphereGeometry(3, 12, 8), U9.glow('#fff2a0', 0.5)); flash.visible = false; G.add(flash);
			u.bolts.push({ l, flash, life: 0 });
		}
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
	u9Cannon(c, ev) {
		const g = new THREE.Group(); g.position.set(c.x, 0, c.z);
		const base = new THREE.Mesh(new THREE.CylinderGeometry(c.r * 0.95, c.r * 1.1, 1.2, 24), lamb('#2c2f3e')); base.position.y = 0.6; base.castShadow = true; g.add(base);
		const ring = new THREE.Mesh(new THREE.TorusGeometry(c.r * 0.92, 0.25, 8, 28), lamb('#ffc23c', { emissive: '#ffb000', emissiveIntensity: 0.5 })); ring.rotation.x = Math.PI / 2; ring.position.y = 1.25; g.add(ring);
		const pivot = new THREE.Group(); pivot.position.y = 1.6; g.add(pivot);
		const barrel = new THREE.Mesh(new THREE.CylinderGeometry(c.r * 0.55, c.r * 0.72, c.r * 2.2, 20, 1, true), lamb(ev ? '#8a3cff' : '#3a3f58', { side: THREE.DoubleSide })); barrel.position.y = c.r * 1.1; barrel.castShadow = true; pivot.add(barrel);
		const lip = new THREE.Mesh(new THREE.TorusGeometry(c.r * 0.58, 0.28, 8, 24), lamb('#ffc23c')); lip.rotation.x = Math.PI / 2; lip.position.y = c.r * 2.2; pivot.add(lip);
		// Inclinado hacia el campo contrario.
		const dir = -Math.sign(c.x || 1);
		pivot.rotation.z = -dir * 0.55;
		const glow = new THREE.Mesh(new THREE.RingGeometry(c.r, c.r + 0.9, 32), U9.glow('#ffc23c', 0.5)); glow.rotation.x = -Math.PI / 2; glow.position.y = 0.12; g.add(glow);
		this.u9.G.add(g);
		return { g, pivot, barrel, glow, c, kick: 0 };
	},

	// ── Cada fotograma ─────────────────────────────────────────────────
	updateU09(dt) {
		const u = this.u9, sim = this.sim;
		if (!u) return;
		u.t += dt;
		const t = u.t;
		// Cañones: retroceso al disparar y pulso del anillo cuando están listos.
		for (const k of u.cannons) { k.kick = Math.max(0, k.kick - dt * 3); k.pivot.position.y = 1.6 - k.kick * 0.8; k.glow.material.opacity = sim.t >= k.c.cd ? 0.35 + 0.25 * Math.sin(t * 5) : 0.1; }
		u.evCannons.forEach((k, i) => {
			const c = sim.evCannons[i];
			k.g.visible = !!c;
			if (!c) return;
			k.c = c; k.g.position.set(c.x, 0, c.z); k.pivot.rotation.z = Math.sign(c.x || 1) * 0.55;
			k.kick = Math.max(0, k.kick - dt * 3); k.pivot.position.y = 1.6 - k.kick * 0.8; k.glow.material.opacity = sim.t >= c.cd ? 0.4 + 0.25 * Math.sin(t * 6) : 0.1;
		});
		const cp = this.camera.position;
		for (const b of u.bumpers) {
			const k = clamp(1 - (t - b.hit) / 0.35, 0, 1); b.cap.material.emissiveIntensity = k * 0.9; b.cap.scale.setScalar(1 + k * 0.18); b.ring.material.opacity = 0.3 + k * 0.6 + 0.1 * Math.sin(t * 4);
			// Si la seta queda entre la cámara y la acción, se vuelve translúcida para no tapar.
			const near = hyp(cp.x - b.s.x, cp.z - b.s.z) < 22;
			if (near !== !!b.faded) { b.faded = near; b.g.traverse((o) => { if (o.material && o !== b.ring) { o.material.transparent = near; o.material.opacity = near ? 0.25 : 1; o.material.needsUpdate = true; } }); }
		}
		for (const p of u.pads) { p.halo.material.opacity = 0.1 + 0.08 * Math.sin(t * 6 + p.pd.x); p.m.position.y = 0.1 + 0.02 * Math.sin(t * 8); }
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
		u.lava.forEach((L, i) => {
			const p = sim.lava[i];
			L.m.visible = L.glow.visible = !!p;
			if (!p) return;
			L.m.position.set(p.x, 0.09, p.z); L.m.scale.set(p.r, p.r, 1); L.m.rotation.z += dt * 0.15;
			L.glow.position.set(p.x, 1.5, p.z); L.glow.scale.set(p.r, 1, p.r); L.glow.material.opacity = 0.14 + 0.08 * Math.sin(t * 5 + i);
			if (this.parts && Math.random() < dt * 6) { const a = Math.random() * TWO_PI, r = Math.random() * p.r * 0.8; this.parts.spawn({ x: p.x + Math.cos(a) * r, y: 0.4, z: p.z + Math.sin(a) * r, vy: 3 + Math.random() * 5, life: 0.8, size: 0.5 + Math.random() * 0.5, color: Math.random() < 0.5 ? '#ffb020' : '#ff5010', geo: 'sphere', add: true, grav: 6 }); }
		});
		// Cintas.
		u.belts.forEach((m, i) => { const b = sim.belts[i]; m.visible = !!b; if (b) { m.position.set(b.x, 0.08, 0); m.material.map.offset.y -= b.dir * b.speed * dt / 16; } });
		// Hielo.
		const ice = sim.evt && sim.evt.name === 'Hielo';
		this.iceSheet.material.opacity = lerp(this.iceSheet.material.opacity, ice ? 0.32 + 0.05 * Math.sin(t * 3) : 0, 1 - Math.exp(-4 * dt));
		this.iceSheet.visible = this.iceSheet.material.opacity > 0.01;
		// Trampolines y muros.
		u.tramps.forEach((T, i) => { const tr = sim.tramps[i]; T.g.visible = !!tr; if (tr) { T.g.position.set(tr.x, 0, tr.z); T.pad.position.y = 0.8 + Math.max(0, Math.sin(t * 9)) * 0.15; } });
		u.walls.forEach((m, i) => { const w = sim.walls[i]; m.visible = !!w; if (w) { m.position.set(w.x, w.h / 2, w.z); m.scale.set(1.2, w.h, w.hw * 2); m.material.opacity = 0.55 + 0.2 * Math.sin(t * 6) * (w.until - sim.t < 1 ? 1 : 0.3); } });
		// Balones extra.
		u.xballs.forEach((m, i) => { const o = sim.xballs[i]; m.visible = !!o; if (o) { m.position.set(o.x, o.y, o.z); m.scale.setScalar(o.r); const sp = hyp(o.vx, o.vz); if (sp > 0.05) m.rotateOnWorldAxis(new THREE.Vector3(o.vz, 0, -o.vx).normalize(), (sp * dt) / o.r); } });
		// Nubes de tormenta sobre el balón.
		const c0 = sim.ball.holder || sim.ball;
		u.clouds.forEach((g, i) => { const s = sim.storms[i]; g.visible = !!s; if (s) { g.position.x = lerp(g.position.x, c0.x, 1 - Math.exp(-3 * dt)); g.position.z = lerp(g.position.z, c0.z, 1 - Math.exp(-3 * dt)); g.position.y = 26 + Math.sin(t * 1.3 + i) * 1.2; g.rotation.y += dt * 0.2; } });
		if (sim.quake && !this.reduceMotion) this.shake = Math.max(this.shake, 0.08);
		// Avisos, rayos y ondas.
		for (const w of u.warns) { if (!w.m.visible) continue; const left = w.until - sim.t; if (left <= 0) { w.m.visible = false; continue; } const k = 1 - left / w.dur; w.m.scale.setScalar(w.r * (1.15 - 0.15 * k)); w.m.material.opacity = 0.4 + 0.5 * Math.abs(Math.sin(t * (8 + k * 14))); }
		for (const b of u.bolts) { if (b.life <= 0) continue; b.life -= dt; b.l.material.opacity = clamp(b.life / 0.25, 0, 1); b.flash.material.opacity = clamp(b.life / 0.25, 0, 1) * 0.5; if (b.life <= 0) { b.l.visible = false; b.flash.visible = false; } }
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
		const heat = b.holder && b.heldAt !== undefined && sim.playing ? clamp((sim.t - b.heldAt - (BF.carryMax - BF.carryWarn)) / BF.carryWarn, 0, 1) : 0;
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
	u9Bolt(x, z, team) {
		const b = this.u9.bolts.find((q) => q.life <= 0) || this.u9.bolts[0];
		const pos = b.l.geometry.attributes.position, top = 44;
		for (let i = 0; i < 14; i++) { const k = i / 13, j = i === 0 || i === 13 ? 0 : 1; pos.setXYZ(i, x + (Math.random() - 0.5) * 5 * j, lerp(top, 0.2, k), z + (Math.random() - 0.5) * 5 * j); }
		pos.needsUpdate = true;
		b.l.material.color.set(team ? (C.Teams[team].light || '#fff6c0') : '#fff6c0');
		b.l.visible = true; b.flash.visible = true; b.flash.position.set(x, 1.5, z); b.life = 0.28;
		this.u9Ring(x, 0.2, z, '#fff2a0', 1, 7, 0.4);
		if (this.parts) for (let i = 0; i < 8; i++) this.parts.spawn({ x, y: 0.6, z, vx: (Math.random() - 0.5) * 18, vy: 6 + Math.random() * 8, vz: (Math.random() - 0.5) * 18, life: 0.5, size: 0.3, color: '#fff6c0', geo: 'star', add: true, grav: 30 });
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
			case 'lightning': this.u9Bolt(d.x, d.z, d.team); break;
			case 'strikeWarn': { const w = u.warns.find((q) => !q.m.visible) || u.warns[0]; w.m.visible = true; w.m.position.set(d.x, 0.14, d.z); w.r = d.r; w.dur = d.warn; w.until = sim.t + d.warn; break; }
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
		const tiers = 5, gap = 2.8;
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
