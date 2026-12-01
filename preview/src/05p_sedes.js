// ═══════════════════════════════════════════════════════════════════════════
// [U-17] Sedes del documento «TRAPOBALL · Estadios: modelado y producción» (Playa, Nieve y Tejado) en la vista previa.
//  1. Lógica pura: port, función por función y con los mismos nombres, de Logic/StadiumSkin.luau (línea de tiempo del
//     ambiente y poses). La compara tools/arte/paridad_sedes.js con docs/estadios/poses_referencia.json.
//  2. Piel: suelo con tesela repetida (la puntada mide lo mismo en Amplio y en Gigante), gradas por módulos de 16 studs,
//     piezas firma en las coordenadas del mapa y telón, con las paletas del documento (EST.Sedes, 05m_estadios.js).
//  3. Ambiente: la ola de Playa, los fuelles del Tejado y los banderines son función de (marcas de tiempo, reloj de la
//     simulación). No hay temporizadores ni tweens: un aviso sin disparo caduca solo y al cambiar de partido no queda nada.
// Solo presentación: la ola empuja y el cañón lanza en la simulación (03_sim_actions.js) con los datos de Config.Stadiums.
// Todo son MAQUETAS (PH_…): la malla definitiva es el GLB del documento, que se monta en Roblox (Arena/SkinMount).
// ═══════════════════════════════════════════════════════════════════════════

// ── LÓGICA PURA (sin THREE ni DOM; lee los números de C.StadiumSkins) ──────────────────────────────────────────────────
// En Luau las funciones reciben `cfg`; aquí la Config es la constante C del módulo, así que ese argumento no existe.
const SEDE = (() => {
	const S = C.StadiumSkins, P = S.Presentation;
	const clamp01 = (x) => Math.max(0, Math.min(1, x));
	const smooth = (x) => { const t = clamp01(x); return t * t * (3 - 2 * t); };
	const easeOut = (x) => { const t = 1 - clamp01(x); return 1 - t * t; };
	const given = (x) => x !== undefined && x !== null; // en Luau `x or y` conserva el 0: aquí también

	// Repite un tramo de longitud `module` hasta cubrir `target`: [cuántas copias, cada cuánto, cuánto se estira cada una].
	function repeatCount(target, module) {
		const count = Math.max(1, Math.floor(target / module + 0.5)), pitch = target / count;
		return [count, pitch, pitch / module];
	}
	const hasSkin = (sede) => S.Sedes.includes(sede);
	// Contraste (WCAG) entre dos colores [r, g, b] en 0…1 y mezcla de una señal semitransparente sobre su fondo.
	const linear = (c) => (c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
	const luminance = (c) => 0.2126 * linear(c[0]) + 0.7152 * linear(c[1]) + 0.0722 * linear(c[2]);
	function contrast(a, b) { let la = luminance(a), lb = luminance(b); if (la < lb) { const k = la; la = lb; lb = k; } return (la + 0.05) / (lb + 0.05); }
	const blend = (signal, background, opacity) => { const k = clamp01(opacity); return background.map((v, i) => v + (signal[i] - v) * k); };

	// Qué nodos animados mueve cada peligro de la simulación.
	const HazardNode = { Ola: 'Ola', Canon: 'Fuelle' };
	// Duración de la animación del disparo de cada tipo de nodo.
	const settleOf = (node) => (node === 'Fuelle' ? P.Fuelle.settle : P.Ola.settle);
	function newTimeline() { return { warnAt: -Infinity, warnFor: 0, fireAt: -Infinity }; }
	// Aviso. `at` = reloj de la simulación en el aviso. Repetir el mismo aviso no cambia nada.
	function onWarn(tl, at, inSeconds) { if (at > tl.warnAt) { tl.warnAt = at; tl.warnFor = Math.max(inSeconds, 0); } }

	// Fase en el instante `now`. `settle` = cuánto dura la animación del disparo. Devuelve [estado, u, t]:
	//   'reposo'  → nada que mostrar
	//   'aviso'   → u = 0…1 (avance del aviso), t = segundos desde el aviso
	//   'caduca'  → no hubo disparo: u = 1…0 mientras la señal se retira
	//   'disparo' → t = segundos desde el disparo, u = t / settle
	function phase(tl, now, settle) {
		const fired = tl.fireAt >= tl.warnAt; // el disparo conocido es el de este aviso (o no hubo aviso)
		if (fired && now >= tl.fireAt) {
			const t = now - tl.fireAt;
			if (t <= settle) return ['disparo', t / settle, t];
			return ['reposo', 0, 0];
		}
		if (now >= tl.warnAt && tl.warnAt > -Infinity) {
			const t = now - tl.warnAt, u = tl.warnFor > 0 ? clamp01(t / tl.warnFor) : 1;
			if (fired) return ['aviso', u, t]; // el disparo ya está fechado: el aviso dura hasta él
			const limit = tl.warnFor + P.ExpireGrace;
			if (t <= limit) return ['aviso', u, t];
			if (t <= limit + P.FadeOut) return ['caduca', 1 - (t - limit) / P.FadeOut, t];
		}
		return ['reposo', 0, 0];
	}

	// Ola de Playa: [altura de la cresta (studs), opacidad de la espuma (0…1)], iguales en las dos bandas.
	// fromA / fromB = cresta y espuma en el instante del disparo (línea de tiempo); sin ellas, las del aviso completo.
	function olaPose(state, u, t, isStatic, fromA, fromB) {
		const O = P.Ola;
		if (state === 'reposo') return [0, 0];
		if (isStatic) { // sin movimiento: la banda se marca con una franja fija y contrastada
			if (state === 'disparo') return [0, t <= P.Static.hold ? P.Static.fireOpacity : 0];
			return [0, P.Static.warnOpacity * (state === 'caduca' ? u : 1)];
		}
		const swell = O.crest * O.warnSwell;
		if (state === 'aviso') return [swell * smooth(u), 0.25 + 0.5 * u];
		if (state === 'caduca') return [swell * u, 0.75 * u];
		// Disparo: sube hasta el máximo a `rise` y se asienta, suave, a `settle`.
		if (t <= O.rise) {
			const c0 = given(fromA) ? fromA : swell, f0 = given(fromB) ? fromB : 0.75;
			return [c0 + (O.crest - c0) * easeOut(t / O.rise), f0 + (1 - f0) * easeOut(t / O.rise)];
		}
		const k = 1 - smooth((t - O.rise) / (O.settle - O.rise));
		return [O.crest * k, k];
	}

	// Fuelle del Tejado: [longitud (1 = reposo), brillo de la boquilla (0…1)]. Los dos fuelles comparten pose.
	// fromA = longitud en el instante del disparo (línea de tiempo); sin ella, la del aviso completo (78 %).
	function fuellePose(state, u, t, isStatic, fromA) {
		const F = P.Fuelle;
		if (state === 'reposo') return [1, 0];
		if (isStatic) {
			if (state === 'disparo') return [1, t <= P.Static.hold ? P.Static.fireOpacity : 0];
			return [1, P.Static.warnOpacity * (state === 'caduca' ? u : 1)];
		}
		if (state === 'aviso') return [1 - (1 - F.compress) * smooth(u), u];
		if (state === 'caduca') return [1 - (1 - F.compress) * u, u];
		if (t <= F.expandTime) {
			const s0 = given(fromA) ? fromA : F.compress;
			return [s0 + (F.expand - s0) * (t / F.expandTime), 1];
		}
		const k = smooth((t - F.expandTime) / (F.settle - F.expandTime));
		return [F.expand + (1 - F.expand) * k, 1 - k];
	}

	// Disparo autorizado por la simulación. Con `node` ('Ola' o 'Fuelle') se apunta la pose que había en ese instante (la
	// del aviso, a medias o ya caducado): el disparo arranca desde ella y no hay saltos aunque llegue tarde o el aviso
	// fuera corto. Sin él, el disparo parte de la pose del aviso completo.
	function onFire(tl, at, node) {
		if (at <= tl.fireAt) return;
		tl.fromA = undefined; tl.fromB = undefined;
		if (node) {
			let [state, u, t] = phase(tl, at, settleOf(node));
			if (state === 'disparo') { state = 'reposo'; u = 0; t = 0; } // el disparo anterior aún se asentaba: se parte del reposo
			const from = node === 'Fuelle' ? fuellePose(state, u, t, false) : olaPose(state, u, t, false);
			tl.fromA = from[0]; tl.fromB = from[1];
		}
		tl.fireAt = at;
	}

	// Línea de tiempo a partir de marcas guardadas (quien entra tarde o se reconecta).
	function fromAttributes(warnAt, warnFor, fireAt, node) {
		const tl = newTimeline(), num = (x) => typeof x === 'number';
		if (num(warnAt) && warnAt > 0) onWarn(tl, warnAt, num(warnFor) ? warnFor : 0);
		if (num(fireAt) && fireAt > 0) {
			if (num(warnAt) && warnAt > fireAt) tl.fireAt = fireAt; // el aviso es del ciclo siguiente: el disparo guardado es viejo
			else onFire(tl, fireAt, node);
		}
		return tl;
	}

	// Banderín de esquina: ángulo en grados en el instante `now` (bucle de 2 s: +6,3° a 0,5 s y −5,2° a 1,5 s).
	function banderinAngle(now, isStatic) {
		if (isStatic) return 0;
		const B = P.Banderin, half = B.period / 2, t = ((now % B.period) + B.period) % B.period;
		if (t < half) return B.forward * Math.sin((Math.PI * t) / half);
		return -B.back * Math.sin((Math.PI * (t - half)) / half);
	}

	return { repeatCount, hasSkin, luminance, contrast, blend, HazardNode, settleOf, newTimeline, onWarn, onFire, fromAttributes, phase, olaPose, fuellePose, banderinAngle };
})();
// ── FIN DE LA LÓGICA PURA ──────────────────────────────────────────────────────────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════════════════
// PIEL DE LAS TRES SEDES (encargo §3 y §4). Capas, como en Roblox: Campo (tapiz), Gradas (módulos repetidos), Firmas
// (piezas agarrables en las coordenadas del mapa), Entorno y Telón (el telón lejano no se monta en calidad baja) y
// Animados (ola y fuelles: los mueve el ambiente, más abajo). Todo cuelga de PH_PielEstadio_<sede> y cuenta en estStats.
// ═══════════════════════════════════════════════════════════════════════════
const SD = EST.Sedes, SKS = C.StadiumSkins;
const sedePal = (sede) => Object.assign({}, SD.Paleta[sede], SD.Paleta[sede].aux);
const sedeMix = (a, b, k) => '#' + new THREE.Color(a).lerp(new THREE.Color(b), k).getHexString();
// Los colores del documento sustituyen a los genéricos de la cancha: retales de la pared acolchada y vivos.
for (const s of SKS.Sedes) { const P = sedePal(s); TELA.Retales[s] = SD.Pared[s].map((k) => P[k]); SKINS[s].trim = SD.Ribete[s].map((k) => P[k]); }
// Color ya compensado del tinte de la luz del estadio (como el suelo): lo pintado se ve del color pedido.
function sedeLuz(sede, hex) { const k = estLightComp(sede), c = new THREE.Color(hex); return k ? `rgb(${Math.round(c.r * k[0])},${Math.round(c.g * k[1])},${Math.round(c.b * k[2])})` : hex; }
// Subgrupos de la piel (capas). Lo que cuelga de Firmas y Animados puede estar dentro del campo y da sombra.
function sedeCapas(G) {
	const K = {};
	for (const n of ['Entorno', 'Gradas', 'Firmas', 'Telon', 'Animados']) { const g = new THREE.Group(); g.name = 'PH_Capa_' + n; if (n === 'Firmas' || n === 'Animados') g.userData.dentro = true; G.add(g); K[n] = g; }
	// Telón lejano: Config.StadiumSkins.LowQualitySkip lo quita solo con la calidad «Baja» elegida a mano (P-143); la vista
	// previa no tiene ese ajuste y su modo ligero se enciende solo en cualquier pantalla táctil, así que el telón se dibuja
	// siempre (cuesta 192–668 triángulos y lleva el segundo plano de montañas de Nieve que pide el documento, §4).
	K.lejos = true;
	return K;
}
const sedeSombra = (list) => { for (const o of list) o.userData.sombra = true; return list; };
// Malla hecha de caras sueltas (cada cara con sus vértices: sombreado plano, como piezas de tela cosidas).
// quad(a, b, c, d, [ua, va, uc, vc]): a→b recorre u y a→d recorre v; el frente es el lado desde el que a, b, c giran a izquierdas.
function sedeMalla() {
	const pos = [], uv = [], idx = [];
	const M = {
		quad(a, b, c, d, r) { const i = pos.length / 3; pos.push(a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2], d[0], d[1], d[2]); uv.push(r[0], r[1], r[2], r[1], r[2], r[3], r[0], r[3]); idx.push(i, i + 1, i + 2, i, i + 2, i + 3); return M; },
		geo() { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); return g; },
	};
	return M;
}
// Marcas tumbadas sobre el tapiz (franjas, chorros, dianas): a la altura de Config.StadiumSkins.Lift, por las dos caras,
// sin escribir profundidad y con desplazamiento de polígono, para que nunca se peleen con el suelo ni entre ellas.
const sedeMarca = (o) => new THREE.MeshBasicMaterial(Object.assign({ transparent: true, depthWrite: false, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }, o));

