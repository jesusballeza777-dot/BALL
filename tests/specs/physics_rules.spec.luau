-- Pruebas de reglas físicas y de juego: DOC 02, DOC 04, QA-01, QA-02, contrato DOC 06 §6.3.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local V3 = H.roblox.Vector3
	local Config = H.shared("Config")
	local GrabValidator = H.shared("Logic/GrabValidator")
	local Geometry = H.shared("Util/Geometry")
	local BodyStates = H.shared("Logic/BodyStates")
	local HandMatrix = H.shared("Logic/HandMatrix")
	local TackleRules = H.shared("Logic/TackleRules")
	local FoulRules = H.shared("Logic/FoulRules")
	local CatapultLogic = H.shared("Logic/CatapultLogic")
	local ChainLogic = H.shared("Logic/ChainLogic")
	local m = Config.Units.m

	describe("Config versionada (DOC 02 §2.7)", function()
		it("valores iniciales del documento", function()
			expect(Config.Body.RunSpeed).toBe(16)
			expect(Config.Body.SprintSpeed).toBe(22)
			expect(Config.Body.StumbleThreshold).toBe(18)
			expect(Config.Body.FallThreshold).toBe(30)
			expect(Config.Hands.GripForce).toBe(1.0)
			expect(Config.Catapult.ChargeMin).toBe(0.4)
			expect(Config.Catapult.ChargeMax).toBe(1.2)
			expect(Config.Ball.Restitution).toBe(0.35)
			expect(Config.Body.GetUpAuto).toBe(1.2)
			expect(Config.Ball.MassRatio).toBe(0.6)
		end)
		it("valores dentro de sus rangos", function()
			local b = Config.Body
			expect(b.RunSpeed >= b.RunSpeedRange[1] and b.RunSpeed <= b.RunSpeedRange[2]).toBeTruthy()
			expect(b.SprintSpeed >= b.SprintSpeedRange[1] and b.SprintSpeed <= b.SprintSpeedRange[2]).toBeTruthy()
			expect(Config.Ball.Restitution <= 0.5).toBeTruthy()
		end)
		it("es de solo lectura (DOC 06 §6.3)", function()
			local ok = pcall(function()
				(Config.Body :: any).RunSpeed = 99
			end)
			expect(ok).toBeFalsy()
		end)
		it("cruzar el campo en 6–8 s (criterio de carrera)", function()
			local t = Config.Field.Length / Config.Body.RunSpeed
			expect(t >= 6 and t <= 8).toBeTruthy()
		end)
		it("la portería es más profunda que el balón (puede cruzar entero)", function()
			expect(Config.Field.GoalDepth > Config.Ball.Diameter).toBeTruthy()
		end)
	end)

	describe("QA-01 · Agarre (contrato Grab: ≤ 2,4 m, cono, resistencia, 2 manos)", function()
		local function req(origin, facing, target, extra)
			local r = {
				origin = origin,
				facing = facing,
				targetPoint = target,
				targetRadius = 0,
				kind = "Balon",
				otherHandKind = "Libre",
				stamina = 100,
				rivalHandsOnTarget = 0,
				bodyCanUseHands = true,
				isAssist = false,
			}
			for k, v in extra or {} do
				r[k] = v
			end
			return r
		end
		it("acepta un objetivo delante a 2 m", function()
			local ok = GrabValidator.validate(req(V3.zero, V3.new(0, 0, -1), V3.new(0, 0, -m(2))), Config)
			expect(ok).toBeTruthy()
		end)
		it("rechaza a 2,5 m (servidor 2,4 m)", function()
			local ok, why = GrabValidator.validate(req(V3.zero, V3.new(0, 0, -1), V3.new(0, 0, -m(2.5))), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("distancia")
		end)
		it("rechaza fuera del cono", function()
			local ok, why = GrabValidator.validate(req(V3.zero, V3.new(0, 0, -1), V3.new(m(1.5), 0, 0)), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("cono")
		end)
		it("mide hasta la superficie del balón (2,4 m de diámetro)", function()
			local r = Config.Ball.Diameter / 2
			local ok = GrabValidator.validate(req(V3.zero, V3.new(0, 0, -1), V3.new(0, 0, -(r + m(2.0))), { targetRadius = r }), Config)
			expect(ok).toBeTruthy()
		end)
		it("sin resistencia no se sujeta a un rival", function()
			local ok, why = GrabValidator.validate(req(V3.zero, V3.new(0, 0, -1), V3.new(0, 0, -3), { kind = "Rival", stamina = 0 }), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("resistencia")
		end)
		it("nadie tiene encima más de 2 manos rivales", function()
			local ok, why = GrabValidator.validate(req(V3.zero, V3.new(0, 0, -1), V3.new(0, 0, -3), { kind = "Rival", rivalHandsOnTarget = 2 }), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("dos_manos")
		end)
		it("1.000 intentos manipulados → 0 agarres a más de 3 m", function()
			local rng = H.Random.new(20261128)
			local accepted, acceptedFar = 0, 0
			for i = 1, 1000 do
				local origin = V3.new(rng:NextNumber(-60, 60), rng:NextNumber(0, 10), rng:NextNumber(-36, 36))
				local facing = V3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
				local target
				local mode = i % 5
				if mode == 0 then
					target = origin + V3.new(rng:NextNumber(-200, 200), rng:NextNumber(-20, 20), rng:NextNumber(-200, 200))
				elseif mode == 1 then
					target = origin + facing.Unit * rng:NextNumber(m(2.4), m(50)) -- justo fuera
				elseif mode == 2 then
					target = V3.new(0 / 0, 0, 0) -- NaN
				elseif mode == 3 then
					target = origin + V3.new(math.huge, 0, 0)
				else
					target = origin + facing.Unit * rng:NextNumber(0, m(6))
				end
				local radius = if i % 7 == 0 then rng:NextNumber(-50, 50) else 0 -- radio manipulado
				local ok = GrabValidator.validate(req(origin, facing, target, { targetRadius = radius, kind = "Rival" }), Config)
				if ok then
					accepted += 1
					local surface = (target - origin).Magnitude - math.max(radius, 0)
					if surface > m(3) then
						acceptedFar += 1
					end
				end
			end
			expect(acceptedFar).toBe(0)
			expect(accepted > 0).toBeTruthy() -- los legítimos sí pasan
		end)
	end)

	describe("QA-02 · Gol por cruce del plano (todo el balón)", function()
		local r = Config.Ball.Diameter / 2
		local gx = Config.Field.Length / 2
		local hw = Config.Field.GoalWidth / 2
		it("no es gol si solo cruza la mitad", function()
			expect(Geometry.ballFullyCrossed(V3.new(gx + r * 0.5, r, 0), r, gx, 1, hw, Config.Field.GoalHeight, 0)).toBeFalsy()
		end)
		it("es gol cuando cruza entero", function()
			expect(Geometry.ballFullyCrossed(V3.new(gx + r + 0.01, r, 0), r, gx, 1, hw, Config.Field.GoalHeight, 0)).toBeTruthy()
		end)
		it("no es gol por fuera del poste", function()
			expect(Geometry.ballFullyCrossed(V3.new(gx + r + 1, r, hw + 1), r, gx, 1, hw, Config.Field.GoalHeight, 0)).toBeFalsy()
		end)
		it("simétrico en la portería contraria", function()
			expect(Geometry.ballFullyCrossed(V3.new(-gx - r - 0.01, r, 0), r, -gx, -1, hw, Config.Field.GoalHeight, 0)).toBeTruthy()
		end)
		it("determinista: misma entrada, misma decisión en 1.000 evaluaciones", function()
			local first = Geometry.ballFullyCrossed(V3.new(gx + r, r, 3), r, gx, 1, hw, Config.Field.GoalHeight, 0)
			for _ = 1, 1000 do
				expect(Geometry.ballFullyCrossed(V3.new(gx + r, r, 3), r, gx, 1, hw, Config.Field.GoalHeight, 0)).toBe(first)
			end
		end)
	end)

	describe("Cuerpo (DOC 02 §2.1)", function()
		it("todas las aristas del diagrama son legales", function()
			for _, e in BodyStates.DiagramEdges do
				expect(BodyStates.canTransition(e[1], e[2])).toBeTruthy()
			end
		end)
		it("Caído solo sale a Levantándose", function()
			expect(BodyStates.canTransition("Caido", "Erguido")).toBeFalsy()
			expect(BodyStates.canTransition("Caido", "Levantandose")).toBeTruthy()
		end)
		it("umbrales 18 / 30", function()
			expect(BodyStates.classifyImpact(17, 18, 30)).toBe("none")
			expect(BodyStates.classifyImpact(18, 18, 30)).toBe("stumble")
			expect(BodyStates.classifyImpact(30, 18, 30)).toBe("fall")
			expect(BodyStates.classifyImpact(30, 18, 30, 1.5)).toBe("stumble") -- centro de cadena
		end)
		it("giro > 120° a toda velocidad provoca tambaleo", function()
			expect(BodyStates.isSharpTurn(21, 22, 0.85, 130, 120)).toBeTruthy()
			expect(BodyStates.isSharpTurn(21, 22, 0.85, 110, 120)).toBeFalsy()
			expect(BodyStates.isSharpTurn(12, 22, 0.85, 170, 120)).toBeFalsy()
		end)
		it("levantarse: solo a 1,2 s, con botón, o 0,4 s con ayuda", function()
			local B = Config.Body
			expect((BodyStates.getUpReady(1.19, false, nil, B))).toBeFalsy()
			expect((BodyStates.getUpReady(1.2, false, nil, B))).toBeTruthy()
			expect((BodyStates.getUpReady(0.5, true, nil, B))).toBeTruthy()
			expect((BodyStates.getUpReady(0.41, false, 0.4, B))).toBeTruthy()
			-- placador fallido: caído 0,8 s aunque pulse
			expect((BodyStates.getUpReady(0.6, true, nil, B, 0.8))).toBeFalsy()
			expect((BodyStates.getUpReady(0.8, true, nil, B, 0.8))).toBeTruthy()
		end)
	end)

	describe("Matriz de dos manos (DOC 02 §2.2)", function()
		local cases = {
			{ "Libre", "Libre", "Correr" },
			{ "Libre", "Balon", "LlevarLado" },
			{ "Libre", "Companero", "Remolcar" },
			{ "Libre", "Rival", "Forcejeo" },
			{ "Libre", "Estructura", "Colgarse" },
			{ "Balon", "Balon", "Abrazo" },
			{ "Balon", "Companero", "PaseManoAMano" },
			{ "Balon", "Rival", "Prohibido" },
			{ "Balon", "Estructura", "Anclarse" },
			{ "Companero", "Companero", "Cadena" },
			{ "Companero", "Rival", "MurallaActiva" },
			{ "Companero", "Estructura", "AnclaCadena" },
			{ "Rival", "Rival", "FaltaDoble" },
			{ "Estructura", "Estructura", "Escalar" },
		}
		for _, c in cases do
			it(c[1] .. " + " .. c[2] .. " = " .. c[3], function()
				expect(HandMatrix.resolve(c[1], c[2])).toBe(c[3])
				expect(HandMatrix.resolve(c[2], c[1])).toBe(c[3]) -- simétrica
			end)
		end
		it("las dos manos sobre el mismo compañero = Catapulta", function()
			expect(HandMatrix.resolve("Companero", "Companero", true)).toBe("Catapulta")
		end)
		it("abrazo: −20 % y sin sprint; de lado: −10 %", function()
			expect(HandMatrix.effect("Abrazo").speed).toBe(0.8)
			expect(HandMatrix.effect("Abrazo").sprint).toBe(false)
			expect(HandMatrix.effect("LlevarLado").speed).toBe(0.9)
		end)
	end)

	describe("Placajes (DOC 02 §2.3)", function()
		it("clasificación", function()
			expect(TackleRules.classify(true, 0, 22, 0.7)).toBe("Plancha")
			expect(TackleRules.classify(false, 16, 22, 0.7)).toBe("Carrera")
			expect(TackleRules.classify(false, 15, 22, 0.7)).toBe("Empujon")
		end)
		it("en carrera: el balón cae salvo si va abrazado", function()
			expect(TackleRules.outcome("Carrera", true, false, Config).dropBall).toBeTruthy()
			expect(TackleRules.outcome("Carrera", true, true, Config).dropBall).toBeFalsy()
		end)
		it("en carrera fallido: placador caído 0,8 s", function()
			expect(TackleRules.outcome("Carrera", false, false, Config).tacklerDown).toBe(0.8)
		end)
		it("plancha: placador caído 1,5 s", function()
			expect(TackleRules.outcome("Plancha", true, false, Config).tacklerDown).toBe(1.5)
		end)
		it("doble: derribo y balón suelto aunque vaya abrazado", function()
			local o = TackleRules.outcome("Doble", true, true, Config)
			expect(o.dropBall and o.forceDrop).toBeTruthy()
		end)
		it("doble solo con 2 placadores distintos en < 0,3 s", function()
			expect(TackleRules.isDouble(10.0, "a", 10.29, "b", 0.3)).toBeTruthy()
			expect(TackleRules.isDouble(10.0, "a", 10.31, "b", 0.3)).toBeFalsy()
			expect(TackleRules.isDouble(10.0, "a", 10.1, "a", 0.3)).toBeFalsy()
		end)
	end)

	describe("Las 5 faltas se detectan (DOC 04 §4.2, contrato Rules)", function()
		it("placaje fantasma (sin balón y balón a > 6 m)", function()
			expect(TackleRules.foulFor("Carrera", false, m(7), V3.new(0, 0, -1), V3.new(0, 0, 1), Config)).toBe("PlacajeFantasma")
			expect(TackleRules.foulFor("Carrera", false, m(5), V3.new(0, 0, -1), V3.new(0, 0, 1), Config)).toBe(nil)
		end)
		it("placaje por la espalda en sprint", function()
			-- objetivo mira a -Z; el placador viene de +Z (por detrás) → vector placador→objetivo = -Z
			expect(TackleRules.foulFor("Carrera", true, 0, V3.new(0, 0, -1), V3.new(0, 0, -1), Config)).toBe("PlacajeEspalda")
			expect(TackleRules.foulFor("Carrera", true, 0, V3.new(0, 0, -1), V3.new(0, 0, 1), Config)).toBe(nil)
		end)
		it("sujeción doble de más de 1,5 s", function()
			expect(FoulRules.doubleHoldExceeded(1.49, false, Config)).toBeFalsy()
			expect(FoulRules.doubleHoldExceeded(1.51, false, Config)).toBeTruthy()
			expect(FoulRules.doubleHoldExceeded(1.9, true, Config)).toBeFalsy()
		end)
		it("muralla en el área propia", function()
			expect(FoulRules.wallInOwnArea(true, true)).toBeTruthy()
			expect(FoulRules.wallInOwnArea(true, false)).toBeFalsy()
		end)
		it("sujetar a un rival caído", function()
			expect(FoulRules.holdingFallen(true, 0, true, Config)).toBeTruthy()
			expect(FoulRules.holdingFallen(true, 0.1, false, Config)).toBeFalsy()
			expect(FoulRules.holdingFallen(true, 0.3, false, Config)).toBeTruthy()
		end)
		it("tres faltas = 20 s en el banquillo; registro completo", function()
			local f = FoulRules.new(Config)
			f:record(1, "p1", "A", "PlacajeFantasma")
			f:record(2, "p1", "A", "SujecionDoble")
			local e = f:record(3, "p1", "A", "SujetarCaido")
			expect(e.sinBin).toBeTruthy()
			expect(e.awardedTo).toBe("B")
			expect(f:isInSinBin("p1", 22.9)).toBeTruthy()
			expect(f:isInSinBin("p1", 23.1)).toBeFalsy()
			expect(#f.log).toBe(3)
		end)
	end)

	describe("Catapulta (DOC 02 §2.4)", function()
		it("Propuesta los primeros 0,3 s, luego Carga", function()
			expect(CatapultLogic.phase(0.2, Config)).toBe("Propuesta")
			expect(CatapultLogic.phase(0.31, Config)).toBe("Carga")
			expect(CatapultLogic.canCancel(0.3, Config)).toBeTruthy()
			expect(CatapultLogic.canCancel(0.31, Config)).toBeFalsy()
		end)
		it("carga mínima 0,4 s y máxima 1,2 s", function()
			expect(CatapultLogic.chargeFraction(0.39, 1, Config)).toBe(nil)
			expect(CatapultLogic.chargeFraction(0.4, 1, Config)).toBe(0)
			expect(CatapultLogic.chargeFraction(1.2, 1, Config)).toBe(1)
			expect(CatapultLogic.chargeFraction(2.0, 1, Config)).toBe(1)
		end)
		it("el Muelle carga un 20 % más rápido", function()
			local rate = CatapultLogic.chargeRate("Muelle", Config)
			expect(rate).toBeNear(1.2)
			expect(CatapultLogic.chargeFraction(1.0, rate, Config)).toBe(1)
			expect(CatapultLogic.chargeFraction(1.0, 1, Config) < 1).toBeTruthy()
		end)
		it("Trapogol solo con balón y a ≤ 15 m", function()
			local flight = { hadBall = true, team = "A", launchDistanceToGoal = m(14), landedAt = nil }
			expect(CatapultLogic.isTrapogol(flight, "A", 0, Config)).toBeTruthy()
			flight.launchDistanceToGoal = m(16)
			expect(CatapultLogic.isTrapogol(flight, "A", 0, Config)).toBeFalsy()
			flight.launchDistanceToGoal = m(10)
			flight.hadBall = false
			expect(CatapultLogic.isTrapogol(flight, "A", 0, Config)).toBeFalsy()
		end)
	end)

	describe("Cadena y muralla (DOC 02 §2.4)", function()
		it("extremos y centro", function()
			local comps = ChainLogic.components({ { 1, 2 }, { 2, 3 } })
			expect(#comps).toBe(1)
			local ex, ce = ChainLogic.roles(comps[1])
			expect(#ex).toBe(2)
			expect(#ce).toBe(1)
			expect(ce[1]).toBe(2)
		end)
		it("máximo 4 eslabones", function()
			expect(ChainLogic.wouldExceed({ { 1, 2 }, { 2, 3 }, { 3, 4 } }, 4, 5, 4)).toBeTruthy()
			expect(ChainLogic.wouldExceed({ { 1, 2 }, { 2, 3 } }, 3, 4, 4)).toBeFalsy()
		end)
		it("látigo: extremo opuesto", function()
			local far, d = ChainLogic.farthest({ { 1, 2 }, { 2, 3 }, { 3, 4 } }, 1)
			expect(far).toBe(4)
			expect(d).toBe(3)
		end)
		it("la muralla dura como máximo 4 s", function()
			expect((ChainLogic.wallShouldEnd(0, 3.9, 50, 2, Config))).toBeFalsy()
			expect((ChainLogic.wallShouldEnd(0, 4.0, 50, 2, Config))).toBeTruthy()
			expect((ChainLogic.wallShouldEnd(0, 1, 0, 2, Config))).toBeTruthy()
		end)
		it("drenaje 1,5× ≈ 4 s de resistencia completa (coherencia)", function()
			local drain = Config.Body.Stamina.SprintDrain * Config.Wall.StaminaMultiplier
			local seconds = Config.Body.Stamina.Max / drain
			expect(seconds >= 3 and seconds <= 4.5).toBeTruthy()
		end)
	end)
end
