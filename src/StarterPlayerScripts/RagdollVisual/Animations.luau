--[[
	Animations — animaciones procedurales de duración fija (DOC 12 E y F).

	"Duración fija, fuera del juego activo" y "con los mismos tiempos para todos" (DOC 12 §12.10).
	Cada animación es una función pura f(t, dur) → { [articulación] = CFrame } aplicada a
	Motor6D.Transform. Sin recursos externos: cada pieza se puede sustituir por un AnimationTrack
	del equipo de arte (paso 14 «Arte») sin tocar la lógica.

	Convenciones (rig mirando a −Z): rotar +X en hombro/cadera = extremidad hacia delante;
	rotar Z en hombro derecho (+) / izquierdo (−) = brazo en cruz; −X en cintura = inclinarse.
]]

local Animations = {}

local sin, rad, pi = math.sin, math.rad, math.pi
local A = CFrame.Angles

local function arms(lx, lz, rx, rz)
	return { LeftShoulder = A(lx, 0, lz), RightShoulder = A(rx, 0, rz) }
end

local function merge(a, b)
	for k, v in b do
		a[k] = v
	end
	return a
end

local function root(y: number, rx: number?, ry: number?, rz: number?)
	return CFrame.new(0, y, 0) * A(rx or 0, ry or 0, rz or 0)
end

local function bounce(t, freq, amp)
	return math.abs(sin(t * freq * pi)) * amp
end

local DEF = {}

---------------------------------------------------------------------------
-- Entradas (2,0 s)
---------------------------------------------------------------------------
DEF.anim_tunel_clasico = function(t)
	local s = t * 9
	local wave = if t > 1.2 then sin((t - 1.2) * 14) * 0.5 else 0
	return merge(
		arms(sin(s) * 0.6, -0.2, if t > 1.2 then pi * 0.85 else -sin(s) * 0.6, if t > 1.2 then 0.4 + wave else 0.2),
		{
			LeftHip = A(-sin(s) * 0.5, 0, 0),
			RightHip = A(sin(s) * 0.5, 0, 0),
			Root = root(bounce(t, 4.5, 0.35)),
		}
	)
end
DEF.anim_rodar_al_campo = function(t, dur)
	local p = math.clamp(t / (dur * 0.8), 0, 1)
	return merge(arms(rad(150), -0.6, rad(150), 0.6), {
		Root = root(1.2 * sin(p * pi), -p * 2 * pi * 2),
		LeftHip = A(rad(100), 0, 0),
		RightHip = A(rad(100), 0, 0),
		LeftKnee = A(-rad(110), 0, 0),
		RightKnee = A(-rad(110), 0, 0),
		Neck = A(rad(30), 0, 0),
	})
end
DEF.anim_lanzado_por_la_aficion = function(t, dur)
	local p = math.clamp(t / dur, 0, 1)
	local h = 14 * (1 - p) ^ 2
	return merge(arms(pi, -0.4, pi, 0.4), {
		Root = root(h, 0, p * pi * 4, 0),
		LeftHip = A(sin(t * 12) * 0.6, 0, 0),
		RightHip = A(-sin(t * 12) * 0.6, 0, 0),
	})
end
DEF.anim_desenrollarse = function(t, dur)
	local p = math.clamp(t / (dur * 0.7), 0, 1)
	return merge(arms(rad(90) * (1 - p), -1.2 * p, rad(90) * (1 - p), 1.2 * p), {
		Root = root(-1.2 * (1 - p), rad(90) * (1 - p) - p * 0, 0, (1 - p) * pi * 3),
		Waist = A(-rad(40) * (1 - p), 0, 0),
	})
end

---------------------------------------------------------------------------
-- Presentación (2,0 s) y poses (bucle)
---------------------------------------------------------------------------
DEF.anim_brazos_cruzados = function(t)
	return {
		LeftShoulder = A(rad(75), 0, rad(35)),
		RightShoulder = A(rad(75), 0, -rad(35)),
		LeftElbow = A(rad(70), 0, 0),
		RightElbow = A(rad(70), 0, 0),
		Neck = A(-0.1 + sin(t * 3) * 0.04, 0, 0),
		Root = root(0.05 * sin(t * 2)),
	}
end
DEF.anim_flexion_de_relleno = function(t, dur)
	local flex = if t < dur * 0.6 then 1 else math.max(0, 1 - (t - dur * 0.6) * 3)
	return merge(arms(0, -rad(90) * flex, 0, rad(90) * flex), {
		LeftElbow = A(rad(110) * flex, 0, 0),
		RightElbow = A(rad(110) * flex, 0, 0),
		Waist = A(rad(25) * (1 - flex), 0, 0),
		Root = root(-0.4 * (1 - flex)),
	})
