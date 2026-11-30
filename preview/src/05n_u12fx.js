// ═══════════════════════════════════════════════════════════════════════════
// [U-12] Obstáculos vivos en pantalla: las setas y los postes siguen su deriva, se «deshilachan» (se hunden girando)
// y se «cosen» de nuevo en el sitio nuevo; antes, una marca de puntadas avisa de dónde van a salir. Las placas de
// turbo se funden y reaparecen. Los carretes de hilo ruedan de banda a banda.
// [U-12 · P24] Lenguaje de tela («Los del Estante»): la marca de aviso es un anillo de puntadas rojas con una aguja que
// lo va cosiendo; al deshilacharse, el obstáculo suelta hebras que se abren y se caen; al coserse, una aguja da vueltas
// alrededor mientras las hebras se recogen. Carretes de madera torneada con etiqueta y hebra suelta que se arrastra.
// Todo se construye una vez por partido (pools); cada fotograma solo se mueven, escalan y funden las mallas.
// ═══════════════════════════════════════════════════════════════════════════
const U12FX = {
	Marks: 16, // marcas de aviso (una por obstáculo, parejas incluidas)
	Fx: 12, // efectos de deshilachar/coser a la vez
	Strands: 16, // hebras por efecto
	StrandSegs: 10, // tramos por hebra
	Needle: { len: 2.6, r: 0.15, orbit: 9, dive: 14, hop: 1.3 }, // aguja: largo, grosor, vueltas (rad/s), puntadas por segundo y altura del salto
	ThreadRed: '#d8343c', // hilo rojo de la marca de aviso
	RingAt: 0.875, // radio de las puntadas en la textura de la marca (fracción del medio lado)
	stitchRing: () => canvasTex(256, 256, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		const c = w / 2, R = (w / 2) * U12FX.RingAt;
		g.lineCap = 'round';
		g.strokeStyle = 'rgba(255,236,200,.28)'; g.lineWidth = 26; g.beginPath(); g.arc(c, c, R, 0, TWO_PI); g.stroke();
		g.setLineDash([20, 15]);
		g.strokeStyle = 'rgba(60,20,10,.55)'; g.lineWidth = 14; g.beginPath(); g.arc(c + 2.5, c + 3, R, 0, TWO_PI); g.stroke();
		g.strokeStyle = U12FX.ThreadRed; g.beginPath(); g.arc(c, c, R, 0, TWO_PI); g.stroke();
		g.strokeStyle = 'rgba(255,255,255,.65)'; g.lineWidth = 4; g.setLineDash([10, 25]); g.lineDashOffset = -3; g.beginPath(); g.arc(c - 1.5, c - 1.5, R, 0, TWO_PI); g.stroke();
		// Cruz de hilvanar en el centro: «aquí sale».
		g.setLineDash([12, 8]); g.lineDashOffset = 0;
		for (const [col, lw, o] of [['rgba(60,20,10,.5)', 11, 2.5], [TELA.Ocre, 11, 0]]) { g.strokeStyle = col; g.lineWidth = lw; g.beginPath(); g.moveTo(w * 0.38 + o, h * 0.38 + o); g.lineTo(w * 0.62 + o, h * 0.62 + o); g.moveTo(w * 0.62 + o, h * 0.38 + o); g.lineTo(w * 0.38 + o, h * 0.62 + o); g.stroke(); }
	}),
	// Hilo enrollado: vueltas finas alrededor del eje (líneas de v constante), más claro en el centro (lathe: u alrededor, v a lo largo).
	thread: (base, line) => canvasTex(64, 256, (g, w, h) => {
		g.fillStyle = base; g.fillRect(0, 0, w, h);
		g.strokeStyle = line; g.lineWidth = 1.4; g.globalAlpha = 0.6;
		for (let y = 0; y < h + 8; y += 4) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y - 3); g.stroke(); }
		g.globalAlpha = 1;
		const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, 'rgba(0,0,0,.2)'); gr.addColorStop(0.5, 'rgba(255,255,255,.22)'); gr.addColorStop(1, 'rgba(0,0,0,.2)');
		g.fillStyle = gr; g.fillRect(0, 0, w, h);
	}),
	// Etiqueta de papel de la tapa del carrete (mapa plano del círculo): número de hilo y agujero central.
	label: (ink) => canvasTex(128, 128, (g, w, h) => {
		g.fillStyle = '#d9b07a'; g.fillRect(0, 0, w, h);
		g.fillStyle = '#fbf1da'; g.beginPath(); g.arc(w / 2, h / 2, w * 0.47, 0, TWO_PI); g.fill();
		g.strokeStyle = ink; g.lineWidth = 3; g.beginPath(); g.arc(w / 2, h / 2, w * 0.4, 0, TWO_PI); g.stroke();
		g.fillStyle = ink; g.font = 'bold 22px Arial, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
		g.fillText('Nº 40', w / 2, h * 0.27); g.font = 'bold 14px Arial, sans-serif'; g.fillText('100 m', w / 2, h * 0.76);
		g.fillStyle = '#4a2e14'; g.beginPath(); g.arc(w / 2, h / 2, w * 0.1, 0, TWO_PI); g.fill();
	}),
	// Hebras sueltas: cintas muy finas y rizadas que salen del borde del obstáculo y se quedan casi a ras de suelo
	// (radio 0,7 → 1,35 en unidades del obstáculo; cada hebra se enrosca dos o tres veces).
	strandsGeo() {
		const N = U12FX.Strands, M = U12FX.StrandSegs, pos = [], idx = [], wd = 0.02;
		for (let k = 0; k < N; k++) {
			const a0 = (k / N) * TWO_PI + (k % 3) * 0.17, curls = 2 + (k % 3), len = 0.45 + 0.2 * ((k * 7) % 5) / 4;
			for (let j = 0; j <= M; j++) {
				const t = j / M, ph = t * curls * TWO_PI + k, cr = 0.05 * (0.4 + t);
				const rr = 0.7 + len * t + cr * Math.cos(ph), a = a0 + (cr * Math.sin(ph)) / rr + 0.25 * t * (k % 2 ? 1 : -1);
				const y = 0.12 + 0.35 * t * (1 - t) + 0.06 * Math.sin(ph * 0.5);
				const ca = Math.cos(a), sa = Math.sin(a);
				pos.push(ca * rr - sa * wd, y, sa * rr + ca * wd, ca * rr + sa * wd, y, sa * rr - ca * wd);
				if (j < M) { const b = (k * (M + 1) + j) * 2; idx.push(b, b + 1, b + 2, b + 1, b + 3, b + 2); }
			}
		}
		const g = new THREE.BufferGeometry();
		g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx);
		return g;
	},
	// Aguja de coser con su ojo (punta hacia abajo, origen en la punta).
	needle(mat) {
		const N = U12FX.Needle, g = new THREE.Group();
		const body = new THREE.Mesh(new THREE.CylinderGeometry(N.r, 0.01, N.len, 6), mat); body.position.y = N.len / 2; g.add(body);
		const eye = new THREE.Mesh(new THREE.TorusGeometry(N.r * 0.9, N.r * 0.35, 4, 8), mat); eye.position.y = N.len + N.r * 0.6; g.add(eye);
		return g;
	},
};

