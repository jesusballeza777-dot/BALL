// QA-45 · Paridad de animación de los moldes (prompt 24, carril «animación y rostro»). Node + Playwright (Chromium).
// Para cada uno de los 18 moldes de Config.Molds:
//  · Paridad: aplica A-01…A-40 con poseRig (varias muestras por clip) y comprueba que existen todas las articulaciones,
//    que ninguna matriz sale NaN y que las articulaciones quedan EXACTAMENTE donde las deja el M-00 (sin retoques).
//  · Envolvente (§6.3, versión de partido, apéndice plegado y piezas con muelle en sus topes): anchura ≤ 3,4 de las
//    piezas del molde, apéndice ≤ 1,4 por detrás de la espalda y cola ≤ 1,0. Alas desplegadas ≤ 6 (§6.7).
//  · Salientes (§4, Molds.MatchProtrusion): en la versión de partido, lo que los accesorios de cabeza del look de serie
//    (≤ MatchAccessories) sobresalen de la silueta de la cabeza del M-00, en reposo y con los muelles en sus topes. Orejas,
//    astas, antenas, cuernos y branquias son anatomía (envolvente 7,2 / 3,4) y no cuentan.
//  · Cola baja: la misma envolvente con la cola bajada 0,3 y 0,6 studs (para no tapar el número de la espalda).
//  · Firma (§4): existe, es única por molde, dura lo mismo que todas, sin NaN. Utilería (QA-59): oculta en juego, visible en su firma y en
//    el escaparate, sin colisión. Rostro (§6.6): las 5 reacciones automáticas y el parpadeo (A-39).
// Después, en el partido de fondo (QA-55 y QA-59): juego activo → apéndices plegados y sin utilería; gol → firma,
// apéndice desplegado y utilería; vuelta al juego → todo plegado y oculto.
// Imprime una tabla y sale con código ≠ 0 si algo falla.
// Uso: node preview/tools/moldtest_anim.js [--no-build]   (three.min.js r128: variable TB_THREE o paquete «three»)
const path = require('path');
const fs = require('fs');
const { execFileSync } = require('child_process');
let chromium;
try { ({ chromium } = require('playwright')); } catch (e) { console.error('Falta Playwright: npm i -g playwright (o NODE_PATH=$(npm root -g)).'); process.exit(2); }

const ROOT = path.join(__dirname, '..', '..');
const HTML = path.join(ROOT, 'preview', 'trapoball_preview.html');
if (!process.argv.includes('--no-build')) execFileSync('python3', [path.join(ROOT, 'scripts', 'build_preview.py')], { stdio: 'ignore' });

function findThree() {
	const cands = [process.env.TB_THREE, path.join(__dirname, 'vendor', 'three.min.js')];
	try { cands.push(require.resolve('three/build/three.min.js')); } catch (e) { /* sin paquete */ }
	const tmp = '/tmp';
	try { // copia descargada en el espacio de trabajo de la sesión (scratchpad/vendor/package/build/three.min.js)
		for (const a of fs.readdirSync(tmp)) { const d1 = path.join(tmp, a); if (!a.startsWith('claude')) continue; for (const b of fs.readdirSync(d1)) for (const c of fs.readdirSync(path.join(d1, b))) cands.push(path.join(d1, b, c, 'scratchpad', 'vendor', 'package', 'build', 'three.min.js')); }
	} catch (e) { /* nada */ }
	return cands.find((f) => f && fs.existsSync(f)) || null;
}

