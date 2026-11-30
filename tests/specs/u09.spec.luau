-- [U-09] Balón vivo, solo el campo grande, porterías un tercio más pequeñas, 4 habilidades por posición con
-- desbloqueo, pase apuntado, artefactos y modos del campo (petición del propietario, 30-nov-2026).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local A = Config.Arcade

	describe("Campo grande y porterías 40 × 21 [U-09]", function()
		it("solo existe el campo grande y las porterías son un tercio más pequeñas", function()
			expect(Config.Field.PlayScale).toBe(2)
			expect(Config.Field.GoalWidth).toBe(40)
			expect(Config.Field.GoalHeight).toBe(21)
			expect(Config.Field.GoalHeight < Config.Field.CeilingHeight).toBeTruthy()
		end)
		it("nadie entra en su propia portería; en la rival sí (trapogol)", function()
			local HL = Config.Field.Length / 2 * Config.Field.PlayScale
			expect(AR.maxPlayerX(-100, -1, true, HL, Config)).toBe(HL - 1.3)
			expect(AR.maxPlayerX(100, -1, true, HL, Config)).toBe(HL + Config.Field.GoalNetDepth - 1.3)
			expect(AR.maxPlayerX(100, -1, false, HL, Config)).toBe(HL - 1.3)
		end)
	end)

	describe("Balón vivo [U-09]", function()
		it("bota mucho más que el balón del DOC 02 y deja de botar despacio", function()
			expect(A.BallFeel.restitution > Config.Ball.Restitution).toBeTruthy()
			expect(AR.bounce(-30, nil, Config)).toBeNear(30 * A.BallFeel.restitution, 1e-9)
			expect(AR.bounce(-A.BallFeel.bounceMinVy * 0.5, nil, Config)).toBe(0)
			expect(A.BallFeel.endWallRestitution < A.BallFeel.wallRestitution).toBeTruthy()
		end)
		it("el cristal llega al techo: el balón siempre vuelve al juego", function()
			expect(A.BallFeel.cageHeight >= Config.Field.CeilingHeight).toBeTruthy()
		end)
		it("un balón muy rápido no se agarra (rebota), salvo el portero", function()
			expect(AR.catchable(A.BallFeel.catchMaxSpeed + 1, "Corredor", Config)).toBeFalsy()
			expect(AR.catchable(A.BallFeel.catchMaxSpeed + 1, "Ancla", Config)).toBeTruthy()
			expect(AR.catchable(20, "Corredor", Config)).toBeTruthy()
		end)
		it("balón caliente: avisa y quema al pasar de carryMax", function()
			expect(AR.hotBall(0.5, Config)).toBe("ok")
			expect(AR.hotBall(A.BallFeel.carryMax - A.BallFeel.carryWarn + 0.01, Config)).toBe("aviso")
			expect(AR.hotBall(A.BallFeel.carryMax, Config)).toBe("quema")
		end)
		it("patada al balón suelto: más carga = más fuerte y más alta; el Delantero pega más", function()
			local s0, p0 = AR.kick(0, "Corredor", Config)
			local s1, p1 = AR.kick(A.Shot.chargeTime, "Corredor", Config)
			local s2 = AR.kick(A.Shot.chargeTime, "Delantero", Config)
			expect(s0).toBe(A.BallFeel.kickSpeedMin)
			expect(s1).toBe(A.BallFeel.kickSpeedMax)
			expect(p1 > p0).toBeTruthy()
			expect(s2 > s1).toBeTruthy()
		end)
		it("la barra de fuerza va de un toque flojo a un cañonazo", function()
			local _, weak = AR.shot(0, "Corredor", false, Config)
			local _, strong = AR.shot(A.Shot.chargeTime, "Corredor", false, Config)
			expect(weak <= 30).toBeTruthy()
			expect(strong >= 100).toBeTruthy()
		end)
	end)

	describe("Pase apuntado [U-09]", function()
		it("la distancia crece al mantener y el Lanzador llega mucho más lejos", function()
			expect(AR.aimPassDistance(0, "Corredor", Config)).toBe(A.AimPass.minRange)
			expect(AR.aimPassDistance(A.AimPass.fillTime, "Corredor", Config)).toBe(A.AimPass.maxRange)
			expect(AR.aimPassDistance(A.AimPass.fillTime, "Lanzador", Config) > A.AimPass.maxRange * 1.5).toBeTruthy()
		end)
		it("la parábola cae justo en el punto (con gravedad y frenado del aire)", function()
			local g, k = Config.Physics.Gravity, A.BallFeel.damping
			local vx, vy, vz, T = AR.lobVelocity(60, 20, g, k, Config)
			-- Integra el vuelo y comprueba dónde cae.
			local x, y, z, t, dt = 0, 0, 0, 0, 1 / 600
			local cvx, cvy, cvz = vx, vy, vz
			while t < T do
				cvy -= g * dt
				x += cvx * dt
				y += cvy * dt
				z += cvz * dt
				local damp = math.exp(-k * dt)
				cvx *= damp
				cvz *= damp
				t += dt
			end
			expect(x).toBeNear(60, 0.6)
			expect(z).toBeNear(20, 0.3)
			expect(math.abs(y) < 0.5).toBeTruthy()
		end)
	end)

	describe("Habilidades por posición con desbloqueo [U-09]", function()
		it("cada posición tiene 4 habilidades que existen en Config y la primera es la de siempre", function()
			for _, pos in A.Positions.Order do
				local list = AR.abilitiesOf(pos, Config)
				expect(#list).toBe(4)
				expect(list[1]).toBe(A.Positions[pos].ability)
				for _, ab in list do
					expect(A.Abilities[ab] ~= nil).toBeTruthy()
				end
			end
		end)
		it("hay al menos 20 habilidades nuevas y dos posiciones nuevas", function()
			local n = 0
			for _ in A.Abilities do
				n += 1
			end
			expect(n >= 27).toBeTruthy()
			expect(A.Positions.Lanzador ~= nil and A.Positions.Electro ~= nil).toBeTruthy()
		end)
		it("se desbloquean jugando: 1 al empezar, 2 tras 1 partido, 3 tras 3 y 4 tras 6", function()
			expect(AR.unlockedAbilities(0, Config)).toBe(1)
			expect(AR.unlockedAbilities(1, Config)).toBe(2)
			expect(AR.unlockedAbilities(3, Config)).toBe(3)
			expect(AR.unlockedAbilities(5, Config)).toBe(3)
			expect(AR.unlockedAbilities(6, Config)).toBe(4)
		end)
		it("el portero tiene atraer, patadón y gigante; el muro solo frena lo que va a su portería", function()
			local k = AR.abilitiesOf("Ancla", Config)
			expect(
				table.find(k, "Atraer") ~= nil and table.find(k, "Patadon") ~= nil and table.find(k, "Gigante") ~= nil
			).toBeTruthy()
			expect(AR.muroBlocks(30, 1)).toBeTruthy()
			expect(AR.muroBlocks(-30, 1)).toBeFalsy()
		end)
		it("los bots llevan tantas habilidades como su nivel", function()
			for lvl, n in A.BotAbilities do
				expect(Config.Bots.Levels[lvl] ~= nil).toBeTruthy()
				expect(n >= 1 and n <= 4).toBeTruthy()
			end
		end)
		it("todo es de juego, nada de pago: ninguna habilidad aparece en el catálogo", function()
			local Catalog = H.shared("CatalogDefinitions")
			for _, item in Catalog.Items do
				if type(item) == "table" and item.id then
					expect(A.Abilities[item.id] == nil).toBeTruthy()
				end
			end
		end)
	end)

	describe("Artefactos y modos del campo [U-09]", function()
		it("cinco artefactos con aviso visual y doce modos del campo anunciados", function()
			expect(#A.Artifacts.Order).toBe(5)
			for _, n in A.Artifacts.Order do
				expect(A.Artifacts.List[n].icon ~= nil).toBeTruthy()
			end
			for _, n in { "Lava", "Terremoto", "Multibalon", "Canones", "Tormenta", "Hielo", "Cintas", "Disco" } do
				expect(table.find(A.ArenaEvents.Order, n) ~= nil).toBeTruthy()
			end
			expect(A.ArenaEvents.Warning >= Config.Stadiums.MinWarning).toBeTruthy()
		end)
		it("los elementos fijos del campo son simétricos (cañones, setas y placas)", function()
			local L, W = Config.Field.Length, Config.Field.Width
			for _, key in { "Cannons", "Bumpers", "BoostPads" } do
				local list = A.FieldFeatures[key].at
				for _, at in list do
					local found = false
					for _, q in list do
						if math.abs(q[1] - (L - at[1])) < 1e-6 and math.abs(q[2] - at[2]) < 1e-6 then
							found = true
						end
					end
					expect(found).toBeTruthy()
					expect(at[1] >= 0 and at[1] <= L and at[2] >= 0 and at[2] <= W).toBeTruthy()
				end
			end
		end)
	end)

	describe("Sensibilidad de controles y cámara [U-10]", function()
		it("el modo arcade arranca, frena y gira antes que el cuerpo del DOC 02", function()
			local Fe = A.Feel
			expect(Fe.accelTimeMult < 1 and Fe.brakeTimeMult < 1).toBeTruthy()
			expect(Fe.turnRateDeg > Config.Body.TurnRateDeg).toBeTruthy()
			expect(Fe.airControl > 0.35 and Fe.airControl <= 1).toBeTruthy()
			expect(Fe.kickReachBonus >= 0).toBeTruthy()
		end)
		it("joystick con zona muerta y curva razonables", function()
			expect(A.Feel.joyDeadZone > 0 and A.Feel.joyDeadZone < 0.3).toBeTruthy()
			expect(A.Feel.joyCurve >= 1 and A.Feel.joyCurve <= 2).toBeTruthy()
		end)
		it(
			"tres cámaras; la de por defecto sigue al balón y el campo de visión es mayor que el del DOC 05",
			function()
				local Cam = A.Camera
				expect(#Cam.modes).toBe(3)
				expect(table.find(Cam.modes, Cam.defaultMode) ~= nil).toBeTruthy()
				expect(Cam.fov[Cam.defaultFov] > Config.Camera.FOV).toBeTruthy()
				expect(Cam.fov.Normal < Cam.fov.Amplio and Cam.fov.Amplio < Cam.fov.MuyAmplio).toBeTruthy()
				expect(Cam.ballCamRate > 0 and Cam.ballCamMinDist > 0).toBeTruthy()
			end
		)
	end)
end