// ── Tapiz: tesela de la puntada (se repite cada StitchTile studs en cualquier cancha) ──────────────────────────────────
function sedeTesela(sede) {
	const T = SD.Tela, n = T.hilos;
	return estTex('puntada_' + sede, T.px, T.px, (g, w, h) => {
		const c = w / n, A = 70 * T.fuerza, grey = (d) => { const q = Math.round(128 + d); return `rgb(${q},${q},${q})`; };
		g.fillStyle = grey(0); g.fillRect(0, 0, w, h);
		if (sede === 'Nieve') estKnit(null, grey(-A), grey(A * 0.8), n / 2, n / 2)(g, w, h); // punto: columnas de uves
		else for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
			// Sarga 2/2 (Playa: los hilos cruzan de dos en dos y dibujan diagonales) o tafetán 1/1 (lona del Tejado).
			const x = i * c, y = j * c, up = sede === 'Playa' ? (i + j) % 4 < 2 : (i + j) % 2 === 0;
			g.fillStyle = grey(up ? A * 0.3 : -A * 0.3); g.fillRect(x, y, c, c);
			g.fillStyle = grey(up ? A : A * 0.25); if (up) g.fillRect(x + c * 0.28, y, c * 0.3, c); else g.fillRect(x, y + c * 0.28, c, c * 0.3); // lomo del hilo
			g.fillStyle = grey(-A); if (up) g.fillRect(x + c - 1.5, y, 1.5, c); else g.fillRect(x, y + c - 1.5, c, 1.5); // canto en sombra
		}
		// Media exacta en 128: la tesela multiplica el color del tapiz (×2) sin aclararlo ni oscurecerlo.
		const im = g.getImageData(0, 0, w, h), d = im.data; let s = 0;
		for (let i = 0; i < d.length; i += 4) s += d[i];
		const k = 128 - s / (d.length / 4);
		for (let i = 0; i < d.length; i += 4) { const q = Math.max(0, Math.min(255, d[i] + k)); d[i] = d[i + 1] = d[i + 2] = q; d[i + 3] = 255; }
		g.putImageData(im, 0, 0);
	}, [1, 1]);
}
// El tapiz se estira con la cancha, pero la tela no: el sombreador del campo multiplica el lienzo (colores, dunas, líneas)
// por la tesela repetida cada StitchTile studs. En Nieve, dentro del disco de hielo la trama se atenúa y aparece el brillo
// del raso (reflejo rasante y destello del sol): es la única superficie satinada.
function sedeTela(v, sede) {
	const m = v.fieldMesh.material, tile = SKS.StitchTile, rep = [(2 * HL) / tile, (2 * HW) / tile], ice = sede === 'Nieve' ? estIceRadius() : 0;
	const sun = new THREE.Vector3(EST.Sun.dir[0], EST.Sun.dir[1], EST.Sun.dir[2]).normalize();
	const tex = sedeTesela(sede), U = { tbStitch: { value: tex }, tbRep: { value: new THREE.Vector2(rep[0], rep[1]) }, tbField: { value: new THREE.Vector2(2 * HL, 2 * HW) }, tbIce: { value: new THREE.Vector3(Math.max(0, ice - SKS.IceRim.width), SD.Tela.enHielo, ice > 0 ? 1 : 0) }, tbSun: { value: sun }, tbCam: { value: new THREE.Vector3() } };
	m.onBeforeCompile = (sh) => {
		Object.assign(sh.uniforms, U);
		sh.vertexShader = 'varying vec3 tbW;\n' + sh.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n\ttbW = (modelMatrix * vec4(transformed, 1.0)).xyz;');
		sh.fragmentShader = 'uniform sampler2D tbStitch;\nuniform vec2 tbRep;\nuniform vec2 tbField;\nuniform vec3 tbIce;\nuniform vec3 tbSun;\nuniform vec3 tbCam;\nvarying vec3 tbW;\n' + sh.fragmentShader
			.replace('#include <map_fragment>', '#include <map_fragment>\n\tfloat tbIn = tbIce.z * (1.0 - smoothstep(tbIce.x - 0.15, tbIce.x, length((vUv - 0.5) * tbField)));\n\tdiffuseColor.rgb *= mix(vec3(1.0), texture2D(tbStitch, vUv * tbRep).rgb * 2.0, mix(1.0, tbIce.y, tbIn));')
			.replace('#include <envmap_fragment>', '#include <envmap_fragment>\n\tvec3 tbV = normalize(tbCam - tbW);\n\toutgoingLight += tbIn * (vec3(0.82, 0.93, 1.0) * (0.04 + 0.3 * pow(1.0 - clamp(tbV.y, 0.0, 1.0), 3.0)) + vec3(0.5) * pow(max(normalize(tbV + tbSun).y, 0.0), 90.0));');
	};
	m.customProgramCacheKey = () => 'tbTela' + (ice > 0 ? 'Hielo' : '');
	// three r128 no pasa la posición de la cámara a un material Lambert: se la damos justo antes de dibujar el campo.
	const fm = v.fieldMesh, prev = fm.onBeforeRender;
	if (ice > 0) fm.onBeforeRender = function (r, sc, cam) { prev.apply(this, arguments); U.tbCam.value.setFromMatrixPosition(cam.matrixWorld); };
	m.userData.estTela = { studs: tile, repeat: rep, px: SD.Tela.px, tex };
	m.needsUpdate = true;
}

// ── Tapiz: lo que NO es trama (color, dunas, costuras de los paños, remiendos). Todo en studs: no cambia con la cancha ──
// Costuras de los paños: una rejilla cada EST.Sedes.Costura studs que nace en el centro (valle suave y pespunte fino).
function sedeCosturas(g, w, h, S, dark, stitch) {
	const st = SD.Costura, cx = w / 2, cy = h / 2;
	const seam = (x0, y0, x1, y1) => {
		g.strokeStyle = dark; g.lineWidth = S(0.7); g.lineCap = 'butt'; g.beginPath(); g.moveTo(x0, y0); g.lineTo(x1, y1); g.stroke();
		estDash(g, stitch, Math.max(1, S(0.14)), [S(0.5), S(0.42)], (q) => { q.moveTo(x0, y0); q.lineTo(x1, y1); });
	};
	g.save();
	for (let d = st; S(d) < w / 2; d += st) for (const k of [-1, 1]) seam(cx + k * S(d), 0, cx + k * S(d), h);
	for (let d = st; S(d) < h / 2; d += st) for (const k of [-1, 1]) seam(0, cy + k * S(d), w, cy + k * S(d));
	g.restore();
}
function sedeManchas(g, w, h, r, S, n, light, dark, flat) {
	const items = Array.from({ length: n }, () => ({ x: (r() * w) / 2, y: r() * h, rad: S(9 + r() * 20), a: (r() - 0.5) * 0.8, light: r() < 0.55 }));
	estMirror(g, w, h, 'Espejo', items, (q, d) => {
		q.save(); q.translate(d.x, d.y); q.rotate(d.a); q.scale(1, flat);
		const c = d.light ? light : dark, gr = q.createRadialGradient(0, 0, 0, 0, 0, d.rad);
		gr.addColorStop(0, `rgba(${c},${d.light ? 0.26 : 0.13})`); gr.addColorStop(1, `rgba(${c},0)`);
		q.fillStyle = gr; q.beginPath(); q.arc(0, 0, d.rad, 0, TWO_PI); q.fill(); q.restore();
	});
}
Object.assign(EST_FLOOR, {
	Playa: { base: SD.Paleta.Playa.arena, halo: 'rgba(96,62,28,.34)', seed: 17 },
	Nieve: { base: SD.Paleta.Nieve.nieve, halo: 'rgba(85,119,153,.5)', seed: 18 },
	Tejado: { base: SD.Paleta.Tejado.aux.lona, halo: 'rgba(90,64,36,.28)', seed: 19 },
});
Object.assign(EST_PAINT, {
	// Playa: arena de sarga (la trama la pone la tesela) con dunas suaves y los paños cosidos.
	Playa(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		sedeManchas(g, w, h, r, S, 16, '255,240,214', '150,104,52', 0.42);
		sedeCosturas(g, w, h, S, 'rgba(120,80,36,.10)', 'rgba(110,72,30,.3)');
	},
	// Nieve: edredón marfil con los paños cosidos en hilo denim. El disco de hielo se cose al final (sedeHielo).
	Nieve(g, w, h, S, r, P) {
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		sedeManchas(g, w, h, r, S, 14, '255,252,244', '176,170,160', 1);
		sedeCosturas(g, w, h, S, 'rgba(120,128,146,.12)', 'rgba(85,119,153,.3)');
	},
	// Tejado: lona cruda con costuras, remiendos (simétricos por un giro de 180°) y ojales de latón en el borde.
	Tejado(g, w, h, S, r, P, name) {
		const T = sedePal('Tejado');
		g.fillStyle = P.base; g.fillRect(0, 0, w, h);
		sedeManchas(g, w, h, r, S, 12, '255,246,226', '150,116,78', 0.6);
		sedeCosturas(g, w, h, S, 'rgba(120,90,55,.13)', 'rgba(110,80,48,.4)');
		const tones = [sedeMix(P.base, T.cobre, 0.16), sedeMix(P.base, T.pizarra, 0.18), sedeMix(P.base, '#ffffff', 0.3), sedeMix(P.base, T.ciruela, 0.1)];
		const patches = Array.from({ length: 5 }, (_, i) => ({ x: S(14) + r() * (w / 2 - S(28)), y: S(8) + r() * (h - S(16)), pw: S(4 + r() * 5), ph: S(3.5 + r() * 4), a: (r() - 0.5) * 0.4, c: tones[i % tones.length] }));
		estMirror(g, w, h, estSym(name), patches, (q, p) => {
			q.save(); q.translate(p.x, p.y); q.rotate(p.a);
			q.fillStyle = 'rgba(90,64,36,.15)'; q.fillRect(-p.pw / 2 + S(0.15), -p.ph / 2 + S(0.2), p.pw, p.ph);
			q.fillStyle = p.c; q.fillRect(-p.pw / 2, -p.ph / 2, p.pw, p.ph);
			estDash(q, 'rgba(110,80,48,.75)', S(0.16), [S(0.55), S(0.4)], (k) => k.rect(-p.pw / 2 + S(0.4), -p.ph / 2 + S(0.4), p.pw - S(0.8), p.ph - S(0.8)));
			q.restore();
		});
		const ring = (x, y) => { g.fillStyle = T.laton; g.beginPath(); g.arc(x, y, S(0.5), 0, TWO_PI); g.fill(); g.fillStyle = 'rgba(70,50,30,.75)'; g.beginPath(); g.arc(x, y, S(0.24), 0, TWO_PI); g.fill(); };
		for (let x = S(4); x < w - S(2); x += S(8)) { ring(x, S(1.6)); ring(w - x, h - S(1.6)); }
		for (let y = S(4); y < h - S(2); y += S(8)) { ring(S(1.6), y); ring(w - S(1.6), h - y); }
	},
});
// Nieve: el disco de hielo se cose encima de todo y, SOBRE él, el círculo de saque, la línea de medio campo y el botón
// del centro; el borde lleva un aro fino del color de Config.StadiumSkins.IceRim (denim), cuyo canto exterior es el radio
// con el que la simulación cambia la tracción. Los colores van compensados de la luz: se ven como en el documento.
function sedeHielo(v) {
	const tex = v.fieldMesh && v.fieldMesh.material.map, c = tex && tex.image, R0 = estIceRadius();
	if (!c || !c.getContext || R0 <= 0) return;
	const g = c.getContext('2d'), PPS = c.width / (2 * HL), S = (x) => x * PPS, cx = c.width / 2, cy = c.height / 2, R = S(R0), P = sedePal('Nieve'), rim = SKS.IceRim;
	g.save();
	g.beginPath(); g.arc(cx, cy, R, 0, TWO_PI); g.clip();
	const gr = g.createRadialGradient(cx - R * 0.3, cy - R * 0.3, 0, cx, cy, R);
	gr.addColorStop(0, sedeLuz('Nieve', sedeMix(P.hielo, '#ffffff', 0.22))); gr.addColorStop(1, sedeLuz('Nieve', P.hielo));
	g.fillStyle = gr; g.fillRect(cx - R, cy - R, 2 * R, 2 * R);
	g.lineCap = 'round'; // brillo del raso: reflejos largos y finos
	for (let k = 0; k < 4; k++) { g.strokeStyle = `rgba(255,255,255,${0.12 + (k % 2) * 0.06})`; g.lineWidth = S(0.5 + (k % 3) * 0.4); g.beginPath(); g.arc(cx - R * 0.55, cy - R * 0.7, R * (0.62 + k * 0.2), 0.15, 1.25); g.stroke(); }
	// Líneas del saque sobre el hielo: halo denim debajo (el hilo crema casi no destaca sobre el azul claro) y pespunte encima.
	const Rc = S(F.CenterCircleRadius), path = (q) => { q.moveTo(cx, cy - R); q.lineTo(cx, cy + R); q.moveTo(cx + Rc, cy); q.arc(cx, cy, Rc, 0, TWO_PI); };
	g.strokeStyle = sedeLuz('Nieve', sedeMix(P.denim, P.hielo, 0.25)); g.lineWidth = S(1.25); g.beginPath(); path(g); g.stroke();
	telaStitch(g, S, path);
	telaButton(g, cx, cy, S(TELA.Boton.r), BRAND.CremaHilo, TELA.Ocre);
	g.restore();
	g.strokeStyle = sedeLuz('Nieve', rim.color); g.lineWidth = S(rim.width); g.beginPath(); g.arc(cx, cy, R - S(rim.width) / 2, 0, TWO_PI); g.stroke();
	tex.needsUpdate = true;
}

