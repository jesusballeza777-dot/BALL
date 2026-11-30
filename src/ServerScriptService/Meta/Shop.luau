--[[
	Shop — tienda, conjuntos, pase, kit de club, Retales y vídeo recompensado
	(DOC 07 §7.5–7.13 y DOC 12 §12.19, Vol. II; DOC 06 §6.6 ShopService; QA-04, QA-06, QA-43, QA-44).

	· Dos monedas que no se mezclan (§7.5): Robux para el catálogo de pago, el pase premium y el kit de club;
	  Retales (solo jugando) para Común y Poco común de la tienda PERMANENTE y variantes de color.
	· Precios (§7.10, §7.13): ningún precio en Robux se escribe en el código ni en la interfaz: se pide a Roblox
	  al mostrarlo (precios regionales). Las filas del catálogo llevan un precio DE REFERENCIA que solo sirve
	  para elegir el producto por tramo. Precios fijos durante C4; gestionados después (D-27).
	· Conjuntos (E-11 / D-37): 75 % de la suma de sus piezas de pago, acabado en 9; «completa el conjunto»:
	  quien ya tiene piezas paga la parte proporcional (tramo inmediatamente inferior) y recibe solo las que faltan.
	· Pase (E-13 / D-38): comprar el premium entrega al instante todo lo alcanzado (QA-43).
	· Recibos idempotentes con su propia clave `receipts_{userId}_{purchaseId}` (QA-04).
	· Sin azar de pago, sin temporizadores de presión, sin «últimas unidades», sin regalos ni intercambios.
	· Vídeo recompensado solo a quien Roblox permite verlo (QA-06); desactivado por defecto.
]]

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")

local Shop = {}

local ctx, Config, Catalog, ShopRotation, ReceiptLedger, Progression, AdsPolicy, EconomyLogic
local UnlockRules
local receiptStore
local pending: { [Player]: { product: string, offer: string, t: number, missing: { string }? } } = {}
local priceCache: { [string]: { price: number, at: number } } = {}

function Shop.init(c)
	ctx = c
	Config = c.Config
	UnlockRules = require(c.Shared.Logic.UnlockRules)
	Catalog = require(c.Shared.CatalogDefinitions)
	ShopRotation = require(c.Shared.Logic.ShopRotation)
	ReceiptLedger = require(c.Shared.Logic.ReceiptLedger)
	Progression = require(c.Shared.Logic.Progression)
	AdsPolicy = require(c.Shared.Logic.AdsPolicy)
	EconomyLogic = require(c.Shared.Logic.EconomyLogic)
	pcall(function()
		receiptStore = DataStoreService:GetDataStore("TRAPOBALL_Receipts_v1")
	end)

	local R = c.Requests
	R.register("shopCatalog", function(player)
		ctx.Telemetry.event(player, "shop_view", {})
		return R.ok(Shop.catalogView(player))
	end)
	R.register("shopPrices", function(_player, offers)
		return R.ok(Shop.prices(offers))
	end)
	R.register("shopBuy", function(player, offer) -- R-09 PurchaseIntent
		return Shop.buy(player, offer)
	end, "PurchaseIntent")
	R.register("shopBuyRetales", function(player, itemId)
		return Shop.buyWithRetales(player, itemId)
	end, "PurchaseIntent")
	R.register("shopColorVariant", function(player, itemId, variant)
		return Shop.buyColorVariant(player, itemId, variant)
	end, "PurchaseIntent")
	R.register("shopRedeem", function(player, itemId)
		return Shop.redeemCredit(player, itemId)
	end)
	R.register("passClaim", function(player, level) -- R-17 ClaimReward
		return Shop.claimPass(player, level)
	end, "ClaimReward")
	R.register("passTrack", function(_player)
		return R.ok(Progression.passTrack(Config))
	end)
	R.register("adOffer", function(player)
		return Shop.offerAd(player)
	end)
	R.register("tryOn", function(player, itemId) -- analítica: item_try_on (C4, X-02)
		if type(itemId) == "string" and Catalog.get(itemId) then
			ctx.Telemetry.event(player, "item_try_on", { itemId = itemId })
		end
		return R.ok()
	end)

	MarketplaceService.ProcessReceipt = Shop.processReceipt
end

---------------------------------------------------------------------------
-- Productos y precios en tiempo real
---------------------------------------------------------------------------
function Shop.isSimulated(): boolean
	return RunService:IsStudio() and Config.Dev.StudioFreePurchases
