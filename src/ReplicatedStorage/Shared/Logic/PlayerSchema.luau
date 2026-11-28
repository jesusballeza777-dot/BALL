--[[
	PlayerSchema — esquema persistente del jugador (DOC 06 §6.5) y migraciones.

	Jugador v1: {schemaVersion, level, xp, stats, techniques, league{division,points,mmr,season},
	             clubId, settings, cosmetics}
	Campos aditivos (compatibles hacia atrás, ver docs/TRAZABILIDAD.md):
	  wallet{retal, credits}, pass{season, premium, xp, claimed}, receipts[], ranked{abandons, lockUntil},
	  onboarding{tutorialDone, steps}, achievements{}, badges{owned, shown}, commentaryRecent[], meta{}.
]]

local Catalog = require(script.Parent.Parent.CatalogDefinitions)
local CosmeticRules = require(script.Parent.CosmeticRules)

local PlayerSchema = {}

PlayerSchema.VERSION = 1

local DEFAULT_SETTINGS = {
	language = "auto", -- "auto" | "es" | "en" | "pt"
	camera = "alta", -- "alta" | "lateral" (DOC 05)
	uiScale = 1.0, -- 0,8–1,4 (DOC 05)
	highLegibility = false, -- modo de alta legibilidad (DOC 05)
	toggleHands = false, -- alternar en lugar de mantener (DOC 05)
	autoGrab = false, -- agarre automático en móvil (DOC 05)
	subtitles = true,
	audioCues = true,
	volume = 0.8,
	musicVolume = 0.5,
}
PlayerSchema.DefaultSettings = DEFAULT_SETTINGS

local STAT_KEYS = {
	"matches",
	"wins",
	"losses",
	"draws",
	"goals",
	"trapogoles",
	"ownGoals",
	"tackles",
	"passes",
	"catapults",
	"fouls",
	"rescues",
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

function PlayerSchema.default(cfg)
	local stats = {}
	for _, k in STAT_KEYS do
		stats[k] = 0
	end
	local techniques = {}
	for _, t in cfg.Mastery.Techniques do
		techniques[t] = { uses = 0, ranked = 0, tier = "" }
	end
	local owned = Catalog.starterItems()
	return {
		schemaVersion = PlayerSchema.VERSION,
		level = 1,
		xp = 0,
		stats = stats,
		techniques = techniques,
		league = {
			division = cfg.League.Divisions[1],
			points = 0,
			mmr = cfg.League.StartMMR,
			season = 0,
			protection = 0,
		},
		clubId = nil,
		settings = deepCopy(DEFAULT_SETTINGS),
		cosmetics = {
			owned = owned,
			equipped = CosmeticRules.sanitizeEquipped(owned, Catalog.DefaultEquipped, cfg.Cosmetics.MaxAccessories),
			outfits = {},
			favorites = {},
		},
		-- Campos aditivos
		wallet = { retal = 0, credits = {} },
		pass = { season = cfg.Pass.Season, premium = false, xp = 0, claimed = {} },
		receipts = {},
		ranked = { abandons = {}, lockUntil = 0 },
		onboarding = { tutorialDone = false, steps = {} },
		achievements = {},
		badges = { owned = {}, shown = {} },
		commentaryRecent = {},
		meta = { created = 0, lastLogin = 0, captainSince = 0, adProgress = 0 },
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

-- Migra y repara cualquier versión anterior o dato corrupto a la versión actual.
function PlayerSchema.migrate(data, cfg)
	if type(data) ~= "table" then
		return PlayerSchema.default(cfg), true
	end
	local changed = false
	local defaults = PlayerSchema.default(cfg)
	local version = tonumber(data.schemaVersion) or 0
	if version < 1 then
		-- v0 (prototipos internos) → v1
		data.schemaVersion = 1
		changed = true
	end
	fillMissing(data, defaults)

	-- Tipos básicos
	data.level = math.clamp(math.floor(tonumber(data.level) or 1), 1, cfg.Progression.MaxLevel)
	data.xp = math.max(0, tonumber(data.xp) or 0)

	-- Asegurar objetos iniciales (DOC 12: "Inicial") y limpiar objetos que ya no existen.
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
	data.cosmetics.equipped = CosmeticRules.sanitizeEquipped(owned, data.cosmetics.equipped or {}, cfg.Cosmetics.MaxAccessories)

	-- Conjuntos (máx. 6) y favoritos
	local outfits = {}
	for i = 1, cfg.Cosmetics.Outfits do
		local o = data.cosmetics.outfits[i]
		if type(o) == "table" and type(o.equipped) == "table" then
			outfits[i] = { name = tostring(o.name or ("Conjunto " .. i)):sub(1, 24), equipped = CosmeticRules.sanitizeEquipped(owned, o.equipped, cfg.Cosmetics.MaxAccessories) }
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

	-- Técnicas
	for _, t in cfg.Mastery.Techniques do
		local rec = data.techniques[t]
		if type(rec) ~= "table" then
			data.techniques[t] = { uses = 0, ranked = 0, tier = "" }
		end
	end

	-- Liga
	local validDivision = table.find(cfg.League.Divisions, data.league.division) ~= nil
	if not validDivision then
		data.league.division = cfg.League.Divisions[1]
		changed = true
	end

	-- Ajustes acotados (DOC 05: UI 80–140 %)
	data.settings.uiScale = math.clamp(tonumber(data.settings.uiScale) or 1, cfg.UI.ScaleMin, cfg.UI.ScaleMax)

	-- Recibos: solo los últimos 200 (la idempotencia global está en PurchaseHistory).
	while #data.receipts > 200 do
		table.remove(data.receipts, 1)
	end
	while #data.commentaryRecent > 60 do
		table.remove(data.commentaryRecent, 1)
	end

	return data, changed
end

-- Vista saneada para el cliente (sin MMR oculto, sin recibos) — DOC 04 §4.5 "MMR oculto".
function PlayerSchema.clientView(data)
	return {
		level = data.level,
		xp = data.xp,
		stats = deepCopy(data.stats),
		techniques = deepCopy(data.techniques),
		league = {
			division = data.league.division,
			points = data.league.points,
			season = data.league.season,
			protection = data.league.protection,
		},
		clubId = data.clubId,
		settings = deepCopy(data.settings),
		cosmetics = deepCopy(data.cosmetics),
		wallet = { retal = data.wallet.retal, credits = deepCopy(data.wallet.credits) },
		pass = deepCopy(data.pass),
		onboarding = { tutorialDone = data.onboarding.tutorialDone },
		achievements = deepCopy(data.achievements),
		badges = deepCopy(data.badges),
		rankedLockUntil = data.ranked.lockUntil,
	}
end

return PlayerSchema
