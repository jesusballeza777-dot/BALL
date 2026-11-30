// ═══════════════════════════════════════════════════════════════════════════
// [U-11] Prompt 24 «Los del Estante»: los 18 personajes de las láminas (docs/arte/referencias) como MOLDES sobre
// el cuerpo del Blandito (Config.Molds). MAQUETAS PROVISIONALES (PH_): no son arte final.
// Regla de oro (§6.1): del cuello hacia abajo, la misma malla, articulaciones y anclajes que el M-00; la hitbox es
// la misma para todos. Zonas reservadas (frontal del torso y manoplas) siempre con el color del equipo.
// Contrato para el animador (05l_anim_moldes.js): m.moldId, m.moldSpec, m.sec = [{ obj, kind, side, rest }]
// (orejas, cola, flecos, cascabeles, antenas, branquias) y m.appendix = { kind, setOpen(k ∈ [0, 1]) }.
// ═══════════════════════════════════════════════════════════════════════════
const MOLDC = C.Molds, MOLDS = MOLDC.List;
const HEAD_R = 1.06; // radio de la cabeza del molde (cabeza de 2,1 en la hoja de modelo)
function moldSpec(id) {
	const d = MOLDS[id] || MOLDS[MOLDC.Default];
	if (!d.base) return Object.assign({ id }, d);
	return Object.assign({}, MOLDS[d.base], d, { id, baseId: d.base });
}
const parseAcc = (s) => { const [kind, color] = String(s).split(':'); return { kind, color: color || '#ffffff' }; };

// ── Telas (§6.5): texturas de detalle en gris que el color multiplica ───────────────────────────────
const FABRIC = {};
function fabricTex(kind) {
	if (FABRIC[kind]) return FABRIC[kind];
	const t = canvasTex(128, 128, (g, w, h) => {
		g.fillStyle = '#f2f2f2'; g.fillRect(0, 0, w, h);
		const r = lcg(hashStr2(kind));
		if (kind === 'punto') { for (let y = 0; y < h; y += 8) for (let x = 0; x < w; x += 8) { g.fillStyle = `rgba(0,0,0,${0.05 + r() * 0.06})`; g.beginPath(); g.ellipse(x + 2, y + 4, 2.4, 3.6, 0.5, 0, TWO_PI); g.fill(); g.beginPath(); g.ellipse(x + 6, y + 4, 2.4, 3.6, -0.5, 0, TWO_PI); g.fill(); } }
		else if (kind === 'lona') { for (let y = 0; y < h; y += 4) { g.fillStyle = `rgba(0,0,0,${0.04 + r() * 0.05})`; g.fillRect(0, y, w, 2); } for (let x = 0; x < w; x += 4) { g.fillStyle = `rgba(255,255,255,${0.05 + r() * 0.05})`; g.fillRect(x, 0, 2, h); } }
		else if (kind === 'fieltro') { for (let i = 0; i < 900; i++) { g.fillStyle = `rgba(0,0,0,${r() * 0.07})`; g.fillRect(r() * w, r() * h, 2, 2); } }
		else if (kind === 'terciopelo') { const gr = g.createLinearGradient(0, 0, w, h); gr.addColorStop(0, '#ffffff'); gr.addColorStop(0.5, '#dcdcdc'); gr.addColorStop(1, '#f6f6f6'); g.fillStyle = gr; g.fillRect(0, 0, w, h); for (let i = 0; i < 1400; i++) { g.fillStyle = `rgba(0,0,0,${r() * 0.05})`; g.fillRect(r() * w, r() * h, 1, 1); } }
		else if (kind === 'acolchado') { g.strokeStyle = 'rgba(0,0,0,.14)'; g.lineWidth = 2; for (let i = -h; i < w + h; i += 24) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + h, h); g.stroke(); g.beginPath(); g.moveTo(i + h, 0); g.lineTo(i, h); g.stroke(); } }
		else { for (let i = 0; i < 600; i++) { g.fillStyle = `rgba(0,0,0,${r() * 0.05})`; g.fillRect(r() * w, r() * h, 2, 1); } }
	});
	t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(3, 3);
	return (FABRIC[kind] = t);
}
const cloth = (color, kind, o) => lamb(color, Object.assign({ map: fabricTex(kind || 'punto') }, o || {}));

