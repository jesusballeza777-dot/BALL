// ═══════════════════════════════════════════════════════════════════════════
// Figuras [U-08]: el modelo 3D de los 26 personajes del tablero «Proyecto Alejandría». Misma estructura de
// articulaciones que el Blandito (cadera, cintura, cuello, hombros, codos, rodillas, tobillos) para que sigan
// valiendo todas las animaciones A-01…A-40, pero con cabeza redondeada, pelo, camiseta con dorsal y escudo,
// pantalón, medias y botas. El color del equipo SIEMPRE manda en camiseta, manoplas y aro (DOC 03).
// ═══════════════════════════════════════════════════════════════════════════
function roundBox(w, h, d, r, seg) {
	seg = seg || 4;
	const g = new THREE.BoxGeometry(w, h, d, seg, seg, seg), pos = g.attributes.position, nor = g.attributes.normal;
	const hx = w / 2 - r, hy = h / 2 - r, hz = d / 2 - r, v = new THREE.Vector3(), inner = new THREE.Vector3(), dir = new THREE.Vector3();
	for (let i = 0; i < pos.count; i++) {
		v.fromBufferAttribute(pos, i);
		inner.set(clamp(v.x, -hx, hx), clamp(v.y, -hy, hy), clamp(v.z, -hz, hz));
		dir.copy(v).sub(inner);
		if (dir.lengthSq() > 1e-9) { dir.normalize(); v.copy(inner).addScaledVector(dir, r); nor.setXYZ(i, dir.x, dir.y, dir.z); }
		pos.setXYZ(i, v.x, v.y, v.z);
	}
	pos.needsUpdate = true; nor.needsUpdate = true;
	return g;
}
const GEO = {}; // geometrías compartidas (una por medida)
const rb = (w, h, d, r, seg) => { const k = [w, h, d, r, seg].join(); return GEO[k] || (GEO[k] = roundBox(w, h, d, r, seg)); };
// [U-09] Sombreado tipo dibujo animado (toon, 3 tonos) y contorno de tinta: aspecto de juego de animación.
const TOON_GRAD = (() => { const t = new THREE.DataTexture(new Uint8Array([110, 110, 110, 255, 185, 185, 185, 255, 255, 255, 255, 255]), 3, 1, THREE.RGBAFormat); t.minFilter = t.magFilter = THREE.NearestFilter; t.generateMipmaps = false; t.needsUpdate = true; return t; })();
const lamb = (color, o) => new THREE.MeshToonMaterial(Object.assign({ color, gradientMap: TOON_GRAD }, o || {}));
const phong = (color, o) => { const q = Object.assign({}, o || {}); delete q.shininess; delete q.specular; return new THREE.MeshToonMaterial(Object.assign({ color, gradientMap: TOON_GRAD }, q)); };
const INK = new THREE.MeshBasicMaterial({ color: '#1a1030', side: THREE.BackSide });
// Contorno de tinta: una copia un poco mayor de cada pieza principal, por dentro (técnica de casco invertido).
function inkOutline(root, k) {
	const list = [];
	root.traverse((o) => { if (o.isMesh && o.castShadow && o.geometry && o.geometry.type !== 'PlaneGeometry') { if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere(); if (o.geometry.boundingSphere.radius > 0.32) list.push(o); } });
	for (const o of list) { const c = new THREE.Mesh(o.geometry, INK); c.scale.setScalar(k || 1.07); c.userData.ghostSkip = true; c.userData.ink = true; o.add(c); }
}
const glowMat = (color, op) => new THREE.MeshBasicMaterial({ color, transparent: true, opacity: op === undefined ? 1 : op, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide });
const hashStr2 = (s) => { let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };
const lcg = (seed) => { let s = (seed >>> 0) % 2147483647 || 1; return () => (s = (s * 16807) % 2147483647) / 2147483647; };

