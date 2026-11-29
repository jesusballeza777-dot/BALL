--[[
	CatapultLogic — la catapulta en detalle (DOC 02 §2.4 Vol. I; DOC 02 §2.13 Vol. II).

	Roles: el lanzador agarra al compañero con las dos manos, apunta con la cámara y carga; el proyectil
	puede cancelar en 0,3 s y en vuelo usa las manos; un tercero opcional ancla al lanzador (triple, +20 %).

	Trayectoria (PROP §2.13): la carga fija el ALCANCE entre 15 y 50 studs (55 si el lanzador es Muelle).
	El ángulo sale de la inclinación de la cámara, limitado a 25°–60°. El servidor calcula la velocidad de
	salida a partir de la gravedad configurada: el alcance se diseña en studs, no en fuerzas (QA-32).

	Límites anti-abuso (PH-54): el lanzador no vuelve a lanzar en 3 s; el proyectil no puede ser lanzado
	hasta 2 s después de aterrizar.

	Trapogol (regla 7.3): el último jugador que tocó el balón antes de entrar era un proyectil en vuelo,
	lanzado por un compañero que estaba en CAMPO RIVAL al soltarlo (E-05).

	Diagrama: Propuesta → (proyectil suelta ≤ 0,3 s) Cancelada | Carga → (placaje al lanzador) Interrumpida
	          | (soltar) Vuelo
]]

local CatapultLogic = {}

CatapultLogic.Phases = { "Propuesta", "Carga", "Cancelada", "Interrumpida", "Vuelo" }

-- Niveles de dominio (§2.13): 1 Básica (Bronce) · 2 Con balón (Plata, habilita el Trapogol) ·
-- 3 Con rebote («Muelle de Oro») · 4 Triple («Triple Salto»).
CatapultLogic.Levels = { "basica", "balon", "rebote", "triple" }

-- Factor de velocidad de carga según la posición del lanzador (PH-52).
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

-- ¿Puede cancelar el proyectil ahora? (PH-53; QA-14: cancela a 0,29 s, no a 0,31 s)
function CatapultLogic.canCancel(elapsed: number, cfg): boolean
	return elapsed < cfg.Catapult.CancelWindow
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

-- Alcance en studs para una carga (PH-51/PH-52 y triple +20 %).
function CatapultLogic.range(fraction: number, position: string?, triple: boolean?, cfg): number
	local C = cfg.Catapult
	local maxRange = C.RangeMax + (if position == "Muelle" then C.MuelleRangeBonus else 0)
	local r = C.RangeMin + (maxRange - C.RangeMin) * math.clamp(fraction, 0, 1)
	if triple then
		r *= 1 + C.TripleRangeBonus
	end
	return r
end

-- Ángulo de salida a partir de la inclinación de la cámara (grados; positivo = mirando hacia arriba).
-- La cámara mira hacia abajo en juego normal, así que se usa el valor absoluto acotado a 25°–60°.
function CatapultLogic.pitchFromCamera(cameraPitchDeg: number?, cfg): number
	local C = cfg.Catapult
	local p = cameraPitchDeg
	if type(p) ~= "number" or p ~= p then
		p = (C.PitchMinDeg + C.PitchMaxDeg) / 2
	end
	return math.clamp(math.abs(p :: number), C.PitchMinDeg, C.PitchMaxDeg)
end

-- Velocidad de salida para recorrer `range` studs en suelo llano con `pitchDeg` y la gravedad configurada:
-- R = v² · sin(2θ) / g  ⇒  v = √(R · g / sin 2θ).
function CatapultLogic.launchSpeed(range: number, pitchDeg: number, gravity: number): number
	local s2 = math.sin(math.rad(2 * pitchDeg))
	return math.sqrt(math.max(range, 0) * gravity / math.max(s2, 1e-3))
end

-- Vector de velocidad de lanzamiento.
function CatapultLogic.launchVelocity(range: number, pitchDeg: number, forward: Vector3, gravity: number): Vector3
	local f = Vector3.new(forward.X, 0, forward.Z)
	if f.Magnitude < 1e-3 then
		f = Vector3.new(0, 0, -1)
	end
	f = f.Unit
	local speed = CatapultLogic.launchSpeed(range, pitchDeg, gravity)
	local pitch = math.rad(pitchDeg)
	return f * (speed * math.cos(pitch)) + Vector3.new(0, speed * math.sin(pitch), 0)
end

-- Alcance real (suelo llano) de una velocidad: el servidor lo usa para rechazar fuerzas falsificadas (QA-32).
function CatapultLogic.rangeOf(velocity: Vector3, gravity: number): number
	local h = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	return 2 * h * math.max(velocity.Y, 0) / gravity
end

-- ¿Está la posición `x` en campo rival para el equipo de lado `side` (−1 izquierda, +1 derecha)?
function CatapultLogic.inRivalHalf(x: number, side: number): boolean
	return x * side < 0
end

-- Enfriamientos (PH-54).
function CatapultLogic.launcherReady(lastLaunchAt: number?, now: number, cfg): boolean
	return lastLaunchAt == nil or now - lastLaunchAt >= cfg.Catapult.LauncherCooldown
end

function CatapultLogic.projectileReady(lastLandedAt: number?, now: number, cfg): boolean
	return lastLandedAt == nil or now - lastLandedAt >= cfg.Catapult.ProjectileCooldown
end

--[[
	¿Cuenta como Trapogol? (regla 7.3)
	flight = { team, touchedBall (llevó o atrapó el balón en vuelo), launchedFromRivalHalf, landedAt? }
	La entrada del balón tiene que llegar mientras el proyectil vuela (con un margen de FlightGrace tras
	aterrizar para el balón que ya iba hacia la portería [PROTO]). Un gol en propia puerta nunca es Trapogol.
]]
function CatapultLogic.isTrapogol(flight, scoringTeam: string, now: number, cfg): boolean
	if not flight or not flight.touchedBall then
		return false
	end
	if flight.team ~= scoringTeam then
		return false
	end
	if not flight.launchedFromRivalHalf then
		return false
	end
	if flight.landedAt and (now - flight.landedAt) > cfg.Catapult.FlightGrace then
		return false
	end
	return true
end

-- Nivel de dominio alcanzado por un vuelo (§2.13).
function CatapultLogic.level(flight): string
	if not flight then
		return "basica"
	end
	if flight.triple then
		return "triple"
	elseif flight.bounced then
		return "rebote"
	elseif flight.touchedBall then
		return "balon"
	end
	return "basica"
end

return CatapultLogic
