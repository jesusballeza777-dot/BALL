// ═══════════════════════════════════════════════════════════════════════════
// Interfaz: menú, HUD (DOC 05 P-06), presentación (P-05), resultados (P-08), controles y bucle
// [U-12] Piel «Los del Estante» (etiquetas cosidas y botones forrados): el aspecto vive en el CSS de template.html.
// ═══════════════════════════════════════════════════════════════════════════
const $ = (sel, root) => (root || document).querySelector(sel);
const el = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html !== undefined) e.innerHTML = html; return e; };
// [U-06] Siete posiciones del modo arcade, cada una con su habilidad (Config.Arcade.Positions).
const POS_ICON = Object.fromEntries(ARC.Positions.Order.map((r) => [r, ARC.Positions[r].icon]));
const posLabel = (r) => (ARC.Positions[r] ? ARC.Positions[r].label : T('pos_' + r));
const STADIUM_LABEL = { Volcan: 'Volcán', Disco: 'Discoteca', Luna: 'Luna', Marino: 'Fondo marino', Selva: 'Selva' };
// [U-09] 4 habilidades por posición (29 en total): nombre, icono y qué hace.
const ABILITY_LABEL = { Gigante: 'Gigante', PlacajeArea: 'Placaje de área', Imparable: 'Imparable', Supersalto: 'Supersalto', Iman: 'Imán', Turbo: 'Turbo', Supertiro: 'Supertiro',
	Atraer: 'Atraer', Patadon: 'Patadón', Muro: 'Muro', Robo: 'Robo', Congelar: 'Congelar', Escudo: 'Escudo', Embestida: 'Embestida', Terremoto: 'Terremoto', Rebote: 'Rebote',
	Chilena: 'Chilena', Trampolin: 'Trampolín', Cohete: 'Cohete', PaseMagico: 'Pase mágico', Intercambio: 'Intercambio', Dash: 'Dash', Fantasma: 'Fantasma', Volea: 'Volea',
	Efecto: 'Efecto', Misil: 'Misil', PaseBomba: 'Pase bomba', Rayo: 'Rayo', Tormenta: 'Tormenta' };
const ABILITY_ICON = { Gigante: '🦍', PlacajeArea: '💢', Imparable: '🪨', Supersalto: '🦘', Iman: '🧲', Turbo: '⚡', Supertiro: '🔥',
	Atraer: '🌀', Patadon: '🦵', Muro: '🧱', Robo: '🫳', Congelar: '❄️', Escudo: '🛡️', Embestida: '🐂', Terremoto: '🌋', Rebote: '🏀',
	Chilena: '🤸', Trampolin: '🛝', Cohete: '🚀', PaseMagico: '✨', Intercambio: '🔁', Dash: '💨', Fantasma: '👻', Volea: '🎯',
	Efecto: '🍌', Misil: '☄️', PaseBomba: '💣', Rayo: '⚡', Tormenta: '⛈️' };
const ABILITY_DESC = { Gigante: 'Se hace gigante y tapa la portería', PlacajeArea: 'Derriba a todos los rivales cerca', Imparable: 'Nadie lo derriba y arrolla al chocar', Supersalto: 'Salta altísimo',
	Iman: 'Atrae el balón suelto', Turbo: 'Mucha velocidad sin cansarse', Supertiro: 'El siguiente tiro es de fuego', Atraer: 'El balón viene de golpe a sus manos (o se lo arranca al rival)',
	Patadon: 'Despeje muy fuerte, lejos del peligro', Muro: 'Pared de cristal delante de su portería', Robo: 'Se lanza al que lleva el balón y se lo quita', Congelar: 'Congela al rival más cercano',
	Escudo: 'Los compañeros cerca no pueden ser derribados', Embestida: 'Carga que derriba a quien toca', Terremoto: 'Pisotón: el balón salta y los rivales se tambalean', Rebote: 'El balón rebota muchísimo un rato',
	Chilena: 'Salta y remata de chilena a portería', Trampolin: 'Deja un trampolín en el suelo', Cohete: 'Se dispara hacia el balón', PaseMagico: 'El siguiente pase persigue al compañero',
	Intercambio: 'Cambia el sitio con el compañero más adelantado', Dash: 'Acelerón instantáneo', Fantasma: 'Nadie lo derriba ni lo agarra', Volea: 'Golpea el balón suelto a portería',
	Efecto: 'El siguiente tiro hace una curva enorme', Misil: 'El siguiente tiro va recto como un láser', PaseBomba: 'El siguiente pase llega mucho más lejos', Rayo: 'Aturde al rival (suelta el balón)',
	Tormenta: 'Una nube de rayos sigue al balón' };
const AB_KEYS = ['Q', 'Z', 'X', 'C'];
const ART_ICON = Object.fromEntries(ARC.Artifacts.Order.map((n) => [n, ARC.Artifacts.List[n].icon]));
const HAND_ICON = { Libre: '✋', Balon: '⚽', Companero: '🤝', Rival: '✊' };
const PREFS_KEY = 'tb_prefs';

