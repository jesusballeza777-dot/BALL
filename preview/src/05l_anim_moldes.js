// ═══════════════════════════════════════════════════════════════════════════
// [U-11] Prompt 24 · carril «animación y rostro» (animador) sobre las maquetas de 05j_moldes.js.
// Todo es visual y solo del cliente: nada cambia la hitbox, la masa ni los tiempos (§4, QA-05, QA-46).
// · Movimiento secundario (§7 B): orejas, colas, flecos, cascabeles, antenas y branquias con muelles amortiguados.
//   Los mueve el punto donde van cosidos: su velocidad (el aire las empuja hacia atrás), sus cambios de velocidad
//   (arrancar, frenar, girar, saltar y aterrizar) y la gravedad cuando el cuerpo se tumba. Apagado en gama baja.
// · Apéndices mayores (§6.7, QA-55): plegados en el juego activo; desplegados en la presentación (entrada), el gol,
//   la celebración, el final y el escaparate (Vestidor), con una transición suave.
// · Tus propias orejas se vuelven semitransparentes si la cámara se acerca mucho a tu cabeza.
// · Animaciones firma (§4): una por molde (la de su `sig` en Config.Molds; las variantes que aún comparten la de su base
//   tienen la suya en SIG_VARIANT), todas con la misma duración fija (la de las celebraciones del vestidor). Solo en celebración (gol, si no hay otra celebración elegida o es la de serie), victoria y escaparate.
// · Utilería de mano (§6.9, QA-59): mapa, fuego de hilo, sable de tela con punta redonda y pergamino. Sin colisión ni
//   masa; visibles solo durante su animación firma o en el escaparate, nunca en el juego activo.
// Parámetros [PROTO] (blocking de la vista previa): al pasar a Roblox irán a Config.Animation (Secondary / Signature).
// · A-16 Escalar: clip común que faltaba en la vista previa (se registra aquí si 05b_anim.js no lo trae).
// · [U-14] «Anima un juguete con lastre»: una fuente de pose por articulación (regla de Logic/AnimationRules), zancada con
//   apoyos, retraso de cabeza, lastre, palmas al agarre, pase en dos tiempos, ragdoll y recuperación desde la pose visible,
//   y retraso de la punta de orejas (M-03), branquias (M-06) y del pliegue de alas (M-11). Medidas: tools/animtest_lastre.js.
// Paridad A-01…A-40, envolvente, salientes, firmas, utilería y reacciones: preview/tools/moldtest_anim.js (QA-45).
// ═══════════════════════════════════════════════════════════════════════════
const MOLD_ANIM = (() => {
	// ── Duración fija e igual para todas las firmas: la de las celebraciones del vestidor (05e_cosmetics.js) ──
	const CELE_REF = ANIM.Clips['C-BRAZOS'] || { duration: 3, blend: [0.12, 0.25] };
	const SIG_DUR = CELE_REF.duration, SIG_BLEND = (CELE_REF.blend || [0.12, 0.25]).slice();
	const OPEN_STATES = new Set(['Presentacion', 'Gol', 'Final', 'Resultados']); // §6.7: entrada, gol y final
	const ACTIVE_STATES = new Set(['EnJuego', 'GolDeOro']); // juego activo: ni firmas, ni utilería, ni apéndices abiertos
	const APPENDIX_TIME = 0.45; // [PROTO] s que tarda un apéndice en plegarse o desplegarse
	const EAR_FADE = { near: 3.5, far: 8, min: 0.25 }; // [PROTO] studs de la cámara a tu cabeza → opacidad de tus orejas
	const SHOWCASE_SOFT = 0.7; // [PROTO] el escaparate mueve las piezas con más suavidad

	// ── Movimiento secundario [PROTO]: f (Hz) y z (amortiguamiento) del muelle; kick = respuesta a los cambios de
	// velocidad; drag = arrastre del aire (rad por stud/s); grav = caída al tumbarse; max = límite (rad, mantiene la
	// envolvente del §6.3); idle = [amplitud, Hz, eje] del reposo vivo.
	const SEC = {
		oreja: { f: 2.6, z: 0.28, kick: 0.9, drag: 0.022, grav: 0.35, max: 0.45, idle: null },
		cola: { f: 2.2, z: 0.25, kick: 1.0, drag: 0.02, grav: 0.3, max: 0.5, idle: [0.12, 0.7, 'y'] },
		fleco: { f: 1.6, z: 0.2, kick: 1.1, drag: 0.05, grav: 0.6, max: 0.85, idle: [0.05, 0.5, 'x'] },
		cascabel: { f: 2.0, z: 0.15, kick: 1.1, drag: 0.02, grav: 0.6, max: 0.6, idle: [0.04, 0.8, 'z'] },
		antena: { f: 3.5, z: 0.12, kick: 0.6, drag: 0.012, grav: 0.1, max: 0.3, idle: [0.05, 0.6, 'z'] },
		branquia: { f: 3.0, z: 0.3, kick: 0.5, drag: 0.015, grav: 0.15, max: 0.22, idle: [0.06, 0.9, 'x'] },
	};
	const SEC_SUB = 1 / 120, SEC_SMOOTH = 0.06, SEC_MAX_DV = 12, SEC_TELEPORT = 60; // paso, suavizado (s), Δv máx., teletransporte (studs/s)
	const TWITCH = { every: [2.5, 6.5], kick: 3.2 }; // las orejas se mueven solas de vez en cuando

	// ── A-16 Escalar (bucle 0,7 s, agarre en 0,35): mano sobre mano. Común a todos los moldes; misma intención que
	// RagdollVisual/GameplayAnimations.luau (convenios de la vista previa: z del hombro hacia fuera, rodilla x positiva).
	if (!CLIPS['A-16']) CLIPS['A-16'] = (t, d) => { const s = Math.sin((t / d) * TWO_PI); return P({ shL: [Math.PI * 0.75 + 0.4 * s, 0, 0.15], shR: [Math.PI * 0.75 - 0.4 * s, 0, -0.15], hipL: [0.6 - 0.5 * s, 0, 0], hipR: [0.6 + 0.5 * s, 0, 0], knL: [0.9 - 0.4 * s, 0, 0], knR: [0.9 + 0.4 * s, 0, 0] }); };

	// ── Utilidades de los clips ─────────────────────────────────────────────────────────────────────────
	const ramp = (u, a, b) => ease((u - a) / (b - a));
	const bump = (u, a, b, c, d) => ramp(u, a, b) * (1 - ramp(u, c, d));
	const mixN = (a, b, k) => a + (b - a) * k;
	function mixPose(A, B, k) {
		const o = {};
		for (const j of JOINTS) { const a = A[j] || [0, 0, 0], b = B[j] || [0, 0, 0]; if (A[j] || B[j]) o[j] = [mixN(a[0], b[0], k), mixN(a[1], b[1], k), mixN(a[2], b[2], k)]; }
		o.y = mixN(A.y || 0, B.y || 0, k); o.z = mixN(A.z || 0, B.z || 0, k);
		return o;
	}
	// Poses de sostener la utilería (escaparate en reposo y tramo central de su firma).
	const HOLD = {
		mapa: P({ shL: [0.85, 0, -0.3], shR: [0.85, 0, 0.3], elL: [-1.2, 0, 0], elR: [-1.2, 0, 0], neck: [0.2, 0, 0] }),
		sable_tela: P({ shR: [2.5, 0, -0.35], elR: [-0.35, 0, 0], shL: [-0.15, 0, 0.75], elL: [-1.5, 0, 0] }),
		pergamino: P({ shL: [1.05, 0, -0.2], shR: [1.05, 0, 0.2], elL: [-1.55, 0, 0], elR: [-1.55, 0, 0], neck: [0.15, 0, 0] }),
	};
	// Baile del robot: posturas en seco, una cada d / 8, con un «pop» (backOut) entre una y otra.
	const ROBOT_KEYS = [
		P({ shL: [0.4, 0, 0.2], shR: [0.4, 0, -0.2], elL: [-1.57, 0, 0], elR: [-1.57, 0, 0], y: -0.05 }),
		P({ shL: [1.57, 0, 0.1], elL: [-1.57, 0, 0], shR: [0.15, 0, -0.25], waist: [0, 0.45, 0], neck: [0, -0.45, 0] }),
		P({ shR: [1.57, 0, -0.1], elR: [-1.57, 0, 0], shL: [0.15, 0, 0.25], waist: [0, -0.45, 0], neck: [0, 0.45, 0] }),
		P({ shL: [1.57, 0, 0.05], shR: [1.57, 0, -0.05], elL: [-0.05, 0, 0], elR: [-0.05, 0, 0], knL: [0.45, 0, 0], knR: [0.45, 0, 0], hipL: [-0.2, 0, 0], hipR: [-0.2, 0, 0], y: -0.3 }),
		P({ shL: [0, 0, 1.55], shR: [0, 0, -1.55], neck: [0, 0, 0.32], waist: [0, 0, -0.1] }),
		P({ shL: [0, 0, 1.55], shR: [0, 0, -1.55], neck: [0, 0, -0.32], waist: [0, 0, 0.1] }),
		P({ shL: [1.57, 0, 0.1], elL: [-1.57, 0, 0], shR: [1.57, 0, -0.1], elR: [-1.57, 0, 0], waist: [0, 0.3, 0], hipL: [0.4, 0, 0], knL: [0.5, 0, 0] }),
		P({ shR: [2.5, 0, -0.55], elR: [-0.6, 0, 0], shL: [-0.15, 0, 0.75], elL: [-1.5, 0, 0], neck: [0, 0, 0.22], y: 0.1 }),
	];

	// ── Animaciones firma (blocking): intención de la lámina de poses de cada personaje ──────────────────
	// Convenios de 05b_anim.js: sh/hip [x adelante, y giro, z hacia fuera (L +, R −)]; el/kn [x dobla]; waist x
	// adelante; neck x negativo = mirar arriba; y = altura del cuerpo; z = deslizarse hacia delante.
	// prop = utilería; win = tramo (fracción de la firma) en que se ve; fx = efecto (solo en celebración).
	const SIGS = {
		// M-00 · REF-01: salto con «Estrellas en los Ojos». Dos saltos de estrella y brazos en V.
		salto_estrella: { id: 'F-SALTO_ESTRELLA', name: 'Salto Estrella', fn: (t, d) => {
			const u = t / d;
			const jump = (a, b) => { const q = (u - a) / (b - a); if (q <= 0 || q >= 1) return [0, 0]; return [Math.sin(Math.PI * clamp((q - 0.22) / 0.6, 0, 1)), q < 0.22 ? Math.sin(Math.PI * q / 0.22) : q > 0.82 ? Math.sin(Math.PI * (q - 0.82) / 0.18) : 0]; };
			const [a1, c1] = jump(0.04, 0.42), [a2, c2] = jump(0.44, 0.84), air = Math.max(a1, a2), cr = Math.max(c1, c2), star = ease(air * 1.8), fin = bump(u, 0.84, 0.9, 0.94, 1);
			const sx = 0.3 * star + 2.6 * fin, sz = 0.15 + 2.2 * star + 0.5 * fin;
			return P({ shL: [sx, 0, sz], shR: [sx, 0, -sz], elL: [-0.15 - 0.4 * cr, 0, 0], elR: [-0.15 - 0.4 * cr, 0, 0], hipL: [-0.45 * cr, 0, 0.5 * star], hipR: [-0.45 * cr, 0, -0.5 * star], knL: [0.9 * cr + 0.2 * star, 0, 0], knR: [0.9 * cr + 0.2 * star, 0, 0], waist: [0.25 * cr - 0.1 * air, 0, 0], neck: [-0.35 * air - 0.2 * fin, 0, 0], y: a1 * 1.9 + a2 * 2.3 - 0.45 * cr });
		} },
		// M-01 · REF-04: brazos abiertos de par en par y abrazo de oso con balanceo; se suelta contento.
		abrazo_oso: { id: 'F-ABRAZO_OSO', name: 'Abrazo de Oso', fn: (t, d) => {
			const u = t / d, open = ramp(u, 0, 0.18), hug = bump(u, 0.24, 0.38, 0.8, 0.92), rel = ramp(u, 0.86, 1), rock = Math.sin(t * 6.5) * hug, sq = Math.abs(Math.sin(t * 3.25)) * hug;
			const shx = mixN(1.05 * open, 0.75, hug), shy = -0.95 * hug, shz = mixN(1.35 * open, -0.1, hug) * (1 - rel * 0.6), el = mixN(-0.2, -1.55, hug);
			return P({ shL: [shx, shy, shz], shR: [shx, -shy, -shz], elL: [el, 0, 0], elR: [el, 0, 0], waist: [-0.18 * open * (1 - hug) + 0.12 * hug, 0, 0.14 * rock], hips: [0, 0, -0.05 * rock], neck: [-0.2 * open * (1 - hug) + 0.1 * hug, 0, 0.16 * rock], knL: [0.3 * hug + 0.15 * sq, 0, 0], knR: [0.3 * hug + 0.15 * sq, 0, 0], hipL: [-0.15 * hug, 0, 0], hipR: [-0.15 * hug, 0, 0], y: -0.18 * hug - 0.08 * sq + 0.25 * bump(u, 0.9, 0.95, 0.97, 1) });
		} },
		// M-02 · REF-07: una mano en el casco y el otro brazo marcando el ritmo; cabeceo a 120 pulsos por minuto.
		baile_cascos: { id: 'F-BAILE_CASCOS', name: 'Baile de Cascos', fn: (t, d) => {
			const u = t / d, e = ramp(u, 0, 0.1) * (1 - ramp(u, 0.9, 1)), b = t * Math.PI * 4, beat = Math.abs(Math.sin(b / 2)), s = Math.sin(b / 2), pump = Math.max(0, Math.sin(b));
			return P({ shR: [2.25 * e, 0, -0.55 * e], elR: [-2.0 * e, 0, 0], shL: [(0.5 + 0.9 * pump) * e, 0, 0.35 + 0.2 * e], elL: [-1.4 * e, 0, 0], neck: [0.18 * beat * e, 0.22 * s * e, 0.1 * s * e], waist: [0.06 * e, 0.28 * s * e, -0.06 * s * e], hips: [0, 0, 0.08 * s * e], hipL: [0.25 * Math.max(0, s) * e, 0, 0.1 * e], hipR: [0.25 * Math.max(0, -s) * e, 0, -0.1 * e], knL: [(0.25 + 0.35 * Math.max(0, s)) * beat * e, 0, 0], knR: [(0.25 + 0.35 * Math.max(0, -s)) * beat * e, 0, 0], y: -0.16 * beat * e });
		} },
		// M-03 · REF-10: saltitos saludando mientras una oreja gira como una hélice (extra); puños arriba al final.
		remolino_orejas: { id: 'F-REMOLINO_OREJAS', name: 'Remolino de Orejas', fn: (t, d) => {
			const u = t / d, e = ramp(u, 0, 0.08) * (1 - ramp(u, 0.92, 1)), hop = Math.abs(Math.sin(t * Math.PI * 2.2)) * bump(u, 0.08, 0.15, 0.78, 0.86), fin = bump(u, 0.8, 0.88, 0.95, 1), wave = Math.sin(t * 12), k = 1 - hop;
			return P({ shR: [mixN(2.7, 3.0, fin) * e, 0, -(0.35 + 0.3 * wave * (1 - fin)) * e], elR: [-0.25 * e, 0, 0], shL: [mixN(0.45, 3.0, fin) * e, 0, (0.55 - 0.2 * fin) * e], elL: [mixN(-1.4, -0.25, fin) * e, 0, 0], neck: [-0.25 * e, 0, 0.18 * Math.sin(t * 4.4) * e], waist: [-0.08 * e, 0.15 * Math.sin(t * 4.4) * e, 0], knL: [0.45 * k * e, 0, 0], knR: [0.45 * k * e, 0, 0], hipL: [-0.2 * k * e, 0, 0], hipR: [-0.2 * k * e, 0, 0], y: (hop * 0.85 - 0.2 * k) * e + 0.5 * fin });
		} },
		// M-04 · REF-20: se estira los bigotes con las dos manos y termina con el saludo militar (cola que barre, extra).
		saludo_bigotes: { id: 'F-SALUDO_BIGOTES', name: 'Saludo de Bigotes', fn: (t, d) => {
			const u = t / d, wh = bump(u, 0, 0.1, 0.4, 0.5), sal = bump(u, 0.48, 0.58, 0.9, 1), pull = Math.sin(t * 9) * wh;
			return P({ shL: [2.05 * wh - 0.15 * sal, 0, (-0.2 + 0.18 * pull) * wh + 0.8 * sal], elL: [-2.1 * wh - 1.5 * sal, 0, 0], shR: [2.05 * wh + 2.35 * sal, 0, (0.2 - 0.18 * pull) * wh - 0.8 * sal], elR: [-2.1 * wh - 2.35 * sal, 0, 0], neck: [0.1 * wh - 0.15 * sal, 0, 0.12 * Math.sin(t * 4.5) * wh], waist: [-0.1 * sal, 0.2 * sal, 0], hipL: [0, 0, 0.08 * sal], hipR: [0, 0, -0.08 * sal], y: 0.12 * sal + 0.05 * Math.abs(pull) });
		} },
		// M-05 · REF-23: se recoge, arquea la espalda y aúlla mirando arriba (cola alta, extra); puño al final.
		aullido: { id: 'F-AULLIDO', name: 'Aullido', fn: (t, d) => {
			const u = t / d, g = bump(u, 0, 0.12, 0.2, 0.3), h = bump(u, 0.24, 0.36, 0.78, 0.9), f = bump(u, 0.86, 0.92, 0.96, 1), tr = Math.sin(t * 38) * 0.04 * h;
			return P({ waist: [0.35 * g - 0.32 * h, 0, 0], neck: [0.25 * g - 0.8 * h, 0, tr], shL: [0.5 * g - 0.55 * h, 0, -0.1 * g + 0.55 * h], elL: [-0.9 * g - 0.35 * h, 0, 0], shR: [0.5 * g - 0.55 * h + 2.7 * f, 0, 0.1 * g - 0.55 * h - 0.3 * f], elR: [-0.9 * g - 0.35 * h - 0.3 * f, 0, 0], knL: [0.6 * g + 0.15 * h, 0, 0], knR: [0.6 * g + 0.15 * h, 0, 0], hipL: [-0.3 * g, 0, 0], hipR: [-0.3 * g, 0, 0], y: -0.35 * g + 0.08 * h + 0.3 * f });
		} },
		// VR-02 · REF-39: variante de hielo del aullido. Tirita frotándose los brazos (0–0,22), abre los brazos como si
		// sacudiera la chaqueta de cristales y aúlla (0,24–0,82) mientras cae escarcha (extra) y acaba de brazos cruzados,
		// con la cabeza ladeada y un escalofrío (0,84–1).
		aullido_hielo: { id: 'F-AULLIDO_HIELO', name: 'Aullido de Hielo', fx: [0.26, 0.84], fn: (t, d) => {
			const u = t / d, sv = bump(u, 0, 0.06, 0.18, 0.26), h = bump(u, 0.22, 0.34, 0.76, 0.86), f = bump(u, 0.82, 0.9, 0.97, 1), shiv = Math.sin(t * 42) * 0.06, rub = Math.sin(t * 16) * 0.18 * sv;
			const cross = sv + f; // brazos cruzados (tiritando y al final)
			return P({ waist: [0.12 * sv - 0.36 * h + 0.05 * f, 0, shiv * (sv + 0.5 * f)], neck: [0.3 * sv - 0.85 * h + 0.1 * f, 0, 0.3 * f + shiv * sv], shL: [1.25 * cross + rub - 0.45 * h, 0, -0.55 * cross + 1.0 * h], elL: [-1.85 * cross - 0.15 * h, 0, 0], shR: [1.25 * cross - rub - 0.45 * h, 0, 0.55 * cross - 1.0 * h], elR: [-1.85 * cross - 0.15 * h, 0, 0], knL: [0.35 * sv + 0.2 * h, 0, 0], knR: [0.35 * sv + 0.2 * h, 0, 0], hipL: [-0.12 * sv, 0, -0.08 * sv + 0.12 * h], hipR: [-0.12 * sv, 0, 0.08 * sv - 0.12 * h], y: -0.18 * sv + 0.1 * h + 0.04 * Math.abs(shiv) * f });
		} },
		// M-06 · REF-26: ola con los brazos y el cuerpo, branquias en onda (extra); acaba con las manos en la mejilla.
		ola_branquias: { id: 'F-OLA_BRANQUIAS', name: 'Ola de Branquias', fn: (t, d) => {
			const u = t / d, e = ramp(u, 0, 0.08) * (1 - ramp(u, 0.7, 0.8)), cl = bump(u, 0.74, 0.82, 0.95, 1), w = t * Math.PI * 2.2, s = Math.sin(w), c = Math.cos(w);
			return P({ shL: [(1.1 + 0.9 * s) * e + 1.9 * cl, 0, 0.95 * e - 0.35 * cl], elL: [(-0.55 - 0.45 * c) * e - 2.1 * cl, 0, 0], shR: [(1.1 - 0.9 * s) * e + 1.9 * cl, 0, -0.95 * e + 0.35 * cl], elR: [(-0.55 + 0.45 * c) * e - 2.1 * cl, 0, 0], waist: [0, 0.12 * s * e, 0.16 * s * e], hips: [0, 0, -0.07 * s * e], neck: [0, 0, -0.12 * s * e + 0.22 * cl], hipL: [0.35 * Math.max(0, s) * e, 0, 0], hipR: [0.35 * Math.max(0, -s) * e, 0, 0], knL: [0.3 * Math.max(0, s) * e, 0, 0], knR: [0.3 * Math.max(0, -s) * e, 0, 0], y: 0.2 * Math.abs(s) * e });
		} },
		// M-07 · REF-28: abre el mapa, lo lee girando la cabeza y señala «¡por allí!» con un saltito.
		mapa: { id: 'F-MAPA', name: 'Leer el Mapa', prop: 'mapa', win: [0, 0.97], fn: (t, d) => {
			const u = t / d, hold = bump(u, 0, 0.12, 0.85, 0.97), read = bump(u, 0.12, 0.2, 0.55, 0.62), point = bump(u, 0.6, 0.68, 0.88, 0.96), scan = Math.sin((t - 0.4) * 2.6) * read, lh = 1 - point;
			return P({ shR: [0.85 * hold, 0, 0.3 * hold], elR: [-1.2 * hold, 0, 0], shL: [0.85 * hold * lh + 1.55 * point, 0, -0.3 * hold * lh + 0.15 * point], elL: [-1.2 * hold * lh - 0.05 * point, 0, 0], neck: [0.3 * read - 0.2 * point, 0.35 * scan + 0.2 * point, 0.08 * scan], waist: [0.1 * read - 0.08 * point, 0.25 * point, 0], hipL: [0.35 * point, 0, 0], knL: [0.2 * point, 0, 0], y: 0.25 * bump(u, 0.62, 0.66, 0.7, 0.76) - 0.05 * read });
		} },
		// M-08 · REF-31: carrerilla, tripa al suelo y deslizarse con las aletas atrás; se levanta y vuelve anadeando.
		deslizar: { id: 'F-DESLIZAR', name: 'Deslizar de Tripa', fn: (t, d) => {
			const u = t / d, run = bump(u, 0, 0.05, 0.12, 0.17), dive = bump(u, 0.12, 0.22, 0.66, 0.76), pop = bump(u, 0.7, 0.76, 0.8, 0.86), wad = bump(u, 0.8, 0.84, 0.95, 1), slide = ramp(u, 0.18, 0.62), back = ramp(u, 0.78, 1), wb = Math.sin(t * 14);
			const sx = -0.7 * run - 0.95 * dive + 2.5 * pop, sz = 0.35 * run + 0.45 * dive + 0.6 * pop;
			return P({ hips: [1.38 * dive, 0, 0.07 * Math.sin(t * 9) * dive + 0.12 * wb * wad], shL: [sx, 0, sz], shR: [sx, 0, -sz], elL: [-0.1, 0, 0], elR: [-0.1, 0, 0], hipL: [(0.5 * run + 0.25 * wad) * Math.max(0, wb) - 0.2 * dive, 0, 0], hipR: [(0.5 * run + 0.25 * wad) * Math.max(0, -wb) - 0.2 * dive, 0, 0], knL: [0.4 * run, 0, 0], knR: [0.4 * run, 0, 0], neck: [-0.7 * dive - 0.2 * pop, 0, 0], waist: [-0.1 * dive, 0, 0], y: 0.35 * run - 1.6 * dive + 0.5 * pop, z: 2.5 * slide * (1 - back) });
		} },
		// M-09 · REF-34: se sacude como si tuviera nieve (cascabeleo, extra) y se lleva las manos a las astas.
		cascabeleo: { id: 'F-CASCABELEO', name: 'Cascabeleo', fn: (t, d) => {
			const u = t / d, sh = bump(u, 0, 0.06, 0.5, 0.58), up = bump(u, 0.56, 0.66, 0.92, 1), q = Math.sin(t * 17);
			return P({ waist: [0.08 * sh, 0.32 * q * sh, 0], hips: [0, -0.12 * q * sh, 0.06 * q * sh], neck: [0, -0.2 * q * sh, 0.15 * Math.sin(t * 3.2) * up], shL: [1.0 * sh + 2.65 * up, 0, 0.55 * sh + 0.5 * up], elL: [-1.6 * sh - 1.4 * up, 0, 0], shR: [1.0 * sh + 2.65 * up, 0, -0.55 * sh - 0.5 * up], elR: [-1.6 * sh - 1.4 * up, 0, 0], knL: [0.35 * sh, 0, 0], knR: [0.35 * sh, 0, 0], hipL: [-0.15 * sh, 0, 0.1 * sh], hipR: [-0.15 * sh, 0, -0.1 * sh], y: -0.18 * sh + 0.06 * Math.abs(q) * sh + 0.1 * up });
		} },
		// M-10 · REF-40: baile robótico en ocho posturas secas, con la antena rebotando (extra) y la «V» final.
		baile_robot: { id: 'F-BAILE_ROBOT', name: 'Baile Robot', fn: (t, d) => {
			const n = ROBOT_KEYS.length, step = d / n, i = Math.min(n - 1, Math.floor(t / step)), k = backOut(clamp((t - i * step) / 0.12, 0, 1));
			return mixPose(i ? ROBOT_KEYS[i - 1] : {}, ROBOT_KEYS[i], k);
		} },
		// M-11 · REF-42: coge aire, echa el aliento de hilo dorado (fuego, solo en celebración) con las alas batiendo.
		aliento_hilo: { id: 'F-ALIENTO_HILO', name: 'Aliento de Hilo', prop: 'fuego_hilo', fx: [0.26, 0.82], fn: (t, d) => {
			const u = t / d, inh = bump(u, 0, 0.12, 0.2, 0.28), br = bump(u, 0.24, 0.3, 0.74, 0.82), fin = bump(u, 0.8, 0.88, 0.95, 1), sh = Math.sin(t * 30) * 0.03 * br;
			const sx = -0.4 * inh + 0.65 * br + 0.5 * fin, sz = 0.55 * inh + 0.85 * br + 0.9 * fin, el = -0.3 * inh - 1.25 * br - 0.3 * fin;
			return P({ waist: [-0.35 * inh + 0.22 * br, 0, sh], neck: [-0.45 * inh + 0.08 * br - 0.15 * fin, 0, 0], shL: [sx, 0, sz], shR: [sx, 0, -sz], elL: [el, 0, 0], elR: [el, 0, 0], knL: [0.2 * inh + 0.4 * br, 0, 0], knR: [0.2 * inh + 0.4 * br, 0, 0], hipL: [-0.15 * br, 0, 0.22 * br], hipR: [-0.15 * br, 0, -0.22 * br], y: 0.1 * inh - 0.3 * br });
		} },
		// M-12 · REF-44/45 (falta la lámina de poses, REF-46): flota con las piernas cruzadas y da una vuelta (extra).
		flotar: { id: 'F-FLOTAR', name: 'Flotar', fn: (t, d) => {
			const u = t / d, up = ramp(u, 0.05, 0.3) * (1 - ramp(u, 0.78, 0.97)), bob = Math.sin(t * 3.1) * 0.12 * up, sit = bump(u, 0.08, 0.25, 0.75, 0.9);
			return P({ hipL: [1.25 * sit, 0, -0.15 * sit], hipR: [1.25 * sit, 0, 0.15 * sit], knL: [1.7 * sit, 0, 0], knR: [1.7 * sit, 0, 0], shL: [0.35 * up, 0, (0.95 + 0.22 * Math.sin(t * 2)) * up], shR: [0.35 * up, 0, -(0.95 + 0.22 * Math.sin(t * 2 + 1)) * up], elL: [-0.45 * up, 0, 0], elR: [-0.45 * up, 0, 0], neck: [-0.1 * up, 0, 0.15 * Math.sin(t * 1.5) * up], waist: [-0.05 * up, 0, 0.05 * Math.sin(t * 1.7) * up], y: 0.8 * up + bob });
		} },
		// VR-01 · REF-38: se ajusta la corona, saludo real con la mano y reverencia con la capa ondeando (extra).
		coronacion: { id: 'F-CORONACION', name: 'Coronación', fn: (t, d) => {
			const u = t / d, cr = bump(u, 0, 0.1, 0.26, 0.34), wv = bump(u, 0.3, 0.38, 0.6, 0.68), bw = bump(u, 0.66, 0.76, 0.9, 1), wg = Math.sin(t * 8);
			return P({ shL: [2.6 * cr + 0.8 * wv - 0.3 * bw, 0, 0.15 * cr - 0.3 * wv + 0.6 * bw], elL: [-1.6 * cr - 1.9 * wv - 0.2 * bw, 0, 0], shR: [2.6 * cr + 2.2 * wv + 0.9 * bw, 0, -0.15 * cr - (0.5 + 0.25 * wg) * wv + 0.35 * bw], elR: [-1.6 * cr - 0.5 * wv - 0.6 * bw, 0, 0], neck: [0.1 * cr - 0.15 * wv + 0.25 * bw, 0, 0.1 * Math.sin(t * 10) * cr], waist: [-0.12 * wv + 0.7 * bw, 0, 0], hipR: [-0.35 * bw, 0, 0], knR: [0.25 * bw, 0, 0], knL: [0.35 * bw, 0, 0], y: -0.2 * bw });
		} },
		// CJ-01 · REF-47/48: desenvaina el sable de tela, en guardia con floreos en el aire y sable en alto.
		// Nunca apunta a otro Blandito: es cosmético, sin colisión, y solo existe durante la firma (§6.9).
		abordaje: { id: 'F-ABORDAJE', name: '¡Al Abordaje!', prop: 'sable_tela', win: [0, 1], fn: (t, d) => {
			const u = t / d, dr = bump(u, 0, 0.12, 0.2, 0.28), lu = bump(u, 0.24, 0.32, 0.56, 0.64), vi = bump(u, 0.6, 0.7, 0.92, 1), fl = ((u - 0.24) / 0.4) * Math.PI * 4;
			return P({ shR: [2.6 * dr + (2.05 + 0.3 * Math.sin(fl)) * lu + 2.9 * vi, 0, -0.35 * dr - (0.2 + 0.3 * Math.cos(fl)) * lu - 0.25 * vi], elR: [-0.3 * dr - 0.35 * lu - 0.15 * vi, 0, 0], shL: [1.9 * lu - 0.2 * vi, 0, 0.9 * lu + 0.75 * vi], elL: [-1.2 * lu - 1.5 * vi, 0, 0], waist: [0.2 * lu - 0.1 * vi, -0.35 * lu, 0], neck: [-0.2 * dr - 0.3 * vi, 0.35 * lu, 0], hipL: [0.8 * lu, 0, 0.1 * lu], knL: [0.9 * lu, 0, 0], hipR: [-0.5 * lu, 0, -0.1 * lu], knR: [0.35 * lu, 0, 0], anL: [-0.3 * lu, 0, 0], y: -0.45 * lu + 0.35 * bump(u, 0.64, 0.68, 0.72, 0.78) });
		} },
		// CJ-02 · REF-51: palmas juntas, se agacha y desaparece en una nube de hilo girando (extra); reaparece con el pergamino.
		humo_hilo: { id: 'F-HUMO_HILO', name: 'Humo de Hilo', prop: 'pergamino', win: [0.56, 1], fn: (t, d) => {
			const u = t / d, pr = bump(u, 0, 0.08, 0.2, 0.26), cr = bump(u, 0.22, 0.3, 0.5, 0.6), sc = bump(u, 0.58, 0.66, 0.9, 0.98), st = bump(u, 0.6, 0.7, 0.9, 1);
			const sx = 1.25 * pr + 0.6 * cr + 1.05 * sc, sz = -0.45 * pr + 0.5 * cr - 0.2 * sc, el = -1.5 * pr - 0.8 * cr - 1.55 * sc;
			return P({ shL: [sx, 0, sz], shR: [sx, 0, -sz], elL: [el, 0, 0], elR: [el, 0, 0], neck: [0.18 * pr + 0.15 * sc, 0, 0], waist: [0.1 * pr + 0.4 * cr + 0.05 * sc, 0, 0], knL: [0.95 * cr + 0.35 * st, 0, 0], knR: [0.95 * cr + 0.35 * st, 0, 0], hipL: [-0.5 * cr - 0.15 * st, 0, 0.15 * st], hipR: [-0.5 * cr - 0.15 * st, 0, -0.15 * st], y: -0.6 * cr - 0.15 * st });
		} },
		// CJ-03 · REF-53: se agacha, voltereta hacia delante (extra) con las piernas recogidas y «¡tachán!» con reverencia.
		voltereta: { id: 'F-VOLTERETA', name: 'Voltereta', fn: (t, d) => {
			const u = t / d, wu = bump(u, 0, 0.12, 0.18, 0.22), q = clamp((u - 0.2) / 0.4, 0, 1), air = u > 0.2 && u < 0.6 ? Math.sin(Math.PI * q) : 0, tuck = bump(u, 0.24, 0.3, 0.5, 0.56), land = bump(u, 0.58, 0.62, 0.68, 0.76), ta = bump(u, 0.74, 0.82, 0.93, 1), swing = bump(u, 0.17, 0.21, 0.24, 0.28);
			const sx = -0.8 * wu + 2.6 * swing + 1.3 * tuck + 0.4 * ta, sz = 0.3 * wu + 0.2 * tuck + 1.3 * ta;
			return P({ knL: [1.0 * wu + 1.7 * tuck + 0.8 * land, 0, 0], knR: [1.0 * wu + 1.7 * tuck + 0.8 * land, 0, 0], hipL: [-0.6 * wu + 1.4 * tuck - 0.4 * land, 0, 0.1 * ta], hipR: [-0.6 * wu + 1.4 * tuck - 0.4 * land, 0, -0.1 * ta], shL: [sx, 0, sz], shR: [sx, 0, -sz], elL: [-1.3 * tuck, 0, 0], elR: [-1.3 * tuck, 0, 0], waist: [0.4 * wu + 0.5 * tuck + 0.3 * land + 0.45 * ta, 0, 0], neck: [0.2 * ta - 0.2 * wu, 0, 0], y: -0.6 * wu + 2.2 * air - 0.45 * land - 0.1 * ta });
		} },
	};
	// Registro: mismas mezclas y capa que las celebraciones C-* (UnaVez, capa de acción).
	for (const [sig, s] of Object.entries(SIGS)) {
		ANIM.Clips[s.id] = { name: s.name, duration: SIG_DUR, blend: SIG_BLEND.slice(), layer: 'Accion', type: 'UnaVez', firma: sig };
		CLIPS[s.id] = s.fn;
		CELE_CLIP['firma:' + sig] = s.id; // la celebración «de firma» del molde (ver prepareCele)
	}
	const CELE_IDS = new Set(Object.values(CELE_CLIP));
	// Firma propia de una variante que en Config aún comparte la de su base [PROP]: VR-02 tenía el F-AULLIDO del M-05.
	// Cuando Config.Molds.List.VR02.sig pase a "aullido_hielo", esta tabla sobra (pendiente fuera de este carril).
	const SIG_VARIANT = { VR02: 'aullido_hielo' };
	const sigOf = (m) => { const s = m.moldSpec; if (!s) return null; const v = SIG_VARIANT[s.id]; return v && SIGS[v] ? v : s.sig || null; };
	// Si el jugador no eligió otra celebración (vacía o la de serie), la del gol es la firma de su molde.
	function prepareCele(m) {
		const sig = sigOf(m);
		if (!sig || !SIGS[sig] || m.cele === 'firma:' + sig) return;
		if (!m.cele || m.cele === DEFAULT_EQUIP.celebracion) m.cele = 'firma:' + sig;
	}

	// ── Utilería de mano (§6.9). Se construye en el marco del torso con la pose de sostenerla y se cose a la mano
	// derecha: así sigue a la mano en cualquier pose. Sin sombra, sin colisión y oculta por defecto (QA-59). ──
	const PROP_TEX = {};
	function mapTex() {
		return PROP_TEX.mapa || (PROP_TEX.mapa = canvasTex(256, 160, (g, w, h) => {
			g.fillStyle = '#EFE2C0'; g.fillRect(0, 0, w, h);
			const r = lcg(41); for (let i = 0; i < 500; i++) { g.fillStyle = `rgba(90,60,20,${r() * 0.06})`; g.fillRect(r() * w, r() * h, 2, 2); }
			g.strokeStyle = '#8A6A3A'; g.setLineDash([6, 5]); g.lineWidth = 3; g.strokeRect(8, 8, w - 16, h - 16); g.setLineDash([]);
			g.fillStyle = '#7FA65A'; for (const [x, s] of [[42, 26], [70, 34], [98, 22]]) { g.beginPath(); g.moveTo(x - s, 70); g.lineTo(x, 70 - s * 1.2); g.lineTo(x + s, 70); g.fill(); }
			g.fillStyle = '#6FB5D6'; g.beginPath(); g.ellipse(70, 118, 32, 14, 0, 0, TWO_PI); g.fill();
			g.fillStyle = '#4E7A3A'; for (const x of [190, 206, 222]) { g.beginPath(); g.moveTo(x - 7, 128); g.lineTo(x, 108); g.lineTo(x + 7, 128); g.fill(); }
			g.strokeStyle = '#B8232E'; g.lineWidth = 3; g.setLineDash([7, 6]); g.beginPath(); g.moveTo(30, 96); g.bezierCurveTo(90, 70, 120, 140, 170, 96); g.bezierCurveTo(190, 80, 200, 70, 214, 58); g.stroke(); g.setLineDash([]);
			g.lineWidth = 5; g.beginPath(); g.moveTo(206, 50); g.lineTo(222, 66); g.moveTo(222, 50); g.lineTo(206, 66); g.stroke();
			g.fillStyle = '#5A3A22'; g.translate(204, 34); for (let k = 0; k < 4; k++) { g.rotate(Math.PI / 2); g.beginPath(); g.moveTo(0, -16); g.lineTo(4, 0); g.lineTo(-4, 0); g.fill(); }
		}));
	}
	function scrollTex() {
		return PROP_TEX.pergamino || (PROP_TEX.pergamino = canvasTex(160, 192, (g, w, h) => {
			g.fillStyle = '#F1E6CC'; g.fillRect(0, 0, w, h);
			const r = lcg(73); g.strokeStyle = '#2A2238'; g.lineCap = 'round';
			for (let c = 0; c < 4; c++) for (let k = 0; k < 5; k++) { const x = w - 30 - c * 32, y = 22 + k * 30; g.lineWidth = 3 + r() * 3; g.beginPath(); g.moveTo(x - 8 + r() * 4, y); g.lineTo(x + 8 - r() * 4, y + 4 + r() * 8); g.moveTo(x, y - 6); g.lineTo(x - 2 + r() * 4, y + 14); g.stroke(); }
			g.fillStyle = '#B8232E'; g.fillRect(16, h - 42, 24, 24); g.strokeStyle = '#F1E6CC'; g.lineWidth = 2; g.strokeRect(20, h - 38, 16, 16);
		}));
	}
	const PROPS = {
		// Mapa de explorador abierto como un libro, entre las dos manos y por delante del pecho, mirando al frente.
		mapa: (gL) => {
			const g = new THREE.Group(), W = Math.max(1.6, Math.abs(gL.x) + 0.55), H = 1.05, mat = lamb('#ffffff', { map: mapTex(), side: THREE.DoubleSide });
			const book = new THREE.Group(); book.position.set(gL.x / 2, gL.y / 2 - 0.1, Math.min(0, gL.z / 2) - 0.3); book.rotation.y = Math.PI; g.add(book);
			for (const s of [-1, 1]) {
				const geo = new THREE.PlaneGeometry(W / 2, H), uv = geo.attributes.uv;
				for (let i = 0; i < uv.count; i++) uv.setX(i, uv.getX(i) * 0.5 + (s > 0 ? 0.5 : 0));
				const hinge = new THREE.Group(); hinge.rotation.y = -s * 0.3; book.add(hinge);
				const leaf = new THREE.Mesh(geo, mat); leaf.position.x = s * W / 4; hinge.add(leaf);
			}
			return g;
		},
		// Sable de tela: empuñadura en la mano, guarda dorada y hoja curva de lona con la PUNTA REDONDA (§6.9).
		sable_tela: () => {
			const g = new THREE.Group(), gold = lamb('#D9A23A');
			g.add(new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.11, 0.6, 8), cloth('#5A3A22', 'lona')));
			const pom = new THREE.Mesh(new THREE.SphereGeometry(0.13, 10, 8), gold); pom.position.y = -0.34; g.add(pom);
			const guard = new THREE.Mesh(new THREE.TorusGeometry(0.22, 0.06, 6, 16), gold); guard.position.y = 0.33; guard.rotation.x = Math.PI / 2; guard.scale.set(1, 0.6, 1); g.add(guard);
			const s = new THREE.Shape(); s.moveTo(-0.13, 0); s.quadraticCurveTo(-0.12, 1.1, 0.11, 1.86); s.absarc(0.24, 1.86, 0.13, Math.PI, 0, true); s.quadraticCurveTo(0.14, 1.0, 0.13, 0); s.lineTo(-0.13, 0);
			const blade = new THREE.Mesh(new THREE.ExtrudeGeometry(s, { depth: 0.07, bevelEnabled: true, bevelThickness: 0.03, bevelSize: 0.03, bevelSegments: 2, curveSegments: 10 }), cloth('#EDE3CC', 'lona'));
			blade.position.set(0, 0.36, -0.035); g.add(blade);
			const seam = new THREE.Mesh(new THREE.BoxGeometry(0.03, 1.5, 0.15), lamb('#B8923A')); seam.position.set(0, 1.2, 0); seam.rotation.z = -0.08; g.add(seam);
			return g;
		},
		// Pergamino abierto entre las dos manos: varilla arriba, hoja con trazos de tinta y varilla abajo.
		pergamino: (gL) => {
			const g = new THREE.Group(), W = Math.max(1.3, Math.abs(gL.x) + 0.3), cx = gL.x / 2, cy = gL.y / 2 + 0.05, cz = Math.min(0, gL.z / 2) - 0.25;
			const rodMat = cloth('#E9DFC8', 'lona'), knob = lamb('#6B3F22');
			for (const [y, r] of [[cy, 0.11], [cy - 1.42, 0.08]]) {
				const rod = new THREE.Mesh(new THREE.CylinderGeometry(r, r, W + 0.2, 10), rodMat); rod.rotation.z = Math.PI / 2; rod.position.set(cx, y, cz); g.add(rod);
				for (const s of [-1, 1]) { const k = new THREE.Mesh(new THREE.SphereGeometry(r + 0.04, 8, 6), knob); k.position.set(cx + s * (W / 2 + 0.12), y, cz); g.add(k); }
			}
			const sheet = new THREE.Mesh(new THREE.PlaneGeometry(W, 1.32), lamb('#ffffff', { map: scrollTex(), side: THREE.DoubleSide })); sheet.position.set(cx, cy - 0.71, cz - 0.02); sheet.rotation.y = Math.PI; g.add(sheet);
			return g;
		},
	};
	function gloveY(m) { for (const c of m.j.elR.children) if (c.isMesh && c.material === m.mats.glove) return c.position.y; return -1.12; }
	function attachProp(m, kind) {
		const j = m.j, keep = JOINTS.map((n) => j[n].rotation.clone()), fy = m.flip.position.y, fz = m.flip.position.z, bs = m.body.scale.x, gy = gloveY(m);
		m.body.scale.setScalar(1); poseRig(m, HOLD[kind]); m.root.updateMatrixWorld(true);
		const gR = j.elR.localToWorld(new THREE.Vector3(0, gy, 0)), gL = j.elL.localToWorld(new THREE.Vector3(0, gy, 0));
		const Mw = new THREE.Matrix4().compose(gR, j.waist.getWorldQuaternion(new THREE.Quaternion()), new THREE.Vector3(1, 1, 1));
		const g = PROPS[kind](gL.applyMatrix4(new THREE.Matrix4().copy(Mw).invert()));
		g.name = 'PROP_' + kind; g.userData.prop = kind; g.userData.noCollision = true;
		g.traverse((o) => { if (o.isMesh) { o.castShadow = false; o.userData.ghostSkip = true; o.userData.noCollision = true; } });
		new THREE.Matrix4().copy(j.elR.matrixWorld).invert().multiply(Mw).decompose(g.position, g.quaternion, g.scale);
		j.elR.add(g); g.visible = false;
		JOINTS.forEach((n, i) => j[n].rotation.copy(keep[i])); m.flip.position.y = fy; m.flip.position.z = fz; m.body.scale.setScalar(bs);
		m.root.updateMatrixWorld(true);
		return g;
	}
	// Fuego del dragón: hilos dorados que salen de la boca y se enroscan (lámina REF-42) + chispas de tela. Es un
	// efecto: solo durante su firma (también en el escaparate), nunca en reposo.
	function buildFire(m) {
		const g = new THREE.Group(); g.name = 'PROP_fuego_hilo'; g.userData.prop = 'fuego_hilo'; g.userData.noCollision = true;
		g.position.copy(facePoint(0.5, 0.74, HEAD_R + 0.2)); m.headG.add(g);
		const threads = [];
		for (const [col, ph, r0] of [['#F2C14E', 0, 0.42], ['#E8622A', Math.PI, 0.3], ['#FFE08A', Math.PI / 2, 0.22]]) {
			const pts = []; for (let i = 0; i <= 24; i++) { const s = i / 24, a = s * 3.6 * Math.PI + ph, r = 0.06 + r0 * s; pts.push(new THREE.Vector3(2.1 * s + Math.cos(a) * r, 1.6 * s * s + Math.sin(a) * r, -2.2 * s)); }
			const mesh = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 96, 0.07, 5, false), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.95 }));
			mesh.userData.ghostSkip = true; mesh.userData.noCollision = true; g.add(mesh); threads.push(mesh);
		}
		g.visible = false;
		return { g, threads, fx: true, kind: 'fuego_hilo' };
	}
	const _p = new THREE.Vector3(), _f = new THREE.Vector3(), _q = new THREE.Quaternion();
	function fireTick(m, F, q, time, ctx) {
		const grow = ease(q / 0.3), fade = 1 - ease((q - 0.82) / 0.18);
		for (const th of F.threads) { const n = th.geometry.index.count; th.geometry.setDrawRange(0, Math.floor((n * grow) / 6) * 6); th.material.opacity = 0.95 * fade; }
		F.g.rotation.z = Math.sin(time * 6) * 0.15; F.g.scale.setScalar(0.85 + 0.15 * grow);
		const parts = ctx && ctx.parts;
		if (!parts || !ctx.dt || fade <= 0.05) return;
		const rate = LOW_END ? 10 : 30;
		if (Math.random() < ctx.dt * rate) {
			F.g.getWorldPosition(_p); m.headG.getWorldQuaternion(_q); _f.set(0, 0, -1).applyQuaternion(_q);
			const k = Math.random() * 3 * grow, sp = 3 + Math.random() * 3;
			parts.spawn({ x: _p.x + _f.x * k, y: _p.y + _f.y * k + Math.random() * 0.6, z: _p.z + _f.z * k, vx: _f.x * sp + (Math.random() - 0.5) * 2, vy: 1.5 + Math.random() * 2, vz: _f.z * sp + (Math.random() - 0.5) * 2, life: 0.8, size: 0.22 + Math.random() * 0.15, color: ['#F2C14E', '#E8622A', '#C0222C'][(Math.random() * 3) | 0], geo: 'plane', alpha: 0.95, grav: 3, spin: 6 });
		}
	}

	// ── Estado por modelo: piezas con muelle, utilería y apertura del apéndice ─────────────────────────────
	function makeEntry(m, e) {
		const o = e.obj;
		let rot = o, rest = e.rest.clone();
		if (o.isMesh) {
			// Pieza suelta (cascabel, pompón, fleco): pivote en el punto de cosido, el lado más cercano a su padre.
			o.updateMatrix(); if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere();
			const bs = o.geometry.boundingSphere, c = bs.center.clone().applyMatrix4(o.matrix), r = bs.radius * Math.max(o.scale.x, o.scale.y, o.scale.z);
			const dir = c.lengthSq() > 1e-6 ? c.clone().negate().normalize() : new THREE.Vector3(0, -1, 0), piv = new THREE.Group();
			piv.position.copy(c).addScaledVector(dir, r * 0.9); piv.name = 'PIV_' + e.kind;
			o.parent.add(piv); o.parent.remove(o); piv.add(o); o.position.sub(piv.position);
			rot = piv; rest = new THREE.Euler();
		}
		// Brazo de palanca: del pivote al centro de la pieza, en el marco del padre.
		m.root.updateMatrixWorld(true);
		const inv = new THREE.Matrix4().copy(rot.matrixWorld).invert(), c = new THREE.Vector3();
		let wsum = 0;
		rot.traverse((x) => { if (!x.isMesh || x.userData.ink) return; if (!x.geometry.boundingSphere) x.geometry.computeBoundingSphere(); const bs = x.geometry.boundingSphere, w = bs.radius + 0.01; c.addScaledVector(bs.center.clone().applyMatrix4(x.matrixWorld).applyMatrix4(inv), w); wsum += w; });
		if (wsum) c.divideScalar(wsum);
		c.applyQuaternion(new THREE.Quaternion().setFromEuler(rest));
		const L = Math.max(0.25, c.length()), dir = c.lengthSq() > 1e-6 ? c.clone().normalize() : new THREE.Vector3(0, 1, 0);
		return { kind: e.kind, side: e.side, rot, rest, dir, L, o: new THREE.Vector3(), w: new THREE.Vector3(), prev: new THREE.Vector3(), vs: new THREE.Vector3(), init: false, ph: Math.random() * TWO_PI, cons: null };
	}
	function ensure(m) {
		let S = m._ma;
		if (S && S.sec === m.sec && S.moldId === m.moldId) return S;
		if (S) for (const pr of S.props) if (pr.g.parent) pr.g.parent.remove(pr.g);
		const sig = sigOf(m), def = sig && SIGS[sig];
		S = m._ma = { sec: m.sec, moldId: m.moldId, sig, sigClip: def ? def.id : null, def, entries: [], props: [], hold: null, open: 0, openShown: -1, appRef: null, appFlap: 0, earAlpha: 1, earMats: null, earInk: null, twitchAt: 1 + Math.random() * 3, lastStep: -1, enforce: true };
		for (const e of m.sec || []) S.entries.push(makeEntry(m, e));
		for (const E of S.entries) E.cons = buildConstraint(m, E);
		const kind = m.moldSpec && m.moldSpec.prop;
		if (kind === 'fuego_hilo') S.props.push(buildFire(m));
		else if (kind && PROPS[kind]) { S.props.push({ g: attachProp(m, kind), fx: false, kind }); S.hold = HOLD[kind]; }
		return S;
	}
	function restSec(S) { for (const E of S.entries) { E.rot.rotation.copy(E.rest); E.o.set(0, 0, 0); E.w.set(0, 0, 0); } }

	// ── Envolvente (§6.3, QA-46) para las piezas con muelle: en el juego activo ninguna sale de 3,4 de ancho, la cola
	// de 1,0 por detrás de la cadera ni lo de la espalda de 1,4. Se mide en el marco de la articulación que las lleva
	// (cabeza, cuello, torso o cadera) con las esquinas de cada malla (sin el contorno de tinta, que es un efecto de la
	// vista previa); si un muelle se pasa, se recorta su giro. Si la maqueta ya se pasa en reposo, solo se impide empeorar.
	const _m4 = new THREE.Matrix4(), _e = new THREE.Euler(), _pt = new THREE.Vector3();
	function backZ(mesh, joint) {
		if (!mesh) return 0;
		mesh.geometry.computeBoundingBox();
		const inv = new THREE.Matrix4().copy(joint.matrixWorld).invert(), b = mesh.geometry.boundingBox;
		let z = -Infinity;
		for (const x of [b.min.x, b.max.x]) for (const y of [b.min.y, b.max.y]) for (const w of [b.min.z, b.max.z]) z = Math.max(z, new THREE.Vector3(x, y, w).applyMatrix4(mesh.matrixWorld).applyMatrix4(inv).z);
		return z;
	}
	function buildConstraint(m, E) {
		const carriers = [m.headG, m.j.neck, m.j.waist, m.j.hips], limbs = ['shL', 'shR', 'elL', 'elR', 'hipL', 'hipR', 'knL', 'knR', 'anL', 'anR'].map((n) => m.j[n]);
		let c = E.rot.parent;
		while (c && !carriers.includes(c) && !limbs.includes(c)) c = c.parent;
		if (!c || limbs.includes(c)) return null;
		m.root.updateMatrixWorld(true);
		const ENV = MOLDC.Envelope, inv = new THREE.Matrix4().copy(E.rot.matrixWorld).invert(), pts = [];
		E.rot.traverse((x) => {
			if (!x.isMesh || x.userData.ink) return;
			x.geometry.computeBoundingBox(); const b = x.geometry.boundingBox;
			for (const px of [b.min.x, b.max.x]) for (const py of [b.min.y, b.max.y]) for (const pz of [b.min.z, b.max.z]) pts.push(new THREE.Vector3(px, py, pz).applyMatrix4(x.matrixWorld).applyMatrix4(inv));
		});
		let zMax = Infinity;
		if (c === m.j.hips && E.kind === 'cola') zMax = backZ(m.j.hips.children.find((x) => x.isMesh && x.material === m.mats.shorts), m.j.hips) + ENV.tailBack;
		else if (c === m.j.waist) zMax = backZ(m.parts.torso, m.j.waist) + ENV.appendixDepth;
		const K = { pts, toCarrier: new THREE.Matrix4().copy(c.matrixWorld).invert().multiply(E.rot.parent.matrixWorld), pos: E.rot.position.clone(), scale: E.rot.scale.clone(), halfW: ENV.width / 2, zMax, allow: 0 };
		K.allow = Math.max(0, excess(E, K, 0, 0, 0)) + 1e-4;
		return K;
	}
	function excess(E, K, ox, oy, oz) {
		_e.set(E.rest.x + ox, E.rest.y + oy, E.rest.z + oz, E.rot.rotation.order);
		_m4.compose(K.pos, _q.setFromEuler(_e), K.scale).premultiply(K.toCarrier);
		let ex = -Infinity;
		for (const p of K.pts) { _pt.copy(p).applyMatrix4(_m4); ex = Math.max(ex, Math.abs(_pt.x) - K.halfW, _pt.z - K.zMax); }
		return ex;
	}
	// Recorta el giro del muelle (o y w) hasta que la pieza cabe en la envolvente.
	function constrain(E) {
		const K = E.cons, o = E.o;
		if (!K || excess(E, K, o.x, o.y, o.z) <= K.allow) return;
		let lo = 0, hi = 1;
		for (let i = 0; i < 6; i++) { const k = (lo + hi) / 2; if (excess(E, K, o.x * k, o.y * k, o.z * k) <= K.allow) lo = k; else hi = k; }
		o.multiplyScalar(lo); E.w.multiplyScalar(0.5 * lo);
	}

	// ── Muelles amortiguados ──────────────────────────────────────────────────────────────────────────────
	const _v = new THREE.Vector3(), _d = new THREE.Vector3(), _c = new THREE.Vector3(), _g = new THREE.Vector3();
	const softClamp = (x, mx) => mx * Math.tanh(x / mx);
	function secondary(m, S, dt, time, soft) {
		if (dt <= 0 || !S.entries.length) return;
		const n = Math.max(1, Math.ceil(dt / SEC_SUB)), h = dt / n;
		if (time >= S.twitchAt) { // tic de oreja
			S.twitchAt = time + TWITCH.every[0] + Math.random() * (TWITCH.every[1] - TWITCH.every[0]);
			const ears = S.entries.filter((E) => E.kind === 'oreja'), E = ears[(Math.random() * ears.length) | 0];
			if (E) { E.w.z += (Math.random() - 0.5) * 2 * TWITCH.kick * soft; E.w.x += Math.random() * TWITCH.kick * 0.5 * soft; }
		}
		for (const E of S.entries) {
			const K = SEC[E.kind] || SEC.oreja, D = E.dir, par = E.rot.parent;
			if (!par) continue;
			_v.setFromMatrixPosition(E.rot.matrixWorld);
			if (!E.init) { E.prev.copy(_v); E.init = true; }
			const px = _v.x, py = _v.y, pz = _v.z;
			_v.sub(E.prev).divideScalar(dt); E.prev.set(px, py, pz);
			if (_v.lengthSq() > SEC_TELEPORT * SEC_TELEPORT) { _v.set(0, 0, 0); E.vs.set(0, 0, 0); }
			_d.copy(E.vs); E.vs.lerp(_v, 1 - Math.exp(-dt / SEC_SMOOTH)); _d.subVectors(E.vs, _d);
			if (_d.lengthSq() > SEC_MAX_DV * SEC_MAX_DV) _d.setLength(SEC_MAX_DV);
			par.getWorldQuaternion(_q).invert();
			_d.applyQuaternion(_q); _c.copy(E.vs).applyQuaternion(_q); _g.set(0, -1, 0).applyQuaternion(_q); _g.y += 1; // gravedad menos la de reposo
			// Inercia: el cambio de velocidad del punto de cosido empuja la pieza al revés (ω = −k · D × Δv / L).
			const kk = (K.kick * soft) / E.L;
			E.w.x -= kk * (D.y * _d.z - D.z * _d.y); E.w.y -= kk * (D.z * _d.x - D.x * _d.z); E.w.z -= kk * (D.x * _d.y - D.y * _d.x);
			// Objetivo: arrastre del aire (−v), caída al tumbarse y reposo vivo.
			const dr = K.drag * soft, gr = K.grav;
			let tx = -dr * (D.y * _c.z - D.z * _c.y) + gr * (D.y * _g.z - D.z * _g.y);
			let ty = -dr * (D.z * _c.x - D.x * _c.z) + gr * (D.z * _g.x - D.x * _g.z);
			let tz = -dr * (D.x * _c.y - D.y * _c.x) + gr * (D.x * _g.y - D.y * _g.x);
			if (K.idle) { const s = K.idle[0] * soft * Math.sin(TWO_PI * K.idle[1] * time + E.ph); if (K.idle[2] === 'x') tx += s; else if (K.idle[2] === 'y') ty += s; else tz += s; }
			const mx = K.max; tx = softClamp(tx, mx); ty = softClamp(ty, mx); tz = softClamp(tz, mx);
			const om = TWO_PI * K.f, kS = om * om, cS = 2 * K.z * om, o = E.o, w = E.w;
			for (let i = 0; i < n; i++) {
				w.x += (kS * (tx - o.x) - cS * w.x) * h; w.y += (kS * (ty - o.y) - cS * w.y) * h; w.z += (kS * (tz - o.z) - cS * w.z) * h;
				o.x += w.x * h; o.y += w.y * h; o.z += w.z * h;
			}
			if (Math.abs(o.x) > mx) { o.x = Math.sign(o.x) * mx; w.x = 0; }
			if (Math.abs(o.y) > mx) { o.y = Math.sign(o.y) * mx; w.y = 0; }
			if (Math.abs(o.z) > mx) { o.z = Math.sign(o.z) * mx; w.z = 0; }
			if (S.enforce) constrain(E);
			E.rot.rotation.set(E.rest.x + o.x, E.rest.y + o.y, E.rest.z + o.z);
		}
	}
	function kick(S, kinds, wx, wy, wz) { for (const E of S.entries) if (kinds.includes(E.kind)) { E.w.x += wx; E.w.y += wy; E.w.z += wz; } }

	// ── Extras de cada firma (piezas del molde, giros del cuerpo y efectos de celebración) ─────────────────
	// Se aplican después del muelle y de la pose: escriben encima (o suman) en las piezas, el giro de la raíz,
	// la voltereta (flip) y la escala visual del cuerpo, que la vista vuelve a poner cada cuadro.
	function puff(m, parts, n, cols, spread) {
		if (!parts) return;
		m.flip.getWorldPosition(_p);
		for (let i = 0; i < n; i++) { const a = Math.random() * TWO_PI, r = Math.random() * spread; parts.spawn({ x: _p.x + Math.cos(a) * r, y: _p.y - 1 + Math.random() * 3, z: _p.z + Math.sin(a) * r, vx: Math.cos(a) * 3, vy: 1 + Math.random() * 2, vz: Math.sin(a) * 3, life: 0.9, size: 0.6 + Math.random() * 0.6, color: cols[(Math.random() * cols.length) | 0], geo: i % 3 ? 'sphere' : 'plane', alpha: 0.85, grav: -1, spin: 4 }); }
	}
	// Escarcha que cae de la chaqueta de cristales (VR-02): copos y cristales que nacen en el cuello y caen girando;
	// burst = estallido al empezar el aullido. Solo en su firma (celebración o escaparate); menos en gama baja.
	function frost(m, parts, dt, burst) {
		m.j.neck.getWorldPosition(_p);
		const n = burst + (Math.random() < dt * (LOW_END ? 12 : 36) ? 1 : 0);
		for (let i = 0; i < n; i++) {
			const a = Math.random() * TWO_PI, r = 0.5 + Math.random() * 0.6, out = burst ? 2.5 : 0.4;
			parts.spawn({ x: _p.x + Math.cos(a) * r, y: _p.y - 0.2 + Math.random() * 0.4, z: _p.z + Math.sin(a) * r, vx: Math.cos(a) * out, vy: burst ? 1.5 : -0.3, vz: Math.sin(a) * out, life: 1.1, size: 0.14 + Math.random() * 0.14, color: ['#DCEFF5', '#3FD6E8', '#ffffff'][(Math.random() * 3) | 0], geo: i % 2 ? 'plane' : 'sphere', alpha: 0.9, grav: 4, spin: 5 });
		}
	}
	const EXTRA = {
		abrazo_oso(m, S, u, t) { const k = bump(u, 0.24, 0.38, 0.8, 0.92); for (const E of S.entries) if (E.kind === 'oreja') E.rot.rotation.z += 0.15 * Math.sin(t * 10 + E.side) * k; },
		baile_cascos(m, S, u, t) { const k = ramp(u, 0, 0.1) * (1 - ramp(u, 0.9, 1)); for (const E of S.entries) if (E.kind === 'oreja') E.rot.rotation.x += 0.12 * Math.abs(Math.sin(t * Math.PI * 2)) * k; },
		remolino_orejas(m, S, u, t) { // una oreja gira como una hélice (lámina REF-10)
			const k = bump(u, 0.12, 0.25, 0.75, 0.88);
			for (const E of S.entries) if (E.kind === 'oreja' && E.side < 0) { E.rot.rotation.z = E.rest.z + 1.25 * k; E.rot.rotation.y = E.rest.y + 16 * t * k; }
		},
		saludo_bigotes(m, S, u, t) { const k = ramp(u, 0, 0.1) * (1 - ramp(u, 0.9, 1)); for (const E of S.entries) if (E.kind === 'cola') E.rot.rotation.y += 0.6 * Math.sin(t * 6) * k; },
		aullido(m, S, u) { const h = bump(u, 0.24, 0.36, 0.78, 0.9); for (const E of S.entries) { if (E.kind === 'cola') E.rot.rotation.x -= 0.6 * h; if (E.kind === 'oreja') E.rot.rotation.x += 0.3 * h; } },
		aullido_hielo(m, S, u, t, c) {
			const h = bump(u, 0.22, 0.34, 0.76, 0.86), sv = bump(u, 0, 0.06, 0.18, 0.26) + bump(u, 0.82, 0.9, 0.97, 1);
			for (const E of S.entries) { if (E.kind === 'cola') E.rot.rotation.x -= 0.55 * h; if (E.kind === 'oreja') E.rot.rotation.x += 0.3 * h - 0.08 * Math.sin(t * 40) * sv; }
			const win = S.def.fx;
			if (c.parts && u >= win[0] && u <= win[1]) frost(m, c.parts, c.dt, u < win[0] + 0.04 ? 6 : 0);
		},
		ola_branquias(m, S, u, t) { const k = ramp(u, 0, 0.08) * (1 - ramp(u, 0.85, 1)), idx = { '-1': 0, 1: 0 }; for (const E of S.entries) if (E.kind === 'branquia') { const i = idx[E.side]++; E.rot.rotation.z -= E.side * 0.3 * Math.sin(t * 8 - i * 0.8) * k; } },
		deslizar(m, S, u, t, c) { if (c.springs && u > 0.12 && u < 0.2) kick(S, ['cascabel', 'fleco', 'cola'], 2 * c.dt * 60, 0, 0); if (c.parts && u > 0.25 && u < 0.62 && Math.random() < c.dt * 20) puff(m, c.parts, 1, ['#ffffff', '#e8f4ff'], 1.2); },
		cascabeleo(m, S, u, t, c) {
			const sh = bump(u, 0, 0.06, 0.5, 0.58);
			if (c.springs) kick(S, ['antena', 'cola', 'oreja', 'cascabel', 'fleco'], 0, 0.9 * Math.sin(t * 17) * sh * c.dt * 60, 0.5 * Math.cos(t * 17) * sh * c.dt * 60);
			if (c.parts && sh > 0.5 && Math.random() < c.dt * 25) puff(m, c.parts, 1, ['#ffffff', '#f4f8ff'], 1.6);
		},
		baile_robot(m, S, u, t, c) { const st = Math.floor(u * ROBOT_KEYS.length); if (st !== S.lastStep) { S.lastStep = st; if (c.springs) kick(S, ['antena'], 2.5, 0, (st % 2 ? 1 : -1) * 3); } },
		aliento_hilo(m, S, u, t, c) {
			const win = S.def.fx, q = (u - win[0]) / (win[1] - win[0]), F = S.props.find((p) => p.fx);
			S.appFlap = -0.2 * (0.5 + 0.5 * Math.sin(t * 11)) * bump(u, 0.2, 0.3, 0.8, 0.9); // alas batiendo
			if (F) { F.g.visible = q >= 0 && q <= 1; if (F.g.visible) fireTick(m, F, q, t, c); }
		},
		flotar(m, S, u, t, c) { m.root.rotation.y += TWO_PI * ease((u - 0.25) / 0.5); if (c.springs) kick(S, ['antena'], 0, 0, 0.6 * Math.sin(t * 5) * c.dt * 60); },
		coronacion(m, S, u, t, c) { S.appFlap = -0.12 * (0.5 + 0.5 * Math.sin(t * 6)) * bump(u, 0.3, 0.4, 0.9, 1); if (c.springs && u > 0.66 && u < 0.7) kick(S, ['cascabel'], 1.5 * c.dt * 60, 0, 0); },
		humo_hilo(m, S, u, t, c) {
			m.root.rotation.y += 2 * TWO_PI * ease((u - 0.22) / 0.3);
			const v = bump(u, 0.34, 0.42, 0.5, 0.58); m.body.scale.multiplyScalar(1 - 0.85 * v); // desaparece en la nube de hilo
			if (c.parts && u > 0.3 && u < 0.6 && Math.random() < c.dt * 40) puff(m, c.parts, 2, ['#cfcfe0', '#8a7ab8', '#4A3A6A', '#F1E6CC'], 2.2);
		},
		voltereta(m, S, u, t, c) {
			m.flip.rotation.x -= TWO_PI * ease((u - 0.24) / 0.32);
			if (c.springs && ((u > 0.2 && u < 0.23) || (u > 0.6 && u < 0.63))) kick(S, ['cascabel'], 0, 0, 2.5 * c.dt * 60);
		},
	};
	function runExtras(m, S, t, ctx) { const f = S.sig && EXTRA[S.sig]; if (f) f(m, S, clamp(t / SIG_DUR, 0, 1), t, ctx); }
	// mode: 'juego' (todo oculto) · 'firma' (durante la firma, en su tramo) · 'escaparate' (utilería de mano a la vista).
	function showProps(m, S, mode, u) {
		const win = (S.def && S.def.win) || [0, 1];
		for (const pr of S.props) {
			if (pr.fx) { if (mode !== 'firma') pr.g.visible = false; continue; } // el fuego lo enciende su extra
			pr.g.visible = mode === 'escaparate' || (mode === 'firma' && u >= win[0] && u <= win[1]);
		}
	}
	function driveAppendix(m, S, target, dt, active, springs) {
		const A = m.appendix;
		if (!A) return;
		if (S.appRef !== A) { S.appRef = A; S.open = 0; S.openShown = -1; S.wing = null; }
		const step = dt / APPENDIX_TIME;
		S.open = target > S.open ? Math.min(target, S.open + step) : Math.max(target, S.open - step);
		let k = clamp(ease(S.open) + (S.open > 0.5 ? S.appFlap : 0), 0, 1);
		if (LASTRE.on) k = wingLag(m, S, k, dt, !!active, !!springs); // [U-14] el pliegue de las alas de Brasa llega después
		if (Math.abs(k - S.openShown) > 1e-4) { A.setOpen(k); A.open = k; S.openShown = k; }
	}
	function earFade(m, S, cam) {
		if (!m.ears || !cam) return;
		m.headG.getWorldPosition(_p);
		const a = clamp((_p.distanceTo(cam.position) - EAR_FADE.near) / (EAR_FADE.far - EAR_FADE.near), EAR_FADE.min, 1);
		if (Math.abs(a - S.earAlpha) < 0.01) return;
		if (!S.earMats) { // materiales propios: el pelo de las orejas es el mismo material que el de la cabeza
			S.earMats = []; S.earInk = [];
			m.ears.traverse((o) => { if (!o.isMesh) return; if (o.userData.ink) { S.earInk.push(o); return; } o.material = o.material.clone(); o.material.transparent = true; S.earMats.push(o.material); });
		}
		S.earAlpha = a;
		for (const mt of S.earMats) { mt.opacity = a; mt.depthWrite = a > 0.98; }
		for (const o of S.earInk) o.visible = a > 0.98;
	}

	// ── En el partido ─────────────────────────────────────────────────────────────────────────────────────
	View.prototype.updateMoldAnim = function (dt) {
		const sim = this.sim;
		if (!sim || !this.models) return;
		const st = sim.state;
		if (st !== this._maState) { if (st === 'Final') this.moldVictory(); this._maState = st; }
		const active = ACTIVE_STATES.has(st), open = OPEN_STATES.has(st), ctx = { parts: this.parts, dt, springs: !LOW_END };
		for (const [p, m] of this.models) {
			if (!m.moldId || !m.sec) continue;
			const S = ensure(m);
			prepareCele(m);
			if (active && m.act && ANIM.Clips[m.act.id] && ANIM.Clips[m.act.id].firma) m.act = null; // la firma no entra en el juego activo
			const a = m.act, sigT = a && a.id === S.sigClip ? this.t - a.t0 : -1, playing = sigT >= 0 && sigT <= SIG_DUR + SIG_BLEND[1];
			const u = playing ? Math.min(sigT, SIG_DUR) / SIG_DUR : 0;
			const unfold = !active && (open || playing || (a && CELE_IDS.has(a.id)));
			S.appFlap = 0; S.enforce = !unfold; // la envolvente manda mientras el apéndice va plegado
			if (ctx.springs) secondary(m, S, dt, this.t, 1); else restSec(S);
			if (LASTRE.on) tipLag(m, S, dt, ctx.springs && LASTRE.tips); // [U-14] la punta de orejas y branquias llega después
			showProps(m, S, playing && !active ? 'firma' : 'juego', u);
			if (playing && !active) runExtras(m, S, Math.min(sigT, SIG_DUR), ctx);
			driveAppendix(m, S, unfold ? 1 : 0, dt, active, ctx.springs);
			if (p === sim.human) earFade(m, S, this.camera);
		}
	};
	// Victoria: al pitar el final, el equipo ganador hace la firma de su molde.
	View.prototype.moldVictory = function () {
		const s = this.sim.score, win = s.A > s.B ? 'A' : s.B > s.A ? 'B' : null;
		if (!win) return;
		for (const [p, m] of this.models) if (p.team === win && m.moldId && m.sec && p.state !== 'Expulsado') { const S = ensure(m); if (S.sigClip) this.playClip(p, S.sigClip); }
	};

	// ── En el escaparate (inventario, Vestidor e inicio): apéndices desplegados, utilería a la vista ─────────
	const _scFrame = Showcase.prototype.frame;
	Showcase.prototype.frame = function (dt) {
		if (this.renderer && !this._maHook) { // el ajuste va justo antes de dibujar, después de la pose del escaparate
			const r = this.renderer, render = r.render.bind(r);
			r.render = (scene, cam) => { if (this._maPre) { const f = this._maPre; this._maPre = null; f(); } render(scene, cam); };
			this._maHook = true;
		}
		for (const it of this.items) if (it.m.moldId && it.m.sec) { ensure(it.m); prepareCele(it.m); }
		this._maPre = () => showcaseTick(this, dt);
		return _scFrame.call(this, dt);
	};
	function showcaseTick(sc, dt) {
		const ctx = { parts: sc.parts, dt, springs: !LOW_END };
		for (const it of sc.items) {
			const m = it.m;
			if (!m.moldId || !m.sec) continue;
			const S = ensure(m), playing = it.cele >= 0 && it.cele <= SIG_DUR && CELE_CLIP[m.cele] === S.sigClip;
			m.flip.rotation.x = 0; m.body.scale.setScalar(1);
			const mv = !!sc.matchView && !playing; // [B_vestidor] «Así te verán en el partido»: apéndice plegado y sin utilería
			if (it.cele < 0 && S.hold && !mv) { const pose = {}; blendInto(pose, clipPose('A-01', sc.t + it.ph), 1); blendInto(pose, S.hold, 1); poseRig(m, pose); }
			S.appFlap = 0; S.enforce = false;
			if (ctx.springs) secondary(m, S, dt, sc.t + it.ph, SHOWCASE_SOFT); else restSec(S);
			showProps(m, S, playing ? 'firma' : 'escaparate', playing ? it.cele / SIG_DUR : 0);
			for (const pr of S.props) if (!pr.fx) pr.g.visible = !mv; // en el escaparate la utilería de mano se ve (no en la vista de partido)
			if (playing) runExtras(m, S, it.cele, ctx);
			driveAppendix(m, S, mv ? 0 : 1, dt, false, ctx.springs);
		}
	}

	// ═══════════════════════════════════════════════════════════════════════════════════════════════════════
	// [U-14] «Anima un juguete con lastre» (Biblia Master Visual & 4D: «El peso llega antes que el hilo»).
	// La vista (05_render.js, syncActors) calcula la pose base; esta capa va DESPUÉS, en el mismo cuadro, y es la que
	// deja escrita cada articulación según la misma regla que el juego (Logic/AnimationRules.poseStack con
	// Config.Animation.Sources): una única fuente por articulación y estado.
	// · Carrera: zancada con apoyos (el pie de apoyo retrocede a la velocidad del cuerpo; cadencia y paso de
	//   AnimationRules.stride), cabeza con retraso (muelle del cuello) y lastre (la cadera se hunde y se balancea).
	// · Recepción: la manopla visible va al punto de agarre del balón que lleva el simulador (dos huesos).
	// · Lanzamiento: el torso gira con la carga y la suelta alinea A-17 con su marca; el codo completa el arco.
	// · Caída: cede a un ragdoll de muelles que parte de la pose visible; al levantarse se mezcla desde ella.
	// · Retraso extra: punta de las orejas de Turbo (M-03), de las branquias de Axo (M-06) y pliegue de las alas de
	//   Brasa (M-11).
	// Todo es visual: no toca p.x/p.y/p.z, la hitbox ni los tiempos del simulador. Medidas: tools/animtest_lastre.js.
	// ═══════════════════════════════════════════════════════════════════════════════════════════════════════
	const LC = ANIM, LS = LC.Sources;
	const LASTRE = { on: !!(LS && LC.Stride && LC.Throw && LC.Grip), tips: true };
	const J_NAME = { hips: 'Root', waist: 'Waist', neck: 'Neck', shL: 'LeftShoulder', shR: 'RightShoulder', elL: 'LeftElbow', elR: 'RightElbow', hipL: 'LeftHip', hipR: 'RightHip', knL: 'LeftKnee', knR: 'RightKnee', anL: 'LeftAnkle', anR: 'RightAnkle' };
	const LEGS = ['hipL', 'knL', 'anL', 'hipR', 'knR', 'anR'], ARMS = { L: ['shL', 'elL'], R: ['shR', 'elR'] };
	const SOFT_SENSE = 0.08, SENSE_MAX = 160, GAIT_IN = 0.12, GAIT_MIX = 0.14, LIE = { f: 2.2, fUp: 4.5, z: 0.9 }; // … · mezcla al cambiar de clip · muelle del cuerpo al tumbarse (f) y al levantarse (fUp) // [PROTO] suavizado y tope de la aceleración leída · entrada de la zancada (s)
	const RAG = { f: 1.6, z: 0.4, kick: 1.2, vmax: 30 }; // [PROTO] ragdoll de la vista previa (no hay física de trapo en el simulador)
	const TIP = { f: 1.7, z: 0.22, gain: 0.5, max: 0.3 }; // [PROTO] retraso de la punta (orejas, branquias): muelle más lento que el de la pieza
	const WING = { f: 1.6, z: 0.3, kick: 0.004, maxPlay: 0.05 }; // [PROTO] retraso del pliegue de las alas; maxPlay = abertura máx. en juego
	const TIP_KIND = { M03: 'oreja', M06: 'branquia' }, WING_MOLD = { M11: true };

	// ── Reglas: las mismas fórmulas que Logic/AnimationRules.luau (probadas en tests/specs/u14_lastre.spec) ──
	const AR = {
		smooth: (x) => { x = clamp(x, 0, 1); return x * x * (3 - 2 * x); },
		spring(s, i, target, dt, f, z) { if (dt <= 0) return; const w = TWO_PI * f, n = Math.max(1, Math.ceil(dt * 120)), h = dt / n; let x = s[i], v = s[i + 1]; for (let k = 0; k < n; k++) { v += (w * w * (target - x) - 2 * z * w * v) * h; x += v * h; } s[i] = x; s[i + 1] = v; },
		headLagTarget(aF, aR, vF, turn) { const H = LC.HeadLag; return [clamp(H.PerAccel * aF + H.PerSpeed * vF, -H.Max, H.Max), clamp(H.PerAccel * aR, -H.Max, H.Max), clamp(-H.PerTurn * turn, -H.Max, H.Max)]; },
		ballastTarget(aU, aF, aR) { const B = LC.Ballast; return [clamp(B.DropPerAccel * aU, -B.MaxDrop * 0.5, B.MaxDrop), clamp(B.TiltPerAccel * aF, -B.MaxTilt, B.MaxTilt), clamp(B.TiltPerAccel * aR, -B.MaxTilt, B.MaxTilt)]; },
		stride(id, speed) {
			const S = LC.Stride, g = S.Clips[id], c = ANIM.Clips[id];
			if (!g || !c) return { rate: 1, step: 0, skate: 0, duty: 0.5 };
			const stance = g.duty * c.duration, k = clamp((speed - g.speed[0]) / (g.speed[1] - g.speed[0]), 0, 1), want = g.step[0] + (g.step[1] - g.step[0]) * k;
			const rate = clamp((speed * stance) / want, S.RateMin, S.RateMax), step = clamp((speed * stance) / rate, 0, S.MaxStep);
			return { rate, step, skate: speed - (step * rate) / stance, duty: g.duty };
		},
		gaitFoot(ph, duty) {
			ph = ((ph % 1) + 1) % 1;
			if (ph < duty) return [0.5 - ph / duty, 0, true];
			const u = (ph - duty) / (1 - duty), m = -Math.min((1 - duty) / duty, LC.Stride.Match), u2 = u * u, u3 = u2 * u;
			return [(2 * u3 - 3 * u2 + 1) * -0.5 + (u3 - 2 * u2 + u) * m + (-2 * u3 + 3 * u2) * 0.5 + (u3 - u2) * m, Math.sin(Math.PI * u) ** 2, false];
		},
		twoBone(dist, a, b) { const reach = a + b, d = clamp(dist, Math.abs(a - b) + 1e-4, reach - 1e-4); return [Math.acos(clamp((a * a + d * d - b * b) / (2 * a * d), -1, 1)), Math.PI - Math.acos(clamp((a * a + b * b - d * d) / (2 * a * b), -1, 1)), Math.max(0, dist - reach)]; },
		// Centro del balón c (marco del torso, origen en el hombro) → punto de la palma. `palm` = radio de la manopla.
		gripContact(c, radius, palm, side, reach, out) {
			const G = LC.Grip, R = radius + palm;
			const on = (ax, ay, az) => { const dx = ax - c.x, dy = ay - c.y, dz = az - c.z, l = Math.sqrt(dx * dx + dy * dy + dz * dz); return l < 1e-6 ? out.set(c.x, c.y, c.z - R) : out.set(c.x + (dx / l) * R, c.y + (dy / l) * R, c.z + (dz / l) * R); };
			let lo = 0, hi = 1, best = 0;
			if (on(side * G.Spread, -G.Drop, 0).length() <= reach) return 0;
			for (let i = 0; i < 7; i++) { const k = (lo + hi) / 2; if (on(side * G.Spread * k, -G.Drop * k, 0).length() <= reach) { lo = k; best = k; } else hi = k; }
			return Math.max(0, on(side * G.Spread * best, -G.Drop * best, 0).length() - reach);
		},
		throwTime(chargeFor, sinceRelease) { const T = LC.Throw, mark = ANIM.Clips[T.Clip].marks[T.Mark][0]; return sinceRelease !== null && sinceRelease !== undefined ? mark + Math.max(0, sinceRelease) : clamp(chargeFor || 0, 0, T.Hold); },
		throwChain(t) { const T = LC.Throw, p = (w) => AR.smooth((t - w[0]) / (w[1] - w[0])); return { coil: AR.smooth(t / T.Coil), torso: p(T.Torso), shoulder: p(T.Shoulder), elbow: p(T.Elbow) }; },
		recoverBlend(since) { const T = LC.Recover.Blend; return T <= 0 ? 1 : AR.smooth(since / T); },
		syncedTime(id, mark, elapsed, serverAt) { const c = ANIM.Clips[id], m = c && c.marks && c.marks[mark] && c.marks[mark][0]; if (!m || serverAt <= 0) return elapsed; return elapsed < serverAt ? (elapsed * m) / serverAt : m + (elapsed - serverAt); },
		claims(name, joint, state, layers) { const L = layers[name]; if (!L || L.w <= 0 || !L.j[joint]) return false; const st = LS.States[name]; if (st && !st[state]) return false; const js = LS.Joints[name]; return !js || js[J_NAME[joint]] === true; },
		poseStack(joint, state, layers) {
			if (LS.Ragdoll[state]) return ['Ragdoll'];
			const out = [], only = LS.Exclusive[state];
			if (only && layers[only] && layers[only].w > 0) { if (AR.claims(only, joint, state, layers)) out.push(only); return out; }
			for (const name of LS.Order) if (AR.claims(name, joint, state, layers)) { out.push(name); if (layers[name].w >= 1) break; }
			return out;
		},
		additiveAllowed(layer, joint, source) { if (source === 'Ragdoll' || LS.Rigid[source]) return false; const js = LS.Additive[layer]; return js === true || !!(js && js[J_NAME[joint]]); },
	};

	// ── Clips que cambian con el encargo (se registran aquí, como A-16; 05b_anim.js no se toca) ──────────────
	// A-02…A-04: tronco y brazos de la zancada (las piernas las escribe la zancada con apoyos, más abajo, con la
	// velocidad real). ph = 0 es la pisada del pie izquierdo; manoplas en contrafase y codo doblado.
	function strideUpper(id) {
		return (t, d) => {
			const g = LC.Stride.Clips[id], ph = t / d, st = AR.stride(id, (g.speed[0] + g.speed[1]) / 2), c = Math.cos(TWO_PI * (ph + 0.25 - st.duty / 2)), sway = Math.cos(TWO_PI * (ph - st.duty / 2)), beat = -Math.cos(2 * TWO_PI * (ph - st.duty / 2)), a = g.arm;
			const x = [AR.gaitFoot(ph, st.duty), AR.gaitFoot(ph + 0.5, st.duty)]; // piernas de reserva (sin apoyos): balanceo simple
			return P({
				hips: [0, 0, sway * 0.035], waist: [g.lean, c * 0.12 * (a + 0.2), -sway * 0.02], neck: [-g.lean * 0.55, -c * 0.08 * (a + 0.2), 0],
				shL: [-c * a, 0, 0.16 + a * 0.15], shR: [c * a, 0, -0.16 - a * 0.15], elL: [-(0.85 + a * 0.3 + Math.max(0, -c) * 0.3), 0, 0], elR: [-(0.85 + a * 0.3 + Math.max(0, c) * 0.3), 0, 0],
				hipL: [x[0][0] * 0.9, 0, 0], hipR: [x[1][0] * 0.9, 0, 0], knL: [x[0][1] * 0.9, 0, 0], knR: [x[1][1] * 0.9, 0, 0],
				y: -crouchFor(st.step, 1.5, g.bob) + beat * g.bob,
			});
		};
	}
	const crouchFor = (step, leg, bob) => leg - Math.sqrt(Math.max((leg * LC.Stride.Extend) ** 2 - (step * step) / 4, 0.01)) + bob + 0.02;
	// A-17 en dos tiempos. La vista lo dispara en la SUELTA (evento «pass»): su t = 0 es la marca «Suelta», así que
	// aquí t es el tiempo desde la suelta y la carga previa (torso girado) la pone la capa de lanzamiento.
	function throwPose(tl) {
		const k = AR.throwChain(tl), held = k.coil * (1 - k.torso), cocked = k.coil * (1 - k.shoulder), yaw = -0.66 * held + 0.52 * k.torso, lean = -0.12 * held + 0.3 * k.torso;
		return P({
			waist: [lean, yaw, 0], neck: [-lean * 0.5, -yaw * 0.6, 0],
			shR: [-0.96 * cocked + 1.83 * k.shoulder, 0, -0.1 - 0.44 * cocked], elR: [-1.83 * k.coil * (1 - k.elbow), 0, 0],
			shL: [0.87 * cocked - 0.61 * k.shoulder, 0, 0.25 + 0.3 * k.shoulder], elL: [-(0.2 + 0.96 * cocked), 0, 0],
			y: -0.2 * held - 0.08 * k.torso * (1 - k.elbow),
		});
	}
	if (LASTRE.on) {
		for (const id of ['A-02', 'A-03', 'A-04']) CLIPS[id] = strideUpper(id);
		const mark = ANIM.Clips[LC.Throw.Clip].marks[LC.Throw.Mark][0];
		CLIPS[LC.Throw.Clip] = (t) => throwPose(mark + t);
	}

	// ── Estado por modelo y medidas leídas del propio modelo (no hay medidas visuales fijas) ────────────────
	const _v1 = new THREE.Vector3(), _v2 = new THREE.Vector3(), _v3 = new THREE.Vector3(), _q1 = new THREE.Quaternion(), _q2 = new THREE.Quaternion(), _q3 = new THREE.Quaternion();
	const DOWN_V = new THREE.Vector3(0, -1, 0), X_AX = new THREE.Vector3(1, 0, 0), Y_AX = new THREE.Vector3(0, 1, 0);
	function gloveOf(m, side) {
		const el = m.j['el' + side];
		for (const c of el.children) if (c.isMesh && c.material === m.mats.glove) { if (!c.geometry.boundingSphere) c.geometry.computeBoundingSphere(); return { y: c.position.y, r: c.geometry.boundingSphere.radius * c.scale.x }; }
		return { y: -1.12, r: 0.5 };
	}
	function geoOf(m) {
		const j = m.j, g = gloveOf(m, 'R'), thigh = j.knL.position.length(), shin = j.anL.position.length();
		return { upper: j.elL.position.length(), lower: Math.abs(g.y), palm: g.r, gloveY: g.y, thigh, shin, leg: thigh + shin, ankleY: j.hips.position.y + j.hipL.position.y - thigh - shin, flipY: 3 };
	}
	function lastreOf(m) {
		return m._la || (m._la = {
			geo: geoOf(m), head: [0, 0, 0, 0, 0, 0], bal: [0, 0, 0, 0, 0, 0], sense: null, gaitW: 0, crouch: 0,
			grip: { L: { w: 0, q: new THREE.Quaternion(), el: 0, miss: 0, point: null }, R: { w: 0, q: new THREE.Quaternion(), el: 0, miss: 0, point: null } },
			throw: null, rag: null, recover: null, src: {}, act: null, actT0: 0, shown: null,
			prev: null, prevDt: 0, lie: [0, 0], contact: { L: false, R: false }, locoRef: null, frac: 0, gaitNow: { step: 0, duty: 0.5 }, gaitFrom: null, gaitMix: 1,
		});
	}

	// Velocidad, aceleración y giro del cuerpo en su propio marco, leídos de la posición del simulador (solo lectura).
	function sense(S, p, m, dt) {
		const yaw = m.root.rotation.y;
		let s = S.sense;
		if (!s || dt <= 0) { if (!s) S.sense = { x: p.x, y: p.y, z: p.z, v: [0, 0, 0], acc: [0, 0, 0], yaw, turn: 0 }; return S.sense; }
		let wx = (p.x - s.x) / dt, wy = (p.y - s.y) / dt, wz = (p.z - s.z) / dt;
		if (wx * wx + wy * wy + wz * wz > SEC_TELEPORT * SEC_TELEPORT) { wx = wy = wz = 0; s.v = [0, 0, 0]; } // saque, banquillo…
		s.x = p.x; s.y = p.y; s.z = p.z;
		// Marco del cuerpo: delante = (fx, fz), derecha = (−fz, fx).
		const f = wx * p.fx + wz * p.fz, r = -wx * p.fz + wz * p.fx, k = 1 - Math.exp(-dt / SOFT_SENSE), nv = [lerp(s.v[0], f, k), lerp(s.v[1], wy, k), lerp(s.v[2], r, k)];
		for (let i = 0; i < 3; i++) s.acc[i] = clamp((nv[i] - s.v[i]) / dt, -SENSE_MAX, SENSE_MAX);
		s.v = nv;
		s.turn += (angDiff(s.yaw, yaw) / dt - s.turn) * k; s.yaw = yaw;
		return s;
	}

	// Extremidad de dos huesos: gira `first` (hombro o cadera, hijo de `parent`) y devuelve la flexión de la media.
	// bend = +1 dobla hacia delante (codo), −1 hacia atrás (rodilla). Deja el giro de `first` en `outQ`.
	function limb(parent, first, targetWorld, upper, lower, bend, twist, outQ) {
		_v1.copy(targetWorld); parent.worldToLocal(_v1); _v1.sub(first.position);
		const dist = _v1.length(), r = AR.twoBone(dist, upper, lower);
		if (dist > 1e-4) _v1.divideScalar(dist); else _v1.set(0, -1, 0);
		if (_v1.y > 0.9999) outQ.setFromAxisAngle(X_AX, Math.PI); else outQ.setFromUnitVectors(DOWN_V, _v1);
		if (twist) outQ.multiply(_q3.setFromAxisAngle(Y_AX, twist));
		outQ.multiply(_q3.setFromAxisAngle(X_AX, -bend * r[0]));
		return { flex: r[1], miss: r[2] };
	}
	// Punto de agarre del balón para una mano (mundo): el del simulador (centro y radio del balón que lleva) según
	// AnimationRules.gripContact. Es el punto al que debe ir el centro de la manopla visible.
	function gripPoint(m, G, side, ball, radius, out) {
		const sh = m.j['sh' + side], waist = m.j.waist;
		_v2.set(ball.x, ball.y, ball.z); waist.worldToLocal(_v2); _v2.sub(sh.position);
		const miss = AR.gripContact(_v2, radius, G.palm, side === 'L' ? -1 : 1, G.upper + G.lower, out);
		out.add(sh.position); waist.localToWorld(out);
		return miss;
	}

	// ── Capas que quieren escribir (para la regla): quién reclama qué articulación este cuadro ─────────────
	const setOf = (list) => { const o = {}; for (const n of list) o[n] = true; return o; };
	const ALL_J = setOf(JOINTS), LEG_J = setOf(LEGS);
	function poseJoints(pose) { const o = {}; if (pose) { for (const n of JOINTS) if (pose[n]) o[n] = true; if (pose.y !== undefined) o.hips = true; } return o; }
	function layersOf(view, p, m, S) {
		const L = { Locomocion: { j: ALL_J, w: 1 } }, hL = p.hands.L.kind, hR = p.hands.R.kind, t = view.t;
		const manos = {};
		if (hL === 'Balon' && hR === 'Balon') Object.assign(manos, poseJoints(clipPose('A-13', 0)));
		else if (hL === 'Balon' || hR === 'Balon') Object.assign(manos, poseJoints(clipPose('A-12', 0)));
		for (const s of ['L', 'R']) if (p.hands[s].kind !== 'Libre' || p.hands[s].seeking) { manos['sh' + s] = true; manos['el' + s] = true; }
		L.Manos = { j: manos, w: 1 };
		if ((p.catapult && p.catapult.role) || p.state === 'Expulsado') L.Postura = { j: ALL_J, w: 1 };
		const grip = {};
		for (const s of ['L', 'R']) if (S.grip[s].want || S.grip[s].w > 0) for (const n of ARMS[s]) grip[n] = true;
		if (Object.keys(grip).length) L.Agarre = { j: grip, w: 1 };
		if (S.throw && S.throw.w > 0) L.Lanzar = { j: poseJoints(throwPose(0)), w: S.throw.w };
		if (m.act && ANIM.Clips[m.act.id]) {
			const id = m.act.id, el = t - m.act.t0, w = clipWeight(id, el);
			if (id === LC.Throw.Clip) L.Lanzar = { j: poseJoints(throwPose(0)), w: Math.max(w, L.Lanzar ? L.Lanzar.w : 0) };
			else if (ANIM.Clips[id].firma || CELE_IDS.has(id)) L.Catalogo = { j: poseJoints(clipPose(id, el)), w };
			else L.Accion = { j: poseJoints(clipPose(id, el)), w };
		}
		if (m.gest) L.Gesto = { j: poseJoints(clipPose(m.gest.id, t - m.gest.t0)), w: clipWeight(m.gest.id, t - m.gest.t0) };
		if (S.gaitW > 0) L.Zancada = { j: LEG_J, w: S.gaitW };
		return L;
	}
	// Peso con el que una fuente rígida escribe una articulación: 0 si no está en su pila; si está, lo que dejan sin
	// tapar las que tiene encima (las que entran o salen con peso < 1).
	function rigidWeight(stack, layers, name) { let un = 1; for (const s of stack) { if (s === name) return un; un *= 1 - layers[s].w; } return 0; }

	// ── Ragdoll de la vista previa: muelles por articulación que PARTEN de la pose visible ───────────────────
	// (En el juego manda la física del servidor; aquí el simulador no tiene trapo, así que se imita.)
	const LIMP = {
		'-1': P({ shL: [2.5, 0, 0.9], shR: [2.2, 0, -0.7], elL: [-0.5, 0, 0], elR: [-0.9, 0, 0], hipL: [-0.15, 0, 0.3], hipR: [0.12, 0, -0.38], knL: [0.5, 0, 0], knR: [0.15, 0, 0], neck: [0.25, 0.5, 0], waist: [-0.1, 0.1, 0.05] }), // boca abajo
		1: P({ shL: [0.3, 0, 1.3], shR: [-0.2, 0, -1.1], elL: [-0.4, 0, 0], elR: [-0.7, 0, 0], hipL: [0.35, 0, 0.4], hipR: [0.1, 0, -0.32], knL: [0.6, 0, 0], knR: [0.2, 0, 0], neck: [-0.15, -0.4, 0.1], waist: [0.1, -0.1, 0] }), // boca arriba
	};
	function eulerOf(name, c) { // la misma conversión que syncActors (05_render.js)
		if (name === 'shL' || name === 'shR' || name === 'hipL' || name === 'hipR') return [c[0], c[1], -c[2]];
		if (name === 'elL' || name === 'elR' || name === 'knL' || name === 'knR') return [-c[0], 0, 0];
		if (name === 'anL' || name === 'anR') return [c[0], 0, 0];
		return [-c[0], c[1], c[2]];
	}
	function ragdollStep(S, p, m, dt) {
		let R = S.rag;
		if (!R) { // primer cuadro caído: muelles en la pose VISIBLE, con un empujón según el golpe
			const sp = Math.min(1.5, hyp(p.vx, p.vz) / 14 + 0.4);
			R = S.rag = { x: {}, v: {}, tgt: {}, dir: 0 };
			const e = new THREE.Euler(), e0 = new THREE.Euler(), wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
			for (const n of JOINTS) {
				if (S.shown) e.setFromQuaternion(S.shown[n]); else e.copy(m.j[n].rotation);
				R.x[n] = [e.x, e.y, e.z];
				// Cada articulación sigue con la velocidad que llevaba (más un empujón del golpe): nada se para en seco.
				const v = [0, 0, 0];
				if (S.prev && S.prevDt > 0) { e0.setFromQuaternion(S.prev[n]); v[0] = wrap(e.x - e0.x) / S.prevDt; v[1] = wrap(e.y - e0.y) / S.prevDt; v[2] = wrap(e.z - e0.z) / S.prevDt; }
				R.v[n] = [clamp(v[0], -RAG.vmax, RAG.vmax) + (Math.random() - 0.5) * RAG.kick * sp, clamp(v[1], -RAG.vmax, RAG.vmax) + (Math.random() - 0.5) * RAG.kick * sp * 0.5, clamp(v[2], -RAG.vmax, RAG.vmax) + (Math.random() - 0.5) * RAG.kick * sp];
			}
		}
		if (R.dir !== m.lieDir) { R.dir = m.lieDir; const T = LIMP[m.lieDir < 0 ? '-1' : 1]; for (const n of JOINTS) R.tgt[n] = eulerOf(n, T[n] || [0, 0, 0]); }
		for (const n of JOINTS) {
			const x = R.x[n], v = R.v[n], tg = R.tgt[n], st = [0, 0];
			for (let i = 0; i < 3; i++) { st[0] = x[i]; st[1] = v[i]; AR.spring(st, 0, tg[i], dt, RAG.f, RAG.z); x[i] = st[0]; v[i] = st[1]; }
			m.j[n].rotation.set(x[0], x[1], x[2]);
			// La pose base de la vista sigue a la visible: al levantarse, su mezcla también parte de aquí.
			const c = m.cur[n] || (m.cur[n] = [0, 0, 0]);
			if (n === 'shL' || n === 'shR' || n === 'hipL' || n === 'hipR') { c[0] = x[0]; c[1] = x[1]; c[2] = -x[2]; }
			else if (n === 'elL' || n === 'elR' || n === 'knL' || n === 'knR') { c[0] = -x[0]; c[1] = 0; c[2] = 0; }
			else if (n === 'anL' || n === 'anR') { c[0] = x[0]; c[1] = 0; c[2] = 0; }
			else { c[0] = -x[0]; c[1] = x[1]; c[2] = x[2]; }
			S.src[n] = 'Ragdoll';
		}
	}

	// ── Antes de la pose base: cadencia de la zancada y marcas sincronizadas ────────────────────────────────
	function before(view, p, m, dt) {
		const S = lastreOf(m), sim = view.sim;
		// Cadencia de AnimationRules.stride: la vista avanza la fase con su regla antigua; aquí se compensa la diferencia.
		if (m.loco && dt > 0 && LC.Stride.Clips[m.loco.id] && p.state !== 'Aire') {
			const id = m.loco.id, ref = id === 'A-04' ? C.Body.SprintSpeed : STRIDE_REF[id] || 0, old = ref ? clamp(p.speed / ref, 0.6, 1.6) : 1;
			m.loco.ph += dt * (AR.stride(id, p.speed).rate - old);
		}
		// Levantarse: la marca «De pie» coincide con el final de Levantándose del simulador (Body.GetUpAnim).
		if (m.act && ANIM.Clips[m.act.id] && ANIM.Clips[m.act.id].marks && ANIM.Clips[m.act.id].marks.DePie) {
			if (S.act !== m.act) { S.act = m.act; S.actT0 = m.act.t0; }
			m.act.t0 = view.t - AR.syncedTime(m.act.id, 'DePie', view.t - S.actT0, C.Body.GetUpAnim);
		}
		// Lanzamiento: la carga (pase mantenido del jugador o pase ya decidido del bot) gira el torso antes de soltar.
		const holder = sim.ball.holder === p, T = LC.Throw, mark = ANIM.Clips[T.Clip].marks[T.Mark][0], blend = ANIM.Clips[T.Clip].blend;
		let chargeFor = null, toRelease = null;
		if (holder && p.passStart !== null && p.passStart !== undefined) chargeFor = sim.t - p.passStart;
		else if (holder && p.brain && p.brain.pendingThrow) { const pt = p.brain.pendingThrow; chargeFor = sim.t - (pt.at - pt.charge); toRelease = pt.at - sim.t; }
		const released = m.act && m.act.id === T.Clip;
		if (chargeFor !== null && !released) {
			const th = S.throw || (S.throw = { w: 0, tl: 0 });
			th.tl = AR.throwTime(chargeFor, null);
			if (toRelease !== null) th.tl = Math.max(th.tl, Math.min(mark, mark - toRelease)); // el bot sabe cuándo suelta: el torso ya gira hacia delante
			th.w = Math.min(1, th.w + dt / Math.max(blend[0], 1e-3));
		} else if (S.throw) {
			// Al soltar entra el clip (peso de entrada de A-17) y la carga sale al mismo ritmo; sin pase, se deshace.
			S.throw.w -= dt / Math.max(released ? blend[0] : blend[1], 1e-3);
			if (S.throw.w <= 0) S.throw = null;
		}
	}

	// ── Después de la pose base: una fuente por articulación ───────────────────────────────────────────────
	function after(view, p, m, dt) {
		const S = lastreOf(m);
		resolve(view, p, m, dt, S);
		// Pose visible de este cuadro: de aquí parten el ragdoll al caer y la mezcla al levantarse.
		if (!S.shown) { S.shown = {}; S.prev = {}; for (const n of JOINTS) { S.shown[n] = new THREE.Quaternion().copy(m.j[n].quaternion); S.prev[n] = new THREE.Quaternion(); } }
		if (dt > 0) { for (const n of JOINTS) { S.prev[n].copy(S.shown[n]); S.shown[n].copy(m.j[n].quaternion); } S.prevDt = dt; }
	}
	function resolve(view, p, m, dt, S) {
		const G = S.geo, j = m.j, sim = view.sim, st = p.state, b = sim.ball;
		const s = sense(S, p, m, dt);
		// Tumbarse y levantarse: el mismo objetivo que la vista, seguido con un muelle (el cuerpo arranca despacio en vez
		// de salir a velocidad máxima en el primer cuadro). Solo visual: la raíz del simulador no cambia.
		AR.spring(S.lie, 0, st === 'Caido' ? 1 : st === 'Levantandose' ? Math.max(0, 1 - p.stateT / C.Body.GetUpAnim) : 0, dt, st === 'Caido' ? LIE.f : LIE.fUp, LIE.z);
		const lie = (S.lie[0] = clamp(S.lie[0], 0, 1));
		m.flip.rotation.x = lie * (Math.PI / 2) * m.lieDir + (st === 'Lanzado' ? -m.spin : 0);
		m.flip.position.y = lerp(3 + (m.cur.y || 0), 0.95, lie);
		// Caída: cede al ragdoll (peso 0 de la animación). Recuperación: captura de la pose visible.
		if (LS.Ragdoll[st]) {
			ragdollStep(S, p, m, dt);
			S.gaitW = 0; S.grip.L.w = S.grip.R.w = 0; S.throw = null; S.recover = null;
			for (let i = 0; i < 6; i++) { S.head[i] *= 0.9; S.bal[i] *= 0.9; }
			return;
		}
		if (S.rag) { // acaba de levantarse: mezcla desde la pose visible
			S.recover = { at: view.t, from: {} };
			for (const n of JOINTS) S.recover.from[n] = S.shown[n].clone();
			S.rag = null;
		}
		const onGround = p.y < 0.05 && st === 'Erguido' && lie < 0.02;

		// Manos: ¿qué quiere agarrar cada una? (el balón que lleva, o el que llega si la mano lo busca)
		const ballDist = hyp(b.x - p.x, b.z - p.z);
		for (const sd of ['L', 'R']) {
			const g = S.grip[sd], h = p.hands[sd];
			g.want = (h.kind === 'Balon' && b.holder === p) ? 'hold' : (h.seeking && h.kind === 'Libre' && !b.holder && ballDist <= LC.Grip.Present + BR) ? 'seek' : null;
		}
		// Zancada: de pie y en el suelo. Entra y sale con su mezcla.
		const strideId = m.loco && LC.Stride.Clips[m.loco.id] ? m.loco.id : null;
		S.gaitW = clamp(S.gaitW + (onGround && m.loco ? 1 : -1) * (dt / GAIT_IN), 0, 1);

		const layers = layersOf(view, p, m, S), stack = {}, src = S.src;
		for (const n of JOINTS) { stack[n] = AR.poseStack(n, st, layers); src[n] = stack[n][0] || 'Reposo'; }

		// Lanzar (carga): tronco girado hacia atrás mientras las palmas siguen en el balón.
		if (S.throw && S.throw.w > 0) {
			const pose = throwPose(S.throw.tl), w = S.throw.w;
			for (const n of JOINTS) {
				if (!pose[n] || !stack[n].includes('Lanzar') || src[n] === 'Agarre' || src[n] === 'Catalogo' || src[n] === 'Postura') continue;
				const e = eulerOf(n, pose[n]); _q1.setFromEuler(new THREE.Euler(e[0], e[1], e[2])); j[n].quaternion.slerp(_q1, w);
			}
			if (stack.hips.includes('Lanzar')) m.flip.position.y += pose.y * w * (1 - lie);
		}
		// Aditivas con muelle: retraso de cabeza y lastre.
		const H = LC.HeadLag, B = LC.Ballast, ht = AR.headLagTarget(s.acc[0], s.acc[2], s.v[0], s.turn), bt = AR.ballastTarget(s.acc[1], s.acc[0], s.acc[2]);
		for (let i = 0; i < 3; i++) { AR.spring(S.head, i * 2, ht[i], dt, H.Freq, H.Damping); AR.spring(S.bal, i * 2, bt[i], dt, B.Freq, B.Damping); }
		const up = 1 - lie;
		const springsOn = !LOW_END; // movimiento secundario: apagado en gama baja, como orejas y colas
		if (springsOn && AR.additiveAllowed('CabezaRetraso', 'neck', src.neck)) { j.neck.rotation.x += S.head[0] * up; j.neck.rotation.z += S.head[2] * up; j.neck.rotation.y += S.head[4] * up; }
		if (springsOn && AR.additiveAllowed('Lastre', 'hips', src.hips)) {
			// La cadera es el lastre (su articulación está a la altura del centro de masas): se hunde y el cuerpo se balancea sobre ella.
			j.hips.rotation.x += S.bal[2] * up; j.hips.rotation.z += S.bal[4] * up; m.flip.position.y -= S.bal[0] * up;
		}
		// La cadera baja lo justo para el paso real (el clip trae el de la velocidad media).
		if (strideId) { const g = LC.Stride.Clips[strideId], real = AR.stride(strideId, p.speed), mid = AR.stride(strideId, (g.speed[0] + g.speed[1]) / 2); S.crouch = lerp(S.crouch, crouchFor(real.step, G.leg, g.bob) - crouchFor(mid.step, 1.5, g.bob), 1 - Math.exp(-12 * dt)); }
		else S.crouch = lerp(S.crouch, 0, 1 - Math.exp(-12 * dt));
		m.flip.position.y -= S.crouch * S.gaitW;
		m.root.updateMatrixWorld(true);

		// Zancada con apoyos: cada tobillo a su sitio del ciclo, con la cadera ya escrita.
		if (m.loco !== S.locoRef) {
			// Clip nuevo (reposo ↔ andar ↔ correr ↔ sprint): la fase sigue donde iba y el paso y el apoyo se mezclan.
			if (m.loco && strideId && S.locoRef && LC.Stride.Clips[S.locoRef.id]) m.loco.ph += S.frac * ANIM.Clips[strideId].duration;
			S.gaitFrom = { step: S.gaitNow.step, duty: S.gaitNow.duty, frac: S.frac, moving: !!(S.locoRef && LC.Stride.Clips[S.locoRef.id]) }; S.gaitMix = 0; S.locoRef = m.loco;
		}
		if (m.loco) {
			const real = strideId ? AR.stride(strideId, p.speed) : { step: 0, duty: 0.5 }, c = ANIM.Clips[m.loco.id];
			S.frac = strideId ? (m.loco.ph % c.duration) / c.duration : S.frac;
			S.gaitNow.step = real.step; S.gaitNow.duty = real.duty;
			S.gaitMix = Math.min(1, S.gaitMix + dt / GAIT_MIX);
		}
		S.contact.L = S.contact.R = false;
		if (S.gaitW > 0 && m.loco) {
			const now = S.gaitNow, from = S.gaitMix < 1 ? S.gaitFrom : null, mix = AR.smooth(S.gaitMix), ph = S.frac;
			const liftOf = (step) => LC.Stride.Lift * clamp(step / 1.2, 0.3, 1);
			m.root.getWorldQuaternion(_q2); // el pie, plano: orientación del cuerpo en el mundo
			for (const [i, sd] of [[0, 'L'], [1, 'R']]) {
				const w = S.gaitW * Math.min(rigidWeight(stack['hip' + sd], layers, 'Zancada'), rigidWeight(stack['kn' + sd], layers, 'Zancada'));
				if (w <= 0) continue;
				const hip = j['hip' + sd], kn = j['kn' + sd], an = j['an' + sd], f = now.step > 0 ? AR.gaitFoot(ph + i * 0.5, now.duty) : [0, 0, true];
				let fx = f[0] * now.step, fy = f[1] * liftOf(now.step);
				S.contact[sd] = f[2] && !from && w >= 1; // pie de apoyo de verdad (para medir el patinaje)
				if (from) { const g = from.step > 0 ? AR.gaitFoot((strideId && from.moving ? ph : from.frac) + i * 0.5, from.duty) : [0, 0, true]; fx = lerp(g[0] * from.step, fx, mix); fy = lerp(g[1] * liftOf(from.step), fy, mix); }
				_v3.set(hip.position.x, G.ankleY + fy, -fx); m.root.localToWorld(_v3);
				const r = limb(j.hips, hip, _v3, G.thigh, G.shin, -1, 0, _q1);
				hip.quaternion.slerp(_q1, w); kn.quaternion.slerp(_q3.setFromAxisAngle(X_AX, -r.flex), w);
				kn.getWorldQuaternion(_q1).invert().multiply(_q2).multiply(_q3.setFromAxisAngle(X_AX, -0.35 * fy / LC.Stride.Lift));
				an.quaternion.slerp(_q1, w);
			}
		}
		// Agarre: la manopla visible al punto de agarre del balón del simulador.
		for (const sd of ['L', 'R']) {
			const g = S.grip[sd], sh = j['sh' + sd], el = j['el' + sd];
			g.w = clamp(g.w + (g.want ? 1 : -1) * (dt / LC.Grip.Blend), 0, 1);
			const w = g.w * Math.min(rigidWeight(stack['sh' + sd], layers, 'Agarre'), rigidWeight(stack['el' + sd], layers, 'Agarre'));
			if (g.want) {
				g.point = g.point || new THREE.Vector3();
				g.miss = gripPoint(m, G, sd, b, BR, g.point);
				const r = limb(j.waist, sh, g.point, G.upper, G.lower, 1, (sd === 'L' ? -1 : 1) * LC.Grip.ElbowOut, g.q);
				g.el = r.flex; g.miss = Math.max(g.miss, r.miss); g.kind = g.want;
			}
			if (w > 0) { sh.quaternion.slerp(g.q, w); el.quaternion.slerp(_q3.setFromAxisAngle(X_AX, g.el), w); }
			if (!g.want && g.w <= 0) g.point = null;
		}
		// Recuperación: de la pose visible del ragdoll a la animada, en Recover.Blend s.
		if (S.recover) {
			const w = AR.recoverBlend(view.t - S.recover.at);
			if (w >= 1) S.recover = null;
			else for (const n of JOINTS) { _q1.copy(j[n].quaternion); j[n].quaternion.copy(S.recover.from[n]).slerp(_q1, w); }
		}
	}

	const _syncBase = View.prototype.syncActors;
	View.prototype.syncActors = function (dt) {
		if (!LASTRE.on || !this.sim) return _syncBase.call(this, dt);
		for (const p of this.sim.players) { const m = this.models.get(p); if (m) before(this, p, m, dt); }
		_syncBase.call(this, dt);
		for (const p of this.sim.players) { const m = this.models.get(p); if (m) after(this, p, m, dt); }
	};

	// ── Retraso extra: la punta llega después (dos articulaciones más en la lámina; aquí, la pieza se comba) ──
	// Orejas de Turbo y branquias de Axo: un segundo muelle, más lento, sigue al de la pieza; lo que le falta por
	// llegar dobla la malla hacia la punta (cizalla ∝ u², sin alargarla ni sacarla de la altura de la envolvente).
	function buildTips(m, S) {
		S.tips = [];
		const kind = TIP_KIND[m.moldId];
		if (!kind) return;
		for (const E of S.entries) {
			if (E.kind !== kind) continue;
			m.root.updateMatrixWorld(true);
			const inv = new THREE.Matrix4().copy(E.rot.matrixWorld).invert(), parts = [];
			let len = 0;
			E.rot.traverse((o) => {
				if (!o.isMesh) return;
				o.geometry = o.geometry.clone(); // la geometría puede estar compartida con la otra oreja o con otro muñeco
				const pos = o.geometry.attributes.position, M = new THREE.Matrix4().multiplyMatrices(inv, o.matrixWorld), N = new THREE.Matrix3().setFromMatrix4(M).invert(), base = new Float32Array(pos.array), h = new Float32Array(pos.count);
				for (let i = 0; i < pos.count; i++) { _v1.fromBufferAttribute(pos, i).applyMatrix4(M); h[i] = Math.max(0, _v1.y); len = Math.max(len, h[i]); }
				parts.push({ pos, base, h, N });
			});
			for (const pt of parts) for (let i = 0; i < pt.h.length; i++) { const u = len > 1e-6 ? pt.h[i] / len : 0; pt.h[i] = u * u * len; }
			S.tips.push({ E, parts, q: [0, 0, 0, 0], shown: [0, 0], len });
		}
	}
	function tipLag(m, S, dt, on) {
		if (!S.tips) buildTips(m, S);
		for (const T of S.tips) {
			// El muelle de la punta sigue al giro de la pieza (cabeceo y alabeo); la diferencia es su retraso.
			AR.spring(T.q, 0, T.E.o.x, dt, TIP.f, TIP.z); AR.spring(T.q, 2, T.E.o.z, dt, TIP.f, TIP.z);
			const dx = on ? clamp((T.q[0] - T.E.o.x) * TIP.gain, -TIP.max, TIP.max) : 0, dz = on && T.E.kind !== 'branquia' ? clamp((T.q[2] - T.E.o.z) * TIP.gain, -TIP.max, TIP.max) : 0;
			if (Math.abs(dx - T.shown[0]) < 1e-4 && Math.abs(dz - T.shown[1]) < 1e-4) continue;
			T.shown[0] = dx; T.shown[1] = dz;
			for (const pt of T.parts) {
				// Girar la punta dx alrededor de X la lleva a +Z; dz alrededor de Z, a −X (en el marco de la pieza).
				_v1.set(-dz, 0, dx).applyMatrix3(pt.N);
				const a = pt.pos.array, bs = pt.base;
				for (let i = 0, k = 0; i < pt.h.length; i++, k += 3) { const u = pt.h[i]; a[k] = bs[k] + _v1.x * u; a[k + 1] = bs[k + 1] + _v1.y * u; a[k + 2] = bs[k + 2] + _v1.z * u; }
				pt.pos.needsUpdate = true;
			}
		}
	}
	// Alas de Brasa: el pliegue llega después. La abertura visible sigue a la pedida con un muelle (al desplegarse
	// rebota y se asienta) y, plegadas en el juego activo, los cambios de velocidad las entreabren un instante.
	function wingLag(m, S, k, dt, active, springs) {
		if (!WING_MOLD[m.moldId] || !springs) return k;
		const W = S.wing || (S.wing = [k, 0]), L = m._la;
		if (L && L.sense && dt > 0) W[1] += WING.kick * Math.min(SENSE_MAX, Math.abs(L.sense.acc[0]) + Math.abs(L.sense.acc[1]) + Math.abs(L.sense.acc[2])) * dt * 60 * (active ? 1 : 0.3);
		AR.spring(W, 0, k, dt, WING.f, WING.z);
		if (active) { if (W[0] > WING.maxPlay) { W[0] = WING.maxPlay; W[1] = Math.min(0, W[1]); } if (W[0] < 0) { W[0] = 0; W[1] = Math.max(0, W[1]); } }
		return clamp(W[0], 0, 1);
	}

	// Sonda para las pruebas (tools/animtest_lastre.js): lo que se VE de un jugador este cuadro, en el mundo.
	const _pv = new THREE.Vector3();
	function probe(view, p) {
		const m = view.models.get(p), S = lastreOf(m), G = S.geo, j = m.j, out = { src: Object.assign({}, S.src), q: {}, glove: {}, grip: {}, ankle: {}, state: p.state, lie: m.lie };
		m.root.updateMatrixWorld(true);
		const pt = (o, x, y, z) => { _pv.set(x, y, z); o.localToWorld(_pv); return [_pv.x, _pv.y, _pv.z]; };
		for (const n of JOINTS) { const q = j[n].quaternion; out.q[n] = [q.x, q.y, q.z, q.w]; }
		out.flip = [m.flip.rotation.x, m.flip.position.y];
		for (const sd of ['L', 'R']) {
			out.glove[sd] = pt(j['el' + sd], 0, G.gloveY, 0);
			const g = S.grip[sd];
			out.grip[sd] = g.point && g.want ? { p: [g.point.x, g.point.y, g.point.z], w: g.w, miss: g.miss, kind: g.want } : null;
			out.ankle[sd] = pt(j['an' + sd], 0, 0, 0);
		}
		out.head = pt(m.headG, 0, 0, 0); out.neck = pt(j.neck, 0, 0, 0); out.hips = pt(j.hips, 0, 0, 0); out.chest = pt(j.waist, 0, 0, 0);
		out.root = [p.x, p.y, p.z]; out.palm = G.palm; out.ankleY = G.ankleY; out.gaitW = S.gaitW; out.gaitMix = S.gaitMix; out.lieS = S.lie[0]; out.contact = { L: S.contact.L, R: S.contact.R };
		out.headLag = S.head.slice(); out.ballast = S.bal.slice(); out.throwW = S.throw ? S.throw.w : 0;
		return out;
	}

	// ── API para las pruebas (preview/tools/moldtest_anim.js) ─────────────────────────────────────────────
	const api = {
		SIG_DUR, SIGS: Object.fromEntries(Object.entries(SIGS).map(([k, s]) => [k, { id: s.id, name: s.name, prop: s.prop || null }])), SEC, JOINTS,
		poseRig, clipPose, hasClip: (id) => !!(CLIPS[id] && ANIM.Clips[id]), clipInfo: (id) => ANIM.Clips[id] || null,
		ensure, prepareCele, faceTexture, sigOf, SIG_VARIANT,
		// Versión de partido (§6.4) de un molde: la que debe caber en la envolvente.
		mk: (figId, match) => { const m = makeFigura({ team: 'A', isBot: false }); api.dress(m, figId, match); return m; },
		dress: (m, figId, match) => dressFigura(m, { fig: FIGS[figId], equip: Object.assign({}, DEFAULT_EQUIP, { personaje: 'fig_' + figId }), number: 7, club: 'TRAPO', match: !!match }),
		// Piezas con muelle en sus topes (±max por eje), con la envolvente del juego activo aplicada como en el partido.
		stress: (m, sx, sy, sz) => { const S = ensure(m); for (const E of S.entries) { const mx = (SEC[E.kind] || SEC.oreja).max; E.o.set(sx * mx, sy * mx, sz * mx); constrain(E); E.rot.rotation.set(E.rest.x + E.o.x, E.rest.y + E.o.y, E.rest.z + E.o.z); } },
		rest: (m) => restSec(ensure(m)),
		props: (m, mode, u) => { const S = ensure(m); showProps(m, S, mode, u || 0); if (mode === 'escaparate') for (const pr of S.props) if (!pr.fx) pr.g.visible = true; return S.props.map((pr) => ({ kind: pr.kind, visible: pr.g.visible, fx: !!pr.fx })); },
		extras: (m, t) => runExtras(m, ensure(m), t, { parts: null, dt: 1 / 60, springs: false }),
		secStep: (m, dt, t) => secondary(m, ensure(m), dt, t, 1),
		earFade: (m, cam) => { const S = ensure(m); earFade(m, S, cam); return S.earMats ? S.earMats.map((mt) => mt.opacity) : []; },
		LOW_END,
		// [U-14] «Anima un juguete con lastre»: interruptor (para medir el antes), reglas y sonda de lo visible.
		lastre: LASTRE, rules: AR, probe, lastreOf, throwPose, TIP_KIND, WING_MOLD, WING, TIP,
		// Punto de agarre del simulador para la pose de este cuadro (vale con la capa apagada: es la referencia de la medida).
		gripAt: (view, p, side) => { const m = view.models.get(p), S = lastreOf(m), o = new THREE.Vector3(); m.root.updateMatrixWorld(true); const miss = gripPoint(m, S.geo, side, view.sim.ball, BR, o); return { p: [o.x, o.y, o.z], miss }; },
	};
	if (typeof window !== 'undefined') window.__moldAnim = api;
	return api;
})();
