--[[
	PlayerData — persistencia del jugador (DOC 06 §6.5).

	Jugador v1: {schemaVersion, level, xp, stats, techniques, league{division,points,mmr,season},
	             clubId, settings, cosmetics} (+ campos aditivos documentados en PlayerSchema).
	Escritura: UpdateAsync con reintentos y bloqueo de sesión (un servidor a la vez).
	En Studio sin acceso a la API o con fallos persistentes se usa memoria (sin perder la partida).
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local PlayerData = {}

local ctx, Config, PlayerSchema, CommentaryDirector, Signal
local store
local memoryMode = false
local profiles: { [Player]: any } = {}
local pushQueued: { [Player]: boolean } = {}
local LOCK_TTL = 300

function PlayerData.init(c)
	ctx = c
	Config = c.Config
	PlayerSchema = require(c.Shared.Logic.PlayerSchema)
	CommentaryDirector = require(c.Shared.Logic.CommentaryDirector)
	Signal = require(c.Shared.Util.Signal)
	PlayerData.Loaded = Signal.new()
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("TRAPOBALL_Player_v1")
	end)
	if ok then
		store = ds
	else
		memoryMode = true
		warn("[PlayerData] DataStore no disponible: modo memoria")
	end

	-- Ajustes de accesibilidad y preferencias (DOC 05). Solo claves y valores conocidos.
	local VALID = {
		language = { auto = true, es = true, en = true, pt = true },
		camera = { alta = true, lateral = true },
	}
	c.Requests.register("setSetting", function(player, key, value)
		local default = PlayerSchema.DefaultSettings[key]
		if default == nil then
			return c.Requests.fail("clave")
		end
		if VALID[key] then
			if not VALID[key][value] then
				return c.Requests.fail("valor")
			end
		elseif type(default) == "boolean" then
			if type(value) ~= "boolean" then
				return c.Requests.fail("valor")
			end
		elseif type(default) == "number" then
			if type(value) ~= "number" or value ~= value then
				return c.Requests.fail("valor")
			end
			if key == "uiScale" then
				value = math.clamp(value, Config.UI.ScaleMin, Config.UI.ScaleMax)
			else
				value = math.clamp(value, 0, 1)
			end
		end
		PlayerData.update(player, function(d)
			d.settings[key] = value
		end)
		return c.Requests.ok()
	end)
end

local function key(player: Player): string
	return "p_" .. player.UserId
end

local function retry(fn, attempts: number)
	local lastErr
	for i = 1, attempts do
		local ok, a, b = pcall(fn)
		if ok then
			return true, a, b
		end
		lastErr = a
		local msg = tostring(a)
		if string.find(msg, "publish") or string.find(msg, "API") or string.find(msg, "Studio") then
			break -- Studio sin acceso: no tiene sentido reintentar
		end
		task.wait(0.5 * 2 ^ (i - 1))
	end
	return false, lastErr
end

local function loadRaw(player: Player)
	if memoryMode or not store then
		return nil, true
	end
	local data = nil
	local acquired = false
	for attempt = 1, 4 do
		local force = attempt == 4 -- tras varios intentos, el bloqueo se considera huérfano
		local ok, result = retry(function()
			return store:UpdateAsync(key(player), function(old)
				old = old or {}
				local lock = old.lock
				if not force and lock and lock.jobId ~= game.JobId and os.time() - (lock.t or 0) < LOCK_TTL then
					return nil -- otro servidor tiene la sesión
				end
				old.lock = { jobId = game.JobId, t = os.time() }
				return old
			end)
		end, 3)
		if not ok then
			warn("[PlayerData] sin acceso a DataStore (" .. tostring(result) .. "): modo memoria")
			memoryMode = RunService:IsStudio() or memoryMode
			return nil, true
		end
		if result and result.lock and result.lock.jobId == game.JobId then
			data = result.data
			acquired = true
			break
		end
		task.wait(2 * attempt)
	end
	return data, not acquired
end

function PlayerData.load(player: Player)
	local raw, memory = loadRaw(player)
	if not player.Parent then
		return nil
	end
	local data = PlayerSchema.migrate(raw, Config)
	local t = os.time()
	if data.meta.created == 0 then
		data.meta.created = t
	end
	data.meta.lastLogin = t
	local profile = { data = data, memory = memory, dirty = true, lastSave = 0 }
	profiles[player] = profile
	PlayerData.push(player)
	PlayerData.Loaded:Fire(player, data)
	return data
end

function PlayerData.save(player: Player, release: boolean?)
	local profile = profiles[player]
	if not profile or profile.memory or memoryMode or not store then
		return true
	end
	local data = profile.data
	local ok = retry(function()
		return store:UpdateAsync(key(player), function(old)
			if old and old.lock and old.lock.jobId ~= game.JobId and os.time() - (old.lock.t or 0) < LOCK_TTL then
				return nil -- perdimos la sesión: no sobrescribir
			end
			return {
				data = data,
				lock = if release then nil else { jobId = game.JobId, t = os.time() },
			}
		end)
	end, 3)
	if ok then
		profile.dirty = false
		profile.lastSave = os.clock()
	end
	return ok
end

-- Guardado inmediato (lo usan las compras: no se concede sin guardar, QA-04).
function PlayerData.saveNow(player: Player): boolean
	return PlayerData.save(player, false)
end

function PlayerData.get(player: Player)
	local p = profiles[player]
	return p and p.data
end

function PlayerData.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function PlayerData.update(player: Player, fn: (any) -> ())
	local p = profiles[player]
	if not p then
		return false
	end
	fn(p.data)
	p.dirty = true
	PlayerData.push(player)
	return true
end

-- Espejo saneado al cliente (agrupa cambios en el mismo frame).
function PlayerData.push(player: Player)
	if pushQueued[player] then
		return
	end
	pushQueued[player] = true
	task.defer(function()
		pushQueued[player] = nil
		local p = profiles[player]
		if p and player.Parent then
			ctx.Net.get("Profile"):FireClient(player, PlayerSchema.clientView(p.data))
		end
	end)
end

function PlayerData.start()
	Players.PlayerRemoving:Connect(function(player)
		PlayerData.save(player, true)
		profiles[player] = nil
	end)
	game:BindToClose(function()
		for player in profiles do
			task.spawn(function()
				PlayerData.save(player, true)
			end)
		end
		task.wait(if RunService:IsStudio() then 1 else 5)
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for player, p in profiles do
				if p.dirty then
					task.spawn(PlayerData.save, player, false)
				end
			end
		end
	end)
end

---------------------------------------------------------------------------
-- Consultas usadas por otros sistemas
---------------------------------------------------------------------------
function PlayerData.mmrOf(player: Player): number
	local d = PlayerData.get(player)
	return if d then d.league.mmr else Config.League.StartMMR
end

function PlayerData.clubIdOf(player: Player): string?
	local d = PlayerData.get(player)
	return d and d.clubId
end

function PlayerData.preferredPosition(player: Player): string?
	local d = PlayerData.get(player)
	return d and d.settings.position
end

function PlayerData.setPreferredPosition(player: Player?, position: string)
	if player then
		PlayerData.update(player, function(d)
			d.settings.position = position
		end)
	end
end

function PlayerData.recentCommentary(player: Player): { string }
	local d = PlayerData.get(player)
	if not d then
		return {}
	end
	return CommentaryDirector.flattenHistory(d.commentaryRecent)
end

function PlayerData.pushCommentary(player: Player, used: { string })
	PlayerData.update(player, function(d)
		-- Se guardan los 2 partidos anteriores: con el actual suman 3 (DOC 03).
		d.commentaryRecent = CommentaryDirector.pushHistory(d.commentaryRecent, used, Config.Commentary.NoRepeatMatches - 1)
	end)
end

function PlayerData.recordAbandon(player: Player)
	local MatchmakingLogic = require(ctx.Shared.Logic.MatchmakingLogic)
	PlayerData.update(player, function(d)
		local list, lockUntil = MatchmakingLogic.registerAbandon(d.ranked.abandons, os.time())
		d.ranked.abandons = list
		if lockUntil > 0 then
			d.ranked.lockUntil = lockUntil
		end
	end)
	PlayerData.save(player, true)
end

-- Tarjeta de presentación (DOC 12 §12.6): título, 3 insignias y técnica favorita.
function PlayerData.profileCard(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return { title = "", badges = {}, favorite = "", level = 1 }
	end
	local fav, best = "", -1
	for tech, rec in d.techniques do
		if rec.uses > best then
			fav, best = tech, rec.uses
		end
	end
	local division = Config.League.DivisionLabels[d.league.division] or d.league.division
	return {
		title = division,
		level = d.level,
		badges = table.clone(d.badges.shown or {}),
		favorite = if best > 0 then fav else "",
		cosmetics = d.cosmetics.equipped,
	}
end

return PlayerData
