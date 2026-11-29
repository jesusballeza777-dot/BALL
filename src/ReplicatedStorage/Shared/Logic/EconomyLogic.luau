--[[
	EconomyLogic — dos monedas que no se mezclan y precios de conjuntos (DOC 07 §7.5, §7.10, §7.13;
	DOC 12 §12.19, Vol. II) [D-27, D-28, D-37].

	Robux: todo el catálogo de pago, pase premium, kit de club y servidores de liga.
	Retales: SOLO elementos Común y Poco común de la tienda PERMANENTE y variantes de color de lo que ya
	tienes. Nunca se convierten entre sí y nunca aparecen juntas en un mismo precio.
	Conjuntos: «completa el conjunto» — quien ya tiene alguna pieza paga la parte proporcional de lo que le
	falta; como los productos de Roblox tienen precio fijo, el servidor elige el tramo inmediatamente
	inferior al precio calculado y entrega solo las piezas que faltan.
	Ningún precio de Robux se muestra desde aquí: la interfaz lo pide a Roblox (§7.13). Estos cálculos usan
	los precios DE REFERENCIA del catálogo solo para decidir el tramo.
]]

local EconomyLogic = {}

-- Precio en Retales de un elemento (nil si no se vende por Retales).
function EconomyLogic.retalesPrice(item, cfg): number?
	if not item or item.acquisition.kind ~= "precio" or item.exclusivity ~= "P" then
		return nil
	end
	if item.rarity == "Comun" then
		return cfg.Retales.Prices.Comun
	elseif item.rarity == "PocoComun" then
		return cfg.Retales.Prices.PocoComun
	end
	return nil
end

-- Precio en Retales de una variante de color (solo de lo que ya tienes).
function EconomyLogic.colorVariantPrice(item, owned: boolean, variant: string, cfg): number?
	if not item or not owned or not table.find(cfg.Retales.ColorVariants, variant) then
		return nil
	end
	if item.category == "animacion" or item.category == "celebracion" or item.category == "efecto" then
		return nil -- las animaciones y efectos no tienen variantes de color
	end
	return cfg.Retales.Prices.ColorVariant
end

-- Tramo de producto inmediatamente inferior (o igual) a un precio calculado.
function EconomyLogic.tierFor(price: number, tiers: { number }): number?
	local best = nil
	for _, t in tiers do
		if t <= price and (best == nil or t > best) then
			best = t
		end
	end
	return best
end

--[[
	Precio de un conjunto para un jugador (§12.19). Devuelve
	{ full = precio del conjunto, price = precio calculado, tier = tramo a cobrar, missing = {ids}, partial = bool }
	o nil si ya tiene todas las piezas.
]]
function EconomyLogic.bundleQuote(bundle, Catalog, ownedSet: { [string]: boolean }, cfg)
	if bundle.acquisition.kind ~= "precio" then
		return nil
	end
	local total, missingSum = Catalog.bundlePaidSum(bundle, ownedSet)
	local missing = {}
	for _, id in bundle.items do
		if not ownedSet[id] then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return nil
	end
	local full = bundle.acquisition.value
	local partial = #missing < #bundle.items
	local price = full
	if partial and total > 0 then
		price = full * missingSum / total
	end
	local tier = EconomyLogic.tierFor(price, cfg.Shop.Tiers) or cfg.Shop.Tiers[1]
	if not partial then
		tier = full
	end
	return { full = full, price = price, tier = tier, missing = missing, partial = partial }
end

-- ¿Puede la cuenta ver la tienda de pago? (§7.13 regla 4: a las cuentas que Roblox marca con restricciones
-- de compra solo se les ofrece la tienda de Retales). `restricted` lo calcula el servidor con la política
-- de la cuenta [DEV verificar el campo vigente de PolicyService, DOC 11 §11.3]; si la consulta falla, se
-- muestra la tienda de pago (Roblox sigue pidiendo su confirmación nativa en cada compra).
function EconomyLogic.paidShopAllowed(restricted: boolean?): boolean
	return restricted ~= true
end

return EconomyLogic
