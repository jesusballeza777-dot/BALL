--!strict
--[[
	AnimationRules — biblia de animación A-01…A-40 (Vol. III DOC 02 §2.25). Lógica pura.

	Decide QUÉ clip suena en cada capa, con qué peso (mezclas de entrada y salida) y en qué instante pasan sus
	marcas de evento. La animación nunca decide nada del juego: las marcas solo se sincronizan con los tiempos del
	servidor (el servidor sella cada acción con su hora en el modelo: atributos `Act` y `ActAt`).

	Capas: Locomoción · Torso · Acción · Aditiva · Cara · Cabeza. Como máximo 6 pistas activas de las 8 que
	permite cada Animator (DOC 02 §2.15). Los gestos (A-31…A-38) durante el juego activo solo usan la capa del
	torso y se cancelan si el jugador usa una mano. A-30 (taparse la cara) solo en pausas de juego.
]]

local AnimationRules = {}

local LAYER_PRIORITY = { Accion = 6, Torso = 5, Locomocion = 4, Aditiva = 3, Cabeza = 2, Cara = 1 }

function AnimationRules.clip(id: string, cfg)
	return cfg.Animation.Clips[id]
end

-- Clip de locomoción según el estado del cuerpo y la velocidad horizontal (studs/s).
function AnimationRules.locomotion(state: string, speed: number, sprint: boolean, cfg): string
	if state == "Tambaleo" then
		return "A-05"
	elseif state == "Caido" or state == "Arrastrado" then
		return "A-06"
	elseif state == "Lanzado" then
		return "A-20"
	elseif state == "Colgado" then
		return "A-15"
	end
	local A = cfg.Animation
	if speed < A.IdleBelow then
		return "A-01"
	elseif sprint then
		return "A-04"
	elseif speed < A.WalkBelow then
		return "A-02"
	end
	return "A-03"
end

-- Peso de un clip: sube en `blend[1]` s desde que empieza y baja en `blend[2]` s desde que se pide parar
-- (o desde que termina, si es de una vez). `stoppedAt` es nil mientras siga activo.
function AnimationRules.weight(id: string, elapsed: number, stoppedFor: number?, cfg): number
	local c = cfg.Animation.Clips[id]
	if not c then
		return 0
	end
	local blendIn = (c.blend and c.blend[1]) or 0
	local blendOut = (c.blend and c.blend[2]) or 0
	local w = if blendIn <= 0 then 1 else math.clamp(elapsed / blendIn, 0, 1)
	local out = stoppedFor
	if c.type == "UnaVez" or c.type == "Aditiva" then
		local over = elapsed - (c.duration or 0)
		if over > 0 then
			out = math.max(out or 0, over)
		end
	end
	if out then
		w *= if blendOut <= 0 then 0 else math.clamp(1 - out / blendOut, 0, 1)
	end
	return w
end

-- ¿Ha terminado del todo (contando la mezcla de salida)?
function AnimationRules.finished(id: string, elapsed: number, stoppedFor: number?, cfg): boolean
	return AnimationRules.weight(id, elapsed, stoppedFor, cfg) <= 0 and (elapsed > 0)
end

-- Tiempo local del clip (los bucles se repiten; los de una vez se detienen en su final).
function AnimationRules.localTime(id: string, elapsed: number, cfg): number
	local c = cfg.Animation.Clips[id]
	if not c or not c.duration then
		return elapsed
	end
	if c.type == "Bucle" then
		return elapsed % c.duration
	end
	return math.min(elapsed, c.duration)
end

-- Marcas de evento que pasan entre t0 y t1 (tiempos desde el inicio del clip). En los bucles se repiten.
function AnimationRules.marksBetween(id: string, t0: number, t1: number, cfg): { { name: string, at: number } }
	local c = cfg.Animation.Clips[id]
	local out = {}
	if not c or not c.marks or t1 <= t0 then
		return out
	end
	local dur = c.duration or math.huge
	local loops = c.type == "Bucle"
	for name, times in c.marks do
		for _, m in times do
			if loops then
				local k = math.floor(t0 / dur)
				while k * dur + m <= t1 do
					local at = k * dur + m
					if at > t0 then
						table.insert(out, { name = name, at = at })
					end
					k += 1
				end
			elseif m > t0 and m <= t1 then
				table.insert(out, { name = name, at = m })
			end
		end
	end
	table.sort(out, function(a, b)
		return a.at < b.at
	end)
	return out
end

-- Recorta la lista de pistas activas a las 6 de más prioridad (acción > torso > locomoción > aditiva > cabeza >
-- cara; a igual capa, la más reciente).
function AnimationRules.budget(tracks: { { id: string, start: number } }, cfg): { { id: string, start: number } }
	local list = table.clone(tracks)
	table.sort(list, function(a, b)
		local la = LAYER_PRIORITY[(cfg.Animation.Clips[a.id] or {}).layer or ""] or 0
		local lb = LAYER_PRIORITY[(cfg.Animation.Clips[b.id] or {}).layer or ""] or 0
		if la ~= lb then
			return la > lb
		end
		return a.start > b.start
	end)
	while #list > cfg.Animation.MaxTracks do
		table.remove(list)
	end
	return list
end

-- Gestos: en juego activo, solo si las manos están libres; un gesto en curso se cancela al usar una mano.
function AnimationRules.gestureAllowed(handsBusy: boolean, inPlay: boolean): boolean
	return not (inPlay and handsBusy)
end

-- A-30 solo en pausas de juego.
function AnimationRules.allowed(id: string, inPlay: boolean, cfg): boolean
	local c = cfg.Animation.Clips[id]
	if not c then
		return false
	end
	if c.onlyInPause and inPlay then
		return false
	end
	return true
end

-- Próximo parpadeo (A-39): cada 3–5 s. `r` en 0..1.
function AnimationRules.nextBlink(now: number, r: number, cfg): number
	local every = cfg.Animation.Clips["A-39"].every
	return now + every[1] + (every[2] - every[1]) * r
end

-- Clip de acción para cada acción del servidor (sello `Act` en el modelo).
local ACTION = {
	Empujon = "A-21",
	Carrera = "A-22",
	Plancha = "A-23",
	Doble = "A-22",
	Apartar = "A-24",
	Pase = "A-17",
	Alcanzar = "A-11",
	CatapultaSuelta = "A-19",
	CatapultaCarga = "A-18",
	Salto = "A-25",
	AterrizajeSuave = "A-26",
	AterrizajeDuro = "A-27",
	GolpeLeve = "A-28",
	GolpeFuerte = "A-29",
	LevantarseArriba = "A-07",
	LevantarseAbajo = "A-08",
	LevantarseAyuda = "A-09",
	Sacudirse = "A-10",
	TaparseCara = "A-30",
	Lanzame = "A-31",
	Cadena = "A-32",
	Atras = "A-33",
	Aqui = "A-34",
	Bien = "A-35",
	Perdon = "A-36",
	Saludo = "A-37",
	Celebrar = "A-38",
}
function AnimationRules.forAction(action: string): string?
	return ACTION[action]
end

-- Mirar el balón (A-40): giro de cabeza acotado hacia el balón (radianes), suavizado por el cliente.
function AnimationRules.lookAt(dx: number, dz: number, facing: number, maxYaw: number): number
	local target = math.atan2(-dx, -dz)
	local d = (target - facing + math.pi) % (2 * math.pi) - math.pi
	return math.clamp(d, -maxYaw, maxYaw)
end

return AnimationRules