// ── Gradas por módulos ────────────────────────────────────────────────────────────────────────────────────────────────
// Atlas de grada (una vuelta de u = un módulo). Filas del lienzo: A asiento, B frente, C extras de cada sede.
const SEDE_FILA = { A: [0, 192], B: [192, 352], C: [352, 512] };
const sedeV = (fila, t) => { const y = SEDE_FILA[fila], pad = 3; return 1 - (y[1] - pad - (y[1] - y[0] - 2 * pad) * t) / SD.Grada.atlas; }; // t = 0 abajo de la fila … 1 arriba
const sedeAtlas = (sede, draw) => estTex('gradaU17_' + sede, SD.Grada.atlas, SD.Grada.atlas, draw, [1, 1]);
function sedeCopo(g, x, y, rad, color, lw) { // copo de nieve bordado
	g.save(); g.translate(x, y); g.strokeStyle = color; g.lineWidth = lw || 4; g.lineCap = 'round';
	for (let k = 0; k < 6; k++) { g.rotate(Math.PI / 3); g.beginPath(); g.moveTo(0, 0); g.lineTo(0, -rad); g.moveTo(0, -rad * 0.55); g.lineTo(-rad * 0.24, -rad * 0.8); g.moveTo(0, -rad * 0.55); g.lineTo(rad * 0.24, -rad * 0.8); g.stroke(); }
	g.restore();
}
function sedeRedondo(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }
const SEDE_T = {
	// Playa: tarima de tablas, frente de listones con pasamanos y cinco lonas de hamaca (rayas de la paleta sobre crudo).
	gradaPlaya: () => sedeAtlas('Playa', (g, w) => {
		const P = sedePal('Playa'), r = lcg(301), [a0, a1] = SEDE_FILA.A, [b0, b1] = SEDE_FILA.B, [c0, c1] = SEDE_FILA.C, nb = 6, bh = (a1 - a0) / nb;
		for (let k = 0; k < nb; k++) {
			const y = a0 + k * bh;
			g.fillStyle = sedeMix(P.madera, k % 2 ? P.maderaClara : '#3a2010', k % 2 ? 0.3 : 0.1 + r() * 0.1); g.fillRect(0, y, w, bh);
			g.strokeStyle = 'rgba(50,26,10,.35)'; g.lineWidth = 1;
			for (let q = 0; q < 3; q++) { const yy = y + 5 + r() * (bh - 10); g.beginPath(); g.moveTo(0, yy); g.bezierCurveTo(w / 3, yy + 3, (2 * w) / 3, yy - 3, w, yy); g.stroke(); }
			g.fillStyle = 'rgba(30,14,6,.6)'; g.fillRect(0, y + bh - 2, w, 2);
			const jx = 20 + Math.floor(r() * (w - 40)); g.fillRect(jx, y, 2, bh);
			g.fillStyle = 'rgba(255,232,196,.6)'; for (const dx of [-7, 8]) for (const dy of [0.3, 0.7]) g.fillRect(jx + dx, y + bh * dy, 2, 2);
		}
		for (let x = 0; x < w; x += 16) { g.fillStyle = sedeMix(P.maderaClara, P.madera, 0.25 + r() * 0.5); g.fillRect(x, b0, 16, b1 - b0); g.fillStyle = 'rgba(30,14,6,.5)'; g.fillRect(x + 14, b0, 2, b1 - b0); }
		g.fillStyle = sedeMix(P.maderaClara, '#ffffff', 0.12); g.fillRect(0, b0, w, 14); g.fillStyle = 'rgba(30,14,6,.45)'; g.fillRect(0, b0 + 14, w, 2);
		const cols = [P.mar, P.sol, P.coral, P.menta, sedeMix(P.mar, '#1c3a5a', 0.45)], cw = w / cols.length;
		cols.forEach((col, k) => {
			const x = k * cw;
			for (let s = 0; s < 7; s++) { g.fillStyle = s % 2 ? P.crudo : col; g.fillRect(x + 7 + (s * (cw - 14)) / 7, c0, (cw - 14) / 7 + 1, c1 - c0); }
			const gr = g.createLinearGradient(0, c0, 0, c1); gr.addColorStop(0, 'rgba(255,255,255,.14)'); gr.addColorStop(0.6, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(40,20,0,.22)'); g.fillStyle = gr; g.fillRect(x, c0, cw, c1 - c0);
			g.fillStyle = P.madera; g.fillRect(x, c0, 7, c1 - c0); g.fillRect(x + cw - 7, c0, 7, c1 - c0); g.fillRect(x, c0, cw, 9);
			g.fillStyle = 'rgba(255,232,196,.35)'; g.fillRect(x + 2, c0, 2, c1 - c0); g.fillRect(x + cw - 5, c0, 2, c1 - c0);
		});
	}),
	// Nieve: edredón de cuatro cojines por módulo (denim, borrega, humo y marfil) con copos cosidos; el frente es el labio
	// del cojín sobre la base gris de punto; C es la espalda (punto gris).
	gradaNieve: () => sedeAtlas('Nieve', (g, w) => {
		const P = sedePal('Nieve'), cols = [P.denim, P.borrega, P.humo, P.nieve], cw = w / 4, [a0, a1] = SEDE_FILA.A, [b0, b1] = SEDE_FILA.B, [c0, c1] = SEDE_FILA.C, ah = a1 - a0, bh = b1 - b0;
		const ribs = (y0, y1, col) => { g.fillStyle = col; for (let x = 0; x < w; x += 8) g.fillRect(x + 6, y0, 2, y1 - y0); };
		g.fillStyle = P.gris; g.fillRect(0, b0, w, bh); ribs(b0, b1, 'rgba(40,50,70,.22)');
		g.fillStyle = sedeMix(P.gris, P.denim, 0.3); g.fillRect(0, c0, w, c1 - c0); ribs(c0, c1, 'rgba(30,40,60,.25)');
		cols.forEach((col, k) => {
			const x = k * cw, dark = k % 2 === 0;
			g.fillStyle = col; g.fillRect(x, a0, cw, ah);
			const gr = g.createRadialGradient(x + cw / 2, a0 + ah / 2, 6, x + cw / 2, a0 + ah / 2, cw * 0.8);
			gr.addColorStop(0, 'rgba(255,255,255,.3)'); gr.addColorStop(0.55, 'rgba(255,255,255,0)'); gr.addColorStop(1, 'rgba(30,45,75,.4)'); g.fillStyle = gr; g.fillRect(x, a0, cw, ah);
			estDash(g, dark ? 'rgba(254,240,222,.85)' : 'rgba(85,119,153,.7)', 2.5, [6, 5], (q) => q.rect(x + 9, a0 + 9, cw - 18, ah - 18));
			if (dark) sedeCopo(g, x + cw / 2, a0 + ah / 2, ah * 0.3, P.borrega, 4.5); else if (k === 1) sedeCopo(g, x + cw / 2, a0 + ah / 2, ah * 0.22, 'rgba(85,119,153,.6)', 3);
			g.fillStyle = 'rgba(30,45,75,.5)'; g.fillRect(x, a0, 2, ah); g.fillRect(x + cw - 2, a0, 2, ah);
			g.fillStyle = sedeMix(col, '#22304c', 0.2); sedeRedondo(g, x + 3, b0 - 12, cw - 6, bh * 0.45 + 12, 14); g.fill();
			g.fillStyle = 'rgba(255,255,255,.2)'; g.fillRect(x + 8, b0 + 3, cw - 16, 3);
		});
	}),
	// Tejado: banco de sastre (madera con cojines ciruela, pizarra y ocre, con su botón), frente de madera oscura con
	// tachuelas de latón y, en C, la marquesina plegada (pliegues de pizarra y faldón ciruela con vivo ámbar).
	gradaTejado: () => sedeAtlas('Tejado', (g, w) => {
		const P = sedePal('Tejado'), r = lcg(303), cw = w / 4, [a0, a1] = SEDE_FILA.A, [b0, b1] = SEDE_FILA.B, [c0, c1] = SEDE_FILA.C, ah = a1 - a0;
		g.fillStyle = P.madera; g.fillRect(0, a0, w, ah);
		for (let k = 0; k < 4; k++) { g.fillStyle = 'rgba(20,10,4,.4)'; g.fillRect(0, a0 + (k * ah) / 4, w, 2); g.strokeStyle = 'rgba(255,220,180,.1)'; g.lineWidth = 1; const yy = a0 + (k * ah) / 4 + 8 + r() * 28; g.beginPath(); g.moveTo(0, yy); g.bezierCurveTo(w / 3, yy + 4, (2 * w) / 3, yy - 4, w, yy); g.stroke(); }
		[P.ciruela, P.pizarra, P.ciruela, sedeMix(P.cobre, P.ambar, 0.35)].forEach((col, k) => {
			const x = k * cw + 10, y = a0 + 30, cwid = cw - 20, ch = ah - 50;
			g.fillStyle = 'rgba(0,0,0,.3)'; sedeRedondo(g, x + 3, y + 5, cwid, ch, 18); g.fill();
			g.fillStyle = col; sedeRedondo(g, x, y, cwid, ch, 18); g.fill();
			const gr = g.createRadialGradient(x + cwid / 2, y + ch / 2, 4, x + cwid / 2, y + ch / 2, cwid * 0.7); gr.addColorStop(0, 'rgba(255,255,255,.2)'); gr.addColorStop(0.6, 'rgba(255,255,255,0)'); gr.addColorStop(1, 'rgba(0,0,0,.3)'); g.fillStyle = gr; sedeRedondo(g, x, y, cwid, ch, 18); g.fill();
			g.strokeStyle = 'rgba(234,196,121,.55)'; g.lineWidth = 2; g.setLineDash([5, 4]); sedeRedondo(g, x + 6, y + 6, cwid - 12, ch - 12, 13); g.stroke(); g.setLineDash([]);
			telaButton(g, x + cwid / 2, y + ch / 2, 8, P.laton, P.maderaOscura);
		});
		g.fillStyle = P.maderaOscura; g.fillRect(0, b0, w, b1 - b0);
		for (let x = 0; x < w; x += 32) { g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(x, b0, 2, b1 - b0); g.fillStyle = 'rgba(255,220,180,.07)'; g.fillRect(x + 2, b0, 12, b1 - b0); g.fillStyle = P.laton; g.beginPath(); g.arc(x + 16, b0 + 22, 3.2, 0, TWO_PI); g.fill(); }
		g.fillStyle = sedeMix(P.madera, P.cobre, 0.4); g.fillRect(0, b0, w, 11);
		const ph = c1 - c0, fold = w / 16, hem = ph * 0.22;
		for (let i = 0; i < 16; i++) { const gr = g.createLinearGradient(i * fold, 0, (i + 1) * fold, 0), a = sedeMix(P.pizarra, '#ffffff', 0.2), b = sedeMix(P.pizarra, '#000000', 0.3); gr.addColorStop(0, i % 2 ? a : b); gr.addColorStop(1, i % 2 ? b : a); g.fillStyle = gr; g.fillRect(i * fold, c0, fold + 1, ph - hem); }
		g.fillStyle = P.ciruela; g.fillRect(0, c1 - hem, w, hem);
		for (let i = 0; i < 16; i++) { g.fillStyle = sedeMix(P.ciruela, '#000000', 0.25); g.beginPath(); g.arc((i + 0.5) * fold, c1 - hem, fold * 0.5, 0, Math.PI); g.fill(); }
		g.fillStyle = P.ambar; g.fillRect(0, c1 - hem - 3, w, 3);
	}),
	// Tejado: arquería del taller (dos ventanas de arco por módulo): paño ámbar encendido tras los montantes, moldura de
	// madera y montantes radiales en el arco. Va sin luz (se ve encendida de noche).
	arcada: () => estTex('arcadaU17', 512, 256, (g, w, h) => {
		const P = sedePal('Tejado');
		g.fillStyle = sedeMix(P.maderaOscura, P.ciruela, 0.25); g.fillRect(0, 0, w, h);
		for (let y = 0; y < h; y += 16) { g.fillStyle = 'rgba(0,0,0,.18)'; g.fillRect(0, y, w, 2); }
		g.fillStyle = P.pizarra; g.fillRect(0, 0, w, 20); g.fillStyle = sedeMix(P.pizarra, '#000000', 0.35); g.fillRect(0, 20, w, 4);
		for (let k = 0; k < 2; k++) {
			const cx = (k + 0.5) * (w / 2), ww = 150, top = 104, bot = h - 22, rad = ww / 2;
			const gr = g.createRadialGradient(cx, top + 30, 8, cx, top + 30, 150); gr.addColorStop(0, sedeMix(P.ambar, '#ffffff', 0.35)); gr.addColorStop(0.6, P.ambar); gr.addColorStop(1, sedeMix(P.ambar, P.cobre, 0.6));
			g.fillStyle = gr; g.beginPath(); g.moveTo(cx - rad, bot); g.lineTo(cx - rad, top); g.arc(cx, top, rad, Math.PI, 0); g.lineTo(cx + rad, bot); g.closePath(); g.fill();
			g.strokeStyle = P.maderaOscura; g.lineWidth = 5; g.beginPath();
			for (const f of [-1 / 3, 1 / 3]) { g.moveTo(cx + f * rad, top); g.lineTo(cx + f * rad, bot); }
			g.moveTo(cx - rad, (top + bot) / 2); g.lineTo(cx + rad, (top + bot) / 2); g.moveTo(cx - rad, top); g.lineTo(cx + rad, top);
			for (let a = 1; a < 6; a++) { const an = Math.PI + (a * Math.PI) / 6; g.moveTo(cx, top); g.lineTo(cx + Math.cos(an) * rad, top + Math.sin(an) * rad); }
			g.stroke();
			g.strokeStyle = P.cobre; g.lineWidth = 9; g.beginPath(); g.moveTo(cx - rad, bot); g.lineTo(cx - rad, top); g.arc(cx, top, rad, Math.PI, 0); g.lineTo(cx + rad, bot); g.stroke();
			g.fillStyle = P.cobre; g.fillRect(cx - rad - 10, bot - 2, ww + 20, 9);
		}
		g.fillStyle = sedeMix(P.maderaOscura, '#000000', 0.3); g.fillRect(0, 0, 8, h); g.fillRect(w / 2 - 6, 24, 12, h); g.fillRect(w - 8, 0, 8, h);
	}, [1, 1]),
	// Tejado: marcador de botón (tablero ciruela con vivo ámbar, laurel y el botón de cobre cosido con hilo en cruz).
	marcador: () => estTex('marcadorU17', 512, 160, (g, w, h) => {
		const P = sedePal('Tejado');
		g.fillStyle = P.ciruela; g.fillRect(0, 0, w, h);
		estDash(g, P.ambar, 4, [10, 7], (q) => q.rect(10, 10, w - 20, h - 20));
		for (const sx of [-1, 1]) {
			g.fillStyle = sedeMix(P.ambar, '#ffffff', 0.25); sedeRedondo(g, w / 2 + sx * 170 - 55, 34, 110, h - 68, 10); g.fill();
			g.strokeStyle = P.maderaOscura; g.lineWidth = 4; sedeRedondo(g, w / 2 + sx * 170 - 55, 34, 110, h - 68, 10); g.stroke();
			g.strokeStyle = P.ambar; g.lineWidth = 5; g.lineCap = 'round';
			for (let k = 0; k < 6; k++) { const a = Math.PI / 2 + sx * (0.5 + k * 0.2), rr = 64; g.beginPath(); g.moveTo(w / 2 + Math.cos(a) * rr, h / 2 + Math.sin(a) * rr); g.lineTo(w / 2 + Math.cos(a + sx * 0.14) * (rr + 13), h / 2 + Math.sin(a + sx * 0.14) * (rr + 13)); g.stroke(); }
		}
		telaButton(g, w / 2, h / 2, 50, P.cobre, P.ambar);
	}),
	// Playa: sombrilla de ocho gajos (crudo, mostaza, verde mar y coral alternos; el remate va aparte, de cobre).
	gajos: () => estTex('gajosU17', 256, 32, (g, w, h) => {
		const P = sedePal('Playa'), cols = [P.crudo, P.sol, P.crudo, P.mar, P.crudo, P.coral, P.crudo, P.menta], n = cols.length;
		cols.forEach((c, i) => { g.fillStyle = c; g.fillRect((i * w) / n, 0, w / n + 1, h); g.fillStyle = 'rgba(60,40,20,.25)'; g.fillRect((i * w) / n, 0, 1.5, h); });
		g.fillStyle = 'rgba(255,255,255,.18)'; g.fillRect(0, h - 5, w, 2);
	}, [1, 1]),
	// Playa: guirnalda de banderines (triángulos de la paleta colgados de un cordón; el resto es transparente).
	banderolas: () => estTex('banderolasU17', 256, 32, (g, w, h) => {
		const P = sedePal('Playa'), cols = [P.coral, P.sol, P.mar, P.crudo, P.menta, P.sol, P.coral, P.mar], n = cols.length;
		g.clearRect(0, 0, w, h); g.fillStyle = P.crudo; g.fillRect(0, 0, w, 4);
		cols.forEach((c, i) => { g.fillStyle = c; g.beginPath(); g.moveTo((i * w) / n + 3, 3); g.lineTo(((i + 1) * w) / n - 3, 3); g.lineTo(((i + 0.5) * w) / n, h - 2); g.closePath(); g.fill(); });
	}, [1, 1]),
	// Playa: cuerpo de la torre (punto crudo con dos bandas cosidas de mar) y flotador (gajos sol y crudo en relieve). Las
	// torres están dentro del campo: el coral del documento (#B95346) queda a ΔE 16 de Tomate oscuro y, en bandas
	// horizontales sobre crudo, recuerda a sus «Rayas» (auditoría U-17); se usa el mar y el sol de la misma paleta.
	torre: () => estTex('torreU17', 128, 128, (g, w, h) => {
		const P = sedePal('Playa');
		estKnit(P.crudo, 'rgba(150,120,80,.3)', 'rgba(255,255,255,.35)', 8, 8)(g, w, h);
		for (const y of [h * 0.18, h * 0.66]) { g.fillStyle = P.mar; g.fillRect(0, y, w, h * 0.13); estDash(g, P.crudo, 2, [6, 5], (q) => { q.moveTo(0, y + 3); q.lineTo(w, y + 3); q.moveTo(0, y + h * 0.13 - 3); q.lineTo(w, y + h * 0.13 - 3); }); }
	}, [3, 1]),
	flotador: () => estTex('flotadorU17', 256, 64, (g, w, h) => {
		const P = sedePal('Playa');
		for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? P.crudo : P.sol; g.fillRect((i * w) / 8, 0, w / 8 + 1, h); g.fillStyle = 'rgba(60,30,20,.3)'; g.fillRect((i * w) / 8, 0, 2, h); }
		for (const y of [8, h - 8]) estDash(g, 'rgba(255,255,255,.8)', 2, [6, 5], (q) => { q.moveTo(0, y); q.lineTo(w, y); });
	}),
	// Playa: palmera textil (tronco de anillas cosidas; hoja con nervio pespunteado, se tiñe por copia).
	tronco: () => estTex('troncoU17', 64, 128, (g, w, h) => {
		const P = sedePal('Playa');
		for (let y = 0, i = 0; y < h; y += 16, i++) { g.fillStyle = i % 2 ? sedeMix(P.arena, P.madera, 0.45) : sedeMix(P.sol, P.madera, 0.3); g.fillRect(0, y, w, 16); g.fillStyle = 'rgba(50,30,10,.4)'; g.fillRect(0, y + 14, w, 2); estDash(g, 'rgba(255,240,210,.5)', 1.5, [4, 4], (q) => { q.moveTo(0, y + 4); q.lineTo(w, y + 4); }); }
	}, [2, 1]),
	hoja: () => estTex('hojaU17', 64, 128, (g, w, h) => {
		g.fillStyle = '#ffffff'; g.fillRect(0, 0, w, h);
		g.strokeStyle = 'rgba(0,40,40,.3)'; g.lineWidth = 2; for (let y = 6; y < h; y += 12) { g.beginPath(); g.moveTo(w / 2, y + 8); g.lineTo(2, y - 4); g.moveTo(w / 2, y + 8); g.lineTo(w - 2, y - 4); g.stroke(); }
		estDash(g, 'rgba(255,255,240,.9)', 3, [7, 5], (q) => { q.moveTo(w / 2, 0); q.lineTo(w / 2, h); });
	}),
	// Playa: caseta de rayas (el tejado se tiñe por copia).
	caseta: () => estTex('casetaU17', 64, 64, (g, w, h) => { const P = sedePal('Playa'); for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? P.crudo : sedeMix(P.crudo, P.arena, 0.6); g.fillRect((i * w) / 8, 0, w / 8, h); } g.fillStyle = 'rgba(60,40,20,.55)'; g.fillRect(w * 0.38, h * 0.45, w * 0.24, h * 0.55); }),
	// Nieve: punto (crema, denim, humo) y paños de montaña (cuñas de dos tonos con la cumbre nevada en zigzag).
	punto: (key, base, line, hi, rep) => EST_T.knit('u17' + key, base, line, hi, rep),
	monte: (key, a, b, cap) => estTex('monteU17_' + key, 256, 128, (g, w, h) => {
		for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? a : b; g.fillRect((i * w) / 8, 0, w / 8 + 1, h); estDash(g, 'rgba(255,250,240,.45)', 1.5, [5, 5], (q) => { q.moveTo((i * w) / 8 + 1, 0); q.lineTo((i * w) / 8 + 1, h); }); }
		g.fillStyle = cap; g.beginPath(); g.moveTo(0, 0);
		for (let i = 0; i <= 16; i++) g.lineTo((i * w) / 16, h * (i % 2 ? 0.44 : 0.3));
		g.lineTo(w, 0); g.closePath(); g.fill();
	}),
	// Tejado: ventanas pequeñas de la ciudad (ocho por tesela; encendidas dos de cada cinco, en ámbar apagado: menos
	// contraste que las del taller) y pizarra de la azotea. La celda de abajo a la izquierda no lleva ventana (tejados).
	ciudad: (key, wall, lit, dim, seed) => estTex('ciudadU17_' + key, 256, 256, (g, w, h) => {
		const r = lcg(seed), n = SD.Ciudad.celdas, cw = w / n;
		g.fillStyle = wall; g.fillRect(0, 0, w, h);
		for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) { if (i === 0 && j === n - 1) continue; g.fillStyle = r() < SD.Ciudad.encendidas ? lit : dim; g.fillRect(i * cw + cw * 0.3, j * cw + cw * 0.24, cw * 0.38, cw * 0.5); }
	}, [1, 1]),
	pizarra: () => estTex('pizarraU17', 256, 256, (g, w, h) => {
		const P = sedePal('Tejado'), r = lcg(307), rh = 32, tw = 64;
		g.fillStyle = sedeMix(P.pizarra, '#000000', 0.5); g.fillRect(0, 0, w, h);
		for (let y = 0, j = 0; y < h; y += rh, j++) for (let x = -tw; x < w; x += tw) { const xx = x + (j % 2) * (tw / 2); g.fillStyle = sedeMix(P.pizarra, r() < 0.5 ? P.noche : '#2a2630', 0.25 + r() * 0.3); g.fillRect(xx, y, tw - 2, rh - 2); g.fillStyle = 'rgba(255,255,255,.05)'; g.fillRect(xx, y, tw - 2, 3); }
	}),
	// Marcas sobre el tapiz: chorro (carril con flechas de pespunte), diana (aros concéntricos) y espuma (festón).
	chorro: () => estTex('chorroU17', 64, 128, (g, w, h) => {
		g.clearRect(0, 0, w, h); g.fillStyle = 'rgba(255,255,255,.35)'; g.fillRect(0, 0, w, h);
		g.fillStyle = '#ffffff'; g.fillRect(0, 0, 5, h); g.fillRect(w - 5, 0, 5, h);
		g.strokeStyle = '#ffffff'; g.lineWidth = 7; g.lineCap = 'round'; g.lineJoin = 'round';
		for (const y of [h * 0.3, h * 0.8]) { g.beginPath(); g.moveTo(w * 0.24, y + 14); g.lineTo(w / 2, y - 14); g.lineTo(w * 0.76, y + 14); g.stroke(); }
	}, [1, 1]),
	diana: () => estTex('dianaU17', 128, 128, (g, w, h) => {
		g.clearRect(0, 0, w, h); const c = w / 2;
		g.fillStyle = 'rgba(255,255,255,.3)'; g.beginPath(); g.arc(c, c, c - 1, 0, TWO_PI); g.fill();
		g.strokeStyle = '#ffffff'; g.lineWidth = 9; g.beginPath(); g.arc(c, c, c - 6, 0, TWO_PI); g.stroke();
		g.lineWidth = 5; g.setLineDash([9, 7]); g.beginPath(); g.arc(c, c, c * 0.55, 0, TWO_PI); g.stroke(); g.setLineDash([]);
		g.fillStyle = '#ffffff'; g.beginPath(); g.arc(c, c, c * 0.2, 0, TWO_PI); g.fill();
	}),
	espuma: () => estTex('espumaU17', 64, 64, (g, w, h) => {
		g.clearRect(0, 0, w, h); g.fillStyle = '#ffffff'; g.fillRect(0, 0, w, h * 0.55);
		for (let i = 0; i < 4; i++) { g.beginPath(); g.arc((i + 0.5) * (w / 4), h * 0.55, w / 8, 0, Math.PI); g.fill(); }
		g.fillStyle = 'rgba(255,255,255,.4)'; g.fillRect(0, h * 0.55, w, h * 0.45);
	}, [1, 1]),
};

