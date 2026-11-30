// ═══════════════════════════════════════════════════════════════════════════
// [U-12] Obstáculos vivos en pantalla: las setas y los postes siguen su deriva, se «deshilachan» (se hunden girando)
// y se «cosen» de nuevo en el sitio nuevo; antes, una marca de puntadas avisa de dónde van a salir. Las placas de
// turbo se funden y reaparecen. Los carretes de hilo ruedan de banda a banda.
// Todo se construye una vez por partido; cada fotograma solo se mueven y escalan las mallas.
// ═══════════════════════════════════════════════════════════════════════════
const U12FX = {
	stitchRing: () => canvasTex(256, 256, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		g.strokeStyle = '#fff3dc'; g.lineWidth = 14; g.setLineDash([22, 16]); g.lineCap = 'round';
		g.beginPath(); g.arc(w / 2, h / 2, w / 2 - 14, 0, TWO_PI); g.stroke();
		g.setLineDash([]); g.lineWidth = 12; g.strokeStyle = '#ffd36a';
		g.beginPath(); g.moveTo(w * 0.38, h * 0.38); g.lineTo(w * 0.62, h * 0.62); g.moveTo(w * 0.62, h * 0.38); g.lineTo(w * 0.38, h * 0.62); g.stroke();
	}),
	thread: (base, line) => canvasTex(256, 64, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		g.strokeStyle = line; g.lineWidth = 2; g.globalAlpha = 0.55;
		for (let y = 2; y < h; y += 5) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y + 3); g.stroke(); }
	}),
};

Object.assign(View.prototype, {
	buildU12(sim) {
		if (!sim.live) return;
		const sc = this.scene, G = new THREE.Group(); sc.add(G);
		const u = this.u12 = { G, marks: [], spools: [], t: 0 };
		// Marcas de puntadas: una por obstáculo (parejas incluidas), escondidas hasta que avisan.
		const ringTex = U12FX.stitchRing();
		const mkMark = () => {
			const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: ringTex, transparent: true, depthWrite: false }));
			m.rotation.x = -Math.PI / 2; m.position.y = 0.16; m.visible = false; G.add(m); return m;
		};
		for (let i = 0; i < 16; i++) u.marks.push(mkMark());
		// Carretes de hilo: dos discos de madera y el hilo enrollado (eje a lo largo de x: ruedan en z).
		const threads = [['#E0A93A', '#8a5a18'], ['#8C6BC8', '#3d2a66'], ['#E07A5F', '#6e2a18'], ['#5FB39A', '#1f5246']];
		const wood = lamb('#C99A5E');
		(sim.features.spools || []).forEach((s, i) => {
			const [base, line] = threads[Math.floor(i / 2) % threads.length];
			const g = new THREE.Group(), roll = new THREE.Group(); g.add(roll);
			const len = s.r * 1.5;
			for (const sx of [-1, 1]) {
				const disc = new THREE.Mesh(new THREE.CylinderGeometry(s.r, s.r, 0.5, 26), wood); disc.rotation.z = Math.PI / 2; disc.position.x = (sx * len) / 2; disc.castShadow = true; roll.add(disc);
				const hole = new THREE.Mesh(new THREE.CircleGeometry(s.r * 0.18, 12), lamb('#5a3a1c')); hole.position.x = sx * (len / 2 + 0.26); hole.rotation.y = sx * Math.PI / 2; roll.add(hole);
			}
			const tx = U12FX.thread(base, line); tx.wrapS = tx.wrapT = THREE.RepeatWrapping; tx.repeat.set(3, 1);
			const core = new THREE.Mesh(new THREE.CylinderGeometry(s.r * 0.82, s.r * 0.82, len - 0.4, 26, 1, true), new THREE.MeshToonMaterial({ map: tx, gradientMap: TOON_GRAD })); core.rotation.z = Math.PI / 2; core.castShadow = true; roll.add(core);
			// Hilo suelto que cuelga: así se ve que gira.
			const tail = new THREE.Mesh(new THREE.BoxGeometry(0.12, s.r * 0.9, 0.12), lamb(base)); tail.position.set(len * 0.2, -s.r * 0.4, s.r * 0.82); roll.add(tail);
			g.position.set(s.x, s.r, s.z); G.add(g);
			u.spools.push({ s, g, roll, hit: -9 });
		});
	},
	updateU12(dt, sim) {
		const u = this.u12;
		if (!u || !sim.live) return;
		u.t += dt;
		const t = u.t;
		let mi = 0;
		const mark = (x, z, r, el) => {
			const m = u.marks[mi++]; if (!m) return;
			const k = 1 + 0.12 * Math.sin(t * 10);
			m.visible = true; m.position.x = x; m.position.z = z; m.scale.setScalar((r * 2 + 2) * k);
			m.material.opacity = el < LO.Hop.warn ? 0.4 + 0.5 * Math.abs(Math.sin(t * 7)) : 0.85;
			m.rotation.z += dt * 1.5;
		};
		// Setas: siguen la deriva; al deshilacharse se hunden girando y al coserse crecen desde el suelo.
		for (const b of (this.u9 && this.u9.bumpers) || []) {
			const s = b.s, a = s.alpha === undefined ? 1 : s.alpha;
			b.g.position.x = s.x; b.g.position.z = s.z;
			b.g.visible = a > 0.02;
			b.g.scale.set(0.6 + 0.4 * a, Math.max(0.02, a), 0.6 + 0.4 * a);
			if (a < 1) b.g.rotation.y += dt * 9; else b.g.rotation.y *= 0.9;
			if (s.hopTo && s.phase !== 'Cosiendo') mark(s.hopTo.x, s.hopTo.z, s.r, 0);
		}
		// Placas de turbo: se funden y aparecen en el sitio nuevo.
		for (const p of (this.u9 && this.u9.pads) || []) {
			const a = p.pd.alpha === undefined ? 1 : p.pd.alpha;
			p.m.position.x = p.pd.x; p.m.position.z = p.pd.z; p.halo.position.x = p.pd.x; p.halo.position.z = p.pd.z;
			p.m.material.opacity = a; p.m.visible = p.halo.visible = a > 0.02;
			p.m.scale.setScalar(0.5 + 0.5 * a);
		}
		// Postes del evento Obstáculos: se deslizan y saltan como las setas.
		const fx = this.fx2;
		if (fx && fx.obstacles) for (const [o, v] of fx.obstacles) {
			const a = o.alpha === undefined ? 1 : o.alpha;
			v.g.position.x = o.x; v.g.position.z = o.z;
			v.g.scale.set(0.6 + 0.4 * a, Math.max(0.02, a), 0.6 + 0.4 * a);
			if (o.hopTo && o.phase !== 'Cosiendo') mark(o.hopTo.x, o.hopTo.z, o.r, 0);
		}
		for (; mi < u.marks.length; mi++) u.marks[mi].visible = false;
		// Carretes: ruedan sobre el suelo; al chocar dan un saltito.
		for (const k of u.spools) {
			const s = k.s, kick = clamp(1 - (sim.t - s.hit) / 0.3, 0, 1);
			k.g.position.set(s.x, s.r + kick * 0.6, s.z);
			k.roll.rotation.x = s.roll || 0;
		}
	},
});
