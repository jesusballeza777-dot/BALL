--[[
	CommentaryDirector — selección de líneas de Rayas y Rombo (DOC 03 §3.6–3.8, Vol. II) [D-21, D-36].

	Se ejecuta en CADA CLIENTE a partir de los eventos que envía el servidor: cada jugador oye su propia
	retransmisión sin coste de servidor y el historial de líneas oídas es suyo.
	Reglas:
	  · Prioridad: Trapogol 6 · gol 5 · propia 5 · catapulta 4 · falta 3 · caída 2 · relleno 1.
	  · 8 s entre líneas; como máximo 12 por partido; sin repetir en 3 partidos.
	  · El Trapogol y el gol ignoran el enfriamiento de 8 s, nunca el tope de 12 líneas.
	  · Una línea de más prioridad interrumpe a la que suena pasados 0,5 s.
	  · Los rellenos solo suenan tras 25 s sin otra línea.
	  · Don Relleno tiene prioridad absoluta: los calcetines callan mientras él habla.
	  · Si se acaban las variantes no oídas, se reutiliza la más antigua.
	Puro: recibe eventos y el reloj; devuelve la línea a decir (o nil).
]]

local CommentaryDirector = {}
CommentaryDirector.__index = CommentaryDirector

-- Familia de prioridad de cada categoría de la biblioteca (§3.7).
CommentaryDirector.Family = {
	Trapogol = "Trapogol",
	Gol = "Gol",
	GolDeOro = "Gol",
	Club = "Gol",
	Propia = "Propia",
	Catapulta = "Catapulta",
	CatapultaFallida = "Catapulta",
	Latigo = "Catapulta",
	Muralla = "Catapulta",
	MurallaRota = "Catapulta",
	Cadena = "Catapulta",
	Rescate = "Catapulta",
	PlacajeDoble = "Catapulta",
	Remontada = "Catapulta",
	Falta = "Falta",
	Expulsion = "Falta",
	Caida = "Caida",
	PlacajeFallido = "Caida",
	Relleno = "Relleno",
	-- Momentos del partido [PROTO]: entran con la prioridad de una catapulta y no son «rellenos».
	Inicio = "Momento",
	RectaFinal = "Momento",
	Tiros = "Momento",
	Torneo = "Momento",
	FinalVictoria = "Momento",
	FinalEmpate = "Momento",
	FinalAjustado = "Momento",
}
local MOMENT_PRIORITY = 4

--[[
	lines: { [category] = { {id, speaker}, ... } }
	heard: ids oídos por ESTE jugador, del más antiguo al más reciente (commentaryHeard, DOC 06 §6.8).
	blocked: ids oídos en los últimos 3 partidos (no se repiten mientras haya alternativas).
]]
function CommentaryDirector.new(cfg, lines, heard: { string }?, blocked: { string }?, seed: number?)
	local self = setmetatable({}, CommentaryDirector)
	self.cfg = cfg
	self.lines = lines
	self.heardOrder = {}
	for i, id in heard or {} do
		self.heardOrder[id] = i
	end
	self.blocked = {}
	for _, id in blocked or {} do
		self.blocked[id] = true
	end
	self.used = {} -- ids dichos en este partido
	self.usedList = {}
	self.count = 0
	self.lastSpoken = -math.huge
	self.current = nil -- { category, start, prio }
	self.pending = nil
	self.donUntil = -math.huge
	self.rng = Random.new(seed or 1)
	return self
end

function CommentaryDirector:priority(category: string): number
	local family = CommentaryDirector.Family[category] or category
	if family == "Momento" then
		return MOMENT_PRIORITY
	end
	return self.cfg.Commentary.Priority[family] or 0
end

-- Don Relleno habla hasta `untilT`: los calcetines callan (prioridad absoluta).
function CommentaryDirector:donSpeaks(untilT: number)
	self.donUntil = math.max(self.donUntil, untilT)
	self.current = nil
end