const Game = {
	view: null, sim: null, opts: null, speed: 1, paused: false, started: false,
	keys: {}, camAuto: true, showBoard: false, notices: [], noticeUntil: 0, bannerUntil: 0, cardUntil: 0, wheelOpen: false, lastCountdown: -1,
	prefs: { cleanHud: C.UI.CleanHud !== false, mode: 'Casual', stadium: 'Playa', field: 'Grande', role: 'Corredor', level: 'Boton', length: 'Completa', autoGrab: true, sticky: false, sound: true, watch: false, camMode: 'ball', fov: ARC.Camera.defaultFov, camDist: 1, camSens: 1 },

	init() {
		const app = $('#app');
		app.innerHTML = '';
		const canvas = el('canvas'); canvas.id = 'gl'; canvas.tabIndex = 0; app.appendChild(canvas);
		this.labels = el('div'); this.labels.id = 'labels'; app.appendChild(this.labels);
		this.hud = el('div'); this.hud.id = 'hud'; this.hud.hidden = true; app.appendChild(this.hud);
		this.menu = el('div'); this.menu.id = 'menu'; app.appendChild(this.menu);
		this.overlay = el('div'); this.overlay.id = 'overlay'; this.overlay.hidden = true; app.appendChild(this.overlay);
		this.touchUI = el('div'); this.touchUI.id = 'touch'; this.touchUI.hidden = true; app.appendChild(this.touchUI);
		try { const saved = JSON.parse(localStorage.getItem(PREFS_KEY) || 'null'); if (saved) Object.assign(this.prefs, saved, { watch: false }); } catch (e) { /* sin almacenamiento */ }
		if (this.isTouch()) app.classList.add('touch');
		this.view = new View(canvas);
		this.applySettings();
		window.addEventListener('resize', () => { this.view.resize(); if (this.sc) this.sc.resize(); });
		window.addEventListener('keydown', (e) => { if (e.code === 'Enter' && this.bg && this.screen === 'home' && !this.menu.hidden) { e.preventDefault(); Sound.init(); this.play(false); } });
		this.buildHUD();
		this.buildInput(canvas);
		this.showMenu();
		// Escena de fondo del menú: partido de bots a cámara lateral.
		this.startSim(Object.assign({}, this.prefs, { watch: true }), true);
		let last = performance.now(), acc = 0;
		const loop = (now) => {
			requestAnimationFrame(loop);
			const dt = Math.min(0.1, (now - last) / 1000); last = now;
			if (this.sim && !this.paused) {
				acc += dt * (this.bg ? 1 : this.speed);
				let n = 0;
				while (acc >= 1 / 60 && n < 24) { this.applyInput(); this.sim.step(1 / 60); if (this.tracker) this.tracker.tick(1 / 60); acc -= 1 / 60; n++; }
				if (n >= 24) acc = 0;
			}
			this.view.frame(this.paused ? 0 : dt, this.inputState());
			if (!this.bg) this.updateHUD(dt);
		};
		requestAnimationFrame(loop);
	},

	// ── Partida ─────────────────────────────────────────────────────────
	startSim(prefs, bg) {
		this.bg = !!bg;
		this.opts = prefs;
		const half = prefs.length === 'Corta' ? 60 : C.Match.HalfDuration;
		const sim = new Sim({ watch: prefs.watch, humanRole: prefs.role, level: prefs.level, ranked: !!prefs.ranked, stadium: prefs.stadium, halfDur: bg ? 150 : half, seed: Math.floor(Math.random() * 1e6), ballDesign: prefs.ballDesign || null, fieldSize: prefs.fieldSize || null, autoGrab: true, stickyGrip: false, abilityCount: unlockedAbilities((Profile.data && Profile.data.positions[prefs.role]) || 0) }); // [U-09] controles clásicos: el balón se agarra solo
		this.sim = sim;
		if (bg) sim.setReady();
		this.view.build(sim);
		this.view.camMode = (prefs.watch || bg) ? 'side' : (this.prefs.camMode || 'ball');
		this.view.yaw = 0; this.view.pitch = -35;
		this.applyCamPrefs();
		this.paused = false; this.speed = 1;
		this.buildLabels();
		sim.on((k, d) => this.onEvent(k, d));
		this.tracker = null; this.lastMoments = [];
		if (!bg && !prefs.watch) { this.tracker = new MatchTracker(sim, prefs); this.tracker.onMoment = (m) => { this.lastMoments.push(m); this.moment(m); }; }
		if (!bg) {
			this.screen = 'match';
			this.menu.hidden = true; this.overlay.hidden = true; this.hud.hidden = false; this.hud.classList.remove('ended'); this.touchUI.hidden = true; this.showPresentation(); // los controles táctiles aparecen al terminar la presentación
			$('#rankedTag').hidden = !(prefs.ranked || prefs.cup); if (prefs.ranked) $('#rankedTag').textContent = '🏅 Ranked · ' + rankLabel(Profile.data.ranked.points); else if (prefs.cup) $('#rankedTag').textContent = '🏆 Copa Trapo · ' + Profile.cupRound().label;
			Music.play('match'); Music.setIntense(false);
			if (!prefs.watch) this.coachInit(); else $('#coach').hidden = true;
		}
	},
	isTouch() { return 'ontouchstart' in window || (navigator.maxTouchPoints || 0) > 0; },
	savePrefs() { try { const p = Object.assign({}, this.prefs); delete p.watch; localStorage.setItem(PREFS_KEY, JSON.stringify(p)); } catch (e) { /* sin almacenamiento */ } },

	// ── HUD ─────────────────────────────────────────────────────────────
	buildHUD() {
		const A = C.Teams.A, B = C.Teams.B;
		const icons = (k) => Array.from({ length: C.UI.ScoreboardIconsPerTeam }, (_, i) => `<i class="pi" id="pi${k}${i}"><b></b><u>✖</u></i>`).join('');
		this.hud.innerHTML = `
			<canvas id="radar" width="260" height="150" aria-label="Minimapa del campo"></canvas>
			<div id="board">
				<div class="team" id="tA" style="--tc:${A.color};--td:${A.dark}"><div class="pat rayas"></div><div class="nm">${A.name}</div><div class="sc" id="scA">0</div><div class="pis">${icons('A')}</div></div>
				<div class="clock" id="clockbox"><div id="clock">0:00</div><div id="phase">${T('mitad', { n: 1 })}</div></div>
				<div class="team" id="tB" style="--tc:${B.color};--td:${B.dark}"><div class="pat lunares"></div><div class="nm">${B.name}</div><div class="sc" id="scB">0</div><div class="pis">${icons('B')}</div></div>
			</div>
			<div id="banner" hidden><b id="bt"></b><span id="bs"></span></div>
			<div id="foulcard" hidden><b id="fct"></b><span id="fcs"></span></div>
			<div id="notice" hidden></div>
			<div id="subs"></div>
			<div id="sinbin" hidden></div>
			<div id="arrow" hidden><i>➤</i><span></span></div>
			<div id="stam" title="Resistencia (la costura del brazalete)">${Array.from({ length: 10 }, () => '<i></i>').join('')}</div>
			<div id="charge" hidden><i></i></div>
			<div id="shotmeter" hidden><div class="bar"><u class="sweet"></u><i></i></div><b id="shotpct">0 %</b><small id="shotinfo"></small></div>
			<div id="abils"></div>
			<div id="actions">
				<button class="act shoot" data-a="shoot"><b>🦶</b><span>Tiro</span><kbd>Espacio</kbd><svg viewBox="0 0 36 36"><circle class="rg" cx="18" cy="18" r="16"/></svg></button>
				<button class="act pass" data-a="pass"><b>🏈</b><span>Pase</span><kbd>E</kbd></button>
				<button class="act" data-a="tackle"><b>💥</b><span>Placaje</span><kbd>F</kbd></button>
				<button class="act sprint" data-a="sprint"><b>👟</b><span>Sprint</span><kbd>Shift</kbd></button>
				<button class="act" data-a="jump"><b>⤒</b><span>Salto</span><kbd>V</kbd></button>
				<button class="act" data-a="hurl"><b>🚀</b><span>Aventar</span><kbd>R</kbd></button>
			</div>
			<div id="aimtag" hidden></div>
			<div id="toolbar">
				<button id="bCam" title="Cámara (B)" aria-label="Cambiar de cámara">🎥</button>
				<button id="bSnd" title="Sonido" aria-label="Sonido sí o no">🔊</button>
				<button id="bEmote" title="Emote (T)" aria-label="Hacer tu emote">😎</button>
				<button id="bSpd" title="Velocidad de la simulación" aria-label="Velocidad del partido">×1</button>
				<button id="bHelp" title="Controles (H)" aria-label="Ver los controles">❓</button>
				<button id="bPause" title="Pausa (Esc)" aria-label="Pausa">⏸</button>
			</div>
			<div id="proposal" hidden><p id="propText"></p><div><button id="propYes" class="primary sm">✔ ${T('aceptar') !== 'aceptar' ? T('aceptar') : 'Aceptar'}</button><button id="propNo" class="secondary sm">✖ ${T('rechazar') !== 'rechazar' ? T('rechazar') : 'Rechazar'}</button></div><small id="propT"></small></div>
			<div id="wheel" hidden></div>
			<div id="scoreboard" hidden></div>
			<div id="help" hidden></div>
			<div id="presentation" hidden></div>
			<div id="hint"></div>
			<div id="coach" hidden></div>
			<div id="moment"></div>
			<div id="rankedTag" hidden></div>
			<div id="fcbox" hidden></div>`;
		$('#bCam').addEventListener('click', () => this.toggleCam());
		$('#bEmote').addEventListener('click', () => this.sendEmote());
		$('#bSnd').addEventListener('click', () => { Sound.init(); this.prefs.sound = !this.prefs.sound; this.savePrefs(); this.applySettings(); });
		// [U-06] Barra de acciones: se puede usar con ratón o con el dedo (mantener = cargar).
		this.hud.querySelectorAll('#actions .act').forEach((b) => {
			const a = b.dataset.a;
			const down = (e) => { e.preventDefault(); Sound.init(); this.actionDown(a); b.classList.add('on'); };
			const up = (e) => { e.preventDefault(); this.actionUp(a); b.classList.remove('on'); };
			b.addEventListener('mousedown', down); b.addEventListener('touchstart', down, { passive: false });
			b.addEventListener('mouseup', up); b.addEventListener('mouseleave', (e) => { if (b.classList.contains('on')) up(e); }); b.addEventListener('touchend', up, { passive: false });
			b.addEventListener('touchcancel', () => this.cancelHeld(true)); // [QA controles] llamada o aviso del sistema: se cancela la carga
		});
		this.buildAbilityBar();
		$('#bSpd').addEventListener('click', () => { this.speed = this.speed === 1 ? 2 : this.speed === 2 ? 4 : 1; $('#bSpd').textContent = '×' + this.speed; });
		$('#bHelp').addEventListener('click', () => this.toggleHelp());
		$('#bPause').addEventListener('click', () => this.togglePause());
		$('#propYes').addEventListener('click', () => { this.sim.answerProposal(true); $('#proposal').hidden = true; });
		$('#propNo').addEventListener('click', () => { this.sim.answerProposal(false); $('#proposal').hidden = true; });
		// Rueda de gestos.
		const wheel = $('#wheel');
		C.Gestures.List.forEach((g, i) => {
			const a = (i / 8) * TWO_PI - Math.PI / 2;
			const b = el('button', 'gb', `<b>${C.Gestures.Icons[g]}</b><span>${i + 1} · ${T('gesto_' + g)}</span>`);
			b.style.left = `calc(50% + ${Math.cos(a) * 168}px)`; b.style.top = `calc(50% + ${Math.sin(a) * 128}px)`;
			b.addEventListener('click', () => this.sendGesture(g));
			wheel.appendChild(b);
		});
		wheel.appendChild(el('div', 'wc', '💬'));
	},
	buildLabels() {
		this.labels.innerHTML = '';
		this.tags = new Map();
		for (const p of this.sim.players) {
			const d = el('div', 'tag');
			this.labels.appendChild(d);
			this.tags.set(p, d);
		}
		this.markEl = el('div', 'mark', '⬇'); this.markEl.hidden = true; this.labels.appendChild(this.markEl);
	},
	// [U-10] Tres cámaras: Balón (gira sola hacia el balón), Detrás (como el DOC 05, máx. 30°) y Lateral.
	toggleCam() {
		const order = ['ball', 'follow', 'side'], v = this.view;
		v.camMode = order[(order.indexOf(v.camMode) + 1) % order.length];
		if (!this.bg && this.sim && !this.sim.opts.watch) { this.prefs.camMode = v.camMode; this.savePrefs(); }
		this.notice({ ball: '⚽ Cámara al balón', follow: '🏃 Cámara detrás de ti', side: '📺 Cámara lateral' }[v.camMode], 1.4, true);
	},
	applyCamPrefs() {
		const P = this.prefs;
		if (this.view) this.view.fovFollow = ARC.Camera.fov[P.fov] || ARC.Camera.fov[ARC.Camera.defaultFov];
		this.camDist = +P.camDist || 1;
	},
	toggleHelp() {
		const h = $('#help');
		h.hidden = !h.hidden;
		if (!h.hidden) h.innerHTML = `<h3>Controles</h3><ul>
			<li><kbd>W A S D</kbd> mover · <kbd>Shift</kbd> sprint (gasta resistencia) · <kbd>V</kbd> saltar · el balón se agarra solo al acercarte</li>
			<li><kbd>Espacio</kbd> (o clic izquierdo) con balón: <b>tiro</b>; mantén para cargar la <b>barra de fuerza</b> (de toque flojo a cañonazo). <b>Sin balón</b>: mantén cerca del balón suelto y <b>patéalo</b> desde cualquier parte (en el aire = volea)</li>
			<li><kbd>E</kbd> (o clic derecho) <b>pase</b>: toque = pase directo al mejor colocado; <b>mantén</b> = pase apuntado con su parábola y la distancia en metros (como en el fútbol americano). Sin balón: <b>«¡Pásamela!»</b></li>
			<li><kbd>Q</kbd> <kbd>Z</kbd> <kbd>X</kbd> <kbd>C</kbd> (o <kbd>1</kbd>–<kbd>4</kbd>) las <b>4 habilidades</b> de tu posición; las 3 últimas se desbloquean jugando partidos en esa posición</li>
			<li><kbd>F</kbd> <b>placaje</b> · <kbd>R</kbd> <b>aventar</b>: mantén cerca de un compañero para catapultarlo</li>
			<li>🔥 <b>Balón caliente</b>: si lo llevas más de ${BF.carryMax} s, quema y sale disparado. ¡Pasa o tira antes!</li>
			<li>💎 <b>Artefactos</b> en el campo: tócalos para desatar tormentas de rayos, terremotos, gigantes, congelar o turbo. 🔫 Los <b>cañones</b> de las esquinas te disparan al campo rival</li>
			<li><kbd>T</kbd> emote (el que llevas puesto) · <kbd>G</kbd> gestos · <kbd>Tab</kbd> marcador · <kbd>B</kbd> cámara · <kbd>[</kbd>/<kbd>]</kbd> girar cámara · <kbd>H</kbd> ayuda · <kbd>Esc</kbd> pausa</li>
			<li>Tiros: suelta en la <b>franja dorada</b> del medidor = <b>tiro perfecto</b> (al palo lejano); si mantienes de más, se desvía. Muévete de lado al soltar = <b>efecto</b>. Tirar nada más recibir = <b>de primera</b>; en el aire = <b>volea</b></li>
			<li>Portero con el balón cerca de su portería: <kbd>Espacio</kbd> <b>despeja</b> (toque = pase largo o patadón automático)</li>
			<li>🎯 <b>Retos de la cancha</b>: aro dorado, zona caliente, cadena de 3 pases y diana. El primer equipo que lo cumple recarga sus habilidades y gana un acelerón</li>
			<li>Tu posición: ${(() => { const me = this.sim && this.sim.human; return me ? abilitiesOf(me.role).map((n) => ABILITY_ICON[n] + ' <b>' + ABILITY_LABEL[n] + '</b> (' + ABILITY_DESC[n].toLowerCase() + ')').join(' · ') : ''; })()}</li>
		</ul><p>Faltas: placar sin balón con el balón a más de 21 studs, placar por la espalda en carrera a quien no lleva el balón, sujeción doble de más de 1,5 s, sujetar a un caído y quedarte más de 3 s en tu área sin ser el portero. A la tercera: 20 s fuera.</p>`;
	},
	togglePause() {
		this.paused = !this.paused;
		if (this.paused) this.cancelHeld(true); // [QA controles] soltar Espacio en la pausa ya no dispara el tiro
		const o = this.overlay;
		this.touchUI.hidden = this.paused || !this.isTouch();
		if (this.paused) {
			o.hidden = false;
			o.innerHTML = `<div class="panel pause"><h2>Pausa</h2><button id="rs" class="primary">▶ Seguir</button><button id="us" class="secondary">🧶 ${T('desatascar')}</button><button id="mm" class="secondary">⟵ Menú</button></div>`;
			$('#rs').addEventListener('click', () => this.togglePause());
			$('#us').addEventListener('click', () => { this.unstuck(); this.togglePause(); });
			$('#mm').addEventListener('click', () => { this.paused = false; this.overlay.hidden = true; this.tracker = null; this.showMenu(); this.startSim(Object.assign({}, this.prefs, { watch: true }), true); });
		} else { o.hidden = true; o.innerHTML = ''; }
	},
	unstuck() {
		const p = this.sim.human;
		if (!p || this.sim.t < (p.unstuckAt || 0)) return;
		p.unstuckAt = this.sim.t + C.Match.UnstuckCooldown;
		p.unstuckDue = this.sim.t + C.Match.UnstuckDelay; // [QA controles] en tiempo de partido, no de reloj: respeta la pausa y ×2/×4 (lo aplica applyInput)
		this.notice(T('desatascar_aviso', { seconds: C.Match.UnstuckDelay }), 2.2, true);
	},
	// [U-13] Pantalla limpia: en partido solo pasan los avisos importantes (eventos que llegan, el bot que juega por ti…).
	clean() { return this.prefs.cleanHud !== false && !!this.sim && !this.sim.opts.watch; },
	notice(text, secs, important) { const n = $('#notice'); if (!n) return; if (!important && this.clean()) return; n.textContent = text; n.hidden = false; this.noticeUntil = performance.now() + (secs || C.UI.ToastDuration) * 1000; },
	banner(title, sub, color, secs) {
		const b = $('#banner'); b.hidden = false; b.style.setProperty('--bc', color || BRAND.RojoTrapo);
		$('#bt').textContent = title; $('#bs').textContent = sub || '';
		b.classList.remove('pop'); void b.offsetWidth; b.classList.add('pop');
		this.bannerUntil = performance.now() + (secs || 1.5) * 1000;
	},

	// ── Eventos de la simulación ────────────────────────────────────────
	onEvent(kind, d) {
		if (this.view.u09Fx) this.view.u09Fx(kind, d); // [U-09] efectos 3D de lo nuevo (también en el partido de fondo)
		if (this.bg) { if (kind === 'goal') this.view.confettiAt(this.sim.ball.x, 10, this.sim.ball.z, d.team); return; }
		const sim = this.sim, me = sim.human;
		const tn = (k) => C.Teams[k].name;
		switch (kind) {
			// ── [U-09] Balón vivo, habilidades, artefactos y modos del campo ──
			case 'bigKick': Sound.kick(d.f || 0.6); if (d.p === me) { this.coachDone('disparar'); if (!d.toGoal) this.notice(d.special === 'chilena' ? '🤸 ¡Chilena!' : d.high ? '🦵 ¡Volea!' : '💥 ¡Patada!', 0.9); } break;
			case 'wallBounce': Sound.wall(Math.min(1, (d.v || 20) / 80)); break;
			case 'hotWarn': if (d.p === me) { this.notice('🔥 ¡El balón quema! Pasa o tira', 1.2); Sound.tick(); } break;
			case 'hotBall': if (d.p === me) { this.notice('🔥 ¡Te quemaste! El balón salió disparado', 1.4); Sound.danger(); } else Sound.swoosh(); break;
			case 'abilityFail': if (d.p === me) { this.notice(ABILITY_ICON[d.name] + ' ' + ABILITY_LABEL[d.name] + ': ' + (['Patadon', 'Chilena', 'Volea'].includes(d.name) ? 'el balón está lejos' : ['Robo', 'Congelar', 'Rayo'].includes(d.name) ? 'no hay rival a tiro' : d.name === 'Intercambio' ? 'no hay compañero por delante' : 'ahora no se puede'), 1.2); Sound.click(); } break;
			case 'artifactSpawn': this.notice(d.icon + ' ¡Artefacto en el campo! Tócalo primero', 1.8, true); Sound.unlock(); break;
			case 'artifact': this.banner(d.icon + ' ' + d.label, this.nameOf(d.p) + ' · ' + tn(d.p.team), d.p.team === (me && me.team) ? '#2c8a5a' : '#a33a3a', 1.8); if (d.p === me) this.moment({ title: d.icon + ' ¡ARTEFACTO!', sub: d.label, tier: 1 }); Sound.levelUp(); break;
			case 'lightning': Sound.thunder(); this.view.shake = Math.max(this.view.shake, 0.22); break;
			case 'strikeWarn': if (Math.random() < 0.3) Sound.tick(); break;
			case 'stun': if (d.p === me) { this.notice(d.kind === 'hielo' ? '❄️ ¡Congelado!' : d.kind === 'terremoto' ? '🌋 ¡Tambaleo!' : '⚡ ¡Aturdido!', 1.1); Sound.thud(); } break;
			case 'quake': Sound.quake(); this.view.shake = Math.max(this.view.shake, d.global ? 0.45 : 0.35); break;
			case 'cannon': Sound.cannon(); if (d.p === me) this.notice('🔫 ¡Al campo rival!', 1); break;
			case 'bumper': if (d.x !== undefined) Sound.bumper(); break;
			case 'spool': Sound.bumper(); break; // [U-12] carrete
			case 'lavaBurn': if (d.p === me) this.notice('🌋 ¡Quema! Esquiva la lava', 1.1); Sound.boing(); break;
			case 'lavaBall': Sound.boing(); break;
			case 'wallBlock': Sound.thud(); break;
			case 'swap': if (d.p === me) this.notice('🔁 ¡Intercambio con ' + this.nameOf(d.q) + '!', 1.1); Sound.swoosh(); break;
			case 'rocket': Sound.cannon(); break;
			case 'magicPass': Sound.unlock(); break;
			case 'bounceUp': Sound.boing(); break;
			case 'whiff': if (d.p === me) this.notice('💨 ¡Al aire! El balón estaba lejos', 0.9); break;
			case 'xballs': break;
			case 'kickoff': this.lastCountdown = -1; this.cancelHeld(true); { const me = this.sim.human; if (me) me.unstuckDue = 0; } /* [U-17 · auditoría] un «Desatascar» pedido antes del gol no te lleva a tu línea en mitad de la cuenta atrás */ Sound.whistle(); if (this.view.ballDesignGlow) this.view.ballDesignGlow(false); break; // [QA controles] cancelHeld: una carga de antes del gol o la falta no sobrevive al saque
			case 'go': if (!this.clean()) this.banner(T('ya'), '', BRAND.VerdeFieltro, 0.7); Sound.whistle(); break;
			case 'goal': {
				if (this.view.ballDesignGlow) this.view.ballDesignGlow(true); // [P24] brillo del balón de diseño solo en el gol y la celebración
				const col = C.Teams[d.team].color;
				if (d.scorer && !this.view.reduceMotion) this.view.goalCam = { t0: this.view.t, until: this.view.t + C.Match.GoalCelebration - 0.2, x: d.scorer.x, z: d.scorer.z, a0: Math.atan2(this.view.camPos.z - d.scorer.z, this.view.camPos.x - d.scorer.x) };
				if (me && d.team !== me.team && !d.own) Sound.danger();
				if (d.trapogol) { this.banner(T('trapogol'), (d.scorer ? this.nameOf(d.scorer) : '') + ' · ' + tn(d.team), '#9650c8', 3); Sound.trapogol(); }
				else if (d.own) { this.banner(T('estado_Gol'), T('gol_propia') + ' · ' + tn(d.team), col, 3); Sound.goal(); }
				else { this.banner(T('estado_Gol'), (d.scorer ? this.nameOf(d.scorer) : '') + ' · ' + tn(d.team), col, 3); Sound.goal(); }
				const gk = d.scorer && d.scorer.human && LOOK[Profile.data.equip.gol] ? LOOK[Profile.data.equip.gol].gol : 'confeti';
				this.view.confettiAt(sim.ball.x, 10, sim.ball.z, d.team, gk === 'confeti' ? 1 : 0.35);
				if (gk !== 'confeti') this.view.goalBurst(gk, d.scorer);
				this.view.shake = 0.5;
				break;
			}
			case 'foul': {
				const red = d.sinBin;
				if (this.clean() && !red && d.offender !== me) { Sound.whistle(); break; } // [U-13] solo tus faltas y las expulsiones
				const c = $('#foulcard'); c.hidden = false; c.classList.toggle('red', red);
				$('#fct').textContent = (red ? '🟥 ' : '🟨 ') + T('falta_' + d.kind) + `  (${d.count}/${C.Match.FoulsForSinBin})`;
				$('#fcs').textContent = this.nameOf(d.offender) + ' · ' + (red ? '🪑 ' + T('expulsado_s', { s: C.Match.SinBinDuration }) : d.advantage ? T('ventaja') : T('tiro_libre', { team: tn(d.awardedTo) }));
				this.cardUntil = performance.now() + C.Match.FoulCardDuration * 1000;
				Sound.whistle();
				break;
			}
			case 'rectaFinal': if (!this.clean()) this.banner('⏱ ' + T('recta_final'), fmtTime(this.sim.recta), '#e89614', 1.8); Sound.tick(); Music.setIntense(true); break;
			case 'goldenGoal': this.banner('✨ ' + T('gol_de_oro'), C.Match.GoldenGoalDuration + ' s', '#e89614', 2.5); Sound.whistle(); Music.setIntense(true); break;
			case 'halftime': this.banner(T('estado_Descanso'), C.Match.HalftimeDuration + ' s', BRAND.Tinta, 2.5); Sound.longWhistle(); break;
			case 'final': this.banner(T('estado_Final'), `${d.scoreA} – ${d.scoreB}`, BRAND.RojoTrapo, 2.4); Sound.longWhistle(); break;
			case 'proposal': this.showProposal(d); break;
			case 'swapped': this.notice('Cambio de posición: ahora eres ' + posLabel(me.role), 2.5); this.buildLabels(); break;
			case 'catapult': Sound.boing(); this.view.shake = Math.max(this.view.shake, 0.25); break;
			case 'catapultStart': Sound.grab(); break;
			case 'catapultInterrupted': this.notice('¡Catapulta interrumpida!', 1.6); Sound.thud(); break;
			case 'fall': Sound.thud(); if (d.p === me) this.view.shake = Math.max(this.view.shake, 0.25); break;
			case 'grab': Sound.grab(); if (d.p === me && sim.ball.holder === me) this.coachDone('agarrar'); break;
			case 'pass': Sound.throw(); if (d.p === me && d.q) { this.notice('🤝 Pase a ' + this.nameOf(d.q), 1); this.coachDone('pasar'); } break;
			case 'shot': {
				Sound.throw(); Sound.boing();
				if (d.quality === 'perfecto') Sound.unlock();
				if (d.p !== me) break;
				const tags = [d.supershot && '🔥 ¡Supertiro!', d.quality === 'perfecto' && '✨ ¡Tiro perfecto!', d.quality === 'sobrecarga' && '💨 Demasiado cargado', d.firstTime && '👟 ¡De primera!', d.volley && '🦵 ¡Volea!', d.curve && '↪️ Con efecto'].filter(Boolean);
				this.notice(tags.length ? tags.join(' · ') : '🦶 Tiro ' + Math.round(d.f * 100) + ' %', 1.4);
				this.coachDone('disparar');
				break;
			}
			case 'ability': if (d.p === me) { this.notice(ABILITY_ICON[d.name] + ' ¡' + ABILITY_LABEL[d.name] + '!', 1.4); this.coachDone('habilidad'); Sound.trapogol(); } else Sound.swoosh(); break;
			case 'mutatorWarn': this.notice('⚠️ ¡El balón va a cambiar!', 1.8, true); Sound.tick(); break;
			case 'mutator': this.banner('⚽ ' + d.label, ARC.BallMutators.Duration + ' s', MUT_COLORS[d.name] || BRAND.Tinta, 2); Sound.boing(); break;
			case 'mutatorEnd': this.notice('⚽ El balón vuelve a la normalidad', 1.4); break;
			case 'eventWarn': this.notice('⚠️ ' + d.label, 1.8, true); Sound.tick(); break;
			case 'arenaEvent': this.banner(d.label, ARC.ArenaEvents.List[d.name].duration + ' s', '#7b4bb7', 2); Sound.goal(); break;
			case 'arenaEventEnd': this.notice('El campo se calma', 1.2); break;
			case 'save': if (d.p === me) this.moment({ title: '🧤 ¡PARADÓN!', sub: d.keeper ? '' : 'Gigante', tier: 1 }); else if (d.p.team === (me && me.team)) this.notice('🧤 ¡Parada de ' + this.nameOf(d.p) + '!', 1.2); Sound.thud(); break;
			case 'hurl': Sound.boing(); this.view.shake = Math.max(this.view.shake, 0.3); break;
			case 'geyserWarn': this.notice('🌋 ¡Géiseres!', 1.8, true); break;
			case 'geyser': Sound.boing(); this.view.shake = Math.max(this.view.shake, 0.35); break;
			case 'boostPad': if (d.p === me) Sound.click(); break;
			case 'bounce': Sound.bounce(); break;
			case 'neutral': this.notice('⚽ ' + T('bote_neutral'), 1.6); break;
			case 'advantage': this.notice('✔ ' + T('ventaja'), 1.4); break;
			case 'steal': if (d.p === me) this.moment({ title: '🫳 ¡ROBO!', sub: 'Balón recuperado', tier: 0 }); else if (d.q === me || d.from === me) this.notice('Te han quitado el balón', 1.4); Sound.swoosh(); break;
			case 'hazardWarn': {
				const lbl = d.kind === 'Ola' ? '🌊 ' + T('aviso_ola') : d.kind === 'Canon' ? '💨 ' + T('aviso_canon') : '';
				// [U-17] El aviso en el campo lo dibuja la vista con el reloj de la simulación (05p_sedes.js). El texto sale aunque
				// la «Pantalla limpia» esté puesta (es la señal de un peligro, D-40) y suena como pide el §3.23: bocina con la
				// ola y silbido con los cañones.
				if (lbl) this.notice(lbl, 2.2, true);
				if (d.kind === 'Ola') Sound.horn(); else if (d.kind === 'Canon') Sound.whistle();
				break;
			}
			case 'hazard':
				if ((ARC.Director.HazardIgnore || []).includes(d.kind)) break; // [U-16] la pista de Disco solo cambia de color: ni temblor ni «boing»
				this.view.shake = Math.max(this.view.shake, 0.3); Sound.boing(); break;
			case 'comment': this.showSubtitle(d); break;
			case 'gesture': this.showGestureBubble(d.p, d.name); break;
			case 'results': this.finishMatch(d); break;
			case 'fieldChallengeWarn': this.notice('🎯 Llega un reto de la cancha…', 1.8, true); Sound.tick(); break;
			case 'fieldChallenge': this.banner('🎯 ' + d.label, FCH.Duration + ' s · premio: habilidades + acelerón', '#c98f1c', 2.4); Sound.unlock(); break;
			case 'fieldChallengeEnd':
				if (!d.done) this.notice('🎯 Nadie superó el reto', 1.4);
				else if (me && d.team === me.team) { this.moment({ title: '🎯 ¡RETO SUPERADO!', sub: 'Habilidades recargadas + acelerón', tier: 2 }); Sound.levelUp(); }
				else { this.notice('🎯 ' + C.Teams[d.team].name + ' superó el reto', 1.8); Sound.danger(); }
				break;
			case 'clearance': if (d.p === me) this.moment({ title: '🧤 ¡DESPEJE!', sub: d.kind === 'pase' ? 'Pase largo a ' + this.nameOf(d.q) : 'Lejos del peligro', tier: 1 }); Sound.boing(); break;
			case 'botTakeover': if (d.p === me) { this.notice('🤖 Un bot juega por ti (regla 15.1). Muévete para volver.', 3, true); Sound.danger(); } break;
			case 'botRelease': if (d.p === me) this.notice('🎮 ¡Vuelves a mandar tú!', 1.4); break;
			case 'passRequest': if (d.p === me) { me._bubble = { text: '🙋 ¡Pásamela!', until: performance.now() + 1200 }; Sound.tone(660, 0.08, 'triangle', 0.06); Sound.tone(880, 0.1, 'triangle', 0.06, 0, 0.08); this.coachDone('pasar'); } break;
			case 'sinBinEnd': this.notice('🪑→ ' + this.nameOf(d.p) + ' vuelve al campo', 1.6); break;
		}
	},
	nameOf(p) { return p.human ? 'Tú' : p.name; },
	showSubtitle(d) {
		if (this.clean()) return; // [U-13] los comentaristas se oyen, pero sin texto en pantalla
		const subs = $('#subs');
		const cols = C.Commentary.SubtitleColors;
		d.parts.forEach((part, i) => {
			setTimeout(() => {
				const who = part[0] || 'Rayas';
				const txt = part[1].replace(/\{(\w+)\}/g, (_, k) => (d.vars[k] !== undefined ? d.vars[k] : ''));
				const row = el('div', 'sub');
				const chip = el('span', 'who', (who === 'Rayas' ? '🧦 ' : '🧦◆ ') + who);
				chip.style.background = cols[who] || BRAND.RojoTrapo;
				chip.style.color = BRAND.Tinta; // [U-12] tinta sobre los tres colores claros (el blanco sobre azul claro no llegaba a AA)
				row.appendChild(chip); row.appendChild(el('span', 'tx', txt));
				subs.appendChild(row);
				while (subs.children.length > 3) subs.removeChild(subs.firstChild);
				setTimeout(() => row.classList.add('out'), 3700);
				setTimeout(() => row.remove(), 4100);
				if (Sound.on) { Sound.init(); for (let k = 0; k < Math.min(8, Math.ceil(txt.length / 6)); k++) Sound.tone(who === 'Rayas' ? 520 + Math.random() * 140 : 190 + Math.random() * 50, 0.05, 'triangle', 0.018, 0, k * 0.07); }
			}, i * 1700);
		});
	},
	showProposal(d) {
		this.speed = 1; const sp = $('#bSpd'); if (sp) sp.textContent = '×1'; // los 5 s de la propuesta se miden en tiempo real
		const pr = $('#proposal'); pr.hidden = false;
		$('#propText').textContent = T('propuesta_posicion', { pos: POS_ICON[d.position] + ' ' + posLabel(d.position), name: d.name });
		let s = d.seconds;
		$('#propT').textContent = s + ' s';
		const iv = setInterval(() => { s--; $('#propT').textContent = s + ' s'; if (s <= 0 || pr.hidden) { clearInterval(iv); pr.hidden = true; } }, 1000);
	},
	showGestureBubble(p, name) {
		const tag = this.tags && this.tags.get(p);
		if (!tag) return;
		p._bubble = { text: C.Gestures.Icons[name] + ' ' + T('gesto_' + name), until: performance.now() + C.Gestures.Duration * 1000 };
	},
	sendGesture(g) {
		const p = this.sim.human;
		this.wheelOpen = false; $('#wheel').hidden = true;
		if (!p) return;
		// Límite de 3 gestos cada 5 s (§4.16): más = 30 s de silencio.
		const now = this.sim.t;
		p._gt = (p._gt || []).filter((t) => now - t < C.Gestures.LimitWindow);
		if (p._silence && now < p._silence) { this.notice(T('gestos_silenciados', { seconds: Math.ceil(p._silence - now) }), 1.8); return; }
		p._gt.push(now);
		if (p._gt.length > C.Gestures.LimitCount) { p._silence = now + C.Gestures.SilenceDuration; this.notice(T('gestos_silenciados', { seconds: C.Gestures.SilenceDuration }), 2); return; }
		this.sim.gesture(p, g);
		Sound.tone(500 + C.Gestures.List.indexOf(g) * 70, 0.14, 'triangle', 0.08);
	},

	// ── Presentación y resultados ───────────────────────────────────────
	showPresentation() {
		const sim = this.sim, pr = $('#presentation');
		pr.hidden = false;
		const card = (p) => { const T_ = C.Teams[p.team]; return `<div class="pc" style="--tc:${T_.color};--td:${T_.dark}"><b>${POS_ICON[p.role]} ${p.name}${p.isBot ? ' 🔘' : ''}</b><small>${posLabel(p.role)}</small></div>`; };
		const col = (team) => `<div class="pcol">${sim.players.filter((p) => p.team === team).map(card).join('')}</div>`;
		pr.innerHTML = `<div class="panel"><h2>${T('estado_Presentacion')}</h2><div class="pgrid">${col('A')}<div class="pmid"><div class="vs">${C.Teams.A.name}<br>vs<br>${C.Teams.B.name}</div><p>${STADIUM_LABEL[sim.opts.stadium] || sim.opts.stadium}</p><button id="ready" class="primary">✔ ${T('listo')}</button><small id="ptime"></small></div>${col('B')}</div></div>`;
		$('#ready').addEventListener('click', () => { sim.setReady(); Sound.click(); });
		this.presTick = setInterval(() => {
			if (!this.sim || this.sim.state !== 'Presentacion') { pr.hidden = true; clearInterval(this.presTick); if (this.sim && !this.bg && !this.paused && this.overlay.hidden) this.touchUI.hidden = !this.isTouch(); return; }
			const left = Math.ceil(C.Match.PresentationDuration - this.sim.stateT);
			const t = $('#ptime'); if (t) t.textContent = left + ' s';
		}, 200);
	},
	// ── Entrada ─────────────────────────────────────────────────────────
	inputState() { return { camDist: this.camDist || 1 }; },
	buildInput(canvas) {
		const dn = (e) => {
			if (this.bg) return;
			const k = e.code;
			if (['Space', 'Tab', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].includes(k)) e.preventDefault();
			if (e.repeat) return;
			this.keys[k] = true;
			Sound.init();
			const sim = this.sim;
			if (k === 'Escape') { if (this.wheelOpen) { this.wheelOpen = false; $('#wheel').hidden = true; } else this.togglePause(); }
			else if (k === 'Space') this.actionDown('shoot');
			else if (k === 'KeyE') this.actionDown('pass');
			else if (k === 'KeyF') this.actionDown('tackle');
			else if (k === 'KeyQ') this.actionDown('ability', 0);
			else if (k === 'KeyZ') this.actionDown('ability', 1);
			else if (k === 'KeyX') this.actionDown('ability', 2);
			else if (k === 'KeyC') this.actionDown('ability', 3);
			else if (/^Digit[1-4]$/.test(k) && !this.wheelOpen) this.actionDown('ability', +k.slice(5) - 1);
			else if (k === 'KeyR') this.actionDown('hurl');
			else if (k === 'KeyV') this.actionDown('jump');
			else if (k === 'KeyG') { this.wheelOpen = !this.wheelOpen; $('#wheel').hidden = !this.wheelOpen; }
			else if (k === 'KeyB') this.toggleCam();
			else if (k === 'KeyT') this.sendEmote();
			else if (k === 'KeyH') this.toggleHelp();
			else if (k === 'Tab') { this.showBoard = true; }
			else if (/^Digit[1-8]$/.test(k) && this.wheelOpen) this.sendGesture(C.Gestures.List[+k.slice(5) - 1]);
		};
		const up = (e) => {
			const k = e.code; this.keys[k] = false;
			if (this.bg) return;
			if (k === 'KeyE') this.actionUp('pass');
			else if (k === 'Space') this.actionUp('shoot');
			else if (k === 'KeyR') this.actionUp('hurl');
			else if (k === 'Tab') this.showBoard = false;
		};
		window.addEventListener('keydown', dn);
		window.addEventListener('keyup', up);
		canvas.addEventListener('contextmenu', (e) => e.preventDefault());
		canvas.addEventListener('mousedown', (e) => {
			canvas.focus(); Sound.init();
			if (this.bg) return;
			// [U-09] Controles clásicos: clic izquierdo = tiro / patada, clic derecho = pase (mantener = apuntar).
			if (!e.shiftKey) { if (e.button === 0) { this.actionDown('shoot'); this.mouseAct = 'shoot'; } else if (e.button === 2) { this.actionDown('pass'); this.mouseAct = 'pass'; } }
			this.drag = { x: e.clientX, y: e.clientY, b: e.button };
		});
		window.addEventListener('mouseup', () => { if (this.bg) return; if (this.mouseAct) { this.actionUp(this.mouseAct); this.mouseAct = null; } this.drag = null; });
		window.addEventListener('mousemove', (e) => {
			if (!this.drag || this.bg || !e.shiftKey && !(e.buttons & 4)) return;
			this.view.yaw += (e.clientX - this.drag.x) * 0.006 * (+this.prefs.camSens || 1); this.view.manualYawUntil = this.view.t + 1.5; this.view.pitch = clamp(this.view.pitch + (e.clientY - this.drag.y) * 0.2, -60, -12);
			this.drag.x = e.clientX; this.drag.y = e.clientY;
		});
		canvas.addEventListener('wheel', (e) => { this.camDist = clamp((this.camDist || 1) + e.deltaY * 0.001, 0.7, 1.6); e.preventDefault(); }, { passive: false });
		window.addEventListener('blur', () => this.cancelHeld()); // [QA controles] sin el keyup/mouseup de lo que se soltó fuera, nada se queda cargando
		this.buildTouch();
	},
	// [QA controles] Suelta lo que estaba pulsado SIN disparar nada (tiro, patada, pase y catapulta): al perder el foco de la
	// ventana, al pausar, con un toque cancelado por el sistema y al volver a sacar. keepKeys = conserva las teclas de mover.
	cancelHeld(keepKeys) {
		if (!keepKeys) { this.keys = {}; this.stick = null; } // el joystick vuelve con el siguiente touchmove si el dedo sigue ahí
		this.mouseAct = null; this.drag = null;
		const sim = this.sim, me = sim && sim.human;
		if (!me || this.bg) return;
		me.shootStart = null; me.kickStart = null; me.passStart = null; me.throwStart = null;
		if (sim.hurlCharging) { sim.hurlCharging = false; if (me.catapult && me.catapult.role === 'launcher') sim.cancelSession(me.catapult.session, 'cancelada'); }
		this.hud.querySelectorAll('#actions .act.on, #abils .ab.on').forEach((b) => b.classList.remove('on'));
	},
	// [U-06] Acciones del modo arcade (teclado, botones en pantalla y táctil usan lo mismo).
	actionDown(a, slot) {
		const sim = this.sim, me = sim && sim.human;
		if (!sim || this.bg || !me || this.paused) return; // [QA controles] en pausa no se hace nada
		sim.humanActivity();
		if (a === 'shoot') { if (me.state === 'Caido') sim.humanJump(); else sim.humanShootDown(); } // [U-09] con balón = tiro; sin balón = patada
		else if (a === 'pass') { if (me.catapult && me.catapult.role === 'launcher') sim.humanThrowDown(); else sim.humanPassDown(); }
		else if (a === 'tackle') sim.humanTackle();
		else if (a === 'ability') {
			// [QA controles] Una habilidad bloqueada responde con un gesto del botón (sin texto: pantalla limpia, U-13).
			const ab = sim.abilityInfo ? sim.abilityInfo(me)[slot || 0] : null, b = this.hud.querySelectorAll('#abils .ab')[slot || 0];
			if (ab && ab.locked && b) { b.classList.remove('nope'); void b.offsetWidth; b.classList.add('nope'); }
			sim.humanAbility(slot || 0);
		}
		else if (a === 'hurl') sim.humanHurlDown();
		else if (a === 'jump') sim.humanJump();
		else if (a === 'sprint') { this.sprintToggle = !this.sprintToggle; const b = this.hud.querySelector('.act.sprint'); if (b) b.classList.toggle('lit', this.sprintToggle); }
	},
	actionUp(a) {
		const sim = this.sim, me = sim && sim.human;
		if (!sim || this.bg) return;
		if (a === 'shoot') sim.humanShootUp();
		else if (a === 'pass') { if (me && me.catapult && me.catapult.role === 'launcher') sim.humanThrowUp(); else sim.humanPassUp(); }
		else if (a === 'hurl') sim.humanHurlUp();
	},
	// [U-09] Barra de las 4 habilidades de la posición (con su tecla, su espera y las bloqueadas).
	buildAbilityBar() {
		const box = $('#abils');
		box.innerHTML = [0, 1, 2, 3].map((i) => `<button class="ab" data-i="${i}"><b>⭐</b><span>·</span><kbd>${AB_KEYS[i]}</kbd><i class="cd"></i></button>`).join('');
		box.querySelectorAll('.ab').forEach((b) => {
			const i = +b.dataset.i, down = (e) => { e.preventDefault(); Sound.init(); this.actionDown('ability', i); b.classList.add('on'); }, up = (e) => { e.preventDefault(); b.classList.remove('on'); };
			b.addEventListener('mousedown', down); b.addEventListener('touchstart', down, { passive: false });
			b.addEventListener('mouseup', up); b.addEventListener('touchend', up, { passive: false }); b.addEventListener('touchcancel', up, { passive: false });
		});
	},
	handDown(s) { if (this.sim && !this.bg) { this.sim.humanActivity(); this.sim.humanPress(s); } this.handHeld = this.handHeld || {}; this.handHeld[s] = true; },
	handUp(s) { if (this.sim && !this.bg) this.sim.humanRelease(s); if (this.handHeld) this.handHeld[s] = false; },
	applyInput() {
		const sim = this.sim, p = sim.human;
		if (!p || this.bg) return;
		if (p.unstuckDue && sim.t >= p.unstuckDue) { // [QA controles] Desatascar: en tiempo de partido y en un hueco libre (antes caías encima de tu portero)
			p.unstuckDue = 0; sim.releaseAll(p, true);
			const x = p.side * (HL - 8), libre = (z) => sim.players.every((q) => q === p || hyp(q.x - x, q.z - z) > 8);
			p.x = x; p.z = [0, 12, -12, 24, -24].find(libre) || 0; p.vx = p.vz = 0;
			this.notice('Reapareces en tu línea de portería', 1.8, true);
		}
		const k = this.keys, v = this.view;
		let mx = (k.KeyD || k.ArrowRight ? 1 : 0) - (k.KeyA || k.ArrowLeft ? 1 : 0), mz = (k.KeyW || k.ArrowUp ? 1 : 0) - (k.KeyS || k.ArrowDown ? 1 : 0);
		if (this.stick) { mx += this.stick.x; mz += this.stick.z; }
		const sens = +this.prefs.camSens || 1;
		if (k.BracketLeft || k.BracketRight) { v.yaw += (k.BracketRight ? 1 : -1) * 0.035 * sens; v.manualYawUntil = v.t + 1.5; } // [U-10] girar a mano pausa el giro automático
		const yaw = v.camMode === 'side' ? -Math.PI / 2 : v.yaw; // [QA controles] la cámara lateral mira hacia −z (05_render) y no usa view.yaw: W = arriba en pantalla
		const f = { x: Math.cos(yaw), z: Math.sin(yaw) }, r = { x: -f.z, z: f.x };
		let dx = f.x * mz + r.x * mx, dz = f.z * mz + r.z * mx;
		const l = hyp(dx, dz); if (l > 1) { dx /= l; dz /= l; }
		if (l > 0.05) { sim.humanActivity(); if (sim.playing) this.coachDone('mover'); }
		if (p.botControl) return; // regla 15.1: el bot manda hasta que haya una entrada
		p.in = { dx, dz, sprint: !!(k.ShiftLeft || k.ShiftRight || (this.stick && this.stick.mag > C.Controls.MobileSprintThreshold) || this.sprintToggle) };
		p.wantGetUp = !!k.Space || !!k.KeyV || p.wantGetUp;
		sim.humanPitch = clamp(Math.abs(v.pitch), C.Catapult.PitchMinDeg, C.Catapult.PitchMaxDeg);
	},
	buildTouch() {
		const t = this.touchUI;
		// [U-09/U-10] Controles clásicos: joystick flotante (aparece donde pones el dedo en la mitad izquierda), con zona muerta
		// y curva de respuesta (Config.Arcade.Feel), más los botones de acción y de habilidad.
		t.innerHTML = `<div id="joyzone"></div><div id="joy"><i></i></div>`;
		const joy = $('#joy', t), knob = $('i', joy), zone = $('#joyzone', t), FE = ARC.Feel;
		let center = null, tid = null;
		const move = (touch) => {
			const r = joy.getBoundingClientRect(), cx = center ? center.x : r.left + r.width / 2, cy = center ? center.y : r.top + r.height / 2;
			let dx = (touch.clientX - cx) / (r.width / 2), dy = (touch.clientY - cy) / (r.height / 2);
			const m = hyp(dx, dy); if (m > 1) { dx /= m; dy /= m; }
			const mm = Math.min(1, m), eff = mm < FE.joyDeadZone ? 0 : Math.pow((mm - FE.joyDeadZone) / (1 - FE.joyDeadZone), FE.joyCurve);
			const k = mm > 1e-3 ? eff / mm : 0;
			this.stick = eff > 0 ? { x: dx * k, z: -dy * k, mag: eff } : null;
			knob.style.transform = `translate(${dx * 38}px,${dy * 38}px)`;
		};
		const start = (e, floating) => {
			e.preventDefault(); Sound.init(); if (this.sim) this.sim.humanActivity();
			const tc = e.changedTouches[0]; tid = tc.identifier;
			if (floating) { center = { x: tc.clientX, y: tc.clientY }; joy.classList.add('float'); joy.style.left = (tc.clientX - joy.offsetWidth / 2) + 'px'; joy.style.top = (tc.clientY - joy.offsetHeight / 2) + 'px'; joy.style.bottom = 'auto'; }
			move(tc);
		};
		const end = (e) => { for (const tc of e.changedTouches) if (tc.identifier === tid) { this.stick = null; center = null; tid = null; knob.style.transform = ''; joy.classList.remove('float'); joy.style.left = joy.style.top = joy.style.bottom = ''; } };
		const mv = (e) => { e.preventDefault(); for (const tc of e.changedTouches) if (tc.identifier === tid) move(tc); };
		joy.addEventListener('touchstart', (e) => start(e, false), { passive: false });
		zone.addEventListener('touchstart', (e) => start(e, true), { passive: false });
		for (const el2 of [joy, zone]) { el2.addEventListener('touchmove', mv, { passive: false }); el2.addEventListener('touchend', end); el2.addEventListener('touchcancel', end); }
	},

	// ── Actualización del HUD cada cuadro ───────────────────────────────
	// Minimapa: solo en los campos grandes (en el reglamentario se ve todo el campo). Líneas del campo, jugadores y balón.
	drawRadar(sim) {
		const cv = $('#radar');
		if (!cv) return;
		const show = KX > 1 && !this.bg;
		cv.style.display = show ? '' : 'none';
		if (!show) return;
		const g = cv.getContext('2d'), w = cv.width, h = cv.height, pad = 6;
		const sx = (w - pad * 2) / (2 * HL), sz = (h - pad * 2) / (2 * HW);
		const X = (x) => pad + (x + HL) * sx, Z = (z) => pad + (z + HW) * sz;
		g.clearRect(0, 0, w, h);
		g.fillStyle = '#3f7a45'; g.fillRect(0, 0, w, h); // [U-12] tapete de fieltro verde
		g.strokeStyle = 'rgba(255,243,220,.9)'; g.lineWidth = 1.5; g.setLineDash([4, 3]); // líneas cosidas
		g.strokeRect(X(-HL), Z(-HW), 2 * HL * sx, 2 * HW * sz);
		g.beginPath(); g.moveTo(X(0), Z(-HW)); g.lineTo(X(0), Z(HW)); g.stroke();
		g.beginPath(); g.ellipse(X(0), Z(0), F.CenterCircleRadius * sx, F.CenterCircleRadius * sz, 0, 0, TWO_PI); g.stroke();
		for (const s of [-1, 1]) {
			g.strokeRect(X(s < 0 ? -HL : HL - F.AreaDepth), Z(-F.AreaWidth / 2), F.AreaDepth * sx, F.AreaWidth * sz);
			g.fillStyle = C.Teams[s < 0 ? 'A' : 'B'].color; g.fillRect(X(s < 0 ? -HL : HL) - 2, Z(-GW), 4, 2 * GW * sz);
		}
		g.setLineDash([]);
		for (const p of sim.players) {
			if (p.state === 'Expulsado') continue;
			g.fillStyle = C.Teams[p.team].color; g.strokeStyle = '#ffffff'; g.lineWidth = p === sim.human ? 2 : 1;
			g.beginPath(); g.arc(X(p.x), Z(p.z), p === sim.human ? 4.2 : 3, 0, TWO_PI); g.fill(); g.stroke();
		}
		const fcd = sim.fc && sim.fc.name && sim.fc.data;
		if (fcd && fcd.x !== undefined) { g.strokeStyle = '#ffc23c'; g.lineWidth = 2; g.beginPath(); g.arc(X(fcd.x), Z(clamp(fcd.z, -HW, HW)), 5, 0, TWO_PI); g.stroke(); }
		g.fillStyle = '#ffffff'; g.strokeStyle = '#2a2420'; g.lineWidth = 1.5;
		g.beginPath(); g.arc(X(sim.ball.x), Z(sim.ball.z), 3.4, 0, TWO_PI); g.fill(); g.stroke();
		// Encuadre de la cámara (zona visible aproximada).
		const v = this.view;
		if (v) { g.strokeStyle = 'rgba(255,230,120,.7)'; g.lineWidth = 1; g.strokeRect(X(v.camLook.x - 60), Z(v.camLook.z - 34), 120 * sx, 68 * sz); }
	},
	updateHUD() {
		const sim = this.sim, v = this.view, now = performance.now();
		if (!sim) return;
		$('#scA').textContent = sim.score.A; $('#scB').textContent = sim.score.B;
		this.drawRadar(sim);
		// Reloj, fase y Recta final.
		const clock = $('#clock'), phase = $('#phase'), cb = $('#clockbox');
		const recta = sim.rectaFinal;
		if (sim.golden) { clock.textContent = fmtTime(C.Match.GoldenGoalDuration - sim.goldenT); phase.textContent = '✨ ' + T('gol_de_oro'); }
		else { clock.textContent = fmtTime(sim.clock.elapsed); phase.textContent = recta ? '⏱ ' + T('recta_final') : T('mitad', { n: sim.clock.half }); }
		cb.classList.toggle('amber', recta || sim.golden);
		// Iconos de posición (gris = bot, cruz = expulsado).
		for (const team of ['A', 'B']) {
			const list = sim.players.filter((p) => p.team === team).sort((a, b) => C.Positions.Order.indexOf(a.role) - C.Positions.Order.indexOf(b.role) || a.id - b.id);
			list.forEach((p, i) => {
				const e = $('#pi' + team + i); if (!e) return;
				e.className = 'pi' + (p.isBot ? ' bot' : '') + (p.state === 'Expulsado' ? ' out' : '') + (p === sim.human ? ' me' : '');
				e.firstChild.textContent = POS_ICON[p.role];
			});
		}
		// Manos y resistencia.
		const me = sim.human;
		$('#stam').style.display = me ? '' : 'none';
		$('#abils').style.display = me ? '' : 'none';
		if (me) {
			const stitches = $('#stam').children, frac = me.stamina / C.Body.Stamina.Max;
			for (let i = 0; i < 10; i++) { stitches[i].style.opacity = i < Math.ceil(frac * 10) ? 1 : 0.12; stitches[i].className = frac < 0.25 ? 'low' : me.sprinting ? 'sp' : ''; }
			// Carga del lanzamiento / catapulta.
			const ch = $('#charge');
			if (me.throwStart !== null && (sim.ball.holder === me || (me.catapult && me.catapult.role === 'launcher'))) {
				const H = C.Hands, e = sim.t - me.throwStart;
				const f = me.catapult ? (sim.sessionFrac(me.catapult.session) || 0) : clamp((e - H.PassChargeMin) / (H.PassChargeMax - H.PassChargeMin), 0, 1);
				ch.hidden = false; ch.firstChild.style.width = (f * 100) + '%';
			} else if (me.catapult && me.catapult.role === 'launcher') { ch.hidden = false; ch.firstChild.style.width = ((sim.sessionFrac(me.catapult.session) || 0) * 100) + '%'; }
			else ch.hidden = true;
			// [U-06] Medidor del tiro: fuerza y altura en vivo; anillo del botón Disparar.
			const sm = $('#shotmeter');
			const kicking = me.kickStart !== null && me.kickStart !== undefined;
			if (me.shootStart !== null && sim.ball.holder === me || kicking) {
				const held = sim.t - (kicking ? me.kickStart : me.shootStart), sh = kicking ? kickSpeed(held, me.role) : arcadeShot(held, me.role, me.superShotUntil > sim.t), q = kicking ? 'normal' : shotQuality(held);
				const clearing = !kicking && sim.inClearZone(me);
				sm.classList.toggle('kick', kicking);
				sm.hidden = false; sm.querySelector('i').style.height = (sh.f * 100) + '%';
				sm.querySelector('i').style.background = q === 'perfecto' ? '#ffc23c' : q === 'sobrecarga' ? '#ff5a46' : sh.f > 0.5 ? '#f0a23c' : '#4bae6e';
				sm.classList.toggle('perfect', q === 'perfecto' && !clearing); sm.classList.toggle('over', q === 'sobrecarga' && !clearing); sm.classList.toggle('clear', clearing);
				const inReach = kicking && !!sim.kickableBall(me);
				$('#shotpct').textContent = clearing ? 'DESPEJE' : q === 'perfecto' ? '¡PERFECTO!' : q === 'sobrecarga' ? '¡Demasiado!' : (sh.f < 0.34 ? 'Flojo ' : sh.f < 0.75 ? 'Medio ' : 'Fuerte ') + Math.round(sh.f * 100) + ' %';
				$('#shotinfo').innerHTML = clearing ? 'lejos del peligro' : kicking ? (inReach ? '🦶 ¡suelta para patear!' : 'acércate al balón') : `fuerza ${Math.round(sh.speed)}<br>altura ${Math.round(sh.pitch)}°`;
				this.hud.querySelector('.act.shoot .rg').style.strokeDashoffset = String(100 - sh.f * 100);
			} else { sm.hidden = true; this.hud.querySelector('.act.shoot .rg').style.strokeDashoffset = '100'; }
			this.updateAbilityBar(sim, me);
			const holds = sim.ball.holder === me, mateHolds = sim.ball.holder && sim.ball.holder.team === me.team && !holds;
			this.hud.querySelector('.act.shoot').classList.toggle('idle', !holds && !sim.kickableBall(me));
			this.hud.querySelector('.act.shoot span').textContent = holds ? (sim.inClearZone(me) ? 'Despejar' : 'Tiro') : 'Patada';
			this.hud.querySelector('.act.shoot b').textContent = holds ? '🦶' : '💥';
			this.hud.querySelector('.act.sprint').classList.toggle('on', !!me.sprinting);
			this.updateFieldBox(sim, me);
			this.hud.querySelector('.act[data-a=pass] span').textContent = mateHolds ? '¡Pásamela!' : 'Pase';
			this.hud.querySelector('.act[data-a=pass]').classList.toggle('ask', !!mateHolds);
			this.updateAimAids(me);
			const hint = $('#hint');
			let h = '';
			if (this.clean()) { if (!hint.hidden) hint.hidden = true; } else {
			if (sim.state === 'Presentacion') h = '';
			else if (me.state === 'Caido') h = 'Pulsa <kbd>Espacio</kbd> para levantarte';
			else if (sim.ball.holder === me && sim.inClearZone(me)) h = '🧤 <kbd>Espacio</kbd>: despejar (toque = automático · mantén = hacia donde miras)';
			else if (sim.ball.holder === me) h = 'Mantén <kbd>Espacio</kbd> = tiro (barra de fuerza) · <kbd>E</kbd> toque = pase · mantén <kbd>E</kbd> = pase apuntado · <kbd>Q</kbd><kbd>Z</kbd><kbd>X</kbd><kbd>C</kbd> habilidades';
			else if (me.catapult && me.catapult.role === 'launcher') h = 'Mantén y pulsa <kbd>E</kbd> para lanzar a tu compañero';
			else if (!sim.ball.holder && sim.playing) h = 'Acércate al balón para agarrarlo · o mantén <kbd>Espacio</kbd> cerca de él para <b>patearlo</b> (también en el aire)';
			hint.hidden = false; hint.innerHTML = h; hint.style.opacity = h ? 1 : 0;
			}
		}
		// Cuenta atrás del saque.
		if (sim.state === 'Saque') {
			const dur = sim.kickKind === 'freekick' ? 1.2 : C.Match.KickoffCountdown, left = Math.ceil(dur - sim.stateT);
			if (left !== this.lastCountdown && left > 0) { this.lastCountdown = left; if (!this.clean()) this.banner(String(left), T('estado_Saque'), BRAND.Tinta, 0.9); Sound.tick(); }
		}
		// Avisos temporales.
		if (now > this.noticeUntil) $('#notice').hidden = true;
		if (now > this.bannerUntil) $('#banner').hidden = true;
		if (now > this.cardUntil) $('#foulcard').hidden = true;
		const sb = $('#sinbin');
		if (me && me.state === 'Expulsado') { sb.hidden = false; sb.textContent = '🟥 ' + T('expulsado_s', { s: Math.ceil(me.sinBinUntil - sim.t) }); } else sb.hidden = true;
		this.updateLabels(now);
		this.updateArrow();
		this.updateScoreboard();
	},
	// [U-07] Reto de la cancha activo: qué hay que hacer, cuánto queda y el progreso de tu equipo.
	updateFieldBox(sim, me) {
		const box = $('#fcbox'), fc = sim.fc;
		const on = !!(fc && fc.name && sim.playing);
		this.hud.classList.toggle('fc', on);
		if (!on) { box.hidden = true; return; }
		const left = Math.max(0, Math.ceil(fc.until - sim.t)), D = FCH.List[fc.name];
		let prog = '';
		if (fc.name === 'Zona') { const v = fc.data.prog[me.team] || 0; prog = `<span class="cbar"><i style="width:${clamp(v / D.hold, 0, 1) * 100}%"></i></span>`; }
		else if (fc.name === 'Pases') { const pc = sim.passChain, n = pc.team === me.team ? pc.n : 0; prog = `<span class="dots">${Array.from({ length: D.count }, (_, i) => `<i class="${i < n ? 'on' : ''}"></i>`).join('')}</span>`; }
		box.hidden = false;
		box.innerHTML = `<b>🎯 ${D.label}</b>${prog}<small>${left} s</small>`;
	},
	// [U-09] Estado de los 4 botones de habilidad: icono, tecla, espera, activa y bloqueadas (con lo que falta).
	updateAbilityBar(sim, me) {
		const info = sim.abilityInfo(me), plays = (typeof Profile !== 'undefined' && Profile.data && Profile.data.positions[me.role]) || 0;
		const btns = $('#abils').children;
		for (let i = 0; i < 4; i++) {
			const b = btns[i], a = info[i];
			if (!a) { b.style.display = 'none'; continue; }
			b.style.display = '';
			const key = b._k || (b._k = {});
			if (key.name !== a.name || key.locked !== a.locked) {
				key.name = a.name; key.locked = a.locked;
				b.querySelector('b').textContent = a.locked ? '🔒' : ABILITY_ICON[a.name];
				b.querySelector('span').textContent = ABILITY_LABEL[a.name];
				const need = ARC.AbilityUnlock[i];
				b.title = a.locked ? `${ABILITY_LABEL[a.name]}: se desbloquea con ${need} partidos de ${posLabel(me.role)} (llevas ${plays})` : `${ABILITY_LABEL[a.name]} (${AB_KEYS[i]}): ${ABILITY_DESC[a.name]}`;
			}
			b.classList.toggle('locked', a.locked); b.classList.toggle('ready', !a.locked && a.left <= 0); b.classList.toggle('live', a.active);
			const cd = b.querySelector('.cd');
			cd.style.height = a.locked ? '100%' : ((1 - a.ready) * 100) + '%';
			cd.textContent = a.locked ? ARC.AbilityUnlock[i] + 'P' : a.left > 0 ? Math.ceil(a.left) : '';
		}
	},
	updateAimAids(me) {
		const sim = this.sim, v = this.view;
		// [U-09] Pase apuntado: parábola, punto de caída y distancia en metros (1 stud = 28 cm).
		const aim = sim.aimPreview(), tag = $('#aimtag');
		if (aim) {
			const pts = [], n = 24, H = aim.h;
			for (let i = 0; i < n; i++) { const k = i / (n - 1); pts.push({ x: lerp(aim.from.x, aim.to.x, k), y: 3 + 4 * H * k * (1 - k), z: lerp(aim.from.z, aim.to.z, k) }); }
			v.setArc(pts, aim.q ? '#5fe08a' : '#ffc23c');
			v.setAimRing(aim.to.x, aim.to.z, !!aim.q);
			const pr = v.project(aim.to.x, 2, aim.to.z);
			tag.hidden = pr.behind;
			if (!pr.behind) { tag.style.transform = `translate(${pr.x.toFixed(0)}px,${pr.y.toFixed(0)}px) translate(-50%,-130%)`; tag.innerHTML = `<b>${Math.round(aim.d * C.Units.CentimetersPerStud / 100)} m</b>${aim.q ? '<span>→ ' + this.nameOf(aim.q) + '</span>' : '<span>al espacio</span>'}<i style="width:${Math.round(aim.frac * 100)}%"></i>`; }
			v.targetRing.visible = false;
			return;
		}
		tag.hidden = true; v.setAimRing(null);
		// Anillo sobre lo que agarrarías.
		let show = false;
		if (sim.playing && sim.canUseHands(me) && (me.hands.L.kind === 'Libre' || me.hands.R.kind === 'Libre')) {
			const tg = sim.findGrabTarget(me);
			if (tg && tg.type) {
				const pos = tg.type === 'Balon' ? sim.ball : tg.ref;
				if (tg.type !== 'Balon' || sim.ball.holder !== me) { v.targetRing.position.set(pos.x, 0.2, pos.z); v.targetRing.material.color.set(tg.type === 'Rival' ? BRAND.RojoTrapo : tg.type === 'Companero' ? BRAND.VerdeFieltro : BRAND.AmarilloBoton); show = true; }
			}
		}
		v.targetRing.visible = show;
		// Arco del lanzamiento.
		let pts = null;
		if ((me.throwStart !== null || me.shootStart !== null) && sim.playing) {
			const H = C.Hands, e = sim.t - me.throwStart;
			let range, pitch, o = { x: me.x, y: 4.5, z: me.z };
			if (me.catapult && me.catapult.role === 'launcher') {
				const fr = sim.sessionFrac(me.catapult.session);
				if (fr !== null) { const K = C.Catapult; range = lerp(K.RangeMin, K.RangeMax + (me.role === 'Muelle' ? K.MuelleRangeBonus : 0), fr); pitch = clamp(Math.abs(v.pitch), K.PitchMinDeg, K.PitchMaxDeg) * RAD; o.y = K.LiftHeight; }
			} else if (sim.ball.holder === me) {
				range = lerp(H.PassRangeMin, H.PassRangeMax, clamp((e - H.PassChargeMin) / (H.PassChargeMax - H.PassChargeMin), 0, 1)); pitch = 30 * RAD;
			}
			if (!range && sim.ball.holder === me && me.shootStart !== null) {
				const sh = arcadeShot(sim.t - me.shootStart, me.role, me.superShotUntil > sim.t);
				const p2 = sh.pitch * RAD, spd = sh.speed, g2 = GRAV * sim.gMul * sim.bm.gravity;
				const vx = Math.cos(me.fa) * spd * Math.cos(p2), vz = Math.sin(me.fa) * spd * Math.cos(p2), vy = spd * Math.sin(p2);
				pts = []; for (let i = 0; i < 24; i++) { const t = i * 0.05; pts.push({ x: o.x + vx * t, y: Math.max(0.3, o.y + vy * t - 0.5 * g2 * t * t), z: o.z + vz * t }); }
			}
			if (range) {
				const sp = Math.sqrt((range * GRAV) / Math.sin(2 * pitch)), vx = Math.cos(me.fa) * sp * Math.cos(pitch), vz = Math.sin(me.fa) * sp * Math.cos(pitch), vy = sp * Math.sin(pitch);
				pts = []; for (let i = 0; i < 24; i++) { const t = i * 0.045; pts.push({ x: o.x + vx * t, y: Math.max(0.3, o.y + vy * t - 0.5 * GRAV * t * t), z: o.z + vz * t }); }
			}
		}
		v.setArc(pts, '#ffc23c');
	},
	updateLabels(now) {
		const v = this.view, sim = this.sim;
		for (const [p, d] of this.tags) {
			const pr = v.project(p.x, p.y + 7.2, p.z);
			const vis = !pr.behind && p.state !== 'Expulsado' || (p.state === 'Expulsado' && !pr.behind);
			d.style.display = vis ? '' : 'none';
			if (!vis) continue;
			d.style.transform = `translate(${pr.x.toFixed(0)}px,${pr.y.toFixed(0)}px) translate(-50%,-100%)`;
			const T_ = C.Teams[p.team];
			let bub = '';
			if (p._bubble && p._bubble.until > now) bub = `<em>${p._bubble.text}</em>`;
			d.innerHTML = `${bub}<span style="background:${T_.dark}">${POS_ICON[p.role]} ${p.human ? '★ ' : ''}${p.name}${p.isBot ? ' 🔘' : ''}</span>`;
			d.classList.toggle('me', p.human);
			d.style.opacity = p.human ? 1 : 0.9;
		}
		void sim;
	},
	updateArrow() {
		const v = this.view, b = this.sim.ball, a = $('#arrow');
		const pr = v.project(b.x, b.y, b.z);
		const m = 44;
		const on = !pr.behind && pr.x > m && pr.x < v.w - m && pr.y > m + 40 && pr.y < v.h - m;
		if (on) { a.hidden = true; return; }
		a.hidden = false;
		const cx = v.w / 2, cy = v.h / 2;
		let dx = pr.x - cx, dy = pr.y - cy;
		if (pr.behind) { dx = -dx; dy = -dy; }
		const l = hyp(dx, dy) || 1; dx /= l; dy /= l;
		const rad = Math.min(v.w, v.h) * 0.42;
		const px = clamp(cx + dx * rad * 1.5, m, v.w - m), py = clamp(cy + dy * rad, m + 40, v.h - m - 60);
		a.style.transform = `translate(${px}px,${py}px) translate(-50%,-50%)`;
		a.firstChild.style.transform = `rotate(${Math.atan2(dy, dx)}rad)`;
		const ref = this.sim.human || { x: 0, z: 0 };
		a.lastChild.textContent = '⚽ ' + Math.round(hyp(b.x - ref.x, b.z - ref.z) * C.Units.CentimetersPerStud / 100) + ' m' + (b.y > 12 ? ' ↑' : '');
	},
	updateScoreboard() {
		const sb = $('#scoreboard');
		if (!this.showBoard) { sb.hidden = true; return; }
		sb.hidden = false;
		const col = (team) => `<div><h4 style="background:${C.Teams[team].dark}">${C.Teams[team].name} ${C.Teams[team].pattern === 'Rayas' ? '≡' : '⦁⦁'}</h4>${this.sim.players.filter((p) => p.team === team).map((p) => `<p class="${p.human ? 'me' : ''}">${POS_ICON[p.role]} ${p.name}${p.isBot ? ' 🔘' : ''}${p.state === 'Expulsado' ? ' ✖' : ''}<small> ⚽${p.stats.goals} 💥${p.stats.tackles} 🚀${p.stats.catapults}</small></p>`).join('')}</div>`;
		sb.innerHTML = `<h3>${T('marcador')}</h3><div class="two">${col('A')}${col('B')}</div>`;
	},
};

