--[[
	League — clasificaciones de la liga individual y de clubes (DOC 04 §4.5).
	La lógica de puntos vive en Shared/Logic/LeagueLogic (aplicada en Rewards).
	Aquí se publica la clasificación (OrderedDataStore) con caché de 60 s.
]]

local DataStoreService = game:GetService("DataStoreService")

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
		return c.Requests.ok({
			division = d.league.division,
			points = d.league.points,
			protection = d.league.protection,
			season = LeagueLogic.seasonIndex(os.time(), Config),
			seasonWeeks = Config.League.SeasonWeeks,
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

local function score(d): number
	return LeagueLogic.divisionIndex(Config, d.league.division) * 1000 + d.league.points
end

function League.publish(player: Player)
	local d = ctx.PlayerData.get(player)
	if not d then
		return
	end
	pcall(function()
		local season = LeagueLogic.seasonIndex(os.time(), Config)
		local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_League_S" .. season)
		ods:SetAsync(tostring(player.UserId), score(d))
	end)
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
			local div = Config.League.Divisions[math.clamp(v // 1000, 1, #Config.League.Divisions)]
			table.insert(out, { rank = i, userId = tonumber(entry.key), division = div, points = v % 1000 })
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
		local ods = DataStoreService:GetOrderedDataStore("TRAPOBALL_ClubLeague_J" .. j)
		local page = ods:GetSortedAsync(false, 10):GetCurrentPage()
		local out = {}
		for i, entry in page do
			table.insert(out, { rank = i, clubId = entry.key, points = entry.value / 10 })
		end
		cacheClubs.data = out
	end)
	return cacheClubs.data
end

return League