// Módulo de grada (16 studs de largo; x a lo largo, z hacia fuera desde el frente, y arriba): escalones de `n` niveles con
// las mismas medidas que el público. o = { salto, mullido, espalda, hamacas, marquesina }.
function sedeModuloGeo(n, o) {
	const Gd = SD.Grada, L = SKS.ModuleLength, hx = L / 2, M = sedeMalla(), D = n * Gd.fondo, lip = o.mullido ? 0.35 : 0, dome = o.mullido ? 0.3 : 0;
	let y0 = 0;
	for (let i = 0; i < n; i++) {
		// El asiento queda `hunde` studs por debajo de los pies del público (el cojín, además, su abombado): así ningún
		// aficionado atraviesa la tela y no hay cortes entre piezas casi paralelas.
		const d0 = i * Gd.fondo, d1 = d0 + Gd.fondo, yp = Gd.alto0 + i * Gd.sube, y1 = yp - Gd.hunde - dome, u0 = (o.salto || 0) * i, u1 = u0 + 1, df = d0 - lip;
		M.quad([hx, y0, d0], [-hx, y0, d0], [-hx, y1, df], [hx, y1, df], [u1, sedeV('B', Math.max(0, 1 - (y1 - y0) / Gd.alto0)), u0, sedeV('B', 1)]); // frente
		if (dome) { // asiento abombado (cojín): sube hasta el centro y vuelve a bajar
			const dm = (d0 + d1) / 2;
			M.quad([-hx, y1 + dome, dm], [hx, y1 + dome, dm], [hx, y1, df], [-hx, y1, df], [u0, sedeV('A', 0.5), u1, sedeV('A', 0)]);
			M.quad([-hx, y1, d1], [hx, y1, d1], [hx, y1 + dome, dm], [-hx, y1 + dome, dm], [u0, sedeV('A', 1), u1, sedeV('A', 0.5)]);
		} else M.quad([-hx, y1, d1], [hx, y1, d1], [hx, y1, d0], [-hx, y1, d0], [u0, sedeV('A', 1), u1, sedeV('A', 0)]);
		if (o.hamacas) { // Playa: fila de hamacas (lona tumbada hacia atrás) detrás de los aficionados de este nivel
			const H = SD.Hamaca, step = L / H.porModulo, zb = d0 + H.pie, yb = yp + 0.25;
			for (let k = 0; k < H.porModulo; k++) {
				const xc = -hx + (k + 0.5) * step, j = (k + 2 * i) % 5, e = 0.004;
				M.quad([xc + H.ancho / 2, yb, zb], [xc - H.ancho / 2, yb, zb], [xc - H.ancho / 2, yb + H.alto, zb + H.cae], [xc + H.ancho / 2, yb + H.alto, zb + H.cae], [(j + 1) / 5 - e, sedeV('C', 0), j / 5 + e, sedeV('C', 1)]);
			}
		}
		y0 = y1;
	}
	if (o.espalda) M.quad([-hx, 0, D], [hx, 0, D], [hx, y0, D], [-hx, y0, D], [0, sedeV(o.espalda, 0), 1, sedeV(o.espalda, o.espalda === 'B' ? 0.88 : 1)]);
	if (o.marquesina) { // Tejado: toldo plegado sobre la última fila, con su faldón y un pie derecho de madera
		const Q = SD.Marquesina, yb = y0 + Q.alto, yf = yb - Q.cae, dfr = D - Q.vuelo, p = 0.28, dp = D - 0.6;
		M.quad([hx, yf, dfr], [-hx, yf, dfr], [-hx, yb, D], [hx, yb, D], [1, sedeV('C', 0.25), 0, sedeV('C', 1)]);
		M.quad([hx, yf - Q.faldon, dfr], [-hx, yf - Q.faldon, dfr], [-hx, yf, dfr], [hx, yf, dfr], [1, sedeV('C', 0), 0, sedeV('C', 0.2)]);
		const uv = [0.02, sedeV('B', 0.1), 0.05, sedeV('B', 0.8)];
		M.quad([p, y0, dp], [-p, y0, dp], [-p, yb - 0.2, dp], [p, yb - 0.2, dp], uv).quad([0, y0, dp - p], [0, y0, dp + p], [0, yb - 0.2, dp + p], [0, yb - 0.2, dp - p], uv); // dos tablas en cruz
	}
	return M.geo();
}
// Monta las gradas de la sede por módulos repetidos (nunca estirados): bandas y fondos, con sus tapas laterales. Las gradas
// lisas de buildCrowd se ocultan (como HideNative.Gradas en Roblox): el público sigue en sus asientos.
function sedeGradas(K, v, sede, tex, o) {
	const Gd = SD.Grada, L = SKS.ModuleLength, G = K.Gradas, mat = estLam('#ffffff', { map: tex, side: THREE.DoubleSide });
	const nB = Math.ceil((2 * HL + 2 * Gd.margen) / L), nF = SEDE.repeatCount(2 * HW, L)[0], o3 = new THREE.Object3D(), out = [];
	const mk = (kind, niveles, count, eje, opts, place) => {
		const im = new THREE.InstancedMesh(sedeModuloGeo(niveles, opts), mat, count * 2);
		let i = 0;
		for (const s of [-1, 1]) for (let k = 0; k < count; k++) { o3.position.set(0, 0, 0); o3.rotation.set(0, 0, 0); place(o3, s, (k - (count - 1) / 2) * L); o3.updateMatrix(); im.setMatrixAt(i++, o3.matrix); }
		im.instanceMatrix.needsUpdate = true; im.name = `PH_${sede}_Grada_${kind}`; im.frustumCulled = false;
		im.userData.modulo = { eje, largo: L, sector: kind.toLowerCase() };
		G.add(im); out.push({ sector: kind.toLowerCase(), modulo: L, copias: count, paso: L, estirado: 1, largo: count * L });
	};
	mk('Banda', Gd.niveles[0], nB, 'x', o.banda, (q, sz, x) => { q.position.set(sz * x, 0, sz * (HW + Gd.frente[0])); q.rotation.y = sz > 0 ? 0 : Math.PI; });
	mk('Fondo', Gd.niveles[1], nF, 'z', o.fondo, (q, sx, z) => { q.position.set(sx * (HL + Gd.frente[1]), 0, -sx * z); q.rotation.y = sx > 0 ? Math.PI / 2 : -Math.PI / 2; });
	// Tapas: el perfil de la escalera en los dos extremos de cada grada.
	const cap = (niveles) => { const s = new THREE.Shape(); s.moveTo(0, 0); let y = 0; for (let i = 0; i < niveles; i++) { y = Gd.alto0 + i * Gd.sube; s.lineTo(i * Gd.fondo, y); s.lineTo((i + 1) * Gd.fondo, y); } s.lineTo(niveles * Gd.fondo, 0); s.closePath(); return new THREE.ShapeGeometry(s); };
	const capMat = estLam(o.tapa, { side: THREE.DoubleSide }), hb = (nB * L) / 2, hf = (nF * L) / 2;
	estAssemble(G, sede + '_Grada', [-1, 1].flatMap((sz) => [-1, 1].map((e) => ({ x: e * hb, z: sz * (HW + Gd.frente[0]), ry: sz > 0 ? -Math.PI / 2 : Math.PI / 2 }))), [{ name: 'TapaBanda', geo: cap(Gd.niveles[0]), mat: capMat }]);
	estAssemble(G, sede + '_Grada', [-1, 1].flatMap((sx) => [-1, 1].map((e) => ({ x: sx * (HL + Gd.frente[1]), z: e * hf, ry: sx > 0 ? 0 : Math.PI }))), [{ name: 'TapaFondo', geo: cap(Gd.niveles[1]), mat: capMat }]);
	// Gradas lisas nativas: fuera (la piel trae las suyas). Quedan los focos de las esquinas.
	let hidden = 0;
	if (v.gradaNativa) for (const b of v.gradaNativa.children) { const p = b.isMesh && b.geometry.type === 'BoxGeometry' && b.geometry.parameters; if (p && (p.width > 60 || p.depth > 60)) { b.visible = false; hidden++; } }
	return { modulos: out, nB, nF, hb, hf, nativasOcultas: hidden };
}
// Anclas de un accesorio por módulo de banda (y uno cada `cada` módulos en los fondos), en lo alto de la última fila.
function sedeSobreGradas(st, cada) {
	const Gd = SD.Grada, L = SKS.ModuleLength, out = [], Hb = Gd.alto0 + (Gd.niveles[0] - 1) * Gd.sube, Hf = Gd.alto0 + (Gd.niveles[1] - 1) * Gd.sube;
	for (const sz of [-1, 1]) for (let k = 0; k < st.nB; k++) out.push({ x: (k - (st.nB - 1) / 2) * L, y: Hb, z: sz * (HW + Gd.frente[0] + Gd.niveles[0] * Gd.fondo - 1.6), ry: sz > 0 ? 0 : Math.PI, banda: true });
	if (cada) for (const sx of [-1, 1]) for (let k = 0; k < st.nF; k += cada) out.push({ x: sx * (HL + Gd.frente[1] + Gd.niveles[1] * Gd.fondo - 1.6), y: Hf, z: (k - (st.nF - 1) / 2) * L, ry: sx > 0 ? Math.PI / 2 : -Math.PI / 2 });
	return out;
}
// Cajas fundidas en una sola malla con las coordenadas de textura en studs (las ventanas no se estiran con el edificio).
function sedeCajasGeo(list, tile, sinTejado) {
	const M = sedeMalla(), e = 0.08 / SD.Ciudad.celdas; // el tejado apunta a la celda sin ventana de la tesela
	for (const b of list) {
		const x0 = b.x - b.w / 2, x1 = b.x + b.w / 2, z0 = b.z - b.d / 2, z1 = b.z + b.d / 2, h = b.h, u = (Math.abs(b.x) * 0.37 + Math.abs(b.z) * 0.11) % 1, vt = h / tile;
		M.quad([x0, 0, z1], [x1, 0, z1], [x1, h, z1], [x0, h, z1], [u, 0, u + b.w / tile, vt]).quad([x1, 0, z0], [x0, 0, z0], [x0, h, z0], [x1, h, z0], [u, 0, u + b.w / tile, vt]);
		M.quad([x1, 0, z1], [x1, 0, z0], [x1, h, z0], [x1, h, z1], [u, 0, u + b.d / tile, vt]).quad([x0, 0, z0], [x0, 0, z1], [x0, h, z1], [x0, h, z0], [u, 0, u + b.d / tile, vt]);
		if (!sinTejado) M.quad([x0, h, z1], [x1, h, z1], [x1, h, z0], [x0, h, z0], [e, e, e + 0.001, e + 0.001]);
	}
	return M.geo();
}

