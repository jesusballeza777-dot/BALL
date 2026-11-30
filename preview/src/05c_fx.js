// ═══════════════════════════════════════════════════════════════════════════
// Efectos del modo arcade [U-06]: balón de trapo, estela, cambios del balón, habilidades, obstáculos, portería
// móvil, campo que cambia de color, viento, géiseres, aceleradores y los estadios Luna, Volcán y Discoteca.
// ═══════════════════════════════════════════════════════════════════════════
// Balón de fútbol de trapo: crema con parches rojos y azul vaquero cosidos (ya no parece de playa).
function trapoBallTexture() {
	return canvasTex(1024, 512, (g, w, h) => {
		const bg = g.createLinearGradient(0, 0, 0, h); bg.addColorStop(0, '#fffaf0'); bg.addColorStop(1, '#efe2c8');
		g.fillStyle = bg; g.fillRect(0, 0, w, h);
		// Trama de tela.
		g.globalAlpha = 0.08; g.fillStyle = '#8a6a4a';
		for (let y = 0; y < h; y += 4) g.fillRect(0, y, w, 1);
		for (let x = 0; x < w; x += 4) g.fillRect(x, 0, 1, h);
		g.globalAlpha = 1;
		const patch = (cx, cy, r, color) => {
			g.fillStyle = color; g.beginPath();
			for (let i = 0; i < 5; i++) { const a = -Math.PI / 2 + i * TWO_PI / 5; g.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r * 1.0); }
			g.closePath(); g.fill();
			g.strokeStyle = '#fff3dc'; g.lineWidth = 4; g.setLineDash([10, 7]); g.stroke(); g.setLineDash([]);
		};
		const rows = [[h * 0.2, 0], [h * 0.5, 0.5], [h * 0.8, 0]];
		rows.forEach(([y, off], ri) => { for (let i = 0; i < 6; i++) patch((i + off) * w / 6 + w / 12, y, h * 0.11, ri === 1 ? '#c8323a' : i % 2 ? '#2e5e8c' : '#c8323a'); });
		// Costuras largas.
		g.strokeStyle = '#2a2420'; g.lineWidth = 3; g.setLineDash([12, 8]);
		for (const y of [h * 0.35, h * 0.65]) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); }
		g.setLineDash([]);
	});
}
const MUT_COLORS = { Gigante: '#ffc23c', Mini: '#3fe0ff', Saltarina: '#7cff6b', Flotante: '#b9a7ff', Rapida: '#ff4fa3', Pesada: '#7a5a3a' };
const ABILITY_COLORS = { Gigante: '#ffd54a', PlacajeArea: '#ff5a46', Imparable: '#a0703a', Supersalto: '#5fd3c9', Iman: '#b04bff', Turbo: '#3fe0ff', Supertiro: '#ff8a1e' };

