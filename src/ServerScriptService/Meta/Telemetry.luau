--[[
	Telemetry — catálogo de eventos de analítica (DOC 08 §8.6, Vol. II; DOC 06 §6.6 AnalyticsService).

	Todos los eventos llevan: identificador de sesión, plataforma, versión de Config, grupo de experimento y,
	si procede, identificador de partido. Ninguno lleva datos personales. Cada evento se emite una vez (US-34).
	session_start · tutorial_step · tutorial_complete/tutorial_skip · first_grab · first_two_hand_grab ·
	first_tackle/first_pass/first_catapult/first_goal · first_trapogol · match_start/match_end ·
	second_match_start · rematch_vote · technique_used/technique_tier · fall · gesture_used · foul_called ·
	queue_join/queue_match_found/queue_cancel · club_create/club_join/club_invite_sent ·
	shop_view/item_try_on/purchase · outfit_saved · pass_level/reward_claimed · rewarded_ad ·
	replay_viewed/capture_saved/capture_shared · settings_changed · misprediction_rate · server_hb/client_fps.
	Se envían con AnalyticsService (eventos personalizados y embudo de onboarding).
]]

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Telemetry = {}

local ctx, Config, ChallengeLogic
local buffer: { any } = {}
local sessions: { [Player]: { id: string, platform: string } } = {}

function Telemetry.init(c)
	ctx = c
	Config = c.Config
	ChallengeLogic = require(c.Shared.Logic.ChallengeLogic)
	-- El cliente informa de su plataforma al empezar (para el campo común «plataforma»).
	c.Requests.register("hello", function(player, platform)
		local s = sessions[player]
		if s and type(platform) == "string" and #platform <= 16 then
			s.platform = platform
		end
		return c.Requests.ok({ session = s and s.id })
	end)
	-- client_fps cada minuto (DOC 08 §8.6) y repeticiones/capturas (R-19, solo analítica).
	c.Requests.register("clientStats", function(player, fps, tier)
		if type(fps) == "number" and fps == fps then
			Telemetry.event(player, "client_fps", {
				fps = math.floor(math.clamp(fps, 0, 240)),
				tier = if type(tier) == "string" then string.sub(tier, 1, 16) else "?",
			})
		end
		return c.Requests.ok()
	end, "CaptureShared")
	c.Requests.register("captureEvent", function(player, kind, highlightId, score)
		if kind == "replay_viewed" or kind == "capture_saved" or kind == "capture_shared" then
			Telemetry.event(
				player,
				kind,
				{ highlightId = tostring(highlightId):sub(1, 40), score = tonumber(score) or 0 }
			)
		end
		return c.Requests.ok()
	end, "CaptureShared")
end

-- Grupo de experimento estable por jugador (50/50, DOC 08 §8.3 C4) para los experimentos activos.
function Telemetry.experimentGroup(player: Player): string
	local parts = {}
	for key, exp in Config.Experiments do
		if exp.active then
			local idx = ChallengeLogic.hash(tostring(player.UserId) .. ":" .. key) % #exp.variants + 1
			table.insert(parts, key .. "=" .. exp.variants[idx])
		end
	end
	table.sort(parts)
	return if #parts > 0 then table.concat(parts, ",") else "control"
end

-- Campos comunes de todos los eventos (§8.6).
local function common(player: Player?)
	if not player then
		return { config = Config.VERSION }
	end
	local s = sessions[player]
	local actor = ctx.Actors and ctx.Actors.fromPlayer(player)
	return {
		session = s and s.id or "",
		platform = s and s.platform or "?",
		config = Config.VERSION,
		experiment = Telemetry.experimentGroup(player),
		match = if actor and actor.match then actor.match.id else nil,
	}
end

local function log(player: Player?, name: string, fields: { [string]: any }?)
	table.insert(buffer, { t = os.time(), name = name, fields = fields, common = common(player) })
	if #buffer > 500 then
		table.remove(buffer, 1)
	end
	if Config.Telemetry.DebugPrint then
		print("[telemetría]", name, player and player.Name or "-", fields)
	end
end

function Telemetry.event(player: Player?, name: string, fields: { [string]: any }?, value: number?)
	log(player, name, fields)
	if not player then
		return
	end
	pcall(function()
		local custom = nil
		if fields then
			custom = {}
			local i = 0
			for k, v in fields do
				i += 1
				if i > 3 then
					break -- AnalyticsService admite hasta 3 campos personalizados
				end
				custom[Enum.AnalyticsCustomFieldKeys["CustomField0" .. i]] = tostring(k) .. "=" .. tostring(v)
			end
		end
		AnalyticsService:LogCustomEvent(player, name, value or 1, custom)
	end)
end

-- Primera vez que ocurre algo (persistido en el perfil).
function Telemetry.first(player: Player, name: string, fields: any?)
	local done = false
	ctx.PlayerData.update(player, function(d)
		d.meta.firsts = d.meta.firsts or {}
		if d.meta.firsts[name] then
			done = true
		else
			d.meta.firsts[name] = os.time()
		end
	end)
	if not done then
		Telemetry.event(player, name, fields)
	end
end

