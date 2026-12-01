// ═══════════════════════════════════════════════════════════════════════════
// [U-11] Prompt 24 «Los del Estante»: los 18 personajes de las láminas (docs/arte/referencias) como MOLDES sobre
// el cuerpo del Blandito (Config.Molds). MAQUETAS PROVISIONALES (PH_): no son arte final.
// Regla de oro (§6.1): del cuello hacia abajo, la misma malla, articulaciones y anclajes que el M-00; la hitbox es
// la misma para todos. Zonas reservadas (frontal del torso, manoplas y brazalete): en partido (look.match) llevan el
// equipo; fuera del partido (Vestidor, tarjetas, escaparate) se ven como en la lámina (front, gloves).
// [C-17] En partido, los colores de serie que se confunden con un equipo pasan a su versión neutra (matchColors,
// matchAcc; regla y prueba en Logic/MoldRules + moldes.spec). [C-33] El pantalón y las botas del catálogo mandan sobre
// los de serie del molde; los de salida, no.
// Contrato para el animador (05l_anim_moldes.js): m.moldId, m.moldSpec, m.sec = [{ obj, kind, side, rest }]
// (orejas, cola, flecos, cascabeles, antenas, branquias) y m.appendix = { kind, setOpen(k ∈ [0, 1]) }.
// ═══════════════════════════════════════════════════════════════════════════
const MOLDC = C.Molds, MOLDS = MOLDC.List;
const HEAD_R = 1.06; // radio de la cabeza del molde (cabeza de 2,1 en la hoja de modelo)
// Datos de un molde con su herencia (igual que MoldRules.spec): las versiones de partido se heredan campo a campo y la
// del base deja de valer para los colores que la variante redefine.
function moldSpec(id) {
	const d = MOLDS[id] || MOLDS[MOLDC.Default];
	if (!d.base) return Object.assign({ id }, d);
	const B = MOLDS[d.base], out = Object.assign({}, B, d, { id, baseId: d.base });
	for (const key of ['matchColors', 'matchAcc']) {
		const mg = {};
		for (const k in B[key] || {}) if (d[k] === undefined) mg[k] = B[key][k];
		Object.assign(mg, d[key] || {});
		out[key] = Object.keys(mg).length ? mg : undefined;
	}
	return out;
}
// Accesorio «tipo:#color»; en partido, la versión neutra de matchAcc (C-17).
const parseAcc = (s, S, match) => { const [kind, color] = String(s).split(':'); const mc = match && S && S.matchAcc && S.matchAcc[kind]; return { kind, color: mc || color || '#ffffff' }; };

// ── Color: contraste WCAG y tinta del número (MoldRules.inkFor) ─────────────────────────────────────
const lin01 = (u) => (u <= 0.04045 ? u / 12.92 : Math.pow((u + 0.055) / 1.055, 2.4));
const lumOf = (hex) => { const c = new THREE.Color(hex); return 0.2126 * lin01(c.r) + 0.7152 * lin01(c.g) + 0.0722 * lin01(c.b); }; // THREE.Color guarda sRGB en r, g, b (r128)
const contrastOf = (a, b) => { const la = lumOf(a), lb = lumOf(b); return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05); };
const inkFor = (bg) => { const I = MOLDC.NumberInk; return contrastOf(bg, I.dark) >= contrastOf(bg, I.light) ? I.dark : I.light; };
// [C-33] ¿Quién manda en el pantalón o las botas? (MoldRules.kitOwner)
const kitOwner = (equipped, starter) => (!equipped || equipped === starter ? 'Molde' : 'Jugador');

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
	const [style, muzzle, eyes, mark, extra] = code.slice(5).split('|');
	if (style === 'cosida') { const x = (extra || '').split(','); return (MOLD_FACES[key] = b4dFaceTex(kind, blink, { eyes: eyes || '#1B1512', thread: x[0] || '#D9A531', dark: x[1] || '#30251F', patch: x[2] || x[0] || '#D9A531', patchBack: x[3] || '', brow: x[4] === '1', cream: x[5] || '#F1E4CC', bear: x[6] === '1', bold: x[7] === '1', marks: x[8] === '1' })); } // [B4D] rostro bordado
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
		if (style === 'lobo' && mark) { g.strokeStyle = mark; g.lineWidth = 5; g.lineJoin = 'round'; g.beginPath(); g.moveTo(16, 92); g.lineTo(30, 100); g.lineTo(20, 108); g.lineTo(34, 116); g.stroke(); } // [§6.12] zigzag en la mejilla (markColor; en partido, su versión neutra)
		if (style === 'dragon') { g.fillStyle = '#ffffff'; for (const x of [70, 122]) { g.beginPath(); g.moveTo(x - 7, 116); g.lineTo(x + 7, 116); g.lineTo(x, 134); g.closePath(); g.fill(); } }
	}));
}

// ── Utilidades de construcción ───────────────────────────────────────────────────────────────────────
function facePoint(u, v, r) { const phi = 1.5 * Math.PI - 0.85 + u * 1.7, th = 0.98 + v * 1.45; return new THREE.Vector3(-r * Math.cos(phi) * Math.sin(th), r * Math.cos(th), r * Math.sin(phi) * Math.sin(th)); }
// Orienta una pieza plana (normal +Z) hacia fuera desde el centro de la cabeza. (lookAt usa coordenadas del mundo: con la
// figura fuera del origen, las gafas y el parche salían girados y sobresalían 0,47.)
const OUT_Z = new THREE.Vector3(0, 0, 1);
const faceOut = (o, p) => { o.quaternion.setFromUnitVectors(OUT_Z, p.clone().normalize()); return o; };
const starPath = (g, x, y, r, a0) => { g.beginPath(); for (let k = 0; k < 10; k++) { const a = (a0 || -Math.PI / 2) + k * Math.PI / 5, rr = k % 2 ? r * 0.45 : r; g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); } g.closePath(); };
const stitch = (g, color, w, dash) => { g.strokeStyle = color; g.lineWidth = w || 3; g.setLineDash(dash || [7, 5]); g.stroke(); g.setLineDash([]); };
const noise = (g, w, h, seed, a) => { const r = lcg(seed); for (let i = 0; i < 600; i++) { g.fillStyle = `rgba(0,0,0,${r() * (a || 0.06)})`; g.fillRect(r() * w, r() * h, 2, 2); } };
// Número que cabe en su caja (fuente entre comillas: «Exo 2» sin comillas invalida la fuente y el número sale diminuto).
function drawNumber(g, number, cx, cy, boxW, boxH, ink) {
	let size = Math.round(boxH * 0.86);
	g.font = `900 ${size}px "Exo 2", "Arial Black", sans-serif`;
	const tw = g.measureText(String(number)).width;
	if (tw > boxW * 0.82) { size = Math.floor(size * (boxW * 0.82) / tw); g.font = `900 ${size}px "Exo 2", "Arial Black", sans-serif`; }
	g.fillStyle = ink; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(String(number), cx, cy + size * 0.04);
}

// [QA-56 / C-08] Etiqueta del número: rectángulo cosido (o escudo bordado) con la tinta de más contraste.
const LABEL_TEX = {};
function labelTex(color, number, shape, border) {
	const key = [color, number, shape, border].join('|');
	if (LABEL_TEX[key]) return LABEL_TEX[key];
	return (LABEL_TEX[key] = canvasTex(256, 200, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		if (shape === 'escudo') { // [REF-43] escudo bordado con ribete dorado
			polyPath(g, [[16, 10], [w - 16, 10], [w - 16, h * 0.58], [w / 2, h - 6], [16, h * 0.58]]); g.fillStyle = border || '#E8A93A'; g.fill();
			polyPath(g, [[30, 22], [w - 30, 22], [w - 30, h * 0.56], [w / 2, h - 24], [30, h * 0.56]]); g.fillStyle = color; g.fill();
			stitch(g, 'rgba(255,255,255,.35)', 3, [6, 5]);
			drawNumber(g, number, w / 2, h * 0.43, w - 70, h * 0.62, inkFor(color));
			return;
		}
		g.fillStyle = color; g.fillRect(0, 0, w, h); noise(g, w, h, 11, 0.07);
		g.beginPath(); g.rect(10, 10, w - 20, h - 20); stitch(g, contrastOf(color, '#000000') > 7 ? 'rgba(0,0,0,.35)' : 'rgba(255,255,255,.5)', 4, [10, 7]);
		drawNumber(g, number, w / 2, h / 2, w - 30, h - 34, inkFor(color));
	}));
}
// Tela de la espalda del torso sin número (el número va en su etiqueta 3D, por encima de correas y bandoleras).
const BACK_TEX = {};
function backTex(color, team) {
	const key = color + '|' + (team || '');
	if (BACK_TEX[key]) return BACK_TEX[key];
	return (BACK_TEX[key] = canvasTex(256, 152, (g, w, h) => {
		const T = team && C.Teams[team];
		g.fillStyle = T ? T.color : color; g.fillRect(0, 0, w, h);
		if (T) { g.fillStyle = 'rgba(255,255,255,.30)'; if (T.pattern === 'Rayas') for (let y = 8; y < h; y += 26) g.fillRect(0, y, w, 9); else for (let y = 14, r = 0; y < h; y += 28, r++) for (let x = r % 2 ? 12 : 31; x < w; x += 38) { g.beginPath(); g.arc(x, y, 6, 0, TWO_PI); g.fill(); } }
		noise(g, w, h, 7, 0.06);
	}));
}
// Altura de la etiqueta del número (Molds.BackLabel) llevada a la zona plana de la espalda del torso de la maqueta (la parte
// curva del canto la deformaría): { cy (desde la cintura), hh (alto) }.
function backLabelSpot(m) {
	const tor = m.parts.torso, pos = tor.geometry.attributes.position, nor = tor.geometry.attributes.normal;
	let flat = 0; for (let i = 0; i < pos.count; i++) if (nor.getZ(i) > 0.999) flat = Math.max(flat, Math.abs(pos.getY(i))); // media altura plana
	const B = MOLDC.BackLabel, hh = Math.min(B.height, 2 * flat), waistY = m.j.hips.position.y + m.j.waist.position.y, y0 = waistY + tor.position.y;
	return { cy: clamp(B.centerY, y0 - flat + hh / 2, y0 + flat - hh / 2) - waistY, hh };
}
// Etiqueta 3D del número en la espalda del torso.
function torsoLabel(m, color, num, shape, border) {
	const p = m.parts.torso.geometry.parameters, { cy, hh } = backLabelSpot(m), ww = MOLDC.BackLabel.width;
	const mat = new THREE.MeshBasicMaterial({ map: labelTex(color, num, shape, border), transparent: shape === 'escudo', alphaTest: shape === 'escudo' ? 0.5 : 0 });
	const pl = new THREE.Mesh(new THREE.PlaneGeometry(ww, hh * (shape === 'escudo' ? 1.15 : 1)), mat);
	pl.position.set(0, cy, p.depth / 2 + 0.062); m.j.waist.add(pl); // por encima de la bandolera (z 0,735…0,795)
	return pl;
}

// ── Frontal de serie (solo fuera del partido): el de la lámina (§6.13, C-02, C-03) ────────────────────
const FRONT_TEX = {};
function frontTex(S) {
	const F = S.front, key = S.id + '|' + JSON.stringify(F);
	if (FRONT_TEX[key]) return FRONT_TEX[key];
	return (FRONT_TEX[key] = canvasTex(340, 200, (g, w, h) => {
		const cx = w / 2, cream = 'rgba(255,248,230,.75)';
		const panels = (col, k, edge) => { g.fillStyle = col; g.fillRect(0, 0, w * k, h); g.fillRect(w * (1 - k), 0, w * k, h); if (edge) for (const x of [w * k, w * (1 - k)]) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); stitch(g, edge, 4, [9, 6]); } };
		const zip = (col) => { g.fillStyle = col; g.fillRect(cx - 4, 0, 8, h); g.strokeStyle = 'rgba(0,0,0,.35)'; g.lineWidth = 2; for (let y = 6; y < h; y += 8) { g.beginPath(); g.moveTo(cx - 4, y); g.lineTo(cx + 4, y); g.stroke(); } };
		const patchRect = (x, y, ww, hh, col) => { g.fillStyle = col; g.fillRect(x, y, ww, hh); g.beginPath(); g.rect(x + 4, y + 4, ww - 8, hh - 8); stitch(g, cream, 2.5, [5, 4]); };
		g.fillStyle = F.base; g.fillRect(0, 0, w, h);
		switch (F.kind) {
			case 'estrella': // M-01: chaleco con bolsillos y la estrella cosida en un parche rojo (C-02)
				g.fillStyle = F.side; g.fillRect(cx - 3, 0, 6, h); for (const y of [50, 100, 150]) { g.fillStyle = '#E8C98A'; g.beginPath(); g.arc(cx + 14, y, 6, 0, TWO_PI); g.fill(); }
				patchRect(w * 0.6, 26, 80, 72, F.detail2); starPath(g, w * 0.6 + 40, 62, 28); g.fillStyle = F.detail; g.fill();
				for (const x of [26, w * 0.62]) patchRect(x, 128, 86, 52, F.side);
				g.strokeStyle = F.detail; g.lineWidth = 5; g.beginPath(); g.moveTo(52, 30); g.lineTo(84, 62); g.moveTo(84, 30); g.lineTo(52, 62); g.stroke(); // remiendo en «X»
				break;
			case 'chaleco': // M-02: camiseta cruda con chaleco verde abierto y estrella amarilla
				panels(F.side, 0.3, cream); starPath(g, w * 0.85, 46, 22); g.fillStyle = F.detail; g.fill();
				g.beginPath(); g.moveTo(cx - 40, 0); g.quadraticCurveTo(cx, 34, cx + 40, 0); stitch(g, 'rgba(0,0,0,.35)', 3, [6, 5]);
				break;
			case 'cazadora': // M-03: cazadora roja con cremallera cruda, estrella y canalé
				zip(F.side); starPath(g, w * 0.76, 56, 26); g.fillStyle = F.detail; g.fill();
				for (const y of [h - 26, h - 14]) { g.fillStyle = F.side; g.fillRect(0, y, w, 6); }
				g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(cx - 50, 0, 100, 10);
				break;
			case 'camiseta_abierta': { // M-04: camiseta naranja bajo la chaqueta gris y huella cosida (C-20)
				panels(F.side, 0.28, 'rgba(232,180,80,.8)'); g.fillStyle = F.detail; const px = w * 0.86, py = 64;
				g.beginPath(); g.ellipse(px, py + 10, 14, 11, 0, 0, TWO_PI); g.fill(); for (const [dx, dy] of [[-13, -8], [-5, -16], [5, -16], [13, -8]]) { g.beginPath(); g.arc(px + dx, py + dy, 5, 0, TWO_PI); g.fill(); }
				patchRect(cx - 22, 40, 44, 38, '#8A5A32');
				break;
			}
			case 'camiseta_x': // M-05: camiseta naranja con la «X» cosida bajo la chaqueta oscura
				panels(F.side, 0.28, F.base); g.strokeStyle = F.detail; g.lineWidth = 12; g.lineCap = 'round';
				g.beginPath(); g.moveTo(cx - 30, 40); g.lineTo(cx + 30, 104); g.moveTo(cx + 30, 40); g.lineTo(cx - 30, 104); g.stroke(); g.lineCap = 'butt';
				break;
			case 'sudadera': // M-06: sudadera azul con cremallera, cordones y bolsillo canguro rosa
				zip(F.side); g.strokeStyle = F.side; g.lineWidth = 5; for (const s of [-1, 1]) { g.beginPath(); g.moveTo(cx + s * 26, 0); g.lineTo(cx + s * 30, 64); g.stroke(); g.fillStyle = F.side; g.beginPath(); g.arc(cx + s * 30, 66, 6, 0, TWO_PI); g.fill(); }
				g.fillStyle = F.detail; polyPath(g, [[cx - 96, h - 12], [cx - 70, 118], [cx + 70, 118], [cx + 96, h - 12]]); g.fill(); zip(F.side);
				break;
			case 'peto': // M-07: peto acolchado crudo de 3 × 4 celdas entre el chaleco de explorador
				panels(F.side, 0.24, '#C9A66B');
				for (let i = 0; i <= 3; i++) { const x = w * 0.24 + (i * w * 0.52) / 3; g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); stitch(g, F.detail, 3, [6, 4]); }
				for (let j = 1; j < 4; j++) { const y = (j * h) / 4; g.beginPath(); g.moveTo(w * 0.24, y); g.lineTo(w * 0.76, y); stitch(g, F.detail, 3, [6, 4]); }
				break;
			case 'babero': // M-08: peto crudo de esquinas redondeadas sobre el cuerpo negro
				g.fillStyle = F.side; g.fillRect(0, 0, w, h); g.fillStyle = F.base; g.beginPath(); g.roundRect ? g.roundRect(18, 4, w - 36, h - 8, 40) : g.rect(18, 4, w - 36, h - 8); g.fill(); stitch(g, 'rgba(120,100,80,.6)', 3, [7, 5]);
				break;
			case 'chaleco_brujula': // M-09: camisa marrón, chaleco crudo y medallón de brújula
				panels(F.side, 0.3, 'rgba(90,60,30,.6)'); g.fillStyle = F.detail; g.beginPath(); g.arc(cx, 84, 30, 0, TWO_PI); g.fill();
				g.fillStyle = '#6B4A2E'; starPath(g, cx, 84, 22); g.fill(); g.fillStyle = F.detail; g.beginPath(); g.arc(cx, 84, 6, 0, TWO_PI); g.fill();
				break;
			case 'tuerca': { // M-10: panel crudo con tuerca bordada (no la «R», C-03) entre el chaleco rojo con botones
				panels(F.side, 0.3, F.detail2); for (const x of [w * 0.22, w * 0.78]) for (const y of [56, 120]) { g.fillStyle = F.detail2; g.beginPath(); g.arc(x, y, 8, 0, TWO_PI); g.fill(); }
				g.fillStyle = F.detail; g.beginPath(); for (let k = 0; k < 6; k++) { const a = Math.PI / 6 + (k * Math.PI) / 3; g.lineTo(cx + Math.cos(a) * 44, 92 + Math.sin(a) * 44); } g.closePath(); g.fill();
				g.fillStyle = F.base; g.beginPath(); g.arc(cx, 92, 18, 0, TWO_PI); g.fill(); g.beginPath(); g.arc(cx, 92, 50, 0, TWO_PI); stitch(g, F.detail, 3, [6, 5]);
				break;
			}
			case 'escamas': // M-11: chaleco de escamas bordadas en oro, casaca con ribete dorado y hebilla de estrella
				g.strokeStyle = F.detail; g.lineWidth = 2.5; for (let y = 14, r = 0; y < h - 30; y += 20, r++) for (let x = r % 2 ? 22 : 6; x < w; x += 32) { g.beginPath(); g.arc(x, y, 14, 0.15 * Math.PI, 0.85 * Math.PI); g.stroke(); }
				panels(F.side, 0.22, null); g.fillStyle = F.detail; g.fillRect(w * 0.22 - 6, 0, 8, h); g.fillRect(w * 0.78 - 2, 0, 8, h);
				g.fillStyle = '#6B4A2E'; g.fillRect(0, h - 30, w, 18); g.fillStyle = F.detail; g.beginPath(); g.arc(cx, h - 21, 16, 0, TWO_PI); g.fill(); g.fillStyle = '#7A1622'; starPath(g, cx, h - 21, 11); g.fill();
				break;
			case 'pechera': // M-12: traje plateado con cremallera, remaches y parche de planeta
				zip(F.side); for (const x of [26, w - 26]) for (let y = 20; y < h; y += 40) { g.fillStyle = F.side; g.beginPath(); g.arc(x, y, 5, 0, TWO_PI); g.fill(); }
				g.fillStyle = F.detail; g.beginPath(); g.arc(w * 0.74, 66, 26, 0, TWO_PI); g.fill(); g.strokeStyle = '#6B4A2E'; g.lineWidth = 5; g.beginPath(); g.ellipse(w * 0.74, 66, 42, 12, -0.3, 0, TWO_PI); g.stroke();
				break;
			case 'estola': // VR-01: estola granate con estrella dorada que cae sobre el pecho
				g.fillStyle = F.side; polyPath(g, [[cx - 80, 0], [cx - 36, 0], [cx - 22, h], [cx - 72, h]]); g.fill(); polyPath(g, [[cx + 36, 0], [cx + 80, 0], [cx + 72, h], [cx + 22, h]]); g.fill();
				g.fillStyle = F.detail; for (const s of [-1, 1]) { g.fillRect(cx + s * 47 - 25, h - 14, 50, 10); starPath(g, cx + s * 50, 96, 18); g.fill(); }
				break;
			case 'galones': // VR-02: camiseta marino con galones cian y cordón en «X»
				g.strokeStyle = F.detail; g.lineWidth = 10; for (const y of [78, 116]) { g.beginPath(); g.moveTo(cx - 70, y - 30); g.lineTo(cx, y); g.lineTo(cx + 70, y - 30); g.stroke(); }
				g.lineWidth = 4; g.beginPath(); g.moveTo(cx - 16, 4); g.lineTo(cx + 16, 34); g.moveTo(cx + 16, 4); g.lineTo(cx - 16, 34); g.stroke();
				break;
			case 'camisa_cordon': // CJ-01: camisa cruda con cordón entre los faldones de la casaca
				panels(F.side, 0.3, '#D9A23A'); g.strokeStyle = F.detail; g.lineWidth = 4;
				for (let k = 0; k < 4; k++) { const y = 12 + k * 18; g.beginPath(); g.moveTo(cx - 14, y); g.lineTo(cx + 14, y + 18); g.moveTo(cx + 14, y); g.lineTo(cx - 14, y + 18); g.stroke(); }
				break;
			case 'kimono': // CJ-02: kimono cruzado con ribete marino y pespunte ocre
				for (const [a, b] of [[[cx - 70, 0], [cx + 8, h * 0.62]], [[cx + 70, 0], [cx - 96, h]]]) { g.strokeStyle = F.side; g.lineWidth = 26; g.beginPath(); g.moveTo(a[0], a[1]); g.lineTo(b[0], b[1]); g.stroke(); g.beginPath(); g.moveTo(a[0] + 15, a[1]); g.lineTo(b[0] + 15, b[1]); stitch(g, F.detail, 2.5, [6, 5]); } // la solapa izquierda cruza por encima
				break;
			case 'bufon': // CJ-03: mono morado y rojo con estrellas y tres botones-pompón
				g.fillStyle = F.side; g.fillRect(cx, 0, cx, h); g.fillStyle = F.detail;
				for (const [x, y] of [[54, 46], [96, 150], [w - 54, 120], [w - 90, 34]]) { starPath(g, x, y, 18); g.fill(); }
				for (const y of [44, 100, 156]) { g.beginPath(); g.arc(cx, y, 14, 0, TWO_PI); g.fill(); }
				break;
			default: break;
		}
		noise(g, w, h, hashStr2(S.id), 0.05);
	}));
}