// ── Caras (estilo de la lámina de expresiones): ojos con brillo del color del personaje ───────────────
const FIG_FACES = {};
function drawFigFace(kind, blink, eyes) {
	return canvasTex(192, 168, (g, w, h) => {
		g.clearRect(0, 0, w, h); g.lineCap = 'round'; g.lineJoin = 'round';
		const ink = '#1b1626', iris = eyes || '#3a7bff', ex = [58, 134], ey = 64;
		if (kind === 'dormilon') kind = 'dormido';
		const open = (cx, cy, rx, ry, look) => {
			g.fillStyle = ink; g.beginPath(); g.ellipse(cx, cy, rx, ry, 0, 0, TWO_PI); g.fill();
			g.fillStyle = iris; g.beginPath(); g.ellipse(cx, cy + ry * 0.12, rx * 0.74, ry * 0.78, 0, 0, TWO_PI); g.fill();
			g.fillStyle = ink; g.beginPath(); g.ellipse(cx, cy + ry * 0.1, rx * 0.4, ry * 0.46, 0, 0, TWO_PI); g.fill();
			g.fillStyle = '#fff'; g.beginPath(); g.ellipse(cx - rx * 0.28, cy - ry * 0.3, rx * 0.26, ry * 0.26, 0, 0, TWO_PI); g.fill(); g.beginPath(); g.arc(cx + rx * 0.3, cy + ry * 0.3, rx * 0.11, 0, TWO_PI); g.fill();
			if (look) { g.lineWidth = 5; g.strokeStyle = ink; g.beginPath(); g.arc(cx, cy - ry * 0.1, rx * 1.05, Math.PI * 1.1, Math.PI * 1.9); g.stroke(); }
		};
		const arc = (cx, cy, r, up) => { g.lineWidth = 7; g.strokeStyle = ink; g.beginPath(); g.arc(cx, cy, r, up ? Math.PI * 1.1 : Math.PI * 0.1, up ? Math.PI * 1.9 : Math.PI * 0.9); g.stroke(); };
		const star = (cx, cy, R) => { g.fillStyle = '#ffd23c'; g.strokeStyle = ink; g.lineWidth = 3.5; g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? R * 0.45 : R; g.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); } g.closePath(); g.fill(); g.stroke(); };
		const heart = (cx, cy, R) => { g.fillStyle = '#ff3a7a'; g.strokeStyle = ink; g.lineWidth = 3.5; g.beginPath(); g.moveTo(cx, cy + R * 0.9); g.bezierCurveTo(cx - R * 1.5, cy - R * 0.2, cx - R * 0.6, cy - R * 1.2, cx, cy - R * 0.35); g.bezierCurveTo(cx + R * 0.6, cy - R * 1.2, cx + R * 1.5, cy - R * 0.2, cx, cy + R * 0.9); g.fill(); g.stroke(); };
		const brow = (cx, cy, a, len) => { g.lineWidth = 8; g.strokeStyle = ink; g.beginPath(); g.moveTo(cx - len * Math.cos(a), cy - len * Math.sin(a)); g.lineTo(cx + len * Math.cos(a), cy + len * Math.sin(a)); g.stroke(); };
		const mouth = (type) => {
			g.strokeStyle = ink; g.fillStyle = ink; g.lineWidth = 7;
			if (type === 'sonrisa') { g.beginPath(); g.moveTo(66, 118); g.quadraticCurveTo(96, 146, 126, 118); g.stroke(); }
			else if (type === 'abierta') { g.beginPath(); g.moveTo(58, 112); g.quadraticCurveTo(96, 112, 134, 112); g.quadraticCurveTo(128, 154, 96, 154); g.quadraticCurveTo(64, 154, 58, 112); g.closePath(); g.fill(); g.fillStyle = '#ff6a8a'; g.beginPath(); g.ellipse(96, 146, 18, 9, 0, 0, TWO_PI); g.fill(); g.fillStyle = '#fff'; g.fillRect(70, 112, 52, 9); }
			else if (type === 'dientes') { g.fillStyle = '#fff'; g.beginPath(); g.moveTo(54, 108); g.quadraticCurveTo(96, 100, 138, 108); g.quadraticCurveTo(134, 150, 96, 152); g.quadraticCurveTo(58, 150, 54, 108); g.closePath(); g.fill(); g.stroke(); g.lineWidth = 3; g.beginPath(); for (const x of [75, 96, 117]) { g.moveTo(x, 106); g.lineTo(x, 150); } g.moveTo(56, 128); g.lineTo(136, 128); g.stroke(); }
			else if (type === 'lengua') { g.beginPath(); g.moveTo(62, 116); g.quadraticCurveTo(96, 140, 130, 116); g.stroke(); g.fillStyle = '#ff6a8a'; g.beginPath(); g.moveTo(88, 128); g.lineTo(88, 150); g.quadraticCurveTo(100, 160, 112, 150); g.lineTo(112, 126); g.closePath(); g.fill(); g.lineWidth = 4; g.stroke(); }
			else if (type === 'o') { g.beginPath(); g.ellipse(96, 134, 14, 18, 0, 0, TWO_PI); g.fill(); }
			else if (type === 'plana') { g.beginPath(); g.moveTo(72, 130); g.lineTo(120, 130); g.stroke(); }
			else if (type === 'triste') { g.beginPath(); g.moveTo(68, 142); g.quadraticCurveTo(96, 116, 124, 142); g.stroke(); }
			else if (type === 'picara') { g.beginPath(); g.moveTo(68, 128); g.quadraticCurveTo(100, 144, 128, 112); g.stroke(); }
			else if (type === 'ondas') { g.beginPath(); g.moveTo(66, 130); g.quadraticCurveTo(78, 118, 90, 130); g.quadraticCurveTo(102, 142, 114, 130); g.quadraticCurveTo(122, 124, 128, 130); g.stroke(); }
		};
		const tears = (n) => { g.fillStyle = '#5ac8ff'; g.strokeStyle = '#1c6ab0'; g.lineWidth = 2.5; for (const x of ex) for (let i = 0; i < n; i++) { const yy = ey + 26 + i * 22; g.beginPath(); g.moveTo(x, yy - 12); g.quadraticCurveTo(x + 11, yy + 6, x, yy + 12); g.quadraticCurveTo(x - 11, yy + 6, x, yy - 12); g.fill(); g.stroke(); } };
		const cheeks = () => { g.fillStyle = 'rgba(255,90,110,.28)'; for (const x of [34, 158]) { g.beginPath(); g.ellipse(x, 104, 14, 8, 0, 0, TWO_PI); g.fill(); } };
		const eyePair = (rx, ry) => { for (const x of ex) { if (blink) arc(x, ey + 4, 18, false); else open(x, ey, rx, ry); } };
		switch (kind) {
			case 'curioso': if (blink) { for (const x of ex) arc(x, ey + 4, 16, false); } else { open(ex[0], ey, 15, 24); open(ex[1], ey - 2, 22, 30); } brow(ex[1], ey - 42, -0.25, 17); mouth('sonrisa'); break;
			case 'enfadado': case 'ceno': eyePair(17, 24); brow(ex[0], ey - 36, 0.5, 22); brow(ex[1], ey - 36, -0.5, 22); mouth('plana'); break;
			case 'dormido': arc(ex[0], ey + 6, 18, false); arc(ex[1], ey + 6, 18, false); mouth('o'); g.fillStyle = '#7ad0ff'; g.font = '900 30px Arial'; g.fillText('z', 150, 40); g.font = '900 22px Arial'; g.fillText('z', 168, 24); break;
			case 'lengua': for (const x of ex) arc(x, ey + 4, 18, true); mouth('lengua'); cheeks(); break;
			case 'guino': open(ex[0], ey, 18, 26); g.lineWidth = 8; g.strokeStyle = ink; g.beginPath(); g.moveTo(ex[1] - 18, ey - 14); g.lineTo(ex[1] + 10, ey + 2); g.lineTo(ex[1] - 18, ey + 18); g.stroke(); mouth('sonrisa'); cheeks(); break;
			case 'corazones': heart(ex[0], ey, 19); heart(ex[1], ey, 19); mouth('abierta'); cheeks(); break;
			case 'llorando': if (blink) { for (const x of ex) arc(x, ey + 4, 18, false); } else { open(ex[0], ey, 18, 26); open(ex[1], ey, 18, 26); } tears(2); brow(ex[0], ey - 38, -0.4, 18); brow(ex[1], ey - 38, 0.4, 18); mouth('triste'); break;
			case 'poker': for (const x of ex) { if (blink) arc(x, ey + 4, 14, false); else { g.fillStyle = ink; g.beginPath(); g.ellipse(x, ey, 10, 12, 0, 0, TWO_PI); g.fill(); g.fillStyle = '#fff'; g.beginPath(); g.arc(x - 3, ey - 4, 3, 0, TWO_PI); g.fill(); } } mouth('plana'); break;
			case 'picaro': for (const x of ex) { if (blink) arc(x, ey + 4, 16, false); else { open(x, ey + 4, 17, 18); g.fillStyle = 'rgba(0,0,0,0)'; g.strokeStyle = ink; g.lineWidth = 8; g.beginPath(); g.moveTo(x - 20, ey - 8); g.lineTo(x + 20, ey - 8); g.stroke(); } } brow(ex[1], ey - 40, -0.35, 18); mouth('picara'); break;
			case 'fiero': eyePair(16, 22); brow(ex[0], ey - 36, 0.45, 22); brow(ex[1], ey - 36, -0.45, 22); mouth('dientes'); break;
			case 'estrellas': star(ex[0], ey, 24); star(ex[1], ey, 24); mouth('abierta'); cheeks(); break;
			case 'risa': arc(ex[0], ey + 8, 18, true); arc(ex[1], ey + 8, 18, true); tears(1); mouth('abierta'); cheeks(); break;
			case 'sorpresa': if (blink) { for (const x of ex) arc(x, ey + 4, 16, false); } else { open(ex[0], ey, 20, 30); open(ex[1], ey, 20, 30); } brow(ex[0], ey - 44, -0.15, 18); brow(ex[1], ey - 44, 0.15, 18); mouth('o'); break;
			case 'espiral': for (const x of ex) { g.lineWidth = 4.5; g.strokeStyle = ink; g.beginPath(); for (let a = 0; a < 5.6 * Math.PI; a += 0.2) { const r = 1 + a * 1.25; g.lineTo(x + Math.cos(a) * r, ey + Math.sin(a) * r); } g.stroke(); } mouth('ondas'); break;
			default: eyePair(17, 25); brow(ex[0], ey - 38, -0.12, 17); brow(ex[1], ey - 38, 0.12, 17); mouth('abierta'); cheeks(); // alegre
		}
	});
}
function faceTexture(kind, blink, eyes) {
	if (eyes && String(eyes).startsWith('mold:')) return moldFaceTexture(kind, blink, eyes); // [U-11] rostro del molde
	const key = kind + (blink ? '_b' : '') + (eyes || '');
	return FIG_FACES[key] || (FIG_FACES[key] = drawFigFace(kind, blink, eyes));
}

