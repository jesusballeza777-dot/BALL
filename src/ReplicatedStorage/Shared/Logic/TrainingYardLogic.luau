--!strict
--[[
	TrainingYardLogic — Patio de Entreno (Vol. III DOC 04 §4.17, prompt 21). Lógica pura.

	Nueve zonas, una por ejercicio. Cada ejercicio enseña una técnica, dura 45–60 s y da medalla de bronce,
	plata u oro según su marca. Reglas:
	  · una zona la ocupa un solo jugador; si está ocupada, el siguiente entra en su cola (máximo 3 en espera);
	  · las medallas no dan ventaja: completan la tarjeta del jugador y el tablón del club;
	  · oro en los nueve ejercicios = título «Graduado del Patio»;
	  · el Patio NO cuenta para los niveles de técnica (D-48): sus aciertos solo valen para su marca.
]]

local TrainingYardLogic = {}

export type Zone = { id: string, occupant: string?, queue: { string }, session: any? }
export type Yard = { zones: { [string]: Zone } }

function TrainingYardLogic.newYard(cfg): Yard
	local zones = {}
	for _, id in cfg.TrainingYard.Order do
		zones[id] = { id = id, occupant = nil, queue = {}, session = nil }
	end
	return { zones = zones }
end

local function inAnyZone(yard: Yard, who: string): string?
	for id, z in yard.zones do
		if z.occupant == who or table.find(z.queue, who) then
			return id
		end
	end
	return nil
end

-- Pide entrar en una zona. Devuelve "dentro", "cola" (con su puesto) o "lleno"/"ya_en_otra".
function TrainingYardLogic.request(yard: Yard, zoneId: string, who: string, cfg): (string, number?)
	local z = yard.zones[zoneId]
	if not z then
		return "no_existe", nil
	end
	local other = inAnyZone(yard, who)
	if other and other ~= zoneId then
		return "ya_en_otra", nil
	end
	if z.occupant == who then
		return "dentro", nil
	end
	local pos = table.find(z.queue, who)
	if pos then
		return "cola", pos
	end
	if z.occupant == nil then
		z.occupant = who
		return "dentro", nil
	end
	if #z.queue >= cfg.TrainingYard.QueueMax then
		return "lleno", nil
	end
	table.insert(z.queue, who)
	return "cola", #z.queue
end

-- Libera la zona (o la plaza en la cola) y pasa el turno al primero de la cola. Devuelve el nuevo ocupante.
function TrainingYardLogic.leave(yard: Yard, zoneId: string, who: string): string?
	local z = yard.zones[zoneId]
	if not z then
		return nil
	end
	local pos = table.find(z.queue, who)
	if pos then
		table.remove(z.queue, pos)
		return z.occupant
	end
	if z.occupant ~= who then
		return z.occupant
	end
	z.occupant = table.remove(z.queue, 1)
	z.session = nil
	return z.occupant
end

-- Sesión de un ejercicio: cronómetro y marca.
function TrainingYardLogic.startSession(exerciseId: string, startedAt: number, cfg)
	local ex = cfg.TrainingYard.Exercises[exerciseId]
	assert(ex, "ejercicio desconocido " .. exerciseId)
	return { exercise = exerciseId, startedAt = startedAt, score = 0, done = false, finishedAt = nil :: number? }
end

-- Suma puntos (dianas: 1, 2 o 3 según la distancia; el resto, 1 por acierto).
function TrainingYardLogic.addScore(session, points: number?, now: number, cfg)
	if session.done then
		return
	end
	local ex = cfg.TrainingYard.Exercises[session.exercise]
	if now - session.startedAt > ex.duration then
		return
	end
	session.score += points or 1
end

