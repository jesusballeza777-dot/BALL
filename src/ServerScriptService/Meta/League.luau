--[[
	League — clasificaciones de la liga individual y de clubes (DOC 04 §4.12; DOC 06 §6.6 LeagueService; DOC 05 P-12).

	La lógica (MMR Elo, PL, subdivisiones, temporadas) vive en Shared/Logic/LeagueLogic y se aplica en Rewards.
	Aquí se publica la clasificación por temporada (OrderedDataStore, caché de 60 s): «dónde estás y qué te
	llevas, sin ansiedad». Si la clasificación no está disponible, se muestra la división propia del perfil.
	Seda: clasificación abierta, PL sin techo; el top 100 recibe insignia.
	Liga de clubes: jornada en MemoryStore (`club:week:{semana}`), lunes a domingo.
]]

local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local League = {}

local ctx, Config, LeagueLogic
local cacheTop = { t = 0, data = {} }
local cacheClubs = { t = 0, data = {} }

function League.init(c)
	ctx = c
	Config = c.Config
	LeagueLogic = require(c.Shared.Logic.LeagueLogic)
	c.Requests.register("leagueInfo", function(player)
		local d = ctx.PlayerData.get(player)
		if not d then
			return c.Requests.fail("sin_perfil")
		end
		local L = d.league
		local tier = LeagueLogic.tierOf(Config, L.division, L.sub)
		local _, _, label = LeagueLogic.fromTier(Config, tier)
		local _, _, maxLabel = LeagueLogic.fromTier(Config, L.maxTier or tier)
		return c.Requests.ok({
			division = L.division,
			sub = L.sub,
			label = label,
			visible = LeagueLogic.divisionVisible(L),
			placementLeft = L.placementLeft,
			pl = L.pl,
			protection = L.protection,
			maxLabel = maxLabel,
			season = LeagueLogic.seasonIndex(os.time(), Config),
			seasonWeeks = Config.League.SeasonWeeks,
			canRanked = LeagueLogic.canPlayRanked(d.level, d.stats.matches or 0, Config),
			rankedBanUntil = d.moderation.rankedBanUntil,
			top = League.top(),
			clubs = League.topClubs(),
			jornada = LeagueLogic.jornadaIndex(os.time(), Config),
		})
	end)
	c.Bus.on("MatchEnd", function(e)
		for player, s in e.summaries do
			if s.ranked then
				task.spawn(League.publish, player)
			end
		end
	end)
end

function League.publish(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d or not LeagueLogic.divisionVisible(d.league) then
		return
	end
	pcall(function()
		local season = LeagueLogic.seasonIndex(os.time(), Config)
		local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_League_S" .. season)
		ods:SetAsync(tostring(player.UserId), LeagueLogic.ladderScore(d.league, Config))
	end)
	-- Top 100 de Seda: insignia.
	if d.league.division == Config.League.Divisions[#Config.League.Divisions] then
		task.spawn(function()
			local ok, rank = pcall(function()
				local season = LeagueLogic.seasonIndex(os.time(), Config)
				local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_League_S" .. season)
				local pages = ods:GetSortedAsync(false, Config.League.SedaTopBadge)
				for i, entry in pages:GetCurrentPage() do
					if entry.key == tostring(player.UserId) then
						return i
					end
				end
				return nil
			end)
			if ok and rank then
				ctx.Rewards.unlockAchievement(player, "seda_top100")
			end
		end)
	end
end

function League.top()
	if os.clock() - cacheTop.t < 60 then
		return cacheTop.data
	end
	cacheTop.t = os.clock()
	pcall(function()
		local season = LeagueLogic.seasonIndex(os.time(), Config)
		local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_League_S" .. season)
		local page = ods:GetSortedAsync(false, 20):GetCurrentPage()
		local out = {}
		for i, entry in page do
			local v = entry.value
			local _, _, label = LeagueLogic.fromTier(Config, v // 1000)
			table.insert(out, { rank = i, userId = tonumber(entry.key), label = label, pl = v % 1000 })
		end
		cacheTop.data = out
	end)
	return cacheTop.data
end

function League.topClubs()
	if os.clock() - cacheClubs.t < 60 then
		return cacheClubs.data
	end
	cacheClubs.t = os.clock()
	pcall(function()
		local j = LeagueLogic.jornadaIndex(os.time(), Config)
		local map = MemoryStoreService:GetSortedMap("club:week:" .. j)
		local items = map:GetRangeAsync(Enum.SortDirection.Descending, 10)
		local out = {}
		for i, entry in items do
			local v = entry.value
			table.insert(out, {
				rank = i,
				clubId = entry.key,
				name = ctx.Club.nameOf(entry.key),
				points = ctx.Club.weekPoints(v.c or 0, v.r or 0),
			})
		end
		cacheClubs.data = out
	end)
	return cacheClubs.data
end

return League