end

-- Producto de una oferta: "tier:<precio>", "pase" o "kitclub". Devuelve (clave, productId, precioDeReferencia).
local function productFor(key: string): (number, number?)
	if key == "pase" then
		return Config.Shop.PassProduct, Config.Shop.PassPrice
	elseif key == "kitclub" then
		return Config.Shop.ClubKitProduct, Config.Shop.ClubKitPrice
	end
	local price = tonumber(string.match(key, "^tier:(%d+)$"))
	if price then
		return Config.Shop.Products[price] or 0, price
	end
	return 0, nil
end

-- Precio real de un producto (MarketplaceService), con caché corta. Si el producto aún no está
-- configurado (Studio), devuelve el precio de referencia marcado como tal.
function Shop.priceOf(key: string): { price: number?, reference: boolean }
	local productId, ref = productFor(key)
	if productId == 0 then
		return { price = ref, reference = true }
	end
	local cached = priceCache[key]
	if cached and os.clock() - cached.at < Config.Shop.PriceCacheSeconds then
		return { price = cached.price, reference = false }
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(productId, Enum.InfoType.Product)
	end)
	if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
		priceCache[key] = { price = info.PriceInRobux, at = os.clock() }
		return { price = info.PriceInRobux, reference = false }
	end
	return { price = nil, reference = false }
end

function Shop.prices(offers: any)
	local out = {}
	if type(offers) ~= "table" then
		return out
	end
	for i, key in offers do
		if i > 60 then
			break
		end
		if type(key) == "string" then
			out[key] = Shop.priceOf(key)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Escaparate (sin precios escritos: el cliente pide `shopPrices` con las claves de producto)
---------------------------------------------------------------------------
function Shop.catalogView(player: Player?)
	local week = ShopRotation.weekIndex(os.time(), Config)
	local permanent = ShopRotation.split(Config)
	local d = player and ctx.PlayerData.get(player)
	local ownedSet = {}
	for _, id in (d and d.cosmetics.owned) or {} do
		ownedSet[id] = true
	end
	local items = {}
	local function describe(itemId: string, rotating: boolean)
		local it = Catalog.get(itemId)
		if not it then
			return
		end
		table.insert(items, {
			itemId = itemId,
			product = "tier:" .. tostring(ShopRotation.tierForPrice(it.acquisition.value, Config)),
			rotating = rotating,
			retales = if not rotating then EconomyLogic.retalesPrice(it, Config) else nil,
			owned = ownedSet[itemId] == true,
		})
	end
	for _, id in permanent do
		describe(id, false)
	end
	local rotating = ShopRotation.rotationForWeek(week, Config)
	for _, id in rotating do
		describe(id, true)
	end
	local bundles = {}
	for _, b in Catalog.Bundles do
		local quote = if b.acquisition.kind == "precio"
			then EconomyLogic.bundleQuote(b, Catalog, ownedSet, Config)
			else nil
		table.insert(bundles, {
			id = b.id,
			name = b.name,
			items = b.items,
			product = if quote then "tier:" .. quote.tier else nil,
			missing = if quote then quote.missing else {},
			partial = quote ~= nil and quote.partial,
			complete = b.acquisition.kind == "precio" and quote == nil,
			viaPass = b.acquisition.kind == "pase",
		})
	end
	return {
		week = week,
		items = items,
		bundles = bundles,
		calendar = ShopRotation.calendar(week + 1, 4, Config),
		passProduct = "pase",
		kitProduct = "kitclub",
		paidAllowed = EconomyLogic.paidShopAllowed(d and d.meta.purchaseRestricted),
		simulated = Shop.isSimulated(),
		retales = d and d.retales or 0,
	}
end

---------------------------------------------------------------------------
-- Compras con Robux
---------------------------------------------------------------------------
local function ownedSetOf(d)
	local set = {}
	for _, id in d.cosmetics.owned do
		set[id] = true
	end
	return set
end

