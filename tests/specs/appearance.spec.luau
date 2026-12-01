-- [U-14] Biblia «Master Visual & 4D Production»: resolvedor único de apariencia, registro de activos sin IDs
-- inventados, maqueta procedural de los moldes en Roblox (MoldKit) y montaje de mallas importadas (MeshBinder).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local R = H.roblox
	local V3, CF = R.Vector3, R.CFrame
	local Config = H.shared("Config")
	local Catalog = H.shared("CatalogDefinitions")
	local AR = H.shared("Logic/AppearanceRules")
	local MoldRules = H.shared("Logic/MoldRules")
	local CosmeticRules = H.shared("Logic/CosmeticRules")
	local PlayerSchema = H.shared("Logic/PlayerSchema")
	local Registry = H.shared("AssetRegistry")
	local BlanditoRig = H.shared("BlanditoRig")
	local ArtKit = H.client("CosmeticRenderer/ArtKit")
	local MoldKit = H.client("CosmeticRenderer/MoldKit")
	local MeshBinder = H.client("CosmeticRenderer/MeshBinder")
	local P = BlanditoRig.Parts

	describe("Registro de activos [U-14]", function()
		it("cada molde del proyecto tiene su equivalencia en la Biblia 4D, sin repetir código", function()
			local seen = {}
			for _, id in Config.Molds.Order do
				local e = Registry.Molds[id]
				expect(e ~= nil).toBeTruthy()
				expect(seen[e.bible]).toBe(nil)
				seen[e.bible] = id
			end
			-- La Biblia 4D numera al lobo P-04 y al gato P-05: al revés que M-04 / M-05.
			expect(Registry.Molds.M04.bible).toBe("P-05")
			expect(Registry.Molds.M05.bible).toBe("P-04")
			expect(Registry.Molds.VR01.bible).toBe("EL-01")
		end)
		it(
			"los candidatos nuevos tienen clave propia y no están en la lista de moldes ni tocan inventarios",
			function()
				expect(Registry.Candidates.Molds.VR03.bible).toBe("EL-03")
				expect(Registry.Candidates.Balls.BL05.bible).toBe("B-03")
				expect(table.find(Config.Molds.Order, "VR03")).toBe(nil)
				expect(Config.Molds.List["VR03"]).toBe(nil) -- candidato: fuera de la lista
			end
		)
		it("no hay ningún activo importado anotado mientras nadie importe (ni IDs inventados)", function()
			expect(next(Registry.Imported)).toBe(nil)
			expect(Registry.isImported("M00_Tomate")).toBe(false)
		end)
		it("plantillas: de la más específica a la neutra", function()
			expect(Registry.moldTemplate("M01", "A", false)).toBe("M01_Tomate")
			expect(Registry.moldTemplate("M01", "B", true)).toBe("M01_Cielo_LOD")
			local c = Registry.moldCandidates("M00", "A", true)
			expect(c[1]).toBe("M00_Tomate_LOD")
			expect(c[2]).toBe("M00_Tomate")
			expect(c[#c]).toBe("M00")
			expect(#Registry.moldCandidates("M00", "", false)).toBe(1)
		end)
	end)

	describe("Resolvedor de apariencia [U-14]", function()
		it('con el interruptor apagado se replica "" y manda el camino clásico', function()
			expect(AR.replicatedMold("M01", false, Config)).toBe("")
			expect(AR.replicatedMold("M01", true, Config)).toBe("M01")
			expect(AR.replicatedMold("NOEXISTE", true, Config)).toBe("M00")
			expect(AR.replicatedMold(nil, true, Config)).toBe("M00")
			expect(AR.isLegacy("")).toBe(true)
			expect(AR.isLegacy(nil)).toBe(true)
			expect(AR.isLegacy("M00")).toBe(false)
			expect(AR.botMold(0.5, false, Config)).toBe("")
			expect(Config.Molds.List[AR.botMold(0.999, true, Config)] ~= nil).toBeTruthy()
			expect(AR.botMold(0, true, Config)).toBe(Config.Molds.Order[1])
		end)
		it("el interruptor sigue apagado por defecto", function()
			expect(Config.LiveOps.Switches[Config.Molds.Switch].default).toBe(false)
		end)
		it(
			"partido: zonas reservadas del equipo y como mucho 3 accesorios entre los del jugador y los de serie",
			function()
				local a = AR.resolve(
					{ mold = "M01", team = "A", inMatch = true, cosmetics = "" },
					Config,
					Catalog.DefaultEquipped
				)
				expect(a.moldId).toBe("M01")
				expect(a.match).toBe(true)
				expect(a.reservedTeam).toBe(true)
				expect(a.appendixOpen).toBe(false)
				expect(a.showProp).toBe(false)
				expect(a.seriesAccessories + a.playerAccessories <= Config.Molds.MatchAccessories).toBeTruthy()
				expect(a.bodyOwner).toBe("Molde")
			end
		)
		it("vestidor: look de serie; «Así te verán en el partido» lo cambia al de partido", function()
			local v = AR.resolve(
				{ mold = "M01", team = "A", inMatch = false, forceFull = true },
				Config,
				Catalog.DefaultEquipped
			)
			expect(v.match).toBe(false)
			expect(v.reservedTeam).toBe(false)
			local m = AR.resolve(
				{ mold = "M01", team = "A", forceFull = true, matchView = true },
				Config,
				Catalog.DefaultEquipped
			)
			expect(m.match).toBe(true)
			-- Un modelo de vista previa nunca se trata como partido solo por tener partido asignado.
			local f = AR.resolve(
				{ mold = "M01", team = "A", inMatch = true, forceFull = true },
				Config,
				Catalog.DefaultEquipped
			)
			expect(f.match).toBe(false)
		end)
		it("alta legibilidad en partido: sin accesorios (ni de serie ni del jugador)", function()
			local a = AR.resolve(
				{ mold = "M01", team = "B", inMatch = true, highLegibility = true },
				Config,
				Catalog.DefaultEquipped
			)
			expect(a.highLegibility).toBe(true)
			expect(a.seriesAccessories).toBe(0)
			expect(a.playerAccessories).toBe(0)
			-- Fuera del partido la alta legibilidad no quita nada.
			local v = AR.resolve(
				{ mold = "M01", team = "B", forceFull = true, highLegibility = true },
				Config,
				Catalog.DefaultEquipped
			)
			expect(v.highLegibility).toBe(false)
		end)
		it("la firma cambia con el molde, el equipo, el dorsal, la paleta y la vista", function()
			local base = { mold = "M00", team = "A", inMatch = true, number = 7, palette = "Estandar", cosmetics = "" }
			local s0 = AR.signature(base)
			for _, change in
				{
					{ "mold", "M01" },
					{ "team", "B" },
					{ "number", 9 },
					{ "palette", "Daltonismo" },
					{ "inMatch", false },
					{ "highLegibility", true },
					{ "cosmetics", "cuerpo=cuerpo_lona_de_entreno" },
				}
			do
				local c = table.clone(base)
				c[change[1]] = change[2]
				expect(AR.signature(c) ~= s0).toBeTruthy()
			end
			expect(AR.signature(table.clone(base))).toBe(s0)
		end)
		it("un único cuerpo: malla si hay plantilla, maqueta procedural si no", function()
			expect(AR.bodySource(true)).toBe("malla")
			expect(AR.bodySource(false)).toBe("procedural")
			expect(MeshBinder.findTemplate(nil, { "M00_Tomate" })).toBe(nil)
		end)
		it("[C-33] un cuerpo del catálogo equipado por el jugador se respeta; el de serie lo pone el molde", function()
			local starter = Catalog.DefaultEquipped
			local other
			for _, itx in Catalog.bySlot("cuerpo") do
				if itx.itemId ~= starter.cuerpo then
					other = itx.itemId
					break
				end
			end
			expect(other ~= nil).toBeTruthy()
			local a = AR.resolve({ mold = "M00", cosmetics = "cuerpo=" .. other }, Config, starter)
			expect(a.bodyOwner).toBe("Jugador")
		end)
	end)

	describe("Perfil: el molde elegido no toca el inventario [U-14]", function()
		it("un perfil nuevo empieza con el M-00 y uno antiguo lo recibe sin perder nada", function()
			local d = PlayerSchema.default(Config, 0)
			expect(d.cosmetics.mold).toBe("M00")
			local old = PlayerSchema.default(Config, 0)
			old.cosmetics.mold = nil
			local owned = #old.cosmetics.owned
			local m = PlayerSchema.migrate(old, Config)
			expect(m.cosmetics.mold).toBe("M00")
			expect(#m.cosmetics.owned).toBe(owned)
		end)
		it("un molde desconocido vuelve al clásico", function()
			local d = PlayerSchema.default(Config, 0)
			d.cosmetics.mold = "VR03"
			expect(PlayerSchema.migrate(d, Config).cosmetics.mold).toBe("M00")
			d.cosmetics.mold = "M11"
			expect(PlayerSchema.migrate(d, Config).cosmetics.mold).toBe("M11")
		end)
	end)

	describe("Montaje de mallas sobre el rig real [U-14]", function()
		it("una pieza va a su parte por nombre o alias; si no, a la más cercana en reposo", function()
			expect(AR.partByName("Head", P)).toBe("Head")
			expect(AR.partByName("Head_oreja_L", P)).toBe("Head")
			expect(AR.partByName("LeftHand.001", P)).toBe("LeftHand")
			expect(AR.partByName("LeftHandle", P)).toBe(nil) -- no confunde prefijos
			expect(AR.partByName("Manopla_L", P, { Manopla_L = "LeftHand" })).toBe("LeftHand")
			expect((AR.nearestPart(V3.new(0, 5.4, 0.2), P))).toBe("Head")
			expect((AR.nearestPart(V3.new(0.5, 0.15, -0.3), P))).toBe("RightFoot")
			expect(AR.bindSegment("Malla.007", V3.new(-1.35, 3.0, 0), P)).toBe("LeftUpperArm")
		end)
		it("la palma visible se lleva al centro físico de la mano (ATT_Muneca no es la palma)", function()
			-- Mano de la malla en su A-pose (más alta y abierta que la del rig, con el brazo vertical).
			local mesh = V3.new(-1.85, 2.0, 0)
			local delta, residual = AR.palmCorrection(P.LeftHand.pos, mesh)
			expect(residual > 0.5).toBeTruthy()
			expect(((mesh + delta) - P.LeftHand.pos).Magnitude < 1e-5).toBeTruthy()
			-- Muñeca del paquete a 2,35 (Biblia) frente al agarre real del rig: son puntos distintos.
			local gap = AR.gripGap(P.LeftHand.pos, V3.new(0, -0.1, 0), V3.new(-1.6, 2.35, 0))
			expect(gap > 0.9).toBeTruthy()
		end)
		it("reposo: la A-pose de la malla se alinea con el brazo vertical del rig", function()
			local shoulder, elbowMesh = V3.new(-1.35, 3.45, 0), V3.new(-1.95, 2.75, 0)
			local elbowRig = V3.new(-1.35, 2.55, 0)
			local align = AR.restAlign(shoulder, elbowMesh, shoulder, elbowRig)
			local dir = align:VectorToWorldSpace((elbowMesh - shoulder).Unit)
			expect((dir - V3.new(0, -1, 0)).Magnitude < 1e-4).toBeTruthy()
			-- Ya alineado → identidad.
			local same = AR.restAlign(shoulder, elbowRig, shoulder, elbowRig)
			expect((same.Position).Magnitude < 1e-6).toBeTruthy()
			expect((same.LookVector - V3.new(0, 0, -1)).Magnitude < 1e-6).toBeTruthy()
			-- La pieza gira alrededor de la articulación y queda colgando de la del rig.
			local piece = AR.retargetPiece(CF.new(-1.65, 3.1, 0), shoulder, shoulder, align)
			expect(math.abs(piece.Position.X - shoulder.X) < 1e-4).toBeTruthy()
			expect(piece.Position.Y < shoulder.Y).toBeTruthy()
		end)

		-- Rig y plantilla falsos con Instances reales (sin Studio): comprueba soldaduras, saneado y limpieza.
		local function fakeRig()
			local model = R.Instance.new("Model")
			for name, def in P do
				local p = R.Instance.new("Part")
				p.Name = name
				p.Size = def.size
				p.CFrame = CF.new(def.pos)
				p.Parent = model
			end
			return model
		end
		local function piece(parent, name: string, pos, size)
			local p = R.Instance.new("MeshPart")
			p.Name = name
			p.Size = size or V3.new(0.5, 0.5, 0.5)
			p.CFrame = CF.new(pos)
			p.CanCollide = true
			p.Anchored = true
			p.Parent = parent
			return p
		end
		it("segmentos rígidos: una soldadura por pieza, a su parte, saneada y sin anclar", function()
			local rig = fakeRig()
			local tpl = R.Instance.new("Model")
			tpl.Name = "M00_Tomate"
			piece(tpl, "Head", V3.new(0, 4.95, 0), V3.new(2.1, 2.1, 2.1))
			piece(tpl, "Malla.003", V3.new(0.5, 0.2, -0.15)) -- sin nombre útil → por cercanía (pie derecho)
			piece(tpl, "Manopla_L", V3.new(-1.85, 2.0, 0), V3.new(0.9, 0.9, 0.9)) -- mano en A-pose
			piece(tpl, "ATT_Muneca_L", V3.new(-1.6, 2.35, 0), V3.new(0.1, 0.1, 0.1))
			local out = MeshBinder.bind(
				rig,
				tpl,
				{ bind = "segmentos", frontYaw = 0, scale = 1, aliases = { Manopla_L = "LeftHand" } },
				{ AppearanceRules = AR, CosmeticRules = CosmeticRules, restParts = P, gripLocal = V3.new(0, -0.1, 0) },
				{ origin = CF.new() }
			)
			expect(out ~= nil).toBeTruthy()
			expect(out.stats.pieces).toBe(3)
			expect(out.stats.bound.Head).toBe(1)
			expect(out.stats.bound.RightFoot).toBe(1)
			expect(out.stats.bound.LeftHand).toBe(1)
			expect(out.stats.byName).toBe(2)
			expect(out.stats.byNearest).toBe(1)
			expect(out.stats.markers.ATT_Muneca_L ~= nil).toBeTruthy()
			expect(out.stats.palmResidual.LeftHand > 0.5).toBeTruthy()
			expect(out.stats.gripGap.LeftHand > 0.9).toBeTruthy()
			-- La plantilla original no se toca (se trabaja sobre una copia).
			expect(#tpl:GetChildren()).toBe(4)
			expect(tpl:FindFirstChild("Head").Anchored).toBe(true)
			local welds = 0
			for _, d in out.root:GetDescendants() do
				if d:IsA("BasePart") then
					expect(CosmeticRules.isPartCompliant(d)).toBe(true) -- sin masa, colisión, consulta ni contacto
				elseif d:IsA("Weld") then
					welds += 1
					expect(d.Part0 ~= nil and d.Part0.Parent == rig).toBeTruthy()
				end
			end
			expect(welds).toBe(3)
			-- La mano visible queda centrada en la mano física (donde está el agarre).
			local hand = out.root:FindFirstChild("Manopla_L")
			expect((hand.CFrame.Position - P.LeftHand.pos).Magnitude < 1e-4).toBeTruthy()
			expect(out.root.Parent).toBe(rig)
			-- Limpieza: al destruir la raíz no queda nada colgando del rig.
			out.root:Destroy()
			expect(rig:FindFirstChild("TB_Malla")).toBe(nil)
		end)
		it("una plantilla sin piezas no monta nada (se dibuja la maqueta procedural)", function()
			local rig = fakeRig()
			local tpl = R.Instance.new("Model")
			local out = MeshBinder.bind(
				rig,
				tpl,
				{ bind = "segmentos" },
				{ AppearanceRules = AR, CosmeticRules = CosmeticRules, restParts = P },
				{ origin = CF.new() }
			)
			expect(out).toBe(nil)
			expect(#rig:GetChildren()).toBe(#BlanditoRig.LimbNames + 1)
		end)
	end)

	describe("Maqueta procedural de los moldes en Roblox (MoldKit) [U-14]", function()
		-- Builder que solo mide, como el modo de medición del CosmeticRenderer.
		local function measure(moldId: string, input)
			local rec = {}
			local b = {}
			local function add(_, partName, size, offset, color)
				table.insert(rec, { part = partName, size = size, offset = offset, color = color })
				return {}
			end
			b.box, b.ball, b.cyl = add, add, add
			function b:panel(partName, size, offset)
				add(self, partName, size, offset)
				return {}, nil
			end
			local design = input.design
			input.design = nil
			input.mold = moldId
			local ap = AR.resolve(input, Config, Catalog.DefaultEquipped)
			local teamCfg = Config.Teams[input.team or "A"] or Config.Teams.A
			-- Paleta estándar o de daltonismo (§5.10): el color del equipo cambia, el patrón no.
			local tcolor = if input.palette == "Daltonismo" then teamCfg.colorblind else teamCfg.color
			local team = {
				color = tcolor,
				dark = tcolor,
				light = tcolor,
				pattern = teamCfg.pattern or "Rayas",
				key = input.team,
			}
			MoldKit.build(b, ap, team, P, {
				ArtKit = ArtKit,
				MoldRules = MoldRules,
				Config = Config,
				teamPaint = function()
					return { kind = "stripesH", base = teamCfg.color, fg = teamCfg.color, n = 5 }
				end,
				bodyDesign = design,
			})
			return rec, ap, team
		end
		local function bounds(rec, filter)
			local lo, hi = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
			for _, r in rec do
				if not filter or filter(r) then
					local c = P[r.part].pos + r.offset.Position
					local e = CosmeticRules.rotatedHalfExtents(r.offset.Rotation, r.size / 2)
					lo = V3.new(math.min(lo.X, c.X - e.X), math.min(lo.Y, c.Y - e.Y), math.min(lo.Z, c.Z - e.Z))
					hi = V3.new(math.max(hi.X, c.X + e.X), math.max(hi.Y, c.Y + e.Y), math.max(hi.Z, c.Z + e.Z))
				end
			end
			return lo, hi
		end
		local function isArm(r)
			return string.find(r.part, "Arm") ~= nil or string.find(r.part, "Hand") ~= nil
		end

		it("todos los moldes se construyen, en partido y de serie, con los dos equipos", function()
			for _, id in Config.Molds.Order do
				for _, team in { "A", "B" } do
					for _, match in { true, false } do
						local rec = measure(id, { team = team, inMatch = match, forceFull = not match })
						expect(#rec > 20).toBeTruthy()
						for _, r in rec do
							expect(P[r.part] ~= nil).toBeTruthy() -- toda pieza cuelga de una parte real del rig
						end
					end
				end
			end
		end)
		it(
			"M-00 y M-01 caben en la envolvente (7,2 de alto; 3,4 de ancho sin los brazos comunes) y no se hunden",
			function()
				local E = Config.Molds.Envelope
				for _, id in { "M00", "M01" } do
					for _, match in { true, false } do
						local rec = measure(id, { team = "A", inMatch = match, forceFull = not match })
						local lo, hi = bounds(rec)
						expect(hi.Y).toBeAtMost(E.height + 1e-6)
						expect(lo.Y).toBeAtLeast(-0.06)
						local blo, bhi = bounds(rec, function(r)
							return not isArm(r)
						end)
						expect(bhi.X - blo.X).toBeAtMost(E.width + 1e-6)
						expect(bhi.Z).toBeAtMost(P.UpperTorso.size.Z / 2 + E.tailBack + 1e-6)
					end
				end
			end
		)
		it("la manopla visible está centrada en la mano física: la palma coincide con el punto de agarre", function()
			for _, id in { "M00", "M01" } do
				local rec = measure(id, { team = "A", inMatch = true })
				for _, hand in { "LeftHand", "RightHand" } do
					local biggest
					for _, r in rec do
						if r.part == hand and (not biggest or r.size.X > biggest.size.X) then
							biggest = r
						end
					end
					expect(biggest.offset.Position.Magnitude < 1e-6).toBeTruthy()
					expect(biggest.size.X >= P[hand].size.X).toBeTruthy()
				end
			end
		end)
		it(
			"en partido el oso no sobresale más que de serie y sus tirantes no tapan más del 15 % del frontal",
			function()
				local serie = measure("M01", { team = "A", forceFull = true })
				local partido = measure("M01", { team = "A", inMatch = true })
				local function body(r)
					return not isArm(r)
				end
				local slo, shi = bounds(serie, body)
				local plo, phi = bounds(partido, body)
				for _, axis in { "X", "Y", "Z" } do
					expect(phi[axis]).toBeAtMost(shi[axis] + 1e-6)
					expect(plo[axis]).toBeAtLeast(slo[axis] - 1e-6)
				end
				-- La punta de la bufanda cuelga menos en partido (y sin flecos).
				local function scarfTail(rec)
					local lowest = math.huge
					for _, r in rec do
						if
							r.part == "UpperTorso"
							and math.abs(r.offset.Position.X + 0.72) < 0.2
							and math.abs(r.offset.Position.Z + 0.42) < 0.01
						then
							lowest = math.min(lowest, r.offset.Position.Y - r.size.Y / 2)
						end
					end
					return lowest
				end
				expect(scarfTail(partido) > scarfTail(serie)).toBeTruthy()
				expect(MoldRules.frontOk({ Config.Molds.LapelWidth, Config.Molds.LapelWidth }, Config)).toBe(true)
			end
		)
		local function biggest(rec, part: string)
			local best
			for _, r in rec do
				if r.part == part and r.color and (not best or r.size.X * r.size.Y > best.size.X * best.size.Y) then
					best = r
				end
			end
			return best
		end
		it(
			"zonas reservadas: en partido las manoplas son del equipo, con la paleta estándar y la de daltonismo",
			function()
				for _, id in { "M00", "M01" } do
					for _, teamKey in { "A", "B" } do
						for _, palette in { "Estandar", "Daltonismo" } do
							local rec, _, team = measure(id, { team = teamKey, inMatch = true, palette = palette })
							expect(biggest(rec, "LeftHand").color).toBe(team.color)
							expect(biggest(rec, "RightHand").color).toBe(team.color)
							expect(biggest(rec, "UpperTorso").color).toBe(team.color) -- jersey del equipo
						end
					end
				end
				-- Las dos paletas dan colores distintos (si no, la prueba no probaría nada).
				expect(Config.Teams.A.color ~= Config.Teams.A.colorblind).toBeTruthy()
			end
		)
		it("fuera del partido el oso lleva sus manoplas de serie, no las del equipo", function()
			local rec, ap, team = measure("M01", { team = "A", forceFull = true })
			expect(ap.reservedTeam).toBe(false)
			expect(biggest(rec, "LeftHand").color ~= team.color).toBeTruthy()
		end)
		it("[C-33] un cuerpo del catálogo cambia el pantalón; el de serie no", function()
			local design = { main = R.Color3.fromRGB(10, 200, 30), second = R.Color3.fromRGB(200, 10, 220) }
			local other
			for _, itx in Catalog.bySlot("cuerpo") do
				if itx.itemId ~= Catalog.DefaultEquipped.cuerpo then
					other = itx.itemId
					break
				end
			end
			local rec =
				measure("M00", { team = "A", forceFull = true, cosmetics = "cuerpo=" .. other, design = design })
			expect(biggest(rec, "LowerTorso").color).toBe(design.second)
			local serie = measure("M00", { team = "A", forceFull = true, design = design })
			expect(biggest(serie, "LowerTorso").color ~= design.second).toBeTruthy()
		end)
		it("el LOD de móvil dibuja menos piezas", function()
			local full = measure("M01", { team = "A", inMatch = true })
			local low = measure("M01", { team = "A", inMatch = true, lowDetail = true })
			expect(#low < #full).toBeTruthy()
			expect(#full <= 110).toBeTruthy() -- presupuesto de piezas por actor de la maqueta
		end)
	end)
end
