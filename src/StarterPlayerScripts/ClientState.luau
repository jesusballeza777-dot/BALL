--[[
	ClientState — estado compartido del cliente: perfil (espejo del servidor), idioma, ajustes,
	partido actual y canales de eventos. El cliente NUNCA decide nada competitivo (DOC 10 DoD):
	solo dibuja lo que el servidor replica y envía intenciones.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Signal = require(Shared.Util.Signal)
local Strings = require(Shared.Content.Strings)
local PlayerSchema = require(Shared.Logic.PlayerSchema)

local player = Players.LocalPlayer

local State = {}
State.Config = Config
State.Shared = Shared
State.player = player
State.profile = nil
State.lang = Strings.langFromLocale(LocalizationService.RobloxLocaleId)
State.settings = PlayerSchema.deepCopy(PlayerSchema.DefaultSettings)

State.ProfileChanged = Signal.new()
State.SettingsChanged = Signal.new()
State.MatchEvent = Signal.new() -- (kind, payload, matchId)
State.Notify = Signal.new() -- (kind, payload)
State.CharacterChanged = Signal.new()
State.ScreenRequested = Signal.new() -- (name) abrir una pantalla del menú

function State.init()
	Net.get("Profile").OnClientEvent:Connect(function(view)
		State.profile = view
		if view and view.settings then
			for k, v in view.settings do
				State.settings[k] = v
			end
			if view.settings.language and view.settings.language ~= "auto" then
				State.lang = view.settings.language
			end
		end
		State.ProfileChanged:Fire(view)
		State.SettingsChanged:Fire(State.settings)
	end)
	Net.get("MatchEvent").OnClientEvent:Connect(function(kind, payload, matchId)
		State.MatchEvent:Fire(kind, payload, matchId)
	end)
	Net.get("Notify").OnClientEvent:Connect(function(kind, payload)
		State.Notify:Fire(kind, payload)
	end)
	player.CharacterAdded:Connect(function(c)
		State.CharacterChanged:Fire(c)
	end)
end

-- Texto localizado.
function State.t(key: string, params: { [string]: any }?): string
	return Strings.get(key, State.lang, params)
end

-- Petición de meta-juego. Devuelve (ok, data|err).
function State.request(name: string, ...): (boolean, any)
	local ok, res = pcall(function(...)
		return Net.get("Meta"):InvokeServer(name, ...)
	end, ...)
	if not ok or type(res) ~= "table" then
		return false, "red"
	end
	if res.ok then
		return true, res.data
	end
	return false, res.err
end

function State.action(kind: string, ...)
	Net.get("Action"):FireServer(kind, ...)
end

-- Ajustes: se aplican al instante y se guardan en el servidor.
function State.setSetting(key: string, value: any)
	State.settings[key] = value
	if key == "language" then
		State.lang = if value == "auto" then Strings.langFromLocale(LocalizationService.RobloxLocaleId) else value
	end
	State.SettingsChanged:Fire(State.settings)
	task.spawn(State.request, "setSetting", key, value)
end

function State.character(): Model?
	return player.Character
end

function State.matchId(): string
	return player:GetAttribute("MatchId") or ""
end

function State.matchFolder(): Folder?
	local id = State.matchId()
	if id == "" then
		return nil
	end
	local folder = ReplicatedStorage:FindFirstChild("TB_Matches")
	return folder and folder:FindFirstChild(id)
end

function State.inMatch(): boolean
	return State.matchFolder() ~= nil
end

function State.actorsFolder(): Folder?
	return workspace:FindFirstChild("TB_Actors")
end

-- Modelo de un actor por su id.
function State.actorModel(id: number): Model?
	local f = State.actorsFolder()
	if not f then
		return nil
	end
	for _, m in f:GetChildren() do
		if m:GetAttribute("TB_ActorId") == id then
			return m
		end
	end
	return nil
end

function State.myTeam(): string
	local c = player.Character
	return (c and c:GetAttribute("Team")) or ""
end

return State
