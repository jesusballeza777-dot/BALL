// ═══════════════════════════════════════════════════════════════════════════
// Pantallas: inicio, preparar partida, vestidor, tienda de Retales, retos y medallas, perfil, ajustes y
// resultados con progresión. Móvil primero: el botón JUGAR siempre queda a la vista sin desplazarse.
// ═══════════════════════════════════════════════════════════════════════════
const STADIUM_ICON = { Playa: '🏖️', Nieve: '❄️', Tejado: '🌃', Luna: '🌙', Volcan: '🌋', Disco: '🪩' };
const fmtN = (n) => Math.round(n).toLocaleString('es-ES');
const LEVEL_HINT = { Pelusa: 'Rivales despistados', Boton: 'Rivales normales', Hilo: 'Rivales listos', Aguja: 'Rivales expertos' };

Object.assign(Game, {
	// ── Inicio ──────────────────────────────────────────────────────────
	showMenu() {
		this.bg = true; this.screen = 'home';
		this.hud.hidden = true; this.overlay.hidden = true; this.touchUI.hidden = true;
		this.menu.hidden = false;
		Music.play('menu');
		const D = Profile.data, P = this.prefs;
		const need = this.xpNeed(), pct = Math.min(100, (D.xp / need) * 100);
		const title = CATALOG_BY[D.equip.titulo] ? CATALOG_BY[D.equip.titulo].name : '';
		const rk = Profile.rankedUnlocked();
		const newCount = Object.keys(D.newItems).length;
		const chal = D.challenges.reserve;
		const medals = Object.keys(D.ach).length;
		this.menu.innerHTML = `
		<div class="home">
			<header class="hero">
				<div class="logo sm" aria-label="TRAPOBALL"><span>TRAPO</span><span>BALL</span></div>
				<p class="slogan">Soy un muñeco torpe, pero con mi equipo hacemos la jugada imposible.</p>
			</header>
			<button class="pcard" id="pcard" aria-label="Ver tu perfil">
				<span class="lvl"><small>NIVEL</small><b>${D.level}</b></span>
				<span class="pinfo"><b>Tú${title ? ` · <em>${title}</em>` : ''}</b>
					<span class="xpbar"><i style="width:${pct}%"></i></span>
					<small>${fmtN(D.xp)} / ${fmtN(need)} XP · ${D.wins} victorias${rk ? ' · 🏅 ' + rankLabel(D.ranked.points) : ''}</small></span>
				<span class="coins" title="Retales: moneda que solo se gana jugando">🧵 <b>${fmtN(D.retales)}</b></span>
			</button>
			<div class="playbox">
				<button id="play" class="primary huge">▶ JUGAR</button>
				<button class="setup" id="setup" aria-label="Cambiar estadio, posición y rivales">
					<span>${STADIUM_ICON[P.stadium] || ''} ${STADIUM_LABEL[P.stadium] || P.stadium}</span><span>${POS_ICON[P.role]} ${posLabel(P.role)}</span><span>🤖 ${C.Bots.LevelLabels[P.level]}</span><span>${P.length === 'Corta' ? '⏱ 2×1:00' : '⏱ 2×2:30'}</span><b>Cambiar ✎</b>
				</button>
				<button class="ranked${rk ? '' : ' lock'}" id="ranked">${rk
					? `🏅 <b>Ranked</b> · ${rankLabel(D.ranked.points)} · ${rankOf(D.ranked.points).pl} PL <small>Rivales: ${C.Bots.LevelLabels[rankedRivalLevel(D.ranked.points)]}</small>`
					: `🔒 <b>Ranked</b> <small>Nivel ${Math.min(D.level, LG.RankedMinLevel)}/${LG.RankedMinLevel} · Partidos ${Math.min(D.matches, LG.RankedMinMatches)}/${LG.RankedMinMatches}</small>`}</button>
			</div>
			<div class="tiles">
				<button class="tile" data-go="vestidor"><b>👕</b><span>Vestidor</span>${newCount ? `<i class="badge">${newCount}</i>` : ''}</button>
				<button class="tile" data-go="tienda"><b>🧵</b><span>Tienda</span></button>
				<button class="tile" data-go="retos"><b>🎯</b><span>Retos y medallas</span>${chal.length ? `<i class="badge">${chal.length}</i>` : ''}</button>
				<button class="tile" data-go="perfil"><b>📊</b><span>Perfil</span></button>
				<button class="tile" data-go="ajustes"><b>⚙️</b><span>Ajustes</span></button>
				<button class="tile" data-go="mirar"><b>👁</b><span>Mirar partido</span></button>
			</div>
			<section class="daily"><h3>Retos guardados <small>(${chal.length}/${CH.ReserveMax} · no caducan)</small></h3>
				${chal.length ? chal.slice(0, 3).map((r) => this.challengeRow(r)).join('') : '<p class="muted">Mañana llega un reto nuevo. Mientras, ¡a por medallas!</p>'}
				<p class="muted">🏅 ${medals}/${ACHIEVEMENTS.length} medallas</p>
			</section>
			<footer class="foot"><p><b>PC:</b> WASD mover · Shift sprint · <b>Espacio</b> disparar (mantén = más fuerte) · <b>E</b> pasar / ¡Pásamela! · <b>F</b> placaje · <b>Q</b> habilidad · <b>R</b> aventar · <b>V</b> saltar · H ayuda.</p>
			<p class="note">Vista previa en el navegador con los valores de Config v${C.VERSION} del juego de Roblox. Tu progreso se guarda en este navegador. Todo lo que se desbloquea es estético: nada da ventaja en el campo.</p></footer>
		</div>`;
		const go = (fn) => () => { Sound.init(); Sound.click(); fn(); };
		$('#play').addEventListener('click', go(() => this.play(false)));
		$('#ranked').addEventListener('click', go(() => { if (rk) this.play(true); else this.toast('Ranked se abre en el nivel ' + LG.RankedMinLevel + ' con ' + LG.RankedMinMatches + ' partidos jugados.'); }));
		$('#setup').addEventListener('click', go(() => this.showScreen('partida')));
		$('#pcard').addEventListener('click', go(() => this.showScreen('perfil')));
		this.menu.querySelectorAll('.tile').forEach((b) => b.addEventListener('click', go(() => {
			const g = b.dataset.go;
			if (g === 'mirar') { this.prefs.watch = true; this.startSim(Object.assign({}, this.prefs, { watch: true }), false); $('#gl').focus(); }
			else this.showScreen(g);
		})));
	},
	xpNeed() { return Profile.xpForLevel(Profile.data.level); },
	toast(text) { let t = $('#toast'); if (!t) { t = el('div'); t.id = 'toast'; $('#app').appendChild(t); } t.textContent = text; t.classList.remove('show'); void t.offsetWidth; t.classList.add('show'); clearTimeout(this.toastT); this.toastT = setTimeout(() => t.classList.remove('show'), 2600); },
	challengeRow(r) {
		const def = CH_BY[r.id]; if (!def) return '';
		return `<div class="crow"><span>${def.text}</span><span class="cbar"><i style="width:${(r.progress / def.goal) * 100}%"></i></span><small>${r.progress}/${def.goal} · +${CH.XP} XP · 🧵${CH.Retales}</small></div>`;
	},
	play(ranked) {
		this.prefs.watch = false; this.savePrefs();
		const o = Object.assign({}, this.prefs, { watch: false, ranked: !!ranked });
		if (ranked) o.level = rankedRivalLevel(Profile.data.ranked.points);
		this.startSim(o, false);
		$('#gl').focus();
	},

	// ── Pantallas secundarias ───────────────────────────────────────────
	showScreen(name) {
		this.screen = name;
		const titles = { partida: 'Preparar partida', vestidor: 'Vestidor', tienda: 'Tienda de Retales', retos: 'Retos y medallas', perfil: 'Tu perfil', ajustes: 'Ajustes' };
		this.menu.innerHTML = `<div class="screen s-${name}"><header class="bar"><button class="back" id="back">⟵ Volver</button><h2>${titles[name]}</h2><span class="coins">🧵 <b id="ret">${fmtN(Profile.data.retales)}</b></span></header><div class="body" id="sbody"></div></div>`;
		$('#back').addEventListener('click', () => { Sound.click(); this.showMenu(); });
		this['scr_' + name]($('#sbody'));
	},
	scr_partida(root) {
		const P = this.prefs;
		const chip = (grp, val, label, sub, extra) => `<button class="chip${P[grp] === val ? ' on' : ''}" data-grp="${grp}" data-val="${val}"><b>${label}</b>${sub ? `<small>${sub}</small>` : ''}${extra || ''}</button>`;
		root.innerHTML = `
			<section><h3>Estadio</h3><div class="chips">${C.Stadiums.Order.map((s) => chip('stadium', s, (STADIUM_ICON[s] || '') + ' ' + (STADIUM_LABEL[s] || s), C.Stadiums[s].concept)).join('')}</div></section>
			<section><h3>Tu posición</h3><div class="chips">${ARC.Positions.Order.map((r) => chip('role', r, POS_ICON[r] + ' ' + posLabel(r), ABILITY_ICON[ARC.Positions[r].ability] + ' ' + ARC.Positions[r].desc, Profile.data.positions[r] ? '' : '<i class="newtag">sin estrenar</i>')).join('')}</div></section>
			<section><h3>Rivales</h3><div class="chips">${C.Bots.LevelOrder.map((l) => chip('level', l, C.Bots.LevelLabels[l], LEVEL_HINT[l])).join('')}</div><p class="muted">Tus compañeros bots juegan siempre a nivel Botón: el nivel elegido cambia de verdad la dificultad.</p></section>
			<section><h3>Campo y duración</h3><div class="chips">
				${chip('field', 'Reglamentario', 'Reglamentario', F.Length + ' × ' + F.Width + ' studs · más goles')}
				${chip('field', 'Grande', 'Grande', F.Length * 2 + ' × ' + F.Width * 2 + ' · recomendado')}
				${chip('field', 'Gigante', 'Gigante', F.Length * 4 + ' × ' + F.Width * 4 + ' · mucho espacio')}
				${chip('length', 'Completa', 'Completa', '2 × 2:30 (reglas reales)')}
				${chip('length', 'Corta', 'Corta', '2 × 1:00')}
			</div></section>
			<div class="cta"><button id="go" class="primary">▶ JUGAR</button></div>`;
		root.querySelectorAll('.chip').forEach((b) => b.addEventListener('click', () => {
			Sound.init(); Sound.click();
			this.prefs[b.dataset.grp] = b.dataset.val; this.savePrefs();
			if (b.dataset.grp === 'stadium' || b.dataset.grp === 'field') this.startSim(Object.assign({}, this.prefs, { watch: true }), true);
			const y = root.scrollTop; this.scr_partida(root); root.scrollTop = y;
		}));
		$('#go').addEventListener('click', () => { Sound.click(); this.play(false); });
	},
	itemCard(x, mode) {
		const D = Profile.data, own = Profile.owns(x.id), eq = D.equip[x.slot] === x.id, R = RARITY[x.rarity], price = retalesPrice(x);
		let foot = '';
		if (mode === 'shop') foot = own ? '<span class="owned">✔ Tuyo</span>' : x.acq.kind === 'retales' ? `<button class="buy" data-buy="${x.id}" ${D.retales < price ? 'disabled' : ''}>🧵 ${fmtN(price)}</button>${D.retales < price ? `<small>Te faltan ${fmtN(price - D.retales)}</small>` : ''}` : `<small>${acqText(x)}</small>`;
		else foot = own ? (eq ? '<span class="owned">✔ Puesto</span>' : '<span class="tap">Tocar para ponértelo</span>') : `<small>🔒 ${acqText(x)}</small>`;
		return `<button class="item${own ? '' : ' locked'}${eq ? ' eq' : ''}" data-id="${x.id}" style="--rc:${R.color}">${D.newItems[x.id] ? '<i class="newtag">nuevo</i>' : ''}<b>${x.name}</b><em>${R.label}</em><small class="ds">${x.design}</small>${foot}</button>`;
	},
	scr_vestidor(root) {
		const slot = this.lockerSlot || 'cuerpo';
		root.innerHTML = `<div class="locker"><div class="stage" id="stage"><button class="secondary sm" id="cel">🎉 Probar celebración</button></div>
			<div class="side"><div class="slots">${SLOTS.map((s) => `<button class="slot${s.id === slot ? ' on' : ''}" data-s="${s.id}">${s.icon}<span>${s.label}</span></button>`).join('')}</div>
			<div class="items" id="items">${CATALOG.filter((x) => x.slot === slot).map((x) => this.itemCard(x, 'locker')).join('')}</div>
			<p class="muted">Todo es estético: ningún artículo cambia tu velocidad, tu tamaño de choque ni tu fuerza. Los colores del equipo (pecho, manoplas y aro) siempre se ven.</p></div></div>`;
		Mannequin.mount($('#stage'));
		$('#cel').addEventListener('click', () => { Sound.goal(); Mannequin.celebrate(); });
		root.querySelectorAll('.slot').forEach((b) => b.addEventListener('click', () => { Sound.click(); this.lockerSlot = b.dataset.s; this.scr_vestidor(root); }));
		root.querySelectorAll('.item').forEach((b) => b.addEventListener('click', () => {
			const x = CATALOG_BY[b.dataset.id];
			if (!Profile.owns(x.id)) { Sound.tick(); this.toast('🔒 ' + acqText(x)); return; }
			const cur = Profile.data.equip[x.slot];
			const optional = !['cuerpo', 'rostro', 'titulo', 'celebracion'].includes(x.slot);
			Profile.equip(x.slot, cur === x.id && optional ? null : x.id);
			Sound.unlock(); Mannequin.dress(Profile.data.equip);
			if (x.slot === 'celebracion') Mannequin.celebrate();
			this.scr_vestidor(root);
		}));
	},
	scr_tienda(root) {
		const sell = CATALOG.filter((x) => x.acq.kind === 'retales'), robux = CATALOG.filter((x) => x.acq.kind === 'roblox');
		root.innerHTML = `<p class="lead">Los <b>Retales 🧵</b> se ganan jugando: ${RET.PerMatch} por partido (+${RET.WinBonus} si ganas), ${CH.Retales} por reto y ${TR.Bronce}–${TR.Oro} por medalla. Nunca se compran con dinero.</p>
			<div class="items grid">${sell.map((x) => this.itemCard(x, 'shop')).join('')}</div>
			<h3 class="sub">En el juego de Roblox (compra opcional, solo estética)</h3>
			<div class="items grid">${robux.map((x) => this.itemCard(x, 'shop')).join('')}</div>`;
		root.querySelectorAll('[data-buy]').forEach((b) => b.addEventListener('click', (e) => {
			e.stopPropagation();
			const x = CATALOG_BY[b.dataset.buy];
			if (Profile.buy(x.id)) { Sound.coin(); Sound.unlock(); this.toast('¡' + x.name + ' es tuyo! Póntelo en el Vestidor.'); this.showScreen('tienda'); } else Sound.tick();
		}));
	},
	scr_retos(root) {
		const D = Profile.data, can = Profile.canReroll();
		root.innerHTML = `<section><h3>Retos guardados (${D.challenges.reserve.length}/${CH.ReserveMax})</h3>
			<p class="muted">Llega uno nuevo cada día y se guardan hasta ${CH.ReserveMax}: no caducan, no hace falta jugar a diario. Cada uno da +${CH.XP} XP y 🧵 ${CH.Retales}.</p>
			${D.challenges.reserve.map((r, i) => `<div class="crow big">${this.challengeRow(r)}<button class="reroll" data-i="${i}" ${can ? '' : 'disabled'}>🔄 Cambiar</button></div>`).join('') || '<p class="muted">No tienes retos guardados ahora mismo.</p>'}
			${can ? '' : '<p class="muted">Ya cambiaste un reto hoy (1 cambio al día).</p>'}</section>
			<section><h3>Medallas (${Object.keys(D.ach).length}/${ACHIEVEMENTS.length})</h3><div class="medals">
			${ACHIEVEMENTS.map((a) => { const got = D.ach[a.id], items = CATALOG.filter((x) => x.acq.kind === 'logro' && x.acq.value === a.id); return `<div class="medal${got ? ' got' : ''}"><b>${a.icon}</b><span><strong>${a.name}</strong><small>${a.desc}</small><em>🧵 ${a.retales}${items.length ? ' · 🎁 ' + items.map((x) => x.name).join(', ') : ''}</em></span></div>`; }).join('')}
			</div></section>`;
		root.querySelectorAll('.reroll').forEach((b) => b.addEventListener('click', () => { if (Profile.reroll(+b.dataset.i)) { Sound.swoosh(); this.scr_retos(root); } }));
	},
	scr_perfil(root) {
		const D = Profile.data, T = D.totals, R = D.records, wr = D.matches ? Math.round((D.wins / D.matches) * 100) : 0;
		const stat = (v, l) => `<div class="st"><b>${v}</b><small>${l}</small></div>`;
		root.innerHTML = `<div class="stats">${stat(D.level, 'nivel')}${stat(fmtN(D.totalXP), 'XP total')}${stat(D.matches, 'partidos')}${stat(wr + ' %', 'victorias')}${stat(D.bestStreak, 'mejor racha')}${stat(T.goals, 'goles')}${stat(T.passes, 'pases')}${stat(T.tackles, 'placajes')}${stat(T.saves, 'paradas')}${stat(T.abilities, 'habilidades')}${stat(T.mvps, 'veces MVP')}${stat(D.ranked.matches ? rankLabel(D.ranked.points) : '—', 'Ranked')}</div>
			<section><h3>Récords</h3><ul class="recs">
				<li>⚽ Más goles en un partido: <b>${R.goalsMatch}</b></li><li>📏 Gol más lejano: <b>${R.longGoal ? R.longGoal + ' studs' : '—'}</b></li>
				<li>⚡ Gol más rápido tras un saque: <b>${R.fastGoal !== null ? R.fastGoal.toFixed(1) + ' s' : '—'}</b></li><li>💥 Tiro más fuerte: <b>${R.hardShot ? R.hardShot + ' studs/s' : '—'}</b></li><li>🏆 Mayor goleada: <b>${R.bigWin ? '+' + R.bigWin : '—'}</b></li></ul></section>
			<section><h3>Posiciones</h3><div class="chips">${ARC.Positions.Order.map((r) => `<span class="pill">${POS_ICON[r]} ${posLabel(r)} · ${D.positions[r] || 0}</span>`).join('')}</div></section>
			<section><h3>Últimos partidos</h3>${D.history.length ? `<ul class="hist">${D.history.map((h) => `<li class="${h.outcome}"><b>${h.outcome === 'win' ? 'V' : h.outcome === 'loss' ? 'D' : 'E'}</b> ${h.score} · ${STADIUM_ICON[h.stadium] || ''} ${STADIUM_LABEL[h.stadium] || h.stadium} · ${POS_ICON[h.role] || ''} ${posLabel(h.role)}${h.ranked ? ' · 🏅' : ''} · ${h.inactive ? 'sin recompensa' : '+' + h.xp + ' XP'}</li>`).join('')}</ul>` : '<p class="muted">Aún no has jugado.</p>'}</section>
			<p class="danger"><button id="reset" class="secondary sm">Borrar progreso de este navegador</button></p>`;
		$('#reset').addEventListener('click', () => { if (window.confirm('¿Borrar todo tu progreso guardado en este navegador?')) { Profile.reset(); this.applySettings(); this.showMenu(); } });
	},
	scr_ajustes(root) {
		const S = Profile.data.settings, P = this.prefs;
		const slider = (k, l) => `<label class="sl"><span>${l}</span><input type="range" min="0" max="100" value="${Math.round(S[k] * 100)}" data-k="${k}"><b>${Math.round(S[k] * 100)}</b></label>`;
		const tog = (k, l, d, on) => `<button class="chip${on ? ' on' : ''}" data-t="${k}"><b>${l}</b><small>${d}</small></button>`;
		root.innerHTML = `<section><h3>Sonido</h3>${slider('master', 'General')}${slider('music', 'Música')}${slider('sfx', 'Efectos')}${slider('voices', 'Comentaristas')}
			<div class="chips">${tog('sound', 'Sonido', P.sound ? 'Activado' : 'Silenciado', P.sound)}</div></section>
			<section><h3>Juego</h3><div class="chips">
				${tog('autoGrab', 'Agarre automático', 'Agarras el balón al acercarte', P.autoGrab)}
				${tog('sticky', 'Agarre fijo', 'Un toque agarra, otro suelta', P.sticky)}
			</div></section>
			<section><h3>Accesibilidad</h3><div class="chips">
				${tog('legible', 'Alta legibilidad', 'Contorno del color del equipo en cada Blandito', S.legible)}
				${tog('reduceMotion', 'Reducir movimiento', 'Sin temblor de cámara ni cámara de gol', S.reduceMotion)}
			</div></section>`;
		root.querySelectorAll('input[type=range]').forEach((r) => r.addEventListener('input', () => { S[r.dataset.k] = r.value / 100; r.nextElementSibling.textContent = r.value; this.applySettings(); Profile.save(); }));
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
		let rep = null;
		if (!r.watch && this.tracker) { rep = Profile.applyMatch(this.tracker.summary()); this.tracker = null; }
		Music.stop();
		if (!r.watch) { if (r.outcome === 'win') Sound.victory(); else if (r.outcome === 'loss') Sound.defeat(); }
		this.showResults(r, rep);
	},
	showResults(r, rep) {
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
			const lines = (arr, unit) => arr.map((x) => `<li><span>${x[0]}</span><b>+${fmtN(x[1])} ${unit}</b></li>`).join('');
			prog = `<div class="prog">
				<div class="lvlrow"><span class="lvl"><small>NIVEL</small><b id="lvN">${rep.levelBefore}</b></span><span class="xpbar big"><i id="xpFill" style="width:${(rep.xpBefore / Profile.xpForLevel(rep.levelBefore)) * 100}%"></i></span><span class="xpnum" id="xpNum">+${fmtN(rep.xpSum)} XP</span></div>
				<div class="earn"><ul>${lines(rep.xp, 'XP')}</ul><ul>${lines(rep.retales, '🧵')}${rep.ach.map((id) => `<li><span>Medalla: ${ACH_BY[id].name}</span><b>+${ACH_BY[id].retales} 🧵</b></li>`).join('')}</ul></div>
				${rep.ranked ? `<div class="rank ${rep.ranked.delta >= 0 ? 'up' : 'down'}">🏅 Ranked: ${rep.ranked.delta >= 0 ? '+' : ''}${rep.ranked.delta} PL · ${rankLabel(rep.ranked.after)} (${rankOf(rep.ranked.after).pl} PL)${rep.ranked.up ? ' · ¡ASCIENDES!' : ''}</div>` : ''}
				${rep.ach.length ? `<div class="unl">${rep.ach.map((id) => `<span class="medal got sm"><b>${ACH_BY[id].icon}</b>${ACH_BY[id].name}</span>`).join('')}</div>` : ''}
				${rep.items.length ? `<div class="unl">${rep.items.map((id) => `<span class="newitem" style="--rc:${RARITY[CATALOG_BY[id].rarity].color}">🎁 ${CATALOG_BY[id].name}</span>`).join('')}</div>` : ''}
				${rep.challenges.length ? `<ul class="chl">${rep.challenges.map((c) => `<li>${c.done ? '✅' : '🎯'} ${c.text} ${c.done ? '<b>¡completado!</b>' : `<small>${c.progress}/${c.goal}</small>`}</li>`).join('')}</ul>` : ''}
				${rep.records.length ? `<ul class="chl">${rep.records.map((t) => `<li>📈 Nuevo récord · ${t}</li>`).join('')}</ul>` : ''}
				<small class="muted">Siguiente nivel: ${fmtN(D.xp)} / ${fmtN(need)} XP</small>
			</div>`;
		}
		const moments = !r.watch && this.lastMoments && this.lastMoments.length ? `<div class="moments">${this.lastMoments.map((m) => `<span>${m.title}</span>`).join('')}</div>` : '';
		o.innerHTML = `<div class="panel results ${r.watch ? '' : r.outcome}">
			<h2>${head}</h2>
			<div class="big"><span style="color:${C.Teams.A.color}">${r.scoreA}</span> – <span style="color:${C.Teams.B.color}">${r.scoreB}</span></div>
			<p class="mvp">⭐ ${T('mvp')}: <b>${r.mvp === r.me && !r.watch ? '¡Tú!' : this.nameOf(r.mvp)}</b> (${C.Teams[r.mvp.team].name})${r.comeback ? ' · ¡Remontada!' : ''}</p>
			${moments}${prog}
			${r.watch ? '' : `<div class="don"><b>🧸 Don Relleno:</b> ${T(r.advice.key, r.advice.params)}</div>`}
			<details class="tbl"><summary>Estadísticas del partido</summary><div class="cols"><div>${table('A')}</div><div>${table('B')}</div></div></details>
			<div class="btns"><button id="again" class="primary">🔁 ${T('revancha_si')}</button>${rep && rep.items.length ? '<button id="toLocker" class="secondary">👕 Vestidor</button>' : ''}<button id="menu2" class="secondary">Menú</button></div>
		</div>`;
		const back = () => { this.overlay.hidden = true; this.hud.classList.remove('ended'); };
		$('#again').addEventListener('click', () => { Sound.click(); back(); this.startSim(Object.assign({}, this.opts, { watch: this.sim.opts.watch, ranked: this.opts.ranked, level: this.opts.ranked ? rankedRivalLevel(Profile.data.ranked.points) : this.opts.level }), false); });
		$('#menu2').addEventListener('click', () => { Sound.click(); back(); this.showMenu(); this.startSim(Object.assign({}, this.prefs, { watch: true }), true); });
		const tl = $('#toLocker'); if (tl) tl.addEventListener('click', () => { Sound.click(); back(); this.lockerSlot = CATALOG_BY[rep.items[0]].slot; this.showMenu(); this.startSim(Object.assign({}, this.prefs, { watch: true }), true); this.showScreen('vestidor'); });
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
			if (xp >= need - 1e-6 && level < Profile.data.level) { level++; xp = 0; lvN.textContent = level; lvN.parentElement.classList.remove('pop'); void lvN.offsetWidth; lvN.parentElement.classList.add('pop'); Sound.levelUp(); this.banner('⬆ ¡NIVEL ' + level + '!', 'Mira el Vestidor por si hay algo nuevo', '#7b4bb7', 2.2); }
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
});