// ── Rostro por molde (§6.6): la misma lámina de 15 expresiones, con el estilo de cada especie ────────
const MOLD_FACES = {};
function moldFaceTexture(kind, blink, code) {
	const key = kind + (blink ? '_b' : '') + code;
	if (MOLD_FACES[key]) return MOLD_FACES[key];
	const [style, muzzle, eyes] = code.slice(5).split('|');
	const base = drawFigFace(kind, blink, eyes || '#1b1626').image;
	return (MOLD_FACES[key] = canvasTex(192, 168, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		if (muzzle && muzzle !== 'none') { g.fillStyle = muzzle; g.beginPath(); g.ellipse(96, 122, 58, 40, 0, 0, TWO_PI); g.fill(); }
		if (style === 'panda') { g.fillStyle = '#26232A'; for (const [x, a] of [[58, 0.5], [134, -0.5]]) { g.beginPath(); g.ellipse(x, 66, 34, 42, a, 0, TWO_PI); g.fill(); } }
		if (style === 'pinguino') { g.fillStyle = '#F4F1EA'; g.beginPath(); g.moveTo(96, 156); g.bezierCurveTo(10, 120, 6, 18, 60, 22); g.quadraticCurveTo(96, 30, 132, 22); g.bezierCurveTo(186, 18, 182, 120, 96, 156); g.fill(); }
		if (style === 'pantalla') {
			g.fillStyle = '#14202C'; g.beginPath(); g.roundRect ? g.roundRect(8, 10, 176, 148, 30) : g.rect(8, 10, 176, 148); g.fill();
			const tmp = document.createElement('canvas'); tmp.width = w; tmp.height = h; const t2 = tmp.getContext('2d');
			t2.drawImage(base, 0, 0); t2.globalCompositeOperation = 'source-in'; t2.fillStyle = eyes || '#43E5F0'; t2.fillRect(0, 0, w, h);
			g.shadowColor = eyes || '#43E5F0'; g.shadowBlur = 8; g.drawImage(tmp, 0, 0); g.shadowBlur = 0;
			return;
		}
		if (style === 'payaso' && (kind === 'alegre' || kind === 'payaso')) {
			for (const x of [58, 134]) { g.fillStyle = '#1b1626'; g.beginPath(); g.arc(x, 62, 26, 0, TWO_PI); g.fill(); g.strokeStyle = '#ffffff'; g.lineWidth = 6; g.beginPath(); g.moveTo(x, 48); g.lineTo(x, 76); g.moveTo(x - 14, 62); g.lineTo(x + 14, 62); g.stroke(); } // [ficha CJ-03] puntada «+»: la «X» ya es el Guiño y se lee como noqueado
			g.fillStyle = 'rgba(240,110,140,.75)'; for (const x of [26, 166]) { g.beginPath(); g.arc(x, 104, 14, 0, TWO_PI); g.fill(); }
			g.fillStyle = '#1b1626'; g.beginPath(); g.moveTo(50, 106); g.quadraticCurveTo(96, 166, 142, 106); g.quadraticCurveTo(96, 132, 50, 106); g.fill();
			g.fillStyle = '#ff6a8a'; g.beginPath(); g.ellipse(96, 138, 18, 9, 0, 0, TWO_PI); g.fill();
			return;
		}
		if (style === 'alien' && kind === 'alegre') {
			for (const [x, a] of [[56, 0.45], [136, -0.45]]) { g.fillStyle = '#14141a'; g.beginPath(); g.ellipse(x, 66, 28, 40, a, 0, TWO_PI); g.fill(); g.fillStyle = '#ffffff'; g.beginPath(); g.ellipse(x - 8, 50, 8, 11, a, 0, TWO_PI); g.fill(); }
			g.strokeStyle = '#1b1626'; g.lineWidth = 6; g.lineCap = 'round'; g.beginPath(); g.moveTo(76, 126); g.quadraticCurveTo(96, 140, 116, 126); g.stroke();
			return;
		}
		g.drawImage(base, 0, 0);
		if (style === 'ninja') { g.fillStyle = '#1E1C24'; g.fillRect(0, 96, w, h - 96); g.strokeStyle = '#8a7ab8'; g.setLineDash([7, 6]); g.lineWidth = 3; g.beginPath(); g.moveTo(0, 100); g.lineTo(w, 100); g.stroke(); g.setLineDash([]); }
		if (style === 'lobo') { g.strokeStyle = '#F28C1E'; g.lineWidth = 5; g.lineJoin = 'round'; g.beginPath(); g.moveTo(16, 92); g.lineTo(30, 100); g.lineTo(20, 108); g.lineTo(34, 116); g.stroke(); } // [§6.12] zigzag en la mejilla en lugar del rayo en la frente
		if (style === 'dragon') { g.fillStyle = '#ffffff'; for (const x of [70, 122]) { g.beginPath(); g.moveTo(x - 7, 116); g.lineTo(x + 7, 116); g.lineTo(x, 134); g.closePath(); g.fill(); } }
	}));
}

// ── Utilidades de construcción ───────────────────────────────────────────────────────────────────────
function facePoint(u, v, r) { const phi = 1.5 * Math.PI - 0.85 + u * 1.7, th = 0.98 + v * 1.45; return new THREE.Vector3(-r * Math.cos(phi) * Math.sin(th), r * Math.cos(th), r * Math.sin(phi) * Math.sin(th)); }
function numberPatchTex(bg, number, patch, ink) {
	return canvasTex(256, 256, (g, w, h) => {
		g.fillStyle = bg; g.fillRect(0, 0, w, h);
		const r = lcg(number + 7); for (let i = 0; i < 600; i++) { g.fillStyle = `rgba(0,0,0,${r() * 0.06})`; g.fillRect(r() * w, r() * h, 2, 2); }
		g.fillStyle = patch || '#F1E4CC'; g.fillRect(78, 54, 100, 92); g.strokeStyle = 'rgba(0,0,0,.35)'; g.setLineDash([6, 5]); g.lineWidth = 3; g.strokeRect(84, 60, 88, 80); g.setLineDash([]);
		g.fillStyle = ink || '#2a1a10'; g.font = '900 74px "Exo 2", Arial Black, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(String(number), 128, 104);
	});
}