// ── Animados (en reposo): ola de cordón de Playa y fuelles del Tejado. El ambiente (más abajo) les da la pose ──
// Cordón de la cresta: lomo ondulado que va SOBRE la pared de la banda (el borde del campo no se mueve). Un tramo por
// sector de Config.StadiumSkins.Template.length studs: en canchas grandes la ola se repite, no se estira.
function sedeCrestaGeo(len) {
	const Cr = SD.Cresta, n = Math.max(2, Math.round(len / Cr.tramo)), M = sedeMalla(), hw = Cr.ancho / 2, lam = SKS.ModuleLength;
	const prof = (x) => { const hgt = Cr.base + Cr.onda * Math.sin((x / lam) * TWO_PI); return [[-hw, 0], [-hw * 0.55, hgt], [hw * 0.55, hgt * 0.86], [hw, 0]]; };
	for (let i = 0; i < n; i++) {
		const xa = -len / 2 + (len * i) / n, xb = -len / 2 + (len * (i + 1)) / n, A = prof(xa), B = prof(xb), ua = xa / lam, ub = xb / lam;
		for (let j = 0; j < 3; j++) M.quad([xa, A[j + 1][1], A[j + 1][0]], [xb, B[j + 1][1], B[j + 1][0]], [xb, B[j][1], B[j][0]], [xa, A[j][1], A[j][0]], [ua, 1 - (j + 1) / 3, ub, 1 - j / 3]);
	}
	return M.geo();
}
function sedeOla(K) {
	const P = sedePal('Playa'), el = (C.Stadiums.Playa.elements || []).find((e) => e.kind === 'Ola'), nodos = [], marcas = [];
	if (!el) return { nodos, marcas };
	const [count, pitch] = SEDE.repeatCount(2 * HL, SKS.Template.length), Cr = SD.Cresta, T = TELA.Pared.grosor;
	const cord = estLam('#ffffff', { map: EST_T.wave(sedeMix(P.menta, '#ffffff', 0.55), P.menta, P.mar), side: THREE.DoubleSide }), geo = sedeCrestaGeo(pitch);
	const strip = new THREE.PlaneGeometry(pitch, el.bandWidth); estUV(strip, pitch / 4, 1); // festón de espuma cada 4 studs
	// Las dos bandas comparten pose: una sola espuma (con movimiento) y una sola franja lisa y oscura (sin movimiento).
	const PO = SKS.Presentation, mats = { espuma: sedeMarca({ color: PO.Ola.foam, map: SEDE_T.espuma(), opacity: 0 }), quieto: sedeMarca({ color: PO.Static.color, opacity: 0 }) };
	for (const [lado, sz] of [[SKS.NodeSides[0], -1], [SKS.NodeSides[1], 1]]) {
		const objs = [];
		for (let k = 0; k < count; k++) {
			const x = (k - (count - 1) / 2) * pitch, g = new THREE.Group();
			g.name = `${SKS.AnimatedPrefixes.Ola}${lado}_${k + 1}`;
			const crest = new THREE.Mesh(geo, cord); crest.name = 'PH_Playa_Cresta'; crest.rotation.y = sz > 0 ? 0 : Math.PI; crest.position.set(x, F.WallHeight - Cr.hundida, sz * (HW + T / 2)); g.add(crest);
			// Franja de espuma sobre la banda de ocho studs (en reposo no se ve): el festón mira hacia el centro del campo.
			const foam = new THREE.Mesh(strip, mats.espuma); foam.name = 'PH_Playa_' + SKS.NodeParts.foam; foam.rotation.set(-Math.PI / 2, 0, sz > 0 ? 0 : Math.PI); foam.position.set(x, SKS.Lift.marker, sz * (HW - el.bandWidth / 2)); foam.visible = false; g.add(foam);
			K.Animados.add(g); objs.push(g);
			nodos.push({ tipo: 'Ola', nombre: g.name, cresta: crest, y0: crest.position.y, espuma: foam });
		}
		marcas.push({ nombre: SKS.AnimatedPrefixes.Ola + lado, objs });
	}
	return { nodos, marcas, mats, sectores: count, paso: pitch };
}
// Fuelle en acordeón sobre su zócalo, en el origen de cada cañón de Config.Stadiums.Tejado y apuntando a su diana; el
// chorro (ancho jetWidth) y la diana (radio landingRadius) son mallas: se ven con las partículas apagadas.
function sedeFuelles(K) {
	const P = sedePal('Tejado'), FU = SKS.Presentation.Fuelle, size = FU.size, nodos = [], marcas = [], folds = 6, rad = size * 0.42;
	const bellows = new THREE.CylinderGeometry(rad, rad, 1, 10, folds * 2, true), bp = bellows.attributes.position, col = [], cA = new THREE.Color(FU.body), cB = new THREE.Color(sedeMix(P.pizarra, '#000000', 0.35));
	for (let i = 0; i < bp.count; i++) { const k = Math.round((bp.getY(i) + 0.5) * folds * 2), inn = k % 2 === 1; if (inn) { bp.setX(i, bp.getX(i) * 0.74); bp.setZ(i, bp.getZ(i) * 0.74); } const c = inn ? cB : cA; col.push(c.r, c.g, c.b); }
	bellows.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); bellows.rotateX(Math.PI / 2); bellows.translate(0, 0, 0.5); bellows.computeVertexNormals(); // eje +z, de 0 a 1
	const wood = estLam(sedeMix(P.madera, FU.rim, 0.35)), rimMat = estPhong(FU.rim, { shininess: 50, specular: '#ffd9a8' }), y0 = 1 + rad;
	// Los dos fuelles comparten pose: una sola boquilla, un solo chorro y una sola diana (materiales compartidos).
	const glowMat = new THREE.MeshBasicMaterial({ color: sedeMix(P.maderaOscura, '#000000', 0.3), side: THREE.DoubleSide });
	const jetMat = sedeMarca({ color: FU.warn, map: SEDE_T.chorro(), opacity: SD.Chorro.reposo }), dMat = sedeMarca({ color: FU.warn, map: SEDE_T.diana(), opacity: SD.Chorro.diana });
	const mats = { brillo: glowMat, apagado: glowMat.color.clone(), encendido: new THREE.Color(FU.warn), chorro: jetMat, diana: dMat };
	for (const c of Stadium.cannons('Tejado')) {
		const g = new THREE.Group(); g.name = SKS.AnimatedPrefixes.Fuelle + c.id; g.position.set(c.origin.x, 0, c.origin.z); g.rotation.y = Math.atan2(c.dir.x, c.dir.z);
		// Zócalo fijo centrado en el cañón; la culata va en su canto trasero y los pliegues crecen desde ella hacia la diana.
		const base = new THREE.Mesh(new THREE.BoxGeometry(size, 1, size), wood); base.name = 'PH_Tejado_' + SKS.NodeParts.fixed; base.position.set(0, 0.5, 0); g.add(base);
		const eje = new THREE.Group(); eje.position.set(0, y0, -size / 2); g.add(eje);
		const plate = new THREE.Mesh(new THREE.CylinderGeometry(rad * 1.12, rad * 1.12, 0.5, 14), wood); plate.name = 'PH_Tejado_Culata'; plate.rotation.x = Math.PI / 2; plate.position.z = 0.1; eje.add(plate);
		const body = new THREE.Mesh(bellows, estLam('#ffffff', { vertexColors: true, side: THREE.DoubleSide, emissive: FU.body, emissiveIntensity: 0.22 })); body.name = 'PH_Tejado_Pliegues'; body.scale.z = size; eje.add(body);
		const boca = new THREE.Group(); boca.position.z = size;
		const ring = new THREE.Mesh(new THREE.TorusGeometry(rad * 1.02, 0.42, 5, 12), rimMat); ring.name = 'PH_Tejado_Aro'; boca.add(ring);
		const tube = new THREE.Mesh(new THREE.CylinderGeometry(rad * 0.62, rad * 0.78, 0.9, 14, 1, true), estPhong(FU.rim, { side: THREE.DoubleSide, shininess: 50 })); tube.name = 'PH_Tejado_Tobera'; tube.rotation.x = Math.PI / 2; tube.position.z = 0.55; boca.add(tube);
		const glow = new THREE.Mesh(new THREE.CircleGeometry(rad * 0.76, 16), glowMat); glow.name = 'PH_Tejado_' + SKS.NodeParts.glow; glow.position.z = 0.6; boca.add(glow);
		eje.add(boca);
		sedeSombra([base, body]);
		K.Animados.add(g);
		// Chorro y diana sobre el tapiz.
		const len = c.length - c.landingRadius, yaw = Math.atan2(c.dir.x, c.dir.z), jg = new THREE.PlaneGeometry(c.width, len); estUV(jg, 1, len / 12);
		const jet = new THREE.Mesh(jg, jetMat);
		jet.name = 'PH_Tejado_Chorro_' + c.id; jet.rotation.set(-Math.PI / 2, yaw, 0, 'YXZ'); jet.position.set(c.origin.x + (c.dir.x * len) / 2, SKS.Lift.marker, c.origin.z + (c.dir.z * len) / 2); K.Animados.add(jet);
		const diana = new THREE.Mesh(new THREE.CircleGeometry(c.landingRadius, 32), dMat);
		diana.name = 'PH_Tejado_Diana_' + c.id; diana.rotation.x = -Math.PI / 2; diana.position.set(c.target.x, SKS.Lift.marker, c.target.z); K.Animados.add(diana);
		nodos.push({ tipo: 'Fuelle', nombre: g.name, cuerpo: body, boca, largo: size });
		marcas.push({ nombre: g.name, objs: [g] }, { nombre: 'Chorro_' + c.id, objs: [jet] }, { nombre: 'Diana_' + c.id, objs: [diana] });
	}
	return { nodos, marcas, mats };
}

