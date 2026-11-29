--[[
	GameplayAnimations — poses procedurales de la biblia de animación A-01…A-40 (Vol. III DOC 02 §2.25).

	Cada clip es una función pura f(t, dur, info) → { [articulación] = CFrame } con t = tiempo local del clip
	(AnimationRules.localTime). Duraciones, mezclas, capas y marcas de evento viven en Config.Animation.Clips; aquí
	solo se dibuja el movimiento. Mismas convenciones que Animations.luau (rig mirando a −Z; +X en hombro/cadera
	= extremidad hacia delante; −X en cintura = inclinarse hacia delante).

	Principios del Vol. III para un muñeco de trapo «torpe pero valiente»: anticipación corta antes de cada acción,
	rebote y sobreoscilación al terminar (las extremidades son blandas), peso en el lastre (la cadera baja al pisar)
	y la cabeza siempre un poco por detrás del cuerpo.
]]

local GameplayAnimations = {}

local sin, cos, rad, pi, abs = math.sin, math.cos, math.rad, math.pi, math.abs
local A = CFrame.Angles
local TAU = 2 * pi

local function ease(x: number): number -- suave al entrar y al salir
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function back(x: number): number -- sobreoscilación al final (muelle)
	x = math.clamp(x, 0, 1)
	local s = 1.70158
	x -= 1
	return x * x * ((s + 1) * x + s) + 1
end
local function max0(x: number): number
	return math.max(0, x)
end
local function root(y: number, rx: number?, ry: number?, rz: number?)
	return CFrame.new(0, y, 0) * A(rx or 0, ry or 0, rz or 0)
end

-- Ciclo de paso (A-02…A-04): `ph` en 0..1, amplitudes de pierna y brazo, inclinación y rebote.
local function stride(ph: number, leg: number, arm: number, lean: number, bob: number, kneeLift: number)
	local s = sin(ph * TAU)
	local c = cos(ph * TAU)
	return {
		LeftHip = A(s * leg, 0, 0),
		RightHip = A(-s * leg, 0, 0),
		LeftKnee = A(-math.max(0, -s) * leg * kneeLift, 0, 0),
		RightKnee = A(-math.max(0, s) * leg * kneeLift, 0, 0),
		LeftAnkle = A(math.max(0, s) * 0.25, 0, 0),
		RightAnkle = A(math.max(0, -s) * 0.25, 0, 0),
		LeftShoulder = A(-s * arm, 0, -0.16 - arm * 0.15),
		RightShoulder = A(s * arm, 0, 0.16 + arm * 0.15),
		LeftElbow = A(0.25 + arm * 0.4, 0, 0),
		RightElbow = A(0.25 + arm * 0.4, 0, 0),
		Waist = A(lean, s * 0.12 * (arm + 0.2), 0),
		-- La cabeza va un poco por detrás: compensa la inclinación y el giro de la cintura.
		Neck = A(-lean * 0.55 + abs(c) * 0.04, -s * 0.08, 0),
		-- Dos golpes de lastre por ciclo: la cadera baja en cada pisada.
		Root = root(abs(c) * bob - bob * 0.5, 0, 0, s * 0.04),
	}
end

local C = {}

-- A-01 Reposo (bucle 2,4 s): respiración del relleno, balanceo suave y algún reajuste de manoplas.
C["A-01"] = function(t, dur)
	local p = t / dur
	local breath = sin(p * TAU)
	local sway = sin(p * TAU * 0.5)
	return {
		Waist = A(-0.03 + breath * 0.025, sway * 0.05, 0),
		Neck = A(0.02 - breath * 0.02, sway * -0.08, sin(p * TAU) * 0.03),
		LeftShoulder = A(breath * 0.04, 0, -0.14 - breath * 0.03),
		RightShoulder = A(breath * 0.04, 0, 0.14 + breath * 0.03),
		LeftElbow = A(0.15, 0, 0),
		RightElbow = A(0.15 + max0(sin(p * TAU * 2 - 1)) * 0.1, 0, 0),
		LeftHip = A(0, 0, -0.03),
		RightHip = A(0, 0, 0.03),
		Root = root(breath * 0.04, 0, 0, sway * 0.02),
	}
end

-- A-02 Andar (0,9 s; pisadas en 0,0 y 0,45).
C["A-02"] = function(t, dur)
	return stride(t / dur, 0.45, 0.35, -0.06, 0.16, 1.0)
end
-- A-03 Correr (0,6 s).
C["A-03"] = function(t, dur)
	return stride(t / dur, 0.75, 0.75, -0.16, 0.3, 1.2)
