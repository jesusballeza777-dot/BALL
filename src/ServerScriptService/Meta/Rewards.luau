--[[
	Rewards — progresión tras cada partido (DOC 06 §6.6 ProgressionService y MatchReporter; DOC 07 §7.5–7.7;
	DOC 04 §4.12; DOC 03 §3.5, Vol. II).

	· XP: 100 + 40 por victoria + 10 por técnica (máx. 30) + 20 al MVP; curva 400 + 40 × (n − 1); desde el 50,
	  puntadas de veterano. Desbloqueos por nivel (§7.6). Nada exige jugar a diario.
	· Retales: 10 por partido (+5 si ganas), 50 por reto, 50/100/200 por técnica en Bronce/Plata/Oro.
	· Retos acumulables (§7.7): uno al día hasta 7; 300 XP y 50 Retales; los de victoria no cuentan contra bots.
	· Pase T1: la XP de la cuenta llena el pase (40 × 600 XP).
	· Liga (MMR Elo + PL visibles); liga de clubes (10/15 puntos, máx. 150 por semana).
	· MatchReporter: los resultados se escriben una sola vez por partido y jugador (reintentos sin duplicar).
	· Consejo de Don Relleno basado en datos del partido.
]]

local Rewards = {}

local ctx, Config, Progression, LeagueLogic, MasteryLogic, Catalog, Scoring, AdsPolicy, ChallengeLogic
local UnlockRules

function Rewards.init(c)
	ctx = c
	Config = c.Config
	Progression = require(c.Shared.Logic.Progression)
	LeagueLogic = require(c.Shared.Logic.LeagueLogic)
	MasteryLogic = require(c.Shared.Logic.MasteryLogic)
	UnlockRules = require(c.Shared.Logic.UnlockRules)
	Catalog = require(c.Shared.CatalogDefinitions)
	Scoring = require(c.Shared.Logic.Scoring)
	AdsPolicy = require(c.Shared.Logic.AdsPolicy)
	ChallengeLogic = require(c.Shared.Logic.ChallengeLogic)

	-- R-16 ChallengeReroll: cambiar un reto al día por otro.
	c.Requests.register("challengeReroll", function(player, challengeId)
		local d = ctx.PlayerData.get(player)
		if not d or type(challengeId) ~= "string" then
			return c.Requests.fail("datos")
		end
		local nextState, ok, why = ChallengeLogic.reroll(d.challenges, player.UserId, challengeId, os.time(), Config)
		if not ok then
			return c.Requests.fail(why or "no")
		end
		ctx.PlayerData.update(player, function(dd)
			dd.challenges = nextState
		end)
		return c.Requests.ok(nextState)
	end, "ChallengeReroll")

	-- Maestría en tiempo real.
	c.Bus.on("Technique", function(e)
		local actor = e.actor
		-- [Vol. III §2.20] Solo las técnicas que cuentan (modo válido y 10 s desde la anterior; Physics/Techniques).
		if not actor or not actor.player or not actor.match or not e.counts then
			return
		end
		actor.stats.techniques = (actor.stats.techniques or 0) + 1
		Rewards.recordTechnique(actor.player, e.technique, actor.match.ranked)
	end)
	c.Bus.on("Technique", function(e)
		if e.technique == "Rescate" and e.actor and e.counts then
			e.actor.stats.rescues = (e.actor.stats.rescues or 0) + 1
		end
	end)

	-- Al cargar: temporada nueva, objetos pendientes, logros de club.
	c.PlayerData.Loaded:Connect(function(player)
		Rewards.onLogin(player)
	end)
end

