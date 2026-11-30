--!strict
--[[
	TutorialScript — guion del tutorial T-01…T-12 (Vol. III DOC 05 §5.18, prompt 22; US-56). Lógica pura.

	El canon fija tres momentos: Don Relleno enseña a agarrar, a los 90 s empieza un partido con bots y el primer
	placaje acaba en gol en propia puerta. El guion los convierte en doce pasos con texto, señales y ayudas:
	ningún paso usa un muro de texto (cada indicación es una frase de Don Relleno o un icono que late).
	  · Partido de entrenamiento de 3 minutos [D-49]; gol en propia guionizado solo aquí [D-50].
	  · «Ya sé jugar» desde T-02 lleva a T-08. Inactividad: saludo a los 20 s y avance a los 45 s.
	  · Cada paso envía `tutorial_step` con su T-xx y sus segundos (DOC 08 §8.6).
]]

local TutorialScript = {}

local function indexOf(cfg, id: string): number?
	for i, st in cfg.Tutorial.Script do
		if st.id == id then
			return i
		end
	end
	return nil
end

function TutorialScript.step(cfg, id: string)
	local i = indexOf(cfg, id)
	return i and cfg.Tutorial.Script[i]
end

function TutorialScript.first(cfg): string
	return cfg.Tutorial.Script[1].id
end

function TutorialScript.nextOf(cfg, id: string): string?
	local i = indexOf(cfg, id)
	local nxt = i and cfg.Tutorial.Script[i + 1]
	return nxt and nxt.id
end

-- Estado nuevo del guion.
function TutorialScript.new(cfg, now: number)
	return {
		id = TutorialScript.first(cfg),
		startedAt = now,
		stepAt = now,
		lastInputAt = now,
		waved = false,
		helps = {}, -- ayudas ya aplicadas en el paso actual
		log = {}, -- { {id, seconds} } para la telemetría
		skipped = false,
	}
end

local function enter(st, _cfg, id: string, now: number)
	st.id = id
	st.stepAt = now
	st.lastInputAt = now
	st.waved = false
	st.helps = {}
	table.insert(st.log, { id = id, seconds = now - st.startedAt })
end

-- Un evento del juego: si es la condición para superar el paso actual, avanza. Devuelve el paso nuevo o nil.
-- Eventos: "agarraCojin" (con la derecha), "dosManos", "cojinEnCesta", "balonEnCesta", "aterriza",
-- "tunelFin", "partido" (empieza), "primerPlacaje", "rectaFinal", "resultados", "botonSalida".
local ADVANCE_ON = {
	["T-02"] = "agarraCojin",
	["T-03"] = "dosManos",
	["T-04"] = "cojinEnCesta",
	["T-05"] = "balonEnCesta",
	["T-06"] = "aterriza",
	["T-07"] = "tunelFin",
	["T-08"] = "primerPlacaje",
	["T-09"] = "repeticionFin",
	["T-10"] = "rectaFinal",
	["T-11"] = "resultados",
}
function TutorialScript.onEvent(st, cfg, event: string, now: number): string?
	if event == "input" then
		st.lastInputAt = now
		return nil
	end
	if st.id == "T-12" and event == "botonSalida" then
		st.done = true
		return nil
	end
	-- El partido empieza en T-08 aunque se llegue antes (atajo «Ya sé jugar» o túnel rápido).
	if event == "partido" then
		if st.id ~= "T-08" then
			enter(st, cfg, "T-08", now)
			return "T-08"
		end
		return nil
	end
	if ADVANCE_ON[st.id] == event then
		local nxt = TutorialScript.nextOf(cfg, st.id) :: string
		enter(st, cfg, nxt, now)
		return nxt
	end
	return nil
end

-- Avance automático: T-01 a los 5 s; y los pasos «auto» cuando el reloj del guion llega al siguiente.
function TutorialScript.tick(st, cfg, now: number): { string }
	local actions = {}
	local s = TutorialScript.step(cfg, st.id)
	if not s then
		return actions
	end
	local inStep = now - st.stepAt
	if s.auto and inStep >= s.auto then
		local nxt = TutorialScript.nextOf(cfg, st.id) :: string
		enter(st, cfg, nxt, now)
		table.insert(actions, "avanza:" .. nxt)
		return actions
	end
	-- Ayudas si se atasca (una sola vez cada una).
	for secs, help in s.help or {} do
		if inStep >= secs and not st.helps[help] then
			st.helps[help] = true
			table.insert(actions, "ayuda:" .. help)
		end
	end
	-- Inactividad (solo fuera del partido, donde el jugador debe hacer algo para seguir).
	if s.phase ~= "PartidoBots" and s.pass ~= "auto" and s.id ~= "T-12" then
		local idle = now - st.lastInputAt
		if idle >= cfg.Tutorial.IdleWave and not st.waved then
			st.waved = true
			table.insert(actions, "saluda")
		end
		if idle >= cfg.Tutorial.IdleAdvance then
			local nxt = TutorialScript.nextOf(cfg, st.id) :: string
			enter(st, cfg, nxt, now)
			table.insert(actions, "avanza:" .. nxt)
		end
	end
	return actions
end

-- «Ya sé jugar»: disponible desde T-02 hasta antes del partido; salta a T-08.
function TutorialScript.canSkip(st, cfg): boolean
	local i = indexOf(cfg, st.id) or 0
	local from = indexOf(cfg, cfg.Tutorial.SkipFrom) or 0
	local to = indexOf(cfg, cfg.Tutorial.SkipTo) or 0
	return i >= from and i < to
end

function TutorialScript.skip(st, cfg, now: number): boolean
	if not TutorialScript.canSkip(st, cfg) then
		return false
	end
	st.skipped = true
	enter(st, cfg, cfg.Tutorial.SkipTo, now)
	return true
end

-- Duración prevista del tutorial completo (s): T-12 + resultados. Debe quedar en 5:00 ± 0:20.
function TutorialScript.plannedEnd(cfg, resultsSeconds: number?): number
	local T = cfg.Tutorial
	local matchStart = TutorialScript.step(cfg, "T-08").at
	local matchEnd = matchStart + 2 * T.MatchHalf + T.MatchHalftime
	return matchEnd + (resultsSeconds or 20)
end

return TutorialScript