-- Elige una línea: primero las no dichas ni bloqueadas; si no quedan, la más antigua de las oídas.
function CommentaryDirector:pick(category: string, vars: { [string]: string }?, needs)
	local pool = self.lines[category]
	if not pool or #pool == 0 then
		return nil
	end
	local usable = {}
	for _, line in pool do
		local ok = true
		if needs then
			for k in needs(line.id) do
				if not (vars and vars[k]) then
					ok = false
				end
			end
		end
		if ok and not self.used[line.id] then
			table.insert(usable, line)
		end
	end
	if #usable == 0 then
		return nil
	end
	local fresh = {}
	for _, line in usable do
		if not self.blocked[line.id] and not self.heardOrder[line.id] then
			table.insert(fresh, line)
		end
	end
	if #fresh > 0 then
		return fresh[self.rng:NextInteger(1, #fresh)]
	end
	-- §3.8: si se acaban las variantes no oídas, se reutiliza la más antigua.
	table.sort(usable, function(a, b)
		return (self.heardOrder[a.id] or 0) < (self.heardOrder[b.id] or 0)
	end)
	return usable[1]
end

-- Ofrece un evento. Si se puede hablar ya, devuelve la línea; si no, puede quedar pendiente.
-- opts = { vars, needs, duration }
function CommentaryDirector:offer(category: string, now: number, opts)
	local C = self.cfg.Commentary
	if self.count >= C.MaxPerMatch then
		return nil -- el tope de 12 no lo salta nadie
	end
	if now < self.donUntil then
		return nil -- Don Relleno habla
	end
	local family = CommentaryDirector.Family[category] or category
	local prio = self:priority(category)
	if family == "Relleno" and now - self.lastSpoken < C.FillerAfter then
		return nil -- rellenos solo tras 25 s de silencio
	end
	local exempt = C.CooldownExempt[family] == true
	local cooled = now - self.lastSpoken >= C.Cooldown
	local canInterrupt = self.current ~= nil
		and prio > self.current.prio
		and now - self.current.start >= C.InterruptAfter
	local busy = self.current ~= nil and self.current.endsAt ~= nil and now < self.current.endsAt
	if (exempt and (not busy or canInterrupt)) or (cooled and (not busy or canInterrupt)) then
		return self:_speak(category, now, opts)
	end
	if not self.pending or prio > self:priority(self.pending.category) then
		self.pending = { category = category, t = now, opts = opts }
	end
	return nil
end

-- Llamar cada tick: habla el pendiente cuando acaba el enfriamiento (si no ha caducado).
function CommentaryDirector:update(now: number)
	local C = self.cfg.Commentary
	if self.current and self.current.endsAt and now >= self.current.endsAt then
		self.current = nil
	end
	if not self.pending then
		return nil
	end
	if now - self.pending.t > C.PendingTTL then
		self.pending = nil
		return nil
	end
	if now < self.donUntil or self.count >= C.MaxPerMatch then
		return nil
	end
	if now - self.lastSpoken >= C.Cooldown and not self.current then
		local p = self.pending
		self.pending = nil
		return self:_speak(p.category, now, p.opts)
	end
	return nil
end

function CommentaryDirector:_speak(category: string, now: number, opts)
	local line = self:pick(category, opts and opts.vars, opts and opts.needs)
	if not line then
		return nil
	end
	self.used[line.id] = true
	table.insert(self.usedList, line.id)
	self.count += 1
	self.lastSpoken = now
	self.current = {
		category = category,
		start = now,
		prio = self:priority(category),
		endsAt = now + ((opts and opts.duration) or 2.5),
	}
	return line
end

-- Ids dichos en este partido, en orden.
function CommentaryDirector:usedIds(): { string }
	return table.clone(self.usedList)
end

-- Historial de partidos (listas de ids) para no repetir en N partidos.
function CommentaryDirector.pushHistory(history: { { string } }, matchIds: { string }, keep: number)
	local h = table.clone(history or {})
	table.insert(h, matchIds)
	while #h > keep do
		table.remove(h, 1)
	end
	return h
end

function CommentaryDirector.flattenHistory(history: { { string } }): { string }
	local out = {}
	for _, list in history or {} do
		for _, id in list do
			table.insert(out, id)
		end
	end
	return out
end

-- commentaryHeard (DOC 06 §6.8): últimas N líneas oídas, de la más antigua a la más reciente.
function CommentaryDirector.pushHeard(heard: { string }, ids: { string }, keep: number): { string }
	local out = {}
	local seen = {}
	for _, id in ids do
		seen[id] = true
	end
	for _, id in heard or {} do
		if not seen[id] then
			table.insert(out, id)
		end
	end
	for _, id in ids do
		table.insert(out, id)
	end
	while #out > keep do
		table.remove(out, 1)
	end
	return out
end

return CommentaryDirector
