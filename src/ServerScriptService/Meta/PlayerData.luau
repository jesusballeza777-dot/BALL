--[[
	PlayerData — Perfil del jugador v1 (`player_{userId}`, DOC 06 §6.8, Vol. II; DOC 06 §6.6 PlayerDataService).

	Esquema y migraciones: Shared/Logic/PlayerSchema. Estrategia de guardado (§6.8):
	  · escrituras con actualización atómica (UpdateAsync) y reintentos con espera creciente;
	  · bloqueo de sesión: un perfil solo lo escribe el servidor que lo tiene abierto; caduca si muere;
	  · guardado al salir, al cerrar el servidor y cada 3 minutos; compras y resultados, al instante;
	  · si la carga falla, el jugador juega con un perfil temporal marcado «sin guardar» y nunca se
	    sobrescribe el perfil real con él (QA-42).
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local PlayerData = {}

local ctx, Config, PlayerSchema, CommentaryDirector, CommentaryLines, Signal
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
	CommentaryLines = require(c.Shared.Content.CommentaryLines)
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

	-- R-15 SettingsSave: solo claves del esquema del DOC 05 §5.10 y valores válidos.
	c.Requests.register("setSetting", function(player, key, value)
		local clean, valid = PlayerSchema.sanitizeSetting(key, value, Config)
		if not valid then
			return c.Requests.fail("valor")
		end
		PlayerData.update(player, function(d)
			d.settings[key] = clean
		end)
		ctx.Telemetry.event(player, "settings_changed", { setting = key })
		return c.Requests.ok()
	end, "SettingsSave")

	-- Historial de comentarios oídos (DOC 03 §3.8, DOC 06 §6.8): lo elige el cliente; el servidor solo guarda
	-- ids que existen en la biblioteca (máx. 12 por partido). [R-21 propuesto en DECISION_LOG]
	c.Requests.register("commentaryHeard", function(player, ids)
		if type(ids) ~= "table" or #ids > Config.Commentary.MaxPerMatch then
			return c.Requests.fail("datos")
		end
		local clean = {}
		for _, id in ids do
			if type(id) == "string" and CommentaryLines.Text[id] then
				table.insert(clean, id)
			end
		end
		PlayerData.update(player, function(d)
			d.commentaryHeard = CommentaryDirector.pushHeard(d.commentaryHeard, clean, Config.Commentary.HeardHistory)
		end)
		return c.Requests.ok()
	end, "CommentaryHeard")
end

local function key(player: Player): string
	return "player_" .. player.UserId -- DOC 06 §6.8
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
		task.wait(Config.Persistence.BackoffBase * 2 ^ (i - 1))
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
	if (data.createdAt or 0) == 0 then
		data.createdAt = t
	end
	data.lastSeenAt = t
	-- Perfil temporal «sin guardar» si la carga falló: nunca sobrescribe el real (QA-42).
	local profile = { data = data, memory = memory, dirty = true, lastSave = 0 }
	if memory and not RunService:IsStudio() then
		player:SetAttribute("ProfileUnsaved", true)
	end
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
	ctx.Alerts.count("datos", not ok) -- [Vol. III §14.4] errores del almacén de datos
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
			task.wait(Config.Persistence.AutosaveInterval) -- cada 3 minutos (§6.8)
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
	return d and d.club and d.club.clubId
end

function PlayerData.matchesOf(player: Player): number
	local d = PlayerData.get(player)
	return if d then d.stats.matches or 0 else 0
end

function PlayerData.preferredPosition(player: Player): string?
	local d = PlayerData.get(player)
	return d and d.meta.preferredPosition
end

function PlayerData.setPreferredPosition(player: Player?, position: string)
	if player then
		PlayerData.update(player, function(d)
			d.meta.preferredPosition = position
		end)
	end
end

function PlayerData.heardCommentary(player: Player): { string }
	local d = PlayerData.get(player)
	return if d then table.clone(d.commentaryHeard) else {}
end

-- Abandono en Ranked (DOC 06 §6.13): aviso; 3 en 24 h → 30 min sin Ranked; 6 en 7 días → 24 h.
function PlayerData.recordAbandon(player: Player)
	local MatchmakingLogic = require(ctx.Shared.Logic.MatchmakingLogic)
	local sanction = "aviso"
	PlayerData.update(player, function(d)
		local list, lockUntil, s2 = MatchmakingLogic.registerAbandon(d.moderation.abandons, os.time(), Config)
		d.moderation.abandons = list
		sanction = s2
		if lockUntil > 0 then
			d.moderation.rankedBanUntil = math.max(d.moderation.rankedBanUntil or 0, lockUntil)
		end
	end)
	PlayerData.save(player, false)
	if player.Parent then
		ctx.Requests.notify(player, "notice", { key = "sancion_abandono_" .. sanction })
	end
end

-- Movimiento imposible repetido (DOC 06 §6.13): 7 días sin Ranked y revisión.
function PlayerData.recordMovementBan(player: Player)
	PlayerData.update(player, function(d)
		d.moderation.movementStrikes = (d.moderation.movementStrikes or 0) + 1
		d.moderation.rankedBanUntil = math.max(
			d.moderation.rankedBanUntil or 0,
			os.time() + Config.Sanctions.ImpossibleMovement.rankedBanDays * 86400
		)
	end)
end

--[[
	Tarjeta de jugador (DOC 12 §12.17): Blandito en su pose, nombre y título elegido, división máxima de la
	temporada y club, tres insignias, técnica favorita (la más usada) y su nivel, vitrina de 6 y apariencia de
	campeón (marco dorado y entrada con focos durante una semana). Otros jugadores nunca ven datos de compra.
]]
function PlayerData.profileCard(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return { title = "", badges = {}, favorite = "", level = 1 }
	end
	local LeagueLogic = require(ctx.Shared.Logic.LeagueLogic)
	local fav, best = "", -1
	for tech, rec in d.techniques do
		if rec.uses > best then
			fav, best = tech, rec.uses
		end
	end
	local _, _, maxLabel = LeagueLogic.fromTier(Config, d.league.maxTier or 1)
	return {
		title = d.titles.equipped,
		level = d.level,
		veteranStitches = d.veteranStitches,
		maxDivision = maxLabel,
		clubId = d.club and d.club.clubId,
		clubName = if d.club then ctx.Club.nameOf(d.club.clubId) else nil,
		badges = table.clone(d.badges.shown or {}),
		favorite = if best > 0 then fav else "",
		favoriteTier = if best > 0 then d.techniques[fav].tier else "",
		showcase = table.clone(d.cosmetics.showcase or {}),
		champion = (d.meta.championUntil or 0) > os.time(),
		cosmetics = d.cosmetics.equipped,
	}
end

return PlayerData
