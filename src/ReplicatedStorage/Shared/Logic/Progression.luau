--[[
	Progression — progresión de la cuenta, Retales y pase (DOC 07 §7.5–7.7 y §7.12, Vol. II) [D-28, D-29, D-38].

	XP por partido: 100 de base + 40 por victoria + 10 por técnica usada (máximo 30) + 20 al MVP (≈ 140).
	Curva: pasar del nivel n al n+1 cuesta 400 + 40 × (n − 1). A partir del nivel 50, cada «nivel» añade una
	puntada de veterano a la etiqueta del Blandito, sin límite.
	Retales (moneda solo de juego): partido 10 (+5 si ganas), reto 50, técnica 50/100/200, pase gratuito 2.000.
	«Nada exige jugar a diario.» Este módulo decide QUÉ se gana; el servidor lo aplica.
]]

local Catalog = require(script.Parent.Parent.CatalogDefinitions)

local Progression = {}

function Progression.xpForLevel(level: number, cfg): number
	return cfg.Progression.XPCurveBase + (level - 1) * cfg.Progression.XPCurveStep
end

-- XP acumulada para llegar al nivel `level` desde el nivel 1 (tabla del §7.6: nivel 10 = 5.040).
function Progression.totalXPFor(level: number, cfg): number
	local total = 0
	for n = 1, level - 1 do
		total += Progression.xpForLevel(n, cfg)
	end
	return total
end

-- Suma experiencia y devuelve (nivel, xp restante, niveles subidos, puntadas de veterano ganadas).
function Progression.addXP(level: number, xp: number, amount: number, cfg)
	local gained, stitches = 0, 0
	xp += amount
	local maxLevel = cfg.Progression.MaxLevel
	while xp >= Progression.xpForLevel(level, cfg) do
		xp -= Progression.xpForLevel(level, cfg)
		if level < maxLevel then
			level += 1
			gained += 1
		else
			stitches += 1 -- §7.6: después del nivel 50, una puntada de color por «nivel»
		end
	end
	return level, xp, gained, stitches
end

-- Recompensas de un partido terminado (sin azar y sin exigir rachas diarias).
-- stats = { techniquesUsed = n }, won, mvp.
function Progression.matchRewards(stats, won: boolean, mvp: boolean?, cfg)
	local P = cfg.Progression
	local techXP = math.min((stats.techniquesUsed or 0) * P.XPPerTechnique, P.XPTechniqueCap)
	local xp = P.XPBase + techXP + (if won then P.XPWin else 0) + (if mvp then P.XPMVP else 0)
	local retales = cfg.Retales.PerMatch + (if won then cfg.Retales.WinBonus else 0)
	return { xp = xp, retales = retales }
end

-- Retales por subir una técnica de nivel (§7.5): Bronce 50, Plata 100, Oro 200.
function Progression.techniqueRetales(tier: string, cfg): number
	return cfg.Retales.Technique[tier] or 0
end

-- Desbloqueos por nivel (§7.6): devuelve { items, titles, features } ganados al pasar de `from` a `to`.
function Progression.levelUnlocks(from: number, to: number, cfg)
	local out = { items = {}, titles = {}, features = {} }
	for lvl = from + 1, to do
		local u = cfg.Progression.Unlocks[lvl]
		if u then
			if u.item then
				table.insert(out.items, u.item)
			end
			if u.title then
				table.insert(out.titles, u.title)
			end
			if u.feature then
				table.insert(out.features, u.feature)
			end
		end
	end
	return out
end

-- Títulos ganados por nivel hasta `level` (para reparar perfiles antiguos).
function Progression.levelTitles(level: number, cfg): { string }
	return Progression.levelUnlocks(0, level, cfg).titles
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
	if (stats.trapogoles or 0) >= 100 then
		table.insert(out, "trapogoles_100") -- DOC 12 §12.17: insignia de 100 Trapogoles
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
	Pase de temporada (DOC 07 §7.12; E-13): 40 niveles de 600 XP, una recompensa por nivel.
	Impares = pista gratuita; pares = premium. Devuelve { [nivel] = { level, track, reward } }.
]]
function Progression.passTrack(cfg)
	local track = {}
	for level = 1, cfg.Pass.Levels do
		local reward = Catalog.PassT1[level]
		track[level] = {
			level = level,
			track = if level % 2 == 1 then "free" else "premium",
			reward = reward,
		}
	end
	return track
end

function Progression.passLevel(xp: number, cfg): number
	return math.clamp(math.floor(xp / cfg.Pass.XPPerLevel), 0, cfg.Pass.Levels)
end

-- Niveles que el jugador puede reclamar ahora (R-17): alcanzados, pista permitida, no reclamados.
-- Comprar el premium «entrega al instante todo lo alcanzado» (E-13).
function Progression.passClaimable(passXP: number, premium: boolean, claimed: { [string]: boolean }, cfg): { number }
	local reached = Progression.passLevel(passXP, cfg)
	local out = {}
	for level = 1, reached do
		local isFree = level % 2 == 1
		if (isFree or premium) and not claimed[tostring(level)] then
			table.insert(out, level)
		end
	end
	return out
end

-- Retales que da la pista gratuita completa (§7.5: 2.000 por temporada).
function Progression.passFreeRetales(cfg): number
	local total = 0
	for level, r in Catalog.PassT1 do
		if level % 2 == 1 and level <= cfg.Pass.Levels and r.kind == "retales" then
			total += r.amount
		end
	end
	return total
end

return Progression
