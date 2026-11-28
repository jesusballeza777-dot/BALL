--[[
	Ownership — política de propiedad de red (DOC 06 §6.1, opciones de la prueba técnica).

	"Hybrid" (B, favorita): el jugador simula su propia locomoción mientras está libre (respuesta
	inmediata) y el SERVIDOR toma la propiedad de raíz y manos en cuanto hay contacto: agarres,
	placajes, caídas, catapulta, cadena, muralla y fuerzas del estadio. El balón libre es del servidor.
	"C": el servidor es propietario de todo en todo momento (el cliente solo envía intenciones).
	"SA": Server Authority nativo de Roblox (AuthorityMode=Server); este módulo no interviene.

	Las reclamaciones se cuentan por motivo para que varios sistemas puedan solaparse.
]]

local Ownership = {}

local ctx

function Ownership.init(c)
	ctx = c
end

local function option(): string
	return ctx.Config.Net.AuthorityOption
end

local function shouldServerOwn(actor): boolean
	if actor.isBot or not actor.player then
		return true
	end
	if option() == "C" then
		return true
	end
	return next(actor.claims) ~= nil
end

function Ownership.refresh(actor)
	if actor.removed or option() == "SA" then
		return
	end
	local root = actor.root
	if not root or not root:IsDescendantOf(workspace) then
		return
	end
	local serverOwn = shouldServerOwn(actor)
	if serverOwn == actor.serverOwned and actor._ownershipApplied then
		return
	end
	local ok = pcall(function()
		if root:CanSetNetworkOwnership() then
			root:SetNetworkOwner(if serverOwn then nil else actor.player)
		end
	end)
	if ok then
		actor._ownershipApplied = true
		actor.serverOwned = serverOwn
		ctx.Actors.setAttr(actor, "ServerOwned", serverOwn)
	end
end

function Ownership.claim(actor, reason: string)
	actor.claims[reason] = (actor.claims[reason] or 0) + 1
	Ownership.refresh(actor)
end

function Ownership.release(actor, reason: string)
	local n = actor.claims[reason]
	if not n then
		return
	end
	if n <= 1 then
		actor.claims[reason] = nil
	else
		actor.claims[reason] = n - 1
	end
	Ownership.refresh(actor)
end

-- Reclamación temporal (se libera sola).
function Ownership.claimFor(actor, reason: string, seconds: number)
	local key = reason .. "_t"
	if actor.claimTimers[key] then
		actor.claimTimers[key] = math.max(actor.claimTimers[key], os.clock() + seconds)
		return
	end
	actor.claimTimers[key] = os.clock() + seconds
	Ownership.claim(actor, key)
end

function Ownership.step()
	local now = os.clock()
	for _, actor in ctx.Actors.all() do
		for key, untilT in actor.claimTimers do
			if now >= untilT then
				actor.claimTimers[key] = nil
				Ownership.release(actor, key)
			end
		end
	end
end

function Ownership.isServer(actor): boolean
	return actor.serverOwned or option() == "SA"
end

-- Balón libre: siempre del servidor.
function Ownership.serverOwnPart(part: BasePart)
	pcall(function()
		if part:CanSetNetworkOwnership() then
			part:SetNetworkOwner(nil)
		end
	end)
end

return Ownership
