--[[
	PlayerSchema — Perfil del jugador v1 (`player_{userId}`, DOC 06 §6.8 Vol. II) y migraciones en orden.

	Campo            Contenido
	schemaVersion    entero (1); migraciones en orden
	createdAt        fecha Unix          lastSeenAt   fecha Unix
	level, xp, veteranStitches           (DOC 07 §7.6)
	retales          nunca negativo (DOC 07 §7.5)
	stats            mapa de contadores: partidos, victorias, goles, Trapogoles, propias, placajes,
	                 catapultas, rescates, faltas, MVP, minutos…
	techniques       técnica → { uses, usesRanked, tier }  (9 técnicas)
	league           { season, division, sub, pl, mmr, uncertainty, placementLeft, maxTier, protection, … }
	club             { clubId, rank } o nil
	cosmetics        { owned, equipped por ranura, outfits (6), favorites, colorVariants }
	titles, badges   { owned, equipped | shown (3) }
	pass             { season, xp, premium, claimed }
	challenges       { reserve (≤ 7), lastGrantDay, lastRerollDay }
	settings         ajustes del DOC 05 §5.10
	tutorial         { completed, step, skipped }
	yard             Patio de Entreno: ejercicio → { best, medal, tries } (Vol. III DOC 04 §4.17)
	unlocks          { announced = {función = fecha} } desbloqueo progresivo (Vol. III DOC 01 §1.10)
	history          últimos 20 partidos compactos (resultado, estadio, modo, PL, jugada destacada)
	commentaryHeard  últimas 40 líneas oídas (DOC 03 §3.8)
	moderation       { gestureSilenceUntil, rankedBanUntil, abandons }
	Campos de implementación (documentados en docs/DECISION_LOG.md): achievements, shop { credits }, meta.
	Los recibos de compra viven en su propia clave `receipts_{userId}_{purchaseId}` (QA-04).
	Tamaño estimado: < 20 KB incluso con 500 elementos en propiedad.
]]

local Catalog = require(script.Parent.Parent.CatalogDefinitions)
local CosmeticRules = require(script.Parent.CosmeticRules)
local LeagueLogic = require(script.Parent.LeagueLogic)

local PlayerSchema = {}

PlayerSchema.VERSION = 1

local STAT_KEYS = {
	"matches",
	"wins",
	"losses",
	"draws",
	"goals",
	"trapogoles",
	"ownGoals",
	"tackles",
	"missedTackles",
	"passes",
	"catapults",
	"fouls",
	"rescues",
	"saves",
	"mvps",
	"comebacks",
	"cleanStreak", -- partidos seguidos sin faltas
	"timeOnGround",
	"timePlayed",
	"rankedMatches",
	"eventMatches_Nieve",
	"season1Matches",
	"tournamentsWon",
}
PlayerSchema.StatKeys = STAT_KEYS

local function deepCopy(t)
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in t do
		c[k] = deepCopy(v)
	end
	return c
end
PlayerSchema.deepCopy = deepCopy

-- Ajustes por defecto (DOC 05 §5.10). "porDispositivo" se resuelve en el cliente (agarre fijo en móvil).
function PlayerSchema.defaultSettings(cfg)
	local out = {}
	for key, def in cfg.Settings do
		if def.kind == "bindings" then
			out[key] = {}
		else
			out[key] = def.default
		end
	end
	return out
end

-- Valida un cambio de ajustes contra el esquema (R-15). Devuelve (tabla saneada, válido).
function PlayerSchema.sanitizeSetting(key: any, value: any, cfg): (any, boolean)
	local def = type(key) == "string" and cfg.Settings[key]
	if not def then
		return nil, false
	end
	if def.kind == "bool" then
		if type(value) == "boolean" then
			return value, true
		end
		return nil, false
	elseif def.kind == "number" then
		local n = tonumber(value)
		if not n or n ~= n then
			return nil, false
		end
		return math.clamp(n, def.min, def.max), true
	elseif def.kind == "enum" then
		if value == def.default or table.find(def.options, value) then
			return value, true
		end
		return nil, false
	elseif def.kind == "bindings" then
		-- { Accion = "NombreDeTecla" } solo con acciones conocidas y nombres cortos.
		if type(value) ~= "table" then
			return nil, false
		end
		local clean = {}
		for action, keyName in value do
			if
				cfg.Controls.DefaultKeys[action]
				and type(keyName) == "string"
				and #keyName <= 24
				and string.match(keyName, "^[%w]+$")
			then
				clean[action] = keyName
			end
		end
		return clean, true
	end
	return nil, false
