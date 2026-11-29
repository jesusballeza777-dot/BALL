--[[
	BodyStates — estados del cuerpo y mezcla de control (DOC 02 §2.1 Vol. I; §2.11 Vol. II).

	Estado        Entra cuando                                   Control         Sale
	Erguido       por defecto                                    total           movimiento, impacto, salto
	Corriendo     hay entrada de movimiento (incluye sprint)     total           impacto, giro brusco
	Tambaleo      impacto 18–30 u o giro > 120° en sprint ≥ 90 %  50 %            Erguido o Caído (≤ 0,6 s)
	Caido         impacto > 30 u, aterrizaje duro, placaje       «levantarse»    Levantándose (≥ 0,4 s)
	Levantandose  botón, 1,2 s solo o 0,4 s con ayuda            ninguno         Erguido + 0,5 s de protección
	Aire          salto o caída desde altura                     30 %            aterrizaje
	Lanzado       catapulta, látigo, cañón de aire               manos activas   aterrizaje suave o duro
	Agarrado      un rival lo sujeta                             forcejeo        liberación o 2,0 s
	Arrastrado    un compañero lo remolca caído                  ninguno         soltado
	Colgado       sujeta una estructura sin apoyo                balanceo        soltar
	Expulsado     tercera falta                                  ninguno         vuelve al campo (20 s)

	Protección tras levantarse (D-19 / PH-15): durante 0,5 s no puede volver a ser derribado,
	aunque sí empujado. Evita el bloqueo eterno en el suelo.
]]

local BodyStates = {}

BodyStates.States = {
	"Erguido",
	"Corriendo",
	"Tambaleo",
	"Caido",
	"Levantandose",
	"Aire",
	"Lanzado",
	"Agarrado",
	"Arrastrado",
	"Colgado",
	"Expulsado",
}

-- Aristas de la tabla de estados (columnas «Entra cuando» y «Sale»). Se usan en las pruebas de cobertura.
BodyStates.DiagramEdges = {
	{ "Erguido", "Corriendo" },
	{ "Corriendo", "Erguido" },
	{ "Erguido", "Tambaleo" },
	{ "Corriendo", "Tambaleo" },
	{ "Erguido", "Caido" },
	{ "Corriendo", "Caido" },
	{ "Tambaleo", "Erguido" },
	{ "Tambaleo", "Caido" },
	{ "Erguido", "Aire" },
	{ "Aire", "Erguido" },
	{ "Aire", "Caido" },
	{ "Caido", "Levantandose" },
	{ "Levantandose", "Erguido" },
	{ "Erguido", "Lanzado" },
	{ "Lanzado", "Erguido" },
	{ "Lanzado", "Caido" },
	{ "Erguido", "Agarrado" },
	{ "Agarrado", "Erguido" },
	{ "Caido", "Arrastrado" },
	{ "Arrastrado", "Caido" },
	{ "Erguido", "Colgado" },
	{ "Colgado", "Aire" },
	{ "Erguido", "Expulsado" },
	{ "Expulsado", "Erguido" },
}

-- Aristas legales en tiempo de ejecución = tabla + extensiones necesarias (todas pasan por estados de la tabla).
local LEGAL: { [string]: { [string]: boolean } } = {
	Erguido = {
		Corriendo = true,
		Tambaleo = true,
		Caido = true,
		Aire = true,
		Lanzado = true,
		Agarrado = true,
		Colgado = true,
		Expulsado = true,
	},
	Corriendo = {
		Erguido = true,
		Tambaleo = true,
		Caido = true,
		Aire = true,
		Lanzado = true,
		Agarrado = true,
		Colgado = true,
		Expulsado = true,
	},
	Tambaleo = { Erguido = true, Caido = true, Agarrado = true, Lanzado = true, Expulsado = true },
	Caido = { Levantandose = true, Arrastrado = true, Expulsado = true },
	Levantandose = { Erguido = true, Expulsado = true },
	Aire = {
		Erguido = true,
		Caido = true,
		Tambaleo = true,
		Agarrado = true,
		Colgado = true,
		Lanzado = true,
		Expulsado = true,
	},
	Lanzado = { Erguido = true, Caido = true, Tambaleo = true, Colgado = true, Aire = true, Expulsado = true },
	Agarrado = { Erguido = true, Caido = true, Tambaleo = true, Aire = true, Lanzado = true, Expulsado = true },
	Arrastrado = { Caido = true, Levantandose = true, Expulsado = true },
	Colgado = { Aire = true, Erguido = true, Caido = true, Tambaleo = true, Agarrado = true, Expulsado = true },
	Expulsado = { Erguido = true },
}
BodyStates.Legal = LEGAL

