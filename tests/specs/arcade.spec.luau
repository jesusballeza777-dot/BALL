-- Modo arcade [U-04…U-06]: porterías, posiciones con habilidad, tiro cargado, pase directo, balón cambiante,
-- eventos del campo y estadios nuevos (petición del propietario, 30-nov-2026).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local SD = H.shared("Logic/StadiumDefinition")

	describe(
		"Porterías 40 × 21 (U-09: un tercio más pequeñas que 60 × 31,5) con área a todo el ancho (U-05)",
		function()
			it("dos tercios de 60 × 31,5 y solo el campo grande (escala 2)", function()
				expect(Config.Field.GoalWidth).toBeNear(60 * 2 / 3, 1e-9)
				expect(Config.Field.GoalHeight).toBeNear(31.5 * 2 / 3, 1e-9)
				expect(Config.Field.PlayScale).toBe(2)
			end)
			it("el larguero queda bajo el techo y la boca cabe en el campo y en el área", function()
				expect(Config.Field.CeilingHeight > Config.Field.GoalHeight).toBeTruthy()
				expect(Config.Field.GoalWidth < Config.Field.Width).toBeTruthy()
				expect(Config.Field.AreaWidth >= Config.Field.GoalWidth).toBeTruthy()
				expect(Config.Field.AreaWidth <= Config.Field.Width).toBeTruthy()
			end)
		end
	)

	describe("Posiciones con habilidad especial", function()
		it("nueve posiciones (U-09: Lanzador y Electro), cada una con su habilidad", function()
			expect(#Config.Arcade.Positions.Order).toBe(9)
			for _, pos in Config.Arcade.Positions.Order do
				local ab = AR.abilityOf(pos, Config)
				expect(Config.Arcade.Abilities[ab] ~= nil).toBeTruthy()
			end
		end)
		it("el portero se hace gigante 3 s y tarda 15 s en volver a usarlo", function()
			local st = AR.newAbility()
			expect(AR.use(st, "Gigante", 10, Config)).toBeTruthy()
			expect(AR.active(st, 12.9)).toBeTruthy()
			expect(AR.active(st, 13.1)).toBeFalsy()
			expect(AR.use(st, "Gigante", 20, Config)).toBeFalsy()
			expect(AR.cooldownLeft(st, "Gigante", 17.5, Config)).toBeNear(0.5, 1e-9)
			expect(AR.use(st, "Gigante", 25, Config)).toBeTruthy()
		end)
		it("el corredor tiene turbo, el defensor placaje de área y el delantero más potencia", function()
			expect(AR.abilityOf("Corredor", Config)).toBe("Turbo")
			expect(AR.abilityOf("Defensor", Config)).toBe("PlacajeArea")
			expect(Config.Arcade.Abilities.Turbo.speedMult > 1).toBeTruthy()
			local _, normal = AR.shot(1.2, "Corredor", false, Config)
			local _, del = AR.shot(1.2, "Delantero", false, Config)
			expect(del > normal).toBeTruthy()
		end)
		it("alineación: Portero + 3 posiciones distintas, con la del jugador", function()
			local l = AR.lineup("Tanque", nil, Config)
			expect(#l).toBe(4)
			expect(l[1]).toBe("Ancla")
			expect(l[2]).toBe("Tanque")
			local seed = 0
			local r = function()
				seed = (seed * 9301 + 49297) % 233280
				return seed / 233280
			end
			local b = AR.lineup(nil, r, Config)
			local seen = {}
			for _, p in b do
				expect(seen[p]).toBe(nil)
				seen[p] = true
			end
			expect(#b).toBe(4)
		end)
	end)

	describe("Tiro cargado y pase directo", function()
		it("cuanto más se mantiene, más fuerte y más alto; se puede medir de 0 a 100 %", function()
			local f0, v0, p0 = AR.shot(0, "Corredor", false, Config)
			local f1, v1, p1 = AR.shot(0.6, "Corredor", false, Config)
			local f2, v2, p2 = AR.shot(5, "Corredor", false, Config)
			expect(f0).toBe(0)
			expect(f1).toBeNear(0.5, 1e-9)
			expect(f2).toBe(1)
			expect(v1 > v0 and v2 > v1).toBeTruthy()
			expect(p1 > p0 and p2 > p1).toBeTruthy()
			local _, vs = AR.shot(1.2, "Delantero", true, Config)
			expect(vs > v2 * 1.5).toBeTruthy()
		end)
		it("el pase elige al compañero de delante; si no hay, al más cercano", function()
			local mates = { { id = 1, x = 20, z = 2 }, { id = 2, x = -6, z = 0 }, { id = 3, x = 10, z = 30 } }
			expect(AR.passTarget({ x = 0, z = 0 }, { x = 1, z = 0 }, mates, Config)).toBe(1)
			expect(AR.passTarget({ x = 0, z = 0 }, { x = 0, z = -1 }, { mates[2] }, Config)).toBe(2)
		end)
	end)

	describe("Balón que cambia y campo con vida", function()
		it("seis cambios del balón y doce eventos del campo (U-09), anunciados antes", function()
			expect(#Config.Arcade.BallMutators.Order).toBe(6)
			expect(#Config.Arcade.ArenaEvents.Order).toBe(12)
			expect(Config.Arcade.BallMutators.Warning >= Config.Stadiums.MinWarning).toBeTruthy()
			expect(Config.Arcade.ArenaEvents.Warning >= Config.Stadiums.MinWarning).toBeTruthy()
		end)
		it("modificadores del balón", function()
			expect(AR.ballMods("Gigante", Config).scale).toBe(1.6)
			expect(AR.ballMods("Flotante", Config).gravity).toBe(0.35)
			expect(AR.ballMods("Pesada", Config).speed < 1).toBeTruthy()
			expect(AR.ballMods(nil, Config).scale).toBe(1)
		end)
		it("el siguiente cambio no repite el anterior y llega en su ventana", function()
			local r = function()
				return 0
			end
			local name, at = AR.nextOf(Config.Arcade.BallMutators, "Gigante", 10, r)
			expect(name ~= "Gigante").toBeTruthy()
			expect(at).toBe(10 + Config.Arcade.BallMutators.Every[1])
		end)
		it("la portería móvil se desliza dentro del campo", function()
			local W = Config.Field.Width
			local half = Config.Arcade.ArenaEvents.List.PorteriaMovil.width / 2
			for t = 0, 6, 0.5 do
				local off = AR.goalOffset(t, W, Config)
				expect(math.abs(off) + half <= W / 2 + 1e-9).toBeTruthy()
			end
		end)
	end)

	describe("Estadios nuevos: Luna, Volcán y Discoteca", function()
		it("existen, son simétricos y aún no entran en la rotación de Roblox", function()
			for _, name in { "Luna", "Volcan", "Disco" } do
				expect(table.find(Config.Stadiums.Order, name) ~= nil).toBeTruthy()
				local ok, problems = SD.checkSymmetry(name)
				if not ok then
					error(name .. ": " .. table.concat(problems, "; "))
				end
				expect(Config.Stadiums[name].enabled).toBeFalsy()
			end
		end)
		it("los géiseres y aceleradores están en espejo", function()
			local g = Config.Stadiums.Volcan.elements[1].geysers
			expect(g[1][1] + g[2][1]).toBe(Config.Field.Length)
			local pads = Config.Stadiums.Disco.elements[2].pads
			expect(pads[1][1] + pads[2][1]).toBe(Config.Field.Length)
		end)
	end)
	describe("[U-07] Tiros con más dinamismo", function()
		local S = Config.Arcade.Shot
		it("ventana de tiro perfecto, sobrecarga y normal", function()
			expect(AR.shotQuality(S.chargeTime * 0.85, Config)).toBe("perfecto")
			expect(AR.shotQuality(S.chargeTime * 0.5, Config)).toBe("normal")
			expect(AR.shotQuality(S.chargeTime + Config.Arcade.ShotStyle.overHold + 0.1, Config)).toBe("sobrecarga")
		end)
		it("el perfecto va más rápido que uno normal y la sobrecarga se desvía", function()
			local perf = AR.styleShot(S.chargeTime * 0.85, "Corredor", false, {}, Config)
			local _, plain = AR.shot(S.chargeTime * 0.85, "Corredor", false, Config)
			expect(perf.speed > plain).toBeTruthy()
			expect(perf.errorDeg).toBe(0)
			local over = AR.styleShot(S.chargeTime + 2, "Corredor", false, {}, Config)
			expect(over.errorDeg > 0).toBeTruthy()
		end)
		it("de primera: carga mínima y más potencia; volea: más fuerte y más rasa", function()
			local quick = AR.styleShot(0, "Corredor", false, { firstTime = true }, Config)
			expect(quick.f >= Config.Arcade.ShotStyle.firstTimeMinCharge - 1e-9).toBeTruthy()
			local ground = AR.styleShot(0.6, "Corredor", false, {}, Config)
			local volley = AR.styleShot(0.6, "Corredor", false, { airborne = true }, Config)
			expect(volley.speed > ground.speed).toBeTruthy()
			expect(volley.pitch < ground.pitch).toBeTruthy()
		end)
		it("el efecto curva hacia el lado del movimiento y no empuja hacia delante", function()
			local ax, az = AR.curveAccel({ x = 1, z = 0 }, { x = 0, z = 1 }, Config)
			expect(ax).toBeNear(0, 1e-9)
			expect(az).toBeNear(Config.Arcade.ShotStyle.curveAccel, 1e-9)
			local bx, bz = AR.curveAccel({ x = 1, z = 0 }, { x = 1, z = 0 }, Config)
			expect(bx).toBeNear(0, 1e-9)
			expect(bz).toBeNear(0, 1e-9)
		end)
	end)

	describe("[U-07] Porterías que cambian de tamaño", function()
		local F = Config.Field
		it("gigantes y mini; el ancho nunca pasa de la banda", function()
			local hw, h = AR.goalSize("Gigantes", 1, nil, F.Width / 2 - 1, Config)
			expect(hw <= F.Width / 2 - 1).toBeTruthy()
			expect(h).toBeNear(F.GoalHeight * 1.5, 1e-9)
			local mw, mh = AR.goalSize("Mini", -1, nil, 999, Config)
			expect(mw).toBeNear(F.GoalWidth / 4, 1e-9)
			expect(mh < F.GoalHeight).toBeTruthy()
		end)
		it("«del líder»: crece la del que gana y encoge la del que pierde", function()
			local _, hLead = AR.goalSize("Lider", 1, 1, 999, Config)
			local _, hLose = AR.goalSize("Lider", -1, 1, 999, Config)
			expect(hLead > F.GoalHeight and hLose < F.GoalHeight).toBeTruthy()
		end)
	end)

	describe("[U-07] Despeje del portero y reparto del balón", function()
		it("pase largo al compañero libre más adelantado", function()
			local k = { x = -50, z = 0, side = -1 }
			local mates = { { id = 2, x = -30, z = 0 }, { id = 3, x = 10, z = 20 }, { id = 4, x = 20, z = -20 } }
			local rivals = { { id = 9, x = 22, z = -18 } }
			local c = AR.clearance(k, mates, rivals, 32, Config)
			expect(c.kind).toBe("pase")
			expect(c.id).toBe(3)
		end)
		it("sin compañero libre: patadón hacia la banda con menos rivales, lejos de su portería", function()
			local k = { x = 50, z = 0, side = 1 }
			local rivals = { { id = 9, x = 30, z = 10 }, { id = 8, x = 20, z = 12 } }
			local c = AR.clearance(k, {}, rivals, 32, Config)
			expect(c.kind).toBe("despeje")
			expect(c.x < k.x).toBeTruthy()
			expect(c.z < 0).toBeTruthy()
		end)
		it("como mucho dos por equipo van a por el balón y nunca el portero", function()
			local ps = {}
			for i = 1, 4 do
				table.insert(ps, { id = i, team = "A", x = i * 2, z = 0, keeper = i == 1 })
				table.insert(ps, { id = 10 + i, team = "B", x = -i * 2, z = 0, keeper = i == 1 })
			end
			local set = AR.chasers(ps, { x = 0, z = 0 }, Config)
			local n = 0
			for _ in set do
				n += 1
			end
			expect(n).toBe(2 * Config.Arcade.Spacing.chasers)
			expect(set[1]).toBe(nil)
			expect(set[11]).toBe(nil)
		end)
	end)

	describe("[U-07] Retos de la cancha", function()
		local FC = Config.Arcade.FieldChallenges
		it("cuatro retos, anunciados y con recompensa", function()
			expect(#FC.Order).toBe(4)
			expect(FC.Warning >= Config.Stadiums.MinWarning).toBeTruthy()
			expect(FC.Reward.boost > 0).toBeTruthy()
		end)
		it("aro: cuenta al cruzarlo por dentro", function()
			local ring = { x = 10, y = 6, z = 0 }
			expect(AR.ringHit(9, { x = 11, y = 7, z = 1 }, ring, 5)).toBeTruthy()
			expect(AR.ringHit(9, { x = 11, y = 15, z = 0 }, ring, 5)).toBeFalsy()
			expect(AR.ringHit(11, { x = 12, y = 6, z = 0 }, ring, 5)).toBeFalsy()
		end)
		it("diana: el balón la toca en su banda", function()
			local t = { x = 20, y = 6, z = 32 }
			expect(AR.dianaHit({ x = 21, y = 7, z = 28.5 }, 4, t, 4, 32)).toBeTruthy()
			expect(AR.dianaHit({ x = 21, y = 7, z = -28.5 }, 4, t, 4, 32)).toBeFalsy()
			expect(AR.dianaHit({ x = 21, y = 7, z = 10 }, 4, t, 4, 32)).toBeFalsy()
		end)
	end)
end