end

function PlayerSchema.default(cfg, now: number?)
	local stats = {}
	for _, k in STAT_KEYS do
		stats[k] = 0
	end
	local techniques = {}
	for _, t in cfg.Mastery.Techniques do
		techniques[t] = { uses = 0, usesRanked = 0, tier = "" }
	end
	local owned = Catalog.starterItems()
	local t = now or 0
	return {
		schemaVersion = PlayerSchema.VERSION,
		createdAt = t,
		lastSeenAt = t,
		level = 1,
		xp = 0,
		veteranStitches = 0,
		retales = 0,
		stats = stats,
		techniques = techniques,
		league = LeagueLogic.newLeague(cfg, 0),
		club = nil,
		cosmetics = {
			owned = owned,
			equipped = CosmeticRules.sanitizeEquipped(owned, Catalog.DefaultEquipped, cfg.Cosmetics.MaxAccessories),
			outfits = {},
			favorites = {},
			colorVariants = {},
			showcase = {},
			-- [U-14] Molde elegido (clave de Config.Molds.List). Campo aparte del inventario: no añade ni quita
			-- objetos; los perfiles antiguos lo reciben con fillMissing y la posesión se decidirá con la economía.
			mold = cfg.Molds.Default,
		},
		titles = { owned = {}, equipped = nil },
		badges = { owned = {}, shown = {} },
		pass = { season = cfg.Pass.Season, xp = 0, premium = false, claimed = {} },
		challenges = { reserve = {}, lastGrantDay = nil, lastRerollDay = nil },
		settings = PlayerSchema.defaultSettings(cfg),
		tutorial = { completed = false, step = 0, skipped = false },
		yard = {},
		unlocks = { announced = {} },
		history = {},
		commentaryHeard = {},
		moderation = { gestureSilenceUntil = 0, rankedBanUntil = 0, abandons = {}, movementStrikes = 0 },
		-- Campos de implementación
		achievements = {},
		shop = { credits = {}, recentReceipts = {} },
		clubBanners = {},
		meta = { firsts = {}, captainSince = 0, adProgress = 0, experiment = {} },
	}
end

local function fillMissing(target, defaults)
	for k, v in defaults do
		if target[k] == nil then
			target[k] = deepCopy(v)
		elseif type(v) == "table" and type(target[k]) == "table" and next(v) ~= nil and #v == 0 then
			fillMissing(target[k], v)
		end
	end
end