Object.assign(View.prototype, {
	buildU12(sim) {
		if (!sim.live) return;
		const sc = this.scene, G = new THREE.Group(); G.name = 'PH_Cancha_U12'; sc.add(G);
		const u = this.u12 = { G, marks: [], spools: [], fx: [], fxBy: new Map(), t: 0 };
		const lite = LOW_END, steel = lamb('#dfe3ea', { emissive: '#8890a0', emissiveIntensity: 0.25 });
		// Marcas de aviso: anillo de puntadas rojas y una aguja que lo cose, escondidas hasta que avisan.
		const ringTex = U12FX.stitchRing();
		for (let i = 0; i < U12FX.Marks; i++) {
			const g = new THREE.Group(); g.name = 'PH_Cancha_MarcaAviso'; g.visible = false;
			const ring = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: ringTex, transparent: true, depthWrite: false }));
			ring.rotation.x = -Math.PI / 2; ring.position.y = 0.16; g.add(ring);
			const needle = U12FX.needle(steel); g.add(needle);
			G.add(g); u.marks.push({ g, ring, needle });
		}
		// Hebras y aguja de deshilachar/coser (pool).
		const sGeo = U12FX.strandsGeo();
		for (let i = 0; i < U12FX.Fx; i++) {
			const g = new THREE.Group(); g.name = 'PH_Cancha_Hebras'; g.visible = false;
			const mat = new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0, side: THREE.DoubleSide, depthWrite: false });
			const strands = new THREE.Mesh(sGeo, mat); g.add(strands);
			const needle = U12FX.needle(steel); needle.visible = false; g.add(needle);
			G.add(g); u.fx.push({ g, strands, mat, needle, o: null, ang: i });
		}
		// Carretes de hilo: madera torneada (tapas con bisel y etiqueta), hilo enrollado algo abombado y una hebra suelta que
		// se arrastra por el suelo detrás (eje a lo largo de x: ruedan en z; el radio de la tapa es el de choque, s.r).
		const threads = [['#E0A93A', '#8a5a18'], ['#8C6BC8', '#3d2a66'], ['#E07A5F', '#6e2a18'], ['#5FB39A', '#1f5246']];
		const wood = lamb('#C99A5E', { map: fabricTex('lona'), side: THREE.DoubleSide }), seg = lite ? 12 : 18;
		(sim.features.spools || []).forEach((s, i) => {
			const [base, line] = threads[Math.floor(i / 2) % threads.length];
			const g = new THREE.Group(), roll = new THREE.Group(); g.name = 'PH_Cancha_Carrete'; g.add(roll);
			const r = s.r, len = r * 1.5, th = 0.6;
			const flange = new THREE.LatheGeometry([[0.2, 0], [0.95, 0], [1, 0.1], [1, 0.42], [0.94, 0.54], [0.8, 0.6]].map(([x, y]) => new THREE.Vector2(x * r, y * th)), seg);
			const label = lamb('#ffffff', { map: U12FX.label(line) });
			for (const sx of [-1, 1]) {
				const f = new THREE.Mesh(flange, wood); f.rotation.z = sx > 0 ? Math.PI / 2 : -Math.PI / 2; f.position.x = sx * (len / 2); f.castShadow = true; roll.add(f);
				const lb = new THREE.Mesh(new THREE.CircleGeometry(r * 0.62, seg), label); lb.rotation.y = sx * Math.PI / 2; lb.position.x = sx * (len / 2 + 0.02); roll.add(lb);
			}
			const tx = U12FX.thread(base, line); tx.wrapS = tx.wrapT = THREE.RepeatWrapping; tx.repeat.set(1, 1);
			const L2 = len / 2 - th * 0.95;
			const core = new THREE.Mesh(new THREE.LatheGeometry([[0.8, -1], [0.86, -0.7], [0.88, 0], [0.86, 0.7], [0.8, 1]].map(([x, y]) => new THREE.Vector2(x * r, y * L2)), seg), new THREE.MeshToonMaterial({ map: tx, gradientMap: TOON_GRAD }));
			core.rotation.z = Math.PI / 2; core.castShadow = true; roll.add(core);
			// Hebra suelta: del hilo al suelo y por detrás (no gira con el carrete; se da la vuelta cuando cambia de sentido).
			const tail = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([[0.3, 0.25, -0.62], [0.35, -0.3, -0.95], [0.1, -0.85, -1.25], [0.45, -0.97, -1.7], [0.2, -0.97, -2.2]].map(([x, y, z]) => new THREE.Vector3(x * r, y * r, z * r))), lite ? 8 : 12, 0.1, 4), lamb(base, { side: THREE.DoubleSide }));
			g.add(tail);
			g.position.set(s.x, s.r, s.z); G.add(g);
			u.spools.push({ s, g, roll, tail, hit: -9 });
		});
	},
	updateU12(dt, sim) {
		const u = this.u12;
		if (!u || !sim.live) return;
		u.t += dt;
		const t = u.t, N = U12FX.Needle;
		let mi = 0;
		// Marca de aviso: el anillo late y gira despacio; la aguja lo va cosiendo (vueltas y puntadas).
		const mark = (x, z, r, el) => {
			const M = u.marks[mi++]; if (!M) return;
			const k = 1 + 0.12 * Math.sin(t * 10), R = (r + 1) * U12FX.RingAt * k; // la aguja pincha sobre las puntadas
			M.g.visible = true; M.g.position.set(x, 0, z);
			M.ring.scale.setScalar((r * 2 + 2) * k);
			M.ring.material.opacity = el < LO.Hop.warn ? 0.45 + 0.5 * Math.abs(Math.sin(t * 7)) : 0.9;
			M.ring.rotation.z += dt * 1.5;
			const a = t * N.orbit * 0.35 + mi, dive = Math.abs(Math.sin(t * N.dive));
			M.needle.position.set(Math.cos(a) * R, 0.1 + dive * N.hop, -Math.sin(a) * R);
			M.needle.rotation.set(0, a, 0.5 - dive * 0.4);
		};
		// Hebras: al deshilacharse se abren y caen; ausente, se apagan; al coserse se recogen y la aguja da vueltas.
		const live = new Set();
		const thread = (o, x, z, r, color) => {
			const ph = o.phase, a = o.alpha === undefined ? 1 : o.alpha;
			if (ph !== 'Deshilando' && ph !== 'Ausente' && ph !== 'Cosiendo') return;
			let f = u.fxBy.get(o);
			if (!f) { f = u.fx.find((q) => !q.o); if (!f) return; f.o = o; u.fxBy.set(o, f); f.mat.color.set(color).lerp(new THREE.Color(BRAND.CremaHilo), 0.2); f.mat.opacity = 0; }
			live.add(f);
			f.g.visible = true; f.g.position.set(x, 0, z);
			if (ph === 'Cosiendo') {
				f.strands.scale.set(r * (1.5 - 0.6 * a), r * (1 - 0.6 * a), r * (1.5 - 0.6 * a)); f.strands.rotation.y -= dt * 4;
				f.mat.opacity = 0.9 * (1 - a);
				f.ang += dt * N.orbit; const dive = Math.abs(Math.sin(t * N.dive));
				f.needle.visible = true; f.needle.position.set(Math.cos(f.ang) * r, 0.2 + dive * N.hop + a * 2, -Math.sin(f.ang) * r); f.needle.rotation.set(0, f.ang, 0.4 - dive * 0.4);
			} else if (ph === 'Deshilando') {
				const p = 1 - a;
				f.strands.scale.set(r * (0.9 + 0.7 * p), r * (0.6 + 1.2 * p), r * (0.9 + 0.7 * p)); f.strands.rotation.y += dt * 2.5;
				f.mat.opacity = 0.95; f.needle.visible = false;
			} else { // ausente: las hebras caen al suelo y se apagan
				f.strands.scale.y = Math.max(0.05, f.strands.scale.y - dt * r * 2); f.strands.rotation.y += dt;
				f.mat.opacity = Math.max(0, f.mat.opacity - dt * 1.6); f.needle.visible = false;
			}
		};
		// Dónde va a salir de verdad: el sitio nuevo más la deriva de ese momento (la marca acompaña la deriva y coincide
		// con el obstáculo cuando se cose; o.hopTo es el ancla sin deriva).
		const pairOf = new Map();
		for (const L of sim.live || []) { pairOf.set(L.a, L); pairOf.set(L.b, L); }
		const spot = (o) => {
			const L = pairOf.get(o);
			if (!L || !L.hop) return o.hopTo;
			const d = L.drift ? U12.drift(L.clock || 0, L.phase, L.period) : { x: 0, z: 0 }, c = U12.clamp(L.hop.x + d.x, L.hop.z + d.z, L.r);
			return o === L.a ? c : { x: -c.x, z: -c.z };
		};
		// Setas: siguen la deriva; al deshilacharse se hunden girando y al coserse crecen desde el suelo.
		for (const b of (this.u9 && this.u9.bumpers) || []) {
			const s = b.s, a = s.alpha === undefined ? 1 : s.alpha;
			b.g.position.x = s.x; b.g.position.z = s.z;
			b.g.visible = a > 0.02;
			b.g.scale.set(0.6 + 0.4 * a, Math.max(0.02, a), 0.6 + 0.4 * a);
			if (a < 1) b.g.rotation.y += dt * 6; else b.g.rotation.y *= 0.9;
			if (s.hopTo && s.phase !== 'Cosiendo') { const q = spot(s); mark(q.x, q.z, s.r, 0); }
			thread(s, s.x, s.z, s.r, '#e0344a');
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
			if (o.hopTo && o.phase !== 'Cosiendo') { const q = spot(o); mark(q.x, q.z, o.r, 0); }
			thread(o, o.x, o.z, o.r, BRAND.CremaHilo);
		}
		for (; mi < u.marks.length; mi++) u.marks[mi].g.visible = false;
		for (const f of u.fx) if (f.o && !live.has(f)) { u.fxBy.delete(f.o); f.o = null; f.g.visible = false; }
		// Carretes: ruedan sobre el suelo; al chocar dan un saltito. La hebra suelta queda siempre detrás.
		for (const k of u.spools) {
			const s = k.s, kick = clamp(1 - (sim.t - s.hit) / 0.3, 0, 1);
			k.g.position.set(s.x, s.r + kick * 0.6, s.z);
			k.roll.rotation.x = s.roll || 0;
			const dir = s.mirrorOf ? -s.mirrorOf.dir : s.dir;
			k.tail.scale.z = dir < 0 ? -1 : 1; k.tail.position.y = -kick * 0.6;
		}
	},
});
