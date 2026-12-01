-- [U-16] Disparos altos (1-dic-2026): el techo y la pared sobre el larguero son bandas de goma que devuelven el
-- balón al campo; el larguero es un cilindro; el Supertiro sale raso.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local R = Config.Arcade.BallFeel.Rubber
	local HL = Config.Field.Length / 2

	describe("Bandas de goma [U-16]", function()
		it("un tiro que pega en el techo cerca de la portería vuelve al campo (y baja)", function()
			local vx, vy, vz = AR.ceilingBounce(HL * 0.8, 90, 40, 5, HL, Config)
			expect(vx < 0).toBeTruthy() -- iba hacia +x (portería), ahora vuelve
			expect(vy < 0).toBeTruthy()
			expect(math.abs(vx) <= 90 * R.backRestitution + 1e-9).toBeTruthy()
			expect(math.abs(vz) < 5).toBeTruthy()
			-- Igual en la otra portería.
			local vx2 = AR.ceilingBounce(-HL * 0.8, -90, 40, 0, HL, Config)
			expect(vx2 > 0).toBeTruthy()
		end)
		it("lejos de la portería el techo solo frena y rebota (sin invertir)", function()
			local vx, vy = AR.ceilingBounce(0, 90, 40, 0, HL, Config)
			expect(vx > 0 and vx < 90).toBeTruthy()
			expect(vy < 0).toBeTruthy()
		end)
		it("la pared sobre el larguero devuelve el balón hacia el campo y lo levanta un poco", function()
			local vx, vy = AR.bandBounce(80, -10, 0, 1, Config)
			expect(vx < 0).toBeTruthy()
			expect(vy > -10).toBeTruthy()
			-- Un balón que ya se aleja no se toca en x.
			local vx2 = AR.bandBounce(-30, 0, 0, 1, Config)
			expect(vx2).toBe(-30)
		end)
		it("el larguero rebota hacia el lado por el que llega el balón: nunca lo mete por debajo", function()
			local h, r = Config.Field.GoalHeight, Config.Ball.Diameter / 2
			-- Balón que llega de frente a la altura del larguero (centro un poco por encima): sale hacia arriba y atrás.
			local x, y, vx, vy, hit = AR.crossbarBounce(HL - r, h + 0.5, 80, 0, HL, h, r, 0.5, Config)
			expect(hit).toBe(true)
			expect(vx < 0).toBeTruthy()
			expect(y > h).toBeTruthy()
			-- Por debajo del larguero (centro bajo): sale hacia abajo, fuera de la portería (x ≤ línea).
			x, y, vx, vy, hit = AR.crossbarBounce(HL - r, h - 1, 80, 0, HL, h, r, 0.5, Config)
			expect(hit).toBe(true)
			expect(vx < 0).toBeTruthy()
			expect(x <= HL).toBeTruthy()
			-- Lejos del larguero, nada.
			local _, _, _, _, hit2 = AR.crossbarBounce(0, 2, 80, 0, HL, h, r, 0.5, Config)
			expect(hit2).toBe(false)
		end)
		it("el Supertiro sale más raso que un tiro normal y no llega al techo", function()
			local ct = Config.Arcade.Shot.chargeTime
			local _, sp, pitch = AR.shot(ct, nil, false, Config)
			local _, ssp, spitch = AR.shot(ct, nil, true, Config)
			expect(ssp > sp).toBeTruthy()
			expect(spitch < pitch).toBeTruthy()
			local vy = ssp * math.sin(math.rad(spitch))
			local apex = 4 + vy * vy / (2 * Config.Physics.Gravity)
			expect(apex + Config.Ball.Diameter / 2 < Config.Field.CeilingHeight).toBeTruthy()
		end)
	end)
end
