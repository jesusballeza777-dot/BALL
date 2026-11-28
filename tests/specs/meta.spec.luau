-- Pruebas de meta-juego: catálogo (DOC 12), QA-04, QA-05, QA-06, esquema, liga, maestría, tienda, emblema.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Instance = H.roblox.Instance
	local Config = H.shared("Config")
	local Catalog = H.shared("CatalogDefinitions")
	local CosmeticRules = H.shared("Logic/CosmeticRules")
	local PlayerSchema = H.shared("Logic/PlayerSchema")
	local LeagueLogic = H.shared("Logic/LeagueLogic")
	local MasteryLogic = H.shared("Logic/MasteryLogic")
	local AdsPolicy = H.shared("Logic/AdsPolicy")
	local ShopRotation = H.shared("Logic/ShopRotation")
	local EmblemRules = H.shared("Logic/EmblemRules")
	local ReceiptLedger = H.shared("Logic/ReceiptLedger")
	local Progression = H.shared("Logic/Progression")
	local Strings = H.shared("Content/Strings")

	describe("Catálogo inicial (DOC 12 §12.10)", function()
		local counts = {}
		for _, it2 in Catalog.Items do
			counts[it2.category] = (counts[it2.category] or 0) + 1
		end
		it("A. 20 diseños corporales", function()
			expect(counts.cuerpo).toBe(20)
		end)
		it("B. 15 patrones", function()
			expect(counts.patron).toBe(15)
		end)
		it("C. 20 accesorios", function()
			expect(counts.accesorio).toBe(20)
		end)
		it("D. 15 expresiones", function()
			expect(counts.expresion).toBe(15)
		end)
		it("E. 15 animaciones", function()
			expect(counts.animacion).toBe(15)
		end)
		it("F. 10 celebraciones de 3,0 s", function()
			expect(counts.celebracion).toBe(10)
			for _, it2 in Catalog.bySlot("celebracion") do
				expect(it2.animDuration).toBe(3.0)
			end
		end)
		it("G. 10 efectos", function()
			expect(counts.efecto).toBe(10)
		end)
		it("H. 5 colecciones e I. 5 conjuntos", function()
			expect(#Catalog.Collections).toBe(5)
			expect(#Catalog.Bundles).toBe(5)
		end)
		it("precios coherentes con la rareza (DOC 07)", function()
			for _, it2 in Catalog.Items do
				if it2.acquisition.kind == "precio" then
					expect(Config.Shop.PriceByRarity[it2.rarity]).toBe(it2.acquisition.value)
				end
			end
		end)
		it("Edición especial nunca se vende (DOC 12 §12.4)", function()
			for _, it2 in Catalog.Items do
				if it2.rarity == "EdicionEspecial" then
					expect(Catalog.isPurchasable(it2)).toBeFalsy()
				end
			end
		end)
		it("al menos un elemento gratuito atractivo en cada ranura principal (DOC 12 §12.11)", function()
			for _, slot in { "cuerpo", "patron", "rostro", "cabeza", "efecto", "entrada", "celebracion" } do
				local any = false
				for _, it2 in Catalog.bySlot(slot) do
					if Catalog.isFreeToEarn(it2) then
						any = true
					end
				end
				expect(any).toBeTruthy()
			end
		end)
		it("auditoría: elementos gratuitos jugando (informe)", function()
			local free = 0
			for _, it2 in Catalog.Items do
				if Catalog.isFreeToEarn(it2) then
					free += 1
				end
			end
			print(string.format("      [auditoría] %d de %d elementos sueltos se ganan jugando (%.0f %%); DOC 12 §12.11 cita ~52 de 145", free, #Catalog.Items, free / #Catalog.Items * 100))
			expect(free > 0).toBeTruthy()
		end)
		it("auditoría: descuento de los conjuntos frente a comprar por separado (informe)", function()
			for _, b in Catalog.Bundles do
				if b.acquisition.kind == "precio" then
					local sum = 0
					for _, id in b.items do
						local item = Catalog.get(id)
						if item.acquisition.kind == "precio" then
							sum += item.acquisition.value
						end
					end
					local pct = if sum > 0 then (1 - b.acquisition.value / sum) * 100 else -100
					print(string.format("      [auditoría] %s: piezas de pago %d R$ → %d R$ (%+.0f %%)", b.name, sum, b.acquisition.value, -pct))
				end
			end
			expect(true).toBeTruthy()
		end)
	end)

	describe("QA-05 · Los cosméticos no tienen efecto físico", function()
		it("CosmeticRenderer deja Massless y sin colisión/consulta/toque", function()
			local p = Instance.new("Part")
			p.CanCollide = true
			p.Massless = false
			CosmeticRules.sanitizePart(p)
			expect(p.CanCollide).toBe(false)
			expect(p.CanQuery).toBe(false)
			expect(p.CanTouch).toBe(false)
			expect(p.Massless).toBe(true)
			expect(CosmeticRules.isPartCompliant(p)).toBeTruthy()
		end)
		it("ningún artículo define parámetros físicos", function()
			local forbidden = { "speed", "strength", "stamina", "grip", "reach", "mass", "collision", "rank", "damage" }
			for _, it2 in Catalog.Items do
				for _, k in forbidden do
					expect(it2[k]).toBe(nil)
					expect(it2.assetRefs[k]).toBe(nil)
				end
			end
		end)
	end)

	describe("Vestidor: validación de equipamiento (DOC 12 §12.2/§12.12)", function()
		local owned = { "acc_gorro_con_pompon", "acc_pajarita", "acc_mochila_mini", "acc_muñequeras", "acc_munequeras", "acc_cinturon_de_botones", "cuerpo_lona_de_entreno" }
		it("no se equipa lo que no se posee", function()
			local ok, why = CosmeticRules.canEquip(owned, {}, "cuerpo", "cuerpo_hilo_luminoso", 3)
			expect(ok).toBeFalsy()
			expect(why).toBe("no_propio")
		end)
		it("ranura incompatible", function()
			local ok, why = CosmeticRules.canEquip(owned, {}, "cuello", "acc_gorro_con_pompon", 3)
			expect(ok).toBeFalsy()
			expect(why).toBe("ranura_incompatible")
		end)
		it("como máximo 3 accesorios", function()
			local eq = { cabeza = "acc_gorro_con_pompon", cuello = "acc_pajarita", espalda = "acc_mochila_mini" }
			local ok, why = CosmeticRules.canEquip(owned, eq, "cintura", "acc_cinturon_de_botones", 3)
			expect(ok).toBeFalsy()
			expect(why).toBe("max_accesorios")
			-- sustituir en una ranura ocupada sí se puede
			expect((CosmeticRules.canEquip(owned, eq, "cabeza", "acc_gorro_con_pompon", 3))).toBeTruthy()
		end)
		it("codificar/decodificar para atributos", function()
			local eq = { cuerpo = "cuerpo_lona_de_entreno", cabeza = "acc_gorro_con_pompon" }
			local back = CosmeticRules.decode(CosmeticRules.encode(eq))
			expect(back.cuerpo).toBe("cuerpo_lona_de_entreno")
			expect(back.cabeza).toBe("acc_gorro_con_pompon")
			expect(next(CosmeticRules.decode("cuerpo=hack;x=y"))).toBe(nil)
		end)
		it("efectos solo en entrada, gol y celebración; alta legibilidad los oculta", function()
			expect(CosmeticRules.effectVisible("gol", false)).toBeTruthy()
			expect(CosmeticRules.effectVisible("juego", false)).toBeFalsy()
			expect(CosmeticRules.effectVisible("gol", true)).toBeFalsy()
		end)
	end)

	describe("Esquema del jugador v1 (DOC 06 §6.5)", function()
		it("campos canónicos", function()
			local d = PlayerSchema.default(Config)
			for _, k in { "schemaVersion", "level", "xp", "stats", "techniques", "league", "settings", "cosmetics" } do
				expect(d[k] ~= nil).toBeTruthy()
			end
			for _, k in { "division", "points", "mmr", "season" } do
				expect(d.league[k] ~= nil).toBeTruthy()
			end
			for _, k in { "owned", "equipped", "outfits", "favorites" } do
				expect(d.cosmetics[k] ~= nil).toBeTruthy()
			end
		end)
		it("migra datos corruptos sin perder lo válido", function()
			local d = PlayerSchema.migrate({ level = "7", cosmetics = { owned = { "cuerpo_hilo_luminoso", "inventado" }, equipped = { cuerpo = "cuerpo_hilo_luminoso", cabeza = "inventado" } } }, Config)
			expect(d.level).toBe(7)
			expect(table.find(d.cosmetics.owned, "inventado")).toBe(nil)
			expect(table.find(d.cosmetics.owned, "cuerpo_hilo_luminoso") ~= nil).toBeTruthy()
			expect(d.cosmetics.equipped.cuerpo).toBe("cuerpo_hilo_luminoso")
			expect(d.cosmetics.equipped.cabeza).toBe(nil)
		end)
		it("el MMR es oculto para el cliente (DOC 04 §4.5)", function()
			local view = PlayerSchema.clientView(PlayerSchema.default(Config))
			expect(view.league.mmr).toBe(nil)
			expect(view.receipts).toBe(nil)
		end)
	end)

	describe("QA-04 · Compra con fallo de red → nunca cobro/concesión doble", function()
		local function makeStore(failMode)
			local data = {}
			local calls = 0
			return {
				data = data,
				update = function(key, fn)
					calls += 1
					if failMode == "read" and calls == 1 then
						return false, nil
					end
					if failMode == "write" and calls == 2 then
						return false, nil
					end
					local nv = fn(data[key])
					data[key] = nv
					return true, nv
				end,
			}
		end
		it("concede una vez y el reintento no duplica", function()
			local profile = { receipts = {}, owned = 0 }
			local store = makeStore()
			local grant = function()
				ReceiptLedger.applyOnce(profile, "P1", function(p)
					p.owned += 1
				end)
				return true
			end
			expect(ReceiptLedger.process(store, "P1", grant)).toBe("Granted")
			expect(ReceiptLedger.process(store, "P1", grant)).toBe("AlreadyGranted")
			expect(profile.owned).toBe(1)
		end)
		it("si falla la escritura del historial, reintenta sin duplicar", function()
			local profile = { receipts = {}, owned = 0 }
			local store = makeStore("write")
			local grant = function()
				ReceiptLedger.applyOnce(profile, "P2", function(p)
					p.owned += 1
				end)
				return true
			end
			expect(ReceiptLedger.process(store, "P2", grant)).toBe("Retry")
			expect(ReceiptLedger.process(store, "P2", grant)).toBe("Granted")
			expect(profile.owned).toBe(1)
		end)
		it("si falla la lectura, no concede", function()
			local profile = { receipts = {}, owned = 0 }
			local store = makeStore("read")
			local grant = function()
				profile.owned += 1
				return true
			end
			expect(ReceiptLedger.process(store, "P3", grant)).toBe("Retry")
			expect(profile.owned).toBe(0)
		end)
	end)

	describe("QA-06 · A un menor de 13 años nunca se le ofrece un anuncio", function()
		it("todas las combinaciones con AreAdsAllowed ≠ true → no", function()
			for _, feature in { true, false } do
				for _, policyOk in { true, false } do
					for _, allowed in { false, nil } do
						for _, avail in { true, false } do
							for _, owned in { true, false } do
								local ok = AdsPolicy.canOffer({ featureEnabled = feature, policyOk = policyOk, areAdsAllowed = allowed, availabilityOk = avail, alreadyOwned = owned })
								expect(ok).toBeFalsy()
							end
						end
					end
				end
			end
		end)
		it("si no se puede consultar la política → no (fallar cerrado)", function()
			expect((AdsPolicy.canOffer({ featureEnabled = true, policyOk = false, areAdsAllowed = true, availabilityOk = true, alreadyOwned = false }))).toBeFalsy()
		end)
		it("alternativa sin anuncios: 3 partidas", function()
			expect((AdsPolicy.playProgress(2, Config))).toBeFalsy()
			expect((AdsPolicy.playProgress(3, Config))).toBeTruthy()
		end)
	end)

	describe("Liga (DOC 04 §4.5)", function()
		local base = { division = "Algodon", points = 90, mmr = 1000, season = 1, protection = 0 }
		it("asciende al llegar a 100 y queda protegido", function()
			local L, s = LeagueLogic.apply(base, { outcome = "win", oppMMR = 1000, ranked = true, humanOpponents = 4 }, Config)
			expect(s.promoted).toBeTruthy()
			expect(L.division).toBe("Lana")
			expect(L.protection).toBe(Config.League.PromotionProtection)
			local L2 = LeagueLogic.apply(L, { outcome = "loss", oppMMR = 1000, ranked = true, humanOpponents = 4 }, Config)
			expect(L2.division).toBe("Lana") -- protegido
		end)
		it("los bots no dan puntos de Ranked", function()
			local _, s = LeagueLogic.apply(base, { outcome = "win", oppMMR = 1000, ranked = true, humanOpponents = 0 }, Config)
			expect(s.pointsDelta).toBe(0)
		end)
		it("Casual solo mueve el MMR oculto", function()
			local L, s = LeagueLogic.apply(base, { outcome = "win", oppMMR = 1200, ranked = false }, Config)
			expect(L.points).toBe(90)
			expect(s.mmrDelta > 0).toBeTruthy()
		end)
		it("liga de clubes: 2+ miembros en el mismo equipo y 10 mejores victorias", function()
			local clubs = LeagueLogic.qualifyingClubs({ { clubId = "c1" }, { clubId = "c1" }, { clubId = "c2" }, {} }, Config)
			expect(#clubs).toBe(1)
			expect(clubs[1]).toBe("c1")
			local wins = {}
			for i = 1, 15 do
				wins = LeagueLogic.keepBestWins(wins, i, 10)
			end
			expect(#wins).toBe(10)
			expect(wins[10]).toBe(6)
		end)
	end)

	describe("Maestría (DOC 04 §4.6)", function()
		it("Bronce 5, Plata 25, Oro 10 en Ranked", function()
			expect(MasteryLogic.tierFor(4, 0, Config)).toBe("")
			expect(MasteryLogic.tierFor(5, 0, Config)).toBe("Bronce")
			expect(MasteryLogic.tierFor(25, 9, Config)).toBe("Plata")
			expect(MasteryLogic.tierFor(25, 10, Config)).toBe("Oro")
		end)
		it("Don Relleno sugiere técnicas casi logradas", function()
			local t = { Catapulta = { uses = 4, ranked = 0 }, Cadena = { uses = 1, ranked = 0 } }
			local near = MasteryLogic.nearlyAchieved(t, Config)
			expect(near[1].technique).toBe("Catapulta")
		end)
	end)

	describe("Tienda sin presión (DOC 12 §12.5)", function()
		it("70 % permanente", function()
			local permanent, rotating = ShopRotation.split(Config)
			local total = #permanent + #rotating
			expect(math.abs(#permanent / total - 0.7) < 0.03).toBeTruthy()
		end)
		it("cada rotativo vuelve en ≤ 12 semanas", function()
			local _, rotating = ShopRotation.split(Config)
			for _, id in rotating do
				local last = nil
				for w = 0, 52 do
					if table.find(ShopRotation.rotationForWeek(w, Config), id) then
						if last then
							expect(w - last <= Config.Shop.RotationMaxReturnWeeks).toBeTruthy()
						end
						last = w
					end
				end
				expect(last ~= nil).toBeTruthy()
			end
		end)
		it("determinista", function()
			local a = table.concat(ShopRotation.rotationForWeek(7, Config), ",")
			local b = table.concat(ShopRotation.rotationForWeek(7, Config), ",")
			expect(a).toBe(b)
		end)
	end)

	describe("Emblema combinatorio (DOC 04 §4.5, US-08)", function()
		it("acepta piezas válidas", function()
			expect((EmblemRules.validate(EmblemRules.default(), Config))).toBeTruthy()
			expect(#EmblemRules.Symbols).toBe(40)
			expect(#EmblemRules.Shapes).toBe(12)
			expect(#EmblemRules.Colors).toBe(16)
			expect(#EmblemRules.Patterns).toBe(10)
		end)
		it("rechaza dibujo libre o datos extra", function()
			local e = EmblemRules.default()
			e.pixels = { 1, 2, 3 }
			expect((EmblemRules.validate(e, Config))).toBeFalsy()
			expect((EmblemRules.validate({ shape = 13, symbol = 1, pattern = 1, colors = { 1, 1, 1 } }, Config))).toBeFalsy()
			expect((EmblemRules.validate({ shape = 1.5, symbol = 1, pattern = 1, colors = { 1, 1, 1 } }, Config))).toBeFalsy()
		end)
	end)

	describe("Progresión y pase (DOC 12 §12.3/§12.9)", function()
		it("pase de 40 niveles: 20 gratuitos y 20 premium", function()
			local track = Progression.passTrack(Config)
			local free, premium = 0, 0
			for _, l in track do
				if l.track == "free" then
					free += 1
				else
					premium += 1
				end
			end
			expect(free).toBe(20)
			expect(premium).toBe(20)
		end)
		it("todas las piezas «Pase» del catálogo están en la pista", function()
			local track = Progression.passTrack(Config)
			for _, it2 in Catalog.Items do
				if it2.acquisition.kind == "pase" then
					local found = false
					for _, l in track do
						if l.reward.id == it2.itemId then
							found = true
						end
					end
					expect(found).toBeTruthy()
				end
			end
		end)
		it("desbloqueos por nivel y partidos", function()
			local earned = Progression.earnedItems({ level = 10, stats = { matches = 10 }, achievements = {}, inClub = false, tutorialDone = false }, {})
			expect(table.find(earned, "cuerpo_pana_otonal") ~= nil).toBeTruthy()
			expect(table.find(earned, "cuerpo_saco_de_patatas") ~= nil).toBeTruthy()
			expect(table.find(earned, "cara_boca_de_cremallera")).toBe(nil) -- nivel 20
		end)
	end)

	describe("Textos ES/EN/PT", function()
		it("todas las claves tienen los 3 idiomas", function()
			for key, t in Strings.T do
				expect(type(t.es) == "string" and type(t.en) == "string" and type(t.pt) == "string").toBeTruthy()
			end
		end)
		it("sustitución de parámetros", function()
			expect(Strings.get("nivel", "es", { n = 5 })).toBe("Nivel 5")
			expect(Strings.get("nivel", "pt", { n = 5 })).toBe("Nível 5")
		end)
	end)
end
