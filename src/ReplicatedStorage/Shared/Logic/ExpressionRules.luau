--!strict
--[[
	ExpressionRules — reacciones automáticas de la cara (Vol. III DOC 03 §3.18). Lógica pura.

	La expresión equipada es la cara habitual del Blandito. Algunos estados la sustituyen un momento para que el
	cuerpo «actúe»:
	  Caído → Ojos de Espiral (mientras dure) · Lanzado → Sorpresa «O» (hasta aterrizar)
	  Cargando una catapulta → Ceño de Capitán (mientras carga) · Marca un gol → Estrellas en los Ojos (3 s)
	  Gol en propia → se tapa la cara con las manoplas (animación A-30, 2 s) · Comete una falta → Sorpresa «O» (1,5 s)
	  Expulsado → Dormilón (en el banquillo)
	Si la expresión equipada ya es una de estas, se mantiene: quien pagó o ganó «Ojos de Espiral» los ve siempre.
]]

local ExpressionRules = {}

-- Orden de prioridad si coinciden varias reacciones.
local PRIORITY = { "Expulsado", "Caido", "Lanzado", "Gol", "GolPropia", "Falta", "CargaCatapulta" }

local function isAutoFace(faceId: string?, cfg): boolean
	if not faceId then
		return false
	end
	for _, r in cfg.Expressions.Auto do
		if r.face == faceId then
			return true
		end
	end
	return false
end

-- Estado de la cara: `state` = estado del cuerpo; `charging` = cargando catapulta; `events` = { [nombre] = hora }
-- de los eventos puntuales (Gol, GolPropia, Falta). Devuelve (cara a mostrar, animación de cara o nil).
function ExpressionRules.face(equipped: string?, state: string, charging: boolean, events, now: number, cfg)
	local A = cfg.Expressions.Auto
	local active = {}
	if state == "Expulsado" then
		active.Expulsado = true
	end
	if state == "Caido" or state == "Arrastrado" then
		active.Caido = true
	end
	if state == "Lanzado" then
		active.Lanzado = true
	end
	if charging then
		active.CargaCatapulta = true
	end
	for name, at in events or {} do
		local r = A[name]
		if r and type(r.duration) == "number" and now - at >= 0 and now - at < r.duration then
			active[name] = true
		end
	end
	for _, name in PRIORITY do
		if active[name] then
			local r = A[name]
			if r.anim then
				return equipped, r.anim
			end
			if isAutoFace(equipped, cfg) then
				return equipped, nil -- su expresión equipada ya es una de las automáticas: se mantiene
			end
			return r.face, nil
		end
	end
	return equipped, nil
end

ExpressionRules.isAutoFace = isAutoFace

return ExpressionRules