end
DEF.anim_reverencia = function(t, dur)
	local p = sin(math.clamp(t / dur, 0, 1) * pi)
	return merge(arms(rad(40) * p, -0.2, -rad(20) * p, 0.4 * p), {
		Waist = A(-rad(55) * p, 0, 0),
		Neck = A(-rad(20) * p, 0, 0),
		RightHip = A(-rad(20) * p, 0, 0),
	})
end
DEF.anim_estiramiento = function(t)
	local s = sin(t * 2.5)
	return merge(arms(pi * 0.95, -0.3 + s * 0.3, pi * 0.95, 0.3 - s * 0.3), {
		Waist = A(0, 0, s * 0.25),
		Root = root(0.15 + 0.15 * s),
	})
end
DEF.anim_calentar_manos = function(t)
	local s = sin(t * 18) * 0.25
	return {
		LeftShoulder = A(rad(70), 0, rad(25) + s),
		RightShoulder = A(rad(70), 0, -rad(25) - s),
		LeftElbow = A(rad(60), 0, 0),
		RightElbow = A(rad(60), 0, 0),
		Neck = A(-0.15, 0, 0),
	}
end
DEF.anim_saltitos = function(t)
	return merge(arms(-0.2, -0.5, -0.2, 0.5), {
		Root = root(bounce(t, 3, 1.1)),
		LeftKnee = A(-bounce(t + 0.15, 3, 0.6), 0, 0),
		RightKnee = A(-bounce(t + 0.15, 3, 0.6), 0, 0),
	})
end

---------------------------------------------------------------------------
-- Victoria / derrota (3,0 s) y gesto (1,0 s)
---------------------------------------------------------------------------
DEF.anim_baile_de_victoria = function(t)
	local s = sin(t * 7)
	return merge(arms(rad(30), -1.2 - s * 0.4, rad(30), 1.2 - s * 0.4), {
		Root = root(bounce(t, 2.2, 0.4), 0, 0, s * 0.12),
		Waist = A(0, s * 0.4, 0),
		Neck = A(0, 0, -s * 0.2),
	})
end
DEF.anim_lanzar_al_capitan = function(t)
	local up = bounce(t, 1.4, 4.5)
	return merge(arms(pi, -0.5, pi, 0.5), {
		Root = root(up, sin(t * 4) * 0.4),
		LeftHip = A(rad(40), 0, 0),
		RightHip = A(rad(40), 0, 0),
	})
end
DEF.anim_desinflarse = function(t, dur)
	local p = math.clamp(t / dur, 0, 1)
	return merge(arms(rad(10), -0.1 * (1 - p), rad(10), 0.1 * (1 - p)), {
		Waist = A(-rad(35) * p, 0, 0),
		Neck = A(-rad(30) * p, 0, 0),
		Root = root(-0.6 * p),
		LeftKnee = A(-rad(30) * p, 0, 0),
		RightKnee = A(-rad(30) * p, 0, 0),
	})
end
DEF.anim_aplauso_deportivo = function(t)
	local c = (sin(t * 16) + 1) / 2
	return {
		LeftShoulder = A(rad(80), 0, rad(10) + c * 0.45),
		RightShoulder = A(rad(80), 0, -rad(10) - c * 0.45),
		LeftElbow = A(rad(40), 0, 0),
		RightElbow = A(rad(40), 0, 0),
		Neck = A(0.05, 0, 0),
	}
end
DEF.anim_choque_de_manoplas = function(t, dur)
	local p = math.clamp(t / dur, 0, 1)
	local clap = if p > 0.4 and p < 0.6 then 1 else 0
	return {
		LeftShoulder = A(pi * 0.9, 0, -0.5 + clap * 0.45),
		RightShoulder = A(pi * 0.9, 0, 0.5 - clap * 0.45),
		Root = root(bounce(p, 1, 0.6)),
	}
end

---------------------------------------------------------------------------
-- Celebraciones de gol (3,0 s fijos)
---------------------------------------------------------------------------
DEF.cele_brazos_al_cielo = function(t)
	return merge(arms(pi, -0.35, pi, 0.35), { Root = root(bounce(t, 2, 2.4)), Neck = A(0.3, 0, 0) })
end
DEF.cele_avioncito = function(t)
	return merge(arms(0, -rad(88), 0, rad(88)), {
		Root = root(0.2, 0, t * 2.4, sin(t * 3) * 0.35),
		Waist = A(-0.35, 0, 0),
	})
end
DEF.cele_gusano = function(t)
	local s = sin(t * 8)
	return merge(arms(pi * 0.95, -0.2, pi * 0.95, 0.2), {
		Root = root(-1.0, -rad(85), 0, 0),
		Waist = A(s * 0.5, 0, 0),
		Neck = A(-s * 0.4, 0, 0),
		LeftHip = A(-s * 0.5, 0, 0),
		RightHip = A(-s * 0.5, 0, 0),
	})
