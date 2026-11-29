--[[
	BotBrain — decisión de los bots por utilidad (DOC 04 §4.15, Vol. II) [D-33].

	Un bot es un jugador sin mando, no un personaje con trampas: decide intenciones (moverse, manos, placar,
	lanzar) que pasan por la MISMA tubería que las de un humano. Capas: percepción (10 Hz) → decisión
	(10 Hz + retardo de reacción del nivel) → ejecución (cada tick, en el servidor).
	Prioridades por posición (de mayor a menor):
	  Portero-Ancla: cubrir el centro de la portería · abrazar el balón en su área · colgarse del larguero ante
	                 una catapulta rival · ancla de cadena en rescates.
	  Muelle:        buscar un proyectil libre en campo rival · catapulta si hay un compañero a < 4 studs y el
	                 camino está bloqueado · si no, pase largo.
	  Corredor:      recoger el balón suelto · llevarlo de lado en espacio libre y abrazarlo bajo presión ·
	                 placar al portador a < 8 studs · tender la mano para cadenas.
	Pizarra por equipo: un solo perseguidor del balón suelto; nadie más persigue.
	Sin faltas: placa al que no lleva balón solo con el balón a ≤ 21 studs; nunca por la espalda en carrera a
	quien no lleva balón; suelta a los rivales antes de 1,1 s.
	Módulo PURO: recibe una vista del mundo (coordenadas locales del campo) y devuelve un objetivo.
]]

local BotBrain = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function dist(a: Vector3, b: Vector3): number
	return flat(a - b).Magnitude
end

-- ¿El vector de `from` a `to` llega por la espalda de alguien que mira `look`? (cono trasero de 90°)
local function behind(look: Vector3, from: Vector3, to: Vector3): boolean
	local a = flat(look)
	local b = flat(to - from)
	if a.Magnitude < 1e-3 or b.Magnitude < 1e-3 then
		return false
	end
	return a.Unit:Dot(b.Unit) > math.cos(math.rad(45))
end
BotBrain.behind = behind

-- ¿Placaje legal? (regla 10)
function BotBrain.legalTackle(target, ballPos: Vector3, attackerPos: Vector3, running: boolean, cfg): boolean
	if target.carrying then
		return true
	end
	if dist(target.pos, ballPos) > cfg.Tackle.NonCarrierBallMax then
		return false
	end
	if running and behind(target.look or Vector3.new(1, 0, 0), attackerPos, target.pos) then
		return false
	end
	return true
end

local function nearest(list, point: Vector3, filter)
	local best, bestD = nil, math.huge
	for _, a in list do
		if not filter or filter(a) then
			local d = dist(a.pos, point)
			if d < bestD then
				best, bestD = a, d
			end
		end
	end
	return best, bestD
end
BotBrain.nearest = nearest

-- ¿Hay un rival en el pasillo entre `from` y `to` (a menos de `width` del segmento)?
local function blocked(rivals, from: Vector3, to: Vector3, width: number): boolean
	local seg = flat(to - from)
	local len = seg.Magnitude
	if len < 1e-3 then
		return false
	end
	local dir = seg / len
	for _, r in rivals do
		if not r.down then
			local rel = flat(r.pos - from)
			local along = rel:Dot(dir)
			if along > 0 and along < len and (rel - dir * along).Magnitude < width then
				return true
			end
		end
	end
	return false
end
BotBrain.blocked = blocked

-- El perseguidor del balón suelto de un equipo (pizarra): el compañero libre más cercano que no es portero.
function BotBrain.chaser(team, ballPos: Vector3)
	local best = nearest(team, ballPos, function(a)
		return a.position ~= "Ancla" and not a.down
	end)
	return best and best.id or nil
end