// ── Comprobaciones dentro de la página ────────────────────────────────────────────────────────────────
function inPage() {
	const MA = window.__moldAnim, G = window.__tb, C = G.dbg.C, THREE = G.dbg.THREE, FIGS = G.dbg.FIGS;
	const ENV = C.Molds.Envelope, ORDER = C.Molds.Order, EPS = 1e-3, PROTR = C.Molds.MatchProtrusion, NACC = C.Molds.MatchAccessories;
	const HEAD_ACC = new Set(['cascos_balon', 'gafas_aviador', 'gafa_una', 'gorro_pompon', 'corona_terciopelo', 'tricornio', 'panuelo_cabeza', 'parche', 'capucha_ninja', 'gorro_bufon']);
	const TAIL_DROPS = [0.3, 0.6], FACE_MIN = 0.05; // studs que se baja la cola · fracción mínima de píxeles distintos de la cara base
	const AIDS = Array.from({ length: 40 }, (_, i) => 'A-' + String(i + 1).padStart(2, '0'));
	const SAMPLES = 6, REACTIONS = ['espiral', 'sorpresa', 'ceno', 'estrellas', 'dormilon'];
	const V = () => new THREE.Vector3();
	// Muestras de cada A-xx: pose del clip; A-06 (bucle de caída) = tumbado como en la vista; A-39 = cara; A-40 = cabeza.
	function samples(id) {
		if (id === 'A-06') return [{ pose: {}, lie: 1 }, { pose: {}, lie: -1 }];
		if (id === 'A-40') return [-1, 0, 1].map((k) => ({ pose: { neck: [0, k * 1.05 * 0.8, 0] } }));
		if (id === 'A-39') return [{ pose: {}, blink: true }];
		const c = MA.clipInfo(id);
		if (!MA.hasClip(id)) return [{ pose: {}, noClip: true }];
		const d = c.duration || 1;
		return Array.from({ length: SAMPLES }, (_, i) => ({ pose: MA.clipPose(id, (d * i) / (SAMPLES - 1)) || {} }));
	}
	function apply(m, s) { MA.poseRig(m, s.pose); m.flip.rotation.x = s.lie ? (s.lie * Math.PI) / 2 : 0; if (s.lie) m.flip.position.y = 0.95; m.root.updateMatrixWorld(true); }
	const finiteAll = (m) => { let bad = 0; m.root.traverse((o) => { for (const e of o.matrixWorld.elements) if (!Number.isFinite(e)) { bad++; break; } }); return bad; };
	const jointPos = (m) => MA.JOINTS.map((n) => V().setFromMatrixPosition(m.j[n].matrixWorld)).concat([V().setFromMatrixPosition(m.headG.matrixWorld)]);
	const visibleChain = (o) => { for (let x = o; x; x = x.parent) if (!x.visible) return false; return true; };
	const corners = (geo) => { if (!geo.boundingBox) geo.computeBoundingBox(); const b = geo.boundingBox, out = []; for (const x of [b.min.x, b.max.x]) for (const y of [b.min.y, b.max.y]) for (const z of [b.min.z, b.max.z]) out.push(new THREE.Vector3(x, y, z)); return out; };
	function backOf(mesh, joint) { mesh.updateMatrixWorld(true); const inv = new THREE.Matrix4().copy(joint.matrixWorld).invert(); return Math.max(...corners(mesh.geometry).map((p) => p.applyMatrix4(mesh.matrixWorld).applyMatrix4(inv).z)); }
	// Medida de las piezas del molde en el marco de la articulación que las lleva (cabeza, cuello, torso o cadera).
	function measure(m) {
		m.root.updateMatrixWorld(true);
		const carriers = [m.headG, m.j.neck, m.j.waist, m.j.hips], limbs = new Set(['shL', 'shR', 'elL', 'elR', 'hipL', 'hipR', 'knL', 'knR', 'anL', 'anR'].map((n) => m.j[n]));
		const inv = new Map(carriers.map((c) => [c, new THREE.Matrix4().copy(c.matrixWorld).invert()]));
		const tails = new Set((m.sec || []).filter((e) => e.kind === 'cola').map((e) => e.obj));
		const shorts = m.j.hips.children.find((c) => c.isMesh && c.material === m.mats.shorts);
		const backW = backOf(m.parts.torso, m.j.waist), backH = shorts ? backOf(shorts, m.j.hips) : 0.76;
		const r = { width: 0, app: 0, tail: 0 };
		for (const top of m.moldParts || []) top.traverse((o) => {
			if (!o.isMesh || !visibleChain(o) || o.userData.prop || o.userData.ink) return; // el contorno de tinta es un efecto de la vista previa
			let c = o.parent, isTail = tails.has(o);
			while (c && !inv.has(c) && !limbs.has(c)) { if (tails.has(c)) isTail = true; c = c.parent; }
			if (!c || limbs.has(c)) return; // brazos y piernas son el cuerpo compartido del M-00
			for (const p of corners(o.geometry)) {
				p.applyMatrix4(o.matrixWorld).applyMatrix4(inv.get(c));
				r.width = Math.max(r.width, 2 * Math.abs(p.x));
				if (c === m.j.waist) r.app = Math.max(r.app, p.z - backW);
				if (isTail) r.tail = Math.max(r.tail, p.z - backH);
			}
		});
		return r;
	}
	function height(m) {
		MA.poseRig(m, {}); m.flip.rotation.x = 0; m.root.updateMatrixWorld(true);
		let top = 0;
		m.root.traverse((o) => { if (!o.isMesh || o === m.ring || !visibleChain(o) || o.userData.ink) return; for (const p of corners(o.geometry)) top = Math.max(top, p.applyMatrix4(o.matrixWorld).y); });
		return top;
	}
	const texKey = (t) => (t && t.image && t.image.toDataURL ? t.image.toDataURL() : null);
	// Fracción de píxeles que cambian entre dos caras (lo que se nota en partido, no solo que la textura sea otra).
	const px = (t) => { const c = t.image, g = c.getContext('2d'); return g.getImageData(0, 0, c.width, c.height).data; };
	function faceDiff(a, b) { const A = px(a), B = px(b); let n = 0; for (let i = 0; i < A.length; i += 4) if (Math.max(Math.abs(A[i] - B[i]), Math.abs(A[i + 1] - B[i + 1]), Math.abs(A[i + 2] - B[i + 2]), Math.abs(A[i + 3] - B[i + 3])) > 48) n++; return n / (A.length / 4); }
	// La misma regla que la vista (05_render.js, cara automática): «alegre» → cara base; «ceno» con base «ceno» → «fiero».
	const gameFace = (k, base) => (k === 'alegre' && base ? base : k === 'ceno' && base === 'ceno' ? 'fiero' : k);
	// Salientes de los accesorios de cabeza respecto a la silueta de la cabeza del M-00 (radio R0 desde su centro).
	// En 05j_moldes.js la cabeza del molde es la primera pieza cosida a headG; los accesorios de cabeza son las demás.
	const headOf = (m) => (m.moldParts || []).find((o) => o.parent === m.headG);
	function headAccs(m) {
		const H = headOf(m), groups = (m.moldParts || []).filter((o) => H && o !== H && o.parent === m.headG);
		const kinds = (Array.isArray(m.moldSpec.acc) ? m.moldSpec.acc : []).map((a) => String(a).split(':')[0]).slice(0, NACC).filter((k) => HEAD_ACC.has(k));
		return groups.map((g, i) => ({ g, kind: groups.length === kinds.length ? kinds[i] : '?' + i }));
	}
	function protrusion(m, R0) {
		m.root.updateMatrixWorld(true);
		const inv = new THREE.Matrix4().copy(m.headG.matrixWorld).invert(), out = [], p = V();
		const f2 = (x) => x.toFixed(2);
		const desc = (geo) => { const q = geo.parameters || {}, t = geo.type.replace('Geometry', ''); return t + (q.radius !== undefined ? ' r ' + f2(q.radius) : '') + (q.radiusTop !== undefined ? ' r ' + f2(q.radiusTop) : '') + (q.height !== undefined ? ' alto ' + f2(q.height) : '') + (q.tube !== undefined ? ' tubo ' + f2(q.tube) : ''); };
		for (const { g, kind } of headAccs(m)) {
			const parts = new Map(); // la pieza que más sobresale de cada tipo
			g.traverse((o) => {
				if (!o.isMesh || !visibleChain(o) || o.userData.ink) return;
				const pos = o.geometry.attributes.position, M = new THREE.Matrix4().multiplyMatrices(inv, o.matrixWorld), d = desc(o.geometry);
				let best = { v: -Infinity, at: '' };
				for (let i = 0; i < pos.count; i++) { p.fromBufferAttribute(pos, i).applyMatrix4(M); const v = p.length() - R0; if (v > best.v) best = { v, at: '(' + f2(p.x) + ', ' + f2(p.y) + ', ' + f2(p.z) + ')' }; }
				if (!parts.has(d) || parts.get(d).v < best.v) parts.set(d, { part: d, v: best.v, at: best.at });
			});
			const list = [...parts.values()].sort((a, b) => b.v - a.v);
			out.push({ kind, v: Math.max(0, list.length ? list[0].v : 0), part: list.length ? list[0].part + ' en ' + list[0].at : '-', over: list.filter((x) => x.v > PROTR + EPS).map((x) => x.part + ' ' + f2(x.v)) });
		}
		return out;
	}

	const ref = window.__mk(FIGS.m_m00, 'A'), refPos = new Map();
	const ref0 = MA.mk('m_m00', true), R0 = headOf(ref0).children.find((o) => o.isMesh && o.geometry.parameters && o.geometry.parameters.radius).geometry.parameters.radius;
	const protr = [], sigOwner = new Map();
	const rows = [], fails = [], warns = [];
	const sigDur = new Set();
	for (const id of ORDER) {
		const figId = 'm_' + id.toLowerCase(), fig = FIGS[figId];
		const row = { id, cls: C.Molds.List[id].class, joints: 'ok', poses: 0, noClip: [], nan: 0, dev: 0, width: 0, app: 0, tail: 0, tailLow: null, wingsOpen: null, h: 0, protr: 0, protrSpr: 0, sig: '-', dur: null, prop: '-', reactions: 'ok', faceMin: 1, res: 'OK' };
		const F = (msg) => { fails.push(id + ': ' + msg); row.res = 'FALLA'; }, W = (msg) => warns.push(id + ': ' + msg);
		if (!fig) { F('no hay figura ' + figId); rows.push(row); continue; }
		const m = window.__mk(fig, 'A');
		MA.ensure(m);
		const miss = MA.JOINTS.filter((n) => !m.j[n]).concat(m.headG ? [] : ['headG']);
		if (miss.length) { row.joints = 'faltan ' + miss.join(','); F('faltan articulaciones ' + miss.join(',')); }
		// Paridad A-01…A-40 frente al M-00.
		for (const aid of AIDS) for (const [k, s] of samples(aid).entries()) {
			if (s.noClip) { if (!row.noClip.includes(aid)) row.noClip.push(aid); }
			if (s.blink) { const tx = MA.faceTexture('alegre', true, m.eyeColor); if (!tx) F('A-39 sin parpadeo'); row.poses++; continue; }
			apply(m, s); apply(ref, s); row.poses++;
			const bad = finiteAll(m); if (bad) { row.nan += bad; }
			const key = aid + ':' + k; if (!refPos.has(key)) refPos.set(key, jointPos(ref));
			const a = jointPos(m), b = refPos.get(key);
			for (let i = 0; i < a.length; i++) row.dev = Math.max(row.dev, a[i].distanceTo(b[i]));
		}
		if (row.nan) F(row.nan + ' matrices NaN');
		if (row.dev > 1e-4) F('las articulaciones se separan del M-00 ' + row.dev.toFixed(4));
		// Envolvente en la versión de partido, con el apéndice plegado y las piezas con muelle en sus topes.
		const mm = MA.mk(figId, true); MA.ensure(mm);
		if (mm.appendix) mm.appendix.setOpen(0);
		for (const aid of AIDS) for (const s of samples(aid)) {
			if (s.blink) continue;
			for (const st of [[0, 0, 0], [1, 1, 1], [-1, -1, -1], [1, 0, -1], [-1, 0, 1]]) {
				MA.stress(mm, st[0], st[1], st[2]); apply(mm, s);
				const r = measure(mm); row.width = Math.max(row.width, r.width); row.app = Math.max(row.app, r.app); row.tail = Math.max(row.tail, r.tail);
			}
		}
		// Salientes de los accesorios de cabeza (versión de partido): en reposo (maqueta) y con los muelles en sus topes.
		MA.rest(mm);
		const pr0 = protrusion(mm, R0), prS = pr0.map((x) => Object.assign({}, x));
		for (const st of [[1, 1, 1], [-1, -1, -1], [1, 0, -1], [-1, 0, 1], [1, -1, 0], [-1, 1, 0]]) { MA.stress(mm, st[0], st[1], st[2]); protrusion(mm, R0).forEach((x, i) => { if (x.v > prS[i].v) prS[i] = x; }); }
		MA.rest(mm);
		row.protr = Math.max(0, ...pr0.map((x) => x.v)); row.protrSpr = Math.max(0, ...prS.map((x) => x.v));
		pr0.forEach((x, i) => {
			protr.push({ id, kind: x.kind, rest: x.v, spr: prS[i].v, part: x.part, over: x.over });
			if (x.v > PROTR + EPS) F('accesorio «' + x.kind + '» sobresale ' + x.v.toFixed(2) + ' > ' + PROTR + ' de la silueta (' + x.over.join('; ') + '; lo estrecha 05j_moldes.js)');
			else if (prS[i].v > PROTR + EPS) F('el muelle de «' + x.kind + '» lo saca ' + prS[i].v.toFixed(2) + ' > ' + PROTR + ' de la silueta (05l_anim_moldes.js)');
		});
		// Cola baja (la que no tapa el número de la espalda): los muelles siguen dentro de la envolvente.
		const tailE = (mm.sec || []).find((e) => e.kind === 'cola');
		if (tailE) {
			row.tailLow = { tail: 0, width: 0 };
			for (const dy of TAIL_DROPS) {
				const tl = MA.mk(figId, true), te = tl.sec.find((e) => e.kind === 'cola'); te.obj.position.y -= dy; MA.ensure(tl);
				if (tl.appendix) tl.appendix.setOpen(0);
				for (const aid of ['A-01', 'A-04', 'A-06', 'A-20', 'A-23', 'A-27']) for (const s of samples(aid)) for (const st of [[0, 0, 0], [1, 1, 1], [-1, -1, -1], [1, 0, -1], [-1, 0, 1]]) {
					MA.stress(tl, st[0], st[1], st[2]); apply(tl, s); const r = measure(tl); row.tailLow.tail = Math.max(row.tailLow.tail, r.tail); row.tailLow.width = Math.max(row.tailLow.width, r.width);
				}
			}
			if (row.tailLow.tail > ENV.tailBack + EPS) F('cola baja ' + row.tailLow.tail.toFixed(2) + ' > ' + ENV.tailBack + ' por detrás');
			if (row.tailLow.width > ENV.width + EPS) F('anchura con la cola baja ' + row.tailLow.width.toFixed(2) + ' > ' + ENV.width);
		}
		if (row.width > ENV.width + EPS) F('anchura ' + row.width.toFixed(2) + ' > ' + ENV.width);
		if (row.app > ENV.appendixDepth + EPS) F('apéndice plegado ' + row.app.toFixed(2) + ' > ' + ENV.appendixDepth + ' por detrás');
		if (row.tail > ENV.tailBack + EPS) F('cola ' + row.tail.toFixed(2) + ' > ' + ENV.tailBack + ' por detrás');
		row.h = height(mm);
		if (row.h > ENV.height + EPS) W('altura en reposo ' + row.h.toFixed(2) + ' > ' + ENV.height + ' (maqueta, QA-46)');
		if (mm.appendix && mm.appendix.kind === 'alas') { mm.appendix.setOpen(1); MA.poseRig(mm, {}); mm.root.updateMatrixWorld(true); row.wingsOpen = measure(mm).width; mm.appendix.setOpen(0); if (row.wingsOpen > ENV.wingsOpenWidth + EPS) F('alas desplegadas ' + row.wingsOpen.toFixed(2) + ' > ' + ENV.wingsOpenWidth); }
		// Firma: existe, misma duración para todas, sin NaN (pose y extras).
		const sig = MA.sigOf(m), S = sig && MA.SIGS[sig];
		if (!S) F('sin animación firma para «' + sig + '»');
		else {
			row.sig = S.id;
			if (sigOwner.has(S.id)) F('repite la firma ' + S.id + ' del ' + sigOwner.get(S.id)); else sigOwner.set(S.id, id); const info = MA.clipInfo(S.id); row.dur = info && info.duration; sigDur.add(row.dur);
			let bad = 0;
			for (let i = 0; i <= 30; i++) { const t = (row.dur * i) / 30; MA.poseRig(m, MA.clipPose(S.id, t) || {}); MA.extras(m, t); m.root.updateMatrixWorld(true); bad += finiteAll(m); }
			if (bad) F('la firma da NaN');
			MA.prepareCele(m); if (m.cele !== 'firma:' + sig) F('la celebración de serie no pasa a la firma (' + m.cele + ')');
		}
		// Utilería (QA-59): oculta en juego, visible en su firma (tramo) y en el escaparate; sin colisión.
		const want = C.Molds.List[id].prop || (C.Molds.List[id].base ? C.Molds.List[C.Molds.List[id].base].prop : null);
		const pj = MA.props(mm, 'juego');
		if (pj.some((p) => p.visible)) F('utilería visible en el juego activo');
		if (want) {
			const pe = MA.props(m, 'escaparate'), pf = MA.props(m, 'firma', 0.6);
			MA.extras(m, 0.5 * row.dur); const fire = MA.props(m, 'firma', 0.5).find((p) => p.fx);
			const ok = pe.length === 1 && pe[0].kind === want && (pe[0].fx || pe[0].visible) && (pf[0].fx ? fire && fire.visible : pf[0].visible);
			let coll = false; m.root.traverse((o) => { if (o.userData.prop && !o.userData.noCollision) coll = true; });
			row.prop = want + (ok && !coll ? ' ok' : ' MAL');
			if (!ok) F('utilería «' + want + '» no se ve en su firma o en el escaparate');
			if (coll) F('utilería sin marca de «sin colisión»');
			MA.props(m, 'juego'); MA.props(mm, 'juego');
		}
		// Rostro (§6.6): las 5 reacciones automáticas existen y se distinguen entre sí y de la cara base.
		// Se usa la cara que pone la vista en partido (gameFace) y se mide cuántos píxeles cambian respecto a la base.
		const baseTx = MA.faceTexture(m.baseFace || 'alegre', false, m.eyeColor), base = texKey(baseTx), seen = new Map(), same = [], weak = [];
		for (const k of REACTIONS) {
			const tx = MA.faceTexture(gameFace(k, m.baseFace), false, m.eyeColor), t = texKey(tx);
			if (!t) { F('sin reacción ' + k); continue; }
			if (t === base) same.push(k); if (seen.has(t)) same.push(k + '=' + seen.get(t)); seen.set(t, k);
			const d = faceDiff(tx, baseTx); if (d < row.faceMin) { row.faceMin = d; row.faceMinK = k; } if (t !== base && d < FACE_MIN) weak.push(k + ' ' + (100 * d).toFixed(1) + ' %');
		}
		if (same.length) { row.reactions = 'igual: ' + same.join(','); W('reacción igual que la cara base u otra: ' + same.join(', ')); }
		else if (weak.length) { row.reactions = 'apenas: ' + weak.join(','); W('reacción que apenas cambia la cara base (< ' + 100 * FACE_MIN + ' % de píxeles): ' + weak.join(', ')); }
		if (row.noClip.length && id === ORDER[0]) W('sin clip en la vista previa (se prueba la pose de reposo): ' + row.noClip.join(', '));
		rows.push(row);
	}
	if (sigDur.size !== 1) fails.push('las firmas no duran lo mismo: ' + [...sigDur].join(', '));
	// Tus orejas: semitransparentes con la cámara pegada a la cabeza, opacas con la cámara lejos.
	const ear = MA.mk('m_m03', true); ear.root.updateMatrixWorld(true);
	const hp = new THREE.Vector3().setFromMatrixPosition(ear.headG.matrixWorld), cam = { position: hp.clone().add(new THREE.Vector3(0, 0.5, -2)) };
	const near = MA.earFade(ear, cam); cam.position.set(hp.x, hp.y + 20, hp.z - 30); const far = MA.earFade(ear, cam);
	const earsOk = near.length > 0 && Math.max(...near) < 0.99 && Math.min(...far) > 0.99;
	if (!earsOk) fails.push('las orejas propias no se vuelven semitransparentes con la cámara cerca (' + near.join(',') + ' / ' + far.join(',') + ')');
	return { rows, fails, warns, protr, R0, protrMax: PROTR, sigDur: [...sigDur], env: ENV, ears: { near: Math.max(...near), far: Math.min(...far) } };
}