--[[
	Migración 0 → 1: el prototipo del Volumen I guardaba wallet/clubId/ranked/onboarding/commentaryRecent y una
	liga con `points`. Se convierten a los campos del Perfil v1 sin perder nada.
]]
local function migrateFromVol1(data, cfg)
	if type(data.wallet) == "table" then
		data.retales = math.max(0, math.floor(tonumber(data.wallet.retal) or 0))
		data.shop = { credits = data.wallet.credits or {}, recentReceipts = data.receipts or {} }
		data.wallet = nil
	end
	if data.clubId ~= nil then
		data.club = if type(data.clubId) == "string" then { clubId = data.clubId, rank = "Jugador" } else nil
		data.clubId = nil
	end
	if type(data.ranked) == "table" then
		data.moderation = {
			gestureSilenceUntil = 0,
			rankedBanUntil = tonumber(data.ranked.lockUntil) or 0,
			abandons = data.ranked.abandons or {},
			movementStrikes = 0,
		}
		data.ranked = nil
	end
	if type(data.onboarding) == "table" then
		data.tutorial =
			{ completed = data.onboarding.tutorialDone == true, step = 0, skipped = data.onboarding.skipped == true }
		data.onboarding = nil
	end
	if type(data.commentaryRecent) == "table" then
		data.commentaryHeard = {}
		for _, list in data.commentaryRecent do
			if type(list) == "table" then
				for _, id in list do
					table.insert(data.commentaryHeard, id)
				end
			end
		end
		data.commentaryRecent = nil
	end
	data.receipts = nil -- los recibos viven ahora en su propia clave (DOC 06 §6.8)
	if type(data.league) == "table" and data.league.points ~= nil then
		local old = data.league
		local fresh = LeagueLogic.newLeague(cfg, old.season or 0)
		fresh.mmr = tonumber(old.mmr) or cfg.League.StartMMR
		local idx = table.find(cfg.League.Divisions, old.division) or 1
		fresh.division = cfg.League.Divisions[idx]
		fresh.sub = 1
		fresh.maxTier = LeagueLogic.tierOf(cfg, fresh.division, 1)
		data.league = fresh
	end
	for _, rec in data.techniques or {} do
		if type(rec) == "table" and rec.ranked ~= nil then
			rec.usesRanked = rec.ranked
			rec.ranked = nil
		end
	end
	if type(data.settings) == "table" and data.settings.uiScale ~= nil then
		data.settings = PlayerSchema.defaultSettings(cfg) -- los ajustes del Vol. I no tienen equivalente exacto
	end
end

