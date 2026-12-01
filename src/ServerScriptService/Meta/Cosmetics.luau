--[[
	Cosmetics — inventario cosmético (DOC 12 §12.12; DOC 06 §6.6 CosmeticInventory; DOC 12 §12.16–12.17 Vol. II).

	· Perfil: cosmetics{owned, equipped por ranura, outfits (6), favorites, colorVariants, showcase (6)},
	  titles{owned, equipped}, badges{owned, shown (3)}.
	· Solo equipa lo que se posee en la ranura correcta (QA-34); un intento ajeno se rechaza.
	· Equipar se ve en los demás clientes en ≤ 1 s (atributo «Cosmetics», E-06 EquipConfirmed).
	· Ningún objeto altera la física (QA-05): el servidor nunca lee cosméticos para la simulación.
	· Ningún título ni insignia se compra.
]]

local Cosmetics = {}

local ctx, Config, Catalog, CosmeticRules
local AppearanceRules, MoldRules -- [U-14]

function Cosmetics.init(c)
	ctx = c
	Config = c.Config
	Catalog = require(c.Shared.CatalogDefinitions)
	CosmeticRules = require(c.Shared.Logic.CosmeticRules)
	AppearanceRules = require(c.Shared.Logic.AppearanceRules)
	MoldRules = require(c.Shared.Logic.MoldRules)

	local R = c.Requests
	R.register("equip", function(player, slot, itemId) -- R-07
		return Cosmetics.equip(player, slot, itemId)
	end, "EquipItem")
	R.register("equipMold", function(player, moldId) -- [U-14] mismo contrato que equipar (R-07)
		return Cosmetics.equipMold(player, moldId)
	end, "EquipItem")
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
		ctx.Telemetry.event(player, "outfit_saved", { index = index })
		return R.ok()
	end, "SaveOutfit") -- R-08
	R.register("applyOutfit", function(player, index)
		local d = ctx.PlayerData.get(player)
		if not d or type(index) ~= "number" then
			return R.fail("indice")
		end
		local outfit = d.cosmetics.outfits[index]
		if not outfit then
			return R.fail("vacio")
		end
		local clean =
			CosmeticRules.sanitizeEquipped(d.cosmetics.owned, outfit.equipped, Config.Cosmetics.MaxAccessories)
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
			if type(id) == "string" and table.find(d.badges.owned, id) and #shown < Config.Cosmetics.ProfileBadges then
				table.insert(shown, id)
			end
		end
		ctx.PlayerData.update(player, function(dd)
			dd.badges.shown = shown
		end)
		return R.ok()
	end)
	-- Título elegido entre los ganados (DOC 12 §12.17).
	R.register("setTitle", function(player, titleId)
		local d = ctx.PlayerData.get(player)
		if not d then
			return R.fail("sin_perfil")
		end
		if titleId ~= nil and (type(titleId) ~= "string" or not table.find(d.titles.owned, titleId)) then
			return R.fail("no_propio")
		end
		ctx.PlayerData.update(player, function(dd)
			dd.titles.equipped = titleId
		end)
		return R.ok()
	end)
	-- Vitrina: los 6 elementos que el jugador elige destacar.
	R.register("setShowcase", function(player, list)
		local d = ctx.PlayerData.get(player)
		if not d or type(list) ~= "table" then
			return R.fail("formato")
		end
		local out = {}
		for _, id in list do
			if type(id) == "string" and table.find(d.cosmetics.owned, id) and #out < Config.Cosmetics.Showcase then
				table.insert(out, id)
			end
		end
		ctx.PlayerData.update(player, function(dd)
			dd.cosmetics.showcase = out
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
	local ok, why =
		CosmeticRules.canEquip(d.cosmetics.owned, d.cosmetics.equipped, slot, itemId, Config.Cosmetics.MaxAccessories)
	if not ok then
		return R.fail(why or "no_valido")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.cosmetics.equipped[slot] = itemId
	end)
	Cosmetics.refreshActor(player)
	return R.ok()
end

-- [U-14] ¿Están encendidos los moldes? Interruptor del DOC 14 §14.3 (`moldes_activos`, apagado por defecto).
-- Antes de que la operación en vivo haya cargado sus interruptores vale el valor por defecto de Config.
function Cosmetics.moldsOn(): boolean
	local name = Config.Molds.Switch
	local sw = Config.LiveOps.Switches[name]
	if not ctx.LiveOps or not ctx.LiveOps.ready() then
		return sw ~= nil and sw.default == true
	end
	return ctx.LiveOps.switchOn(name)
end

-- [U-14] Molde que ven los demás: "" (Blandito clásico) con el interruptor apagado.
function Cosmetics.moldFor(player: Player): string
	local d = ctx.PlayerData.get(player)
	return AppearanceRules.replicatedMold(d and d.cosmetics.mold, Cosmetics.moldsOn(), Config)
end

-- [U-14] Vuelve a replicar el molde de TODOS los actores (jugadores y bots) según el interruptor.
function Cosmetics.refreshMolds()
	local on = Cosmetics.moldsOn()
	for _, actor in ctx.Actors.all() do
		if not actor.removed then
			local chosen = actor.moldChosen
			if actor.player then
				local d = ctx.PlayerData.get(actor.player)
				chosen = d and d.cosmetics.mold
			end
			ctx.Actors.setAttr(actor, "Mold", AppearanceRules.replicatedMold(chosen, on, Config))
		end
	end
end

-- [U-14] Elegir molde. Lo valida el servidor: tiene que existir y el interruptor estar encendido (con él
-- apagado solo vale el M-00). No toca el inventario: la posesión se decidirá con la economía.
function Cosmetics.equipMold(player: Player, moldId: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d then
		return R.fail("sin_perfil")
	end
	local ok, why = MoldRules.canEquip(moldId, Cosmetics.moldsOn(), Config)
	if not ok then
		return R.fail(if why == "moldes apagados" then "moldes_apagados" else "inexistente")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.cosmetics.mold = moldId
	end)
	Cosmetics.refreshActor(player)
	return R.ok()
end

-- Refleja el equipamiento en el modelo (los demás clientes lo dibujan en ≤ 1 s).
function Cosmetics.refreshActor(player: Player)
	local d = ctx.PlayerData.get(player)
	local actor = ctx.Actors.fromPlayer(player)
	if d and actor then
		actor.cosmetics = CosmeticRules.encode(d.cosmetics.equipped, d.cosmetics.colorVariants)
		ctx.Actors.setAttr(actor, "Cosmetics", actor.cosmetics)
		ctx.Actors.setAttr(actor, "Mold", Cosmetics.moldFor(player)) -- [U-14]
		ctx.Actors.setAttr(actor, "TitleId", d.titles.equipped or "")
		ctx.Actors.setAttr(actor, "ClubId", if d.club then d.club.clubId else "")
		ctx.Actors.setAttr(actor, "GoldenFrame", d.meta.goldenCrestFrame == true)
	end
end

function Cosmetics.encodedFor(player: Player): string
	local d = ctx.PlayerData.get(player)
	return if d then CosmeticRules.encode(d.cosmetics.equipped, d.cosmetics.colorVariants) else ""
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
	local added = false
	ctx.PlayerData.update(player, function(d)
		if not table.find(d.badges.owned, badgeId) then
			table.insert(d.badges.owned, badgeId)
			added = true
			if #d.badges.shown < Config.Cosmetics.ProfileBadges then
				table.insert(d.badges.shown, badgeId)
			end
		end
	end)
	if added then
		ctx.Requests.notify(player, "newBadge", { badgeId = badgeId })
	end
end

return Cosmetics
