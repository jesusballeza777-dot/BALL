-- Inspecciona un .rbxlx construido y verifica la estructura del DOC 10.
-- Uso: lune run scripts/inspect_place.luau build/TRAPOBALL.rbxlx
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local path = process.args[1] or "build/TRAPOBALL.rbxlx"
local game = roblox.deserializePlace(fs.readFile(path))
local failures = 0
local function check(cond, msg)
	print((if cond then "  ✓ " else "  ✗ ") .. msg)
	if not cond then
		failures += 1
	end
end
local function find(root, pathStr)
	local node = root
	for name in string.gmatch(pathStr, "[^/]+") do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local SP = game:GetService("StarterPlayer")
print("Lugar: " .. path)
check(SSS:FindFirstChild("Main") and SSS.Main.ClassName == "Script", "ServerScriptService/Main es Script")
for _, f in { "Match", "Physics", "Meta" } do
	check(SSS:FindFirstChild(f) ~= nil, "ServerScriptService/" .. f)
end
for _, m in { "Config", "Types", "CatalogDefinitions" } do
	local inst = find(RS, "Shared/" .. m)
	check(inst ~= nil and inst.ClassName == "ModuleScript", "ReplicatedStorage/Shared/" .. m .. " (ModuleScript)")
end
local SPS = SP:FindFirstChild("StarterPlayerScripts")
check(SPS ~= nil, "StarterPlayer/StarterPlayerScripts")
for _, f in { "Input", "Camera", "UI", "RagdollVisual", "CosmeticRenderer", "Audio" } do
	check(SPS and SPS:FindFirstChild(f) ~= nil, "StarterPlayerScripts/" .. f)
end
check(
	SPS and SPS:FindFirstChild("Main") and SPS.Main.ClassName == "LocalScript",
	"StarterPlayerScripts/Main es LocalScript"
)
check(game:GetService("Players").CharacterAutoLoads == false, "Players.CharacterAutoLoads = false (Blanditos propios)")
check(
	game:GetService("Workspace"):GetAttribute("TB_PlaceRole") ~= nil,
	"Workspace.TB_PlaceRole = " .. tostring(game:GetService("Workspace"):GetAttribute("TB_PlaceRole"))
)
check(game:GetService("TextChatService").CreateDefaultTextChannels == false, "Sin canales de chat por defecto")
local scripts, modules = 0, 0
for _, d in game:GetDescendants() do
	if d.ClassName == "ModuleScript" then
		modules += 1
	elseif d.ClassName == "Script" or d.ClassName == "LocalScript" then
		scripts += 1
	end
end
print(string.format("  %d scripts, %d módulos", scripts, modules))
check(scripts == 2, "exactamente 2 scripts de arranque (servidor y cliente)")
if failures > 0 then
	process.exit(1)
end
