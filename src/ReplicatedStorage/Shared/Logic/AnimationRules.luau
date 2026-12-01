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

---------------------------------------------------------------------------
-- [U-14] «Anima un juguete con lastre»: una única fuente de pose por articulación y estado.
-- Todo es visual: estas reglas no leen ni cambian la raíz física, la hitbox ni los tiempos del servidor.
---------------------------------------------------------------------------

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Peso de toda la capa de animación en un estado: 0 = cede al ragdoll (Caído), 1 = anima.
function AnimationRules.animationWeight(state: string, cfg): number
	return if cfg.Animation.Sources.Ragdoll[state] then 0 else 1
end

-- En un estado de ragdoll: «Fisica» (articulación con rótula del servidor) o «Flojo» (el resto: cuelga suelta
-- en el cliente, hacia el reposo). Nunca una animación.
function AnimationRules.ragdollDriver(joint: string, cfg): string
	return if table.find(cfg.Performance.RagdollJoints, joint) then "Fisica" else "Flojo"
end

local function claims(S, name: string, joint: string, state: string, layers): boolean
	local layer = layers[name]
	if not layer or (layer.weight or 1) <= 0 or layer.pose[joint] == nil then
		return false
	end
	local states = S.States[name]
	if states and not states[state] then
		return false
	end
	local joints = S.Joints[name]
	return not joints or joints[joint] == true
end

--[[
	Fuentes de pose de una articulación, de la que manda a la que queda debajo.
	`layers` = { [fuente] = { pose = { [articulación] = … }, weight = 0..1 } } con lo que cada sistema quiere escribir.
	La primera de la lista es LA fuente; las siguientes solo existen mientras la de arriba entra o sale (peso < 1), y
	la lista se corta en la primera con peso 1. Lista vacía = reposo. En un estado de ragdoll: { "Ragdoll" }.
]]
function AnimationRules.poseStack(joint: string, state: string, layers, cfg): { string }
	local S = cfg.Animation.Sources
	if S.Ragdoll[state] then
		return { "Ragdoll" }
	end
	local out = {}
	local only = S.Exclusive[state]
	if only and layers[only] and (layers[only].weight or 1) > 0 then
		if claims(S, only, joint, state, layers) then
			table.insert(out, only)
		end
		return out
	end
	for _, name in S.Order do
		if claims(S, name, joint, state, layers) then
			table.insert(out, name)
			if (layers[name].weight or 1) >= 1 then
				break
			end
		end
	end
	return out
end

-- La única fuente de pose de una articulación en un estado («Reposo» si nadie la reclama).
function AnimationRules.poseSource(joint: string, state: string, layers, cfg): string
	return AnimationRules.poseStack(joint, state, layers, cfg)[1] or "Reposo"
end

-- ¿Puede una capa aditiva (golpe, mirada, retraso de cabeza, lastre, pulso) sumar sobre esta articulación?
-- Nunca sobre el ragdoll ni sobre una fuente rígida (la palma al contacto, el pie de apoyo).
function AnimationRules.additiveAllowed(layer: string, joint: string, source: string, cfg): boolean
	local S = cfg.Animation.Sources
	if source == "Ragdoll" or S.Rigid[source] then
		return false
	end
	local joints = S.Additive[layer]
	if joints == true then
		return true
	end
	return joints ~= nil and joints[joint] == true
end

-- ¿Lleva la articulación el retardo de extremidad blanda? Las fuentes rígidas escriben tal cual.
function AnimationRules.soft(source: string, cfg): boolean
	return not cfg.Animation.Sources.Rigid[source]
end

-- Un gesto tiene una sola fuente: la animación del catálogo si se reproduce una; si no, el clip A-31…A-38.
function AnimationRules.gestureSource(hasCatalogClip: boolean): string
	return if hasCatalogClip then "Catalogo" else "Gesto"
end

-- Animaciones del catálogo: el gesto, como los gestos (manos libres en juego); el resto, fuera del juego activo.
function AnimationRules.catalogAllowed(slot: string, inPlay: boolean, handsBusy: boolean): boolean
	if slot == "gesto" then
		return AnimationRules.gestureAllowed(handsBusy, inPlay)
	end
	return not inPlay
end

-- Al recuperar: peso de la animación sobre la pose visible capturada del ragdoll (0 → 1 en Recover.Blend s).
function AnimationRules.recoverBlend(sinceUp: number, cfg): number
	local T = cfg.Animation.Recover.Blend
	return if T <= 0 then 1 else smooth(sinceUp / T)
end

-- Muelle amortiguado (frecuencia en Hz, amortiguamiento relativo). Subpasos de 1/120 s: estable con cualquier dt.
function AnimationRules.spring(
	x: number,
	v: number,
	target: number,
	dt: number,
	freq: number,
	damping: number
): (number, number)
	if dt <= 0 then
		return x, v
	end
	local w = 2 * math.pi * freq
	local n = math.max(1, math.ceil(dt * 120))
	local h = dt / n
	for _ = 1, n do
		v += (w * w * (target - x) - 2 * damping * w * v) * h
		x += v * h
	end
	return x, v
