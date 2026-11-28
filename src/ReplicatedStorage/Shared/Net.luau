--[[
	Net — definición única de los canales de red (DOC 06 §6.2/§6.3).

	Principio: "ninguna decisión se toma en el cliente" (DOC 10, Definition of Done).
	El cliente solo envía INTENCIONES; el servidor valida y decide.

	Canales:
	  Intent      (C→S, no fiable, ≤30 Hz) dirección de movimiento.
	  Action      (C→S) pulsaciones discretas: manos, placaje, salto, levantarse, gesto.
	  MatchEvent  (S→C) eventos del partido: gol, falta, comentario, repetición...
	  Profile     (S→C) espejo saneado del perfil del jugador.
	  Notify      (S→C) avisos (objeto nuevo, técnica, club...).
	  Meta        (C→S RemoteFunction) peticiones de meta-juego (equipar, club, tienda...).
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER = "TB_Remotes"

local DEFS = {
	Intent = "UnreliableRemoteEvent",
	Action = "RemoteEvent",
	MatchEvent = "RemoteEvent",
	Profile = "RemoteEvent",
	Notify = "RemoteEvent",
	Meta = "RemoteFunction",
}

local Net = {}
local cache: { [string]: Instance } = {}

function Net.setupServer()
	assert(RunService:IsServer(), "Net.setupServer solo en el servidor")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = ReplicatedStorage
	end
	for name, className in DEFS do
		local existing = folder:FindFirstChild(name)
		if not existing then
			local ok, inst = pcall(Instance.new, className)
			if not ok then
				-- Respaldo si UnreliableRemoteEvent no existiera.
				inst = Instance.new("RemoteEvent")
			end
			inst.Name = name
			inst.Parent = folder
			existing = inst
		end
		cache[name] = existing
	end
end

function Net.get(name: string): any
	local inst = cache[name]
	if inst then
		return inst
	end
	assert(DEFS[name], "Canal de red desconocido: " .. name)
	local folder = ReplicatedStorage:WaitForChild(FOLDER, 30)
	assert(folder, "No llegó la carpeta de remotos")
	inst = folder:WaitForChild(name, 30)
	assert(inst, "No llegó el remoto " .. name)
	cache[name] = inst
	return inst
end

-- Limitador de frecuencia por jugador y canal (DOC 06 §6.5: entrada limitada a 30 Hz).
function Net.newRateLimiter(maxPerSecond: number)
	local buckets: { [any]: { tokens: number, last: number } } = {}
	local limiter = {}
	function limiter.allow(key: any): boolean
		local now = os.clock()
		local b = buckets[key]
		if not b then
			b = { tokens = maxPerSecond, last = now }
			buckets[key] = b
		end
		b.tokens = math.min(maxPerSecond, b.tokens + (now - b.last) * maxPerSecond)
		b.last = now
		if b.tokens >= 1 then
			b.tokens -= 1
			return true
		end
		return false
	end
	function limiter.forget(key: any)
		buckets[key] = nil
	end
	return limiter
end

return Net
