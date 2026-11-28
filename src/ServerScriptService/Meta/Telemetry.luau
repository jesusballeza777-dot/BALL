--[[
	Telemetry — analítica (DOC 08 Eventos; DOC 10 DoD "tiene telemetría").

	Entrada y primeras acciones: session_start, tutorial_step, first_grab, first_tackle, first_pass,
	                             first_catapult, first_goal, match_end, second_match_start
	Social: club_join, club_invite_sent · Progresión: technique_tier
	Economía: purchase, rewarded_ad · Clips: capture_shared
	Técnica: misprediction_rate, server_hb
	Se envían con AnalyticsService (eventos personalizados y embudo de onboarding).
]]

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Telemetry = {}

local ctx, Config
local buffer: { any } = {}

function Telemetry.init(c)
	ctx = c
	Config = c.Config
end

local function log(player: Player?, name: string, fields: { [string]: any }?)
	table.insert(buffer, { t = os.time(), user = player and player.UserId or 0, name = name, fields = fields })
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
		end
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

	Players.PlayerAdded:Connect(function(p)
		Telemetry.event(p, "session_start", { place = workspace:GetAttribute("TB_PlaceRole") })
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
				warn(string.format("[TRAPOBALL] heartbeat %.1f < %d (DOC 09: alerta de lag)", hb, Config.Net.TargetHeartbeat))
			end
			local any = Players:GetPlayers()[1]
			if any then
				Telemetry.event(any, "server_hb", { hb = math.floor(hb) }, hb)
			end
		end
	end)
end

return Telemetry