// Partido de fondo: juego activo, gol con firma y vuelta al juego (QA-55, QA-59).
async function live(page) {
	const waitFor = async (fn, ms) => { const t0 = Date.now(); while (Date.now() - t0 < ms) { if (await page.evaluate(fn)) return true; await page.waitForTimeout(150); } return false; };
	// Espera en tiempo de la vista (el navegador sin GPU dibuja despacio y la vista limita cada cuadro a 0,1 s).
	const waitView = async (sec) => { const t0 = await page.evaluate(() => window.__tb.view.t); await waitFor(new Function('return window.__tb.view.t >= ' + (t0 + sec)), 60000); };
	const out = { steps: [], fails: [] };
	if (!(await waitFor(() => window.__tb.sim && window.__tb.sim.state === 'EnJuego', 20000))) { out.fails.push('el partido de fondo no llega a EnJuego'); return out; }
	// Tres jugadores con apéndice o utilería: dragón (alas y fuego), Remiendo Real (capa) y pirata (sable).
	await page.evaluate(() => {
		const MA = window.__moldAnim, V = window.__tb.view, ps = [...V.models.keys()];
		window.__liveP = { M11: ps[0], VR01: ps[1], CJ01: ps[2], M07: ps[3] };
		for (const [id, p] of Object.entries(window.__liveP)) MA.dress(V.models.get(p), 'm_' + id.toLowerCase(), true);
	});
	const snap = () => page.evaluate(() => {
		const V = window.__tb.view, r = { state: window.__tb.sim.state, props: 0, open: 0, sig: {} };
		for (const [p, m] of V.models) {
			if (!m._ma) continue;
			r.props += m._ma.props.filter((x) => x.g.visible).length;
			if (m.appendix) r.open = Math.max(r.open, m._ma.open);
			if (m.act && /^F-/.test(m.act.id)) r.sig[m.moldId] = m.act.id;
		}
		return r;
	});
	await waitView(0.9);
	out.sec = await page.evaluate(() => { let n = 0, moving = 0, max = 0; for (const m of window.__tb.view.models.values()) for (const E of (m._ma ? m._ma.entries : [])) { n++; const a = E.o.length(); max = Math.max(max, a); if (a > 0.005) moving++; } return { n, moving, max, low: window.__moldAnim.LOW_END }; });
	if (out.sec.low) out.fails.push('la página de escritorio quedó en gama baja (LOW_END)');
	else if (out.sec.moving === 0) out.fails.push('el movimiento secundario no se mueve en escritorio');
	let s = await snap(); out.steps.push(['juego activo', s]);
	if (s.state !== 'EnJuego') out.steps.push(['(aviso) el estado cambió a ' + s.state]);
	else { if (s.props) out.fails.push('utilería visible en el juego activo'); if (s.open > 0.01) out.fails.push('apéndice abierto en el juego activo (' + s.open.toFixed(2) + ')'); }
	for (const id of ['M11', 'CJ01']) {
		await page.evaluate((id) => { const G = window.__tb, p = window.__liveP[id]; G.sim.concede = p.team === 'A' ? 'B' : 'A'; G.sim.setState('Gol'); G.view.onSimEvent('goal', { team: p.team, scorer: p, own: false }); }, id);
		await waitView(1.3);
		s = await snap(); out.steps.push(['gol de ' + id, s]);
		const want = id === 'M11' ? 'F-ALIENTO_HILO' : 'F-ABORDAJE';
		if (s.sig[id] !== want) out.fails.push('el ' + id + ' no hace su firma al marcar (' + JSON.stringify(s.sig) + ')');
		if (s.open < 0.9) out.fails.push('apéndices sin desplegar en el gol (' + s.open.toFixed(2) + ')');
		if (s.props < 1) out.fails.push('la utilería del ' + id + ' no aparece en su firma');
		await page.evaluate(() => window.__tb.sim.setState('EnJuego'));
		await waitView(0.9);
		s = await snap(); out.steps.push(['vuelta al juego', s]);
		if (s.props) out.fails.push('utilería visible al volver al juego activo');
		if (s.open > 0.01) out.fails.push('apéndice sin plegar al volver al juego activo (' + s.open.toFixed(2) + ')');
		if (Object.keys(s.sig).length) out.fails.push('firma en curso durante el juego activo');
	}
	// Ceño de Capitán en partido (M-11 y CJ-02, cara base «ceno»): al cargar una catapulta la vista debe poner «fiero».
	out.ceno = {};
	for (const fid of ['m_m11', 'm_cj02']) {
		const ok = await page.evaluate((fid) => {
			const G = window.__tb, sim = G.sim, V = G.view;
			for (const L of sim.players) {
				if (L.catapult || L.state !== 'Erguido' || sim.ball.holder === L) continue;
				const P = sim.players.find((q) => q !== L && q.team === L.team && !q.catapult && !q.down && q.state !== 'Lanzado' && q.state !== 'Expulsado');
				if (!P) continue;
				const m = V.models.get(L); window.__MA_cat = { L, m };
				window.__moldAnim.dress(m, fid, true); m.ev = {}; m.faceKind = '';
				if (sim.startCatapult(L, P)) return true;
			}
			return false;
		}, fid);
		if (!ok) { out.ceno[fid] = 'sin catapulta'; continue; }
		const seen = new Set(), t0 = Date.now();
		while (Date.now() - t0 < 4000) {
			const r = await page.evaluate(() => { const { L, m } = window.__MA_cat; return { k: m.faceKind, launcher: !!(L.catapult && L.catapult.role === 'launcher') }; });
			if (r.launcher && r.k) seen.add(r.k.replace('_b', ''));
			if (!r.launcher || seen.has('fiero')) break;
			await page.waitForTimeout(60);
		}
		out.ceno[fid] = [...seen].join(',') || '-';
		if (!seen.has('fiero')) out.fails.push('Ceño de Capitán en ' + fid + ': la vista no pone «fiero» al cargar la catapulta (' + out.ceno[fid] + ')');
	}
	return out;
}

