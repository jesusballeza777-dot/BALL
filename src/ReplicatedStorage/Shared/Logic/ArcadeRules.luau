--!strict
--[[
	ArcadeRules — modo arcade [U-06] (petición del propietario, 30-nov-2026). Lógica pura.

	· Posiciones con habilidad especial (Config.Arcade.Positions/Abilities): activar, duración y enfriamiento.
	· Tiro cargado: cuanto más se mantiene el botón, más fuerte y más alto (con medidor de 0 a 100 %).
	· Pase directo al compañero mejor colocado.
	· Balón que cambia de repente (tamaño, bote, flotación, velocidad, peso) y eventos del campo, con aviso previo.
	· Alineación de 4: Portero + 3 posiciones distintas.
	[U-07] Tiro perfecto, sobrecarga, efecto, de primera y volea; porterías que cambian de tamaño; despeje del
	portero; reparto de quién va a por el balón (que no se amontonen todos) y retos de la cancha.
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
	if supershot then
		pitch *= cfg.Arcade.Abilities.Supertiro.pitchMult or 1 -- [U-16] más raso
	end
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

-- [U-16] Techo de goma. `x` = posición del balón, `vx, vy, vz` su velocidad al tocar el techo (vy > 0).
-- Rebota hacia abajo, el roce frena el avance y, cerca de una portería y yendo hacia ella, el balón vuelve al
-- campo: un tiro que pega en el techo es un tiro fallido. Devuelve la velocidad nueva.
function ArcadeRules.ceilingBounce(
	x: number,
	vx: number,
	vy: number,
	vz: number,
	halfLength: number,
	cfg
): (number, number, number)
	local R = cfg.Arcade.BallFeel.Rubber
	local nvx, nvz = vx * R.ceilingFriction, vz * R.ceilingFriction
	local nvy = -math.abs(vy) * R.ceilingRestitution
	local towardEnd = x * vx > 0
	if towardEnd and math.abs(x) > halfLength * (1 - R.endZone) then
		nvx = -vx * R.backRestitution
	end
	return nvx, nvy, nvz
end

-- [U-16] Pared de goma sobre el larguero (en `side` = ±1). El balón vuelve al campo.
function ArcadeRules.bandBounce(vx: number, vy: number, vz: number, side: number, cfg): (number, number, number)
	local R = cfg.Arcade.BallFeel.Rubber
	local nvx = vx
	if vx * side > 0 then
		nvx = -vx * R.bandRestitution
	end
	return nvx, math.max(vy, -2) + R.bandLift, vz * 0.9
end

-- [U-16] Larguero como cilindro (eje a lo largo de z) en (barX, barY) del plano x–y. Devuelve la posición y la
-- velocidad corregidas y si hubo choque. El balón sale hacia el lado por el que llegó: nunca se cuela «por
-- debajo» empujado por el palo.
function ArcadeRules.crossbarBounce(
	bx: number,
	by: number,
	vx: number,
	vy: number,
	barX: number,
	barY: number,
	ballR: number,
	barR: number,
	cfg
): (number, number, number, number, boolean)
	local dx, dy = bx - barX, by - barY
	local d = math.sqrt(dx * dx + dy * dy)
	local min = ballR + barR
	if d >= min or d < 1e-6 then
		return bx, by, vx, vy, false
	end
	local nx, ny = dx / d, dy / d
	local vn = vx * nx + vy * ny
	local nbx, nby = barX + nx * min, barY + ny * min
	if vn < 0 then
		local e = cfg.Arcade.BallFeel.Rubber.crossbarRestitution
		vx -= (1 + e) * vn * nx
		vy -= (1 + e) * vn * ny
	end
	return nbx, nby, vx, vy, true
end

-- [U-15] Bolsa aleatoria «bien estructurada»: saca un elemento de `bag`; si está vacía, la rellena con `order`
-- barajado. Cada elemento sale una vez antes de repetir y nunca sale dos veces seguido el mismo (`last`).
-- Devuelve el elemento y la bolsa (se modifica en sitio).
function ArcadeRules.bagNext(bag: { string }, order: { string }, last: string?, r: () -> number): (string, { string })
	if #bag == 0 then
		for _, v in order do
			table.insert(bag, v)
		end
		-- [U-16] Con elementos repetidos (pesos) se baraja de nuevo (hasta 16 veces) si quedan dos iguales juntos o si el
		-- primero en salir repite el anterior: nunca dos seguidos iguales. Con elementos únicos basta una vez casi siempre.
		for _ = 1, 16 do
			for i = #bag, 2, -1 do
				local j = math.floor(r() * i) + 1
				bag[i], bag[j] = bag[j], bag[i]
			end
			local ok = not (#bag > 1 and bag[#bag] == last)
			for i = 2, #bag do
				ok = ok and bag[i] ~= bag[i - 1]
			end
			if ok then
				break
			end
		end
		-- El último de la bolsa es el que sale primero: si aún repite el anterior, se cambia por otro.
		if #bag > 1 and bag[#bag] == last then
			local j = math.floor(r() * (#bag - 1)) + 1
			bag[#bag], bag[j] = bag[j], bag[#bag]
		end
	end
	return table.remove(bag) :: string, bag
end

-- [U-16] Tipos de turno del director: Director.Kinds y, si el estadio tiene peligros (StadiumHazards.ByStadium),
-- «Estadio» repetido Director.HazardWeight veces (sale más a menudo, pero nunca dos seguidas: bagNext).
function ArcadeRules.directorKinds(stadium: string?, cfg): { string }
	local D = cfg.Arcade.Director
	local out = table.clone(D.Kinds)
	local SH = cfg.Arcade.StadiumHazards
	local list = SH and SH.ByStadium and stadium and SH.ByStadium[stadium]
	if list and #list > 0 then
		for _ = 1, D.HazardWeight or 0 do
			table.insert(out, "Estadio")
		end
	end
	return out
end

-- [U-15] Cuándo avisa la siguiente dinámica grande tras terminar una (calma entre medias).
-- [U-16] `mult` (opcional) estira o acorta la calma: ArcadeRules.calmMult.
function ArcadeRules.directorNext(endedAt: number, cfg, r: () -> number, mult: number?): number
	local C = cfg.Arcade.Director.Calm
	return endedAt + (C[1] + (C[2] - C[1]) * r()) * (mult or 1)
end

-- [U-16] Peligros periódicos de un estadio (§3.23) que cuentan para el ritmo: período > 0 y no decorado.
local function periodicElements(stadium: string, cfg): { any }
	local st = cfg.Stadiums[stadium]
	local ignore = cfg.Arcade.Director.HazardIgnore or {}
	local out = {}
	for _, e in (st and st.elements) or {} do
		if (e.period or 0) > 0 and not table.find(ignore, e.kind) then
			table.insert(out, e)
		end
	end
	return out
end

-- [U-16] Peligros por minuto de un estadio (Playa 2, Tejado 3, Volcán 4; los demás 0).
function ArcadeRules.periodicLoad(stadium: string, cfg): number
	local n = 0
	for _, e in periodicElements(stadium, cfg) do
		n += 60 / e.period
	end
	return n
end

-- [U-16] Horas de disparo (phase + k·period, k ≥ 1) de los peligros del estadio dentro de [from, to], ordenadas.
function ArcadeRules.periodicFireTimes(stadium: string, from: number, to: number, cfg): { number }
	local out = {}
	for _, e in periodicElements(stadium, cfg) do
		local ph = e.phase or 0
		local k = math.max(1, math.ceil((from - ph) / e.period))
		while ph + k * e.period <= to do
			table.insert(out, ph + k * e.period)
			k += 1
		end
	end
	table.sort(out)
	return out
end

-- [U-16] ¿Está libre de peligros el tramo [from, to], con Director.HazardGap de margen a cada lado? El director no
-- avisa una dinámica ni hace saltar un obstáculo si no lo está: nunca dos cosas de golpe.
function ArcadeRules.periodicClear(stadium: string, from: number, to: number, cfg): boolean
	local g = cfg.Arcade.Director.HazardGap or 0
	return #ArcadeRules.periodicFireTimes(stadium, from - g, to + g, cfg) == 0
end

-- [U-16] Multiplicador de la calma del director en el instante `matchT` del reloj (0…regEnd; más allá, gol de oro):
-- los estadios con muchos peligros la estiran (HazardStretch, con tope) y la recta final la acorta (Final).
function ArcadeRules.calmMult(matchT: number, regEnd: number, load: number, cfg): number
	local D = cfg.Arcade.Director
	local S = D.HazardStretch or { per = 0, max = 1 }
	local m = math.min(1 + S.per * load, S.max)
	local F = D.Final
	if F and matchT >= regEnd - F.last and matchT < regEnd then
		m *= F.calmMult
	end
	return m
end

-- [U-16] Momento del salto de obstáculos dentro de una calma que empieza en `calmFrom` y dura `calm` s.
function ArcadeRules.hopInCalm(calmFrom: number, calm: number, cfg, r: () -> number): number
	local A = cfg.Arcade.Director.Hops.at
	return calmFrom + calm * (A[1] + (A[2] - A[1]) * r())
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

-- [U-07] Calidad del tiro según cuánto se mantuvo: "perfecto" (ventana), "sobrecarga" (demasiado) o "normal".
function ArcadeRules.shotQuality(chargeSeconds: number, cfg): string
	local S, St = cfg.Arcade.Shot, cfg.Arcade.ShotStyle
	local f = chargeSeconds / S.chargeTime
	if f >= St.perfectFrom and f <= St.perfectTo then
		return "perfecto"
	end
	if chargeSeconds > S.chargeTime + St.overHold then
		return "sobrecarga"
	end
	return "normal"
end

-- [U-07] Tiro con estilo: ctx = { firstTime = bool, airborne = bool }. Devuelve
-- { f, speed, pitch, quality, firstTime, volley, errorDeg }.
function ArcadeRules.styleShot(chargeSeconds: number, position: string?, supershot: boolean, ctx, cfg)
	local St = cfg.Arcade.ShotStyle
	local quality = ArcadeRules.shotQuality(chargeSeconds, cfg)
	local charge = chargeSeconds
	local firstTime = ctx and ctx.firstTime or false
	if firstTime then
		charge = math.max(charge, St.firstTimeMinCharge * cfg.Arcade.Shot.chargeTime)
	end
	local f, speed, pitch = ArcadeRules.shot(charge, position, supershot, cfg)
	if quality == "perfecto" then
		speed *= St.perfectMult
	end
	if firstTime then
		speed *= St.firstTimeMult
	end
	local volley = ctx and ctx.airborne or false
	if volley then
		speed *= St.volleyMult
		pitch = math.max(0, pitch - St.volleyPitchDeg)
	end
	return {
		f = f,
		speed = speed,
		pitch = pitch,
		quality = quality,
		firstTime = firstTime,
		volley = volley,
		errorDeg = if quality == "sobrecarga" then St.overErrorDeg else 0,
	}
end

-- [U-07] Efecto: aceleración lateral (perpendicular al tiro) según el movimiento al soltar. dir unitario.
function ArcadeRules.curveAccel(dir, input, cfg): (number, number)
	local side = dir.x * input.z - dir.z * input.x -- componente lateral del movimiento (−1…1)
	side = math.clamp(side, -1, 1)
	local a = cfg.Arcade.ShotStyle.curveAccel * side
	return -dir.z * a, dir.x * a
end

-- [U-07] Tamaño de la portería de un lado (−1/1) durante «PorteriaTamano». leaderSide = lado del equipo que va
-- ganando (o nil con empate). Devuelve (medio ancho, alto). El ancho nunca pasa de la banda (maxHalfWidth).
function ArcadeRules.goalSize(
	variant: string,
	side: number,
	leaderSide: number?,
	maxHalfWidth: number,
	cfg
): (number, number)
	local F = cfg.Field
	local V = cfg.Arcade.ArenaEvents.List.PorteriaTamano.Variants
	local v = V[variant]
	local w, h = 1, 1
	if variant == "Lider" then
		if leaderSide == nil then
			v = V.Gigantes
			w, h = v.width, v.height
		elseif side == leaderSide then
			w, h = v.width, v.height
		else
			w, h = v.loserWidth, v.loserHeight
		end
	elseif v then
		w, h = v.width, v.height
	end
	return math.min(F.GoalWidth / 2 * w, maxHalfWidth), F.GoalHeight * h
end

-- [U-07] Despeje del portero. keeper = {x, z, side}; mates/rivals = { {id, x, z} }; halfWidth del campo.
-- Pase largo al compañero libre más adelantado o, si no hay, patadón hacia la banda con menos rivales.
-- Devuelve { kind = "pase", id } o { kind = "despeje", x, z } (punto objetivo).
function ArcadeRules.clearance(keeper, mates, rivals, halfWidth: number, cfg)
	local Cl = cfg.Arcade.Clearance
	local fwd = -keeper.side -- hacia la portería rival
	local bestId, bestAdv = nil, -math.huge
	for _, m in mates do
		local adv = (m.x - keeper.x) * fwd
		if adv >= Cl.passMinAdvance and adv <= cfg.Arcade.Pass.maxRange * 1.6 then
			local open = true
			for _, r in rivals do
				if math.sqrt((r.x - m.x) ^ 2 + (r.z - m.z) ^ 2) < Cl.openRadius then
					open = false
					break
				end
			end
			if open and adv > bestAdv then
				bestId, bestAdv = m.id, adv
			end
		end
	end
	if bestId then
		return { kind = "pase", id = bestId }
	end
	local left, right = 0, 0
	for _, r in rivals do
		if (r.x - keeper.x) * fwd > 0 then
			if r.z < 0 then
				left += 1
			else
				right += 1
			end
		end
	end
	local sz = if left < right then -1 elseif right < left then 1 elseif keeper.z < 0 then -1 else 1
	return { kind = "despeje", x = keeper.x + fwd * 60, z = sz * halfWidth * Cl.sideZ }
end

-- [U-07] Quién va a por el balón: por equipo, los `chasers` jugadores de campo más cercanos (nunca el portero
-- ni los caídos). players = { {id, team, x, z, keeper, down} }. Devuelve un conjunto { [id] = true }.
function ArcadeRules.chasers(players, ball, cfg)
	local n = cfg.Arcade.Spacing.chasers
	local byTeam = {}
	for _, p in players do
		if not p.keeper and not p.down then
			byTeam[p.team] = byTeam[p.team] or {}
			table.insert(byTeam[p.team], { id = p.id, d = (p.x - ball.x) ^ 2 + (p.z - ball.z) ^ 2 })
		end
	end
	local out = {}
	for _, list in byTeam do
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		for i = 1, math.min(n, #list) do
			out[list[i].id] = true
		end
	end
	return out
end

-- [U-07] Retos de la cancha. Aro vertical (perpendicular al eje x) en {x, y, z}: el centro del balón lo cruza.
function ArcadeRules.ringHit(prevX: number, ball, ring, radius: number): boolean
	local crossed = (prevX - ring.x) * (ball.x - ring.x) <= 0 and prevX ~= ball.x
	if not crossed then
		return false
	end
	return math.sqrt((ball.y - ring.y) ^ 2 + (ball.z - ring.z) ^ 2) <= radius
end

-- Diana en la banda (z = ±medio ancho): el balón la toca dentro de su radio.
function ArcadeRules.dianaHit(ball, ballRadius: number, target, radius: number, halfWidth: number): boolean
	if math.abs(ball.z) + ballRadius < halfWidth - 0.5 or math.sign(ball.z) ~= math.sign(target.z) then
		return false
	end
	return math.sqrt((ball.x - target.x) ^ 2 + (ball.y - target.y) ^ 2) <= radius + ballRadius
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- [U-09] Balón vivo, 4 habilidades por posición con desbloqueo, pase apuntado y campo con vida.
-- ════════════════════════════════════════════════════════════════════════════════════

-- Las 4 habilidades de una posición (la 1.ª es `ability`).
function ArcadeRules.abilitiesOf(position: string, cfg): { string }
	local p = cfg.Arcade.Positions[position]
	if not p then
		return {}
	end
	return p.abilities or { p.ability }
end

-- Cuántas habilidades tiene desbloqueadas quien ha jugado `plays` partidos en esa posición (al menos 1).
function ArcadeRules.unlockedAbilities(plays: number, cfg): number
	local n = 0
	for _, need in cfg.Arcade.AbilityUnlock do
		if plays >= need then
			n += 1
		end
	end
	return math.max(1, n)
end

-- Distancia del pase apuntado tras mantener Pasar `hold` s (crece hasta maxRange × fuerza de la posición).
function ArcadeRules.aimPassDistance(hold: number, position: string?, cfg): number
	local A = cfg.Arcade.AimPass
	local f = math.clamp(hold / A.fillTime, 0, 1)
	local power = position and cfg.Arcade.PassPowerMult[position] or 1
	return A.minRange + (A.maxRange * power - A.minRange) * f
end

-- Velocidad de salida para que el balón caiga a (dx, dz) con una parábola de altura apex·d (mínimo apexMin),
-- con gravedad g y frenado del aire k: v(t) = v0·e^(−k t) ⇒ distancia = v0 (1 − e^(−k T)) / k.
-- Devuelve vx, vy, vz y el tiempo de vuelo T.
function ArcadeRules.lobVelocity(dx: number, dz: number, g: number, k: number, cfg): (number, number, number, number)
	local A = cfg.Arcade.AimPass
	local d = math.max(1e-3, math.sqrt(dx * dx + dz * dz))
	local h = math.max(A.apexMin, A.apex * d)
	local vy = math.sqrt(2 * g * h)
	local T = 2 * vy / g
	local vh = if k > 1e-6 then d * k / (1 - math.exp(-k * T)) else d / T
	return dx / d * vh, vy, dz / d * vh, T
end

-- Patada al balón suelto: velocidad y ángulo según la carga (y la fuerza de la posición).
function ArcadeRules.kick(chargeSeconds: number, position: string?, cfg): (number, number, number)
	local B = cfg.Arcade.BallFeel
	local f = math.clamp(chargeSeconds / cfg.Arcade.Shot.chargeTime, 0, 1)
	local mult = position and cfg.Arcade.ShotPowerMult[position] or 1
	return (B.kickSpeedMin + (B.kickSpeedMax - B.kickSpeedMin) * f) * mult,
		B.kickPitchMinDeg + (B.kickPitchMaxDeg - B.kickPitchMinDeg) * f,
		f
end

-- Un balón más rápido que catchMaxSpeed no se agarra (rebota en el cuerpo); el portero sí lo para.
function ArcadeRules.catchable(speed: number, position: string?, cfg): boolean
	return position == "Ancla" or speed <= cfg.Arcade.BallFeel.catchMaxSpeed
end

-- Balón caliente: "ok", "aviso" (quedan carryWarn s) o "quema" (sale disparado).
function ArcadeRules.hotBall(heldSeconds: number, cfg): string
	local B = cfg.Arcade.BallFeel
	if heldSeconds >= B.carryMax then
		return "quema"
	elseif heldSeconds >= B.carryMax - B.carryWarn then
		return "aviso"
	end
	return "ok"
end

-- Bote en el suelo: nueva velocidad vertical (0 si ya no bota).
function ArcadeRules.bounce(vy: number, restitution: number?, cfg): number
	local B = cfg.Arcade.BallFeel
	if vy < -B.bounceMinVy then
		return -vy * (restitution or B.restitution)
	end
	return 0
end

-- Muro del portero: de un solo sentido. Frena lo que va hacia su portería (vx·side > 0) y deja salir los despejes.
function ArcadeRules.muroBlocks(ballVx: number, keeperSide: number): boolean
	return ballVx * keeperSide > 0
end

-- Nadie entra en su propia portería: x máxima de un jugador (sin la red de 9 en su lado).
function ArcadeRules.maxPlayerX(x: number, side: number, inMouth: boolean, halfLength: number, cfg): number
	local own = (if x >= 0 then 1 else -1) == side
	if inMouth and not own then
		return halfLength + cfg.Field.GoalNetDepth - 1.3
	end
	return halfLength - 1.3
end

-- [U-12] Obstáculos vivos ----------------------------------------------------------------------------------------

-- Desplazamiento de una seta respecto a su ancla: figura de Lissajous lenta. La amplitud se recorta para que la
-- velocidad nunca pase de Drift.speed (se ve venir). Devuelve dx, dz.
function ArcadeRules.driftOffset(
	t: number,
	phase: number,
	period: number,
	halfLength: number,
	halfWidth: number,
	cfg
): (number, number)
	local D = cfg.Arcade.LiveObstacles.Drift
	local w = 2 * math.pi / period
	-- dx = ax·sin(wt+φ) → |v| ≤ ax·w ; dz = az·sin(2wt+φ) → |v| ≤ 2·az·w
	local ax = math.min(halfLength * D.amplitude[1], D.speed / w, D.maxAmp)
	local az = math.min(halfWidth * D.amplitude[2], D.speed / (2 * w), D.maxAmp)
	return ax * math.sin(w * t + phase), az * math.sin(2 * w * t + phase)
end

-- Fase de un salto que empezó hace `elapsed` s: Aviso (sigue sólido en el sitio viejo, marca en el nuevo),
-- Deshilando y Ausente (no chocan), Cosiendo (ya en el sitio nuevo, aún sin choque) y Solido.
-- Devuelve fase, sólido, enSitioNuevo.
function ArcadeRules.hopPhase(elapsed: number, cfg): (string, boolean, boolean)
	local H = cfg.Arcade.LiveObstacles.Hop
	if elapsed < H.warn then
		return "Aviso", true, false
	elseif elapsed < H.warn + H.fadeOut then
		return "Deshilando", false, false
	elseif elapsed < H.warn + H.fadeOut + H.gone then
		return "Ausente", false, false
	elseif elapsed < H.warn + H.fadeOut + H.gone + H.fadeIn then
		return "Cosiendo", false, true
	end
	return "Solido", true, true
end

function ArcadeRules.hopDuration(cfg): number
	local H = cfg.Arcade.LiveObstacles.Hop
	return H.warn + H.fadeOut + H.gone + H.fadeIn
end

-- ¿Puede aparecer un obstáculo de radio r en (x, z)? Lejos de bandas, de las dos áreas, de los ocupantes
-- (jugadores y balón: {x, z}) y de los demás obstáculos ({x, z}).
function ArcadeRules.hopSpotOk(
	x: number,
	z: number,
	r: number,
	halfLength: number,
	halfWidth: number,
	occupants,
	others,
	cfg
): boolean
	local H = cfg.Arcade.LiveObstacles.Hop
	if math.abs(z) > halfWidth - H.edgeMargin - r then
		return false
	end
	if math.abs(x) > halfLength - cfg.Field.AreaDepth - H.areaMargin - r then
		return false
	end
	if math.sqrt(x * x + z * z) < cfg.Field.CenterCircleRadius + r + H.centerMargin then
		return false -- nunca en el círculo central: el saque queda libre y la pareja espejo no se cruza
	end
	for _, o in occupants do
		if math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) < H.clearPlayer + r then
			return false
		end
	end
	for _, o in others do
		if math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) < H.clearOther then
			return false
		end
	end
	return true
end

-- Sitio nuevo para una pareja espejo: (x, z) y (−x, −z) tienen que valer los dos. nil si no hay sitio.
function ArcadeRules.pickHop(
	rng: () -> number,
	r: number,
	halfLength: number,
	halfWidth: number,
	occupants,
	others,
	cfg
): (number?, number?)
	local H = cfg.Arcade.LiveObstacles.Hop
	for _ = 1, H.tries do
		local x = (rng() * 2 - 1) * halfLength
		local z = (rng() * 2 - 1) * halfWidth
		if
			ArcadeRules.hopSpotOk(x, z, r, halfLength, halfWidth, occupants, others, cfg)
			and ArcadeRules.hopSpotOk(-x, -z, r, halfLength, halfWidth, occupants, others, cfg)
		then
			return x, z
		end
	end
	return nil, nil
end

-- La deriva nunca mete un obstáculo en un área ni en la banda (el recorte es simétrico: la pareja sigue en espejo).
function ArcadeRules.clampObstacle(
	x: number,
	z: number,
	r: number,
	halfLength: number,
	halfWidth: number,
	cfg
): (number, number)
	local mx = halfLength - cfg.Field.AreaDepth - r - 1
	local mz = halfWidth - cfg.Arcade.LiveObstacles.Hop.edgeMargin / 2 - r
	x, z = math.clamp(x, -mx, mx), math.clamp(z, -mz, mz)
	-- Fuera del círculo central (empuje radial: simétrico, la pareja sigue en espejo).
	local d, rc = math.sqrt(x * x + z * z), cfg.Field.CenterCircleRadius + r + 1
	if d < rc then
		if d < 1e-6 then
			return rc, 0
		end
		x, z = x / d * rc, z / d * rc
	end
	return x, z
end

-- Escala de la cancha y multiplicador de velocidad para un tamaño (por defecto, el de Config).
function ArcadeRules.playSize(name: string?, cfg): (number, number)
	local P = cfg.Field.PlaySizes
	local s = P[name or P.Default] or P[P.Default]
	return s.scale, s.speedMult
end

-- [U-16] Peligros de estadio ---------------------------------------------------------------------------------------
-- Biblioteca de 6 tipos (Ola, Fauna, Rayos, Meteoros, Canones, Laser); cada estadio usa 2 con su piel
-- (Config.Arcade.StadiumHazards). Todo en parejas espejo (x, z) ↔ (−x, −z) o centrado, nunca dentro de un área, y el
-- balón nunca recibe un empujón hacia una portería (solo de lado o hacia arriba). Motor: preview/src/04f_peligros.js.

-- Valor que puede depender de la cancha: número o { Amplio = a, Gigante = b }.
function ArcadeRules.hazardValue(v, size: string?)
	if type(v) == "table" then
		return v[size or "Amplio"] or v.Amplio or v.Gigante
	end
	return v
end

-- Peligros de un estadio (lista vacía si no tiene).
function ArcadeRules.hazardKinds(stadium: string?, cfg): { string }
	local S = cfg.Arcade.StadiumHazards
	return (stadium and S.ByStadium[stadium]) or {}
end

-- Parámetros de un peligro con la piel de su estadio encima (copia nueva: la Config está congelada).
function ArcadeRules.hazardParams(stadium: string?, kind: string, cfg)
	local S = cfg.Arcade.StadiumHazards
	local out = table.clone(S.Kinds[kind] or {})
	local skins = stadium and S.Skins[stadium]
	local skin = skins and skins[kind]
	if skin then
		for k, v in skin do
			out[k] = v
		end
	end
	out.skin = out.skin or kind
	return out
end

-- Mayor |x| para el centro de una pieza de radio r: fuera de las dos áreas (+ AreaMargin).
function ArcadeRules.hazardMaxX(r: number, halfLength: number, cfg): number
	return halfLength - cfg.Field.AreaDepth - cfg.Arcade.StadiumHazards.AreaMargin - r
end

-- ¿Puede estar el centro de una pieza de radio r en (x, z)? Fuera de las áreas, lejos de las bandas y sin pisar a su
-- pareja espejo. La regla es simétrica: si vale (x, z), vale (−x, −z).
function ArcadeRules.hazardSpotOk(x: number, z: number, r: number, halfLength: number, halfWidth: number, cfg): boolean
	if math.abs(x) > ArcadeRules.hazardMaxX(r, halfLength, cfg) + 1e-9 then
		return false
	end
	if math.abs(z) > halfWidth - cfg.Arcade.StadiumHazards.EdgeMargin - r + 1e-9 then
		return false
	end
	return math.sqrt(x * x + z * z) >= r + 1 - 1e-9 -- la pareja espejo no se pisa
end

-- Lleva un sitio a la zona válida (recorte simétrico: la pareja sigue en espejo).
function ArcadeRules.hazardClampSpot(
	x: number,
	z: number,
	r: number,
	halfLength: number,
	halfWidth: number,
	cfg
): (number, number)
	local mx = ArcadeRules.hazardMaxX(r, halfLength, cfg)
	local mz = halfWidth - cfg.Arcade.StadiumHazards.EdgeMargin - r
	x, z = math.clamp(x, -mx, mx), math.clamp(z, -mz, mz)
	local d, rc = math.sqrt(x * x + z * z), r + 1
	if d < rc then
		if d < 1e-6 then
			return rc, 0
		end
		x, z = x / d * rc, z / d * rc
	end
	return x, z
end

-- Sitio de un rayo o meteoro: con near > 0, a ≤ near del foco (el balón: donde se juega); si no, en cualquier parte
-- válida. Siempre dentro de la zona válida (su pareja es (−x, −z)).
function ArcadeRules.hazardStrikeSpot(
	rng: () -> number,
	fx: number,
	fz: number,
	near: number?,
	r: number,
	halfLength: number,
	halfWidth: number,
	cfg
): (number, number)
	local x, z
	if near and near > 0 then
		local a, d = rng() * 2 * math.pi, math.sqrt(rng()) * near
		x, z = fx + math.cos(a) * d, fz + math.sin(a) * d
	else
		local mx = ArcadeRules.hazardMaxX(r, halfLength, cfg)
		local mz = halfWidth - cfg.Arcade.StadiumHazards.EdgeMargin - r
		x, z = (rng() * 2 - 1) * mx, (rng() * 2 - 1) * mz
	end
	return ArcadeRules.hazardClampSpot(x, z, r, halfLength, halfWidth, cfg)
end

-- Ola A: nace en la banda −z y avanza hacia la línea media (z = 0); su pareja B es su espejo (nace en +z). Devuelve
-- el centro z de A y si ya rompió en el centro.
function ArcadeRules.hazardWaveZ(elapsed: number, halfWidth: number, width: number, speed: number): (number, boolean)
	local z = -halfWidth + width / 2 + speed * math.max(0, elapsed)
	if z >= 0 then
		return 0, true
	end
	return z, false
end

-- Arrastre de las olas sobre un cuerpo de radio pr en (px, pz) a altura py (su parte de abajo): velocidad z mínima
-- que impone, con signo (siempre hacia la línea media), o 0 si no le toca. Nunca dentro de las áreas ni por encima de
-- la cresta; donde se juntan las dos olas, se anulan.
function ArcadeRules.hazardWavePush(
	px: number,
	pz: number,
	py: number,
	pr: number,
	zA: number,
	width: number,
	push: number,
	crest: number,
	halfLength: number,
	cfg
): number
	if py > crest or math.abs(px) > ArcadeRules.hazardMaxX(0, halfLength, cfg) then
		return 0
	end
	local h = width / 2 + pr
	local inA, inB = math.abs(pz - zA) <= h, math.abs(pz + zA) <= h
	if inA and inB then
		return 0
	elseif inA then
		return push
	elseif inB then
		return -push
	end
	return 0
end

-- Carril (x) de una pareja de criaturas (la otra va por −x): fuera de las áreas con su vaivén, fuera del círculo
-- central, a ≥ gap de los carriles `used` (y de sus espejos) y lejos de las estructuras `avoid` ({x, radius}). Con
-- `prefer`, lo intenta primero a ±spread de |prefer| (el balón: el peligro llega donde se juega).
function ArcadeRules.hazardFaunaLane(
	rng: () -> number,
	r: number,
	weave: number,
	used: { number },
	avoid,
	gap: number,
	halfLength: number,
	cfg,
	prefer: number?,
	spread: number?
): number?
	local lo = cfg.Field.CenterCircleRadius + r + weave + 2
	local hi = ArcadeRules.hazardMaxX(r + weave, halfLength, cfg)
	if hi <= lo then
		return nil
	end
	for i = 1, 30 do
		local x = (lo + rng() * (hi - lo)) * (rng() < 0.5 and -1 or 1)
		if prefer and i <= 15 then -- [U-16] primero, cerca de donde se juega (|x| del balón ± spread)
			x = math.clamp(math.abs(prefer) + (rng() * 2 - 1) * (spread or 0), lo, hi) * (prefer < 0 and -1 or 1)
		end
		local ok = true
		for _, u in used do
			if math.min(math.abs(x - u), math.abs(x + u)) < gap then
				ok = false
			end
		end
		for _, a in avoid or {} do
			if math.min(math.abs(x - a.x), math.abs(x + a.x)) < (a.radius or 0) + r + weave + 1 then
				ok = false
			end
		end
		if ok then
			return x
		end
	end
	return nil
end

-- Posición de una criatura de su carril a los `elapsed` s: ida y vuelta de banda a banda (con offset = 0 empieza en
-- la banda −z) y un vaivén lateral. Su pareja espejo está en (−x, −z). P = parámetros (radius, speed, weave,
-- weavePeriod). Devuelve x, z, vx, vz.
function ArcadeRules.hazardFaunaPos(
	laneX: number,
	elapsed: number,
	offset: number,
	phase: number,
	halfWidth: number,
	P,
	cfg
): (number, number, number, number)
	local zl = halfWidth - cfg.Arcade.StadiumHazards.EdgeMargin - P.radius
	local L = 2 * zl
	local s = (P.speed * elapsed + offset) % (2 * L)
	local z, vz
	if s <= L then
		z, vz = -zl + s, P.speed
	else
		z, vz = zl - (s - L), -P.speed
	end
	local w = 2 * math.pi / P.weavePeriod
	return laneX + P.weave * math.sin(w * elapsed + phase), z, P.weave * w * math.cos(w * elapsed + phase), vz
end

-- ¿Toca una pieza (centro ix, iz, radio ir, alto ih) a un cuerpo de radio pr en (px, pz) cuya parte de abajo está a py?
function ArcadeRules.hazardTouches(
	px: number,
	pz: number,
	py: number,
	pr: number,
	ix: number,
	iz: number,
	ir: number,
	ih: number
): boolean
	if py > ih then
		return false
	end
	return (px - ix) ^ 2 + (pz - iz) ^ 2 <= (ir + pr) ^ 2
end

-- Empujón radial desde (cx, cz) con módulo `force`. Devuelve vx, vz.
function ArcadeRules.hazardPush(px: number, pz: number, cx: number, cz: number, force: number): (number, number)
	local dx, dz = px - cx, pz - cz
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 1e-6 then
		return 0, 0
	end
	return dx / d * force, dz / d * force
end

-- Empujón al balón suelto: SOLO de lado (z, hacia sideZ) y hacia arriba; vx no cambia: ningún peligro manda el balón
-- hacia una portería (D-40, neutral con la portería). Devuelve vx, vy, vz.
function ArcadeRules.hazardBallKick(
	vx: number,
	vy: number,
	vz: number,
	sideZ: number,
	push: number,
	up: number
): (number, number, number)
	local s = sideZ >= 0 and 1 or -1
	return vx, math.max(vy, up), vz + s * push
end

-- Altura de un meteoro que se marcó hace `since` s y cae en `warn` s desde dropHeight (cae cada vez más rápido).
function ArcadeRules.hazardMeteorY(since: number, warn: number, dropHeight: number): number
	local f = math.clamp(since / warn, 0, 1)
	return dropHeight * (1 - f * f)
end

-- Largo de cada mitad del láser: nunca entra en un área ni llega a la banda.
function ArcadeRules.hazardLaserArm(halfLength: number, halfWidth: number, cfg): number
	local P = cfg.Arcade.StadiumHazards.Kinds.Laser
	return math.min(ArcadeRules.hazardMaxX(0, halfLength, cfg), halfWidth - P.armInset)
end

function ArcadeRules.hazardLaserAngle(elapsed: number, angle0: number, spin: number, omega: number): number
	return angle0 + spin * omega * math.max(0, elapsed)
end

-- ¿Toca el haz (las dos mitades, de −arm a +arm por el centro) a un cuerpo de radio pr en (px, pz) a altura py?
-- Simétrico: toca (x, z) si y solo si toca (−x, −z).
function ArcadeRules.hazardLaserHits(
	px: number,
	pz: number,
	py: number,
	pr: number,
	angle: number,
	arm: number,
	width: number,
	height: number
): boolean
	if py > height then
		return false
	end
	local ux, uz = math.cos(angle), math.sin(angle)
	if math.abs(px * ux + pz * uz) > arm + pr then
		return false
	end
	return math.abs(-px * uz + pz * ux) <= width / 2 + pr
end

-- [U-16] Cañones que cambian de sitio (FieldFeatures.Cannons.Hop) y cañones del peligro «Canones». ¿Puede ir un cañón
-- de radio r en (x, z)? Junto a una banda (a bandInset de ella), fuera de las áreas, dentro de la franja xFrac y a
-- ≥ clear + r de `others` ({x, z}). Simétrica.
function ArcadeRules.cannonSpotOk(
	x: number,
	z: number,
	r: number,
	halfLength: number,
	halfWidth: number,
	others,
	cfg
): boolean
	local Hc = cfg.Arcade.FieldFeatures.Cannons.Hop
	local ax = math.abs(x)
	local maxX = math.min(halfLength * Hc.xFrac[2], halfLength - cfg.Field.AreaDepth - Hc.areaMargin - r)
	if ax < halfLength * Hc.xFrac[1] - 1e-9 or ax > maxX + 1e-9 then
		return false
	end
	local inset = halfWidth - math.abs(z)
	if inset < Hc.bandInset[1] - 1e-9 or inset > Hc.bandInset[2] + 1e-9 then
		return false
	end
	for _, o in others or {} do
		if math.sqrt((o.x - x) ^ 2 + (o.z - z) ^ 2) < Hc.clear + r then
			return false
		end
	end
	return true
end

-- Sitio nuevo para una pareja de cañones: valen (x, z) y (−x, −z) y, si hay `from`, está a ≥ minMove del sitio viejo
-- (y de su espejo). Con `prefer`, lo intenta primero a ±spread de |prefer|. nil si no hay sitio.
function ArcadeRules.cannonPick(
	rng: () -> number,
	r: number,
	halfLength: number,
	halfWidth: number,
	others,
	from,
	cfg,
	prefer: number?,
	spread: number?
): (number?, number?)
	local Hc = cfg.Arcade.FieldFeatures.Cannons.Hop
	local lo = halfLength * Hc.xFrac[1]
	local hi = math.min(halfLength * Hc.xFrac[2], halfLength - cfg.Field.AreaDepth - Hc.areaMargin - r)
	for i = 1, Hc.tries do
		local x = (lo + rng() * (hi - lo)) * (rng() < 0.5 and -1 or 1)
		if prefer and i <= Hc.tries / 2 then -- [U-16] primero, cerca de donde se juega
			x = math.clamp(math.abs(prefer) + (rng() * 2 - 1) * (spread or 0), lo, hi) * (prefer < 0 and -1 or 1)
		end
		local inset = Hc.bandInset[1] + rng() * (Hc.bandInset[2] - Hc.bandInset[1])
		local z = (halfWidth - inset) * (rng() < 0.5 and -1 or 1)
		local far = true
		if from then
			local d1 = math.sqrt((x - from.x) ^ 2 + (z - from.z) ^ 2)
			local d2 = math.sqrt((x + from.x) ^ 2 + (z + from.z) ^ 2)
			far = math.min(d1, d2) >= Hc.minMove
		end
		if
			far
			and ArcadeRules.cannonSpotOk(x, z, r, halfLength, halfWidth, others, cfg)
			and ArcadeRules.cannonSpotOk(-x, -z, r, halfLength, halfWidth, others, cfg)
		then
			return x, z
		end
	end
	return nil, nil
end

-- [U-16] Puntería de un cañón del peligro en (gx, gz), en la banda: apunta a (tx, tz) pero nunca más de maxDeg grados
-- de la perpendicular a su banda (dispara hacia dentro). Simétrica: la pareja (−gx, −gz) apuntando a (−tx, −tz) sale
-- con la dirección opuesta. Devuelve dx, dz (unitario).
function ArcadeRules.hazardGunAim(gx: number, gz: number, tx: number, tz: number, maxDeg: number): (number, number)
	local nz = gz > 0 and -1 or 1 -- hacia dentro
	local dx, dz = tx - gx, tz - gz
	local a = math.atan2(dx, dz * nz) -- ángulo respecto a la perpendicular (positivo hacia +x)
	if dz * nz <= 0 then
		a = dx >= 0 and math.pi / 2 or -math.pi / 2 -- objetivo detrás o en la línea: al máximo de su lado
	end
	local m = math.rad(maxDeg)
	a = math.clamp(a, -m, m)
	return math.sin(a), math.cos(a) * nz
end

return ArcadeRules
