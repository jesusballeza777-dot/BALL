--[[
	TackleRules — tipos de placaje, efectos y legalidad (DOC 02 §2.3; DOC 04 regla 10 y §4.10 del Vol. II).

	| Tipo       | Requisito                       | Efecto                                       | Riesgo                    |
	| Empujón    | Contacto                        | Tambaleo                                     | Bajo                      |
	| En carrera | Sprint ≥ 70 % y ventana 0,25 s  | Derribo; el balón cae salvo si va abrazado   | Si falla, caído 0,8 s     |
	| En plancha | Desde el aire                   | Derribo amplio                               | Placador caído 1,5 s      |
	| Doble      | 2 placadores en < 0,3 s         | Derribo y balón suelto                       | Deja dos huecos           |
]]

local TackleRules = {}

-- Decide el tipo de placaje al pulsar el botón.
function TackleRules.classify(inAir: boolean, speed: number, sprintSpeed: number, sprintFrac: number): string
	if inAir then
		return "Plancha"
	end
	if speed >= sprintSpeed * sprintFrac then
		return "Carrera"
	end
	return "Empujon"
end

-- Efecto sobre el objetivo y sobre el placador.
-- Devuelve { target = "stumble"|"fall"|"none", dropBall = bool, forceDrop = bool, tacklerDown = number? }
function TackleRules.outcome(kind: string, hit: boolean, targetHugsBall: boolean, cfg)
	if kind == "Empujon" then
		return { target = if hit then "stumble" else "none", dropBall = false, forceDrop = false, tacklerDown = nil }
	elseif kind == "Carrera" then
		if hit then
			return { target = "fall", dropBall = not targetHugsBall, forceDrop = false, tacklerDown = nil }
		end
		return { target = "none", dropBall = false, forceDrop = false, tacklerDown = cfg.Tackle.FailDown }
	elseif kind == "Plancha" then
		-- El placador en plancha queda caído 1,5 s acierte o no.
		return {
			target = if hit then "fall" else "none",
			dropBall = hit and not targetHugsBall,
			forceDrop = false,
			tacklerDown = cfg.Tackle.DiveDown,
		}
	elseif kind == "Doble" then
		return { target = "fall", dropBall = true, forceDrop = true, tacklerDown = nil }
	end
	return { target = "none", dropBall = false, forceDrop = false, tacklerDown = nil }
end

-- ¿Es un placaje doble? (segundo placador distinto, mismo equipo, < 0,3 s)
function TackleRules.isDouble(
	prevHitTime: number?,
	prevTacklerId: any,
	now: number,
	tacklerId: any,
	window: number
): boolean
	if prevHitTime == nil or prevTacklerId == nil or prevTacklerId == tacklerId then
		return false
	end
	return (now - prevHitTime) < window
end

--[[
	Legalidad (DOC 04 regla 10 y §4.10, Vol. II):
	  - placaje fantasma: placaje con contacto sobre un jugador SIN balón cuando el balón está a más de
	    21 studs (PH-35 / E-05). Aplica a los cuatro tipos: el empujón es un placaje (botón), no un choque;
	  - placaje por la espalda: placaje EN CARRERA cuyo vector de impacto cae en el cono trasero de 90°
	    de un jugador SIN balón (D-16). Al portador sí se le puede placar por la espalda.
	`targetLook` es el vector de mirada del objetivo; `fromTackler` = objetivo − placador.
	Devuelve nil si es legal o el FoulKind.
]]
function TackleRules.isBehind(targetLook: Vector3, fromTackler: Vector3, coneDeg: number): boolean
	local a = Vector3.new(targetLook.X, 0, targetLook.Z)
	local b = Vector3.new(fromTackler.X, 0, fromTackler.Z)
	if a.Magnitude < 1e-3 or b.Magnitude < 1e-3 then
		return false
	end
	-- Si el vector placador→objetivo apunta hacia donde mira el objetivo, el placador llega por detrás.
	local ang = math.deg(math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)))
	return ang < coneDeg / 2
end

function TackleRules.foulFor(
	kind: string,
	targetCarries: boolean,
	ballDistance: number,
	targetLook: Vector3,
	fromTackler: Vector3,
	cfg
): string?
	if targetCarries then
		return nil -- al portador se le puede placar siempre (también por la espalda)
	end
	if ballDistance > cfg.Tackle.NonCarrierBallMax then
		return "PlacajeFantasma"
	end
	if kind == "Carrera" and TackleRules.isBehind(targetLook, fromTackler, cfg.Tackle.BehindConeDeg) then
		return "PlacajeEspalda"
	end
	return nil
end

-- Un placaje en carrera que golpea un eslabón central rompe la cadena (DOC 02 §2.14).
function TackleRules.breaksChain(kind: string, targetIsCentralLink: boolean): boolean
	return kind == "Carrera" and targetIsCentralLink
end

return TackleRules
