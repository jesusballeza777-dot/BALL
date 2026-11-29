--[[
	LeagueLogic — liga individual y liga de clubes (DOC 04 §4.12, Vol. II) [D-30, D-31].

	MMR oculto: empieza en 1.500 con incertidumbre alta. Elo sobre la media de cada equipo:
	  E = 1 / (1 + 10^((Rrival − Rpropio) / 400));  cambio = K × (resultado − E)
	  K = 48 en las 10 primeras partidas, 32 hasta la 50 y 20 después (16 en Seda).
	  Solo cuenta ganar o perder: la diferencia de goles no se usa.
	PL visibles (solo Ranked): +20 / −16 de base, ajuste de ±6 según la distancia entre el MMR del jugador y
	el rango esperado de su división (quien está por debajo de su nivel sube más deprisa). 100 PL por
	subdivisión (III, II, I). Seda: clasificación abierta, PL sin techo.
	Reglas: todos empiezan en Algodón III y no se baja de ahí; protección de 3 partidas al subir de
	división; 5 partidas de colocación (muestran el progreso, no la división); los bots no dan ni quitan PL;
	con un bot en el propio equipo, la derrota cuesta la mitad (regla 17.3).
	Temporada de 8 semanas: el MMR se acerca un 25 % a 1.500, la incertidumbre sube un poco, la división
	visible baja una y la recompensa depende de la división MÁXIMA alcanzada.

	Liga de clubes: jornada de lunes a domingo; cuentan las 10 mejores victorias con 2+ miembros en el mismo
	equipo: 10 puntos en Casual y 15 en Ranked, máximo 150 por semana. Divisiones de costura; al cerrar la
	temporada sube el 20 % mejor y baja el 20 % peor.
]]

local LeagueLogic = {}

