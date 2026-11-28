--[[
	ShopRotation — tienda sin presión (DOC 12 §12.5).

	· Permanente: el 70 %.
	· Rotativa: con calendario público y retorno en 12 semanas o menos.
	· Temporada: vuelve un año después con la etiqueta de su temporada.
	· Prohibido: temporizadores de presión, «últimas unidades» y monedas ambiguas.
	Determinista: todos los servidores calculan la misma tienda para la misma semana.
]]

local Catalog = require(script.Parent.Parent.CatalogDefinitions)

local ShopRotation = {}

local function purchasable()
	local list = {}
	for _, it in Catalog.Items do
		if Catalog.isPurchasable(it) then
			table.insert(list, it)
		end
	end
	table.sort(list, function(a, b)
		return a.itemId < b.itemId
	end)
	return list
end

-- Hash determinista sencillo (FNV-1a de 32 bits) para ordenar sin azar de pago.
local function hash(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end
ShopRotation.hash = hash

--[[
	Reparte los artículos comprables: 70 % permanentes, 30 % rotativos.
	Se rotan primero los de mayor elaboración (Épico/Legendario) para que la estantería
	permanente siempre tenga opciones asequibles en cada ranura.
]]
function ShopRotation.split(cfg)
	local list = purchasable()
	local total = #list
	local rotatingCount = total - math.floor(total * cfg.Shop.PermanentShare + 0.5)
	local rank = { Legendario = 1, Epico = 2, Raro = 3, PocoComun = 4, Comun = 5 }
	local byPriority = table.clone(list)
	table.sort(byPriority, function(a, b)
		local ra, rb = rank[a.rarity] or 9, rank[b.rarity] or 9
		if ra ~= rb then
			return ra < rb
		end
		return hash(a.itemId) < hash(b.itemId)
	end)
	local rotating, permanent = {}, {}
	local rotSet = {}
	for i = 1, rotatingCount do
		rotSet[byPriority[i].itemId] = true
		table.insert(rotating, byPriority[i].itemId)
	end
	for _, it in list do
		if not rotSet[it.itemId] then
			table.insert(permanent, it.itemId)
		end
	end
	return permanent, rotating
end

function ShopRotation.weekIndex(now: number, cfg): number
	return math.floor((now - cfg.Shop.WeekEpoch) / (7 * 24 * 3600))
end

-- Artículos rotativos visibles en una semana. Cada uno vuelve en ≤ 12 semanas.
function ShopRotation.rotationForWeek(week: number, cfg): { string }
	local _, rotating = ShopRotation.split(cfg)
	local n = #rotating
	if n == 0 then
		return {}
	end
	local cycle = math.min(cfg.Shop.RotationMaxReturnWeeks, n)
	local perWeek = math.ceil(n / cycle)
	local slot = week % cycle
	local out = {}
	for i = 1, perWeek do
		local idx = slot * perWeek + i
		if idx <= n then
			table.insert(out, rotating[idx])
		end
	end
	-- Relleno determinista si la última semana del ciclo queda corta.
	local k = 1
	while #out < perWeek and k <= n do
		if not table.find(out, rotating[k]) then
			table.insert(out, rotating[k])
		end
		k += 1
	end
	return out
end

-- Calendario público: próximas `weeks` semanas.
function ShopRotation.calendar(fromWeek: number, weeks: number, cfg)
	local cal = {}
	for w = fromWeek, fromWeek + weeks - 1 do
		table.insert(cal, { week = w, items = ShopRotation.rotationForWeek(w, cfg) })
	end
	return cal
end

-- ¿Se puede comprar este artículo esta semana?
function ShopRotation.isAvailable(itemId: string, week: number, cfg): boolean
	local item = Catalog.get(itemId)
	if not item or not Catalog.isPurchasable(item) then
		return false
	end
	local permanent = ShopRotation.split(cfg)
	if table.find(permanent, itemId) then
		return true
	end
	return table.find(ShopRotation.rotationForWeek(week, cfg), itemId) ~= nil
end

-- Precio por rareza (DOC 07).
function ShopRotation.priceOf(item, _cfg): number?
	if item.acquisition.kind == "precio" then
		return item.acquisition.value
	end
	return nil
end

-- Producto (Developer Product) por nivel de precio (P-12).
function ShopRotation.tierForPrice(price: number, cfg): string?
	for tier, p in cfg.Shop.PriceByRarity do
		if p == price then
			return tier
		end
	end
	if price == cfg.Shop.BundlePrice then
		return "Conjunto"
	end
	return nil
end

return ShopRotation