-- offer = itemId | bundleId | "pase" | "kitclub". Devuelve (clave de producto, piezas a entregar).
local function resolveOffer(player: Player, offer: string): (string?, { string }?)
	local d = ctx.PlayerData.get(player)
	if not d then
		return nil, nil
	end
	if offer == "pase" then
		return if d.pass.premium then nil else "pase", nil
	elseif offer == "kitclub" then
		return "kitclub", nil
	end
	for _, b in Catalog.Bundles do
		if b.id == offer and b.acquisition.kind == "precio" then
			local quote = EconomyLogic.bundleQuote(b, Catalog, ownedSetOf(d), Config)
			if not quote then
				return nil, nil
			end
			return "tier:" .. quote.tier, quote.missing
		end
	end
	local item = Catalog.get(offer)
	if item and Catalog.isPurchasable(item) then
		local week = ShopRotation.weekIndex(os.time(), Config)
		if not ShopRotation.isAvailable(offer, week, Config) or table.find(d.cosmetics.owned, offer) then
			return nil, nil
		end
		local tier = ShopRotation.tierForPrice(item.acquisition.value, Config)
		return if tier then "tier:" .. tier else nil, { offer }
	end
	return nil, nil
end

-- Concede una oferta al perfil (dentro de ReceiptLedger.applyOnce).
local function grantOffer(player: Player, offer: string, pieces: { string }?)
	if offer == "pase" then
		ctx.PlayerData.update(player, function(d)
			d.pass.premium = true
		end)
		-- E-13: entrega inmediata de todo lo alcanzado en la pista premium (QA-43).
		Shop.claimAllReached(player)
		ctx.Requests.notify(player, "passPremium", {})
	elseif offer == "kitclub" then
		-- §7.8: «Lanzar al Capitán», «Coreografía de Club», marco de escudo cosido en oro para la tarjeta y
		-- un «hilo dorado» en el banner del club. Ninguna ventaja para el club.
		ctx.Cosmetics.grant(player, "anim_lanzar_al_capitan", "kitclub")
		ctx.Cosmetics.grant(player, "cele_coreografia_de_club", "kitclub")
		ctx.PlayerData.update(player, function(d)
			d.meta.goldenCrestFrame = true
		end)
		ctx.Club.markKit(player)
	else
		for _, id in pieces or {} do
			ctx.Cosmetics.grant(player, id, "compra")
		end
	end
end

function Shop.buy(player: Player, offer: any)
	local R = ctx.Requests
	if type(offer) ~= "string" then
		return R.fail("oferta")
	end
	local d = ctx.PlayerData.get(player)
	-- [Vol. III §1.10 / D-51] La tienda de pago y el pase se abren tras el tercer partido.
	if d and not UnlockRules.feature("Tienda", UnlockRules.progressOf(d), Config) then
		return R.fail("tienda_bloqueada")
	end
	-- [Vol. III §14.3] Interruptor de emergencia «Tienda»: no se puede comprar; lo comprado sigue equipado.
	if ctx.LiveOps.switchOn and not ctx.LiveOps.switchOn("Tienda") then
		ctx.Requests.notice(player, "N-21")
		return R.fail("tienda_apagada")
	end
	if not d or not EconomyLogic.paidShopAllowed(d.meta.purchaseRestricted) then
		return R.fail("no_disponible")
	end
	local key, pieces = resolveOffer(player, offer)
	if not key then
		return R.fail("no_disponible")
	end
	local productId = productFor(key)
	pending[player] = { product = key, offer = offer, t = os.clock(), missing = pieces }
	ctx.Telemetry.event(player, "purchase_intent", { offer = offer })
	if productId == 0 then
		if Shop.isSimulated() then
			-- Studio: simula el flujo completo con un recibo ficticio (misma ruta idempotente).
			local fake = "studio_" .. player.UserId .. "_" .. offer .. "_" .. os.time()
			local decision = Shop.processReceipt({
				PlayerId = player.UserId,
				ProductId = 0,
				PurchaseId = fake,
				CurrencySpent = 0,
				_product = key,
			})
			return R.ok({ simulated = true, decision = decision.Name })
		end
		return R.fail("producto_no_configurado")
	end
	-- Siempre con la confirmación nativa de Roblox (§7.13 regla 3).
	MarketplaceService:PromptProductPurchase(player, productId)
	return R.ok({ prompted = true })
end

local function productKeyOf(productId: number): string?
	if productId ~= 0 and productId == Config.Shop.PassProduct then
		return "pase"
	elseif productId ~= 0 and productId == Config.Shop.ClubKitProduct then
		return "kitclub"
	end
	for price, id in Config.Shop.Products do
		if id == productId and id ~= 0 then
			return "tier:" .. tostring(price)
		end
	end
	return nil
end