end

-- Retraso de cabeza: objetivo del muelle del cuello (rad) para la aceleración (studs/s²) y la velocidad (studs/s)
-- del cuerpo en su propio marco y su giro (rad/s). atras > 0 = la cabeza se queda atrás; lado > 0 = cae hacia la
-- izquierda del cuerpo (acelera a la derecha); giro = guiñada pendiente (la cabeza gira después que el cuerpo).
function AnimationRules.headLagTarget(
	accForward: number,
	accRight: number,
	speedForward: number,
	turnRate: number,
	cfg
): (number, number, number)
	local H = cfg.Animation.HeadLag
	local back = math.clamp(H.PerAccel * accForward + H.PerSpeed * speedForward, -H.Max, H.Max)
	local side = math.clamp(H.PerAccel * accRight, -H.Max, H.Max)
	local yaw = math.clamp(-H.PerTurn * turnRate, -H.Max, H.Max)
	return back, side, yaw
end

-- Lastre: objetivo del muelle de la cadera. hundir (studs, > 0 = baja) responde a la frenada vertical (aterrizar);
-- atras y lado (rad) inclinan el cuerpo alrededor del lastre al acelerar y al frenar. Solo la articulación Root.
function AnimationRules.ballastTarget(
	accUp: number,
	accForward: number,
	accRight: number,
	cfg
): (number, number, number)
	local B = cfg.Animation.Ballast
	local drop = math.clamp(B.DropPerAccel * accUp, -B.MaxDrop * 0.5, B.MaxDrop)
	local back = math.clamp(B.TiltPerAccel * accForward, -B.MaxTilt, B.MaxTilt)
	local side = math.clamp(B.TiltPerAccel * accRight, -B.MaxTilt, B.MaxTilt)
	return drop, back, side
end

-- Altura del punto de balanceo del lastre respecto a la articulación Root (studs; negativa = por debajo).
function AnimationRules.ballastPivot(rootJointHeight: number, cfg): number
	return cfg.Body.CenterOfMassHeight - rootJointHeight
end

--[[
	Zancada con apoyos (A-02…A-04): cadencia (`rate`, multiplica la velocidad del clip) y paso (`step`, studs que
	retrocede el pie mientras apoya) para que el pie de apoyo vaya a la velocidad del cuerpo. `skate` = lo que patina
	(studs/s): 0 mientras el paso y la cadencia quepan en sus límites.
]]
function AnimationRules.stride(
	id: string,
	speed: number,
	cfg
): { rate: number, step: number, skate: number, duty: number }
	local S = cfg.Animation.Stride
	local g = S.Clips[id]
	local c = cfg.Animation.Clips[id]
	if not g or not c then
		return { rate = 1, step = 0, skate = 0, duty = 0.5 }
	end
	local stance = g.duty * c.duration
	local k = math.clamp((speed - g.speed[1]) / (g.speed[2] - g.speed[1]), 0, 1)
	local want = g.step[1] + (g.step[2] - g.step[1]) * k
	local rate = math.clamp(speed * stance / want, S.RateMin, S.RateMax)
	local step = math.clamp(speed * stance / rate, 0, S.MaxStep)
	return { rate = rate, step = step, skate = speed - step * rate / stance, duty = g.duty }
end

-- Un pie en el ciclo: `ph` 0..1 con 0 = su pisada. Devuelve avance (+0,5 delante … −0,5 detrás, en pasos), altura
-- (0..1) y si apoya. En el apoyo retrocede a velocidad constante; en el vuelo vuelve y llega al suelo ya retrocediendo
-- (`match`, por defecto 1: iguala la velocidad del suelo si el apoyo dura medio ciclo; con menos apoyo la iguala en
-- parte, para no adelantar la pierna más de lo que da de sí).
function AnimationRules.gaitFoot(ph: number, duty: number, match: number?): (number, number, boolean)
	ph %= 1
	if ph < duty then
		return 0.5 - ph / duty, 0, true
	end
	local u = (ph - duty) / (1 - duty)
	local m = -math.min((1 - duty) / duty, match or 1) -- pendiente al despegar y al pisar, en unidades del vuelo
	local u2, u3 = u * u, u * u * u
	local x = (2 * u3 - 3 * u2 + 1) * -0.5 + (u3 - 2 * u2 + u) * m + (-2 * u3 + 3 * u2) * 0.5 + (u3 - u2) * m
	return x, math.sin(math.pi * u) ^ 2, false
end

