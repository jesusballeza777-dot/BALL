--[[
	GrabValidator — validación de agarres (DOC 02 §2.2, DOC 06 §6.3 contrato Grab).

	Contrato: "Distancia ≤ 2,4 m, cono, resistencia y 2 manos como máximo".
	Aceptación: "0 agarres a más de 3 m en 1.000 intentos manipulados" (QA-01).

	La función es pura: recibe una descripción geométrica y devuelve (ok, motivo).
	El servidor la usa con SUS posiciones; el cliente solo la usa para resaltar objetivos.
]]

local Geometry = require(script.Parent.Parent.Util.Geometry)

local GrabValidator = {}

export type Request = {
	origin: Vector3, -- hombro / origen de la mano
	facing: Vector3, -- hacia dónde mira el Blandito
	targetPoint: Vector3, -- centro del objetivo (o punto más cercano de la estructura)
	targetRadius: number?, -- radio a descontar (el balón es una esfera de 2,4 m)
	kind: string, -- "Balon" | "Companero" | "Rival" | "Estructura"
	otherHandKind: string, -- lo que sujeta la otra mano
	stamina: number,
	rivalHandsOnTarget: number?, -- manos rivales ya sobre el objetivo
	bodyCanUseHands: boolean,
	targetIsDown: boolean?,
	isAssist: boolean?, -- true = cálculo del cliente (2,2 m); false = validación del servidor (2,4 m)
}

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
	local surfaceDist = math.max(d.Magnitude - radius, 0)

	-- Límite absoluto de QA-01 (nunca más de 3 m).
	if surfaceDist > cfg.Hands.AbsoluteRejectRange then
		return false, "distancia"
	end

	local range = if req.isAssist then cfg.Hands.AssistRange else cfg.Hands.ServerMaxRange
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

return GrabValidator
