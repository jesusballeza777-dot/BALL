-- Pruebas del flujo del partido (Vol. II): MatchState con tiros 1v1, reloj y Recta final, reglas 12–17,
-- comentaristas (§3.6–3.8), emparejamiento (§4.12), sanciones y bots (§4.15). QA-03, QA-22…QA-24, QA-30, QA-35, QA-40.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local V3 = H.roblox.Vector3
	local Config = H.shared("Config")
	local MSM = H.shared("Logic/MatchStateMachine")
	local MatchClock = H.shared("Logic/MatchClock")
	local FoulRules = H.shared("Logic/FoulRules")
	local CommentaryDirector = H.shared("Logic/CommentaryDirector")
	local MM = H.shared("Logic/MatchmakingLogic")
	local Scoring = H.shared("Logic/Scoring")
	local BotBrain = H.shared("Logic/BotBrain")
	local CommentaryLines = H.shared("Content/CommentaryLines")

	describe("MatchState (DOC 06 §6.2) — solo transiciones del diagrama", function()
		it("rechaza transiciones ilegales", function()
			local sm = MSM.new("Lobby")
			local ok = pcall(function()
				sm:transition("EnJuego", 0)
			end)
			expect(ok).toBeFalsy()
			expect(MSM.canTransition("Gol", "Saque")).toBeFalsy() -- pasa por la repetición
			expect(MSM.canTransition("Falta", "EnJuego")).toBeFalsy() -- pasa por el saque
			expect(MSM.canTransition("GolDeOro", "Penaltis")).toBeFalsy() -- Vol. II: «Tiros», no penaltis
		end)
		it("QA-23: empate al final → gol de oro; sin gol: Casual empata, Ranked y Torneo van a tiros 1v1", function()
			expect(MSM.afterFullTime(2, 2)).toBe("GolDeOro")
			expect(MSM.afterFullTime(3, 2)).toBe("Final")
			local modes = Config.Match.ShootoutModes
			expect(MSM.afterGoldenGoal(1, 1, "Casual", modes)).toBe("Final")
			expect(MSM.afterGoldenGoal(1, 1, "Ranked", modes)).toBe("Tiros")
			expect(MSM.afterGoldenGoal(1, 1, "Torneo", modes)).toBe("Tiros")
			expect(MSM.afterGoldenGoal(2, 1, "Ranked", modes)).toBe("Final")
		end)
		it("cobertura del 100 % del diagrama con partidos simulados", function()
			local covered = {}
			local function run(script)
				local sm = MSM.new("Lobby")
				for i, s in script do
					sm:transition(s, i)
				end
				for k in sm.edgesUsed do
					covered[k] = true
				end
			end
			run({
				"Emparejando",
				"Presentacion",
				"Saque",
				"EnJuego",
				"Gol",
				"Repeticion",
				"Saque",
				"EnJuego",
				"Falta",
				"Saque",
				"EnJuego",
				"Descanso",
				"Saque",
				"EnJuego",
				"Final",
				"Resultados",
				"Lobby",
			})
			run({ "Emparejando", "Presentacion", "Saque", "EnJuego", "GolDeOro", "Final", "Resultados", "Lobby" })
			run({
				"Emparejando",
				"Presentacion",
				"Saque",
				"EnJuego",
				"GolDeOro",
				"Tiros",
				"Final",
				"Resultados",
				"Lobby",
			})
			local n = 0
			for _, e in MSM.Edges do
				if covered[e[1] .. ">" .. e[2]] then
					n += 1
				end
			end
			expect(n).toBe(#MSM.Edges)
		end)
	end)

	describe("Reloj (regla 4, Vol. II)", function()
		it("dos mitades de 2:30 con descanso de 10 s", function()
			expect(Config.Match.HalfDuration).toBe(150)
			expect(Config.Match.HalftimeDuration).toBe(10)
			local c = MatchClock.new(150, 30)
			for _ = 1, 150 * 10 do
				c:tick(0.1, "EnJuego")
			end
			expect(c:halfOver()).toBeTruthy()
			expect(c.elapsed).toBeNear(150, 1e-6)
		end)
		it("QA-22: el reloj detenido no supera 30 s en total; después corre", function()
			local c = MatchClock.new(150, 30)
			c:tick(20, "Gol", true)
			expect(c.elapsed).toBe(0)
			c:tick(20, "Falta", true)
			expect(c.stoppageUsed).toBe(30)
			expect(c.elapsed).toBe(10)
			c:tick(5, "Falta", true)
			expect(c.elapsed).toBe(15)
		end)
		it("E-08 / D-41: Recta final en los últimos 30 s (ambiente, nunca reglas)", function()
			local c = MatchClock.new(150, 30, Config.Match.RectaFinalDuration)
			c:tick(150, "EnJuego")
			c:startSecondHalf()
			c:tick(119, "EnJuego")
			expect(c:isRectaFinal()).toBeFalsy()
			c:tick(2, "EnJuego")
			expect(c:isRectaFinal()).toBeTruthy()
			c:tick(40, "EnJuego")
			expect(c:isFullTime()).toBeTruthy()
			expect(c:isRectaFinal()).toBeFalsy()
		end)
		it("formato m:ss", function()
			expect(MatchClock.format(150)).toBe("2:30")
			expect(MatchClock.format(5)).toBe("0:05")
		end)
	end)

	describe("Faltas, expulsión y ventaja (reglas 12–14)", function()
		it("QA-24: tres faltas = 20 s fuera y su cuenta vuelve a cero", function()
			local f = FoulRules.new(Config)
			expect(f:record(1, "p1", "A", "PlacajeFantasma").sinBin).toBeFalsy()
			expect(f:record(2, "p1", "A", "SujecionDoble").sinBin).toBeFalsy()
			local third = f:record(3, "p1", "A", "PlacajeEspalda")
			expect(third.sinBin).toBeTruthy()
			expect(third.awardedTo).toBe("B")
			expect(f:isInSinBin("p1", 22.9)).toBeTruthy()
			expect(#f:releaseExpired(23)).toBe(1)
			expect(f:record(30, "p1", "A", "PlacajeFantasma").count).toBe(1)
		end)
		it("las 6 faltas del reglamento", function()
			expect(#FoulRules.Kinds).toBe(6)
			for _, k in
				{
					"PlacajeFantasma",
					"PlacajeEspalda",
					"SujecionDoble",
					"MurallaAreaPropia",
					"SujetarCaido",
					"PermanenciaArea",
				}
			do
				expect(FoulRules.isFoul(k)).toBeTruthy()
			end
		end)
		it("regla 13.2: ley de la ventaja de 2 s", function()
			expect(FoulRules.advantageState(false, 0, Config)).toBe("tiro_libre")
			expect(FoulRules.advantageState(true, 1.5, Config)).toBe("esperar")
			expect(FoulRules.advantageState(true, 2.0, Config)).toBe("ventaja")
		end)
		it("regla 13.3: una falta dentro del área rival se lanza desde el borde del área", function()
			local half = Config.Field.Length / 2
			-- El equipo de la izquierda (side = −1) ataca hacia +x: la falta a 4 studs de la portería rival.
			local x, z = FoulRules.freeKickSpot(half - 4, 0, -1, Config)
			expect(x).toBeNear(half - Config.Field.AreaDepth - Config.Match.FreeKickAreaEdgeInset, 1e-9)
			expect(z).toBe(0)
			local x2 = FoulRules.freeKickSpot(0, 0, -1, Config)
			expect(x2).toBe(0) -- fuera del área, en el sitio
		end)
		it("D-17: permanencia en el área propia > 3 s (salvo el portero)", function()
			expect(FoulRules.areaStayExceeded(3.1, false, false, Config)).toBeTruthy()
			expect(FoulRules.areaStayExceeded(3.1, true, false, Config)).toBeFalsy()
			expect(FoulRules.areaStayExceeded(2.9, false, false, Config)).toBeFalsy()
		end)
		it("sujetar a un rival caído", function()
			expect(FoulRules.holdingFallen(true, 0.5, false, Config)).toBeTruthy()
			expect(FoulRules.holdingFallen(true, 0.1, false, Config)).toBeFalsy()
			expect(FoulRules.holdingFallen(false, 2, true, Config)).toBeFalsy()
		end)
	end)

	describe("Calcetines comentaristas (DOC 03 §3.6–3.8) [D-21, D-36]", function()
		local lines = CommentaryLines.ByCategory
		local function categoryOf(id)
			for c, list in lines do
				for _, l in list do
					if l.id == id then
						return c
					end
				end
			end
			return nil
		end
		it("todas las categorías tienen líneas en ES, EN y PT (frases o diálogos de la pareja)", function()
			local total = 0
			for cat in CommentaryDirector.Family do
				local list = lines[cat]
				if not list or #list == 0 then
					error("categoría sin líneas: " .. cat)
				end
				for _, line in list do
					local t = CommentaryLines.Text[line.id]
					for _, lang in { "es", "en", "pt" } do
						local v = t[lang]
						expect(type(v) == "string" or type(v) == "table").toBeTruthy()
						expect(#CommentaryLines.parts(line.id, lang) > 0).toBeTruthy()
					end
					total += 1
				end
			end
			expect(total >= 120).toBeTruthy() -- C-001…C-120
		end)
		it(
			"los colores de los subtítulos: Rayas Amarillo Botón y Rombo azul claro #9CC3F0 (Vol. III §3.20)",
			function()
				expect(Config.Commentary.SubtitleColors.Rayas).toBe(Config.UI.Brand.AmarilloBoton)
				local r = Config.Commentary.SubtitleColors.Rombo
				expect(math.floor(r.R * 255 + 0.5)).toBe(0x9C)
				expect(math.floor(r.G * 255 + 0.5)).toBe(0xC3)
				expect(math.floor(r.B * 255 + 0.5)).toBe(0xF0)
			end
		)
		it("8 s de enfriamiento", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 1)
			expect(d:offer("Falta", 0) ~= nil).toBeTruthy()
			expect(d:offer("Falta", 7.9)).toBe(nil)
			expect(d:offer("Falta", 8.5) ~= nil).toBeTruthy()
		end)
		it("el gol y el Trapogol ignoran el enfriamiento (no el tope)", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 2)
			d:offer("Falta", 0)
			expect(d:offer("Gol", 3) ~= nil).toBeTruthy()
			expect(d:offer("Trapogol", 6) ~= nil).toBeTruthy()
		end)
		it("prioridad Trapogol > gol > catapulta > falta > caída > relleno para la línea pendiente", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 3)
			d:offer("Caida", 0)
			d:offer("Falta", 5.8)
			d:offer("Catapulta", 6.2)
			d:offer("Caida", 6.5)
			local line = d:update(8.1)
			expect(line ~= nil).toBeTruthy()
			expect(CommentaryDirector.Family[categoryOf(line.id)]).toBe("Catapulta")
		end)
		it("una línea de más prioridad interrumpe pasados 0,5 s", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 4)
			d:offer("Caida", 0, { duration = 5 })
			expect(d:offer("Gol", 0.3)).toBe(nil)
			expect(d:offer("Gol", 0.6) ~= nil).toBeTruthy()
		end)
		it("los rellenos solo tras 25 s de silencio", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 5)
			d:offer("Falta", 0)
			expect(d:offer("Relleno", 10)).toBe(nil)
			expect(d:offer("Relleno", 26) ~= nil).toBeTruthy()
		end)
		it("Don Relleno tiene prioridad absoluta", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 6)
			d:donSpeaks(5)
			expect(d:offer("Trapogol", 1)).toBe(nil)
			expect(d:offer("Trapogol", 5.1) ~= nil).toBeTruthy()
		end)
		it("máximo 12 por partido", function()
			local d = CommentaryDirector.new(Config, lines, {}, {}, 7)
			local said = 0
			for i = 0, 40 do
				if d:offer(if i % 2 == 0 then "Gol" else "Catapulta", i * 9) then
					said += 1
				end
			end
			expect(said).toBe(12)
		end)
		it("ninguna línea repetida en 3 partidos (mientras haya variantes)", function()
			local history = {}
			local all = {}
			for match = 1, 3 do
				local blocked = CommentaryDirector.flattenHistory(history)
				local d = CommentaryDirector.new(Config, lines, {}, blocked, match)
				-- Categorías con variantes de sobra para 3 partidos (≥ 9 líneas cada una).
				local cats = { "Gol", "Catapulta", "Falta", "Relleno", "Trapogol", "Propia" }
				for i = 0, 30 do
					d:offer(cats[(i % #cats) + 1], i * 26)
				end
				for _, id in d:usedIds() do
					expect(all[id]).toBe(nil)
					all[id] = true
				end
				history = CommentaryDirector.pushHistory(history, d:usedIds(), Config.Commentary.NoRepeatMatches - 1)
			end
		end)
		it("§3.8: si se acaban las variantes no oídas, se reutiliza la más antigua", function()
			local list = lines.Latigo
			local heard = {}
			for _, l in list do
				table.insert(heard, l.id)
			end
			local d = CommentaryDirector.new(Config, lines, heard, heard, 9)
			local line = d:offer("Latigo", 0)
			expect(line ~= nil).toBeTruthy()
			expect(line.id).toBe(heard[1])
		end)
		it("commentaryHeard guarda las últimas 40 oídas, de la más antigua a la más reciente", function()
			local heard = {}
			for i = 1, 50 do
				heard = CommentaryDirector.pushHeard(heard, { "C-" .. i }, Config.Commentary.HeardHistory)
			end
			expect(#heard).toBe(40)
			expect(heard[40]).toBe("C-50")
		end)
	end)

	describe("Emparejamiento (DOC 04 §4.12) y desconexión (QA-03)", function()
		local function ticket(id, mmr, t, mode, party)
			return { id = id, mmr = mmr, ping = 0.05, joinedAt = t, mode = mode or "Casual", party = party }
		end
		it("Casual: ±100 de MMR que se amplía 100 cada 10 s", function()
			expect((MM.window(0, Config))).toBe(100)
			expect((MM.window(10, Config))).toBe(200)
			expect((MM.window(25, Config))).toBe(300)
		end)
		it("Ranked: ±150 que crece hasta ±400 a los 90 s", function()
			expect((MM.window(0, Config, "Ranked"))).toBe(150)
			expect((MM.window(45, Config, "Ranked"))).toBe(275)
			expect((MM.window(90, Config, "Ranked"))).toBe(400)
		end)
		it("Casual: bots a los 45 s", function()
			local ts = { ticket(1, 1000, 0), ticket(2, 1050, 1) }
			local res, status = MM.tryForm(ts, "Casual", 44, Config)
			expect(res).toBe(nil)
			expect(status).toBe("buscando")
			res, status = MM.tryForm(ts, "Casual", 45, Config)
			expect(res ~= nil).toBeTruthy()
			expect(status).toBe("bots")
			expect(res.botsA + res.botsB).toBe(6)
		end)
		it("8 jugadores compatibles → partido inmediato y equilibrado (serpiente)", function()
			local ts = {}
			for i = 1, 8 do
				table.insert(ts, ticket(i, 900 + i * 10, 0))
			end
			local res = MM.tryForm(ts, "Casual", 0, Config)
			expect(res ~= nil).toBeTruthy()
			expect(#res.teams.A).toBe(4)
			expect(#res.teams.B).toBe(4)
		end)
		it("Ranked: solo humanos; a los 90 s se ofrece Casual", function()
			local ts = { ticket(1, 1000, 0, "Ranked") }
			local res, status = MM.tryForm(ts, "Ranked", 60, Config)
			expect(res).toBe(nil)
			expect(status).toBe("buscando")
			res, status = MM.tryForm(ts, "Ranked", 90, Config)
			expect(res).toBe(nil)
			expect(status).toBe("ofrecer_casual")
		end)
		it("los grupos juegan en el mismo equipo", function()
			local ts = {
				ticket(1, 1000, 0, "Casual", { 1, 2 }),
				ticket(2, 1100, 0, "Casual", { 1, 2 }),
				ticket(3, 1000, 1),
			}
			local res = MM.tryForm(ts, "Casual", 50, Config)
			expect(table.find(res.teams.A, 1) ~= nil).toBe(table.find(res.teams.A, 2) ~= nil)
		end)
		it("§4.11: el reparto de posiciones de Ranked maximiza las primeras opciones", function()
			local out = MM.assignPositions({
				{ id = 1, prefs = { "Corredor", "Muelle", "Ancla" } },
				{ id = 2, prefs = { "Ancla", "Corredor", "Muelle" } },
				{ id = 3, prefs = { "Muelle", "Corredor", "Ancla" } },
				{ id = 4, prefs = { "Corredor", "Ancla", "Muelle" } },
			}, Config)
			expect(out[1]).toBe("Corredor")
			expect(out[2]).toBe("Ancla")
			expect(out[3]).toBe("Muelle")
			expect(out[4]).toBe("Corredor")
		end)
		it("QA-03: entra un bot en 5 s y el hueco se guarda 60 s", function()
			expect(MM.disconnectAction(4.9, false, Config)).toBe("esperar")
			expect(MM.disconnectAction(5.0, false, Config)).toBe("meter_bot")
			expect(MM.disconnectAction(30, true, Config)).toBe("esperar")
			expect(MM.disconnectAction(60, true, Config)).toBe("liberar_hueco")
		end)
		it("QA-40: 500 tickets simulados → todos encuentran partido y nadie espera más de 46 s", function()
			local rng = H.Random.new(40)
			local pending = {}
			for i = 1, 500 do
				table.insert(pending, ticket(i, rng:NextInteger(800, 2200), rng:NextNumber(0, 120)))
			end
			local matched, maxWait, matches = {}, 0, 0
			for now = 0, 200 do
				local present = {}
				for _, t in pending do
					if not matched[t.id] and t.joinedAt <= now then
						table.insert(present, t)
					end
				end
				while #present > 0 do
					local res = MM.tryForm(present, "Casual", now, Config)
					if not res then
						break
					end
					matches += 1
					for _, id in res.used do
						matched[id] = true
						for _, t in present do
							if t.id == id then
								maxWait = math.max(maxWait, now - t.joinedAt)
							end
						end
					end
					local rest = {}
					for _, t in present do
						if not matched[t.id] then
							table.insert(rest, t)
						end
					end
					present = rest
				end
			end
			local orphans = 0
			for _, t in pending do
				if not matched[t.id] then
					orphans += 1
				end
			end
			expect(orphans).toBe(0)
			expect(maxWait <= 46).toBeTruthy()
			expect(matches >= 500 / 8).toBeTruthy()
		end)
		it("nivel de los bots según el MMR medio (novatos y tutorial contra Pelusa)", function()
			expect(MM.botLevel(1500, 50, "Tutorial", Config)).toBe("Pelusa")
			expect(MM.botLevel(1500, 5, "Casual", Config)).toBe("Pelusa")
			expect(MM.botLevel(1000, 50, "Casual", Config)).toBe("Boton")
			expect(MM.botLevel(1500, 50, "Casual", Config)).toBe("Hilo")
			expect(MM.botLevel(1800, 50, "Casual", Config)).toBe("Aguja")
		end)
	end)

	describe("Sanciones (DOC 06 §6.13)", function()
		it("QA-35: primer abandono = aviso; 3 en 24 h = 30 min sin Ranked; 6 en 7 días = 24 h", function()
			local a, lock, kind = MM.registerAbandon({}, 1000, Config)
			expect(kind).toBe("aviso")
			expect(lock).toBe(0)
			a, lock, kind = MM.registerAbandon(a, 2000, Config)
			expect(kind).toBe("aviso")
			a, lock, kind = MM.registerAbandon(a, 3000, Config)
			expect(kind).toBe("30min")
			expect(lock).toBe(3000 + 1800)
			local week = { 1, 100000, 200000, 300000, 400000 }
			local _, lock2, kind2 = MM.registerAbandon(week, 500000, Config)
			expect(kind2).toBe("24h")
			expect(lock2).toBe(500000 + 24 * 3600)
			local _, lock3 = MM.registerAbandon({ 0 }, 90000, Config) -- uno antiguo no cuenta
			expect(lock3).toBe(0)
		end)
	end)

	describe("MVP, jugada del partido y consejo de Don Relleno (§3.5)", function()
		it("elige al de mayor valor", function()
			expect(Scoring.pickMVP({ a = { goals = 1 }, b = { goals = 2 }, c = { tackles = 3 } })).toBe("b")
		end)
		it("consejos basados en datos, en orden", function()
			expect((Scoring.adviceFor({ timeOnGround = 61 }, 300, nil, Config))).toBe("consejo_ayuda")
			expect((Scoring.adviceFor({ ballsLostCarrying = 3 }, 300, nil, Config))).toBe("consejo_abrazo")
			expect((Scoring.adviceFor({ missedTackles = 3 }, 300, nil, Config))).toBe("consejo_placaje")
			expect((Scoring.adviceFor({ firstChain = true, catapults = 1 }, 300, nil, Config))).toBe("consejo_cadena")
			local id, params = Scoring.adviceFor(
				{ catapults = 2 },
				300,
				{ { technique = "Catapulta", left = 3 } },
				Config
			)
			expect(id).toBe("consejo_tecnica")
			expect(params.n).toBe(3)
			expect((Scoring.adviceFor({ catapults = 0 }, 300, nil, Config))).toBe("consejo_catapulta")
			expect((Scoring.adviceFor({ catapults = 2 }, 300, nil, Config))).toBe("consejo_bien")
		end)
		it("§6.12.2: puntuación de la jugada (Trapogol 5, catapulta 3, gol lejano 2…)", function()
			expect(Scoring.playScore({ trapogol = true, catapult = true }, Config)).toBe(8)
			expect(Scoring.playScore({ distance = 45 }, Config)).toBe(2)
			expect(Scoring.playScore({ distance = 30 }, Config)).toBe(0)
			expect(Scoring.isComeback(2, true)).toBeTruthy()
		end)
	end)

	describe("Bots (DOC 04 §4.15) y QA-30", function()
		it(
			"nunca hacen faltas: placan al portador; al que no lleva balón solo cerca y nunca por la espalda en carrera",
			function()
				local ball = V3.new(0, 0, 0)
				expect(
					BotBrain.legalTackle(
						{ carrying = true, pos = V3.new(40, 0, 0) },
						ball,
						V3.new(42, 0, 0),
						true,
						Config
					)
				).toBeTruthy()
				expect(
					BotBrain.legalTackle(
						{ carrying = false, pos = V3.new(25, 0, 0) },
						ball,
						V3.new(27, 0, 0),
						false,
						Config
					)
				).toBeFalsy()
				local target = { carrying = false, pos = V3.new(5, 0, 0), look = V3.new(1, 0, 0) }
				expect(BotBrain.legalTackle(target, ball, V3.new(2, 0, 0), true, Config)).toBeFalsy() -- por la espalda
				expect(BotBrain.legalTackle(target, ball, V3.new(8, 0, 0), true, Config)).toBeTruthy() -- de frente
			end
		)
		it("sin faltas: sale del área antes de los 3 s (regla 12), salvo el portero", function()
			local lp = V3.new(-50, 0, 4)
			expect(BotBrain.leaveOwnArea("Corredor", 1.0, lp, -56, -1, Config)).toBe(nil)
			local exit = BotBrain.leaveOwnArea("Corredor", 1.7, lp, -56, -1, Config)
			expect(exit ~= nil).toBeTruthy()
			-- El punto de salida queda fuera del área (más allá de 14 studs de la línea de gol).
			expect(math.abs(exit.X - -56) > Config.Field.AreaDepth).toBeTruthy()
			expect(BotBrain.leaveOwnArea("Ancla", 9, lp, -56, -1, Config)).toBe(nil)
			local right = BotBrain.leaveOwnArea("Muelle", 2.0, V3.new(50, 0, 0), 56, 1, Config)
			expect(math.abs(right.X - 56) > Config.Field.AreaDepth).toBeTruthy()
		end)
		it("pizarra: un solo perseguidor del balón suelto, nunca el portero", function()
			local team = {
				{ id = 1, pos = V3.new(1, 0, 0), position = "Ancla" },
				{ id = 2, pos = V3.new(10, 0, 0), position = "Corredor" },
				{ id = 3, pos = V3.new(20, 0, 0), position = "Muelle" },
			}
			expect(BotBrain.chaser(team, V3.zero)).toBe(2)
		end)
		it("cargas de pase y de catapulta dentro de los límites", function()
			local Hd, C = Config.Hands, Config.Catapult
			expect(BotBrain.passCharge(5, Config)).toBe(Hd.PassChargeMin)
			expect(BotBrain.passCharge(100, Config)).toBe(Hd.PassChargeMax)
			expect(BotBrain.catapultCharge(50, nil, 1, Config)).toBeNear(C.ChargeMax, 1e-9)
			expect(BotBrain.catapultCharge(15, nil, 1, Config)).toBeNear(C.ChargeMin, 1e-9)
		end)
		it("QA-30: 200 partidos de bots contra bots sin bloqueos, sin faltas y con goles", function()
			local rng = H.Random.new(30)
			local half, width = Config.Field.Length / 2, Config.Field.Width / 2
			local kinds = {
				move = true,
				fetch = true,
				carry = true,
				pass = true,
				handPass = true,
				tackle = true,
				catapult = true,
				launch = true,
				ride = true,
				reach = true,
				hangBar = true,
			}
			local totalGoals, illegal, stuckMatches = 0, 0, 0
			local positions = { "Ancla", "Muelle", "Corredor", "Corredor" }
			for _match = 1, 200 do
				local bots = {}
				for i = 1, 8 do
					local team = if i <= 4 then "A" else "B"
					local side = if team == "A" then -1 else 1
					table.insert(bots, {
						id = i,
						team = team,
						side = side,
						position = positions[(i - 1) % 4 + 1],
						pos = V3.new(side * rng:NextNumber(10, 40), 0, rng:NextNumber(-20, 20)),
						look = V3.new(-side, 0, 0),
						down = 0,
					})
				end
				local ball = { pos = V3.new(0, 0, 0), holder = nil }
				local lastBallMove, lastBallPos = 0, ball.pos
				local stuck = false
				for tick = 1, 300 do -- 30 s a 10 Hz
					local t = tick * 0.1
					for _, b in bots do
						b.down = math.max(0, b.down - 0.1)
					end
					local chasers = {}
					for _, team in { "A", "B" } do
						local list = {}
						for _, b in bots do
							if b.team == team then
								table.insert(list, { id = b.id, pos = b.pos, position = b.position, down = b.down > 0 })
							end
						end
						chasers[team] = BotBrain.chaser(list, ball.pos)
					end
					for _, me in bots do
						if me.down <= 0 then
							local mates, rivals = {}, {}
							for _, o in bots do
								if o ~= me then
									local entry = {
										id = o.id,
										pos = o.pos,
										look = o.look,
										position = o.position,
										carrying = ball.holder == o.id,
										down = o.down > 0,
									}
									table.insert(if o.team == me.team then mates else rivals, entry)
								end
							end
							local holder = nil
							for _, o in bots do
								if ball.holder == o.id then
									holder = { id = o.id, team = o.team }
								end
							end
							local myGoal = V3.new(me.side * half, 0, 0)
							local theirGoal = V3.new(-me.side * half, 0, 0)
							local d = BotBrain.decide({
								me = {
									id = me.id,
									team = me.team,
									position = me.position,
									pos = me.pos,
									look = me.look,
									carrying = ball.holder == me.id,
									stamina = 100,
								},
								ball = { pos = ball.pos, holder = holder },
								mates = mates,
								rivals = rivals,
								myGoal = myGoal,
								theirGoal = theirGoal,
								inOwnArea = math.abs(me.pos.X - myGoal.X) < Config.Field.AreaDepth,
								ballInOwnArea = math.abs(ball.pos.X - myGoal.X) < Config.Field.AreaDepth
									and math.abs(ball.pos.Z) < Config.Field.AreaWidth / 2,
								chaserId = chasers[me.team],
								technique = 0.5,
								roll = rng:NextNumber(),
							}, Config)
							if not kinds[d.kind] then
								error("decisión desconocida: " .. tostring(d.kind))
							end
							local point = d.point or me.pos
							if point.X ~= point.X or point.Z ~= point.Z then
								error("punto NaN")
							end
							-- Ejecución simplificada.
							local speed = if d.sprint then Config.Body.SprintSpeed else Config.Body.RunSpeed
							local dir = V3.new(point.X - me.pos.X, 0, point.Z - me.pos.Z)
							if dir.Magnitude > 0.5 then
								me.look = dir.Unit
								local step = math.min(dir.Magnitude, speed * 0.1)
								me.pos = me.pos + dir.Unit * step
							end
							me.pos = V3.new(math.clamp(me.pos.X, -half, half), 0, math.clamp(me.pos.Z, -width, width))
							if
								d.kind == "fetch"
								and not ball.holder
								and (ball.pos - me.pos).Magnitude
									< Config.Hands.AssistReach + Config.Ball.Diameter / 2
							then
								ball.holder = me.id
							elseif (d.kind == "pass" or d.kind == "handPass") and ball.holder == me.id and d.target then
								ball.holder = d.target
							elseif d.kind == "tackle" and d.target then
								local target
								for _, o in bots do
									if o.id == d.target then
										target = o
									end
								end
								if target and (target.pos - me.pos).Magnitude < Config.Tackle.HitRange + 1 then
									local legal = BotBrain.legalTackle(
										{ carrying = ball.holder == target.id, pos = target.pos, look = target.look },
										ball.pos,
										me.pos,
										d.sprint == true,
										Config
									)
									if not legal then
										illegal += 1
									end
									target.down = Config.Body.GetUpAuto
									if ball.holder == target.id then
										ball.holder = nil
										ball.pos = target.pos + V3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
									end
								end
							end
						end
					end
					-- Balón y goles.
					for _, b in bots do
						if ball.holder == b.id then
							ball.pos = b.pos
							if
								math.abs(b.pos.X - (-b.side * half)) < 3
								and math.abs(b.pos.Z) < Config.Field.GoalWidth / 2
							then
								totalGoals += 1
								ball.holder = nil
								ball.pos = V3.zero
								for _, o in bots do
									o.pos = V3.new(o.side * rng:NextNumber(10, 40), 0, rng:NextNumber(-20, 20))
								end
							end
						end
					end
					if (ball.pos - lastBallPos).Magnitude > 0.1 or ball.holder then
						lastBallMove, lastBallPos = t, ball.pos
					elseif t - lastBallMove > 10 then
						stuck = true
					end
				end
				if stuck then
					stuckMatches += 1
				end
			end
			expect(illegal).toBe(0)
			expect(stuckMatches).toBe(0)
			expect(totalGoals > 0).toBeTruthy()
			print(
				string.format("      [QA-30] 200 partidos simulados · %d goles · 0 faltas · 0 bloqueos", totalGoals)
			)
		end)
	end)
end
