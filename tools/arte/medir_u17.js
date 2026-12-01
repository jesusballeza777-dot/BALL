// [U-17] Medidas de la cancha de las sedes Playa, Nieve y Tejado en la vista previa (encargo §3). Lo usa medir_cancha.js,
// que falla si alguna no se cumple. Nada se mide a ojo:
//   · tela       → se fotografía el suelo desde arriba a 64 px por stud y se mide la puntada (periodo y grano de la
//                  autocorrelación, en studs). Debe medir lo mismo en Amplio y en Gigante.
//   · porterías  → postes en la línea de gol, boca (ancho × alto), marco y fondo de la red, leídos de la geometría.
//   · módulos    → almohadas de la pared y sectores de grada: cuántas copias, cada cuánto y cuánto se estira cada una.
//   · dos lados  → cada marcador de peligro se cuenta en píxeles desde las cuatro orillas del campo (sin jugadores ni
//                  obstáculos móviles delante); los planos finos de la piel deben pintarse por las dos caras.
//   · z-fighting → (a) parejas de superficies coplanares que se solapan a menos de la separación de
//                  Config.StadiumSkins.Lift y (b) píxeles que cambian de color al mover solo el plano cercano de la
//                  cámara (la imagen proyectada es la misma: lo único que cambia es la precisión de la profundidad).
//   · Nieve      → color del aro del hielo y contraste del círculo de saque sobre el disco, leídos del fotograma.
// Las cámaras de «dos lados» y de parpadeo salen de capturar_sedes.js (las de comparar).
const { VISTAS } = require('./capturar_sedes.js');

