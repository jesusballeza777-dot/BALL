--[[
	LeagueLogic — liga individual y de clubes (DOC 04 §4.5).

	Individual: divisiones Algodón, Lana, Pana, Terciopelo y Seda, con MMR oculto,
	temporadas de 8 semanas y protección tras ascender.
	De clubes: las 10 mejores victorias por jornada en las que haya 2 miembros o más del club
	en el mismo equipo.
	Los bots no dan puntos de Ranked (DOC 06 §6.5).
]]

local LeagueLogic = {}

function LeagueLogic.divisionIndex(cfg, division: string): number
	return table.find(cfg.League.Divisions, division) or 1
end

-- Elo clásico sobre el MMR oculto.
function LeagueLogic.expected(mmrA: number, mmrB: number): number
	return 1 / (1 + 10 ^ ((mmrB - mmrA) / 400))
end

function LeagueLogic.newMMR(mmr: number, oppMMR: number, score: number, k: number): number
	return math.floor(mmr + k * (score - LeagueLogic.expected(mmr, oppMMR)) + 0.5)
end

--[[
	Aplica el resultado de un partido a la liga del jugador.
	result = { outcome = "win"|"draw"|"loss", oppMMR = number, ranked = bool, humanOpponents = 0..4 }
	Devuelve la liga nueva y un resumen { promoted, demoted, pointsDelta, mmrDelta }.
]]
function LeagueLogic.apply(league, result, cfg)
	local L = table.clone(league)
	local score = if result.outcome == "win" then 1 elseif result.outcome == "draw" then 0.5 else 0
	local k = if result.ranked then cfg.League.RankedK else cfg.League.CasualK
	local oldMMR = L.mmr
	L.mmr = LeagueLogic.newMMR(L.mmr, result.oppMMR or L.mmr, score, k)

	local summary = { promoted = false, demoted = false, pointsDelta = 0, mmrDelta = L.mmr - oldMMR }
	if not result.ranked then
		return L, summary -- Casual solo mueve el MMR oculto
	end

	-- Los bots no dan puntos: se escalan por la fracción de rivales humanos.
	local humanFrac = math.clamp((result.humanOpponents or cfg.Match.TeamSize) / cfg.Match.TeamSize, 0, 1)
	local base = if result.outcome == "win"
		then cfg.League.WinPoints
		elseif result.outcome == "draw" then cfg.League.DrawPoints
		else cfg.League.LossPoints
	local delta = math.floor(base * humanFrac + (if base >= 0 then 0.5 else -0.5))
	summary.pointsDelta = delta
	L.points += delta

	local idx = LeagueLogic.divisionIndex(cfg, L.division)
	local maxIdx = #cfg.League.Divisions
	if L.points >= cfg.League.PointsPerDivision then
		if idx < maxIdx then
			L.division = cfg.League.Divisions[idx + 1]
			L.points = 0
			L.protection = cfg.League.PromotionProtection
			summary.promoted = true
		else
			L.points = math.min(L.points, cfg.League.PointsPerDivision * 3) -- Seda acumula
		end
	elseif L.points < 0 then
		if (L.protection or 0) > 0 or idx == 1 then
			L.points = 0
		else
			L.division = cfg.League.Divisions[idx - 1]
			L.points = cfg.League.DemotionPoints
			summary.demoted = true
		end
	end
	if not summary.promoted and (L.protection or 0) > 0 then
		L.protection -= 1
	end
	return L, summary
end

-- Temporada actual (8 semanas desde la época configurada).
function LeagueLogic.seasonIndex(now: number, cfg): number
	local seasonSeconds = cfg.League.SeasonWeeks * 7 * 24 * 3600
	return math.max(1, math.floor((now - cfg.League.SeasonEpoch) / seasonSeconds) + 1)
end

-- Reinicio suave al empezar una temporada nueva.
function LeagueLogic.seasonReset(league, newSeason: number, cfg)
	local L = table.clone(league)
	if L.season == newSeason then
		return L, false
	end
	local idx = LeagueLogic.divisionIndex(cfg, L.division)
	L.division = cfg.League.Divisions[math.max(1, idx - 1)]
	L.points = 0
	L.protection = 0
	L.mmr = math.floor(cfg.League.StartMMR + (L.mmr - cfg.League.StartMMR) * 0.75)
	L.season = newSeason
	return L, true
end

-- Jornada de club (semanal).
function LeagueLogic.jornadaIndex(now: number, cfg): number
	return math.max(1, math.floor((now - cfg.League.SeasonEpoch) / cfg.Club.JornadaSeconds) + 1)
end

--[[
	Clubes que puntúan con este resultado: equipo ganador con ≥ 2 miembros del mismo club.
	teamMembers = { {userId, clubId}, ... } del equipo ganador.
]]
function LeagueLogic.qualifyingClubs(teamMembers, cfg): { string }
	local counts = {}
	for _, m in teamMembers do
		if m.clubId then
			counts[m.clubId] = (counts[m.clubId] or 0) + 1
		end
	end
	local out = {}
	for clubId, n in counts do
		if n >= cfg.Club.MinMembersSameTeam then
			table.insert(out, clubId)
		end
	end
	table.sort(out)
	return out
end

-- Valor de una victoria de club (para quedarse con las 10 mejores).
function LeagueLogic.clubWinValue(goalDiff: number, oppAvgMMR: number, ownAvgMMR: number, members: number): number
	local quality = math.clamp((oppAvgMMR - ownAvgMMR) / 100, -3, 3)
	return 10 + math.min(goalDiff, 5) * 2 + quality * 2 + (members - 2) * 1.5
end

-- Inserta una victoria y conserva las N mejores. Devuelve la lista nueva y la suma.
function LeagueLogic.keepBestWins(wins: { number }, value: number, maxWins: number)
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
	return list, sum
end

return LeagueLogic
