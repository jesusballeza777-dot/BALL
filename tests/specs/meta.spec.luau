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

	describe("Catálogo inicial (DOC 12 §12.10) y recuento corregido (E-10)", function()
		local counts, initial, newT1 = {}, 0, 0
		for _, it2 in Catalog.Items do
			if it2.initial then
				counts[it2.category] = (counts[it2.category] or 0) + 1
				initial += 1
			else
				newT1 += 1
			end
		end
		it(
			"catálogo inicial: 20 cuerpos, 15 patrones, 20 accesorios, 15 caras, 15 animaciones, 10 celebraciones, 10 efectos",
			function()
				expect(counts.cuerpo).toBe(20)
				expect(counts.patron).toBe(15)
				expect(counts.accesorio).toBe(20)
				expect(counts.expresion).toBe(15)
				expect(counts.animacion).toBe(15)
				expect(counts.celebracion).toBe(10)
				expect(counts.efecto).toBe(10)
				for _, it2 in Catalog.bySlot("celebracion") do
					expect(it2.animDuration).toBe(3.0)
				end
			end
		)
		it("E-10: 105 elementos sueltos = 47 jugando + 52 con Robux + 4 premium del pase + 2 kit de club", function()
			local free, paid, prem, kit = 0, 0, 0, 0
			for _, it2 in Catalog.Items do
				if it2.initial then
					local k = it2.acquisition.kind
					if k == "precio" then
						paid += 1
					elseif k == "kitclub" then
						kit += 1
					elseif k == "pase" and it2.acquisition.track == "premium" then
						prem += 1
					else
						free += 1
					end
				end
			end
			expect(initial).toBe(105)
			expect(free).toBe(47)
			expect(paid).toBe(52)
			expect(prem).toBe(4)
			expect(kit).toBe(2)
		end)
		it("el pase T1 añade 23 novedades al catálogo (22 del Vol. II + Toalla de Rayas Marineras, E-18)", function()
			expect(newT1).toBe(23)
		end)
		it("H. 5 colecciones e I. 5 conjuntos", function()
			expect(#Catalog.Collections).toBe(5)
			expect(#Catalog.Bundles).toBe(5)
		end)
		it("precios de referencia coherentes con la rareza (DOC 07 §7.11)", function()
			for _, it2 in Catalog.Items do
				if it2.acquisition.kind == "precio" then
					expect(Config.Shop.ReferencePriceByRarity[it2.rarity]).toBe(it2.acquisition.value)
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
			local free, initial = 0, 0
			for _, it2 in Catalog.Items do
				if it2.initial then
					initial += 1
					if Catalog.isFreeToEarn(it2) then
						free += 1
					end
				end
			end
			print(
				string.format(
					"      [auditoría] %d de %d elementos del catálogo inicial se ganan jugando (%.1f %%; E-10: 47 de 105)",
					free,
					initial,
					free / initial * 100
				)
			)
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
					print(
						string.format(
							"      [auditoría] %s: piezas de pago %d R$ → %d R$ (%+.0f %%)",
							b.name,
							sum,
							b.acquisition.value,
							-pct
						)
					)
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
		local owned = {
			"acc_gorro_con_pompon",
			"acc_pajarita",
			"acc_mochila_mini",
			"acc_muñequeras",
			"acc_munequeras",
			"acc_cinturon_de_botones",
			"cuerpo_lona_de_entreno",
		}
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
			expect(next((CosmeticRules.decode("cuerpo=hack;x=y")))).toBe(nil)
			-- Variantes de color (Retales): viajan con el objeto.
			local eq2, variants = CosmeticRules.decode(CosmeticRules.encode(eq, { cuerpo_lona_de_entreno = "Menta" }))
			expect(eq2.cuerpo).toBe("cuerpo_lona_de_entreno")
			expect(variants.cuerpo_lona_de_entreno).toBe("Menta")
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
			-- DOC 06 §6.8 (Vol. II): esquema v1 del perfil.
			for _, k in
				{
					"schemaVersion",
					"level",
					"xp",
					"retales",
					"stats",
					"techniques",
					"league",
					"cosmetics",
					"titles",
					"badges",
					"pass",
					"challenges",
					"settings",
					"tutorial",
					"history",
					"commentaryHeard",
					"moderation",
				}
			do
				if d[k] == nil then
					error("falta el campo " .. k)
				end
			end
			expect(d.schemaVersion).toBe(PlayerSchema.VERSION)
			for _, k in
				{ "season", "division", "sub", "pl", "mmr", "uncertainty", "placementLeft", "maxTier", "protection" }
			do
				expect(d.league[k] ~= nil).toBeTruthy()
			end
			for _, k in { "owned", "equipped", "outfits", "favorites", "colorVariants", "showcase" } do
				expect(d.cosmetics[k] ~= nil).toBeTruthy()
			end
			expect(d.league.mmr).toBe(Config.League.StartMMR)
			expect(d.league.placementLeft).toBe(Config.League.PlacementMatches)
		end)
		it("migra datos corruptos sin perder lo válido", function()
			local d = PlayerSchema.migrate({
				level = "7",
				cosmetics = {
					owned = { "cuerpo_hilo_luminoso", "inventado" },
					equipped = { cuerpo = "cuerpo_hilo_luminoso", cabeza = "inventado" },
				},
			}, Config)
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
								local ok = AdsPolicy.canOffer({
									featureEnabled = feature,
									policyOk = policyOk,
									areAdsAllowed = allowed,
									availabilityOk = avail,
									alreadyOwned = owned,
								})
								expect(ok).toBeFalsy()
							end
						end
					end
				end
			end
		end)
		it("si no se puede consultar la política → no (fallar cerrado)", function()
			expect((AdsPolicy.canOffer({
				featureEnabled = true,
				policyOk = false,
				areAdsAllowed = true,
				availabilityOk = true,
				alreadyOwned = false,
			}))).toBeFalsy()
		end)
		it("alternativa sin anuncios: 3 partidas", function()
			expect((AdsPolicy.playProgress(2, Config))).toBeFalsy()
			expect((AdsPolicy.playProgress(3, Config))).toBeTruthy()
		end)
	end)

	describe("Liga individual (DOC 04 §4.12, Vol. II): MMR Elo y PL", function()
		local function league(division, sub, pl, extra)
			local L = LeagueLogic.newLeague(Config, 1)
			L.division, L.sub, L.pl, L.placementLeft = division, sub, pl, 0
			for k, v in extra or {} do
				L[k] = v
			end
			return L
		end
		local win = { outcome = "win", ownTeamMMR = 1500, rivalTeamMMR = 1500, ranked = true, humanRivals = 4 }
		local loss = { outcome = "loss", ownTeamMMR = 1500, rivalTeamMMR = 1500, ranked = true, humanRivals = 4 }
		it("empieza en 1.500 con 5 partidas de colocación (la división no se ve)", function()
			local L = LeagueLogic.newLeague(Config, 1)
			expect(L.mmr).toBe(1500)
			expect(L.placementLeft).toBe(5)
			expect(LeagueLogic.divisionVisible(L)).toBeFalsy()
		end)
		it("Elo: E = 1 / (1 + 10^((Rrival − Rpropio)/400)); K 48 / 32 / 20 y 16 en Seda", function()
			expect(LeagueLogic.expected(1500, 1500)).toBeNear(0.5, 1e-9)
			expect(LeagueLogic.expected(1500, 1900)).toBeNear(1 / 11, 1e-9)
			expect(LeagueLogic.kFactor(0, "Lana", Config)).toBe(48)
			expect(LeagueLogic.kFactor(20, "Lana", Config)).toBe(32)
			expect(LeagueLogic.kFactor(80, "Lana", Config)).toBe(20)
			expect(LeagueLogic.kFactor(0, "Seda", Config)).toBe(16)
			expect(LeagueLogic.newMMR(1500, 1500, 1500, 1, 48)).toBe(1524)
		end)
		it("PL: victoria +20 y derrota −16 de base, con un ajuste de ±6 como máximo", function()
			local _, s1 = LeagueLogic.apply(league("Pana", 2, 50, { mmr = 1450 }), win, Config)
			expect(s1.plDelta >= 14 and s1.plDelta <= 26).toBeTruthy()
			local _, s2 = LeagueLogic.apply(league("Pana", 2, 50, { mmr = 1450 }), loss, Config)
			expect(s2.plDelta <= -10 and s2.plDelta >= -22).toBeTruthy()
			expect(LeagueLogic.plAdjust(5000, "Algodon", Config)).toBe(6)
			expect(LeagueLogic.plAdjust(0, "Seda", Config)).toBe(-6)
		end)
		it(
			"sube de subdivisión a los 100 PL (III → II → I) y al cambiar de división queda protegido 3 partidas",
			function()
				local L, s = LeagueLogic.apply(league("Algodon", 3, 95, { mmr = 1100 }), win, Config)
				expect(s.promoted).toBeTruthy()
				expect(L.division).toBe("Lana")
				expect(L.sub).toBe(1)
				expect(L.protection).toBe(Config.League.PromotionProtection)
				local L2 = LeagueLogic.apply(L, loss, Config)
				expect(L2.division).toBe("Lana") -- protegido
				local _, _, label = LeagueLogic.fromTier(Config, LeagueLogic.tierOf(Config, "Lana", 2))
				expect(label).toBe("Lana II")
			end
		)
		it("los bots no dan ni quitan PL; jugar con un bot propio cuesta la mitad", function()
			local _, s = LeagueLogic.apply(
				league("Pana", 2, 50),
				{ outcome = "win", ownTeamMMR = 1500, rivalTeamMMR = 1500, ranked = true, humanRivals = 0 },
				Config
			)
			expect(s.plDelta).toBe(0)
			local _, full = LeagueLogic.apply(league("Pana", 2, 50, { mmr = 1500 }), loss, Config)
			local _, half = LeagueLogic.apply(league("Pana", 2, 50, { mmr = 1500 }), {
				outcome = "loss",
				ownTeamMMR = 1500,
				rivalTeamMMR = 1500,
				ranked = true,
				humanRivals = 4,
				botOnOwnTeam = true,
			}, Config)
			expect(math.abs(half.plDelta) < math.abs(full.plDelta)).toBeTruthy()
		end)
		it("Casual solo mueve el MMR oculto", function()
			local L, s = LeagueLogic.apply(
				league("Pana", 2, 50),
				{ outcome = "win", ownTeamMMR = 1500, rivalTeamMMR = 1700, ranked = false },
				Config
			)
			expect(L.pl).toBe(50)
			expect(s.mmrDelta > 0).toBeTruthy()
		end)
		it("D-29: Ranked se abre a nivel 10 con 20 partidas", function()
			expect(LeagueLogic.canPlayRanked(9, 50, Config)).toBeFalsy()
			expect(LeagueLogic.canPlayRanked(10, 19, Config)).toBeFalsy()
			expect(LeagueLogic.canPlayRanked(10, 20, Config)).toBeTruthy()
		end)
		it("cierre de temporada: MMR 25 % más cerca de 1.500 y Seda baja a Terciopelo I", function()
			local L = league("Seda", 1, 300, { mmr = 2100, season = 1, maxTier = LeagueLogic.tierCount(Config) })
			local R, changed, reward = LeagueLogic.seasonReset(L, 2, Config)
			expect(changed).toBeTruthy()
			expect(reward).toBe("Seda")
			expect(R.division).toBe("Terciopelo")
			expect(R.sub).toBe(3)
			expect(R.mmr).toBe(1950)
		end)
		it("liga de clubes: 2+ miembros en el mismo equipo; 10 Casual / 15 Ranked; 10 mejores y 150 máx.", function()
			local clubs =
				LeagueLogic.qualifyingClubs({ { clubId = "c1" }, { clubId = "c1" }, { clubId = "c2" }, {} }, Config)
			expect(#clubs).toBe(1)
			expect(clubs[1]).toBe("c1")
			expect(LeagueLogic.clubWinValue("Casual", Config)).toBe(10)
			expect(LeagueLogic.clubWinValue("Ranked", Config)).toBe(15)
			local wins, sum = {}, 0
			for _ = 1, 15 do
				wins, sum = LeagueLogic.keepBestWins(wins, 15, Config.ClubLeague.BestWins, Config.ClubLeague.MaxWeekly)
			end
			expect(#wins).toBe(10)
			expect(sum).toBe(150)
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
		it(
			"todas las piezas «Pase» de la temporada actual están en la pista (E-18 lleva el Edredón a la T3)",
			function()
				local track = Progression.passTrack(Config)
				for _, it2 in Catalog.Items do
					if it2.acquisition.kind == "pase" and (it2.acquisition.value or 1) == Config.Pass.Season then
						local found = false
						for _, l in track do
							if l.reward.id == it2.itemId then
								found = true
							end
						end
						expect(found).toBeTruthy()
					end
				end
			end
		)
		it("desbloqueos por nivel y partidos", function()
			local earned = Progression.earnedItems(
				{ level = 10, stats = { matches = 10 }, achievements = {}, inClub = false, tutorialDone = false },
				{}
			)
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
