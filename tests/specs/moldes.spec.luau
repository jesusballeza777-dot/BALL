-- [U-11] Prompt 24 «Los del Estante»: moldes de los personajes de las láminas (QA-46, QA-47, QA-49, QA-52, QA-54,
-- QA-55, QA-59). Las medidas de las maquetas se comprueban además en la vista previa (preview/tools).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local MR = H.shared("Logic/MoldRules")
	local M = Config.Molds

	describe("Moldes: datos (prompt 24)", function()
		it("13 moldes, 2 variantes y 3 conjuntos; el M-00 por defecto", function()
			expect(#M.Order).toBe(18)
			expect(M.Default).toBe("M00")
			local kinds = { M = 0, VR = 0, CJ = 0 }
			for _, id in M.Order do
				local k = string.match(id, "^(%a+)")
				kinds[k] += 1
				expect(M.List[id] ~= nil).toBeTruthy()
			end
			expect(kinds.M).toBe(13)
			expect(kinds.VR).toBe(2)
			expect(kinds.CJ).toBe(3)
		end)
		it("tres clases: Cabeza, Apéndice mayor y Cuerpo completo (§6.2)", function()
			expect(MR.spec("M08", Config).class).toBe("Completo")
			expect(MR.spec("M07", Config).class).toBe("Apendice")
			expect(MR.spec("M11", Config).class).toBe("Apendice")
			expect(MR.spec("VR01", Config).class).toBe("Apendice")
			expect(MR.spec("M03", Config).class).toBe("Cabeza")
		end)
		it("las variantes y los conjuntos heredan de su molde base", function()
			local vr = MR.spec("VR02", Config)
			expect(vr.baseId).toBe("M05")
			expect(vr.ears).toBe("puntiagudas")
			expect(vr.jacket).toBe("#1B2550")
			expect(MR.spec("CJ01", Config).baseId).toBe("M00")
		end)
		it("cada personaje cita sus láminas y tiene paleta", function()
			for _, id in M.Order do
				local s = MR.spec(id, Config)
				expect(#s.refs >= 1).toBeTruthy()
				expect(type(s.fur) == "string" and string.sub(s.fur, 1, 1) == "#").toBeTruthy()
			end
		end)
		it("ni un precio en los datos de los moldes (economía pendiente)", function()
			for _, id in M.Order do
				local d = M.List[id]
				expect(d.price == nil and d.robux == nil and d.retales == nil).toBeTruthy()
			end
		end)
	end)

	describe("QA-46 · hitbox y envolvente", function()
		it("la hitbox es la del cuerpo para todos: los moldes no la tocan", function()
			for _, id in M.Order do
				local s = MR.spec(id, Config)
				expect(s.hitbox == nil and s.collision == nil and s.mass == nil).toBeTruthy()
			end
			expect(Config.Body.RootCapsule.radius * 2).toBeNear(2.6, 1e-9)
		end)
		it("la envolvente es 7,2 de alto, 3,4 de ancho, 1 de cola y 1,4 de apéndice plegado", function()
			expect(MR.withinEnvelope({ height = 7.2, width = 3.4, tailBack = 1, appendixDepth = 1.4 }, Config)).toBeTruthy()
			local ok, why = MR.withinEnvelope({ height = 7.5, width = 3 }, Config)
			expect(ok).toBeFalsy()
			expect(why).toBe("altura")
			expect((MR.withinEnvelope({ height = 6, width = 3, tailBack = 1.3 }, Config))).toBeFalsy()
		end)
	end)

	describe("QA-47 · zonas reservadas", function()
		it("las solapas de chaqueta tapan menos del 15 % del frontal", function()
			local w = M.LapelWidth
			expect(MR.frontCover({ w, w }, Config) < 0.15).toBeTruthy()
			expect(MR.frontOk({ w, w }, Config)).toBeTruthy()
			expect(MR.frontOk({ 0.4 }, Config)).toBeFalsy()
		end)
	end)

	describe("QA-49 / QA-54 / QA-55 / QA-59 · límites de partido", function()
		it("como máximo 3 accesorios en partido contando los del jugador", function()
			expect(MR.matchAccessories("M04", 0, Config)).toBe(2)
			expect(MR.matchAccessories("M04", 2, Config)).toBe(1)
			expect(MR.matchAccessories("M04", 3, Config)).toBe(0)
			expect(MR.matchAccessories("M05", 0, Config)).toBe(0)
		end)
		it("orejas bajo sombrero: aplasta, encima o incompatible", function()
			expect(MR.hatRule("M03", Config)).toBe("Aplasta")
			expect(MR.hatRule("M01", Config)).toBe("Encima")
			-- Fichas M-09 §8 y M-12 §8 (C-30, C-31): astas y antenas se pliegan bajo el gorro.
			expect(MR.hatRule("M09", Config)).toBe("Aplasta")
			expect(MR.hatRule("M12", Config)).toBe("Aplasta")
			-- Sin dato, la regla por defecto es «Encima»; «Incompatible» sigue siendo un valor válido.
			expect(MR.hatRule("M00", Config) ~= "Incompatible").toBeTruthy()
		end)
		it("apéndices desplegados solo fuera del juego activo", function()
			expect(MR.appendixOpen("Gol")).toBeTruthy()
			expect(MR.appendixOpen("Vestidor")).toBeTruthy()
			expect(MR.appendixOpen("EnJuego")).toBeFalsy()
		end)
		it("la utilería nunca en el juego activo", function()
			expect(MR.propVisible("CJ01", "Celebracion", Config)).toBeTruthy()
			expect(MR.propVisible("CJ01", "EnJuego", Config)).toBeFalsy()
			expect(MR.propVisible("M03", "Celebracion", Config)).toBeFalsy()
		end)
	end)

	describe("QA-52 · interruptor y datos", function()
		it("moldes_activos apagado por defecto: todo se trata como el M-00", function()
			expect(Config.LiveOps.Switches.moldes_activos.default).toBe(false)
			expect(MR.effective("M05", false, Config)).toBe("M00")
			expect(MR.effective("M05", true, Config)).toBe("M05")
			expect(MR.effective("inventado", true, Config)).toBe("M00")
		end)
		it("el servidor rechaza moldes que no existen o con el interruptor apagado", function()
			expect((MR.canEquip("M02", true, Config))).toBeTruthy()
			expect((MR.canEquip("M99", true, Config))).toBeFalsy()
			expect((MR.canEquip("M02", false, Config))).toBeFalsy()
			expect((MR.canEquip("M00", false, Config))).toBeTruthy()
			expect((MR.canEquip(42, true, Config))).toBeFalsy()
		end)
	end)
end
