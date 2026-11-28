--[[
	Rewards — progresión tras cada partido y desbloqueos (DOC 04 §4.5–§4.6, DOC 07, DOC 12 §12.3).

	· XP y Moneda Retal (se gana jugando, no se compra). Nada exige jugar a diario.
	· Liga individual (MMR oculto; Ranked da puntos; los bots no dan puntos).
	· Maestría (las técnicas desbloquean cosméticos, nunca estadísticas).
	· Liga de clubes (2+ miembros en el mismo equipo).
	· Pase de temporada (40 niveles).
	· Logros y artículos ganados jugando.
]]

local Rewards = {}

local ctx, Config, Progression, LeagueLogic, MasteryLogic, Catalog, Scoring, AdsPolicy

function Rewards.init(c)
	ctx = c
	Config = c.Config
	Progression = require(c.Shared.Logic.Progression)
	LeagueLogic = require(c.Shared.Logic.LeagueLogic)
	MasteryLogic = require(c.Shared.Logic.MasteryLogic)
	Catalog = require(c.Shared.CatalogDefinitions)
	Scoring = require(c.Shared.Logic.Scoring)
	AdsPolicy = require(c.Shared.Logic.AdsPolicy)

	-- Maestría en tiempo real.
	c.Bus.on("Technique", function(e)
		local actor = e.actor
		if not actor or not actor.player or not actor.match or actor.match.mode == "Entreno" then
			return
		end
		actor.stats.techniques = (actor.stats.techniques or 0) + 1
		Rewards.recordTechnique(actor.player, e.technique, actor.match.ranked)
	end)
	c.Bus.on("Technique", function(e)
		if e.technique == "Rescate" and e.actor then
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
		ctx.Requests.notify(player, "techniqueTier", { technique = technique, tier = promoted })
		ctx.Telemetry.event(player, "technique_tier", { technique = technique, tier = promoted })
	end
end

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
	end
	return new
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
		inClub = d.clubId ~= nil,
		tutorialDone = d.onboarding.tutorialDone and not d.onboarding.skipped,
		events = events,
	}
	local earned = Progression.earnedItems(ctxP, d.cosmetics.owned)
	for _, id in earned do
		ctx.Cosmetics.grant(player, id, "progreso")
	end
	return earned
end

function Rewards.onLogin(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d then
		return
	end
	-- Temporada de liga (8 semanas): reinicio suave.
	local season = LeagueLogic.seasonIndex(os.time(), Config)
	if d.league.season ~= season then
		ctx.PlayerData.update(player, function(dd)
			dd.league = (LeagueLogic.seasonReset(dd.league, season, Config))
		end)
	end
	-- Pase de temporada: si cambió la temporada, nueva pista (lo comprado no se pierde).
	if d.pass.season ~= Config.Pass.Season then
		ctx.PlayerData.update(player, function(dd)
			dd.pass = { season = Config.Pass.Season, premium = false, xp = 0, claimed = {} }
		end)
	end
	for _, id in Progression.statAchievements(d.stats, d.league, Config) do
		Rewards.unlockAchievement(player, id)
	end
	Rewards.grantEarned(player)
	ctx.Club.onLogin(player)
end

-- Aplica el resultado de un partido. Devuelve el resumen de recompensas para la pantalla final.
function Rewards.applyMatch(player: Player, summary)
	local d = ctx.PlayerData.get(player)
	if not d then
		return {}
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
		st.passes += s.passes or 0
		st.catapults += s.catapults or 0
		st.fouls += s.fouls or 0
		st.rescues += s.rescues or 0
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

	-- XP, nivel y Retales.
	local r = Progression.matchRewards(s, won, Config)
	ctx.PlayerData.update(player, function(dd)
		local lvl, xp, gained = Progression.addXP(dd.level, dd.xp, r.xp, Config)
		dd.level, dd.xp = lvl, xp
		out.levelUps = gained
		dd.wallet.retal += r.retal
		-- Pase de temporada.
		dd.pass.xp += Config.Pass.XPPerMatch + (if won then Config.Pass.XPWinBonus else 0)
	end)
	out.xp = r.xp
	out.retal = r.retal
	out.level = d.level

	-- Liga.
	local before = d.league.division
	local league, ls = LeagueLogic.apply(d.league, {
		outcome = summary.outcome,
		oppMMR = summary.oppMMR,
		ranked = summary.ranked,
		humanOpponents = summary.humanOpponents,
	}, Config)
	ctx.PlayerData.update(player, function(dd)
		dd.league = league
	end)
	out.league = { division = league.division, points = league.points, delta = ls.pointsDelta, promoted = ls.promoted, demoted = ls.demoted, before = before }

	-- Liga de clubes: victoria con 2+ miembros del club en el mismo equipo.
	if won and summary.mode ~= "Tutorial" and summary.mode ~= "Entreno" then
		local LeagueLogicM = LeagueLogic
		for _, clubId in LeagueLogicM.qualifyingClubs(summary.teamClubs or {}, Config) do
			if clubId == d.clubId then
				local value = LeagueLogicM.clubWinValue(summary.goalDiff or 0, summary.oppMMR or 1000, summary.ownMMR or 1000, #(summary.teamClubs or {}))
				ctx.Club.recordWin(clubId, value, player)
			end
		end
	end

	-- Comentarios usados (para no repetir en 3 partidos).
	ctx.PlayerData.pushCommentary(player, summary.commentaryUsed or {})

	-- Logros y artículos.
	local dd = ctx.PlayerData.get(player)
	for _, id in Progression.statAchievements(dd.stats, dd.league, Config) do
		Rewards.unlockAchievement(player, id)
	end
	out.newItems = Rewards.grantEarned(player)

	-- Estampado por jugar (vía sin anuncios, DOC 07).
	local reached = AdsPolicy.playProgress(dd.meta.adProgress or 0, Config)
	-- Toda la función del estampado (anuncio + vía de 3 partidas) se activa junto (P-18).
	if Config.Ads.Enabled and reached and Catalog.get(Config.Ads.RewardItem) then
		if ctx.Cosmetics.grant(player, Config.Ads.RewardItem, "partidas") then
			table.insert(out.newItems, Config.Ads.RewardItem)
		end
	end

	-- Consejo de Don Relleno (técnica casi lograda, suelo, faltas...).
	local nearly = MasteryLogic.nearlyAchieved(dd.techniques, Config)
	local advice, params = Scoring.adviceFor(s, summary.timePlayed or 1, nearly)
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
	task.spawn(ctx.PlayerData.save, player, false)
	return out
end

-- Tutorial completado: primer cosmético (Silbato Colgante, DOC 12 C).
function Rewards.completeTutorial(player: Player)
	ctx.PlayerData.update(player, function(d)
		d.onboarding.tutorialDone = true
		d.onboarding.skipped = false
	end)
	ctx.Cosmetics.grant(player, Config.Tutorial.RewardItem, "tutorial")
	ctx.Requests.notify(player, "tutorialDone", { itemId = Config.Tutorial.RewardItem })
	ctx.Telemetry.tutorialStep(player, #Config.Tutorial.Steps, "Resultados")
end

return Rewards
