-- Pruebas del arte procedural: regla de 0,3 studs (DOC 12 §12.2) y cobertura del catálogo.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local V3 = H.roblox.Vector3
	local Config = H.shared("Config")
	local Catalog = H.shared("CatalogDefinitions")
	local CosmeticRules = H.shared("Logic/CosmeticRules")
	local BlanditoRig = H.shared("BlanditoRig")
	local ArtKit = H.client("CosmeticRenderer/ArtKit")

	-- Builder que solo mide (como el modo de medición del CosmeticRenderer): aplica la misma escala por parte
	-- con la que el renderizador encaja el arte (dibujado para el cuerpo del Vol. I) en el rig del Vol. II.
	local artScale = CosmeticRules.artScale(BlanditoRig.Parts)
	local function measure(fn)
		local rec = {}
		local b = {}
		local function add(_, partName, size, offset)
			local ps = artScale[partName] or artScale.default
			table.insert(rec, {
				part = partName,
				size = size * ps,
				offset = H.roblox.CFrame.new(offset.Position * ps) * offset.Rotation,
			})
			return {}
		end
		b.box, b.ball, b.cyl = add, add, add
		function b:panel(partName, size, offset)
			add(self, partName, size, offset)
			return {}, nil
		end
		function b:spin() end
		function b:bob() end
		function b:pulse() end
		fn(b, Config.Teams.A)
		return rec
	end

	describe("DOC 12 §12.2 · Accesorios en partido: ≤ 0,3 studs de la silueta", function()
		local allowed = Config.Cosmetics.MaxProtrusion
		local envLo, envHi = CosmeticRules.envelope(BlanditoRig.Parts)
		local lo = envLo - V3.one * allowed
		local hi = envHi + V3.one * allowed
		it("la silueta sale del rig del Vol. II: 6 studs de alto y manoplas a ±1,8", function()
			expect(envHi.Y).toBeNear(Config.Body.Height, 1e-6)
			expect(envLo.Y).toBeNear(0, 1e-6)
			expect(envHi.X).toBeNear(1.8, 1e-6)
			expect(CosmeticRules.EnvelopeMax.Y).toBeNear(envHi.Y, 1e-6)
		end)
		for _, item in Catalog.Items do
			if item.category == "accesorio" then
				it(item.name, function()
					local fn = ArtKit.Accessories[item.itemId]
					expect(fn ~= nil).toBeTruthy()
					local rec = measure(fn)
					expect(#rec > 0).toBeTruthy()
					local s = CosmeticRules.protrusionScale(rec, BlanditoRig.Parts, allowed)
					for _, r in rec do
						local anchor = BlanditoRig.Parts[r.part].pos
						local c = anchor + r.offset.Position * s
						local e = CosmeticRules.rotatedHalfExtents(r.offset.Rotation, r.size / 2) * s
						for _, axis in { "X", "Y", "Z" } do
							expect(c[axis] + e[axis]).toBeAtMost(hi[axis] + 1e-6)
							expect(c[axis] - e[axis]).toBeAtLeast(lo[axis] - 1e-6)
						end
					end
				end)
			end
		end
	end)

	describe("Arte: cada artículo del catálogo tiene representación", function()
		it("diseños corporales, patrones, accesorios, caras y efectos", function()
			local missing = {}
			for _, item in Catalog.Items do
				local ok = true
				if item.category == "cuerpo" then
					ok = ArtKit.Bodies[item.itemId] ~= nil
				elseif item.category == "patron" then
					ok = ArtKit.Patterns[item.itemId] ~= nil
				elseif item.category == "accesorio" then
					ok = ArtKit.Accessories[item.itemId] ~= nil
				elseif item.category == "expresion" then
					ok = ArtKit.Faces[item.itemId] ~= nil
				elseif item.category == "efecto" then
					ok = ArtKit.Effects[item.itemId] ~= nil
				end
				if not ok then
					table.insert(missing, item.itemId)
				end
			end
			if #missing > 0 then
				error("sin arte: " .. table.concat(missing, ", "))
			end
		end)
		it("cada animación y celebración tiene su animación procedural", function()
			local Animations = H.client("RagdollVisual/Animations")
			local missing = {}
			for _, item in Catalog.Items do
				if item.category == "animacion" or item.category == "celebracion" then
					if not Animations.Defs[item.itemId] then
						table.insert(missing, item.itemId)
					end
				end
			end
			if #missing > 0 then
				error("sin animación: " .. table.concat(missing, ", "))
			end
		end)
		it("las animaciones devuelven poses válidas durante toda su duración fija", function()
			local Animations = H.client("RagdollVisual/Animations")
			for id, f in Animations.Defs do
				for k = 0, 10 do
					local pose = f(k * 0.3, 3)
					for joint, cf in pose do
						expect(typeof(cf)).toBe("CFrame")
						local p = cf.Position
						expect(p.X == p.X and p.Y == p.Y and p.Z == p.Z).toBeTruthy()
					end
				end
			end
		end)
	end)
end
