-- Pruebas del Vol. III: estadios como datos (§3.23, US-62), porterías (U-01), técnicas (§2.20, US-52), Patio de
-- Entreno (§4.17, US-51), erratas E-16…E-18 y el resto de piezas puras que se añaden más abajo.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local Catalog = H.shared("CatalogDefinitions")
	local SD = H.shared("Logic/StadiumDefinition")
	local TD = H.shared("Logic/TechniqueDetector")
	local Yard = H.shared("Logic/TrainingYardLogic")
	local HandMatrix = H.shared("Logic/HandMatrix")
	local FR = H.shared("Logic/FeedbackRules")
	local AR = H.shared("Logic/AnimationRules")
	local ER = H.shared("Logic/ExpressionRules")

	describe("Estadios como datos (Vol. III DOC 03 §3.23, D-59, QA-21, US-62)", function()
		it("los tres estadios superan la prueba de simetría", function()
			for _, name in Config.Stadiums.Order do
				local ok, problems = SD.checkSymmetry(name)
				if not ok then
					error(name .. ": " .. table.concat(problems, "; "))
				end
			end
		end)
		it("la prueba detecta un elemento sin pareja", function()
			local st = Config.Stadiums.Tejado
			local partner = SD.partner(st.structures[1].at, "Giro180")
			expect(partner[1]).toBe(106)
			expect(partner[2]).toBe(58)
			-- Un punto suelto no tiene pareja en la lista de antenas.
			expect(SD.partner({ 10, 6 }, "Giro180")[1]).toBe(102)
		end)
		it(
			"Playa: ola en z 0–8 y 56–64, cada 30 s (30, 60, 90, 120, 150 de cada mitad), empuje 14 y balón 6",
			function()
				local ola = Config.Stadiums.Playa.elements[1]
				expect(ola.bands[1].z1).toBe(8)
				expect(ola.bands[2].z0).toBe(56)
				expect(ola.push).toBe(14)
				expect(ola.ballPush).toBe(6)
				expect(ola.warning).toBe(3)
				local times = SD.fireTimes(ola, Config.Match.HalfDuration)
				expect(#times).toBe(10)
				expect(times[1]).toBe(30)
				expect(times[5]).toBe(150)
				expect(times[6]).toBe(180)
				expect(SD.zoneAt("Playa", 0, -30)).toBe("Arena")
				expect(SD.zoneAt("Playa", 0, 30)).toBe("Arena")
				expect(SD.zoneAt("Playa", 0, 0)).toBe("")
			end
		)
		it("Playa: cuatro torres con flotador de radio 3 en las esquinas", function()
			local s = SD.structures("Playa")
			expect(#s).toBe(4)
			expect(s[1].x).toBe(4 - 56)
			expect(s[1].z).toBe(4 - 32)
			expect(s[1].radius).toBe(3)
		end)
		it("Nieve: hielo de radio 18 en el centro al 25 % de fricción y muñecos en (5,5)…(107,59)", function()
			local hielo = Config.Stadiums.Nieve.elements[1]
			expect(hielo.radius).toBe(18)
			expect(hielo.traction).toBe(0.25)
			expect(SD.zoneAt("Nieve", 17, 0)).toBe("Hielo")
			expect(SD.zoneAt("Nieve", 19, 0)).toBe("")
			expect(#SD.structures("Nieve")).toBe(4)
		end)
		it("Tejado: cañones A (28,3)→(80,44) y B (84,61)→(32,20), chorro de 6 y aterrizaje de radio 4", function()
			local cs = SD.cannons("Tejado")
			expect(#cs).toBe(2)
			expect(cs[1].origin.x).toBe(-28)
			expect(cs[1].target.x).toBe(24)
			expect(cs[2].target.z).toBe(20 - 32)
			-- Un punto en mitad del chorro A está en el chorro; uno a 4 studs de su eje, no.
			local mid = { x = (cs[1].origin.x + cs[1].target.x) / 2, z = (cs[1].origin.z + cs[1].target.z) / 2 }
			expect(SD.zoneAt("Tejado", mid.x, mid.z)).toBe("Chorro")
			local off = { x = mid.x - cs[1].dir.z * 4, z = mid.z + cs[1].dir.x * 4 }
			expect(SD.zoneAt("Tejado", off.x, off.z)).toBe("")
		end)
		it("la trayectoria fija del cañón deja el cuerpo en la zona de aterrizaje", function()
			local c = SD.cannons("Tejado")[1]
			local from = { x = c.origin.x + c.dir.x * 10, z = c.origin.z + c.dir.z * 10 }
			local g = Config.Physics.Gravity
			local vx, vy, vz = SD.cannonVelocity(c, from, g)
			local T = c.flightTime
			local lx, lz = from.x + vx * T, from.z + vz * T
			local ly = vy * T - g * T * T / 2
			expect(math.abs(ly)).toBeAtMost(1e-6)
			expect(math.sqrt((lx - c.target.x) ^ 2 + (lz - c.target.z) ^ 2)).toBeAtMost(c.landingRadius)
		end)
		it("los dos cañones disparan a la vez con el mismo efecto (QA-21)", function()
			local el = Config.Stadiums.Tejado.elements[1]
			expect(#el.cannons).toBe(2)
			expect(el.period).toBe(20)
			expect(el.warning).toBe(2)
			local a, b = SD.cannons("Tejado")[1], SD.cannons("Tejado")[2]
			expect(a.length).toBeNear(b.length, 1e-9)
		end)
	end)

	describe("Porterías a petición del propietario (U-01, U-02)", function()
		it("porterías 2 veces más largas (40) y 3 veces más altas (42)", function()
			expect(Config.Field.GoalWidth).toBe(20 * 2)
			expect(Config.Field.GoalHeight).toBe(14 * 3)
		end)
		it("el techo queda por encima del larguero y el área abraza la portería con 6 studs por lado", function()
			expect(Config.Field.CeilingHeight > Config.Field.GoalHeight).toBeTruthy()
			expect(Config.Field.BoundaryHeight > Config.Field.CeilingHeight).toBeTruthy()
			expect((Config.Field.AreaWidth - Config.Field.GoalWidth) / 2).toBe(6)
			expect(Config.Field.AreaWidth < Config.Field.Width).toBeTruthy()
		end)
		it("el campo base (112 × 64, E-04) no cambia", function()
			expect(Config.Field.Length).toBe(112)
			expect(Config.Field.Width).toBe(64)
		end)
	end)

	describe("Técnicas: reglas exactas (Vol. III DOC 02 §2.20, D-47, D-48, US-52)", function()
		local function check(t, yes, no)
			local ok1, why1 = TD.evaluate(t, yes, Config)
			if not ok1 then
				error(t .. " debería contar: " .. why1)
			end
			local ok2 = TD.evaluate(t, no, Config)
			if ok2 then
				error(t .. " no debería contar")
			end
		end
		it("Catapulta: cuenta con ≥ 12 studs de vuelo; no si se cancela o la interrumpe un placaje", function()
			check("Catapulta", { flight = 12 }, { flight = 11.9 })
			check("Catapulta", { flight = 30 }, { flight = 30, interrupted = true })
			check("Catapulta", { flight = 30 }, { flight = 30, cancelled = true })
		end)
		it("Muralla: ≥ 1,5 s y ≥ 1 contacto rival; no en el área propia", function()
			check("Muralla", { duration = 1.5, contacts = 1 }, { duration = 1.4, contacts = 3 })
			check("Muralla", { duration = 3, contacts = 1 }, { duration = 3, contacts = 0 })
			check("Muralla", { duration = 3, contacts = 2 }, { duration = 3, contacts = 2, inOwnArea = true })
		end)
		it("Cadena: 3 eslabones durante 1 s, o 2 que recuperan el balón", function()
			check("Cadena", { links = 3, linkedTime = 1 }, { links = 3, linkedTime = 0.9 })
			check("Cadena", { links = 2, recoveredBall = true }, { links = 2, linkedTime = 5 })
		end)
		it("Tortuga: avanza 15 con dos compañeros a ≤ 4; no si pierde el balón", function()
			check(
				"Tortuga",
				{ hugging = true, escortsNear = 2, advance = 15 },
				{ hugging = true, escortsNear = 1, advance = 20 }
			)
			check("Tortuga", { hugging = true, escortsNear = 2, advance = 15 }, { lostBall = true })
		end)
		it("Escalón humano: despega de una cabeza y supera 8; no si el compañero va a > 2 studs/s", function()
			check(
				"EscalonHumano",
				{ fromHead = true, partnerSpeed = 2, height = 8 },
				{ fromHead = true, partnerSpeed = 2.1, height = 9 }
			)
			check(
				"EscalonHumano",
				{ fromHead = true, partnerSpeed = 0, height = 8.5 },
				{ fromHead = true, partnerSpeed = 0, height = 7.9 }
			)
		end)
		it("Látigo: el último eslabón sale a ≥ 1,3 × sprint; no si la cadena no tiene ancla", function()
			local sp = Config.Body.SprintSpeed
			check(
				"Latigo",
				{ anchored = true, releaseSpeed = 1.3 * sp, sprintSpeed = sp },
				{ anchored = true, releaseSpeed = 1.2 * sp, sprintSpeed = sp }
			)
			check(
				"Latigo",
				{ anchored = true, releaseSpeed = 2 * sp, sprintSpeed = sp },
				{ anchored = false, releaseSpeed = 2 * sp, sprintSpeed = sp }
			)
		end)
		it("Placaje doble: < 0,3 s y derriba; no si uno de los dos es falta", function()
			check("PlacajeDoble", { gap = 0.29, knockedDown = true }, { gap = 0.3, knockedDown = true })
			check("PlacajeDoble", { gap = 0.1, knockedDown = true }, { gap = 0.1, knockedDown = true, anyFoul = true })
			check("PlacajeDoble", { gap = 0.1, knockedDown = true }, { gap = 0.1, knockedDown = false })
		end)
		it("Rescate: levantar o arrastrar ≥ 6; no si ya se levantaba solo", function()
			check("Rescate", { helpedUp = true }, { helpedUp = true, alreadyRising = true })
			check("Rescate", { dragged = 6 }, { dragged = 5.9 })
		end)
		it("Pase de mano a mano: con un rival a ≤ 6 studs", function()
			check("PaseManoAMano", { rivalDistance = 6 }, { rivalDistance = 6.1 })
		end)
		it("repetir una técnica 5 veces en 10 s suma 1 uso (D-47)", function()
			local tr = TD.newTracker(Config)
			local n = 0
			for i = 0, 4 do
				if TD.tryCount(tr, "1", "Catapulta", i * 2) then
					n += 1
				end
			end
			expect(n).toBe(1)
			expect(TD.tryCount(tr, "1", "Catapulta", 10)).toBeTruthy()
			-- Otra técnica u otro jugador no comparten el límite.
			expect(TD.tryCount(tr, "1", "Cadena", 10.5)).toBeTruthy()
			expect(TD.tryCount(tr, "2", "Catapulta", 10.5)).toBeTruthy()
		end)
		it("solo cuentan Casual, Ranked y torneos; ni el Patio ni la Liga de Amigos (D-48)", function()
			expect(TD.countsIn("Casual", Config)).toBeTruthy()
			expect(TD.countsIn("Ranked", Config)).toBeTruthy()
			expect(TD.countsIn("Torneo", Config)).toBeTruthy()
			expect(TD.countsIn("LigaAmigos", Config)).toBeFalsy()
			expect(TD.countsIn("Entreno", Config)).toBeFalsy()
			expect(TD.countsIn("Tutorial", Config)).toBeFalsy()
			expect(TD.countsIn(nil, Config)).toBeFalsy() -- Vestuario / Patio
		end)
		it("las nueve técnicas tienen regla", function()
			for _, t in Config.Mastery.Techniques do
				expect(Config.Mastery.Rules[t] ~= nil).toBeTruthy()
			end
		end)
	end)

	describe("Patio de Entreno (Vol. III DOC 04 §4.17, US-51)", function()
		it("nueve ejercicios con sus medallas de la tabla", function()
			local E = Config.TrainingYard.Exercises
			expect(#Config.TrainingYard.Order).toBe(9)
			expect(E.DianasCatapulta.medals[3]).toBe(9)
			expect(E.RescateCornisa.medals[1]).toBe(40)
			expect(E.MunecosPlacaje.duration).toBe(45)
			expect(E.SlalomPortador.medals[3]).toBe(30)
			expect(E.PaseBajoPresion.medals[3]).toBe(10)
		end)
		it("medallas: más es mejor salvo en los de cronómetro", function()
			expect(Yard.medalFor("DianasCatapulta", 2, Config)).toBe("")
			expect(Yard.medalFor("DianasCatapulta", 3, Config)).toBe("Bronce")
			expect(Yard.medalFor("DianasCatapulta", 9, Config)).toBe("Oro")
			expect(Yard.medalFor("RescateCornisa", 41, Config)).toBe("")
			expect(Yard.medalFor("RescateCornisa", 25, Config)).toBe("Plata")
			expect(Yard.medalFor("RescateCornisa", 14, Config)).toBe("Oro")
			expect(Yard.medalFor("RescateCornisa", nil, Config)).toBe("")
		end)
		it("dianas a 20, 35 y 50 studs dan 1, 2 y 3 puntos", function()
			expect(Yard.targetPoints(20, Config)).toBe(1)
			expect(Yard.targetPoints(35, Config)).toBe(2)
			expect(Yard.targetPoints(51, Config)).toBe(3)
			expect(Yard.targetPoints(10, Config)).toBe(0)
		end)
		it("dos jugadores no ocupan la misma zona; cola de 3 como máximo", function()
			local y = Yard.newYard(Config)
			expect(Yard.request(y, "SaltoMuralla", "a", Config)).toBe("dentro")
			expect(Yard.request(y, "SaltoMuralla", "b", Config)).toBe("cola")
			expect(Yard.request(y, "SaltoMuralla", "c", Config)).toBe("cola")
			expect(Yard.request(y, "SaltoMuralla", "d", Config)).toBe("cola")
			expect(Yard.request(y, "SaltoMuralla", "e", Config)).toBe("lleno")
			expect(Yard.request(y, "Latigazo", "b", Config)).toBe("ya_en_otra")
			expect(Yard.leave(y, "SaltoMuralla", "a")).toBe("b")
			expect(y.zones.SaltoMuralla.occupant).toBe("b")
		end)
		it("sesión: la marca solo suma dentro del tiempo y el cronómetro guarda el tiempo", function()
			local s = Yard.startSession("SaltoMuralla", 100, Config)
			Yard.addScore(s, 1, 110, Config)
			Yard.addScore(s, 1, 161, Config) -- fuera de los 60 s
			expect(Yard.result(s, Config)).toBe(1)
			local c = Yard.startSession("SlalomPortador", 0, Config)
			Yard.complete(c, 29)
			expect(Yard.result(c, Config)).toBe(29)
			expect(Yard.medalFor("SlalomPortador", Yard.result(c, Config), Config)).toBe("Oro")
		end)
		it("el registro guarda la mejor marca y la mejor medalla; oro en los nueve = Graduado", function()
			local rec, up = Yard.record(nil, "Latigazo", 2, Config)
			expect(rec.medal).toBe("Plata")
			expect(up).toBeTruthy()
			rec, up = Yard.record(rec, "Latigazo", 1, Config)
			expect(rec.best).toBe(2)
			expect(up).toBeFalsy()
			local all = {}
			for _, id in Config.TrainingYard.Order do
				all[id] = { medal = "Oro" }
			end
			expect(Yard.isGraduate(all, Config)).toBeTruthy()
			all.Latigazo.medal = "Plata"
			expect(Yard.isGraduate(all, Config)).toBeFalsy()
			expect(Catalog.TitlesById[Config.TrainingYard.GraduateTitle] ~= nil).toBeTruthy()
		end)
		it("Don Relleno sugiere el ejercicio de la técnica menos usada sin oro", function()
			local tech = {}
			for _, t in Config.Mastery.Techniques do
				tech[t] = { uses = 10 }
			end
			tech.Latigo = { uses = 0 }
			expect(Yard.suggest(tech, {}, Config)).toBe("Latigazo")
			expect(Yard.suggest(tech, { Latigazo = { medal = "Oro" } }, Config) ~= "Latigazo").toBeTruthy()
		end)
	end)

	describe("Fe de erratas del Vol. II (E-16 a E-18)", function()
		it("E-16: la matriz de las manos tiene 16 combinaciones", function()
			local seen, n = {}, 0
			for _, a in HandMatrix.Kinds do
				for _, b in HandMatrix.Kinds do
					local key = if a < b then a .. b else b .. a
					if not seen[key] then
						seen[key] = true
						n += 1
					end
				end
			end
			-- 15 parejas de tipos + la distinción mismo compañero (catapulta) / dos compañeros (cadena).
			expect(n + 1).toBe(16)
		end)
		it("E-18: el nivel 11 del pase de verano es la Toalla de Rayas Marineras", function()
			local r = Catalog.PassT1[11]
			expect(r.id).toBe("cuerpo_toalla_de_rayas_marineras")
			local toalla = Catalog.ById[r.id]
			expect(toalla.rarity).toBe("Comun")
		end)
		it("E-18: el Edredón Nórdico pasa a la pista gratuita de la T3", function()
			local ed = Catalog.ById.cuerpo_edredon_nordico
			expect(ed.acquisition.kind).toBe("pase")
			expect(ed.acquisition.value).toBe(3)
			expect(ed.acquisition.track).toBe("free")
		end)
	end)

	describe("Sensación de juego (Vol. III DOC 02 §2.21–2.24, US-53, US-54)", function()
		it("la tabla del §2.22 cubre los 21 eventos", function()
			local n = 0
			for _ in Config.Feedback.Events do
				n += 1
			end
			expect(n).toBe(21)
		end)
		it("QA-05 ampliada: ningún realce cambia la raíz física ni los tiempos (solo datos visuales)", function()
			for name in Config.Feedback.Events do
				local r = FR.forEvent(name, { involved = true }, Config)
				for k in r do
					expect(
						table.find({ "sound", "fx", "particles", "cam", "vib", "ui", "pulse", "microZoom" }, k) ~= nil
					).toBeTruthy()
				end
			end
			expect(FR.pulseScale(0.05, Config)).toBeNear(1.05, 1e-6)
			expect(FR.pulseScale(0.2, Config)).toBe(1)
			expect(FR.microZoom(0.06, false, Config)).toBeNear(0.97, 1e-6)
		end)
		it("con «reducir movimiento» la cámara no tiembla ni hace micro-zoom", function()
			local r = FR.forEvent("PlacajeAcertado", { involved = true, reduceMotion = true }, Config)
			expect(r.cam).toBe(nil)
			local l = FR.forEvent("Lanzar", { involved = true, reduceMotion = true }, Config)
			expect(l.microZoom).toBeFalsy()
			expect(FR.microZoom(0.06, true, Config)).toBe(1)
			expect(FR.uiMotion("CambioPantalla", true, Config).kind).toBe("fundido")
			expect(FR.uiMotion("CambioPantalla", false, Config).kind).toBe("telon")
		end)
		it("la sacudida del placaje solo la ve el implicado", function()
			expect(FR.forEvent("PlacajeAcertado", { involved = false }, Config).cam).toBe(nil)
			expect(FR.forEvent("PlacajeAcertado", { involved = true }, Config).cam.kind).toBe("sacudida")
		end)
		it("vibración 0–100 % (60 % por defecto) e independiente de reducir movimiento (D-46)", function()
			local v = FR.vibration("VB-06", nil, Config)
			expect(#v).toBe(3)
			expect(v[2].t).toBe(120) -- 40 ms + 80 ms de separación
			expect(v[1].intensity).toBeNear(0.6 * 0.6, 1e-9)
			expect(#FR.vibration("VB-06L", 1, Config)).toBe(5)
			expect(#FR.vibration("VB-02", 0, Config)).toBe(0)
			local r = FR.forEvent("PlacajeAcertado", { involved = true, reduceMotion = true, vibration = 1 }, Config)
			expect(#r.vib).toBe(1)
		end)
		it("efectos por gama y alta legibilidad; los de información nunca se ocultan", function()
			expect(FR.particles("V-08", { quality = "basica" }, Config)).toBe(60)
			expect(FR.particles("V-08", { legible = true }, Config)).toBe(40)
			expect(FR.particles("V-07", { legible = true }, Config)).toBe(nil)
			for _, id in { "V-01", "V-06", "V-11", "V-13" } do
				expect(FR.visible(id, { legible = true, quality = "basica" }, Config)).toBeTruthy()
			end
		end)
		it("presupuesto de 300 partículas: la información no se recorta", function()
			local got = FR.allocate(
				{ { id = "V-09", particles = 160 }, { id = "V-08", particles = 120 }, { id = "V-13", particles = 40 } },
				Config
			)
			expect(got[3]).toBe(40)
			expect(got[1] + got[2] + got[3]).toBeAtMost(300)
		end)
	end)

	describe("Biblia de animación A-01…A-40 (Vol. III §2.25, US-55)", function()
		it("40 clips con su capa", function()
			local n = 0
			for id, c in Config.Animation.Clips do
				n += 1
				expect(table.find(Config.Animation.Layers, c.layer) ~= nil).toBeTruthy()
				expect(string.match(id, "^A%-%d%d$") ~= nil).toBeTruthy()
			end
			expect(n).toBe(40)
		end)
		it("locomoción según el estado y la velocidad", function()
			expect(AR.locomotion("Erguido", 0, false, Config)).toBe("A-01")
			expect(AR.locomotion("Erguido", 5, false, Config)).toBe("A-02")
			expect(AR.locomotion("Erguido", 14, false, Config)).toBe("A-03")
			expect(AR.locomotion("Erguido", 14, true, Config)).toBe("A-04")
			expect(AR.locomotion("Tambaleo", 3, false, Config)).toBe("A-05")
			expect(AR.locomotion("Lanzado", 30, false, Config)).toBe("A-20")
		end)
		it("mezclas de entrada y salida", function()
			expect(AR.weight("A-01", 0.1, nil, Config)).toBeNear(0.5, 1e-9)
			expect(AR.weight("A-01", 1, 0.1, Config)).toBeNear(0.5, 1e-9)
			expect(AR.weight("A-21", 0.2, nil, Config)).toBe(1)
			expect(AR.weight("A-21", 0.3 + 0.05, nil, Config)).toBeNear(0.5, 1e-9) -- sale en 0,1 s
			expect(AR.weight("A-07", 0, nil, Config)).toBe(1) -- entrada 0
		end)
		it(
			"marcas de evento: pisadas de A-02 en 0,0 y 0,45; «Suelta» de A-17 en 0,2; «De pie» de A-07 en 1,1",
			function()
				local m = AR.marksBetween("A-02", 0.4, 1.0, Config)
				expect(#m).toBe(2)
				expect(m[1].at).toBeNear(0.45, 1e-9)
				expect(m[2].at).toBeNear(0.9, 1e-9)
				expect(AR.marksBetween("A-17", 0, 0.35, Config)[1].name).toBe("Suelta")
				expect(AR.marksBetween("A-07", 1.0, 1.2, Config)[1].at).toBe(1.1)
				expect(#AR.marksBetween("A-17", 0.25, 0.35, Config)).toBe(0)
			end
		)
		it("como máximo 6 pistas, primero la acción", function()
			local tracks = {}
			for i, id in { "A-01", "A-12", "A-22", "A-28", "A-39", "A-40", "A-10", "A-34" } do
				table.insert(tracks, { id = id, start = i })
			end
			local kept = AR.budget(tracks, Config)
			expect(#kept).toBe(6)
			expect(kept[1].id).toBe("A-22")
		end)
		it("los gestos ceden si se usa una mano en juego; A-30 solo en pausas", function()
			expect(AR.gestureAllowed(true, true)).toBeFalsy()
			expect(AR.gestureAllowed(true, false)).toBeTruthy()
			expect(AR.allowed("A-30", true, Config)).toBeFalsy()
			expect(AR.allowed("A-30", false, Config)).toBeTruthy()
		end)
		it("cada acción del servidor tiene su clip", function()
			for _, a in
				{
					"Empujon",
					"Carrera",
					"Plancha",
					"Apartar",
					"Pase",
					"Salto",
					"AterrizajeDuro",
					"LevantarseAyuda",
					"Saludo",
				}
			do
				expect(AR.forAction(a) ~= nil).toBeTruthy()
			end
			expect(AR.forAction("Carrera")).toBe("A-22")
		end)
		it("parpadeo cada 3–5 s y mirada al balón acotada", function()
			local nb = AR.nextBlink(10, 0.5, Config)
			expect(nb).toBeNear(14, 1e-9)
			expect(math.abs(AR.lookAt(10, 0, 0, math.rad(60)))).toBeAtMost(math.rad(60) + 1e-9)
		end)
	end)

	describe("Reacciones automáticas de la cara (Vol. III §3.18)", function()
		it("caído → Ojos de Espiral; lanzado → Sorpresa «O»; expulsado → Dormilón", function()
			expect(ER.face("cara_sonrisa_cosida", "Caido", false, {}, 0, Config)).toBe("cara_ojos_de_espiral")
			expect(ER.face("cara_sonrisa_cosida", "Lanzado", false, {}, 0, Config)).toBe("cara_sorpresa_o")
			expect(ER.face("cara_sonrisa_cosida", "Expulsado", false, {}, 0, Config)).toBe("cara_dormilon")
			expect(ER.face("cara_sonrisa_cosida", "Erguido", true, {}, 0, Config)).toBe("cara_ceno_de_capitan")
		end)
		it("gol → Estrellas 3 s; falta → Sorpresa 1,5 s; gol en propia → animación A-30", function()
			expect(ER.face("cara_sonrisa_cosida", "Erguido", false, { Gol = 10 }, 12.9, Config)).toBe(
				"cara_estrellas_en_los_ojos"
			)
			expect(ER.face("cara_sonrisa_cosida", "Erguido", false, { Gol = 10 }, 13.1, Config)).toBe(
				"cara_sonrisa_cosida"
			)
			expect(ER.face("cara_sonrisa_cosida", "Erguido", false, { Falta = 0 }, 1.4, Config)).toBe("cara_sorpresa_o")
			local _, anim = ER.face("cara_sonrisa_cosida", "Erguido", false, { GolPropia = 0 }, 1, Config)
			expect(anim).toBe("A-30")
		end)
		it("si la expresión equipada ya es automática, se mantiene", function()
			expect(ER.face("cara_ojos_de_espiral", "Lanzado", false, {}, 0, Config)).toBe("cara_ojos_de_espiral")
		end)
	end)
end