// ═══════════════════════════════════════════════════════════════════════════
// [B4D] Peluche de la Biblia «Master Visual & 4D Production» (lote 1: M-00 Blandito y M-01 Remiendo). MAQUETA PH_.
// Volumen que cambia la silueta, en geometría (cabeza de dos medias esferas cosidas, torso y cadera de revolución, mangas,
// manoplas con pulgar, botas, orejas, hocico, bufanda, riñoneras). Relieve fino, HORNEADO: cada tela es un azulejo de color
// + alturas → mapa de normales; cada costura es una cinta con un azulejo de UNA puntada (los dos extremos hundidos en su
// agujero y, en la costura principal, el surco debajo). La cara (lienzo de expresiones) y el dorsal van en texturas aparte.
// Las UV de las piezas están en studs: el estampado del equipo (Config.Kits) sale a su medida real.
// Datos en Config.Molds.List (body = "peluche", cloth, plush, thread…); aquí solo medidas de arte de la maqueta.
// Las articulaciones (m.j.*), los materiales m.mats.* y las mallas del cuerpo común NO se tocan: se ocultan y encima se
// cosen las piezas del peluche (se quitan al cambiar de molde, como el resto de m.moldParts).
// ═══════════════════════════════════════════════════════════════════════════
const B4D = { TILE: 0.5, PPS: 256, tiles: {}, kits: {}, stitches: {}, straps: {}, tex: {} }; // TILE: studs por azulejo de tela · PPS: px por stud del estampado
const b4dCanvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
// Mapa de normales a partir de un lienzo de alturas (gris: más claro = más alto). k = fuerza del relieve.
function b4dNormal(hc, k) {
	const w = hc.width, h = hc.height, src = hc.getContext('2d').getImageData(0, 0, w, h).data, out = b4dCanvas(w, h), g = out.getContext('2d'), im = g.createImageData(w, h), d = im.data;
	const A = (x, y) => src[(((y + h) % h) * w + ((x + w) % w)) * 4];
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const dx = ((A(x + 1, y) - A(x - 1, y)) * k) / 255, dy = ((A(x, y + 1) - A(x, y - 1)) * k) / 255, l = 1 / Math.hypot(dx, dy, 1), i = (y * w + x) * 4;
		d[i] = (-dx * l * 0.5 + 0.5) * 255; d[i + 1] = (dy * l * 0.5 + 0.5) * 255; d[i + 2] = (l * 0.5 + 0.5) * 255; d[i + 3] = 255;
	}
	g.putImageData(im, 0, 0);
	return new THREE.CanvasTexture(out);
}
// Azulejo de tela (128 px = 0,5 studs): color en gris (lo multiplica el color de la pieza) y alturas.
function b4dTile(kind) {
	if (B4D.tiles[kind]) return B4D.tiles[kind];
	const N = 128, col = b4dCanvas(N, N), hgt = b4dCanvas(N, N), g = col.getContext('2d'), q = hgt.getContext('2d'), r = lcg(hashStr2('b4d' + kind));
	const gray = (v) => { v = Math.round(clamp(v, 0, 255)); return `rgb(${v},${v},${v})`; };
	const both = (v, hv, fn) => { g.fillStyle = gray(v); q.fillStyle = gray(hv); fn(g); fn(q); };
	const fill = (v, hv) => both(v, hv, (c) => c.fillRect(0, 0, N, N));
	// Tafetán: hilos que pasan por encima y por debajo, con el cruce en sombra.
	const weave = (p, lo, hi, gap) => { fill(gap, 96); for (let y = 0; y < N; y += p) for (let x = 0; x < N; x += p) { const over = ((x / p + y / p) & 1) === 0, v = lo + r() * (hi - lo); both(v, over ? 222 : 150, (c) => { if (over) c.fillRect(x, y + 1, p, p - 2); else c.fillRect(x + 1, y, p - 2, p); }); both(v - 20, over ? 150 : 110, (c) => { if (over) { c.fillRect(x, y + 1, 1, p - 2); c.fillRect(x + p - 1, y + 1, 1, p - 2); } else { c.fillRect(x + 1, y, p - 2, 1); c.fillRect(x + 1, y + p - 1, p - 2, 1); } }); } };
	// Punto: columnas de «V» (dos ojales inclinados por punto).
	const knit = (cw, rh, lo, hi, gap) => { fill(gap, 90); for (let y = -rh; y < N + rh; y += rh) for (let x = 0; x < N; x += cw) for (const s of [-1, 1]) { const v = lo + r() * (hi - lo); both(v, 225, (c) => { c.beginPath(); c.ellipse(x + cw / 2 + s * cw * 0.23, y + rh * 0.5, cw * 0.2, rh * 0.6, s * 0.5, 0, TWO_PI); c.fill(); }); } };
	const fuzz = (n, a) => { for (let i = 0; i < n; i++) { const x = r() * N, y = r() * N, d = r() < 0.5; g.fillStyle = d ? `rgba(0,0,0,${r() * a})` : `rgba(255,255,255,${r() * a})`; g.fillRect(x, y, 1 + r() * 2, 1); q.fillStyle = d ? 'rgba(0,0,0,.25)' : 'rgba(255,255,255,.25)'; q.fillRect(x, y, 1 + r() * 2, 1); } };
	let k = 1.6;
	switch (kind) {
		case 'lino': weave(8, 226, 255, 176); fuzz(260, 0.14); k = 2.4; break; // trama gruesa y visible (lámina A)
		case 'algodon': weave(4, 226, 250, 188); fuzz(160, 0.1); k = 1.2; break;
		case 'lona': weave(8, 228, 250, 196); fuzz(300, 0.1); k = 1.5; break;
		case 'sarga': fill(206, 100); for (let d = -N; d < N * 2; d += 8) both(236, 215, (c) => { c.beginPath(); c.moveTo(d, 0); c.lineTo(d + 4, 0); c.lineTo(d + 4 + N, N); c.lineTo(d + N, N); c.fill(); }); fuzz(240, 0.12); k = 1.6; break;
		case 'felpa': knit(16, 16, 230, 255, 182); fuzz(520, 0.15); k = 2.6; break; // felpa de punto con pelusa
		case 'punto': knit(32, 16, 228, 255, 172); fuzz(200, 0.12); k = 3.2; break; // punto grueso de la bufanda
		case 'borrega': fill(214, 120); for (let i = 0; i < 420; i++) { const x = r() * N, y = r() * N, rr = 2 + r() * 3.5, v = 218 + r() * 36; for (const [ox, oy] of [[0, 0], [N, 0], [-N, 0], [0, N], [0, -N]]) both(v, 150 + r() * 90, (c) => { c.beginPath(); c.arc(x + ox, y + oy, rr, 0, TWO_PI); c.fill(); }); } k = 2.0; break;
		case 'cuero': fill(226, 128); for (let i = 0; i < 90; i++) { const x = r() * N, y = r() * N; both(196 + r() * 24, 100, (c) => c.fillRect(x, y, 1 + r() * 3, 1 + r() * 2)); } fuzz(160, 0.1); k = 1.0; break;
		default: fill(232, 128); fuzz(900, 0.12); k = 1.0; // fieltro
	}
	const map = new THREE.CanvasTexture(col); map.wrapS = map.wrapT = THREE.RepeatWrapping; map.repeat.set(1 / B4D.TILE, 1 / B4D.TILE); map.anisotropy = 4;
	let normalMap = null;
	if (!LOW_END) { normalMap = b4dNormal(hgt, k); normalMap.wrapS = normalMap.wrapT = THREE.RepeatWrapping; normalMap.anisotropy = 4; }
	return (B4D.tiles[kind] = { map, normalMap, col, hgt, k });
}
// Colores del equipo: los de Config.Teams (o su paleta de daltonismo con look.colorblind).
const b4dTeam = (team, cb) => { const T = C.Teams[team]; return { T, color: cb ? T.colorblind : T.color, dark: cb ? T.colorblindDark : T.dark, light: cb ? T.colorblindLight : T.light, pattern: T.pattern }; };
// Estampado del equipo a su medida real (Config.Kits): Tomate, rayas blancas horizontales de StripeWidth con hueco de
// StripeGap; Cielo, lunares blancos de DotDiameter en rejilla de DotGrid. Con la trama de algodón horneada.
function b4dKit(team, cb) {
	const key = team + (cb ? '_cb' : ''); if (B4D.kits[key]) return B4D.kits[key];
	const P = b4dTeam(team, cb), K = C.Kits, PPS = B4D.PPS, stripes = P.pattern === 'Rayas', per = stripes ? K.StripeWidth + K.StripeGap : K.DotGrid, tw = stripes ? B4D.TILE : per;
	const w = Math.round(tw * PPS), h = Math.round(per * PPS), col = b4dCanvas(w, h), hgt = b4dCanvas(w, h), g = col.getContext('2d'), q = hgt.getContext('2d'), tl = b4dTile('algodon');
	g.fillStyle = P.color; g.fillRect(0, 0, w, h); g.fillStyle = '#ffffff';
	if (stripes) g.fillRect(0, 0, w, Math.round(K.StripeWidth * PPS)); // la raya ocupa el tramo alto del azulejo: v ∈ [StripeGap, per)
	else { g.beginPath(); g.arc(w / 2, h / 2, (K.DotDiameter / 2) * PPS, 0, TWO_PI); g.fill(); }
	g.globalCompositeOperation = 'multiply'; g.fillStyle = g.createPattern(tl.col, 'repeat'); g.fillRect(0, 0, w, h); g.globalCompositeOperation = 'source-over';
	q.fillStyle = q.createPattern(tl.hgt, 'repeat'); q.fillRect(0, 0, w, h);
	const map = new THREE.CanvasTexture(col); map.wrapS = map.wrapT = THREE.RepeatWrapping; map.repeat.set(1 / tw, 1 / per); map.anisotropy = 4;
	let normalMap = null;
	if (!LOW_END) { normalMap = b4dNormal(hgt, tl.k); normalMap.wrapS = normalMap.wrapT = THREE.RepeatWrapping; }
	return (B4D.kits[key] = { map, normalMap, per, stripes, white0: stripes ? K.StripeGap : 0 });
}
// Material de tela del peluche: difuso suave (sin tinta ni tres tonos), rugosidad de la ficha y relieve de la tela.
function b4dMat(color, tile, S, o) {
	const t = typeof tile === 'string' ? b4dTile(tile) : tile, P = Object.assign({ color, map: t.map }, o || {});
	if (LOW_END) return new THREE.MeshLambertMaterial(P);
	const rough = (S && S.rough && typeof tile === 'string' && S.rough[tile]) || 0.9;
	return new THREE.MeshStandardMaterial(Object.assign(P, { normalMap: t.normalMap, roughness: rough, metalness: 0 }));
}
// Azulejo de UNA puntada (v = a lo largo): el hilo sale de un agujero y entra en otro (los dos extremos hundidos y en
// sombra). groove = costura principal: surco oscuro y hundido bajo el hilo, con los dos labios de tela.
function b4dStitch(color, groove, fine) {
	const key = [color, groove ? 1 : 0, fine ? 1 : 0].join('|'); if (B4D.stitches[key]) return B4D.stitches[key];
	const w = 32, h = 64, col = b4dCanvas(w, h), hgt = b4dCanvas(w, h), g = col.getContext('2d'), q = hgt.getContext('2d'), x0 = w / 2, a = 13, b = 49, sw = fine ? 5 : 7;
	q.fillStyle = 'rgb(128,128,128)'; q.fillRect(0, 0, w, h);
	if (groove) {
		const gr = g.createLinearGradient(0, 0, w, 0); gr.addColorStop(0.08, 'rgba(38,20,8,0)'); gr.addColorStop(0.36, 'rgba(38,20,8,.30)'); gr.addColorStop(0.5, 'rgba(26,12,4,.62)'); gr.addColorStop(0.64, 'rgba(38,20,8,.30)'); gr.addColorStop(0.92, 'rgba(38,20,8,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
		const gq = q.createLinearGradient(0, 0, w, 0); gq.addColorStop(0.05, 'rgb(128,128,128)'); gq.addColorStop(0.3, 'rgb(168,168,168)'); gq.addColorStop(0.5, 'rgb(24,24,24)'); gq.addColorStop(0.7, 'rgb(168,168,168)'); gq.addColorStop(0.95, 'rgb(128,128,128)'); q.fillStyle = gq; q.fillRect(0, 0, w, h);
	}
	// Agujeros donde el hilo entra en la tela.
	for (const y of [a - 2, b + 2]) { g.fillStyle = 'rgba(22,10,4,.9)'; g.beginPath(); g.ellipse(x0, y, sw * 0.62, 3.6, 0, 0, TWO_PI); g.fill(); q.fillStyle = 'rgb(8,8,8)'; q.beginPath(); q.ellipse(x0, y, sw * 0.7, 4.2, 0, 0, TWO_PI); q.fill(); }
	// Hilo: sombra, cuerpo, hebras torcidas y brillo; en alturas, alto en el centro y cayendo hacia los agujeros.
	g.lineCap = 'round'; g.strokeStyle = 'rgba(30,14,6,.45)'; g.lineWidth = sw + 2.5; g.beginPath(); g.moveTo(x0 + 1, a + 2); g.lineTo(x0 + 1, b - 1); g.stroke();
	g.strokeStyle = color; g.lineWidth = sw; g.beginPath(); g.moveTo(x0, a + 1); g.lineTo(x0, b - 1); g.stroke();
	g.save(); g.beginPath(); g.rect(x0 - sw / 2, a - 2, sw, b - a + 4); g.clip(); g.strokeStyle = 'rgba(0,0,0,.22)'; g.lineWidth = 1.2; for (let y = a - 8; y < b + 4; y += 5) { g.beginPath(); g.moveTo(x0 - sw, y); g.lineTo(x0 + sw, y + 6); g.stroke(); } g.restore();
	g.strokeStyle = 'rgba(255,255,255,.34)'; g.lineWidth = 1.5; g.beginPath(); g.moveTo(x0 - sw * 0.2, a + 5); g.lineTo(x0 - sw * 0.2, b - 5); g.stroke();
	g.fillStyle = 'rgba(22,10,4,.55)'; for (const y of [a + 1, b - 1]) { g.beginPath(); g.ellipse(x0, y, sw * 0.5, 2.6, 0, 0, TWO_PI); g.fill(); } // el hilo se hunde: extremos en sombra
	const gl = q.createLinearGradient(0, a - 2, 0, b + 2); gl.addColorStop(0, 'rgb(20,20,20)'); gl.addColorStop(0.16, 'rgb(190,190,190)'); gl.addColorStop(0.5, 'rgb(255,255,255)'); gl.addColorStop(0.84, 'rgb(190,190,190)'); gl.addColorStop(1, 'rgb(20,20,20)');
	q.lineCap = 'round'; q.strokeStyle = gl; q.lineWidth = sw; q.beginPath(); q.moveTo(x0, a); q.lineTo(x0, b); q.stroke();
	const map = new THREE.CanvasTexture(col); map.wrapT = THREE.RepeatWrapping; map.anisotropy = 4;
	let normalMap = null; if (!LOW_END) { normalMap = b4dNormal(hgt, 3.2); normalMap.wrapT = THREE.RepeatWrapping; }
	return (B4D.stitches[key] = { map, normalMap });
}
function b4dStitchMat(color, groove, fine, S) {
	const t = b4dStitch(color, groove, fine), P = { map: t.map, transparent: true, depthWrite: false, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 };
	if (LOW_END) return new THREE.MeshLambertMaterial(P);
	return new THREE.MeshStandardMaterial(Object.assign(P, { normalMap: t.normalMap, roughness: (S && S.rough && S.rough.hilo) || 0.72, metalness: 0 }));
}
// Azulejo de correa de cuero con pespunte en los dos bordes (v = a lo largo).
function b4dStrap(color, thread) {
	const key = color + '|' + thread; if (B4D.straps[key]) return B4D.straps[key];
	const w = 32, h = 32, col = b4dCanvas(w, h), hgt = b4dCanvas(w, h), g = col.getContext('2d'), q = hgt.getContext('2d'), r = lcg(hashStr2(key));
	g.fillStyle = color; g.fillRect(0, 0, w, h); q.fillStyle = 'rgb(150,150,150)'; q.fillRect(0, 0, w, h);
	for (let i = 0; i < 26; i++) { g.fillStyle = `rgba(${r() < 0.5 ? '0,0,0' : '255,220,170'},${r() * 0.12})`; g.fillRect(r() * w, r() * h, 2 + r() * 5, 1 + r() * 2); }
	for (const x of [0, w - 3]) { g.fillStyle = 'rgba(0,0,0,.32)'; g.fillRect(x, 0, 3, h); q.fillStyle = 'rgb(70,70,70)'; q.fillRect(x, 0, 3, h); }
	for (const x of [7, w - 7]) { g.fillStyle = 'rgba(20,8,2,.8)'; for (const y of [5, 27]) { g.beginPath(); g.arc(x, y, 2, 0, TWO_PI); g.fill(); } g.strokeStyle = thread; g.lineWidth = 2.6; g.lineCap = 'round'; g.beginPath(); g.moveTo(x, 7); g.lineTo(x, 25); g.stroke(); q.strokeStyle = 'rgb(235,235,235)'; q.lineWidth = 2.6; q.lineCap = 'round'; q.beginPath(); q.moveTo(x, 8); q.lineTo(x, 24); q.stroke(); q.fillStyle = 'rgb(30,30,30)'; for (const y of [5, 27]) { q.beginPath(); q.arc(x, y, 2.2, 0, TWO_PI); q.fill(); } }
	const map = new THREE.CanvasTexture(col); map.wrapT = THREE.RepeatWrapping; map.anisotropy = 4;
	let normalMap = null; if (!LOW_END) { normalMap = b4dNormal(hgt, 2.4); normalMap.wrapT = THREE.RepeatWrapping; }
	return (B4D.straps[key] = { map, normalMap });
}
// Cinta sobre una superficie: puntos { p, n } (posición y normal), ancho, separación de la tela y paso del azulejo.
// Se acumulan en un lote { pos, nor, uv, idx } para que cada material sea una sola malla por articulación.
const b4dBatch = () => ({ pos: [], nor: [], uv: [], idx: [] });
function b4dRibbon(B, pts, width, off, pitch, closed) {
	const n = pts.length, base = B.pos.length / 3, t = new THREE.Vector3(), s = new THREE.Vector3();
	let total = 0; for (let i = 1; i < n; i++) total += pts[i].p.distanceTo(pts[i - 1].p);
	const step = total / Math.max(1, Math.round(total / pitch)); // número entero de puntadas
	let len = 0;
	for (let i = 0; i < n; i++) {
		const P = pts[i], a = pts[i === 0 ? (closed ? n - 2 : 0) : i - 1].p, b = pts[i === n - 1 ? (closed ? 1 : n - 1) : i + 1].p;
		if (i) len += P.p.distanceTo(pts[i - 1].p);
		t.subVectors(b, a).normalize(); s.crossVectors(t, P.n).normalize();
		for (const k of [-1, 1]) { B.pos.push(P.p.x + P.n.x * off + (s.x * k * width) / 2, P.p.y + P.n.y * off + (s.y * k * width) / 2, P.p.z + P.n.z * off + (s.z * k * width) / 2); B.nor.push(P.n.x, P.n.y, P.n.z); B.uv.push(k < 0 ? 0 : 1, len / step); }
		if (i) { const v = base + i * 2; B.idx.push(v - 2, v - 1, v, v - 1, v + 1, v); }
	}
	return B;
}
function b4dBatchMesh(B, mat, order) {
	const g = new THREE.BufferGeometry();
	g.setAttribute('position', new THREE.Float32BufferAttribute(B.pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(B.nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(B.uv, 2)); g.setIndex(B.idx);
	const o = new THREE.Mesh(g, mat); o.castShadow = false; o.renderOrder = order || 2; o.userData.b4dDetail = true; return o;
}
// Superficie de revolución de sección elíptica: anillos [y, rx, rz] de abajo arriba, interpolados con suavidad.
// φ = 1,5π es el frente (-Z) y 0,5π la espalda; u crece hacia la derecha de quien mira la pieza desde fuera.
function b4dLathe(rings) {
	const n = rings.length, cr = (a, b, c, d, t) => 0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t * t * t);
	const at = (y) => { let i = 0; while (i < n - 2 && y > rings[i + 1][0]) i++; const A = rings[Math.max(0, i - 1)], Bq = rings[i], Cq = rings[i + 1], D = rings[Math.min(n - 1, i + 2)], t = clamp((y - Bq[0]) / (Cq[0] - Bq[0]), 0, 1); return [Math.max(0.01, cr(A[1], Bq[1], Cq[1], D[1], t)), Math.max(0.01, cr(A[2], Bq[2], Cq[2], D[2], t))]; };
	const L = { y0: rings[0][0], y1: rings[n - 1][0], at };
	L.pt = (phi, y, off) => { const r = at(y); return new THREE.Vector3(-(r[0] + (off || 0)) * Math.cos(phi), y, (r[1] + (off || 0)) * Math.sin(phi)); };
	L.nrm = (phi, y) => { const e = 2e-3, a = L.pt(phi + e, y).sub(L.pt(phi - e, y)), b = L.pt(phi, Math.min(L.y1, y + e)).sub(L.pt(phi, Math.max(L.y0, y - e))), nn = new THREE.Vector3().crossVectors(b, a).normalize(), rad = L.pt(phi, y); rad.y = 0; if (nn.dot(rad) < 0) nn.negate(); return nn; };
	L.on = (phi, y) => ({ p: L.pt(phi, y), n: L.nrm(phi, y) });
	L.ring = (y, k) => Array.from({ length: (k || 28) + 1 }, (_, i) => L.on((i / (k || 28)) * TWO_PI, y));
	L.line = (fn, k) => Array.from({ length: (k || 12) + 1 }, (_, i) => { const q = fn(i / (k || 12)); return L.on(q[0], q[1]); });
	// Malla: tiles = azulejos de UV alrededor (entero: sin corte), v = altura en studs + v0; caps = 'b', 't' o 'bt'.
	L.geo = (seg, rows, tiles, v0, caps) => {
		const pos = [], nor = [], uv = [], idx = [];
		for (let i = 0; i <= rows; i++) { const y = L.y0 + ((L.y1 - L.y0) * i) / rows; for (let j = 0; j <= seg; j++) { const phi = (j / seg) * TWO_PI, p = L.pt(phi, y), q = L.nrm(phi, y); pos.push(p.x, p.y, p.z); nor.push(q.x, q.y, q.z); uv.push((j / seg) * tiles, y + (v0 || 0)); } }
		for (let i = 0; i < rows; i++) for (let j = 0; j < seg; j++) { const a = i * (seg + 1) + j, b = a + 1, c = a + seg + 1, d = c + 1; idx.push(a, b, c, b, d, c); }
		for (const cap of caps || '') { const top = cap === 't', y = top ? L.y1 : L.y0, row = (top ? rows : 0) * (seg + 1), c = pos.length / 3; pos.push(0, y, 0); nor.push(0, top ? 1 : -1, 0); uv.push(0.5, y + (v0 || 0)); for (let j = 0; j < seg; j++) { if (top) idx.push(row + j, row + j + 1, c); else idx.push(row + j + 1, row + j, c); } }
		const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); return g;
	};
	// Parche cosido sobre la superficie (φ0…φ1, ya…yb), separado off. studs = UV en studs (para el estampado); si no, 0…1.
	L.patch = (phi0, phi1, ya, yb, off, studs, v0) => {
		const nu = Math.max(2, Math.round(Math.abs(phi1 - phi0) / 0.2)), nv = Math.max(2, Math.round((yb - ya) / 0.24)), pos = [], nor = [], uv = [], idx = [];
		let arc = 0, prev = null; const arcs = [];
		for (let j = 0; j <= nu; j++) { const p = L.pt(phi0 + ((phi1 - phi0) * j) / nu, (ya + yb) / 2); if (prev) arc += p.distanceTo(prev); arcs.push(arc); prev = p; }
		for (let i = 0; i <= nv; i++) { const y = ya + ((yb - ya) * i) / nv; for (let j = 0; j <= nu; j++) { const phi = phi0 + ((phi1 - phi0) * j) / nu, q = L.nrm(phi, y), p = L.pt(phi, y).addScaledVector(q, off); pos.push(p.x, p.y, p.z); nor.push(q.x, q.y, q.z); if (studs) uv.push(arcs[j], y + (v0 || 0)); else uv.push(j / nu, i / nv); } }
		for (let i = 0; i < nv; i++) for (let j = 0; j < nu; j++) { const a = i * (nu + 1) + j, b = a + 1, c = a + nu + 1, d = c + 1; idx.push(a, b, c, b, d, c); }
		const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); return g;
	};
	return L;
}
const b4dTube = (rings) => b4dLathe(rings.map((q) => [q[0], q[1], q[1]])); // sección circular: mangas y piernas
// Elipsoide (semiejes a, b, c) con las UV en studs; flat = corta por abajo a esa fracción del semieje (suela plana).
function b4dBlob(a, b, c, seg, rows, flat) {
	const g = new THREE.SphereGeometry(1, seg, rows), pos = g.attributes.position, nor = g.attributes.normal, uv = g.attributes.uv, per = Math.max(1, Math.round(Math.PI * (a + c) / B4D.TILE)) * B4D.TILE;
	for (let i = 0; i < pos.count; i++) {
		let x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i), nx = x / a, ny = y / b, nz = z / c;
		if (flat !== undefined && y < -flat) { const k = y <= -0.999 ? 0 : Math.sqrt(Math.max(0, 1 - flat * flat)) / Math.sqrt(Math.max(1e-6, 1 - y * y)); x *= Math.min(1, k); z *= Math.min(1, k); y = -flat; nx = 0; ny = -1; nz = 0; }
		const l = Math.hypot(nx, ny, nz) || 1;
		pos.setXYZ(i, x * a, y * b, z * c); nor.setXYZ(i, nx / l, ny / l, nz / l); uv.setXY(i, uv.getX(i) * per, uv.getY(i) * Math.PI * b);
	}
	g.computeBoundingSphere(); g.computeBoundingBox();
	return g;
}
// Punto y normal sobre un elipsoide centrado en c: az = giro alrededor de Y (0 = frente, -Z), el = elevación.
function b4dOnBlob(c, a, b, cc, az, el) {
	const d = new THREE.Vector3(Math.sin(az) * Math.cos(el), Math.sin(el), -Math.cos(az) * Math.cos(el));
	return { p: new THREE.Vector3(c.x + d.x * a, c.y + d.y * b, c.z + d.z * cc), n: new THREE.Vector3(d.x / a, d.y / b, d.z / cc).normalize() };
}
// Anillo de sección redonda sobre una elipse (bufanda, cuello de la camiseta, puños): UV en studs.
function b4dRing(Rx, Rz, tube, seg, tseg, squash) {
	const pos = [], nor = [], uv = [], idx = [], per = Math.max(1, Math.round((Math.PI * (Rx + Rz)) / B4D.TILE)) * B4D.TILE, sq = squash || 1;
	for (let i = 0; i <= seg; i++) { const a = (i / seg) * TWO_PI, cx = -Rx * Math.cos(a), cz = Rz * Math.sin(a), ox = -Math.cos(a), oz = Math.sin(a); for (let j = 0; j <= tseg; j++) { const b = (j / tseg) * TWO_PI, r = Math.cos(b), y = Math.sin(b); pos.push(cx + ox * r * tube, y * tube * sq, cz + oz * r * tube); nor.push(ox * r, y, oz * r); uv.push((i / seg) * per, (j / tseg) * Math.max(B4D.TILE, Math.round((TWO_PI * tube) / B4D.TILE) * B4D.TILE)); } }
	for (let i = 0; i < seg; i++) for (let j = 0; j < tseg; j++) { const a = i * (tseg + 1) + j, b = a + 1, c = a + tseg + 1, d = c + 1; idx.push(a, c, b, b, c, d); }
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeBoundingSphere(); return g;
}
// Cabeza: dos medias esferas (izquierda y derecha) cosidas por el plano central, como en el despiece de la lámina C. Cada
// mitad lleva su tela proyectada desde el lado: la trama solo se corta en la costura central, que da la vuelta.
function b4dHeadGeo(R, rows, seg) {
	const pos = [], nor = [], uv = [], idx = [];
	for (const s of [-1, 1]) {
		const base = pos.length / 3;
		for (let i = 0; i <= rows; i++) { const psi = ((Math.PI / 2) * i) / rows; for (let j = 0; j <= seg; j++) { const be = (j / seg) * TWO_PI, x = s * Math.cos(psi), y = Math.sin(psi) * Math.cos(be), z = Math.sin(psi) * Math.sin(be); pos.push(x * R, y * R, z * R); nor.push(x, y, z); uv.push(R * psi * Math.sin(be) * s, R * psi * Math.cos(be)); } }
		for (let i = 0; i < rows; i++) for (let j = 0; j < seg; j++) { const a = base + i * (seg + 1) + j, b = a + 1, c = a + seg + 1, d = c + 1; if (s > 0) idx.push(a, c, b, b, c, d); else idx.push(a, b, c, b, d, c); }
	}
	const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
	g.parameters = { radius: R }; // la prueba de salientes (QA-45) lee aquí el radio de la cabeza del M-00
	g.computeBoundingSphere(); g.computeBoundingBox();
	return g;
}
// ── [B4D] Rostro cosido (§6.6): las 15 expresiones bordadas. Lienzo de 192 × 192 unidades (384 px) sobre la cara:
// la izquierda de la imagen es la derecha del personaje. P = { eyes, thread, dark, bear, patch, patchBack, cream }.
function b4dFaceTex(kind, blink, P) {
	const tex = canvasTex(384, 384, (g) => {
		g.scale(2, 2); g.clearRect(0, 0, 192, 192); g.lineCap = 'round'; g.lineJoin = 'round';
		if (kind === 'dormilon') kind = 'dormido';
		const ink = P.eyes, bear = !!P.bear, BW = P.bold ? 1.6 : 1, // BW: trazo de partido (la cabeza mide 28–39 px en pantalla)
			 EL = bear ? [71, 92] : [51, 58], ER = bear ? [147, 80] : [141, 58], rx = bear ? 12 : 13, ry = bear ? 15.5 : 22;
		const shadow = (fn) => { g.save(); g.translate(0.8, 1.6); g.globalAlpha = 0.28; g.fillStyle = g.strokeStyle = '#2a1408'; fn(true); g.restore(); };
		// Ojo bordado: óvalo negro en punto de raso (hebras), reborde y un solo brillo.
		const oval = (cx, cy, ax, ay) => {
			shadow(() => { g.beginPath(); g.ellipse(cx, cy, ax + 0.8, ay + 0.8, 0, 0, TWO_PI); g.fill(); });
			g.fillStyle = ink; g.beginPath(); g.ellipse(cx, cy, ax, ay, 0, 0, TWO_PI); g.fill();
			g.save(); g.beginPath(); g.ellipse(cx, cy, ax, ay, 0, 0, TWO_PI); g.clip(); g.strokeStyle = 'rgba(255,255,255,.09)'; g.lineWidth = 0.9; for (let y = cy - ay - ax; y < cy + ay + ax; y += 2.6) { g.beginPath(); g.moveTo(cx - ax, y); g.lineTo(cx + ax, y + ax * 0.7); g.stroke(); } g.restore();
			g.fillStyle = P.cream; g.beginPath(); g.ellipse(cx + ax * 0.22, cy - ay * 0.42, ax * 0.36, ay * 0.24, 0, 0, TWO_PI); g.fill();
		};
		const arc = (cx, cy, r, up, w) => { const d = () => { g.beginPath(); g.arc(cx, cy + (up ? r * 0.5 : -r * 0.5), r, up ? Math.PI * 1.15 : Math.PI * 0.15, up ? Math.PI * 1.85 : Math.PI * 0.85); g.stroke(); }; g.lineWidth = w || 4.5; shadow(d); g.strokeStyle = ink; d(); };
		const spiral = (cx, cy) => { g.lineWidth = 3; g.strokeStyle = ink; g.beginPath(); for (let a = 0; a < 5.2 * Math.PI; a += 0.2) { const r = 1 + a * 1.05; g.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); } g.stroke(); };
		const star = (cx, cy, R, back) => {
			if (back) { shadow(() => { starPath(g, cx, cy, R * 1.42); g.fill(); }); g.fillStyle = back; g.strokeStyle = back; g.lineWidth = 5; starPath(g, cx, cy, R * 1.3); g.fill(); g.stroke(); }
			else shadow(() => { starPath(g, cx, cy, R + 1); g.fill(); });
			g.fillStyle = P.patch; g.strokeStyle = P.patch; g.lineWidth = 2.5; starPath(g, cx, cy, R); g.fill(); g.stroke();
			g.save(); starPath(g, cx, cy, R); g.clip(); const gr = g.createRadialGradient(cx - R * 0.3, cy - R * 0.35, 1, cx, cy, R * 1.1); gr.addColorStop(0, 'rgba(255,255,255,.30)'); gr.addColorStop(1, 'rgba(120,60,0,.22)'); g.fillStyle = gr; g.fillRect(cx - R, cy - R, 2 * R, 2 * R); g.restore();
			g.strokeStyle = 'rgba(120,70,0,.75)'; g.lineWidth = 1.1; g.setLineDash([2.6, 2.4]); starPath(g, cx, cy, R * 0.8); g.stroke(); g.setLineDash([]); // pespunte del parche
		};
		const heart = (cx, cy, R) => { const d = () => { g.beginPath(); g.moveTo(cx, cy + R * 0.9); g.bezierCurveTo(cx - R * 1.5, cy - R * 0.2, cx - R * 0.6, cy - R * 1.2, cx, cy - R * 0.35); g.bezierCurveTo(cx + R * 0.6, cy - R * 1.2, cx + R * 1.5, cy - R * 0.2, cx, cy + R * 0.9); g.fill(); }; shadow(d); g.fillStyle = '#C8323A'; d(); };
		const brow = (cx, cy, a, len, w) => { const d = () => { g.beginPath(); g.moveTo(cx - len * Math.cos(a), cy - len * Math.sin(a)); g.lineTo(cx + len * Math.cos(a), cy + len * Math.sin(a)); g.stroke(); }; g.lineWidth = w || 5.5; shadow(d); g.strokeStyle = ink; d(); };
		const tears = (n) => { g.fillStyle = '#5AA6D6'; for (const e of bear ? [EL] : [EL, ER]) for (let i = 0; i < n; i++) { const x = e[0], y = e[1] + ry + 9 + i * 15; g.beginPath(); g.moveTo(x, y - 8); g.quadraticCurveTo(x + 7, y + 4, x, y + 7); g.quadraticCurveTo(x - 7, y + 4, x, y - 8); g.fill(); } };
		// Un ojo según la expresión; en el oso, el ojo izquierdo del personaje es siempre el parche cosido (C-34).
		const eye = (e, right, what, k) => {
			if (bear && right) return;
			const sc = k || 1;
			if (what === 'open') { if (blink) arc(e[0], e[1], rx * 1.1, false); else oval(e[0], e[1], rx * sc, ry * sc); }
			else if (what === 'up') arc(e[0], e[1], rx * 1.15, true);
			else if (what === 'down') arc(e[0], e[1], rx * 1.15, false);
			else if (what === 'spiral') spiral(e[0], e[1]);
			else if (what === 'star') star(e[0], e[1], bear ? 14 : 16, null);
			else if (what === 'heart') heart(e[0], e[1], bear ? 11 : 13);
			else if (what === 'dot') { if (blink) arc(e[0], e[1], rx * 0.9, false); else { g.fillStyle = ink; g.beginPath(); g.ellipse(e[0], e[1], rx * 0.55, rx * 0.62, 0, 0, TWO_PI); g.fill(); } }
			else if (what === 'wink') { g.lineWidth = 4.5; g.strokeStyle = ink; g.beginPath(); g.moveTo(e[0] - 9, e[1] - 9); g.lineTo(e[0] + 7, e[1]); g.lineTo(e[0] - 9, e[1] + 9); g.stroke(); }
			else if (what === 'lid') { if (blink) arc(e[0], e[1], rx * 1.1, false); else { oval(e[0], e[1] + 3, rx, ry * 0.72); g.lineWidth = 4.5; g.strokeStyle = ink; g.beginPath(); g.moveTo(e[0] - rx - 3, e[1] - ry * 0.3); g.lineTo(e[0] + rx + 3, e[1] - ry * 0.3); g.stroke(); } }
		};
		const eyes = (l, r, k) => { eye(EL, false, l, k); eye(ER, true, r || l, k); };
		// Boca. Blandito: sonrisa cosida que nace del nudo de reparación. Oso: boca sobre el hocico de borrega.
		const stroke = (d, w) => { g.lineWidth = (w || 4.4) * BW; shadow(d); g.strokeStyle = P.dark; d(); };
		const mouth = (type) => {
			const tongue = (x, y) => { g.fillStyle = '#D9627A'; g.beginPath(); g.ellipse(x, y, 9, 6, 0, 0, TWO_PI); g.fill(); };
			if (bear) {
				const cx = 96, cy = 146;
				if (type !== 'o') stroke(() => { g.beginPath(); g.moveTo(cx, cy - 15); g.lineTo(cx, cy - 6); g.stroke(); }, 3.3);
				if (type === 'sonrisa' || type === 'picara') stroke(() => { g.beginPath(); g.moveTo(cx - 17, cy - 8); g.quadraticCurveTo(cx - 9, cy + 4, cx, cy - 6); g.quadraticCurveTo(cx + 9, cy + 4, cx + 17, cy - (type === 'picara' ? 13 : 8)); g.stroke(); }, 3.3);
				else if (type === 'abierta' || type === 'lengua') { g.fillStyle = P.dark; g.beginPath(); g.moveTo(cx - 16, cy - 6); g.quadraticCurveTo(cx, cy - 2, cx + 16, cy - 6); g.quadraticCurveTo(cx + 12, cy + 15, cx, cy + 15); g.quadraticCurveTo(cx - 12, cy + 15, cx - 16, cy - 6); g.fill(); tongue(cx, cy + 9); }
				else if (type === 'o') { g.fillStyle = P.dark; g.beginPath(); g.ellipse(cx, cy + 3, 6.5, 8.5, 0, 0, TWO_PI); g.fill(); }
				else if (type === 'plana') stroke(() => { g.beginPath(); g.moveTo(cx - 14, cy - 4); g.lineTo(cx + 14, cy - 4); g.stroke(); }, 3.3);
				else if (type === 'triste') stroke(() => { g.beginPath(); g.moveTo(cx - 15, cy + 2); g.quadraticCurveTo(cx, cy - 13, cx + 15, cy + 2); g.stroke(); }, 3.3);
				else if (type === 'ondas') stroke(() => { g.beginPath(); g.moveTo(cx - 17, cy - 2); g.quadraticCurveTo(cx - 9, cy - 10, cx - 2, cy - 2); g.quadraticCurveTo(cx + 6, cy + 6, cx + 17, cy - 3); g.stroke(); }, 3.3);
				else if (type === 'dientes') { g.fillStyle = P.cream; g.strokeStyle = P.dark; g.lineWidth = 2.4; g.beginPath(); g.rect(cx - 15, cy - 6, 30, 13); g.fill(); g.stroke(); g.beginPath(); for (const x of [-7.5, 0, 7.5]) { g.moveTo(cx + x, cy - 6); g.lineTo(cx + x, cy + 7); } g.stroke(); }
				return;
			}
			const x0 = 30, y0 = 122, x1 = 166, y1 = 104; // comisura del nudo (derecha del personaje) y comisura alta
			if (type === 'sonrisa') stroke(() => { g.beginPath(); g.moveTo(x0, y0); g.bezierCurveTo(62, 152, 122, 156, x1, y1); g.stroke(); g.beginPath(); g.moveTo(x1 - 5, y1 - 3); g.lineTo(x1 + 3, y1 + 2); g.stroke(); });
			else if (type === 'picara') stroke(() => { g.beginPath(); g.moveTo(x0, y0); g.bezierCurveTo(70, 144, 130, 140, x1, y1 - 12); g.stroke(); });
			else if (type === 'abierta' || type === 'lengua') { const d = () => { g.beginPath(); g.moveTo(x0, y0); g.bezierCurveTo(62, 134, 122, 136, x1, y1); g.bezierCurveTo(140, 168, 60, 172, x0, y0); g.fill(); }; shadow(d); g.fillStyle = P.dark; d(); tongue(100, 156); }
			else if (type === 'plana') stroke(() => { g.beginPath(); g.moveTo(x0, y0); g.lineTo(150, 124); g.stroke(); });
			else if (type === 'triste') stroke(() => { g.beginPath(); g.moveTo(x0, y0); g.bezierCurveTo(66, 108, 126, 108, 158, 132); g.stroke(); });
			else if (type === 'o') { g.fillStyle = P.dark; g.beginPath(); g.ellipse(100, 138, 12, 16, 0, 0, TWO_PI); g.fill(); }
			else if (type === 'ondas') stroke(() => { g.beginPath(); g.moveTo(x0, y0); g.quadraticCurveTo(52, 108, 74, 126); g.quadraticCurveTo(96, 146, 118, 126); g.quadraticCurveTo(140, 108, 160, 124); g.stroke(); });
			else if (type === 'dientes') { stroke(() => { g.beginPath(); g.moveTo(x0, y0); let up = true; for (let x = x0 + 12; x <= 156; x += 12) { g.lineTo(x, up ? 132 : 118); up = !up; } g.stroke(); }); }
			// Nudo de reparación: tres puntadas de hilo mostaza en la comisura, cada una con sus dos agujeros.
			for (let k = 0; k < 3; k++) { const x = x0 - 5 + k * 7.6, y = y0 + k * 3.6, dx = 4.4, dy = 9; g.fillStyle = 'rgba(30,14,6,.75)'; for (const s of [-1, 1]) { g.beginPath(); g.arc(x - s * dx, y - s * dy, 1.5, 0, TWO_PI); g.fill(); } g.lineWidth = 4.2 * (P.bold ? 1.3 : 1); shadow(() => { g.beginPath(); g.moveTo(x - dx, y - dy); g.lineTo(x + dx, y + dy); g.stroke(); }); g.strokeStyle = P.thread; g.beginPath(); g.moveTo(x - dx * 0.85, y - dy * 0.85); g.lineTo(x + dx * 0.85, y + dy * 0.85); g.stroke(); g.strokeStyle = 'rgba(255,255,255,.35)'; g.lineWidth = 0.9; g.beginPath(); g.moveTo(x - dx * 0.6 - 0.8, y - dy * 0.6); g.lineTo(x + dx * 0.6 - 0.8, y + dy * 0.6); g.stroke(); }
		};
		// Marcas fijas del oso (C-34): parche de estrella, ceja de fieltro y dos cruces en la frente.
		let ownBrow = false;
		const cross = (x, y, s) => { g.lineWidth = 3 * BW; const d = () => { g.beginPath(); g.moveTo(x - s, y - s); g.lineTo(x + s, y + s); g.moveTo(x + s, y - s); g.lineTo(x - s, y + s); g.stroke(); }; shadow(d); g.strokeStyle = P.cream; d(); };
		switch (kind) {
			case 'curioso': eye(EL, false, 'open'); eye(ER, true, 'open', 1.25); brow(bear ? EL[0] : ER[0], (bear ? EL[1] : ER[1]) - ry - 12, -0.3, 11, 4); ownBrow = true; mouth('sonrisa'); break;
			case 'enfadado': case 'ceno': eyes('open'); brow(EL[0], EL[1] - ry - 5, 0.5, 13); if (!bear) brow(ER[0], ER[1] - ry - 5, -0.5, 13); ownBrow = true; mouth('plana'); break;
			case 'fiero': eyes('lid'); brow(EL[0], EL[1] - ry - 2, 0.6, 14); if (!bear) brow(ER[0], ER[1] - ry - 2, -0.6, 14); ownBrow = true; mouth('dientes'); break;
			case 'dormido': eyes('down'); mouth('o'); g.fillStyle = '#5AA6D6'; g.font = '900 22px Arial'; g.fillText('z', 158, 34); g.font = '900 15px Arial'; g.fillText('z', 174, 20); break;
			case 'lengua': eyes('up'); mouth('lengua'); break;
			case 'guino': eye(EL, false, 'open'); eye(ER, true, 'wink'); if (bear) { ownBrow = true; brow(EL[0], EL[1] - ry - 8, -0.2, 12, 4.5); } mouth('sonrisa'); break;
			case 'corazones': eyes('heart'); mouth('abierta'); break;
			case 'llorando': eyes('open'); tears(2); brow(EL[0], EL[1] - ry - 8, -0.4, 11, 4); if (!bear) brow(ER[0], ER[1] - ry - 8, 0.4, 11, 4); ownBrow = true; mouth('triste'); break;
			case 'poker': eyes('dot'); mouth('plana'); break;
			case 'picaro': eyes('lid'); brow(bear ? EL[0] : ER[0], (bear ? EL[1] : ER[1]) - ry - 9, -0.35, 12, 4); ownBrow = true; mouth('picara'); break;
			case 'estrellas': eyes('star'); mouth('abierta'); break;
			case 'risa': eyes('up'); tears(1); mouth('abierta'); break;
			case 'sorpresa': eyes('open', 'open', 1.22); brow(EL[0], EL[1] - ry * 1.22 - 9, -0.15, 10, 3.6); if (!bear) brow(ER[0], ER[1] - ry * 1.22 - 9, 0.15, 10, 3.6); ownBrow = true; mouth('o'); break;
			case 'espiral': eyes('spiral'); mouth('ondas'); break;
			default: eyes('open'); mouth('sonrisa'); // alegre
		}
		if (bear) {
			if (P.brow && !ownBrow) brow(EL[0] + 1, EL[1] - ry - 4, 0.36, 18, 7.5); // ceja inclinada de fieltro
			if (P.patchBack) star(ER[0], ER[1], 20, P.patchBack);
			if (P.marks) { cross(50, 32, 6.2); cross(68, 28, 6.2); }
		}
	});
	tex.anisotropy = 4;
	return tex;
}
// Etiqueta dorsal: lona crema con pespunte (dos agujeros por puntada) y el número con la tinta de más contraste.
function b4dLabelTex(color, number, thread) {
	const key = ['lab', color, number, thread].join('|'); if (B4D.tex[key]) return B4D.tex[key];
	return (B4D.tex[key] = canvasTex(216, 264, (g, w, h) => {
		g.fillStyle = color; g.fillRect(0, 0, w, h);
		g.globalCompositeOperation = 'multiply'; g.fillStyle = g.createPattern(b4dTile('lona').col, 'repeat'); g.fillRect(0, 0, w, h); g.globalCompositeOperation = 'source-over';
		g.strokeStyle = 'rgba(60,34,14,.35)'; g.lineWidth = 5; g.strokeRect(2.5, 2.5, w - 5, h - 5);
		const m = 17, st = (x0, y0, x1, y1) => { const n = Math.round(Math.hypot(x1 - x0, y1 - y0) / 26); for (let i = 0; i < n; i++) { const a = (i + 0.2) / n, b = (i + 0.8) / n, ax = x0 + (x1 - x0) * a, ay = y0 + (y1 - y0) * a, bx = x0 + (x1 - x0) * b, by = y0 + (y1 - y0) * b; g.fillStyle = 'rgba(40,20,8,.7)'; for (const [x, y] of [[ax, ay], [bx, by]]) { g.beginPath(); g.arc(x, y, 2.4, 0, TWO_PI); g.fill(); } g.strokeStyle = 'rgba(40,20,8,.35)'; g.lineWidth = 5.5; g.lineCap = 'round'; g.beginPath(); g.moveTo(ax + 1, ay + 1.5); g.lineTo(bx + 1, by + 1.5); g.stroke(); g.strokeStyle = thread; g.lineWidth = 3.6; g.beginPath(); g.moveTo(ax, ay); g.lineTo(bx, by); g.stroke(); } };
		st(m, m, w - m, m); st(w - m, m, w - m, h - m); st(w - m, h - m, m, h - m); st(m, h - m, m, m);
		drawNumber(g, number, w / 2, h / 2, w - 52, h - 84, inkFor(color));
	}));
}
// Parche de fieltro cosido (peto con estrella, remiendo con «x», bolsillo del lastre): color, pespunte y motivo.
function b4dPatchTex(kind, color, detail, thread) {
	const key = ['patch', kind, color, detail, thread].join('|'); if (B4D.tex[key]) return B4D.tex[key];
	return (B4D.tex[key] = canvasTex(160, kind === 'peto' ? 240 : 160, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		const rr = (x, y, ww, hh, r) => { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + ww, y, x + ww, y + hh, r); g.arcTo(x + ww, y + hh, x, y + hh, r); g.arcTo(x, y + hh, x, y, r); g.arcTo(x, y, x + ww, y, r); g.closePath(); };
		if (kind === 'oval') { g.beginPath(); g.ellipse(w / 2, h / 2, w / 2 - 3, h / 2 - 3, 0, 0, TWO_PI); } else rr(3, 3, w - 6, h - 6, kind === 'peto' ? 10 : 14);
		g.fillStyle = color; g.fill(); g.save(); g.clip();
		g.globalCompositeOperation = 'multiply'; g.fillStyle = g.createPattern(b4dTile(kind === 'oval' ? 'lona' : 'fieltro').col, 'repeat'); g.fillRect(0, 0, w, h); g.globalCompositeOperation = 'source-over';
		const sh = g.createLinearGradient(0, 0, 0, h); sh.addColorStop(0, 'rgba(255,255,255,.10)'); sh.addColorStop(1, 'rgba(0,0,0,.14)'); g.fillStyle = sh; g.fillRect(0, 0, w, h); g.restore();
		g.strokeStyle = 'rgba(30,14,6,.4)'; g.lineWidth = 3; g.stroke();
		g.setLineDash([9, 7]); g.lineCap = 'round'; g.lineWidth = 3.4; g.strokeStyle = thread;
		if (kind === 'oval') { g.beginPath(); g.ellipse(w / 2, h / 2, w / 2 - 15, h / 2 - 15, 0, 0, TWO_PI); } else rr(14, 14, w - 28, h - 28, 8);
		g.stroke(); g.setLineDash([]);
		if (kind === 'peto') { const cx = w / 2, cy = h * 0.4, R = 46; g.fillStyle = 'rgba(40,10,6,.35)'; starPath(g, cx + 1.5, cy + 3, R + 1); g.fill(); g.fillStyle = detail; g.strokeStyle = detail; g.lineWidth = 5; g.lineJoin = 'round'; starPath(g, cx, cy, R); g.fill(); g.stroke(); const gr = g.createRadialGradient(cx - 14, cy - 16, 2, cx, cy, R * 1.1); gr.addColorStop(0, 'rgba(255,255,255,.28)'); gr.addColorStop(1, 'rgba(120,60,0,.2)'); g.fillStyle = gr; starPath(g, cx, cy, R); g.fill(); }
		if (kind === 'equis') { g.strokeStyle = detail; g.lineWidth = 7; const cx = w / 2, cy = h / 2, s = 26; g.beginPath(); g.moveTo(cx - s, cy - s); g.lineTo(cx + s, cy + s); g.moveTo(cx + s, cy - s); g.lineTo(cx - s, cy + s); g.stroke(); }
	}));
}
// ── [B4D] Cuerpo de peluche ────────────────────────────────────────────────────────────────────────────
// Medidas de arte de la maqueta por complexión (studs; y relativa a la articulación que lleva la pieza; anillos [y, rx, rz]).
const B4D_SHAPE = {
	blandito: {
		torso: [[-0.52, 1.1, 0.88], [-0.42, 1.1, 0.88], [0, 1.07, 0.85], [0.5, 1.01, 0.78], [0.9, 0.98, 0.72], [1.15, 0.84, 0.64], [1.34, 0.6, 0.52], [1.62, 0.46, 0.44]],
		hips: [[-0.46, 0.5, 0.42], [-0.3, 0.98, 0.77], [0, 1.03, 0.82], [0.3, 0.98, 0.78], [0.52, 0.9, 0.72]],
		arm: 0.34, cap: 0.37, fore: 0.32, mitt: [0.43, 0.47, 0.34], thumb: [0.17, 0.25, 0.18], thigh: 0.52, leg: 0.42, boot: [0.56, 0.44, 0.76], bootOut: 0.06,
	},
	oso: {
		torso: [[-0.52, 1.14, 0.95], [-0.4, 1.16, 0.96], [0, 1.15, 0.95], [0.5, 1.08, 0.86], [0.9, 1.02, 0.78], [1.15, 0.9, 0.68], [1.34, 0.66, 0.56], [1.62, 0.5, 0.46]],
		hips: [[-0.5, 0.56, 0.48], [-0.32, 1.04, 0.85], [0, 1.1, 0.91], [0.3, 1.06, 0.88], [0.52, 0.96, 0.8]],
		arm: 0.4, cap: 0.42, fore: 0.39, mitt: [0.47, 0.48, 0.42], thumb: [0.17, 0.22, 0.18], thigh: 0.6, leg: 0.52, boot: [0.66, 0.47, 0.84], bootOut: 0.1,
	},
};
const b4dUvShift = (geo, du, dv) => { const uv = geo.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) + du, uv.getY(i) + dv); return geo; };
// Viste el cuerpo de peluche sobre las articulaciones de la figura. Devuelve las superficies para coser accesorios.
function b4dBody(m, S, S0, look, match, keep) {
	const bear = S.species === 'Oso', SH = B4D_SHAPE[bear ? 'oso' : 'blandito'], PL = S.plush, CL = S.cloth, j = m.j, M = m.mats, cb = !!(look && look.colorblind);
	const TP = b4dTeam(m.team, cb), kit = b4dKit(m.team, cb), F = 1.5 * Math.PI, K = 0.5 * Math.PI;
	const hipsY = j.hips.position.y, waistY = hipsY + j.waist.position.y, shRel = j.shL.position.y, elLen = -j.elL.position.y, knLen = -j.knL.position.y, anLen = -j.anL.position.y, ankleY = hipsY - knLen - anLen;
	const add = (parent, geo, mat, x, y, z, shadow) => { const o = new THREE.Mesh(geo, mat); o.position.set(x || 0, y || 0, z || 0); o.castShadow = shadow !== false; parent.add(o); return keep(o); };
	for (const [o] of m.origMat) o.visible = false; // el cuerpo común queda debajo, oculto (vuelve al cambiar de molde)
	// Telas. La camiseta del Blandito es la del equipo (también fuera del partido, como en las láminas A, B y E).
	const V0 = kit.stripes ? kit.white0 - 0.66 : -0.05; // fase del estampado: raya blanca desde 0,66 sobre la cintura; lunar centrado
	const kitMat = () => b4dMat('#ffffff', kit, S), fur = (c, t) => b4dMat(c, t, S);
	const E = (look && look.equip) || {}, START = typeof DEFAULT_EQUIP !== 'undefined' ? DEFAULT_EQUIP : {};
	const ownPants = kitOwner(E.pantalon, START.pantalon) === 'Molde', ownBoots = kitOwner(E.botas, START.botas) === 'Molde';
	const jersey = bear ? fur(S.fur, CL.torso) : kitMat(), limb = fur(S.legs, CL.legs), arm = bear ? fur(S.fur, CL.torso) : jersey;
	const pants = ownPants ? fur(S.pants, CL.pants) : fur('#' + M.shorts.color.getHexString(), 'algodon'); // [C-33] el pantalón del catálogo manda
	if (!ownPants && M.shorts.emissiveIntensity) { pants.emissive.copy(M.shorts.emissive); pants.emissiveIntensity = M.shorts.emissiveIntensity; }
	const boots = ownBoots ? fur(S.boots, CL.boots) : fur('#' + M.boot.color.getHexString(), 'lona'); // [C-33] ídem con las botas
	if (!ownBoots && M.boot.emissiveIntensity) { boots.emissive.copy(M.boot.emissive); boots.emissiveIntensity = M.boot.emissiveIntensity; }
	const gloveCol = match || !S0.gloves ? TP.color : S0.gloves, glove = fur(gloveCol, CL.gloves);
	const cream = bear ? S.cuff : S.boots, th = S.thread, stitchA = b4dStitchMat(bear ? th : cream, false, true, S), stitchB = b4dStitchMat(th, false, true, S), stitchBoot = b4dStitchMat(bear ? th : shade(S.boots, -0.3), false, true, S);
	const sew = (parent, B, mat) => { if (B.idx.length) { const o = b4dBatchMesh(B, mat, 2); parent.add(o); keep(o); } };
	// Torso (cintura) y cadera: superficies de revolución.
	const tr = SH.torso.map((q) => q.slice()), hemY = PL.hem - waistY - 0.02; tr[0][0] = hemY; tr[1][0] = hemY + 0.1; // bajo de la prenda a PL.hem del suelo
	const LT = b4dLathe(tr), LH = b4dLathe(SH.hips);
	const torso = add(j.waist, LT.geo(18, 8, 6, V0, 't'), jersey);
	add(j.hips, LH.geo(16, 4, 6, 0, 'bt'), pants);
	const headBottom = j.neck.position.y + m.headG.position.y - HEAD_R * ((S.headScale || [1, 1, 1])[1]);
	const sw = b4dBatch(), sh = b4dBatch();
	b4dRibbon(sw, LT.ring(hemY + 0.08, 20), 0.1, 0.012, 0.19, true); // pespunte del bajo
	if (!bear) {
		// Cuello redondo de la camiseta con su pespunte: tapa collarCover de la cabeza.
		const cy = headBottom + PL.collarCover - 0.11, Rx = 0.57, Rz = 0.53, tb = 0.11;
		add(j.waist, b4dRing(Rx, Rz, tb, 16, 5), fur(TP.color, CL.torso), 0, cy, 0);
		b4dRibbon(sw, Array.from({ length: 17 }, (_, i) => { const a = (i / 16) * TWO_PI, o = new THREE.Vector3(-Math.cos(a), 0.35, Math.sin(a)).normalize(); return { p: new THREE.Vector3(-(Rx + tb * 0.93) * Math.cos(a), cy + tb * 0.32, (Rz + tb * 0.93) * Math.sin(a)), n: o }; }), 0.085, 0.012, 0.17, true);
		// Costuras ranglán del hombro (lámina C): del cuello a la axila, por delante y por detrás.
		for (const s of [-1, 1]) for (const c of [F, K]) b4dRibbon(sw, LT.line((t) => [c + s * (c === F ? -1 : 1) * (0.42 + 0.5 * t), 1.26 - 0.62 * t], 4), 0.085, 0.012, 0.17);
		b4dRibbon(sh, LH.line((t) => [F, -0.34 + 0.5 * t], 3), 0.085, 0.012, 0.17); // costura central del pantalón
	}
	sew(j.waist, sw, stitchA); sew(j.hips, sh, stitchB);
	// Etiqueta dorsal (Molds.BackLabel): parche de lona cosido sobre la espalda, con el número dinámico (QA-56).
	const BL = MOLDC.BackLabel, ly = BL.centerY - waistY, da = BL.width / 2 / LT.at(ly)[0], num = look && look.number !== undefined ? look.number : 10;
	const lab = add(j.waist, LT.patch(K - da, K + da, ly - BL.height / 2, ly + BL.height / 2, 0.04), b4dMat('#ffffff', { map: b4dLabelTex(S.trim || BL.color, num, bear ? th : shade(BL.color, -0.32)), normalMap: null }, S), 0, 0, 0, false); lab.renderOrder = 3; lab.userData.b4dLabel = true;
	// Frontal (zona reservada, §6.4). Oso: en partido, panel del equipo con su estampado; fuera, el peto rojo con la estrella.
	if (bear) {
		if (match) {
			const a = 0.9, y0 = -0.24, y1 = 1.16, sp = b4dBatch();
			add(j.waist, LT.patch(F - a, F + a, y0, y1, 0.022, true, V0, true), kitMat(), 0, 0, 0, false);
			for (const fn of [(t) => [F - a + 2 * a * t, y1], (t) => [F - a + 2 * a * t, y0], (t) => [F - a, y0 + (y1 - y0) * t], (t) => [F + a, y0 + (y1 - y0) * t]]) b4dRibbon(sp, LT.line(fn, 6).map((q) => ({ p: q.p.addScaledVector(q.n, 0.022), n: q.n })), 0.085, 0.01, 0.17);
			sew(j.waist, sp, b4dStitchMat('#F3EBDD', false, true, S));
		} else if (S0.front) {
			const FR = S0.front, c = F + 0.3, w = 0.4;
			add(j.waist, LT.patch(c - w, c + w, -0.18, 1.14, 0.03), b4dMat('#ffffff', { map: b4dPatchTex('peto', FR.detail2, FR.detail, cream), normalMap: null }, S, { transparent: true, alphaTest: 0.5 }), 0, 0, 0, false);
		}
	}
	// Bolsillo del lastre (lámina B, perfil): lona miel, detrás y a la derecha de la cadera.
	if (S.pocket) {
		const q = LH.on(K + 1.0, 0.06), pk = add(j.hips, b4dBlob(0.36, 0.3, 0.13, 10, 5), fur(S.pocket, 'lona'), 0, 0, 0); pk.position.copy(q.p).addScaledVector(q.n, 0.03); pk.quaternion.setFromUnitVectors(OUT_Z, q.n);
		const sp = b4dBatch(); b4dRibbon(sp, Array.from({ length: 13 }, (_, i) => { const a = (i / 12) * TWO_PI, x = Math.cos(a) * 0.27, y = Math.sin(a) * 0.22, z = 0.13 * Math.sqrt(Math.max(0, 1 - (x / 0.36) ** 2 - (y / 0.3) ** 2)); return { p: new THREE.Vector3(x, y, z), n: new THREE.Vector3(x / 0.36 ** 2, y / 0.3 ** 2, z / 0.13 ** 2).normalize() }; }), 0.07, 0.01, 0.14, true);
		pk.add(b4dBatchMesh(sp, b4dStitchMat(shade(S.pocket, -0.35), false, true, S), 2));
	}
	// Brazalete (zona reservada): del equipo en partido; fuera, el brazalete oscuro de la lámina en la misma muñeca.
	const bandTex = () => { const key = 'band|' + m.team + cb; return B4D.tex[key] || (B4D.tex[key] = (() => { const t = canvasTex(64, 32, (g, w, h) => { g.fillStyle = TP.color; g.fillRect(0, 0, w, h); g.fillStyle = '#ffffff'; if (TP.pattern === 'Rayas') g.fillRect(0, h * 0.34, w, h * 0.32); else { g.beginPath(); g.arc(w / 2, h / 2, h * 0.26, 0, TWO_PI); g.fill(); } }); t.wrapS = THREE.RepeatWrapping; t.repeat.set(4, 1 / 0.24); return t; })()); };
	for (const [side, sx] of [['L', -1], ['R', 1]]) {
		const shJ = j['sh' + side], el = j['el' + side], hip = j['hip' + side], kn = j['kn' + side], an = j['an' + side];
		// Brazo: hombro, manga, antebrazo, puño y manopla con pulgar. Brazo de PL.arm con manopla de PL.mitt (ficha).
		const wr = -(PL.arm - elLen - PL.mitt), vS = shRel + V0, mt = SH.mitt, tb = SH.thumb;
		add(shJ, b4dUvShift(b4dBlob(SH.cap, SH.cap, SH.cap, 8, 5), 0, vS - (Math.PI * SH.cap) / 2), arm);
		add(shJ, b4dTube([[-elLen - 0.08, SH.arm - 0.01], [-0.45, SH.arm], [0.1, SH.arm + 0.02]]).geo(10, 1, 2, vS, ''), arm);
		add(el, b4dTube([[wr - 0.04, SH.fore], [-0.1, SH.fore + 0.01], [0.12, SH.arm]]).geo(10, 1, 2, vS - elLen, 't'), arm);
		add(el, b4dBlob(mt[0], mt[1], mt[2], 10, 7), glove, 0, wr - PL.mitt + mt[1], 0); // manopla (zona reservada al equipo)
		const tm = add(el, b4dBlob(tb[0], tb[1], tb[2], 6, 5), glove, -sx * (mt[0] - 0.04), wr - PL.mitt + mt[1] + 0.12, -0.13); tm.rotation.z = -sx * 0.55;
		const band = S.braceletSide === side && (match || !bear); // el oso lleva puños crema; en partido, el brazalete del equipo
		if (band) { const r = SH.fore + 0.055, bm = match ? b4dMat('#ffffff', { map: bandTex(), normalMap: null }, S) : fur(S.cuff, 'fieltro'); add(el, b4dTube([[-0.12, r], [0, r + 0.012], [0.12, r]]).geo(12, 2, 1, 0.12, ''), bm, 0, wr + 0.1, 0).userData.b4dBand = true; }
		else add(el, b4dRing(SH.fore + 0.015, SH.fore + 0.015, 0.09, 10, 5, 1.25), bear ? fur(S.cuff, 'borrega') : fur(shade(gloveCol, -0.12), CL.gloves), 0, wr + 0.03, 0);
		if (band || !bear) { const sp = b4dBatch(), r = SH.fore + (band ? 0.07 : 0.012); for (const y of band ? [wr + 0.03, wr + 0.17] : [wr + 0.2]) b4dRibbon(sp, Array.from({ length: 11 }, (_, i) => { const a = (i / 10) * TWO_PI; return { p: new THREE.Vector3(-r * Math.cos(a), y, r * Math.sin(a)), n: new THREE.Vector3(-Math.cos(a), 0, Math.sin(a)) }; }), 0.07, 0.01, 0.15, true); sew(el, sp, band ? b4dStitchMat(match ? '#F3EBDD' : th, false, true, S) : stitchA); }
		// Pierna: pernera del pantalón corto, pierna de tela y bota ancha y redonda.
		const hem = PL.shortsHem - hipsY, TS = b4dTube([[hem, SH.thigh + 0.035], [hem + 0.14, SH.thigh + 0.02], [-0.12, SH.thigh], [0.2, SH.thigh - 0.12]]);
		add(hip, TS.geo(12, 2, 3, 0, 'b'), pants);
		add(hip, b4dTube([[-knLen - 0.14, SH.leg], [hem + 0.1, SH.leg]]).geo(10, 1, 2.5, 0, ''), limb);
		add(kn, b4dTube([[-anLen - 0.1, SH.leg * 0.97], [-0.3, SH.leg], [0.14, SH.leg]]).geo(10, 1, 2.5, 0, 't'), limb);
		const sp = b4dBatch(); b4dRibbon(sp, TS.ring(hem + 0.09, 12), 0.085, 0.012, 0.17, true);
		if (bear) b4dRibbon(sp, TS.line((t) => [F - sx * 0.2, hem + 0.12 + 0.5 * t], 4), 0.085, 0.012, 0.17); // costura de la pernera
		sew(hip, sp, stitchB);
		if (bear && S.patch && side === 'L' && ownPants) add(hip, TS.patch(F + 0.02, F + 0.98, hem + 0.1, hem + 0.6, 0.025), b4dMat('#ffffff', { map: b4dPatchTex('equis', S.patch, cream, th), normalMap: null }, S, { transparent: true, alphaTest: 0.5 }), 0, 0, 0, false); // remiendo verde con «x»
		const bt = SH.boot, flat = 0.8, bc = new THREE.Vector3(sx * SH.bootOut, -ankleY + flat * bt[1], -0.2);
		add(an, b4dBlob(bt[0], bt[1], bt[2], 10, 6, flat), boots, bc.x, bc.y, bc.z);
		add(an, b4dRing(SH.leg + 0.03, SH.leg + 0.03, 0.075, 10, 4), boots, 0, PL.bootTop - ankleY - 0.04, 0);
		const sb = b4dBatch(); b4dRibbon(sb, Array.from({ length: 17 }, (_, i) => b4dOnBlob(bc, bt[0], bt[1], bt[2], (i / 16) * TWO_PI, -0.52)), 0.085, 0.012, 0.18, true); // costura de la suela
		if (bear) { b4dRibbon(sb, Array.from({ length: 6 }, (_, i) => b4dOnBlob(bc, bt[0], bt[1], bt[2], 0, -0.45 + (i / 5) * 1.5)), 0.085, 0.012, 0.18); const sk = b4dBatch(); b4dRibbon(sk, b4dTube([[-anLen, SH.leg], [0, SH.leg]]).line((t) => [F, -anLen * 0.7 + anLen * 0.6 * t], 3), 0.085, 0.012, 0.17); sew(kn, sk, stitchB); }
		sew(an, sb, stitchBoot);
	}
	m.b4d = { LT, LH, SH, bear, torso, F, K, th, cream };
	return m.b4d;
}
// Contorno fino para el partido (el peluche no lleva tinta gruesa): casco invertido del color del hilo oscuro.
const B4D_INK = {};
function b4dInk(parts, color, k) {
	const mat = B4D_INK[color] || (B4D_INK[color] = new THREE.MeshBasicMaterial({ color, side: THREE.BackSide }));
	for (const root of parts) { const list = []; root.traverse((o) => { if (o.isMesh && o.castShadow && !o.userData.b4dDetail && !o.userData.ink) list.push(o); }); for (const o of list) { if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere(); if (o.geometry.boundingSphere.radius < 0.3) continue; const c = new THREE.Mesh(o.geometry, mat); c.scale.setScalar(k); c.userData.ghostSkip = true; c.userData.ink = true; o.add(c); } }
}
// Cabeza del peluche: dos medias esferas con la costura central de puntadas (surco y agujeros horneados).
function b4dHead(H, S) {
	const hs = S.headScale || [1, 1, 1], R = HEAD_R, hm = new THREE.Mesh(b4dHeadGeo(R, 6, 20), b4dMat(S.fur, S.cloth.head, S));
	hm.scale.set(hs[0], hs[1], hs[2]); hm.castShadow = true; H.add(hm);
	// La costura da la vuelta: de la barbilla a la nuca por la coronilla. En el oso, por delante acaba en el hocico.
	const B = b4dBatch(), a0 = -(Math.PI - 0.42), a1 = S.muzzle ? 1.38 : Math.PI - 0.42, n = 40, pts = [];
	for (let i = 0; i <= n; i++) { const a = a0 + ((a1 - a0) * i) / n; pts.push({ p: new THREE.Vector3(0, R * Math.cos(a) * hs[1], -R * Math.sin(a) * hs[2]), n: new THREE.Vector3(0, Math.cos(a) / hs[1], -Math.sin(a) / hs[2]).normalize() }); }
	b4dRibbon(B, pts, 0.31, 0.026, 0.25);
	H.add(b4dBatchMesh(B, b4dStitchMat(S.thread, true, false, S), 5));
	return hm;
}
// Lienzo de rostro del peluche: casquete sobre la cara (más alto que el de serie, para las cruces de la frente). Con
// hocico, el lienzo sube sobre él para que la boca quede cosida en la borrega.
function b4dFaceGeo(mz) {
	const g = new THREE.SphereGeometry(HEAD_R + 0.016, mz ? 16 : 14, mz ? 12 : 10, 1.5 * Math.PI - 0.85, 1.7, 0.773, 1.657); // presupuesto: ≤ 4.000 triángulos por molde
	if (mz) {
		const pos = g.attributes.position, v = new THREE.Vector3();
		for (let i = 0; i < pos.count; i++) {
			v.fromBufferAttribute(pos, i).normalize();
			const A = (v.x / mz.r[0]) ** 2 + (v.y / mz.r[1]) ** 2 + (v.z / mz.r[2]) ** 2, Bq = -2 * ((v.x * mz.c[0]) / mz.r[0] ** 2 + (v.y * mz.c[1]) / mz.r[1] ** 2 + (v.z * mz.c[2]) / mz.r[2] ** 2), Cq = (mz.c[0] / mz.r[0]) ** 2 + (mz.c[1] / mz.r[1]) ** 2 + (mz.c[2] / mz.r[2]) ** 2 - 1, D = Bq * Bq - 4 * A * Cq;
			const t = D > 0 ? (-Bq + Math.sqrt(D)) / (2 * A) : 0, r = Math.max(HEAD_R, t) + (t > HEAD_R ? 0.022 : 0.016);
			pos.setXYZ(i, v.x * r, v.y * r, v.z * r);
		}
		g.computeVertexNormals();
	}
	return g;
}
// Bufanda de punto grueso (P-01): dos vueltas sujetas al cuello y un cabo con flecos; solo la punta se mueve.
function b4dScarf(m, S, col, match, keep, sec) {
	const g = keep(new THREE.Group()); m.j.neck.add(g); g.userData.acc = 'bufanda';
	const mat = b4dMat(col, 'punto', S), add = (parent, geo, x, y, z) => { const o = new THREE.Mesh(geo, mat); o.position.set(x, y, z); o.castShadow = true; parent.add(o); return o; };
	const lo = add(g, b4dRing(0.92, 0.8, 0.23, 16, 5), 0, 0.0, 0.02), up = add(g, b4dRing(0.86, 0.73, 0.21, 16, 5), 0, m.headG.position.y - HEAD_R * ((S.headScale || [1, 1, 1])[1]) + S.plush.collarCover - 0.21, 0.03); // la bufanda tapa collarCover de la cabeza lo.rotation.x = -0.1; up.rotation.set(0.05, 0, 0.05);
	// Cabo: nace del nudo, a la derecha del personaje, y cae hacia fuera (dentro de la envolvente de 3,4 de ancho).
	const tail = new THREE.Group(); tail.position.set(0.88, -0.06, -0.36); tail.rotation.set(0.1, 0, match ? 0.45 : 0.62); g.add(tail);
	add(tail, b4dBlob(0.27, 0.22, 0.22, 6, 4), 0, 0, 0); // nudo
	const L1 = match ? 0.24 : 0.34, L2 = match ? 0.22 : 0.3;
	add(tail, rb(0.46, L1 + 0.12, 0.16, 0.075, 2), 0, -L1 / 2 - 0.1, 0);
	const tip = new THREE.Group(); tip.position.set(0, -L1 - 0.14, 0); tail.add(tip);
	add(tip, rb(0.5, L2, 0.15, 0.07, 2), 0, -L2 / 2, 0);
	for (let k = 0; k < 5; k++) { const f = add(tip, new THREE.CylinderGeometry(0.04, 0.03, 0.2, 4), -0.2 + k * 0.1, -L2 - 0.08, 0); f.castShadow = false; }
	sec(tip, 'fleco', 1);
}
// Arnés del guardián (P-01): cinturón, correas cruzadas a la espalda y riñoneras de cuero con botón. La correa del pecho
// solo fuera del partido: en partido el frontal es del equipo (§6.4).
function b4dHarness(m, S, col, match, keep) {
	const P = m.b4d, LT = P.LT, F = P.F, K = P.K, g = keep(new THREE.Group()); m.j.waist.add(g); g.userData.acc = 'bandolera';
	const yB = -0.3, yS = 1.1, B = b4dBatch(), t = b4dStrap(S.strap || col, S.thread), leather = (c) => b4dMat(c, 'cuero', S), brass = LOW_END ? new THREE.MeshLambertMaterial({ color: '#C9973A' }) : new THREE.MeshStandardMaterial({ color: '#C9973A', roughness: 0.45, metalness: 0.3 });
	b4dRibbon(B, LT.ring(yB, 20), 0.25, 0.03, 0.17, true);
	for (const s of [-1, 1]) b4dRibbon(B, LT.line((u) => [K + s * (0.66 - 1.25 * u), yS - (yS - yB - 0.1) * u], 10), 0.2, 0.028, 0.17);
	if (!match) b4dRibbon(B, LT.line((u) => [F - 0.8 + 0.62 * u, yS - (yS - yB - 0.1) * u], 10), 0.2, 0.028, 0.17);
	const sm = LOW_END ? new THREE.MeshLambertMaterial({ map: t.map, side: THREE.DoubleSide }) : new THREE.MeshStandardMaterial({ map: t.map, normalMap: t.normalMap, roughness: 0.62, metalness: 0, side: THREE.DoubleSide });
	const straps = b4dBatchMesh(B, sm, 0); straps.userData.b4dDetail = true; g.add(straps);
	const put = (geo, mat, q, off, sc) => { const o = new THREE.Mesh(geo, mat); o.position.copy(q.p).addScaledVector(q.n, off); o.quaternion.setFromUnitVectors(OUT_Z, q.n); if (sc) o.scale.setScalar(sc); o.castShadow = true; g.add(o); return o; };
	put(rb(0.3, 0.26, 0.06, 0.02, 1), brass, LT.on(F, yB), 0.05); // hebilla del cinturón
	if (!match) put(rb(0.24, 0.22, 0.05, 0.02, 1), brass, LT.on(F - 0.52, yS - (yS - yB) * 0.42), 0.05);
	for (const [phi, sc] of [[F - 0.78, 1], [F + 1.28, 0.8]]) {
		const q = LT.on(phi, yB - 0.12), body = put(rb(0.62, 0.52, 0.26, 0.1, 2), leather(S.pouch || col), q, 0.1, sc);
		const flap = new THREE.Mesh(rb(0.65, 0.25, 0.29, 0.09, 2), leather(shade(S.pouch || col, -0.14))); flap.position.set(0, 0.15, 0.005); flap.castShadow = false; body.add(flap);
		const btn = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.055, 0.04, 10), brass); btn.rotation.x = Math.PI / 2; btn.position.set(0, 0.05, 0.165); btn.castShadow = false; body.add(btn);
	}
}