end
-- A-04 Sprint (0,45 s): torso muy inclinado y brazos que bombean.
C["A-04"] = function(t, dur)
	local pose = stride(t / dur, 0.95, 1.05, -0.32, 0.38, 1.35)
	pose.LeftElbow = A(1.0, 0, 0)
	pose.RightElbow = A(1.0, 0, 0)
	return pose
end
-- A-05 Tambaleo (0,6 s): molinillo de brazos, la cintura busca el equilibrio y vuelve con rebote.
C["A-05"] = function(t, dur)
	local p = t / dur
	local decay = 1 - ease(p)
	return {
		LeftShoulder = A(sin(t * 16) * 1.5 * decay, 0, -0.9 * decay - 0.15),
		RightShoulder = A(cos(t * 16) * 1.5 * decay, 0, 0.9 * decay + 0.15),
		Waist = A(sin(t * 10) * 0.28 * decay, 0, cos(t * 8) * 0.32 * decay),
		Neck = A(0, sin(t * 12) * 0.4 * decay, sin(t * 7) * 0.15 * decay),
		LeftHip = A(sin(t * 9) * 0.3 * decay, 0, -0.15 * decay),
		RightHip = A(-sin(t * 9) * 0.3 * decay, 0, 0.15 * decay),
		Root = root(-0.2 * decay, 0, 0, sin(t * 10) * 0.12 * decay),
	}
end
-- A-06 Bucle de caída (0,8 s): solo lo ve quien no tiene ragdoll físico (repeticiones, vista previa).
C["A-06"] = function(t, dur)
	local p = t / dur
	return {
		LeftShoulder = A(rad(160) + sin(p * TAU) * 0.2, 0, -0.9),
		RightShoulder = A(rad(160) - sin(p * TAU) * 0.2, 0, 0.9),
		LeftHip = A(0.3 + sin(p * TAU) * 0.15, 0, -0.2),
		RightHip = A(0.3 - sin(p * TAU) * 0.15, 0, 0.2),
		Neck = A(0.2, sin(p * TAU) * 0.2, 0),
	}
end
-- A-07 Levantarse boca arriba (1,2 s; «De pie» en 1,1): sentarse, rodar sobre las manos, empujar y sacudida.
C["A-07"] = function(t, dur)
	local p = t / dur
	local sit = ease(p / 0.35)
	local push = ease((p - 0.35) / 0.5)
	local settle = back((p - 0.85) / 0.15)
	local lowY = -2.2 * (1 - push) + 0.15 * (1 - settle) * push
	return {
		Root = root(lowY, rad(-60) * (1 - sit) * (1 - push) + rad(20) * sit * (1 - push), 0, 0),
		Waist = A(-0.9 * sit * (1 - push), 0, 0),
		LeftHip = A(rad(90) * (1 - push), 0, 0),
		RightHip = A(rad(90) * (1 - push), 0, 0),
		LeftKnee = A(-rad(100) * (1 - push) * sit, 0, 0),
		RightKnee = A(-rad(100) * (1 - push) * sit, 0, 0),
		LeftShoulder = A(-rad(40) * (1 - push) + rad(10) * settle, 0, -0.5),
		RightShoulder = A(-rad(40) * (1 - push) + rad(10) * settle, 0, 0.5),
		Neck = A(0.3 * (1 - push), 0, 0),
	}
end
-- A-08 Levantarse boca abajo (1,2 s): flexión de brazos, rodillas al pecho y se endereza.
C["A-08"] = function(t, dur)
	local p = t / dur
	local press = ease(p / 0.4)
	local tuck = ease((p - 0.35) / 0.35)
	local up = ease((p - 0.65) / 0.3)
	return {
		Root = root(-2.4 * (1 - up) + 0.2 * press * (1 - up), rad(80) * (1 - tuck), 0, 0),
		Waist = A(-0.6 * tuck * (1 - up), 0, 0),
		LeftShoulder = A(rad(90) * (1 - up), 0, -0.2),
		RightShoulder = A(rad(90) * (1 - up), 0, 0.2),
		LeftElbow = A(rad(70) * (1 - press), 0, 0),
		RightElbow = A(rad(70) * (1 - press), 0, 0),
		LeftHip = A(rad(100) * tuck * (1 - up), 0, 0),
		RightHip = A(rad(100) * tuck * (1 - up), 0, 0),
		LeftKnee = A(-rad(110) * tuck * (1 - up), 0, 0),
		RightKnee = A(-rad(110) * tuck * (1 - up), 0, 0),
	}