function Telemetry.tutorialStep(player: Player, index: number, stepName: string)
	log(player, "tutorial_step", { step = index, name = stepName })
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, index, stepName)
	end)
end

function Telemetry.recent(): { any }
	return buffer
end

function Telemetry.start()
	local Bus = ctx.Bus
	local function playerOf(actor)
		return actor and actor.player
	end
	Bus.on("Grab", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.first(p, "first_grab", { kind = e.kind })
		end
	end)
	Bus.on("TackleStart", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.first(p, "first_tackle", { kind = e.kind })
		end
	end)
	Bus.on("Tackle", function(e)
		local p = playerOf(e.actor)
		if p and e.kind == "Empujon" then
			Telemetry.first(p, "first_tackle", { kind = e.kind })
		end
	end)
	Bus.on("Pass", function(e)
		local p = playerOf(e.from)
		if p then
			Telemetry.first(p, "first_pass", { kind = e.kind })
		end
	end)
	Bus.on("CatapultLaunch", function(e)
		local p = playerOf(e.launcher)
		if p then
			Telemetry.first(p, "first_catapult", { role = "lanzador" })
		end
		local q = playerOf(e.projectile)
		if q then
			Telemetry.first(q, "first_catapult", { role = "proyectil" })
		end
	end)
	Bus.on("Goal", function(e)
		local p = playerOf(e.scorer)
		if p and not e.ownGoal then
			Telemetry.first(p, "first_goal", { trapogol = e.trapogol })
			if e.trapogol then
				Telemetry.first(p, "first_trapogol", {})
			end
		end
	end)
	-- Primera vez con las dos manos ocupadas (H-05).
	Bus.on("Grab", function(e)
		local a = e.actor
		local p = playerOf(a)
		if p and a.hands.L.state == "Sujetando" and a.hands.R.state == "Sujetando" then
			Telemetry.first(p, "first_two_hand_grab", { combo = ctx.Grab.comboOf(a) })
		end
	end)
	Bus.on("Technique", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.event(p, "technique_used", { technique = e.technique })
		end
	end)
	Bus.on("Fall", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.event(p, "fall", { cause = e.reason or "?" })
		end
	end)
	Bus.on("GetUp", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.event(p, "fall_ground", { seconds = math.floor((e.downFor or 0) * 10) / 10 })
		end
	end)
	Bus.on("Gesture", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.event(p, "gesture_used", { gesture = e.name })
		end
	end)
	Bus.on("Foul", function(e)
		local p = playerOf(e.actor)
		if p then
			Telemetry.event(p, "foul_called", { kind = e.kind })
		end
	end)
	Bus.on("RematchVote", function(e)
		Telemetry.event(e.player, "rematch_vote", { accepted = e.accepted })
	end)
	Bus.on("MatchStart", function(e)
		for _, p in e.match:humans() do
			Telemetry.event(p, "match_start", { mode = e.match.mode, stadium = e.match.stadium })
			local d = ctx.PlayerData.get(p)
			if d and d.stats.matches == 1 then
				Telemetry.event(p, "second_match_start", { mode = e.match.mode })
			end
		end
	end)
	Bus.on("MatchEnd", function(e)
		for p, s in e.summaries do
			Telemetry.event(p, "match_end", { mode = s.mode, outcome = s.outcome, stadium = s.stadium })
		end
	end)

	local HttpService = game:GetService("HttpService")
	local function onAdded(p: Player)
		sessions[p] = { id = string.sub(HttpService:GenerateGUID(false), 1, 8), platform = "?" }
		local origin = "organico"
		local ok, joinData = pcall(function()
			return p:GetJoinData()
		end)
		if ok and joinData and joinData.LaunchData and joinData.LaunchData ~= "" then
			origin = "enlace"
		end
		local d = ctx.PlayerData.get(p)
		Telemetry.event(p, "session_start", { firstTime = d == nil or (d.stats.matches or 0) == 0, origin = origin })
	end
	Players.PlayerAdded:Connect(onAdded)
	Players.PlayerRemoving:Connect(function(p)
		sessions[p] = nil
	end)

	-- Técnica: heartbeat y correcciones por minuto (DOC 06 §6.4; DOC 09 alerta "Heartbeat < 59").
	task.spawn(function()
		while true do
			task.wait(Config.Telemetry.HeartbeatInterval)
			local hb = ctx.Simulation.heartbeat()
			local corrections = ctx.Body.takeCorrections()
			local minutes = Config.Telemetry.HeartbeatInterval / 60
			log(nil, "server_hb", { hb = math.floor(hb * 10) / 10, players = #Players:GetPlayers() })
			log(nil, "misprediction_rate", { perMinute = corrections / minutes })
			if hb < Config.Net.TargetHeartbeat then
				warn(
					string.format(
						"[TRAPOBALL] heartbeat %.1f < %d (DOC 09: alerta de lag)",
						hb,
						Config.Net.TargetHeartbeat
					)
				)
			end
			local any = Players:GetPlayers()[1]
			if any then
				Telemetry.event(any, "server_hb", { hb = math.floor(hb) }, hb)
			end
		end
	end)
end

return Telemetry
