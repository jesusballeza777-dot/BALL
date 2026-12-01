-- [U-17] Pieles de estadio (Playa, Nieve, Tejado): registro sin IDs inventados, ejes, plano de montaje para el tamaño
-- activo, presupuesto de triángulos tras repetir módulos, línea de tiempo del ambiente con la hora del servidor, poses y
-- montaje real con Instances (una piel por arena, piezas saneadas, nativas ocultas solo en la presentación).
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local R = H.roblox
	local V3, CF, Instance = R.Vector3, R.CFrame, R.Instance
	local Config = H.shared("Config")
	local SS = H.shared("Logic/StadiumSkin")
	local Registry = H.shared("AssetRegistry")
	local StadiumDefinition = H.shared("Logic/StadiumDefinition")
	local SkinMount = H.client("Arena/SkinMount")
	local S = Config.StadiumSkins
	local P = S.Presentation
	local deps = { StadiumSkin = SS, Config = Config }

	local function near(a: number, b: number, tol: number?): boolean
		return math.abs(a - b) <= (tol or 1e-3)
	end

	-----------------------------------------------------------------------
	-- Constructores de prueba
	-----------------------------------------------------------------------
	local function part(parent, name: string, size, pos, class: string?)
		local p = Instance.new(class or "Part")
		p.Name = name
		p.Size = size
		p.CFrame = CF.new(pos)
		p.Anchored = false
		p.CanCollide = true
		p.LocalTransparencyModifier = 0 -- Lune no conoce su valor por defecto: se fija para poder leerlo
		p.Parent = parent
		return p
	end

	-- Arena mínima con las piezas nativas que importan (nombres de ArenaBuilder).
	local function arena(sede: string, origin)
		local model = Instance.new("Model")
		model.Name = "Estadio_" .. sede .. "_t"
		model:SetAttribute("Stadium", sede)
		local grab = Instance.new("Folder")
		grab.Name = "Grabbables"
		grab.Parent = model
		local deco = Instance.new("Folder")
		deco.Name = "Deco"
		deco.Parent = model
		local floor = part(model, "CampoBase", V3.new(112, 2, 64), origin + V3.new(0, -1, 0))
		floor:SetAttribute("TB_Floor", true)
		part(model, "Linea", V3.new(0.5, 0.06, 63), origin + V3.new(0, 0.03, 0))
		part(deco, "Circulo", V3.new(0.5, 0.06, 2), origin + V3.new(14, 0.03, 0))
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				part(model, "Colchoneta", V3.new(9, 1.2, 7), origin + V3.new(sx * 28, 0.6, sz * 18))
			end
		end
		part(grab, "Poste", V3.new(1, 21, 1), origin + V3.new(-56, 10.5, 20.5))
		part(grab, "Larguero", V3.new(1, 1, 42), origin + V3.new(-56, 21.5, 0))
		part(model, "RedFondoElastica", V3.new(0.4, 21, 42), origin + V3.new(-65, 10.5, 0))
		part(deco, "Grada", V3.new(112, 3, 4), origin + V3.new(0, 0.5, -54))
		part(model, "Limite", V3.new(170, 60, 2), origin + V3.new(0, 30, 49))
		part(grab, "FlotadorTorre", V3.new(1.4, 8, 8), origin + V3.new(-52, 3.2, -28))
		if sede == "Playa" then
			part(deco, "BandaArena", V3.new(112, 0.05, 8), origin + V3.new(0, 0.02, -28))
		elseif sede == "Nieve" then
			part(model, "PistaHielo", V3.new(0.2, 36, 36), origin + V3.new(0, 0.1, 0))
			part(deco, "AroHielo", V3.new(0.5, 0.06, 2.4), origin + V3.new(18, 0.23, 0))
		elseif sede == "Tejado" then
			part(model, "CanonAireA", V3.new(5, 5, 5), origin + V3.new(-28, 2.5, -29))
			part(model, "CanonAireB", V3.new(5, 5, 5), origin + V3.new(28, 2.5, 29))
			part(deco, "AterrizajeA", V3.new(0.06, 8, 8), origin + V3.new(24, 0.04, 12))
		end
		return model
	end

	-- Plantilla de prueba con las cinco capas del contrato. NO es un activo: solo cajas con la forma del contrato.
	local function template(opts)
		opts = opts or {}
		local tpl = Instance.new("Model")
		tpl.Name = "Playa_Movil"
		local base = opts.at or V3.new(0, 0, 0)
		local function layer(name: string)
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = tpl
			return f
		end
		local pivot = part(tpl, "Pivote", V3.new(0.2, 0.2, 0.2), base)
		pivot.Transparency = 1
		local campo = layer("Campo")
		local tapiz = part(campo, "Tapiz", V3.new(opts.length or 112, 0.2, 64), base + (opts.offset or V3.new(0, 0, 0)))
		if opts.bakedUv then
			local sa = Instance.new("SurfaceAppearance")
			sa.Parent = tapiz
		end
		local metas = layer("Metas")
		local mt = part(metas, "Meta_Tomate", V3.new(6, 21, 42), base + V3.new(-59, 10.5, 0))
		mt:SetAttribute("TB_Floor", true)
		local sc = Instance.new("Script")
		sc.Parent = mt
		part(metas, "Meta_Cielo", V3.new(6, 21, 42), base + V3.new(59, 10.5, 0))
		local gradas = layer("Gradas")
		for _, sz in { -1, 1 } do
			for i = 1, 7 do -- siete módulos de 16 studs por banda = 112
				part(
					gradas,
					"Hamaca",
					V3.new(S.ModuleLength, 4, 6),
					base + V3.new(-56 + (i - 0.5) * S.ModuleLength, 2, sz * 40)
				)
			end
		end
		part(gradas, "Fondo", V3.new(8, 6, 64), base + V3.new(-72, 3, 0))
		local marcador = part(gradas, "Marcador", V3.new(10, 6, 2), base + V3.new(0, 12, -46))
		marcador:SetAttribute(S.NoRepeatAttribute, true)
		local telon = layer("Telon")
		part(telon, "Mar", V3.new(300, 1, 40), base + V3.new(0, -2, -90))
		local animados = layer("Animados")
		if not opts.noWave then
			for _, sd in { { "Norte", -1 }, { "Sur", 1 } } do
				local m = Instance.new("Model")
				m.Name = "Ola_" .. sd[1]
				part(m, "Cresta", V3.new(112, 0.6, 2), base + V3.new(0, 0.3, sd[2] * 28))
				part(m, "Espuma", V3.new(112, 0.1, 8), base + V3.new(0, 0.05, sd[2] * 28))
				m.PrimaryPart = m:FindFirstChild("Cresta")
				m.Parent = animados
			end
		end
		local flag = Instance.new("Model")
		flag.Name = "Banderin_1"
		part(flag, "Mastil", V3.new(0.3, 6, 0.3), base + V3.new(-56, 3, -32))
		part(flag, "Tela", V3.new(2, 1, 0.1), base + V3.new(-55, 5.5, -32))
		flag.PrimaryPart = flag:FindFirstChild("Mastil")
		flag.Parent = animados
		if opts.signatures then
			tpl:SetAttribute(S.SignatureAttribute, true)
		end
		return tpl
	end

	local function child(inst, ...)
		for _, name in { ... } do
			inst = inst and inst:FindFirstChild(name)
		end
		return inst
	end

	local function named(inst, name: string)
		local out = {}
		for _, d in inst:GetDescendants() do
			if d.Name == name then
				table.insert(out, d)
			end
		end
		return out
	end

	-----------------------------------------------------------------------
	describe("Estadios [U-17] · contrato y registro", function()
		it("el interruptor existe, nace apagado y es el que consulta el cliente", function()
			expect(S.Switch).toBe("pieles_estadio")
			expect(Config.LiveOps.Switches[S.Switch].default).toBe(false)
		end)
		it("las tres sedes tienen plantilla registrada y ningún recurso publicado", function()
			for _, sede in S.Sedes do
				local e = Registry.Stadiums[sede]
				expect(e ~= nil).toBeTruthy()
				expect(Registry.stadiumTemplate(sede)).toBe(sede .. "_Movil")
				expect(#e.pending > 0).toBeTruthy()
				expect(Registry.isImported(e.template)).toBe(false)
				expect(SS.hasSkin(sede, Config)).toBeTruthy()
			end
			expect(next(Registry.Imported)).toBe(nil)
			expect(Registry.Stadiums.Playa.sourceConfirmed).toBe(true) -- el encargo nombra Playa_Movil.glb
			expect(Registry.Stadiums.Nieve.sourceConfirmed).toBe(false)
			expect(Registry.stadiumTemplate("Luna")).toBe("")
			expect(SS.hasSkin("Luna", Config)).toBe(false)
		end)
		it("en el registro no hay ni un rbxassetid", function()
			local function scan(t, seen)
				seen = seen or {}
				if seen[t] then
					return
				end
				seen[t] = true
				for _, v in t do
					if type(v) == "string" then
						expect(string.find(v, "rbxasset", 1, true)).toBe(nil)
					elseif type(v) == "table" then
						scan(v, seen)
					end
				end
			end
			scan(Registry)
		end)
		it("la plantilla es el campo base y las medidas de juego no cambian", function()
			expect(S.Template.length).toBe(Config.Field.Length)
			expect(S.Template.width).toBe(Config.Field.Width)
			expect(Config.Field.GoalWidth).toBe(40)
			expect(Config.Field.GoalHeight).toBe(21)
			expect(Config.Field.GoalDepth).toBe(6) -- marco
			expect(Config.Field.GoalNetDepth).toBe(9) -- red elástica
			expect(Config.Field.AreaWidth).toBe(64)
			expect(Config.Field.AreaDepth).toBe(14)
		end)
		it(
			"los tiempos del ambiente respetan los del reglamento (aviso ≥ 2 s; ola 3 s cada 30; cañones 2 s cada 20)",
			function()
				local ola = Config.Stadiums.Playa.elements[1]
				local canon = Config.Stadiums.Tejado.elements[1]
				expect(ola.warning).toBe(3)
				expect(ola.period).toBe(30)
				expect(ola.bandWidth).toBe(8)
				expect(canon.warning).toBe(2)
				expect(canon.period).toBe(20)
				expect(#canon.cannons).toBe(2)
				expect(P.Ola.settle <= ola.period - ola.warning).toBeTruthy() -- la ola se asienta antes del aviso siguiente
				expect(P.Fuelle.settle <= canon.period - canon.warning).toBeTruthy()
			end
		)
		it("lo que nunca se oculta no está en ninguna lista de ocultar", function()
			for _, keep in S.KeepNative do
				for _, names in S.HideNative do
					expect(table.find(names, keep)).toBe(nil)
				end
				expect(table.find(S.Signature, keep)).toBe(nil)
				expect(SS.hidesNative(keep, { Campo = true, Metas = true, Gradas = true, Telon = true }, true, Config)).toBe(
					false
				)
			end
			expect(SS.hidesNative("Colchoneta", { Campo = true }, true, Config)).toBe(false)
			expect(SS.hidesNative("AterrizajeA", { Campo = true, Telon = true }, true, Config)).toBe(false)
			expect(SS.hidesNative("CampoBase", { Campo = true }, false, Config)).toBe(true)
			expect(SS.hidesNative("CampoBase", { Metas = true }, false, Config)).toBe(false)
			expect(SS.hidesNative("FlotadorTorre", { Campo = true }, false, Config)).toBe(false)
			expect(SS.hidesNative("FlotadorTorre", {}, true, Config)).toBe(true)
		end)
	end)

	describe("Estadios [U-17] · ejes y plano de montaje", function()
		it(
			"Blender (+Z arriba, +Y al fondo) → cancha (Y arriba, +Y de Blender = −Z); Tomate sigue en −X",
			function()
				local x, y, z = SS.fromFile(-56, 10, 21)
				expect(x).toBe(-56)
				expect(y).toBe(21)
				expect(z).toBe(-10)
				local bx, by, bz = SS.toFile(x, y, z)
				expect(bx).toBe(-56)
				expect(by).toBe(10)
				expect(bz).toBe(21)
				expect(Config.Teams.A.side).toBe(-1) -- Tomate defiende −X
			end
		)
		it("tamaño activo: los atributos de la arena o, si faltan, el campo base", function()
			local L, W = SS.fieldSize(nil, nil, Config)
			expect(L).toBe(112)
			expect(W).toBe(64)
			L, W = SS.fieldSize(336, 192, Config)
			expect(L).toBe(336)
			expect(W).toBe(192)
			L, W = SS.fieldSize("x", -4, Config)
			expect(L).toBe(112)
			expect(W).toBe(64)
		end)
		it("campo base: nada se estira, nada se mueve, nada se repite", function()
			local plan = SS.layout(112, 64, Config)
			expect(plan.scaleX).toBe(1)
			expect(plan.scaleZ).toBe(1)
			expect(plan.shiftX).toBe(0)
			expect(plan.bands.count).toBe(1)
			expect(plan.ends.count).toBe(1)
			expect(plan.exact).toBe(true)
			local at = SS.place("recolocar", -59, 0, plan, Config)
			expect(#at).toBe(1)
			expect(at[1].x).toBe(-59)
		end)
		it(
			"Amplio (336 × 192) y Gigante (448 × 256): los sectores casan justos y la puntada mide lo mismo",
			function()
				local base = SS.layout(112, 64, Config)
				for name, size in { Amplio = { 336, 192, 3 }, Gigante = { 448, 256, 4 } } do
					local sz = Config.Field.PlaySizes[name]
					expect(112 * sz.scale).toBe(size[1])
					local plan = SS.layout(size[1], size[2], Config)
					expect(plan.scaleX).toBe(size[3])
					expect(plan.scaleZ).toBe(size[3])
					expect(plan.bands.count).toBe(size[3])
					expect(plan.ends.count).toBe(size[3])
					expect(plan.bands.stretch).toBe(1)
					expect(plan.exact).toBe(true)
					-- La tela se repite más veces; cada repetición mide los mismos studs.
					expect(plan.surface.studsPerTile).toBe(base.surface.studsPerTile)
					expect(plan.surface.tilesU).toBe(base.surface.tilesU * size[3])
					expect(plan.surface.tilesV).toBe(base.surface.tilesV * size[3])
				end
				local a = SS.layout(336, 192, Config)
				expect(a.bands.offsets[1]).toBe(-112)
				expect(a.bands.offsets[2]).toBe(0)
				expect(a.bands.offsets[3]).toBe(112)
				local g = SS.layout(448, 256, Config)
				expect(g.bands.offsets[1]).toBe(-168)
				expect(g.bands.offsets[4]).toBe(168)
			end
		)
		it("una medida que no es múltiplo se declara: los sectores se ajustan y `exact` es falso", function()
			local plan = SS.layout(300, 64, Config)
			expect(plan.bands.count).toBe(3)
			expect(near(plan.bands.stretch, 300 / 336)).toBeTruthy()
			expect(plan.exact).toBe(false)
		end)
		it("las metas viajan con su línea de gol y no cambian de tamaño", function()
			local plan = SS.layout(336, 192, Config)
			local tomate = SS.place("recolocar", -59, 0, plan, Config)[1]
			local cielo = SS.place("recolocar", 59, 3, plan, Config)[1]
			expect(tomate.x).toBe(-59 - 112)
			expect(cielo.x).toBe(59 + 112)
			expect(cielo.z).toBe(3)
			expect(tomate.scaleX).toBe(1)
			expect(tomate.scaleZ).toBe(1)
			-- La línea de gol queda a medio largo del centro: 168 en Amplio (56 en la plantilla).
			expect(-56 - plan.shiftX).toBe(-168)
		end)
		it("las gradas se repiten por sectores: siete módulos de 16 cubren 112 y 21 cubren 336 sin huecos", function()
			local plan = SS.layout(336, 192, Config)
			local xs = {}
			for i = 1, 7 do
				for _, at in SS.place("repetir", -56 + (i - 0.5) * S.ModuleLength, -40, plan, Config) do
					table.insert(xs, at.x)
					expect(at.z).toBe(-40 - 64) -- la grada se aleja lo que crece el ancho
					expect(at.scaleX).toBe(1)
				end
			end
			table.sort(xs)
			expect(#xs).toBe(21)
			expect(xs[1]).toBe(-168 + 8)
			expect(xs[21]).toBe(168 - 8)
			for i = 2, #xs do
				expect(near(xs[i] - xs[i - 1], S.ModuleLength)).toBeTruthy()
			end
			-- Fondo: se aleja con su línea de gol y se repite a lo ancho.
			local fondo = SS.place("repetir", -72, 0, plan, Config)
			expect(#fondo).toBe(3)
			expect(fondo[1].x).toBe(-72 - 112)
			expect(fondo[1].z).toBe(-64)
			expect(fondo[3].z).toBe(64)
			-- Una pieza marcada NoRepetir solo se aleja con su lado.
			local unico = SS.place("repetir", 0, -46, plan, Config, true)
			expect(#unico).toBe(1)
			expect(unico[1].x).toBe(0)
			expect(unico[1].z).toBe(-46 - 64)
		end)
		it("sectores por posición y capas del contrato", function()
			expect(SS.sector(0, 0, Config)).toBe("campo")
			expect(SS.sector(0, -40, Config)).toBe("banda")
			expect(SS.sector(-70, 0, Config)).toBe("fondo")
			expect(SS.sector(70, 40, Config)).toBe("esquina")
			expect(SS.layerOp("Campo", Config)).toBe("estirar")
			expect(SS.layerOp("Metas", Config)).toBe("recolocar")
			expect(SS.layerOp("Gradas", Config)).toBe("repetir")
			expect(SS.layerOp("Telon", Config)).toBe("alejar")
			expect(SS.layerOp("Animados", Config)).toBe("anclar")
			expect(SS.layerOp("Inventada", Config)).toBe(nil)
			expect(SS.layerVisible("Telon", true, Config)).toBe(false)
			expect(SS.layerVisible("Telon", false, Config)).toBe(true)
			expect(SS.layerVisible("Animados", true, Config)).toBe(true) -- las señales se conservan en calidad baja
			expect(SS.animatedKind("Ola_Norte", Config)).toBe("Ola")
			expect(SS.animatedKind("Fuelle_A", Config)).toBe("Fuelle")
			expect(SS.animatedKind("Banderin_3", Config)).toBe("Banderin")
			expect(SS.animatedKind("Palmera_1", Config)).toBe(nil)
		end)
		it("lo anclado sigue a su punto: dentro escala con el campo, fuera va con su borde", function()
			local plan = SS.layout(336, 192, Config)
			local dentro = SS.place("anclar", 28, 18, plan, Config)[1]
			expect(dentro.x).toBe(84)
			expect(dentro.z).toBe(54)
			local esquina = SS.place("anclar", -58, -34, plan, Config)[1]
			expect(esquina.x).toBe(-58 - 112)
			expect(esquina.z).toBe(-34 - 64)
			local lejos = SS.place("alejar", 0, -90, plan, Config)[1]
			expect(lejos.z).toBe(-90 - 64)
			expect(lejos.scaleX).toBe(1)
		end)
	end)

	describe("Estadios [U-17] · presupuesto de triángulos tras repetir módulos", function()
		it("en el campo que Roblox construye hoy (112 × 64) las tres pieles móviles caben en 45 000", function()
			expect(S.TriangleBudget).toBe(45000)
			for sede, tris in { Playa = 36679, Nieve = 41684, Tejado = 36701 } do
				local b = SS.budget(sede, Config.Field.Length, Config.Field.Width, Config)
				expect(b.triangles).toBe(tris) -- cifra del documento (p. 17), sin repetir nada
				expect(b.known).toBe(true)
				expect(b.ok).toBe(true)
			end
		end)
		it("sin el reparto por capas, repetir da una cota superior que NO se da por buena", function()
			local b = SS.budget("Playa", 336, 192, Config)
			expect(b.known).toBe(false)
			expect(b.triangles).toBe(36679 * 3)
			expect(b.ok).toBe(false)
			expect(b.reason).toBe("cota_superior_excede")
		end)
		it("con el reparto por capas solo se multiplican las gradas (datos de ejemplo, no medidas)", function()
			local ejemplo = {
				triangles = 30000,
				layers = {
					Campo = 2000,
					Metas = 6000,
					Telon = 4000,
					Animados = 2000,
					GradasBanda = 6000,
					GradasFondo = 4000,
					GradasFijas = 6000,
				},
			}
			local base = SS.layout(112, 64, Config)
			local t0, k0 = SS.triangles(ejemplo, base)
			expect(t0).toBe(30000)
			expect(k0).toBe(true)
			local t3 = SS.triangles(ejemplo, SS.layout(336, 192, Config))
			expect(t3).toBe(20000 + 6000 * 3 + 4000 * 3)
			local t4 = SS.triangles(ejemplo, SS.layout(448, 256, Config))
			expect(t4).toBe(20000 + 6000 * 4 + 4000 * 4)
			expect(t4 > S.TriangleBudget).toBe(true) -- 60 000: en Gigante este ejemplo no cabría
		end)
		it("una sede sin medidas no pasa el presupuesto", function()
			expect(SS.budget("Luna", 112, 64, Config).ok).toBe(false)
		end)
	end)

	describe("Estadios [U-17] · línea de tiempo con la hora del servidor", function()
		local settle = P.Ola.settle
		it("aviso → disparo → reposo", function()
			local tl = SS.newTimeline()
			expect((SS.phase(tl, 100, settle, Config))).toBe("reposo")
			SS.onWarn(tl, 100, 3)
			local st, u = SS.phase(tl, 101.5, settle, Config)
			expect(st).toBe("aviso")
			expect(near(u, 0.5)).toBeTruthy()
			SS.onFire(tl, 103)
			local st2, _, t2 = SS.phase(tl, 103.5, settle, Config)
			expect(st2).toBe("disparo")
			expect(near(t2, 0.5)).toBeTruthy()
			expect((SS.phase(tl, 103 + settle + 0.01, settle, Config))).toBe("reposo")
		end)
		it("un aviso sin disparo (LiveOps apagó la ola) caduca solo y sale suave", function()
			local tl = SS.newTimeline()
			SS.onWarn(tl, 100, 3)
			expect((SS.phase(tl, 103 + P.ExpireGrace - 0.01, settle, Config))).toBe("aviso")
			local st, u = SS.phase(tl, 103 + P.ExpireGrace + P.FadeOut / 2, settle, Config)
			expect(st).toBe("caduca")
			expect(near(u, 0.5)).toBeTruthy()
			expect((SS.phase(tl, 103 + P.ExpireGrace + P.FadeOut + 0.01, settle, Config))).toBe("reposo")
		end)
		it("repetir un aviso o un disparo no cambia nada (reconexión, evento + atributo)", function()
			local tl = SS.newTimeline()
			SS.onWarn(tl, 100, 3)
			SS.onWarn(tl, 100, 3)
			SS.onWarn(tl, 90, 9) -- uno viejo que llega tarde
			expect(tl.warnAt).toBe(100)
			expect(tl.warnFor).toBe(3)
			SS.onFire(tl, 103)
			SS.onFire(tl, 103)
			SS.onFire(tl, 80)
			expect(tl.fireAt).toBe(103)
		end)
		it("quien entra tarde cae en la misma fase que los demás", function()
			local live = SS.newTimeline()
			SS.onWarn(live, 100, 3)
			local late = SS.fromAttributes(100, 3, nil)
			local a, ua = SS.phase(live, 102, settle, Config)
			local b, ub = SS.phase(late, 102, settle, Config)
			expect(a).toBe(b)
			expect(ua).toBe(ub)
			-- Entra justo después del disparo: lee las tres marcas.
			local late2 = SS.fromAttributes(100, 3, 103)
			local st, _, t = SS.phase(late2, 103.4, settle, Config)
			expect(st).toBe("disparo")
			expect(near(t, 0.4)).toBeTruthy()
			-- Entra mucho después, o la arena aún no tiene marcas: reposo, sin restos.
			expect((SS.phase(late2, 120, settle, Config))).toBe("reposo")
			expect((SS.phase(SS.fromAttributes(nil, nil, nil), 5, settle, Config))).toBe("reposo")
		end)
		it("el aviso del ciclo siguiente manda sobre el disparo anterior", function()
			local tl = SS.fromAttributes(100, 3, 103)
			SS.onWarn(tl, 130, 3)
			expect((SS.phase(tl, 131, settle, Config))).toBe("aviso")
			expect((SS.phase(tl, 129, settle, Config))).toBe("reposo") -- reloj algo atrasado: todavía nada
		end)
		it("con el disparo ya fechado, el aviso dura hasta él (no caduca ni se salta)", function()
			local tl = SS.newTimeline()
			SS.onWarn(tl, 100, 3)
			SS.onFire(tl, 103)
			local st, u = SS.phase(tl, 101.5, settle, Config)
			expect(st).toBe("aviso")
			expect(near(u, 0.5)).toBeTruthy()
			expect((SS.phase(tl, 102.99, settle, Config))).toBe("aviso")
			expect((SS.phase(tl, 103, settle, Config))).toBe("disparo")
			expect((SS.phase(tl, 99.9, settle, Config))).toBe("reposo")
		end)
		it("cada peligro del servidor mueve su nodo", function()
			expect(SS.HazardNode.Ola).toBe("Ola")
			expect(SS.HazardNode.Canon).toBe("Fuelle")
			expect(SS.HazardNode.Hielo).toBe(nil) -- el hielo de Nieve es fijo
			expect(SS.settleOf("Ola", Config)).toBe(P.Ola.settle)
			expect(SS.settleOf("Fuelle", Config)).toBe(P.Fuelle.settle)
		end)
	end)

	describe("Estadios [U-17] · poses", function()
		it("ola: la cresta sube 0,56 studs con el máximo a 0,5 s y se asienta a 1,5 s", function()
			expect(P.Ola.crest).toBe(0.56)
			local c0, f0 = SS.olaPose("reposo", 0, 0, Config)
			expect(c0).toBe(0)
			expect(f0).toBe(0)
			local cMax, fMax = SS.olaPose("disparo", 0, P.Ola.rise, Config)
			expect(near(cMax, 0.56)).toBeTruthy()
			expect(near(fMax, 1)).toBeTruthy()
			local cEnd, fEnd = SS.olaPose("disparo", 1, P.Ola.settle, Config)
			expect(near(cEnd, 0)).toBeTruthy()
			expect(near(fEnd, 0)).toBeTruthy()
			-- Sube sin dientes hasta el máximo y baja sin dientes hasta el reposo.
			local prev = -1
			for i = 0, 10 do
				local c = SS.olaPose("disparo", 0, P.Ola.rise * i / 10, Config)
				expect(c >= prev).toBeTruthy()
				prev = c
			end
			for i = 0, 10 do
				local c = SS.olaPose("disparo", 0, P.Ola.rise + (P.Ola.settle - P.Ola.rise) * i / 10, Config)
				expect(c <= prev + 1e-6).toBeTruthy()
				prev = c
			end
		end)
		it("ola: del aviso al disparo no hay salto, y durante el aviso la cresta no pasa del 15 %", function()
			local cWarn = SS.olaPose("aviso", 1, 3, Config)
			local cFire = SS.olaPose("disparo", 0, 0, Config)
			expect(near(cWarn, cFire)).toBeTruthy()
			expect(cWarn <= P.Ola.crest * P.Ola.warnSwell + 1e-6).toBeTruthy()
			local cOut, fOut = SS.olaPose("caduca", 0, 3.9, Config)
			expect(cOut).toBe(0)
			expect(fOut).toBe(0)
		end)
		it("movimiento reducido: la ola no se mueve y se lee por contraste", function()
			local c, f = SS.olaPose("aviso", 0.5, 1.5, Config, true)
			expect(c).toBe(0)
			expect(f).toBe(P.Static.warnOpacity)
			local c2, f2 = SS.olaPose("disparo", 0, 0.2, Config, true)
			expect(c2).toBe(0)
			expect(f2).toBe(P.Static.fireOpacity)
			expect(f2 > f).toBeTruthy() -- el disparo contrasta más que el aviso
			local _, f3 = SS.olaPose("disparo", 0, P.Static.hold + 0.1, Config, true)
			expect(f3).toBe(0)
		end)
		it("fuelle: se comprime al 78 % en el aviso, se expande al 109 % en 0,125 s y vuelve al 100 %", function()
			local s0 = SS.fuellePose("reposo", 0, 0, Config)
			expect(s0).toBe(1)
			local sWarn, gWarn = SS.fuellePose("aviso", 1, 2, Config)
			expect(near(sWarn, 0.78)).toBeTruthy()
			expect(gWarn).toBe(1)
			expect(near((SS.fuellePose("disparo", 0, 0, Config)), 0.78)).toBeTruthy() -- sin salto
			expect(near((SS.fuellePose("disparo", 0, P.Fuelle.expandTime, Config)), 1.09)).toBeTruthy()
			expect(near((SS.fuellePose("disparo", 1, P.Fuelle.settle, Config)), 1)).toBeTruthy()
			-- Un aviso que caduca devuelve el fuelle a su longitud.
			expect(near((SS.fuellePose("caduca", 0, 3, Config)), 1)).toBeTruthy()
			local sStill, gStill = SS.fuellePose("aviso", 0.5, 1, Config, true)
			expect(sStill).toBe(1)
			expect(gStill).toBe(P.Static.warnOpacity)
		end)
		it("banderín: +6,3° a 0,5 s y −5,2° a 1,5 s en un bucle de 2 s; quieto con movimiento reducido", function()
			expect(near(SS.banderinAngle(0.5, Config), 6.3)).toBeTruthy()
			expect(near(SS.banderinAngle(1.5, Config), -5.2)).toBeTruthy()
			expect(near(SS.banderinAngle(0, Config), 0)).toBeTruthy()
			expect(near(SS.banderinAngle(1, Config), 0)).toBeTruthy()
			expect(near(SS.banderinAngle(2.5, Config), 6.3)).toBeTruthy()
			expect(SS.banderinAngle(0.5, Config, true)).toBe(0)
		end)
	end)

	describe("Estadios [U-17] · montaje de la piel sobre una arena real", function()
		local origin = V3.new(1000, 0, 500)
		local base = SS.layout(112, 64, Config)

		it("la plantilla se mide antes de montar: tapiz de 112 × 64 centrado en el pivote", function()
			local fit = SkinMount.check(template(), Config)
			expect(fit.ok).toBe(true)
			expect(near(fit.length, 112)).toBeTruthy()
			expect(near(fit.width, 64)).toBeTruthy()
			local corto = SkinMount.check(template({ length = 100 }), Config)
			expect(corto.ok).toBe(false)
			expect(corto.reason).toBe("tapiz_fuera_de_medida")
			local movido = SkinMount.check(template({ offset = V3.new(3, 0, 0) }), Config)
			expect(movido.reason).toBe("pivote_descentrado")
			-- Girada 180° sigue midiendo lo mismo.
			expect(SkinMount.check(template(), Config, 180).ok).toBe(true)
		end)

		it("una plantilla fuera de medida no se monta: queda el estadio nativo", function()
			local a = arena("Playa", origin)
			local m = SkinMount.mount(a, template({ length = 100 }), CF.new(origin), base, {}, deps)
			expect(m.stats.source).toBe("maqueta")
			expect(m.stats.reason).toBe("tapiz_fuera_de_medida")
			expect(next(m.layers)).toBe(nil)
			expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(0)
		end)

		it("una piel por arena, en Deco > Piel, con las cinco capas en su sitio", function()
			local a = arena("Playa", origin)
			local tpl = template({ at = V3.new(-300, 40, 70) }) -- la plantilla puede estar en cualquier parte
			local m = SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			local piel = child(a, "Deco", "Piel")
			expect(piel ~= nil).toBeTruthy()
			expect(m.folder).toBe(piel)
			expect(m.stats.source).toBe("malla")
			for _, ly in S.Layers do
				expect(piel:FindFirstChild(ly.name) ~= nil).toBeTruthy()
				expect(m.layers[ly.name]).toBe(true)
			end
			-- El tapiz queda centrado en el origen de la arena; la meta de Tomate, en −X.
			local tapiz = child(piel, "Campo", "Tapiz")
			expect(near(tapiz.CFrame.Position.X, 1000)).toBeTruthy()
			expect(near(tapiz.CFrame.Position.Z, 500)).toBeTruthy()
			expect(near(tapiz.CFrame.Position.Y, 0)).toBeTruthy()
			local meta = child(piel, "Metas", "Meta_Tomate")
			expect(near(meta.CFrame.Position.X, 1000 - 59)).toBeTruthy()
			expect(near(meta.Size.Y, 21)).toBeTruthy()
			expect(m.stats.copies).toBe(0)
			-- Montar otra vez no deja dos pieles.
			SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			expect(#named(a.Deco, S.Folder)).toBe(1)
			-- La plantilla original no se toca.
			expect(near(child(tpl, "Campo", "Tapiz").CFrame.Position.X, -300)).toBeTruthy()
			expect(child(tpl, "Metas", "Meta_Tomate"):FindFirstChildWhichIsA("Script") ~= nil).toBeTruthy()
		end)

		it(
			"todo lo montado es decoración pura: anclado, sin colisión, contacto ni consulta, sin scripts ni datos de juego",
			function()
				local a = arena("Playa", origin)
				local m = SkinMount.mount(a, template(), CF.new(origin), base, {}, deps)
				local count = 0
				for _, d in m.folder:GetDescendants() do
					expect(d:IsA("LuaSourceContainer")).toBe(false)
					expect(d:GetAttribute("TB_Floor")).toBe(nil)
					if d:IsA("BasePart") then
						count += 1
						expect(d.Anchored).toBe(true)
						expect(d.CanCollide).toBe(false)
						expect(d.CanTouch).toBe(false)
						expect(d.CanQuery).toBe(false)
						expect(d.Massless).toBe(true)
					end
				end
				expect(count > 20).toBeTruthy()
			end
		)

		it("duplicados visibles: solo cambia la presentación de la pieza nativa", function()
			local a = arena("Playa", origin)
			local floor = a:FindFirstChild("CampoBase")
			local m = SkinMount.mount(a, template(), CF.new(origin), base, {}, deps)
			expect(floor.LocalTransparencyModifier).toBe(1)
			expect(floor.CanCollide).toBe(true) -- la física no se toca
			expect(floor:GetAttribute("TB_Floor")).toBe(true)
			expect(floor.Transparency).toBe(0)
			expect(child(a, "Grabbables", "Poste").LocalTransparencyModifier).toBe(1)
			expect(child(a, "Grabbables", "Poste").CanCollide).toBe(true)
			-- Nunca se ocultan líneas, círculo, colchonetas, límites ni marcadores de peligro.
			for _, name in { "Linea", "Circulo", "Colchoneta", "Limite", "BandaArena" } do
				for _, p in named(a, name) do
					expect(p.LocalTransparencyModifier).toBe(0)
				end
			end
			expect(#named(a, "Colchoneta")).toBe(4)
			-- Las piezas firma agarrables solo se ocultan si la plantilla lo declara.
			expect(child(a, "Grabbables", "FlotadorTorre").LocalTransparencyModifier).toBe(0)
			SkinMount.unmount(m)
			expect(floor.LocalTransparencyModifier).toBe(0)
			expect(child(a, "Deco", "Piel")).toBe(nil)
			SkinMount.unmount(m) -- dos veces: no pasa nada
			local m2 = SkinMount.mount(a, template({ signatures = true }), CF.new(origin), base, {}, deps)
			expect(child(a, "Grabbables", "FlotadorTorre").LocalTransparencyModifier).toBe(1)
			SkinMount.unmount(m2)
			expect(child(a, "Grabbables", "FlotadorTorre").LocalTransparencyModifier).toBe(0)
		end)

		it(
			"tamaño activo Amplio: solo se estira la superficie, las metas se recolocan y las gradas se repiten",
			function()
				local a = arena("Playa", origin)
				local plan = SS.layout(336, 192, Config)
				local m = SkinMount.mount(a, template(), CF.new(origin), plan, {}, deps)
				local piel = m.folder
				local tapiz = child(piel, "Campo", "Tapiz")
				expect(near(tapiz.Size.X, 336)).toBeTruthy()
				expect(near(tapiz.Size.Z, 192)).toBeTruthy()
				expect(near(tapiz.Size.Y, 0.2)).toBeTruthy() -- el grosor no cambia
				local meta = child(piel, "Metas", "Meta_Tomate")
				expect(near(meta.CFrame.Position.X, 1000 - 59 - 112)).toBeTruthy()
				expect(near(meta.Size.X, 6)).toBeTruthy() -- la portería mide lo mismo
				expect(near(meta.Size.Y, 21)).toBeTruthy()
				expect(near(meta.Size.Z, 42)).toBeTruthy()
				local hamacas = named(piel:FindFirstChild("Gradas"), "Hamaca")
				expect(#hamacas).toBe(14 * 3)
				for _, h in hamacas do
					expect(near(h.Size.X, S.ModuleLength)).toBeTruthy() -- el módulo no se estira
					expect(near(math.abs(h.CFrame.Position.Z - 500), 40 + 64)).toBeTruthy()
				end
				expect(#named(piel:FindFirstChild("Gradas"), "Fondo")).toBe(3)
				expect(#named(piel:FindFirstChild("Gradas"), "Marcador")).toBe(1) -- NoRepetir
				expect(m.stats.copies).toBe(14 * 2 + 2)
				expect(#m.stats.warnings).toBe(0)
				-- La ola de la piel sigue a su banda: de z = ±28 a z = ±84 (escala con el campo).
				local ola = m.nodes.Ola[1]
				expect(near(math.abs(ola.rest.Position.Z - 500), 84)).toBeTruthy()
			end
		)

		it("una superficie con UV fija que se estira se declara (la puntada se deformaría)", function()
			local a = arena("Playa", origin)
			local ok1 = SkinMount.mount(a, template({ bakedUv = true }), CF.new(origin), base, {}, deps)
			expect(#ok1.stats.warnings).toBe(0) -- a tamaño de plantilla no hay nada que estirar
			local m =
				SkinMount.mount(a, template({ bakedUv = true }), CF.new(origin), SS.layout(336, 192, Config), {}, deps)
			expect(m.stats.warnings[1]).toBe("tela_estirada:Tapiz")
		end)

		it("una pieza que llegaría al estadio vecino no se monta y se declara", function()
			expect(SS.reach(Config)).toBe(Config.Field.ArenaSpacing / 2 - S.NeighbourMargin)
			-- El campo base con su red (56 + 9) y sus gradas cabe de sobra en su parcela.
			expect(Config.Field.Length / 2 + Config.Field.GoalNetDepth < SS.reach(Config)).toBeTruthy()
			local a = arena("Playa", origin)
			local tpl = template()
			part(tpl:FindFirstChild("Telon"), "Oceano", V3.new(900, 1, 60), V3.new(0, -3, -160))
			local m = SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			expect(child(m.folder, "Telon", "Mar") ~= nil).toBeTruthy() -- 300 de largo: cabe
			expect(child(m.folder, "Telon", "Oceano")).toBe(nil)
			expect(table.find(m.stats.warnings, "invade_vecina:Oceano") ~= nil).toBeTruthy()
		end)

		it("calidad baja: sin telón lejano, con las señales", function()
			local a = arena("Playa", origin)
			local m = SkinMount.mount(a, template(), CF.new(origin), base, { lowQuality = true }, deps)
			expect(m.layers.Telon).toBe(nil)
			expect(child(m.folder, "Telon")).toBe(nil)
			expect(m.layers.Animados).toBe(true)
			expect(#m.nodes.Ola).toBe(2)
		end)

		it("dos arenas a la vez: la piel de una no toca la otra", function()
			local a = arena("Playa", origin)
			local b = arena("Playa", origin + V3.new(4000, 0, 0))
			SkinMount.mount(a, template(), CF.new(origin), base, {}, deps)
			expect(child(b, "Deco", "Piel")).toBe(nil)
			expect(b:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(0)
			for _, d in a.Deco.Piel:GetDescendants() do
				if d:IsA("BasePart") then
					expect(math.abs(d.CFrame.Position.X - 1000) < 400).toBeTruthy() -- todo lo montado está en SU arena
				end
			end
		end)
	end)

	describe("Estadios [U-17] · ambiente con y sin piel", function()
		local origin = V3.new(-2000, 0, 800)
		local base = SS.layout(112, 64, Config)

		local function tejadoData(plan)
			local data = { cannons = {} }
			for _, cn in StadiumDefinition.cannons("Tejado") do
				local at = SS.place("anclar", cn.origin.x, cn.origin.z, plan, Config)[1]
				table.insert(data.cannons, { id = cn.id, origin = { x = at.x, z = at.z }, dir = cn.dir })
			end
			return data
		end

		it("Playa sin piel: una maqueta de ola en cada banda de ocho studs, invisible en reposo", function()
			local a = arena("Playa", origin)
			local m = SkinMount.mount(a, nil, CF.new(origin), base, {}, deps)
			SkinMount.standIns(m, "Playa", { bandWidth = 8 }, Config)
			expect(m.stats.source).toBe("maqueta")
			expect(#m.nodes.Ola).toBe(2)
			expect(child(m.folder, "Animados", "Ola_Norte") ~= nil).toBeTruthy()
			expect(child(m.folder, "Animados", "Ola_Sur") ~= nil).toBeTruthy()
			local zs = {}
			for _, n in m.nodes.Ola do
				table.insert(zs, n.rest.Position.Z - 800)
				for _, e in n.parts do
					expect(e.part.Transparency).toBe(1) -- en reposo no se ve
					expect(e.part.CanCollide).toBe(false)
					expect(e.part.CanQuery).toBe(false)
					expect(near(e.part.Size.X, 112)).toBeTruthy() -- todo el largo
				end
			end
			table.sort(zs)
			expect(near(zs[1], -28)).toBeTruthy() -- centro de la banda z 0–8 del mapa
			expect(near(zs[2], 28)).toBeTruthy()
			-- Nada nativo se oculta: no hay piel.
			expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(0)
		end)

		it("la ola sube la cresta en las dos bandas a la vez y vuelve exactamente al reposo", function()
			local a = arena("Playa", origin)
			local m = SkinMount.standIns(
				SkinMount.mount(a, nil, CF.new(origin), base, {}, deps),
				"Playa",
				{ bandWidth = 8 },
				Config
			)
			local n1, n2 = m.nodes.Ola[1], m.nodes.Ola[2]
			local y0 = n1.parts[1].part.CFrame.Position.Y
			local settle = SS.settleOf("Ola", Config)
			local tl = SS.newTimeline()
			SS.onWarn(tl, 50, 3)
			SS.onFire(tl, 53)
			local top = 0
			for i = 0, 60 do -- se recorre la línea de tiempo entera, fotograma a fotograma
				local now = 49 + i * 0.1
				local st, u, t = SS.phase(tl, now, settle, Config)
				local crest, foam = SS.olaPose(st, u, t, Config)
				SkinMount.applyOla(n1, crest, foam)
				SkinMount.applyOla(n2, crest, foam)
				expect(near(n1.parts[1].part.CFrame.Position.Y, n2.parts[1].part.CFrame.Position.Y)).toBeTruthy()
				top = math.max(top, n1.parts[1].part.CFrame.Position.Y - y0)
			end
			expect(near(top, 0.56, 0.01)).toBeTruthy()
			expect(near(n1.parts[1].part.CFrame.Position.Y, y0, 1e-4)).toBeTruthy() -- sin deriva
			expect(n1.parts[1].part.Transparency).toBe(1)
		end)

		it("con piel que trae la ola no se dibuja la maqueta (un solo juego de nodos)", function()
			local a = arena("Playa", origin)
			local m = SkinMount.mount(a, template(), CF.new(origin), base, {}, deps)
			SkinMount.standIns(m, "Playa", { bandWidth = 8 }, Config)
			expect(#m.nodes.Ola).toBe(2)
			expect(m.nodes.Ola[1].standIn).toBe(false)
			expect(#named(m.folder, "Ola_Norte")).toBe(1)
			-- La espuma de la piel empieza invisible; la cresta, a su cota.
			local espuma = child(m.folder, "Animados", "Ola_Norte", "Espuma")
			expect(espuma.Transparency).toBe(1)
			SkinMount.applyOla(m.nodes.Ola[1], 0.56, 1)
			expect(espuma.Transparency).toBe(0)
			-- Sin la ola en la piel, la maqueta la suple.
			local m2 = SkinMount.mount(a, template({ noWave = true }), CF.new(origin), base, {}, deps)
			SkinMount.standIns(m2, "Playa", { bandWidth = 8 }, Config)
			expect(#m2.nodes.Ola).toBe(2)
			expect(m2.nodes.Ola[1].standIn).toBe(true)
		end)

		it(
			"Tejado: dos fuelles sobre sus cañones, apuntando a su diana; el cañón nativo solo se oculta a la vista",
			function()
				local a = arena("Tejado", origin)
				local m = SkinMount.mount(a, nil, CF.new(origin), base, {}, deps)
				SkinMount.standIns(m, "Tejado", tejadoData(base), Config)
				expect(#m.nodes.Fuelle).toBe(2)
				local cannons = StadiumDefinition.cannons("Tejado")
				for i, n in m.nodes.Fuelle do
					local cn = cannons[i]
					expect(n.inst.Name).toBe("Fuelle_" .. cn.id)
					expect(near(n.rest.Position.X - -2000, cn.origin.x)).toBeTruthy()
					expect(near(n.rest.Position.Z - 800, cn.origin.z)).toBeTruthy()
					-- El eje del fuelle sigue la diagonal de su jugada.
					local look = n.rest.LookVector
					expect(near(look.X, cn.dir.x, 1e-3)).toBeTruthy()
					expect(near(look.Z, cn.dir.z, 1e-3)).toBeTruthy()
				end
				-- Giro de 180°: los dos fuelles miran en sentidos opuestos.
				local l1, l2 = m.nodes.Fuelle[1].rest.LookVector, m.nodes.Fuelle[2].rest.LookVector
				expect(near(l1.X, -l2.X, 1e-3)).toBeTruthy()
				expect(near(l1.Z, -l2.Z, 1e-3)).toBeTruthy()
				local nativo = a:FindFirstChild("CanonAireA")
				expect(nativo.LocalTransparencyModifier).toBe(1)
				expect(nativo.Size.X).toBe(5) -- intacto
				expect(named(a, "AterrizajeA")[1].LocalTransparencyModifier).toBe(0) -- la diana sigue visible
				SkinMount.unmount(m)
				expect(nativo.LocalTransparencyModifier).toBe(0)
			end
		)

		it("los dos fuelles se comprimen en el aviso y se expanden en el disparo; el zócalo no se mueve", function()
			local a = arena("Tejado", origin)
			local m = SkinMount.standIns(
				SkinMount.mount(a, nil, CF.new(origin), base, {}, deps),
				"Tejado",
				tejadoData(base),
				Config
			)
			local warn = P.Fuelle.warn
			local function length(n): number
				local far = 0
				for _, e in n.parts do
					local rel = n.rest:ToObjectSpace(e.part.CFrame)
					far = math.max(far, -rel.Position.Z + e.part.Size.Z / 2)
				end
				return far
			end
			local n1, n2 = m.nodes.Fuelle[1], m.nodes.Fuelle[2]
			local rest1 = length(n1)
			local zocalo, boquilla
			for _, e in n1.parts do
				if e.fixed then
					zocalo = e
				elseif e.glow then
					boquilla = e
				end
			end
			local z0 = zocalo.part.CFrame
			local s, g = SS.fuellePose("aviso", 1, 2, Config)
			SkinMount.applyFuelle(n1, s, g, warn)
			SkinMount.applyFuelle(n2, s, g, warn)
			expect(near(length(n1) / rest1, 0.78, 0.01)).toBeTruthy()
			expect(near(length(n1), length(n2), 1e-3)).toBeTruthy() -- los dos igual
			expect(zocalo.part.CFrame).toBe(z0)
			expect(near(boquilla.part.Color.R, warn.R, 0.01)).toBeTruthy() -- la boquilla se enciende
			s, g = SS.fuellePose("disparo", 0, P.Fuelle.expandTime, Config)
			SkinMount.applyFuelle(n1, s, g, warn)
			expect(near(length(n1) / rest1, 1.09, 0.01)).toBeTruthy()
			s, g = SS.fuellePose("reposo", 0, 0, Config)
			SkinMount.applyFuelle(n1, s, g, warn)
			expect(near(length(n1), rest1, 1e-4)).toBeTruthy()
			expect(near(boquilla.part.Color.R, boquilla.color.R, 1e-4)).toBeTruthy()
		end)

		it("cambio de sede: al desmontar no queda nada de la anterior", function()
			local playa = arena("Playa", origin)
			local m = SkinMount.standIns(
				SkinMount.mount(playa, template(), CF.new(origin), base, {}, deps),
				"Playa",
				{ bandWidth = 8 },
				Config
			)
			SkinMount.unmount(m)
			expect(child(playa, "Deco", "Piel")).toBe(nil)
			expect(next(m.nodes)).toBe(nil)
			expect(#m.hidden).toBe(0)
			for _, d in playa:GetDescendants() do
				if d:IsA("BasePart") then
					expect(d.LocalTransparencyModifier).toBe(0)
				end
			end
			local tejado = arena("Tejado", origin + V3.new(0, 0, 3000))
			local m2 = SkinMount.standIns(
				SkinMount.mount(tejado, nil, CF.new(origin + V3.new(0, 0, 3000)), base, {}, deps),
				"Tejado",
				tejadoData(base),
				Config
			)
			expect(m2.nodes.Ola).toBe(nil)
			expect(#m2.nodes.Fuelle).toBe(2)
		end)

		it(
			"Nieve: el hielo es fijo (ningún nodo de peligro) y el banderín de la piel oscila sobre su mástil",
			function()
				local a = arena("Nieve", origin)
				local m = SkinMount.mount(a, template({ noWave = true }), CF.new(origin), base, {}, deps)
				SkinMount.standIns(m, "Nieve", {}, Config)
				expect(m.nodes.Ola).toBe(nil)
				expect(m.nodes.Fuelle).toBe(nil)
				expect(named(a, "PistaHielo")[1].LocalTransparencyModifier).toBe(0)
				expect(named(a, "AroHielo")[1].LocalTransparencyModifier).toBe(0)
				local flag = m.nodes.Banderin[1]
				local tela
				for _, e in flag.parts do
					if e.part.Name == "Tela" then
						tela = e.part
					end
				end
				local x0, z0 = tela.CFrame.Position.X, tela.CFrame.Position.Z
				SkinMount.applyBanderin(flag, SS.banderinAngle(0.5, Config))
				expect(math.abs(tela.CFrame.Position.Z - z0) > 0.05).toBeTruthy() -- el extremo se mueve
				SkinMount.applyBanderin(flag, SS.banderinAngle(0.5, Config, true))
				expect(near(tela.CFrame.Position.X, x0, 1e-4)).toBeTruthy()
				expect(near(tela.CFrame.Position.Z, z0, 1e-4)).toBeTruthy()
			end
		)
	end)
end