-- ProcessReceipt idempotente (DOC 06 §6.8; QA-04).
function Shop.processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not ctx.PlayerData.isLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = receipt._product or productKeyOf(receipt.ProductId)
	if not key then
		warn("[Shop] producto desconocido " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	local intent = pending[player]
	local recKey = ReceiptLedger.key(player.UserId, purchaseId)
	local store = {
		update = function(k: string, fn)
			if not receiptStore then
				local d = ctx.PlayerData.get(player)
				local prev = if d and table.find(d.shop.recentReceipts, purchaseId) then { granted = true } else nil
				return true, fn(prev)
			end
			local ok, res = pcall(function()
				return receiptStore:UpdateAsync(k, fn)
			end)
			if not ok and RunService:IsStudio() then
				local d = ctx.PlayerData.get(player)
				local prev = if d and table.find(d.shop.recentReceipts, purchaseId) then { granted = true } else nil
				return true, fn(prev)
			end
			return ok, res
		end,
	}
	local decision = ReceiptLedger.process(store, recKey, function()
		local d = ctx.PlayerData.get(player)
		if not d then
			return false
		end
		ReceiptLedger.applyOnce(d, purchaseId, function(profile)
			if intent and intent.product == key then
				grantOffer(player, intent.offer, intent.missing)
				ctx.Telemetry.event(
					player,
					"purchase",
					{ offer = intent.offer, product = key, robux = receipt.CurrencySpent }
				)
			else
				-- Sin intención (p. ej. reinicio del servidor): crédito canjeable, nunca se pierde.
				profile.shop.credits[key] = (profile.shop.credits[key] or 0) + 1
				ctx.Telemetry.event(
					player,
					"purchase",
					{ offer = "credito", product = key, robux = receipt.CurrencySpent }
				)
			end
		end)
		ctx.PlayerData.update(player, function() end)
		return ctx.PlayerData.saveNow(player)
	end)
	if decision == "Granted" or decision == "AlreadyGranted" then
		if intent and intent.product == key then
			pending[player] = nil
		end
		ctx.Requests.notify(player, "purchaseDone", { product = key })
		ctx.Requests.notice(player, "N-06") -- «¡Listo! Ya está en tu vestidor.»
		ctx.Alerts.count("compras", false) -- [Vol. III §14.4]
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	ctx.Alerts.count("compras", true) -- [Vol. III §14.4] error al procesar la compra
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.redeemCredit(player: Player, offer: any)
	local R = ctx.Requests
	if type(offer) ~= "string" then
		return R.fail("oferta")
	end
	local key, pieces = resolveOffer(player, offer)
	local d = ctx.PlayerData.get(player)
	if not key or not d or (d.shop.credits[key] or 0) <= 0 then
		return R.fail("sin_credito")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.shop.credits[key] -= 1
	end)
	grantOffer(player, offer, pieces)
	return R.ok()
end

---------------------------------------------------------------------------
-- Retales (§7.5): solo Común y Poco común de la tienda permanente, y variantes de color de lo propio
---------------------------------------------------------------------------
function Shop.buyWithRetales(player: Player, itemId: any)
	local R = ctx.Requests
	local item = type(itemId) == "string" and Catalog.get(itemId)
	local d = ctx.PlayerData.get(player)
	if not item or not d then
		return R.fail("oferta")
	end
	local price = EconomyLogic.retalesPrice(item, Config)
	if not price or not table.find(ShopRotation.split(Config), itemId) then
		return R.fail("no_disponible")
	end
	if table.find(d.cosmetics.owned, itemId) then
		return R.fail("ya_lo_tienes")
	end
	if d.retales < price then
		return R.fail("retales_insuficientes")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.retales -= price
	end)
	ctx.Cosmetics.grant(player, itemId, "retales")
	ctx.Telemetry.event(player, "purchase_retales", { itemId = itemId, retales = price })
	task.spawn(ctx.PlayerData.saveNow, player)
	return R.ok({ retales = price })
end

function Shop.buyColorVariant(player: Player, itemId: any, variant: any)
	local R = ctx.Requests
	local item = type(itemId) == "string" and Catalog.get(itemId)
	local d = ctx.PlayerData.get(player)
	if not item or not d or type(variant) ~= "string" then
		return R.fail("oferta")
	end
	local owned = table.find(d.cosmetics.owned, itemId) ~= nil
	local price = EconomyLogic.colorVariantPrice(item, owned, variant, Config)
	if not price then
		return R.fail("no_disponible")
	end
	if d.retales < price then
		return R.fail("retales_insuficientes")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.retales -= price
		dd.cosmetics.colorVariants[itemId] = variant
	end)
	ctx.Cosmetics.refreshActor(player)
	return R.ok()
