--!strict
-- StadiumDefinition: los estadios como DATOS (Vol. III DOC 03 §3.23, D-59). Lógica pura, sin servicios de Roblox.
--
-- Config.Stadiums guarda cada elemento con coordenadas del MAPA (origen en la esquina superior izquierda,
-- lado de Tomate; x a lo largo 0–112, z a lo ancho 0–64). Este módulo las pasa al espacio local del campo
-- (centro 0, Tomate en −X), responde «¿qué zona hay aquí?», calcula la trayectoria fija de los cañones y
-- comprueba la simetría de cada estadio (QA-21, US-62).
local Config = require(script.Parent.Parent.Config)

local StadiumDefinition = {}

export type Point = { x: number, z: number }

local F = Config.Field
local HL, HW = F.Length / 2, F.Width / 2

-- Mapa → local.
function StadiumDefinition.toLocal(at: { number }): Point
	return { x = at[1] - HL, z = at[2] - HW }
end

-- Local → mapa.
function StadiumDefinition.toMap(p: Point): { number }
	return { p.x + HL, p.z + HW }
end

-- Pareja de un punto del mapa según la simetría del estadio.
function StadiumDefinition.partner(at: { number }, symmetry: string): { number }
	if symmetry == "Giro180" then
		return { F.Length - at[1], F.Width - at[2] }
	end
	-- Espejo: el campo se refleja de lado a lado (cada equipo tiene lo mismo en su mitad).
	return { F.Length - at[1], at[2] }
end

local function samePoint(a: { number }, b: { number }): boolean
	return math.abs(a[1] - b[1]) < 1e-6 and math.abs(a[2] - b[2]) < 1e-6
end

local function hasPoint(list: { { number } }, p: { number }): boolean
	for _, q in list do
		if samePoint(q, p) then
			return true
		end
	end
	return false
end

-- Comprueba que cada elemento y estructura tiene su pareja y que todo está dentro del campo base.
-- Devuelve ok y la lista de problemas (vacía si está bien).
function StadiumDefinition.checkSymmetry(name: string): (boolean, { string })
	local st = (Config.Stadiums :: any)[name]
	local problems = {}
	if not st then
		return false, { "no existe el estadio " .. name }
	end
	local sym = st.symmetry or "Espejo"
	local inField = function(at: { number }): boolean
		return at[1] >= 0 and at[1] <= F.Length and at[2] >= 0 and at[2] <= F.Width
	end
	-- Estructuras: cada una con su pareja del mismo tipo.
	local byKind: { [string]: { { number } } } = {}
	for _, s in st.structures or {} do
		byKind[s.kind] = byKind[s.kind] or {}
		table.insert(byKind[s.kind], s.at)
		if not inField(s.at) then
			table.insert(problems, s.kind .. " fuera del campo")
		end
	end
	for kind, list in byKind do
		for _, at in list do
			if not hasPoint(list, StadiumDefinition.partner(at, sym)) then
				table.insert(problems, string.format("%s en (%g, %g) sin pareja", kind, at[1], at[2]))
			end
		end
	end
	for _, el in st.elements or {} do
		if el.kind == "Ola" then
			-- Las dos bandas cubren lo mismo a cada lado del eje largo.
			local b1, b2 = el.bands[1], el.bands[2]
			if not (b1 and b2 and b1.z0 == F.Width - b2.z1 and b1.z1 == F.Width - b2.z0) then
				table.insert(problems, "bandas de ola no simétricas")
			end
		elseif el.kind == "Hielo" then
			if not samePoint(el.center, { HL, HW }) then
				table.insert(problems, "el hielo no está en el centro")
			end
		elseif el.kind == "Canon" then
			local list = el.cannons or {}
			for _, c in list do
				if not (inField(c.origin) and inField(c.target)) then
					table.insert(problems, "cañón " .. c.id .. " fuera del campo")
				end
				local found = false
				for _, d in list do
					if
						samePoint(d.origin, StadiumDefinition.partner(c.origin, sym))
						and samePoint(d.target, StadiumDefinition.partner(c.target, sym))
					then
						found = true
					end
				end
				if not found then
					table.insert(problems, "cañón " .. c.id .. " sin pareja")
				end
			end
			-- Cada cañón lanza hacia el campo rival de quien está en su chorro: cruza el medio campo.
			for _, c in list do
				if (c.origin[1] - HL) * (c.target[1] - HL) >= 0 then
					table.insert(problems, "cañón " .. c.id .. " no cruza al otro campo")
				end
			end
		end
	end
	return #problems == 0, problems
end

-- Instantes del reloj de juego (0..2·mitad) en los que dispara un elemento periódico: 30, 60, …, 150 de cada
-- mitad para la ola (§3.23).
function StadiumDefinition.fireTimes(el, halfDuration: number): { number }
	local out = {}
	if (el.period or 0) <= 0 then
		return out
	end
	for half = 0, 1 do
		local t = el.period + (el.phase or 0)
		while t <= halfDuration + 1e-6 do
			table.insert(out, half * halfDuration + t)
			t += el.period
		end
	end
	return out
end