// Se ejecuta DENTRO de la página (viaja como texto). arg = { vistas: { nombre: [[pos], [mira]] }, fase: 'reposo' | … }.
function enPagina(arg) {
	const G = window.__tb, v = G.view, R = v.renderer, sc = v.scene, gl = R.getContext(), sim = v.sim, C = G.dbg.C, F = C.Field, S = C.StadiumSkins || {};
	const HL = G.dbg.HL, HW = G.dbg.HW, sede = sim.opts.stadium, cam = v.camera;
	const size = new THREE.Vector2(); R.getDrawingBufferSize(size);
	const W = size.x, H = size.y, r3 = (x) => Math.round(x * 1000) / 1000;
	const out = { sede, cancha: sim.sizeName, largo: 2 * HL, ancho: 2 * HW };
	const grab = () => { const px = new Uint8Array(W * H * 4); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px); return px; };
	const keep = { p: cam.position.clone(), q: cam.quaternion.clone(), fov: cam.fov };
	const seen = (o) => { for (let p = o; p; p = p.parent) if (!p.visible) return false; return true; };
	const matOf = (o) => (Array.isArray(o.material) ? o.material[0] : o.material);
	const lift = Object.values(S.Lift || {}).sort((a, b) => a - b);
	let sep = Infinity; for (let i = 1; i < lift.length; i++) sep = Math.min(sep, lift[i] - lift[i - 1]);
	if (!isFinite(sep)) sep = 0.01;
	out.separacionLift = r3(sep);

	// ── Cámara cenital ortográfica: solo el campo y las luces (lo demás se oculta un momento) ──
	const zenital = (pxs, cx, cz, fn) => {
		const others = sc.children.filter((o) => o !== v.fieldMesh && !o.isLight), vis = others.map((o) => o.visible), fog = sc.fog;
		others.forEach((o) => { o.visible = false; }); sc.fog = null;
		const sw = W / pxs, sh = H / pxs, oc = new THREE.OrthographicCamera(-sw / 2, sw / 2, sh / 2, -sh / 2, 1, 200);
		oc.position.set(cx, 60, cz); oc.up.set(0, 0, -1); oc.lookAt(cx, 0, cz);
		R.render(sc, oc);
		const res = fn(grab(), (x, z) => [Math.round(W / 2 + (x - cx) * pxs), Math.round(H / 2 - (z - cz) * pxs)]);
		others.forEach((o, i) => { o.visible = vis[i]; }); sc.fog = fog;
		return res;
	};
	const luma = (px, i) => 0.2126 * px[i] + 0.7152 * px[i + 1] + 0.0722 * px[i + 2];

	// ── 1 · Tela: puntada en studs (autocorrelación de la luminancia, sin la tendencia de las dunas) ──
	const PXS = 64, MAXLAG = Math.round(4.5 * PXS), WIN = 2 * PXS;
	const autocorr = (px, alongX) => {
		const n = alongX ? W : H, lines = 24, acc = new Float64Array(MAXLAG + 1);
		for (let l = 0; l < lines; l++) {
			const at = Math.floor(((l + 0.5) / lines) * (alongX ? H : W)), s = new Float64Array(n);
			for (let i = 0; i < n; i++) s[i] = alongX ? luma(px, (at * W + i) * 4) : luma(px, (i * W + at) * 4);
			const pre = new Float64Array(n + 1); for (let i = 0; i < n; i++) pre[i + 1] = pre[i] + s[i];
			const d = new Float64Array(n);
			for (let i = 0; i < n; i++) { const a = Math.max(0, i - WIN / 2), b = Math.min(n, i + WIN / 2); d[i] = s[i] - (pre[b] - pre[a]) / (b - a); }
			let e = 0; for (let i = 0; i < n; i++) e += d[i] * d[i];
			if (e < 1e-6) continue;
			for (let k = 0; k <= MAXLAG; k++) { let c = 0; for (let i = 0; i + k < n; i++) c += d[i] * d[i + k]; acc[k] += c / e / lines; }
		}
		// Grano: desfase al que la correlación cae a 0,5. Periodo: primer máximo local claro después del primer mínimo.
		let grano = null, periodo = null, fuerza = 0, k = 1;
		for (; k <= MAXLAG; k++) if (acc[k] < 0.5) { grano = k - 1 + (acc[k - 1] - 0.5) / Math.max(1e-9, acc[k - 1] - acc[k]); break; }
		while (k < MAXLAG && acc[k + 1] < acc[k]) k++;
		for (; k < MAXLAG; k++) if (acc[k] > acc[k - 1] && acc[k] >= acc[k + 1] && acc[k] > 0.2) { periodo = k; fuerza = acc[k]; break; }
		return { grano: grano === null ? null : grano / PXS, periodo: periodo === null ? null : periodo / PXS, fuerza };
	};
	const med = (a) => { const s = a.filter((x) => x !== null).sort((p, q) => p - q); return s.length ? s[Math.floor(s.length / 2)] : null; };
	{
		const samples = [];
		for (const [fx, fz] of [[-0.5, -0.55], [0.35, 0.6], [-0.22, 0.32]]) samples.push(zenital(PXS, HL * fx, HW * fz, (px) => ({ x: autocorr(px, true), z: autocorr(px, false) })));
		const m = v.fieldMesh.material, tela = (m.userData && m.userData.estTela) || null, img = m.map && m.map.image;
		out.tela = {
			granoX: r3(med(samples.map((s) => s.x.grano))), granoZ: r3(med(samples.map((s) => s.z.grano))),
			periodoX: r3(med(samples.map((s) => s.x.periodo))), periodoZ: r3(med(samples.map((s) => s.z.periodo))),
			fuerza: r3(med(samples.map((s) => s.x.fuerza))),
			// Tesela repetida (si la hay): repeticiones a lo largo y a lo ancho, y repeticiones por stud.
			tesela: tela ? { studs: tela.studs, repU: r3(tela.repeat[0]), repV: r3(tela.repeat[1]), porStudU: r3(tela.repeat[0] / (2 * HL)), porStudV: r3(tela.repeat[1] / (2 * HW)), px: tela.px } : null,
			lienzoPxPorStud: img ? r3(img.width / (2 * HL)) : null,
		};
	}

	// ── 2 · Porterías: línea de gol, boca, marco y red ──
	out.porterias = {};
	for (const sx of [-1, 1]) {
		const g = v.goalGroups && v.goalGroups[sx];
		if (!g) continue;
		g.updateMatrixWorld(true);
		const posts = [], bars = [], thin = [], nets = [], box = new THREE.Box3(), c = new THREE.Vector3();
		g.traverse((o) => {
			if (!o.isMesh) return;
			box.setFromObject(o); box.getCenter(c);
			const p = o.geometry.parameters || {};
			if (o.geometry.type === 'CylinderGeometry') {
				const vertical = box.max.y - box.min.y > (box.max.z - box.min.z) && box.max.y - box.min.y > (box.max.x - box.min.x), along = box.max.z - box.min.z > 10;
				const rec = { x: c.x, y: c.y, z: c.z, top: box.max.y, h: box.max.y - box.min.y };
				if (p.radiusTop >= F.PostThickness / 2 - 1e-6) { if (vertical) posts.push(rec); else if (along) bars.push(rec); }
				else if (vertical) thin.push(rec);
			} else if (matOf(o).map && matOf(o).transparent && matOf(o).opacity > 0.5) nets.push(Math.max(Math.abs(box.min.x), Math.abs(box.max.x)));
		});
		posts.sort((a, b) => a.z - b.z);
		out.porterias[sx < 0 ? 'oeste' : 'este'] = {
			lineaDeGolX: r3(posts.length ? posts[0].x : NaN), esperadaX: sx * HL,
			bocaAncho: r3(posts.length > 1 ? posts[posts.length - 1].z - posts[0].z : NaN), bocaAlto: r3(bars.length ? bars[0].y : NaN),
			poste: r3(posts.length ? posts[0].h : NaN),
			marco: r3(thin.length ? Math.max(...thin.map((t) => Math.abs(t.x))) - HL : NaN),
			red: r3(nets.length ? Math.max(...nets) - HL : NaN),
		};
	}

	// ── 3 · Módulos: almohadas de la pared y sectores de grada ──
	{
		const wall = sc.getObjectByName('PH_Cancha_Pared_BandaSur'), wm = wall && wall.children.find((o) => o.isMesh && o.geometry.attributes.uv);
		if (wm) { const uv = wm.geometry.attributes.uv, pos = wm.geometry.attributes.position; let mu = 0, x0 = Infinity, x1 = -Infinity; for (let i = 0; i < uv.count; i++) { mu = Math.max(mu, uv.getX(i)); x0 = Math.min(x0, pos.getX(i)); x1 = Math.max(x1, pos.getX(i)); } const n = Math.round(mu * 2); out.pared = { largo: r3(x1 - x0), almohadas: n, pasoAlmohada: r3((x1 - x0) / n) }; }
		const mods = [], M = new THREE.Matrix4(), p = new THREE.Vector3(), q = new THREE.Quaternion(), s = new THREE.Vector3();
		sc.traverse((o) => {
			if (!o.isInstancedMesh || !o.userData.modulo) return;
			const u = o.userData.modulo, xs = [], st = [];
			for (let i = 0; i < o.count; i++) { o.getMatrixAt(i, M); M.premultiply(o.matrixWorld); M.decompose(p, q, s); xs.push(u.eje === 'x' ? p.x : p.z); st.push(u.eje === 'x' ? s.x : s.z); }
			// Las copias de cada fila (banda norte y sur, fondo este y oeste) se ordenan a lo largo de su eje.
			const uniq = [...new Set(xs.map((x) => Math.round(x * 100) / 100))].sort((a, b) => a - b), pasos = [];
			for (let i = 1; i < uniq.length; i++) pasos.push(uniq[i] - uniq[i - 1]);
			mods.push({ pieza: o.name, eje: u.eje, sector: u.sector, modulo: u.largo, copias: uniq.length, paso: r3(pasos.length ? Math.min(...pasos) : 0), pasoMax: r3(pasos.length ? Math.max(...pasos) : 0), estirado: r3(Math.max(...st.map((k) => Math.abs(k)))) });
		});
		// Sin módulos (versión anterior): las gradas son una pieza por nivel, del largo que haga falta.
		const piezas = [];
		if (!mods.length) sc.traverse((o) => { if (!o.isMesh || o.isInstancedMesh || !seen(o) || o.geometry.type !== 'BoxGeometry') return; const pr = o.geometry.parameters; if (pr.depth === 5 && pr.width > 2 * HL) piezas.push(pr.width); else if (pr.width === 5 && pr.depth > 2 * HW) piezas.push(pr.depth); });
		out.gradas = { modular: mods.length > 0, sectores: mods, piezasEnteras: [...new Set(piezas)].sort((a, b) => a - b) };
	}

	// ── 4 · Planos finos de la piel: por las dos caras ──
	{
		const thin = [];
		const scan = (root) => root && root.traverse((o) => {
			if (!o.isMesh || !seen(o)) return;
			const g = o.geometry, t = g.type, m = matOf(o);
			const fine = t === 'PlaneGeometry' || t === 'ShapeGeometry' || t === 'CircleGeometry' || t === 'RingGeometry' || (o.userData && o.userData.fino);
			if (!fine || (o.userData && o.userData.unaCara)) return;
			// Los que están tumbados en el suelo mirando hacia arriba no tienen cara de abajo que ver.
			o.updateMatrixWorld(true);
			const up = new THREE.Vector3(0, 0, 1).transformDirection(o.matrixWorld), flat = Math.abs(up.y) > 0.999 && new THREE.Box3().setFromObject(o).max.y < 1.5;
			if (!flat && m.side !== THREE.DoubleSide) thin.push(o.name || o.parent.name || t);
		});
		scan(v.estGroup);
		out.planosDeUnaCara = [...new Set(thin)];
	}

	// ── 5a · Parejas coplanares (alineadas con los ejes) a menos de la separación de Lift ──
	{
		const AX = ['x', 'y', 'z'], skip = new Set();
		for (const m of v.models.values()) m.root.traverse((o) => skip.add(o));
		if (v.don) v.don.traverse((o) => skip.add(o));
		if (v.crowd) for (const k of ['body', 'head', 'arms', 'flags']) skip.add(v.crowd[k]);
		const patches = [], M = new THREE.Matrix4(), I = new THREE.Matrix4(), A = new THREE.Vector3(), B = new THREE.Vector3(), Cc = new THREE.Vector3(), n = new THREE.Vector3(), e1 = new THREE.Vector3(), e2 = new THREE.Vector3();
		sc.updateMatrixWorld(true);
		sc.traverse((o) => {
			if (!o.isMesh || skip.has(o) || !seen(o)) return;
			const m = matOf(o);
			if (!m || m.visible === false || (m.transparent && m.opacity < 0.02) || m.depthTest === false) return;
			const g = o.geometry, pos = g.attributes.position, idx = g.index, cnt = idx ? idx.count : pos.count, copies = o.isInstancedMesh ? o.count : 1;
			if ((cnt / 3) * copies > 40000) return;
			for (let c = 0; c < copies; c++) {
				M.copy(o.matrixWorld); if (o.isInstancedMesh) { o.getMatrixAt(c, I); M.multiply(I); }
				const local = new Map();
				for (let i = 0; i < cnt; i += 3) {
					A.fromBufferAttribute(pos, idx ? idx.getX(i) : i).applyMatrix4(M); B.fromBufferAttribute(pos, idx ? idx.getX(i + 1) : i + 1).applyMatrix4(M); Cc.fromBufferAttribute(pos, idx ? idx.getX(i + 2) : i + 2).applyMatrix4(M);
					n.crossVectors(e1.subVectors(B, A), e2.subVectors(Cc, A)); const len = n.length(); if (len < 1e-7) continue; n.multiplyScalar(1 / len);
					for (let k = 0; k < 3; k++) {
						const nk = n[AX[k]]; if (Math.abs(nk) < 0.99996) continue;
						if (k === 1 && nk < 0 && A.y < 0.5) continue; // cara de abajo apoyada en el suelo: no se ve nunca
						const d = A[AX[k]], key = k + ':' + (nk > 0 ? '+' : '-') + ':' + Math.round(d * 2000);
						let pt = local.get(key); if (!pt) { pt = { o, axis: k, sign: nk > 0 ? 1 : -1, d, min: [Infinity, Infinity], max: [-Infinity, -Infinity], area: 0 }; local.set(key, pt); }
						const u = AX[(k + 1) % 3], w = AX[(k + 2) % 3];
						for (const P of [A, B, Cc]) { pt.min[0] = Math.min(pt.min[0], P[u]); pt.max[0] = Math.max(pt.max[0], P[u]); pt.min[1] = Math.min(pt.min[1], P[w]); pt.max[1] = Math.max(pt.max[1], P[w]); }
						pt.area += len / 2;
					}
				}
				for (const pt of local.values()) if (pt.area > 0.5) patches.push(pt);
			}
		});
		const pairs = [], nameOf = (o) => { for (let p = o; p; p = p.parent) if (p.name) return p.name; return o.geometry.type; };
		const by = [[], [], []]; for (const p of patches) by[p.axis].push(p);
		for (const list of by) {
			list.sort((a, b) => a.d - b.d);
			for (let i = 0; i < list.length; i++) for (let j = i + 1; j < list.length && list[j].d - list[i].d < sep - 1e-6; j++) {
				const a = list[i], b = list[j];
				if (a.o === b.o) continue;
				const ma = matOf(a.o), mb = matOf(b.o);
				if (ma.depthWrite === false && mb.depthWrite === false) continue; // ninguna escribe profundidad: no hay pelea
				if ((ma.polygonOffset || mb.polygonOffset) && (ma.polygonOffsetUnits !== mb.polygonOffsetUnits || ma.polygonOffsetFactor !== mb.polygonOffsetFactor)) continue; // resuelto con desplazamiento de polígono
				if (a.sign !== b.sign && ma.side !== THREE.DoubleSide && mb.side !== THREE.DoubleSide) continue; // se dan la espalda
				const ox = Math.min(a.max[0], b.max[0]) - Math.max(a.min[0], b.min[0]), oz = Math.min(a.max[1], b.max[1]) - Math.max(a.min[1], b.min[1]);
				if (ox <= 0.05 || oz <= 0.05 || ox * oz < 1) continue;
				pairs.push({ a: nameOf(a.o), b: nameOf(b.o), eje: AX[a.axis], cota: r3(a.d), separacion: r3(b.d - a.d), solape: Math.round(ox * oz) });
			}
		}
		const agg = new Map();
		for (const p of pairs) { const k = [p.a, p.b].sort().join(' ~ ') + ' @' + p.eje; const e = agg.get(k) || { pareja: k, veces: 0, separacionMin: Infinity, solape: 0, cota: p.cota }; e.veces++; e.separacionMin = Math.min(e.separacionMin, p.separacion); e.solape += p.solape; agg.set(k, e); }
		out.coplanares = { superficies: patches.length, parejas: [...agg.values()] };
	}

	// ── 5b · Parpadeo de profundidad: se dibuja la misma vista con el plano cercano de la cámara en tres sitios. La imagen
	// proyectada es idéntica; solo cambia la cuantización del búfer de profundidad, así que cualquier píxel que cambie de
	// color es un par de superficies que se pelean (z-fighting) o se cortan casi paralelas. Cámaras de comparar.
	// Los que forman mancha se atribuyen a la pieza que tienen delante (pasada de identificadores, sin suavizado): así se
	// separa lo que es de la cancha y de la piel (campo, líneas, paredes, porterías, gradas, marcas) de lo que no lo es
	// (brazos del público que atraviesan su cuerpo, jugadores, efectos).
	{
		const flick = {}, manchas = {}, capas = {}, piezas = {}, fov0 = cam.fov, near0 = cam.near, shot = (k) => { cam.near = near0 * k; cam.updateProjectionMatrix(); R.render(sc, cam); return grab(); };
		const actors = new Set(), crowd = new Set(v.crowd ? [v.crowd.body, v.crowd.head, v.crowd.arms, v.crowd.flags] : []);
		for (const m of v.models.values()) m.root.traverse((o) => actors.add(o));
		if (v.don) v.don.traverse((o) => actors.add(o));
		if (v.ballMesh) actors.add(v.ballMesh);
		const nameOf = (o) => { for (let p = o; p; p = p.parent) if (p.name) return p.name; return o.geometry.type; };
		const capaOf = (o) => {
			if (o === v.fieldMesh) return 'campo';
			if (crowd.has(o)) return 'publico';
			if (actors.has(o)) return 'jugadores';
			for (let p = o; p; p = p.parent) { if (p === v.estGroup) return 'piel'; if (p.name && p.name.startsWith('PH_Cancha')) return 'cancha'; }
			if (v.goalGroups) for (const g of Object.values(v.goalGroups)) for (let p = o; p; p = p.parent) if (p === g) return 'cancha';
			return 'otros';
		};
		const rt = new THREE.WebGLRenderTarget(W, H), ids = [null], idMats = [], saved = [], bg = sc.background, fog = sc.fog, hook = v.fieldMesh.onBeforeRender;
		const idPass = () => { // cada malla opaca, de un color plano que es su número
			sc.background = new THREE.Color(0); sc.fog = null; v.fieldMesh.onBeforeRender = () => {};
			sc.traverse((o) => {
				if (!o.material) return;
				const m = matOf(o); saved.push([o, o.material, o.visible, o.instanceColor]);
				if (!o.isMesh || !seen(o) || (m.transparent && m.opacity < 0.5) || m.blending === THREE.AdditiveBlending) { o.visible = false; return; }
				const id = ids.length; ids.push(o);
				const im = new THREE.MeshBasicMaterial({ color: new THREE.Color((id >> 16 & 255) / 255, (id >> 8 & 255) / 255, (id & 255) / 255), fog: false, side: m.side }); idMats.push(im);
				o.material = im; if (o.isInstancedMesh) o.instanceColor = null;
			});
			R.setRenderTarget(rt); R.render(sc, cam); const px = new Uint8Array(W * H * 4); R.readRenderTargetPixels(rt, 0, 0, W, H, px); R.setRenderTarget(null);
			for (const [o, m, vis, ic] of saved) { o.material = m; o.visible = vis; if (o.isInstancedMesh) o.instanceColor = ic; }
			saved.length = 0; sc.background = bg; sc.fog = fog; v.fieldMesh.onBeforeRender = hook;
			return px;
		};
		cam.fov = 50;
		for (const [name, [pos, look]] of Object.entries(arg.vistas)) {
			cam.position.set(pos[0], pos[1], pos[2]); cam.lookAt(look[0], look[1], look[2]);
			const a = shot(1), b = shot(1.07), c = shot(0.93);
			cam.near = near0; cam.updateProjectionMatrix();
			const bad = new Uint8Array(W * H);
			let nbad = 0, narea = 0, idpx = null;
			for (let i = 0, q = 0; i < a.length; i += 4, q++) {
				let d = 0; for (let k = 0; k < 3; k++) d = Math.max(d, Math.abs(a[i + k] - b[i + k]), Math.abs(a[i + k] - c[i + k]));
				if (d > 24) { bad[q] = 1; nbad++; }
			}
			// Mancha: el píxel y sus tres vecinos (bloque de 2 × 2) cambian a la vez. Una arista donde dos piezas se cortan deja
			// píxeles sueltos en fila (el suavizado de borde decide muestra a muestra); dos superficies coplanares dejan manchas.
			for (let y = 0; y < H - 1; y++) for (let x = 0; x < W - 1; x++) {
				const q = y * W + x;
				if (!(bad[q] && bad[q + 1] && bad[q + W] && bad[q + W + 1])) continue;
				narea++;
				if (!idpx) { ids.length = 1; idpx = idPass(); }
				const i = q * 4, o = ids[(idpx[i] << 16) | (idpx[i + 1] << 8) | idpx[i + 2]], capa = o ? capaOf(o) : 'fondo', pieza = o ? nameOf(o) : 'fondo';
				capas[capa] = (capas[capa] || 0) + 1; piezas[capa + ' · ' + pieza] = (piezas[capa + ' · ' + pieza] || 0) + 1;
			}
			flick[name] = nbad; manchas[name] = narea;
		}
		for (const m of idMats) m.dispose();
		rt.dispose();
		cam.fov = fov0; cam.near = near0; cam.updateProjectionMatrix();
		const sum = (o) => Object.values(o).reduce((x, y) => x + y, 0), propias = (capas.campo || 0) + (capas.piel || 0) + (capas.cancha || 0);
		out.parpadeo = { pixelesPorVista: flick, total: sum(flick), manchasPorVista: manchas, enMancha: sum(manchas), manchaPorCapa: capas, manchaDeLaCancha: propias, peores: Object.entries(piezas).sort((x, y) => y[1] - x[1]).slice(0, 8), deCada: W * H * Object.keys(arg.vistas).length };
	}

	// ── 6 · Nieve: aro del hielo y círculo de saque sobre el disco ──
	if (sede === 'Nieve') {
		const ice = (C.Stadiums.Nieve.elements || []).find((e) => e.kind === 'Hielo'), rim = S.IceRim || { width: 0.5, color: '#557799' };
		const pxs = Math.floor(H / (2 * ice.radius + 6));
		out.hielo = zenital(pxs, 0, 0, (px, at) => {
			const ring = (rad, pick) => { // muestras cada 3°, lejos de la línea de medio campo; pick = cuantil de luminancia
				const cols = [];
				for (let a = 12; a < 360; a += 3) { if (Math.abs(((a + 90) % 180) - 90) > 78) continue; const [x, y] = at(Math.cos(a * Math.PI / 180) * rad, Math.sin(a * Math.PI / 180) * rad), i = (y * W + x) * 4; cols.push([px[i], px[i + 1], px[i + 2]]); }
				cols.sort((p, q) => (0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]) - (0.2126 * q[0] + 0.7152 * q[1] + 0.0722 * q[2]));
				return cols[Math.min(cols.length - 1, Math.floor(cols.length * pick))];
			};
			const L = (c) => { const f = (u) => { u /= 255; return u <= 0.03928 ? u / 12.92 : Math.pow((u + 0.055) / 1.055, 2.4); }; return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2]); };
			const cr = (a, b) => { const la = L(a), lb = L(b); return r3((Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)); };
			const hex = (c) => '#' + c.map((u) => u.toString(16).padStart(2, '0')).join('');
			const tgt = new THREE.Color(rim.color), T = [Math.round(tgt.r * 255), Math.round(tgt.g * 255), Math.round(tgt.b * 255)];
			const aro = ring(ice.radius - rim.width / 2, 0.5), hieloIn = ring(F.CenterCircleRadius - 3, 0.5), hieloOut = ring((F.CenterCircleRadius + ice.radius) / 2, 0.5), campo = ring(ice.radius + 2.5, 0.5), linea = ring(F.CenterCircleRadius, 0.85);
			return {
				radioHielo: ice.radius, radioSaque: F.CenterCircleRadius, pxPorStud: pxs,
				aro: hex(aro), aroObjetivo: rim.color, aroDistanciaRGB: Math.round(Math.hypot(aro[0] - T[0], aro[1] - T[1], aro[2] - T[2])),
				hielo: hex(hieloOut), campo: hex(campo), linea: hex(linea),
				contrasteAroHielo: cr(aro, hieloOut), contrasteAroCampo: cr(aro, campo), contrasteLineaHielo: cr(linea, hieloIn), contrasteHieloCampo: cr(hieloOut, campo),
			};
		});
	}

	cam.position.copy(keep.p); cam.quaternion.copy(keep.q); cam.fov = keep.fov; cam.updateProjectionMatrix();
	return out;
}