// ── Camisetas: color del equipo + patrón del equipo (rayas o lunares) + diseño + dorsal + escudo ──────
const JERSEY_TEX = {};
function jerseyTex(team, jl, number, side, emblemId, clubName) {
	const key = [team, jl.design, jl.trim, number, side, side === 'front' ? emblemId : clubName].join('|');
	if (JERSEY_TEX[key]) return JERSEY_TEX[key];
	return (JERSEY_TEX[key] = canvasTex(340, 200, (g, w, h) => {
		const T = C.Teams[team];
		g.fillStyle = T.color; g.fillRect(0, 0, w, h);
		g.fillStyle = 'rgba(255,255,255,.30)';
		if (T.pattern === 'Rayas') for (let y = 12; y < h; y += 34) g.fillRect(0, y, w, 12);
		else for (let y = 18, r = 0; y < h; y += 38, r++) for (let x = r % 2 ? 16 : 42; x < w; x += 52) { g.beginPath(); g.arc(x, y, 8, 0, TWO_PI); g.fill(); }
		const tr = jl.trim, rnd = lcg(hashStr2(jl.design));
		g.save();
		switch (jl.design) {
			case 'rayas': g.fillStyle = 'rgba(255,255,255,.55)'; for (let x = 10; x < w; x += 24) g.fillRect(x, 0, 5, h); break;
			case 'arpillera': g.strokeStyle = 'rgba(70,45,20,.35)'; g.lineWidth = 2; for (let i = 0; i < w; i += 7) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i, h); g.stroke(); } for (let i = 0; i < h; i += 7) { g.beginPath(); g.moveTo(0, i); g.lineTo(w, i); g.stroke(); } break;
			case 'franjas': g.fillStyle = 'rgba(255,243,220,.75)'; for (let y = 24; y < h; y += 52) g.fillRect(0, y, w, 20); break;
			case 'pana': g.fillStyle = 'rgba(255,220,170,.22)'; for (let x = 0; x < w; x += 8) g.fillRect(x, 0, 3, h); break;
			case 'parches': for (const [x, y, c] of [[24, 28, '#d9454f'], [210, 22, '#ffc23c'], [34, 120, '#4bae6e'], [250, 112, '#e2cda0'], [140, 150, '#8a4dff']]) { g.fillStyle = c; g.fillRect(x, y, 50, 40); g.setLineDash([5, 4]); g.strokeStyle = '#fff'; g.lineWidth = 2.5; g.strokeRect(x + 3, y + 3, 44, 34); g.setLineDash([]); } break;
			case 'ganchillo': for (let y = 0; y < h; y += 20) for (let x = 0; x < w; x += 20) { g.strokeStyle = 'rgba(255,230,200,.45)'; g.lineWidth = 3; g.strokeRect(x + 2, y + 2, 16, 16); } break;
			case 'diagonal': g.fillStyle = 'rgba(255,255,255,.85)'; polyPath(g, [[0, h * 0.45], [0, h * 0.8], [w, h * 0.35], [w, 0]]); g.fill(); g.fillStyle = 'rgba(255,255,255,.35)'; polyPath(g, [[0, h * 0.85], [0, h], [w, h * 0.6], [w, h * 0.45]]); g.fill(); break;
			case 'cuadros': for (let y = 0; y < h; y += 34) for (let x = 0; x < w; x += 34) if (((x + y) / 34) % 2 === 0) { g.fillStyle = 'rgba(255,255,255,.26)'; g.fillRect(x, y, 34, 34); } break;
			case 'circo': g.fillStyle = 'rgba(255,255,255,.88)'; for (let x = 0; x < w; x += 54) g.fillRect(x, 0, 27, h); g.fillStyle = '#ffc23c'; g.fillRect(0, h - 20, w, 20); for (let x = 4; x < w; x += 14) { g.fillStyle = '#ffc23c'; polyPath(g, [[x, h - 20], [x + 7, h - 4], [x + 14, h - 20]]); g.fill(); } break;
			case 'pixeles': for (let i = 0; i < 60; i++) { g.fillStyle = ['#3fe0ff', '#ff4fa3', '#ffe14d', '#7cff6b'][i % 4]; g.fillRect(Math.floor(rnd() * 20) * 17, Math.floor(rnd() * 12) * 17, 17, 17); } break;
			case 'ribete': g.fillStyle = tr; g.fillRect(0, h - 16, w, 16); g.fillRect(0, 0, w, 12); g.fillRect(0, 0, 10, h); g.fillRect(w - 10, 0, 10, h); g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(0, h - 22, w, 4); break;
			case 'llamas': for (let x = 0; x < w; x += 40) { g.fillStyle = '#ff7a1e'; polyPath(g, [[x, h], [x + 6, h * 0.6], [x + 20, h * 0.78], [x + 28, h * 0.5], [x + 40, h]]); g.fill(); g.fillStyle = '#ffe14d'; polyPath(g, [[x + 8, h], [x + 16, h * 0.78], [x + 24, h * 0.9], [x + 30, h]]); g.fill(); } break;
			case 'degradado': { const l = g.createLinearGradient(0, 0, 0, h); l.addColorStop(0, 'rgba(255,255,255,.35)'); l.addColorStop(1, 'rgba(0,0,30,.55)'); g.fillStyle = l; g.fillRect(0, 0, w, h); break; }
			case 'retales': for (let y = 0; y < h; y += 40) for (let x = 0; x < w; x += 52) { g.fillStyle = ['#f4d27a', '#c98f1c', '#fff0b0', '#e0a830'][Math.floor(rnd() * 4)]; g.globalAlpha = 0.7; g.fillRect(x, y, 52, 40); g.globalAlpha = 1; g.strokeStyle = '#8a5a10'; g.setLineDash([4, 3]); g.strokeRect(x + 2, y + 2, 48, 36); g.setLineDash([]); } break;
			case 'neon': g.shadowColor = '#3fe0ff'; g.shadowBlur = 14; g.lineWidth = 6; g.strokeStyle = '#3fe0ff'; g.beginPath(); g.moveTo(0, 40); g.lineTo(90, 40); g.lineTo(130, 100); g.lineTo(w, 100); g.stroke(); g.shadowColor = '#b04cff'; g.strokeStyle = '#b04cff'; g.beginPath(); g.moveTo(0, 150); g.lineTo(150, 150); g.lineTo(190, 70); g.lineTo(w, 70); g.stroke(); g.shadowBlur = 0; break;
			case 'galaxia': { const l = g.createLinearGradient(0, 0, w, h); l.addColorStop(0, 'rgba(20,10,60,.55)'); l.addColorStop(0.6, 'rgba(120,50,190,.45)'); l.addColorStop(1, 'rgba(40,120,220,.4)'); g.fillStyle = l; g.fillRect(0, 0, w, h); g.fillStyle = '#fff'; for (let i = 0; i < 46; i++) { g.globalAlpha = 0.5 + rnd() * 0.5; g.beginPath(); g.arc(rnd() * w, rnd() * h, 0.8 + rnd() * 2, 0, TWO_PI); g.fill(); } g.globalAlpha = 1; break; }
			case 'corona': if (side === 'front') drawCrown(g, w / 2, h * 0.78, w * 0.36); g.fillStyle = tr; g.fillRect(0, h - 14, w, 14); break;
		}
		g.restore();
		if (side === 'front') {
			// Cuello en V y escudo en el pecho (a la izquierda del jugador).
			g.fillStyle = shade(T.color, -0.45); polyPath(g, [[w / 2 - 44, 0], [w / 2 + 44, 0], [w / 2, 40]]); g.fill();
			g.strokeStyle = jl.gold ? '#ffc23c' : '#ffffff'; g.lineWidth = 5; g.beginPath(); g.moveTo(w / 2 - 44, 0); g.lineTo(w / 2, 40); g.lineTo(w / 2 + 44, 0); g.stroke();
			const e = LOOK[emblemId]; if (e) drawShield(g, w * 0.8, h * 0.28, 46, e);
			if (jl.design !== 'corona') { g.font = '900 76px "Exo 2", Arial Black, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineWidth = 9; g.strokeStyle = 'rgba(10,5,30,.8)'; g.strokeText(String(number), w * 0.44, h * 0.66); g.fillStyle = jl.gold ? '#ffd23c' : '#ffffff'; g.fillText(String(number), w * 0.44, h * 0.66); }
		} else {
			g.textAlign = 'center'; g.textBaseline = 'middle';
			g.font = '800 26px "Exo 2", Arial, sans-serif'; g.lineWidth = 5; g.strokeStyle = 'rgba(10,5,30,.75)'; const nm = String(clubName || 'TRAPO').toUpperCase(); g.strokeText(nm, w / 2, h * 0.2); g.fillStyle = jl.gold ? '#ffd23c' : '#ffffff'; g.fillText(nm, w / 2, h * 0.2);
			g.font = '900 128px "Exo 2", Arial Black, sans-serif'; g.lineWidth = 12; g.strokeStyle = 'rgba(10,5,30,.85)'; g.strokeText(String(number), w / 2, h * 0.6); g.fillStyle = jl.gold ? '#ffd23c' : '#ffffff'; g.fillText(String(number), w / 2, h * 0.6);
		}
	}));
}