// ── Construcción del molde sobre una figura ya hecha (makeFigura) ─────────────────────────────────────
function dressMolde(m, moldId, look) {
	const match = !!(look && look.match), S0 = moldSpec(moldId), M = m.mats, T = C.Teams[m.team];
	// [C-17] En partido, los colores de serie que se confunden con un equipo pasan a su versión neutra (matchColors).
	const S = match && S0.matchColors ? Object.assign({}, S0, S0.matchColors) : S0;
	for (const o of m.moldParts || []) if (o.parent) o.parent.remove(o);
	// Al cambiar de molde (Vestidor), cada malla del cuerpo vuelve a su material, escala y visibilidad de serie.
	if (!m.origMat) {
		m.origMat = []; m.body.traverse((o) => { if (o.isMesh) m.origMat.push([o, o.material, o.scale.clone(), o.visible]); });
		m.gloveDeco = []; for (const side of ['L', 'R']) for (const c of m.j['el' + side].children) if (c.isMesh && c.material !== M.skin && c.material !== M.glove && c.material.color && c.material.color.getHexString() === 'ffffff') m.gloveDeco.push(c); // rayas o lunares del equipo en la manopla
	}
	else for (const [o, mat, sc, vis] of m.origMat) { o.material = mat; o.scale.copy(sc); o.visible = vis; }
	m.moldParts = []; m.sec = []; m.appendix = null; m.moldId = moldId; m.moldSpec = S; m.b4d = null; m.headFit = null;
	// [B4D] Peluche de la Biblia 4D: el cuerpo, solo si lo pide la entrada del propio molde (no se hereda); la cabeza de tela
	// y el rostro cosido sí los heredan las variantes y los conjuntos.
	const plush = (MOLDS[moldId] || {}).body === 'peluche' && !!S.plush && !!S.cloth, clothHead = !!(S.cloth && S.cloth.head), sewn = S.face === 'cosida';
	if (!m.faceMat0) m.faceMat0 = m.faceMat; m.faceMat = m.faceMat0;
	const keep = (o) => { m.moldParts.push(o); return o; };
	const mk = (parent, geo, mat, x, y, z, shadow = true) => { const o = new THREE.Mesh(geo, mat); o.position.set(x || 0, y || 0, z || 0); o.castShadow = shadow; parent.add(o); return o; };
	const furMat = clothHead ? b4dMat(S.fur, S.cloth.head, S) : cloth(S.fur, S.id === 'M10' ? 'lona' : S.class === 'Completo' ? 'fieltro' : 'punto');
	const jacketMat = S.jacket ? cloth(S.jacket, S.id === 'M12' ? 'acolchado' : S.id === 'M11' ? 'terciopelo' : 'lona') : null;
	// Cabeza: se oculta la del Blandito genérico y su cara plana; la nueva lleva el lienzo de rostro curvo.
	m.parts.head.visible = false;
	for (const c of m.headG.children) if (c.isMesh && (c.material === M.skin || c.material === m.faceMat)) c.visible = false;
	if (m.hair) m.hair.visible = false;
	const H = keep(new THREE.Group()); m.headG.add(H);
	const robot = S.id === 'M10';
	const hs = S.headScale || [1, 1, 1], SK = new THREE.Group(); SK.scale.set(hs[0], hs[1], hs[2]); // lo cosido al cráneo se estira con él
	if (S.headScale) m.headFit = hs; // sombreros y gafas del catálogo se ajustan a la cabeza ancha (dressFigura)
	if (clothHead) b4dHead(H, S);
	else if (robot) { mk(H, rb(2.1, 1.9, 1.9, 0.42, 4), furMat, 0, 0, 0); }
	else { const hm = mk(H, new THREE.SphereGeometry(HEAD_R, 28, 20), furMat, 0, 0, 0); if (S.species === 'Pinguino') hm.scale.set(1.05, 1.02, 1); }
	// Costura central de la cabeza (§3.16 HeadSeam): de la frente a la nuca por arriba, sin cruzar la cara.
	const seamG = new THREE.Group(); seamG.rotation.y = Math.PI / 2; H.add(seamG);
	const seam = mk(seamG, new THREE.TorusGeometry(HEAD_R + 0.012, 0.025, 4, 32, Math.PI * 0.95), new THREE.MeshBasicMaterial({ color: '#E8B23A' }), 0, 0, 0, false); seam.rotation.z = 0.62; if (robot || clothHead) seamG.visible = false; // la cabeza de tela lleva su costura de puntadas
	H.add(SK);
	// Lienzo de rostro curvo.
	const faceStyle = S.face || 'boton';
	m.eyeColor = 'mold:' + faceStyle + '|' + (S.muzzle && faceStyle !== 'pantalla' ? S.muzzle : 'none') + '|' + (S.eyes || '#1b1626') + '|' + (S.markColor || '');
	if (sewn) m.eyeColor += '|' + [S.thread, S.threadDark, S.starPatch || S.thread, S.eyePatch ? S.patchBack : '', S.brow ? 1 : 0, S.earTrim || MOLDC.BackLabel.color, S.species === 'Oso' ? 1 : 0, match ? 1 : 0, S.marks === 'xx' ? 1 : 0].join(','); // último: trazo de partido (más grueso)
	m.baseFace = { risa: 'lengua', lobo: 'picaro', dragon: 'ceno', payaso: 'alegre', ninja: 'ceno' }[faceStyle] || 'alegre';
	m.faceKind = '';
	const MZ = { c: [0, -0.38, -0.84], r: [0.47, 0.41, 0.42] }; // hocico de borrega del oso (en el cráneo sin estirar)
	if (sewn) {
		// [B4D] Rostro cosido: lienzo propio e iluminado (el bordado recibe la misma luz que la tela), por encima de la costura no.
		m.faceMat = m.faceLit || (m.faceLit = LOW_END ? new THREE.MeshLambertMaterial({ transparent: true, depthWrite: false }) : new THREE.MeshStandardMaterial({ transparent: true, depthWrite: false, roughness: 0.82, metalness: 0 }));
		const bearFace = S.species === 'Oso' && !!S.muzzle, fm = mk(SK, b4dFaceGeo(bearFace ? MZ : null), m.faceMat, 0, 0, 0, false); fm.renderOrder = 4; fm.userData.b4dDetail = true;
		if (bearFace) {
			const mz = mk(SK, b4dBlob(MZ.r[0], MZ.r[1], MZ.r[2], 10, 6), b4dMat(S.muzzle, 'borrega', S), MZ.c[0], MZ.c[1], MZ.c[2]); mz.userData.b4dDetail = true;
			const ns = mk(SK, b4dBlob(0.2, 0.14, 0.11, 8, 5), LOW_END ? new THREE.MeshLambertMaterial({ color: S.eyes }) : new THREE.MeshStandardMaterial({ color: S.eyes, roughness: 0.38, metalness: 0 }), 0, MZ.c[1] + 0.21, MZ.c[2] - MZ.r[2] * 0.88, false); ns.userData.b4dDetail = true;
		}
	}
	else if (robot) { const fp = mk(H, new THREE.PlaneGeometry(1.7, 1.5), m.faceMat, 0, -0.02, -0.97, false); fp.rotation.y = Math.PI; }
	else mk(H, new THREE.SphereGeometry(HEAD_R + 0.015, 22, 14, 1.5 * Math.PI - 0.85, 1.7, 0.98, 1.45), m.faceMat, 0, 0, 0, false);
	m.faceMat.map = faceTexture(m.baseFace, false, m.eyeColor); m.faceMat.needsUpdate = true;
	// Nariz, pico u hocico (3D).
	if (S.species === 'Pinguino') { const bk = mk(H, new THREE.ConeGeometry(0.2, 0.5, 8), lamb(S.beak), 0, 0, 0); bk.position.copy(facePoint(0.5, 0.55, HEAD_R + 0.15)); bk.rotation.x = -Math.PI / 2; }
	else if (S.species === 'Dragon') {
		// [REF-37, REF-43] Hocico alargado del color de la piel, con dos fosas y colmillos (no una bola roja de payaso).
		const c = facePoint(0.5, 0.6, HEAD_R - 0.12), sn = mk(H, new THREE.SphereGeometry(0.42, 18, 12), cloth(S.fur, 'terciopelo'), c.x, c.y, c.z); sn.scale.set(1.15, 0.72, 1.45);
		const nos = lamb(S.nose); for (const s of [-1, 1]) { const n = mk(H, new THREE.SphereGeometry(0.07, 8, 6), nos, c.x + s * 0.17, c.y + 0.16, c.z - 0.5, false); n.scale.set(1.3, 0.6, 1); }
		for (const s of [-1, 1]) { const f = mk(H, new THREE.ConeGeometry(0.06, 0.18, 6), lamb('#F4F1EA'), c.x + s * 0.24, c.y - 0.27, c.z - 0.4, false); f.rotation.x = Math.PI; }
	}
	else if (S.muzzle && !sewn && !['Ajolote', 'Alien'].includes(S.species) && faceStyle !== 'pantalla') {
		const nose = mk(H, new THREE.SphereGeometry(0.15, 12, 8), lamb(S.nose || (S.species === 'Conejo' || S.species === 'Gato' ? '#E98AA0' : '#1b1626')), 0, 0, 0);
		nose.position.copy(facePoint(0.5, 0.6, HEAD_R + 0.08)); nose.scale.set(1.25, 0.85, 0.8);
	}
	// Orejas, astas, cuernos, antenas o branquias. Altura ≤ 7,2 y ancho ≤ 3,4 (Molds.Envelope).
	const ears = new THREE.Group(); H.add(ears); m.ears = ears; ears.userData.rule = S.hats || 'Encima';
	const inner = lamb(S.inner || '#E98AA0'), sec = (obj, kind, side) => { m.sec.push({ obj, kind, side, rest: obj.rotation.clone() }); return obj; };
	switch (S.earCut || S.ears) {
		case 'medias_lunas': { // [B4D P-01] dos medias lunas por oreja: la de fuera, de felpa con ribete crema; la de dentro, clara
			const inM = b4dMat(S.inner, 'fieltro', S), trim = b4dMat(S.earTrim || S.muzzle, 'fieltro', S);
			for (const s of [-1, 1]) {
				// Con el ribete, la caja de la oreja queda a 1,6 del eje (envolvente de 3,4 de ancho, §6.3).
				const p = new THREE.Group(); p.position.set(s * 0.63 * hs[0], 0.7 * hs[1], 0.05); p.rotation.z = -s * 0.35; ears.add(p);
				mk(p, b4dBlob(0.45, 0.45, 0.2, 10, 6), furMat, 0, 0.3, 0);
				mk(p, b4dBlob(0.28, 0.27, 0.1, 6, 3), inM, 0, 0.24, -0.14, false).userData.b4dDetail = true;
				const t = mk(p, new THREE.TorusGeometry(0.43, 0.026, 3, 8, Math.PI * 1.1), trim, 0, 0.3, -0.06, false); t.rotation.z = -Math.PI * 0.05; t.userData.b4dDetail = true;
				sec(p, 'oreja', s);
			}
			break;
		}
		case 'redondas': case 'redondas_oscuras': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.74, 0.8, 0.05); ears.add(p); const e = mk(p, new THREE.SphereGeometry(0.4, 16, 12), S.ears === 'redondas' ? furMat : cloth(S.dark, 'punto'), 0, 0.12, 0); e.scale.set(1, 1, 0.55); const i = mk(p, new THREE.CircleGeometry(0.22, 14), S.ears === 'redondas' ? inner : lamb('#3a363e'), 0, 0.12, -0.2, false); i.rotation.y = Math.PI; sec(p, 'oreja', s); } break;
		case 'largas': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.42, 0.78, 0.08); p.rotation.z = -s * 0.12; ears.add(p); mk(p, rb(0.52, 1.45, 0.24, 0.24, 4), furMat, 0, 0.72, 0); const i = mk(p, rb(0.3, 1.1, 0.05, 0.14, 3), inner, 0, 0.7, -0.13, false); p.rotation.x = 0.26; i.castShadow = false; sec(p, 'oreja', s); } break; // orejas ≤ 7,2 studs (ficha M-03: más cortas e inclinadas 15°)
		case 'puntiagudas': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.6, 0.78, 0.08); p.rotation.z = -s * 0.32; ears.add(p); const e = mk(p, new THREE.ConeGeometry(0.42, 0.9, 4), furMat, 0, 0.38, 0); e.scale.set(1, 1, 0.45); e.rotation.y = Math.PI / 4; const i = mk(p, new THREE.ConeGeometry(0.24, 0.55, 3), inner, 0, 0.32, -0.12, false); i.scale.set(1, 1, 0.3); sec(p, 'oreja', s); } break;
		case 'branquias': for (const s of [-1, 1]) for (let k = 0; k < 3; k++) { const p = new THREE.Group(); p.position.set(s * 0.92, 0.55 - k * 0.42, 0.1); p.rotation.z = -s * (0.75 - k * 0.45); ears.add(p); const e = mk(p, new THREE.ConeGeometry(0.2, 0.72, 6), inner, s * 0.0, 0.32, 0); e.scale.set(1, 1, 0.5); for (let f = 0; f < 3; f++) { const fr = mk(p, new THREE.SphereGeometry(0.11, 6, 5), lamb(S.inner), (f - 1) * 0.12, 0.2 + f * 0.16, 0); fr.scale.set(0.8, 1, 0.5); } sec(p, 'branquia', s); } break;
		case 'astas': for (const s of [-1, 1]) { const ant = lamb(S.antler), p = new THREE.Group(); p.position.set(s * 0.45, 0.85, 0.05); ears.add(p); const t = mk(p, new THREE.CylinderGeometry(0.08, 0.11, 1.2, 6), ant, s * 0.18, 0.55, 0); t.rotation.z = -s * 0.32; for (const [y, x, l, a] of [[0.55, 0.42, 0.55, 0.9], [0.95, 0.56, 0.5, 0.5], [0.3, 0.0, 0.45, -0.2]]) { const b = mk(p, new THREE.CylinderGeometry(0.06, 0.08, l, 6), ant, s * x, y + 0.2, 0); b.rotation.z = -s * a; } const e = mk(p, new THREE.ConeGeometry(0.2, 0.45, 6), furMat, s * 0.55, -0.15, 0); e.rotation.z = -s * 1.3; e.scale.set(1, 1, 0.5); sec(p, 'antena', s); } break;
		case 'cuernos': for (const s of [-1, 1]) { const g2 = lamb(S.inner), p = new THREE.Group(); p.position.set(s * 0.55, 0.8, 0.15); ears.add(p); const h = mk(p, new THREE.ConeGeometry(0.2, 0.85, 10), g2, 0, 0.35, 0); h.rotation.set(0.45, 0, -s * 0.2); for (let k = 0; k < 3; k++) { const sp = mk(H, new THREE.ConeGeometry(0.13, 0.38, 5), g2, s * (0.95 - k * 0.05), 0.35 - k * 0.32, 0.25); sp.rotation.z = -s * 1.35; } } break;
		case 'antenas': for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.42, 0.9, 0); ears.add(p); const st = mk(p, new THREE.CylinderGeometry(0.06, 0.07, 1.05, 6), furMat, s * 0.12, 0.5, 0); st.rotation.z = -s * 0.22; mk(p, new THREE.SphereGeometry(0.2, 12, 10), furMat, s * 0.25, 1.06, 0); sec(p, 'antena', s); } break;
		case 'auriculares': { const cup = cloth(S.cups, 'lona'); for (const s of [-1, 1]) { const c = mk(ears, new THREE.CylinderGeometry(0.42, 0.42, 0.28, 18), cup, s * 1.1, 0.05, 0); c.rotation.z = Math.PI / 2; mk(ears, new THREE.CylinderGeometry(0.26, 0.26, 0.05, 14), lamb(S.eyes, { emissive: S.eyes, emissiveIntensity: 0.35 }), s * 1.26, 0.05, 0).rotation.z = Math.PI / 2; } const p = new THREE.Group(); p.position.set(0, 0.95, 0); ears.add(p); mk(p, new THREE.CylinderGeometry(0.06, 0.06, 0.7, 6), lamb('#8a8e98'), 0, 0.35, 0); const st = mk(p, new THREE.OctahedronGeometry(0.26, 0), lamb(S.antenna), 0, 0.85, 0); st.scale.set(1, 1, 0.5); sec(p, 'antena', 0); break; }
		default: break;
	}
	// Melena del lobo y capucha del ajolote.
	if (S.frost) for (let k = 0; k < 7; k++) { const a = (k / 7) * TWO_PI, rr = 0.55 + (k % 2) * 0.25; mk(H, new THREE.OctahedronGeometry(0.17, 0), lamb(S.frost), Math.cos(a) * rr, 0.9 - (k % 2) * 0.2, Math.sin(a) * rr * 0.8 + 0.15, false); } // [C-27] escarcha en el pelo de Colmillo de Hielo
	if (S.mane) {
		// [REF-21/22] Gorguera clara: mechones crema, suaves y hacia abajo en las mejillas (no púas grises de erizo).
		const light = cloth(S.muzzle, 'punto');
		for (const s of [-1, 1]) for (let k = 0; k < 3; k++) { const az = 1.15 + k * 0.22, el = -0.22 - k * 0.2, t = mk(H, new THREE.ConeGeometry(0.3 - k * 0.03, 0.72, 10), light, s * Math.sin(az) * Math.cos(el) * 1.02, Math.sin(el) * 1.02, -Math.cos(az) * Math.cos(el) * 1.02); t.rotation.set(0, 0, Math.PI + s * (0.85 - k * 0.12)); t.scale.set(1, 1, 0.6); } // sobre la superficie, abiertos hacia fuera y abajo
		// Melena oscura por capas en la nuca, también hacia abajo.
		for (let k = 0; k < 4; k++) { const t = mk(H, new THREE.ConeGeometry(0.3, 0.7, 10), furMat, (k - 1.5) * 0.4, 0.5 - Math.abs(k - 1.5) * 0.15, 0.85); t.rotation.x = 2.0; t.scale.set(1, 1, 0.6); }
	}
	if (S.hood) { const hd = mk(H, new THREE.SphereGeometry(HEAD_R + 0.12, 20, 14, 0, TWO_PI, Math.PI * 0.55, Math.PI * 0.45), cloth(S.hood, 'punto'), 0, -0.05, 0.25); hd.rotation.x = -0.35; hd.material.side = THREE.DoubleSide; }
	// Cuerpo: chaqueta (costados, hombros y mangas) con solapas; frontal del equipo en partido o el de la lámina fuera.
	const num = look && look.number !== undefined ? look.number : 10;
	if (plush) b4dBody(m, S, S0, look, match, keep); // [B4D] cuerpo de peluche (camiseta, pantalón, botas, etiqueta, brazalete)
	else {
	if (jacketMat) {
		M.jersey.color.set(S.jacket); M.jersey.map = jacketMat.map; M.jersey.needsUpdate = true;
		const lapel = cloth(S.trim || S.jacket, 'lona');
		for (const s of [-1, 1]) { const l = mk(m.j.waist, new THREE.BoxGeometry(MOLDC.LapelWidth, 1.26, 0.08), lapel, s * (1.1 - MOLDC.LapelWidth / 2), 0.62, -0.77); keep(l); }
	} else { M.jersey.color.set(T.color); M.jersey.map = null; M.jersey.needsUpdate = true; }
	if (!match && S0.front) { M.jerseyF.map = frontTex(S0); M.jerseyF.needsUpdate = true; } // fuera del partido, el frontal de serie
	// Manoplas: del equipo en partido; fuera, las de la lámina (sin las rayas o lunares del equipo).
	M.glove.color.set(match || !S0.gloves ? T.color : S0.gloves);
	for (const c of m.gloveDeco || []) c.visible = match || !S0.gloves;
	M.skin.color.set(S.fur); M.skin.map = furMat.map; M.skin.needsUpdate = true;
	const armMat = cloth(S.arms || S.jacket || S.fur, S.jacket ? 'lona' : 'punto');
	for (const side of ['L', 'R']) for (const c of m.j['el' + side].children) if (c.isMesh && c.material === M.skin) c.material = armMat;
	// [C-33] Pantalón y botas: los de serie del molde, salvo que el jugador lleve otros del catálogo (no los de salida).
	const E = (look && look.equip) || {}, START = typeof DEFAULT_EQUIP !== 'undefined' ? DEFAULT_EQUIP : {};
	const ownPants = kitOwner(E.pantalon, START.pantalon) === 'Molde', ownBoots = kitOwner(E.botas, START.botas) === 'Molde';
	if (ownPants) { M.shorts.color.set(S.pants); M.shorts.map = fabricTex('lona'); M.shorts.emissiveIntensity = 0; M.shorts.needsUpdate = true; }
	M.sock.color.set(S.legs); M.sock.map = fabricTex('punto'); M.sock.needsUpdate = true;
	if (ownBoots) { M.boot.color.set(S.boots); M.boot.emissiveIntensity = 0; M.sole.color.set(S.bootsToe || '#F1E4CC'); }
	if (S.stripe && ownPants) for (const s of [-1, 1]) keep(mk(m.j['hip' + (s < 0 ? 'L' : 'R')], new THREE.BoxGeometry(0.06, 0.8, 0.3), lamb(S.stripe), s * 0.42, -0.38, 0));
	if (S.jacket2) { const r2 = cloth(S.jacket2, 'lona'); for (const [j, mat] of [['shR', M.jersey], ['hipR', ownPants ? M.shorts : null]]) for (const c of m.j[j].children) if (c.isMesh && mat && c.material === mat) c.material = r2; } // bicolor sin tocar el frontal del equipo
	// Pingüino (cuerpo completo): aletas como manoplas aplanadas, cuerpo más redondo.
	if (S.class === 'Completo') { for (const side of ['L', 'R']) for (const c of m.j['el' + side].children) if (c.isMesh && c.material === M.glove) c.scale.set(0.75, 1.25, 0.4); M.jersey.color.set(S.fur); M.jersey.map = furMat.map; }
	// [M-11] Casaca con ribete dorado (REF-37, REF-41…43): hombreras, puños y bajo de la espalda; las solapas ya son doradas.
	if (S.species === 'Dragon' && S.trim) {
		const gold = lamb(S.trim);
		for (const side of ['L', 'R']) { keep(mk(m.j['sh' + side], rb(0.66, 0.12, 0.66, 0.05, 2), gold, 0, 0.02, 0)); keep(mk(m.j['sh' + side], new THREE.TorusGeometry(0.29, 0.045, 6, 16), gold, 0, -0.88, 0)).rotation.x = Math.PI / 2; }
		keep(mk(m.j.waist, new THREE.BoxGeometry(1.7, 0.08, 0.04), gold, 0, 0.04, 0.755)); for (const s of [-1, 1]) keep(mk(m.j.waist, new THREE.BoxGeometry(0.04, 0.08, 1.1), gold, s * 1.105, 0.04, 0));
	}
	// Espalda: tela sin número y etiqueta 3D con el número (QA-56). Con caparazón o capa, el número va en el apéndice.
	M.jerseyB.map = backTex(S.class === 'Completo' ? S.fur : S.jacket || T.color, S.jacket || S.class === 'Completo' ? null : m.team); M.jerseyB.needsUpdate = true;
	if (S.appendix !== 'caparazon' && S.appendix !== 'capa') keep(S.species === 'Dragon' ? torsoLabel(m, S.jacket, num, 'escudo', S.trim) : torsoLabel(m, S.trim || MOLDC.BackLabel.color, num));
	}
	// Cola: nace bajo la etiqueta del número y no pasa de 1 stud por detrás de la espalda (REF-11, REF-21, REF-43).
	const tailRoot = keep(new THREE.Group()); tailRoot.position.set(0, -0.05, plush ? m.b4d.LH.at(-0.05)[1] - 0.08 : 0.72); m.j.hips.add(tailRoot);
	const tcol = S.tail2 ? cloth(S.tail2, 'punto') : furMat;
	switch (S.tail) {
		case 'bola': mk(tailRoot, new THREE.SphereGeometry(0.3, plush ? 8 : 12, plush ? 6 : 10), furMat, 0, 0, 0.18); break;
		case 'bola_oscura': mk(tailRoot, new THREE.SphereGeometry(0.28, 12, 10), cloth(S.dark, 'punto'), 0, 0, 0.16); break;
		case 'pompon': mk(tailRoot, new THREE.SphereGeometry(0.4, 12, 10), cloth(S.muzzle, 'fieltro'), 0, 0, 0.25); break;
		case 'rayada': for (let k = 0; k < 6; k++) mk(tailRoot, new THREE.SphereGeometry(0.21 - k * 0.01, 10, 8), k % 2 ? tcol : furMat, 0, 0.04 + k * 0.08 + (k > 3 ? (k - 3) * 0.04 : 0), 0.14 + k * 0.1); break; // sube poco y hacia atrás: la punta queda bajo la etiqueta
		case 'tupida': for (let k = 0; k < 5; k++) { const c = mk(tailRoot, new THREE.SphereGeometry(0.3 - k * 0.025, 12, 10), k >= 3 ? tcol : furMat, 0, -k * 0.16, 0.24 + k * 0.1); c.rotation.x = 0.6; c.scale.set(1.05, 1.45, 0.85); } break; // tupida y colgando hacia abajo, punta clara (REF-21)
		case 'dragon': { const vel = cloth(S.fur, 'terciopelo'), sp0 = lamb(S.inner); for (let k = 0; k < 5; k++) { const r0 = 0.3 - k * 0.045, a = k * 0.42, y = -k * 0.1, z = 0.22 + k * 0.13; mk(tailRoot, new THREE.SphereGeometry(r0, 10, 8), vel, Math.sin(a) * 0.4, y, z); const sp = mk(tailRoot, new THREE.ConeGeometry(0.09, 0.24, 4), sp0, Math.sin(a) * 0.4, y + r0, z); sp.scale.set(1, 1, 0.5); } break; } // baja y se curva hacia un lado
		case 'pinguino': { const c = mk(tailRoot, new THREE.ConeGeometry(0.4, 0.5, 3), furMat, 0, -0.2, 0.1); c.rotation.x = 2.2; break; }
		default: break;
	}
	if (tailRoot.children.length) sec(tailRoot, 'cola', 0);
	// Apéndice mayor (§6.7): plegado en el juego activo, desplegado en entrada, gol, celebración y Vestidor.
	const B = MOLDC.BackLabel, apW = B.width * B.appendixScale;
	if (S.appendix === 'caparazon') {
		const shell = keep(new THREE.Group()); shell.position.set(0, 0.72, 0.78); m.j.waist.add(shell);
		// Domo (semiejes ax, ay, az) y placas cosidas SOBRE su superficie, con la normal hacia fuera (ficha M-07).
		const R0 = 1.15, ax = R0 * 1.05, ay = R0 * 0.85, az = R0 * 1.1;
		const sh = mk(shell, new THREE.SphereGeometry(R0, 24, 14, 0, TWO_PI, 0, Math.PI / 2), cloth(S.shell, 'fieltro'), 0, 0, 0); sh.rotation.x = Math.PI / 2; sh.scale.set(ax / R0, az / R0, ay / R0);
		const surfZ = (x, y) => az * Math.sqrt(Math.max(0, 1 - (x / ax) ** 2 - (y / ay) ** 2));
		const conform = (geo, cx, cy, off) => { const p = geo.attributes.position; for (let i = 0; i < p.count; i++) { const x = cx + p.getX(i), y = cy + p.getY(i); p.setXYZ(i, x, y, surfZ(x, y) + off); } p.needsUpdate = true; geo.computeVertexNormals(); return geo; };
		const plate = cloth(S.shell2, 'fieltro');
		mk(shell, conform(new THREE.RingGeometry(0.001, 0.5, 6, 4, Math.PI / 6), 0, 0, 0.02), plate, 0, 0, 0, false);
		for (let k = 0; k < 6; k++) { const a = Math.PI / 6 + (k / 6) * TWO_PI, cx = Math.cos(a) * 0.82, cy = Math.sin(a) * 0.62; mk(shell, conform(new THREE.RingGeometry(0.001, 0.27, 6, 3, Math.PI / 6), cx, cy, 0.02), plate, 0, 0, 0, false); }
		// Número en el parche cosido sobre la placa central (QA-56): se ve de espaldas en el partido.
		const patchH = apW * 0.86, pat = conform(new THREE.PlaneGeometry(apW * 0.86, patchH, 8, 8), 0, 0, 0.04);
		mk(shell, pat, new THREE.MeshBasicMaterial({ map: labelTex(B.color, num) }), 0, 0, 0, false);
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
	}
	if (S.appendix === 'capa') {
		const capeG = keep(new THREE.Group()); capeG.position.set(0, 1.22, 0.78); m.j.waist.add(capeG);
		const capeTex = canvasTex(256, 256, (g, w, h) => { g.fillStyle = S.cape; g.fillRect(0, 0, w, h); g.fillStyle = S.gold; for (let i = 0; i < 9; i++) { const x = 30 + (i % 3) * 95, y = 50 + Math.floor(i / 3) * 70; g.beginPath(); for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? 7 : 16; g.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); } g.fill(); } g.fillRect(0, h - 18, w, 18); });
		const cape = mk(capeG, new THREE.PlaneGeometry(2.5, 3.0, 1, 6), lamb('#ffffff', { map: capeTex, side: THREE.DoubleSide }), 0, -1.5, 0.05); cape.rotation.x = 0.1;
		const cordWings = [];
		for (const s of [-1, 1]) { const p = new THREE.Group(); p.position.set(s * 0.6, 0.0, 0.1); capeG.add(p); for (let k = 0; k < 3; k++) { const t = mk(p, new THREE.TorusGeometry(0.42 + k * 0.18, 0.06, 6, 18, Math.PI), lamb(S.gold), s * (0.4 + k * 0.15), -k * 0.12, 0); t.rotation.z = s > 0 ? -0.2 : Math.PI + 0.2; const st = mk(p, new THREE.OctahedronGeometry(0.13, 0), lamb(S.gold), s * (0.85 + k * 0.4), -0.3 - k * 0.15, 0); st.scale.set(1, 1, 0.5); sec(st, 'cascabel', s); } cordWings.push({ p, s }); }
		const setOpen = (k) => { cape.scale.y = lerp(0.42, 1, k); cape.position.y = -1.5 * cape.scale.y; for (const { p, s } of cordWings) { p.scale.setScalar(lerp(0.5, 1, k)); p.rotation.y = -s * lerp(0.9, 0.1, k); } };
		setOpen(0); m.appendix = { kind: 'capa', setOpen, open: 0 };
		// Número en un parche cosido sobre la capa (QA-56), a la altura de la etiqueta y por delante de la capa abierta o recogida.
		const yl = backLabelSpot(m).cy - capeG.position.y;
		mk(capeG, new THREE.PlaneGeometry(apW, apW * 0.8), new THREE.MeshBasicMaterial({ map: labelTex(B.color, num) }), 0, yl, 0.19, false);
	}
	// Look de serie (accesorios): como máximo MatchAccessories en partido, contando los del jugador.
	const own = (look && look.ownAcc) || 0;
	const accs = (Array.isArray(S.acc) ? S.acc : []).map((a) => parseAcc(a, S, match)).slice(0, match ? Math.max(0, MOLDC.MatchAccessories - own) : 99);
	for (const a of accs) buildMoldAcc(m, S, a, match, keep, mk, sec, plush);
	// Brazalete del equipo (zona reservada) en el brazo izquierdo: solo en partido.
	if (match && !plush) keep(mk(m.j.shL, new THREE.CylinderGeometry(0.31, 0.31, 0.16, 14), lamb(T.light || T.color), 0, -0.62, 0));
	// Contorno de tinta para las piezas nuevas. El peluche no lleva tinta gruesa: en partido, un contorno fino del color
	// del hilo oscuro para separarlo del césped; fuera del partido, ninguno (como en las láminas).
	if (plush) { if (match && (!LOW_END || !m.isBot)) b4dInk(m.moldParts, S.threadDark || '#30251F', 1.035); }
	else if (!LOW_END || !m.isBot) for (const o of m.moldParts) inkOutline(o, 1.06);
}

