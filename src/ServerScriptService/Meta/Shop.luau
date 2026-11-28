--[[
	Shop — tienda, pase de temporada, kit de club y vídeo recompensado (DOC 07; DOC 12 §12.5, §12.9).

	· Precios por rareza: Común 75, Poco común 149, Raro 249, Épico 399, Legendario 699, Conjunto 999.
	· Pase 449 R$ (vía gratuita y premium, reclamable hasta el final de la temporada). Kit de club 799.
	· Compras con Developer Products y ProcessReceipt IDEMPOTENTE (QA-04).
	· Sin azar de pago, sin temporizadores de presión, sin «últimas unidades».
	· Vídeo recompensado solo para mayores de 13 (QA-06), fallar cerrado; desactivado por defecto.
]]

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")

local Shop = {}

local ctx, Config, Catalog, ShopRotation, ReceiptLedger, Progression, AdsPolicy
local historyStore
local pending: { [Player]: { tier: string, offer: string, t: number } } = {}

function Shop.init(c)
	ctx = c
	Config = c.Config
	Catalog = require(c.Shared.CatalogDefinitions)
	ShopRotation = require(c.Shared.Logic.ShopRotation)
	ReceiptLedger = require(c.Shared.Logic.ReceiptLedger)
	Progression = require(c.Shared.Logic.Progression)
	AdsPolicy = require(c.Shared.Logic.AdsPolicy)
	pcall(function()
		historyStore = DataStoreService:GetDataStore("TRAPOBALL_PurchaseHistory_v1")
	end)

	local R = c.Requests
	R.register("shopCatalog", function(_player)
		return R.ok(Shop.catalogView())
	end)
	R.register("shopBuy", function(player, offer)
		return Shop.buy(player, offer)
	end)
	R.register("shopRedeem", function(player, itemId)
		return Shop.redeemCredit(player, itemId)
	end)
	R.register("passClaim", function(player, level)
		return Shop.claimPass(player, level)
	end)
	R.register("passTrack", function(_player)
		return R.ok(Progression.passTrack(Config))
	end)
	R.register("adOffer", function(player)
		return Shop.offerAd(player)
	end)

	MarketplaceService.ProcessReceipt = Shop.processReceipt
end

---------------------------------------------------------------------------
-- Escaparate
---------------------------------------------------------------------------
function Shop.catalogView()
	local week = ShopRotation.weekIndex(os.time(), Config)
	local permanent, _ = ShopRotation.split(Config)
	return {
		week = week,
		permanent = permanent,
		rotating = ShopRotation.rotationForWeek(week, Config),
		calendar = ShopRotation.calendar(week + 1, 4, Config),
		bundles = Catalog.Bundles,
		prices = Config.Shop.PriceByRarity,
		passPrice = Config.Shop.PassPrice,
		kitPrice = Config.Shop.ClubKitPrice,
		simulated = Shop.isSimulated(),
	}
end

function Shop.isSimulated(): boolean
	return RunService:IsStudio() and Config.Dev.StudioFreePurchases
end

-- offer = itemId | bundleId | "pase" | "kitclub"
local function resolveOffer(offer: string)
	if offer == "pase" then
		return "Pase", Config.Shop.PassPrice
	elseif offer == "kitclub" then
		return "KitClub", Config.Shop.ClubKitPrice
	end
	for _, b in Catalog.Bundles do
		if b.id == offer and b.acquisition.kind == "precio" then
			return "Conjunto", b.acquisition.value
		end
	end
	local item = Catalog.get(offer)
	if item and Catalog.isPurchasable(item) then
		local week = ShopRotation.weekIndex(os.time(), Config)
		if not ShopRotation.isAvailable(offer, week, Config) then
			return nil, nil
		end
		return ShopRotation.tierForPrice(item.acquisition.value, Config), item.acquisition.value
	end
	return nil, nil
end

-- Concede una oferta al perfil (dentro de ReceiptLedger.applyOnce).
local function grantOffer(player: Player, offer: string)
	if offer == "pase" then
		ctx.PlayerData.update(player, function(d)
			d.pass.premium = true
		end)
		ctx.Requests.notify(player, "passPremium", {})
	elseif offer == "kitclub" then
		ctx.Cosmetics.grant(player, "anim_lanzar_al_capitan", "kitclub")
		ctx.Cosmetics.grant(player, "cele_coreografia_de_club", "kitclub")
		ctx.Club.markKit(player)
	else
		for _, b in Catalog.Bundles do
			if b.id == offer then
				for _, id in b.items do
					ctx.Cosmetics.grant(player, id, "conjunto")
				end
				return
			end
		end
		ctx.Cosmetics.grant(player, offer, "compra")
	end
end

local function owned(player: Player, offer: string): boolean
	local d = ctx.PlayerData.get(player)
	if not d then
		return false
	end
	if offer == "pase" then
		return d.pass.premium
	end
	local item = Catalog.get(offer)
	if item then
		return table.find(d.cosmetics.owned, offer) ~= nil
	end
	for _, b in Catalog.Bundles do
		if b.id == offer then
			for _, id in b.items do
				if not table.find(d.cosmetics.owned, id) then
					return false
				end
			end
			return true
		end
	end
	return false
