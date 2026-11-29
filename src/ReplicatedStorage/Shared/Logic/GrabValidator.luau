--[[
	GrabValidator — validación de agarres (DOC 02 §2.12; E-03; DOC 06 §6.6 GrabSystem; QA-01).

	E-03: alcance asistido de 4 studs desde el hombro con cono de 35°. El servidor acepta hasta 5 studs
	más 1 stud de tolerancia por latencia. QA-01 falla si hay un agarre a más de 6 studs.
	Las distancias se miden desde el hombro hasta la superficie del objetivo (el balón es una esfera de 8).

	La función es pura: recibe una descripción geométrica y devuelve (ok, motivo).
	El servidor la usa con SUS posiciones; el cliente solo la usa para resaltar objetivos.
]]

local Geometry = require(script.Parent.Parent.Util.Geometry)

local GrabValidator = {}

export type Request = {
	origin: Vector3, -- hombro / origen de la mano
	facing: Vector3, -- hacia dónde mira el Blandito
	targetPoint: Vector3, -- centro del objetivo (o punto más cercano de la estructura)
	targetRadius: number?, -- radio a descontar (el balón: 4 studs)
	kind: string, -- "Balon" | "Companero" | "Rival" | "Estructura"
	otherHandKind: string, -- lo que sujeta la otra mano
	stamina: number,
	rivalHandsOnTarget: number?, -- manos rivales ya sobre el objetivo
	bodyCanUseHands: boolean,
	targetIsDown: boolean?,
	isAssist: boolean?, -- true = cálculo del cliente (4 studs); false = validación del servidor (5 + 1)
}

-- Alcance efectivo según quién calcula (cliente = asistido; servidor = máximo + tolerancia).
function GrabValidator.range(cfg, isAssist: boolean?): number
	if isAssist then
		return cfg.Hands.AssistReach
	end
	return cfg.Hands.ServerMaxRange + cfg.Hands.LatencyTolerance
end

function GrabValidator.validate(req: Request, cfg): (boolean, string?)
	if not req.bodyCanUseHands then
		return false, "cuerpo"
	end
	if typeof(req.origin) ~= "Vector3" or typeof(req.targetPoint) ~= "Vector3" or typeof(req.facing) ~= "Vector3" then
		return false, "datos"
	end
	-- NaN / infinito (entrada manipulada)
	local d = req.targetPoint - req.origin
	if d.Magnitude ~= d.Magnitude or d.Magnitude == math.huge then
		return false, "datos"
	end

	local radius = math.max(req.targetRadius or 0, 0)
	if radius ~= radius or radius == math.huge then
		return false, "datos"
	end
	local surfaceDist = math.max(d.Magnitude - radius, 0)

	-- Límite absoluto de QA-01 (nunca más de 6 studs), pase lo que pase con la tolerancia.
	if surfaceDist > cfg.Hands.QARejectRange then
		return false, "distancia"
	end

	local range = GrabValidator.range(cfg, req.isAssist)
	local cone = cfg.Hands.AssistConeDeg + (if req.isAssist then 0 else cfg.Hands.ServerConeToleranceDeg)
	local inside, dist = Geometry.inCone(req.origin, req.facing, req.targetPoint, cone, range, radius)
	if dist > range then
		return false, "distancia"
	end
	if not inside then
		return false, "cono"
	end

	if req.kind == "Rival" then
		if req.stamina <= 0 then
			return false, "resistencia"
		end
		if (req.rivalHandsOnTarget or 0) >= cfg.Hands.MaxRivalHandsOnPlayer then
			return false, "dos_manos"
		end
	end

	return true, nil
end

-- Puntuación para elegir entre varios objetivos válidos (menor = mejor).
-- Prioridad: balón > compañero > rival > estructura, luego distancia y ángulo.
local KIND_BIAS = { Balon = 0, Companero = 2.5, Rival = 3, Estructura = 6 }
function GrabValidator.score(kind: string, dist: number, angle: number): number
	return (KIND_BIAS[kind] or 5) + dist + angle * 0.05
end

-- Mano tendida (D-20): ¿hay un compañero a menos de 6 studs al que estirar el brazo?
function GrabValidator.reachOut(origin: Vector3, mates: { Vector3 }, cfg): (number?, number?)
	local best, bestDist = nil, cfg.Hands.ReachOutRange
	for i, p in mates do
		local dist = (p - origin).Magnitude
		if dist <= bestDist then
			best, bestDist = i, dist
		end
	end
	return best, if best then bestDist else nil
end

return GrabValidator