// Ala levantada del tricornio: tres paneles con las esquinas altas (tres picos claros) y ribete en el borde.
function tricornBrim(g, felt, trim, d, y0, hgt, lean, mk) {
	const L = 2 * d * Math.tan(Math.PI / 3) + 0.12, shp = new THREE.Shape();
	shp.moveTo(-L / 2, 0); shp.lineTo(L / 2, 0); shp.lineTo(L / 2, hgt); shp.quadraticCurveTo(0, hgt * 0.15, -L / 2, hgt); shp.closePath();
	const geo = new THREE.ExtrudeGeometry(shp, { depth: 0.06, bevelEnabled: false }); geo.translate(0, 0, -0.03);
	const edge = new THREE.ExtrudeGeometry(shp, { depth: 0.02, bevelEnabled: false }); edge.scale(1.0, 1.08, 1); edge.translate(0, 0, -0.045);
	for (let k = 0; k < 3; k++) {
		const phi = -Math.PI / 2 + (k * TWO_PI) / 3, p = new THREE.Group(); g.add(p);
		p.position.set(d * Math.cos(phi), y0, d * Math.sin(phi)); p.rotation.order = 'YXZ'; p.rotation.set(lean, Math.PI / 2 - phi, 0); // la parte de arriba se abre hacia fuera
		mk(p, geo, felt, 0, 0, 0); mk(p, edge, trim, 0, 0, 0, false);
	}
}

