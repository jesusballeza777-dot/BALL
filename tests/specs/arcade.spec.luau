-- Modo arcade [U-04…U-06]: porterías, posiciones con habilidad, tiro cargado, pase directo, balón cambiante,
-- eventos del campo y estadios nuevos (petición del propietario, 30-nov-2026).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/ArcadeRules")
	local SD = H.shared("Logic/StadiumDefinition")

	describe("Porterías 60 × 31,5 (U-04) con área a todo el ancho (U-05)", function()
		it("la mitad más de largo y la mitad más de alto que 40 × 21", function()
			expect(Config.Field.GoalWidth).toBe(40 * 1.5)
			expect(Config.Field.GoalHeight).toBe(21 * 1.5)
		end)
		it("el larguero queda bajo el techo y la boca cabe en el campo y en el área", function()
			expect(Config.Field.CeilingHeight > Config.Field.GoalHeight).toBeTruthy()
			expect(Config.Field.GoalWidth < Config.Field.Width).toBeTruthy()
			expect(Config.Field.AreaWidth >= Config.Field.GoalWidth).toBeTruthy()
			expect(Config.Field.AreaWidth <= Config.Field.Width).toBeTruthy()
		end)
	end)

	describe("Posiciones con habilidad especial", function()
		it("siete posiciones, cada una con su habilidad", function()
			expect(#Config.Arcade.Positions.Order).toBe(7)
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
		it("seis cambios del balón y cuatro eventos del campo, anunciados antes", function()
			expect(#Config.Arcade.BallMutators.Order).toBe(6)
			expect(#Config.Arcade.ArenaEvents.Order).toBe(4)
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
end