-- Puntos de la diana de catapulta según la distancia del aterrizaje (20, 35 y 50 studs → 1, 2, 3).
function TrainingYardLogic.targetPoints(distance: number, cfg): number
	local best = 0
	for _, t in cfg.TrainingYard.Exercises.DianasCatapulta.targets do
		if distance >= t[1] - 4 and distance <= t[1] + 4 then
			best = math.max(best, t[2])
		end
	end
	return best
end

-- Los ejercicios de cronómetro (menos es mejor) terminan al completar la tarea.
function TrainingYardLogic.complete(session, now: number)
	if not session.done then
		session.done = true
		session.finishedAt = now
	end
end

-- ¿Se acabó el tiempo? Los de cronómetro también terminan (sin marca) al llegar a la duración.
function TrainingYardLogic.expired(session, now: number, cfg): boolean
	local ex = cfg.TrainingYard.Exercises[session.exercise]
	return session.done or now - session.startedAt >= ex.duration
end

-- Marca final del ejercicio: puntos/veces/aciertos, o segundos si es de cronómetro (nil si no lo completó).
function TrainingYardLogic.result(session, cfg): number?
	local ex = cfg.TrainingYard.Exercises[session.exercise]
	if ex.metric == "segundos" then
		if not session.finishedAt then
			return nil
		end
		return session.finishedAt - session.startedAt
	end
	return session.score
end

local MEDALS = { "Bronce", "Plata", "Oro" }
local RANK = { [""] = 0, Bronce = 1, Plata = 2, Oro = 3 }

-- Medalla para una marca: "" si no llega a bronce.
function TrainingYardLogic.medalFor(exerciseId: string, mark: number?, cfg): string
	local ex = cfg.TrainingYard.Exercises[exerciseId]
	if mark == nil then
		return ""
	end
	local got = ""
	for i, threshold in ex.medals do
		local ok = if ex.metric == "segundos" then mark <= threshold else mark >= threshold
		if ok then
			got = MEDALS[i]
		end
	end
	return got
end

-- Guarda la mejor marca y la mejor medalla en el registro del perfil (yard[exerciseId] = {best, medal}).
-- Devuelve (registro nuevo, mejoró la medalla?).
function TrainingYardLogic.record(rec, exerciseId: string, mark: number?, cfg)
	local ex = cfg.TrainingYard.Exercises[exerciseId]
	local r = { best = rec and rec.best, medal = (rec and rec.medal) or "", tries = ((rec and rec.tries) or 0) + 1 }
	if mark ~= nil then
		local better = r.best == nil or (if ex.metric == "segundos" then mark < r.best else mark > r.best)
		if better then
			r.best = mark
		end
	end
	local medal = TrainingYardLogic.medalFor(exerciseId, r.best, cfg)
	local improved = RANK[medal] > RANK[r.medal]
	if improved then
		r.medal = medal
	end
	return r, improved
end

-- Oro en los nueve ejercicios.
function TrainingYardLogic.isGraduate(yardRecords, cfg): boolean
	for _, id in cfg.TrainingYard.Order do
		local r = yardRecords and yardRecords[id]
		if not r or r.medal ~= "Oro" then
			return false
		end
	end
	return true
end

-- Ejercicio que Don Relleno sugiere: el de la técnica que más le cuesta según la telemetría (menos usos en
-- partido), entre los que aún no tienen oro.
function TrainingYardLogic.suggest(techniques, yardRecords, cfg): string?
	local best, bestUses = nil, math.huge
	for _, id in cfg.TrainingYard.Order do
		local ex = cfg.TrainingYard.Exercises[id]
		local medal = yardRecords and yardRecords[id] and yardRecords[id].medal or ""
		-- Solo las técnicas con maestría (el placaje en carrera no tiene niveles).
		if medal ~= "Oro" and table.find(cfg.Mastery.Techniques, ex.technique) then
			local rec = techniques and techniques[ex.technique]
			local uses = rec and rec.uses or 0
			if uses < bestUses then
				best, bestUses = id, uses
			end
		end
	end
	return best
end

return TrainingYardLogic