// Dentro de la página: avanza la simulación hasta el aviso o el disparo del peligro de hora fija y cuenta, desde las cuatro
// orillas, los píxeles de cada marcador que se está mostrando. arg = { evento: 'hazardWarn' | 'hazard', tras: s, quieto }.
function enPaginaPeligro(arg) {
	const G = window.__tb, v = G.view, R = v.renderer, sc = v.scene, gl = R.getContext(), sim = v.sim, cam = v.camera;
	const HL = G.dbg.HL, HW = G.dbg.HW, size = new THREE.Vector2(); R.getDrawingBufferSize(size);
	const W = size.x, H = size.y;
	G.paused = true;
	v.reduceMotion = !!arg.quieto;
	let hit = false;
	sim.on((k, d) => { if (k === arg.evento && (d.kind === 'Ola' || d.kind === 'Canon')) hit = true; });
	let steps = 0;
	for (; steps < 60 * 120 && !hit; steps++) sim.step(1 / 60);
	for (let i = 0; i < Math.round(arg.tras * 60); i++) sim.step(1 / 60);
	v.frame(1 / 60, G.inputState());
	if (!hit) return { visto: false };
	// Marcadores que se están mostrando: los de 05p_sedes.js (o, en la versión anterior, los de hazardVisual y los cañones).
	const groups = {};
	if (v.sedes && v.sedes.marcas) for (const m of v.sedes.marcas) groups[m.nombre] = m.objs;
	else {
		(v.hazardFx ? v.hazardFx.children : []).forEach((o, i) => { groups['Aviso_' + i] = [o]; });
		(v.cannonFx || []).forEach((f) => { groups['Canon_' + f.c.id] = [f.light]; groups['Chorro_' + f.c.id] = [f.jet]; groups['Diana_' + f.c.id] = [f.ring]; });
	}
	const seen = (o) => { for (let p = o; p; p = p.parent) if (!p.visible) return false; return true; };
	const matOf = (o) => (Array.isArray(o.material) ? o.material[0] : o.material);
	const shown = (o) => { let any = false; o.traverse((q) => { if ((q.isMesh || q.isLine) && seen(q) && matOf(q).opacity >= 0.08) any = true; }); return any; };
	// Lo que se mueve por el campo (jugadores, balón, setas, carretes y efectos de otros peligros) se aparta para contar:
	// que un jugador pise una diana en el instante de la foto no dice nada de si la marca se ve desde esa orilla.
	const moviles = [...v.models.values()].map((m) => m.root).concat([v.ballMesh, v.ballShadow, v.don, v.u9 && v.u9.G, v.u12 && v.u12.G, v.pg && v.pg.G]).filter(Boolean), movVis = moviles.map((o) => o.visible);
	moviles.forEach((o) => { o.visible = false; });
	const cams = { sur: [[0, HW * 0.75, HW * 2.1], [0, 0, 0]], norte: [[0, HW * 0.75, -HW * 2.1], [0, 0, 0]], oeste: [[-HL * 1.3, HW * 0.8, 0], [0, 0, 0]], este: [[HL * 1.3, HW * 0.8, 0], [0, 0, 0]] };
	const keep = { p: cam.position.clone(), q: cam.quaternion.clone(), fov: cam.fov }, bg = sc.background, fog = sc.fog;
	const blacks = {}, white = new THREE.MeshBasicMaterial({ color: '#fff', fog: false, side: THREE.DoubleSide });
	const blackOf = (o) => { const k = (o.isInstancedMesh ? 'i' : 'm') + (o.instanceColor ? 'c' : '') + (o.isSkinnedMesh ? 's' : ''); return blacks[k] || (blacks[k] = new THREE.MeshBasicMaterial({ color: '#000', fog: false })); };
	const res = {};
	cam.fov = 50; cam.updateProjectionMatrix();
	for (const [gname, objs] of Object.entries(groups)) {
		const mine = new Set(); for (const o of objs) if (o) o.traverse((q) => mine.add(q));
		const visible = objs.some((o) => o && shown(o));
		// Por las dos caras: todo plano fino del marcador, salvo los tumbados en el suelo (no tienen cara de abajo que ver).
		const flat = (q) => { q.updateMatrixWorld(true); const t = q.geometry.type, up = new THREE.Vector3(0, 0, 1).transformDirection(q.matrixWorld); return (t === 'PlaneGeometry' || t === 'CircleGeometry' || t === 'RingGeometry') && Math.abs(up.y) > 0.999 && new THREE.Box3().setFromObject(q).max.y < 1.5; };
		const closed = (q) => ['SphereGeometry', 'BoxGeometry', 'TorusGeometry'].includes(q.geometry.type) || ((q.geometry.type === 'CylinderGeometry' || q.geometry.type === 'ConeGeometry') && !q.geometry.parameters.openEnded) || (q.userData && q.userData.cerrado);
		res[gname] = { mostrado: visible, dosCaras: objs.every((o) => { let ok = true; if (o) o.traverse((q) => { if (q.isMesh && seen(q) && matOf(q).side !== THREE.DoubleSide && !flat(q) && !closed(q)) ok = false; }); return ok; }) };
		if (!visible) continue;
		const saved = [], hook = v.fieldMesh.onBeforeRender;
		v.fieldMesh.onBeforeRender = () => {}; // el campo sube su luminancia justo antes de dibujarse: mancharía el negro compartido
		sc.background = new THREE.Color('#000'); sc.fog = null;
		sc.traverse((o) => {
			if (!o.material) return;
			saved.push([o, o.material, o.visible]);
			const m = matOf(o);
			if (mine.has(o)) { if (o.isMesh && seen(o) && m.opacity >= 0.08) o.material = white; else o.visible = false; }
			else if (!o.isMesh || (m.transparent && m.opacity < 0.5) || m.blending === THREE.AdditiveBlending) o.visible = false; else o.material = blackOf(o);
		});
		for (const [cname, [pos, look]] of Object.entries(cams)) {
			cam.position.set(pos[0], pos[1], pos[2]); cam.lookAt(look[0], look[1], look[2]); R.render(sc, cam);
			const px = new Uint8Array(W * H * 4); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, px);
			let n = 0; for (let i = 0; i < px.length; i += 4) if (px[i] > 127) n++;
			res[gname][cname] = n;
		}
		for (const [o, m, vis] of saved) { o.material = m; o.visible = vis; }
		sc.background = bg; sc.fog = fog; v.fieldMesh.onBeforeRender = hook;
	}
	moviles.forEach((o, i) => { o.visible = movVis[i]; });
	cam.position.copy(keep.p); cam.quaternion.copy(keep.q); cam.fov = keep.fov; cam.updateProjectionMatrix();
	const st = v.sedes ? { estado: Object.assign({}, v.sedes.estado), pose: Object.assign({}, v.sedes.pose) } : null;
	return { visto: true, t: +sim.t.toFixed(3), pasos: steps, marcadores: res, ambiente: st };
}

