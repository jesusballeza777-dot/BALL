--[[
	Cosmetics — inventario cosmético (DOC 12 §12.12; DOC 06 §6.3 contrato CosmeticInventory).

	· Jugador: cosmetics{owned[], equipped{slot:itemId}, outfits[6], favorites[]}.
	· Validación en el servidor: propiedad y compatibilidad de la ranura.
	· Equipar se ve en los demás clientes en ≤ 1 s (atributo "Cosmetics" replicado).
	· Ningún objeto altera la física (QA-05): el servidor nunca lee cosméticos para la simulación.
]]

local Cosmetics = {}

local ctx, Config, Catalog, CosmeticRules

function Cosmetics.init(c)
	ctx = c
	Config = c.Config
	Catalog = require(c.Shared.CatalogDefinitions)
	CosmeticRules = require(c.Shared.Logic.CosmeticRules)

	local R = c.Requests
	R.register("equip", function(player, slot, itemId)
		return Cosmetics.equip(player, slot, itemId)
	end)
	R.register("saveOutfit", function(player, index, name)
		if type(index) ~= "number" or index < 1 or index > Config.Cosmetics.Outfits or index ~= math.floor(index) then
			return R.fail("indice")
		end
		local label = if type(name) == "string" then string.sub(name, 1, 24) else ("Conjunto " .. index)
		-- Nombre libre → filtrado. Para evitar texto libre se usan nombres por defecto (sin chat).
		label = "Conjunto " .. index
		ctx.PlayerData.update(player, function(d)
			d.cosmetics.outfits[index] = { name = label, equipped = table.clone(d.cosmetics.equipped) }
		end)
		return R.ok()
	end)
	R.register("applyOutfit", function(player, index)
		local d = ctx.PlayerData.get(player)
		if not d or type(index) ~= "number" then
			return R.fail("indice")
		end
		local outfit = d.cosmetics.outfits[index]
		if not outfit then
			return R.fail("vacio")
		end
		local clean = CosmeticRules.sanitizeEquipped(d.cosmetics.owned, outfit.equipped, Config.Cosmetics.MaxAccessories)
		ctx.PlayerData.update(player, function(dd)
			dd.cosmetics.equipped = clean
		end)
		Cosmetics.refreshActor(player)
		return R.ok()
	end)
	R.register("toggleFavorite", function(player, itemId)
		local d = ctx.PlayerData.get(player)
		if not d or type(itemId) ~= "string" or not table.find(d.cosmetics.owned, itemId) then
			return R.fail("no_propio")
		end
		ctx.PlayerData.update(player, function(dd)
			local idx = table.find(dd.cosmetics.favorites, itemId)
			if idx then
				table.remove(dd.cosmetics.favorites, idx)
			elseif #dd.cosmetics.favorites < Config.Cosmetics.MaxFavorites then
				table.insert(dd.cosmetics.favorites, itemId)
			end
		end)
		return R.ok()
	end)
	R.register("setBadges", function(player, list)
		local d = ctx.PlayerData.get(player)
		if not d or type(list) ~= "table" then
			return R.fail("formato")
		end
		local shown = {}
		for _, id in list do
			if type(id) == "string" and table.find(d.badges.owned, id) and #shown < 3 then
				table.insert(shown, id)
			end
		end
		ctx.PlayerData.update(player, function(dd)
			dd.badges.shown = shown
		end)
		return R.ok()
	end)
end

function Cosmetics.equip(player: Player, slot: any, itemId: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	if itemId == "" then
		itemId = nil
	end
	local ok, why = CosmeticRules.canEquip(d.cosmetics.owned, d.cosmetics.equipped, slot, itemId, Config.Cosmetics.MaxAccessories)
	if not ok then
		return R.fail(why or "no_valido")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.cosmetics.equipped[slot] = itemId
	end)
	Cosmetics.refreshActor(player)
	return R.ok()
end

-- Refleja el equipamiento en el modelo (los demás clientes lo dibujan en ≤ 1 s).
function Cosmetics.refreshActor(player: Player)
	local d = ctx.PlayerData.get(player)
	local actor = ctx.Actors.fromPlayer(player)
	if d and actor then
		actor.cosmetics = CosmeticRules.encode(d.cosmetics.equipped)
		ctx.Actors.setAttr(actor, "Cosmetics", actor.cosmetics)
	end
end

function Cosmetics.encodedFor(player: Player): string
	local d = ctx.PlayerData.get(player)
	return if d then CosmeticRules.encode(d.cosmetics.equipped) else ""
end

-- Concede un artículo (idempotente). Devuelve true si es nuevo.
function Cosmetics.grant(player: Player, itemId: string, source: string?): boolean
	local item = Catalog.get(itemId)
	if not item then
		return false
	end
	local added = false
	ctx.PlayerData.update(player, function(d)
		if not table.find(d.cosmetics.owned, itemId) then
			table.insert(d.cosmetics.owned, itemId)
			added = true
		end
	end)
	if added then
		ctx.Requests.notify(player, "newItem", { itemId = itemId, source = source })
		ctx.Telemetry.event(player, "item_granted", { item = itemId, source = source or "" })
	end
	return added
end

function Cosmetics.grantBadge(player: Player, badgeId: string)
	ctx.PlayerData.update(player, function(d)
		if not table.find(d.badges.owned, badgeId) then
			table.insert(d.badges.owned, badgeId)
			if #d.badges.shown < 3 then
				table.insert(d.badges.shown, badgeId)
			end
		end
	end)
end

return Cosmetics
