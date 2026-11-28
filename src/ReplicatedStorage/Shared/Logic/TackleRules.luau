--[[
	TackleRules — tipos de placaje, efectos y legalidad (DOC 02 §2.3, DOC 04 §4.2).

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
		return { target = if hit then "fall" else "none", dropBall = hit and not targetHugsBall, forceDrop = false, tacklerDown = cfg.Tackle.DiveDown }
	elseif kind == "Doble" then
		return { target = "fall", dropBall = true, forceDrop = true, tacklerDown = nil }
	end
	return { target = "none", dropBall = false, forceDrop = false, tacklerDown = nil }
end

-- ¿Es un placaje doble? (segundo placador distinto, mismo equipo, < 0,3 s)
function TackleRules.isDouble(prevHitTime: number?, prevTacklerId: any, now: number, tacklerId: any, window: number): boolean
	if prevHitTime == nil or prevTacklerId == nil or prevTacklerId == tacklerId then
		return false
	end
	return (now - prevHitTime) < window
end

--[[
	Legalidad (DOC 04 §4.2 faltas + DOC 02 §2.3):
	  - placaje fantasma: placar a quien NO lleva el balón cuando el balón está a más de 6 m;
	  - placaje por la espalda en sprint (en carrera, desde atrás).
	`targetLook` es el vector de mirada del objetivo; `fromTackler` = objetivo − placador.
	Devuelve nil si es legal o el FoulKind.
]]
function TackleRules.foulFor(kind: string, targetCarries: boolean, ballDistance: number, targetLook: Vector3, fromTackler: Vector3, cfg): string?
	if kind == "Empujon" then
		return nil -- el empujón por contacto no es placaje sancionable
	end
	if not targetCarries and ballDistance > cfg.Tackle.NonCarrierBallMax then
		return "PlacajeFantasma"
	end
	if kind == "Carrera" then
		local a = Vector3.new(targetLook.X, 0, targetLook.Z)
		local b = Vector3.new(fromTackler.X, 0, fromTackler.Z)
		if a.Magnitude > 1e-3 and b.Magnitude > 1e-3 then
			local ang = math.deg(math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)))
			-- Si el vector placador→objetivo apunta en la misma dirección que mira el objetivo,
			-- el placador llega por detrás.
			if ang < cfg.Tackle.BehindAngleDeg then
				return "PlacajeEspalda"
			end
		end
	end
	return nil
end

return TackleRules