--[[
	view = {
	  me = { id, team, position, pos, look, carrying, hugging, stamina, catapult = "launcher"|"projectile"|nil },
	  ball = { pos, holder = {id, team}|nil },
	  mates = { {id, pos, position, carrying, down} },   rivals = { {id, pos, look, position, carrying, down, charging} },
	  myGoal, theirGoal (Vector3 locales), myAreaDepth, inOwnArea (bool),
	  chaserId (pizarra), letScoreId (tutorial), technique (0..1 del nivel), roll (0..1 determinista)
	}
	Devuelve { kind, point?, target?, sprint?, hug?, charge?, range? }.
]]
function BotBrain.decide(view, cfg)
	local me = view.me
	local ball = view.ball
	local pos = me.pos
	local holder = ball.holder
	local useTechnique = (view.roll or 0) < (view.technique or 0)

	if me.catapult == "launcher" then
		return { kind = "launch", range = dist(pos, view.theirGoal) + 2 }
	end
	if me.catapult == "projectile" then
		return { kind = "ride" }
	end

	-- Con el balón.
	if me.carrying then
		if me.position == "Ancla" and view.inOwnArea then
			local mate = nearest(view.mates, view.theirGoal, function(a)
				return not a.down
			end)
			if mate then
				return { kind = "pass", target = mate.id, point = mate.pos }
			end
		end
		local toGoal = view.theirGoal - pos
		local pressure = false
		for _, r in view.rivals do
			if
				not r.down
				and dist(r.pos, pos) < cfg.Bots.PassPressureRange
				and flat(r.pos - pos):Dot(flat(toGoal)) > 0
			then
				pressure = true
			end
		end
		-- Muelle con balón y compañero pegado: catapulta del compañero no aplica (el proyectil no carga).
		if pressure and useTechnique then
			local mate = nearest(view.mates, pos, function(a)
				return not a.down and a.position ~= "Ancla"
			end)
			if mate and dist(mate.pos, pos) <= cfg.Hands.HandPassMaxDistance + 1 then
				return { kind = "handPass", target = mate.id, point = mate.pos } -- pase de mano a mano
			end
			if
				mate
				and dist(mate.pos, pos) <= cfg.Hands.PassRangeMax
				and not blocked(view.rivals, pos, mate.pos, 3)
			then
				return { kind = "pass", target = mate.id, point = mate.pos }
			end
		end
		return { kind = "carry", point = view.theirGoal, sprint = not pressure, hug = pressure }
	end

	-- Un compañero lleva el balón.
	if holder and holder.team == me.team then
		local carrier = nil
		for _, m in view.mates do
			if m.id == holder.id then
				carrier = m
			end
		end
		if me.position == "Ancla" then
			return { kind = "move", point = view.myGoal + flat(view.theirGoal - view.myGoal).Unit * 5 }
		end
		if me.position == "Muelle" and carrier and useTechnique then
			local inRival = flat(carrier.pos - view.myGoal).Magnitude > flat(view.theirGoal - view.myGoal).Magnitude / 2
			local close = dist(carrier.pos, pos) < cfg.Bots.MuelleCatapultPartner
			if inRival and close and blocked(view.rivals, carrier.pos, view.theirGoal, 4) then
				return { kind = "catapult", target = carrier.id, point = carrier.pos }
			end
			if inRival then
				return { kind = "move", point = carrier.pos, sprint = true } -- acercarse para la catapulta
			end
		end
		if carrier then
			local side = if me.id % 2 == 0 then 1 else -1
			local ahead = carrier.pos + flat(view.theirGoal - carrier.pos).Unit * 8 + Vector3.new(0, 0, side * 7)
			if useTechnique and me.position == "Corredor" and dist(carrier.pos, pos) < cfg.Hands.ReachOutRange then
				return { kind = "reach", target = carrier.id, point = carrier.pos } -- mano tendida / escolta
			end
			return { kind = "move", point = ahead, sprint = true }
		end
	end

	-- Defensa: el rival lleva el balón.
	if holder and holder.team ~= me.team then
		local carrier = nil
		for _, r in view.rivals do
			if r.id == holder.id then
				carrier = r
			end
		end
		if me.position == "Ancla" then
			-- Colgarse del larguero ante una catapulta rival.
			for _, r in view.rivals do
				if r.charging then
					return { kind = "hangBar", point = view.myGoal }
				end
			end
			local point = view.myGoal + (if carrier then flat(carrier.pos - view.myGoal).Unit * 4 else Vector3.zero)
			if carrier and view.ballInOwnArea and view.letScoreId ~= carrier.id then
				return { kind = "tackle", target = carrier.id, point = carrier.pos }
			end
			return { kind = "move", point = point }
		end
		if carrier then
			if view.letScoreId == carrier.id then
				return { kind = "move", point = pos + flat(carrier.pos - pos).Unit * 2 } -- presión blanda (tutorial)
			end
			if me.position == "Corredor" and dist(carrier.pos, pos) < cfg.Bots.CorredorTackleRange then
				return { kind = "tackle", target = carrier.id, point = carrier.pos }
			end
			return { kind = "move", point = carrier.pos, sprint = true }
		end
	end

	-- Balón suelto: solo el perseguidor de la pizarra; el portero, si cae en su área.
	if view.chaserId == me.id or (me.position == "Ancla" and view.ballInOwnArea) then
		return { kind = "fetch", point = ball.pos, sprint = true }
	end
	if me.position == "Ancla" then
		return { kind = "move", point = view.myGoal + flat(ball.pos - view.myGoal).Unit * 4 }
	end
	if me.position == "Muelle" then
		-- Buscar un proyectil libre en campo rival.
		local mid = (view.myGoal + view.theirGoal) / 2
		return {
			kind = "move",
			point = mid:Lerp(view.theirGoal, 0.3) + Vector3.new(0, 0, if me.id % 2 == 0 then 8 else -8),
		}
	end
	local side = if me.id % 2 == 0 then 1 else -1
	return { kind = "move", point = ball.pos:Lerp(view.theirGoal, 0.3) + Vector3.new(0, 0, side * 10) }
