--[[
	Club — clubes y liga de clubes (DOC 04 §4.12 y §4.14; DOC 06 §6.8–6.9; DOC 12 §12.18, Vol. II) [D-31, D-32].

	Creación: gratis desde el nivel 5. Nombre de 3 a 20 caracteres, ÚNICO sin distinguir mayúsculas ni acentos
	(`clubname_{claveNormalizada}` con escritura condicionada) y filtrado en el servidor con TextService antes de
	guardarse; si se rechaza, «Ese nombre no está disponible» sin revelar la palabra (QA-37). El Presidente puede
	renombrarlo una vez por temporada.
	Tipos: abierto (entra quien quiera), con solicitud (el Capitán aprueba) o cerrado (solo invitación).
	Invitaciones seguras: solo amigos de Roblox o jugadores con los que se compartió partido en los últimos 7
	días. No hay mensajes de texto entre miembros.
	Permisos: matriz de Config.Club.Permissions (los botones que no corresponden no aparecen).
	Progresión: un Aspirante pasa a Jugador tras 5 partidos con el club; puntadas de club al ganar juntos y en la
	jornada → niveles 1 a 20 (uniforme alternativo en el 4; celebración colectiva gratuita en el 10). Nada da
	ventaja en el partido.
	Inactividad: más de 60 días → «exjugadores» (liberan plaza, se conserva su historia). Presidente inactivo 30
	días → la presidencia pasa al Capitán con más antigüedad.
	Jornada (lunes a domingo): las 10 mejores victorias con 2+ miembros en el mismo equipo (10 Casual / 15 Ranked,
	máx. 150). Los puntos se suman en MemoryStore (`club:week:{semana}`) y se vuelcan al registro del club cada
	5 minutos y al cerrar la semana: cuarenta miembros ganando a la vez no compiten por el mismo registro.
	Club v1 (`club_{clubId}`): identidad, emblem, kits, members (≤ 40), progresión, league, trophies, history.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Club = {}

local ctx, Config, EmblemRules, LeagueLogic
local clubStore, nameStore, browseStore
local cache: { [string]: any } = {}
local invites: { [Player]: { clubId: string, from: string } } = {}
local touchedWeeks: { [string]: { [string]: boolean } } = {} -- [semana][clubId]
local DAY = 86400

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
	R.register("clubCreate", function(player, name, emblem, clubType) -- R-12
		return Club.create(player, name, emblem, clubType)
	end, "ClubCreate")
	R.register("clubInfo", function(player)
		return R.ok(Club.viewFor(player))
	end)
	R.register("clubBrowse", function(_player, query)
		return R.ok(Club.browse(query))
	end)
	R.register("clubJoin", function(player, clubId) -- abierto: entra; con solicitud: queda pendiente
		return Club.join(player, clubId, nil)
	end, "ClubAction")
	R.register("clubLeave", function(player)
		return Club.leave(player)
	end, "ClubAction")
	R.register("clubInvite", function(player, userId)
		return Club.invite(player, userId)
	end, "ClubAction")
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
	end, "ClubAction")
	R.register("clubApprove", function(player, userId, accept)
		return Club.approve(player, userId, accept)
	end, "ClubAction")
	R.register("clubSetRank", function(player, userId, rank)
		return Club.setRank(player, userId, rank)
	end, "ClubAction")
	R.register("clubKick", function(player, userId)
		return Club.kick(player, userId)
	end, "ClubAction")
	R.register("clubEmblem", function(player, emblem) -- R-14
		return Club.setEmblem(player, emblem)
	end, "EmblemSave")
	R.register("clubSetType", function(player, clubType)
		return Club.setType(player, clubType)
	end, "ClubAction")
	R.register("clubRename", function(player, name)
		return Club.rename(player, name)
	end, "ClubCreate")
	R.register("clubDissolve", function(player, confirmations)
		return Club.dissolve(player, confirmations)
	end, "ClubAction")
	R.register("clubPlayersHere", function(player)
		local out = {}
		for _, p in Players:GetPlayers() do
			if p ~= player then
				table.insert(out, {
					userId = p.UserId,
					name = p.DisplayName,
					inClub = ctx.PlayerData.clubIdOf(p) ~= nil,
					invitable = Club.canInvite(player, p.UserId),
				})
			end
		end
		return R.ok(out)
	end)
end

function Club.start()
	-- Volcado de la jornada de MemoryStore al registro del club cada 5 minutos (DOC 06 §6.9).
	task.spawn(function()
		while true do
			task.wait(Config.ClubLeague.FlushInterval)
			Club.flushWeek()
		end
	end)
end

---------------------------------------------------------------------------
-- Nombres: únicos sin distinguir mayúsculas ni acentos
---------------------------------------------------------------------------
local ACCENTS = {
	["á"] = "a",
	["à"] = "a",
	["ä"] = "a",
	["â"] = "a",
	["ã"] = "a",
	["é"] = "e",
	["è"] = "e",
	["ë"] = "e",
	["ê"] = "e",
	["í"] = "i",
	["ì"] = "i",
	["ï"] = "i",
	["î"] = "i",
	["ó"] = "o",
	["ò"] = "o",
	["ö"] = "o",
	["ô"] = "o",
	["õ"] = "o",
	["ú"] = "u",
	["ù"] = "u",
	["ü"] = "u",
	["û"] = "u",
	["ñ"] = "n",
	["ç"] = "c",
	["Á"] = "a",
	["É"] = "e",
	["Í"] = "i",
	["Ó"] = "o",
	["Ú"] = "u",
	["Ü"] = "u",
	["Ñ"] = "n",
	["Ç"] = "c",
}

function Club.normalizeName(name: string): string
	local s = name
	for k, v in ACCENTS do
		s = string.gsub(s, k, v)
	end
	s = string.lower(s)
	s = string.gsub(s, "%s+", " ")
	s = string.match(s, "^%s*(.-)%s*$") or s
	return s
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
		return clubStore:GetAsync("club_" .. id)
	end)
	if ok and data then
		cache[id] = data
	end
	return cache[id]
