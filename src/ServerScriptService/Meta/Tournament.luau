--[[
	Tournament — torneos (DOC 04 §4.13; DOC 06 §6.6 TournamentService; DOC 05 P-14, Vol. II; US-39).

	Copa de Fin de Semana: sábado y domingo, 3 franjas por región; 8 equipos, eliminatoria a partido único
	(3 rondas). Inscripción en grupo de 4 o en solitario (se forman equipos). Corona de Cartón al campeón e
	insignia a los finalistas. Usa las reglas de Ranked, incluidos los tiros 1v1. Sin inscripción de pago y
	sin ventajas de juego: solo cosméticos y palmarés.
	Estados (P-14): inscripción abierta · lleno · en curso (cuadro en vivo, `tour:{id}`) · terminado.
	Un equipo incompleto tiene 2 min de gracia y después se completa desde la cola individual; si un equipo
	no se presenta, el rival pasa de ronda. Aceptación: un torneo de 8 equipos termina sin intervención.
]]

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Tournament = {}

local ctx, Config, TournamentLogic
local current = nil -- { id, state, teams = { {players} }, solos = {}, bracket, startedAt }

function Tournament.init(c)
	ctx = c
	Config = c.Config
	TournamentLogic = require(c.Shared.Logic.TournamentLogic)
	local R = c.Requests
	R.register("tournamentInfo", function(_player)
		return R.ok(Tournament.view())
	end)
	R.register("tournamentRegister", function(player)
		return Tournament.register(player)
	end, "QueueJoin")
	R.register("tournamentLeave", function(player)
		return Tournament.leave(player)
	end, "QueueLeave")
end

local function teamSize(): number
	return Config.Match.TeamSize
end

local function newCup()
	local now = os.time()
	local slot = TournamentLogic.weekendSlot(now, Config)
	return {
		id = string.format("copa_%d_%d", math.floor(now / 86400), slot),
		state = "inscripcion",
		teams = {},
		solos = {},
		bracket = nil,
		openedAt = now,
		matches = {},
	}
end

local function allPlayers(cup): { Player }
	local out = {}
	for _, team in cup.teams do
		for _, p in team do
			table.insert(out, p)
		end
	end
	for _, p in cup.solos do
		table.insert(out, p)
	end
	return out
end

function Tournament.view()
	if not current then
		return { state = if TournamentLogic.weekendCupOpen(os.time(), Config) then "cerrada" else "fuera_de_fecha" }
	end
	local teams = {}
	for i, t in current.teams do
		local names = {}
		for _, p in t do
			table.insert(names, p.DisplayName)
		end
		teams[i] = names
	end
	return {
		id = current.id,
		state = current.state,
		teams = teams,
		solos = #current.solos,
		needed = Config.Tournaments.CopaFinDeSemana.teams,
		bracket = current.bracket,
	}
end

-- Publica el cuadro en vivo (`tour:{id}`, hasta el final del torneo).
local function publish(cup)
	pcall(function()
		local map = MemoryStoreService:GetSortedMap("tour:" .. cup.id)
		map:SetAsync("cuadro", { state = cup.state, bracket = cup.bracket }, 6 * 3600)
	end)
	for _, p in allPlayers(cup) do
		if p.Parent then
			ctx.Requests.notify(p, "tournament", Tournament.view())
		end
	end
end

function Tournament.register(player: Player)
	local R = ctx.Requests
	if not ctx.LiveOps.switchOn("Torneos") then
		return R.fail("torneos_apagados") -- [§14.3] no se abren inscripciones nuevas
	end
	if not TournamentLogic.weekendCupOpen(os.time(), Config) and not RunService:IsStudio() then
		return R.fail("fuera_de_fecha")
	end
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	if not current or current.state == "terminado" then
		current = newCup()
	end
	if current.state ~= "inscripcion" then
		return R.fail("lleno")
	end
	for _, p in allPlayers(current) do
		if p == player then
			return R.ok(Tournament.view())
		end
	end
	-- Grupo de 4: se inscribe entero; en solitario, a la bolsa (se forman equipos).
	local party = ctx.Matchmaking.partyOf and ctx.Matchmaking.partyOf(player)
	if party and #party.members == teamSize() and party.leader == player then
		table.insert(current.teams, table.clone(party.members))
	else
		table.insert(current.solos, player)
		while #current.solos >= teamSize() do
			local team = {}
			for _ = 1, teamSize() do
				table.insert(team, table.remove(current.solos, 1))
			end
			table.insert(current.teams, team)
		end
	end
	if #current.teams >= Config.Tournaments.CopaFinDeSemana.teams then
		Tournament.startBracket()
	end
	publish(current)
	return R.ok(Tournament.view())