function Rewards.recordTechnique(player: Player, technique: string, ranked: boolean)
	local promoted
	ctx.PlayerData.update(player, function(d)
		local rec, up = MasteryLogic.recordUse(d.techniques[technique], ranked, Config)
		d.techniques[technique] = rec
		promoted = up
	end)
	if promoted then
		local ach = MasteryLogic.achievementId(technique, promoted)
		Rewards.unlockAchievement(player, ach)
		if promoted == "Oro" then
			ctx.Cosmetics.grantBadge(player, "parche_" .. technique) -- DOC 12 §12.3 parche exclusivo
		end
		-- DOC 07 §7.5: Retales por técnica en Bronce / Plata / Oro.
		local retales = Progression.techniqueRetales(promoted, Config)
		ctx.PlayerData.update(player, function(d)
			d.retales += retales
		end)
		ctx.Requests.notify(player, "techniqueTier", { technique = technique, tier = promoted, retales = retales })
		-- [§5.16] N-17: «¡{técnica} en {nivel}! Tienes algo nuevo en el vestidor.»
		ctx.Requests.notice(player, "N-17", { tecnica = MasteryLogic.Labels[technique] or technique, nivel = promoted })
		ctx.Telemetry.event(player, "technique_tier", { technique = technique, tier = promoted })
	end
end

-- Logro (idempotente): concede los artículos, insignias y títulos que dependen de él.
function Rewards.unlockAchievement(player: Player, id: string)
	local new = false
	ctx.PlayerData.update(player, function(d)
		if not d.achievements[id] then
			d.achievements[id] = os.time()
			new = true
		end
	end)
	if new then
		Rewards.grantEarned(player)
		for _, b in Catalog.Badges do
			if b.source == id then
				ctx.Cosmetics.grantBadge(player, b.id)
			end
		end
		for _, t in Catalog.Titles do
			if t.source == id then
				Rewards.grantTitle(player, t.id)
			end
		end
	end
	return new
end
Rewards.grantAchievement = Rewards.unlockAchievement

-- Títulos (DOC 12 §12.17): se ganan, nunca se compran.
function Rewards.grantTitle(player: Player, titleId: string)
	if not Catalog.TitlesById[titleId] then
		return false
	end
	local added = false
	ctx.PlayerData.update(player, function(d)
		if not table.find(d.titles.owned, titleId) then
			table.insert(d.titles.owned, titleId)
			added = true
			d.titles.equipped = d.titles.equipped or titleId
		end
	end)
	if added then
		ctx.Requests.notify(player, "newTitle", { titleId = titleId })
	end
	return added
end

-- Concede todos los artículos que el progreso ya ha ganado.
function Rewards.grantEarned(player: Player): { string }
	local d = ctx.PlayerData.get(player)
	if not d then
		return {}
	end
	local events = {}
	if (d.stats.eventMatches_Nieve or 0) >= 3 then
		events.Nieve = true
	end
	local ctxP = {
		level = d.level,
		stats = d.stats,
		achievements = d.achievements,
		inClub = d.club ~= nil,
		tutorialDone = d.tutorial.completed and not d.tutorial.skipped,
		events = events,
	}
	local earned = Progression.earnedItems(ctxP, d.cosmetics.owned)
	for _, id in earned do
		ctx.Cosmetics.grant(player, id, "progreso")
	end
	for _, titleId in Progression.levelTitles(d.level, Config) do
		Rewards.grantTitle(player, titleId)
	end
	return earned
end

