--[[
	MatchStateMachine — estados del partido (DOC 06 §6.2, diagrama de MatchState).

	Lobby → Emparejando → Presentacion → Saque → EnJuego
	EnJuego → Falta | Descanso | Gol | GolDeOro (empate a 5:00) | Final
	Falta → Saque      Descanso → Saque      Gol → Repeticion → Saque
	GolDeOro → Penaltis | Final              Penaltis → Final
	Final → Resultados → Lobby

	Contrato (DOC 06 §6.3): "Solo el servidor transiciona" — aceptación "100 % de cobertura del diagrama".
	El gol de oro y los penaltis gestionan dentro de su estado sus propios saques y faltas.
]]

local MatchStateMachine = {}
MatchStateMachine.__index = MatchStateMachine

MatchStateMachine.States = {
	"Lobby",
	"Emparejando",
	"Presentacion",
	"Saque",
	"EnJuego",
	"Falta",
	"Descanso",
	"Gol",
	"Repeticion",
	"GolDeOro",
	"Penaltis",
	"Final",
	"Resultados",
}

MatchStateMachine.Edges = {
	{ "Lobby", "Emparejando" },
	{ "Emparejando", "Presentacion" },
	{ "Presentacion", "Saque" },
	{ "Saque", "EnJuego" },
	{ "EnJuego", "Falta" },
	{ "EnJuego", "Descanso" },
	{ "EnJuego", "Gol" },
	{ "EnJuego", "GolDeOro" },
	{ "EnJuego", "Final" },
	{ "Falta", "Saque" },
	{ "Descanso", "Saque" },
	{ "Gol", "Repeticion" },
	{ "Repeticion", "Saque" },
	{ "GolDeOro", "Penaltis" },
	{ "GolDeOro", "Final" },
	{ "Penaltis", "Final" },
	{ "Final", "Resultados" },
	{ "Resultados", "Lobby" },
}

local LEGAL: { [string]: { [string]: boolean } } = {}
for _, s in MatchStateMachine.States do
	LEGAL[s] = {}
end
for _, e in MatchStateMachine.Edges do
	LEGAL[e[1]][e[2]] = true
end

function MatchStateMachine.canTransition(from: string, to: string): boolean
	return LEGAL[from] ~= nil and LEGAL[from][to] == true
end

function MatchStateMachine.new(initial: string?)
	local self = setmetatable({}, MatchStateMachine)
	self.state = initial or "Lobby"
	self.since = 0
	self.visited = { [self.state] = true }
	self.edgesUsed = {}
	self.listeners = {}
	return self
end

-- Transición validada. Devuelve true si se aplicó. Lanza error si es ilegal (detecta bugs).
function MatchStateMachine:transition(to: string, now: number, data: any?): boolean
	local from = self.state
	if from == to then
		return false
	end
	if not LEGAL[from] or not LEGAL[from][to] then
		error(string.format("Transición ilegal de MatchState: %s → %s", from, tostring(to)), 2)
	end
	self.state = to
	self.since = now
	self.visited[to] = true
	self.edgesUsed[from .. ">" .. to] = true
	for _, fn in self.listeners do
		fn(from, to, data)
	end
	return true
end

function MatchStateMachine:onChange(fn: (string, string, any?) -> ())
	table.insert(self.listeners, fn)
end

function MatchStateMachine:elapsed(now: number): number
	return now - self.since
end

-- Cobertura de aristas recorridas (para QA / pruebas).
function MatchStateMachine:coverage(): (number, number)
	local used = 0
	for _, e in MatchStateMachine.Edges do
		if self.edgesUsed[e[1] .. ">" .. e[2]] then
			used += 1
		end
	end
	return used, #MatchStateMachine.Edges
end

-- Decide el estado tras el tiempo reglamentario (DOC 04 §4.2).
function MatchStateMachine.afterFullTime(scoreA: number, scoreB: number): string
	if scoreA == scoreB then
		return "GolDeOro"
	end
	return "Final"
end

return MatchStateMachine