// Píxeles en manchas inestables admitidos en la cancha y la piel, sumando las cinco cámaras (4,6 millones de píxeles).
// Una pareja coplanar deja cientos o miles; se admite el resto de dos piezas que se cortan casi paralelas a lo lejos.
const PARPADEO_MAX = 12;
// Aserciones sobre una fila (una sede en una cancha). Devuelve la lista de fallos (vacía = todo bien).
function fallosDeFila(row, cfg) {
	const F = cfg.Field, bad = [], near = (a, b, tol) => Math.abs(a - b) <= tol;
	for (const [lado, g] of Object.entries(row.porterias || {})) {
		if (!near(g.lineaDeGolX, g.esperadaX, 0.01)) bad.push(`portería ${lado}: línea de gol en x = ${g.lineaDeGolX}, no en ${g.esperadaX}`);
		if (!near(g.bocaAncho, F.GoalWidth, 0.01)) bad.push(`portería ${lado}: boca de ${g.bocaAncho} de ancho, no ${F.GoalWidth}`);
		if (!near(g.bocaAlto, F.GoalHeight, 0.01)) bad.push(`portería ${lado}: larguero a ${g.bocaAlto}, no a ${F.GoalHeight}`);
		if (!near(g.marco, F.GoalDepth, 0.01)) bad.push(`portería ${lado}: marco a ${g.marco}, no a ${F.GoalDepth}`);
		if (!near(g.red, F.GoalNetDepth, 0.05)) bad.push(`portería ${lado}: fondo de la red a ${g.red}, no a ${F.GoalNetDepth}`);
	}
	if (!row.gradas || !row.gradas.modular) bad.push('gradas: no están hechas de módulos repetidos (una pieza por nivel)');
	else for (const m of row.gradas.sectores) {
		if (Math.abs(m.estirado - 1) > cfg.StadiumSkins.EndGap) bad.push(`grada ${m.pieza}: módulo estirado × ${m.estirado}`);
		if (m.copias > 1 && (!near(m.paso, m.modulo, 0.01) || !near(m.pasoMax, m.modulo, 0.01))) bad.push(`grada ${m.pieza}: copias cada ${m.paso}–${m.pasoMax} studs, no cada ${m.modulo}`);
	}
	if (row.planosDeUnaCara && row.planosDeUnaCara.length) bad.push('planos finos pintados por una sola cara: ' + row.planosDeUnaCara.join(', '));
	if (row.coplanares && row.coplanares.parejas.length) bad.push(`z-fighting: ${row.coplanares.parejas.length} parejas coplanares a menos de ${row.separacionLift} studs (${row.coplanares.parejas.slice(0, 4).map((p) => p.pareja).join('; ')})`);
	if (row.parpadeo && row.parpadeo.manchaDeLaCancha > PARPADEO_MAX) bad.push(`parpadeo: ${row.parpadeo.manchaDeLaCancha} píxeles en manchas inestables en la cancha y la piel (${JSON.stringify(row.parpadeo.manchaPorCapa)}; ${row.parpadeo.peores.slice(0, 4).map((p) => p.join(' ')).join(', ')})`);
	if (row.hielo) {
		const h = row.hielo;
		if (h.aroDistanciaRGB > 40) bad.push(`hielo: el aro se ve ${h.aro}, lejos de ${h.aroObjetivo} (distancia ${h.aroDistanciaRGB})`);
		if (h.contrasteAroHielo < 1.5 || h.contrasteAroCampo < 1.5) bad.push(`hielo: aro poco contrastado (con el hielo ${h.contrasteAroHielo}, con el campo ${h.contrasteAroCampo})`);
		if (h.contrasteLineaHielo < 1.25) bad.push(`hielo: el círculo de saque no destaca sobre el disco (contraste ${h.contrasteLineaHielo})`);
	}
	for (const [fase, p] of Object.entries(row.peligro || {})) {
		if (!p.visto) { bad.push(`peligro: no llegó el evento de «${fase}»`); continue; }
		const shown = Object.entries(p.marcadores).filter(([, m]) => m.mostrado);
		if (!shown.length) bad.push(`peligro (${fase}): no se muestra ningún marcador`);
		for (const [n, m] of shown) {
			for (const c of ['sur', 'norte', 'oeste', 'este']) if (!(m[c] >= 30)) bad.push(`peligro (${fase}): ${n} no se ve desde el ${c} (${m[c]} px)`);
			if (!m.dosCaras) bad.push(`peligro (${fase}): ${n} pintado por una sola cara`);
		}
	}
	return bad;
}