Object.assign(View.prototype, {
	buildArcade(sim) {
		const sc = this.scene, name = sim.opts.stadium;
		this.deco = [];
		this.fx2 = { rings: [], trail: [], streaks: null, obstacles: new Map(), barriers: [], auras: new Map(), sparks: [], fc: null };
		// Estela del balón: esferas que se desvanecen.
		const tg = new THREE.SphereGeometry(1, 10, 8);
		for (let i = 0; i < 14; i++) {
			const m = new THREE.Mesh(tg, new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0, depthWrite: false }));
			sc.add(m); this.fx2.trail.push({ m, life: 0 });
		}
		this.trailAt = 0;
		// Halo del balón cuando cambia.
		this.ballHalo = new THREE.Mesh(new THREE.SphereGeometry(1, 20, 14), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0, depthWrite: false, side: THREE.BackSide }));
		sc.add(this.ballHalo);
		// Barreras que cierran la línea de gol fuera de la boca cuando la portería se mueve.
		for (const sx of [-1, 1]) for (let k = 0; k < 2; k++) {
			const m = new THREE.Mesh(new THREE.BoxGeometry(1.2, 6, 1), new THREE.MeshLambertMaterial({ color: '#ffc23c', emissive: '#553300', transparent: true, opacity: 0.85 }));
			m.visible = false; sc.add(m); this.fx2.barriers.push({ m, sx, k });
		}
		// Viento: líneas que cruzan el campo.
		const n = 160, pos = new Float32Array(n * 6);
		const lg = new THREE.BufferGeometry(); lg.setAttribute('position', new THREE.BufferAttribute(pos, 3));
		this.fx2.streaks = new THREE.LineSegments(lg, new THREE.LineBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.55 }));
		this.fx2.streaks.visible = false; this.fx2.streaks.frustumCulled = false; sc.add(this.fx2.streaks);
		this.fx2.streakSeeds = Array.from({ length: n }, () => ({ x: (Math.random() * 2 - 1) * HL, y: 1 + Math.random() * 10, z: (Math.random() * 2 - 1) * HW }));
		// Rocas (Luna, Volcán).
		for (const s of Stadium.structures(name)) if (s.kind === 'Roca') {
			if (name === 'Selva') { // tocón de árbol con musgo
				const t = new THREE.Mesh(new THREE.CylinderGeometry(s.radius, s.radius * 1.15, 3.2, 14), new THREE.MeshLambertMaterial({ color: '#6e4628' })); t.position.set(s.x, 1.6, s.z); t.castShadow = true; sc.add(t);
				const top = new THREE.Mesh(new THREE.CylinderGeometry(s.radius * 0.95, s.radius * 0.95, 0.2, 14), new THREE.MeshLambertMaterial({ color: '#58c05a' })); top.position.set(s.x, 3.25, s.z); sc.add(top);
				continue;
			}
			const m = new THREE.Mesh(new THREE.DodecahedronGeometry(s.radius * 1.2, 0), new THREE.MeshPhongMaterial({ color: name === 'Volcan' ? '#4a3038' : name === 'Marino' ? '#ff7a8c' : '#b9bdc8', flatShading: true, shininess: name === 'Marino' ? 60 : 5 }));
			m.position.set(s.x, s.radius * 0.8, s.z); m.rotation.set(Math.random(), Math.random(), 0); m.castShadow = true; sc.add(m);
		}
		// Géiseres (Volcán) y aceleradores (Discoteca).
		this.geyserMeshes = [];
		for (const g of sim.geysers || []) {
			const base = new THREE.Mesh(new THREE.CylinderGeometry(g.r, g.r * 1.3, 0.8, 24), new THREE.MeshLambertMaterial({ color: '#ff5a46', emissive: '#661000' }));
			base.position.set(g.x, 0.4, g.z); sc.add(base);
			const jet = new THREE.Mesh(new THREE.CylinderGeometry(g.r * 0.7, g.r, 30, 18, 1, true), new THREE.MeshBasicMaterial({ color: '#ffbe50', transparent: true, opacity: 0, depthWrite: false, side: THREE.DoubleSide }));
			jet.position.set(g.x, 15, g.z); sc.add(jet);
			this.geyserMeshes.push({ base, jet, t: -9 });
		}
		this.padMeshes = [];
		for (const p of sim.pads || []) {
			const m = new THREE.Mesh(new THREE.CircleGeometry(p.r, 28), new THREE.MeshBasicMaterial({ color: name === 'Selva' ? '#7cff6b' : '#3fe0ff', transparent: true, opacity: 0.75, depthWrite: false }));
			m.rotation.x = -Math.PI / 2; m.position.set(p.x, 0.14, p.z); sc.add(m);
			const arrow = new THREE.Mesh(new THREE.ConeGeometry(p.r * 0.5, p.r * 0.9, 3), new THREE.MeshBasicMaterial({ color: '#ffffff' }));
			arrow.rotation.x = -Math.PI / 2; arrow.position.set(p.x, 0.3, p.z); sc.add(arrow);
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
			const mirror = new THREE.Mesh(new THREE.IcosahedronGeometry(7, 1), new THREE.MeshPhongMaterial({ color: '#dddddd', shininess: 120, flatShading: true, emissive: '#333333' }));
			mirror.position.set(0, 42, 0); sc.add(mirror); this.mirrorBall = mirror;
		} else if (name === 'Marino') this.buildMarino(big, dz);
		else if (name === 'Selva') this.buildSelva(big, dz);
	},
	ring(x, z, color, r0, r1, dur, y = 0.25) {
		const m = new THREE.Mesh(new THREE.RingGeometry(0.8, 1, 40), new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.9, side: THREE.DoubleSide, depthWrite: false }));
		m.rotation.x = -Math.PI / 2; m.position.set(x, y, z); this.scene.add(m);
		this.fx2.rings.push({ m, r0, r1, dur, t: 0 });
	},
	sparks(x, y, z, color, n = 18, speed = 18) {
		for (let i = 0; i < n; i++) {
			const m = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.5, 0.5), new THREE.MeshBasicMaterial({ color }));
			m.position.set(x, y, z); this.scene.add(m);
			const a = Math.random() * TWO_PI, e = Math.random() * 0.8 + 0.2;
			this.fx2.sparks.push({ m, vx: Math.cos(a) * speed * e, vy: 8 + Math.random() * speed, vz: Math.sin(a) * speed * e, life: 0.8 + Math.random() * 0.4 });
		}
	},
	onArcadeEvent(k, d) {
		if (!this.fx2) return;
		const sim = this.sim;
		if (k === 'ability') {
			const p = d.p, col = ABILITY_COLORS[d.name] || '#ffffff';
			if (d.name === 'PlacajeArea') { this.ring(p.x, p.z, col, 1, ARC.Abilities.PlacajeArea.radius, 0.45); this.ring(p.x, p.z, '#ffffff', 1, ARC.Abilities.PlacajeArea.radius * 0.8, 0.35); if (p.human) this.shake = Math.max(this.shake, 0.6); }
			else this.ring(p.x, p.z, col, 1.5, 7, 0.5);
			this.sparks(p.x, 3, p.z, col, 16, 14);
		} else if (k === 'shot') {
			const p = d.p;
			this.ring(p.x, p.z, d.supershot ? '#ff8a1e' : '#ffffff', 1, 4 + d.f * 6, 0.3);
			// [U-07] Cada tipo de tiro se ve distinto: perfecto (oro), de primera (azul), volea (blanco), sobrecarga (humo).
			if (d.quality === 'perfecto') { this.ring(p.x, p.z, '#ffc23c', 2, 14, 0.5); this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, '#ffc23c', 22, 22); this.flash = Math.max(this.flash || 0, 0.25); }
			if (d.quality === 'sobrecarga') this.sparks(sim.ball.x, sim.ball.y, sim.ball.z, '#9a948c', 14, 8);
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
			this.sparks(d.o.x, d.o.h, d.o.z, '#ffc23c', 8, 10);
		} else if (k === 'hurl') {
			this.sparks(d.q.x, 3, d.q.z, '#ff5a46', 14, 16);
		} else if (k === 'geyser') {
			for (const g of this.geyserMeshes) g.t = this.t;
		} else if (k === 'boostPad') {
			this.ring(d.p.x, d.p.z, '#3fe0ff', 1, 5, 0.3);
		} else if (k === 'goal') {
			const col = C.Teams[d.team].color;
			this.ring(d.team === 'A' ? HL : -HL, mouthOf(d.team === 'A' ? 1 : -1).z, col, 2, 30, 0.9, 0.3);
			this.flash = 0.6;
		}
	},
	updateArcade(dt) {
		const sim = this.sim, t = this.t, b = sim.ball, fx = this.fx2;
		if (!fx) return;
		// Balón: tamaño, halo del cambio, estela y fuego del supertiro.
		const k = BR / (C.Ball.Diameter / 2);
		this.ballMesh.scale.setScalar(k); this.ballShadow.scale.multiplyScalar(k);
		const mut = sim.mut && sim.mut.name;
		const halo = this.ballHalo;
		halo.position.copy(this.ballMesh.position); halo.scale.setScalar(BR * (1.18 + Math.sin(t * 8) * 0.05));
		halo.material.opacity = mut ? 0.35 : (sim.mut && sim.mut.pending ? 0.2 + 0.2 * Math.sin(t * 20) : 0);
		halo.material.color.set(mut ? MUT_COLORS[mut] : '#ffffff');
		this.ballMesh.material.emissive.set(b.fireUntil > sim.t ? '#ff5a00' : mut ? MUT_COLORS[mut] : '#000000');
		this.ballMesh.material.emissiveIntensity = b.fireUntil > sim.t ? 0.9 : mut ? 0.25 : 0;
		const sp = hyp(b.vx, b.vz) + Math.abs(b.vy) * 0.5;
		if (!b.holder && sp > 22 && t - this.trailAt > 0.025) {
			this.trailAt = t;
			const slot = fx.trail.shift(); fx.trail.push(slot);
			slot.m.position.set(b.x, b.y, b.z); slot.life = 1; slot.m.scale.setScalar(BR * 0.8);
			slot.m.material.color.set(b.fireUntil > sim.t ? '#ff8a1e' : mut ? MUT_COLORS[mut] : '#fff3dc');
		}
		for (const s of fx.trail) { s.life = Math.max(0, s.life - dt * 3.2); s.m.material.opacity = s.life * 0.5; s.m.scale.multiplyScalar(1 - dt * 2); }
		// Jugadores: portero gigante, auras de habilidad.
		for (const p of sim.players) {
			const m = this.models.get(p);
			if (!m) continue;
			const gs = sim.giantScale(p);
			const cur = m.root.scale.x; const nk = lerp(cur, gs, 1 - Math.exp(-10 * dt)); m.root.scale.setScalar(nk);
			const active = p.ab && sim.t < p.ab.activeUntil ? p.ab.name : (p.boostUntil > sim.t ? 'Turbo' : null);
			let aura = fx.auras.get(p);
			if (active && !aura) {
				aura = new THREE.Mesh(new THREE.CylinderGeometry(2.2, 2.6, 7, 20, 1, true), new THREE.MeshBasicMaterial({ color: ABILITY_COLORS[active] || '#ffffff', transparent: true, opacity: 0.35, depthWrite: false, side: THREE.DoubleSide }));
				this.scene.add(aura); fx.auras.set(p, aura);
			}
			if (aura) {
				if (!active) { this.scene.remove(aura); fx.auras.delete(p); continue; }
				aura.material.color.set(ABILITY_COLORS[active] || '#ffffff');
				aura.position.set(p.x, p.y + 3.5 * nk, p.z); aura.scale.set(nk, nk, nk);
				aura.rotation.y += dt * 4; aura.material.opacity = 0.22 + 0.15 * Math.sin(t * 14);
				if ((active === 'Turbo' || active === 'Supertiro') && Math.random() < 0.5) this.sparks(p.x - p.vx * 0.05, 1 + Math.random() * 4, p.z - p.vz * 0.05, ABILITY_COLORS[active], 1, 3);
			}
		}
		for (const d of this.deco) d(dt, t);
		// Anillos y chispas.
		fx.rings = fx.rings.filter((r) => { r.t += dt; const f = r.t / r.dur; if (f >= 1) { this.scene.remove(r.m); return false; } const rad = lerp(r.r0, r.r1, Math.sqrt(f)); r.m.scale.setScalar(rad); r.m.material.opacity = 0.9 * (1 - f); return true; });
		fx.sparks = fx.sparks.filter((s) => { s.life -= dt; if (s.life <= 0) { this.scene.remove(s.m); return false; } s.vy -= 40 * dt; s.m.position.x += s.vx * dt; s.m.position.y = Math.max(0.2, s.m.position.y + s.vy * dt); s.m.position.z += s.vz * dt; s.m.rotation.x += dt * 8; s.m.scale.setScalar(Math.min(1, s.life * 2)); return true; });
		// Obstáculos: suben de golpe y bajan al terminar.
		const obs = (sim.evt && sim.evt.obstacles) || [];
		const live = new Set(obs);
		for (const o of obs) if (!fx.obstacles.has(o)) {
			const g = new THREE.Group();
			const body = new THREE.Mesh(new THREE.CylinderGeometry(o.r, o.r * 1.15, o.h, 20), new THREE.MeshLambertMaterial({ color: '#ff7a59', emissive: '#331000' }));
			body.position.y = o.h / 2; body.castShadow = true; g.add(body);
			const top = new THREE.Mesh(new THREE.TorusGeometry(o.r * 0.9, 0.45, 8, 20), new THREE.MeshLambertMaterial({ color: '#fff3dc' }));
			top.rotation.x = Math.PI / 2; top.position.y = o.h; g.add(top);
			g.position.set(o.x, -o.h, o.z); this.scene.add(g); fx.obstacles.set(o, { g, born: t });
			this.sparks(o.x, 0.5, o.z, '#ffc23c', 6, 8);
		}
		for (const [o, v] of fx.obstacles) {
			if (!live.has(o)) { v.g.position.y -= dt * 30; if (v.g.position.y < -o.h - 1) { this.scene.remove(v.g); fx.obstacles.delete(o); } continue; }
			const f = clamp((t - v.born) / 0.35, 0, 1); v.g.position.y = lerp(-o.h, 0, backOut(f)); v.g.children[1].rotation.z += dt * 2;
		}
		// Porterías móviles: cada boca se desplaza y estrecha; barreras doradas cierran el resto de la línea de gol.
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
		}
		this.updateFieldChallenge(dt);
		// Campo con vida: late suavemente; en la fiesta (o en la Discoteca) cambia de color.
		const fm = this.fieldMesh && this.fieldMesh.material;
		if (fm) {
			const disco = (sim.evt && sim.evt.name === 'Disco') || sim.opts.stadium === 'Disco';
			if (disco) { const h = (t * 0.25) % 1; fm.color.setHSL(h, 0.9, 0.58); fm.emissive.setHSL((h + 0.5) % 1, 0.8, 0.08 + 0.06 * Math.max(0, Math.sin(t * 8))); }
			else { fm.color.setRGB(1, 1, 1); fm.emissive.setRGB(0.02 + 0.02 * Math.sin(t * 1.2), 0.03 + 0.02 * Math.sin(t * 1.2 + 1), 0.01); }
		}
		if (this.discoLights) for (const d of this.discoLights) { d.L.intensity = 0.6 + 0.6 * Math.max(0, Math.sin(t * 6 + d.ph)); d.ball.position.y = 30 + Math.sin(t * 2 + d.ph) * 4; }
		if (this.mirrorBall) this.mirrorBall.rotation.y += dt * 0.8;
		if (this.lavaSea) this.lavaSea.material.color.setHSL(0.03, 1, 0.55 + 0.05 * Math.sin(t * 2));
		// Géiseres y aceleradores.
		for (const g of this.geyserMeshes || []) { const e = t - g.t; g.jet.material.opacity = e < 0.8 ? 0.7 * (1 - e / 0.8) : 0; g.jet.scale.y = e < 0.8 ? 0.4 + e : 1; }
		for (const p of this.padMeshes || []) { p.m.material.opacity = 0.5 + 0.3 * Math.sin(t * 6); p.arrow.rotation.z += dt * 3; }
		// Viento.
		const wind = sim.evt && sim.evt.wind;
		fx.streaks.visible = !!wind;
		if (wind) {
			const a = fx.streaks.geometry.attributes.position;
			fx.streakSeeds.forEach((s, i) => {
				s.x += wind.x * 60 * dt; s.z += wind.z * 60 * dt;
				if (s.z > HW + 10) s.z = -HW - 10; if (s.z < -HW - 10) s.z = HW + 10;
				a.setXYZ(i * 2, s.x, s.y, s.z); a.setXYZ(i * 2 + 1, s.x - wind.x * 5, s.y, s.z - wind.z * 5);
			});
			a.needsUpdate = true;
		}
		// Golpe de cámara al disparar (micro-zoom).
		if (this.kick > 0) { this.kick = Math.max(0, this.kick - dt); this.camera.fov = lerp(this.camera.fov, C.Camera.FOV * (1 - this.kick * 0.5), 0.5); this.camera.updateProjectionMatrix(); }
	},
	// ── [U-07] Retos de la cancha: aro dorado, zona caliente y diana ─────
	updateFieldChallenge(dt) {
		const sim = this.sim, fc = sim.fc, fx = this.fx2, t = this.t;
		const want = fc && fc.name && fc.data && fc.name !== 'Pases' ? fc : null;
		if (fx.fc && (!want || fx.fc.data !== want.data)) { this.scene.remove(fx.fc.g); fx.fc = null; }
		if (want && !fx.fc) {
			const g = new THREE.Group(), d = want.data, gold = new THREE.MeshBasicMaterial({ color: '#ffc23c' });
			if (want.name === 'Aro') {
				const ring = new THREE.Mesh(new THREE.TorusGeometry(d.r, 0.45, 10, 40), new THREE.MeshLambertMaterial({ color: '#ffc23c', emissive: '#8a5a00' }));
				ring.rotation.y = Math.PI / 2; g.add(ring);
				const veil = new THREE.Mesh(new THREE.CircleGeometry(d.r, 32), new THREE.MeshBasicMaterial({ color: '#fff3a0', transparent: true, opacity: 0.18, side: THREE.DoubleSide, depthWrite: false }));
				veil.rotation.y = Math.PI / 2; g.add(veil);
				const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.2, d.y - d.r, 6), new THREE.MeshLambertMaterial({ color: '#c89a3c' })); pole.position.y = -(d.y - d.r) / 2 - d.r; g.add(pole);
				g.position.set(d.x, d.y, d.z);
			} else if (want.name === 'Zona') {
				const edge = new THREE.Mesh(new THREE.RingGeometry(d.r - 0.6, d.r, 40), new THREE.MeshBasicMaterial({ color: '#ffc23c', transparent: true, opacity: 0.9, side: THREE.DoubleSide, depthWrite: false }));
				edge.rotation.x = -Math.PI / 2; g.add(edge);
				const fill = new THREE.Mesh(new THREE.CircleGeometry(d.r - 0.6, 40), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: 0.35, side: THREE.DoubleSide, depthWrite: false }));
				fill.rotation.x = -Math.PI / 2; fill.position.y = 0.02; fill.scale.setScalar(0.01); g.add(fill); g.userData.fill = fill;
				g.position.set(d.x, 0.12, d.z);
			} else if (want.name === 'Diana') {
				const tex = canvasTex(128, 128, (c, w, h) => { const cols = ['#c8323a', '#fff3dc', '#c8323a', '#fff3dc', '#ffc23c']; for (let i = 0; i < 5; i++) { c.fillStyle = cols[i]; c.beginPath(); c.arc(64, 64, 62 - i * 12.5, 0, TWO_PI); c.fill(); } });
				const disc = new THREE.Mesh(new THREE.CircleGeometry(d.r, 32), new THREE.MeshBasicMaterial({ map: tex, side: THREE.DoubleSide }));
				g.add(disc); g.position.set(d.x, d.y, d.z - Math.sign(d.z) * 0.4);
				const halo = new THREE.Mesh(new THREE.RingGeometry(d.r, d.r + 0.6, 32), gold); halo.position.z = -Math.sign(d.z) * 0.01; g.add(halo);
			}
			g.userData.born = t;
			this.scene.add(g); fx.fc = { g, data: want.data, name: want.name };
			this.sparks(want.data.x, want.data.y || 1, clamp(want.data.z, -HW + 1, HW - 1), '#ffc23c', 18, 14);
		}
		if (!fx.fc) return;
		const g = fx.fc.g, e = t - g.userData.born, left = fc.until - sim.t;
		g.scale.setScalar(backOut(clamp(e / 0.4, 0, 1)) * (left < 3 ? 0.9 + 0.1 * Math.sin(t * 18) : 1));
		if (fx.fc.name === 'Aro') g.children[0].rotation.x += dt * 1.5;
		if (fx.fc.name === 'Zona') {
			const pr = fc.data.prog, team = pr.A >= pr.B ? 'A' : 'B', f = clamp(Math.max(pr.A, pr.B) / FCH.List.Zona.hold, 0, 1);
			g.userData.fill.scale.setScalar(Math.max(0.01, f)); g.userData.fill.material.color.set(C.Teams[team].color);
			g.children[0].material.opacity = 0.6 + 0.35 * Math.sin(t * 6);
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
		const nb = 140, bp = new Float32Array(nb * 3), seed = spread(nb, () => ({ x: (r() * 2 - 1) * (HL + 40), z: (r() * 2 - 1) * (HW + 40), s: 3 + r() * 5, y: r() * 90 }));
		const bg = new THREE.BufferGeometry(); bg.setAttribute('position', new THREE.BufferAttribute(bp, 3));
		const bubbles = new THREE.Points(bg, new THREE.PointsMaterial({ color: '#e8fbff', size: 2.2, transparent: true, opacity: 0.7, depthWrite: false, sizeAttenuation: true })); bubbles.frustumCulled = false; sc.add(bubbles);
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
		const nf = 90, fp = new Float32Array(nf * 3), seed = Array.from({ length: nf }, () => ({ x: (r() * 2 - 1) * (HL + 20), y: 2 + r() * 14, z: (r() * 2 - 1) * (HW + 20), ph: r() * 6 }));
		const fg = new THREE.BufferGeometry(); fg.setAttribute('position', new THREE.BufferAttribute(fp, 3));
		const flies = new THREE.Points(fg, new THREE.PointsMaterial({ color: '#fff3a0', size: 2.4, transparent: true, opacity: 0.9, depthWrite: false, blending: THREE.AdditiveBlending })); flies.frustumCulled = false; sc.add(flies);
		this.deco.push((dt, t) => { for (let i = 0; i < nf; i++) { const b = seed[i]; fp[i * 3] = b.x + Math.sin(t * 0.6 + b.ph) * 6; fp[i * 3 + 1] = b.y + Math.sin(t * 1.1 + b.ph) * 2; fp[i * 3 + 2] = b.z + Math.cos(t * 0.5 + b.ph) * 6; } fg.attributes.position.needsUpdate = true; flies.material.opacity = 0.65 + 0.3 * Math.sin(t * 3); });
	},
});
