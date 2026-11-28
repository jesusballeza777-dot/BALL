--[[
	Requests — despachador único de peticiones de meta-juego (RemoteFunction "Meta").

	Cada servicio registra sus manejadores: Requests.register("equip", fn).
	Contrato: el cliente pide; el servidor valida y responde {ok = bool, data?, err?}.
	Limitado por jugador; cualquier error se convierte en {ok = false}.
]]

local Requests = {}

local ctx
local handlers: { [string]: (Player, ...any) -> any } = {}
local limiter

function Requests.init(c)
	ctx = c
	limiter = c.Net.newRateLimiter(12)
	c.Net.get("Meta").OnServerInvoke = function(player: Player, name: any, ...)
		if type(name) ~= "string" or not handlers[name] then
			return { ok = false, err = "peticion_desconocida" }
		end
		if not limiter.allow(player) then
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

function Requests.register(name: string, fn: (Player, ...any) -> any)
	assert(handlers[name] == nil, "Petición duplicada: " .. name)
	handlers[name] = fn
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

return Requests
