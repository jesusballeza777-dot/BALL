--!strict
-- MoldRules: reglas puras de los MOLDES del prompt 24 «Los del Estante» (U-11). Sin servicios de Roblox.
-- Datos en Config.Molds. Un molde cambia la cabeza y los apéndices; del cuello hacia abajo es el cuerpo del M-00
-- y la hitbox es la misma para todos (QA-05 / QA-46). La economía (precios, obtención) se decide al final.
local MoldRules = {}

-- Datos de un molde con su herencia (variantes VR-xx y conjuntos CJ-xx parten de su molde base).
function MoldRules.spec(id: string, cfg)
	local M = cfg.Molds.List
	local d = M[id]
	if not d then
		d = M[cfg.Molds.Default]
		id = cfg.Molds.Default
	end
	local out = { id = id }
	if d.base then
		for k, v in M[d.base] do
			out[k] = v
		end
		out.baseId = d.base
	end
	for k, v in d do
		out[k] = v
	end
	out.id = id
	return out
end

-- Con el interruptor apagado, cualquier molde se trata como el M-00 (el juego queda como antes).
function MoldRules.effective(id: string?, switchOn: boolean, cfg): string
	if not switchOn or type(id) ~= "string" or not cfg.Molds.List[id] then
		return cfg.Molds.Default
	end
	return id
end

-- [QA-46] Envolvente: las medidas (altura total, ancho total, cola por detrás, apéndice plegado) caben.
function MoldRules.withinEnvelope(
	m: { height: number, width: number, tailBack: number?, appendixDepth: number? },
	cfg
): (boolean, string?)
	local E = cfg.Molds.Envelope
	if m.height > E.height + 1e-6 then
		return false, "altura"
	elseif m.width > E.width + 1e-6 then
		return false, "ancho"
	elseif (m.tailBack or 0) > E.tailBack + 1e-6 then
		return false, "cola"
	elseif (m.appendixDepth or 0) > E.appendixDepth + 1e-6 then
		return false, "apendice"
	end
	return true, nil
end

-- [QA-47] Fracción del frontal del torso que tapan las piezas (anchos en studs sobre el torso de 2,2).
function MoldRules.frontCover(widths: { number }, cfg): number
	local torso = cfg.BodyParts.UpperTorso.size[1]
	local sum = 0
	for _, w in widths do
		sum += w
	end
	return sum / torso
end

function MoldRules.frontOk(widths: { number }, cfg): boolean
	return MoldRules.frontCover(widths, cfg) <= cfg.Molds.FrontCoverMax + 1e-9
end

-- [§6.3 / QA-54] Qué hace un sombrero en este molde: "Encima", "Aplasta" o "Incompatible".
function MoldRules.hatRule(id: string, cfg): string
	return MoldRules.spec(id, cfg).hats or "Encima"
end

-- [§4 / QA-49] Accesorios de serie que caben en partido junto a los que lleva el jugador.
function MoldRules.matchAccessories(id: string, playerCount: number, cfg): number
	local acc = MoldRules.spec(id, cfg).acc
	local n = if type(acc) == "table" then #acc else 0
	return math.max(0, math.min(n, cfg.Molds.MatchAccessories - playerCount))
end

-- [§6.7 / QA-55] Apéndice mayor desplegado solo fuera del juego activo.
local OPEN_CONTEXTS =
	{ Entrada = true, Gol = true, Celebracion = true, Vestidor = true, Presentacion = true, Final = true }
function MoldRules.appendixOpen(context: string): boolean
	return OPEN_CONTEXTS[context] == true
end

-- [§6.9 / QA-59] La utilería de mano solo se ve en gestos, celebraciones, poses y el Vestidor.
local PROP_CONTEXTS = { Gesto = true, Celebracion = true, Pose = true, Vestidor = true }
function MoldRules.propVisible(id: string, context: string, cfg): boolean
	return MoldRules.spec(id, cfg).prop ~= nil and PROP_CONTEXTS[context] == true
end

-- [Validación en el servidor] ¿Se puede equipar este molde? (existe e interruptor encendido; la posesión se
-- decidirá con la economía: por ahora todos están disponibles).
function MoldRules.canEquip(id: any, switchOn: boolean, cfg): (boolean, string?)
	if type(id) ~= "string" or not cfg.Molds.List[id] then
		return false, "no existe"
	end
	if not switchOn and id ~= cfg.Molds.Default then
		return false, "moldes apagados"
	end
	return true, nil
end

return MoldRules