--[[
	Extremidad de dos huesos (brazo o pierna) hacia un punto a distancia `dist` de su articulación: `lean` = ángulo
	(rad) del primer hueso respecto a la línea al objetivo, `bend` = flexión de la articulación media, `miss` = lo
	que falta si el objetivo queda fuera de alcance (0 si llega).
]]
function AnimationRules.twoBone(dist: number, upper: number, lower: number): (number, number, number)
	local reach = upper + lower
	local lo = math.abs(upper - lower) + 1e-4
	local d = math.clamp(dist, lo, reach - 1e-4)
	local lean = math.acos(math.clamp((upper * upper + d * d - lower * lower) / (2 * upper * d), -1, 1))
	local inner = math.acos(math.clamp((upper * upper + lower * lower - d * d) / (2 * upper * lower), -1, 1))
	return lean, math.pi - inner, math.max(0, dist - reach)
end

--[[
	Recepción: punto del balón al que va la palma de un lado (`side` −1 izquierda, +1 derecha). Coordenadas en el
	marco del torso con origen en el hombro (+X derecha, +Y arriba, −Z delante): (cx, cy, cz) = centro del balón,
	`radius` = su radio, `reach` = alcance del brazo hasta la palma. Busca el punto de la esfera (radio + palma) más
	cercano al hombro abierto (Grip.Spread hacia fuera, Grip.Drop hacia abajo) y, si no llega, lo acerca al hombro.
	Devuelve el punto y lo que falta para tocarlo (0 si llega).
]]
function AnimationRules.gripContact(
	cx: number,
	cy: number,
	cz: number,
	radius: number,
	side: number,
	reach: number,
	cfg
): (number, number, number, number)
	local G = cfg.Animation.Grip
	local R = radius + G.Palm
	local function onSphere(ax: number, ay: number, az: number): (number, number, number)
		local dx, dy, dz = ax - cx, ay - cy, az - cz
		local len = math.sqrt(dx * dx + dy * dy + dz * dz)
		if len < 1e-6 then
			return cx, cy, cz - R
		end
		return cx + dx / len * R, cy + dy / len * R, cz + dz / len * R
	end
	local lo, hi = 0, 1 -- fracción de apertura que aún llega
	local bx, by, bz = onSphere(0, 0, 0)
	for i = 0, 7 do
		local k = if i == 0 then 1 else (lo + hi) / 2
		local px, py, pz = onSphere(side * G.Spread * k, -G.Drop * k, 0)
		if math.sqrt(px * px + py * py + pz * pz) <= reach then
			bx, by, bz = px, py, pz
			if i == 0 then
				break
			end
			lo = k
		else
			hi = k
		end
	end
	return bx, by, bz, math.max(0, math.sqrt(bx * bx + by * by + bz * bz) - reach)
end

--[[
	Pase en dos tiempos. Tiempo local de A-17 a partir de las marcas del servidor: mientras carga (atributo
	PassCharge) avanza hasta Throw.Hold y espera con el torso girado; al soltar (ActAt = instante de liberación) el
	clip queda alineado con su marca «Suelta». Devuelve el tiempo y la fase («Carga» o «Suelta»).
]]
function AnimationRules.throwTime(chargeFor: number?, sinceRelease: number?, cfg): (number, string)
	local T = cfg.Animation.Throw
	local mark = cfg.Animation.Clips[T.Clip].marks[T.Mark][1]
	if sinceRelease then
		return mark + math.max(0, sinceRelease), "Suelta"
	end
	return math.clamp(chargeFor or 0, 0, T.Hold), "Carga"
end

-- Cadena del pase en el tiempo local `t` de A-17: giro atrás del torso (carga) y avance 0..1 del torso, el hombro
-- y el codo. El torso va por delante, la suelta cae con el torso ya girando y el codo termina el último.
function AnimationRules.throwChain(t: number, cfg): { coil: number, torso: number, shoulder: number, elbow: number }
	local T = cfg.Animation.Throw
	local function p(w: { number }): number
		return smooth((t - w[1]) / (w[2] - w[1]))
	end
	return { coil = smooth(t / T.Coil), torso = p(T.Torso), shoulder = p(T.Shoulder), elbow = p(T.Elbow) }
end

-- Sincroniza una marca del clip con el servidor: si el servidor la da a los `serverAt` s de empezar (p. ej. «De pie»
-- cuando acaba Levantándose), el clip corre hasta ahí al ritmo que hace coincidir su marca y después sigue normal.
function AnimationRules.syncedTime(id: string, mark: string, elapsed: number, serverAt: number, cfg): number
	local c = cfg.Animation.Clips[id]
	local m = c and c.marks and c.marks[mark] and c.marks[mark][1]
	if not m or serverAt <= 0 then
		return elapsed
	end
	if elapsed < serverAt then
		return elapsed * m / serverAt
	end
	return m + (elapsed - serverAt)
end

return AnimationRules