---------------------------------------------------------------------------
-- Escalera de divisiones: tier 1 = Algodón III … tier 12 = Terciopelo I, tier 13 = Seda.
---------------------------------------------------------------------------
function LeagueLogic.tierCount(cfg): number
	return (#cfg.League.Divisions - 1) * #cfg.League.Subdivisions + 1
end

function LeagueLogic.tierOf(cfg, division: string, sub: number?): number
	local idx = table.find(cfg.League.Divisions, division) or 1
	if idx >= #cfg.League.Divisions then
		return LeagueLogic.tierCount(cfg)
	end
	return (idx - 1) * #cfg.League.Subdivisions + math.clamp(sub or 1, 1, #cfg.League.Subdivisions)
end

-- Devuelve (division, subIndex 1..3, etiqueta «Lana II»).
function LeagueLogic.fromTier(cfg, tier: number): (string, number, string)
	local subs = #cfg.League.Subdivisions
	local top = LeagueLogic.tierCount(cfg)
	tier = math.clamp(tier, 1, top)
	if tier == top then
		local div = cfg.League.Divisions[#cfg.League.Divisions]
		return div, 1, cfg.League.DivisionLabels[div]
	end
	local idx = (tier - 1) // subs + 1
	local sub = (tier - 1) % subs + 1
	local div = cfg.League.Divisions[idx]
	return div, sub, cfg.League.DivisionLabels[div] .. " " .. cfg.League.Subdivisions[sub]
end

function LeagueLogic.divisionIndex(cfg, division: string): number
	return table.find(cfg.League.Divisions, division) or 1
end

-- Rango de MMR esperado de una división: (mínimo, máximo).
function LeagueLogic.expectedRange(cfg, division: string): (number, number)
	local divs = cfg.League.Divisions
	local idx = LeagueLogic.divisionIndex(cfg, division)
	local lo = cfg.League.DivisionMMR[divs[idx]]
	local hi = if idx < #divs then cfg.League.DivisionMMR[divs[idx + 1]] - 1 else math.huge
	return lo, hi
end

---------------------------------------------------------------------------
-- Elo
---------------------------------------------------------------------------
function LeagueLogic.expected(mmrOwn: number, mmrRival: number, scale: number?): number
	return 1 / (1 + 10 ^ ((mmrRival - mmrOwn) / (scale or 400)))
end

-- K según partidas jugadas y división (§4.12).
function LeagueLogic.kFactor(matchesPlayed: number, division: string, cfg): number
	local K = cfg.League.K
	if division == cfg.League.Divisions[#cfg.League.Divisions] then
		return K.seda
	end
	if matchesPlayed < K.firstMatches then
		return K.first
	elseif matchesPlayed < K.midMatches then
		return K.mid
	end
	return K.late
end

function LeagueLogic.newMMR(mmr: number, ownTeamMMR: number, rivalTeamMMR: number, score: number, k: number): number
	return math.floor(mmr + k * (score - LeagueLogic.expected(ownTeamMMR, rivalTeamMMR)) + 0.5)
end

-- Ajuste de PL (±6) por la distancia entre el MMR y el rango esperado de la división.
function LeagueLogic.plAdjust(mmr: number, division: string, cfg): number
	local lo, hi = LeagueLogic.expectedRange(cfg, division)
	local dist = 0
	if mmr > hi then
		dist = mmr - hi
	elseif mmr < lo then
		dist = mmr - lo
	end
	local f = math.clamp(dist / cfg.League.PLAdjustSpan, -1, 1)
	-- Redondeo simétrico: el ajuste nunca pasa de ±PLAdjustMax (antes −6,5 se redondeaba a −7).
	local v = math.floor(math.abs(f) * cfg.League.PLAdjustMax + 0.5)
	return if f < 0 then -v else v
end

function LeagueLogic.newLeague(cfg, season: number?)
	return {
		season = season or 1,
		division = cfg.League.Divisions[1],
		sub = 1, -- Algodón III
		pl = 0,
		mmr = cfg.League.StartMMR,
		uncertainty = cfg.League.StartUncertainty,
		matches = 0, -- partidas que mueven el MMR (para K)
		rankedMatches = 0,
		placementLeft = cfg.League.PlacementMatches,
		maxTier = 1,
		protection = 0,
	}
end

--[[
	Aplica el resultado de un partido a la liga del jugador.
	result = {
		outcome = "win" | "loss" | "draw",
		ownTeamMMR, rivalTeamMMR,        -- media de cada equipo (Elo de equipo)
		ranked = bool,
		humanRivals = 0..4,              -- los bots no dan PL
		botOnOwnTeam = bool,             -- regla 17.3: la derrota cuesta la mitad
	}
	Devuelve la liga nueva y un resumen { promoted, demoted, plDelta, mmrDelta, placement }.
]]
function LeagueLogic.apply(league, result, cfg)
	local L = table.clone(league)
	L.sub = L.sub or 1
	L.pl = L.pl or 0
	L.uncertainty = L.uncertainty or cfg.League.StartUncertainty
	L.matches = L.matches or 0
	L.rankedMatches = L.rankedMatches or 0
	L.placementLeft = L.placementLeft or 0
	L.maxTier = L.maxTier or LeagueLogic.tierOf(cfg, L.division, L.sub)
	L.protection = L.protection or 0

	local score = if result.outcome == "win" then 1 elseif result.outcome == "draw" then 0.5 else 0
	local own = result.ownTeamMMR or L.mmr
	local rival = result.rivalTeamMMR or own
	local k = LeagueLogic.kFactor(L.matches, L.division, cfg)
	local oldMMR = L.mmr
	L.mmr = LeagueLogic.newMMR(L.mmr, own, rival, score, k)
	L.matches += 1
	L.uncertainty = math.max(cfg.League.MinUncertainty, math.floor(L.uncertainty * cfg.League.UncertaintyDecay))

	local summary = { promoted = false, demoted = false, plDelta = 0, mmrDelta = L.mmr - oldMMR, placement = false }
	if not result.ranked then
		return L, summary -- Casual solo mueve el MMR oculto
	end
	L.rankedMatches += 1
	if L.placementLeft > 0 then
		L.placementLeft -= 1
		summary.placement = true
	end

	-- PL: los bots no dan ni quitan PL; se escalan por la fracción de rivales humanos.
	local teamSize = cfg.Match.TeamSize
	local humanFrac = math.clamp((result.humanRivals or teamSize) / teamSize, 0, 1)
	local adj = LeagueLogic.plAdjust(L.mmr, L.division, cfg)
	local delta = 0
	if result.outcome == "win" then
		delta = math.floor((cfg.League.WinPL + adj) * humanFrac + 0.5)
	elseif result.outcome == "loss" then
		local loss = math.min(cfg.League.LossPL + adj, 0)
		if result.botOnOwnTeam then
			loss *= cfg.Match.RankedBotTeamLossFactor
		end
		delta = -math.floor(-loss * humanFrac + 0.5)
	else
		delta = cfg.League.DrawPL
	end
	summary.plDelta = delta
	L.pl += delta

	local tier = LeagueLogic.tierOf(cfg, L.division, L.sub)
	local top = LeagueLogic.tierCount(cfg)
	local per = cfg.League.PointsPerSubdivision
	local divBefore = L.division
	while L.pl >= per and tier < top do
		L.pl -= per
		tier += 1
		summary.promoted = true
	end
	if L.pl < 0 then
		if tier == 1 then
			L.pl = 0 -- no se baja de Algodón III
		else
			local div, _ = LeagueLogic.fromTier(cfg, tier - 1)
			local crossesDivision = div ~= L.division
			if crossesDivision and L.protection > 0 then
				L.pl = 0
			else
				tier -= 1
				L.pl = math.clamp(per + L.pl, 0, per - 1)
				summary.demoted = true
			end
		end
	end
	local div, sub = LeagueLogic.fromTier(cfg, tier)
	L.division, L.sub = div, sub
	if summary.promoted and L.division ~= divBefore then
		L.protection = cfg.League.PromotionProtection
	elseif L.protection > 0 then
		L.protection -= 1
	end
	L.maxTier = math.max(L.maxTier, tier)
	return L, summary
end

-- ¿Puede jugar Ranked? (§4.12 / D-29: nivel 10 y 20 partidas jugadas)
function LeagueLogic.canPlayRanked(level: number, matchesPlayed: number, cfg): boolean
	return level >= cfg.League.RankedMinLevel and matchesPlayed >= cfg.League.RankedMinMatches
end

-- ¿Se muestra la división? (las 5 primeras partidas son de colocación)
function LeagueLogic.divisionVisible(league): boolean
	return (league.placementLeft or 0) <= 0
end

---------------------------------------------------------------------------
-- Temporadas
---------------------------------------------------------------------------
function LeagueLogic.seasonIndex(now: number, cfg): number
	local seasonSeconds = cfg.League.SeasonWeeks * 7 * 24 * 3600
	return math.max(1, math.floor((now - cfg.League.SeasonEpoch) / seasonSeconds) + 1)
end

--[[
	Cierre de temporada (§4.12): MMR un 25 % más cerca de 1.500, incertidumbre un poco mayor, la división
	visible baja una (Seda → Terciopelo I) y la recompensa sale de la división MÁXIMA alcanzada.
	Devuelve (liga nueva, cambió, división máxima de la temporada que termina).
]]
function LeagueLogic.seasonReset(league, newSeason: number, cfg)
	local L = table.clone(league)
	if L.season == newSeason then
		return L, false, nil
	end
	local rewardDivision = (LeagueLogic.fromTier(cfg, L.maxTier or 1))
	local subs = #cfg.League.Subdivisions
	local tier = LeagueLogic.tierOf(cfg, L.division, L.sub or 1)
	local top = LeagueLogic.tierCount(cfg)
	if tier == top then
		tier = top - 1 -- Seda → Terciopelo I
	else
		tier = math.max(1, tier - subs * cfg.League.SeasonDivisionDrop)
	end
	local div, sub = LeagueLogic.fromTier(cfg, tier)
	L.division, L.sub = div, sub
	L.pl = 0
	L.protection = 0
	L.mmr = math.floor(L.mmr + (cfg.League.StartMMR - L.mmr) * cfg.League.SeasonMMRCompress + 0.5)
	L.uncertainty = (L.uncertainty or cfg.League.MinUncertainty) + cfg.League.SeasonUncertaintyBump
	L.maxTier = tier
	L.season = newSeason
	return L, true, rewardDivision
end

-- Puntuación ordenable para clasificaciones (tier × 1000 + PL; Seda suma PL sin techo).
function LeagueLogic.ladderScore(league, cfg): number
	return LeagueLogic.tierOf(cfg, league.division, league.sub or 1) * 1000 + (league.pl or 0)
end

---------------------------------------------------------------------------
-- Liga de clubes
---------------------------------------------------------------------------
-- Jornada semanal de lunes a domingo (la época de la liga es un lunes a las 00:00 UTC).
function LeagueLogic.jornadaIndex(now: number, cfg): number
	return math.max(1, math.floor((now - cfg.League.SeasonEpoch) / (7 * 24 * 3600)) + 1)
end

--[[
	Clubes que puntúan con este resultado: equipo ganador con ≥ 2 miembros del mismo club.
	teamMembers = { {userId, clubId}, ... } del equipo ganador. Los bots no cuentan (§4.15).
]]
function LeagueLogic.qualifyingClubs(teamMembers, cfg): { string }
	local counts = {}
	for _, m in teamMembers do
		if m.clubId and not m.isBot then
			counts[m.clubId] = (counts[m.clubId] or 0) + 1
		end
	end
	local out = {}
	for clubId, n in counts do
		if n >= cfg.ClubLeague.MinMembersSameTeam then
			table.insert(out, clubId)
		end
	end
	table.sort(out)
	return out
end

-- Puntos de una victoria de club (§4.12): 10 en Casual, 15 en Ranked.
function LeagueLogic.clubWinValue(mode: string, cfg): number
	return if mode == "Ranked" then cfg.ClubLeague.RankedPoints else cfg.ClubLeague.CasualPoints
end

-- Inserta una victoria y conserva las N mejores (máximo semanal). Devuelve la lista nueva y la suma.
function LeagueLogic.keepBestWins(wins: { number }, value: number, maxWins: number, maxWeekly: number?)
	local list = table.clone(wins)
	table.insert(list, value)
	table.sort(list, function(a, b)
		return a > b
	end)
	while #list > maxWins do
		table.remove(list)
	end
	local sum = 0
	for _, v in list do
		sum += v
	end
	if maxWeekly then
		sum = math.min(sum, maxWeekly)
	end
	return list, sum
end

--[[
	Cierre de temporada de clubes (§4.12). clubs = { {id, division, points, activeMembers, rankedWins,
	lastWinAt} }. Desempates: media por miembro activo, victorias en Ranked, fecha de la última victoria
	(antes = mejor). Devuelve { [id] = "sube" | "baja" | "se_queda" }.
]]
function LeagueLogic.clubSeasonMoves(clubs, cfg)
	local byDiv = {}
	for _, c in clubs do
		byDiv[c.division] = byDiv[c.division] or {}
		table.insert(byDiv[c.division], c)
	end
	local out = {}
	local divs = cfg.ClubLeague.Divisions
	for div, list in byDiv do
		table.sort(list, function(a, b)
			if a.points ~= b.points then
				return a.points > b.points
			end
			local ma = a.points / math.max(a.activeMembers or 1, 1)
			local mb = b.points / math.max(b.activeMembers or 1, 1)
			if ma ~= mb then
				return ma > mb
			end
			if (a.rankedWins or 0) ~= (b.rankedWins or 0) then
				return (a.rankedWins or 0) > (b.rankedWins or 0)
			end
			return (a.lastWinAt or math.huge) < (b.lastWinAt or math.huge)
		end)
		local n = #list
		local up = math.floor(n * cfg.ClubLeague.PromoteShare)
		local down = math.floor(n * cfg.ClubLeague.RelegateShare)
		local idx = table.find(divs, div) or 1
		for i, c in list do
			if i <= up and idx < #divs then
				out[c.id] = "sube"
			elseif i > n - down and idx > 1 then
				out[c.id] = "baja"
			else
				out[c.id] = "se_queda"
			end
		end
	end
	return out
end

return LeagueLogic