end
-- A-09 Levantarse con ayuda (0,4 s; «De pie» en 0,35): un tirón del compañero y un saltito.
C["A-09"] = function(t, dur)
	local p = t / dur
	local up = back(p / 0.85)
	return {
		Root = root(-1.6 * (1 - up) + sin(math.clamp(p, 0, 1) * pi) * 0.3),
		LeftShoulder = A(rad(120) * (1 - p), 0, -0.3),
		RightShoulder = A(rad(70), 0, 0.2),
		Waist = A(-0.5 * (1 - up), 0, 0),
		LeftKnee = A(-0.8 * (1 - up), 0, 0),
		RightKnee = A(-0.8 * (1 - up), 0, 0),
	}
end
-- A-10 Sacudirse la pelusa (aditiva 0,5 s): un temblor de perro mojado.
C["A-10"] = function(t, dur)
	local d = 1 - t / dur
	return {
		Waist = A(0, sin(t * 48) * 0.18 * d, sin(t * 40) * 0.08 * d),
		Neck = A(0, -sin(t * 48) * 0.25 * d, 0),
		LeftShoulder = A(0, 0, sin(t * 44) * 0.2 * d),
		RightShoulder = A(0, 0, -sin(t * 44) * 0.2 * d),
	}
end
-- A-11 Alcanzar con una mano (0,12 s; «Cierre» en 0,12): el brazo sale disparado.
C["A-11"] = function(t, dur)
	local p = back(t / dur)
	return {
		RightShoulder = A(rad(90) * p, 0, 0.1),
		RightElbow = A(0.05, 0, 0),
		Waist = A(-0.08 * p, -0.15 * p, 0),
	}
end
-- A-12 Llevar de lado (bucle 0,6 s): el balón bajo el brazo, el otro hace de contrapeso.
C["A-12"] = function(t, dur)
	local s = sin(t / dur * TAU)
	return {
		RightShoulder = A(rad(35), 0, rad(55)),
		RightElbow = A(rad(80), 0, 0),
		LeftShoulder = A(s * 0.5, 0, -0.35),
		Waist = A(-0.05, 0, -0.12 + s * 0.03),
	}
end
-- A-13 Abrazo (bucle 0,8 s): los dos brazos rodean el balón y la espalda se encorva.
C["A-13"] = function(t, dur)
	local s = sin(t / dur * TAU)
	return {
		LeftShoulder = A(rad(80), 0, rad(22)),
		RightShoulder = A(rad(80), 0, -rad(22)),
		LeftElbow = A(rad(45) + s * 0.05, 0, 0),
		RightElbow = A(rad(45) - s * 0.05, 0, 0),
		Waist = A(-0.22, 0, s * 0.04),
		Neck = A(0.25, 0, 0),
	}
end
-- A-14 Forcejeo (bucle 0,5 s): tirones a izquierda y derecha.
C["A-14"] = function(t, dur)
	local s = sin(t / dur * TAU)
	return {
		Waist = A(-0.1, s * 0.35, s * 0.1),
		LeftShoulder = A(0.7 + s * 0.4, 0, -0.5),
		RightShoulder = A(0.7 - s * 0.4, 0, 0.5),
		Neck = A(0.1, -s * 0.3, 0),
		Root = root(-0.25, 0, 0, s * 0.06),
	}
end
-- A-15 Colgarse (bucle 1,0 s): brazos arriba, las piernas hacen de péndulo.
C["A-15"] = function(t, dur)
	local s = sin(t / dur * TAU)
	return {
		LeftShoulder = A(pi * 0.95, 0, -0.12),
		RightShoulder = A(pi * 0.95, 0, 0.12),
		LeftHip = A(s * 0.4, 0, 0),
		RightHip = A(sin(t / dur * TAU + 0.5) * 0.4, 0, 0),
		LeftKnee = A(-0.35 - s * 0.1, 0, 0),
		RightKnee = A(-0.35 + s * 0.1, 0, 0),
		Waist = A(s * 0.08, 0, 0),
	}
end
-- A-16 Escalar (bucle 0,7 s; agarre en 0,35): mano sobre mano.
C["A-16"] = function(t, dur)
	local p = t / dur
	local s = sin(p * TAU)
	return {
		LeftShoulder = A(pi * 0.75 + s * 0.4, 0, -0.15),
		RightShoulder = A(pi * 0.75 - s * 0.4, 0, 0.15),
		LeftHip = A(0.6 - s * 0.5, 0, 0),
		RightHip = A(0.6 + s * 0.5, 0, 0),
		LeftKnee = A(-0.9 + s * 0.4, 0, 0),
		RightKnee = A(-0.9 - s * 0.4, 0, 0),
	}
