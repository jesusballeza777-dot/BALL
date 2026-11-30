// ═══════════════════════════════════════════════════════════════════════════
// Pantallas [U-08] (estilo neón del tablero «Proyecto Alejandría»): inicio con escaparate 3D, preparar partida,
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
	stopShow() { if (this.sc) { this.sc.dispose(); this.sc = null; } },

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
				<div class="brand"><img src="${URL_LOGO(120)}" alt=""><div class="logo2"><span>TRAPO</span><span>BALL</span></div></div>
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
			look.fig = FIGS[id]; look.equip.personaje = 'fig_' + id; look.equip.cabeza = r() < 0.75 ? pick(heads) : null; look.equip.espalda = r() < 0.4 ? pick(wings) : null; look.equip.aura = r() < 0.4 ? pick(auras) : null; look.equip.gafas = r() < 0.3 ? 'acc_gafas_de_sol' : null; look.number = [7, 9, 11, 8][i % 4]; look.club = 'TRAPO';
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
		const chip = (grp, val, label, sub, extra) => `<button class="chip${P[grp] === val ? ' on' : ''}" data-grp="${grp}" data-val="${val}"><b>${label}</b>${sub ? `<small>${sub}</small>` : ''}${extra || ''}</button>`;
		root.innerHTML = `
			<section><h3>Estadio</h3><div class="chips">${C.Stadiums.Order.map((s) => chip('stadium', s, (STADIUM_ICON[s] || '') + ' ' + (STADIUM_LABEL[s] || s), C.Stadiums[s].concept)).join('')}</div></section>
			<section><h3>Tu posición</h3><div class="chips">${ARC.Positions.Order.map((r) => chip('role', r, POS_ICON[r] + ' ' + posLabel(r), ARC.Positions[r].desc, (Profile.data.positions[r] ? '' : '<i class="newtag">sin estrenar</i>') + this.abilityStrip(r))).join('')}</div>
				<p class="muted">Cada posición tiene 4 habilidades: la primera desde el principio y las otras 3 se desbloquean jugando partidos en esa posición (${ARC.AbilityUnlock.slice(1).join(', ')} partidos).</p></section>
			<section><h3>Rivales</h3><div class="chips">${C.Bots.LevelOrder.map((l) => chip('level', l, C.Bots.LevelLabels[l], LEVEL_HINT[l])).join('')}</div><p class="muted">Tus compañeros bots juegan siempre a nivel Botón: el nivel elegido cambia de verdad la dificultad.</p></section>
			<section><h3>Duración</h3><p class="muted">Campo grande de ${F.Length * F.PlayScale} × ${F.Width * F.PlayScale} studs con porterías de ${F.GoalWidth} × ${F.GoalHeight}, paredes de cristal, cañones, setas y placas de turbo.</p><div class="chips">
				${chip('length', 'Completa', 'Completa', '2 × 2:30 (reglas reales)')}
				${chip('length', 'Corta', 'Corta', '2 × 1:00')}
			</div></section>
			<div class="cta"><button id="go" class="goldbtn sm">▶ JUGAR</button></div>`;
		root.querySelectorAll('.chip').forEach((b) => b.addEventListener('click', () => {
			Sound.init(); Sound.click();
			this.prefs[b.dataset.grp] = b.dataset.val; this.savePrefs();
			if (b.dataset.grp === 'stadium') this.startSim(Object.assign({}, this.prefs, { watch: true }), true);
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
		const owned = ROSTER.filter((f) => Profile.owns('fig_' + f[0])).length;
		root.innerHTML = `<div class="locker"><div class="lstage"><div class="stage" id="stage"></div>
			<div class="stageBar"><button class="mini" id="cel">🎉 Celebración</button><span class="dorsal"><button class="mini" id="dm">−</button><b id="dn">${D.dorsal}</b><button class="mini" id="dp">+</button><small>dorsal</small></span></div>
			<p class="figName"><b>${figOf(D.equip.personaje).name}</b> · ${figOf(D.equip.personaje).design}</p></div>
			<div class="side"><div class="tabs">${LOCKER_TABS.map((t) => `<button class="tabb${t.id === tab.id ? ' on' : ''}" data-t="${t.id}"><span>${t.icon}</span>${t.label}</button>`).join('')}</div>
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
		const table = (team) => `<h4 style="color:${C.Teams[team].color}">${C.Teams[team].name}</h4><table><thead><tr><th></th><th>${T('goles')}</th><th>${T('placajes')}</th><th>${T('pases')}</th><th>Paradas</th><th>${T('faltas')}</th></tr></thead><tbody>${r.rows.filter((x) => x.team === team).map(row).join('')}</tbody></table>`;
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
			<div class="big"><span style="color:${C.Teams.A.color}">${r.scoreA}</span> – <span style="color:${C.Teams.B.color}">${r.scoreB}</span></div>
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
		this.coachOn = !c.finished && !c.skipped;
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
		const e = $('#moment'); if (!e) return;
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
