-- Pruebas de reglas físicas y de juego (Vol. II): DOC 02 §2.10–2.14, DOC 04 reglas 7–14, QA-01 y QA-08…QA-18, QA-32.
-- Todas las distancias en studs (E-01: 1 stud = 28 cm).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local V3 = H.roblox.Vector3
	local Config = H.shared("Config")
	local GrabValidator = H.shared("Logic/GrabValidator")
	local BodyStates = H.shared("Logic/BodyStates")
	local HandMatrix = H.shared("Logic/HandMatrix")
	local TackleRules = H.shared("Logic/TackleRules")
	local FoulRules = H.shared("Logic/FoulRules")
	local CatapultLogic = H.shared("Logic/CatapultLogic")
	local ChainLogic = H.shared("Logic/ChainLogic")
	local Scoring = H.shared("Logic/Scoring")

	describe("Config v2 (Vol. II §0.2: todos los valores viven en Config)", function()
		it("E-01: la unidad es el stud (1 stud = 28 cm)", function()
			expect(Config.Units.Unit).toBe("stud")
			expect(Config.Units.CentimetersPerStud).toBe(28)
		end)
		it("E-02: Blandito de 6 studs y balón de 8", function()
			expect(Config.Body.Height).toBe(6)
			expect(Config.Ball.Diameter).toBe(8)
			expect(Config.BodyParts.JointsPerBlandito).toBe(14)
		end)
		it("valores iniciales del documento", function()
			expect(Config.Body.RunSpeed).toBe(16)
			expect(Config.Body.SprintSpeed).toBe(22)
			expect(Config.Body.StumbleThreshold).toBe(18)
			expect(Config.Body.FallThreshold).toBe(30)
			expect(Config.Catapult.ChargeMin).toBe(0.4)
			expect(Config.Catapult.ChargeMax).toBe(1.2)
			expect(Config.Ball.Restitution).toBe(0.35)
			expect(Config.Body.GetUpAuto).toBe(1.2)
			expect(Config.Tackle.NonCarrierBallMax).toBe(21)
		end)
		it("PH-01…PH-77: cada parámetro está dentro de su rango", function()
			local n = 0
			for id, def in Config.PH do
				local v = Config.ph(id)
				expect(type(v)).toBe("number")
				if v < def.range[1] - 1e-9 or v > def.range[2] + 1e-9 then
					error(
						string.format(
							"%s = %s fuera de [%s, %s]",
							id,
							tostring(v),
							tostring(def.range[1]),
							tostring(def.range[2])
						)
					)
				end
				n += 1
			end
			expect(n >= 50).toBeTruthy()
		end)
		it("es de solo lectura (DOC 06 §6.3)", function()
			local ok = pcall(function()
				(Config.Body :: any).RunSpeed = 99
			end)
			expect(ok).toBeFalsy()
		end)
		it("E-04: cruzar los 112 studs en 7 s corriendo y 5,1 s en sprint", function()
			expect(Config.Field.Length).toBe(112)
			expect(Config.Field.Width).toBe(64)
			expect(Config.Field.Length / Config.Body.RunSpeed).toBeNear(7, 1e-9)
			expect(Config.Field.Length / Config.Body.SprintSpeed).toBeNear(5.09, 0.01)
		end)
		it("P-40: la red elástica deja entrar el balón entero (más profunda que 8 studs)", function()
			expect(Config.Field.GoalNetDepth > Config.Ball.Diameter).toBeTruthy()
		end)
		it("el salto se deriva de la altura y la gravedad (v = √(2gh))", function()
			expect(Config.Body.JumpPower).toBeNear(math.sqrt(2 * Config.Physics.Gravity * Config.Body.JumpHeight), 1e-9)
		end)
	end)

	describe("QA-01 · Agarre (E-03: asistido 4 studs, servidor 5 + 1, QA a 6)", function()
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
		local fwd = V3.new(0, 0, -1)
		it("el servidor acepta un objetivo delante a 3 studs", function()
			expect(GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -3)), Config)).toBeTruthy()
		end)
		it("asistido: 3,9 sí y 4,5 no; el servidor acepta 4,5 (latencia)", function()
			expect(GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -3.9), { isAssist = true }), Config)).toBeTruthy()
			local ok, why = GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -4.5), { isAssist = true }), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("distancia")
			expect(GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -4.5)), Config)).toBeTruthy()
		end)
		it("rechaza a 6,5 studs", function()
			local ok, why = GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -6.5)), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("distancia")
		end)
		it("rechaza fuera del cono", function()
			local ok, why = GrabValidator.validate(req(V3.zero, fwd, V3.new(3, 0, 0)), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("cono")
		end)
		it("mide hasta la superficie del balón (esfera de 8 studs)", function()
			local r = Config.Ball.Diameter / 2
			expect(GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -(r + 3)), { targetRadius = r }), Config)).toBeTruthy()
		end)
		it("sin resistencia no se sujeta a un rival; nunca más de 2 manos rivales", function()
			local ok, why =
				GrabValidator.validate(req(V3.zero, fwd, V3.new(0, 0, -3), { kind = "Rival", stamina = 0 }), Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("resistencia")
			ok, why = GrabValidator.validate(
				req(V3.zero, fwd, V3.new(0, 0, -3), { kind = "Rival", rivalHandsOnTarget = 2 }),
				Config
			)
			expect(ok).toBeFalsy()
			expect(why).toBe("dos_manos")
		end)
		it("1.000 intentos manipulados → 0 agarres a más de 6 studs", function()
			local rng = H.Random.new(20261128)
			local acceptedFar = 0
			for i = 1, 1000 do
				local origin = V3.new(rng:NextNumber(-56, 56), rng:NextNumber(0, 10), rng:NextNumber(-32, 32))
				local facing = V3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
				local target
				local mode = i % 5
				if mode == 0 then
					target = origin
						+ V3.new(rng:NextNumber(-200, 200), rng:NextNumber(-20, 20), rng:NextNumber(-200, 200))
				elseif mode == 1 then
					target = origin + facing.Unit * rng:NextNumber(6, 60)
				elseif mode == 2 then
					target = V3.new(0 / 0, 0, 0)
				elseif mode == 3 then
					target = origin + V3.new(math.huge, 0, 0)
				else
					target = origin + facing.Unit * rng:NextNumber(0, 9)
				end
				local radius = if i % 7 == 0 then rng:NextNumber(-50, 50) else 0
				local ok = GrabValidator.validate(
					req(origin, facing, target, { targetRadius = radius, kind = "Rival" }),
					Config
				)
				if ok then
					local d = (target - origin).Magnitude - math.max(radius, 0)
					if d > Config.Hands.QARejectRange then
						acceptedFar += 1
					end
				end
			end
			expect(acceptedFar).toBe(0)
		end)
		it("mano tendida (D-20): compañero a ≤ 6 studs", function()
			local idx = GrabValidator.reachOut(V3.zero, { V3.new(10, 0, 0), V3.new(5, 0, 0) }, Config)
			expect(idx).toBe(2)
			expect(GrabValidator.reachOut(V3.zero, { V3.new(9, 0, 0) }, Config)).toBe(nil)
		end)
	end)

	describe("Matriz de dos manos (DOC 02 §2.12, 16 filas)", function()
		it("las 16 combinaciones tienen fila y efecto", function()
			local rows = {}
			for _, a in HandMatrix.Kinds do
				for _, b in HandMatrix.Kinds do
					local combo = HandMatrix.resolve(a, b)
					expect(HandMatrix.Row[combo] ~= nil).toBeTruthy()
					expect(HandMatrix.Effects[combo] ~= nil).toBeTruthy()
					rows[HandMatrix.Row[combo]] = true
				end
			end
			rows[HandMatrix.Row[HandMatrix.resolve("Companero", "Companero", true)]] = true
			for r = 1, 16 do
				expect(rows[r]).toBe(true)
			end
		end)
		it("fila 13: dos manos en el MISMO compañero = catapulta; en dos distintos = cadena", function()
			expect(HandMatrix.resolve("Companero", "Companero", true)).toBe("Catapulta")
			expect(HandMatrix.resolve("Companero", "Companero", false)).toBe("Cadena")
		end)
		it("D-14: balón + rival = Apartar (acción instantánea, no sujeción)", function()
			expect(HandMatrix.resolve("Balon", "Rival")).toBe("Apartar")
			expect(HandMatrix.allowed("Balon", "Rival")).toBeFalsy()
			expect(HandMatrix.Effects.Apartar.cooldown).toBe(Config.Hands.ApartarCooldown)
		end)
		it("QA-08: mano izquierda en el balón y derecha en un compañero → las dos activas", function()
			expect(HandMatrix.resolve("Balon", "Companero")).toBe("PaseManoAMano")
			expect(HandMatrix.allowed("Balon", "Companero")).toBeTruthy()
		end)
		it("QA-09: sujetar a un rival con una mano se suelta sola a los 2,0 s", function()
			expect(HandMatrix.Effects.Sujetar.maxTime).toBe(2.0)
			expect(Config.Hands.RivalHoldMax).toBe(2.0)
		end)
		it("QA-10: sujeción doble de 1,6 s = falta (a partir de 1,5 s)", function()
			expect(FoulRules.doubleHoldExceeded(1.6, false, Config)).toBeTruthy()
			expect(FoulRules.doubleHoldExceeded(1.4, false, Config)).toBeFalsy()
			expect(FoulRules.doubleHoldExceeded(1.6, true, Config)).toBeFalsy() -- una sola vez
		end)
		it("la resistencia: sujetar a un rival gasta el doble", function()
			local S = Config.Body.Stamina
			expect(HandMatrix.staminaCost("Correr", S)).toBe(0)
			expect(HandMatrix.staminaCost("Remolcar", S)).toBe(S.HandCost.Baja)
			expect(HandMatrix.staminaCost("Colgarse", S)).toBe(S.HandCost.Media)
		end)
	end)

	describe("Placajes (DOC 02 §2.3; reglas 10–11)", function()
		local sprint = Config.Body.SprintSpeed
		it("tipo según el estado: plancha en el aire, carrera ≥ 70 % del sprint, si no empujón", function()
			expect(TackleRules.classify(true, 0, sprint, 0.7)).toBe("Plancha")
			expect(TackleRules.classify(false, 16, sprint, 0.7)).toBe("Carrera")
			expect(TackleRules.classify(false, 10, sprint, 0.7)).toBe("Empujon")
		end)
		it("QA-11: el empujón no quita el balón; la carrera sí salvo abrazado; el doble siempre", function()
			expect(TackleRules.outcome("Empujon", true, false, Config).dropBall).toBeFalsy()
			expect(TackleRules.outcome("Carrera", true, true, Config).dropBall).toBeFalsy()
			expect(TackleRules.outcome("Carrera", true, false, Config).dropBall).toBeTruthy()
			expect(TackleRules.outcome("Doble", true, true, Config).forceDrop).toBeTruthy()
		end)
		it("QA-12: placar a un jugador sin balón es legal a 20 studs del balón y falta a 22", function()
			local look, from = V3.new(0, 0, -1), V3.new(0, 0, 1)
			expect(TackleRules.foulFor("Empujon", false, 20, look, from, Config)).toBe(nil)
			expect(TackleRules.foulFor("Empujon", false, 21, look, from, Config)).toBe(nil)
			expect(TackleRules.foulFor("Empujon", false, 22, look, from, Config)).toBe("PlacajeFantasma")
		end)
		it("D-16: por la espalda solo es falta EN CARRERA a un jugador SIN balón", function()
			local look = V3.new(0, 0, -1)
			local fromBehind = V3.new(0, 0, -1) -- el placador viene de atrás: objetivo − placador apunta hacia delante
			expect(TackleRules.foulFor("Carrera", false, 5, look, fromBehind, Config)).toBe("PlacajeEspalda")
			expect(TackleRules.foulFor("Carrera", true, 5, look, fromBehind, Config)).toBe(nil)
			expect(TackleRules.foulFor("Empujon", false, 5, look, fromBehind, Config)).toBe(nil)
			expect(TackleRules.foulFor("Carrera", false, 5, look, V3.new(0, 0, 1), Config)).toBe(nil) -- de frente
		end)
		it("placaje doble: dos placadores distintos en < 0,3 s", function()
			expect(TackleRules.isDouble(1.0, "a", 1.25, "b", Config.Tackle.DoubleWindow)).toBeTruthy()
			expect(TackleRules.isDouble(1.0, "a", 1.35, "b", Config.Tackle.DoubleWindow)).toBeFalsy()
			expect(TackleRules.isDouble(1.0, "a", 1.1, "a", Config.Tackle.DoubleWindow)).toBeFalsy()
		end)
		it("un placaje en carrera a un eslabón central rompe la cadena", function()
			expect(TackleRules.breaksChain("Carrera", true)).toBeTruthy()
			expect(TackleRules.breaksChain("Empujon", true)).toBeFalsy()
		end)
	end)

	describe("Estados del cuerpo (DOC 02 §2.11: 11 estados)", function()
		it("hay 11 estados y todas las aristas de la tabla son legales", function()
			expect(#BodyStates.States).toBe(11)
			for _, e in BodyStates.DiagramEdges do
				if not BodyStates.canTransition(e[1], e[2]) then
					error("Arista de la tabla no legal: " .. e[1] .. " → " .. e[2])
				end
			end
			expect(BodyStates.canTransition("Expulsado", "Caido")).toBeFalsy()
		end)
		it("QA-13: no hay derribo durante Levantándose ni en la protección de 0,5 s", function()
			expect(BodyStates.knockable("Levantandose", 10, nil)).toBeFalsy()
			expect(BodyStates.knockable("Erguido", 10, 10.4)).toBeFalsy()
			expect(BodyStates.knockable("Erguido", 10.5, 10.4)).toBeTruthy()
			expect(BodyStates.classifyImpact(40, 18, 30, 1, true)).toBe("push")
		end)
		it("umbrales: tambaleo a 18 y caída a 30; la muralla multiplica por 3", function()
			expect(BodyStates.classifyImpact(17, 18, 30)).toBe("none")
			expect(BodyStates.classifyImpact(20, 18, 30)).toBe("stumble")
			expect(BodyStates.classifyImpact(31, 18, 30)).toBe("fall")
			expect(BodyStates.classifyImpact(31, 18, 30, Config.Wall.ThresholdMult)).toBe("none")
		end)
		it("PH-06: giro de más de 120° al 90 % del sprint = tambaleo", function()
			expect(BodyStates.isSharpTurn(21, 22, 0.9, 130, 120)).toBeTruthy()
			expect(BodyStates.isSharpTurn(15, 22, 0.9, 130, 120)).toBeFalsy()
		end)
		it("levantarse: solo a 1,2 s, con botón tras 0,4 s o con ayuda a 0,4 s", function()
			local B = Config.Body
			expect(BodyStates.getUpReady(0.3, true, nil, B)).toBeFalsy()
			expect(BodyStates.getUpReady(0.45, true, nil, B)).toBeTruthy()
			expect(BodyStates.getUpReady(1.21, false, nil, B)).toBeTruthy()
			expect(BodyStates.getUpReady(0.5, false, 0.45, B)).toBeTruthy()
		end)
	end)

	describe("Catapulta (DOC 02 §2.13; regla 7.3)", function()
		it("QA-14: el proyectil cancela a 0,29 s, no a 0,31 s", function()
			expect(CatapultLogic.canCancel(0.29, Config)).toBeTruthy()
			expect(CatapultLogic.canCancel(0.31, Config)).toBeFalsy()
			expect(CatapultLogic.phase(0.29, Config)).toBe("Propuesta")
			expect(CatapultLogic.phase(0.31, Config)).toBe("Carga")
		end)
		it("alcance por carga: 15–50 studs (Muelle 55), triple +20 %", function()
			expect(CatapultLogic.range(0, nil, false, Config)).toBe(15)
			expect(CatapultLogic.range(1, nil, false, Config)).toBe(50)
			expect(CatapultLogic.range(1, "Muelle", false, Config)).toBe(55)
			expect(CatapultLogic.range(1, nil, true, Config)).toBeNear(60, 1e-9)
		end)
		it("el Muelle carga un 20 % más rápido; soltar antes de 0,4 s no lanza", function()
			expect(CatapultLogic.chargeRate("Muelle", Config)).toBeNear(1.2, 1e-9)
			expect(CatapultLogic.chargeFraction(0.3, 1, Config)).toBe(nil)
			expect(CatapultLogic.chargeFraction(1.2, 1, Config)).toBe(1)
		end)
		it("ángulo según la cámara, acotado a 25°–60°", function()
			expect(CatapultLogic.pitchFromCamera(-10, Config)).toBe(25)
			expect(CatapultLogic.pitchFromCamera(-80, Config)).toBe(60)
			expect(CatapultLogic.pitchFromCamera(nil, Config)).toBeNear(42.5, 1e-9)
		end)
		it("la velocidad calculada recorre exactamente el alcance pedido (suelo llano)", function()
			local g = Config.Physics.Gravity
			for _, pitch in { 25, 42.5, 60 } do
				for _, range in { 15, 32, 50, 55 } do
					local v = CatapultLogic.launchVelocity(range, pitch, V3.new(1, 0, 0), g)
					expect(CatapultLogic.rangeOf(v, g)).toBeNear(range, 1e-3) -- Vector3 de 32 bits
				end
			end
		end)
		it("QA-32: una fuerza falsificada se detecta por su alcance", function()
			local g = Config.Physics.Gravity
			local maxAllowed = CatapultLogic.range(1, "Muelle", true, Config)
			local forged = V3.new(120, 120, 0)
			expect(CatapultLogic.rangeOf(forged, g) > maxAllowed).toBeTruthy()
		end)
		it("QA-16: catapulta con balón desde campo propio = 1 punto; desde campo rival = Trapogol (2)", function()
			local own = { team = "A", touchedBall = true, launchedFromRivalHalf = false }
			local rival = { team = "A", touchedBall = true, launchedFromRivalHalf = true }
			expect(CatapultLogic.isTrapogol(own, "A", 10, Config)).toBeFalsy()
			expect(CatapultLogic.isTrapogol(rival, "A", 10, Config)).toBeTruthy()
			expect(CatapultLogic.isTrapogol(rival, "B", 10, Config)).toBeFalsy() -- en propia nunca
			expect(Scoring.goalPoints(false, Config)).toBe(1)
			expect(Scoring.goalPoints(true, Config)).toBe(2)
		end)
		it("campo rival según el lado del equipo", function()
			expect(CatapultLogic.inRivalHalf(10, -1)).toBeTruthy()
			expect(CatapultLogic.inRivalHalf(-10, -1)).toBeFalsy()
		end)
		it("enfriamientos de 3 s (lanzador) y 2 s (proyectil)", function()
			expect(CatapultLogic.launcherReady(0, 2.9, Config)).toBeFalsy()
			expect(CatapultLogic.launcherReady(0, 3, Config)).toBeTruthy()
			expect(CatapultLogic.projectileReady(0, 1.9, Config)).toBeFalsy()
			expect(CatapultLogic.projectileReady(0, 2, Config)).toBeTruthy()
		end)
		it("niveles de dominio: básica, con balón, rebote y triple", function()
			expect(CatapultLogic.level({})).toBe("basica")
			expect(CatapultLogic.level({ touchedBall = true })).toBe("balon")
			expect(CatapultLogic.level({ bounced = true })).toBe("rebote")
			expect(CatapultLogic.level({ triple = true })).toBe("triple")
		end)
	end)

	describe("Cadena y muralla (DOC 02 §2.14)", function()
		it("QA-18: cinco jugadores intentan enlazarse → el quinto no entra", function()
			local edges = { { 1, 2 }, { 2, 3 }, { 3, 4 } }
			expect(ChainLogic.wouldExceed(edges, 4, 5, Config.Chain.MaxMembers)).toBeTruthy()
			expect(ChainLogic.wouldExceed({ { 1, 2 }, { 2, 3 } }, 3, 4, Config.Chain.MaxMembers)).toBeFalsy()
		end)
		it("roles: ancla, centro y extremo", function()
			local comps = ChainLogic.components({ { 1, 2 }, { 2, 3 } })
			expect(#comps).toBe(1)
			local far = ChainLogic.farthest({ { 1, 2 }, { 2, 3 } }, 1)
			expect(far).toBe(3)
		end)
		it("la muralla se activa sola con 2+ enlazados a < 4 studs/s y fuera del enfriamiento", function()
			expect(ChainLogic.wallShouldStart({ 3, 3 }, 10, nil, Config)).toBeTruthy()
			expect(ChainLogic.wallShouldStart({ 3, 5 }, 10, nil, Config)).toBeFalsy()
			expect(ChainLogic.wallShouldStart({ 3 }, 10, nil, Config)).toBeFalsy()
			expect(ChainLogic.wallShouldStart({ 1, 1 }, 10, 12, Config)).toBeFalsy()
		end)
		it("QA-17: la muralla se suelta a los 4 s; en el área propia es falta", function()
			local ended, why = ChainLogic.wallShouldEnd(0, 4, 50, 3, Config)
			expect(ended).toBeTruthy()
			expect(why).toBe("tiempo")
			expect((ChainLogic.wallShouldEnd(0, 3.9, 50, 3, Config))).toBeFalsy()
			expect(FoulRules.wallInOwnArea(true, true)).toBeTruthy()
		end)
		it("látigo: el último eslabón sale a 1,5× la velocidad de sprint", function()
			expect(ChainLogic.whipSpeed(22, Config)).toBeNear(33, 1e-9)
		end)
	end)

	describe("Balón (DOC 02 §2.13; reglas 6 y 8)", function()
		it("QA-19: bote neutral a los 3 s de atasco", function()
			expect(Config.Ball.StuckTime).toBe(3)
		end)
		it("QA-20: si sale del campo, vuelve 10 studs hacia dentro", function()
			expect(Config.Ball.OutOfBoundsInset).toBe(10)
		end)
	end)
end