end
DEF.cele_cosido_rapido = function(t)
	local s = sin(t * 20)
	return {
		LeftShoulder = A(rad(60), 0, rad(10)),
		RightShoulder = A(rad(60) + s * 0.5, 0, -rad(20)),
		RightElbow = A(rad(60) + s * 0.6, 0, 0),
		Neck = A(-0.3, 0, 0),
		Root = root(-0.3),
	}
end
DEF.cele_castillo_de_arena = function(t, dur)
	local build = t < dur * 0.7
	local s = sin(t * 10)
	if build then
		return merge(arms(rad(70) + s * 0.3, 0.1, rad(70) - s * 0.3, -0.1), {
			Root = root(-0.9),
			LeftKnee = A(-rad(80), 0, 0),
			RightKnee = A(-rad(80), 0, 0),
			LeftHip = A(rad(70), 0, 0),
			RightHip = A(rad(70), 0, 0),
			Waist = A(-0.4, 0, 0),
		})
	end
	return merge(arms(pi * 0.8, -0.5, pi * 0.8, 0.5), { Root = root(bounce(t, 4, 1.4)), RightHip = A(rad(60), 0, 0) })
end
DEF.cele_muneco_de_nieve = function(t, dur)
	local p = math.clamp(t / dur, 0, 1)
	local h = math.floor(p * 3) / 3
	return merge(arms(0, -1.3, 0, 1.3), { Root = root(-1.2 + h * 1.6), Neck = A(0, sin(t * 3) * 0.3, 0) })
end
DEF.cele_desmayo_teatral = function(t, dur)
	local p = math.clamp(t / (dur * 0.35), 0, 1)
	return merge(arms(0, -0.15, 0, 0.15), { Root = root(-1.3 * p, rad(88) * p, 0, 0), Neck = A(0.2 * p, 0, 0) })
end
DEF.cele_concierto_de_calcetin = function(t)
	local strum = sin(t * 16) * 0.4
	return {
		LeftShoulder = A(rad(70), 0, rad(30)),
		LeftElbow = A(rad(60), 0, 0),
		RightShoulder = A(rad(40) + strum, 0, -rad(15)),
		RightElbow = A(rad(70), 0, 0),
		Waist = A(0, 0, sin(t * 4) * 0.15),
		Neck = A(sin(t * 8) * 0.2, 0, 0),
		Root = root(bounce(t, 2, 0.3)),
	}
end
DEF.cele_ola_de_peluches = function(t)
	local w = (sin(t * 5) + 1) / 2
	return merge(arms(pi * w, -0.3, pi * w, 0.3), { Root = root(w * 1.2) })
end
DEF.cele_coreografia_de_club = function(t)
	local beat = math.floor(t * 2) % 4
	local poses = {
		arms(pi, -0.4, pi, 0.4),
		arms(0, -rad(90), 0, rad(90)),
		arms(rad(90), 0, rad(90), 0),
		arms(pi * 0.5, -1, -0.3, 0.3),
	}
	return merge(poses[beat + 1], { Root = root(bounce(t, 4, 0.5), 0, beat * pi / 2, 0) })
end

-- Gestos de la rueda (DOC 04 §4.7): pequeño movimiento que acompaña a la burbuja.
DEF.gesto_Saludo = function(t)
	return merge(arms(0, -0.1, pi * 0.85, 0.4 + sin(t * 14) * 0.4), {})
end
DEF.gesto_Celebrar = DEF.cele_brazos_al_cielo
DEF.gesto_Lanzame = function(t)
	return merge(arms(pi, -0.3, pi, 0.3), { Root = root(bounce(t, 3, 0.8)) })
end
DEF.gesto_Aqui = function(t)
	return merge(arms(0, -0.1, pi * 0.9, 0.6 + sin(t * 10) * 0.3), {})
end
DEF.gesto_Perdon = function(_t)
	return merge(arms(rad(60), rad(20), rad(60), -rad(20)), { Neck = A(-0.4, 0, 0), Waist = A(-0.2, 0, 0) })
end

---------------------------------------------------------------------------
-- Pase T1 «Verano de Trapo» (Vol. II, E-10)
---------------------------------------------------------------------------
-- Gesto (1,0 s): surfea una ola imaginaria.
DEF.anim_surfista = function(t)
	local w = sin(t * 7)
	return merge(arms(0, -rad(80) + w * 0.2, 0, rad(80) + w * 0.2), {
		Root = root(-0.4 + bounce(t, 2, 0.3), 0, rad(70), w * 0.15),
		Waist = A(-rad(15), 0, w * 0.15),
		LeftHip = A(rad(30), 0, 0),
		RightHip = A(-rad(20), 0, 0),
		LeftKnee = A(-rad(40), 0, 0),
		RightKnee = A(-rad(40), 0, 0),
	})
