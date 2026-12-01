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

	describe("Curva de intensidad del aleatorio [U-16]", function()
		local regEnd = 2 * Config.Match.HalfDuration
		local near = function(a, b)
			return math.abs(a - b) < 1e-6
		end
		it("los peligros del estadio son un turno más del director, con su peso y nunca dos seguidos", function()
			local SH = Config.Arcade.StadiumHazards
			for _, st in Config.Stadiums.Order do
				local kinds = AR.directorKinds(st, Config)
				local n = 0
				for _, k in kinds do
					if k == "Estadio" then
						n += 1
					end
				end
				local has = SH and SH.ByStadium and SH.ByStadium[st] and #SH.ByStadium[st] > 0
				expect(n).toBe(has and D.HazardWeight or 0)
				expect(#kinds).toBe(#D.Kinds + n)
			end
			-- Bolsa con pesos: Estadio sale 2 de cada 6 veces y nunca dos seguidas.
			local order = { "Evento", "Balon", "Reto", "Artefacto", "Estadio", "Estadio" }
			for seed = 1, 60 do
				local r, bag, last, count = rng(seed), {}, nil, 0
				for _ = 1, #order * 10 do
					local k
					k, bag = AR.bagNext(bag, order, last, r)
					expect(k == last).toBe(false)
					if k == "Estadio" then
						count += 1
					end
					last = k
				end
				expect(count).toBe(20)
			end
		end)
		it("peligros por minuto de cada estadio (la pista de Disco es decorado)", function()
			expect(near(AR.periodicLoad("Playa", Config), 2)).toBeTruthy()
			expect(near(AR.periodicLoad("Tejado", Config), 3)).toBeTruthy()
			expect(near(AR.periodicLoad("Volcan", Config), 4)).toBeTruthy()
			expect(near(AR.periodicLoad("Disco", Config), 0)).toBeTruthy()
			expect(near(AR.periodicLoad("Nieve", Config), 0)).toBeTruthy()
		end)
		it("las horas de los peligros salen de su período (§3.23: la ola a los 30, 60, 90… s)", function()
			local ts = AR.periodicFireTimes("Playa", 0, 100, Config)
			expect(#ts).toBe(3)
			expect(ts[1]).toBe(30)
			expect(ts[3]).toBe(90)
			expect(#AR.periodicFireTimes("Nieve", 0, 300, Config)).toBe(0)
		end)
		it("nada del director a menos de HazardGap s de un peligro", function()
			local g = D.HazardGap
			expect(g >= 3).toBeTruthy()
			expect(AR.periodicClear("Playa", 30 - g + 0.1, 30 - g + 0.1, Config)).toBe(false)
			expect(AR.periodicClear("Playa", 30 + g + 0.1, 30 + g + 3, Config)).toBe(true)
			expect(AR.periodicClear("Nieve", 0, 300, Config)).toBe(true)
			-- En el estadio más cargado (un peligro cada 15 s) sigue habiendo hueco para un aviso.
			local free = false
			for t = 15, 30, 0.25 do
				free = free or AR.periodicClear("Volcan", t, t + D.Warning, Config)
			end
			expect(free).toBe(true)
		end)
		it("la calma se estira en los estadios con peligros (con tope) y se acorta en la recta final", function()
			expect(near(AR.calmMult(60, regEnd, 0, Config), 1)).toBeTruthy()
			expect(near(AR.calmMult(60, regEnd, 2, Config), 1 + 2 * D.HazardStretch.per)).toBeTruthy()
			expect(near(AR.calmMult(60, regEnd, 40, Config), D.HazardStretch.max)).toBeTruthy()
			expect(near(AR.calmMult(regEnd - 10, regEnd, 0, Config), D.Final.calmMult)).toBeTruthy()
			expect(near(AR.calmMult(regEnd + 5, regEnd, 0, Config), 1)).toBeTruthy() -- gol de oro: calma normal
			expect(D.Final.calmMult > 0 and D.Final.calmMult < 1).toBeTruthy()
			expect(D.Final.last <= Config.Match.HalfDuration).toBeTruthy()
			-- Ni en la recta final llega una dinámica tras otra: al menos 15 s de calma.
			expect(D.Calm[1] * D.Final.calmMult >= 15).toBeTruthy()
		end)
		it("directorNext con multiplicador y salto de obstáculos en la parte central de la calma", function()
			local r = rng(11)
			for _ = 1, 100 do
				local n = AR.directorNext(50, Config, r, 0.5)
				expect(n - 50 >= D.Calm[1] * 0.5 - 1e-9 and n - 50 <= D.Calm[2] * 0.5 + 1e-9).toBeTruthy()
				local h = AR.hopInCalm(100, 30, Config, r)
				expect(h >= 100 + 30 * D.Hops.at[1] - 1e-9 and h <= 100 + 30 * D.Hops.at[2] + 1e-9).toBeTruthy()
			end
			expect(D.Hops.at[1] > 0 and D.Hops.at[2] < 1).toBeTruthy()
		end)
		it("inicio tranquilo y ritmo del director ≤ 2,5 cosas por minuto (aviso + salto por ciclo)", function()
			expect(D.FirstAt >= 30).toBeTruthy()
			expect(D.Hops.first > D.FirstAt).toBeTruthy()
			expect(D.SecondHalfQuiet >= 10).toBeTruthy()
			-- Ciclo medio sin peligros: aviso + duración media de una dinámica con reloj + calma media.
			local sum, n = 0, 0
			for _, e in Config.Arcade.ArenaEvents.List do
				sum += e.duration
				n += 1
			end
			local meanDur = (sum / n + Config.Arcade.BallMutators.Duration + Config.Arcade.FieldChallenges.Duration) / 3
			local cycle = D.Warning + meanDur + (D.Calm[1] + D.Calm[2]) / 2
			expect(2 * 60 / cycle <= 2.5 + 1e-9).toBeTruthy()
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