// La puntada debe medir lo mismo en las dos canchas. Tolerancia: el 4 % o media muestra del fotograma (la foto cenital
// se hace a 64 px por stud: diferencias de menos de 0,008 studs no se pueden medir).
const RESOLUCION = 0.5 / 64;
function fallosEntreCanchas(rows) {
	const bad = [], bySede = {};
	for (const r of rows) (bySede[r.sede] = bySede[r.sede] || []).push(r);
	for (const [sede, list] of Object.entries(bySede)) {
		if (list.length < 2) continue;
		const [a, b] = list;
		for (const k of ['granoX', 'granoZ', 'periodoX', 'periodoZ']) {
			const x = a.tela[k], y = b.tela[k];
			if ((x === null) !== (y === null)) { bad.push(`${sede}: la puntada (${k}) solo se mide en una de las dos canchas (${a.cancha} ${x}, ${b.cancha} ${y})`); continue; }
			if (x !== null && Math.abs(x - y) > Math.max(0.04 * Math.max(x, y), RESOLUCION)) bad.push(`${sede}: la puntada (${k}) mide ${x} studs en ${a.cancha} y ${y} en ${b.cancha}`);
		}
		if (!a.tela.tesela || !b.tela.tesela) bad.push(`${sede}: el suelo no lleva una tesela repetida`);
		else if (a.tela.tesela.porStudU !== b.tela.tesela.porStudU || a.tela.tesela.porStudV !== b.tela.tesela.porStudV) bad.push(`${sede}: repeticiones por stud distintas (${a.tela.tesela.porStudU} y ${b.tela.tesela.porStudU})`);
		if (a.pared && b.pared && Math.abs(a.pared.pasoAlmohada - b.pared.pasoAlmohada) / a.pared.pasoAlmohada > 0.02) bad.push(`${sede}: la almohada de la pared mide ${a.pared.pasoAlmohada} y ${b.pared.pasoAlmohada} studs`);
	}
	return bad;
}

const vistas = (HL, HW) => Object.fromEntries(Object.entries(VISTAS).map(([k, fn]) => [k, fn(HL, HW)]));

module.exports = { enPagina, enPaginaPeligro, fallosDeFila, fallosEntreCanchas, vistas, SEDES: ['Playa', 'Nieve', 'Tejado'] };
