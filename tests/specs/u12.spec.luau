-- [U-12] Canchas más grandes (×1,5 y ×2) con porterías del mismo tamaño y obstáculos vivos que se mueven,
-- desaparecen y reaparecen en otro sitio (petición del propietario, 30-nov-2026).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local F = Config.Field
	local LO = Config.Arcade.LiveObstacles

	local function rng(seed)
		local s = seed
		return function()
			s = (s * 1103515245 + 12345) % 2147483648
			return s / 2147483648
		end
	end

	describe("Canchas Amplio y Gigante [U-12]", function()
		it("Amplio es 1,5 × la cancha de U-09 y Gigante el doble de largo y de ancho", function()
			local a = AR.playSize("Amplio", Config)
			local g = AR.playSize("Gigante", Config)
			expect(a / F.PlayScale).toBe(1.5)
			expect(g / F.PlayScale).toBe(2)
			expect(F.Length * g).toBe(448)
			expect(F.Width * g).toBe(256)
			expect((AR.playSize(nil, Config))).toBe(a)
		end)
		it("las porterías no cambian de tamaño", function()
			expect(F.GoalWidth).toBe(40)
			expect(F.GoalHeight).toBe(21)
		end)
		it("en las canchas grandes todos corren un poco más, nunca más que el sprint de Ranked", function()
			local _, ma = AR.playSize("Amplio", Config)
			local _, mg = AR.playSize("Gigante", Config)
			expect(ma > 1 and mg > ma and mg <= 1.3).toBeTruthy()
		end)
	end)

	describe("Obstáculos vivos [U-12]", function()
		it("la deriva nunca va más rápido que Drift.speed", function()
			local HL, HW = 56 * 4, 32 * 4
			local maxV = 0
			local px, pz = AR.driftOffset(0, 0.7, 14, HL, HW, Config)
			for i = 1, 2000 do
				local t = i * 0.01
				local x, z = AR.driftOffset(t, 0.7, 14, HL, HW, Config)
				maxV = math.max(maxV, math.sqrt((x - px) ^ 2 + (z - pz) ^ 2) / 0.01)
				px, pz = x, z
			end
			-- componentes ≤ speed cada una: el módulo ≤ speed·√2
			expect(maxV <= LO.Drift.speed * math.sqrt(2) + 1e-3).toBeTruthy()
			expect(maxV > 0.5).toBeTruthy()
		end)
		it("el salto avisa, deja de chocar, desaparece y vuelve a coserse", function()
			local H2 = LO.Hop
			local ph, solid, moved = AR.hopPhase(0, Config)
			expect(ph).toBe("Aviso")
			expect(solid).toBe(true)
			expect(moved).toBe(false)
			ph, solid = AR.hopPhase(H2.warn + 0.01, Config)
			expect(ph).toBe("Deshilando")
			expect(solid).toBe(false)
			ph, solid = AR.hopPhase(H2.warn + H2.fadeOut + 0.01, Config)
			expect(ph).toBe("Ausente")
			ph, solid, moved = AR.hopPhase(H2.warn + H2.fadeOut + H2.gone + 0.01, Config)
			expect(ph).toBe("Cosiendo")
			expect(solid).toBe(false)
			expect(moved).toBe(true)
			ph, solid = AR.hopPhase(AR.hopDuration(Config) + 0.01, Config)
			expect(ph).toBe("Solido")
			expect(solid).toBe(true)
		end)
		it("nunca reaparece en un área, en una banda, en el círculo central ni encima de alguien", function()
			local HL, HW = 56 * 3, 32 * 3
			local occ = { { x = 40, z = 10 }, { x = -40, z = -10 }, { x = 0, z = 0 } }
			local others = { { x = 80, z = 40 }, { x = -80, z = -40 } }
			local r = rng(11)
			local found = 0
			for _ = 1, 300 do
				local x, z = AR.pickHop(r, 3.2, HL, HW, occ, others, Config)
				if x then
					found += 1
					for _, p in { { x, z }, { -x, -z } } do
						expect(math.abs(p[1]) <= HL - F.AreaDepth - LO.Hop.areaMargin - 3.2).toBeTruthy()
						expect(math.abs(p[2]) <= HW - LO.Hop.edgeMargin - 3.2).toBeTruthy()
						expect(math.sqrt(p[1] ^ 2 + p[2] ^ 2) >= F.CenterCircleRadius + 3.2).toBeTruthy() -- fuera del círculo central
						for _, o in occ do
							expect(math.sqrt((o.x - p[1]) ^ 2 + (o.z - p[2]) ^ 2) >= LO.Hop.clearPlayer + 3.2).toBeTruthy()
						end
						for _, o in others do
							expect(math.sqrt((o.x - p[1]) ^ 2 + (o.z - p[2]) ^ 2) >= LO.Hop.clearOther).toBeTruthy()
						end
					end
				end
			end
			expect(found > 250).toBeTruthy()
		end)
		it("la deriva recortada nunca entra en un área y la pareja sigue en espejo", function()
			local HL, HW = 168, 96
			local x1, z1 = AR.clampObstacle(160, 95, 3.2, HL, HW, Config)
			local x2, z2 = AR.clampObstacle(-160, -95, 3.2, HL, HW, Config)
			expect(x1 <= HL - F.AreaDepth - 3.2).toBeTruthy()
			expect(z1 <= HW - 3.2).toBeTruthy()
			expect(x1 + x2).toBe(0)
			expect(z1 + z2).toBe(0)
		end)
		it("nunca en el círculo central y la deriva no aleja más de maxAmp [auditoría]", function()
			local cc = F.CenterCircleRadius
			expect(AR.hopSpotOk(cc, 0, 3.2, 168, 96, {}, {}, Config)).toBe(false)
			expect(AR.hopSpotOk(cc + 3.2 + LO.Hop.centerMargin + 0.5, 0, 3.2, 168, 96, {}, {}, Config)).toBe(true)
			local x, z = AR.clampObstacle(2, 1, 3.2, 168, 96, Config)
			expect(math.sqrt(x * x + z * z) >= cc + 3.2).toBeTruthy()
			local x2, z2 = AR.clampObstacle(-2, -1, 3.2, 168, 96, Config)
			expect(math.abs(x + x2) < 1e-9 and math.abs(z + z2) < 1e-9).toBeTruthy()
			for i = 0, 400 do
				local dx, dz = AR.driftOffset(i * 0.1, 0.3, 10, 224, 128, Config)
				expect(math.abs(dx) <= LO.Drift.maxAmp + 1e-9 and math.abs(dz) <= LO.Drift.maxAmp + 1e-9).toBeTruthy()
			end
			-- dos obstáculos a clearOther no se tocan aunque deriven uno hacia el otro
			expect(LO.Hop.clearOther >= 2 * LO.Drift.maxAmp + 2 * Config.Arcade.FieldFeatures.Bumpers.radius).toBeTruthy()
		end)
		it("sin sitio libre se queda donde estaba", function()
			local occ = {}
			for x = -60, 60, 4 do
				for z = -40, 40, 4 do
					table.insert(occ, { x = x, z = z })
				end
			end
			local x = AR.pickHop(rng(3), 3.2, 56, 32, occ, {}, Config)
			expect(x).toBe(nil)
		end)
		it("los carretes ruedan lejos de las áreas en las dos canchas", function()
			for _, name in F.PlaySizes.Order do
				local k = AR.playSize(name, Config)
				local HL = F.Length / 2 * k
				for _, lane in LO.Spools.lanes do
					expect(HL * lane + LO.Spools.radius < HL - F.AreaDepth - LO.Hop.areaMargin).toBeTruthy()
				end
				expect((LO.Spools.count[name] or 0) % 2).toBe(0) -- parejas espejo
			end
		end)
	end)
end
