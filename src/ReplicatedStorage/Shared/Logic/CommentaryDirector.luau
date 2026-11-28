--[[
	CommentaryDirector — calcetines comentaristas (DOC 03).

	Rayas es entusiasta y reacciona a la épica. Rombo es irónico y comenta los fallos.
	· Prioridad: gol > catapulta > falta > caída > relleno.
	· Reglas: 8 s de enfriamiento, ninguna línea repetida en 3 partidos y máximo 12 comentarios por partido.
	· Idiomas: ES, EN y PT (el texto se resuelve en el cliente por id).
	Puro: recibe eventos y el reloj; devuelve la línea a decir (o nil).
]]

local CommentaryDirector = {}
CommentaryDirector.__index = CommentaryDirector

--[[
	lines: { [category] = { {id=..., speaker="Rayas"|"Rombo"}, ... } }
	recent: lista de ids usados en los últimos partidos (de los jugadores presentes).
]]
function CommentaryDirector.new(cfg, lines, recent: { string }?, seed: number?)
	local self = setmetatable({}, CommentaryDirector)
	self.cfg = cfg
	self.lines = lines
	self.blocked = {}
	for _, id in recent or {} do
		self.blocked[id] = true
	end
	self.used = {} -- ids dichos en este partido
	self.count = 0
	self.lastSpoken = -math.huge
	self.pending = nil
	self.rng = Random.new(seed or 1)
	return self
end

function CommentaryDirector:priority(category: string): number
	-- Subcategorías heredan la prioridad de su familia (p. ej. "Trapogol" → Gol).
	local family = CommentaryDirector.Family[category] or category
	return self.cfg.Commentary.Priority[family] or 0
end

CommentaryDirector.Family = {
	Gol = "Gol",
	Trapogol = "Gol",
	GolPropia = "Gol",
	GolDeOro = "Gol",
	Catapulta = "Catapulta",
	Latigo = "Catapulta",
	Muralla = "Catapulta",
	Rescate = "Catapulta",
	Falta = "Falta",
	Expulsion = "Falta",
	Caida = "Caida",
	PlacajeFallido = "Caida",
	Placaje = "Caida",
	Relleno = "Relleno",
	Saque = "Relleno",
	MinutoOro = "Relleno",
}

-- Elige una línea no usada ni bloqueada de una categoría.
function CommentaryDirector:pick(category: string)
	local pool = self.lines[category]
	if not pool or #pool == 0 then
		return nil
	end
	local candidates = {}
	for _, line in pool do
		if not self.used[line.id] and not self.blocked[line.id] then
			table.insert(candidates, line)
		end
	end
	if #candidates == 0 then
		return nil -- mejor callar que repetir (DOC 03)
	end
	return candidates[self.rng:NextInteger(1, #candidates)]
end

-- Ofrece un evento. Si se puede hablar ya, devuelve la línea; si no, puede quedar pendiente.
function CommentaryDirector:offer(category: string, now: number)
	if self.count >= self.cfg.Commentary.MaxPerMatch then
		return nil
	end
	local prio = self:priority(category)
	if now - self.lastSpoken >= self.cfg.Commentary.Cooldown then
		return self:_speak(category, now)
	end
	-- En enfriamiento: guardar el más prioritario.
	if not self.pending or prio > self:priority(self.pending.category) then
		self.pending = { category = category, t = now }
	end
	return nil
end

-- Llamar cada tick: habla el pendiente cuando acaba el enfriamiento (si no ha caducado).
function CommentaryDirector:update(now: number)
	if not self.pending then
		return nil
	end
	if now - self.pending.t > self.cfg.Commentary.PendingTTL then
		self.pending = nil
		return nil
	end
	if self.count < self.cfg.Commentary.MaxPerMatch and now - self.lastSpoken >= self.cfg.Commentary.Cooldown then
		local p = self.pending
		self.pending = nil
		return self:_speak(p.category, now)
	end
	return nil
end

function CommentaryDirector:_speak(category: string, now: number)
	local line = self:pick(category)
	if not line then
		return nil
	end
	self.used[line.id] = true
	self.count += 1
	self.lastSpoken = now
	return line
end

-- Ids usados en este partido (para persistir el historial de 3 partidos).
function CommentaryDirector:usedIds(): { string }
	local out = {}
	for id in self.used do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

-- Mantiene el historial de los últimos N partidos como lista de listas.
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

return CommentaryDirector
