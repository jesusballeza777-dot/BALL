--[[
	MatchStateMachine — estados del partido (DOC 06 §6.2 Vol. I; regla 16 del DOC 04 Vol. II).

	Lobby → Emparejando → Presentacion → Saque → EnJuego
	EnJuego → Falta | Descanso | Gol | GolDeOro (empate al final) | Final
	Falta → Saque      Descanso → Saque      Gol → Repeticion → Saque
	GolDeOro → Tiros (Ranked y torneos) | Final (gol, o empate en Casual: D-25)      Tiros → Final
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
	"Tiros",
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
	{ "GolDeOro", "Tiros" },
	{ "GolDeOro", "Final" },
	{ "Tiros", "Final" },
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

-- Decide el estado tras el tiempo reglamentario (regla 16.1–16.2).
function MatchStateMachine.afterFullTime(scoreA: number, scoreB: number): string
	if scoreA == scoreB then
		return "GolDeOro"
	end
	return "Final"
end

-- Tras un gol de oro sin gol (regla 16.3–16.4): Casual acaba en empate; Ranked y torneos van a tiros 1v1.
function MatchStateMachine.afterGoldenGoal(scoreA: number, scoreB: number, mode: string, shootoutModes): string
	if scoreA ~= scoreB then
		return "Final"
	end
	if shootoutModes and shootoutModes[mode] then
		return "Tiros"
	end
	return "Final"
end

return MatchStateMachine
