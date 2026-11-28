-- Pruebas del flujo del partido: MatchState (100 % del diagrama), reloj, comentaristas, emparejamiento.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local MSM = H.shared("Logic/MatchStateMachine")
	local MatchClock = H.shared("Logic/MatchClock")
	local CommentaryDirector = H.shared("Logic/CommentaryDirector")
	local MM = H.shared("Logic/MatchmakingLogic")
	local Scoring = H.shared("Logic/Scoring")
	local CommentaryLines = H.shared("Content/CommentaryLines")

	describe("MatchState (DOC 06 §6.2) — solo transiciones del diagrama", function()
		it("rechaza transiciones ilegales", function()
			local sm = MSM.new("Lobby")
			local ok = pcall(function()
				sm:transition("EnJuego", 0)
			end)
			expect(ok).toBeFalsy()
			expect(MSM.canTransition("Gol", "Saque")).toBeFalsy() -- debe pasar por Repetición
			expect(MSM.canTransition("Falta", "EnJuego")).toBeFalsy() -- debe pasar por Saque
		end)
		it("tras 5:00 en empate → gol de oro", function()
			expect(MSM.afterFullTime(2, 2)).toBe("GolDeOro")
			expect(MSM.afterFullTime(3, 2)).toBe("Final")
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
			-- Partido 1: gol, falta, descanso, final por resultado
			run({ "Emparejando", "Presentacion", "Saque", "EnJuego", "Gol", "Repeticion", "Saque", "EnJuego", "Falta", "Saque", "EnJuego", "Descanso", "Saque", "EnJuego", "Final", "Resultados", "Lobby" })
			-- Partido 2: empate → gol de oro → final
			run({ "Emparejando", "Presentacion", "Saque", "EnJuego", "GolDeOro", "Final", "Resultados", "Lobby" })
			-- Partido 3: empate → gol de oro → penaltis → final
			run({ "Emparejando", "Presentacion", "Saque", "EnJuego", "GolDeOro", "Penaltis", "Final", "Resultados", "Lobby" })
			local n = 0
			for _, e in MSM.Edges do
				if covered[e[1] .. ">" .. e[2]] then
					n += 1
				end
			end
			expect(n).toBe(#MSM.Edges)
		end)
	end)

	describe("Reloj (DOC 04 §4.2/§4.4)", function()
		it("dos mitades de 2:30", function()
			local c = MatchClock.new(150, 30)
			for _ = 1, 150 * 10 do
				c:tick(0.1, "EnJuego")
			end
			expect(c:halfOver()).toBeTruthy()
			expect(c.elapsed).toBeNear(150, 1e-6)
		end)
		it("se detiene en goles/faltas hasta 30 s en total y luego corre", function()
			local c = MatchClock.new(150, 30)
			c:tick(20, "Gol", true)
			expect(c.elapsed).toBe(0)
			c:tick(20, "Falta", true) -- 10 s de parada + 10 s corriendo
			expect(c.stoppageUsed).toBe(30)
			expect(c.elapsed).toBe(10)
			c:tick(5, "Falta", true)
			expect(c.elapsed).toBe(15)
		end)
		it("minuto de oro de 4:30 a 5:00", function()
			local c = MatchClock.new(150, 30, 270)
			c:tick(150, "EnJuego")
			c:startSecondHalf()
			c:tick(119, "EnJuego")
			expect(c:isGoldenMinute()).toBeFalsy()
			c:tick(2, "EnJuego")
			expect(c:isGoldenMinute()).toBeTruthy()
			c:tick(40, "EnJuego")
			expect(c:isFullTime()).toBeTruthy()
		end)
		it("formato m:ss", function()
			expect(MatchClock.format(150)).toBe("2:30")
			expect(MatchClock.format(5)).toBe("0:05")
		end)
	end)

	describe("Calcetines comentaristas (DOC 03)", function()
		it("hay líneas para cada categoría en ES, EN y PT", function()
			for cat, list in CommentaryLines.ByCategory do
				expect(#list > 0).toBeTruthy()
				for _, line in list do
					local t = CommentaryLines.Text[line.id]
					expect(t ~= nil).toBeTruthy()
					expect(type(t.es) == "string" and type(t.en) == "string" and type(t.pt) == "string").toBeTruthy()
				end
			end
		end)
		it("incluye los ejemplos canónicos", function()
			local found1, found2 = false, false
			for _, t in CommentaryLines.Text do
				if t.es == "¡Ha volado más que mi colada!" then
					found1 = true
				end
				if t.es == "Técnicamente, eso también es un gol. De los otros." then
					found2 = true
				end
			end
			expect(found1 and found2).toBeTruthy()
		end)
		it("8 s de enfriamiento", function()
			local d = CommentaryDirector.new(Config, CommentaryLines.ByCategory, {}, 1)
			expect(d:offer("Gol", 0) ~= nil).toBeTruthy()
			expect(d:offer("Gol", 7.9)).toBe(nil)
			expect(d:offer("Gol", 16) ~= nil).toBeTruthy()
		end)
		it("prioridad gol > catapulta > falta > caída > relleno durante el enfriamiento", function()
			local d = CommentaryDirector.new(Config, CommentaryLines.ByCategory, {}, 2)
			d:offer("Relleno", 0)
			d:offer("Caida", 6.5)
			d:offer("Gol", 7)
			d:offer("Falta", 7.5)
			local line = d:update(8.1)
			expect(line ~= nil).toBeTruthy()
			local cat
			for c, list in CommentaryLines.ByCategory do
				for _, l in list do
					if l.id == line.id then
						cat = c
					end
				end
			end
			expect(CommentaryDirector.Family[cat]).toBe("Gol")
		end)
		it("máximo 12 por partido", function()
			local d = CommentaryDirector.new(Config, CommentaryLines.ByCategory, {}, 3)
			local said = 0
			for i = 0, 40 do
				if d:offer("Gol", i * 9) then
					said += 1
				end
			end
			expect(said).toBe(12)
		end)
		it("ninguna línea repetida en 3 partidos", function()
			local history = {}
			local all = {}
			for match = 1, 3 do
				local d = CommentaryDirector.new(Config, CommentaryLines.ByCategory, CommentaryDirector.flattenHistory(history), match)
				local cats = { "Gol", "Catapulta", "Falta", "Caida", "Relleno" }
				for i = 0, 30 do
					d:offer(cats[(i % #cats) + 1], i * 9)
				end
				for _, id in d:usedIds() do
					expect(all[id]).toBe(nil)
					all[id] = true
				end
				history = CommentaryDirector.pushHistory(history, d:usedIds(), Config.Commentary.NoRepeatMatches - 1)
			end
		end)
	end)

	describe("Emparejamiento (DOC 04 §4.5) y desconexión (QA-03)", function()
		local function ticket(id, mmr, t, mode, party)
			return { id = id, mmr = mmr, ping = 0.05, joinedAt = t, mode = mode or "Casual", party = party }
		end
		it("ventana ampliada cada 10 s", function()
			local w0 = MM.window(0, Config)
			local w1 = MM.window(10, Config)
			local w2 = MM.window(25, Config)
			expect(w1 - w0).toBe(100)
			expect(w2 - w0).toBe(200)
		end)
		it("Casual: bots a los 45 s", function()
			local ts = { ticket(1, 1000, 0), ticket(2, 1050, 1) }
			local res = MM.tryForm(ts, "Casual", 44, Config)
			expect(res).toBe(nil)
			res = MM.tryForm(ts, "Casual", 45, Config)
			expect(res ~= nil).toBeTruthy()
			expect(res.botsA + res.botsB).toBe(6)
		end)
		it("8 jugadores compatibles → partido inmediato y equilibrado", function()
			local ts = {}
			for i = 1, 8 do
				table.insert(ts, ticket(i, 900 + i * 10, 0)) -- todos dentro de la ventana inicial de 100
			end
			local res = MM.tryForm(ts, "Casual", 0, Config)
			expect(res ~= nil).toBeTruthy()
			expect(#res.teams.A).toBe(4)
			expect(#res.teams.B).toBe(4)
		end)
		it("Ranked: solo humanos y espera máxima de 90 s", function()
			local ts = { ticket(1, 1000, 0, "Ranked") }
			local res, status = MM.tryForm(ts, "Ranked", 60, Config)
			expect(res).toBe(nil)
			expect(status).toBe("buscando")
			res, status = MM.tryForm(ts, "Ranked", 90, Config)
			expect(res).toBe(nil)
			expect(status).toBe("ranked_timeout")
		end)
		it("los grupos juegan en el mismo equipo", function()
			local ts = {
				ticket(1, 1000, 0, "Casual", { 1, 2 }),
				ticket(2, 1100, 0, "Casual", { 1, 2 }),
				ticket(3, 1000, 1),
			}
			local res = MM.tryForm(ts, "Casual", 50, Config)
			local inA1 = table.find(res.teams.A, 1) ~= nil
			local inA2 = table.find(res.teams.A, 2) ~= nil
			expect(inA1).toBe(inA2)
		end)
		it("QA-03: un hueco nunca dura más de 5 s sin bot; vuelta en 60 s", function()
			expect(MM.disconnectAction(4.9, false, Config)).toBe("esperar")
			expect(MM.disconnectAction(5.0, false, Config)).toBe("meter_bot")
			expect(MM.disconnectAction(30, true, Config)).toBe("esperar")
			expect(MM.disconnectAction(60, true, Config)).toBe("liberar_hueco")
		end)
		it("tres abandonos en 24 h bloquean Ranked 30 min", function()
			local a, lock = MM.registerAbandon({}, 1000)
			a, lock = MM.registerAbandon(a, 2000)
			expect(lock).toBe(0)
			a, lock = MM.registerAbandon(a, 3000)
			expect(lock).toBe(3000 + 1800)
			local _, lock2 = MM.registerAbandon({ 0 }, 90000) -- uno antiguo no cuenta
			expect(lock2).toBe(0)
		end)
	end)

	describe("MVP y consejo de Don Relleno", function()
		it("elige al de mayor valor", function()
			local id = Scoring.pickMVP({ a = { goals = 1 }, b = { goals = 2 }, c = { tackles = 3 } })
			expect(id).toBe("b")
		end)
		it("aconseja levantarse antes si pasa > 15 % en el suelo", function()
			local advice = Scoring.adviceFor({ timeOnGround = 60 }, 300, nil)
			expect(advice).toBe("consejo_suelo")
		end)
	end)
end