end

---------------------------------------------------------------------------
-- Pase de temporada T1 (40 niveles; impares gratis, pares premium)
---------------------------------------------------------------------------
local function deliverPassReward(player: Player, reward)
	if not reward then
		return
	end
	if reward.kind == "item" then
		ctx.Cosmetics.grant(player, reward.id, "pase")
	elseif reward.kind == "retales" then
		ctx.PlayerData.update(player, function(dd)
			dd.retales += reward.amount
		end)
	elseif reward.kind == "title" then
		ctx.Rewards.grantTitle(player, reward.id)
	elseif reward.kind == "badge" then
		ctx.Cosmetics.grantBadge(player, reward.id)
	elseif reward.kind == "banner" then
		ctx.PlayerData.update(player, function(dd)
			if not table.find(dd.clubBanners, reward.id) then
				table.insert(dd.clubBanners, reward.id)
			end
		end)
	elseif reward.kind == "set" then
		if reward.item then
			ctx.Cosmetics.grant(player, reward.item, "pase")
		end
		if reward.title then
			ctx.Rewards.grantTitle(player, reward.title)
		end
		for _, b in Catalog.Bundles do
			if b.id == reward.id then
				for _, id in b.items do
					ctx.Cosmetics.grant(player, id, "pase")
				end
			end
		end
	end
end

function Shop.claimPass(player: Player, level: any)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	if not d or type(level) ~= "number" then
		return R.fail("datos")
	end
	local track = Progression.passTrack(Config)
	local entry = track[level]
	if not entry then
		return R.fail("nivel")
	end
	if Progression.passLevel(d.pass.xp, Config) < level then
		return R.fail("no_alcanzado")
	end
	if entry.track == "premium" and not d.pass.premium then
		return R.fail("premium")
	end
	if d.pass.claimed[tostring(level)] then
		return R.fail("reclamado")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.pass.claimed[tostring(level)] = true
	end)
	deliverPassReward(player, entry.reward)
	ctx.Telemetry.event(player, "reward_claimed", { level = level, track = entry.track })
	return R.ok(entry.reward)
end

-- Reclama todos los niveles alcanzados de las dos pistas (premium recién comprado, E-13).
function Shop.claimAllReached(player: Player): number
	local d = ctx.PlayerData.get(player)
	if not d then
		return 0
	end
	local levels = Progression.passClaimable(d.pass.xp, d.pass.premium, d.pass.claimed, Config)
	local track = Progression.passTrack(Config)
	for _, level in levels do
		ctx.PlayerData.update(player, function(dd)
			dd.pass.claimed[tostring(level)] = true
		end)
		deliverPassReward(player, track[level].reward)
	end
	return #levels
end

---------------------------------------------------------------------------
-- Vídeo recompensado (DOC 07; QA-06)
---------------------------------------------------------------------------
function Shop.offerAd(player: Player)
	local R = ctx.Requests
	local d = ctx.PlayerData.get(player)
	local policyOk, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local availability = false
	if Config.Ads.Enabled and ctx.LiveOps.switchOn("VideoRecompensado") then
		pcall(function()
			local AdService = game:GetService("AdService")
			local result = (AdService :: any):GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)
			availability = result and result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
		end)
	end
	local ok, why = AdsPolicy.canOffer({
		featureEnabled = Config.Ads.Enabled,
		policyOk = policyOk and type(info) == "table",
		areAdsAllowed = if policyOk and type(info) == "table" then info.AreAdsAllowed else nil,
		availabilityOk = availability,
		alreadyOwned = d ~= nil and table.find(d.cosmetics.owned, Config.Ads.RewardItem) ~= nil,
	})
	if not ok then
		return R.fail(why)
	end
	local shown = pcall(function()
		local AdService = game:GetService("AdService")
		local reward = Instance.new("AdReward" :: any);
		(AdService :: any):ShowRewardedVideoAdAsync(player, reward)
	end)
	if shown then
		ctx.Cosmetics.grant(player, Config.Ads.RewardItem, "anuncio")
		ctx.Telemetry.event(player, "rewarded_ad", { shown = true, completed = true })
		return R.ok()
	end
	return R.fail("anuncio_no_disponible")
end

return Shop
