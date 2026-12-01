// ═══════════════════════════════════════════════════════════════════════════
// Pantallas [U-08 → U-12]: desde U-12 con la piel «Los del Estante» (juguetes de tela en una estantería: lona, fieltro,
// costuras de hilo ocre, botones forrados y madera; el aspecto vive en el CSS de template.html). Inicio con escaparate 3D, preparar partida,
// inventario con miniaturas 3D, tienda de Retales y gemas, cofres, misiones, perfil con copas, ranking, club,
// códigos, Copa Trapo, ajustes y resultados con progresión. Móvil primero: JUGAR siempre queda a la vista.
// ═══════════════════════════════════════════════════════════════════════════
const STADIUM_ICON = { Playa: '🏖️', Nieve: '❄️', Tejado: '🌃', Luna: '🌙', Volcan: '🌋', Disco: '🪩', Marino: '🌊', Selva: '🌴' };
const fmtN = (n) => Math.round(n).toLocaleString('es-ES');
const LEVEL_HINT = { Pelusa: 'Rivales despistados', Boton: 'Rivales normales', Hilo: 'Rivales listos', Aguja: 'Rivales expertos' };
const DIV_SHIELD = { Algodon: { shield: 'estrella', c1: '#d8dde8', c2: '#6a7490' }, Lana: { shield: 'estrella', c1: '#59a8ff', c2: '#1c4aa8' }, Pana: { shield: 'balon', c1: '#9ae0a0', c2: '#2a8a4a' }, Terciopelo: { shield: 'corona', c1: '#b07cff', c2: '#5a2ab0' }, Seda: { shield: 'corona', c1: '#ffd36a', c2: '#b87a10' } };
const img = (src, cls, alt) => `<img class="${cls || 'ic'}" src="${src}" alt="${alt || ''}">`;
const coinIco = () => img(URL_COIN(48), 'ic');
const gemIco = () => img(URL_GEM(48), 'ic');
const tierColor = (t) => CHEST_ICON[t];

// ── [U-11] Vestidor de personajes (prompt 24 §6.10 · US-63, US-64, US-66): textos de la ficha en palabras de niño ──
// Los datos salen de Config.Molds (moldSpec); aquí solo se ponen las tildes que la Config guarda sin ellas y se explican
// las reglas. Sin precios ni rarezas: la economía de los moldes se decide al final del prompt 24.
const MOLD_TILDE = { 'Clasica de Liga': 'Clásica de Liga', 'Baul de Disfraces': 'Baúl de Disfraces', Brujula: 'Brújula', Pompon: 'Pompón', Orbita: 'Órbita', Hilvan: 'Hilván', 'Capitan Boton': 'Capitán Botón', Pinguino: 'Pingüino', Dragon: 'Dragón' };
const tilde = (s) => MOLD_TILDE[s] || s;
const MOLD_COLL = {
	'Clasica de Liga': { icon: '⚽', desc: 'El Blandito de toda la vida, el de la liga.' },
	'Los del Estante': { icon: '🧸', desc: 'Peluches que bajaron de la estantería para jugar.' },
	'Invierno de Lana': { icon: '❄️', desc: 'De temporada (invierno): abrigados con lana para el frío.' },
	'Retales del Espacio': { icon: '🚀', desc: 'Llegaron de otro planeta, cosidos con retales.' },
	'Monstruos de Tela': { icon: '🐉', desc: 'Monstruos que dan más risa que miedo.' },
	'Baul de Disfraces': { icon: '🎭', desc: 'Lo que los Blanditos encontraron en el baúl del trastero.' },
};
// Apéndice mayor: [cómo se nombra, cómo va en el partido, cómo se abre].
const MOLD_APPX = { caparazon: ['un caparazón'], alas: ['unas alas', 'van plegadas', 'se abren'], capa: ['una capa', 'va recogida', 'se despliega'] };
const MOLD_EARS = { largas: 'Las orejas', redondas: 'Las orejas', redondas_oscuras: 'Las orejas', puntiagudas: 'Las orejas', cuernos: 'Los cuernos', astas: 'Las astas', antenas: 'Las antenas', branquias: 'Las branquias', auriculares: 'Los cascos' };
function moldClassInfo(S) {
	if (S.class === 'Completo') return { icon: '🐧', label: 'Cuerpo completo', kid: 'Todo el cuerpo es distinto (aletas en lugar de manos), pero ocupa el mismo sitio que un Blandito.' };
	if (S.class === 'Apendice') {
		const A = MOLD_APPX[S.appendix] || ['algo grande', 'va plegado', 'se abre'];
		return { icon: '🎒', label: 'Apéndice mayor', kid: S.appendix === 'caparazon' ? `Lleva ${A[0]} en la espalda, pegado como una mochila. Es igual aquí y en el partido, y tu número va cosido en un parche.` : `Lleva ${A[0]} en la espalda. En el partido ${A[1]} para no tapar a nadie y ${A[2]} al marcar y al celebrar.` };
	}
	if (!S.species) return { icon: '🙂', label: 'Cabeza', kid: 'La cabeza redonda del Blandito; todo lo demás es ropa y accesorios.' };
	return { icon: '🙂', label: 'Cabeza', kid: 'Solo cambia la cabeza: orejas, cara y hocico. Del cuello para abajo es como un Blandito.' };
}
function moldHatInfo(S) {
	const ears = MOLD_EARS[S.ears] || 'Lo que lleva en la cabeza', rule = S.hats || 'Encima';
	if (rule === 'Aplasta') return { icon: '🎩', label: ears === 'Los cuernos' ? 'Aplasta los cuernos' : 'Aplasta las orejas', kid: `${ears} se doblan debajo del sombrero para que quepa, y vuelven a su sitio al quitártelo.` };
	if (rule === 'Incompatible') return { icon: '🚫', label: 'No se puede', kid: `${ears} ocupan todo el sitio de arriba: el sombrero no cabría o las taparía. Si llevas uno, se guarda solo mientras juegues con este personaje.`, blocked: true };
	return { icon: '🎩', label: 'Encima', kid: S.ears && S.ears !== 'ninguna' ? `El sombrero se pone encima de la cabeza y ${ears.toLowerCase()} quedan por fuera.` : 'El sombrero se pone encima de la cabeza sin aplastar nada.' };
}
// Tipo de pieza: molde (M-xx), variante (VR-xx, mismo esqueleto) o conjunto de disfraz (CJ-xx, el M-00 disfrazado).
function moldKind(id, S) {
	const code = id.replace(/^([A-Z]+)(\d+)$/, '$1-$2');
	if (id.startsWith('VR')) return { code, label: 'Variante de ' + tilde(moldSpec(S.baseId).name), kid: 'El mismo personaje con otro traje: mismo cuerpo y mismo tamaño.' };
	if (id.startsWith('CJ')) return { code, label: 'Disfraz del Blandito', kid: 'Es el Blandito disfrazado: cada pieza del disfraz se podrá poner suelta en otros personajes.' };
	return { code, label: 'Molde', kid: '' };
}
const moldAccCount = (S) => (Array.isArray(S.acc) ? S.acc.length : 0);
const PLAYER_ACC_SLOTS = ['cabeza', 'gafas', 'cuello', 'munecas', 'espalda', 'cintura'];