end

--[[
	Sin faltas (§4.15, regla 12 / D-17): un defensor que no es el portero no puede pasar más de 3 s seguidos
	en su área. Pasado el 55 % de ese tiempo, el bot sale hacia un punto de fuera del área (5 studs más allá
	del borde). Devuelve el punto de salida o nil si no hace falta. `dir` es el de Match.arena.goals[equipo].
]]
function BotBrain.leaveOwnArea(
	position: string,
	areaTime: number,
	lp: Vector3,
	goalX: number,
	dir: number,
	cfg
): Vector3?
	if position == "Ancla" or areaTime <= cfg.Match.OwnAreaMaxTime * 0.55 then
		return nil
	end
	local F = cfg.Field
	local zMax = F.Width / 2 - 6
	return Vector3.new(goalX - dir * (F.AreaDepth + 5), 0, math.clamp(lp.Z, -zMax, zMax))
end

-- Carga de «Lanzar» para un pase de `d` studs (PH-44) y para una catapulta de `range` studs (PH-51).
function BotBrain.passCharge(d: number, cfg): number
	local H = cfg.Hands
	local f = math.clamp((d - H.PassRangeMin) / (H.PassRangeMax - H.PassRangeMin), 0, 1)
	return H.PassChargeMin + f * (H.PassChargeMax - H.PassChargeMin)
end

function BotBrain.catapultCharge(range: number, position: string?, rate: number, cfg): number
	local C = cfg.Catapult
	local maxRange = C.RangeMax + (if position == "Muelle" then C.MuelleRangeBonus else 0)
	local f = math.clamp((range - C.RangeMin) / (maxRange - C.RangeMin), 0, 1)
	return (C.ChargeMin + f * (C.ChargeMax - C.ChargeMin)) / rate
end

-- Error de puntería del nivel: gira la dirección `roll`·error grados (roll ∈ [−1, 1]).
function BotBrain.aim(dir: Vector3, errorDeg: number, roll: number): Vector3
	local a = math.rad(errorDeg * math.clamp(roll, -1, 1))
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c)
end

return BotBrain