end
-- A-17 Pase (0,35 s; «Suelta» en 0,2): carga atrás, empuja con los dos brazos y acompaña.
C["A-17"] = function(t, dur)
	local p = t / dur
	local wind = ease(p / 0.45)
	local fling = back((p - 0.45) / 0.55)
	local arm = -rad(30) * wind * (1 - fling) + rad(110) * fling
	return {
		LeftShoulder = A(arm, 0, -0.2),
		RightShoulder = A(arm, 0, 0.2),
		LeftElbow = A(0.6 * (1 - fling), 0, 0),
		RightElbow = A(0.6 * (1 - fling), 0, 0),
		Waist = A(0.15 * wind * (1 - fling) - 0.25 * fling, 0, 0),
	}
end
-- A-18 Carga de catapulta (bucle 0,4 s): brazos arriba que tiemblan, rodillas flexionadas.
C["A-18"] = function(t, _dur)
	local tremble = sin(t * 42) * 0.06
	return {
		LeftShoulder = A(pi * 0.9 + tremble, 0, -0.18),
		RightShoulder = A(pi * 0.9 - tremble, 0, 0.18),
		LeftKnee = A(-0.6, 0, 0),
		RightKnee = A(-0.6, 0, 0),
		LeftHip = A(0.35, 0, -0.15),
		RightHip = A(0.35, 0, 0.15),
		Waist = A(0.12 + tremble * 0.5, 0, 0),
		Root = root(-0.45),
	}
end
-- A-19 Suelta de catapulta (0,25 s; «Suelta» en 0,05): estirón explosivo hacia delante y arriba.
C["A-19"] = function(t, dur)
	local p = back(t / dur)
	return {
		LeftShoulder = A(pi * 0.9 - rad(60) * p, 0, -0.18),
		RightShoulder = A(pi * 0.9 - rad(60) * p, 0, 0.18),
		Waist = A(0.12 - 0.45 * p, 0, 0),
		LeftKnee = A(-0.6 * (1 - p), 0, 0),
		RightKnee = A(-0.6 * (1 - p), 0, 0),
		Root = root(-0.45 * (1 - p) + 0.3 * p),
	}
end
-- A-20 Vuelo del proyectil (bucle 0,6 s): hecho una bola, con las piernas que patalean un poco.
C["A-20"] = function(t, dur)
	local s = sin(t / dur * TAU)
	return {
		LeftHip = A(rad(105) + s * 0.15, 0, 0),
		RightHip = A(rad(105) - s * 0.15, 0, 0),
		LeftKnee = A(-rad(115), 0, 0),
		RightKnee = A(-rad(115), 0, 0),
		LeftShoulder = A(rad(115) + s * 0.3, 0, rad(40)),
		RightShoulder = A(rad(115) - s * 0.3, 0, -rad(40)),
		Waist = A(-0.5, 0, 0),
		Neck = A(0.3, 0, 0),
	}
end
-- A-21 Empujón (0,3 s; «Contacto» en 0,15).
C["A-21"] = function(t, dur)
	local p = t / dur
	local wind = ease(p / 0.45)
	local hit = back((p - 0.45) / 0.55)
	return {
		LeftShoulder = A(rad(40) * wind + rad(50) * hit, 0, -0.25),
		RightShoulder = A(rad(40) * wind + rad(50) * hit, 0, 0.25),
		LeftElbow = A(rad(80) * (1 - hit), 0, 0),
		RightElbow = A(rad(80) * (1 - hit), 0, 0),
		Waist = A(0.1 * wind - 0.3 * hit, 0, 0),
	}
end
-- A-22 Placaje en carrera (0,45 s; ventana de 0,1 a 0,35): hombro por delante, todo el cuerpo detrás.
C["A-22"] = function(t, dur)
	local p = t / dur
	local load = ease(p / 0.22)
	local drive = ease((p - 0.22) / 0.5)
	local rec = ease((p - 0.78) / 0.22)
	return {
		Waist = A(-0.55 * drive * (1 - rec) + 0.1 * load * (1 - drive), -0.4 * drive * (1 - rec), 0),
		RightShoulder = A(rad(70) * drive * (1 - rec), 0, rad(15)),
		LeftShoulder = A(-rad(40) * drive * (1 - rec), 0, -rad(35)),
		RightElbow = A(rad(100) * drive * (1 - rec), 0, 0),
		LeftHip = A(-0.5 * drive * (1 - rec), 0, 0),
		RightHip = A(0.7 * drive * (1 - rec), 0, 0),
		Root = root(-0.35 * load * (1 - rec)),
	}
