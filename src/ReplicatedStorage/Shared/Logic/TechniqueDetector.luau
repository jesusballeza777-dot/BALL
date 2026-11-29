--!strict
--[[
	TechniqueDetector — reglas exactas para contar una técnica (Vol. III DOC 02 §2.20; DOC 06 §6.6).

	Lógica pura: el servidor reúne los HECHOS de cada intento (distancia de vuelo, duración de la muralla,
	eslabones, avance de la tortuga…) y este módulo decide si cuenta. Además:
	  · una técnica cuenta como máximo una vez cada 10 s por jugador y técnica [D-47];
	  · solo cuenta en partidos Casual, Ranked y de torneo; el Patio de Entreno y la Liga de Amigos no [D-48].

	| Técnica         | Cuenta cuando…                                               | No cuenta si…                          |
	|-----------------|--------------------------------------------------------------|----------------------------------------|
	| Catapulta       | el proyectil recorre ≥ 12 studs en vuelo                     | se cancela o la interrumpe un placaje  |
	| Muralla         | dura ≥ 1,5 s y frena ≥ 1 contacto rival                      | se forma en el área propia (falta)     |
	| Cadena          | ≥ 3 eslabones durante 1 s, o 2 que recuperan el balón        | —                                      |
	| Tortuga         | el portador abrazado avanza 15 con 2 compañeros a ≤ 4        | pierde el balón antes                  |
	| Escalón humano  | despega de la cabeza de un compañero y supera 8 de altura    | el compañero se mueve a > 2 studs/s    |
	| Látigo          | el último eslabón sale a ≥ 1,3 × la velocidad de sprint      | la cadena no tiene ancla               |
	| Placaje doble   | dos compañeros placan al mismo rival en < 0,3 s y lo derriban| uno de los dos placajes es falta       |
	| Rescate         | ayudas a levantarse a un caído, o lo arrastras ≥ 6 studs     | ya se estaba levantando solo           |
	| Pase mano a mano| entregas el balón a un compañero con un rival a ≤ 6          | —                                      |
]]

local TechniqueDetector = {}

export type Facts = { [string]: any }

-- Devuelve (cuenta, motivo). El motivo sirve para pruebas y telemetría.
function TechniqueDetector.evaluate(technique: string, facts: Facts, cfg): (boolean, string)
	local R = cfg.Mastery.Rules[technique]
	if not R then
		return false, "técnica desconocida"
	end
	local f = facts or {}
	if technique == "Catapulta" then
		if f.cancelled then
			return false, "cancelada"
		end
		if f.interrupted then
			return false, "interrumpida por un placaje"
		end
		if (f.flight or 0) < R.minFlight then
			return false, "vuelo corto"
		end
		return true, "ok"
	elseif technique == "Muralla" then
		if f.inOwnArea then
			return false, "muralla en el área propia (falta)"
		end
		if (f.duration or 0) < R.minDuration then
			return false, "duró poco"
		end
		if (f.contacts or 0) < R.minContacts then
			return false, "no frenó a ningún rival"
		end
		return true, "ok"
	elseif technique == "Cadena" then
		local links = f.links or 0
		if links >= R.minLinks and (f.linkedTime or 0) >= R.linkedTime then
			return true, "ok"
		end
		if links >= R.recoverLinks and f.recoveredBall then
			return true, "ok (recuperó el balón)"
		end
		return false, "cadena corta o breve"
	elseif technique == "Tortuga" then
		if f.lostBall then
			return false, "perdió el balón"
		end
		if not f.hugging then
			return false, "sin abrazo"
		end
		if (f.escortsNear or 0) < R.escorts then
			return false, "sin dos escoltas cerca"
		end
		if (f.advance or 0) < R.advance then
			return false, "avance corto"
		end
		return true, "ok"
	elseif technique == "EscalonHumano" then
		if not f.fromHead then
			return false, "no despegó de una cabeza"
		end
		if (f.partnerSpeed or 0) > R.partnerMaxSpeed then
			return false, "el compañero se movía"
		end
		if (f.height or 0) < R.minHeight then
			return false, "no superó la altura"
		end
		return true, "ok"
	elseif technique == "Latigo" then
		if not f.anchored then
			return false, "la cadena no tiene ancla"
		end
		if (f.releaseSpeed or 0) < R.minSprintMult * (f.sprintSpeed or math.huge) then
			return false, "salida lenta"
		end
		return true, "ok"
	elseif technique == "PlacajeDoble" then
		if f.anyFoul then
			return false, "uno de los placajes es falta"
		end
		if not f.knockedDown then
			return false, "no lo derribaron"
		end
		if (f.gap or math.huge) >= R.window then
			return false, "placajes separados"
		end
		return true, "ok"
	elseif technique == "Rescate" then
		if f.alreadyRising then
			return false, "ya se levantaba solo"
		end
		if f.helpedUp or (f.dragged or 0) >= R.dragDistance then
			return true, "ok"
		end
		return false, "ni lo levantó ni lo arrastró"
	elseif technique == "PaseManoAMano" then
		if (f.rivalDistance or math.huge) <= R.rivalRadius then
			return true, "ok"
		end
		return false, "sin presión rival"
	end
	return false, "técnica desconocida"
end

-- ¿Cuentan las técnicas en este modo? (D-48)
function TechniqueDetector.countsIn(mode: string?, cfg): boolean
	return mode ~= nil and cfg.Mastery.CountsInModes[mode] == true
end

-- Limitador «una vez cada 10 s por jugador y técnica» (D-47).
export type Tracker = { last: { [string]: number }, cooldown: number }

function TechniqueDetector.newTracker(cfg): Tracker
	return { last = {}, cooldown = cfg.Mastery.CountCooldown }
end

function TechniqueDetector.tryCount(tracker: Tracker, playerKey: string, technique: string, now: number): boolean
	local key = playerKey .. "|" .. technique
	local prev = tracker.last[key]
	if prev and now - prev < tracker.cooldown then
		return false
	end
	tracker.last[key] = now
	return true
end

return TechniqueDetector