end

function Tournament.leave(player: Player)
	local R = ctx.Requests
	if not current or current.state ~= "inscripcion" then
		return R.fail("no_inscrito")
	end
	local idx = table.find(current.solos, player)
	if idx then
		table.remove(current.solos, idx)
	end
	for i, team in current.teams do
		if table.find(team, player) then
			table.remove(current.teams, i)
			for _, p in team do
				if p ~= player then
					table.insert(current.solos, p)
				end
			end
			break
		end
	end
	publish(current)
	return R.ok()
end

function Tournament.startBracket()
	local cup = current
	cup.state = "en_curso"
	cup.startedAt = os.time()
	local ids = {}
	for i = 1, Config.Tournaments.CopaFinDeSemana.teams do
		table.insert(ids, i)
	end
	cup.bracket = TournamentLogic.newBracket(ids, cup.id)
	Tournament.playReady()
end

-- Lanza los partidos listos del cuadro (reglas de Ranked con tiros 1v1).
function Tournament.playReady()
	local cup = current
	if not cup or cup.state ~= "en_curso" then
		return
	end
	for _, m in TournamentLogic.ready(cup.bracket) do
		if not cup.matches[m.id] then
			cup.matches[m.id] = true
			local teamA, teamB = cup.teams[m.a], cup.teams[m.b]
			local presentA, presentB = {}, {}
			for _, p in teamA do
				if p.Parent == Players then
					table.insert(presentA, p)
				end
			end
			for _, p in teamB do
				if p.Parent == Players then
					table.insert(presentB, p)
				end
			end
			if #presentA == 0 or #presentB == 0 then
				-- Incomparecencia: el rival pasa de ronda.
				TournamentLogic.forfeit(cup.bracket, m.id, if #presentA == 0 then m.a else m.b)
				task.defer(Tournament.playReady)
			else
				local matchId = m.id
				ctx.MatchService.create({
					mode = "Ranked",
					teams = { A = presentA, B = presentB },
					flags = { tournament = true, cup = cup.id },
					onFinished = function(match, _rematch, teams)
						local w = match:winner()
						local winnerTeam = if w == "A" then m.a elseif w == "B" then m.b else m.a
						TournamentLogic.report(cup.bracket, matchId, winnerTeam)
						for _, side in { "A", "B" } do
							for _, p in teams[side] do
								ctx.Matchmaking.returnToLobby(p)
							end
						end
						if TournamentLogic.finished(cup.bracket) then
							Tournament.finish()
						else
							Tournament.playReady()
						end
						publish(cup)
					end,
				})
			end
		end
	end
	publish(cup)
end

function Tournament.finish()
	local cup = current
	cup.state = "terminado"
	local champion = cup.teams[cup.bracket.champion]
	for _, p in champion or {} do
		if p.Parent then
			ctx.Rewards.unlockAchievement(p, "torneo") -- Corona de Cartón
			ctx.PlayerData.update(p, function(d)
				d.stats.tournamentsWon += 1
				d.meta.championUntil = os.time() + Config.Cosmetics.ChampionAppearanceDays * 86400
			end)
		end
	end
	for _, idx in cup.bracket.finalists or {} do
		for _, p in cup.teams[idx] or {} do
			if p.Parent then
				ctx.Rewards.unlockAchievement(p, "copa_finde_final")
			end
		end
	end
	publish(cup)
end

function Tournament.start()
	-- Gracia de 2 min: los solitarios que no completan equipo se completan desde la cola individual.
	task.spawn(function()
		while true do
			task.wait(5)
			local cup = current
			if
				cup
				and cup.state == "inscripcion"
				and #cup.solos > 0
				and os.time() - cup.openedAt > Config.Tournaments.IncompleteGrace
			then
				for _, p in cup.solos do
					ctx.Requests.notify(p, "notice", { key = "torneo_completado_cola" })
				end
				cup.solos = {}
				publish(cup)
			end
		end
	end)
end

return Tournament