-- Migra y repara cualquier versión anterior o dato corrupto a la versión actual.
function PlayerSchema.migrate(data, cfg)
	if type(data) ~= "table" then
		return PlayerSchema.default(cfg), true
	end
	local changed = false
	local version = tonumber(data.schemaVersion) or 0
	if version < 1 or data.wallet ~= nil or data.onboarding ~= nil then
		migrateFromVol1(data, cfg)
		data.schemaVersion = 1
		changed = true
	end
	local defaults = PlayerSchema.default(cfg)
	fillMissing(data, defaults)

	-- Tipos básicos
	data.level = math.clamp(math.floor(tonumber(data.level) or 1), 1, cfg.Progression.MaxLevel)
	data.xp = math.max(0, tonumber(data.xp) or 0)
	data.retales = math.max(0, math.floor(tonumber(data.retales) or 0)) -- nunca negativo
	data.veteranStitches = math.max(0, math.floor(tonumber(data.veteranStitches) or 0))

	-- Objetos iniciales y limpieza de objetos que ya no existen.
	local owned = {}
	local seen = {}
	for _, id in data.cosmetics.owned do
		if type(id) == "string" and Catalog.get(id) and not seen[id] then
			table.insert(owned, id)
			seen[id] = true
		end
	end
	for _, id in Catalog.starterItems() do
		if not seen[id] then
			table.insert(owned, id)
			seen[id] = true
			changed = true
		end
	end
	data.cosmetics.owned = owned
	data.cosmetics.equipped =
		CosmeticRules.sanitizeEquipped(owned, data.cosmetics.equipped or {}, cfg.Cosmetics.MaxAccessories)

	-- Conjuntos (máx. 6), favoritos, variantes de color y vitrina (solo de lo que se posee).
	local outfits = {}
	for i = 1, cfg.Cosmetics.Outfits do
		local o = data.cosmetics.outfits[i]
		if type(o) == "table" and type(o.equipped) == "table" then
			outfits[i] = {
				name = tostring(o.name or ("Conjunto " .. i)):sub(1, 24),
				equipped = CosmeticRules.sanitizeEquipped(owned, o.equipped, cfg.Cosmetics.MaxAccessories),
			}
		end
	end
	data.cosmetics.outfits = outfits
	local favs = {}
	for _, id in data.cosmetics.favorites do
		if seen[id] and #favs < cfg.Cosmetics.MaxFavorites then
			table.insert(favs, id)
		end
	end
	data.cosmetics.favorites = favs
	local variants = {}
	for id, v in data.cosmetics.colorVariants or {} do
		if seen[id] and type(v) == "string" and table.find(cfg.Retales.ColorVariants, v) then
			variants[id] = v
		end
	end
	data.cosmetics.colorVariants = variants
	local showcase = {}
	for _, id in data.cosmetics.showcase or {} do
		if seen[id] and #showcase < cfg.Cosmetics.Showcase then
			table.insert(showcase, id)
		end
	end
	data.cosmetics.showcase = showcase
	if type(data.cosmetics.mold) ~= "string" or not cfg.Molds.List[data.cosmetics.mold] then
		data.cosmetics.mold = cfg.Molds.Default -- molde retirado o dato corrupto → el clásico
		changed = true
	end

	-- Técnicas
	for _, t in cfg.Mastery.Techniques do
		local rec = data.techniques[t]
		if type(rec) ~= "table" then
			data.techniques[t] = { uses = 0, usesRanked = 0, tier = "" }
		end
	end

	-- Liga
	if table.find(cfg.League.Divisions, data.league.division) == nil then
		data.league.division = cfg.League.Divisions[1]
		data.league.sub = 1
		changed = true
	end

	-- Títulos e insignias: solo lo ganado; como máximo 3 insignias mostradas.
	if data.titles.equipped and not table.find(data.titles.owned, data.titles.equipped) then
		data.titles.equipped = nil
	end
	local shown = {}
	for _, id in data.badges.shown do
		if table.find(data.badges.owned, id) and #shown < cfg.Cosmetics.ProfileBadges then
			table.insert(shown, id)
		end
	end
	data.badges.shown = shown

	-- Retos (≤ 7)
	while #data.challenges.reserve > cfg.Challenges.ReserveMax do
		table.remove(data.challenges.reserve)
	end

	-- Ajustes: solo claves conocidas y valores válidos.
	local settings = PlayerSchema.defaultSettings(cfg)
	for key, value in data.settings do
		local clean, ok = PlayerSchema.sanitizeSetting(key, value, cfg)
		if ok then
			settings[key] = clean
		end
	end
	data.settings = settings

	-- Listas acotadas
	while #data.history > cfg.Persistence.HistorySize do
		table.remove(data.history, 1)
	end
	while #data.commentaryHeard > cfg.Commentary.HeardHistory do
		table.remove(data.commentaryHeard, 1)
	end

	return data, changed
end

-- Vista saneada para el cliente (sin MMR oculto ni incertidumbre) — DOC 04 §4.12 «MMR oculto».
function PlayerSchema.clientView(data)
	local L = data.league
	return {
		level = data.level,
		xp = data.xp,
		veteranStitches = data.veteranStitches,
		retales = data.retales,
		stats = deepCopy(data.stats),
		techniques = deepCopy(data.techniques),
		yard = deepCopy(data.yard or {}),
		unlocks = deepCopy(data.unlocks or { announced = {} }),
		league = {
			season = L.season,
			division = L.division,
			sub = L.sub,
			pl = L.pl,
			placementLeft = L.placementLeft,
			maxTier = L.maxTier,
			protection = L.protection,
			rankedMatches = L.rankedMatches,
		},
		club = deepCopy(data.club),
		cosmetics = deepCopy(data.cosmetics),
		titles = deepCopy(data.titles),
		badges = deepCopy(data.badges),
		pass = deepCopy(data.pass),
		challenges = deepCopy(data.challenges),
		settings = deepCopy(data.settings),
		tutorial = { completed = data.tutorial.completed },
		history = deepCopy(data.history),
		commentaryHeard = deepCopy(data.commentaryHeard),
		achievements = deepCopy(data.achievements),
		clubBanners = deepCopy(data.clubBanners),
		shop = { credits = deepCopy(data.shop.credits) },
		rankedBanUntil = data.moderation.rankedBanUntil,
	}
end

return PlayerSchema
