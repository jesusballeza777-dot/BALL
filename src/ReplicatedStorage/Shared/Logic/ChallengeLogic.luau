--[[
	ChallengeLogic — retos diarios acumulables (DOC 07 §7.7, Vol. II).

	· Cada día (UTC) se añade un reto a la reserva del jugador, hasta un máximo de 7. No caducan mientras dure
	  la temporada: quien vuelve tras unos días encuentra sus retos guardados («sin presión diaria», US-28).
	· Cada reto da 300 XP y 50 Retales.
	· Todos se pueden completar en Casual y con bots; ninguno exige ganar en Ranked ni tener amigos.
	  Los retos de victoria no cuentan victorias contra un equipo solo de bots (DOC 04 §4.15).
	· Se puede cambiar un reto al día por otro al azar (R-16).
	Selección determinista por (jugador, día): sin azar explotable y reproducible en las pruebas.
]]

local ChallengeLogic = {}

-- Familias y retos del §7.7. stat = contador del partido que avanza el reto; goal = objetivo.
ChallengeLogic.Pool = {
	{ id = "tec_cadenas_2", family = "Tecnica", stat = "Cadena", goal = 2 },
	{ id = "tec_catapultas_3", family = "Tecnica", stat = "Catapulta", goal = 3 },
	{ id = "tec_rescate_1", family = "Tecnica", stat = "Rescate", goal = 1 },
	{ id = "pos_muelle_2", family = "Posicion", stat = "partidoMuelle", goal = 2 },
	{ id = "pos_paradas_2", family = "Posicion", stat = "paradasAncla", goal = 2 },
	{ id = "est_gol_nieve", family = "Estadio", stat = "golNieve", goal = 1 },
	{ id = "est_canon_tejado", family = "Estadio", stat = "canonTejado", goal = 1 },
	{ id = "eq_ganar_1", family = "Equipo", stat = "victoria", goal = 1 },
	{ id = "eq_pases_mano_3", family = "Equipo", stat = "pasesManoRecibidos", goal = 3 },
}
ChallengeLogic.ById = {}
for _, c in ChallengeLogic.Pool do
	ChallengeLogic.ById[c.id] = c
end

-- Reto semanal de club (§7.7): el club suma 100 puntos en la jornada; recompensa para los miembros activos.
ChallengeLogic.ClubWeekly = { id = "club_jornada_100", family = "Club", goal = 100 }

function ChallengeLogic.dayIndex(now: number): number
	return math.floor(now / 86400)
end

-- Hash entero estable (FNV-1a de 32 bits) para elegir sin azar explotable.
local function hash(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end
ChallengeLogic.hash = hash

-- Elige un reto del pool que no esté ya en la reserva.
local function pickFor(userId: any, day: number, salt: string, reserve): string?
	local taken = {}
	for _, r in reserve do
		taken[r.id] = true
	end
	local free = {}
	for _, c in ChallengeLogic.Pool do
		if not taken[c.id] then
			table.insert(free, c.id)
		end
	end
	if #free == 0 then
		return nil
	end
	local idx = hash(tostring(userId) .. ":" .. day .. ":" .. salt) % #free + 1
	return free[idx]
end

--[[
	Concede los retos de los días transcurridos. state = { reserve = { {id, progress} }, lastGrantDay, lastRerollDay }.
	Devuelve el estado nuevo y cuántos retos se añadieron.
]]
function ChallengeLogic.grant(state, userId: any, now: number, cfg)
	local s = {
		reserve = table.clone(state.reserve or {}),
		lastGrantDay = state.lastGrantDay,
		lastRerollDay = state.lastRerollDay,
	}
	local today = ChallengeLogic.dayIndex(now)
	local from = if s.lastGrantDay then s.lastGrantDay + 1 else today
	local added = 0
	for day = from, today do
		if #s.reserve >= cfg.Challenges.ReserveMax then
			break
		end
		for k = 1, cfg.Challenges.PerDay do
			local id = pickFor(userId, day, "d" .. k, s.reserve)
			if id and #s.reserve < cfg.Challenges.ReserveMax then
				table.insert(s.reserve, { id = id, progress = 0 })
				added += 1
			end
		end
	end
	s.lastGrantDay = today
	return s, added
end

-- Cambia un reto por otro (uno al día). Devuelve (estado nuevo, ok, motivo).
function ChallengeLogic.reroll(state, userId: any, challengeId: string, now: number, _cfg)
	local today = ChallengeLogic.dayIndex(now)
	if state.lastRerollDay == today then
		return state, false, "ya_cambiado_hoy"
	end
	local idx
	for i, r in state.reserve or {} do
		if r.id == challengeId then
			idx = i
		end
	end
	if not idx then
		return state, false, "no_en_reserva"
	end
	local s = { reserve = table.clone(state.reserve), lastGrantDay = state.lastGrantDay, lastRerollDay = today }
	local replacement = pickFor(userId, today, "cambio", s.reserve)
	if not replacement then
		return state, false, "sin_alternativa"
	end
	s.reserve[idx] = { id = replacement, progress = 0 }
	return s, true, nil
end

--[[
	Aplica los contadores de un partido. counters = { Cadena = 1, victoria = 1, ... } y meta = { rivalsAllBots }.
	Devuelve (estado nuevo, retos completados {ids}).
]]
function ChallengeLogic.applyMatch(state, counters, meta, _cfg)
	local s = { reserve = {}, lastGrantDay = state.lastGrantDay, lastRerollDay = state.lastRerollDay }
	local done = {}
	for _, r in state.reserve or {} do
		local def = ChallengeLogic.ById[r.id]
		local add = if def then (counters[def.stat] or 0) else 0
		if def and def.stat == "victoria" and meta and meta.rivalsAllBots then
			add = 0 -- §4.15: los bots no cuentan para retos de victoria
		end
		local progress = (r.progress or 0) + add
		if def and progress >= def.goal then
			table.insert(done, r.id)
		else
			table.insert(s.reserve, { id = r.id, progress = progress })
		end
	end
	return s, done
end

-- Recompensa de un reto (§7.7).
function ChallengeLogic.reward(cfg)
	return { xp = cfg.Challenges.XP, retales = cfg.Challenges.Retales }
end

return ChallengeLogic
