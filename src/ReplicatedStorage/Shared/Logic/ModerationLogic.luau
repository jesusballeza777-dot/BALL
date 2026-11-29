--[[
	ModerationLogic — comunicación sin chat y sanciones (DOC 04 regla 15 y §4.16; DOC 06 §6.13, Vol. II).

	Gestos: 3 cada 5 s; un exceso = 30 s de silencio de gestos; si se repite en el mismo partido, silencio el
	resto del partido. Cualquier jugador puede silenciar los gestos de otro solo para sí (US-46).
	Velocidad o posición imposible: corrección y registro; tras 3, expulsión del partido y 7 días sin Ranked.
	No hay texto libre entre jugadores: los gestos son la única comunicación en partido (QA-39).
]]

local ModerationLogic = {}

--[[
	Intento de gesto. state = { times = {t...}, silencedUntil, strikes, matchSilenced }.
	Devuelve (permitido, estado nuevo, sanción "silencio_30s" | "silencio_partido" | nil).
]]
function ModerationLogic.gesture(state, now: number, cfg)
	local G = cfg.Gestures
	local s = {
		times = {},
		silencedUntil = state.silencedUntil or 0,
		strikes = state.strikes or 0,
		matchSilenced = state.matchSilenced == true,
	}
	if s.matchSilenced or now < s.silencedUntil then
		return false, s, nil
	end
	for _, t in state.times or {} do
		if now - t < G.LimitWindow then
			table.insert(s.times, t)
		end
	end
	table.insert(s.times, now)
	if #s.times > G.LimitCount then
		s.strikes += 1
		s.times = {}
		if s.strikes >= 2 then
			s.matchSilenced = true -- reincidencia: el resto del partido (DOC 06 §6.13)
			return false, s, "silencio_partido"
		end
		s.silencedUntil = now + G.SilenceDuration
		return false, s, "silencio_30s"
	end
	return true, s, nil
end

-- Movimiento imposible (SanityChecker): devuelve la sanción tras sumar una infracción.
function ModerationLogic.impossibleMovement(count: number, cfg): (number, string?)
	local n = count + 1
	if n >= cfg.Sanctions.ImpossibleMovement.expelAfter then
		return n, "expulsion_partido"
	end
	return n, "correccion"
end

-- Nombre de club denunciado (§6.13): primera vez revisión; si se repite, disolución.
function ModerationLogic.clubNameReport(previousForced: number): string
	return if previousForced >= 1 then "disolucion" else "cambio_forzado"
end

return ModerationLogic