// ── Construcción del molde sobre una figura ya hecha (makeFigura) ─────────────────────────────────────
function dressMolde(m, moldId, look) {
	const match = !!(look && look.match), S0 = moldSpec(moldId), M = m.mats, T = C.Teams[m.team];
	// [C-17] En partido, los colores de serie que se confunden con un equipo pasan a su versión neutra (matchColors).
	const S = match && S0.matchColors ? Object.assign({}, S0, S0.matchColors) : S0;
	for (const o of m.moldParts || []) if (o.parent) o.parent.remove(o);
	// Al cambiar de molde (Vestidor), cada malla del cuerpo vuelve a su material, escala y visibilidad de serie.
	if (!m.origMat) { m.origMat = []; m.body.traverse((o) => { if (o.isMesh) m.origMat.push([o, o.material, o.scale.clone(), o.visible]); }); }
	else for (const [o, mat, sc, vis] of m.origMat) { o.material = mat; o.scale.copy(sc); o.visible = vis; }
	m.moldParts = []; m.sec = []; m.appendix = null; m.moldId = moldId; m.moldSpec = S;
	const keep = (o) => { m.moldParts.push(o); return o; };
	const mk = (parent, geo, mat, x, y, z, shadow = true) => { const o = new THREE.Mesh(geo, mat); o.position.set(x || 0, y || 0, z || 0); o.castShadow = shadow; parent.add(o); return o; };
	const furMat = cloth(S.fur, S.id === 'M10' ? 'lona' : S.class === 'Completo' ? 'fieltro' : 'punto');
	const jacketMat = S.jacket ? cloth(S.jacket, S.id === 'M12' ? 'acolchado' : S.id === 'M11' ? 'terciopelo' : 'lona') : null;
	// Cabeza: se oculta la del Blandito genérico y su cara plana; la nueva lleva el lienzo de rostro curvo.
	m.parts.head.visible = false;
	for (const c of m.headG.children) if (c.isMesh && (c.material === M.skin || c.material === m.faceMat)) c.visible = false;
	if (m.hair) m.hair.visible = false;
	const H = keep(new THREE.Group()); m.headG.add(H);
	const robot = S.id === 'M10';
	if (robot) { mk(H, rb(2.1, 1.9, 1.9, 0.42, 4), furMat, 0, 0, 0); }
	else { const hm = mk(H, new THREE.SphereGeometry(HEAD_R, 28, 20), furMat, 0, 0, 0); if (S.species === 'Pinguino') hm.scale.set(1.05, 1.02, 1); }
	// Costura central de la cabeza (§3.16 HeadSeam).
	// La costura va de la frente a la nuca por arriba, sin cruzar la cara.
	const seamG = new THREE.Group(); seamG.rotation.y = Math.PI / 2; H.add(seamG);
	const seam = mk(seamG, new THREE.TorusGeometry(HEAD_R + 0.012, 0.025, 4, 32, Math.PI * 0.95), new THREE.MeshBasicMaterial({ color: '#E8B23A' }), 0, 0, 0, false); seam.rotation.z = 0.62; if (robot) seamG.visible = false;
	// Lienzo de rostro curvo.
	const faceStyle = S.face || 'boton';
	m.eyeColor = 'mold:' + faceStyle + '|' + (S.muzzle && faceStyle !== 'pantalla' ? S.muzzle : 'none') + '|' + (S.eyes || '#1b1626');
	m.baseFace = { risa: 'lengua', lobo: 'picaro', dragon: 'ceno', payaso: 'alegre', ninja: 'ceno' }[faceStyle] || 'alegre';
	m.faceKind = '';
	if (robot) { const fp = mk(H, new THREE.PlaneGeometry(1.7, 1.5), m.faceMat, 0, -0.02, -0.97, false); fp.rotation.y = Math.PI; }
	else mk(H, new THREE.SphereGeometry(HEAD_R + 0.015, 22, 14, 1.5 * Math.PI - 0.85, 1.7, 0.98, 1.45), m.faceMat, 0, 0, 0, false);
	m.faceMat.map = faceTexture(m.baseFace, false, m.eyeColor); m.faceMat.needsUpdate = true;
	// Nariz o pico (3D).
	if (S.species === 'Pinguino') { const bk = mk(H, new THREE.ConeGeometry(0.2, 0.5, 8), lamb(S.beak), 0, 0, 0); bk.position.copy(facePoint(0.5, 0.55, HEAD_R + 0.15)); bk.rotation.x = -Math.PI / 2; }
	else if (S.muzzle && !['Ajolote', 'Alien'].includes(S.species) && faceStyle !== 'pantalla') {
		const nose = mk(H, new THREE.SphereGeometry(S.species === 'Dragon' ? 0.2 : 0.15, 12, 8), lamb(S.nose || (S.species === 'Conejo' || S.species === 'Gato' ? '#E98AA0' : '#1b1626')), 0, 0, 0);
		nose.position.copy(facePoint(0.5, 0.6, HEAD_R + 0.08)); nose.scale.set(1.25, 0.85, 0.8);
		if (S.species === 'Dragon') { const sn = mk(H, new THREE.SphereGeometry(0.5, 16, 10), cloth(S.fur, 'terciopelo'), 0, 0, 0); sn.position.copy(facePoint(0.5, 0.62, HEAD_R - 0.15)); sn.scale.set(1.3, 0.7, 0.9); nose.position.copy(facePoint(0.5, 0.58, HEAD_R + 0.28)); nose.material = lamb('#7a1418'); }
	}
	// Orejas, astas, cuernos, antenas o branquias. Altura ≤ 7,2 y ancho ≤ 3,4 (Molds.Envelope).
	const ears = new THREE.Group(); H.add(ears); m.ears = ears; ears.userData.rule = S.hats || 'Encima';
	const inner = lamb(S.inner || '#E98AA0'), sec = (obj, kind, side) => { m.sec.push({ obj, kind, side, rest: obj.rotation.clone() }); return obj; };
	switch (S.ears) {
		case 'redondas': case 'redondas_oscuras': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.74, 0.8, 0.05); ears.add(p); const e = mk(p, new THREE.SphereGeometry(0.4, 16, 12), S.ears === 'redondas' ? furMat : cloth(S.dark, 'punto'), 0, 0.12, 0); e.scale.set(1, 1, 0.55); const i = mk(p, new THREE.CircleGeometry(0.22, 14), S.ears === 'redondas' ? inner : lamb('#3a363e'), 0, 0.12, -0.2, false); i.rotation.y = Math.PI; sec(p, 'oreja', s); } break;
		case 'largas': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.42, 0.78, 0.08); p.rotation.z = -s * 0.12; ears.add(p); mk(p, rb(0.52, 1.45, 0.24, 0.24, 4), furMat, 0, 0.72, 0); const i = mk(p, rb(0.3, 1.1, 0.05, 0.14, 3), inner, 0, 0.7, -0.13, false); p.rotation.x = 0.26; i.castShadow = false; sec(p, 'oreja', s); } break; // orejas ≤ 7,2 studs (ficha M-03: más cortas e inclinadas 15°)
		case 'puntiagudas': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.6, 0.78, 0.08); p.rotation.z = -s * 0.32; ears.add(p); const e = mk(p, new THREE.ConeGeometry(0.42, 0.9, 4), furMat, 0, 0.38, 0); e.scale.set(1, 1, 0.45); e.rotation.y = Math.PI / 4; const i = mk(p, new THREE.ConeGeometry(0.24, 0.55, 3), inner, 0, 0.32, -0.12, false); i.scale.set(1, 1, 0.3); sec(p, 'oreja', s); } break;
		case 'branquias': for (const s of [-1, 1]) for (let k = 0; k < 3; k++) { const p = new THREE.Group(); p.position.set(s * 0.92, 0.55 - k * 0.42, 0.1); p.rotation.z = -s * (0.75 - k * 0.45); ears.add(p); const e = mk(p, new THREE.ConeGeometry(0.2, 0.72, 6), inner, s * 0.0, 0.32, 0); e.scale.set(1, 1, 0.5); for (let f = 0; f < 3; f++) { const fr = mk(p, new THREE.SphereGeometry(0.11, 6, 5), lamb(S.inner), (f - 1) * 0.12, 0.2 + f * 0.16, 0); fr.scale.set(0.8, 1, 0.5); } sec(p, 'branquia', s); } break;
		case 'astas': for (const s of [-1, 1]) { const ant = lamb(S.antler), p = new THREE.Group(); p.position.set(s * 0.45, 0.85, 0.05); ears.add(p); const t = mk(p, new THREE.CylinderGeometry(0.08, 0.11, 1.2, 6), ant, s * 0.18, 0.55, 0); t.rotation.z = -s * 0.32; for (const [y, x, l, a] of [[0.55, 0.42, 0.55, 0.9], [0.95, 0.56, 0.5, 0.5], [0.3, 0.0, 0.45, -0.2]]) { const b = mk(p, new THREE.CylinderGeometry(0.06, 0.08, l, 6), ant, s * x, y + 0.2, 0); b.rotation.z = -s * a; } const e = mk(p, new THREE.ConeGeometry(0.2, 0.45, 6), furMat, s * 0.55, -0.15, 0); e.rotation.z = -s * 1.3; e.scale.set(1, 1, 0.5); sec(p, 'antena', s); } break;
		case 'cuernos': for (const s of [-1, 1]) { const g2 = lamb(S.inner), p = new THREE.Group(); p.position.set(s * 0.55, 0.8, 0.15); ears.add(p); const h = mk(p, new THREE.ConeGeometry(0.2, 0.85, 10), g2, 0, 0.35, 0); h.rotation.set(0.45, 0, -s * 0.2); for (let k = 0; k < 3; k++) { const sp = mk(H, new THREE.ConeGeometry(0.13, 0.38, 5), g2, s * (0.95 - k * 0.05), 0.35 - k * 0.32, 0.25); sp.rotation.z = -s * 1.35; } } break;
		case 'antenas': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.42, 0.9, 0); ears.add(p); const st = mk(p, new THREE.CylinderGeometry(0.06, 0.07, 1.05, 6), furMat, s * 0.12, 0.5, 0); st.rotation.z = -s * 0.22; mk(p, new THREE.SphereGeometry(0.2, 12, 10), furMat, s * 0.25, 1.06, 0); sec(p, 'antena', s); } break;
		case 'auriculares': for (const s of [-1, 1]) { const c = mk(ears, new THREE.CylinderGeometry(0.42, 0.42, 0.28, 18), cloth('#2E5DB0', 'lona'), s * 1.1, 0.05, 0); c.rotation.z = Math.PI / 2; mk(ears, new THREE.CylinderGeometry(0.26, 0.26, 0.05, 14), lamb('#43E5F0', { emissive: '#43E5F0', emissiveIntensity: 0.35 }), s * 1.26, 0.05, 0).rotation.z = Math.PI / 2; } { const p = new THREE.Group(); p.position.set(0, 0.95, 0); ears.add(p); mk(p, new THREE.CylinderGeometry(0.06, 0.06, 0.7, 6), lamb('#8a8e98'), 0, 0.35, 0); const st = mk(p, new THREE.OctahedronGeometry(0.26, 0), lamb(S.antenna), 0, 0.85, 0); st.scale.set(1, 1, 0.5); sec(p, 'antena', 0); } break;
		default: break;
	}
	// Melena del lobo y capucha del ajolote.
	if (S.frost) for (let k = 0; k < 7; k++) { const a = (k / 7) * TWO_PI, rr = 0.55 + (k % 2) * 0.25; mk(H, new THREE.OctahedronGeometry(0.17, 0), lamb(S.frost), Math.cos(a) * rr, 0.9 - (k % 2) * 0.2, Math.sin(a) * rr * 0.8 + 0.15, false); } // [C-27] escarcha en el pelo de Colmillo de Hielo
	if (S.mane) { const light = cloth(S.muzzle, 'punto'); for (const s of [-1, 1]) for (let k = 0; k < 3; k++) { const t = mk(H, new THREE.ConeGeometry(0.28, 0.75, 5), k === 0 ? light : furMat, s * 0.98, 0.15 - k * 0.32, 0.12 + k * 0.12); t.rotation.z = -s * (1.25 + k * 0.15); t.scale.set(1, 1, 0.5); } for (let k = 0; k < 4; k++) { const t = mk(H, new THREE.ConeGeometry(0.3, 0.8, 5), furMat, (k - 1.5) * 0.4, 0.55 - Math.abs(k - 1.5) * 0.15, 0.95); t.rotation.x = 1.35; t.scale.set(1, 1, 0.5); } }
	if (S.hood) { const hd = mk(H, new THREE.SphereGeometry(HEAD_R + 0.12, 20, 14, 0, TWO_PI, Math.PI * 0.55, Math.PI * 0.45), cloth(S.hood, 'punto'), 0, -0.05, 0.25); hd.rotation.x = -0.35; hd.material.side = THREE.DoubleSide; }
	// Cuerpo: chaqueta (costados, hombros y mangas), frontal del equipo con solapas, espalda con el número en su etiqueta.
	const num = look && look.number !== undefined ? look.number : 10;
	if (jacketMat) {
		M.jersey.color.set(S.jacket); M.jersey.map = jacketMat.map; M.jersey.needsUpdate = true;
		M.jerseyB.map = numberPatchTex(S.jacket, num, S.trim || '#F1E4CC', '#2a1a10'); M.jerseyB.needsUpdate = true;
		const lapel = cloth(S.trim || S.jacket, 'lona');
		for (const s of [-1, 1]) { const l = mk(m.j.waist, new THREE.BoxGeometry(MOLDC.LapelWidth, 1.26, 0.08), lapel, s * (1.1 - MOLDC.LapelWidth / 2), 0.62, -0.77); keep(l); }
	} else { M.jersey.color.set(T.color); M.jersey.map = null; M.jersey.needsUpdate = true; }
	M.skin.color.set(S.fur); M.skin.map = furMat.map; M.skin.needsUpdate = true;
	const armMat = cloth(S.arms || S.jacket || S.fur, S.jacket ? 'lona' : 'punto');
	for (const side of ['L', 'R']) for (const c of m.j['el' + side].children) if (c.isMesh && c.material === M.skin) c.material = armMat;
	M.shorts.color.set(S.pants); M.shorts.map = fabricTex('lona'); M.shorts.emissiveIntensity = 0; M.shorts.needsUpdate = true;
	M.sock.color.set(S.legs); M.sock.map = fabricTex('punto'); M.sock.needsUpdate = true;
	M.boot.color.set(S.boots); M.boot.emissiveIntensity = 0; M.sole.color.set(S.bootsToe || '#F1E4CC');
	if (S.stripe) for (const s of [-1, 1]) keep(mk(m.j['hip' + (s < 0 ? 'L' : 'R')], new THREE.BoxGeometry(0.06, 0.8, 0.3), lamb(S.stripe), s * 0.42, -0.38, 0));
	if (S.jacket2) { const r2 = cloth(S.jacket2, 'lona'); for (const [j, mat] of [['shR', M.jersey], ['hipR', M.shorts]]) for (const c of m.j[j].children) if (c.isMesh && c.material === mat) c.material = r2; } // bicolor sin tocar el frontal del equipo
	// Pingüino (cuerpo completo): aletas como manoplas aplanadas del color del equipo, cuerpo más redondo.
	if (S.class === 'Completo') { for (const side of ['L', 'R']) for (const c of m.j['el' + side].children) if (c.isMesh && c.material === M.glove) c.scale.set(0.75, 1.25, 0.4); M.jersey.color.set(S.fur); M.jersey.map = furMat.map; M.jerseyB.map = numberPatchTex(S.fur, num, '#F4F1EA', '#1b1626'); M.jerseyB.needsUpdate = true; }
	// Cola (≤ 1 stud por detrás de la espalda).
	const tailRoot = keep(new THREE.Group()); tailRoot.position.set(0, 0.1, 0.72); m.j.hips.add(tailRoot);
	const tcol = S.tail2 ? cloth(S.tail2, 'punto') : furMat;
	switch (S.tail) {
		case 'bola': mk(tailRoot, new THREE.SphereGeometry(0.3, 12, 10), furMat, 0, 0, 0.18); break;
		case 'bola_oscura': mk(tailRoot, new THREE.SphereGeometry(0.28, 12, 10), cloth(S.dark, 'punto'), 0, 0, 0.16); break;
		case 'pompon': mk(tailRoot, new THREE.SphereGeometry(0.4, 12, 10), cloth(S.muzzle, 'fieltro'), 0, 0, 0.25); break;
		case 'rayada': for (let k = 0; k < 6; k++) { const a = k * 0.28; mk(tailRoot, new THREE.SphereGeometry(0.22 - k * 0.012, 10, 8), k % 2 ? tcol : furMat, 0, Math.sin(a) * 1.1, 0.15 + (1 - Math.cos(a)) * 0.55 + k * 0.05); } break;
		case 'tupida': for (let k = 0; k < 5; k++) { const c = mk(tailRoot, new THREE.ConeGeometry(0.3 - k * 0.02, 0.9, 6), k % 2 ? tcol : furMat, (k - 2) * 0.08, 0.35 + k * 0.18, 0.4 + k * 0.08); c.rotation.x = 0.9 - k * 0.12; c.scale.set(1, 1, 0.6); } break;
		case 'dragon': { for (let k = 0; k < 5; k++) { const r0 = 0.32 - k * 0.05, a = k * 0.42; mk(tailRoot, new THREE.SphereGeometry(r0, 10, 8), cloth(S.fur, 'terciopelo'), Math.sin(a) * 0.5, 0.05 + k * 0.12, 0.25 + Math.cos(a) * 0.12 + k * 0.1); const sp = mk(tailRoot, new THREE.ConeGeometry(0.1, 0.28, 4), lamb(S.inner), Math.sin(a) * 0.5, 0.05 + k * 0.12 + r0, 0.25 + k * 0.1); sp.scale.set(1, 1, 0.5); } break; }
		case 'pinguino': { const c = mk(tailRoot, new THREE.ConeGeometry(0.4, 0.5, 3), furMat, 0, -0.2, 0.1); c.rotation.x = 2.2; break; }
		default: break;
	}
	if (tailRoot.children.length) sec(tailRoot, 'cola', 0);
	// Apéndice mayor (§6.7): plegado en el juego activo, desplegado en entrada, gol, celebración y Vestidor.
	if (S.appendix === 'caparazon') {
		const shell = keep(new THREE.Group()); shell.position.set(0, 0.72, 0.78); m.j.waist.add(shell);
		const sh = mk(shell, new THREE.SphereGeometry(1.15, 20, 12, 0, TWO_PI, 0, Math.PI / 2), cloth(S.shell, 'fieltro'), 0, 0, 0); sh.rotation.x = Math.PI / 2; sh.scale.set(1.05, 1.15, 0.85);
		const r2 = lcg(7); for (let k = 0; k < 6; k++) { const a = k / 6 * TWO_PI, rr = k ? 0.55 : 0; const pl = mk(shell, new THREE.CylinderGeometry(0.3, 0.3, 0.06, 6), cloth(S.shell2, 'fieltro'), Math.cos(a) * rr * (k ? 1 : 0), Math.sin(a) * rr * (k ? 1 : 0) + 0.05, 0.92 + r2() * 0.02); pl.rotation.x = Math.PI / 2; }
		const pat = mk(shell, new THREE.PlaneGeometry(0.72, 0.62), new THREE.MeshBasicMaterial({ map: numberPatchTex('#F1E4CC', num, '#F1E4CC', '#2a1a10') }), 0, -0.45, 0.88, false); void pat; // número en parche cosido (QA-56)
		m.appendix = { kind: 'caparazon', setOpen() {} };
	}
	if (S.appendix === 'alas') {
		const wingMat = cloth(S.wing, 'terciopelo', { side: THREE.DoubleSide });
		const wings = [];
		for (const s of [-1, 1]) {
			const p = keep(new THREE.Group()); p.position.set(s * 0.38, 1.0, 0.8); m.j.waist.add(p);
			const shp = new THREE.Shape(); shp.moveTo(0, 0); shp.lineTo(2.4, 0.9); shp.lineTo(2.0, -0.2); shp.lineTo(1.6, -0.6); shp.lineTo(1.1, -0.4); shp.lineTo(0.6, -0.9); shp.lineTo(0.2, -0.5); shp.closePath();
			const w = mk(p, new THREE.ShapeGeometry(shp), wingMat, 0, 0, 0); w.scale.x = s;
			for (const [x, y] of [[2.4, 0.9], [1.6, -0.6], [0.6, -0.9]]) { const rib = mk(p, new THREE.CylinderGeometry(0.035, 0.05, Math.hypot(x, y), 5), lamb(S.gold), s * x / 2, y / 2, 0.01); rib.rotation.z = Math.atan2(y, s * x) - Math.PI / 2; }
			wings.push({ p, s });
		}
		const setOpen = (k) => { for (const { p, s } of wings) { p.rotation.set(0, -s * lerp(1.35, 0.35, k), s * lerp(0.15, -0.2, k)); p.scale.setScalar(lerp(0.55, 1, k)); } };
		setOpen(0); m.appendix = { kind: 'alas', setOpen, open: 0 };
		const patch = keep(mk(m.j.waist, new THREE.PlaneGeometry(0.62, 0.55), new THREE.MeshBasicMaterial({ map: numberPatchTex(S.jacket, num, S.gold, '#5a1010') }), 0, 0.62, 0.79, false)); patch.rotation.y = 0;
	}
	if (S.appendix === 'capa') {
		const capeG = keep(new THREE.Group()); capeG.position.set(0, 1.22, 0.78); m.j.waist.add(capeG);
		const capeTex = canvasTex(256, 256, (g, w, h) => { g.fillStyle = S.cape; g.fillRect(0, 0, w, h); g.fillStyle = S.gold; for (let i = 0; i < 9; i++) { const x = 30 + (i % 3) * 95, y = 50 + Math.floor(i / 3) * 70; g.beginPath(); for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? 7 : 16; g.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); } g.fill(); } g.fillRect(0, h - 18, w, 18); });
		const cape = mk(capeG, new THREE.PlaneGeometry(2.5, 3.0, 1, 6), lamb('#ffffff', { map: capeTex, side: THREE.DoubleSide }), 0, -1.5, 0.05); cape.rotation.x = 0.1;
		const cordWings = [];
		for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.6, 0.0, 0.1); capeG.add(p); for (let k = 0; k < 3; k++) { const t = mk(p, new THREE.TorusGeometry(0.42 + k * 0.18, 0.06, 6, 18, Math.PI), lamb(S.gold), s * (0.4 + k * 0.15), -k * 0.12, 0); t.rotation.z = s > 0 ? -0.2 : Math.PI + 0.2; const st = mk(p, new THREE.OctahedronGeometry(0.13, 0), lamb(S.gold), s * (0.85 + k * 0.4), -0.3 - k * 0.15, 0); st.scale.set(1, 1, 0.5); sec(st, 'cascabel', s); } cordWings.push({ p, s }); }
		const setOpen = (k) => { cape.scale.y = lerp(0.42, 1, k); cape.position.y = -1.5 * cape.scale.y; for (const { p, s } of cordWings) { p.scale.setScalar(lerp(0.5, 1, k)); p.rotation.y = -s * lerp(0.9, 0.1, k); } };
		setOpen(0); m.appendix = { kind: 'capa', setOpen, open: 0 };
		const patch = mk(capeG, new THREE.PlaneGeometry(0.62, 0.55), new THREE.MeshBasicMaterial({ map: numberPatchTex(S.cape, num, '#F1E4CC', '#5a1010') }), 0, -0.55, 0.12, false); void patch; // número sobre la capa (QA-56)
	}
	// Look de serie (accesorios): como máximo MatchAccessories en partido, contando los del jugador.
	const own = (look && look.ownAcc) || 0;
	const accs = (Array.isArray(S.acc) ? S.acc : []).map(parseAcc).slice(0, match ? Math.max(0, MOLDC.MatchAccessories - own) : 99);
	for (const a of accs) buildMoldAcc(m, S, a, match, keep, mk, sec);
	// Brazalete del equipo (zona reservada) en el brazo izquierdo.
	keep(mk(m.j.shL, new THREE.CylinderGeometry(0.31, 0.31, 0.16, 14), lamb(T.light || T.color), 0, -0.62, 0));
	// Contorno de tinta para las piezas nuevas.
	if (!LOW_END || !m.isBot) for (const o of m.moldParts) inkOutline(o, 1.06);
}