// ── Pelo ─────────────────────────────────────────────────────────────────────────────────────────────
function buildHair(fig) {
	const g = new THREE.Group(), top = new THREE.Group(), back = new THREE.Group(); g.add(top, back);
	g.userData = { top, back, flames: [] };
	const glow = fig.sig === 'glow' || fig.hair === 'flama';
	const mat = glow ? new THREE.MeshPhongMaterial({ color: fig.hairColor, shininess: 30, emissive: fig.hairColor, emissiveIntensity: fig.hair === 'flama' ? 0.85 : 0.4 }) : phong(fig.hairColor, { shininess: 35 });
	const put = (parent, geo, x, y, z, rx, ry, rz) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.rotation.set(rx || 0, ry || 0, rz || 0); m.castShadow = true; parent.add(m); return m; };
	const cone = (parent, r, h, x, y, z, rx, rz, seg) => put(parent, new THREE.ConeGeometry(r, h, seg || 5), x, y, z, rx, 0, rz);
	const sph = (parent, r, x, y, z) => put(parent, new THREE.SphereGeometry(r, 12, 10), x, y, z);
	const cap = () => { put(top, rb(2.14, 0.66, 2.06, 0.3, 3), 0, 0.8, 0.02); put(back, rb(2.1, 1.5, 0.6, 0.25, 3), 0, 0.2, 0.72); put(back, rb(0.34, 0.8, 1.2, 0.12, 2), -1.03, 0.45, 0.2); put(back, rb(0.34, 0.8, 1.2, 0.12, 2), 1.03, 0.45, 0.2); };
	const spikes = (n, hMin, hMax, back2) => { const r = lcg(hashStr2(fig.id)); for (let i = 0; i < n; i++) { const a = (i / n) * TWO_PI, rad = 0.2 + r() * 0.75, x = Math.cos(a) * rad, z = Math.sin(a) * rad * 0.9; const hh = hMin + r() * (hMax - hMin); const c = cone(top, 0.34, hh, x, 1.0 + hh * 0.38, z, (z > 0 ? 1 : -1) * 0.12 * (back2 ? 3 : 1) * Math.abs(z), -x * 0.45); if (fig.hair === 'flama') g.userData.flames.push(c); } };
	switch (fig.hair) {
		case 'corto': cap(); cone(top, 0.28, 0.7, -0.5, 1.25, -0.3, -0.3, 0.3); cone(top, 0.3, 0.8, 0.2, 1.3, -0.1, -0.2, -0.1); cone(top, 0.28, 0.7, 0.65, 1.2, 0.2, 0.1, -0.3); put(top, rb(1.3, 0.3, 0.3, 0.12, 2), 0, 0.55, -0.98); break;
		case 'pinchos': cap(); spikes(9, 0.9, 1.5, false); for (const x of [-0.55, 0, 0.55]) cone(top, 0.3, 0.9, x, 0.6, -1.0, -1.15, 0); break;
		case 'pinchos_largos': cap(); spikes(10, 1.5, 2.5, true); for (const x of [-0.6, 0, 0.6]) cone(top, 0.3, 1.2, x, 0.5, -1.0, -1.0, 0); for (const x of [-0.8, 0.8]) cone(back, 0.32, 1.9, x, -0.2, 1.0, 0.45, x > 0 ? -0.25 : 0.25); cone(back, 0.34, 2.2, 0, -0.3, 1.05, 0.4, 0); break;
		case 'largo': cap(); put(back, rb(2.3, 3.0, 0.7, 0.3, 3), 0, -0.6, 0.78); put(back, rb(0.5, 2.1, 0.8, 0.2, 3), -1.08, -0.4, -0.05); put(back, rb(0.5, 2.1, 0.8, 0.2, 3), 1.08, -0.4, -0.05); put(top, rb(1.2, 0.5, 0.3, 0.12, 2), -0.45, 0.55, -0.98, 0, 0, 0.18); put(top, rb(1.0, 0.5, 0.3, 0.12, 2), 0.55, 0.52, -0.98, 0, 0, -0.18); break;
		case 'lado': cap(); put(top, rb(1.7, 0.6, 0.5, 0.2, 3), -0.3, 0.55, -0.95, 0, 0, -0.32); put(top, rb(0.8, 0.5, 0.45, 0.16, 2), 0.75, 0.5, -0.95, 0, 0, 0.2); cone(top, 0.3, 0.9, 0.2, 1.4, -0.2, -0.3, -0.5); break;
		case 'coleta': cap(); sph(back, 0.5, 0, 0.75, 1.05); sph(back, 0.5, 0, 0.25, 1.4); sph(back, 0.42, 0, -0.35, 1.55); sph(back, 0.3, 0, -0.9, 1.5); put(back, new THREE.TorusGeometry(0.4, 0.09, 6, 14), 0, 0.85, 1.0, Math.PI / 2.4, 0, 0).material = phong('#ff4fa3'); break;
		case 'coletas': cap(); for (const s of [-1, 1]) { sph(back, 0.5, s * 1.25, 0.6, 0.2); sph(back, 0.55, s * 1.4, 0.0, 0.2); sph(back, 0.45, s * 1.45, -0.65, 0.2); sph(back, 0.32, s * 1.42, -1.2, 0.2); const bow = put(back, new THREE.OctahedronGeometry(0.3, 0), s * 1.25, 0.85, 0.15); bow.scale.set(1.6, 1, 0.7); bow.material = phong('#ffffff'); } break;
		case 'mono': cap(); sph(top, 0.62, 0, 1.45, 0.15); put(top, new THREE.TorusGeometry(0.55, 0.09, 6, 14), 0, 1.05, 0.15, Math.PI / 2, 0, 0).material = phong('#e8e8ff'); break;
		case 'cresta': put(back, rb(2.1, 1.4, 0.6, 0.25, 3), 0, 0.15, 0.72); for (let i = 0; i < 7; i++) { const z = -0.85 + i * 0.28; const h = 1.1 + Math.sin(i / 6 * Math.PI) * 0.9; cone(top, 0.32, h, 0, 1.05 + h * 0.3, z, 0.1 * (i - 3) * 0.3, 0, 4).scale.set(0.5, 1, 1); } put(top, rb(0.4, 0.5, 1.9, 0.14, 2), 0, 0.98, 0); break;
		case 'afro': put(back, rb(2.0, 1.2, 0.5, 0.22, 3), 0, 0.2, 0.7); sph(top, 1.3, 0, 1.2, 0.25); sph(top, 0.75, -1.0, 0.55, 0.35); sph(top, 0.75, 1.0, 0.55, 0.35); sph(top, 0.6, 0, 0.95, -0.55); break;
		case 'flama': cap(); spikes(11, 1.2, 2.2, true); for (const x of [-0.5, 0.5]) { const c = cone(top, 0.28, 1.0, x, 0.65, -1.0, -1.1, 0); g.userData.flames.push(c); } break;
		default: cap();
	}
	return g;
}