--[[
	Reloj de un elemento periódico con el reloj del partido [D-40]: el mismo instante para todos.
	`state` = { idx = {}, warn = {}, muted = {} } (una tabla por partido); `key` identifica el elemento.
	Devuelve qué toca en este paso y cuánto falta para el disparo:
	  "fire", 0          → dispara (una vez por ciclo, en los primeros 0,25 s)
	  "warn", restante   → avisa (una vez por ciclo, cuando falta `warning` o menos; nunca menos de `minWarning` de margen)
	  nil, restante      → nada
]]
function StadiumDefinition.periodicStep(state, key: string, el, elapsed: number, minWarning: number): (string?, number)
	if (el.period or 0) <= 0 then
		return nil, 0
	end
	local period = el.period
	local idx = math.floor((elapsed - (el.phase or 0)) / period)
	local phase = elapsed - (el.phase or 0) - idx * period
	if idx >= 1 and phase < 0.25 and state.idx[key] ~= idx then
		state.idx[key] = idx
		return "fire", 0
	end
	local warning = math.max(el.warning or 0, minWarning)
	if period - phase <= warning and state.warn[key] ~= idx then
		state.warn[key] = idx
		return "warn", period - phase
	end
	return nil, period - phase
end

-- ¿Hay un aviso ya dado cuyo disparo aún no ha llegado? Devuelve lo que falta (reloj del partido) o nil.
-- Sirve para repetir el aviso cuando el juego se reanuda tras un gol o una falta: el reloj estuvo parado y los
-- clientes ya dieron el aviso por caducado.
function StadiumDefinition.pendingWarn(state, key: string, el, elapsed: number, minWarning: number): number?
	if (el.period or 0) <= 0 then
		return nil
	end
	local period = el.period
	local idx = math.floor((elapsed - (el.phase or 0)) / period)
	local phase = elapsed - (el.phase or 0) - idx * period
	local warning = math.max(el.warning or 0, minWarning)
	if state.warn[key] == idx and period - phase <= warning and not state.muted[key] then
		return period - phase
	end
	return nil
end

--[[
	Compuerta de un interruptor de LiveOps sobre un aviso o un disparo [D-40: todo disparo va anunciado].
	`on` = el interruptor está encendido AHORA. Si el aviso se suprime (interruptor apagado), el disparo de ese
	ciclo también se salta aunque el interruptor se encienda entre medias: nunca hay disparo sin su aviso.
	Devuelve si el aviso o el disparo deben salir.
]]
function StadiumDefinition.gate(state, key: string, what: string, on: boolean): boolean
	if what == "warn" then
		state.muted[key] = if on then nil else true
		return on
	end
	local muted = state.muted[key] == true
	state.muted[key] = nil
	return on and not muted
end

function StadiumDefinition.newClock()
	return { idx = {}, warn = {}, muted = {} }
end

-- Cañones del Tejado en espacio local: origen, diana y dirección del chorro.
function StadiumDefinition.cannons(name: string)
	local st = (Config.Stadiums :: any)[name]
	local out = {}
	for _, el in (st and st.elements) or {} do
		if el.kind == "Canon" then
			for _, c in el.cannons do
				local o, t = StadiumDefinition.toLocal(c.origin), StadiumDefinition.toLocal(c.target)
				local dx, dz = t.x - o.x, t.z - o.z
				local len = math.sqrt(dx * dx + dz * dz)
				table.insert(out, {
					id = c.id,
					origin = o,
					target = t,
					dir = { x = dx / len, z = dz / len },
					length = len,
					width = el.jetWidth,
					landingRadius = el.landingRadius,
					flightTime = el.flightTime,
				})
			end
		end
	end
	return out
end

-- ¿En qué chorro está un punto local? Devuelve el cañón o nil. El chorro es la franja de `width` studs que va
-- del cañón a su zona de aterrizaje.
function StadiumDefinition.jetAt(name: string, x: number, z: number)
	for _, c in StadiumDefinition.cannons(name) do
		local px, pz = x - c.origin.x, z - c.origin.z
		local along = px * c.dir.x + pz * c.dir.z
		local across = math.abs(px * -c.dir.z + pz * c.dir.x)
		if along >= -1 and along <= c.length - c.landingRadius and across <= c.width / 2 then
			return c
		end
	end
	return nil
end

-- Zona del estadio bajo un punto local (y = altura sobre el suelo): "Arena" (bandas de ola), "Hielo" o
-- "Chorro"; "" si no hay nada.
function StadiumDefinition.zoneAt(name: string, x: number, z: number, y: number?): string
	local st = (Config.Stadiums :: any)[name]
	if not st then
		return ""
	end
	local h = y or 0
	for _, el in st.elements do
		if el.kind == "Ola" then
			local mz = z + HW
			for _, b in el.bands do
				if mz >= b.z0 and mz <= b.z1 then
					return "Arena"
				end
			end
		elseif el.kind == "Hielo" and h < 4 then
			local c = StadiumDefinition.toLocal(el.center)
			if (x - c.x) ^ 2 + (z - c.z) ^ 2 <= el.radius ^ 2 then
				return "Hielo"
			end
		elseif el.kind == "Canon" and h < 8 then
			if StadiumDefinition.jetAt(name, x, z) then
				return "Chorro"
			end
		end
	end
	return ""
end

-- Velocidad que deja a un cuerpo en la diana del cañón con la trayectoria fija (mismo tiempo de vuelo siempre).
-- `from` en local; devuelve vx, vy, vz en studs/s.
function StadiumDefinition.cannonVelocity(cannon, from: Point, gravity: number): (number, number, number)
	local T = cannon.flightTime
	local vx = (cannon.target.x - from.x) / T
	local vz = (cannon.target.z - from.z) / T
	local vy = gravity * T / 2
	return vx, vy, vz
end

-- Estructuras agarrables en espacio local.
function StadiumDefinition.structures(name: string)
	local st = (Config.Stadiums :: any)[name]
	local out = {}
	for _, s in (st and st.structures) or {} do
		local p = StadiumDefinition.toLocal(s.at)
		table.insert(out, { kind = s.kind, x = p.x, z = p.z, radius = s.radius })
	end
	return out
end

return StadiumDefinition
