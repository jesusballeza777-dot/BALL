--!strict
--[[
	FeedbackRules — qué responde el juego a cada acción (Vol. III DOC 02 §2.21–2.24). Lógica pura.

	· §2.21 Realce local, nunca pausa [D-45]: pulso visual del 5 % en 0,1 s y micro-zoom del 3 % en 0,12 s, solo
	  en la pantalla de quien lo vive. NINGUNA función de este módulo toca la simulación: devuelve datos que el
	  cliente aplica a la capa visual (QA-05 ampliada).
	· §2.22 Tabla evento → sonido, efecto, cámara, vibración e interfaz (Config.Feedback.Events).
	· §2.23 Patrones de vibración VB-01…VB-06; ajuste 0–100 % (60 % por defecto) e independiente de
	  «reducir movimiento» [D-46].
	· §2.24 Efectos V-01…V-16 con su presupuesto por gama y su comportamiento en alta legibilidad. Los efectos de
	  información (V-01, V-06, V-11, V-13) nunca se ocultan. Presupuesto total: 300 partículas.
	· §5.15 «Reducir movimiento» [D-52]: la cámara no tiembla y las transiciones son fundidos.
]]

local FeedbackRules = {}

export type Options = {
	reduceMotion: boolean?,
	vibration: number?, -- 0..1
	quality: string?, -- "alta" | "basica"
	legible: boolean?,
	involved: boolean?, -- ¿es quien lo vive? (sacudida solo al implicado)
}

-- Partículas de un efecto según la gama y la alta legibilidad. Devuelve nil si el efecto se oculta.
function FeedbackRules.particles(id: string, opts: Options?, cfg): number?
	local e = cfg.Feedback.Effects[id]
	if not e then
		return nil
	end
	local o = opts or {}
	local n = e.particles
	if o.quality == "basica" then
		if type(e.mobile) == "number" then
			n = e.mobile
		end
	end
	if o.legible then
		if e.legible == "oculta" and not e.info then
			return nil
		elseif type(e.legible) == "number" then
			n = math.min(n, e.legible)
		end
	end
	return n
end

-- ¿Se ve el efecto? Los de información nunca se ocultan.
function FeedbackRules.visible(id: string, opts: Options?, cfg): boolean
	local e = cfg.Feedback.Effects[id]
	if not e then
		return false
	end
	if e.info then
		return true
	end
	return FeedbackRules.particles(id, opts, cfg) ~= nil
end

