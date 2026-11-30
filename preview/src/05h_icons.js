// ═══════════════════════════════════════════════════════════════════════════
// Iconos dibujados en canvas [U-08]: coronas, monedas, gemas, escudos, copas, cofres, emotes y el logo. Se usan en la
// interfaz (como imágenes), en las camisetas y en los efectos. Sin archivos externos.
// ═══════════════════════════════════════════════════════════════════════════
const ICON_CACHE = {};
function iconURL(key, w, h, draw) {
	const k = key + '|' + w + 'x' + h;
	if (ICON_CACHE[k]) return ICON_CACHE[k];
	const c = document.createElement('canvas'); c.width = w; c.height = h;
	const g = c.getContext('2d'); g.lineJoin = 'round'; g.lineCap = 'round';
	draw(g, w, h);
	return (ICON_CACHE[k] = c.toDataURL('image/png'));
}
const lin = (g, x0, y0, x1, y1, stops) => { const l = g.createLinearGradient(x0, y0, x1, y1); stops.forEach((s, i) => l.addColorStop(i / (stops.length - 1), s)); return l; };
function polyPath(g, pts) { g.beginPath(); pts.forEach((p, i) => (i ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1]))); g.closePath(); }

// Corona dorada con joyas (cx, cy = centro de la base; s = ancho).
function drawCrown(g, cx, cy, s, c1 = '#ffe27a', c2 = '#c8860a', gem = '#e8322c') {
	const x0 = cx - s / 2, h = s * 0.62, y1 = cy - h;
	g.save();
	g.fillStyle = lin(g, x0, y1, x0 + s, cy, [c1, c2]); g.strokeStyle = 'rgba(80,40,0,.85)'; g.lineWidth = Math.max(1.5, s * 0.03);
	polyPath(g, [[x0, cy], [x0 - s * 0.04, y1 + h * 0.18], [x0 + s * 0.22, y1 + h * 0.55], [cx - s * 0.2, y1 + h * 0.05], [cx, y1 + h * 0.5], [cx + s * 0.2, y1 + h * 0.05], [x0 + s * 0.78, y1 + h * 0.55], [x0 + s * 1.04, y1 + h * 0.18], [x0 + s, cy]]);
	g.fill(); g.stroke();
	g.fillStyle = lin(g, x0, cy - h * 0.2, x0, cy, ['#fff3b0', c2]); g.fillRect(x0, cy - h * 0.22, s, h * 0.22); g.strokeRect(x0, cy - h * 0.22, s, h * 0.22);
	for (const [px, py, r, col] of [[x0 - s * 0.04, y1 + h * 0.18, 0.045, '#fff'], [cx - s * 0.2, y1 + h * 0.05, 0.05, '#fff'], [cx, y1 + h * 0.5, 0.055, '#fff'], [cx + s * 0.2, y1 + h * 0.05, 0.05, '#fff'], [x0 + s * 1.04, y1 + h * 0.18, 0.045, '#fff']]) { g.fillStyle = col; g.beginPath(); g.arc(px, py, s * r, 0, TWO_PI); g.fill(); g.stroke(); }
	g.fillStyle = gem; g.beginPath(); g.arc(cx, cy - h * 0.11, s * 0.065, 0, TWO_PI); g.fill(); g.stroke();
	g.fillStyle = '#3fb8ff'; for (const d of [-0.28, 0.28]) { g.beginPath(); g.arc(cx + s * d, cy - h * 0.11, s * 0.04, 0, TWO_PI); g.fill(); }
	g.restore();
}
// Moneda de Retales (hilo y botón) y gema.
function drawCoin(g, cx, cy, r) {
	g.save(); g.fillStyle = lin(g, cx - r, cy - r, cx + r, cy + r, ['#fff0a0', '#e0a010', '#a86a00']); g.strokeStyle = '#6a3d00'; g.lineWidth = r * 0.12;
	g.beginPath(); g.arc(cx, cy, r, 0, TWO_PI); g.fill(); g.stroke();
	g.strokeStyle = 'rgba(120,70,0,.7)'; g.lineWidth = r * 0.1; g.beginPath(); g.arc(cx, cy, r * 0.68, 0, TWO_PI); g.stroke();
	g.fillStyle = '#fff3b8'; g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, rr = i % 2 ? r * 0.16 : r * 0.38; g.lineTo(cx + Math.cos(a) * rr, cy + Math.sin(a) * rr); } g.closePath(); g.fill();
	g.restore();
}
function drawGem(g, cx, cy, r, c1 = '#e9b8ff', c2 = '#8a2be2') {
	g.save(); g.strokeStyle = 'rgba(40,0,80,.9)'; g.lineWidth = r * 0.1;
	const top = cy - r, mid = cy - r * 0.35, bot = cy + r;
	const P = { a: [cx - r * 0.55, top], b: [cx + r * 0.55, top], c: [cx + r, mid], d: [cx, bot], e: [cx - r, mid] };
	g.fillStyle = lin(g, cx - r, top, cx + r, bot, [c1, c2]); polyPath(g, [P.a, P.b, P.c, P.d, P.e]); g.fill(); g.stroke();
	g.fillStyle = 'rgba(255,255,255,.55)'; polyPath(g, [P.a, P.b, [cx + r * 0.3, mid], [cx - r * 0.3, mid]]); g.fill();
	g.fillStyle = 'rgba(0,0,40,.25)'; polyPath(g, [[cx, bot], [cx + r, mid], [cx + r * 0.3, mid]]); g.fill();
	g.strokeStyle = 'rgba(255,255,255,.6)'; g.beginPath(); g.moveTo(P.e[0], P.e[1]); g.lineTo(P.c[0], P.c[1]); g.moveTo(cx - r * 0.3, mid); g.lineTo(cx, bot); g.moveTo(cx + r * 0.3, mid); g.lineTo(cx, bot); g.stroke();
	g.restore();
}
// Escudo (emblema) con estrella, corona, balón o rayo.
function drawShield(g, cx, cy, w, look) {
	const h = w * 1.18, x0 = cx - w / 2, y0 = cy - h / 2, c1 = look.c1, c2 = look.c2;
	g.save();
	const path = () => { g.beginPath(); g.moveTo(x0 + w * 0.08, y0 + h * 0.06); g.quadraticCurveTo(cx, y0 - h * 0.04, x0 + w * 0.92, y0 + h * 0.06); g.lineTo(x0 + w * 0.98, y0 + h * 0.52); g.quadraticCurveTo(x0 + w * 0.9, y0 + h * 0.84, cx, y0 + h); g.quadraticCurveTo(x0 + w * 0.1, y0 + h * 0.84, x0 + w * 0.02, y0 + h * 0.52); g.closePath(); };
	path(); g.fillStyle = lin(g, x0, y0, x0 + w, y0 + h, ['#fff7d0', c1, c2]); g.fill();
	g.lineWidth = w * 0.06; g.strokeStyle = 'rgba(40,20,0,.9)'; g.stroke();
	g.save(); g.translate(cx, cy); g.scale(0.78, 0.78); g.translate(-cx, -cy); path(); g.fillStyle = lin(g, x0, y0, x0, y0 + h, [c2, '#1a1030']); g.fill(); g.lineWidth = w * 0.025; g.strokeStyle = c1; g.stroke(); g.restore();
	const mx = cx, my = cy - h * 0.02;
	if (look.shield === 'estrella') { g.fillStyle = lin(g, mx, my - w * 0.3, mx, my + w * 0.3, ['#fffbe0', c1]); g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, rr = i % 2 ? w * 0.13 : w * 0.3; g.lineTo(mx + Math.cos(a) * rr, my + Math.sin(a) * rr); } g.closePath(); g.fill(); g.lineWidth = w * 0.02; g.strokeStyle = 'rgba(40,20,0,.8)'; g.stroke(); }
	else if (look.shield === 'corona') drawCrown(g, mx, my + w * 0.2, w * 0.58, '#fffbe0', c1, '#ff4fa3');
	else if (look.shield === 'balon') { g.fillStyle = '#fff'; g.beginPath(); g.arc(mx, my, w * 0.27, 0, TWO_PI); g.fill(); g.strokeStyle = '#1a1030'; g.lineWidth = w * 0.03; g.stroke(); g.fillStyle = '#1a1030'; polyPath(g, Array.from({ length: 5 }, (_, i) => [mx + Math.cos(-Math.PI / 2 + i * 1.2566) * w * 0.1, my + Math.sin(-Math.PI / 2 + i * 1.2566) * w * 0.1])); g.fill(); }
	else if (look.shield === 'rayo') { g.fillStyle = lin(g, mx, my - w * 0.3, mx, my + w * 0.3, ['#fffbe0', c1]); polyPath(g, [[mx + w * 0.08, my - w * 0.32], [mx - w * 0.2, my + w * 0.04], [mx - w * 0.02, my + w * 0.04], [mx - w * 0.1, my + w * 0.32], [mx + w * 0.2, my - w * 0.07], [mx + w * 0.02, my - w * 0.07]]); g.fill(); g.lineWidth = w * 0.02; g.strokeStyle = 'rgba(40,20,0,.8)'; g.stroke(); }
	g.fillStyle = 'rgba(255,255,255,.28)'; g.beginPath(); g.ellipse(cx - w * 0.2, y0 + h * 0.2, w * 0.2, h * 0.09, -0.5, 0, TWO_PI); g.fill();
	g.restore();
}
// Copa (oro / plata / morada).
function drawCup(g, cx, cy, h, look) {
	const w = h * 0.86, c1 = look.c1, c2 = look.c2, y0 = cy - h / 2;
	g.save(); g.lineWidth = h * 0.035; g.strokeStyle = 'rgba(30,15,0,.85)';
	g.fillStyle = lin(g, cx - w / 2, y0, cx + w / 2, y0, [c2, c1, c2]);
	for (const sx of [-1, 1]) { g.beginPath(); g.moveTo(cx + sx * w * 0.36, y0 + h * 0.1); g.bezierCurveTo(cx + sx * w * 0.75, y0 + h * 0.05, cx + sx * w * 0.72, y0 + h * 0.5, cx + sx * w * 0.3, y0 + h * 0.46); g.lineWidth = h * 0.06; g.strokeStyle = c2; g.stroke(); g.lineWidth = h * 0.02; g.strokeStyle = 'rgba(30,15,0,.8)'; g.stroke(); }
	g.lineWidth = h * 0.035; g.strokeStyle = 'rgba(30,15,0,.85)';
	g.beginPath(); g.moveTo(cx - w * 0.4, y0 + h * 0.05); g.lineTo(cx + w * 0.4, y0 + h * 0.05); g.quadraticCurveTo(cx + w * 0.4, y0 + h * 0.55, cx + w * 0.1, y0 + h * 0.6); g.lineTo(cx - w * 0.1, y0 + h * 0.6); g.quadraticCurveTo(cx - w * 0.4, y0 + h * 0.55, cx - w * 0.4, y0 + h * 0.05); g.closePath(); g.fill(); g.stroke();
	g.fillStyle = lin(g, cx - w * 0.1, 0, cx + w * 0.1, 0, [c2, c1, c2]); g.fillRect(cx - w * 0.09, y0 + h * 0.6, w * 0.18, h * 0.16); g.strokeRect(cx - w * 0.09, y0 + h * 0.6, w * 0.18, h * 0.16);
	g.fillStyle = lin(g, cx - w * 0.3, 0, cx + w * 0.3, 0, [c2, c1, c2]); g.fillRect(cx - w * 0.3, y0 + h * 0.76, w * 0.6, h * 0.1); g.strokeRect(cx - w * 0.3, y0 + h * 0.76, w * 0.6, h * 0.1);
	g.fillStyle = '#2a1a40'; g.fillRect(cx - w * 0.34, y0 + h * 0.86, w * 0.68, h * 0.12); g.strokeRect(cx - w * 0.34, y0 + h * 0.86, w * 0.68, h * 0.12);
	g.fillStyle = 'rgba(255,255,255,.45)'; g.beginPath(); g.ellipse(cx - w * 0.2, y0 + h * 0.26, w * 0.06, h * 0.17, 0.1, 0, TWO_PI); g.fill();
	g.fillStyle = '#fffbe0'; g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, rr = i % 2 ? w * 0.07 : w * 0.17; g.lineTo(cx + Math.cos(a) * rr, y0 + h * 0.3 + Math.sin(a) * rr); } g.closePath(); g.fill();
	g.restore();
}
// Cofre de recompensa (madera, plata, oro, violeta).
function drawChest(g, cx, cy, w, color, open) {
	const h = w * 0.78, x0 = cx - w / 2, y0 = cy - h / 2;
	g.save(); g.lineWidth = w * 0.03; g.strokeStyle = 'rgba(20,10,0,.9)';
	if (open) { const l = g.createRadialGradient(cx, cy - h * 0.1, 0, cx, cy - h * 0.1, w * 0.7); l.addColorStop(0, 'rgba(255,240,160,.95)'); l.addColorStop(1, 'rgba(255,240,160,0)'); g.fillStyle = l; g.fillRect(x0 - w * 0.2, y0 - h * 0.5, w * 1.4, h * 1.2); }
	const body = lin(g, x0, y0, x0, y0 + h, [color, shade(color, -0.35)]);
	g.fillStyle = body; g.beginPath(); g.roundRect ? g.roundRect(x0, y0 + h * 0.42, w, h * 0.58, w * 0.06) : g.rect(x0, y0 + h * 0.42, w, h * 0.58); g.fill(); g.stroke();
	g.fillStyle = lin(g, x0, y0, x0, y0 + h * 0.5, [shade(color, 0.25), color]);
	if (open) { g.beginPath(); g.moveTo(x0, y0 + h * 0.42); g.lineTo(x0 + w * 0.06, y0 - h * 0.12); g.quadraticCurveTo(cx, y0 - h * 0.3, x0 + w * 0.94, y0 - h * 0.12); g.lineTo(x0 + w, y0 + h * 0.42); g.closePath(); }
	else { g.beginPath(); g.moveTo(x0, y0 + h * 0.46); g.quadraticCurveTo(x0 + w * 0.02, y0 + h * 0.02, cx, y0 + h * 0.02); g.quadraticCurveTo(x0 + w * 0.98, y0 + h * 0.02, x0 + w, y0 + h * 0.46); g.closePath(); }
	g.fill(); g.stroke();
	// [U-09] Más detalle: tablas, brillo superior, esquineras doradas con remaches y una gema del color del cofre en la cerradura.
	g.save(); g.globalAlpha = 0.22; g.strokeStyle = shade(color, -0.6); g.lineWidth = w * 0.012;
	for (const fy of [0.6, 0.78]) { g.beginPath(); g.moveTo(x0 + w * 0.04, y0 + h * fy); g.lineTo(x0 + w * 0.96, y0 + h * fy); g.stroke(); }
	g.restore();
	g.fillStyle = 'rgba(255,255,255,.28)'; g.beginPath(); g.ellipse(cx - w * 0.18, y0 + h * (open ? -0.05 : 0.14), w * 0.2, h * 0.05, -0.2, 0, TWO_PI); g.fill();
	g.fillStyle = lin(g, 0, y0, 0, y0 + h, ['#ffe58a', '#c8860a']); for (const fx of [0.16, 0.78]) { g.fillRect(x0 + w * fx, y0 + h * 0.06, w * 0.07, h * 0.94); g.strokeRect(x0 + w * fx, y0 + h * 0.42, w * 0.07, h * 0.58); }
	for (const [ax, ay] of [[0, 0.42], [1, 0.42], [0, 1], [1, 1]]) { const bx = x0 + ax * w, by = y0 + ay * h, sx = ax ? -1 : 1, sy = ay === 1 ? -1 : 1; g.fillStyle = '#ffd24a'; g.beginPath(); g.moveTo(bx, by); g.lineTo(bx + sx * w * 0.16, by); g.lineTo(bx, by + sy * h * 0.18); g.closePath(); g.fill(); g.stroke(); }
	g.fillStyle = '#fff3c0'; for (const fx of [0.195, 0.815]) for (const fy of [0.5, 0.7, 0.9]) { g.beginPath(); g.arc(x0 + w * fx, y0 + h * fy, w * 0.014, 0, TWO_PI); g.fill(); }
	g.fillStyle = lin(g, cx, y0, cx, y0 + h, ['#fff3a0', '#c8860a']); g.beginPath(); g.roundRect ? g.roundRect(cx - w * 0.09, y0 + h * 0.32, w * 0.18, h * 0.24, w * 0.03) : g.rect(cx - w * 0.09, y0 + h * 0.32, w * 0.18, h * 0.24); g.fill(); g.stroke();
	const gem = shade(color, 0.15), gy = y0 + h * 0.44;
	g.fillStyle = lin(g, cx, gy - w * 0.06, cx, gy + w * 0.06, [shade(gem, 0.55), shade(gem, -0.25)]); polyPath(g, [[cx, gy - w * 0.065], [cx + w * 0.05, gy], [cx, gy + w * 0.065], [cx - w * 0.05, gy]]); g.fill(); g.lineWidth = w * 0.015; g.stroke();
	g.fillStyle = 'rgba(255,255,255,.85)'; g.beginPath(); g.arc(cx - w * 0.015, gy - w * 0.025, w * 0.012, 0, TWO_PI); g.fill();
	if (open) { g.fillStyle = 'rgba(255,248,200,.95)'; for (let i = 0; i < 7; i++) { const a = -Math.PI / 2 + (i - 3) * 0.32, r = w * (0.42 + (i % 2) * 0.12); const sx = cx + Math.cos(a) * r, sy = y0 + h * 0.2 + Math.sin(a) * r; g.beginPath(); g.moveTo(sx, sy - w * 0.035); g.lineTo(sx + w * 0.012, sy - w * 0.012); g.lineTo(sx + w * 0.035, sy); g.lineTo(sx + w * 0.012, sy + w * 0.012); g.lineTo(sx, sy + w * 0.035); g.lineTo(sx - w * 0.012, sy + w * 0.012); g.lineTo(sx - w * 0.035, sy); g.lineTo(sx - w * 0.012, sy - w * 0.012); g.closePath(); g.fill(); } }
	g.restore();
}
function shade(hex, k) { const c = new THREE.Color(hex); const t = k < 0 ? 0 : 1, a = Math.abs(k); c.r = c.r + (t - c.r) * a; c.g = c.g + (t - c.g) * a; c.b = c.b + (t - c.b) * a; return '#' + c.getHexString(); }
// Emotes de la lámina «Otras recompensas».
function drawEmote(g, w, kind) {
	const c = w / 2; g.save(); g.lineWidth = w * 0.05; g.strokeStyle = 'rgba(20,10,40,.95)';
	if (kind === 'gg') { g.fillStyle = lin(g, 0, 0, 0, w, ['#7ad0ff', '#2a6ae8']); g.beginPath(); g.roundRect ? g.roundRect(w * 0.06, w * 0.1, w * 0.88, w * 0.62, w * 0.18) : g.rect(w * 0.06, w * 0.1, w * 0.88, w * 0.62); g.fill(); g.stroke(); polyPath(g, [[w * 0.3, w * 0.7], [w * 0.28, w * 0.92], [w * 0.5, w * 0.72]]); g.fill(); g.stroke(); g.fillStyle = '#fff'; g.font = `900 ${w * 0.4}px Exo 2, Arial Black, sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineWidth = w * 0.06; g.strokeText('GG', c, w * 0.42); g.fillText('GG', c, w * 0.42); }
	else if (kind === 'pulgar') { g.fillStyle = lin(g, 0, 0, 0, w, ['#8fd8ff', '#2a74e8']); polyPath(g, [[w * 0.12, w * 0.46], [w * 0.32, w * 0.46], [w * 0.32, w * 0.88], [w * 0.12, w * 0.88]]); g.fill(); g.stroke(); g.beginPath(); g.moveTo(w * 0.36, w * 0.5); g.lineTo(w * 0.52, w * 0.14); g.quadraticCurveTo(w * 0.7, w * 0.1, w * 0.66, w * 0.34); g.lineTo(w * 0.62, w * 0.46); g.lineTo(w * 0.86, w * 0.46); g.quadraticCurveTo(w * 0.95, w * 0.52, w * 0.9, w * 0.62); g.quadraticCurveTo(w * 0.93, w * 0.74, w * 0.84, w * 0.78); g.quadraticCurveTo(w * 0.84, w * 0.9, w * 0.74, w * 0.9); g.lineTo(w * 0.4, w * 0.9); g.lineTo(w * 0.36, w * 0.5); g.closePath(); g.fill(); g.stroke(); }
	else if (kind === 'estrella') { g.fillStyle = lin(g, 0, 0, 0, w, ['#fff7a0', '#f0a010']); g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? w * 0.2 : w * 0.46; g.lineTo(c + Math.cos(a) * r, c * 1.06 + Math.sin(a) * r); } g.closePath(); g.fill(); g.stroke(); }
	else if (kind === 'fuego') { g.fillStyle = lin(g, 0, 0, 0, w, ['#ffe14d', '#ff6a1e', '#d9302c']); g.beginPath(); g.moveTo(c, w * 0.04); g.bezierCurveTo(w * 0.7, w * 0.3, w * 0.92, w * 0.5, w * 0.78, w * 0.76); g.bezierCurveTo(w * 0.7, w * 0.94, w * 0.3, w * 0.94, w * 0.22, w * 0.76); g.bezierCurveTo(w * 0.1, w * 0.52, w * 0.34, w * 0.4, w * 0.36, w * 0.22); g.bezierCurveTo(w * 0.46, w * 0.32, w * 0.48, w * 0.2, c, w * 0.04); g.closePath(); g.fill(); g.stroke(); g.fillStyle = '#fff3a0'; g.beginPath(); g.ellipse(c, w * 0.72, w * 0.13, w * 0.17, 0, 0, TWO_PI); g.fill(); }
	else if (kind === 'corona') { drawCrown(g, c, w * 0.8, w * 0.92); }
	g.restore();
}
function drawLogoMark(g, w) {
	const c = w / 2, r = w * 0.3;
	g.save();
	const halo = g.createRadialGradient(c, c * 1.1, r * 0.4, c, c * 1.1, w * 0.5); halo.addColorStop(0, 'rgba(63,224,255,.0)'); halo.addColorStop(0.7, 'rgba(63,224,255,.55)'); halo.addColorStop(1, 'rgba(63,224,255,0)'); g.fillStyle = halo; g.fillRect(0, 0, w, w);
	g.lineWidth = w * 0.035; g.strokeStyle = '#59d0ff'; g.shadowColor = '#3fe0ff'; g.shadowBlur = w * 0.06; g.beginPath(); g.arc(c, c * 1.12, r * 1.28, 0, TWO_PI); g.stroke(); g.shadowBlur = 0;
	g.fillStyle = lin(g, c - r, c, c + r, c * 1.4, ['#fff2a0', '#e0a010']); g.strokeStyle = '#3a2000'; g.lineWidth = w * 0.03; g.beginPath(); g.arc(c, c * 1.12, r, 0, TWO_PI); g.fill(); g.stroke();
	g.fillStyle = '#3a2000'; polyPath(g, Array.from({ length: 5 }, (_, i) => [c + Math.cos(-Math.PI / 2 + i * 1.2566) * r * 0.36, c * 1.12 + Math.sin(-Math.PI / 2 + i * 1.2566) * r * 0.36])); g.fill();
	for (let i = 0; i < 5; i++) { const a = -Math.PI / 2 + i * 1.2566; g.beginPath(); g.moveTo(c + Math.cos(a) * r * 0.36, c * 1.12 + Math.sin(a) * r * 0.36); g.lineTo(c + Math.cos(a) * r * 0.95, c * 1.12 + Math.sin(a) * r * 0.95); g.stroke(); }
	drawCrown(g, c, c * 0.5, w * 0.5);
	g.restore();
}
const URL_SHIELD = (id, w = 96) => { const l = LOOK[id]; return iconURL('sh' + id, w, Math.round(w * 1.2), (g, W, H) => drawShield(g, W / 2, H / 2, W * 0.92, l)); };
const URL_CUP = (kind, h = 110) => iconURL('cup' + kind, Math.round(h * 0.9), h, (g, W, H) => drawCup(g, W / 2, H / 2, H * 0.96, CUPS[kind]));
const URL_CHEST = (tier, w = 120, open = false) => iconURL('ch' + tier + open, w, Math.round(w * 0.9), (g, W, H) => drawChest(g, W / 2, H / 2, W * 0.9, CHEST_ICON[tier], open));
const URL_COIN = (w = 40) => iconURL('coin', w, w, (g, W) => drawCoin(g, W / 2, W / 2, W * 0.44));
const URL_GEM = (w = 40) => iconURL('gem', w, w, (g, W) => drawGem(g, W / 2, W / 2, W * 0.42));
const URL_CROWN = (w = 64) => iconURL('crown', w, Math.round(w * 0.7), (g, W, H) => drawCrown(g, W / 2, H * 0.94, W * 0.92));
const URL_EMOTE = (kind, w = 64) => iconURL('em' + kind, w, w, (g, W) => drawEmote(g, W, kind));
const URL_LOGO = (w = 160) => iconURL('logo', w, w, (g, W) => drawLogoMark(g, W));
