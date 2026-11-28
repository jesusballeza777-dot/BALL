--[[
	Club — clubes y liga de clubes (DOC 04 §4.5; DOC 06 §6.5 Club v1; DOC 12 §12.6–§12.8).

	· Se crean gratis desde el nivel 5. Máximo 40 miembros.
	· Rangos: Presidente, Capitán, Jugador y Aspirante.
	· El nombre se filtra con TextService. Emblema combinatorio (40 símbolos, 12 formas,
	  16 colores, 10 patrones), sin dibujo libre (D-09).
	· Liga de clubes: las 10 mejores victorias por jornada con ≥ 2 miembros en el mismo equipo.
	· Club v1: {id, name, emblem, members, ranks, history, trophies}.
	Sin chat: la invitación es un aviso con Aceptar/Rechazar.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Club = {}

local ctx, Config, EmblemRules, LeagueLogic
local clubStore, nameStore, browseStore
local cache: { [string]: any } = {}
local invites: { [Player]: { clubId: string, from: string } } = {}

local RANK_ORDER = { Presidente = 4, Capitan = 3, Jugador = 2, Aspirante = 1 }

function Club.init(c)
	ctx = c
	Config = c.Config
	EmblemRules = require(c.Shared.Logic.EmblemRules)
	LeagueLogic = require(c.Shared.Logic.LeagueLogic)
	pcall(function()
		clubStore = DataStoreService:GetDataStore("TRAPOBALL_Club_v1")
		nameStore = DataStoreService:GetDataStore("TRAPOBALL_ClubNames_v1")
		browseStore = DataStoreService:GetOrderedDataStore("TRAPOBALL_ClubsOpen_v1")
	end)

	local R = c.Requests
	R.register("clubCreate", function(player, name, emblem)
		return Club.create(player, name, emblem)
	end)
	R.register("clubInfo", function(player)
		return R.ok(Club.viewFor(player))
	end)
	R.register("clubBrowse", function(_player)
		return R.ok(Club.browse())
	end)
	R.register("clubJoin", function(player, clubId)
		return Club.join(player, clubId, nil)
	end)
	R.register("clubLeave", function(player)
		return Club.leave(player)
	end)
	R.register("clubInvite", function(player, userId)
		return Club.invite(player, userId)
	end)
	R.register("clubRespond", function(player, accept)
		local inv = invites[player]
		invites[player] = nil
		if not inv then
			return R.fail("sin_invitacion")
		end
		if accept == true then
			return Club.join(player, inv.clubId, inv.from)
		end
		return R.ok()
	end)
	R.register("clubSetRank", function(player, userId, rank)
		return Club.setRank(player, userId, rank)
	end)
	R.register("clubKick", function(player, userId)
		return Club.kick(player, userId)
	end)
	R.register("clubEmblem", function(player, emblem)
		return Club.setEmblem(player, emblem)
	end)
	R.register("clubPlayersHere", function(player)
		local out = {}
		for _, p in Players:GetPlayers() do
			if p ~= player then
				table.insert(out, { userId = p.UserId, name = p.DisplayName, inClub = ctx.PlayerData.clubIdOf(p) ~= nil })
			end
		end
		return R.ok(out)
	end)
end

---------------------------------------------------------------------------
-- Almacenamiento (con caché y respaldo en memoria)
---------------------------------------------------------------------------
local function loadClub(id: string)
	if cache[id] then
		return cache[id]
	end
	if not clubStore then
		return nil
	end
	local ok, data = pcall(function()
		return clubStore:GetAsync("c_" .. id)
	end)
	if ok and data then
		cache[id] = data
	end
	return cache[id]
end

local function saveClub(club, mutate: ((any) -> boolean)?)
	cache[club.id] = club
	if not clubStore then
		return true
	end
	local ok, result = pcall(function()
		return clubStore:UpdateAsync("c_" .. club.id, function(old)
			local base = old or club
			if mutate then
				if mutate(base) == false then
					return nil
				end
				return base
			end
			return club
		end)
	end)
	if ok and result then
		cache[club.id] = result
	end
	return ok
end

local function memberCount(club): number
	local n = 0
	for _ in club.members do
		n += 1
	end
	return n
end

local function newClub(id: string, name: string, emblem, president: Player)
	return {
		schemaVersion = 1,
		id = id,
		name = name,
		emblem = emblem,
		members = { [tostring(president.UserId)] = { rank = "Presidente", joined = os.time(), name = president.DisplayName } },
		ranks = {
			Presidente = { invitar = true, ascender = true, expulsar = true, emblema = true },
			Capitan = { invitar = true, ascender = true, expulsar = true, emblema = false },
			Jugador = { invitar = true, ascender = false, expulsar = false, emblema = false },
			Aspirante = { invitar = false, ascender = false, expulsar = false, emblema = false },
		},
		history = {}, -- [jornada] = { wins = {valores}, sum }
		trophies = {},
		kit = false,
		created = os.time(),
		open = true,
	}
end

---------------------------------------------------------------------------
-- Operaciones
---------------------------------------------------------------------------
local function filterName(player: Player, name: string): (boolean, string?)
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return false, nil
	end
	if filtered ~= name or string.find(filtered, "#") then
		return false, nil
	end
	return true, filtered
end

function Club.create(player: Player, name: any, emblem: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	if d.level < Config.Club.MinLevel then
		return R.fail("nivel_minimo")
	end
	if d.clubId then
		return R.fail("ya_en_club")
	end
	local shapeOk, why = EmblemRules.nameShapeOk(name, Config)
	if not shapeOk then
		return R.fail(why or "nombre")
	end
	local okEmblem, whyE = EmblemRules.validate(emblem, Config)
	if not okEmblem then
		return R.fail(whyE or "emblema")
	end
	local trimmed = string.match(name, "^%s*(.-)%s*$")
	local okName, clean = filterName(player, trimmed)
	if not okName then
		return R.fail("nombre_no_valido")
	end
	local id = string.gsub(HttpService:GenerateGUID(false), "-", "")
	id = string.sub(id, 1, 12)
	-- Nombre único.
	if nameStore then
		local taken = false
		local ok = pcall(function()
			nameStore:UpdateAsync(string.lower(clean), function(old)
				if old then
					taken = true
					return nil
				end
				return id
			end)
		end)
		if ok and taken then
			return R.fail("nombre_ocupado")
		end
	end
	local club = newClub(id, clean, EmblemRules.clean(emblem), player)
	saveClub(club)
	ctx.PlayerData.update(player, function(dd)
		dd.clubId = id
	end)
	if browseStore then
		pcall(function()
			browseStore:SetAsync(id, os.time() // 60)
		end)
	end
	ctx.Rewards.grantEarned(player) -- "Unirse a un club" desbloquea patrón y bufanda
	ctx.Telemetry.event(player, "club_join", { role = "Presidente" })
	return R.ok(Club.viewFor(player))
end

function Club.join(player: Player, clubId: any, invitedBy: string?)
	local R = ctx.Requests
	if type(clubId) ~= "string" then
		return R.fail("club")
	end
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	if d.clubId then
		return R.fail("ya_en_club")
	end
	local club = loadClub(clubId)
	if not club then
		return R.fail("no_existe")
	end
	if not invitedBy and not club.open then
		return R.fail("cerrado")
	end
	local full = false
	saveClub(club, function(c)
		if memberCount(c) >= Config.Club.MaxMembers then
			full = true
			return false
		end
		c.members[tostring(player.UserId)] = { rank = "Aspirante", joined = os.time(), name = player.DisplayName }
		return true
	end)
	if full then
		return R.fail("club_lleno")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.clubId = clubId
	end)
	ctx.Rewards.grantEarned(player)
	ctx.Telemetry.event(player, "club_join", { invited = invitedBy ~= nil })
	ctx.Requests.notify(player, "clubJoined", { name = club.name })
	return R.ok(Club.viewFor(player))
end

function Club.leave(player: Player)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId then
		return R.fail("sin_club")
	end
	local club = loadClub(d.clubId)
	local uid = tostring(player.UserId)
	if club then
		saveClub(club, function(c)
			local wasPresident = c.members[uid] and c.members[uid].rank == "Presidente"
			c.members[uid] = nil
			if wasPresident then
				-- Hereda el de mayor rango y más antigüedad.
				local best, bestKey = nil, nil
				for k, m in c.members do
					if not best or RANK_ORDER[m.rank] > RANK_ORDER[best.rank] or (RANK_ORDER[m.rank] == RANK_ORDER[best.rank] and m.joined < best.joined) then
						best, bestKey = m, k
					end
				end
				if best then
					c.members[bestKey].rank = "Presidente"
				end
			end
			return true
		end)
	end
	ctx.PlayerData.update(player, function(dd)
		dd.clubId = nil
	end)
	return R.ok()
end

local function rankOf(club, userId: number): string?
	local m = club.members[tostring(userId)]
	return m and m.rank
end

function Club.invite(player: Player, userId: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId or type(userId) ~= "number" then
		return R.fail("sin_club")
	end
	local club = loadClub(d.clubId)
	local rank = club and rankOf(club, player.UserId)
	if not rank or not club.ranks[rank].invitar then
		return R.fail("sin_permiso")
	end
	local target = Players:GetPlayerByUserId(userId)
	if not target then
		return R.fail("no_esta")
	end
	if ctx.PlayerData.clubIdOf(target) then
		return R.fail("ya_en_club")
	end
	invites[target] = { clubId = club.id, from = player.DisplayName }
	ctx.Requests.notify(target, "clubInvite", { club = club.name, emblem = club.emblem, from = player.DisplayName })
	ctx.Telemetry.event(player, "club_invite_sent", {})
	return R.ok()
end

function Club.setRank(player: Player, userId: any, rank: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId or type(userId) ~= "number" or RANK_ORDER[rank] == nil or rank == "Presidente" then
		return R.fail("datos")
	end
	local club = loadClub(d.clubId)
	local myRank = club and rankOf(club, player.UserId)
	local theirRank = club and rankOf(club, userId)
	if not myRank or not theirRank or not club.ranks[myRank].ascender then
		return R.fail("sin_permiso")
	end
	if RANK_ORDER[theirRank] >= RANK_ORDER[myRank] or RANK_ORDER[rank] >= RANK_ORDER[myRank] then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(c)
		local m = c.members[tostring(userId)]
		if m then
			m.rank = rank
			if rank == "Capitan" then
				m.captainSince = os.time()
			end
		end
		return true
	end)
	return R.ok(Club.viewFor(player))
end

function Club.kick(player: Player, userId: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId or type(userId) ~= "number" then
		return R.fail("datos")
	end
	local club = loadClub(d.clubId)
	local myRank = club and rankOf(club, player.UserId)
	local theirRank = club and rankOf(club, userId)
	if not myRank or not theirRank or not club.ranks[myRank].expulsar or RANK_ORDER[theirRank] >= RANK_ORDER[myRank] then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(c)
		c.members[tostring(userId)] = nil
		return true
	end)
	local target = Players:GetPlayerByUserId(userId)
	if target then
		ctx.PlayerData.update(target, function(dd)
			dd.clubId = nil
		end)
	end
	-- Si no está conectado, su clubId se limpia al iniciar sesión (onLogin).
	return R.ok(Club.viewFor(player))
end

function Club.setEmblem(player: Player, emblem: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId then
		return R.fail("sin_club")
	end
	local ok, why = EmblemRules.validate(emblem, Config)
	if not ok then
		return R.fail(why or "emblema")
	end
	local club = loadClub(d.clubId)
	local rank = club and rankOf(club, player.UserId)
	if not rank or not club.ranks[rank].emblema then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(c)
		c.emblem = EmblemRules.clean(emblem)
		return true
	end)
	return R.ok(Club.viewFor(player))
end

-- Victoria de liga de clubes (DOC 04 §4.5).
function Club.recordWin(clubId: string, value: number, _player: Player?)
	local club = loadClub(clubId)
	if not club then
		return
	end
	local j = tostring(LeagueLogic.jornadaIndex(os.time(), Config))
	local sum = 0
	saveClub(club, function(c)
		c.history[j] = c.history[j] or { wins = {}, sum = 0 }
		local list, s = LeagueLogic.keepBestWins(c.history[j].wins, value, Config.Club.BestWinsPerJornada)
		c.history[j].wins = list
		c.history[j].sum = s
		sum = s
		return true
	end)
	pcall(function()
		local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_ClubLeague_J" .. j)
		ods:SetAsync(clubId, math.floor(sum * 10))
	end)
	if browseStore then
		pcall(function()
			browseStore:SetAsync(clubId, os.time() // 60)
		end)
	end
end

function Club.onLogin(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId then
		return
	end
	local club = loadClub(d.clubId)
	if not club or not club.members[tostring(player.UserId)] then
		ctx.PlayerData.update(player, function(dd)
			dd.clubId = nil -- expulsado o club disuelto
		end)
		return
	end
	local m = club.members[tostring(player.UserId)]
	if m.rank == "Capitan" and m.captainSince and os.time() - m.captainSince >= Config.Club.CaptainWeeksForArmband * 7 * 24 * 3600 then
		ctx.Rewards.unlockAchievement(player, "capitan_4_semanas")
	end
	-- Top 10 de la jornada anterior → Medalla de Jornada.
	local prev = tostring(LeagueLogic.jornadaIndex(os.time(), Config) - 1)
	pcall(function()
		local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_ClubLeague_J" .. prev)
		local page = ods:GetSortedAsync(false, 10):GetCurrentPage()
		for i, entry in page do
			if entry.key == d.clubId then
				ctx.Rewards.unlockAchievement(player, "club_top10")
				if i == 1 then
					ctx.Rewards.unlockAchievement(player, "club_campeon")
				end
			end
		end
	end)
end

function Club.viewFor(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId then
		return nil
	end
	local club = loadClub(d.clubId)
	if not club then
		return nil
	end
	local members = {}
	for uid, m in club.members do
		table.insert(members, { userId = tonumber(uid), name = m.name, rank = m.rank, joined = m.joined })
	end
	table.sort(members, function(a, b)
		if RANK_ORDER[a.rank] ~= RANK_ORDER[b.rank] then
			return RANK_ORDER[a.rank] > RANK_ORDER[b.rank]
		end
		return a.joined < b.joined
	end)
	local j = tostring(LeagueLogic.jornadaIndex(os.time(), Config))
	return {
		id = club.id,
		name = club.name,
		emblem = club.emblem,
		members = members,
		myRank = rankOf(club, player.UserId),
		permissions = club.ranks[rankOf(club, player.UserId) or "Aspirante"],
		jornada = tonumber(j),
		jornadaPoints = club.history[j] and club.history[j].sum or 0,
		trophies = #club.trophies,
		kit = club.kit,
	}
end

function Club.browse()
	local out = {}
	if browseStore then
		pcall(function()
			local page = browseStore:GetSortedAsync(false, 20):GetCurrentPage()
			for _, entry in page do
				local club = loadClub(entry.key)
				if club and club.open and memberCount(club) < Config.Club.MaxMembers then
					table.insert(out, { id = club.id, name = club.name, emblem = club.emblem, members = memberCount(club) })
				end
			end
		end)
	end
	-- Clubes en caché de este servidor (útil en Studio).
	for id, club in cache do
		local found = false
		for _, e in out do
			if e.id == id then
				found = true
			end
		end
		if not found and club.open then
			table.insert(out, { id = club.id, name = club.name, emblem = club.emblem, members = memberCount(club) })
		end
	end
	return out
end

function Club.markKit(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not d.clubId then
		return
	end
	local club = loadClub(d.clubId)
	if club and rankOf(club, player.UserId) == "Presidente" then
		saveClub(club, function(c)
			c.kit = true
			return true
		end)
	end
end

return Club