-- Reparte el presupuesto de partículas: los efectos de información primero y sin recorte; el resto se escala
-- en proporción para no pasar de 300. `requests` = { {id, particles} }; devuelve las partículas concedidas.
function FeedbackRules.allocate(requests: { { id: string, particles: number } }, cfg): { number }
	local budget = cfg.Feedback.ParticleBudget
	local out = table.create(#requests, 0)
	local infoUsed, rest = 0, 0
	for i, r in requests do
		local e = cfg.Feedback.Effects[r.id]
		if e and e.info then
			out[i] = r.particles
			infoUsed += r.particles
		else
			rest += r.particles
		end
	end
	local left = math.max(0, budget - infoUsed)
	local k = if rest > left and rest > 0 then left / rest else 1
	for i, r in requests do
		local e = cfg.Feedback.Effects[r.id]
		if not (e and e.info) then
			out[i] = math.floor(r.particles * k)
		end
	end
	return out
end

-- Pulsos de vibración { t (ms desde el inicio), dur (ms), intensity } escalados por el ajuste del jugador.
-- VB-04 (rampa) recibe la carga 0..1 en `charge`.
function FeedbackRules.vibration(id: string, setting: number?, cfg, charge: number?)
	local p = cfg.Feedback.Vibration[id]
	local s = math.clamp(if setting == nil then cfg.Feedback.VibrationDefault else setting, 0, 1)
	local out = {}
	if not p or s <= 0 then
		return out
	end
	if p.ramp then
		table.insert(out, { t = 0, dur = 50, intensity = p.intensity * math.clamp(charge or 0, 0, 1) * s })
		return out
	end
	local t = 0
	for _, dur in p.pulses do
		table.insert(out, { t = t, dur = dur, intensity = p.intensity * s })
		t += dur + p.gap
	end
	return out
end

-- Respuesta resuelta a un evento del servidor (§2.22) con los ajustes del jugador.
function FeedbackRules.forEvent(name: string, opts: Options?, cfg)
	local ev = cfg.Feedback.Events[name]
	if not ev then
		return nil
	end
	local o = opts or {}
	local cam = ev.cam
	if cam then
		-- [§5.15] «reducir movimiento» también reduce la vibración de cámara a 0; [§2.22] la sacudida del
		-- placaje, solo al implicado.
		local reduced = o.reduceMotion and (cam.kind == "sacudida" or cam.kind == "alejar")
		local notMine = cam.onlyInvolved and not o.involved
		if reduced or notMine then
			cam = nil
		end
	end
	local fx = ev.fx
	local particles = nil
	if fx and string.sub(fx, 1, 2) == "V-" then
		particles = FeedbackRules.particles(fx, o, cfg)
		if particles == nil and not FeedbackRules.visible(fx, o, cfg) then
			fx = nil
		end
	end
	return {
		sound = ev.sound,
		fx = fx,
		particles = particles,
		cam = cam,
		vib = if ev.vib then FeedbackRules.vibration(ev.vib, o.vibration, cfg) else {},
		ui = ev.ui,
		pulse = ev.pulse == true and o.involved ~= false,
		microZoom = ev.microZoom == true and not o.reduceMotion,
	}
end

-- [§2.21] Escala visual del pulso (1 → 1,05 → 1 en 0,1 s). Solo capa visual.
function FeedbackRules.pulseScale(t: number, cfg): number
	local P = cfg.Feedback.Pulse
	if t < 0 or t > P.duration then
		return 1
	end
	return 1 + (P.scale - 1) * math.sin(math.pi * t / P.duration)
end

-- [§2.21] Factor de campo de visión del micro-zoom (1 → 0,97 → 1 en 0,12 s).
function FeedbackRules.microZoom(t: number, reduceMotion: boolean?, cfg): number
	local Z = cfg.Feedback.MicroZoom
	if reduceMotion or t < 0 or t > Z.duration then
		return 1
	end
	return 1 - Z.amount * math.sin(math.pi * t / Z.duration)
end

-- [§5.15] Movimiento de un elemento de interfaz con o sin «reducir movimiento».
function FeedbackRules.uiMotion(element: string, reduceMotion: boolean?, cfg)
	local m = cfg.UIKit.Motion[element]
	if not m then
		return nil
	end
	if reduceMotion then
		return { kind = m.reduced, duration = m.reducedDuration or 0 }
	end
	return { kind = m.normal, duration = m.duration or m.enter, back = m.back, stay = m.stay, exit = m.exit }
end

-- [§2.22] El servidor convierte un evento físico en el nombre de la tabla. Devuelve nil si no hay respuesta.
function FeedbackRules.eventFor(kind: string, data): string?
	local d = data or {}
	if kind == "Grab" then
		return if d.ok == false
			then "AgarreFallido"
			elseif d.kind == "Balon" and d.hug then "AbrazarBalon"
			else "AgarreConseguido"
	elseif kind == "Release" then
		return if d.thrown then "SoltarConImpulso" else nil
	elseif kind == "Tackle" then
		return if d.hit then "PlacajeAcertado" else "PlacajeFallido"
	elseif kind == "Fall" then
		return "Caer"
	elseif kind == "GetUp" then
		return "Levantarse"
	elseif kind == "CatapultCharge" then
		return "CargarCatapulta"
	elseif kind == "CatapultLaunch" then
		return "Lanzar"
	elseif kind == "Landed" then
		return if d.hard then "AterrizajeDuro" else nil
	elseif kind == "Goal" then
		return if d.trapogol then "Trapogol" elseif d.against then "GolEnContra" else "Gol"
	elseif kind == "Foul" then
		return "Falta"
	elseif kind == "SinBin" then
		return "Expulsion"
	elseif kind == "HazardWarn" then
		return "AvisoEstadio"
	elseif kind == "TechniqueTier" then
		return "TecnicaSubeNivel"
	elseif kind == "Reward" then
		return "Recompensa"
	elseif kind == "RectaFinal" then
		return "RectaFinal"
	end
	return nil
end

return FeedbackRules
