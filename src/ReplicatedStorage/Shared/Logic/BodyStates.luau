--[[
	BodyStates — máquina de estados del cuerpo (DOC 02 §2.1, diagrama).

	Erguido ⇄ Corriendo
	Corriendo → Tambaleo        (impacto > umbral o giro brusco)
	Tambaleo  → Erguido         (≤ 0,6 s)
	Tambaleo  → Caido           (impacto > umbral2)
	Erguido   → Agarrado        (rival sujeta)       Agarrado → Erguido (forcejeo o 2,0 s)
	Erguido   → Aire            (salto / lanzado)    Aire → Erguido (aterrizaje suave)
	Aire      → Caido           (aterrizaje duro)
	Caido     → Levantandose    (botón / 1,2 s / ayuda)
	Levantandose → Erguido

	Extensiones explícitas (todas pasan por estados del diagrama): desde Corriendo se puede
	saltar/ser agarrado igual que desde Erguido, y un impacto fuerte derriba también desde
	Erguido/Corriendo/Agarrado (DOC 02 §2.3: placaje en carrera = "Derribo").
]]

local BodyStates = {}

BodyStates.States = { "Erguido", "Corriendo", "Tambaleo", "Agarrado", "Aire", "Caido", "Levantandose" }

-- Aristas del diagrama original (DOC 02 §2.1). Se usan en las pruebas de cobertura.
BodyStates.DiagramEdges = {
	{ "Erguido", "Corriendo" },
	{ "Corriendo", "Erguido" },
	{ "Corriendo", "Tambaleo" },
	{ "Tambaleo", "Erguido" },
	{ "Tambaleo", "Caido" },
	{ "Erguido", "Agarrado" },
	{ "Agarrado", "Erguido" },
	{ "Erguido", "Aire" },
	{ "Aire", "Erguido" },
	{ "Aire", "Caido" },
	{ "Caido", "Levantandose" },
	{ "Levantandose", "Erguido" },
}

-- Aristas legales en tiempo de ejecución = diagrama + extensiones documentadas.
local LEGAL: { [string]: { [string]: boolean } } = {
	Erguido = { Corriendo = true, Agarrado = true, Aire = true, Tambaleo = true, Caido = true },
	Corriendo = { Erguido = true, Tambaleo = true, Agarrado = true, Aire = true, Caido = true },
	Tambaleo = { Erguido = true, Caido = true, Agarrado = true },
	Agarrado = { Erguido = true, Caido = true, Tambaleo = true, Aire = true },
	Aire = { Erguido = true, Caido = true, Agarrado = true },
	Caido = { Levantandose = true },
	Levantandose = { Erguido = true, Caido = true },
}
BodyStates.Legal = LEGAL

function BodyStates.canTransition(from: string, to: string): boolean
	local row = LEGAL[from]
	return row ~= nil and row[to] == true
end

-- Estados en los que el jugador controla su movimiento.
local MOBILE = { Erguido = true, Corriendo = true, Tambaleo = true, Agarrado = true }
function BodyStates.canMove(state: string): boolean
	return MOBILE[state] == true
end

-- Estados en los que puede usar las manos.
local HANDS = { Erguido = true, Corriendo = true, Tambaleo = true, Agarrado = true, Aire = true }
function BodyStates.canUseHands(state: string): boolean
	return HANDS[state] == true
end

function BodyStates.canTackle(state: string): boolean
	return state == "Erguido" or state == "Corriendo" or state == "Aire"
end

function BodyStates.canJump(state: string): boolean
	return state == "Erguido" or state == "Corriendo"
end

function BodyStates.isDown(state: string): boolean
	return state == "Caido" or state == "Levantandose"
end

--[[
	Clasifica un impacto según los umbrales de DOC 02 §2.7 (18 tambaleo / 30 caída).
	`mult` aplica estabilidad (centro de cadena ×1,5, muralla ×3).
	Devuelve "none" | "stumble" | "fall".
]]
function BodyStates.classifyImpact(speed: number, stumbleThreshold: number, fallThreshold: number, mult: number?)
	local k = mult or 1
	if speed >= fallThreshold * k then
		return "fall"
	elseif speed >= stumbleThreshold * k then
		return "stumble"
	end
	return "none"
end

--[[
	Inercia (DOC 02 §2.1): un giro de más de 120° a toda velocidad provoca tambaleo.
]]
function BodyStates.isSharpTurn(speed: number, sprintSpeed: number, speedFrac: number, angleDeg: number, limitDeg: number): boolean
	return speed >= sprintSpeed * speedFrac and angleDeg > limitDeg
end

--[[
	Tiempo hasta levantarse (DOC 02 §2.1/§2.7): con botón (tras un mínimo), solo a los 1,2 s,
	o 0,4 s si ayuda un compañero. `minDown` alarga la caída del placador (0,8 / 1,5 s).
]]
function BodyStates.getUpReady(downFor: number, pressed: boolean, helpedFor: number?, cfg: { GetUpAuto: number, GetUpHelped: number, GetUpMinDown: number }, minDown: number?)
	local floor = math.max(minDown or 0, 0)
	if helpedFor and helpedFor >= cfg.GetUpHelped and downFor >= math.min(floor, cfg.GetUpHelped) then
		return true, "ayuda"
	end
	if downFor >= math.max(cfg.GetUpAuto, floor) then
		return true, "auto"
	end
	if pressed and downFor >= math.max(cfg.GetUpMinDown, floor) then
		return true, "boton"
	end
	return false, nil
end

return BodyStates
