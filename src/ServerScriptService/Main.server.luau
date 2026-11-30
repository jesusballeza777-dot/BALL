--[[
	TRAPOBALL — arranque del servidor.

	Estructura (DOC 10): ServerScriptService/{Match, Physics, Meta}
	Orden de implementación respetado: Config → Body + Input → Grab → Ball → Tackle →
	MatchState + Rules → Catapult → Bots → Matchmaking → PlayerData → Cosmetics →
	Club + League → Shop → Arte.
]]

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

print(
	string.format(
		"[TRAPOBALL] Config %s · autoridad %s · lugar %s",
		Config.VERSION,
		Config.Net.AuthorityOption,
		tostring(Workspace:GetAttribute("TB_PlaceRole"))
	)
)

Net.setupServer()
Workspace.Gravity = Config.Physics.Gravity

---------------------------------------------------------------------------
-- Grupos de colisión
---------------------------------------------------------------------------
local GROUPS = { "TB_Character", "TB_Fallen", "TB_Ball", "TB_BallHeld", "TB_Floor", "TB_Structure", "TB_Boundary" }
for _, g in GROUPS do
	if not PhysicsService:IsCollisionGroupRegistered(g) then
		PhysicsService:RegisterCollisionGroup(g)
	end
end
local function collide(a: string, b: string, yes: boolean)
	PhysicsService:CollisionGroupSetCollidable(a, b, yes)
end
-- Balón llevado: solo choca con estructuras y límites (no con el suelo ni con los cuerpos).
for _, g in { "TB_Character", "TB_Fallen", "TB_Ball", "TB_BallHeld", "TB_Floor", "Default" } do
	collide("TB_BallHeld", g, false)
end
collide("TB_BallHeld", "TB_Structure", true)
collide("TB_BallHeld", "TB_Boundary", true)
-- El caído pierde colisión con el balón tras 1 s (DOC 04 §4.3).
collide("TB_Fallen", "TB_Ball", false)

---------------------------------------------------------------------------
-- Módulos
---------------------------------------------------------------------------
local Physics = ServerScriptService:WaitForChild("Physics")
local Match = ServerScriptService:WaitForChild("Match")
local Meta = ServerScriptService:WaitForChild("Meta")

local ctx: { [string]: any } = { Config = Config, Net = Net, Shared = Shared }

local ORDER = {
	{ "Requests", Meta.Requests },
	{ "Bus", Physics.Bus },
	{ "BlanditoRig", Shared.BlanditoRig },
	{ "Actors", Physics.Actors },
	{ "Ownership", Physics.Ownership },
	{ "Intents", Physics.Intents },
	{ "Body", Physics.Body },
	{ "Ball", Physics.Ball },
	{ "Grab", Physics.Grab },
	{ "Tackle", Physics.Tackle },
	{ "Catapult", Physics.Catapult },
	{ "Throw", Physics.Throw },
	{ "Chain", Physics.Chain },
	{ "Techniques", Physics.Techniques },
	{ "Abilities", Physics.Abilities },
	{ "Simulation", Physics.Simulation },
	{ "Telemetry", Meta.Telemetry },
	{ "PlayerData", Meta.PlayerData },
	{ "Cosmetics", Meta.Cosmetics },
	{ "LiveOps", Meta.LiveOps },
	{ "Alerts", Meta.Alerts },
	{ "Rewards", Meta.Rewards },
	{ "Club", Meta.Club },
	{ "League", Meta.League },
	{ "Shop", Meta.Shop },
	{ "Matchmaking", Meta.Matchmaking },
	{ "Tournament", Meta.Tournament },
	{ "TrainingYard", Meta.TrainingYard },
	{ "Lobby", Meta.Lobby },
	{ "ArenaBuilder", Match.ArenaBuilder },
	{ "FeedbackRelay", Match.FeedbackRelay },
	{ "Match", Match.Match },
	{ "MatchService", Match.MatchService },
	{ "Bots", Match.Bots },
	{ "Tutorial", Match.Tutorial },
}

for _, entry in ORDER do
	ctx[entry[1]] = require(entry[2])
end
for _, entry in ORDER do
	local mod = ctx[entry[1]]
	if type(mod) == "table" and type(mod.init) == "function" then
		mod.init(ctx)
	end
end
for _, name in
	{ "LiveOps", "Alerts", "Lobby", "PlayerData", "Telemetry", "MatchService", "Matchmaking", "Club", "Tournament" }
do
	local mod = ctx[name]
	if mod.start then
		mod.start()
	end
end
ctx.Simulation.start()

---------------------------------------------------------------------------
-- Flujo de jugador
---------------------------------------------------------------------------
local role = Workspace:GetAttribute("TB_PlaceRole") or "All"

local function onPlayerAdded(player: Player)
	local data = ctx.PlayerData.load(player)
	if not data or not player.Parent then
		return
	end
	if role == "Match" then
		return -- Matchmaking (lugar Partido) crea el partido con la plantilla recibida
	end
	if ctx.MatchService.tryRejoin(player) then
		return
	end
	local skip = RunService:IsStudio() and Config.Dev.StudioSkipTutorial
	if not data.onboarding.tutorialDone and not skip then
		ctx.Tutorial.start(player)
	else
		ctx.Lobby.createPlayerActor(player)
	end
end

Players.PlayerAdded:Connect(function(p)
	task.spawn(onPlayerAdded, p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	local a = ctx.Actors.fromPlayer(player)
	if a and not a.match then
		ctx.Actors.remove(a)
	end
end)

-- Vigilante: nadie se queda fuera del mundo.
task.spawn(function()
	while true do
		task.wait(1)
		for _, a in table.clone(ctx.Actors.all()) do
			if a.removed then
				continue
			end
			local root = a.root
			local broken = not a.model.Parent or not root.Parent
			if not broken and root.Position.Y > -60 then
				continue
			end
			if a.player and a.player.Parent then
				if a.match and not broken then
					local lp = ctx.ArenaBuilder.spawnLocal(a.team or "A", a.position or "Corredor", 1)
					ctx.Actors.teleport(a, CFrame.new(a.match:world(lp)))
				elseif not broken then
					ctx.Lobby.respawn(a.player)
				else
					ctx.Actors.remove(a)
					if not a.match then
						ctx.Lobby.createPlayerActor(a.player)
					end
				end
			elseif not broken and a.match then
				local lp = ctx.ArenaBuilder.spawnLocal(a.team or "A", a.position or "Corredor", 1)
				ctx.Actors.teleport(a, CFrame.new(a.match:world(lp)))
			end
		end
	end
end)

print("[TRAPOBALL] Servidor listo")
