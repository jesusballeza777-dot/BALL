--[[
	Requests — despachador único de peticiones de meta-juego (RemoteFunction "Meta").

	Cada servicio registra sus manejadores: Requests.register("equip", fn).
	Contrato: el cliente pide; el servidor valida y responde {ok = bool, data?, err?}.
	Limitado por jugador; cualquier error se convierte en {ok = false}.
]]

local Requests = {}

local ctx
local handlers: { [string]: (Player, ...any) -> any } = {}
local contracts: { [string]: string } = {} -- nombre de la petición → mensaje del contrato R-xx
local limiter
local windows: { [any]: { [string]: { number } } } = {}

-- Límite del contrato (DOC 06 §6.7): `limit` mensajes cada `per` segundos; un exceso se descarta.
local function allowContract(player: Player, contract: string?): boolean
	if not contract then
		return true
	end
	local def = ctx.Config.Net.Requests[contract]
	if not def or type(def.per) ~= "number" then
		return true
	end
	local t = os.clock()
	windows[player] = windows[player] or {}
	local kept = {}
	for _, at in windows[player][contract] or {} do
		if t - at < def.per then
			table.insert(kept, at)
		end
	end
	if #kept >= def.limit then
		windows[player][contract] = kept
		return false
	end
	table.insert(kept, t)
	windows[player][contract] = kept
	return true
end

function Requests.init(c)
	ctx = c
	limiter = c.Net.newRateLimiter(12)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		windows[p] = nil
	end)
	c.Net.get("Meta").OnServerInvoke = function(player: Player, name: any, ...)
		if type(name) ~= "string" or not handlers[name] then
			return { ok = false, err = "peticion_desconocida" }
		end
		if not limiter.allow(player) or not allowContract(player, contracts[name]) then
			return { ok = false, err = "demasiado_rapido" }
		end
		local results = table.pack(pcall(handlers[name], player, ...))
		if not results[1] then
			warn("[Requests] " .. name .. ": " .. tostring(results[2]))
			return { ok = false, err = "error_interno" }
		end
		local res = results[2]
		if type(res) ~= "table" then
			return { ok = res ~= false, data = res }
		end
		return res
	end
end

-- `contract` = nombre del mensaje en Config.Net.Requests (R-07 EquipItem, R-15 SettingsSave…).
function Requests.register(name: string, fn: (Player, ...any) -> any, contract: string?)
	assert(handlers[name] == nil, "Petición duplicada: " .. name)
	handlers[name] = fn
	contracts[name] = contract
end

function Requests.ok(data: any?)
	return { ok = true, data = data }
end

function Requests.fail(err: string)
	return { ok = false, err = err }
end

-- Aviso al cliente (toast, invitaciones...).
function Requests.notify(player: Player, kind: string, payload: any?)
	ctx.Net.get("Notify"):FireClient(player, kind, payload)
end

-- [Vol. III §5.16 / D-53] Aviso del catálogo N-01…N-24: el servidor envía el código (mensaje E-09) y el texto
-- vive en la localización (`aviso_N-xx` en ES, EN y PT). El cliente los muestra de uno en uno.
function Requests.notice(player: Player, code: string, params: { [string]: any }?)
	local payload = table.clone(params or {})
	payload.code = code
	payload.key = "aviso_" .. code
	ctx.Net.get("Notify"):FireClient(player, "notice", payload)
end

return Requests
