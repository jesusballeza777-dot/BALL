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
	const [style, muzzle, eyes, mark] = code.slice(5).split('|');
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
	// Costura central de la cabeza (§3.16 HeadSeam): de la frente a la nuca por arriba, sin cruzar la cara.
	const seamG = new THREE.Group(); seamG.rotation.y = Math.PI / 2; H.add(seamG);
	const seam = mk(seamG, new THREE.TorusGeometry(HEAD_R + 0.012, 0.025, 4, 32, Math.PI * 0.95), new THREE.MeshBasicMaterial({ color: '#E8B23A' }), 0, 0, 0, false); seam.rotation.z = 0.62; if (robot) seamG.visible = false;
	// Lienzo de rostro curvo.
	const faceStyle = S.face || 'boton';
	m.eyeColor = 'mold:' + faceStyle + '|' + (S.muzzle && faceStyle !== 'pantalla' ? S.muzzle : 'none') + '|' + (S.eyes || '#1b1626') + '|' + (S.markColor || '');
	m.baseFace = { risa: 'lengua', lobo: 'picaro', dragon: 'ceno', payaso: 'alegre', ninja: 'ceno' }[faceStyle] || 'alegre';
	m.faceKind = '';
	if (robot) { const fp = mk(H, new THREE.PlaneGeometry(1.7, 1.5), m.faceMat, 0, -0.02, -0.97, false); fp.rotation.y = Math.PI; }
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
	else if (S.muzzle && !['Ajolote', 'Alien'].includes(S.species) && faceStyle !== 'pantalla') {
		const nose = mk(H, new THREE.SphereGeometry(0.15, 12, 8), lamb(S.nose || (S.species === 'Conejo' || S.species === 'Gato' ? '#E98AA0' : '#1b1626')), 0, 0, 0);
		nose.position.copy(facePoint(0.5, 0.6, HEAD_R + 0.08)); nose.scale.set(1.25, 0.85, 0.8);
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
	// Cola: nace bajo la etiqueta del número y no pasa de 1 stud por detrás de la espalda (REF-11, REF-21, REF-43).
	const tailRoot = keep(new THREE.Group()); tailRoot.position.set(0, -0.05, 0.72); m.j.hips.add(tailRoot);
	const tcol = S.tail2 ? cloth(S.tail2, 'punto') : furMat;
	switch (S.tail) {
		case 'bola': mk(tailRoot, new THREE.SphereGeometry(0.3, 12, 10), furMat, 0, 0, 0.18); break;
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
	for (const a of accs) buildMoldAcc(m, S, a, match, keep, mk, sec);
	// Brazalete del equipo (zona reservada) en el brazo izquierdo: solo en partido.
	if (match) keep(mk(m.j.shL, new THREE.CylinderGeometry(0.31, 0.31, 0.16, 14), lamb(T.light || T.color), 0, -0.62, 0));
	// Contorno de tinta para las piezas nuevas.
	if (!LOW_END || !m.isBot) for (const o of m.moldParts) inkOutline(o, 1.06);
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
function buildMoldAcc(m, S, a, match, keep, mk, sec) {
	let col = a.color; const H = m.headG;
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
