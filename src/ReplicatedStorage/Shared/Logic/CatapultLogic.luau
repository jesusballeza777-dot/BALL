--[[
	CatapultLogic — catapulta (DOC 02 §2.4, DOC 04 §4.1–4.3).

	El lanzador sujeta al proyectil con las dos manos.
	  1. Carga de 0,4 a 1,2 s, con el arco de vuelo visible.
	  2. Suelta.
	  3. El proyectil puede llevar el balón.
	Durante los primeros 0,3 s el proyectil puede cancelar. Un placaje al lanzador la interrumpe.
	Niveles: básica → con balón → con rebote en colchoneta → triple.
	El Muelle carga un 20 % más rápido. El Trapogol (catapulta con balón) vale 2 y solo cuenta a ≤ 15 m.

	Diagrama: Propuesta → (proyectil suelta ≤0,3 s) Cancelada | Carga → (placaje al lanzador) Interrumpida | (soltar) Vuelo
]]

local CatapultLogic = {}

CatapultLogic.Phases = { "Propuesta", "Carga", "Cancelada", "Interrumpida", "Vuelo" }

-- Factor de velocidad de carga según la posición del lanzador.
function CatapultLogic.chargeRate(position: string?, cfg): number
	if position == "Muelle" then
		return 1 + cfg.Catapult.MuelleChargeBonus
	end
	return 1
end

-- Fase actual a partir del tiempo transcurrido desde que el lanzador cerró las dos manos.
function CatapultLogic.phase(elapsed: number, cfg): string
	if elapsed < cfg.Catapult.CancelWindow then
		return "Propuesta"
	end
	return "Carga"
end

-- ¿Puede cancelar el proyectil ahora?
function CatapultLogic.canCancel(elapsed: number, cfg): boolean
	return elapsed <= cfg.Catapult.CancelWindow
end

-- Fracción de carga 0..1 (0 = 0,4 s, 1 = 1,2 s; ajustado por el Muelle).
-- Devuelve nil si aún no se alcanzó la carga mínima (soltar = cancelar sin vuelo).
function CatapultLogic.chargeFraction(elapsed: number, rate: number, cfg): number?
	local effective = elapsed * rate
	if effective < cfg.Catapult.ChargeMin then
		return nil
	end
	local span = cfg.Catapult.ChargeMax - cfg.Catapult.ChargeMin
	return math.clamp((effective - cfg.Catapult.ChargeMin) / span, 0, 1)
end

-- Velocidad de lanzamiento (vector) a partir de la fracción y la dirección horizontal.
function CatapultLogic.launchVelocity(fraction: number, forward: Vector3, cfg): Vector3
	local speed = cfg.Catapult.MinSpeed + (cfg.Catapult.MaxSpeed - cfg.Catapult.MinSpeed) * fraction
	local f = Vector3.new(forward.X, 0, forward.Z)
	if f.Magnitude < 1e-3 then
		f = Vector3.new(0, 0, -1)
	end
	f = f.Unit
	local pitch = math.rad(cfg.Catapult.PitchDeg)
	return f * (speed * math.cos(pitch)) + Vector3.new(0, speed * math.sin(pitch), 0)
end

-- ¿Cuenta como Trapogol? (DOC 04 §4.2/§4.3)
-- Requiere: proyectil del equipo que marca, con balón al despegar, dentro del vuelo o del margen
-- tras aterrizar, y lanzamiento a ≤ 15 m de la línea de gol rival.
function CatapultLogic.isTrapogol(flight, scoringTeam: string, now: number, cfg): boolean
	if not flight or not flight.hadBall then
		return false
	end
	if flight.team ~= scoringTeam then
		return false
	end
	if flight.launchDistanceToGoal > cfg.Catapult.TrapogolMaxDistance then
		return false
	end
	if flight.landedAt and (now - flight.landedAt) > cfg.Catapult.FlightGrace then
		return false
	end
	return true
end

-- Nivel de maestría de la catapulta (para técnicas y comentarios).
function CatapultLogic.level(flight): string
	if not flight then
		return "basica"
	end
	if flight.hadBall and flight.bounced and flight.scored then
		return "triple" -- P-07: balón + rebote + gol
	elseif flight.bounced then
		return "rebote"
	elseif flight.hadBall then
		return "balon"
	end
	return "basica"
end

return CatapultLogic