function BodyStates.canTransition(from: string, to: string): boolean
	local row = LEGAL[from]
	return row ~= nil and row[to] == true
end

-- Fracción del control del jugador en cada estado (DOC 02 §2.11). `cfg` = Config.Body.
function BodyStates.control(state: string, cfg): number
	local row = cfg and cfg.StateControl and cfg.StateControl[state]
	return if row then row.control else 0
end

-- Estados en los que la entrada de movimiento mueve el cuerpo (aunque sea parcialmente).
local MOBILE = { Erguido = true, Corriendo = true, Tambaleo = true, Agarrado = true, Aire = true, Colgado = true }
function BodyStates.canMove(state: string): boolean
	return MOBILE[state] == true
end

-- Estados en los que puede usar las manos (el Lanzado tiene las manos activas: atrapa o se cuelga en el aire).
local HANDS =
	{ Erguido = true, Corriendo = true, Tambaleo = true, Agarrado = true, Aire = true, Lanzado = true, Colgado = true }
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
	return state == "Caido" or state == "Levantandose" or state == "Arrastrado"
end

function BodyStates.isAirborne(state: string): boolean
	return state == "Aire" or state == "Lanzado"
end

function BodyStates.isOut(state: string): boolean
	return state == "Expulsado"
end

-- ¿Puede ser derribado ahora? (D-19: no durante Levantándose ni durante la protección de 0,5 s).
function BodyStates.knockable(state: string, now: number, protectedUntil: number?): boolean
	if state == "Levantandose" or state == "Expulsado" or BodyStates.isDown(state) then
		return false
	end
	return now >= (protectedUntil or 0)
end

--[[
	Clasifica un impacto según los umbrales (PH-12 tambaleo 18 u / PH-13 caída 30 u).
	`mult` aplica estabilidad (centro de cadena ×1,5, muralla ×3).
	Con `protected` (protección tras levantarse) nunca derriba ni tambalea: solo empuja.
	Devuelve "none" | "push" | "stumble" | "fall".
]]
function BodyStates.classifyImpact(
	speed: number,
	stumbleThreshold: number,
	fallThreshold: number,
	mult: number?,
	protected: boolean?
)
	local k = mult or 1
	local res = "none"
	if speed >= fallThreshold * k then
		res = "fall"
	elseif speed >= stumbleThreshold * k then
		res = "stumble"
	end
	if protected and res ~= "none" then
		return "push"
	end
	return res
end

--[[
	Giro brusco (PH-06): un giro de más de 120° con el sprint al 90 % o más provoca Tambaleo.
]]
function BodyStates.isSharpTurn(
	speed: number,
	sprintSpeed: number,
	speedFrac: number,
	angleDeg: number,
	limitDeg: number
): boolean
	return speed >= sprintSpeed * speedFrac and angleDeg > limitDeg
end

--[[
	Tiempo hasta levantarse (PH-14): con botón (tras ≥ 0,4 s en el suelo), solo a los 1,2 s,
	o 0,4 s si ayuda un compañero. `minDown` alarga la caída del placador (0,8 / 1,5 s) o el
	aterrizaje duro (1,2 s).
]]
function BodyStates.getUpReady(
	downFor: number,
	pressed: boolean,
	helpedFor: number?,
	cfg: { GetUpAuto: number, GetUpHelped: number, GetUpMinDown: number },
	minDown: number?
)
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