end
-- Gesto (1,0 s): agita una toalla sobre la cabeza.
DEF.anim_saludo_con_toalla = function(t)
	return merge(arms(pi * 0.9, -0.2, pi * 0.95, 0.3 + sin(t * 16) * 0.5), {
		RightElbow = A(rad(30) + sin(t * 16) * 0.3, 0, 0),
		Neck = A(0, sin(t * 8) * 0.2, 0),
	})
end
-- Entrada (2,0 s): llega flotando en una colchoneta.
DEF.anim_llegada_en_colchoneta = function(t, dur)
	local p = math.clamp(t / (dur * 0.85), 0, 1)
	local float = sin(t * 4) * 0.15
	return merge(arms(pi * 0.95, -0.5, pi * 0.95, 0.5), {
		Root = root(-1.6 * (1 - p) + float, -rad(80) * (1 - p), 0, sin(t * 3) * 0.08),
		LeftElbow = A(rad(110) * (1 - p), 0, 0),
		RightElbow = A(rad(110) * (1 - p), 0, 0),
		LeftHip = A(rad(10), 0, 0),
		RightHip = A(rad(10), 0, 0),
	})
end
-- Pose (bucle): tumbado con las manoplas tras la cabeza.
DEF.anim_tomando_el_sol = function(t)
	return merge(arms(pi * 0.95, -0.9, pi * 0.95, 0.9), {
		Root = root(-1.8, -rad(80), 0, 0),
		LeftElbow = A(rad(130), 0, 0),
		RightElbow = A(rad(130), 0, 0),
		RightHip = A(rad(25), 0, 0),
		RightKnee = A(-rad(50), 0, 0),
		Waist = A(sin(t * 1.5) * 0.04, 0, 0), -- respira
	})
end
-- Presentación (2,0 s): posa en un marco de postal.
DEF.anim_postal_de_verano = function(t)
	local pop = math.min(t / 0.3, 1)
	return merge(arms(pi * 0.6 * pop, -0.6, rad(40), rad(110) * pop), {
		Root = root(bounce(t, 1, 0.15), 0, rad(15), 0),
		Waist = A(0, 0, rad(10) * pop),
		Neck = A(0, rad(15), rad(10)),
		LeftHip = A(0, 0, -rad(10)),
	})
end
-- Celebración (3,0 s): se tira de cabeza a la gelatina.
DEF.cele_chapuzon = function(t, dur)
	local p = math.clamp(t / dur, 0, 1)
	local jump = if p < 0.45 then sin(p / 0.45 * pi) * 3.5 else -1.2 * math.min((p - 0.45) / 0.2, 1)
	local dive = math.min(p / 0.4, 1)
	return merge(arms(pi * dive, -0.15, pi * dive, 0.15), {
		Root = root(jump, rad(120) * dive, 0, 0),
		LeftHip = A(-rad(10), 0, 0),
		RightHip = A(-rad(10), 0, 0),
		Neck = A(rad(20) * dive, 0, 0),
	})
end
-- Victoria (3,0 s): conga con flotadores.
DEF.anim_fiesta_de_playa = function(t)
	local step = sin(t * 8)
	return merge(arms(rad(70), -0.3, rad(70), 0.3), {
		Root = root(bounce(t, 4, 0.25), 0, step * 0.15, 0),
		Waist = A(0, 0, step * 0.25),
		LeftHip = A(if step > 0 then 0 else 0, 0, -math.max(step, 0) * 0.6),
		RightHip = A(0, 0, math.max(-step, 0) * 0.6),
		LeftElbow = A(rad(60), 0, 0),
		RightElbow = A(rad(60), 0, 0),
	})
end
-- Derrota (3,0 s): se hunde en la arena con dignidad.
DEF.anim_enterrado_en_la_arena = function(t, dur)
	local p = math.clamp(t / (dur * 0.8), 0, 1)
	return merge(arms(rad(20) * (1 - p), -0.2, rad(20) * (1 - p), 0.2), {
		Root = root(-3.2 * p, 0, 0, 0),
		Neck = A(-rad(10) * p, 0, 0),
		RightShoulder = A(if p > 0.85 then pi * 0.9 else 0, 0, 0.3), -- una manopla saluda al final
	})
end

Animations.Defs = DEF

Animations.Durations = {
	entrada = 2.0,
	presentacion = 2.0,
	pose = 2.0,
	victoria = 3.0,
	derrota = 3.0,
	gesto = 1.0,
	celebracion = 3.0,
}

function Animations.pose(id: string, t: number, dur: number)
	local f = DEF[id]
	if not f then
		return nil
	end
	return f(t, dur)
end

return Animations