end

function Shop.buy(player: Player, offer: any)
	local R = ctx.Requests
	if type(offer) ~= "string" then
		return R.fail("oferta")
	end
	local tier, price = resolveOffer(offer)
	if not tier then
		return R.fail("no_disponible")
	end
	if owned(player, offer) then
		return R.fail("ya_lo_tienes")
	end
	local productId = Config.Shop.Products[tier]
	if productId == 0 then
		if Shop.isSimulated() then
			-- Studio: simula el flujo completo con un recibo ficticio (misma ruta idempotente).
			local fake = "studio_" .. player.UserId .. "_" .. offer .. "_" .. os.time()
			pending[player] = { tier = tier, offer = offer, t = os.clock() }
			local decision = Shop.processReceipt({ PlayerId = player.UserId, ProductId = 0, PurchaseId = fake, CurrencySpent = price, _tier = tier })
			return R.ok({ simulated = true, decision = decision.Name })
		end
		return R.fail("producto_no_configurado")
	end
	pending[player] = { tier = tier, offer = offer, t = os.clock() }
	MarketplaceService:PromptProductPurchase(player, productId)
	return R.ok({ prompted = true })
end

local function tierOfProduct(productId: number): string?
	for tier, id in Config.Shop.Products do
		if id == productId and id ~= 0 then
			return tier
		end
	end
	return nil
end

-- ProcessReceipt idempotente (DOC 06 §6.5; QA-04).
function Shop.processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not ctx.PlayerData.isLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local tier = receipt._tier or tierOfProduct(receipt.ProductId)
	if not tier then
		warn("[Shop] producto desconocido " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	local intent = pending[player]
	local store = {
		update = function(key: string, fn)
			if not historyStore then
				-- Sin DataStore (Studio): historial en el propio perfil.
				local d = ctx.PlayerData.get(player)
				local prev = if d and table.find(d.receipts, key) then { granted = true } else nil
				return true, fn(prev)
			end
			local ok, res = pcall(function()
				return historyStore:UpdateAsync(key, fn)
			end)
			return ok, res
		end,
	}
	local decision = ReceiptLedger.process(store, purchaseId, function()
		local d = ctx.PlayerData.get(player)
		if not d then
			return false
		end
		ReceiptLedger.applyOnce(d, purchaseId, function(profile)
			if intent and intent.tier == tier then
				grantOffer(player, intent.offer)
				ctx.Telemetry.event(player, "purchase", { offer = intent.offer, tier = tier, robux = receipt.CurrencySpent })
			else
				-- Sin intención (p. ej. reinicio del servidor): crédito canjeable, nunca se pierde.
				profile.wallet.credits[tier] = (profile.wallet.credits[tier] or 0) + 1
				ctx.Telemetry.event(player, "purchase", { offer = "credito", tier = tier, robux = receipt.CurrencySpent })
			end
		end)
		ctx.PlayerData.update(player, function() end)
		return ctx.PlayerData.saveNow(player)
	end)
	if decision == "Granted" or decision == "AlreadyGranted" then
		if intent and intent.tier == tier then
			pending[player] = nil
		end
		ctx.Requests.notify(player, "purchaseDone", { tier = tier })
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.redeemCredit(player: Player, itemId: any)
	local R = ctx.Requests
	if type(itemId) ~= "string" then
		return R.fail("oferta")
	end
	local tier = resolveOffer(itemId)
	local d = ctx.PlayerData.get(player)
	if not tier or not d or (d.wallet.credits[tier] or 0) <= 0 then
		return R.fail("sin_credito")
	end
	if owned(player, itemId) then
		return R.fail("ya_lo_tienes")
	end
	ctx.PlayerData.update(player, function(dd)
		dd.wallet.credits[tier] -= 1
	end)
	grantOffer(player, itemId)
	return R.ok()
end

---------------------------------------------------------------------------
-- Pase de temporada (40 niveles: 20 gratuitos y 20 premium)
---------------------------------------------------------------------------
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
	local reward = entry.reward
	if reward.kind == "item" then
		ctx.Cosmetics.grant(player, reward.id, "pase")
	elseif reward.kind == "bundle" then
		for _, b in Catalog.Bundles do
			if b.id == reward.id then
				for _, id in b.items do
					ctx.Cosmetics.grant(player, id, "pase")
				end
			end
		end
	elseif reward.kind == "retal" then
		ctx.PlayerData.update(player, function(dd)
			dd.wallet.retal += reward.amount
		end)
	end
	return R.ok(reward)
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
	if Config.Ads.Enabled then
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
		local reward = Instance.new("AdReward" :: any)
		;(AdService :: any):ShowRewardedVideoAdAsync(player, reward)
	end)
	if shown then
		ctx.Cosmetics.grant(player, Config.Ads.RewardItem, "anuncio")
		ctx.Telemetry.event(player, "rewarded_ad", {})
		return R.ok()
	end
	return R.fail("anuncio_no_disponible")
end

return Shop