end
-- A-23 Placaje en plancha (0,6 s; «Contacto» en 0,2): salto horizontal con los brazos por delante.
C["A-23"] = function(t, dur)
	local p = t / dur
	local dive = ease(p / 0.33)
	local land = ease((p - 0.7) / 0.3)
	return {
		Root = root(-1.2 * dive, -rad(80) * dive * (1 - land * 0.2), 0, 0),
		LeftShoulder = A(pi * 0.95 * dive, 0, -0.1),
		RightShoulder = A(pi * 0.95 * dive, 0, 0.1),
		LeftHip = A(-0.3 * dive, 0, 0),
		RightHip = A(-0.3 * dive, 0, 0),
		Neck = A(-0.5 * dive, 0, 0),
	}
end
-- A-24 Apartar (0,25 s; «Contacto» en 0,1): un manotazo lateral con el brazo libre.
C["A-24"] = function(t, dur)
	local p = back(t / dur)
	return {
		LeftShoulder = A(rad(70), 0, -rad(70) + rad(90) * p),
		Waist = A(0, rad(25) * p, 0),
	}
end
-- A-25 Salto (0,3 s; «Despegue» en 0,08): agacharse, estirarse y recoger las piernas.
C["A-25"] = function(t, dur)
	local p = t / dur
	local crouch = ease(p / 0.27) * (1 - ease((p - 0.27) / 0.2))
	local tuck = ease((p - 0.4) / 0.6)
	return {
		Root = root(-0.5 * crouch),
		LeftKnee = A(-0.9 * crouch - 0.7 * tuck, 0, 0),
		RightKnee = A(-0.9 * crouch - 0.7 * tuck, 0, 0),
		LeftHip = A(0.4 * crouch + 0.5 * tuck, 0, 0),
		RightHip = A(0.4 * crouch + 0.5 * tuck, 0, 0),
		LeftShoulder = A(-0.6 * crouch + pi * 0.7 * tuck, 0, -0.4),
		RightShoulder = A(-0.6 * crouch + pi * 0.7 * tuck, 0, 0.4),
	}
end
-- A-26 Aterrizaje suave (0,25 s): flexión y recuperación con rebote.
C["A-26"] = function(t, dur)
	local p = t / dur
	local k = sin(math.clamp(p, 0, 1) * pi) * (1 - p * 0.3)
	return {
		Root = root(-0.45 * k),
		LeftKnee = A(-0.8 * k, 0, 0),
		RightKnee = A(-0.8 * k, 0, 0),
		LeftHip = A(0.35 * k, 0, 0),
		RightHip = A(0.35 * k, 0, 0),
		LeftShoulder = A(0, 0, -0.5 * k),
		RightShoulder = A(0, 0, 0.5 * k),
	}
end
-- A-27 Aterrizaje duro (0,35 s; enlaza con A-06): se aplasta contra el suelo y rebota.
C["A-27"] = function(t, dur)
	local p = t / dur
	local squash = ease(p / 0.3)
	return {
		Root = root(-1.6 * squash + 0.2 * sin(math.clamp(p, 0, 1) * pi * 2) * (1 - p)),
		Waist = A(-0.6 * squash, 0, 0),
		LeftKnee = A(-1.4 * squash, 0, 0),
		RightKnee = A(-1.4 * squash, 0, 0),
		LeftHip = A(0.9 * squash, 0, -0.3),
		RightHip = A(0.9 * squash, 0, 0.3),
		LeftShoulder = A(0.4, 0, -1.0 * squash),
		RightShoulder = A(0.4, 0, 1.0 * squash),
	}
end
-- A-28 Golpe leve (aditiva 0,3 s): un respingo.
C["A-28"] = function(t, dur)
	local d = 1 - t / dur
	return {
		Waist = A(sin(t * 30) * 0.12 * d, 0, 0),
		Neck = A(-0.2 * d, 0, 0),
	}
end
-- A-29 Golpe fuerte (aditiva 0,45 s): latigazo de cintura y cabeza.
C["A-29"] = function(t, dur)
	local d = 1 - t / dur
	return {
		Waist = A(0.35 * d + sin(t * 26) * 0.15 * d, sin(t * 20) * 0.2 * d, 0),
		Neck = A(-0.45 * d, 0, sin(t * 22) * 0.2 * d),
		LeftShoulder = A(0, 0, -0.6 * d),
		RightShoulder = A(0, 0, 0.6 * d),
	}
