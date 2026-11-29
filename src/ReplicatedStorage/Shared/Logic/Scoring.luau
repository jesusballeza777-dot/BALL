--[[
	Scoring — puntuación, MVP, jugada del partido y consejo de Don Relleno
	(DOC 04 regla 7; DOC 05 P-08; DOC 06 §6.12; DOC 03 §3.5).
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
		if
			v > bestV
			or (v == bestV and ground < bestGround)
			or (v == bestV and ground == bestGround and tostring(id) < tostring(bestId))
		then
			bestId, bestV, bestGround = id, v, ground
		end
	end
	return bestId, bestV
end

--[[
	Consejo de Don Relleno basado en datos (DOC 03 §3.5, Vol. II). Socarrón, paciente y cariñoso: nunca
	regaña y no repite consejos ya seguidos (las condiciones dejan de cumplirse cuando se siguen).
	s = estadísticas del partido del jugador; nearly = técnicas casi en Plata { {technique, left} }.
	Devuelve un id de consejo (texto localizado en el cliente) y sus parámetros.
]]
function Scoring.adviceFor(s, _timePlayed: number, nearly: { any }?, cfg)
	local D = cfg and cfg.DonRelleno or { AdviceGroundSeconds = 60, AdviceLostCarry = 3, AdviceMissedTackles = 3 }
	if (s.timeOnGround or 0) > D.AdviceGroundSeconds then
		return "consejo_ayuda", {} -- «Pide ayuda: si un compañero te agarra, te levantas en un suspiro.»
	end
	if (s.ballsLostCarrying or 0) >= D.AdviceLostCarry then
		return "consejo_abrazo", {} -- «Cuando te persigan, abrázalo con las dos manos…»
	end
	if (s.missedTackles or 0) >= D.AdviceMissedTackles then
		return "consejo_placaje", {} -- «Placa cuando corras a tope…»
	end
	if s.firstChain then
		return "consejo_cadena", {} -- «¡Eso es equipo! La cadena llega donde nadie llega solo.»
	end
	if nearly and nearly[1] then
		return "consejo_tecnica", { technique = nearly[1].technique, n = nearly[1].left } -- «Te faltan 3…»
	end
	if (s.catapults or 0) == 0 then
		return "consejo_catapulta", {} -- «¿Has probado a agarrar a un compañero con las dos manos?…»
	end
	return "consejo_bien", {}
end

-- Puntuación de una jugada para la repetición (DOC 06 §6.12.2): el servidor envía un ReplayMarker tras cada
-- gol y al final. play = { trapogol, ownGoal, catapult, distance, chain, comebackInRectaFinal, doubleTackle }.
function Scoring.playScore(play, cfg): number
	local S = cfg.Replay.Score
	local v = 0
	if play.trapogol then
		v += S.Trapogol
	end
	if play.ownGoal then
		v += S.Propia
	end
	if play.catapult then
		v += S.Catapulta
	end
	if (play.distance or 0) > cfg.Replay.LongGoalDistance then
		v += S.GolLejano
	end
	if play.chain then
		v += S.Cadena
	end
	if play.comebackInRectaFinal then
		v += S.RemontadaRectaFinal
	end
	if play.doubleTackle then
		v += S.PlacajeDoble
	end
	return v
end

-- ¿Remontada? (ganó tras ir perdiendo por 2 o más)
function Scoring.isComeback(maxDeficit: number, won: boolean): boolean
	return won and maxDeficit >= 2
end

return Scoring