function Rewards.onLogin(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d then
		return
	end
	-- Temporada de liga (8 semanas): cierre (§4.12) con recompensa por la división MÁXIMA.
	local season = LeagueLogic.seasonIndex(os.time(), Config)
	if d.league.season ~= season then
		local rewardDivision
		ctx.PlayerData.update(player, function(dd)
			local fresh, changed, maxDiv = LeagueLogic.seasonReset(dd.league, season, Config)
			dd.league = fresh
			if changed and (dd.league.rankedMatches or 0) > 0 then
				rewardDivision = maxDiv
			end
		end)
		if rewardDivision then
			ctx.Cosmetics.grantBadge(player, "insignia_division_" .. rewardDivision)
		end
	end
	-- Pase de temporada: si cambió la temporada, nueva pista (lo ganado no se pierde).
	if d.pass.season ~= Config.Pass.Season then
		ctx.PlayerData.update(player, function(dd)
			dd.pass = { season = Config.Pass.Season, premium = false, xp = 0, claimed = {} }
		end)
	end
	-- Retos acumulables (§7.7): los días transcurridos se suman a la reserva (máx. 7).
	ctx.PlayerData.update(player, function(dd)
		dd.challenges = (ChallengeLogic.grant(dd.challenges, player.UserId, os.time(), Config))
	end)
	-- «Fundador T1» por jugar la Temporada 1.
	if (d.stats.season1Matches or 0) >= 1 then
		Rewards.unlockAchievement(player, "temporada_1")
	end
	for _, id in Progression.statAchievements(d.stats, d.league, Config) do
		Rewards.unlockAchievement(player, id)
	end
	Rewards.grantEarned(player)
	ctx.Club.onLogin(player)
end

-- Aplica el resultado de un partido (MatchReporter). Devuelve el resumen para la pantalla de resultados.
function Rewards.applyMatch(player: Player, summary)
	local d = ctx.PlayerData.get(player)
	if not d then
		return {}
	end
	-- Idempotencia: un mismo partido no se escribe dos veces (DOC 06 §6.6 MatchReporter).
	if d.meta.lastMatchId == summary.matchId then
		return d.meta.lastResults or {}
	end
	local s = summary.stats or {}
	local won = summary.outcome == "win"
	local out = { newItems = {}, levelUps = 0 }

	-- Estadísticas acumuladas.
	ctx.PlayerData.update(player, function(dd)
		local st = dd.stats
		st.matches += 1
		if summary.outcome == "win" then
			st.wins += 1
		elseif summary.outcome == "loss" then
			st.losses += 1
		else
			st.draws += 1
		end
		st.goals += s.goals or 0
		st.trapogoles += s.trapogoles or 0
		st.ownGoals += s.ownGoals or 0
		st.tackles += s.tackles or 0
		st.missedTackles += s.missedTackles or 0
		st.passes += s.passes or 0
		st.catapults += s.catapults or 0
		st.fouls += s.fouls or 0
		st.rescues += s.rescues or 0
		st.saves += s.saves or 0
		st.timeOnGround += math.floor(s.timeOnGround or 0)
		st.timePlayed += math.floor(summary.timePlayed or 0)
		if summary.mvp then
			st.mvps += 1
		end
		if summary.comeback then
			st.comebacks += 1
		end
		st.cleanStreak = if (s.fouls or 0) == 0 then st.cleanStreak + 1 else 0
		if summary.ranked then
			st.rankedMatches += 1
		end
		st.season1Matches += if Config.Pass.Season == 1 then 1 else 0
		if summary.stadium == "Nieve" and ctx.LiveOps.eventActive("Nieve") then
			st.eventMatches_Nieve += 1
		end
		dd.meta.adProgress = (dd.meta.adProgress or 0) + 1
	end)

	-- XP (§7.6), Retales (§7.5) y pase (la XP llena el pase).
	local techniquesUsed = 0
	for _, t in Config.Mastery.Techniques do
		techniquesUsed += s["tech_" .. t] or 0
	end
	local r = Progression.matchRewards({ techniquesUsed = techniquesUsed }, won, summary.mvp, Config)
	local unlocks
	ctx.PlayerData.update(player, function(dd)
		local before = dd.level
		local lvl, xp, gained, stitches = Progression.addXP(dd.level, dd.xp, r.xp, Config)
		dd.level, dd.xp = lvl, xp
		dd.veteranStitches += stitches
		out.levelUps = gained
		unlocks = Progression.levelUnlocks(before, lvl, Config)
		dd.retales += r.retales
		dd.pass.xp += r.xp
	end)
	out.xp = r.xp
	out.retales = r.retales
	out.level = d.level
	for _, titleId in unlocks.titles do
		Rewards.grantTitle(player, titleId)
	end
	out.features = unlocks.features

	-- Retos acumulables (§7.7).
	local completed
	ctx.PlayerData.update(player, function(dd)
		local nextState, done = ChallengeLogic.applyMatch(
			dd.challenges,
			summary.counters or {},
			{ rivalsAllBots = summary.rivalsAllBots },
			Config
		)
		dd.challenges = nextState
		completed = done
		local rr = ChallengeLogic.reward(Config)
		for _ = 1, #done do
			local lvl, xp, gained, stitches = Progression.addXP(dd.level, dd.xp, rr.xp, Config)
			dd.level, dd.xp = lvl, xp
			dd.veteranStitches += stitches
			out.levelUps += gained
			dd.retales += rr.retales
			dd.pass.xp += rr.xp
		end
	end)
	out.challengesDone = completed

	-- Liga (§4.12). Los bots no dan ni quitan PL; contra un equipo solo de bots tampoco se mueve el MMR.
	local before = { division = d.league.division, sub = d.league.sub }
	if not summary.rivalsAllBots and summary.mode ~= "Tutorial" and summary.mode ~= "Entreno" then
		local league, ls = LeagueLogic.apply(d.league, {
			outcome = summary.outcome,
			ownTeamMMR = summary.ownTeamMMR,
			rivalTeamMMR = summary.rivalTeamMMR,
			ranked = summary.ranked,
			humanRivals = summary.humanRivals,
			botOnOwnTeam = summary.botOnOwnTeam,
		}, Config)
		ctx.PlayerData.update(player, function(dd)
			dd.league = league
		end)
		local _, _, label = LeagueLogic.fromTier(Config, LeagueLogic.tierOf(Config, league.division, league.sub))
		out.league = {
			division = league.division,
			sub = league.sub,
			label = label,
			pl = league.pl,
			delta = ls.plDelta,
			promoted = ls.promoted,
			demoted = ls.demoted,
			placement = ls.placement,
			visible = LeagueLogic.divisionVisible(league),
			before = before,
		}
	end

	-- Liga de clubes: victoria con 2+ miembros del club en el mismo equipo (10 Casual / 15 Ranked).
	if won and not summary.rivalsAllBots and summary.mode ~= "Tutorial" and summary.mode ~= "Entreno" then
		for _, clubId in LeagueLogic.qualifyingClubs(summary.teamClubs or {}, Config) do
			if d.club and clubId == d.club.clubId then
				ctx.Club.recordWin(clubId, LeagueLogic.clubWinValue(summary.mode, Config), player, summary.mode)
			end
		end
	end
	if d.club then
		ctx.Club.recordMatch(player, won, summary)
	end

	-- Historial: últimos 20 partidos compactos (DOC 05 P-13; DOC 06 §6.8).
	ctx.PlayerData.update(player, function(dd)
		table.insert(dd.history, {
			t = os.time(),
			result = summary.outcome,
			score = summary.score,
			stadium = summary.stadium,
			mode = summary.mode,
			pl = if out.league then out.league.delta else 0,
			highlight = summary.highlightScore or 0,
			config = summary.configVersion,
		})
		while #dd.history > Config.Persistence.HistorySize do
			table.remove(dd.history, 1)
		end
	end)

	-- Logros y artículos.
	local dd = ctx.PlayerData.get(player)
	if (s.trapogoles or 0) > 0 then
		Rewards.unlockAchievement(player, "primer_trapogol")
	end
	for _, id in Progression.statAchievements(dd.stats, dd.league, Config) do
		Rewards.unlockAchievement(player, id)
	end
	for _, item in Rewards.grantEarned(player) do
		table.insert(out.newItems, item)
	end

	-- Estampado por jugar (vía sin anuncios, DOC 07): toda la función se activa junta (P-18).
	local reached = AdsPolicy.playProgress(dd.meta.adProgress or 0, Config)
	if Config.Ads.Enabled and reached and Catalog.get(Config.Ads.RewardItem) then
		if ctx.Cosmetics.grant(player, Config.Ads.RewardItem, "partidas") then
			table.insert(out.newItems, Config.Ads.RewardItem)
		end
	end

	-- Consejo de Don Relleno (§3.5) con los datos de ESTE partido.
	local nearly = MasteryLogic.nearlyAchieved(dd.techniques, Config)
	local adviceStats = table.clone(s)
	adviceStats.catapults = (s.catapults or 0) + (s.tech_Catapulta or 0)
	adviceStats.firstChain = (s.tech_Cadena or 0) > 0 and (dd.techniques.Cadena.uses or 0) <= (s.tech_Cadena or 0)
	local advice, params = Scoring.adviceFor(adviceStats, summary.timePlayed or 1, nearly, Config)
	out.advice = advice
	out.adviceParams = params
	out.techniques = {}
	for _, t in Config.Mastery.Techniques do
		local p, nextTier = MasteryLogic.progress(dd.techniques[t], Config)
		table.insert(out.techniques, { technique = t, tier = dd.techniques[t].tier, progress = p, next = nextTier })
	end
	if summary.tutorial then
		out.tutorial = true
	end
	ctx.PlayerData.update(player, function(d2)
		d2.meta.lastMatchId = summary.matchId
		d2.meta.lastResults = { xp = out.xp, retales = out.retales, levelUps = out.levelUps }
	end)
	-- Resultados: se guardan al instante (§6.8). Si falla, la pantalla muestra «Progreso pendiente».
	out.saved = ctx.PlayerData.saveNow(player)
	-- [Vol. III §1.10 / D-51] Desbloqueo progresivo: como mucho un anuncio en esta pantalla de resultados.
	out.unlock = Rewards.announceUnlock(player)
	return out
end

-- Tutorial completado: primer cosmético (Silbato Colgante, DOC 12 C).
-- Anuncia el siguiente desbloqueo pendiente (uno por pantalla; nada de lo desbloqueado caduca).
function Rewards.announceUnlock(player: Player): string?
	local d = ctx.PlayerData.get(player)
	if not d then
		return nil
	end
	local weekend = ctx.Tournament.view().state ~= "fuera_de_fecha"
	local name = UnlockRules.nextAnnouncement(UnlockRules.progressOf(d, weekend), Config)
	if not name then
		return nil
	end
	ctx.PlayerData.update(player, function(dd)
		dd.unlocks = dd.unlocks or { announced = {} }
		dd.unlocks.announced[name] = os.time()
	end)
	local rule = Config.Unlocks.Rules[name]
	ctx.Requests.notify(player, "unlock", { name = name, opens = rule.opens, announce = rule.announce })
	if name == "Tienda" then
		ctx.Requests.notify(player, "notice", { key = "aviso_tienda_abierta" }) -- aviso sin oferta
	elseif name == "Ranked" then
		ctx.Requests.notify(player, "notice", { key = "aviso_ranked_abierto" }) -- N-14 cambia a «¡Ranked abierto!»
	end
	ctx.Telemetry.event(player, "unlock", { name = name })
	return name
end

function Rewards.completeTutorial(player: Player)
	ctx.PlayerData.update(player, function(d)
		d.tutorial.completed = true
		d.tutorial.skipped = false
	end)
	ctx.Cosmetics.grant(player, Config.Tutorial.RewardItem, "tutorial")
	ctx.Requests.notify(player, "tutorialDone", { itemId = Config.Tutorial.RewardItem })
	ctx.Telemetry.tutorialStep(player, #Config.Tutorial.Steps, "Resultados")
	ctx.Telemetry.event(player, "tutorial_complete", {})
end

return Rewards
