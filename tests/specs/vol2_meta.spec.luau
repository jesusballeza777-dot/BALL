-- Pruebas del meta-juego del Vol. II: Retales y retos (DOC 07 §7.5–7.7), conjuntos E-11, pase (E-13, QA-43),
-- precios (QA-44), torneos (§4.13), moderación (§4.16, §6.13, QA-37…QA-39) y ajustes validados (R-15).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local Catalog = H.shared("CatalogDefinitions")
	local ChallengeLogic = H.shared("Logic/ChallengeLogic")
	local EconomyLogic = H.shared("Logic/EconomyLogic")
	local Progression = H.shared("Logic/Progression")
	local ShopRotation = H.shared("Logic/ShopRotation")
	local TournamentLogic = H.shared("Logic/TournamentLogic")
	local ModerationLogic = H.shared("Logic/ModerationLogic")
	local EmblemRules = H.shared("Logic/EmblemRules")
	local PlayerSchema = H.shared("Logic/PlayerSchema")
	local MasteryLogic = H.shared("Logic/MasteryLogic")
	local Strings = H.shared("Content/Strings")

	describe("Retales (DOC 07 §7.5) [D-27]", function()
		it("10 por partido terminado y +5 si ganas; 50 por reto", function()
			expect(Config.Retales.PerMatch).toBe(10)
			expect(Config.Retales.WinBonus).toBe(5)
			expect(Config.Retales.PerChallenge).toBe(50)
		end)
		it("solo se gastan en Común y Poco común de la tienda permanente y en variantes de color", function()
			local comun, poco, otros = 0, 0, 0
			for _, item in Catalog.Items do
				local p = EconomyLogic.retalesPrice(item, Config)
				if p then
					expect(item.exclusivity).toBe("P")
					if item.rarity == "Comun" then
						expect(p).toBe(600)
						comun += 1
					elseif item.rarity == "PocoComun" then
						expect(p).toBe(1500)
						poco += 1
					else
						otros += 1
					end
				end
			end
			expect(comun + poco > 0).toBeTruthy()
			expect(otros).toBe(0)
		end)
		it("variantes de color: 300 Retales, solo de lo que ya tienes y nunca de animaciones o efectos", function()
			local body = Catalog.get("cuerpo_lona_de_entreno")
			expect(EconomyLogic.colorVariantPrice(body, true, "Menta", Config)).toBe(300)
			expect(EconomyLogic.colorVariantPrice(body, false, "Menta", Config)).toBe(nil)
			expect(EconomyLogic.colorVariantPrice(body, true, "Fucsia", Config)).toBe(nil)
			local fx
			for _, it2 in Catalog.Items do
				if it2.category == "efecto" then
					fx = it2
				end
			end
			expect(EconomyLogic.colorVariantPrice(fx, true, "Menta", Config)).toBe(nil)
		end)
		it("la pista gratuita del pase da 2.000 Retales por temporada", function()
			expect(Progression.passFreeRetales(Config)).toBe(2000)
		end)
	end)

	describe("Retos diarios acumulables (DOC 07 §7.7, US-28)", function()
		local DAY = 86400
		it("se añade uno al día, hasta un máximo de 7, y no caducan", function()
			local s = ChallengeLogic.grant({ reserve = {} }, 42, 10 * DAY, Config)
			expect(#s.reserve).toBe(1)
			local s2, added = ChallengeLogic.grant(s, 42, 30 * DAY, Config)
			expect(#s2.reserve).toBe(Config.Challenges.ReserveMax)
			expect(added).toBe(6)
		end)
		it("selección determinista por jugador y día (sin azar explotable)", function()
			local a = ChallengeLogic.grant({ reserve = {} }, 7, 100 * DAY, Config)
			local b = ChallengeLogic.grant({ reserve = {} }, 7, 100 * DAY, Config)
			expect(a.reserve[1].id).toBe(b.reserve[1].id)
		end)
		it("un cambio al día (R-16)", function()
			local s = ChallengeLogic.grant({ reserve = {} }, 5, 50 * DAY, Config)
			local id = s.reserve[1].id
			local s2, ok = ChallengeLogic.reroll(s, 5, id, 50 * DAY + 10, Config)
			expect(ok).toBeTruthy()
			expect(s2.reserve[1].id ~= id).toBeTruthy()
			local _, ok2, why = ChallengeLogic.reroll(s2, 5, s2.reserve[1].id, 50 * DAY + 20, Config)
			expect(ok2).toBeFalsy()
			expect(why).toBe("ya_cambiado_hoy")
		end)
		it("las victorias contra un equipo solo de bots no cuentan; cada reto da 300 XP y 50 Retales", function()
			local state = { reserve = { { id = "eq_ganar_1", progress = 0 }, { id = "tec_cadenas_2", progress = 1 } } }
			local s1, done1 = ChallengeLogic.applyMatch(
				state,
				{ victoria = 1, Cadena = 1 },
				{ rivalsAllBots = true },
				Config
			)
			expect(#done1).toBe(1) -- la cadena sí cuenta (se puede completar con bots)
			expect(done1[1]).toBe("tec_cadenas_2")
			expect(#s1.reserve).toBe(1)
			local _, done2 = ChallengeLogic.applyMatch(s1, { victoria = 1 }, { rivalsAllBots = false }, Config)
			expect(done2[1]).toBe("eq_ganar_1")
			local r = ChallengeLogic.reward(Config)
			expect(r.xp).toBe(300)
			expect(r.retales).toBe(50)
		end)
		it("ningún reto exige Ranked ni amigos (todos se pueden hacer en Casual)", function()
			for _, c in ChallengeLogic.Pool do
				expect(string.find(c.stat, "Ranked") == nil).toBeTruthy()
				expect(string.find(c.stat, "amig") == nil).toBeTruthy()
			end
		end)
	end)

	describe("Conjuntos (E-11 / D-37): como máximo el 75 % y acabado en 9", function()
		it("precios corregidos: Capitán Clásico 759 y los demás ≤ 999", function()
			local expected = {
				set_capitan_clasico = 759,
				set_rugido_de_trapo = 999,
				set_astronauta_blandito = 999,
				set_caballero_de_almohada = 969,
			}
			for _, b in Catalog.Bundles do
				if b.acquisition.kind == "precio" then
					local sum = Catalog.bundlePaidSum(b, {})
					local rule = Catalog.bundleRulePrice(
						sum,
						Config.Shop.BundleShare,
						Config.Shop.BundlePriceEnding,
						Catalog.BundleMaxPrice
					)
					expect(b.acquisition.value).toBe(rule)
					expect(b.acquisition.value).toBe(expected[b.id])
					expect(b.acquisition.value % 10).toBe(9)
					expect(b.acquisition.value <= sum * 0.75).toBeTruthy()
				end
			end
		end)
		it(
			"«completa el conjunto»: si ya tienes piezas, pagas la parte que falta por tramos y ves «Te faltan N»",
			function()
				local b = Catalog.Bundles[1]
				local owned = { [b.items[1]] = true }
				local q = EconomyLogic.bundleQuote(b, Catalog, owned, Config)
				expect(q ~= nil).toBeTruthy()
				expect(q.partial).toBeTruthy()
				expect(#q.missing).toBe(#b.items - 1)
				expect(q.tier <= q.full).toBeTruthy()
				expect(table.find(Config.Shop.Tiers, q.tier) ~= nil).toBeTruthy()
				local all = {}
				for _, id in b.items do
					all[id] = true
				end
				expect(EconomyLogic.bundleQuote(b, Catalog, all, Config)).toBe(nil)
			end
		)
		it("QA-44: el precio que se muestra es el del producto que se cobra (tramos de producto)", function()
			for _, item in Catalog.Items do
				if item.acquisition.kind == "precio" then
					local tier = ShopRotation.tierForPrice(item.acquisition.value, Config)
					expect(tier).toBe(item.acquisition.value)
				end
			end
		end)
		it("cuentas con restricciones de compra: solo la tienda de Retales", function()
			expect(EconomyLogic.paidShopAllowed(true)).toBeFalsy()
			expect(EconomyLogic.paidShopAllowed(nil)).toBeTruthy()
		end)
	end)

	describe("Pase de temporada (DOC 07 §7.12, E-13)", function()
		it("40 niveles de 600 XP; impares gratis y pares premium", function()
			local track = Progression.passTrack(Config)
			expect(#track).toBe(40)
			expect(Config.Pass.XPPerLevel).toBe(600)
			for _, e in track do
				expect(e.track).toBe(if e.level % 2 == 1 then "free" else "premium")
				expect(e.reward ~= nil).toBeTruthy()
			end
		end)
		it(
			"QA-43: comprar el premium en el nivel 20 entrega al instante las 10 recompensas premium alcanzadas",
			function()
				local xp = 20 * Config.Pass.XPPerLevel
				local claimed = {}
				for _, lvl in Progression.passClaimable(xp, false, {}, Config) do
					claimed[tostring(lvl)] = true
				end
				local free = 0
				for _ in claimed do
					free += 1
				end
				expect(free).toBe(10)
				local premium = Progression.passClaimable(xp, true, claimed, Config)
				expect(#premium).toBe(10)
				for _, lvl in premium do
					expect(lvl % 2).toBe(0)
				end
			end
		)
	end)

	describe("Torneos (DOC 04 §4.13; P-14)", function()
		it("un torneo de 8 equipos termina sin intervención (3 rondas, incomparecencias incluidas)", function()
			local b = TournamentLogic.newBracket({ 1, 2, 3, 4, 5, 6, 7, 8 }, "copa_test")
			expect(b.rounds).toBe(3)
			local safety = 0
			while not TournamentLogic.finished(b) do
				safety += 1
				expect(safety < 20).toBeTruthy()
				for i, m in TournamentLogic.ready(b) do
					if i == 1 and m.round == 1 then
						TournamentLogic.forfeit(b, m.id, m.b) -- un equipo no se presenta: el rival pasa
					else
						TournamentLogic.report(b, m.id, math.min(m.a, m.b))
					end
				end
			end
			expect(b.champion).toBe(1)
			expect(#b.finalists).toBe(2)
		end)
		it("Copa de Fin de Semana: sábado y domingo, 3 franjas", function()
			local saturday = 3 * 86400 + 2 * 86400 -- 1970-01-03 fue sábado
			expect(TournamentLogic.weekendCupOpen(2 * 86400, Config)).toBeTruthy()
			expect(TournamentLogic.weekendCupOpen(3 * 86400, Config)).toBeTruthy()
			expect(TournamentLogic.weekendCupOpen(5 * 86400, Config)).toBeFalsy()
			expect(TournamentLogic.weekendSlot(saturday + 1 * 3600, Config)).toBe(0)
			expect(TournamentLogic.weekendSlot(saturday + 23 * 3600, Config)).toBe(2)
		end)
		it("sin inscripción de pago ni ventajas de juego", function()
			expect(Config.Tournaments.CopaFinDeSemana.teams).toBe(8)
			for key in Config.Tournaments.CopaFinDeSemana do
				expect(string.find(string.lower(key), "fee") == nil and string.find(string.lower(key), "precio") == nil).toBeTruthy()
			end
		end)
	end)

	describe("Moderación sin chat (§4.16, §6.13)", function()
		it("gestos: más de 3 en 5 s = 30 s de silencio; si se repite, el resto del partido", function()
			local s = {}
			local ok
			for i = 1, 3 do
				ok, s = ModerationLogic.gesture(s, i * 0.5, Config)
				expect(ok).toBeTruthy()
			end
			local sanction
			ok, s, sanction = ModerationLogic.gesture(s, 2, Config)
			expect(ok).toBeFalsy()
			expect(sanction).toBe("silencio_30s")
			ok = ModerationLogic.gesture(s, 20, Config)
			expect(ok).toBeFalsy()
			for i = 1, 3 do
				ok, s = ModerationLogic.gesture(s, 40 + i * 0.5, Config)
			end
			ok, s, sanction = ModerationLogic.gesture(s, 42, Config)
			expect(sanction).toBe("silencio_partido")
			ok = ModerationLogic.gesture(s, 500, Config)
			expect(ok).toBeFalsy()
		end)
		it("QA-31: movimiento imposible → corrección; a la tercera, expulsión del partido", function()
			local n, a = ModerationLogic.impossibleMovement(0, Config)
			expect(a).toBe("correccion")
			n, a = ModerationLogic.impossibleMovement(n, Config)
			n, a = ModerationLogic.impossibleMovement(n, Config)
			expect(n).toBe(3)
			expect(a).toBe("expulsion_partido")
		end)
		it("QA-37: nombre de club denunciado: cambio forzado y, si se repite, disolución", function()
			expect(ModerationLogic.clubNameReport(0)).toBe("cambio_forzado")
			expect(ModerationLogic.clubNameReport(1)).toBe("disolucion")
			expect((EmblemRules.nameShapeOk("ab", Config))).toBeFalsy()
			expect((EmblemRules.nameShapeOk("Los Retales", Config))).toBeTruthy()
		end)
		it("QA-38: un emblema con un índice fuera de rango se rechaza", function()
			expect((EmblemRules.validate({ shape = 1, symbol = 1, pattern = 1, colors = { 1, 2, 3 } }, Config))).toBeTruthy()
			expect((EmblemRules.validate({ shape = 99, symbol = 1, pattern = 1, colors = { 1, 2, 3 } }, Config))).toBeFalsy()
			expect((EmblemRules.validate({ shape = 1, symbol = 1, pattern = 1, colors = { 1, 2, 17 } }, Config))).toBeFalsy()
			expect(
				(
					EmblemRules.validate(
						{ shape = 1, symbol = 1, pattern = 1, colors = { 1, 2, 3 }, text = "hola" },
						Config
					)
				)
			).toBeFalsy()
		end)
		it("QA-39: no hay ninguna vía de texto libre entre jugadores (solo gestos con lista cerrada)", function()
			expect(#Config.Gestures.List).toBe(8)
			for _, r in Config.Net.Requests do
				expect(string.find(string.lower(r.id or ""), "chat") == nil).toBeTruthy()
			end
		end)
	end)

	describe("Ajustes (DOC 05 §5.10) validados por el servidor (R-15)", function()
		it("cada ajuste tiene valor por defecto y el servidor rechaza valores fuera del esquema", function()
			local d = PlayerSchema.defaultSettings(Config)
			for key in Config.Settings do
				expect(d[key] ~= nil).toBeTruthy()
			end
			expect(select(2, PlayerSchema.sanitizeSetting("escalaUI", 1.2, Config))).toBeTruthy()
			expect((PlayerSchema.sanitizeSetting("escalaUI", 9, Config))).toBe(1.4)
			expect(select(2, PlayerSchema.sanitizeSetting("paleta", "Neon", Config))).toBeFalsy()
			expect(select(2, PlayerSchema.sanitizeSetting("inventado", true, Config))).toBeFalsy()
			local clean =
				PlayerSchema.sanitizeSetting("teclas", { Sprint = "LeftControl", Hack = "X", Throw = "E;rm" }, Config)
			expect(clean.Sprint).toBe("LeftControl")
			expect(clean.Hack).toBe(nil)
			expect(clean.Throw).toBe(nil)
		end)
		it("D-26: agarre fijo según el dispositivo por defecto y daltonismo con colores propios", function()
			expect(Config.Settings.agarreFijo.default).toBe("porDispositivo")
			expect(Config.Teams.A.colorblind ~= Config.Teams.A.color).toBeTruthy()
			expect(Config.Teams.A.pattern ~= Config.Teams.B.pattern).toBeTruthy()
		end)
		it("migra un perfil del Vol. I sin perder progreso", function()
			local d = PlayerSchema.migrate({
				level = 12,
				xp = 50,
				wallet = { retal = 340 },
				league = { division = "Lana", points = 60, mmr = 1200 },
			}, Config)
			expect(d.schemaVersion).toBe(PlayerSchema.VERSION)
			expect(d.level).toBe(12)
			expect(d.retales >= 340).toBeTruthy()
			expect(d.league.division).toBe("Lana")
		end)
	end)

	describe("Maestría (§4.6): consejos de «casi lo tienes»", function()
		it("avisa cuando faltan 3 usos o menos para el siguiente nivel", function()
			local techniques = {}
			for _, t in Config.Mastery.Techniques do
				techniques[t] = { uses = 0, usesRanked = 0, tier = "" }
			end
			techniques.Catapulta = { uses = Config.Mastery.Bronce - 2, usesRanked = 0, tier = "" }
			local nearly = MasteryLogic.nearlyAchieved(techniques, Config)
			expect(#nearly >= 1).toBeTruthy()
			expect(nearly[1].technique).toBe("Catapulta")
			expect(nearly[1].left).toBe(2)
		end)
	end)

	describe("Textos del Vol. II en ES, EN y PT", function()
		it("las claves nuevas existen en los tres idiomas", function()
			for _, key in
				{
					"recta_final",
					"gol_de_oro",
					"estado_Tiros",
					"ranked_requisito",
					"ofrecer_casual",
					"listo",
					"desatascar",
					"propuesta_posicion",
					"jugada_partido",
					"progreso_pendiente",
					"retos",
					"cambiar_reto",
					"torneos",
					"te_faltan",
					"variante_color",
					"vista_partido",
					"aj_paleta",
					"aj_teclas",
					"aj_conflicto",
					"consejo_abrazo",
					"don_casi",
				}
			do
				for _, lang in { "es", "en", "pt" } do
					local v = Strings.get(key, lang)
					if v == key then
						error("falta la traducción " .. lang .. " de " .. key)
					end
				end
			end
		end)
	end)
end