end
-- A-30 Taparse la cara (2,0 s; solo en pausas): las manoplas tapan la cara y la cabeza niega despacio.
C["A-30"] = function(t, dur)
	local p = t / dur
	local cover = ease(p / 0.2) * (1 - ease((p - 0.85) / 0.15))
	return {
		LeftShoulder = A(rad(135) * cover, 0, rad(35) * cover),
		RightShoulder = A(rad(135) * cover, 0, -rad(35) * cover),
		LeftElbow = A(rad(110) * cover, 0, 0),
		RightElbow = A(rad(110) * cover, 0, 0),
		Neck = A(0.3 * cover, sin(t * 4) * 0.25 * cover, 0),
		Waist = A(-0.2 * cover, 0, 0),
	}
end

-- A-31…A-38 Gestos de la rueda (1,0 s, capa del torso).
local function gesture(fn)
	return function(t, dur)
		local env = ease(t / (dur * 0.15)) * (1 - ease((t - dur * 0.8) / (dur * 0.2)))
		local pose = fn(t, env)
		return pose
	end
end
C["A-31"] = gesture(function(t, e) -- Lánzame: brazos arriba saltando
	return {
		LeftShoulder = A(pi * 0.9 * e, 0, -0.3),
		RightShoulder = A(pi * 0.9 * e, 0, 0.3),
		Root = root(abs(sin(t * 10)) * 0.4 * e),
	}
end)
C["A-32"] = gesture(function(_t, e) -- Cadena: brazos en cruz ofreciendo las manoplas
	return { LeftShoulder = A(rad(20) * e, 0, -rad(80) * e), RightShoulder = A(rad(20) * e, 0, rad(80) * e) }
end)
C["A-33"] = gesture(function(t, e) -- Atrás: señala hacia atrás por encima del hombro
	return {
		RightShoulder = A(-rad(60) * e, 0, rad(30) * e),
		Neck = A(0, rad(50) * e, 0),
		Waist = A(0, rad(20) * e + sin(t * 6) * 0.05 * e, 0),
	}
end)
C["A-34"] = gesture(function(t, e) -- Aquí: agita el brazo
	return { RightShoulder = A(pi * 0.85 * e, 0, (0.3 + sin(t * 14) * 0.35) * e) }
end)
C["A-35"] = gesture(function(t, e) -- Bien: pulgar arriba con un saltito
	return {
		RightShoulder = A(rad(80) * e, 0, 0.1),
		RightElbow = A(rad(90) * e, 0, 0),
		Root = root(abs(sin(t * 6)) * 0.15 * e),
	}
end)
C["A-36"] = gesture(function(t, e) -- Perdón: manos juntas y cabeza gacha
	return {
		LeftShoulder = A(rad(60) * e, 0, rad(25) * e),
		RightShoulder = A(rad(60) * e, 0, -rad(25) * e),
		Neck = A(0.4 * e, sin(t * 3) * 0.1 * e, 0),
		Waist = A(-0.15 * e, 0, 0),
	}
end)
C["A-37"] = gesture(function(t, e) -- Saludo: mano en alto que se mueve
	return { RightShoulder = A(pi * 0.8 * e, 0, (0.4 + sin(t * 12) * 0.3) * e), Neck = A(0, -0.2 * e, 0) }
end)
C["A-38"] = gesture(function(t, e) -- Celebrar: brazos al cielo y botes
	return {
		LeftShoulder = A(pi * 0.9 * e, 0, -0.4 - sin(t * 12) * 0.2),
		RightShoulder = A(pi * 0.9 * e, 0, 0.4 + sin(t * 12) * 0.2),
		Root = root(abs(sin(t * 9)) * 0.5 * e),
	}
end)

GameplayAnimations.Clips = C

-- Pose de un clip (nil si no existe o es procedural: A-39 parpadeo y A-40 mirar el balón).
function GameplayAnimations.pose(id: string, t: number, dur: number)
	local f = C[id]
	if not f then
		return nil
	end
	return f(t, dur)
end

-- A-40 Mirar el balón: giro del cuello (yaw) ya acotado por AnimationRules.lookAt.
function GameplayAnimations.look(yaw: number, pitch: number): CFrame
	return A(pitch, yaw, 0)
end

return GameplayAnimations
