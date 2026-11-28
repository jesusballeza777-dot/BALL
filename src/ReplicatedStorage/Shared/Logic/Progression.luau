--[[
	Progression — nivel, experiencia, Moneda Retal y desbloqueos jugando (DOC 12 §12.3, §12.11).

	"Moneda Retal: se gana jugando y no se compra." "Nada exige jugar a diario."
	Este módulo decide QUÉ se desbloquea; el servidor lo aplica.
]]

local Catalog = require(script.Parent.Parent.CatalogDefinitions)

local Progression = {}

function Progression.xpForLevel(level: number, cfg): number
	return cfg.Progression.XPCurveBase + (level - 1) * cfg.Progression.XPCurveStep
end

-- Suma experiencia y devuelve (nivel, xp restante, niveles subidos).
function Progression.addXP(level: number, xp: number, amount: number, cfg)
	local gained = 0
	xp += amount
	while level < cfg.Progression.MaxLevel and xp >= Progression.xpForLevel(level, cfg) do
		xp -= Progression.xpForLevel(level, cfg)
		level += 1
		gained += 1
	end
	return level, xp, gained
end

-- Recompensas de un partido (sin azar y sin exigir rachas diarias).
function Progression.matchRewards(stats, won: boolean, cfg)
	local P = cfg.Progression
	local techXP = math.min((stats.techniques or 0) * P.XPPerTechnique, P.XPTechniqueCap)
	local xp = P.XPPerMatch + (stats.goals or 0) * P.XPPerGoal + techXP + (if won then P.XPWin else 0)
	local retal = P.RetalPerMatch + (stats.goals or 0) * P.RetalPerGoal + (if won then P.RetalWin else 0)
	return { xp = xp, retal = retal }
end

--[[
	Evalúa qué artículos del catálogo debería tener el jugador según su progreso.
	ctx = { level, stats, achievements = {id=true}, inClub, tutorialDone, passLevel, passPremium, passClaimed, events = {Nieve=true} }
	Devuelve la lista de itemIds que le faltan y ya ha ganado (sin contar compras ni pase).
]]
function Progression.earnedItems(ctx, owned: { string }): { string }
	local ownedSet = {}
	for _, id in owned do
		ownedSet[id] = true
	end
	local out = {}
	for _, item in Catalog.Items do
		if not ownedSet[item.itemId] then
			local a = item.acquisition
			local earned = false
			if a.kind == "inicial" then
				earned = true
			elseif a.kind == "nivel" then
				earned = ctx.level >= a.value
			elseif a.kind == "partidos" then
				earned = (ctx.stats.matches or 0) >= a.value
			elseif a.kind == "victorias" then
				earned = (ctx.stats.wins or 0) >= a.value
			elseif a.kind == "logro" then
				earned = ctx.achievements[a.value] == true
			elseif a.kind == "club" then
				earned = ctx.inClub == true
			elseif a.kind == "tutorial" then
				earned = ctx.tutorialDone == true
			elseif a.kind == "temporada" then
				earned = (ctx.stats.season1Matches or 0) >= 1
			elseif a.kind == "evento" then
				earned = ctx.events and ctx.events[a.value] == true
			end
			if earned then
				table.insert(out, item.itemId)
			end
		end
	end
	return out
end

-- Logros derivados de estadísticas (los demás se conceden por eventos concretos).
function Progression.statAchievements(stats, league, cfg): { string }
	local out = {}
	if (stats.wins or 0) >= 50 then
		table.insert(out, "victorias_50")
	end
	if (stats.matches or 0) >= cfg.Progression.VeteranMatches then
		table.insert(out, "partidos_1000")
	end
	if (stats.cleanStreak or 0) >= 10 then
		table.insert(out, "sin_faltas_10")
	end
	if (stats.trapogoles or 0) >= 1 then
		table.insert(out, "primer_trapogol")
	end
	if (stats.comebacks or 0) >= 1 then
		table.insert(out, "remontada")
	end
	if (stats.tournamentsWon or 0) >= 1 then
		table.insert(out, "torneo")
	end
	local idx = table.find(cfg.League.Divisions, league.division) or 1
	if idx >= (table.find(cfg.League.Divisions, "Terciopelo") or 4) then
		table.insert(out, "division_Terciopelo")
	end
	if idx >= (table.find(cfg.League.Divisions, "Seda") or 5) then
		table.insert(out, "division_Seda")
	end
	return out
end

--[[
	Pase de temporada (DOC 12 §12.9): 40 niveles, 20 gratuitos y 20 premium.
	Niveles impares = vía gratuita, pares = vía premium (P-15). Las piezas "Pase" del catálogo
	se reparten entre ellas; el resto son Retales (moneda de juego, no se compra).
]]
function Progression.passTrack(cfg)
	local free, premium = {}, {}
	for _, item in Catalog.Items do
		if item.acquisition.kind == "pase" then
			if item.acquisition.track == "free" then
				table.insert(free, item.itemId)
			else
				table.insert(premium, item.itemId)
			end
		end
	end
	table.sort(free)
	table.sort(premium)
	local track = {}
	local fi, pi = 1, 1
	for level = 1, cfg.Pass.Levels do
		local isFree = level % 2 == 1
		local reward
		if isFree then
			-- piezas de la vía gratuita en los niveles 9 y 19 (ritmo sin presión)
			if (level == 9 or level == 19) and free[fi] then
				reward = { kind = "item", id = free[fi] }
				fi += 1
			else
				reward = { kind = "retal", amount = 20 + math.floor(level / 4) * 5 }
			end
		else
			if level % 8 == 0 and premium[pi] then
				reward = { kind = "item", id = premium[pi] }
				pi += 1
			elseif level == cfg.Pass.Levels then
				reward = { kind = "bundle", id = "set_socorrista" }
			else
				reward = { kind = "retal", amount = 30 + math.floor(level / 4) * 5 }
			end
		end
		track[level] = { level = level, track = if isFree then "free" else "premium", reward = reward }
	end
	-- Piezas premium restantes en los últimos niveles premium libres.
	local lvl = cfg.Pass.Levels - 2
	while premium[pi] and lvl > 0 do
		if track[lvl].track == "premium" and track[lvl].reward.kind == "retal" then
			track[lvl].reward = { kind = "item", id = premium[pi] }
			pi += 1
		end
		lvl -= 2
	end
	return track
end

function Progression.passLevel(xp: number, cfg): number
	return math.clamp(math.floor(xp / cfg.Pass.XPPerLevel), 0, cfg.Pass.Levels)
end

return Progression