// ── Las tres sedes ────────────────────────────────────────────────────────────────────────────────────────────────────
Object.assign(EST_DRESS, {
	// S-01 Playa · «El club de las mareas»: arena de sarga, ola de cordón, cuatro torres con flotador, terrazas de hamacas
	// en módulos de 16, sombrillas de gajos, palmeras textiles, casetas y el mar.
	Playa(G, v) {
		const P = sedePal('Playa'), K = sedeCapas(G), big = Math.max(1, KX), r = lcg(171);
		estApron(K.Entorno, 'Playa', EST_T.apron('playaU17', sedeMix(P.arena, P.madera, 0.2), 'rgba(250,232,196,.4)', 'rgba(120,84,44,.3)', 31));
		const st = sedeGradas(K, v, 'Playa', SEDE_T.gradaPlaya(), { banda: { hamacas: true, espalda: 'B' }, fondo: { hamacas: true, espalda: 'B' }, tapa: P.madera });
		// Sombrillas de gajos (una por módulo de banda, una cada dos en los fondos) y guirnaldas entre sus palos.
		const Sb = SD.Sombrilla, um = sedeSobreGradas(st, 2);
		estAssemble(K.Gradas, 'Playa_Sombrilla', um, [{ name: 'Palo', geo: new THREE.CylinderGeometry(0.2, 0.2, Sb.palo, 4, 1, true), mat: estLam(P.crudo), at: [{ y: Sb.palo / 2 }] }, { name: 'Remate', geo: new THREE.ConeGeometry(0.34, 0.8, 4, 1, true), mat: estLam(P.cobre), at: [{ y: Sb.palo + Sb.alto + 0.05 }] }]);
		estAssemble(K.Gradas, 'Playa_Sombrilla', um.map((a, i) => Object.assign({}, a, { ry: (i * 2.4) % TWO_PI })), [{ name: 'Tela', geo: new THREE.ConeGeometry(Sb.radio, Sb.alto, Sb.gajos, 1, true), mat: estLam('#ffffff', { map: SEDE_T.gajos(), side: THREE.DoubleSide }), at: [{ y: Sb.palo + Sb.alto / 2 - 0.3 }] }]);
		const bunt = new THREE.PlaneGeometry(SKS.ModuleLength, 1.9); bunt.translate(0, Sb.palo - 2.3, 0);
		estAssemble(K.Gradas, 'Playa', um.filter((a) => a.banda), [{ name: 'Banderolas', geo: bunt, mat: estLam('#ffffff', { map: SEDE_T.banderolas(), transparent: true, alphaTest: 0.5, side: THREE.DoubleSide }) }]);
		// Cuatro torres con flotador, en las estructuras agarrables del mapa (el cuerpo mide el radio con el que se choca).
		const tw = Stadium.structures('Playa').filter((s) => s.kind === 'FlotadorTorre'), R = tw.length ? tw[0].radius : 3;
		sedeSombra(estAssemble(K.Firmas, 'Playa_Torre', tw.map((s) => ({ x: s.x, z: s.z, ry: estFace(s.x, s.z) })), [
			{ name: 'Zocalo', geo: new THREE.CylinderGeometry(R * 1.12, R * 1.18, 0.7, 14), mat: estLam(P.madera), at: [{ y: 0.35 }] },
			{ name: 'Cuerpo', geo: new THREE.CylinderGeometry(R, R, 7.6, 14, 1, true), mat: estLam('#ffffff', { map: SEDE_T.torre() }), at: [{ y: 4.5 }] },
			{ name: 'Puesto', geo: new THREE.CylinderGeometry(R * 1.2, R * 1.2, 0.6, 14), mat: estLam(P.madera), at: [{ y: 8.6 }] },
			{ name: 'Pergola', geo: new THREE.CylinderGeometry(0.2, 0.2, 3.2, 4, 1, true), mat: estLam(P.maderaClara), at: [0, 1, 2, 3].map((k) => ({ x: Math.cos(k * Math.PI / 2 + Math.PI / 4) * R, y: 10.5, z: Math.sin(k * Math.PI / 2 + Math.PI / 4) * R })) },
			{ name: 'Baranda', geo: new THREE.TorusGeometry(R * 1.05, 0.16, 3, 14), mat: estLam(P.maderaClara), at: [{ y: 10, rx: Math.PI / 2 }] },
			{ name: 'Sombrilla', geo: new THREE.ConeGeometry(R * 1.5, 1.7, Sb.gajos, 1, true), mat: estLam('#ffffff', { map: SEDE_T.gajos(), side: THREE.DoubleSide }), at: [{ y: 12.9 }] },
			{ name: 'Remate', geo: new THREE.ConeGeometry(0.3, 0.7, 5), mat: estLam(P.cobre), at: [{ y: 14 }] },
			{ name: 'Flotador', geo: new THREE.TorusGeometry(1.5, 0.52, 6, 14), mat: estLam('#ffffff', { map: SEDE_T.flotador() }), at: [{ y: 4.6, z: R + 0.35 }] },
		]));
		// Mar y orilla (lejos y por encima de la arena: sin parpadeo).
		const dz = HW - F.Width / 2, sea = new THREE.Mesh(new THREE.PlaneGeometry(900 * big, 260 * big), estLam(P.mar));
		sea.name = 'PH_Playa_Mar'; sea.rotation.x = -Math.PI / 2; sea.position.set(0, 0.6, -250 * big - dz); K.Entorno.add(sea);
		const shore = new THREE.Mesh(new THREE.PlaneGeometry(900 * big, 14), estLam(sedeMix(P.menta, '#ffffff', 0.35))); shore.name = 'PH_Playa_Orilla'; shore.rotation.x = -Math.PI / 2; shore.position.set(0, 1.1, -250 * big - dz + 130 * big - 7); K.Entorno.add(shore);
		// Palmeras textiles: detrás de las gradas de banda y junto a los fondos.
		const palms = [], zP = HW + SD.Grada.frente[0] + SD.Grada.niveles[0] * SD.Grada.fondo + 14;
		for (let x = -(HL + 20), i = 0; x <= HL + 20; x += 46, i++) for (const sz of [-1, 1]) palms.push({ x: x + (sz > 0 ? 18 : 0), z: sz * (zP + (i % 2) * 7), s: 0.9 + r() * 0.35, ry: r() * TWO_PI });
		for (const sx of [-1, 1]) for (const z of [-HW * 0.55, HW * 0.55]) palms.push({ x: sx * (HL + 52), z, s: 1 + r() * 0.3, ry: r() * TWO_PI });
		const leaf = sedeMalla().quad([-0.6, 0, 0], [0.6, 0, 0], [1.3, 1.3, 4.6], [-1.3, 1.3, 4.6], [0, 0, 1, 0.5]).quad([-1.3, 1.3, 4.6], [1.3, 1.3, 4.6], [0.15, -1.6, 9], [-0.15, -1.6, 9], [0, 0.5, 1, 1]).geo();
		estAssemble(K.Entorno, 'Playa_Palmera', palms, [
			{ name: 'Tronco', geo: new THREE.CylinderGeometry(0.7, 1.1, 18, 6, 1, true), mat: estLam('#ffffff', { map: SEDE_T.tronco() }), at: [{ y: 9 }] },
			{ name: 'Hojas', geo: leaf, mat: estLam('#ffffff', { map: SEDE_T.hoja(), side: THREE.DoubleSide }), tint: true, at: [0, 1, 2, 3, 4, 5, 6].map((k) => ({ y: 17.6, ry: (k * TWO_PI) / 7, rx: -0.28, c: k % 2 ? P.menta : P.mar })) },
		]);
		if (K.lejos) { // telón lejano: sol y casetas de playa
			const sun = new THREE.Mesh(new THREE.SphereGeometry(18 * big, 14, 10), new THREE.MeshBasicMaterial({ color: sedeMix(P.sol, '#ffffff', 0.5), fog: false })); sun.name = 'PH_Playa_Sol'; sun.position.set(-120 * big, 110 * big, -330 * big - dz); K.Telon.add(sun);
			const huts = [], roofs = [P.coral, P.sol, P.mar, P.menta];
			for (let x = -(HL - 10), i = 0; x <= HL - 10; x += 62, i++) huts.push({ x, z: -(zP + 34 + (i % 2) * 8), s: 2.2, c: roofs[i % roofs.length], ry: (r() - 0.5) * 0.3 }); // grandes: asoman por encima de la grada del fondo
			estAssemble(K.Telon, 'Playa_Caseta', huts, [
				{ name: 'Cuerpo', geo: new THREE.BoxGeometry(9, 6.5, 7), mat: estLam('#ffffff', { map: SEDE_T.caseta() }), at: [{ y: 3.25 }] },
				{ name: 'Tejado', geo: new THREE.ConeGeometry(7.6, 3.4, 4), mat: estLam('#ffffff'), tint: true, at: [{ y: 8.2, ry: Math.PI / 4 }] },
			]);
		}
		return { modulos: st.modulos, nativasOcultas: st.nativasOcultas, ambiente: sedeOla(K) };
	},
	// S-02 Nieve · «El valle de los edredones»: campo marfil, hielo de raso, cuatro muñecos de punto azul, gradas de edredón
	// con copos cosidos y dos planos de montañas de paños.
	Nieve(G, v) {
		const P = sedePal('Nieve'), K = sedeCapas(G), r = lcg(181), big = Math.max(1, KX);
		estApron(K.Entorno, 'Nieve', SEDE_T.punto('suelo', sedeMix(P.humo, P.nieve, 0.3), sedeMix(P.humo, P.denim, 0.25), sedeMix(P.humo, '#ffffff', 0.5), [1, 1]), 1);
		const st = sedeGradas(K, v, 'Nieve', SEDE_T.gradaNieve(), { banda: { salto: 0.25, mullido: true, espalda: 'C' }, fondo: { salto: 0.25, mullido: true, espalda: 'C' }, tapa: sedeMix(P.gris, P.denim, 0.3) });
		// Borde de borrega entre la pared y las gradas (sobre el suelo exterior, con desplazamiento de polígono).
		const fleece = estLam('#ffffff', { map: EST_T.fleece(), polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });
		const strip = (w, d, x, z) => { const p = new THREE.Mesh(new THREE.PlaneGeometry(w, d), fleece); estUV(p.geometry, w / 6, d / 6); p.rotation.x = -Math.PI / 2; p.position.set(x, EST.Apron.y + 0.06, z); p.name = 'PH_Nieve_Borrega'; K.Entorno.add(p); };
		for (const sz of [-1, 1]) strip(2 * HL + 30, 5.4, 0, sz * (HW + 8.75));
		for (const sx of [-1, 1]) strip(5.4, 2 * HW + 11, sx * (HL + 12.4), 0);
		// Cuatro muñecos de punto, en las estructuras agarrables del mapa: el bulto mayor (su radio de choque) queda abajo.
		const sm = Stadium.structures('Nieve').filter((s) => s.kind === 'MunecoNieve'), R = sm.length ? sm[0].radius : 2;
		const cream = estLam('#ffffff', { map: SEDE_T.punto('crema', P.borrega, sedeMix(P.borrega, P.gris, 0.35), '#ffffff') }), blue = estLam('#ffffff', { map: SEDE_T.punto('denim', P.denim, sedeMix(P.denim, '#1c2a44', 0.35), sedeMix(P.denim, P.humo, 0.6)) });
		sedeSombra(estAssemble(K.Firmas, 'Nieve_Muneco', sm.map((s) => ({ x: s.x, z: s.z, ry: estFace(s.x, s.z) })), [
			{ name: 'Cuerpo', geo: new THREE.SphereGeometry(R, 12, 8), mat: cream, at: [{ y: R * 0.92 }] },
			{ name: 'Cabeza', geo: new THREE.SphereGeometry(R * 0.72, 12, 8), mat: cream, at: [{ y: R * 2.35 }] },
			{ name: 'Bufanda', geo: new THREE.TorusGeometry(R * 0.68, R * 0.22, 6, 12), mat: blue, at: [{ y: R * 1.78, rx: Math.PI / 2 }] },
			{ name: 'Punta', geo: new THREE.BoxGeometry(R * 0.36, R * 0.95, R * 0.14), mat: blue, at: [{ x: R * 0.34, y: R * 1.3, z: R * 0.86, rz: 0.15 }] },
			{ name: 'Gorro', geo: new THREE.CylinderGeometry(R * 0.5, R * 0.7, R * 0.62, 12), mat: blue, at: [{ y: R * 3.08 }] },
			{ name: 'Vuelta', geo: new THREE.TorusGeometry(R * 0.7, R * 0.15, 6, 12), mat: blue, at: [{ y: R * 2.82, rx: Math.PI / 2 }] },
			{ name: 'Pompon', geo: new THREE.SphereGeometry(R * 0.26, 7, 5), mat: estLam(P.humo), at: [{ y: R * 3.56 }] },
			{ name: 'Nariz', geo: new THREE.ConeGeometry(R * 0.11, R * 0.6, 6), mat: estLam(P.ocre), at: [{ y: R * 2.33, z: R * 0.95, rx: Math.PI / 2 }] },
			{ name: 'Ojos', geo: new THREE.SphereGeometry(R * 0.085, 6, 5), mat: estLam(P.carbon), at: [{ x: -R * 0.25, y: R * 2.53, z: R * 0.64 }, { x: R * 0.25, y: R * 2.53, z: R * 0.64 }] },
		]));
		// Dos planos de montañas de paños cosidos (el lejano, más claro, no se monta en calidad baja) y montones de nieve.
		const cone = new THREE.ConeGeometry(1, 1, 8, 1, true);
		const range = (name, cfg, tex, n, group) => {
			const list = [];
			for (let i = 0; i < n; i++) { const hgt = cfg[1] + r() * (cfg[2] - cfg[1]), x = -((i + 0.4) * ((HL + 260 * big) / n)) + r() * 18; list.push({ x, z: -(HW + cfg[0] + r() * 60), sx: hgt * (0.85 + r() * 0.35), sy: hgt, sz: hgt * (0.85 + r() * 0.35), ry: r() * TWO_PI }); }
			for (let i = 0; i < 2; i++) { const hgt = cfg[1] + r() * (cfg[2] - cfg[1]); list.push({ x: -(HL + cfg[0] + 60 + r() * 40), z: -HW * 0.4 + i * HW * 1.3, sx: hgt, sy: hgt, sz: hgt, ry: r() * TWO_PI }); }
			estAssemble(group, 'Nieve_Montana', estPair(list, 'Espejo'), [{ name, geo: cone, mat: estLam('#ffffff', { map: tex }), at: [{ y: 0.5 }] }]);
		};
		range('Cerca', SD.Montes.cerca, SEDE_T.monte('cerca', P.denim, P.humo, P.borrega), 5, K.Entorno);
		if (K.lejos) range('Lejos', SD.Montes.lejos, SEDE_T.monte('lejos', sedeMix(P.denim, P.nieve, 0.45), sedeMix(P.humo, P.nieve, 0.5), '#ffffff'), 4, K.Telon);
		const mounds = [];
		for (let i = 0; i < 9; i++) mounds.push({ x: -(r() * (HL + 60)), z: (i % 3 ? -1 : 1) * (HW + 62 + r() * 46), s: 7 + r() * 9, sy: 3 + r() * 3 });
		estAssemble(K.Entorno, 'Nieve_Monton', estPair(mounds, 'Espejo'), [{ name: 'Nieve', geo: new THREE.SphereGeometry(1, 10, 4, 0, TWO_PI, 0, Math.PI / 2), mat: cream }]);
		// Nevada: un volumen de 300 × 240 studs que acompaña a la cámara (lo mueve updateFX, 05_render.js).
		const n = LOW_END ? 500 : 900, pos = new Float32Array(n * 3);
		for (let i = 0; i < n; i++) { pos[i * 3] = (r() - 0.5) * 300; pos[i * 3 + 1] = r() * 90; pos[i * 3 + 2] = (r() - 0.5) * 240; }
		const sg = new THREE.BufferGeometry(); sg.setAttribute('position', new THREE.BufferAttribute(pos, 3));
		const flake = estTex('copoU17', 32, 32, (c, w, h) => { const gr = c.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.55, 'rgba(255,255,255,.9)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); c.fillStyle = gr; c.fillRect(0, 0, w, h); });
		v.snow = new THREE.Points(sg, new THREE.PointsMaterial({ color: '#ffffff', size: 1.1, transparent: true, opacity: 0.9, depthWrite: false, map: flake })); v.snow.name = 'PH_Nieve_Nevada'; K.Entorno.add(v.snow);
		sedeHielo(v);
		return { modulos: st.modulos, nativasOcultas: st.nativasOcultas, ambiente: { nodos: [], marcas: [] } };
	},
	// S-03 Tejado · «La azotea del sastre»: campo de lona, banco de sastre, arquería de ventanas ámbar, marquesinas,
	// marcador de botón, dos fuelles, cuatro antenas-bobina y ciudad escalonada.
	Tejado(G, v) {
		const P = sedePal('Tejado'), K = sedeCapas(G), r = lcg(191), Gd = SD.Grada, L = SKS.ModuleLength, big = Math.max(1, KX);
		estApron(K.Entorno, 'Tejado', SEDE_T.pizarra(), 0.6);
		const st = sedeGradas(K, v, 'Tejado', SEDE_T.gradaTejado(), { banda: { salto: 0.25, marquesina: true }, fondo: { salto: 0.25, espalda: 'B' }, tapa: P.maderaOscura });
		// Arquería del taller: la espalda de las gradas de banda (se lee desde la calle y desde la cámara elevada).
		const Hb = Gd.alto0 + (Gd.niveles[0] - 1) * Gd.sube, arc = sedeMalla().quad([-L / 2, 0, 0], [L / 2, 0, 0], [L / 2, Hb, 0], [-L / 2, Hb, 0], [0, 0, 1, 1]).geo(), back = [];
		for (const sz of [-1, 1]) for (let k = 0; k < st.nB; k++) back.push({ x: (k - (st.nB - 1) / 2) * L, z: sz * (HW + Gd.frente[0] + Gd.niveles[0] * Gd.fondo), ry: sz > 0 ? 0 : Math.PI });
		estAssemble(K.Gradas, 'Tejado', back, [{ name: 'Arcada', geo: arc, mat: new THREE.MeshBasicMaterial({ map: SEDE_T.arcada() }) }]);
		// Marcador de botón sobre la marquesina de la banda norte, de cara a la retransmisión (caja fina: se lee por las dos caras).
		const Mk = SD.Marcador;
		estAssemble(K.Gradas, 'Tejado', [{ x: 0, y: Hb + SD.Marquesina.alto + Mk.sube, z: -(HW + Gd.frente[0] + Gd.niveles[0] * Gd.fondo - 1), ry: 0 }], [
			{ name: 'Marcador', geo: new THREE.BoxGeometry(Mk.ancho, Mk.alto, Mk.grosor), mat: new THREE.MeshBasicMaterial({ map: SEDE_T.marcador() }) },
			{ name: 'MarcadorPie', geo: new THREE.CylinderGeometry(0.35, 0.35, Mk.sube, 5, 1, true), mat: estLam(P.maderaOscura), at: [{ x: -Mk.ancho * 0.3, y: -Mk.alto / 2 - Mk.sube / 2 + 0.3 }, { x: Mk.ancho * 0.3, y: -Mk.alto / 2 - Mk.sube / 2 + 0.3 }] },
		]);
		// Cuatro remates de bobina: dos antenas y dos chimeneas, en las estructuras agarrables del mapa.
		const copper = estPhong(P.cobre, { shininess: 70, specular: '#ffd9a8', emissive: '#2a1206' }), coil = new THREE.TorusGeometry(1, 0.24, 3, 8);
		const ants = Stadium.structures('Tejado').filter((s) => s.kind === 'Antena'), chs = Stadium.structures('Tejado').filter((s) => s.kind === 'Chimenea');
		const ra = ants.length ? ants[0].radius : 0.5, rc = chs.length ? chs[0].radius : 1.5;
		// (Dan sombra el mástil y el fuste; las bobinas y las varillas, no: son finas y duplicarían triángulos en la pasada de sombras.)
		const soloCuerpo = (list) => sedeSombra(list.filter((o) => /Mastil|Fuste/.test(o.name)));
		soloCuerpo(estAssemble(K.Firmas, 'Tejado_Antena', ants.map((s) => ({ x: s.x, z: s.z, ry: estFace(s.x, s.z) })), [
			{ name: 'Mastil', geo: new THREE.CylinderGeometry(ra * 0.7, ra, 12, 6), mat: estLam(P.pizarra), at: [{ y: 6 }] },
			{ name: 'Bobina', geo: coil, mat: copper, at: [0, 1, 2, 3, 4].map((k) => ({ y: 8.2 + k * 0.85, rx: Math.PI / 2, s: 1.5 - k * 0.14 })) },
			{ name: 'Varillas', geo: new THREE.BoxGeometry(4.6, 0.16, 0.16), mat: estLam(P.laton), at: [0, 1, 2].map((k) => ({ y: 12.6 + k * 0.9, sx: 1 - k * 0.25 })) },
			{ name: 'Luz', geo: new THREE.SphereGeometry(0.5, 8, 6), mat: new THREE.MeshBasicMaterial({ color: P.ambar }), at: [{ y: 15 }] },
		]));
		soloCuerpo(estAssemble(K.Firmas, 'Tejado_Chimenea', chs.map((s) => ({ x: s.x, z: s.z })), [
			{ name: 'Fuste', geo: new THREE.BoxGeometry(rc * 2, 7, rc * 2), mat: estLam(sedeMix(P.ciruela, P.madera, 0.5)), at: [{ y: 3.5 }] },
			{ name: 'Albardilla', geo: new THREE.BoxGeometry(rc * 2.4, 0.6, rc * 2.4), mat: estLam(P.pizarra), at: [{ y: 7.3 }] },
			{ name: 'Bobina', geo: coil, mat: copper, at: [0, 1, 2, 3].map((k) => ({ y: 8.1 + k * 0.8, rx: Math.PI / 2, s: rc * 0.95 - k * 0.2 })) },
		]));
		// Luces de botón, carretes y dedal gigantes (en los colores del taller) y tendedero.
		estButtonLights(K.Entorno, v, [P.ambar], 0.28);
		K.Entorno.traverse((o) => { if (o.name === 'PH_LuzBoton_Halo') o.userData.unaCara = true; }); // dos copias espalda con espalda
		const spools = estPair([{ x: -(HL + 40), z: -20, s: 1.6, c: P.ciruela }, { x: -(HL + 42), z: 26, s: 1.3, c: P.pizarra }, { x: -60, z: -(HW + 50), s: 2.2, c: P.cobre }, { x: -(HL + 36), z: HW + 14, s: 1.2, c: P.ambar }], 'Giro180');
		estAssemble(K.Entorno, 'Tejado_Carrete', spools, [
			{ name: 'Alas', geo: new THREE.CylinderGeometry(3.2, 3.2, 0.8, 10), mat: estLam(sedeMix(P.madera, P.cobre, 0.5)), at: [{ y: 0.4 }, { y: 7.6 }] },
			{ name: 'Hilo', geo: new THREE.CylinderGeometry(2.5, 2.5, 6.4, 10, 1, true), mat: estLam('#ffffff', { map: EST_T.thread() }), tint: true, at: [{ y: 4 }] },
		]);
		const steel = estPhong('#ffffff', { map: EST_T.thimble(), shininess: 90, specular: '#ffffff' });
		estAssemble(K.Entorno, 'Tejado_Dedal', estPair([{ x: -(HL + 40), z: 44, s: 1.5 }, { x: 40, z: -(HW + 50), s: 2 }], 'Giro180'), [
			{ name: 'Cuerpo', geo: new THREE.CylinderGeometry(2.3, 2.7, 6, 12, 1, true), mat: steel, at: [{ y: 3 }] },
			{ name: 'Copa', geo: new THREE.SphereGeometry(2.3, 12, 4, 0, TWO_PI, 0, Math.PI / 2), mat: steel, at: [{ y: 6 }] },
		]);
		const zL = HW + Gd.frente[0] + Gd.niveles[0] * Gd.fondo + 16, ropa = [P.ciruela, P.ambar, P.pizarra, P.cobre, P.lona], clothes = [];
		for (let x = -HL * 0.4, i = 0; x <= HL * 0.4; x += 12, i++) clothes.push({ x, y: 17, z: zL, c: ropa[i % ropa.length], sx: 0.8 + (i % 3) * 0.2 });
		estAssemble(K.Entorno, 'Tejado_Tendedero', clothes, [{ name: 'Ropa', geo: new THREE.PlaneGeometry(4, 6), mat: estLam('#ffffff', { side: THREE.DoubleSide }), tint: true }]);
		const line = new THREE.Mesh(new THREE.BoxGeometry(HL * 0.9, 0.12, 0.12), new THREE.MeshBasicMaterial({ color: P.lona })); line.name = 'PH_Tejado_Cuerda'; line.position.set(0, 20.1, zL); K.Entorno.add(line);
		// Ciudad escalonada: filas de bloques cada vez más altos y lejanos, con ventanas pequeñas y apagadas.
		const Ci = SD.Ciudad, lit = sedeMix(P.ambar, P.noche, 0.38), walls = [sedeMix(P.noche, '#000000', 0.12), sedeMix(P.noche, P.pizarra, 0.35), sedeMix(P.noche, P.pizarra, 0.6)];
		const row = (cfg, i, zs, name) => {
			const mat = new THREE.MeshBasicMaterial({ map: SEDE_T.ciudad('f' + i, walls[i], sedeMix(lit, walls[i], i * 0.22), sedeMix(walls[i], '#000000', 0.22), 311 + i) });
			const put = (list, tag) => { const m = new THREE.Mesh(sedeCajasGeo(list, Ci.tesela, i === 2 /* la fila más lejana y alta nunca enseña el tejado */), mat); m.name = `PH_Tejado_Ciudad_${name}${tag}`; (i < 2 ? K.Entorno : K.Telon).add(m); };
			const band = [];
			for (let x = -(HL + 150 * big); x < HL + 150 * big;) { const w = 22 + r() * 26; band.push({ x: x + w / 2, z: zs * (HW + cfg[0] + r() * 16), w, d: 14 + r() * 8, h: cfg[1] + r() * (cfg[2] - cfg[1]) }); x += w + 2 + r() * 10; }
			put(band, '');
			if (zs < 0) for (const sx of [-1, 1]) { // los fondos, cada uno en su malla (ninguna cruza el campo)
				const side = [];
				for (let z = -(HW + cfg[0] - 20); z < HW + 40;) { const w = 16 + r() * 20; side.push({ x: sx * (HL + cfg[0] + 30 + r() * 16), z: z + w / 2, w: 14 + r() * 8, d: w, h: cfg[1] + r() * (cfg[2] - cfg[1]) }); z += w + 3 + r() * 10; }
				put(side, sx < 0 ? '_Oeste' : '_Este');
			}
		};
		Ci.filas.forEach((cfg, i) => { if (i < 2 || K.lejos) row(cfg, i, -1, 'Norte' + (i + 1)); });
		if (K.lejos) row(Ci.sur, 0, 1, 'Sur'); // detrás de la cámara de retransmisión: solo con el telón completo
		if (K.lejos) { const moon = new THREE.Mesh(new THREE.SphereGeometry(14 * big, 14, 10), new THREE.MeshBasicMaterial({ color: '#f3efd8', fog: false })); moon.name = 'PH_Tejado_Luna'; moon.position.set(140 * big, 160 * big, -320 * big - (HW - F.Width / 2)); K.Telon.add(moon); }
		return { modulos: st.modulos, nativasOcultas: st.nativasOcultas, ambiente: sedeFuelles(K) };
	},
});

// ── Enganches con la escena ───────────────────────────────────────────────────────────────────────────────────────────
// En las tres sedes el decorado y las estructuras genéricas de 05_render.js no se construyen: los trae la piel (arriba).
const sedeBase = { scenery: View.prototype.buildScenery, structures: View.prototype.buildStructures, crowd: View.prototype.buildCrowd };
Object.assign(View.prototype, {
	buildScenery(name, st) { this.snow = null; if (!SEDE.hasSkin(name)) sedeBase.scenery.call(this, name, st); },
	buildStructures(name) { if (!SEDE.hasSkin(name)) sedeBase.structures.call(this, name); },
	// Las gradas lisas son lo primero que añade buildCrowd: se guardan para que la piel pueda ocultarlas.
	buildCrowd(skin) { const n0 = this.scene.children.length; sedeBase.crowd.call(this, skin); const g = this.scene.children[n0]; this.gradaNativa = g && g.isGroup ? g : null; },
});

// ═══════════════════════════════════════════════════════════════════════════
// AMBIENTE SINCRONIZADO CON LA ACCIÓN (encargo §5). La simulación avisa (`hazardWarn`) y dispara (`hazard`); aquí cada
// evento solo deja una marca de tiempo en la línea de su nodo y, en cada fotograma, la pose sale de
// SEDE.phase(línea, sim.t) → olaPose / fuellePose. No hay temporizadores, tweens ni partículas que cancelar.
//  · Playa: franja de aviso a ras de suelo en las DOS bandas y cordón de la cresta sobre la pared (sube 0,56 studs).
//  · Tejado: los DOS fuelles se acortan sobre su eje en el aviso y se estiran al disparar; boquilla, chorro y diana se
//    encienden (son mallas: se ven con las partículas apagadas).
//  · Banderines de esquina: bucle de 2 s (quietos con movimiento reducido o en modo ligero).
//  · Movimiento reducido: nada se mueve; franja fija del color oscuro de Presentation.Static y boquilla encendida.
// Paradas (gol, falta, saque, descanso): la simulación no dispara mientras no se juega y lo hace en cuanto se reanuda. El
// aviso no se gasta durante la parada (se queda donde estaba) y, al reanudar, se reajusta para acabar justo cuando la
// simulación dispare: nunca se da por caducado un aviso para luego disparar sin señal. La simulación no cambia.
// ═══════════════════════════════════════════════════════════════════════════
const SEDE_RETEN = new Set(['Gol', 'Falta', 'Saque', 'Descanso']); // estados tras los que el juego se reanuda
// Hora a la que la simulación disparará el peligro avisado en `t` (la misma cuenta que updateHazards, 03_sim_actions.js).
const sedeHoraDisparo = (e, t) => (Math.floor((t - (e.phase || 0)) / e.period) + 1) * e.period + (e.phase || 0);
// Retén del aviso durante una parada y reajuste al reanudar (solo con onWarn y phase: no hay más estado que `reten`).
function sedeReten(L, sim, now) {
	const tl = L.tl, pend = tl.warnAt > -Infinity && !(tl.fireAt >= tl.warnAt); // aviso todavía sin disparo
	if (!pend) { L.reten = null; return; }
	if (SEDE_RETEN.has(sim.state)) {
		if (!L.reten) { const p = SEDE.phase(tl, now, 0); if (p[0] !== 'aviso') return; L.reten = { u: p[1], w: tl.warnFor }; }
		SEDE.onWarn(tl, now - L.reten.u * L.reten.w, L.reten.w); // la parada no gasta el aviso
	} else if (L.reten) {
		const falta = L.due - now, u = L.reten.u; L.reten = null;
		if (falta > 0 && u < 1) { const w = falta / (1 - u); SEDE.onWarn(tl, now - u * w, w); } // acaba cuando dispare la simulación
	}
}
const SEDE_POSE = {
	// Ola: cresta sobre la pared y franja en la banda. Con movimiento, la espuma (menta aclarada) avanza hacia el centro al
	// disparar; sin él, franja lisa del color oscuro de Presentation.Static (contraste ≥ 3:1 con la arena).
	// [U-17 · auditoría] En modo ligero (todo dispositivo táctil) la espuma no se mueve y la menta aclarada apenas se lee
	// sobre la arena (1,1–1,5 : 1): la franja usa también el color oscuro de Static (≥ 3 : 1); la cresta sí se mueve.
	Ola(L, pose, state, t, quieto, oscura) {
		const M = L.mats, on = pose[1] > 0.004, mat = quieto || oscura ? M.quieto : M.espuma;
		M.espuma.opacity = M.quieto.opacity = pose[1];
		for (const n of L.nodos) { n.cresta.position.y = n.y0 + pose[0]; n.espuma.visible = on; n.espuma.material = mat; }
		M.espuma.map.offset.y = quieto || LOW_END || !on ? 0 : state === 'disparo' ? -t / SKS.Presentation.Ola.settle : 0.05 * Math.sin(t * 4);
	},
	// Fuelle: los pliegues se acortan o se estiran sobre el eje que apunta a la diana (el zócalo y la culata no se mueven);
	// la boquilla pasa de apagada a ámbar y el chorro y la diana suben de opacidad con el mismo brillo.
	Fuelle(L, pose, state, t, quieto) {
		const M = L.mats, Ch = SD.Chorro;
		for (const n of L.nodos) { n.cuerpo.scale.z = n.largo * pose[0]; n.boca.position.z = n.largo * pose[0]; }
		M.brillo.color.copy(M.apagado).lerp(M.encendido, pose[1]);
		M.chorro.opacity = Ch.reposo + (Ch.vivo - Ch.reposo) * pose[1]; M.diana.opacity = Ch.diana + (1 - Ch.diana) * pose[1];
		M.chorro.map.offset.y = !quieto && !LOW_END && state === 'disparo' ? -t * 3 : 0; // las flechas corren hacia la diana
	},
};
Object.assign(View.prototype, {
	// Lo que la piel de una sede hace con el resto de la cancha (lo llama dressStadium, 05m_estadios.js): tesela del tapiz,
	// suelo genérico fuera, líneas de tiempo de los nodos animados y la escucha de los avisos de ESTA simulación.
	sedeMontar(name, extra) {
		this.sedes = null;
		if (!SEDE.hasSkin(name)) return;
		sedeTela(this, name);
		if (this.groundMesh) this.groundMesh.visible = false; // el tapiz y el suelo exterior de la piel lo cubren entero
		const amb = (extra && extra.ambiente) || {}, sim = this.sim, lineas = {};
		for (const n of amb.nodos || []) (lineas[n.tipo] = lineas[n.tipo] || { tl: SEDE.newTimeline(), nodos: [], mats: amb.mats, due: Infinity, reten: null }).nodos.push(n);
		const flags = [], walls = this.scene.getObjectByName('PH_Cancha_Paredes');
		if (walls) walls.traverse((o) => { if (o.isMesh && o.geometry.type === 'ShapeGeometry' && o.parent.name === 'PH_Cancha_Puf') flags.push({ o, base: o.rotation.y }); });
		const st = (this.sedes = { sede: name, lineas, marcas: amb.marcas || [], banderines: flags, estado: {}, pose: {}, quieto: null, banderin: null });
		sim.on((k, d) => {
			if (this.sedes !== st || (k !== 'hazardWarn' && k !== 'hazard')) return; // una piel desmontada no escucha a nadie
			const tipo = SEDE.HazardNode[d.kind], L = tipo && lineas[tipo];
			if (!L) return;
			L.reten = null;
			if (k === 'hazardWarn') { L.due = sedeHoraDisparo(d.e, sim.t); SEDE.onWarn(L.tl, sim.t, Math.min(d.e.warning, L.due - sim.t)); } // lo que falta de verdad
			else SEDE.onFire(L.tl, sim.t, tipo); // apunta la pose de la que arranca el disparo
		});
		this.updateSedes();
	},
	// Cada fotograma: pose de cada tipo de nodo en el reloj de la simulación. En reposo no se toca nada.
	updateSedes() {
		const st = this.sedes, sim = this.sim;
		if (!st || !sim) return;
		const now = sim.t, quieto = !!this.reduceMotion;
		for (const tipo in st.lineas) {
			const L = st.lineas[tipo];
			sedeReten(L, sim, now);
			const ph = SEDE.phase(L.tl, now, SEDE.settleOf(tipo));
			if (ph[0] === 'reposo' && st.estado[tipo] === 'reposo' && st.quieto === quieto) continue;
			let pose = tipo === 'Ola' ? SEDE.olaPose(ph[0], ph[1], ph[2], quieto, L.tl.fromA, L.tl.fromB) : SEDE.fuellePose(ph[0], ph[1], ph[2], quieto, L.tl.fromA, L.tl.fromB);
			const oscura = tipo === 'Ola' && LOW_END && !quieto;
			if (oscura) pose = [pose[0], SEDE.olaPose(ph[0], ph[1], ph[2], true, L.tl.fromA, L.tl.fromB)[1]]; // cresta con movimiento, franja de Static
			SEDE_POSE[tipo](L, pose, ph[0], ph[2], quieto, oscura);
			st.estado[tipo] = ph[0]; st.pose[tipo] = pose;
		}
		st.quieto = quieto;
		const fijo = quieto || LOW_END; // modo ligero: los banderines no se mueven (las señales sí)
		if (st.banderines.length && !(fijo && st.banderin === 0)) {
			const a = SEDE.banderinAngle(now, fijo);
			for (const f of st.banderines) f.o.rotation.y = f.base + a * RAD;
			st.banderin = a;
		}
	},
	// Antes de construir otra escena (otro partido, otra sede): la piel deja de escuchar y TODO lo que había en la escena
	// suelta su memoria de vídeo (geometrías, materiales, texturas, mapas de sombra). Lo que vive en cachés entre partidos
	// se vuelve a subir al usarse, así que la memoria no crece de un partido a otro.
	sedeDesmontar() {
		this.sedes = null; this.gradaNativa = null; this.groundMesh = null;
		const seen = new Set(), drop = (x) => { if (x && typeof x.dispose === 'function' && !seen.has(x)) { seen.add(x); x.dispose(); } };
		const mats = (o) => (Array.isArray(o.material) ? o.material : o.material ? [o.material] : []);
		this.scene.traverse((o) => {
			drop(o.geometry);
			for (const m of mats(o)) {
				for (const k in m) if (m[k] && m[k].isTexture) drop(m[k]);
				if (m.uniforms) for (const k in m.uniforms) { const u = m.uniforms[k] && m.uniforms[k].value; if (u && u.isTexture) drop(u); }
				if (m.userData && m.userData.estTela) drop(m.userData.estTela.tex);
				drop(m);
			}
			if (o.isInstancedMesh) o.dispose();
			drop(o.skeleton);
			if (o.isLight) drop(o.shadow);
		});
		for (const k of ['espumaU17', 'chorroU17']) if (estCache.tex[k]) estCache.tex[k].offset.set(0, 0);
	},
});
