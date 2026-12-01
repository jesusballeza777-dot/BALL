-- [U-15] Aleatorio «bien estructurado» (dinámicas de una en una, con calma y sin repetir) y barra de energía que
-- dura un 50 % más (petición del propietario, 1-dic-2026).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local D = Config.Arcade.Director

	local function rng(seed)
		local s = seed
		return function()
			s = (s * 1103515245 + 12345) % 2147483648
			return s / 2147483648
		end
	end

	describe("Bolsa aleatoria [U-15]", function()
		it("cada tipo sale una vez antes de repetir y nunca dos veces seguidas el mismo", function()
			for seed = 1, 40 do
				local r, bag, last = rng(seed), {}, nil
				local seen = {}
				for i = 1, #D.Kinds * 12 do
					local k
					k, bag = AR.bagNext(bag, D.Kinds, last, r)
					expect(k ~= last).toBeTruthy()
					expect(table.find(D.Kinds, k) ~= nil).toBeTruthy()
					seen[k] = (seen[k] or 0) + 1
					-- Al cerrar cada vuelta, todos han salido exactamente las mismas veces.
					if i % #D.Kinds == 0 then
						for _, kk in D.Kinds do
							expect(seen[kk]).toBe(i / #D.Kinds)
						end
					end
					last = k
				end
			end
		end)
		it("con un solo elemento siempre sale ese (no se queda colgado)", function()
			local k = AR.bagNext({}, { "Solo" }, "Solo", rng(3))
			expect(k).toBe("Solo")
		end)
		it("el contenido de cada dinámica también recorre toda su lista sin repetir", function()
			local order = Config.Arcade.ArenaEvents.Order
			local r, bag, last, seen = rng(9), {}, nil, {}
			for _ = 1, #order do
				local k
				k, bag = AR.bagNext(bag, order, last, r)
				expect(seen[k]).toBe(nil)
				seen[k] = true
				last = k
			end
		end)
	end)

	describe("Ritmo de las dinámicas [U-15]", function()
		it("tras cada dinámica hay calma: la siguiente nunca avisa antes de Calm[1] s", function()
			local r = rng(5)
			for _ = 1, 200 do
				local nxt = AR.directorNext(100, Config, r)
				expect(nxt - 100 >= D.Calm[1]).toBeTruthy()
				expect(nxt - 100 <= D.Calm[2]).toBeTruthy()
			end
		end)
		it("ya no cambia todo cada pocos segundos: calma ≥ 25 s y saltos de obstáculos ≥ 20 s", function()
			expect(D.Calm[1] >= 25).toBeTruthy()
			expect(D.FirstAt >= 20).toBeTruthy()
			expect(Config.Arcade.LiveObstacles.Hop.every[1] >= 20).toBeTruthy()
			expect(Config.Arcade.LiveObstacles.Pads.every[1] >= 30).toBeTruthy()
		end)
		it("cada tipo de dinámica del director existe", function()
			for _, k in D.Kinds do
				expect(table.find({ "Evento", "Balon", "Reto", "Artefacto" }, k) ~= nil).toBeTruthy()
			end
		end)
	end)

	describe("Barra de energía un 50 % más larga [U-15]", function()
		local S = Config.Body.Stamina
		it("el sprint continuo dura 7,5 s (antes 5 s) y la barra y la recuperación no cambian", function()
			expect(math.abs(S.Max / S.SprintDrain - 7.5) < 1e-9).toBeTruthy()
			expect(S.Max).toBe(100)
			expect(S.Regen).toBe(25)
		end)
		it("manos y placajes también gastan 1,5 veces menos", function()
			expect(math.abs(S.HandCost.Baja * 1.5 - 3) < 1e-9).toBeTruthy()
			expect(math.abs(S.HandCost.Media * 1.5 - 6) < 1e-9).toBeTruthy()
			expect(math.abs(S.TackleCost * 1.5 - 14) < 1e-9).toBeTruthy()
		end)
		it("PH-09 sigue dentro de su rango", function()
			local range = Config.PH["PH-09"].range
			expect(S.SprintDrain >= range[1] and S.SprintDrain <= range[2]).toBeTruthy()
		end)
	end)
end
