--[[
	Signal — señal ligera (conectar, disparar, esperar). Sin dependencias de Roblox
	para poder probarse en Lune.
]]

local Signal = {}
Signal.__index = Signal

export type Connection = { Connected: boolean, Disconnect: (self: Connection) -> () }

function Signal.new()
	return setmetatable({ _handlers = {} }, Signal)
end

function Signal:Connect(fn: (...any) -> ())
	local handlers = self._handlers
	local conn
	conn = {
		Connected = true,
		Disconnect = function(c)
			if not c.Connected then
				return
			end
			c.Connected = false
			local idx = table.find(handlers, fn)
			if idx then
				table.remove(handlers, idx)
			end
		end,
	}
	table.insert(handlers, fn)
	return conn
end

function Signal:Once(fn: (...any) -> ())
	local conn
	conn = self:Connect(function(...)
		conn:Disconnect()
		fn(...)
	end)
	return conn
end

function Signal:Fire(...)
	-- Copia: un manejador puede desconectarse durante el disparo.
	local list = table.clone(self._handlers)
	for _, fn in list do
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[Signal] manejador falló: " .. tostring(err))
		end
	end
end

function Signal:DisconnectAll()
	table.clear(self._handlers)
end

return Signal
