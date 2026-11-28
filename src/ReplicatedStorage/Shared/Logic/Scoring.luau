--[[
	Scoring — puntuación, MVP y consejo de Don Relleno (DOC 04 §4.2, DOC 05 Resultados, DOC 03).
]]

local Scoring = {}

-- Puntos de un gol (DOC 04 §4.2): gol 1, Trapogol 2.
function Scoring.goalPoints(isTrapogol: boolean, cfg): number
	return if isTrapogol then cfg.Match.TrapogolPoints else cfg.Match.GoalPoints
end

-- Valor MVP de las estadísticas de un jugador en un partido.
function Scoring.mvpValue(s): number
	return (s.goals or 0) * 3
		+ (s.trapogoles or 0) * 5
		+ (s.tackles or 0) * 1
		+ (s.catapults or 0) * 2
		+ (s.passes or 0) * 1
		+ (s.rescues or 0) * 1.5
		+ (s.saves or 0) * 2
		+ (s.techniques or 0) * 0.5
		- (s.fouls or 0) * 1.5
		- (s.ownGoals or 0) * 1
end

-- Elige el MVP (empates: menos tiempo en el suelo, luego id).
function Scoring.pickMVP(statsById: { [any]: any })
	local bestId, bestV, bestGround = nil, -math.huge, math.huge
	for id, s in statsById do
		local v = Scoring.mvpValue(s)
		local ground = s.timeOnGround or 0
		if v > bestV or (v == bestV and ground < bestGround) or (v == bestV and ground == bestGround and tostring(id) < tostring(bestId)) then
			bestId, bestV, bestGround = id, v, ground
		end
	end
	return bestId, bestV
end

--[[
	Consejo posterior de Don Relleno basado en la telemetría (DOC 03). Socarrón y paciente; nunca regaña.
	Devuelve un id de consejo (texto localizado en el cliente) y parámetros.
]]
function Scoring.adviceFor(s, timePlayed: number, nearly: { any }?)
	local groundFrac = if timePlayed > 0 then (s.timeOnGround or 0) / timePlayed else 0
	if groundFrac > 0.15 then
		-- DOC 02 §2.7: menos del 15 % del partido en el suelo.
		return "consejo_suelo", { pct = math.floor(groundFrac * 100 + 0.5) }
	end
	if (s.fouls or 0) >= 2 then
		return "consejo_faltas", { n = s.fouls }
	end
	if nearly and nearly[1] then
		return "consejo_tecnica", { technique = nearly[1].technique, next = nearly[1].next }
	end
	if (s.catapults or 0) == 0 then
		return "consejo_catapulta", {}
	end
	if (s.passes or 0) == 0 then
		return "consejo_pase", {}
	end
	return "consejo_bien", {}
end

-- ¿Remontada? (ganó tras ir perdiendo por 2 o más)
function Scoring.isComeback(maxDeficit: number, won: boolean): boolean
	return won and maxDeficit >= 2
end

return Scoring
