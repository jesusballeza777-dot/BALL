--[[
	StadiumPresenter — piel del estadio y ambiente sincronizado con los peligros del servidor [U-17].

	Qué hace, y solo con el interruptor `pieles_estadio` encendido (apagado = el estadio clásico, sin cambios):
	· Monta UNA piel para la arena del partido de este jugador (`Estadio > Deco > Piel`). Si la plantilla importada
	  existe en `ReplicatedStorage/TB_Assets/Estadios` y cumple el presupuesto, se clona; si no, quedan las piezas
	  nativas y solo se añaden las maquetas de los nodos animados (ola y fuelles).
	· Presenta los avisos y disparos que el servidor YA envía (`hazardWarn`, `hazard`) solo en la arena del partido al
	  que pertenecen, con la hora del servidor. La pose de cada nodo es una función de (marcas de tiempo, ahora): no
	  hay tweens ni partículas que cancelar, y un aviso sin disparo (LiveOps apagó la ola) caduca solo.
	· Un jugador que entra tarde o se reconecta lee las marcas de tiempo de los atributos de la arena
	  (`HzKind`, `HzWarnAt`, `HzWarnFor`, `HzFireAt`) y cae en la misma pose que los demás.
	· Al cambiar de partido, de sede, de calidad o al destruirse la arena, desmonta todo y restaura las piezas nativas.

	Movimiento reducido: las señales se quedan quietas y se leen por contraste (franja fija y boquilla encendida).
	Calidad baja: no se monta el telón lejano ni se mueven los banderines; las señales se conservan.

	El cliente no decide nada: la ola empuja y el cañón lanza en el servidor (Match.stepHazards).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SkinMount = require(script.Parent.SkinMount)

local StadiumPresenter = {}

local State, Config, SS, Registry, StadiumDefinition
local current = nil -- montaje activo: { arena, matchId, sede, mounted, timelines, last, low }
local polling = false

local function lowQuality(): boolean
	local q = (State.settings or {}).calidad
	return q == "Baja" or (q == "Automatica" and UserInputService.TouchEnabled)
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

local function unmount()
	local c = current
	current = nil
	if c then
		SkinMount.unmount(c.mounted)
	end
end

local function mount(arena: Model)
	local sede = arena:GetAttribute("Stadium")
	if type(sede) ~= "string" or not SS.hasSkin(sede, Config) then
		return
	end
	local S = Config.StadiumSkins
	local L, W = SS.fieldSize(arena:GetAttribute("FieldLength"), arena:GetAttribute("FieldWidth"), Config)
	local plan = SS.layout(L, W, Config)
	local folder = State.matchFolder()
	local originV = arena:GetAttribute("Origin") or (folder and folder:GetAttribute("Origin")) or Vector3.zero
	local origin = CFrame.new(originV)
	local low = lowQuality()

	local entry = Registry.Stadiums[sede]
	local template = templateFor(sede)
	local budget = SS.budget(sede, L, W, Config)
	local reason = ""
	if template and not budget.ok then
		template, reason = nil, budget.reason -- no cabe en el presupuesto tras repetir módulos: se queda lo nativo
	end
	local mounted = SkinMount.mount(
		arena,
		template,
		origin,
		plan,
		{ lowQuality = low, yaw = entry.yaw, scale = entry.scale },
		{ StadiumSkin = SS, Config = Config }
	)
	-- Datos del estadio para las maquetas, llevados al tamaño activo.
	local data = { cannons = {} }
	local def = Config.Stadiums[sede]
	for _, el in (def and def.elements) or {} do
		if el.kind == "Ola" then
			data.bandWidth = el.bandWidth
		end
	end
	for _, cn in StadiumDefinition.cannons(sede) do
		local at = SS.place("anclar", cn.origin.x, cn.origin.z, plan, Config)[1]
		table.insert(data.cannons, { id = cn.id, origin = { x = at.x, z = at.z }, dir = cn.dir })
	end
	SkinMount.standIns(mounted, sede, data, Config)

	-- Rastro para auditar en Studio qué se ha montado de verdad.
	local piel = mounted.folder
	piel:SetAttribute("Sede", sede)
	piel:SetAttribute("Fuente", mounted.stats.source) -- "malla" (plantilla importada) o "maqueta"
	piel:SetAttribute("Piezas", mounted.stats.pieces)
	piel:SetAttribute("Copias", mounted.stats.copies)
	piel:SetAttribute("Triangulos", if mounted.stats.source == "malla" then budget.triangles else 0)
	piel:SetAttribute("Presupuesto", S.TriangleBudget)
	piel:SetAttribute("Motivo", if reason ~= "" then reason else mounted.stats.reason)
	piel:SetAttribute("Avisos", table.concat(mounted.stats.warnings, ","))
	piel:SetAttribute("Cancha", string.format("%g x %g", L, W))

	-- Líneas de tiempo. Quien entra tarde parte de los atributos de la arena.
	local timelines = { Ola = SS.newTimeline(), Fuelle = SS.newTimeline() }
	local node = SS.HazardNode[arena:GetAttribute("HzKind") or ""]
	if node then
		timelines[node] = SS.fromAttributes(
			arena:GetAttribute("HzWarnAt"),
			arena:GetAttribute("HzWarnFor"),
			arena:GetAttribute("HzFireAt")
		)
	end
	current = {
		arena = arena,
		matchId = State.matchId(),
		sede = sede,
		mounted = mounted,
		timelines = timelines,
		last = {},
		low = low,
	}
end

-- Deja montada exactamente la piel que toca (o ninguna). Idempotente.
local function refresh()
	local arena = if switchOn() then myArena() else nil
	local c = current
	if c and (c.arena ~= arena or c.low ~= lowQuality() or not c.mounted.folder.Parent) then
		unmount()
	end
	if arena and not current then
		mount(arena)
	end
end
StadiumPresenter.refresh = refresh

local function step()
	local c = current
	if not c then
		return
	end
	if not c.arena.Parent or not c.mounted.folder.Parent then
		unmount() -- el servidor destruyó la arena (o cambió el partido): no queda nada vivo
		return
	end
	local now = Workspace:GetServerTimeNow()
	local static = reducedMotion()
	local nodes = c.mounted.nodes
	for node, tl in c.timelines do
		local list = nodes[node]
		if list then
			local state, u, t = SS.phase(tl, now, SS.settleOf(node, Config), Config)
			-- En reposo solo se aplica una vez (al volver): nada se mueve fotograma a fotograma.
			if state ~= "reposo" or c.last[node] ~= "reposo" then
				if node == "Ola" then
					local crest, foam = SS.olaPose(state, u, t, Config, static)
					for _, n in list do
						SkinMount.applyOla(n, crest, foam)
					end
				else
					local scale, glow = SS.fuellePose(state, u, t, Config, static)
					local color = Config.StadiumSkins.Presentation.Fuelle.warn
					for _, n in list do
						SkinMount.applyFuelle(n, scale, glow, color)
					end
				end
				c.last[node] = state
			end
		end
	end
	local flags = nodes.Banderin
	if flags then
		local still = static or c.low
		if not still or c.last.Banderin ~= "quieto" then
			local angle = SS.banderinAngle(now, Config, still)
			for _, n in flags do
				SkinMount.applyBanderin(n, angle)
			end
			c.last.Banderin = if still then "quieto" else "vivo"
		end
	end
end

function StadiumPresenter.init(state)
	State = state
	Config = state.Config
	SS = require(state.Shared.Logic.StadiumSkin)
	StadiumDefinition = require(state.Shared.Logic.StadiumDefinition)
	Registry = require(state.Shared.AssetRegistry)
end

function StadiumPresenter.start()
	-- Avisos y disparos: solo los del partido de la arena montada.
	State.MatchEvent:Connect(function(kind, payload, matchId)
		if kind ~= "hazardWarn" and kind ~= "hazard" then
			return
		end
		local c = current
		if not c or type(payload) ~= "table" or (matchId ~= nil and matchId ~= c.matchId) then
			return
		end
		local tl = c.timelines[SS.HazardNode[payload.kind] or ""]
		if not tl then
			return
		end
		local at = if type(payload.at) == "number" then payload.at else Workspace:GetServerTimeNow()
		if kind == "hazardWarn" then
			SS.onWarn(
				tl,
				at,
				if type(payload.inSeconds) == "number" then payload.inSeconds else Config.Stadiums.MinWarning
			)
		else
			SS.onFire(tl, at)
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

	-- Un único bucle para todo el ambiente (no hay conexiones por aviso ni por arena).
	RunService.RenderStepped:Connect(step)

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

-- Para pruebas y para la consola de Studio: qué hay montado ahora.
function StadiumPresenter.describe()
	local c = current
	if not c then
		return nil
	end
	return { sede = c.sede, matchId = c.matchId, stats = c.mounted.stats, layers = c.mounted.layers }
end

return StadiumPresenter
