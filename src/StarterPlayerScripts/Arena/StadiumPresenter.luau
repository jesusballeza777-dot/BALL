--[[
	StadiumPresenter — piel del estadio y ambiente sincronizado con los peligros del servidor [U-17].

	Qué hace, y solo con el interruptor `pieles_estadio` encendido (apagado = el estadio clásico, sin cambios):
	· Monta UNA piel para la arena del partido de este jugador (`Estadio > Deco > Piel`). Si la plantilla importada
	  existe en `ReplicatedStorage/TB_Assets/Estadios` y cumple el contrato, se clona; si no, quedan las piezas
	  nativas y solo se añaden las maquetas de los nodos animados (ola y fuelles).
	· Presenta los avisos y disparos que el servidor YA envía (`hazardWarn`, `hazard`) solo en la arena del partido al
	  que pertenecen, con la hora del servidor. Un aviso sin disparo (LiveOps apagó la ola) caduca solo.
	· Un jugador que entra tarde o se reconecta lee las marcas de tiempo de los atributos de la arena
	  (`HzKind`, `HzWarnAt`, `HzWarnFor`, `HzFireAt`) y cae en la misma pose que los demás.
	· Al cambiar de partido, de sede, de calidad o al destruirse la arena, desmonta todo y restaura las piezas nativas.

	Este módulo solo conecta servicios de Roblox: el estado y las reglas están en `Arena/SkinController`,
	`Arena/SkinMount` y `Logic/StadiumSkin`, que se prueban en Lune.

	Movimiento reducido: las señales se quedan quietas y se leen por contraste (franja oscura fija y boquilla
	encendida). Calidad «Baja» (elegida a mano): no se monta el telón lejano ni se mueven los banderines; las señales
	se conservan. El cliente no decide nada: la ola empuja y el cañón lanza en el servidor (Match.stepHazards).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SkinController = require(script.Parent.SkinController)
local SkinMount = require(script.Parent.SkinMount)

local StadiumPresenter = {}

local State, Config, Registry
local controller
local addedConn: RBXScriptConnection? = nil
local polling = false

-- Solo la calidad «Baja» elegida por el jugador recorta la piel: el GLB móvil ya cabe entero en el presupuesto.
local function lowQuality(): boolean
	return (State.settings or {}).calidad == "Baja"
end

local function reducedMotion(): boolean
	return (State.settings or {}).reducirMovimiento == true
end

local function switchOn(): boolean
	local f = ReplicatedStorage:FindFirstChild("LiveConfig")
	return f ~= nil and f:GetAttribute(Config.StadiumSkins.Switch) == true
end

-- Arena del partido de este jugador (nil fuera de un partido o si aún no ha replicado).
local function myArena(): Model?
	local folder = State.matchFolder()
	local ref = folder and folder:FindFirstChild("Arena")
	local arena = ref and (ref :: ObjectValue).Value
	if arena and arena:IsA("Model") and arena:IsDescendantOf(Workspace) then
		return arena
	end
	return nil
end

-- Plantilla importada de la sede, si alguien la dejó en el lugar. Nunca se carga nada por ID.
local function templateFor(sede: string): Instance?
	local root = ReplicatedStorage:FindFirstChild(Registry.Root)
	local dir = root and root:FindFirstChild(Registry.Folders.Stadiums)
	local name = Registry.stadiumTemplate(sede)
	return if dir and name ~= "" then dir:FindFirstChild(name) else nil
end

-- Deja montada exactamente la piel que toca (o ninguna). Idempotente y a prueba de errores.
local function refresh()
	local folder = State.matchFolder()
	local changed = controller:refresh(myArena(), State.matchId(), {
		on = switchOn(),
		low = lowQuality(),
		origin = folder and folder:GetAttribute("Origin"),
	})
	if changed then
		if addedConn then
			addedConn:Disconnect()
			addedConn = nil
		end
		local now = controller:describe()
		if now then
			-- Una pieza nativa que replique después de montar recibe la misma regla (no queda duplicada).
			addedConn = now.arena.DescendantAdded:Connect(function(inst)
				controller:nativeAdded(inst)
			end)
		end
	end
end
StadiumPresenter.refresh = refresh

function StadiumPresenter.init(state)
	State = state
	Config = state.Config
	Registry = require(state.Shared.AssetRegistry)
	controller = SkinController.new({
		Config = Config,
		StadiumSkin = require(state.Shared.Logic.StadiumSkin),
		StadiumDefinition = require(state.Shared.Logic.StadiumDefinition),
		SkinMount = SkinMount,
		Registry = Registry,
		findTemplate = templateFor,
		now = function()
			return Workspace:GetServerTimeNow()
		end,
	})
end

function StadiumPresenter.start()
	-- Avisos y disparos: el controlador descarta los que no son del partido de la arena montada.
	State.MatchEvent:Connect(function(kind, payload, matchId)
		if kind == "hazardWarn" or kind == "hazard" then
			controller:event(kind, payload, matchId)
		end
	end)

	-- Cambios que obligan a revisar qué piel toca.
	State.player:GetAttributeChangedSignal("MatchId"):Connect(refresh)
	State.SettingsChanged:Connect(refresh)
	local function watchLive(f: Instance)
		if f.Name == "LiveConfig" then
			f:GetAttributeChangedSignal(Config.StadiumSkins.Switch):Connect(refresh)
			refresh()
		end
	end
	ReplicatedStorage.ChildAdded:Connect(watchLive)
	local live = ReplicatedStorage:FindFirstChild("LiveConfig")
	if live then
		watchLive(live)
	end

	-- Un único bucle para todo el ambiente (no hay conexiones por aviso).
	RunService.RenderStepped:Connect(function()
		if not controller:step(reducedMotion()) and addedConn then
			addedConn:Disconnect() -- la arena ya no está: tampoco su conexión
			addedConn = nil
		end
	end)

	-- La arena puede replicar después de `MatchId`: se revisa cada medio segundo, sin acumular nada.
	if not polling then
		polling = true
		task.spawn(function()
			while true do
				task.wait(0.5)
				refresh()
			end
		end)
	end
	refresh()
end

-- Para la consola de Studio: qué hay montado ahora y, si montar falló, por qué.
function StadiumPresenter.describe()
	return controller and controller:describe(), controller and controller.lastError
end

return StadiumPresenter