// Accesorios del look de serie (§5.1). match = versión de partido (variantes estrechas, ≤ MatchProtrusion de la cabeza).
function buildMoldAcc(m, S, a, match, keep, mk, sec, plush) {
	let col = a.color; const H = m.headG;
	if (plush && a.kind === 'bufanda') return b4dScarf(m, S, col, match, keep, sec); // [B4D] bufanda de punto grueso
	if (plush && a.kind === 'bandolera') return b4dHarness(m, S, col, match, keep); // [B4D] arnés con riñoneras
	switch (a.kind) {
		case 'bufanda': { const g = keep(new THREE.Group()); m.j.neck.add(g); const t = mk(g, new THREE.TorusGeometry(0.62, 0.2, 8, 20), cloth(col, 'punto'), 0, 0.05, 0); t.rotation.x = Math.PI / 2; const tail = mk(g, rb(0.3, match ? 0.5 : 1.0, 0.1, 0.08, 2), cloth(col, 'punto'), 0.62, match ? -0.35 : -0.6, -0.62); sec(tail, 'fleco', 1); break; }
		case 'bandolera': { const g = keep(new THREE.Group()); m.j.waist.add(g); const st = mk(g, new THREE.BoxGeometry(0.16, 2.0, 0.06), cloth(col, 'lona'), 0, 0.6, 0.765); st.rotation.z = 0.62; mk(g, rb(0.5, 0.42, 0.28, 0.08, 2), cloth(col, 'lona'), 1.05, -0.05, 0.3); break; } // por la espalda, bajo la etiqueta del número: no tapa el frontal (§6.4) ni el número
		case 'cascos_balon': { const g = keep(new THREE.Group()); H.add(g); const x0 = match ? 1.08 : 1.12; const band = mk(g, new THREE.TorusGeometry(1.12, 0.07, 6, 24, Math.PI), lamb('#3a3640'), 0, 0.05, 0); band.rotation.y = Math.PI / 2; for (const s of [-1, 1]) { const c = mk(g, new THREE.SphereGeometry(0.42, 14, 10), lamb('#F2EDE2', { map: ballSkin('trapo') }), s * x0, 0.0, 0); c.scale.set(0.6, 1, 1); } break; }
		case 'munequeras': for (const side of ['L', 'R']) keep(mk(m.j['el' + side], new THREE.TorusGeometry(0.27, 0.09, 6, 14), cloth(col, 'punto'), 0, -0.72, 0)).rotation.x = Math.PI / 2; break;
		case 'gafas_aviador': case 'gafa_una': { /* [C-20] el conejo lleva una sola lente: las de aviador de dos lentes se repetían en cuatro moldes */ const g = keep(new THREE.Group()); H.add(g); const band = mk(g, new THREE.TorusGeometry(HEAD_R + 0.03, 0.09, 6, 28), cloth('#4a2e1c', 'lona'), 0, 0.45, 0); band.rotation.x = Math.PI / 2 - 0.12; for (const s of a.kind === 'gafa_una' ? [1] : [-1, 1]) { const p = facePoint(s < 0 ? 0.3 : 0.7, -0.08, HEAD_R + 0.12); const ring = mk(g, new THREE.TorusGeometry(0.27, 0.09, 8, 18), lamb(col), p.x, p.y, p.z); faceOut(ring, p); const lens = mk(g, new THREE.CircleGeometry(0.22, 16), new THREE.MeshPhongMaterial({ color: S.id === 'M04' ? '#7a5cff' : '#3a3a44', shininess: 120, specular: '#ffffff', transparent: true, opacity: 0.85 }), p.x * 1.01, p.y * 1.01, p.z * 1.01); faceOut(lens, p); } break; }
		case 'gorro_pompon': { const g = keep(new THREE.Group()); H.add(g); const k2 = match ? 0.96 : 1; mk(g, new THREE.SphereGeometry(HEAD_R + 0.08 * k2, 20, 10, 0, TWO_PI, 0, Math.PI / 2), cloth(col, 'punto'), 0, match ? 0.1 : 0.15, 0); const r = mk(g, new THREE.TorusGeometry(HEAD_R + 0.05, 0.16, 8, 24), cloth(col, 'punto'), 0, 0.18, 0); r.rotation.x = Math.PI / 2; const pp = mk(g, new THREE.SphereGeometry(match ? 0.15 : 0.34, 12, 10), cloth(col, 'fieltro'), 0, match ? 1.2 : 1.35, 0); sec(pp, 'cascabel', 0); break; } // en partido, pompón pequeño pegado al gorro
		case 'panuelo': { const g = keep(new THREE.Group()); m.j.neck.add(g); const t = mk(g, new THREE.TorusGeometry(0.58, 0.13, 6, 18), cloth(col, 'lona'), 0, 0.05, 0); t.rotation.x = Math.PI / 2; const tri = mk(g, new THREE.ConeGeometry(0.32, 0.5, 3), cloth(col, 'lona'), 0, -0.3, -0.56); tri.rotation.x = Math.PI; tri.scale.set(1, 1, 0.3); break; }
		case 'cinturon_estrella': { const g = keep(new THREE.Group()); m.j.hips.add(g); const b = mk(g, new THREE.TorusGeometry(1.05, 0.1, 6, 24), cloth(col, 'lona'), 0, 0.55, 0); b.rotation.x = Math.PI / 2; b.scale.set(1, 0.72, 1); const s = mk(g, new THREE.CylinderGeometry(0.2, 0.2, 0.08, 10), lamb(S.gold || '#E8A93A'), 0, 0.55, -0.78); s.rotation.x = Math.PI / 2; break; }
		case 'corona_terciopelo': { const g = keep(new THREE.Group()); const k2 = match ? 0.72 : 1; g.position.y = match ? 0.8 : 0.88; H.add(g); const gold = lamb(S.gold || '#E8B23A'); mk(g, new THREE.CylinderGeometry(0.62 * (match ? 0.97 : 1), 0.66 * (match ? 0.97 : 1), 0.26 * (match ? 0.85 : 1), 18), gold, 0, 0, 0); for (let k = 0; k < 5; k++) { const a = k / 5 * TWO_PI; mk(g, new THREE.SphereGeometry(0.26 * (match ? 0.62 : 1), 10, 8), cloth(col, 'terciopelo'), Math.cos(a) * 0.38 * (match ? 0.9 : 1), 0.3 * k2, Math.sin(a) * 0.38 * (match ? 0.9 : 1)); } const st = mk(g, new THREE.OctahedronGeometry(0.2 * (match ? 0.9 : 1), 0), gold, 0, 0.12, -0.66); st.scale.set(1, 1, 0.4); break; } // terciopelo granate: distinta de la «Corona de Cartón» (C-12); en partido, más baja
		case 'cuello_cristal': { const g = keep(new THREE.Group()); m.j.neck.add(g); const k2 = match ? 0.55 : 1; for (let k = 0; k < 9; k++) { const a = Math.PI * (0.15 + k / 8 * 0.7) + Math.PI; const c = mk(g, new THREE.OctahedronGeometry(0.22 * k2, 0), lamb(col, { emissive: match ? '#000000' : col, emissiveIntensity: 0.25, transparent: true, opacity: 0.9 }), Math.cos(a) * 0.72, 0.15, -Math.sin(a) * 0.72 * -1); c.scale.set(0.6, 1.4, 0.6); c.rotation.z = Math.cos(a) * 0.8; } break; }
		case 'tricornio': {
			// [REF-47/48] Tricornio: copa de fieltro y ala levantada en tres picos con ribete ocre. En partido, estrecho
			// (≤ MatchProtrusion): copa pequeña y los tres picos asomando por encima de la cabeza. Botón con agujas cruzadas en vez de calavera (ficha CJ-01, DOC 13).
			const g = keep(new THREE.Group()); H.add(g); const felt = cloth(col, 'fieltro'), trim = lamb(S.trim || '#D9A23A');
			let btn, nrm;
			if (match) { const R = 0.6, yc = 0.62, el = 0.8; mk(g, new THREE.SphereGeometry(R, 18, 8, 0, TWO_PI, 0, Math.PI / 2), felt, 0, yc, 0); tricornBrim(g, felt, trim, 0.42, 0.62, 0.32, 0, mk); nrm = new THREE.Vector3(0, Math.sin(el), -Math.cos(el)); btn = nrm.clone().multiplyScalar(R + 0.01).add(new THREE.Vector3(0, yc, 0)); } // copa alta y picos por encima de la cabeza: se leen sin salir de la silueta
			else { const d = 0.82, y0 = 0.6, hgt = 0.72, lean = 0.28, t = hgt * 0.38; mk(g, new THREE.SphereGeometry(0.8, 18, 8, 0, TWO_PI, 0, Math.PI / 2), felt, 0, 0.7, 0); tricornBrim(g, felt, trim, d, y0, hgt, lean, mk); nrm = new THREE.Vector3(0, -Math.sin(lean), -Math.cos(lean)); btn = new THREE.Vector3(0, y0 + t * Math.cos(lean) - 0.03 * Math.sin(lean), -d - t * Math.sin(lean) - 0.03 * Math.cos(lean)).addScaledVector(nrm, 0.01); } // ancho de punta a punta 3,24 (≤ 3,4)
			const at = (o, k) => { o.position.copy(btn).addScaledVector(nrm, k); o.quaternion.setFromUnitVectors(OUT_Z, nrm); return o; };
			at(mk(g, new THREE.CircleGeometry(0.17, 14), trim, 0, 0, 0, false), 0);
			for (const [hx, hy] of [[-0.05, 0.05], [0.05, 0.05], [-0.05, -0.05], [0.05, -0.05]]) at(mk(g, new THREE.CircleGeometry(0.026, 6), lamb('#2B2622'), 0, 0, 0, false), 0.005).translateX(hx).translateY(hy);
			for (const s of [-1, 1]) at(mk(g, new THREE.CylinderGeometry(0.016, 0.016, 0.5, 4), lamb('#C9CED6'), 0, 0, 0, false), 0.012).rotateZ(s * 0.8);
			break;
		}
		case 'panuelo_cabeza': { const g = keep(new THREE.Group()); H.add(g); const t = mk(g, new THREE.TorusGeometry(HEAD_R + 0.02, 0.12, 6, 28), cloth(col, 'lona'), 0, 0.42, 0); t.rotation.x = Math.PI / 2 - 0.15; for (const s of [0.4, -0.4]) { const k = mk(g, new THREE.ConeGeometry(0.16, 0.5, 4), cloth(col, 'lona'), 1.02, 0.3, 0.25 + s * 0.3); k.rotation.z = -1.2 + s; sec(k, 'fleco', 1); } break; }
		case 'parche': { const g = keep(new THREE.Group()); H.add(g); const p = facePoint(0.7, 0.38, HEAD_R + 0.03); const d = mk(g, new THREE.CircleGeometry(0.3, 14), lamb(col), p.x, p.y, p.z, false); faceOut(d, p); const st = mk(g, new THREE.TorusGeometry(HEAD_R + 0.025, 0.035, 4, 28), lamb(col), 0, 0.28, 0); st.rotation.set(Math.PI / 2 - 0.5, 0.4, 0); break; }
		case 'capucha_ninja': { const g = keep(new THREE.Group()); H.add(g); const hd = mk(g, new THREE.SphereGeometry(HEAD_R + 0.08, 22, 16, 1.5 * Math.PI + 0.95, TWO_PI - 1.9, 0, Math.PI * 0.82), cloth(col, 'lona', { side: THREE.DoubleSide }), 0, 0, 0); hd.castShadow = false; break; } // sin contorno: el casco invertido de una esfera abierta tapaba la cara
		case 'faja': { const g = keep(new THREE.Group()); m.j.hips.add(g); const b = mk(g, new THREE.TorusGeometry(1.06, 0.16, 6, 24), cloth(col, 'lona'), 0, 0.5, 0); b.rotation.x = Math.PI / 2; b.scale.set(1, 0.72, 1); const k = mk(g, new THREE.SphereGeometry(0.2, 8, 6), cloth(col, 'lona'), 0.75, 0.45, -0.5); void k; break; }
		case 'gorro_bufon': {
			// Cuernos de los dos colores del mono (morado y rojo; en partido, el rojo pasa a su versión neutra) con cascabeles.
			// En partido, cuernos recogidos hacia arriba y pegados al gorro (≤ MatchProtrusion).
			const g = keep(new THREE.Group()); H.add(g); mk(g, new THREE.SphereGeometry(HEAD_R + (match ? 0.04 : 0.08), 20, 10, 0, TWO_PI, 0, Math.PI / 2), cloth(col, 'lona'), 0, match ? 0.08 : 0.15, 0);
			for (const s of [-1, 1]) {
				const hornMat = cloth(s < 0 ? col : S.jacket2 || col, 'lona'), bellMat = lamb('#F2C14E');
				if (match) { const horn = mk(g, new THREE.ConeGeometry(0.22, 0.42, 10), hornMat, s * 0.5, 1.02, 0); horn.rotation.z = -s * 0.75; const bell = mk(g, new THREE.SphereGeometry(0.11, 10, 8), bellMat, s * 0.86, 0.86, 0); sec(bell, 'cascabel', s); }
				else { const p = new THREE.Group(); p.position.set(s * 0.45, 0.9, 0); g.add(p); const horn = mk(p, new THREE.ConeGeometry(0.42, 1.5, 10), hornMat, s * 0.55, 0.35, 0); horn.rotation.z = -s * 1.05; const bell = mk(p, new THREE.SphereGeometry(0.2, 10, 8), bellMat, s * 1.15, 0.0, 0); sec(bell, 'cascabel', s); }
			}
			const band = mk(g, new THREE.TorusGeometry(HEAD_R + 0.05, 0.14, 6, 24), cloth(S.jacket || col, 'lona'), 0, 0.2, 0); band.rotation.x = Math.PI / 2;
			break;
		}
		case 'gorguera': { const g = keep(new THREE.Group()); m.j.neck.add(g); for (let k = 0; k < 10; k++) { const a = k / 10 * TWO_PI; const c = mk(g, new THREE.ConeGeometry(0.2, 0.42, 3), cloth(col, 'fieltro'), Math.cos(a) * 0.62, 0.05, Math.sin(a) * 0.62); c.rotation.set(0, -a, Math.PI / 2); } break; } // [ficha CJ-03] en partido, crudo (matchAcc): el azul se confunde con Cielo
		default: break;
	}
}

// ── Catálogo de la vista previa: los 18 personajes de las láminas (economía pendiente: todos disponibles) ──
const MOLD_FIGS = MOLDC.Order.map((id) => { const S = moldSpec(id); return { id: 'm_' + id.toLowerCase(), mold: id, name: S.name, species: S.species || (S.baseId ? moldSpec(S.baseId).species || 'Blandito' : 'Blandito'), cls: S.class, collection: S.collection, refs: S.refs }; });