end
Club.load = loadClub

local function saveClub(club, mutate: ((any) -> boolean)?)
	cache[club.id] = club
	if not clubStore then
		if mutate then
			mutate(club)
		end
		return true
	end
	local ok, result = pcall(function()
		return clubStore:UpdateAsync("club_" .. club.id, function(old)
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
	elseif not ok and mutate then
		mutate(club) -- sin DataStore (Studio): la caché es la fuente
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

function Club.nameOf(clubId: string?): string?
	if not clubId then
		return nil
	end
	local club = loadClub(clubId)
	return club and club.identity.name
end

local function newClub(id: string, name: string, key: string, emblem, president: Player, clubType: string)
	local t = os.time()
	return {
		schemaVersion = 1,
		id = id,
		identity = { id = id, name = name, key = key, type = clubType, createdAt = t, renamedSeason = 0 },
		emblem = emblem,
		kits = {
			official = { pattern = emblem.pattern, color1 = emblem.color1, color2 = emblem.color2 },
			alternate = nil,
			historic = {},
		},
		members = {
			[tostring(president.UserId)] = {
				rank = "Presidente",
				joinedAt = t,
				lastActive = t,
				name = president.DisplayName,
				matches = 0,
			},
		},
		pending = {}, -- solicitudes (club con solicitud)
		former = {}, -- exjugadores (inactividad > 60 días)
		progression = { level = 1, puntadas = 0, goldenThreads = 0 },
		league = { division = Config.ClubLeague.Divisions[1], seasonPoints = 0, weeks = {} },
		trophies = {},
		history = { { t = t, kind = "fundacion", founders = { president.DisplayName } } },
	}
end

-- Migra clubes del prototipo del Vol. I (campos name/open/ranks).
local function migrateClub(club)
	if club and not club.identity then
		club.identity = {
			id = club.id,
			name = club.name or "Club",
			key = Club.normalizeName(club.name or "club"),
			type = if club.open == false then "Cerrado" else "Abierto",
			createdAt = club.created or os.time(),
			renamedSeason = 0,
		}
		club.kits = { official = club.emblem, alternate = nil, historic = {} }
		club.pending, club.former = {}, {}
		club.progression = { level = 1, puntadas = 0, goldenThreads = if club.kit then 1 else 0 }
		club.league = { division = Config.ClubLeague.Divisions[1], seasonPoints = 0, weeks = {} }
		for _, m in club.members do
			m.joinedAt = m.joinedAt or m.joined or os.time()
			m.lastActive = m.lastActive or os.time()
			m.matches = m.matches or 0
		end
		club.history = {}
	end
	return club
end

---------------------------------------------------------------------------
-- Permisos (DOC 04 §4.14)
---------------------------------------------------------------------------
local function rankOf(club, userId: number): string?
	local m = club.members[tostring(userId)]
	return m and m.rank
end

-- ¿Puede `rank` hacer `action` sobre un miembro de rango `targetRank`?
function Club.can(rank: string?, action: string, targetRank: string?): boolean
	if not rank then
		return false
	end
	local row = Config.Club.Permissions[action]
	local v = row and row[rank]
	if v == true then
		return true
	elseif v == "jugador_aspirante" then
		return targetRank == "Jugador" or targetRank == "Aspirante"
	elseif v == "ascender_a_jugador" then
		return targetRank == "Aspirante"
	end
	return false
end

---------------------------------------------------------------------------
-- Filtro de nombre (TextService en el servidor; QA-37)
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

-- Reserva el nombre normalizado (`clubname_{clave}` con escritura condicionada). Devuelve ok/ocupado.
local function reserveName(key: string, id: string): boolean
	if not nameStore then
		for _, club in cache do
			if club.identity and club.identity.key == key and club.id ~= id then
				return false
			end
		end
		return true
	end
	local taken = false
	local ok = pcall(function()
		nameStore:UpdateAsync("clubname_" .. key, function(old)
			if old and old ~= id then
				taken = true
				return nil
			end
			return id
		end)
	end)
	return ok and not taken
end

local function validName(player: Player, name: any): (string?, string?, string?)
	local shapeOk, why = EmblemRules.nameShapeOk(name, Config)
	if not shapeOk then
		return nil, nil, why or "nombre"
	end
	local trimmed = string.match(name, "^%s*(.-)%s*$")
	local okName, clean = filterName(player, trimmed)
	if not okName then
		return nil, nil, "nombre_no_disponible" -- sin explicar qué palabra lo bloqueó (DOC 05 P-11)
	end
	return clean, Club.normalizeName(clean), nil
end

---------------------------------------------------------------------------
-- Operaciones
---------------------------------------------------------------------------
function Club.create(player: Player, name: any, emblem: any, clubType: any)
	local R = ctx.Requests
	if not ctx.LiveOps.switchOn("CreacionClubes") then
		return R.fail("creacion_apagada") -- [§14.3] no se crean clubes nuevos; los existentes siguen
	end
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	if d.level < Config.Club.MinLevel then
		return R.fail("nivel_minimo")
	end
	if d.club then
		return R.fail("ya_en_club")
	end
	local okEmblem, whyE = EmblemRules.validate(emblem, Config)
	if not okEmblem then
		return R.fail(whyE or "emblema") -- QA-38: índices fuera del catálogo
	end
	local clean, key, why = validName(player, name)
	if not clean then
		return R.fail(why :: string)
	end
	if type(clubType) ~= "string" or not table.find(Config.Club.Types, clubType) then
		clubType = "Abierto"
	end
	local id = string.sub((string.gsub(HttpService:GenerateGUID(false), "-", "")), 1, 12)
	if not reserveName(key :: string, id) then
		return R.fail("nombre_no_disponible")
	end
	local club = newClub(id, clean :: string, key :: string, EmblemRules.clean(emblem), player, clubType)
	saveClub(club)
	ctx.PlayerData.update(player, function(dd)
		dd.club = { clubId = id, rank = "Presidente" }
	end)
	Club.publish(club)
	ctx.Rewards.grantEarned(player) -- «Unirse a un club» desbloquea patrón y bufanda
	ctx.Cosmetics.refreshActor(player)
	ctx.Telemetry.event(player, "club_create", { type = clubType })
	return R.ok(Club.viewFor(player))
end

-- Buscador: los clubes abiertos (y con solicitud) aparecen por nombre y división.
function Club.publish(club)
	if browseStore and club.identity.type ~= "Cerrado" then
		pcall(function()
			browseStore:SetAsync(club.id, os.time() // 60)
		end)
	end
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
	if d.club then
		return R.fail("ya_en_club")
	end
	local club = migrateClub(loadClub(clubId))
	if not club then
		return R.fail("no_existe")
	end
	local clubType = club.identity.type
	if not invitedBy then
		if clubType == "Cerrado" then
			return R.fail("cerrado")
		elseif clubType == "Solicitud" then
			saveClub(club, function(cl)
				cl.pending = cl.pending or {}
				cl.pending[tostring(player.UserId)] = { name = player.DisplayName, t = os.time() }
				return true
			end)
			return R.ok({ pending = true })
		end
	end
	local full = false
	saveClub(club, function(cl)
		if memberCount(cl) >= Config.Club.MaxMembers then
			full = true
			return false
		end
		local t = os.time()
		cl.members[tostring(player.UserId)] =
			{ rank = "Aspirante", joinedAt = t, lastActive = t, name = player.DisplayName, matches = 0 }
		if cl.pending then
			cl.pending[tostring(player.UserId)] = nil
		end
		return true
	end)
	if full then
		return R.fail("club_lleno")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.club = { clubId = clubId, rank = "Aspirante" }
	end)
	ctx.Rewards.grantEarned(player)
	ctx.Cosmetics.refreshActor(player)
	ctx.Telemetry.event(player, "club_join", { invited = invitedBy ~= nil, type = clubType })
	ctx.Requests.notify(player, "clubJoined", { name = club.identity.name })
	return R.ok(Club.viewFor(player))
end

-- Aceptar solicitudes (Presidente y Capitán).
function Club.approve(player: Player, userId: any, accept: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club or type(userId) ~= "number" then
		return R.fail("datos")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or not Club.can(rankOf(club, player.UserId), "aceptar") then
		return R.fail("sin_permiso")
	end
	local req = club.pending and club.pending[tostring(userId)]
	if not req then
		return R.fail("sin_solicitud")
	end
	saveClub(club, function(cl)
		cl.pending[tostring(userId)] = nil
		return true
	end)
	local target = Players:GetPlayerByUserId(userId)
	if accept == true and target then
		return Club.join(target, club.id, player.DisplayName)
	end
	return R.ok(Club.viewFor(player))
end

local function succession(c)
	-- Hereda el Capitán con más antigüedad; si no hay, el miembro más antiguo.
	local best, bestKey = nil, nil
	for k, m in c.members do
		if m.rank ~= "Presidente" then
			local better = not best
				or RANK_ORDER[m.rank] > RANK_ORDER[best.rank]
				or (RANK_ORDER[m.rank] == RANK_ORDER[best.rank] and m.joinedAt < best.joinedAt)
			if better then
				best, bestKey = m, k
			end
		end
	end
	if best then
		c.members[bestKey].rank = "Presidente"
		table.insert(c.history, { t = os.time(), kind = "presidencia", name = best.name })
	end
end

function Club.leave(player: Player)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return R.fail("sin_club")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	local uid = tostring(player.UserId)
	if club then
		saveClub(club, function(cl)
			local wasPresident = cl.members[uid] and cl.members[uid].rank == "Presidente"
			cl.members[uid] = nil
			if wasPresident then
				succession(cl)
			end
			return true
		end)
	end
	ctx.PlayerData.update(player, function(dd)
		dd.club = nil
	end)
	ctx.Cosmetics.refreshActor(player)
	return R.ok()
end

-- Invitaciones seguras (§4.14): amigos de Roblox o compañeros de partido de los últimos 7 días.
function Club.canInvite(player: Player, userId: number): boolean
	local d = ctx.PlayerData.get(player)
	if not d then
		return false
	end
	local seen = d.meta.recentPlayers and d.meta.recentPlayers[tostring(userId)]
	if seen and os.time() - seen <= Config.Club.InviteRecentDays * DAY then
		return true
	end
	local ok, friends = pcall(function()
		return player:IsFriendsWith(userId)
	end)
	return ok and friends == true
end

function Club.invite(player: Player, userId: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club or type(userId) ~= "number" then
		return R.fail("sin_club")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or not Club.can(rankOf(club, player.UserId), "invitar") then
		return R.fail("sin_permiso")
	end
	local target = Players:GetPlayerByUserId(userId)
	if not target then
		return R.fail("no_esta")
	end
	if ctx.PlayerData.clubIdOf(target) then
		return R.fail("ya_en_club")
	end
	if not Club.canInvite(player, userId) then
		return R.fail("solo_amigos_o_companeros")
	end
	invites[target] = { clubId = club.id, from = player.DisplayName }
	-- Sin texto libre: aviso con escudo, nombre del club y Aceptar/Rechazar.
	ctx.Requests.notify(
		target,
		"clubInvite",
		{ club = club.identity.name, emblem = club.emblem, from = player.DisplayName }
	)
	ctx.Telemetry.event(player, "club_invite_sent", {})
	return R.ok()
end

function Club.setRank(player: Player, userId: any, rank: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club or type(userId) ~= "number" or RANK_ORDER[rank] == nil or rank == "Presidente" then
		return R.fail("datos")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	local myRank = club and rankOf(club, player.UserId)
	local theirRank = club and rankOf(club, userId)
	if not myRank or not theirRank then
		return R.fail("sin_permiso")
	end
	-- Presidente: cualquier cambio. Capitán: solo ascender Aspirantes a Jugador.
	local allowed = Club.can(myRank, "rangos", theirRank)
	if myRank == "Capitan" and rank ~= "Jugador" then
		allowed = false
	end
	if not allowed or RANK_ORDER[theirRank] >= RANK_ORDER[myRank] then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(cl)
		local m = cl.members[tostring(userId)]
		if m then
			m.rank = rank
			if rank == "Capitan" then
				m.captainSince = os.time()
			end
		end
		return true
	end)
	local target = Players:GetPlayerByUserId(userId)
	if target then
		ctx.PlayerData.update(target, function(dd)
			if dd.club then
				dd.club.rank = rank
			end
		end)
	end
	return R.ok(Club.viewFor(player))
end

function Club.kick(player: Player, userId: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club or type(userId) ~= "number" then
		return R.fail("datos")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	local myRank = club and rankOf(club, player.UserId)
	local theirRank = club and rankOf(club, userId)
	if
		not myRank
		or not theirRank
		or not Club.can(myRank, "expulsar", theirRank)
		or RANK_ORDER[theirRank] >= RANK_ORDER[myRank]
	then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(cl)
		cl.members[tostring(userId)] = nil
		return true
	end)
	local target = Players:GetPlayerByUserId(userId)
	if target then
		ctx.PlayerData.update(target, function(dd)
			dd.club = nil
		end)
		ctx.Cosmetics.refreshActor(target)
	end
	-- Si no está conectado, su club se limpia al iniciar sesión (onLogin).
	return R.ok(Club.viewFor(player))
end

function Club.setEmblem(player: Player, emblem: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return R.fail("sin_club")
	end
	local ok, why = EmblemRules.validate(emblem, Config)
	if not ok then
		return R.fail(why or "emblema")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or not Club.can(rankOf(club, player.UserId), "emblema") then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(cl)
		cl.emblem = EmblemRules.clean(emblem)
		return true
	end)
	return R.ok(Club.viewFor(player))
end

function Club.setType(player: Player, clubType: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club or type(clubType) ~= "string" or not table.find(Config.Club.Types, clubType) then
		return R.fail("datos")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or rankOf(club, player.UserId) ~= "Presidente" then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(cl)
		cl.identity.type = clubType
		return true
	end)
	Club.publish(club)
	return R.ok(Club.viewFor(player))
end

-- El Presidente puede renombrarlo una vez por temporada (§4.14).
function Club.rename(player: Player, name: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return R.fail("sin_club")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or rankOf(club, player.UserId) ~= "Presidente" then
		return R.fail("sin_permiso")
	end
	local season = LeagueLogic.seasonIndex(os.time(), Config)
	if club.identity.renamedSeason == season then
		return R.fail("ya_renombrado_esta_temporada")
	end
	local clean, key, why = validName(player, name)
	if not clean then
		return R.fail(why :: string)
	end
	if not reserveName(key :: string, club.id) then
		return R.fail("nombre_no_disponible")
	end
	saveClub(club, function(cl)
		cl.identity.name = clean
		cl.identity.key = key
		cl.identity.renamedSeason = season
		return true
	end)
	return R.ok(Club.viewFor(player))
end

-- Disolver: solo el Presidente, con confirmación doble (§4.14).
function Club.dissolve(player: Player, confirmations: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return R.fail("sin_club")
	end
	if confirmations ~= Config.Club.DissolveConfirmations then
		return R.fail("confirmar")
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or not Club.can(rankOf(club, player.UserId), "disolver") then
		return R.fail("sin_permiso")
	end
	saveClub(club, function(cl)
		cl.dissolved = os.time()
		cl.members = {}
		return true
	end)
	for _, p in Players:GetPlayers() do
		local pd = ctx.PlayerData.get(p)
		if pd and pd.club and pd.club.clubId == club.id then
			ctx.PlayerData.update(p, function(dd)
				dd.club = nil
			end)
		end
	end
	return R.ok()
end

---------------------------------------------------------------------------
-- Jornada semanal en MemoryStore (DOC 06 §6.9)
---------------------------------------------------------------------------
local function weekMap(week: string)
	local ok, map = pcall(function()
		return MemoryStoreService:GetSortedMap("club:week:" .. week)
	end)
	return if ok then map else nil
end

-- Suma de la jornada según la regla de las 10 mejores victorias (10 Casual / 15 Ranked, máx. 150).
function Club.weekPoints(casual: number, ranked: number): number
	local wins = {}
	for _ = 1, ranked do
		table.insert(wins, Config.ClubLeague.RankedPoints)
	end
	for _ = 1, casual do
		table.insert(wins, Config.ClubLeague.CasualPoints)
	end
	local sum = 0
	for i = 1, math.min(#wins, Config.ClubLeague.BestWins) do
		sum += wins[i]
	end
	return math.min(sum, Config.ClubLeague.MaxWeekly)
end

-- Victoria de liga de clubes: se suma al instante en MemoryStore.
function Club.recordWin(clubId: string, _value: number, player: Player?, mode: string?)
	local week = tostring(LeagueLogic.jornadaIndex(os.time(), Config))
	touchedWeeks[week] = touchedWeeks[week] or {}
	touchedWeeks[week][clubId] = true
	local ranked = mode == "Ranked"
	local map = weekMap(week)
	local expiration = Config.ClubLeague.WeekKeyGrace + 7 * DAY
	local applied = false
	if map then
		applied = pcall(function()
			map:UpdateAsync(clubId, function(old)
				local v = old or { c = 0, r = 0 }
				if ranked then
					v.r += 1
				else
					v.c += 1
				end
				return v, Club.weekPoints(v.c, v.r)
			end, expiration)
		end)
	end
	if not applied then
		-- Sin MemoryStore (Studio): se suma directamente al registro del club.
		local club = migrateClub(loadClub(clubId))
		if club then
			saveClub(club, function(cl)
				local w = cl.league.weeks[week] or { c = 0, r = 0, points = 0 }
				if ranked then
					w.r += 1
				else
					w.c += 1
				end
				w.points = Club.weekPoints(w.c, w.r)
				cl.league.weeks[week] = w
				return true
			end)
		end
	end
	-- Puntadas de club por ganar juntos.
	Club.addPuntadas(clubId, Config.Club.PuntadasPerWinTogether)
	if player then
		ctx.Telemetry.event(player, "club_week_win", { mode = mode or "Casual" })
	end
end

-- Vuelca la jornada de MemoryStore al registro de cada club tocado por este servidor.
function Club.flushWeek()
	for week, clubs in touchedWeeks do
		local map = weekMap(week)
		for clubId in clubs do
			local ok, v = pcall(function()
				return if map then map:GetAsync(clubId) else nil
			end)
			if ok and v then
				local club = migrateClub(loadClub(clubId))
				if club then
					saveClub(club, function(cl)
						cl.league.weeks[week] = { c = v.c, r = v.r, points = Club.weekPoints(v.c, v.r) }
						return true
					end)
				end
			end
		end
	end
	touchedWeeks = {}
end

function Club.addPuntadas(clubId: string, amount: number)
	local club = migrateClub(loadClub(clubId))
	if not club then
		return
	end
	saveClub(club, function(cl)
		local P = cl.progression
		P.puntadas += amount
		local level = math.min(Config.Club.MaxClubLevel, 1 + math.floor(P.puntadas / Config.Club.PuntadasPerLevel))
		if level > P.level then
			P.level = level
			table.insert(cl.history, { t = os.time(), kind = "nivel", level = level })
		end
		return true
	end)
end

-- Un partido jugado con el club: actividad, Aspirante → Jugador tras 5 partidos (§4.14).
function Club.recordMatch(player: Player, _won: boolean, _summary)
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club then
		return
	end
	local promoted = false
	saveClub(club, function(cl)
		local m = cl.members[tostring(player.UserId)]
		if m then
			m.matches = (m.matches or 0) + 1
			m.lastActive = os.time()
			if m.rank == "Aspirante" and m.matches >= Config.Club.AspiranteToJugadorMatches then
				m.rank = "Jugador"
				promoted = true
			end
		end
		return true
	end)
	if promoted then
		ctx.PlayerData.update(player, function(dd)
			dd.club.rank = "Jugador"
		end)
		ctx.Requests.notify(player, "notice", { key = "club_ascenso_jugador" })
	end
end

---------------------------------------------------------------------------
-- Sesión e inactividad
---------------------------------------------------------------------------
function Club.onLogin(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club or club.dissolved or not club.members[tostring(player.UserId)] then
		ctx.PlayerData.update(player, function(dd)
			dd.club = nil -- expulsado o club disuelto
		end)
		return
	end
	local now = os.time()
	saveClub(club, function(cl)
		local me = cl.members[tostring(player.UserId)]
		if me then
			me.lastActive = now
		end
		-- Inactividad (§4.14): > 60 días → exjugadores; Presidente > 30 días → sucesión.
		local presidentInactive = false
		for uid, m in cl.members do
			local idle = now - (m.lastActive or now)
			if idle > Config.Club.InactiveDays * DAY and m.rank ~= "Presidente" then
				cl.former = cl.former or {}
				cl.former[uid] = { name = m.name, joinedAt = m.joinedAt, leftAt = now }
				cl.members[uid] = nil
			elseif m.rank == "Presidente" and idle > Config.Club.PresidentInactiveDays * DAY then
				m.rank = "Capitan"
				presidentInactive = true
			end
		end
		if presidentInactive then
			succession(cl)
		end
		return true
	end)
	local m = club.members[tostring(player.UserId)]
	if m then
		ctx.PlayerData.update(player, function(dd)
			dd.club.rank = m.rank
		end)
		if
			m.rank == "Capitan"
			and m.captainSince
			and now - m.captainSince >= Config.Club.CaptainWeeksForArmband * 7 * DAY
		then
			ctx.Rewards.unlockAchievement(player, "capitan_4_semanas")
		end
	end
	-- Top 10 de la jornada anterior → Medalla de Jornada; primero → campeón.
	local prev = tostring(LeagueLogic.jornadaIndex(now, Config) - 1)
	pcall(function()
		local map = weekMap(prev)
		if not map then
			return
		end
		local items = map:GetRangeAsync(Enum.SortDirection.Descending, 10)
		for i, entry in items do
			if entry.key == d.club.clubId then
				ctx.Rewards.unlockAchievement(player, "club_top10")
				if i == 1 then
					ctx.Rewards.unlockAchievement(player, "club_campeon")
				end
			end
		end
	end)
	-- Presencia de miembros conectados (`presence:club:{clubId}`, 120 s).
	pcall(function()
		local hash = MemoryStoreService:GetHashMap("presence:club:" .. d.club.clubId)
		hash:SetAsync(tostring(player.UserId), now, 120)
	end)
end

function Club.viewFor(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return nil
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if not club then
		return nil
	end
	local members = {}
	for uid, m in club.members do
		table.insert(
			members,
			{ userId = tonumber(uid), name = m.name, rank = m.rank, joined = m.joinedAt, matches = m.matches }
		)
	end
	table.sort(members, function(a, b)
		if RANK_ORDER[a.rank] ~= RANK_ORDER[b.rank] then
			return RANK_ORDER[a.rank] > RANK_ORDER[b.rank]
		end
		return a.joined < b.joined
	end)
	local myRank = rankOf(club, player.UserId)
	local perms = {}
	for action in Config.Club.Permissions do
		perms[action] = Club.can(myRank, action, "Aspirante")
	end
	local week = tostring(LeagueLogic.jornadaIndex(os.time(), Config))
	local w = club.league.weeks[week]
	local pending = {}
	for uid, p in club.pending or {} do
		table.insert(pending, { userId = tonumber(uid), name = p.name })
	end
	local level = club.progression.level
	return {
		id = club.id,
		name = club.identity.name,
		type = club.identity.type,
		emblem = club.emblem,
		members = members,
		pending = pending,
		myRank = myRank,
		permissions = perms,
		division = club.league.division,
		jornada = tonumber(week),
		jornadaPoints = if w then w.points else 0,
		level = level,
		puntadas = club.progression.puntadas,
		goldenThreads = club.progression.goldenThreads,
		altKit = level >= Config.Club.AltKitLevel,
		collectiveCelebration = level >= Config.Club.CollectiveCelebrationLevel,
		bannerSlots = 1 + math.floor(level / Config.Club.BannerSlotsPerLevels),
		stars = #club.trophies,
		history = club.history,
		formerCount = (function()
			local n = 0
			for _ in club.former or {} do
				n += 1
			end
			return n
		end)(),
	}
end

function Club.browse(query: any)
	local out = {}
	local q = if type(query) == "string" then Club.normalizeName(string.sub(query, 1, 20)) else nil
	local function consider(club)
		club = migrateClub(club)
		if
			not club
			or club.dissolved
			or club.identity.type == "Cerrado"
			or memberCount(club) >= Config.Club.MaxMembers
		then
			return
		end
		if q and q ~= "" and not string.find(club.identity.key, q, 1, true) then
			return
		end
		for _, e in out do
			if e.id == club.id then
				return
			end
		end
		table.insert(out, {
			id = club.id,
			name = club.identity.name,
			emblem = club.emblem,
			members = memberCount(club),
			division = club.league.division,
			type = club.identity.type,
		})
	end
	if browseStore then
		pcall(function()
			local page = browseStore:GetSortedAsync(false, 30):GetCurrentPage()
			for _, entry in page do
				consider(loadClub(entry.key))
			end
		end)
	end
	-- Clubes en caché de este servidor (útil en Studio).
	for _, club in cache do
		consider(club)
	end
	return out
end

-- Kit de club (§7.8): cualquier miembro puede comprarlo; añade un «hilo dorado» al banner. El club no muestra
-- quién lo ha comprado.
function Club.markKit(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not d.club then
		return
	end
	local club = migrateClub(loadClub(d.club.clubId))
	if club then
		saveClub(club, function(cl)
			cl.progression.goldenThreads += 1
			return true
		end)
	end
end

-- Registra compañeros recientes (para invitaciones seguras) al terminar un partido.
function Club.rememberTeammates(players: { Player })
	local now = os.time()
	for _, p in players do
		ctx.PlayerData.update(p, function(d)
			d.meta.recentPlayers = d.meta.recentPlayers or {}
			for _, other in players do
				if other ~= p then
					d.meta.recentPlayers[tostring(other.UserId)] = now
				end
			end
			-- Limpieza: solo los últimos 7 días.
			for uid, t in d.meta.recentPlayers do
				if now - t > Config.Club.InviteRecentDays * DAY then
					d.meta.recentPlayers[uid] = nil
				end
			end
		end)
	end
end

return Club