// Accesorios del look de serie (§5.1). match = versión de partido (variantes estrechas, ≤ 0,3 studs).
function buildMoldAcc(m, S, a, match, keep, mk, sec) {
	let col = a.color; const H = m.headG;
	switch (a.kind) {
		case 'bufanda': { const g = keep(new THREE.Group()); m.j.neck.add(g); const t = mk(g, new THREE.TorusGeometry(0.62, 0.2, 8, 20), cloth(col, 'punto'), 0, 0.05, 0); t.rotation.x = Math.PI / 2; const tail = mk(g, rb(0.3, match ? 0.5 : 1.0, 0.1, 0.08, 2), cloth(col, 'punto'), 0.62, match ? -0.35 : -0.6, -0.62); sec(tail, 'fleco', 1); break; }
		case 'bandolera': { const g = keep(new THREE.Group()); m.j.waist.add(g); const st = mk(g, new THREE.BoxGeometry(0.16, 2.0, 0.06), cloth(col, 'lona'), 0, 0.6, 0.79); st.rotation.z = 0.62; mk(g, rb(0.5, 0.42, 0.28, 0.08, 2), cloth(col, 'lona'), 1.05, -0.05, 0.3); break; } // por la espalda: no tapa el frontal (§6.4)
		case 'cascos_balon': { const g = keep(new THREE.Group()); H.add(g); const band = mk(g, new THREE.TorusGeometry(1.12, 0.07, 6, 24, Math.PI), lamb('#3a3640'), 0, 0.05, 0); band.rotation.y = Math.PI / 2; for (const s of [-1, 1]) { const c = mk(g, new THREE.SphereGeometry(0.42, 14, 10), lamb('#F2EDE2', { map: ballSkin('trapo') }), s * 1.12, 0.0, 0); c.scale.set(0.6, 1, 1); } break; }
		case 'munequeras': for (const side of ['L', 'R']) keep(mk(m.j['el' + side], new THREE.TorusGeometry(0.27, 0.09, 6, 14), cloth(col, 'punto'), 0, -0.72, 0)).rotation.x = Math.PI / 2; break;
		case 'gafas_aviador': case 'gafa_una': { /* [C-20] el conejo lleva una sola lente: las de aviador de dos lentes se repetían en cuatro moldes */ const g = keep(new THREE.Group()); H.add(g); const band = mk(g, new THREE.TorusGeometry(HEAD_R + 0.03, 0.09, 6, 28), cloth('#4a2e1c', 'lona'), 0, 0.45, 0); band.rotation.x = Math.PI / 2 - 0.12; for (const s of a.kind === 'gafa_una' ? [1] : [-1, 1]) { const p = facePoint(s < 0 ? 0.3 : 0.7, -0.08, HEAD_R + 0.12); const ring = mk(g, new THREE.TorusGeometry(0.27, 0.09, 8, 18), lamb(col), p.x, p.y, p.z); ring.lookAt(p.x * 3, p.y * 3, p.z * 3); const lens = mk(g, new THREE.CircleGeometry(0.22, 16), new THREE.MeshPhongMaterial({ color: S.id === 'M04' ? '#7a5cff' : '#3a3a44', shininess: 120, specular: '#ffffff', transparent: true, opacity: 0.85 }), p.x * 1.01, p.y * 1.01, p.z * 1.01); lens.lookAt(p.x * 3, p.y * 3, p.z * 3); } break; }
		case 'gorro_pompon': { const g = keep(new THREE.Group()); H.add(g); mk(g, new THREE.SphereGeometry(HEAD_R + 0.08, 20, 10, 0, TWO_PI, 0, Math.PI / 2), cloth(col, 'punto'), 0, 0.15, 0); const r = mk(g, new THREE.TorusGeometry(HEAD_R + 0.05, 0.16, 8, 24), cloth(col, 'punto'), 0, 0.18, 0); r.rotation.x = Math.PI / 2; const pp = mk(g, new THREE.SphereGeometry(0.34, 12, 10), cloth(col, 'fieltro'), 0, 1.35, 0); sec(pp, 'cascabel', 0); break; }
		case 'panuelo': { const g = keep(new THREE.Group()); m.j.neck.add(g); const t = mk(g, new THREE.TorusGeometry(0.58, 0.13, 6, 18), cloth(col, 'lona'), 0, 0.05, 0); t.rotation.x = Math.PI / 2; const tri = mk(g, new THREE.ConeGeometry(0.32, 0.5, 3), cloth(col, 'lona'), 0, -0.3, -0.56); tri.rotation.x = Math.PI; tri.scale.set(1, 1, 0.3); break; }
		case 'cinturon_estrella': { const g = keep(new THREE.Group()); m.j.hips.add(g); const b = mk(g, new THREE.TorusGeometry(1.05, 0.1, 6, 24), cloth(col, 'lona'), 0, 0.55, 0); b.rotation.x = Math.PI / 2; b.scale.set(1, 0.72, 1); const s = mk(g, new THREE.CylinderGeometry(0.2, 0.2, 0.08, 10), lamb('#E8A93A'), 0, 0.55, -0.78); s.rotation.x = Math.PI / 2; break; }
		case 'corona_terciopelo': { const g = keep(new THREE.Group()); g.position.y = 0.88; H.add(g); mk(g, new THREE.CylinderGeometry(0.62, 0.66, 0.26, 18), lamb('#E8B23A'), 0, 0, 0); for (let k = 0; k < 5; k++) { const a = k / 5 * TWO_PI; mk(g, new THREE.SphereGeometry(0.26, 10, 8), cloth(col, 'terciopelo'), Math.cos(a) * 0.38, 0.3, Math.sin(a) * 0.38); } const st = mk(g, new THREE.OctahedronGeometry(0.2, 0), lamb('#E8B23A'), 0, 0.12, -0.66); st.scale.set(1, 1, 0.4); break; } // terciopelo granate: distinta de la «Corona de Cartón» (C-12)
		case 'cuello_cristal': { const g = keep(new THREE.Group()); m.j.neck.add(g); const k2 = match ? 0.55 : 1; for (let k = 0; k < 9; k++) { const a = Math.PI * (0.15 + k / 8 * 0.7) + Math.PI; const c = mk(g, new THREE.OctahedronGeometry(0.22 * k2, 0), lamb(col, { emissive: match ? '#000000' : col, emissiveIntensity: 0.25, transparent: true, opacity: 0.9 }), Math.cos(a) * 0.72, 0.15, -Math.sin(a) * 0.72 * -1); c.scale.set(0.6, 1.4, 0.6); c.rotation.z = Math.cos(a) * 0.8; } break; }
		case 'tricornio': { const g = keep(new THREE.Group()); g.position.y = 0.72; H.add(g); const k2 = match ? 0.82 : 1; mk(g, new THREE.SphereGeometry(0.95, 18, 8, 0, TWO_PI, 0, Math.PI / 2), cloth(col, 'fieltro'), 0, 0.05, 0); const brim = mk(g, new THREE.CylinderGeometry(1.45 * k2, 1.45 * k2, 0.14, 3), cloth(col, 'fieltro'), 0, 0.12, 0); brim.rotation.y = Math.PI / 6; const trim = mk(g, new THREE.TorusGeometry(1.45 * k2 * 0.55, 0.06, 4, 3), lamb('#D9A23A'), 0, 0.2, 0); trim.rotation.x = Math.PI / 2; /* botón con agujas cruzadas en vez de calavera (ficha CJ-01, DOC 13: nunca violencia) */ const sk = mk(g, new THREE.CircleGeometry(0.2, 14), lamb('#D9A23A'), 0, 0.5, -0.92, false); sk.rotation.y = Math.PI; for (const [hx, hy] of [[-0.06, 0.06], [0.06, 0.06], [-0.06, -0.06], [0.06, -0.06]]) { const h = mk(g, new THREE.CircleGeometry(0.03, 6), lamb('#2B2622'), hx, 0.5 + hy, -0.93, false); h.rotation.y = Math.PI; } for (const s of [-1, 1]) { const n = mk(g, new THREE.CylinderGeometry(0.018, 0.018, 0.62, 4), lamb('#C9CED6'), 0, 0.5, -0.94, false); n.rotation.z = s * 0.8; } break; }
		case 'panuelo_cabeza': { const g = keep(new THREE.Group()); H.add(g); const t = mk(g, new THREE.TorusGeometry(HEAD_R + 0.02, 0.12, 6, 28), cloth(col, 'lona'), 0, 0.42, 0); t.rotation.x = Math.PI / 2 - 0.15; for (const s of [0.4, -0.4]) { const k = mk(g, new THREE.ConeGeometry(0.16, 0.5, 4), cloth(col, 'lona'), 1.02, 0.3, 0.25 + s * 0.3); k.rotation.z = -1.2 + s; sec(k, 'fleco', 1); } break; }
		case 'parche': { const g = keep(new THREE.Group()); H.add(g); const p = facePoint(0.7, 0.38, HEAD_R + 0.03); const d = mk(g, new THREE.CircleGeometry(0.3, 14), lamb(col), p.x, p.y, p.z, false); d.lookAt(p.x * 3, p.y * 3, p.z * 3); const st = mk(g, new THREE.TorusGeometry(HEAD_R + 0.025, 0.035, 4, 28), lamb(col), 0, 0.28, 0); st.rotation.set(Math.PI / 2 - 0.5, 0.4, 0); break; }
		case 'capucha_ninja': { const g = keep(new THREE.Group()); H.add(g); const hd = mk(g, new THREE.SphereGeometry(HEAD_R + 0.08, 22, 16, 1.5 * Math.PI + 0.95, TWO_PI - 1.9, 0, Math.PI * 0.82), cloth(col, 'lona', { side: THREE.DoubleSide }), 0, 0, 0); hd.castShadow = false; break; } // sin contorno: el casco invertido de una esfera abierta tapaba la cara
		case 'faja': { const g = keep(new THREE.Group()); m.j.hips.add(g); const b = mk(g, new THREE.TorusGeometry(1.06, 0.16, 6, 24), cloth(col, 'lona'), 0, 0.5, 0); b.rotation.x = Math.PI / 2; b.scale.set(1, 0.72, 1); const k = mk(g, new THREE.SphereGeometry(0.2, 8, 6), cloth(col, 'lona'), 0.75, 0.45, -0.5); void k; break; }
		case 'gorro_bufon': { const g = keep(new THREE.Group()); H.add(g); mk(g, new THREE.SphereGeometry(HEAD_R + 0.08, 20, 10, 0, TWO_PI, 0, Math.PI / 2), cloth(col, 'lona'), 0, 0.15, 0); const k2 = match ? 0.8 : 1; for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.45, 0.9, 0); g.add(p); const horn = mk(p, new THREE.ConeGeometry(0.42, 1.5 * k2, 10), cloth(s < 0 ? col : '#C0222C', 'lona'), s * 0.55 * k2, 0.35, 0); horn.rotation.z = -s * 1.05; const bell = mk(p, new THREE.SphereGeometry(0.2, 10, 8), lamb('#F2C14E'), s * 1.15 * k2, 0.0, 0); sec(bell, 'cascabel', s); } const band = mk(g, new THREE.TorusGeometry(HEAD_R + 0.05, 0.14, 6, 24), cloth('#6A2FA0', 'lona'), 0, 0.2, 0); band.rotation.x = Math.PI / 2; break; }
		case 'gorguera': { const g = keep(new THREE.Group()); m.j.neck.add(g); if (match) col = '#F1E6D0'; /* [ficha CJ-03] en partido, crudo: el azul se confunde con Cielo */ for (let k = 0; k < 10; k++) { const a = k / 10 * TWO_PI; const c = mk(g, new THREE.ConeGeometry(0.2, 0.42, 3), cloth(col, 'fieltro'), Math.cos(a) * 0.62, 0.05, Math.sin(a) * 0.62); c.rotation.set(0, -a, Math.PI / 2); } break; }
		default: break;
	}
}

// ── Catálogo de la vista previa: los 18 personajes de las láminas (economía pendiente: todos disponibles) ──
const MOLD_FIGS = MOLDC.Order.map((id) => { const S = moldSpec(id); return { id: 'm_' + id.toLowerCase(), mold: id, name: S.name, species: S.species || (S.baseId ? moldSpec(S.baseId).species || 'Blandito' : 'Blandito'), cls: S.class, collection: S.collection, refs: S.refs }; });
