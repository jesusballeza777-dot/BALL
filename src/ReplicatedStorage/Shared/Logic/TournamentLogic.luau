--[[
	TournamentLogic — torneos (DOC 04 §4.13, Vol. II).

	Copa de Fin de Semana: sábado y domingo, 3 franjas por región; 8 equipos, eliminatoria a partido único
	(3 rondas). Corona de Cartón al campeón; insignia a los finalistas.
	Copa de Clubes: trimestral; grupos de 4 + eliminatoria; equipos de 4 del mismo club.
	Liga de Amigos: servidor privado; no cuenta para Ranked.
	Ningún torneo cobra inscripción ni da ventajas de juego. Usan las reglas de Ranked, con tiros 1v1.
	Aceptación (DOC 06 §6.6 TournamentService): «Un torneo de 8 equipos termina sin intervención».
	Un equipo incompleto tiene 2 min de gracia y luego se completa desde la cola individual (P-14);
	si un equipo no se presenta, el rival pasa de ronda.
]]

local TournamentLogic = {}

-- Cuadro de eliminación a partido único. teams = lista de ids (potencia de 2).
function TournamentLogic.newBracket(teams: { any }, id: string?)
	local n = #teams
	assert(n >= 2 and bit32.band(n, n - 1) == 0, "El cuadro necesita una potencia de 2 equipos")
	local rounds = math.floor(math.log(n, 2) + 0.5)
	local b = { id = id or "copa", rounds = rounds, matches = {}, champion = nil, finalists = nil }
	local order = 0
	-- Primera ronda: 1 contra n, 2 contra n−1… (cabezas de serie por orden de inscripción).
	for i = 1, n // 2 do
		order += 1
		table.insert(
			b.matches,
			{ id = "R1-" .. i, round = 1, slot = i, a = teams[i], b = teams[n - i + 1], winner = nil }
		)
	end
	for r = 2, rounds do
		for i = 1, n // (2 ^ r) do
			order += 1
			table.insert(b.matches, { id = "R" .. r .. "-" .. i, round = r, slot = i, a = nil, b = nil, winner = nil })
		end
	end
	return b
end

local function find(b, round: number, slot: number)
	for _, m in b.matches do
		if m.round == round and m.slot == slot then
			return m
		end
	end
	return nil
end

-- Partidos listos para jugarse (los dos equipos conocidos y sin ganador).
function TournamentLogic.ready(b): { any }
	local out = {}
	for _, m in b.matches do
		if m.a ~= nil and m.b ~= nil and m.winner == nil then
			table.insert(out, m)
		end
	end
	return out
end

-- Registra el ganador de un partido (o el presentado si el otro no aparece) y avanza el cuadro.
function TournamentLogic.report(b, matchId: string, winner: any): boolean
	for _, m in b.matches do
		if m.id == matchId then
			if m.winner ~= nil or (winner ~= m.a and winner ~= m.b) then
				return false
			end
			m.winner = winner
			if m.round == b.rounds then
				b.champion = winner
				b.finalists = { m.a, m.b }
			else
				local nextM = find(b, m.round + 1, (m.slot + 1) // 2)
				if nextM then
					if m.slot % 2 == 1 then
						nextM.a = winner
					else
						nextM.b = winner
					end
				end
			end
			return true
		end
	end
	return false
end

-- Incomparecencia: si un equipo no se presenta, gana el otro (tras la gracia de 2 min).
function TournamentLogic.forfeit(b, matchId: string, absent: any): boolean
	for _, m in b.matches do
		if m.id == matchId and m.winner == nil then
			local winner = if absent == m.a then m.b else m.a
			return TournamentLogic.report(b, matchId, winner)
		end
	end
	return false
end

function TournamentLogic.finished(b): boolean
	return b.champion ~= nil
end

-- ¿Está abierta la Copa de Fin de Semana? (sábado y domingo UTC; 1 = lunes … 7 = domingo)
function TournamentLogic.weekendCupOpen(now: number, cfg): boolean
	-- 1970-01-01 fue jueves (día 4 de la semana ISO).
	local weekday = ((math.floor(now / 86400) + 3) % 7) + 1
	return table.find(cfg.Tournaments.CopaFinDeSemana.days, weekday) ~= nil
end

-- Franja del día (3 por región): 0, 1 o 2 según la hora UTC.
function TournamentLogic.weekendSlot(now: number, cfg): number
	local hour = math.floor((now % 86400) / 3600)
	local slots = cfg.Tournaments.CopaFinDeSemana.slotsPerDay
	return math.floor(hour * slots / 24)
end

return TournamentLogic
