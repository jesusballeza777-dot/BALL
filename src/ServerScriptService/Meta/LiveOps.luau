--[[
	LiveOps — calendario de contenido del primer año y eventos (DOC 07 §7.15–7.16, Vol. II).

	Lanzamiento: Playa y Nieve, Casual, Entreno, clubes y Temporada 1. Mes 1: Tejado y Ranked…
	Eventos: Nieve (2 semanas; Copos, Orejeras, Muñeco de Nieve y Copos Cosidos, todo se gana jugando),
	Noche de Tejado (1 fin de semana, torneo nocturno) y Aniversario (1 semana; vuelve la colección T1).
	Regla: el contenido nuevo es siempre visual, de estadio o de formato; nada da poder.
	Las fechas se calculan desde Config.LiveOps.LaunchEpoch [PROTO].

	[Vol. III DOC 14 §14.3 / D-56] Interruptores de emergencia: se leen cada 60 s del almacenamiento de
	configuración (DataStore `TRAPOBALL_LiveConfig_v1`, clave «switches»). Si la lectura falla, ningún interruptor
	cambia (Logic/LiveSwitches). Se publican en ReplicatedStorage.LiveConfig como atributos para los clientes
	(capturas, voces). Apagar la tienda deja de ofrecer compras en menos de 90 s sin publicar versión.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LiveOps = {}

local ctx, Config, LiveSwitches
local switches
local published: Folder? = nil

-- [U-17] Solo en Studio: Workspace.TB_Switch_<nombre> (booleano) manda sobre el almacén. Fuera de Studio, nil.
local function studioOverride(name: string): boolean?
	if not RunService:IsStudio() then
		return nil
	end
	local v = Workspace:GetAttribute(Config.LiveOps.StudioOverridePrefix .. name)
	return if type(v) == "boolean" then v else nil
end

local function publish()
	if not published then
		local f = ReplicatedStorage:FindFirstChild("LiveConfig") :: Folder?
		if not f then
			f = Instance.new("Folder")
			f.Name = "LiveConfig"
			f.Parent = ReplicatedStorage
		end
		published = f
	end
	local folder = published :: Folder
	for name, value in switches.values do
		local forced = studioOverride(name)
		folder:SetAttribute(name, if forced ~= nil then forced else value)
	end
end

-- ¿Está encendida la función? (Tienda, Ranked, Torneos, CanonesTejado, OlaPlaya, Capturas…)
function LiveOps.switchOn(name: string): boolean
	if not switches then
		return true
	end
	local forced = studioOverride(name)
	if forced ~= nil then
		return forced
	end
	return LiveSwitches.isOn(switches, name)
end

-- Una lectura del almacenamiento de configuración (también la usa la consola de operación).
function LiveOps.pollSwitches()
	local ok, data = pcall(function()
		return DataStoreService:GetDataStore(Config.LiveOps.SwitchStore):GetAsync("switches")
	end)
	if ok and data == nil then
		return -- nadie ha escrito todavía: se quedan los valores por defecto
	end
	local changes = LiveSwitches.apply(switches, ok, data, os.time(), Config)
	local moldsChanged = false
	for name, value in changes do
		ctx.Telemetry.event(nil, "live_switch", { name = name, on = value })
		moldsChanged = moldsChanged or name == Config.Molds.Switch
	end
	publish()
	-- [U-14] Al encender o apagar `moldes_activos`, todos los actores cambian de aspecto en ≤ 1 s.
	if moldsChanged and ctx.Cosmetics and ctx.Cosmetics.refreshMolds then
		ctx.Cosmetics.refreshMolds()
	end
end

-- [U-14] ¿Ya están cargados los interruptores? (antes de init, switchOn devuelve true para todo).
function LiveOps.ready(): boolean
	return switches ~= nil
end

-- Ventana (inicio, fin) de un evento en el año `year` (0 = primer año).
function LiveOps.window(name: string, year: number?): (number?, number?)
	local L = Config.LiveOps
	local e = L.Events[name]
	if not e then
		return nil, nil
	end
	local start = L.LaunchEpoch + ((year or 0) * 12 + e.month) * L.MonthDays * 86400
	return start, start + e.days * 86400
end

function LiveOps.init(c)
	ctx = c
	Config = c.Config
	LiveSwitches = require(c.Shared.Logic.LiveSwitches)
	switches = LiveSwitches.defaults(Config)
	publish()
	c.Requests.register("liveops", function()
		local out = {}
		for name, e in Config.LiveOps.Events do
			local start, finish = LiveOps.window(name, LiveOps.yearOf(os.time()))
			table.insert(
				out,
				{ name = name, label = e.label, start = start, finish = finish, active = LiveOps.eventActive(name) }
			)
		end
		return c.Requests.ok({ events = out, season = Config.Pass.Season, calendar = Config.LiveOps.Calendar })
	end)
end

function LiveOps.start()
	-- [U-17] En Studio, cambiar un atributo TB_Switch_… en Workspace se publica al momento (no espera a la lectura).
	if RunService:IsStudio() then
		Workspace.AttributeChanged:Connect(function(attr)
			local prefix = Config.LiveOps.StudioOverridePrefix
			if string.sub(attr, 1, #prefix) == prefix then
				publish()
				if
					string.sub(attr, #prefix + 1) == Config.Molds.Switch
					and ctx.Cosmetics
					and ctx.Cosmetics.refreshMolds
				then
					ctx.Cosmetics.refreshMolds()
				end
			end
		end)
	end
	task.spawn(function()
		while true do
			pcall(LiveOps.pollSwitches)
			task.wait(Config.LiveOps.SwitchPollSeconds)
		end
	end)
end

function LiveOps.yearOf(t: number): number
	local L = Config.LiveOps
	return math.max(0, math.floor((t - L.LaunchEpoch) / (12 * L.MonthDays * 86400)))
end

-- Los eventos vuelven cada año (con la etiqueta del año).
function LiveOps.eventActive(name: string): boolean
	local t = os.time()
	local start, finish = LiveOps.window(name, LiveOps.yearOf(t))
	return start ~= nil and t >= start and t < (finish :: number)
end

return LiveOps