(async () => {
	const three = findThree();
	const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
	const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 } })).newPage();
	const errors = [];
	page.on('console', (m) => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
	page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
	// Escritorio: 8 núcleos y sin pantalla táctil (si no, la vista previa se pone en gama baja, LOW_END).
	await page.addInitScript(() => { Object.defineProperty(Navigator.prototype, 'hardwareConcurrency', { get: () => 8 }); });
	if (three) await page.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: fs.readFileSync(three, 'utf8') }));
	else console.log('(aviso) sin three.min.js local: se pide a cdnjs; define TB_THREE si no hay red)');
	await page.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await page.route('**/fonts.gstatic.com/**', (r) => r.abort());
	const body = '<!doctype html><html><head><meta charset="utf-8"></head><body>' + fs.readFileSync(HTML, 'utf8') + '</body></html>';
	await page.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body }));
	await page.goto('http://tb.local/', { waitUntil: 'load' });
	await page.waitForFunction(() => window.__moldAnim && window.__mk && window.__tb && window.__tb.dbg, null, { timeout: 30000 });
	const R = await page.evaluate(inPage);
	const L = await live(page);
	await page.close(); // libera la GPU por software antes de abrir la segunda página
	// Gama baja (LOW_END: pantalla táctil o ≤ 4 núcleos): el movimiento secundario se apaga.
	const low = await (await browser.newContext({ viewport: { width: 900, height: 600 } })).newPage();
	low.on('pageerror', (e) => errors.push('pageerror (gama baja): ' + e.message));
	await low.addInitScript(() => { Object.defineProperty(Navigator.prototype, 'hardwareConcurrency', { get: () => 2 }); });
	if (three) await low.route('**/three.min.js', (r) => r.fulfill({ contentType: 'application/javascript', body: fs.readFileSync(three, 'utf8') }));
	await low.route('**/fonts.googleapis.com/**', (r) => r.fulfill({ contentType: 'text/css', body: '' }));
	await low.route('**/fonts.gstatic.com/**', (r) => r.abort());
	await low.route('http://tb.local/**', (r) => r.fulfill({ contentType: 'text/html', body }));
	await low.goto('http://tb.local/', { waitUntil: 'load' });
	await low.waitForFunction(() => window.__moldAnim && window.__tb && window.__tb.view && window.__tb.view.t > 1.5, null, { timeout: 120000 });
	L.low = await low.evaluate(() => { let n = 0, moved = 0; for (const m of window.__tb.view.models.values()) for (const E of (m._ma ? m._ma.entries : [])) { n++; if (E.o.length() > 1e-6 || !E.rot.rotation.equals(E.rest)) moved++; } return { low: window.__moldAnim.LOW_END, n, moved }; });
	if (!L.low.low) L.fails.push('la página de gama baja no activó LOW_END');
	else if (L.low.moved) L.fails.push('movimiento secundario activo en gama baja (' + L.low.moved + ' piezas)');
	await browser.close();

	const f2 = (x) => (x === null || x === undefined ? '-' : x.toFixed(2));
	const head = ['Molde', 'Clase', 'Artic.', 'Poses', 'NaN', 'Desv. M-00', 'Ancho ≤' + R.env.width, 'Apénd. ≤' + R.env.appendixDepth, 'Cola ≤' + R.env.tailBack, 'Cola baja (cola/ancho)', 'Alas abiertas ≤' + R.env.wingsOpenWidth, 'Alto (aviso ' + R.env.height + ')', 'Saliente ≤' + R.protrMax + ' (muelles)', 'Firma', 's', 'Utilería', 'Reacciones (mín. %)', 'Resultado'];
	const lines = R.rows.map((r) => [r.id, r.cls, r.joints, String(r.poses), String(r.nan), r.dev.toExponential(1), f2(r.width), f2(r.app), f2(r.tail), r.tailLow ? f2(r.tailLow.tail) + ' / ' + f2(r.tailLow.width) : '-', f2(r.wingsOpen), f2(r.h), f2(r.protr) + ' (' + f2(r.protrSpr) + ')', r.sig, r.dur === null ? '-' : String(r.dur), r.prop, r.reactions + ' (' + (100 * r.faceMin).toFixed(1) + ' ' + (r.faceMinK || '') + ')', r.res]);
	const w = head.map((h, i) => Math.max(h.length, ...lines.map((l) => l[i].length)));
	const fmt = (l) => '| ' + l.map((c, i) => c.padEnd(w[i])).join(' | ') + ' |';
	console.log('\nQA-45 · Paridad de animación de los moldes (A-01…A-40, ' + R.rows.length + ' moldes)\n');
	console.log(fmt(head)); console.log('|' + w.map((n) => '-'.repeat(n + 2)).join('|') + '|');
	for (const l of lines) console.log(fmt(l));
	console.log('\nDuración de las firmas: ' + R.sigDur.join(', ') + ' s');
	console.log('\nSalientes de los accesorios de cabeza (versión de partido, ≤ ' + R.protrMax + ' studs sobre la cabeza del M-00, radio ' + R.R0.toFixed(2) + '):');
	for (const x of R.protr) console.log('  ' + (x.rest > R.protrMax + 1e-3 || x.spr > R.protrMax + 1e-3 ? '✗' : '·') + ' ' + x.id.padEnd(5) + ' ' + x.kind.padEnd(18) + ' reposo ' + x.rest.toFixed(2) + ' · muelles ' + x.spr.toFixed(2) + '  (máx.: ' + x.part + ')' + (x.over.length > 1 ? '\n' + ' '.repeat(36) + 'fuera: ' + x.over.join('; ') : ''));
	console.log('\nPartido de fondo (QA-55, QA-59):');
	if (L.sec) console.log('  · movimiento secundario (escritorio, LOW_END ' + L.sec.low + '): ' + L.sec.moving + ' de ' + L.sec.n + ' piezas en movimiento, giro máx. ' + L.sec.max.toFixed(2) + ' rad');
	if (L.low) console.log('  · gama baja (LOW_END ' + L.low.low + '): ' + L.low.moved + ' de ' + L.low.n + ' piezas fuera de reposo');
	console.log('  · orejas propias: opacidad ' + R.ears.near.toFixed(2) + ' con la cámara pegada, ' + R.ears.far.toFixed(2) + ' lejos');
	if (L.ceno) console.log('  · Ceño de Capitán al cargar la catapulta: ' + Object.entries(L.ceno).map(([k, v]) => k + ' → ' + v).join(' · '));
	for (const [k, s] of L.steps) console.log('  · ' + k + (s ? ': estado ' + s.state + ', utilería visible ' + s.props + ', apéndice ' + s.open.toFixed(2) + ', firmas ' + JSON.stringify(s.sig) : ''));
	const fails = R.fails.concat(L.fails, errors);
	if (R.warns.length) { console.log('\nAvisos (no bloquean QA-45):'); for (const x of R.warns) console.log('  ! ' + x); }
	if (fails.length) { console.log('\nFALLOS:'); for (const x of fails) console.log('  ✗ ' + x); process.exit(1); }
	console.log('\n✓ QA-45 en verde: ' + R.rows.length + ' moldes, sin errores de consola.');
})().catch((e) => { console.error(e); process.exit(1); });