// ── Accesorios ───────────────────────────────────────────────────────────────────────────────────────
const HEAD_TOP = 0.98; // la cabeza mide ±0.98 desde su centro
const metal = (c) => phong(c, { shininess: 90, specular: '#ffffff' });
function crownMesh(col, trim, gemCol, tall) {
	const g = new THREE.Group(), n = 5, H = tall || 1;
	const band = new THREE.Mesh(new THREE.CylinderGeometry(0.98, 0.92, 0.46, 24, 1, true), metal(col)); band.material.side = THREE.DoubleSide; g.add(band);
	const rim = new THREE.Mesh(new THREE.TorusGeometry(0.96, 0.07, 6, 24), metal(trim)); rim.rotation.x = Math.PI / 2; rim.position.y = -0.22; g.add(rim);
	for (let i = 0; i < n; i++) {
		const a = (i / n) * TWO_PI, x = Math.sin(a) * 0.88, z = Math.cos(a) * 0.88;
		const sp = new THREE.Mesh(new THREE.ConeGeometry(0.22, 0.95 * H, 4), metal(col)); sp.position.set(x, 0.45 + 0.2 * H, z); g.add(sp);
		const ball = new THREE.Mesh(new THREE.SphereGeometry(0.12, 8, 6), metal(trim)); ball.position.set(x, 0.96 * H + 0.2, z); g.add(ball);
		const gem = new THREE.Mesh(new THREE.OctahedronGeometry(0.11, 0), new THREE.MeshPhongMaterial({ color: gemCol, emissive: gemCol, emissiveIntensity: 0.5, shininess: 120 })); gem.position.set(x * 1.02, -0.02, z * 1.02); g.add(gem);
	}
	return g;
}
function headphones(col, glow, band) {
	const g = new THREE.Group();
	const arc = new THREE.Mesh(new THREE.TorusGeometry(1.08, 0.1, 8, 24, Math.PI), phong(band || col)); arc.rotation.z = 0; arc.position.y = 0.05; g.add(arc);
	for (const s of [-1, 1]) {
		const cup = new THREE.Mesh(new THREE.CylinderGeometry(0.52, 0.52, 0.42, 20), phong(col)); cup.rotation.z = Math.PI / 2; cup.position.set(s * 1.1, 0.05, 0.05); g.add(cup);
		const ring = new THREE.Mesh(new THREE.TorusGeometry(0.4, 0.06, 6, 20), new THREE.MeshBasicMaterial({ color: glow })); ring.rotation.y = Math.PI / 2; ring.position.set(s * 1.33, 0.05, 0.05); g.add(ring);
		const pad = new THREE.Mesh(new THREE.CylinderGeometry(0.46, 0.46, 0.14, 16), lamb('#2a2a36')); pad.rotation.z = Math.PI / 2; pad.position.set(s * 0.93, 0.05, 0.05); g.add(pad);
	}
	return g;
}
function glasses(lens, frame, glow, visor) {
	const g = new THREE.Group();
	const lensMat = new THREE.MeshPhongMaterial({ color: lens, shininess: 120, specular: '#ffffff', emissive: glow || '#000000', emissiveIntensity: glow ? 0.45 : 0, transparent: true, opacity: visor ? 0.82 : 0.95 });
	if (visor) { const v = new THREE.Mesh(rb(1.9, 0.52, 0.2, 0.12, 2), lensMat); g.add(v); }
	else for (const s of [-1, 1]) { const l = new THREE.Mesh(rb(0.78, 0.55, 0.16, 0.14, 2), lensMat); l.position.set(s * 0.46, 0, 0); g.add(l); const fr = new THREE.Mesh(rb(0.88, 0.65, 0.1, 0.16, 2), phong(frame)); fr.position.set(s * 0.46, 0, 0.06); g.add(fr); }
	if (!visor) { const br = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.08, 0.1), phong(frame)); g.add(br); }
	for (const s of [-1, 1]) { const arm = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.08, 1.0), phong(frame)); arm.position.set(s * 0.97, 0, 0.5); g.add(arm); }
	return g;
}
const WING_TEX = {};
function wingTex(type) {
	if (WING_TEX[type]) return WING_TEX[type];
	return (WING_TEX[type] = canvasTex(256, 256, (g, w, h) => {
		g.clearRect(0, 0, w, h);
		const pal = { angel: ['#ffffff', '#d8e4ff', '#9fb4e8'], energia: ['#c8f6ff', '#3fc8ff', '#1a6aff'], oro: ['#fff6c0', '#ffc23c', '#c8860a'], nebulosa: ['#f0d8ff', '#a05cff', '#4a1aa8'], brasa: ['#ffe9a0', '#ff7a1e', '#c81e1e'] }[type] || ['#fff', '#ccc', '#999'];
		// Plumas en abanico: filas de plumas largas que salen del hombro (abajo a la izquierda).
		const rows = [[0.0, 7, 200, 22], [0.12, 6, 170, 20], [0.26, 5, 140, 18]];
		for (const [off, n, len, wd] of rows) for (let i = 0; i < n; i++) {
			const t = i / (n - 1), a = -1.35 + t * 1.15 + off * 0.2, L = len * (1 - t * 0.3) + 24, x0 = 18 + off * 40, y0 = h - 24 - off * 60;
			g.save(); g.translate(x0, y0); g.rotate(a);
			const gr = g.createLinearGradient(0, 0, L, 0); gr.addColorStop(0, pal[2]); gr.addColorStop(0.5, pal[1]); gr.addColorStop(1, pal[0]);
			g.fillStyle = gr; g.strokeStyle = type === 'energia' ? '#fff' : 'rgba(30,20,60,.55)'; g.lineWidth = 2;
			g.beginPath(); g.moveTo(0, 0); g.quadraticCurveTo(L * 0.5, -wd, L, 0); g.quadraticCurveTo(L * 0.5, wd, 0, 0); g.closePath(); g.fill(); g.stroke();
			g.restore();
		}
		if (type === 'nebulosa') { g.fillStyle = '#fff'; for (let i = 0; i < 24; i++) { g.globalAlpha = 0.5 + Math.random() * 0.5; g.beginPath(); g.arc(30 + Math.random() * 190, 30 + Math.random() * 190, 1 + Math.random() * 2, 0, TWO_PI); g.fill(); } g.globalAlpha = 1; }
		if (type === 'brasa') { g.fillStyle = 'rgba(255,230,120,.7)'; for (let i = 0; i < 14; i++) { g.beginPath(); g.arc(40 + Math.random() * 180, 20 + Math.random() * 140, 2 + Math.random() * 3, 0, TWO_PI); g.fill(); } }
	}));
}
function wingsGroup(type) {
	const g = new THREE.Group(); g.userData.wings = [];
	const glowy = type === 'energia' || type === 'nebulosa' || type === 'brasa' || type === 'oro';
	for (const s of [-1, 1]) {
		const pivot = new THREE.Group(); pivot.position.set(s * 0.35, 0.7, 0.85); g.add(pivot);
		const mat = new THREE.MeshBasicMaterial({ map: wingTex(type), transparent: true, side: THREE.DoubleSide, depthWrite: false, blending: glowy ? THREE.AdditiveBlending : THREE.NormalBlending, alphaTest: 0.02 });
		const m = new THREE.Mesh(new THREE.PlaneGeometry(6.0, 6.0), mat); m.position.set(s * 2.75, 1.3, 0); m.scale.x = s; pivot.add(m);
		pivot.userData = { s }; g.userData.wings.push(pivot);
	}
	return g;
}
// buildAcc devuelve { g, parent, hideHair, tick }
function buildAcc(m, id) {
	const j = m.j, head = m.headG, L = LOOK[id] || {}, g = new THREE.Group();
	const mesh = (geo, mat, x, y, z) => { const o = new THREE.Mesh(geo, mat); o.position.set(x, y, z); o.castShadow = true; g.add(o); return o; };
	const dome = (col, y, r) => mesh(new THREE.SphereGeometry(r || 1.05, 18, 10, 0, TWO_PI, 0, Math.PI / 2), phong(col, { shininess: 30 }), 0, y, 0);
	let parent = head, hideHair = false, tick = null;
	switch (id) {
		case 'acc_gorro_con_pompon': { dome('#d9454f', 0.55, 1.12); mesh(new THREE.TorusGeometry(1.08, 0.2, 8, 22), lamb('#fff3dc'), 0, 0.55, 0).rotation.x = Math.PI / 2; const pp = mesh(new THREE.SphereGeometry(0.4, 10, 8), lamb('#fff3dc'), 0, 1.75, 0); hideHair = true; tick = (t, sp) => { pp.position.y = 1.75 + Math.abs(Math.sin(t * 9)) * Math.min(0.35, sp * 0.03); }; break; }
		case 'acc_diadema_de_sudor': { mesh(new THREE.TorusGeometry(1.0, 0.17, 8, 24), lamb('#ffffff'), 0, 0.5, 0).rotation.x = Math.PI / 2 - 0.1; mesh(new THREE.TorusGeometry(1.02, 0.07, 6, 24), lamb('#d9454f'), 0, 0.52, 0).rotation.x = Math.PI / 2 - 0.1; break; }
		case 'acc_gorra_de_visera': case 'acc_gorra_roja': { const col = id === 'acc_gorra_roja' ? '#d9302c' : '#2f6fd0'; dome(col, 0.45, 1.08); const v = mesh(new THREE.CylinderGeometry(0.95, 0.95, 0.1, 18, 1, false, Math.PI * 0.75, Math.PI * 0.5), phong(col), 0, 0.5, -0.55); v.scale.set(1, 1, 1.3); mesh(new THREE.CylinderGeometry(0.16, 0.16, 0.12, 10), lamb('#fff3dc'), 0, 1.5, 0); hideHair = true; break; }
		case 'acc_antenas_de_limpiapipas': for (const s of [-1, 1]) { const st = mesh(new THREE.CylinderGeometry(0.06, 0.06, 1.4, 6), lamb('#7bd34a'), s * 0.5, 1.55, 0); st.rotation.z = -s * 0.3; mesh(new THREE.TorusGeometry(0.24, 0.07, 6, 14), lamb('#ff4fa3'), s * 0.74, 2.3, 0); } break;
		case 'acc_casco_vikingo_de_fieltro': { dome('#8c8c96', 0.45, 1.1); mesh(new THREE.TorusGeometry(1.1, 0.12, 6, 22), metal('#c89a3c'), 0, 0.5, 0).rotation.x = Math.PI / 2; for (const s of [-1, 1]) { const h = mesh(new THREE.ConeGeometry(0.32, 1.4, 10), lamb('#fff3dc'), s * 1.3, 1.2, 0); h.rotation.z = -s * 0.9; } hideHair = true; break; }
		case 'acc_helice_de_gorro': { dome('#ffc23c', 0.45, 1.1); mesh(new THREE.CylinderGeometry(0.06, 0.06, 0.4, 6), lamb('#444'), 0, 1.65, 0); const pr = new THREE.Group(); pr.position.set(0, 1.85, 0); g.add(pr); pr.add(new THREE.Mesh(new THREE.BoxGeometry(1.9, 0.06, 0.3), lamb('#d9454f')), new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.06, 1.9), lamb('#2f8fe0'))); hideHair = true; tick = (t, sp, dt) => { pr.rotation.y += dt * (2 + sp * 2.2); }; break; }
		case 'acc_corona_dorada': { const c = crownMesh('#ffd23c', '#fff3a0', '#e8322c', 1.1); c.position.y = HEAD_TOP + 0.2; g.add(c); tick = (t) => { c.position.y = HEAD_TOP + 0.2 + Math.sin(t * 2) * 0.04; }; break; }
		case 'acc_corona_azul': { const c = crownMesh('#dfe9ff', '#59a8ff', '#2f6aff', 1.0); c.position.y = HEAD_TOP + 0.2; g.add(c); break; }
		case 'acc_corona_rosa': { const c = crownMesh('#ffb0d8', '#ff4fa3', '#ff2a8a', 1.0); c.position.y = HEAD_TOP + 0.2; g.add(c); break; }
		case 'acc_corona_negra': { const c = crownMesh('#26262f', '#e8322c', '#ff3a3a', 1.1); c.position.y = HEAD_TOP + 0.2; g.add(c); break; }
		case 'acc_corona_mini': { const c = crownMesh('#ffd23c', '#fff3a0', '#3fb8ff', 0.6); c.scale.setScalar(0.62); c.position.set(0, HEAD_TOP + 0.12, -0.2); c.rotation.x = -0.15; g.add(c); break; }
		case 'acc_auriculares_azules': { const h = headphones('#1c3a9a', '#3fe0ff', '#2a56d8'); h.position.y = 0.0; g.add(h); break; }
		case 'acc_auriculares_blancos': { const h = headphones('#f4f4fa', '#b07cff', '#e8e8f2'); g.add(h); break; }
		case 'acc_auriculares_oscuros': { const h = headphones('#1a1a24', '#3a8aff', '#2a2a38'); g.add(h); break; }
		case 'acc_halo': case 'acc_halo_rosa': { const col = id === 'acc_halo' ? '#ffd23c' : '#ff4fa3'; const r = mesh(new THREE.TorusGeometry(0.85, 0.1, 8, 28), new THREE.MeshBasicMaterial({ color: col }), 0, HEAD_TOP + 0.85, 0); r.rotation.x = Math.PI / 2; const gl = mesh(new THREE.TorusGeometry(0.85, 0.28, 8, 28), glowMat(col, 0.35), 0, HEAD_TOP + 0.85, 0); gl.rotation.x = Math.PI / 2; tick = (t) => { r.position.y = gl.position.y = HEAD_TOP + 0.85 + Math.sin(t * 2.2) * 0.07; r.rotation.z = t * 0.6; }; break; }
		case 'acc_gafas_de_sol': { const s = glasses('#15151f', '#0e0e16', null); s.position.set(0, 0.02, -0.98); g.add(s); break; }
		case 'acc_gafas_naranja': { const s = glasses('#ff8a1e', '#3a2410', '#ff6a00'); s.position.set(0, 0.02, -0.98); g.add(s); break; }
		case 'acc_gafas_azules': { const s = glasses('#2a8aff', '#e8f0ff', '#2a8aff'); s.position.set(0, 0.02, -0.98); g.add(s); break; }
		case 'acc_gafas_visor': { const s = glasses('#3fe0ff', '#1a1a2a', '#3fe0ff', true); s.position.set(0, 0.02, -0.98); g.add(s); break; }
		case 'acc_pajarita': { parent = j.waist; for (const s of [-1, 1]) { const c = mesh(new THREE.ConeGeometry(0.3, 0.6, 4), lamb('#7b4bb7'), s * 0.32, 1.28, -0.78); c.rotation.z = s * Math.PI / 2; } mesh(new THREE.SphereGeometry(0.14, 8, 6), lamb('#ffc23c'), 0, 1.28, -0.8); break; }
		case 'acc_silbato_colgante': { parent = j.waist; mesh(new THREE.TorusGeometry(0.62, 0.04, 4, 20, Math.PI), lamb('#fff3dc'), 0, 1.4, -0.72).rotation.z = Math.PI; const w = mesh(new THREE.CylinderGeometry(0.17, 0.17, 0.42, 10), metal('#ffc23c'), 0, 0.72, -0.84); w.rotation.z = Math.PI / 2; break; }
		case 'acc_bufanda': { parent = j.waist; const T = C.Teams[m.team]; mesh(new THREE.TorusGeometry(0.72, 0.22, 8, 18), lamb(T.dark), 0, 1.3, 0).rotation.x = Math.PI / 2; mesh(new THREE.BoxGeometry(0.42, 1.3, 0.14), lamb(T.light), 0.45, 0.65, -0.82); mesh(new THREE.BoxGeometry(0.42, 0.14, 0.15), lamb(T.dark), 0.45, 0.2, -0.82); break; }
		case 'acc_munequeras': { for (const s of ['L', 'R']) { const w = new THREE.Mesh(new THREE.CylinderGeometry(0.29, 0.29, 0.34, 12), lamb('#ffffff')); w.position.set(0, -0.62, 0); j['el' + s].add(w); const r = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.08, 12), lamb('#d9454f')); r.position.set(0, -0.62, 0); j['el' + s].add(r); (g.userData.multi = g.userData.multi || []).push(w, r); } return { g, parent: null, hideHair, tick }; }
		case 'acc_mochila_mini': { parent = j.waist; mesh(new THREE.BoxGeometry(1.5, 1.3, 0.6), lamb('#4bae6e'), 0, 0.65, 0.95); mesh(new THREE.BoxGeometry(1.2, 0.5, 0.25), lamb('#3a8a55'), 0, 0.3, 1.32); mesh(new THREE.CylinderGeometry(0.2, 0.2, 0.06, 12), metal('#ffc23c'), 0.4, 0.95, 1.27).rotation.x = Math.PI / 2; break; }
		case 'acc_cinturon_de_botones': { parent = j.hips; mesh(new THREE.BoxGeometry(2.14, 0.28, 1.54), lamb('#6b3f22'), 0, 0.5, 0); for (let i = 0; i < 6; i++) { const b = mesh(new THREE.CylinderGeometry(0.11, 0.11, 0.06, 10), lamb(['#d9454f', '#ffc23c', '#2f8fe0'][i % 3]), -0.75 + i * 0.3, 0.5, -0.78); b.rotation.x = Math.PI / 2; } break; }
		case 'acc_alas_blancas': case 'acc_alas_azules': case 'acc_alas_doradas': case 'acc_alas_moradas': case 'acc_alas_rojas': {
			parent = j.waist; const w = wingsGroup(L.wings); g.add(w); const ps = w.userData.wings;
			tick = (t, sp) => { const flap = Math.sin(t * (2 + sp * 0.5)) * (0.1 + Math.min(0.25, sp * 0.02)); for (const p of ps) { p.rotation.y = p.userData.s * (0.75 + flap); p.rotation.z = p.userData.s * -0.1; } };
			break;
		}
		default: return null;
	}
	parent.add(g);
	return { g, parent, hideHair, tick };
}

