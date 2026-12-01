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
const SEDE = (() => {
	const S = C.StadiumSkins, P = S.Presentation;
	const clamp01 = (x) => Math.max(0, Math.min(1, x));
	const smooth = (x) => { const t = clamp01(x); return t * t * (3 - 2 * t); };
	const easeOut = (x) => { const t = 1 - clamp01(x); return 1 - t * t; };

	// Repite un tramo de longitud `module` hasta cubrir `target`: cuántas copias, cada cuánto y cuánto se estira cada una.
	function repeatCount(target, module) {
		const count = Math.max(1, Math.floor(target / module + 0.5)), pitch = target / count;
		return [count, pitch, pitch / module];
	}
	const hasSkin = (sede) => S.Sedes.includes(sede);

	// Qué nodos animados mueve cada peligro de la simulación.
	const HazardNode = { Ola: 'Ola', Canon: 'Fuelle' };
	function newTimeline() { return { warnAt: -Infinity, warnFor: 0, fireAt: -Infinity }; }
	// Aviso. `at` = reloj de la simulación en el aviso. Repetir el mismo aviso no cambia nada.
	function onWarn(tl, at, inSeconds) { if (at > tl.warnAt) { tl.warnAt = at; tl.warnFor = Math.max(inSeconds, 0); } }
	// Disparo autorizado por la simulación.
	function onFire(tl, at) { if (at > tl.fireAt) tl.fireAt = at; }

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
	function olaPose(state, u, t, isStatic) {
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
		if (t <= O.rise) return [swell + (O.crest - swell) * easeOut(t / O.rise), 0.75 + 0.25 * easeOut(t / O.rise)];
		const k = 1 - smooth((t - O.rise) / (O.settle - O.rise));
		return [O.crest * k, k];
	}

	// Fuelle del Tejado: [longitud (1 = reposo), brillo de la boquilla (0…1)]. Los dos fuelles comparten pose.
	function fuellePose(state, u, t, isStatic) {
		const F = P.Fuelle;
		if (state === 'reposo') return [1, 0];
		if (isStatic) {
			if (state === 'disparo') return [1, t <= P.Static.hold ? P.Static.fireOpacity : 0];
			return [1, P.Static.warnOpacity * (state === 'caduca' ? u : 1)];
		}
		if (state === 'aviso') return [1 - (1 - F.compress) * smooth(u), u];
		if (state === 'caduca') return [1 - (1 - F.compress) * u, u];
		if (t <= F.expandTime) return [F.compress + (F.expand - F.compress) * (t / F.expandTime), 1];
		const k = smooth((t - F.expandTime) / (F.settle - F.expandTime));
		return [F.expand + (1 - F.expand) * k, 1 - k];
	}

	// Banderín de esquina: ángulo en grados en el instante `now` (bucle de 2 s: +6,3° a 0,5 s y −5,2° a 1,5 s).
	function banderinAngle(now, isStatic) {
		if (isStatic) return 0;
		const B = P.Banderin, half = B.period / 2, t = ((now % B.period) + B.period) % B.period;
		if (t < half) return B.forward * Math.sin((Math.PI * t) / half);
		return -B.back * Math.sin((Math.PI * (t - half)) / half);
	}

	// Duración de la animación del disparo de cada tipo de nodo.
	const settleOf = (node) => (node === 'Fuelle' ? P.Fuelle.settle : P.Ola.settle);

	return { repeatCount, hasSkin, HazardNode, newTimeline, onWarn, onFire, phase, olaPose, fuellePose, banderinAngle, settleOf };
})();
// ── FIN DE LA LÓGICA PURA ──────────────────────────────────────────────────────────────────────────────────────────────