// [U-12] Título «TRAPOBALL» con letras de fieltro cosidas sobre un fondo de fieltro crema; la «O» es un botón de costura.
// SVG en línea (sin imágenes externas): textLength fija el ancho aunque la fuente no cargue.
const FELT_LOGO = () => {
	const word = (t, x, y, len, fill, edge) => `<g font-size="50" text-anchor="start">
		<text x="${x}" y="${y + 3}" textLength="${len}" lengthAdjust="spacingAndGlyphs" fill="#4e2e16" stroke="#4e2e16" stroke-width="13" opacity=".45">${t}</text>
		<text x="${x}" y="${y}" textLength="${len}" lengthAdjust="spacingAndGlyphs" fill="#fff3dc" stroke="#fff3dc" stroke-width="11">${t}</text>
		<text x="${x}" y="${y}" textLength="${len}" lengthAdjust="spacingAndGlyphs" fill="${fill}" stroke="${edge}" stroke-width="2" filter="url(#tbFelt)">${t}</text>
		<text x="${x}" y="${y}" textLength="${len}" lengthAdjust="spacingAndGlyphs" fill="none" stroke="#fff3dc" stroke-width="1.3" stroke-dasharray="3 2.4" opacity=".9">${t}</text></g>`;
	return `<svg class="feltlogo" viewBox="-6 -4 196 112" role="img" aria-label="TRAPOBALL"><defs><filter id="tbFelt" x="-4%" y="-4%" width="108%" height="108%"><feTurbulence type="fractalNoise" baseFrequency=".95" numOctaves="2" seed="4" result="n"/><feColorMatrix in="n" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 .45 0" result="a"/><feComposite in="a" in2="SourceGraphic" operator="in" result="g"/><feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="g"/></feMerge></filter></defs>
		<g font-family="Fredoka, 'Trebuchet MS', 'Arial Rounded MT Bold', sans-serif" font-weight="700" stroke-linejoin="round" paint-order="stroke">
		${word('TRAP', 2, 46, 120, '#c8323a', '#8e2128')}
		<g transform="translate(150 30)"><circle r="25" fill="#4e2e16" opacity=".45" cy="3"/><circle r="24" fill="#fff3dc"/><circle r="19" fill="#ffc23c" stroke="#a86210" stroke-width="2" filter="url(#tbFelt)"/><circle r="14" fill="none" stroke="#a86210" stroke-width="1.6" stroke-dasharray="2.6 2"/>
			<g fill="#7a4508"><circle cx="-5" cy="-5" r="2.6"/><circle cx="5" cy="-5" r="2.6"/><circle cx="-5" cy="5" r="2.6"/><circle cx="5" cy="5" r="2.6"/></g><path d="M-5 -5L5 5M5 -5L-5 5" stroke="#c8323a" stroke-width="2.2" stroke-linecap="round"/></g>
		${word('BALL', 26, 98, 132, '#ffc23c', '#a86210')}</g></svg>`;
};
Object.assign(Game, {
	// ── Piezas comunes ──────────────────────────────────────────────────
	xpNeed() { return Profile.xpForLevel(Profile.data.level); },
	toast(text) { let t = $('#toast'); if (!t) { t = el('div'); t.id = 'toast'; $('#app').appendChild(t); } t.textContent = text; t.classList.remove('show'); void t.offsetWidth; t.classList.add('show'); clearTimeout(this.toastT); this.toastT = setTimeout(() => t.classList.remove('show'), 2800); },
	currencyChips() {
		const D = Profile.data;
		return `<span class="curs"><button class="cur" data-plus="1" title="Cómo conseguir Retales">${coinIco()}<b id="curCoins">${fmtN(D.retales)}</b><i>+</i></button><button class="cur gem" data-plus="1" title="Cómo conseguir gemas">${gemIco()}<b id="curGems">${fmtN(D.gems)}</b><i>+</i></button></span>`;
	},
	bindCurrency(root) { root.querySelectorAll('[data-plus]').forEach((b) => b.addEventListener('click', () => { Sound.init(); Sound.click(); this.showEarnInfo(); })); },
	refreshCurrency() { const a = $('#curCoins'), b = $('#curGems'); if (a) a.textContent = fmtN(Profile.data.retales); if (b) b.textContent = fmtN(Profile.data.gems); },
	modal(html, cls) {
		let m = $('#modal'); if (m) m.remove();
		m = el('div', 'modal'); m.id = 'modal';
		m.innerHTML = `<div class="mbox ${cls || ''}"><button class="mclose" aria-label="Cerrar">✕</button>${html}</div>`;
		$('#app').appendChild(m);
		const close = () => { m.remove(); if (this.onModalClose) { const f = this.onModalClose; this.onModalClose = null; f(); } };
		m.querySelector('.mclose').addEventListener('click', () => { Sound.click(); close(); });
		m.addEventListener('click', (e) => { if (e.target === m) close(); });
		return { m, close };
	},
	showEarnInfo() {
		this.modal(`<h2>¿Cómo se consigue?</h2><div class="earn2">
			<section><h3>${coinIco()} Retales</h3><ul><li>Cada partido: ${C.Retales.PerMatch} (+${C.Retales.WinBonus} si ganas)</li><li>Cada reto diario: ${C.Challenges.Retales}</li><li>Medallas: ${C.Retales.Technique.Bronce}–${C.Retales.Technique.Oro}</li><li>Copa Trapo y cofres</li><li>Códigos</li></ul></section>
			<section><h3>${gemIco()} Gemas</h3><ul><li>Medallas: ${C.Gems.PerMedal.Bronce}–${C.Gems.PerMedal.Oro}</li><li>Subir de nivel: ${C.Gems.PerLevel}</li><li>Cofres y Copa Trapo</li><li>Códigos</li></ul></section>
			<section><h3>${img(URL_CHEST('Oro', 64), 'ic')} Cofres</h3><ul><li>Cada nivel (mejores en el 5, 10 y 25)</li><li>Cada medalla</li><li>Copa Trapo y ascensos de Ranked</li></ul></section></div>
			<p class="muted">Todo se gana jugando. <b>Nada se compra con dinero</b> y todo es estético: no da ventaja en el campo.</p>`);
	},
	stopShow() { if (this.sc) { this.sc.vGone = true; this.sc.dispose(); this.sc = null; } if (this.vRO) { this.vRO.disconnect(); this.vRO = null; } },

	// ── Inicio ──────────────────────────────────────────────────────────
	showMenu() {
		this.bg = true; this.screen = 'home';
		this.stopShow();
		this.hud.hidden = true; this.overlay.hidden = true; this.touchUI.hidden = true;
		this.menu.hidden = false;
		Music.play('menu');
		const D = Profile.data, P = this.prefs;
		const need = this.xpNeed(), pct = Math.min(100, (D.xp / need) * 100);
		const title = CATALOG_BY[D.equip.titulo] ? CATALOG_BY[D.equip.titulo].name : '';
		const rk = Profile.rankedUnlocked();
		const chal = D.challenges.reserve, chests = Profile.chestCount();
		const newCount = Object.keys(D.newItems).length;
		const fig = figOf(D.equip.personaje);
		this.menu.innerHTML = `
		<div class="home">
			<header class="topbar">
				<h1 class="brand">${FELT_LOGO()}</h1>
				<button class="pchip" id="pcard" aria-label="Ver tu perfil"><span class="av"><img id="avImg" alt=""></span>
					<span class="pinf"><b>${D.club.name}${title ? ` · <em>${title}</em>` : ''}</b><span class="xpbar"><i style="width:${pct}%"></i></span><small>Nivel ${D.level} · ${fmtN(D.xp)}/${fmtN(need)} XP</small></span></button>
				${this.currencyChips()}
			</header>
			<div class="hero" id="hero"><div class="heroTag">${fig.name}</div></div>
			<div class="playbox">
				<button id="play" class="goldbtn">▶ JUGAR</button>
				<div class="setup" id="setup"><span>${STADIUM_ICON[P.stadium] || ''} ${STADIUM_LABEL[P.stadium] || P.stadium}</span><span>${POS_ICON[P.role]} ${posLabel(P.role)}</span><span>🤖 ${C.Bots.LevelLabels[P.level]}</span><span>${P.length === 'Corta' ? '⏱ 2×1:00' : '⏱ 2×2:30'}</span><b>Cambiar ✎</b></div>
			</div>
			<div class="modes">
				<button class="mode on" id="mQuick"><b>⚡ Partida rápida</b><small>Elige estadio y posición</small></button>
				<button class="mode${rk ? '' : ' lock'}" id="ranked"><b>${rk ? '🏅' : '🔒'} Ranked</b><small>${rk ? rankLabel(D.ranked.points) + ' · ' + rankOf(D.ranked.points).pl + ' PL' : 'Nivel ' + Math.min(D.level, LG.RankedMinLevel) + '/' + LG.RankedMinLevel + ' · ' + Math.min(D.matches, LG.RankedMinMatches) + '/' + LG.RankedMinMatches + ' partidos'}</small></button>
				<button class="mode" id="mCup"><b>🏆 Copa Trapo</b><small>${D.cup.active ? 'Ronda ' + (D.cup.round + 1) + ' de ' + C.Cup.Rounds.length : '3 rondas · gana trofeos'}</small></button>
				<button class="mode" id="mWatch"><b>👁 Mirar partido</b><small>Bots contra bots</small></button>
			</div>
			<nav class="tiles">
				<button class="tile" data-go="vestidor"><img src="${URL_CROWN(72)}" alt=""><span>Inventario</span>${newCount ? `<i class="badge">${newCount}</i>` : ''}</button>
				<button class="tile" data-go="tienda"><img src="${URL_COIN(64)}" alt=""><span>Tienda</span></button>
				<button class="tile" data-go="retos"><b>🎯</b><span>Misiones</span>${chal.length ? `<i class="badge">${chal.length}</i>` : ''}</button>
				<button class="tile" data-go="cofres"><img src="${URL_CHEST('Oro', 72)}" alt=""><span>Cofres</span>${chests ? `<i class="badge">${chests}</i>` : ''}</button>
				<button class="tile" data-go="ranking"><img src="${URL_SHIELD('emb_estrella_oro', 52)}" alt=""><span>Ranking</span></button>
				<button class="tile" data-go="club"><b>🛡️</b><span>Club</span></button>
				<button class="tile" data-go="perfil"><img src="${URL_CUP('oro', 68)}" alt=""><span>Trofeos</span></button>
				<button class="tile" data-go="ajustes"><b>⚙️</b><span>Ajustes</span></button>
				<button class="tile" data-go="codigo"><b>🎁</b><span>Código</span></button>
			</nav>
			<section class="daily"><h3>Misiones guardadas <small>(${chal.length}/${CH.ReserveMax} · no caducan)</small></h3>
				${chal.length ? chal.slice(0, 2).map((r) => this.challengeRow(r)).join('') : '<p class="muted">Mañana llega una misión nueva. Mientras, ¡a por medallas!</p>'}
				<p class="muted">🏅 ${Object.keys(D.ach).length}/${ACHIEVEMENTS.length} medallas · ${ROSTER.filter((f) => Profile.owns('fig_' + f[0])).length}/${ROSTER.length} personajes</p></section>
			<footer class="foot"><p><b>PC:</b> WASD mover · Shift sprint · <b>Espacio</b> disparar (mantén = más fuerte) · <b>E</b> pasar / ¡Pásamela! · <b>F</b> placaje · <b>Q</b> habilidad · <b>R</b> aventar · <b>V</b> saltar · <b>T</b> emote · H ayuda.</p>
			<p class="note">Vista previa con los valores de Config v${C.VERSION} del juego de Roblox. Tu progreso se guarda en este navegador. Todo lo que se desbloquea es estético: nada da ventaja en el campo.</p></footer>
		</div>`;
		this.bindCurrency(this.menu);
		// Escaparate: tu personaje en el centro y otros a los lados (cambian cada día).
		const sc = this.sc = new Showcase({ cam: 'lineup', spin: false });
		$('#hero').insertBefore(sc.canvas, $('#hero').firstChild);
		sc.setLooks(this.heroLooks(window.innerWidth >= 1000 ? 5 : window.innerWidth >= 600 ? 3 : 1)); sc.resize(); sc.start();
		$('#hero').addEventListener('click', () => { Sound.init(); sc.celebrate(); Sound.goal(); });
		const av = $('#avImg'); av.src = Snap.avatar(humanLook()) || '';
		const go = (fn) => () => { Sound.init(); Sound.click(); fn(); };
		$('#play').addEventListener('click', go(() => this.play(false)));
		$('#mQuick').addEventListener('click', go(() => this.play(false)));
		$('#ranked').addEventListener('click', go(() => { if (rk) this.play(true); else this.toast('Ranked se abre en el nivel ' + LG.RankedMinLevel + ' con ' + LG.RankedMinMatches + ' partidos jugados.'); }));
		$('#mCup').addEventListener('click', go(() => this.showScreen('copa')));
		$('#mWatch').addEventListener('click', go(() => { this.prefs.watch = true; this.startSim(Object.assign({}, this.prefs, { watch: true }), false); $('#gl').focus(); }));
		$('#setup').addEventListener('click', go(() => this.showScreen('partida')));
		$('#pcard').addEventListener('click', go(() => this.showScreen('perfil')));
		this.menu.querySelectorAll('.tile').forEach((b) => b.addEventListener('click', go(() => this.showScreen(b.dataset.go))));
	},
	heroLooks(n) {
		const D = Profile.data, r = lcg(dayIndex() * 977 + 5), used = new Set([figOf(D.equip.personaje).id]);
		const heads = ['acc_corona_azul', 'acc_corona_rosa', 'acc_auriculares_azules', 'acc_halo', 'acc_auriculares_blancos', 'acc_corona_negra', 'acc_gorra_roja'], wings = ['acc_alas_blancas', 'acc_alas_azules', 'acc_alas_moradas', 'acc_alas_rojas'];
		const auras = ['aura_aro_azul', 'aura_aro_rosa', 'aura_orbe_morado', 'aura_cristales', 'aura_orbe_dorado'], pick = (a) => a[Math.floor(r() * a.length)];
		const side = (i) => {
			const pool = ROSTER.map((f) => f[0]).filter((id) => !used.has(id)), id = pool[Math.floor(r() * pool.length)];
			used.add(id);
			const look = botLook({ id: i + 40, team: 'B', role: 'Corredor' }, new Set(), null, 'B');
			look.fig = FIGS[id]; look.equip.personaje = 'fig_' + id; look.equip.cabeza = null; look.equip.espalda = null; look.equip.aura = null; look.equip.gafas = null; void heads, wings, auras, pick; // [U-12] en la estantería, cada personaje con su look de serie (las láminas), sin los adornos de U-08 look.number = [7, 9, 11, 8][i % 4]; look.club = 'TRAPO';
			return { look, team: i % 2 ? 'A' : 'B' };
		};
		const items = []; let k = 0;
		for (let i = 0; i < n; i++) items.push(i === (n - 1) / 2 ? { look: humanLook(), team: 'A', glow: '#ffc23c' } : side(k++));
		return items;
	},
	challengeRow(r) {
		const def = CH_BY[r.id]; if (!def) return '';
		return `<div class="crow"><span>${def.text}</span><span class="cbar"><i style="width:${(r.progress / def.goal) * 100}%"></i></span><small>${r.progress}/${def.goal} · +${CH.XP} XP · ${coinIco()}${CH.Retales}</small></div>`;
	},
	play(ranked) {
		this.prefs.watch = false; this.savePrefs();
		const o = Object.assign({}, this.prefs, { watch: false, ranked: !!ranked, cup: false });
		if (ranked) o.level = rankedRivalLevel(Profile.data.ranked.points);
		this.startSim(o, false);
		$('#gl').focus();
	},
	playCup() {
		const R = Profile.cupRound();
		this.prefs.watch = false;
		this.startSim(Object.assign({}, this.prefs, { watch: false, ranked: false, cup: true, level: R.level, length: C.Cup.Length }), false);
		$('#gl').focus();
	},

	// ── Pantallas secundarias ───────────────────────────────────────────
	showScreen(name) {
		if (name === 'codigo') { this.showCode(); return; }
		this.screen = name;
		this.stopShow();
		const titles = { partida: 'Preparar partida', vestidor: 'Inventario', tienda: 'Tienda', cofres: 'Cofres', retos: 'Misiones y medallas', perfil: 'Tu perfil y trofeos', ranking: 'Ranking', club: 'Tu club', ajustes: 'Ajustes', copa: 'Copa Trapo' };
		this.menu.innerHTML = `<div class="screen s-${name}"><header class="bar"><button class="back" id="back">⟵ Volver</button><h2>${titles[name]}</h2>${this.currencyChips()}</header><div class="body" id="sbody"></div></div>`;
		this.bindCurrency(this.menu);
		$('#back').addEventListener('click', () => { Sound.click(); this.stopShow(); this.showMenu(); });
		this['scr_' + name]($('#sbody'));
	},
	scr_partida(root) {
		const P = this.prefs;
		// [U-12] Cancha y balón (por defecto, la cancha del Config y el balón de tela BL-01).
		const PS = F.PlaySizes;
		if (!P.fieldSize || !PS[P.fieldSize]) P.fieldSize = PS.Default;
		if (!P.ballDesign && typeof BALL_DESIGNS !== 'undefined') P.ballDesign = 'BL01';
		const chip = (grp, val, label, sub, extra) => `<button class="chip${P[grp] === val ? ' on' : ''}" data-grp="${grp}" data-val="${val}"><b>${label}</b>${sub ? `<small>${sub}</small>` : ''}${extra || ''}</button>`;
		root.innerHTML = `
			<section><h3>Estadio</h3><div class="chips">${C.Stadiums.Order.map((s) => chip('stadium', s, (STADIUM_ICON[s] || '') + ' ' + (STADIUM_LABEL[s] || s), C.Stadiums[s].concept)).join('')}</div></section>
			<section><h3>Cancha</h3><div class="chips">${PS.Order.map((z) => chip('fieldSize', z, (z === 'Gigante' ? '🏟️ ' : '⚽ ') + PS[z].label, `${F.Length * PS[z].scale} × ${F.Width * PS[z].scale} studs${z === 'Gigante' ? ' · el doble' : ' · ×1,5'}`)).join('')}</div>
				<p class="muted">Porterías de ${F.GoalWidth} × ${F.GoalHeight} en las dos. Las setas y las placas se mueven, desaparecen y reaparecen en otro sitio; los carretes de hilo ruedan de banda a banda.</p></section>
			${typeof BALL_DESIGNS !== 'undefined' ? `<section><h3>Balón</h3><div class="chips">${Object.keys(BALL_DESIGNS).map((id) => chip('ballDesign', id, '⚽ ' + BALL_DESIGNS[id].nombre, BALL_DESIGNS[id].coleccion || '')).join('')}</div></section>` : ''}
			<section><h3>Tu posición</h3><div class="chips">${ARC.Positions.Order.map((r) => chip('role', r, POS_ICON[r] + ' ' + posLabel(r), ARC.Positions[r].desc, (Profile.data.positions[r] ? '' : '<i class="newtag">sin estrenar</i>') + this.abilityStrip(r))).join('')}</div>
				<p class="muted">Cada posición tiene 4 habilidades: la primera desde el principio y las otras 3 se desbloquean jugando partidos en esa posición (${ARC.AbilityUnlock.slice(1).join(', ')} partidos).</p></section>
			<section><h3>Rivales</h3><div class="chips">${C.Bots.LevelOrder.map((l) => chip('level', l, C.Bots.LevelLabels[l], LEVEL_HINT[l])).join('')}</div><p class="muted">Tus compañeros bots juegan siempre a nivel Botón: el nivel elegido cambia de verdad la dificultad.</p></section>
			<section><h3>Duración</h3><div class="chips">
				${chip('length', 'Completa', 'Completa', '2 × 2:30 (reglas reales)')}
				${chip('length', 'Corta', 'Corta', '2 × 1:00')}
			</div></section>
			<div class="cta"><button id="go" class="goldbtn sm">▶ JUGAR</button></div>`;
		root.querySelectorAll('.chip').forEach((b) => b.addEventListener('click', () => {
			Sound.init(); Sound.click();
			this.prefs[b.dataset.grp] = b.dataset.val; this.savePrefs();
			if (b.dataset.grp === 'stadium' || b.dataset.grp === 'fieldSize' || b.dataset.grp === 'ballDesign') this.startSim(Object.assign({}, this.prefs, { watch: true }), true);
			const y = root.scrollTop; this.scr_partida(root); root.scrollTop = y;
		}));
		$('#go').addEventListener('click', () => { Sound.click(); this.play(false); });
	},

	// ── Inventario: personajes, equipación, accesorios, auras, jugadas e identidad ─────────────────
	thumb(x) {
		const l = LOOK[x.id] || {};
		switch (x.slot) {
			case 'balon': return img(this.ballIcon(l.ball), 'th ball');
			case 'rastro': return `<span class="th emo">${{ humo: '💨', fuego: '🔥', cometa: '☄️', anillos: '🌀', estrellas: '✨' }[l.rastro] || '☄️'}</span>`;
			case 'gol': return `<span class="th emo">${{ confeti: '🎊', fuegos: '🎆', rayos: '⚡', corona: '👑' }[l.gol] || '🎊'}</span>`;
			case 'emote': return img(URL_EMOTE(l.emote, 96), 'th emote');
			case 'emblema': return img(URL_SHIELD(x.id, 96), 'th shield');
			case 'titulo': return '<span class="th emo">🏷️</span>';
			default: return `<img class="th snap" data-snap="${x.slot}|${x.id}" alt="">`;
		}
	},
	ballIcon(kind) {
		return iconURL('ball' + kind, 96, 96, (g, w) => {
			const tex = ballSkin(kind).image; g.save(); g.beginPath(); g.arc(w / 2, w / 2, w * 0.46, 0, TWO_PI); g.clip(); g.drawImage(tex, -w * 0.35, 0, w * 2.1, w); const sh = g.createRadialGradient(w * 0.38, w * 0.34, w * 0.05, w / 2, w / 2, w * 0.5); sh.addColorStop(0, 'rgba(255,255,255,.55)'); sh.addColorStop(0.5, 'rgba(255,255,255,0)'); sh.addColorStop(1, 'rgba(0,0,30,.5)'); g.fillStyle = sh; g.fillRect(0, 0, w, w); g.restore(); g.strokeStyle = 'rgba(20,10,40,.9)'; g.lineWidth = 3; g.beginPath(); g.arc(w / 2, w / 2, w * 0.46, 0, TWO_PI); g.stroke();
		});
	},
	itemCard(x, mode) {
		const D = Profile.data, own = Profile.owns(x.id), eq = D.equip[x.slot] === x.id, R = RARITY[x.rarity], rp = retalesPrice(x), gp = gemPrice(x);
		let foot = '';
		if (mode === 'shop') foot = own ? '<span class="owned">✔ Tuyo</span>' : rp !== null ? `<button class="buy" data-buy="${x.id}" ${D.retales < rp ? 'disabled' : ''}>${coinIco()} ${fmtN(rp)}</button>` : gp !== null ? `<button class="buy gem" data-buy="${x.id}" ${D.gems < gp ? 'disabled' : ''}>${gemIco()} ${fmtN(gp)}</button>` : `<small>${acqText(x)}</small>`;
		else foot = own ? (eq ? '<span class="owned">✔ Puesto</span>' : '<span class="tap">Tocar para ponértelo</span>') : `<small class="lk">🔒 ${acqText(x)}</small>`;
		return `<div class="item${own ? '' : ' locked'}${eq ? ' eq' : ''}" role="button" tabindex="0" data-id="${x.id}" style="--rc:${R.color}">${D.newItems[x.id] ? '<i class="newtag">nuevo</i>' : ''}${this.thumb(x)}<b>${x.name}</b><em>${R.label}</em>${foot}</div>`;
	},
	scr_vestidor(root) {
		const tab = LOCKER_TABS.find((t) => t.id === this.lockerTab) || LOCKER_TABS[0], D = Profile.data;
		if (tab.id === 'personajes') { this.scr_personajes(root, tab); return; } // [U-11] selector de moldes (§6.10)
		const owned = ROSTER.filter((f) => Profile.owns('fig_' + f[0])).length;
		root.innerHTML = `<div class="locker"><div class="lstage"><div class="stage" id="stage"></div>
			<div class="stageBar"><button class="mini" id="cel">🎉 Celebración</button><span class="dorsal"><button class="mini" id="dm">−</button><b id="dn">${D.dorsal}</b><button class="mini" id="dp">+</button><small>dorsal</small></span></div>
			<p class="figName"><b>${figOf(D.equip.personaje).name}</b> · ${figOf(D.equip.personaje).design}</p></div>
			<div class="side">${this.lockerTabs(tab)}
			<div class="sections" id="secs">${tab.slots.map((s) => { const sl = SLOTS.find((q) => q.id === s), list = CATALOG.filter((x) => x.slot === s); const n = list.filter((x) => Profile.owns(x.id)).length; return `<h4>${sl.icon} ${sl.label} <small>${n}/${list.length}${s === 'personaje' ? ' · ' + owned + ' de ' + ROSTER.length : ''}${sl.req ? '' : ' · opcional'}</small></h4><div class="items">${list.map((x) => this.itemCard(x, 'locker')).join('')}</div>`; }).join('')}</div>
			<p class="muted">Todo es estético: ningún artículo cambia tu velocidad, tu tamaño de choque ni tu fuerza. Los colores del equipo (camiseta, manoplas y aro) siempre se ven.</p></div></div>`;
		const sc = this.sc = new Showcase({ cam: 'single', spin: true });
		$('#stage').appendChild(sc.canvas); sc.setLooks([{ look: humanLook(), team: 'A', glow: '#ffc23c' }]); sc.resize(); sc.start();
		this.currentLook = () => humanLook();
		Snap.attach(root, figOf(D.equip.personaje));
		$('#cel').addEventListener('click', () => { Sound.goal(); sc.celebrate(0); });
		const dors = (d) => { Profile.setDorsal(D.dorsal + d); $('#dn').textContent = D.dorsal; sc.items[0] && dressFigura(sc.items[0].m, humanLook()); };
		$('#dm').addEventListener('click', () => { Sound.click(); dors(-1); }); $('#dp').addEventListener('click', () => { Sound.click(); dors(1); });
		root.querySelectorAll('.tabb').forEach((b) => b.addEventListener('click', () => { Sound.click(); this.lockerTab = b.dataset.t; this.stopShow(); this.scr_vestidor(root); }));
		root.querySelectorAll('.item').forEach((b) => b.addEventListener('click', () => {
			const x = CATALOG_BY[b.dataset.id];
			if (!Profile.owns(x.id)) { Sound.tick(); this.toast('🔒 ' + acqText(x)); return; }
			const cur = D.equip[x.slot];
			Profile.equip(x.slot, cur === x.id && !isReq(x.slot) ? null : x.id);
			Sound.unlock();
			if (sc.items[0]) { dressFigura(sc.items[0].m, humanLook()); if (x.slot === 'celebracion') sc.celebrate(0); else if (x.slot === 'gol' || x.slot === 'emote') sc.celebrate(0); }
			const y = $('#sbody').scrollTop; const ly = root.querySelector('.side').scrollTop;
			this.refreshLockerCards(root); root.querySelector('.figName').innerHTML = `<b>${figOf(D.equip.personaje).name}</b> · ${figOf(D.equip.personaje).design}`; void y; void ly;
		}));
	},
	// Pestañas del inventario (lista de pestañas accesible).
	lockerTabs(tab) {
		return `<div class="tabs" role="tablist" aria-label="Partes del inventario">${LOCKER_TABS.map((t) => `<button class="tabb${t.id === tab.id ? ' on' : ''}" role="tab" aria-selected="${t.id === tab.id}" data-t="${t.id}"><span aria-hidden="true">${t.icon}</span>${t.label}</button>`).join('')}</div>`;
	},

	// ── [U-11] Personajes (§6.10 · US-63, US-64, US-66): selector de moldes por colección, giro de 360°, interruptor
	// «Así te verán en el partido» y ficha. Tocar una tarjeta solo enseña el personaje; «Elegir» lo equipa.
	// Estados: cargando (escaparate y miniaturas), vacío (colección sin personajes) y error (sin WebGL o contexto perdido).
	// Para pruebas: __tb.vForce = 'cargando' | 'vacio' | 'error' fuerza cada estado.
	vFigs() { return this.vForce === 'vacio' ? [] : MOLD_FIGS.filter((f) => FIGS[f.id]); },
	vMold(id) { return MOLD_FIGS.find((f) => f.id === id); },
	vLook() {
		const L = humanLook(), f = FIGS[this.vPick] || L.fig;
		L.fig = f; L.equip = Object.assign({}, L.equip, { personaje: 'fig_' + f.id });
		if (this.vMatch) L.match = true;
		return L;
	},
	scr_personajes(root, tab) {
		const D = Profile.data, figs = MOLD_FIGS.filter((f) => FIGS[f.id]);
		this.vRoot = root;
		if (!this.vPick || !this.vMold(this.vPick)) { const cur = figOf(D.equip.personaje); this.vPick = cur.mold ? cur.id : (figs[0] || {}).id; }
		this.vTeam = this.vTeam || 'A'; this.vColl = this.vColl || 'all'; this.vMatch = !!this.vMatch;
		const teamBtn = (k) => { const T = C.Teams[k], pat = String(T.pattern || '').toLowerCase(); return `<button class="vteam" role="radio" aria-checked="${this.vTeam === k}" data-team="${k}" style="--tc:${T.color}"><i class="vpat ${pat}" aria-hidden="true"></i><span class="vtn"><b>${T.name}</b><small>con ${pat}</small></span></button>`; };
		root.innerHTML = `<div class="locker vp">
			<div class="lstage">
				<div class="vstick">
					<div class="stage" id="stage" tabindex="0" role="group" aria-roledescription="escaparate">
						<span class="vph" title="Maqueta provisional (PH): no es el arte final">Maqueta<span class="vlong"> provisional</span></span>
						<span class="vmode" id="vMode"></span>
						<div class="vload" id="vLoad" role="status"><i class="spin" aria-hidden="true"></i><b>Cargando el escaparate…</b></div>
						<p class="vhint" id="vHint" aria-hidden="true">↔ Arrastra para girarlo 360°</p>
						<button class="vrot l" id="vRotL" aria-label="Girar a la izquierda"><span aria-hidden="true">⟲</span></button>
						<button class="vrot r" id="vRotR" aria-label="Girar a la derecha"><span aria-hidden="true">⟳</span></button>
						<button class="vequip" id="vEquip"></button>
					</div>
					<button class="vswitch" id="vMatch" role="switch" aria-checked="${this.vMatch}"><span class="track" aria-hidden="true"><i></i></span><span class="vsl"><b>Así te verán en el partido</b><small id="vMatchSub"></small></span><em id="vMatchState"></em></button>
				</div>
				<div class="vmatch" id="vMatchBox"${this.vMatch ? '' : ' hidden'}>
					<p class="vlbl" id="vTeamLbl">Prueba con cada equipo:</p>
					<div class="vteams" role="radiogroup" aria-labelledby="vTeamLbl">${teamBtn('A')}${teamBtn('B')}</div>
					<ul class="vfacts" id="vFacts"></ul>
				</div>
				<div class="stageBar"><button class="mini" id="cel"><span aria-hidden="true">🎉</span> Celebrar</button><span class="dorsal" role="group" aria-label="Dorsal"><button class="mini" id="dm" aria-label="Bajar el dorsal">−</button><b id="dn" aria-live="polite">${D.dorsal}</b><button class="mini" id="dp" aria-label="Subir el dorsal">+</button><small>dorsal</small></span></div>
				<section class="vficha" id="vFicha" aria-live="polite"></section>
			</div>
			<div class="side">${this.lockerTabs(tab)}
				<p class="vnote"><span aria-hidden="true">🧵</span> Son <b>maquetas provisionales</b> hechas a partir de las láminas: sirven para elegir y probar. El arte final llegará más adelante.</p>
				<div class="vcolls" id="vColls" role="group" aria-label="Colecciones"></div>
				<div id="vList"></div>
				<p class="muted">Todos los personajes miden lo mismo y chocan igual: ninguno corre más, salta más ni chuta más fuerte. El frontal de la camiseta, las manoplas y el brazalete siempre llevan el color de tu equipo.</p>
			</div></div>`;
		// Pestañas, interruptor, equipos, giro, celebración y dorsal.
		root.querySelectorAll('.tabb').forEach((b) => b.addEventListener('click', () => { Sound.click(); this.lockerTab = b.dataset.t; this.stopShow(); this.scr_vestidor(root); }));
		$('#vMatch').addEventListener('click', () => { Sound.click(); this.vMatch = !this.vMatch; $('#vMatchBox').hidden = !this.vMatch; this.vDress(true); this.vRefresh(); });
		root.querySelectorAll('.vteam').forEach((b) => b.addEventListener('click', () => { Sound.click(); this.vTeam = b.dataset.team; root.querySelectorAll('.vteam').forEach((q) => q.setAttribute('aria-checked', String(q === b))); this.vDress(true); this.vRefresh(); }));
		$('#vRotL').addEventListener('click', () => this.vRotate(-1)); $('#vRotR').addEventListener('click', () => this.vRotate(1));
		$('#stage').addEventListener('keydown', (e) => { if (e.target.id !== 'stage') return; if (e.key === 'ArrowLeft') { e.preventDefault(); this.vRotate(-0.5); } else if (e.key === 'ArrowRight') { e.preventDefault(); this.vRotate(0.5); } else if (e.key === 'Home') { e.preventDefault(); this.vRotate(0, true); } });
		$('#vEquip').addEventListener('click', () => this.vEquip());
		$('#cel').addEventListener('click', () => { Sound.goal(); if (this.sc) this.sc.celebrate(0); });
		const dors = (d) => { Profile.setDorsal(D.dorsal + d); $('#dn').textContent = D.dorsal; this.vDress(false); };
		$('#dm').addEventListener('click', () => { Sound.click(); dors(-1); }); $('#dp').addEventListener('click', () => { Sound.click(); dors(1); });
		this.vRenderList();
		this.vStageInit();
		this.vRefresh();
	},
	// Selector: filtro por colección («páginas de colección») y tarjetas agrupadas.
	vRenderList() {
		const root = this.vRoot, figs = this.vFigs(), colls = [];
		for (const f of figs) if (!colls.includes(f.collection)) colls.push(f.collection);
		if (this.vColl !== 'all' && !colls.includes(this.vColl) && figs.length) this.vColl = 'all';
		const chip = (c, label, n) => `<button class="vcol${this.vColl === c ? ' on' : ''}" aria-pressed="${this.vColl === c}" data-c="${c}">${label} <small>${n}</small></button>`;
		$('#vColls').innerHTML = chip('all', 'Todas', figs.length) + colls.map((c) => chip(c, `<span aria-hidden="true">${(MOLD_COLL[c] || {}).icon || '📚'}</span> ${tilde(c)}`, figs.filter((f) => f.collection === c).length)).join('');
		const show = colls.filter((c) => this.vColl === 'all' || c === this.vColl);
		const groups = show.map((c, i) => { const list = figs.filter((f) => f.collection === c), M = MOLD_COLL[c] || {}; return `<section class="vgroup" aria-labelledby="vg${i}"><h4 id="vg${i}"><span aria-hidden="true">${M.icon || '📚'}</span> ${tilde(c)} <small>${list.length} ${list.length === 1 ? 'personaje' : 'personajes'}</small></h4>${M.desc ? `<p class="vgdesc">${M.desc}</p>` : ''}<div class="vgrid">${list.map((f) => this.vCard(f)).join('')}</div></section>`; }).join('');
		$('#vList').innerHTML = groups || `<div class="vempty" role="status"><b><span aria-hidden="true">🧺</span> Aquí no hay personajes todavía</b><p>${figs.length ? 'Esta colección aún está vacía. Prueba con otra o mira todas.' : 'Todavía no hay personajes que enseñar. Vuelve a mirar más tarde.'}</p>${figs.length ? '<button class="mini" data-c="all">Ver todas</button>' : ''}</div>`;
		root.querySelectorAll('.vcol, .vempty [data-c]').forEach((b) => b.addEventListener('click', () => { Sound.click(); this.vColl = b.dataset.c; this.vRenderList(); }));
		root.querySelectorAll('.vcard').forEach((b) => b.addEventListener('click', () => this.vSelect(b.dataset.fig)));
		// Miniaturas: «cargando» hasta que llega la imagen; si no hay WebGL para dibujarlas, «sin imagen».
		root.querySelectorAll('.vcard img[data-snap]').forEach((im) => im.addEventListener('load', () => im.parentElement.classList.remove('loading'), { once: true }));
		if (this.vForce === 'cargando') return;
		Snap.attach($('#vList'), null);
		if (Snap.failed || !Snap.r) root.querySelectorAll('.vcard .thw.loading').forEach((w) => { w.classList.remove('loading'); w.classList.add('err'); });
	},
	vCard(f) {
		const D = Profile.data, own = Profile.owns('fig_' + f.id), eq = figOf(D.equip.personaje).id === f.id, sel = this.vPick === f.id;
		const S = moldSpec(f.mold), K = moldKind(f.mold, S), name = tilde(f.name), sp = tilde(f.species), M = MOLD_COLL[f.collection] || {};
		const tag = f.mold.startsWith('VR') ? 'Variante' : f.mold.startsWith('CJ') ? 'Disfraz' : '';
		return `<button class="vcard${eq ? ' eq' : ''}${sel ? ' sel' : ''}${own ? '' : ' locked'}" data-fig="${f.id}" aria-pressed="${sel}" aria-label="${name}, ${sp}, ${tilde(f.collection)}${tag ? ', ' + K.label : ''}. ${this.vCardState(own, eq, sel)}">
			${D.newItems['fig_' + f.id] ? '<i class="newtag">nuevo</i>' : ''}<i class="mq" aria-hidden="true">maqueta</i>${tag ? `<i class="vk" aria-hidden="true">${tag}</i>` : ''}
			<span class="thw loading" aria-hidden="true"><img class="th" data-snap="personaje|fig_${f.id}" alt=""></span>
			<b>${name}</b><span class="sp">${sp}</span><span class="co"><span aria-hidden="true">${M.icon || '📚'}</span> ${tilde(f.collection)}</span>
			<span class="vst" aria-hidden="true">${this.vCardState(own, eq, sel, true)}</span></button>`;
	},
	vCardState(own, eq, sel, icon) {
		if (!own) return (icon ? '🔒 ' : '') + 'Aún no lo tienes';
		if (eq) return (icon ? '✔ ' : '') + 'Lo llevas';
		if (sel) return (icon ? '👁 ' : '') + 'Lo estás viendo';
		return 'Toca para verlo';
	},
	vSelect(id) {
		if (!FIGS[id] || !this.vMold(id)) return;
		Sound.click();
		this.vPick = id; this.vDress(false); this.vRefresh();
	},
	vEquip() {
		const f = FIGS[this.vPick];
		if (!f || !Profile.owns('fig_' + f.id)) { Sound.tick(); this.toast('🔒 Aún no tienes a ' + tilde(f ? f.name : '')); return; }
		if (!Profile.equip('personaje', 'fig_' + f.id)) return;
		Sound.unlock(); this.toast('¡' + tilde(f.name) + ' es tu personaje!');
		if (this.sc) this.sc.celebrate(0);
		this.vRefresh();
	},
	// Actualiza todo lo que depende del personaje elegido, del interruptor y del equipo.
	vRefresh() {
		const root = this.vRoot, D = Profile.data, f = this.vMold(this.vPick);
		if (!root || !f) return;
		const own = Profile.owns('fig_' + f.id), eq = figOf(D.equip.personaje).id === f.id, name = tilde(f.name), T = C.Teams[this.vTeam];
		root.querySelectorAll('.vcard').forEach((b) => {
			const id = b.dataset.fig, o = Profile.owns('fig_' + id), e = figOf(D.equip.personaje).id === id, s = id === this.vPick, ff = FIGS[id];
			b.classList.toggle('sel', s); b.classList.toggle('eq', e); b.setAttribute('aria-pressed', String(s));
			b.querySelector('.vst').textContent = this.vCardState(o, e, s, true);
			b.setAttribute('aria-label', `${tilde(ff.name)}, ${b.querySelector('.sp').textContent}, ${b.querySelector('.co').textContent.trim()}. ${this.vCardState(o, e, s)}`);
			const n = b.querySelector('.newtag'); if (n && !D.newItems['fig_' + id]) n.remove();
		});
		const btn = $('#vEquip');
		btn.disabled = eq || !own; btn.className = 'vequip' + (eq ? ' on' : own ? '' : ' lk');
		btn.innerHTML = eq ? '<span aria-hidden="true">✔</span> Lo llevas puesto' : own ? `Elegir a ${name}` : '<span aria-hidden="true">🔒</span> Aún no lo tienes';
		const sw = $('#vMatch'); sw.setAttribute('aria-checked', String(this.vMatch));
		$('#vMatchState').textContent = this.vMatch ? 'Sí' : 'No';
		$('#vMatchSub').textContent = this.vMatch ? `Ahora: en el partido, con el equipo ${T.name}` : 'Ahora: como en el Vestidor, todo desplegado';
		$('#vMode').textContent = this.vMatch ? `Partido · ${T.name}` : 'Vestidor';
		$('#vMode').classList.toggle('on', this.vMatch);
		$('#stage').setAttribute('aria-label', `Escaparate 3D de ${name}${this.vMatch ? ', tal y como se verá en el partido con el equipo ' + T.name : ''}. Arrástralo o usa las flechas del teclado para girarlo.`);
		$('#vFacts').innerHTML = this.vMatchFacts(f);
		$('#vFicha').innerHTML = this.vFicha(f);
	},
	// Lo que cambia en la versión de partido (§6.4, §6.7, QA-49, QA-55).
	vMatchFacts(f) {
		const S = moldSpec(f.mold), E = Profile.data.equip, T = C.Teams[this.vTeam], max = C.Molds.MatchAccessories;
		const own = PLAYER_ACC_SLOTS.filter((sl) => E[sl]).length, mAcc = moldAccCount(S), hatOff = E.cabeza && S.hats === 'Incompatible' ? 1 : 0;
		const total = own + mAcc, shown = Math.max(0, own - hatOff + Math.min(mAcc, Math.max(0, max - own)));
		const li = (ic, txt) => `<li><span aria-hidden="true">${ic}</span><span>${txt}</span></li>`;
		const out = [li('🎽', `El frontal de la camiseta, las manoplas y el brazalete llevan el color de tu equipo (<b>${T.name}</b>, con ${String(T.pattern || '').toLowerCase()}).`)];
		out.push(li('🎒', total ? `Accesorios: se ven <b>${shown} de ${total}</b> (en el partido, como máximo ${max}).` : `Sin accesorios extra (en el partido, como máximo ${max}).`));
		if (S.appendix === 'caparazon') out.push(li('🐢', 'El caparazón no cambia: va pegado a la espalda y tu número se lee en su parche.'));
		else if (S.appendix) out.push(li('🪽', `${S.appendix === 'capa' ? 'La capa va recogida (corta)' : 'Las alas van plegadas'} mientras juegas; ${S.appendix === 'capa' ? 'se despliega' : 'se abren'} al marcar y al celebrar.`));
		out.push(li('📏', 'Mismo tamaño de choque que todos los demás.'));
		return out.join('');
	},
	vFicha(f) {
		const S = moldSpec(f.mold), K = moldKind(f.mold, S), Ci = moldClassInfo(S), H = moldHatInfo(S), M = MOLD_COLL[f.collection] || {}, E = Profile.data.equip;
		const row = (ic, dt, dd, kid) => `<div><dt><span aria-hidden="true">${ic}</span> ${dt}</dt><dd><b>${dd}</b>${kid ? `<small>${kid}</small>` : ''}</dd></div>`;
		const hatWarn = H.blocked && E.cabeza && CATALOG_BY[E.cabeza] ? `<p class="vwarn"><span aria-hidden="true">ℹ️</span> Tu «${CATALOG_BY[E.cabeza].name}» se guardará mientras juegues con ${tilde(f.name)}.</p>` : '';
		return `<header><h3>${tilde(f.name)}</h3><span class="vcode">${K.code} · ${K.label}</span></header>
			<dl>${row('🐾', 'Especie', tilde(f.species))}${row(Ci.icon, 'Clase', Ci.label, Ci.kid)}${row(H.icon, 'Con sombrero', H.label, H.kid)}${row(M.icon || '📚', 'Colección', tilde(f.collection), M.desc)}</dl>
			${hatWarn}${K.kid ? `<p class="vkid">${K.kid}</p>` : ''}
			<p class="vrefs"><span aria-hidden="true">🧵</span> Maqueta provisional hecha a partir de ${(f.refs || []).length > 1 ? 'las láminas' : 'la lámina'} ${(f.refs || []).map((r) => `<span class="nw">${r}</span>`).join(', ')}.</p>`;
	},
	// Escaparate 3D con giro de 360° (ratón, dedo, botones y flechas del teclado).
	vStageInit() {
		const stage = $('#stage');
		if (!stage) return;
		const reduce = Profile.data.settings.reduceMotion || (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);
		this.vReduce = !!reduce;
		let sc = null;
		if (this.vForce !== 'error') { try { sc = new Showcase({ cam: 'single', spin: !reduce }); } catch (e) { sc = null; } }
		if (!sc || !sc.renderer) { this.vStageError(); return; }
		this.sc = sc; this.vYawTo = null; this.vGlowMatch = null;
		// Encuadre: cabe la envolvente más alta (7,2 studs, Molds.Envelope) con las alas abiertas, y el botón «Elegir»
		// queda sobre la peana, sin tapar al personaje.
		// Se reserva arriba el sitio de las etiquetas y abajo el del botón, según la altura real del escaparate.
		sc.frameCamera = () => {
			const c = sc.camera, H = Math.max(160, stage.clientHeight || 400), top = 34 / H, bot = 62 / H, tall = C.Molds.Envelope.height + 0.3;
			const V = tall / (1 - top - bot), d = V / (2 * Math.tan(15 * RAD)), cy = tall + top * V - V / 2;
			c.fov = 30; c.position.set(0, cy + 0.6, -d); c.lookAt(0, cy, 0); c.updateProjectionMatrix();
		};
		stage.insertBefore(sc.canvas, stage.firstChild); sc.canvas.setAttribute('aria-hidden', 'true');
		clearTimeout(this.vHintT); this.vHintT = setTimeout(() => { const h = $('#vHint'); if (h) h.classList.add('off'); }, 4500);
		this.vDress(true);
		const frame0 = sc.frame.bind(sc);
		sc.frame = (dt) => {
			this.vTick(dt); frame0(dt);
			if (!this.vReady && this.vForce !== 'cargando') { this.vReady = true; const l = $('#vLoad'); if (l) l.hidden = true; }
		};
		this.vReady = false;
		const cv = sc.canvas;
		cv.addEventListener('pointerdown', (e) => { this.vYawTo = null; try { cv.setPointerCapture(e.pointerId); } catch (_) { /* sin captura */ } const h = $('#vHint'); if (h) h.classList.add('off'); });
		cv.addEventListener('pointercancel', () => { sc.drag = null; });
		cv.addEventListener('lostpointercapture', () => { sc.drag = null; });
		cv.addEventListener('webglcontextlost', (e) => { e.preventDefault(); if (!sc.vGone && this.sc === sc) this.vStageError(); }); // al cerrarlo nosotros, no es un error
		const bar = this.menu && this.menu.querySelector('.screen .bar'), scr = stage.closest('.screen');
		const fit = () => { if (this.sc) { this.sc.resize(); this.sc.frameCamera(); } if (bar && scr) scr.style.setProperty('--barH', bar.offsetHeight + 'px'); };
		if (window.ResizeObserver) { this.vRO = new ResizeObserver(fit); this.vRO.observe(stage); if (bar) this.vRO.observe(bar); }
		fit(); sc.start();
	},
	vStageError() {
		const stage = $('#stage');
		this.stopShow();
		if (!stage) return;
		stage.classList.add('err');
		for (const id of ['vLoad', 'vHint', 'vRotL', 'vRotR']) { const e = $('#' + id); if (e) e.hidden = true; }
		const c = stage.querySelector('canvas'); if (c) c.remove();
		if (stage.querySelector('.verr')) return;
		const box = el('div', 'verr'); box.setAttribute('role', 'alert');
		box.innerHTML = '<b><span aria-hidden="true">😿</span> No se pudo mostrar el personaje en 3D</b><p>Tu navegador no deja dibujar en 3D ahora mismo. Puedes seguir eligiendo con las tarjetas.</p><button class="mini" id="vRetry">↻ Reintentar</button>';
		stage.appendChild(box);
		$('#vRetry').addEventListener('click', () => { Sound.click(); this.vForce = null; this.stopShow(); this.scr_vestidor(this.vRoot); });
	},
	// Viste el escaparate: con otro equipo o al cambiar el interruptor se rehace la figura (color del aro y del frontal).
	vDress(full) {
		const sc = this.sc;
		if (!sc) return;
		const team = this.vMatch ? this.vTeam : 'A', it0 = sc.items[0];
		if (full || !it0 || it0.m.team !== team || this.vGlowMatch !== this.vMatch) { sc.setLooks([{ look: this.vLook(), team, glow: this.vMatch ? undefined : '#ffc23c' }]); this.vGlowMatch = this.vMatch; }
		else dressFigura(it0.m, this.vLook());
	},
	vRotate(dir, reset) {
		const sc = this.sc;
		if (!sc) return;
		Sound.tick();
		const base = this.vYawTo === null ? sc.yaw : this.vYawTo;
		this.vYawTo = reset ? Math.round(base / TWO_PI) * TWO_PI : base + dir * Math.PI / 4;
		sc.userSpin = performance.now();
		const h = $('#vHint'); if (h) h.classList.add('off');
	},
	// Cada cuadro: giro suave hacia el objetivo; en la vista de partido, apéndice mayor plegado (salvo al celebrar) y
	// utilería de mano guardada (§6.7, §6.9, QA-55, QA-59).
	// Contrato con el animador (05l_anim_moldes.js): el escaparate despliega el apéndice con m.appendix.setOpen(k); el
	// Vestidor pone un tope (sc.matchView, m.appendix.hold = 0 | 1) envolviendo setOpen, así manda sin tocar su archivo.
	vTick(dt) {
		const sc = this.sc, it0 = sc && sc.items[0];
		if (!it0) return;
		if (this.vYawTo !== null) { const d = this.vYawTo - sc.yaw; sc.yaw += this.vReduce ? d : d * Math.min(1, dt * 9); sc.userSpin = performance.now(); if (Math.abs(this.vYawTo - sc.yaw) < 0.002) { sc.yaw = this.vYawTo; this.vYawTo = null; } }
		const m = it0.m, celebrating = it0.cele >= 0 && it0.cele < 3, match = this.vMatch;
		sc.matchView = match;
		const ap = m.appendix;
		if (ap && ap.setOpen) {
			const want = match && !celebrating ? 0 : 1;
			ap.hold = want;
			if (!ap.vOrig) { const orig = ap.setOpen; ap.vOrig = orig; ap.vReq = 1; ap.vCap = want; ap.setOpen = (k) => { ap.vReq = k; orig(Math.min(k, ap.vCap)); }; orig(Math.min(ap.vReq, want)); }
			const cap = this.vReduce ? want : ap.vCap + clamp(want - ap.vCap, -dt * 2.5, dt * 2.5);
			if (cap !== ap.vCap) { ap.vCap = cap; ap.vOrig(Math.min(ap.vReq, cap)); }
		}
		// Utilería de mano (mapa, sable, pergamino): en la vista de partido no se ve (salvo en la celebración).
		const S = m._ma;
		if (S && S.props) for (const pr of S.props) {
			const g = pr.g;
			if (!g || pr.fx) continue;
			if (!g.vWrap) { let v = g.visible; Object.defineProperty(g, 'visible', { configurable: true, get: () => v && !g.vOff, set: (x) => { v = x; } }); g.vWrap = true; }
			g.vOff = match && !celebrating;
		}
	},
	refreshLockerCards(root) {
		const D = Profile.data;
		root.querySelectorAll('.item').forEach((b) => {
			const x = CATALOG_BY[b.dataset.id], eq = D.equip[x.slot] === x.id, own = Profile.owns(x.id);
			b.classList.toggle('eq', eq); b.classList.toggle('locked', !own);
			const f = b.querySelector('.owned,.tap,.lk'); if (f && own) { f.className = eq ? 'owned' : 'tap'; f.textContent = eq ? '✔ Puesto' : 'Tocar para ponértelo'; }
			const n = b.querySelector('.newtag'); if (n && !D.newItems[x.id]) n.remove();
		});
	},

	// ── Tienda ──────────────────────────────────────────────────────────
	scr_tienda(root) {
		const D = Profile.data, mode = this.shopTab || 'retales';
		const list = CATALOG.filter((x) => (mode === 'retales' ? x.acq.kind === 'retales' : x.acq.kind === 'gemas'));
		const bySlot = SLOTS.map((s) => [s, list.filter((x) => x.slot === s.id)]).filter((e) => e[1].length);
		root.innerHTML = `<div class="tabs shop"><button class="tabb${mode === 'retales' ? ' on' : ''}" data-m="retales"><span>${coinIco()}</span>Retales</button><button class="tabb${mode === 'gemas' ? ' on' : ''}" data-m="gemas"><span>${gemIco()}</span>Gemas</button></div>
			<p class="lead">${mode === 'retales' ? `Los <b>Retales</b> se ganan jugando: ${C.Retales.PerMatch} por partido (+${C.Retales.WinBonus} si ganas), ${C.Challenges.Retales} por misión y más con medallas, Copa y cofres. Compran artículos Comunes (${fmtN(C.Retales.Prices.Comun)}) y Poco comunes (${fmtN(C.Retales.Prices.PocoComun)}).` : `Las <b>gemas</b> se ganan con medallas, subiendo de nivel, en cofres y en la Copa. Compran artículos Raros (${C.Gems.Prices.Raro}) y Épicos (${C.Gems.Prices.Epico}); los Legendarios solo llegan por medallas, niveles, victorias o cofres.`} <b>Nunca se compran con dinero.</b></p>
			${bySlot.map(([s, l]) => `<h4>${s.icon} ${s.label}</h4><div class="items">${l.map((x) => this.itemCard(x, 'shop')).join('')}</div>`).join('') || '<p class="muted">Nada que vender aquí.</p>'}`;
		Snap.attach(root, figOf(D.equip.personaje));
		root.querySelectorAll('.tabb').forEach((b) => b.addEventListener('click', () => { Sound.click(); this.shopTab = b.dataset.m; this.scr_tienda(root); }));
		root.querySelectorAll('[data-buy]').forEach((b) => b.addEventListener('click', (e) => {
			e.stopPropagation();
			const x = CATALOG_BY[b.dataset.buy];
			if (Profile.buy(x.id)) { Sound.coin(); Sound.unlock(); const ach = (Profile.lastAch || []).map((id) => ACH_BY[id].name); this.toast('¡' + x.name + ' es tuyo! Póntelo en el Inventario.' + (ach.length ? ' 🏅 Medalla: ' + ach.join(', ') : '')); this.refreshCurrency(); const y = root.parentElement.scrollTop; this.scr_tienda(root); root.parentElement.scrollTop = y; } else Sound.tick();
		}));
	},

	// ── Cofres: llegan jugando y se abren aquí ──────────────────────────
	scr_cofres(root) {
		const D = Profile.data;
		root.innerHTML = `<p class="lead">Los cofres <b>nunca se compran</b>: llegan al subir de nivel, ganar medallas, la Copa Trapo y ascender en Ranked. Dentro hay artículos que aún no tienes, Retales y gemas. Estas son las probabilidades de cada cofre.</p>
			<div class="chests">${CHESTS.Order.map((t) => {
		const T = CHESTS.Tiers[t], odds = chestOdds(t), n = D.chests[t];
		return `<div class="chest" style="--tc:${tierColor(t)}"><img src="${URL_CHEST(t, 150, false)}" alt=""><h3>${T.label}</h3><p class="cnt">${n} ${n === 1 ? 'cofre' : 'cofres'}</p>
				<ul class="odds">${RARITY_ORDER.filter((k) => odds[k]).map((k) => `<li style="--rc:${RARITY[k].color}"><span>${RARITY[k].label}</span><b>${Math.round(odds[k] * 100)} %</b></li>`).join('')}</ul>
				<small>${T.items} ${T.items === 1 ? 'artículo' : 'artículos'} · ${fmtN(T.coins[0])}–${fmtN(T.coins[1])} Retales · ${T.gems[0]}–${T.gems[1]} gemas</small>
				<button class="goldbtn sm" data-open="${t}" ${n ? '' : 'disabled'}>Abrir</button></div>`;
	}).join('')}</div>`;
		root.querySelectorAll('[data-open]').forEach((b) => b.addEventListener('click', () => { Sound.init(); this.openChestUI(b.dataset.open, root); }));
	},
	// [U-09] Las 4 habilidades de una posición: desbloqueadas con su icono; las demás con candado y lo que falta.
	abilityStrip(role) {
		const plays = Profile.data.positions[role] || 0, n = unlockedAbilities(plays);
		return `<span class="abstrip">${abilitiesOf(role).map((a, i) => i < n ? `<i class="on" title="${ABILITY_LABEL[a]}: ${ABILITY_DESC[a]}">${ABILITY_ICON[a]}</i>` : `<i title="${ABILITY_LABEL[a]}: se desbloquea con ${ARC.AbilityUnlock[i]} partidos (llevas ${plays})">🔒<sub>${ARC.AbilityUnlock[i]}</sub></i>`).join('')}</span>`;
	},
	openChestUI(tier, root) {
		const res = Profile.openChest(tier);
		if (!res) return;
		Sound.unlock();
		const T = CHESTS.Tiers[tier];
		const items = res.items.map((id) => CATALOG_BY[id]);
		const { m } = this.modal(`<div class="reveal" style="--tc:${tierColor(tier)}"><h2>${T.label}</h2><div class="rvChest"><i class="rays"></i><i class="burst"></i><img src="${URL_CHEST(tier, 190, false)}" id="rvImg" alt=""></div>
			<div class="rvItems" id="rvItems">${items.map((x, i) => `<div class="rvCard" style="--rc:${RARITY[x.rarity].color};--d:${0.5 + i * 0.35}s">${this.thumb(x)}<b>${x.name}</b><em>${RARITY[x.rarity].label}</em></div>`).join('')}
			<div class="rvCard cc" style="--d:${0.5 + items.length * 0.35}s">${coinIco()}<b>+${fmtN(res.coins + res.converted)}</b><em>Retales</em></div>
			<div class="rvCard cc" style="--d:${0.85 + items.length * 0.35}s">${gemIco()}<b>+${fmtN(res.gems)}</b><em>gemas</em></div></div>
			<button class="goldbtn sm" id="rvOk">¡Genial!</button></div>`, 'wide');
		Snap.attach(m, figOf(Profile.data.equip.personaje));
		setTimeout(() => { const i = $('#rvImg'); if (i) i.src = URL_CHEST(tier, 190, true); const c = m.querySelector('.rvChest'); if (c) c.classList.add('open'); Sound.levelUp(); }, 900);
		if ((Profile.lastAch || []).length) setTimeout(() => this.toast('🏅 Medalla: ' + Profile.lastAch.map((id) => ACH_BY[id].name).join(', ')), 1200);
		$('#rvOk').addEventListener('click', () => { Sound.click(); $('#modal').remove(); this.refreshCurrency(); this.scr_cofres(root); });
		this.onModalClose = () => { this.refreshCurrency(); if (this.screen === 'cofres') this.scr_cofres(root); };
	},

	// ── Misiones y medallas ─────────────────────────────────────────────
	scr_retos(root) {
		const D = Profile.data, can = Profile.canReroll();
		root.innerHTML = `<section><h3>Misiones guardadas (${D.challenges.reserve.length}/${CH.ReserveMax})</h3>
			<p class="muted">Llega una nueva cada día y se guardan hasta ${CH.ReserveMax}: no caducan, no hace falta jugar a diario. Cada una da +${CH.XP} XP y ${coinIco()} ${CH.Retales}.</p>
			${D.challenges.reserve.map((r, i) => `<div class="crow big">${this.challengeRow(r)}<button class="reroll" data-i="${i}" ${can ? '' : 'disabled'}>🔄 Cambiar</button></div>`).join('') || '<p class="muted">No tienes misiones guardadas ahora mismo.</p>'}
			${can ? '' : '<p class="muted">Ya cambiaste una misión hoy (1 cambio al día).</p>'}</section>
			<section><h3>Medallas (${Object.keys(D.ach).length}/${ACHIEVEMENTS.length})</h3><div class="medals">
			${ACHIEVEMENTS.map((a) => { const got = D.ach[a.id], items = CATALOG.filter((x) => x.acq.kind === 'logro' && x.acq.value === a.id); return `<div class="medal${got ? ' got' : ''}"><b>${a.icon}</b><span><strong>${a.name}</strong><small>${a.desc}</small><em>${coinIco()} ${a.retales} · ${gemIco()} ${medalGems(a.retales)}${items.length ? ' · 🎁 ' + items.map((x) => x.name).join(', ') : ''}</em></span></div>`; }).join('')}
			</div></section>`;
		root.querySelectorAll('.reroll').forEach((b) => b.addEventListener('click', () => { if (Profile.reroll(+b.dataset.i)) { Sound.swoosh(); this.scr_retos(root); } }));
	},

	// ── Perfil, trofeos y récords ───────────────────────────────────────
	scr_perfil(root) {
		const D = Profile.data, T = D.totals, R = D.records, wr = D.matches ? Math.round((D.wins / D.matches) * 100) : 0, fig = figOf(D.equip.personaje);
		const stat = (v, l) => `<div class="st"><b>${v}</b><small>${l}</small></div>`;
		root.innerHTML = `<div class="idcard"><img class="bust" id="bust" alt=""><div class="idi"><h3>${D.club.name}</h3><p>${fig.name} · Nivel ${D.level}</p><p class="muted">${CATALOG_BY[D.equip.titulo].name}</p></div>${img(URL_SHIELD(D.equip.emblema, 110), 'shieldBig')}</div>
			<section><h3>Sala de trofeos</h3><div class="cups">${['oro', 'plata', 'morada'].map((k) => `<div class="cupbox${D.cups[k] ? '' : ' none'}">${img(URL_CUP(k, 120), 'cupimg')}<b>×${D.cups[k]}</b><small>${CUPS[k].label}</small></div>`).join('')}</div>
				<p class="muted">Se ganan en la Copa Trapo: oro = campeón, plata = finalista y violeta = campeón sin encajar ningún gol.</p></section>
			<div class="stats">${stat(D.level, 'nivel')}${stat(fmtN(D.totalXP), 'XP total')}${stat(D.matches, 'partidos')}${stat(wr + ' %', 'victorias')}${stat(D.bestStreak, 'mejor racha')}${stat(T.goals, 'goles')}${stat(T.passes, 'pases')}${stat(T.tackles, 'placajes')}${stat(T.saves, 'paradas')}${stat(T.abilities, 'habilidades')}${stat(T.mvps, 'veces MVP')}${stat(D.ranked.matches ? rankLabel(D.ranked.points) : '—', 'Ranked')}</div>
			<section><h3>Récords</h3><ul class="recs">
				<li>⚽ Más goles en un partido: <b>${R.goalsMatch}</b></li><li>📏 Gol más lejano: <b>${R.longGoal ? R.longGoal + ' studs' : '—'}</b></li>
				<li>⚡ Gol más rápido tras un saque: <b>${R.fastGoal !== null ? R.fastGoal.toFixed(1) + ' s' : '—'}</b></li><li>💥 Tiro más fuerte: <b>${R.hardShot ? R.hardShot + ' studs/s' : '—'}</b></li><li>🏆 Mayor goleada: <b>${R.bigWin ? '+' + R.bigWin : '—'}</b></li></ul></section>
			<section><h3>Posiciones</h3><div class="chips">${ARC.Positions.Order.map((r) => `<span class="pill">${POS_ICON[r]} ${posLabel(r)} · ${D.positions[r] || 0}</span>`).join('')}</div></section>
			<section><h3>Últimos partidos</h3>${D.history.length ? `<ul class="hist">${D.history.map((h) => `<li class="${h.outcome}"><b>${h.outcome === 'win' ? 'V' : h.outcome === 'loss' ? 'D' : 'E'}</b> ${h.score} · ${STADIUM_ICON[h.stadium] || ''} ${STADIUM_LABEL[h.stadium] || h.stadium} · ${POS_ICON[h.role] || ''} ${posLabel(h.role)}${h.ranked ? ' · 🏅' : ''} · ${h.inactive ? 'sin recompensa' : '+' + h.xp + ' XP'}</li>`).join('')}</ul>` : '<p class="muted">Aún no has jugado.</p>'}</section>
			<p class="danger"><button id="reset" class="ghost">Borrar progreso de este navegador</button></p>`;
		$('#bust').src = Snap.avatar(humanLook()) || '';
		$('#reset').addEventListener('click', () => { if (window.confirm('¿Borrar todo tu progreso guardado en este navegador?')) { Profile.reset(); this.applySettings(); this.showMenu(); } });
	},

	// ── Ranking: tu escalera de divisiones y tus mejores partidos ──────
	scr_ranking(root) {
		const D = Profile.data, cur = rankOf(D.ranked.points), unlocked = Profile.rankedUnlocked();
		const best = D.history.filter((h) => h.outcome === 'win').slice().sort((a, b) => b.goals - a.goals).slice(0, 5);
		root.innerHTML = `<p class="lead">${unlocked ? `Tu división: <b>${rankLabel(D.ranked.points)}</b> · ${cur.pl}/${LG.PointsPerSubdivision} PL. Ganas ${LG.WinPL} PL, pierdes ${Math.abs(LG.LossPL)} y el empate no cambia nada. Los rivales son bots del nivel de tu división.` : `Ranked se abre en el nivel ${LG.RankedMinLevel} con ${LG.RankedMinMatches} partidos jugados (llevas nivel ${D.level} y ${D.matches} partidos).`}</p>
			<div class="ladder">${DIVS.map((dv, i) => { const state = unlocked && cur.div === dv ? 'now' : unlocked && DIVS.indexOf(cur.div) > i ? 'done' : ''; const lvl = rankedRivalLevel(i * SUBS.length * LG.PointsPerSubdivision); return `<div class="rung ${state}">${img(iconURL('div' + dv, 96, 116, (g, w, h) => drawShield(g, w / 2, h / 2, w * 0.9, DIV_SHIELD[dv])), 'rungimg')}<b>${LG.DivisionLabels[dv]}</b><small>Rivales ${C.Bots.LevelLabels[lvl]}</small>${state === 'now' ? `<span class="xpbar"><i style="width:${(cur.pl / LG.PointsPerSubdivision) * 100}%"></i></span><small>${cur.sub} · ${cur.pl} PL</small>` : ''}</div>`; }).join('')}</div>
			<section><h3>Tus mejores victorias</h3>${best.length ? `<ul class="hist">${best.map((h) => `<li class="win"><b>V</b> ${h.score} · ${STADIUM_ICON[h.stadium] || ''} ${STADIUM_LABEL[h.stadium] || h.stadium} · ⚽ ${h.goals}</li>`).join('')}</ul>` : '<p class="muted">Gana un partido para verlo aquí.</p>'}</section>
			<p class="muted">Es tu clasificación personal contra bots. La clasificación entre jugadores está en el juego de Roblox.</p>
			<div class="cta"><button id="rk" class="goldbtn sm">${unlocked ? '🏅 Jugar Ranked' : '▶ Jugar partidas'}</button></div>`;
		$('#rk').addEventListener('click', () => { Sound.click(); if (unlocked) this.play(true); else this.play(false); });
	},

	// ── Club: nombre y escudo ───────────────────────────────────────────
	scr_club(root) {
		const D = Profile.data, owned = CATALOG.filter((x) => x.slot === 'emblema');
		root.innerHTML = `<div class="clubTop">${img(URL_SHIELD(D.equip.emblema, 150), 'shieldHuge')}<div><label class="fld">Nombre del club<input id="cn" maxlength="16" value="${D.club.name}"></label><small class="muted">3 a 16 letras o números. Sale en el dorsal de tu camiseta y en tu perfil.</small><button id="cs" class="goldbtn sm">Guardar nombre</button></div></div>
			<section><h3>Escudo</h3><div class="items">${owned.map((x) => this.itemCard(x, 'locker')).join('')}</div></section>
			<p class="muted">Los clubes con otros jugadores (jornadas, presidente, capitán) están en el juego de Roblox.</p>`;
		$('#cs').addEventListener('click', () => { if (Profile.setClub($('#cn').value)) { Sound.unlock(); this.toast('Club guardado: ' + Profile.data.club.name); } else { Sound.tick(); this.toast('El nombre necesita al menos 3 letras o números.'); } });
		root.querySelectorAll('.item').forEach((b) => b.addEventListener('click', () => { const x = CATALOG_BY[b.dataset.id]; if (!Profile.owns(x.id)) { Sound.tick(); this.toast('🔒 ' + acqText(x)); return; } Profile.equip('emblema', x.id); Sound.unlock(); this.scr_club(root); }));
	},

	// ── Código ──────────────────────────────────────────────────────────
	showCode() {
		const { m } = this.modal(`<h2>🎁 Canjear código</h2><p class="muted">Escribe un código de regalo. Cada código se canjea una sola vez.</p><div class="codeRow"><input id="cin" maxlength="20" placeholder="CÓDIGO" autocomplete="off" autocapitalize="characters"><button id="cok" class="goldbtn sm">Canjear</button></div><p id="cres" class="cres"></p>`);
		const input = $('#cin');
		const doIt = () => { const r = Profile.redeem(input.value); const o = $('#cres'); o.textContent = r.text; o.className = 'cres ' + (r.ok ? 'ok' : 'bad'); if (r.ok) { Sound.levelUp(); this.refreshCurrency(); input.value = ''; } else Sound.tick(); };
		$('#cok').addEventListener('click', doIt); input.addEventListener('keydown', (e) => { if (e.key === 'Enter') doIt(); });
		input.focus(); void m;
	},

	// ── Copa Trapo ──────────────────────────────────────────────────────
	scr_copa(root) {
		const D = Profile.data, cup = D.cup, rounds = C.Cup.Rounds;
		const st = (i) => (cup.active ? (i < cup.round ? 'done' : i === cup.round ? 'now' : '') : '');
		root.innerHTML = `<p class="lead">Eliminatoria contra bots en <b>${rounds.length} rondas</b> de partidos cortos con rivales cada vez más fuertes. Si empatas, se decide por tiros a puerta. <b>Campeón</b>: ${coinIco()} ${C.Cup.Rewards.Champion.retales} + ${gemIco()} ${C.Cup.Rewards.Champion.gems} y un cofre de oro (violeta si no encajas ningún gol). <b>Finalista</b>: un cofre de plata.</p>
			<div class="bracket">${rounds.map((r, i) => `<div class="rnd ${st(i)}"><span class="n">${i + 1}</span><b>${r.label}</b><small>Rivales ${C.Bots.LevelLabels[r.level]}</small>${cup.results[i] ? `<em class="${cup.results[i].won ? 'w' : 'l'}">${cup.results[i].score}</em>` : ''}</div>`).join('<span class="arr">▶</span>')}</div>
			<div class="cups">${['oro', 'plata', 'morada'].map((k) => `<div class="cupbox${D.cups[k] ? '' : ' none'}">${img(URL_CUP(k, 100), 'cupimg')}<b>×${D.cups[k]}</b><small>${CUPS[k].label}</small></div>`).join('')}</div>
			<div class="cta"><button id="cupgo" class="goldbtn">${cup.active ? '▶ Jugar ' + rounds[cup.round].label : '🏆 Empezar la Copa'}</button>${cup.active ? '<button id="cupno" class="ghost">Abandonar la Copa</button>' : ''}</div>`;
		$('#cupgo').addEventListener('click', () => { Sound.init(); Sound.click(); if (!cup.active) Profile.startCup(); this.playCup(); });
		const no = $('#cupno'); if (no) no.addEventListener('click', () => { if (window.confirm('¿Abandonar la Copa? Perderás el progreso de esta eliminatoria.')) { D.cup.active = false; Profile.save(); this.scr_copa(root); } });
	},

	// ── Ajustes ─────────────────────────────────────────────────────────
	scr_ajustes(root) {
		const S = Profile.data.settings, P = this.prefs;
		const slider = (k, l) => `<label class="sl"><span>${l}</span><input type="range" min="0" max="100" value="${Math.round(S[k] * 100)}" data-k="${k}"><b>${Math.round(S[k] * 100)}</b></label>`;
		const tog = (k, l, d, on) => `<button class="chip${on ? ' on' : ''}" data-t="${k}"><b>${l}</b><small>${d}</small></button>`;
		const cam = (k, v, l, d) => `<button class="chip${String(P[k]) === v ? ' on' : ''}" data-cam="${k}" data-v="${v}"><b>${l}</b>${d ? `<small>${d}</small>` : ''}</button>`; // [U-10]
		root.innerHTML = `<section><h3>Sonido</h3>${slider('master', 'General')}${slider('music', 'Música')}${slider('sfx', 'Efectos')}${slider('voices', 'Comentaristas')}
			<div class="chips">${tog('sound', 'Sonido', P.sound ? 'Activado' : 'Silenciado', P.sound)}</div></section>
			<section><h3>Cámara</h3>
				<div class="chips">${cam('camMode', 'ball', '⚽ Balón', 'Gira sola para ver siempre el balón')}${cam('camMode', 'follow', '🏃 Detrás', 'Detrás de ti (gira como mucho 30°)')}${cam('camMode', 'side', '📺 Lateral', 'Como en la tele')}</div>
				<div class="chips">${cam('fov', 'Normal', 'Visión normal', ARC.Camera.fov.Normal + '°')}${cam('fov', 'Amplio', 'Visión amplia', ARC.Camera.fov.Amplio + '° · recomendado')}${cam('fov', 'MuyAmplio', 'Visión muy amplia', ARC.Camera.fov.MuyAmplio + '°')}</div>
				<div class="chips">${cam('camDist', '0.85', 'Cerca', '')}${cam('camDist', '1', 'Normal', '')}${cam('camDist', '1.2', 'Lejos', 'Ves más campo')}</div>
				<div class="chips">${cam('camSens', '0.6', 'Giro suave', '[ ] y arrastrar')}${cam('camSens', '1', 'Giro normal', '')}${cam('camSens', '1.6', 'Giro rápido', '')}</div></section>
			<section><h3>Controles</h3><p class="muted">Clásicos: mover, sprint, tiro o patada (barra de fuerza), pase (mantén para apuntar), placaje, salto, aventar y las 4 habilidades de tu posición (Q Z X C). El balón se agarra solo al acercarte. En el móvil, el joystick aparece donde pongas el dedo en la mitad izquierda.</p></section>
			<section><h3>Accesibilidad</h3><div class="chips">
				${tog('cleanHud', 'Pantalla limpia', this.prefs.cleanHud !== false ? 'En partido solo avisos de eventos y goles' : 'Salen todos los avisos, pistas y comentarios', this.prefs.cleanHud !== false)}
				${tog('legible', 'Alta legibilidad', 'Contorno del color del equipo en cada personaje', S.legible)}
				${tog('reduceMotion', 'Reducir movimiento', 'Sin temblor de cámara ni cámara de gol', S.reduceMotion)}
			</div></section>`;
		root.querySelectorAll('input[type=range]').forEach((r) => r.addEventListener('input', () => { S[r.dataset.k] = r.value / 100; r.nextElementSibling.textContent = r.value; this.applySettings(); Profile.save(); }));
		root.querySelectorAll('[data-cam]').forEach((b) => b.addEventListener('click', () => {
			const k = b.dataset.cam, v = b.dataset.v;
			P[k] = k === 'camDist' || k === 'camSens' ? +v : v;
			this.savePrefs(); this.applyCamPrefs(); Sound.click();
			const y = root.scrollTop; this.scr_ajustes(root); root.scrollTop = y;
		}));
		root.querySelectorAll('[data-t]').forEach((b) => b.addEventListener('click', () => {
			Sound.init(); const k = b.dataset.t;
			if (k in S) S[k] = !S[k]; else this.prefs[k] = !this.prefs[k];
			Profile.save(); this.savePrefs(); this.applySettings(); Sound.click();
			if (k === 'legible') this.startSim(Object.assign({}, this.prefs, { watch: true }), true);
			this.scr_ajustes(root);
		}));
	},
	applySettings() {
		const S = Profile.data.settings;
		Sound.on = !!this.prefs.sound;
		Sound.setVolumes({ master: S.master, music: S.music, sfx: S.sfx, voices: S.voices });
		this.view.reduceMotion = !!S.reduceMotion;
		const app = $('#app'); if (app) app.classList.toggle('rm', !!S.reduceMotion); // [U-12] la interfaz también deja de animarse
		const b = $('#bSnd'); if (b) b.textContent = Sound.on ? '🔊' : '🔇';
	},

	// ── Fin de partido y resultados ─────────────────────────────────────
	finishMatch(r) {
		let rep = null, cupRep = null;
		if (!r.watch && this.tracker) { const sum = this.tracker.summary(); rep = Profile.applyMatch(sum); if (this.opts.cup && Profile.data.cup.active) cupRep = Profile.cupMatchDone(sum); this.tracker = null; }
		Music.stop();
		if (!r.watch) { if (r.outcome === 'win') Sound.victory(); else if (r.outcome === 'loss') Sound.defeat(); }
		this.showResults(r, rep, cupRep);
	},
	showResults(r, rep, cupRep) {
		const o = this.overlay; o.hidden = false;
		this.hud.classList.add('ended'); this.touchUI.hidden = true;
		const outKey = r.outcome === 'win' ? 'victoria' : r.outcome === 'loss' ? 'derrota' : 'empate';
		const row = (x) => `<tr class="${x.p === r.me ? 'me' : ''}"><td><i style="background:${C.Teams[x.team].color}"></i>${POS_ICON[x.role]} ${x.p === r.me ? 'Tú' : x.name}${x.p === r.mvp ? ' ⭐' : ''}</td><td>${x.stats.goals}</td><td>${x.stats.tackles}</td><td>${x.stats.passes}</td><td>${x.stats.saves}</td><td>${x.stats.fouls}</td></tr>`;
		const table = (team) => `<h4 style="color:${C.Teams[team].dark}">${C.Teams[team].name}</h4><table><thead><tr><th></th><th>${T('goles')}</th><th>${T('placajes')}</th><th>${T('pases')}</th><th>Paradas</th><th>${T('faltas')}</th></tr></thead><tbody>${r.rows.filter((x) => x.team === team).map(row).join('')}</tbody></table>`;
		const head = r.watch ? 'Final del partido' : T(outKey);
		let prog = '';
		if (rep && rep.inactive) prog = `<div class="warn">🤖 Un bot jugó por ti más de la mitad del partido (regla 15.1): este partido no da recompensas.</div>`;
		else if (rep) {
			const D = Profile.data, need = Profile.xpForLevel(D.level);
			const lines = (arr, ico) => arr.map((x) => `<li><span>${x[0]}</span><b>+${fmtN(x[1])} ${ico}</b></li>`).join('');
			const chestsAll = rep.chests.concat(cupRep ? cupRep.chests : []);
			prog = `<div class="prog">
				<div class="lvlrow"><span class="lvl"><small>NIVEL</small><b id="lvN">${rep.levelBefore}</b></span><span class="xpbar big"><i id="xpFill" style="width:${(rep.xpBefore / Profile.xpForLevel(rep.levelBefore)) * 100}%"></i></span><span class="xpnum" id="xpNum">+${fmtN(rep.xpSum)} XP</span></div>
				<div class="earn"><ul>${lines(rep.xp, 'XP')}</ul><ul>${lines(rep.retales, coinIco())}${rep.ach.map((id) => `<li><span>Medalla: ${ACH_BY[id].name}</span><b>+${ACH_BY[id].retales} ${coinIco()} +${medalGems(ACH_BY[id].retales)} ${gemIco()}</b></li>`).join('')}${rep.gems ? `<li><span>Niveles y medallas</span><b>+${rep.gems} ${gemIco()}</b></li>` : ''}</ul></div>
				${chestsAll.length ? `<div class="unl chestsGot">${chestsAll.map((t) => `<span class="gotChest" style="--tc:${tierColor(t)}">${img(URL_CHEST(t, 64), 'ic')} ${CHESTS.Tiers[t].label}</span>`).join('')}<small>Se abren en Cofres.</small></div>` : ''}
				${rep.ranked ? `<div class="rank ${rep.ranked.delta >= 0 ? 'up' : 'down'}">🏅 Ranked: ${rep.ranked.delta >= 0 ? '+' : ''}${rep.ranked.delta} PL · ${rankLabel(rep.ranked.after)} (${rankOf(rep.ranked.after).pl} PL)${rep.ranked.up ? ' · ¡ASCIENDES!' : ''}</div>` : ''}
				${rep.ach.length ? `<div class="unl">${rep.ach.map((id) => `<span class="medal got sm"><b>${ACH_BY[id].icon}</b>${ACH_BY[id].name}</span>`).join('')}</div>` : ''}
				${rep.abilityUnlock ? `<div class="unl"><span class="newitem" style="--rc:#9a5cf0">${ABILITY_ICON[rep.abilityUnlock.name]} ¡Habilidad nueva de ${posLabel(rep.abilityUnlock.role)}: ${ABILITY_LABEL[rep.abilityUnlock.name]}!</span></div>` : ''}
				${rep.items.length ? `<div class="unl">${rep.items.map((id) => `<span class="newitem" style="--rc:${RARITY[CATALOG_BY[id].rarity].color}">🎁 ${CATALOG_BY[id].name}</span>`).join('')}</div>` : ''}
				${rep.challenges.length ? `<ul class="chl">${rep.challenges.map((c) => `<li>${c.done ? '✅' : '🎯'} ${c.text} ${c.done ? '<b>¡completada!</b>' : `<small>${c.progress}/${c.goal}</small>`}</li>`).join('')}</ul>` : ''}
				${rep.records.length ? `<ul class="chl">${rep.records.map((t) => `<li>📈 Nuevo récord · ${t}</li>`).join('')}</ul>` : ''}
				<small class="muted">Siguiente nivel: ${fmtN(D.xp)} / ${fmtN(need)} XP</small>
			</div>`;
		}
		// Copa Trapo: dónde vas y qué has ganado.
		let cupBlock = '', nextCup = false;
		if (cupRep) {
			const D = Profile.data, rounds = C.Cup.Rounds;
			if (cupRep.state === 'next') nextCup = true;
			cupBlock = `<div class="cupres ${cupRep.state}">${cupRep.cup ? img(URL_CUP(cupRep.cup, 110), 'cupimg big') : ''}<div><h3>${cupRep.state === 'champion' ? '¡CAMPEÓN DE LA COPA!' : cupRep.state === 'out' ? 'Eliminado de la Copa' : '¡Pasas de ronda!'}</h3>
				<p>${cupRep.state === 'next' ? 'Siguiente: ' + rounds[D.cup.round].label + ' (rivales ' + C.Bots.LevelLabels[rounds[D.cup.round].level] + ')' : cupRep.cup ? CUPS[cupRep.cup].label + ' · ' + coinIco() + ' ' + cupRep.rewards.retales + ' ' + gemIco() + ' ' + cupRep.rewards.gems : coinIco() + ' ' + cupRep.rewards.retales + ' por participar'}</p></div></div>`;
		}
		const winTrophy = !r.watch && r.outcome === 'win' && !cupRep ? img(URL_CUP('oro', 96), 'cupimg hero') : '';
		const moments = !r.watch && this.lastMoments && this.lastMoments.length ? `<div class="moments">${this.lastMoments.map((m) => `<span>${m.title}</span>`).join('')}</div>` : '';
		o.innerHTML = `<div class="panel results ${r.watch ? '' : r.outcome}">
			${winTrophy}<h2>${head}</h2>
			<div class="big"><span style="color:${C.Teams.A.dark}">${r.scoreA}</span> – <span style="color:${C.Teams.B.dark}">${r.scoreB}</span></div>
			<p class="mvp">⭐ ${T('mvp')}: <b>${r.mvp === r.me && !r.watch ? '¡Tú!' : this.nameOf(r.mvp)}</b> (${C.Teams[r.mvp.team].name})${r.comeback ? ' · ¡Remontada!' : ''}</p>
			${cupBlock}${moments}${prog}
			${r.watch ? '' : `<div class="don"><b>🧸 Don Relleno:</b> ${T(r.advice.key, r.advice.params)}</div>`}
			<details class="tbl"><summary>Estadísticas del partido</summary><div class="cols"><div>${table('A')}</div><div>${table('B')}</div></div></details>
			<div class="btns">${nextCup ? '<button id="again" class="goldbtn sm">▶ Siguiente ronda</button>' : cupRep ? '<button id="again" class="goldbtn sm">🏆 Ver la Copa</button>' : `<button id="again" class="goldbtn sm">🔁 ${T('revancha_si')}</button>`}${rep && (rep.items.length || (rep.chests && rep.chests.length)) ? '<button id="toLocker" class="ghost">🎁 Ver premios</button>' : ''}<button id="menu2" class="ghost">Menú</button></div>
		</div>`;
		const back = () => { this.overlay.hidden = true; this.hud.classList.remove('ended'); };
		$('#again').addEventListener('click', () => {
			Sound.click(); back();
			if (nextCup) { this.playCup(); return; }
			if (cupRep) { this.showMenu(); this.startSim(Object.assign({}, this.prefs, { watch: true }), true); this.showScreen('copa'); return; }
			this.startSim(Object.assign({}, this.opts, { watch: this.sim.opts.watch, ranked: this.opts.ranked, cup: false, level: this.opts.ranked ? rankedRivalLevel(Profile.data.ranked.points) : this.opts.level }), false);
		});
		$('#menu2').addEventListener('click', () => { Sound.click(); back(); this.showMenu(); this.startSim(Object.assign({}, this.prefs, { watch: true }), true); });
		const tl = $('#toLocker'); if (tl) tl.addEventListener('click', () => { Sound.click(); back(); const toChests = rep.chests && rep.chests.length && !rep.items.length; if (!toChests) this.lockerSlot = CATALOG_BY[rep.items[0]].slot; this.showMenu(); this.startSim(Object.assign({}, this.prefs, { watch: true }), true); this.showScreen(toChests ? 'cofres' : 'vestidor'); });
		if (rep && !rep.inactive) this.animateXP(rep);
	},
	// La barra de XP se llena (y da la vuelta en cada subida de nivel) con sonido de recompensa.
	animateXP(rep) {
		const fill = $('#xpFill'), lvN = $('#lvN');
		let level = rep.levelBefore, xp = rep.xpBefore, left = rep.xpSum;
		const stepMs = 16, rate = Math.max(8, rep.xpSum / 70);
		clearInterval(this.xpTimer);
		this.xpTimer = setInterval(() => {
			if (!fill.isConnected) { clearInterval(this.xpTimer); return; }
			const need = Profile.xpForLevel(level), add = Math.min(left, rate, need - xp);
			xp += add; left -= add;
			if (xp >= need - 1e-6 && level < Profile.data.level) { level++; xp = 0; lvN.textContent = level; lvN.parentElement.classList.remove('pop'); void lvN.offsetWidth; lvN.parentElement.classList.add('pop'); Sound.levelUp(); this.banner('⬆ ¡NIVEL ' + level + '!', 'Hay un cofre nuevo esperándote', '#7b4bb7', 2.2); }
			fill.style.width = (xp / Profile.xpForLevel(level)) * 100 + '%';
			if (left <= 0) { clearInterval(this.xpTimer); if (rep.items.length) Sound.unlock(); }
		}, stepMs);
		if (rep.retSum) setTimeout(() => Sound.coin(), 400);
	},

	// ── Guía de la primera partida ──────────────────────────────────────
	coachInit() {
		const c = Profile.data.coach, box = $('#coach');
		this.coachOn = !c.finished && !c.skipped && !(this.clean && this.clean()); // [U-13] con pantalla limpia, sin guía (está en ❓)
		box.hidden = !this.coachOn;
		if (this.coachOn) this.coachRender();
	},
	coachRender() {
		const c = Profile.data.coach, box = $('#coach'), touch = this.isTouch();
		const next = COACH_STEPS.find((s) => !c.done[s.id]);
		box.innerHTML = `<b>🎓 Primeros pasos <small>${Object.keys(c.done).length}/${COACH_STEPS.length}</small></b>${next ? `<p>${touch ? next.touch : next.text}</p>` : ''}<button id="coachSkip">Ya sé jugar</button>`;
		$('#coachSkip').addEventListener('click', () => { c.skipped = true; Profile.save(); box.hidden = true; this.coachOn = false; });
	},
	coachDone(id) {
		if (!this.coachOn || !this.sim || !this.sim.human || this.sim.human.botControl) return;
		const c = Profile.data.coach;
		if (c.done[id]) return;
		c.done[id] = true;
		Sound.coin();
		if (COACH_STEPS.every((s) => c.done[s.id])) {
			c.finished = true; this.coachOn = false; $('#coach').hidden = true;
			const out = [], items = [];
			Profile.unlockAch('primeros_pasos', out, items);
			this.banner('🎓 ¡Ya sabes jugar!', 'Medalla y regalo: ' + (items.length ? CATALOG_BY[items[0]].name : 'Primeros pasos'), BRAND.VerdeFieltro, 2.6);
			Sound.unlock();
		} else this.coachRender();
		Profile.save();
	},
	// ── Momentos (texto grande al marcar, parar o robar) ────────────────
	moment(m) {
		const e = $('#moment'); if (!e || (this.clean && this.clean())) return; // [U-13] los momentos se guardan para el resumen, sin cartel
		e.innerHTML = `<b>${m.title}</b>${m.sub ? `<small>${m.sub}</small>` : ''}`;
		e.className = 'tier' + (m.tier || 0); void e.offsetWidth; e.classList.add('show');
		clearTimeout(this.momentT); this.momentT = setTimeout(() => e.classList.remove('show'), 2200);
	},
	// ── Emote (tecla T / botón) ─────────────────────────────────────────
	sendEmote() {
		const me = this.sim && this.sim.human;
		if (!me || this.bg || performance.now() - (this.emoteAt || 0) < 1400) return;
		this.emoteAt = performance.now();
		const k = (LOOK[Profile.data.equip.emote] || LOOK.emo_gg).emote;
		this.view.showEmote(me, k); Sound.tone(700, 0.09, 'triangle', 0.07); Sound.tone(990, 0.12, 'triangle', 0.07, 0, 0.08);
	},
});
// Avatar (busto del personaje con su equipo) para el perfil y la tarjeta del inicio.
Snap.avatar = function (look) {
	const key = 'av|' + look.fig.id + '|' + JSON.stringify(look.equip) + '|' + look.number;
	if (this.cache[key]) return this.cache[key];
	this.init();
	if (!this.r) return null;
	const m = this.m; dressFigura(m, look);
	m.root.rotation.y = 0; poseRig(m, clipPose('A-01', 0.6));
	m.faceMat.map = faceTexture(m.baseFace, false, m.eyeColor); m.faceMat.needsUpdate = true; m.root.position.set(0, 0, 0);
	tickCosmetics(m, 0.6, 0.016, 0, null);
	this.cam.fov = 22; this.cam.updateProjectionMatrix(); this.cam.position.set(0, 5.5, -12.5); this.cam.lookAt(0, 5.15, 0);
	this.r.render(this.scene, this.cam);
	return (this.cache[key] = this.r.domElement.toDataURL('image/png'));
};