// ── Auras: anillos, orbes, cristales, llamas y rayos alrededor del personaje ─────────────────────────
// [U-09] Base común de todas las auras: brillo en el suelo que late, columna de luz y destellos que suben.
const AURA_TEX = {};
function auraTex(kind) {
	if (AURA_TEX[kind]) return AURA_TEX[kind];
	const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d');
	if (kind === 'floor') { const r = g.createRadialGradient(64, 64, 6, 64, 64, 64); r.addColorStop(0, 'rgba(255,255,255,1)'); r.addColorStop(0.45, 'rgba(255,255,255,.45)'); r.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = r; g.fillRect(0, 0, 128, 128); }
	else { const l = g.createLinearGradient(0, 128, 0, 0); l.addColorStop(0, 'rgba(255,255,255,.9)'); l.addColorStop(0.5, 'rgba(255,255,255,.25)'); l.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = l; g.fillRect(0, 0, 128, 128); for (let i = 0; i < 9; i++) { g.fillStyle = 'rgba(255,255,255,.5)'; g.fillRect(Math.random() * 128, 0, 2, 128); } }
	return (AURA_TEX[kind] = new THREE.CanvasTexture(c));
}
function buildAura(m, kind, color) {
	const g = new THREE.Group(); m.root.add(g);
	const col = color || '#3fe0ff';
	const o = { g, tick: null, spawn: null };
	const floor = new THREE.Mesh(new THREE.PlaneGeometry(7.5, 7.5), new THREE.MeshBasicMaterial({ map: auraTex('floor'), color: col, transparent: true, opacity: 0.7, depthWrite: false, blending: THREE.AdditiveBlending })); floor.rotation.x = -Math.PI / 2; floor.position.y = 0.08; g.add(floor);
	const pillar = new THREE.Mesh(new THREE.CylinderGeometry(2.3, 2.6, 8, 20, 1, true), new THREE.MeshBasicMaterial({ map: auraTex('pillar'), color: col, transparent: true, opacity: 0.32, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending })); pillar.position.y = 4; g.add(pillar);
	const motes = Array.from({ length: 6 }, (_, i) => { const s = new THREE.Mesh(new THREE.OctahedronGeometry(0.16, 0), new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, depthWrite: false, blending: THREE.AdditiveBlending })); g.add(s); return { s, ph: i / 6 }; });
	const baseTick = (t, dt) => {
		floor.material.opacity = 0.5 + 0.25 * Math.sin(t * 3); floor.rotation.z += dt * 0.4;
		pillar.material.map.offset.x = (t * 0.05) % 1; pillar.material.opacity = 0.22 + 0.1 * Math.sin(t * 2.2);
		for (const k of motes) { const ph = (t * 0.45 + k.ph) % 1, a = k.ph * TWO_PI + t * 0.8; k.s.position.set(Math.cos(a) * 2.1, ph * 8, Math.sin(a) * 2.1); k.s.material.opacity = Math.sin(ph * Math.PI); k.s.material.color.set(col); }
	};
	o.baseTick = baseTick;
	if (kind === 'aro') {
		const rings = [[2.6, 0.09, 2.2, 1.6, 0.0], [3.0, 0.07, 2.2, -1.1, 0.5]].map(([R, tube, y, sp, tilt]) => { const r = new THREE.Mesh(new THREE.TorusGeometry(R, tube, 8, 40), glowMat(col, 0.75)); r.position.y = y; r.rotation.x = Math.PI / 2 + tilt; g.add(r); const gl = new THREE.Mesh(new THREE.TorusGeometry(R, tube * 3.0, 8, 40), glowMat(col, 0.16)); gl.rotation.copy(r.rotation); gl.position.copy(r.position); g.add(gl); return { r, gl, sp, tilt }; });
		o.tick = (t, dt) => { for (const k of rings) { k.r.rotation.z += dt * k.sp; k.gl.rotation.z = k.r.rotation.z; const y = 2.2 + Math.sin(t * 2 + k.sp) * 0.3; k.r.position.y = k.gl.position.y = y; } };
	} else if (kind === 'orbes') {
		const orbs = Array.from({ length: 3 }, (_, i) => { const s = new THREE.Mesh(new THREE.SphereGeometry(0.42, 14, 10), new THREE.MeshBasicMaterial({ color: col })); const gl = new THREE.Mesh(new THREE.SphereGeometry(0.62, 12, 8), glowMat(col, 0.18)); g.add(s, gl); return { s, gl, ph: i * 2.094 }; });
		o.tick = (t) => { for (const k of orbs) { const a = t * 1.6 + k.ph; k.s.position.set(Math.cos(a) * 2.7, 3 + Math.sin(t * 2 + k.ph) * 0.9, Math.sin(a) * 2.7); k.gl.position.copy(k.s.position); k.gl.scale.setScalar(1 + Math.sin(t * 6 + k.ph) * 0.12); } };
	} else if (kind === 'cristales') {
		const cr = Array.from({ length: 5 }, (_, i) => { const s = new THREE.Mesh(new THREE.OctahedronGeometry(0.5, 0), new THREE.MeshPhongMaterial({ color: col, emissive: col, emissiveIntensity: 0.7, shininess: 120, transparent: true, opacity: 0.92, flatShading: true })); s.scale.y = 1.7; g.add(s); return { s, ph: i * 1.2566 }; });
		o.tick = (t, dt) => { for (const k of cr) { const a = t * 0.9 + k.ph; k.s.position.set(Math.cos(a) * 2.5, 2.4 + Math.sin(t * 1.7 + k.ph) * 0.7, Math.sin(a) * 2.5); k.s.rotation.y += dt * 2; } };
	} else if (kind === 'rayos') {
		const lines = Array.from({ length: 3 }, () => { const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(8 * 3), 3)); const l = new THREE.Line(geo, new THREE.LineBasicMaterial({ color: '#f0e0ff', transparent: true, opacity: 0.95, blending: THREE.AdditiveBlending, depthWrite: false })); l.frustumCulled = false; g.add(l); return l; });
		const glow = new THREE.Mesh(new THREE.SphereGeometry(3.2, 14, 10), glowMat(col, 0.1)); glow.position.y = 3; g.add(glow);
		let acc = 0;
		o.tick = (t, dt) => { acc += dt; glow.material.opacity = 0.08 + 0.06 * Math.sin(t * 14); if (acc < 0.07) return; acc = 0; for (const l of lines) { const p = l.geometry.attributes.position, a0 = Math.random() * TWO_PI, y0 = 0.5 + Math.random() * 5, a1 = a0 + (Math.random() - 0.5) * 2.4, y1 = 0.5 + Math.random() * 5; for (let i = 0; i < 8; i++) { const k = i / 7, a = lerp(a0, a1, k), r = 2.7 + (i % 2 ? 0.45 : -0.2) * (i > 0 && i < 7 ? 1 : 0), y = lerp(y0, y1, k) + (i > 0 && i < 7 ? (Math.random() - 0.5) * 1.0 : 0); p.setXYZ(i, Math.cos(a) * r, y, Math.sin(a) * r); } p.needsUpdate = true; l.visible = Math.random() < 0.8; } };
	} else if (kind === 'llamas') o.spawn = { color: col, rate: 46 };
	const own = o.tick;
	o.tick = (t, dt) => { baseTick(t, dt); if (own) own(t, dt); };
	return o;
}
// ── Equipación completa de una figura ─────────────────────────────────────────────────────────────────
function makeFigura(spec) {
	const T = C.Teams[spec.team];
	const root = new THREE.Group();
	const flip = new THREE.Group(); flip.position.y = 3; root.add(flip);
	const body = new THREE.Group(); body.position.y = -3; flip.add(body);
	const mats = { skin: lamb('#f2c9a0'), jersey: lamb(T.color), jerseyF: lamb('#ffffff'), jerseyB: lamb('#ffffff'), shorts: lamb('#17171f'), sock: lamb('#f4f4f8'), boot: phong('#d9302c', { shininess: 40 }), sole: lamb('#ffffff'), glove: lamb(T.color), hair: null };
	const add = (parent, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = true; parent.add(m); return m; };
	const joint = (parent, x, y, z) => { const g = new THREE.Group(); g.position.set(x, y, z); parent.add(g); return g; };
	const hips = joint(body, 0, 1.9, 0);
	add(hips, rb(2.12, 0.92, 1.52, 0.3, 3), mats.shorts, 0, 0.2, 0);
	const waist = joint(hips, 0, 0.6, 0);
	const torso = add(waist, rb(2.2, 1.3, 1.5, 0.3, 4), [mats.jersey, mats.jersey, mats.jersey, mats.shorts, mats.jerseyB, mats.jerseyF], 0, 0.62, 0);
	const neck = joint(waist, 0, 1.25, 0);
	add(neck, new THREE.CylinderGeometry(0.34, 0.4, 0.4, 10), mats.skin, 0, 0.1, 0);
	const headG = joint(neck, 0, 1.15, 0);
	const head = add(headG, rb(1.96, 1.96, 1.86, 0.62, 5), mats.skin, 0, 0, 0);
	for (const s of [-1, 1]) add(headG, new THREE.SphereGeometry(0.2, 8, 6), mats.skin, s * 0.98, -0.1, 0.05);
	const faceMat = new THREE.MeshBasicMaterial({ map: faceTexture('alegre', false, '#3a7bff'), transparent: true, depthWrite: false });
	const face = new THREE.Mesh(new THREE.PlaneGeometry(1.76, 1.54), faceMat); face.position.set(0, -0.08, -0.945); face.rotation.y = Math.PI; headG.add(face);
	const j = { hips, waist, neck };
	for (const [side, sx] of [['L', -1], ['R', 1]]) {
		const sh = joint(waist, sx * 1.35, 0.95, 0);
		add(sh, rb(0.54, 0.98, 0.54, 0.2, 3), mats.jersey, 0, -0.44, 0);
		const el = joint(sh, 0, -0.9, 0);
		add(el, rb(0.46, 0.9, 0.46, 0.18, 3), mats.skin, 0, -0.4, 0);
		add(el, new THREE.SphereGeometry(0.5, 12, 10), mats.glove, 0, -1.12, 0); // manopla (zona reservada al equipo)
		const deco = T.pattern === 'Rayas' ? new THREE.Mesh(new THREE.CylinderGeometry(0.51, 0.51, 0.1, 12), lamb('#ffffff')) : new THREE.Mesh(new THREE.SphereGeometry(0.13, 6, 5), lamb('#ffffff'));
		if (T.pattern === 'Rayas') deco.position.set(0, -1.12, 0); else deco.position.set(0, -1.1, -0.42);
		el.add(deco);
		const hip = joint(hips, sx * 0.5, 0, 0);
		add(hip, rb(0.8, 0.92, 0.8, 0.26, 3), mats.shorts, 0, -0.38, 0);
		const kn = joint(hip, 0, -0.85, 0);
		add(kn, rb(0.6, 0.78, 0.6, 0.2, 3), mats.sock, 0, -0.34, 0);
		const an = joint(kn, 0, -0.65, 0);
		add(an, rb(0.74, 0.42, 1.12, 0.17, 3), mats.boot, 0, -0.19, -0.18);
		add(an, new THREE.BoxGeometry(0.78, 0.1, 1.16), mats.sole, 0, -0.36, -0.18);
		j['sh' + side] = sh; j['el' + side] = el; j['hip' + side] = hip; j['kn' + side] = kn; j['an' + side] = an;
	}
	// Aro del equipo bajo los pies (ayuda de lectura).
	const ring = new THREE.Mesh(new THREE.RingGeometry(1.5, 2.0, 24), new THREE.MeshBasicMaterial({ color: T.light, transparent: true, opacity: 0.85, side: THREE.DoubleSide, depthWrite: false }));
	ring.rotation.x = -Math.PI / 2; ring.position.y = 0.06; root.add(ring);
	if (!LOW_END || !spec.isBot) inkOutline(body); // en modo ligero, contorno solo para ti
	return {
		root, flip, body, j, headG, ring, faceMat, faceKind: 'alegre', blinkAt: 2 + Math.random() * 3, blinkUntil: 0, mats, team: spec.team, isBot: !!spec.isBot, parts: { head, torso },
		cur: {}, loco: null, locoPrev: null, act: null, add: null, gest: null, look: 0, pulseAt: -1, lie: 0, lieDir: 1, spin: 0, wasDown: false, prevState: 'Erguido', prevY: 0, prevVy: 0, ev: {},
		cos: [], hair: null, aura: null, eyeColor: '#3a7bff', baseFace: 'alegre',
	};
}
// look = { fig, equip, number, club }
function dressFigura(m, look) {
	const fig = look.fig, E = look.equip, T = C.Teams[m.team], M = m.mats;
	M.skin.color.set(fig.skin);
	m.eyeColor = fig.eyes;
	const jl = LOOK[E.cuerpo] || LOOK.cuerpo_lona_de_entreno;
	const num = look.number === undefined ? 10 : look.number;
	M.jerseyF.map = jerseyTex(m.team, jl, num, 'front', E.emblema); M.jerseyB.map = jerseyTex(m.team, jl, num, 'back', E.emblema, look.club);
	M.jerseyF.needsUpdate = M.jerseyB.needsUpdate = true;
	const pl = LOOK[E.pantalon] || {}; M.shorts.color.set(pl.color || T.dark);
	M.shorts.emissive.set(pl.glow || '#000000'); M.shorts.emissiveIntensity = pl.glow ? 0.35 : 0;
	const bl = LOOK[E.botas] || LOOK.bot_rojas; M.boot.color.set(bl.color); M.sole.color.set(bl.sole || '#ffffff'); M.boot.emissive.set(bl.glow || '#000000'); M.boot.emissiveIntensity = bl.glow ? 0.5 : 0;
	M.sock.color.set('#f4f4f8');
	m.baseFace = (LOOK[E.rostro] || {}).face || 'alegre'; m.faceKind = '';
	// Pelo (las figuras de U-08) o molde del prompt 24 (U-11).
	if (m.hair) m.headG.remove(m.hair);
	m.hair = buildHair(fig); m.headG.add(m.hair);
	const playerAcc = ['cabeza', 'gafas', 'cuello', 'munecas', 'espalda', 'cintura'].filter((sl) => E[sl]).length;
	if (fig.mold) dressMolde(m, fig.mold, Object.assign({}, look, { ownAcc: playerAcc }));
	// Accesorios
	for (const a of m.cos) { if (a.g.userData.multi) a.g.userData.multi.forEach((o) => o.parent && o.parent.remove(o)); if (a.g.parent) a.g.parent.remove(a.g); }
	m.cos = []; let hide = false;
	const earRule = fig.mold && m.ears ? m.ears.userData.rule : null; // [U-11] orejas bajo sombrero (§6.3)
	for (const slot of ['cabeza', 'gafas', 'cuello', 'munecas', 'espalda', 'cintura']) { const id = E[slot]; if (slot === 'cabeza' && id && earRule === 'Incompatible') { m.hatBlocked = id; continue; } const a = id && buildAcc(m, id); if (a) { m.cos.push(a); hide = hide || a.hideHair; } }
	m.hair.userData.top.visible = !hide && !fig.mold;
	if (fig.mold && m.headFit) for (const a of m.cos) if (a.parent === m.headG) a.g.scale.set(m.headFit[0], m.headFit[1], m.headFit[2]); // [B4D] sombreros y gafas siguen a la cabeza ancha del molde (Molds.List.*.headScale)
	if (fig.mold && m.ears) m.ears.scale.y = E.cabeza && earRule === 'Aplasta' ? 0.45 : 1;
	if (fig.mold) m.hair.visible = false;
	// Aura (la elegida o la de firma del personaje) y alas
	if (m.aura) { m.root.remove(m.aura.g); m.aura = null; }
	const auraId = E.aura, al = auraId && LOOK[auraId];
	if (al) m.aura = buildAura(m, al.aura, al.color);
	else if (fig.sig === 'llamas') m.aura = buildAura(m, 'llamas', '#ff6a1e');
	else if (fig.sig === 'rayos') m.aura = buildAura(m, 'rayos', '#b07cff');
	m.trail = E.efecto || null; m.cele = E.celebracion || null; m.appearance = look;
}
// Aplica una pose (ángulos por articulación) a un modelo.
function poseRig(m, pose) {
	for (const name of JOINTS) {
		const c = (pose && pose[name]) || [0, 0, 0], g = m.j[name];
		if (name === 'shL' || name === 'shR' || name === 'hipL' || name === 'hipR') g.rotation.set(c[0], c[1], -c[2]);
		else if (name === 'elL' || name === 'elR' || name === 'knL' || name === 'knR') g.rotation.set(-c[0], 0, 0);
		else if (name === 'anL' || name === 'anR') g.rotation.set(c[0], 0, 0);
		else g.rotation.set(-c[0], c[1], c[2]);
	}
	m.flip.position.y = 3 + ((pose && pose.y) || 0);
	m.flip.position.z = -((pose && pose.z) || 0);
}
// ── Aspecto de cada jugador: el del perfil para el humano y personajes variados para los bots ─────────
const BOT_PANTS = ['pant_equipo', 'pant_negro', 'pant_blanco', 'pant_marino'], BOT_BOOTS = ['bot_rojas', 'bot_azules', 'bot_blancas', 'bot_negras'];
const BOT_SHIRTS = ['cuerpo_lona_de_entreno', 'cuerpo_calcetin_rayado', 'cuerpo_diagonal', 'cuerpo_cuadros', 'cuerpo_plata_lunar', 'cuerpo_lona_de_entreno'];
const BOT_FACES = ['cara_sonrisa_cosida', 'cara_botones_curiosos', 'cara_ceno_de_capitan', 'cara_guino', 'cara_picaro', 'cara_fiero', 'cara_lengua_fuera', 'cara_corazones'];
const BOT_HEAD = ['acc_auriculares_oscuros', 'acc_auriculares_blancos', 'acc_auriculares_azules', 'acc_gorra_roja', 'acc_corona_mini', 'acc_diadema_de_sudor'];
const BOT_NUMBERS = [7, 9, 10, 11, 8, 6, 4, 5, 14, 17, 20, 3];
function botLook(p, used, humanFig, team) {
	const r = lcg(hashStr2('bot' + p.id + p.team + p.role));
	const pool = ROSTER.map((f) => f[0]).filter((id) => id !== humanFig && !used.has(id));
	const figId = pool[Math.floor(r() * pool.length)] || 'rayo';
	used.add(figId);
	const pick = (a) => a[Math.floor(r() * a.length)];
	const eq = Object.assign({}, DEFAULT_EQUIP, { personaje: 'fig_' + figId, pantalon: pick(BOT_PANTS), botas: pick(BOT_BOOTS), cuerpo: pick(BOT_SHIRTS), rostro: pick(BOT_FACES), emblema: pick(['emb_estrella_oro', 'emb_estrella_azul', 'emb_corona_violeta', 'emb_rayo']), gafas: r() < 0.22 ? pick(['acc_gafas_de_sol', 'acc_gafas_azules', 'acc_gafas_naranja']) : null, cabeza: r() < 0.3 ? pick(BOT_HEAD) : null, espalda: r() < 0.05 ? 'acc_alas_blancas' : null });
	return { fig: FIGS[figId], equip: eq, number: p.role === 'Ancla' ? 1 : pick(BOT_NUMBERS), club: 'BOT' };
}
function humanLook() {
	const D = Profile.data;
	return { fig: figOf(D.equip.personaje), equip: Object.assign({}, DEFAULT_EQUIP, D.equip), number: D.dorsal, club: D.club.name };
}
View.prototype.makeBlandito = function (p) { return makeFigura({ team: p.team, isBot: p.isBot }); };

