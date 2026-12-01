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
local CommentaryDirector = require(Shared.Logic.CommentaryDirector)
local CommentaryLines = require(Shared.Content.CommentaryLines)
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local State = {}
State.Config = Config
State.Shared = Shared
State.player = player
State.profile = nil
State.lang = Strings.langFromLocale(LocalizationService.RobloxLocaleId)
State.settings = PlayerSchema.defaultSettings(Config)
State.openScreens = 0

State.ProfileChanged = Signal.new()
State.SettingsChanged = Signal.new()
State.MatchEvent = Signal.new() -- (kind, payload, matchId)
State.Notify = Signal.new() -- (kind, payload)
State.CharacterChanged = Signal.new()
State.ScreenRequested = Signal.new() -- (name) abrir una pantalla del menú
State.CommentLine = Signal.new() -- (id, speaker, vars) línea elegida por el director de ESTE cliente

-- Plataforma para la analítica (DOC 08 §8.6: campo común «plataforma»).
function State.platform(): string
	if
		UserInputService.GamepadEnabled
		and not UserInputService.KeyboardEnabled
		and not UserInputService.TouchEnabled
	then
		return "consola"
	elseif UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		local cam = workspace.CurrentCamera
		return if cam and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) >= 700 then "tablet" else "movil"
	end
	return "pc"
end

-- ¿Hay una pantalla de menú abierta? (la cámara libera el ratón)
function State.uiOpen(): boolean
	return State.openScreens > 0
end

-- Color de un equipo según la paleta elegida (estándar o daltonismo, DOC 03 §3.4 / DOC 05 §5.10).
function State.teamColors(team: string)
	local cfg = Config.Teams[team] or Config.Teams.A
	if State.settings.paleta == "Daltonismo" then
		return {
			color = cfg.colorblind,
			dark = cfg.colorblindDark,
			light = cfg.colorblindLight,
			pattern = cfg.pattern,
			name = cfg.name,
		}
	end
	return { color = cfg.color, dark = cfg.dark, light = cfg.light, pattern = cfg.pattern, name = cfg.name }
end

---------------------------------------------------------------------------
-- Comentaristas en el cliente (DOC 03 §3.8 / D-21): cada jugador oye su propia retransmisión.
---------------------------------------------------------------------------
local director = nil
local function heardBlocked(): { string }
	return if State.profile and State.profile.commentaryHeard then State.profile.commentaryHeard else {}
end

function State.startCommentary(seed: number)
	local heard = heardBlocked()
	director = CommentaryDirector.new(Config, CommentaryLines.ByCategory, heard, heard, seed)
end

function State.endCommentary()
	if director then
		local ids = director:usedIds()
		director = nil
		if #ids > 0 then
			task.spawn(State.request, "commentaryHeard", ids)
		end
	end
end

function State.donSpeaks(seconds: number)
	if director then
		director:donSpeaks(os.clock() + seconds)
	end
end

local function speak(line, vars)
	if line then
		State.CommentLine:Fire(line.id, line.speaker, vars)
	end
end

function State.init()
	Net.get("Profile").OnClientEvent:Connect(function(view)
		State.profile = view
		if view and view.settings then
			for k, v in view.settings do
				State.settings[k] = v
			end
			local lang = view.settings.idioma
			if lang and lang ~= "cuenta" then
				State.lang = lang
			end
		end
		State.ProfileChanged:Fire(view)
		State.SettingsChanged:Fire(State.settings)
	end)
	Net.get("MatchEvent").OnClientEvent:Connect(function(kind, payload, matchId)
		if kind == "presentation" then
			State.startCommentary(math.floor(os.clock() * 1000) % 100000)
		elseif kind == "commentEvent" and director then
			local vars = payload.vars or {}
			vars.equipo = vars.equipo or (if payload.team then State.t("equipo_" .. payload.team) else nil)
			speak(
				director:offer(
					payload.category,
					os.clock(),
					{ vars = vars, needs = CommentaryLines.needs, duration = 2.5 }
				),
				vars
			)
		elseif kind == "don" then
			State.donSpeaks(3.5) -- Don Relleno tiene prioridad absoluta
		elseif kind == "results" then
			State.endCommentary()
		end
		State.MatchEvent:Fire(kind, payload, matchId)
	end)
	RunService.Heartbeat:Connect(function()
		if director then
			speak(director:update(os.clock()), nil)
			-- Rellenos tras 25 s sin otra línea (§3.8).
			if State.inMatch() and os.clock() - director.lastSpoken >= Config.Commentary.FillerAfter then
				speak(director:offer("Relleno", os.clock(), { duration = 2.5 }), nil)
			end
		end
	end)
	-- Plataforma (campo común de la analítica) y FPS por minuto (client_fps, DOC 08 §8.6).
	task.spawn(function()
		State.request("hello", State.platform())
		local frames, t0 = 0, os.clock()
		RunService.RenderStepped:Connect(function()
			frames += 1
		end)
		while true do
			task.wait(Config.Telemetry.HeartbeatInterval)
			local fps = frames / math.max(os.clock() - t0, 1)
			frames, t0 = 0, os.clock()
			State.request("clientStats", fps, State.platform())
		end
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

-- Ajustes (DOC 05 §5.10): se aplican al instante y se guardan en el perfil (R-15).
function State.setSetting(key: string, value: any)
	State.settings[key] = value
	if key == "idioma" then
		State.lang = if value == "cuenta" then Strings.langFromLocale(LocalizationService.RobloxLocaleId) else value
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

-- [U-14] ¿Están encendidos los moldes? El servidor publica los interruptores en ReplicatedStorage.LiveConfig.
function State.moldsOn(): boolean
	local f = game:GetService("ReplicatedStorage"):FindFirstChild("LiveConfig")
	return f ~= nil and f:GetAttribute(Config.Molds.Switch) == true
end

-- [U-14] Molde y dorsal del jugador para las vistas previas: los mismos que verán los demás en la cancha.
function State.myMold(): string
	if not State.moldsOn() then
		return ""
	end
	local pr = State.profile
	return (pr and pr.cosmetics and pr.cosmetics.mold) or Config.Molds.Default
end

function State.myNumber(): number
	local c = player.Character
	local n = c and c:GetAttribute("Number")
	return if type(n) == "number" then n else 0
end

function State.myTeam(): string
	local c = player.Character
	return (c and c:GetAttribute("Team")) or ""
end

return State
