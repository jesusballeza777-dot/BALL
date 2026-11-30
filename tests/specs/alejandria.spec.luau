-- [U-08] Tablero «Proyecto Alejandría»: cofres, gemas, Copa Trapo, códigos y mapas Marino y Selva.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local CL = H.shared("Logic/ChestLogic")
	local SD = H.shared("Logic/StadiumDefinition")

	describe("Cofres y gemas [U-08]", function()
		it("hay cuatro cofres y cada uno reparte probabilidades que suman 1", function()
			expect(#Config.Chests.Order).toBe(4)
			for _, tier in Config.Chests.Order do
				local sum = 0
				for _, p in CL.odds(tier, Config) do
					sum += p
				end
				expect(sum).toBeNear(1, 1e-9)
			end
		end)
		it(
			"cuanto mejor el cofre, mejores artículos: el violeta no da Comunes y el de madera no da Épicos",
			function()
				expect(rawget(Config.Chests.Tiers.Violeta.weights, "Comun")).toBe(nil)
				expect(rawget(Config.Chests.Tiers.Madera.weights, "Epico")).toBe(nil)
				expect(Config.Chests.Tiers.Violeta.weights.Legendario > 0).toBeTruthy()
			end
		)
		it("la rareza elegida respeta los pesos y salta las que ya no quedan", function()
			local all = { Comun = 5, PocoComun = 5 }
			expect(CL.pickRarity("Madera", all, 0, Config)).toBe("Comun")
			expect(CL.pickRarity("Madera", all, 0.99, Config)).toBe("PocoComun")
			expect(CL.pickRarity("Madera", { PocoComun = 1 }, 0, Config)).toBe("PocoComun")
			expect(CL.pickRarity("Madera", {}, 0.5, Config)).toBe(nil)
		end)
		it("los rangos de Retales y gemas se respetan", function()
			local lo, hi = Config.Chests.Tiers.Oro.coins[1], Config.Chests.Tiers.Oro.coins[2]
			expect(CL.range(Config.Chests.Tiers.Oro.coins, 0)).toBe(lo)
			expect(CL.range(Config.Chests.Tiers.Oro.coins, 0.999999)).toBe(hi)
		end)
		it("nivel 5, 10 y 25 traen mejores cofres que un nivel normal", function()
			expect(CL.forLevel(3, Config)).toBe("Madera")
			expect(CL.forLevel(5, Config)).toBe("Plata")
			expect(CL.forLevel(10, Config)).toBe("Oro")
			expect(CL.forLevel(25, Config)).toBe("Violeta")
		end)
		it("las gemas de una medalla siguen la escala 50/100/200 de Retales", function()
			local T = Config.Retales.Technique
			expect(CL.medalGems(T.Bronce, Config)).toBe(Config.Gems.PerMedal.Bronce)
			expect(CL.medalGems(T.Plata, Config)).toBe(Config.Gems.PerMedal.Plata)
			expect(CL.medalGems(T.Oro, Config)).toBe(Config.Gems.PerMedal.Oro)
		end)
		it("las gemas solo compran Raro y Épico (suben con la rareza); los Legendarios no se compran", function()
			local P = Config.Gems.Prices
			expect(rawget(P, "Comun")).toBe(nil)
			expect(rawget(P, "PocoComun")).toBe(nil)
			expect(rawget(P, "Legendario")).toBe(nil)
			expect(P.Raro < P.Epico).toBeTruthy()
		end)
	end)

	describe("Copa Trapo y códigos [U-08]", function()
		it("tres rondas con rivales cada vez más fuertes", function()
			local order = Config.Bots.Levels
			local last = 0
			for _, r in Config.Cup.Rounds do
				expect(order[r.level].order >= last).toBeTruthy()
				last = order[r.level].order
			end
			expect(#Config.Cup.Rounds).toBe(3)
		end)
		it("el campeón gana más que el finalista y que quien solo participa", function()
			local R = Config.Cup.Rewards
			expect(R.Champion.retales > R.Finalist.retales and R.Finalist.retales > R.Participation.retales).toBeTruthy()
		end)
		it("los códigos solo dan cosméticos, Retales o gemas", function()
			for name, c in Config.Codes do
				local keys = 0
				for k in c do
					keys += 1
					expect(k == "chest" or k == "retales" or k == "gems").toBeTruthy()
				end
				expect(keys >= 1 and name == string.upper(name)).toBeTruthy()
			end
		end)
	end)

	describe("Mapas Marino y Selva [U-08]", function()
		it("existen, son simétricos y aún no entran en la rotación de Roblox", function()
			for _, name in { "Marino", "Selva" } do
				expect(table.find(Config.Stadiums.Order, name) ~= nil).toBeTruthy()
				local ok, problems = SD.checkSymmetry(name)
				if not ok then
					error(name .. ": " .. table.concat(problems, "; "))
				end
				expect(Config.Stadiums[name].enabled).toBeFalsy()
			end
		end)
		it("los aceleradores de la Selva están en espejo", function()
			local pads = Config.Stadiums.Selva.elements[1].pads
			expect(pads[1][2] + pads[2][2]).toBe(Config.Field.Width)
		end)
	end)
end
