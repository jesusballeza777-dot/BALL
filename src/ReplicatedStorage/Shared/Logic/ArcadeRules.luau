--!strict
--[[
	ArcadeRules — modo arcade [U-06] (petición del propietario, 30-nov-2026). Lógica pura.

	· Posiciones con habilidad especial (Config.Arcade.Positions/Abilities): activar, duración y enfriamiento.
	· Tiro cargado: cuanto más se mantiene el botón, más fuerte y más alto (con medidor de 0 a 100 %).
	· Pase directo al compañero mejor colocado.
	· Balón que cambia de repente (tamaño, bote, flotación, velocidad, peso) y eventos del campo, con aviso previo.
	· Alineación de 4: Portero + 3 posiciones distintas.
]]

local ArcadeRules = {}

export type AbilityState = { activeUntil: number, readyAt: number }

function ArcadeRules.abilityOf(position: string, cfg): string?
	local p = cfg.Arcade.Positions[position]
	return p and p.ability
end

function ArcadeRules.newAbility(): AbilityState
	return { activeUntil = -math.huge, readyAt = -math.huge }
end

function ArcadeRules.ready(st: AbilityState, now: number): boolean
	return now >= st.readyAt
end

-- Activa la habilidad si está lista. Devuelve true si se activó.
function ArcadeRules.use(st: AbilityState, ability: string, now: number, cfg): boolean
	local a = cfg.Arcade.Abilities[ability]
	if not a or now < st.readyAt then
		return false
	end
	st.activeUntil = now + a.duration
	st.readyAt = now + a.cooldown
	return true
end

function ArcadeRules.active(st: AbilityState, now: number): boolean
	return now < st.activeUntil
end

-- Fracción del enfriamiento que falta (1 = recién usada, 0 = lista), para el anillo del botón.
function ArcadeRules.cooldownLeft(st: AbilityState, ability: string, now: number, cfg): number
	local a = cfg.Arcade.Abilities[ability]
	if not a or now >= st.readyAt then
		return 0
	end
	return math.clamp((st.readyAt - now) / a.cooldown, 0, 1)
end

-- Tiro cargado: (fracción 0..1, velocidad, ángulo en grados). El delantero tira más fuerte y el supertiro, más.
function ArcadeRules.shot(chargeSeconds: number, position: string?, supershot: boolean, cfg): (number, number, number)
	local S = cfg.Arcade.Shot
	local f = math.clamp(chargeSeconds / S.chargeTime, 0, 1)
	local speed = S.speedMin + (S.speedMax - S.speedMin) * f
	speed *= (position and cfg.Arcade.ShotPowerMult[position]) or 1
	if supershot then
		speed *= cfg.Arcade.Abilities.Supertiro.powerMult
	end
	local pitch = S.pitchMinDeg + (S.pitchMaxDeg - S.pitchMinDeg) * f
	return f, speed, pitch
end

-- Pase directo: mejor compañero dentro del cono delantero (el más cercano al eje); si no hay, el más cercano.
-- `mates` = { {id, x, z} }; `facing` = {x, z} unitario. Devuelve el id o nil.
function ArcadeRules.passTarget(from, facing, mates, cfg)
	local P = cfg.Arcade.Pass
	local bestId, bestScore = nil, math.huge
	local nearId, nearD = nil, math.huge
	for _, m in mates do
		local dx, dz = m.x - from.x, m.z - from.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d > 1e-3 and d <= P.maxRange then
			if d < nearD then
				nearId, nearD = m.id, d
			end
			local cos = (dx * facing.x + dz * facing.z) / d
			local ang = math.deg(math.acos(math.clamp(cos, -1, 1)))
			if ang <= P.coneDeg then
				local score = ang + d * 0.3
				if score < bestScore then
					bestId, bestScore = m.id, score
				end
			end
		end
	end
	return bestId or nearId
end

-- Alineación: Portero + 3 posiciones distintas. `human` (opcional) es la posición que eligió el jugador.
-- `r` = función aleatoria 0..1 (para variar las de los bots); sin ella, la alineación por defecto.
function ArcadeRules.lineup(human: string?, r: (() -> number)?, cfg): { string }
	local out = { "Ancla" }
	local pool = {}
	for _, pos in cfg.Arcade.Positions.Order do
		if pos ~= "Ancla" and pos ~= human then
			table.insert(pool, pos)
		end
	end
	if human and human ~= "Ancla" then
		table.insert(out, human)
	end
	if r then
		for i = #pool, 2, -1 do
			local j = math.floor(r() * i) + 1
			pool[i], pool[j] = pool[j], pool[i]
		end
	else
		pool = {}
		for _, pos in cfg.Arcade.Lineup do
			if pos ~= "Ancla" and pos ~= human then
				table.insert(pool, pos)
			end
		end
	end
	local k = 1
	while #out < 4 and pool[k] do
		table.insert(out, pool[k])
		k += 1
	end
	return out
end

-- Siguiente cambio del balón o evento del campo: nombre (sin repetir el anterior) y cuándo (s del reloj).
function ArcadeRules.nextOf(section, last: string?, now: number, r: () -> number)
	local order = section.Order
	local name = order[math.floor(r() * #order) + 1]
	if name == last and #order > 1 then
		name = order[(table.find(order, name) :: number) % #order + 1]
	end
	local wait = section.Every[1] + (section.Every[2] - section.Every[1]) * r()
	return name, now + wait
end

-- Propiedades físicas del balón con un cambio activo (multiplicadores; 1 = normal).
function ArcadeRules.ballMods(mutator: string?, cfg)
	local m = mutator and cfg.Arcade.BallMutators.List[mutator]
	return {
		scale = (m and m.scale) or 1,
		speed = (m and m.speed) or 1,
		gravity = (m and m.gravity) or 1,
		restitution = m and m.restitution, -- nil = la del balón
		damping = (m and m.damping) or 1,
	}
end

-- Portería móvil: desplazamiento lateral del centro de la boca en el instante t del evento.
function ArcadeRules.goalOffset(t: number, fieldWidth: number, cfg): number
	local E = cfg.Arcade.ArenaEvents.List.PorteriaMovil
	local room = fieldWidth / 2 - E.width / 2
	return room * math.sin(2 * math.pi * t / E.period)
end

return ArcadeRules