// ── Balones cosméticos ───────────────────────────────────────────────────────────────────────────────
const BALL_TEX = {};
function ballSkin(kind) {
	if (kind === 'trapo' || !kind) return trapoBallTexture();
	if (BALL_TEX[kind]) return BALL_TEX[kind];
	const rnd = lcg(hashStr2(kind));
	return (BALL_TEX[kind] = canvasTex(512, 256, (g, w, h) => {
		const hex = (cx, cy, r, f, s) => { g.beginPath(); for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; g.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); } g.closePath(); if (f) { g.fillStyle = f; g.fill(); } if (s) { g.strokeStyle = s; g.lineWidth = 4; g.stroke(); } };
		if (kind === 'oro') { const l = g.createLinearGradient(0, 0, w, h); l.addColorStop(0, '#fff0a0'); l.addColorStop(0.5, '#e8a810'); l.addColorStop(1, '#fff0a0'); g.fillStyle = l; g.fillRect(0, 0, w, h); for (let y = 0; y < 3; y++) for (let x = 0; x < 6; x++) hex(x * 90 + (y % 2 ? 45 : 0) + 20, 40 + y * 80, 36, 'rgba(120,70,0,.35)', '#8a5a00'); }
		else if (kind === 'galaxia') { const l = g.createLinearGradient(0, 0, w, h); l.addColorStop(0, '#1a0a4a'); l.addColorStop(0.5, '#6a2ad0'); l.addColorStop(1, '#1a6ae8'); g.fillStyle = l; g.fillRect(0, 0, w, h); for (let i = 0; i < 110; i++) { g.fillStyle = '#fff'; g.globalAlpha = 0.4 + rnd() * 0.6; g.beginPath(); g.arc(rnd() * w, rnd() * h, 0.8 + rnd() * 2.2, 0, TWO_PI); g.fill(); } g.globalAlpha = 1; for (let y = 0; y < 3; y++) for (let x = 0; x < 6; x++) hex(x * 90 + (y % 2 ? 45 : 0) + 20, 40 + y * 80, 34, null, 'rgba(255,255,255,.35)'); }
		else if (kind === 'neon') { g.fillStyle = '#10141c'; g.fillRect(0, 0, w, h); for (let y = 0; y < 3; y++) for (let x = 0; x < 6; x++) hex(x * 90 + (y % 2 ? 45 : 0) + 20, 40 + y * 80, 36, 'rgba(60,255,140,.18)', '#4dff9a'); g.fillStyle = '#4dff9a'; for (let i = 0; i < 8; i++) g.fillRect(i * 64, h / 2 - 3, 28, 6); }
		else if (kind === 'corona') { g.fillStyle = '#14141c'; g.fillRect(0, 0, w, h); for (let y = 0; y < 3; y++) for (let x = 0; x < 6; x++) hex(x * 90 + (y % 2 ? 45 : 0) + 20, 40 + y * 80, 36, '#1e1e2a', '#d9a21c'); for (let i = 0; i < 4; i++) drawCrown(g, w * (i / 4 + 0.12), h * 0.62, 70); }
	}));
}
