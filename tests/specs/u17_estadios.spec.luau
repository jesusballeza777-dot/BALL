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
	local SkinController = H.client("Arena/SkinController")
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
		part(grab, "ParedHinchable", V3.new(8, 6, 1.5), origin + V3.new(-52, 3, -32.75))
		part(model, "SueloPorteria", V3.new(9, 2, 42), origin + V3.new(-60.5, -1, 0))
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
		-- La cara superior del tapiz queda a cota cero (el pivote está en el centro del tapiz, y = 0).
		local tapiz = part(
			campo,
			"Tapiz",
			V3.new(opts.length or 112, 0.2, 64),
			base + (opts.offset or V3.new(0, 0, 0)) + V3.new(0, -0.1, 0)
		)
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
			expect(near(tapiz.CFrame.Position.Y + tapiz.Size.Y / 2, 0)).toBeTruthy() -- cara superior a cota cero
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
			SkinMount.unmount(m, Config)
			expect(floor.LocalTransparencyModifier).toBe(0)
			expect(child(a, "Deco", "Piel")).toBe(nil)
			SkinMount.unmount(m, Config) -- dos veces: no pasa nada
			local m2 = SkinMount.mount(a, template({ signatures = true }), CF.new(origin), base, {}, deps)
			expect(child(a, "Grabbables", "FlotadorTorre").LocalTransparencyModifier).toBe(1)
			SkinMount.unmount(m2, Config)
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
				expect(m.stats.copies).toBe(14 * 2 + 2 + 2 * 2) -- gradas, fondo y las dos olas (tres sectores cada una)
				for _, w in m.stats.warnings do
					expect(string.find(w, "tela_estirada", 1, true)).toBe(nil)
					expect(string.find(w, "invade_vecina", 1, true)).toBe(nil)
					expect(w ~= "sectores_ajustados").toBeTruthy() -- 336 × 192 es múltiplo exacto
				end
				-- La ola pertenece a su banda: sigue a 4 studs de la línea (z = ±92, no ±84) y se repite por
				-- sectores a lo largo, como la grada.
				expect(#m.nodes.Ola).toBe(6)
				local xs = {}
				for _, ola in m.nodes.Ola do
					expect(near(math.abs(ola.rest.Position.Z - 500), 96 - 4)).toBeTruthy()
					expect(ola.id).toBe(if ola.rest.Position.Z < 500 then "Norte" else "Sur")
					if ola.id == "Norte" then
						table.insert(xs, ola.rest.Position.X - 1000)
					end
				end
				table.sort(xs)
				expect(near(xs[1], -112)).toBeTruthy()
				expect(near(xs[2], 0)).toBeTruthy()
				expect(near(xs[3], 112)).toBeTruthy()
			end
		)

		it("una superficie con UV fija que se estira se declara (la puntada se deformaría)", function()
			local a = arena("Playa", origin)
			local ok1 = SkinMount.mount(a, template({ bakedUv = true }), CF.new(origin), base, {}, deps)
			expect(table.find(ok1.stats.warnings, "tela_estirada:Tapiz")).toBe(nil) -- a tamaño de plantilla no se estira
			local m =
				SkinMount.mount(a, template({ bakedUv = true }), CF.new(origin), SS.layout(336, 192, Config), {}, deps)
			expect(table.find(m.stats.warnings, "tela_estirada:Tapiz") ~= nil).toBeTruthy()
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
			SkinMount.standIns(m, "Playa", { bandWidth = 8 }, deps)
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
				deps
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
			SkinMount.standIns(m, "Playa", { bandWidth = 8 }, deps)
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
			SkinMount.standIns(m2, "Playa", { bandWidth = 8 }, deps)
			expect(#m2.nodes.Ola).toBe(2)
			expect(m2.nodes.Ola[1].standIn).toBe(true)
		end)

		it(
			"Tejado: dos fuelles sobre sus cañones, apuntando a su diana; el cañón nativo solo se oculta a la vista",
			function()
				local a = arena("Tejado", origin)
				local m = SkinMount.mount(a, nil, CF.new(origin), base, {}, deps)
				SkinMount.standIns(m, "Tejado", tejadoData(base), deps)
				expect(#m.nodes.Fuelle).toBe(2)
				local cannons = StadiumDefinition.cannons("Tejado")
				for i, n in m.nodes.Fuelle do
					local cn = cannons[i]
					expect(n.inst.Name).toBe("Fuelle_" .. cn.id)
					expect(n.id).toBe(cn.id)
					-- El zócalo queda centrado en su cañón y el fuelle no ocupa más que el cañón nativo (5 studs):
					-- no entra más en el campo.
					local far = 0
					for _, e in n.parts do
						local c = e.part.CFrame.Position
						local dx, dz = c.X - -2000 - cn.origin.x, c.Z - 800 - cn.origin.z
						if e.fixed then
							expect(near(dx, 0, 1e-3)).toBeTruthy()
							expect(near(dz, 0, 1e-3)).toBeTruthy()
						end
						far = math.max(far, math.sqrt(dx * dx + dz * dz) + e.part.Size.Z / 2)
					end
					expect(far <= P.Fuelle.size / 2 + 0.01).toBeTruthy()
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
				SkinMount.unmount(m, Config)
				expect(nativo.LocalTransparencyModifier).toBe(0)
			end
		)

		it("los dos fuelles se comprimen en el aviso y se expanden en el disparo; el zócalo no se mueve", function()
			local a = arena("Tejado", origin)
			local m = SkinMount.standIns(
				SkinMount.mount(a, nil, CF.new(origin), base, {}, deps),
				"Tejado",
				tejadoData(base),
				deps
			)
			local warn = P.Fuelle.warn
			local function length(n): number
				local far = 0
				for _, e in n.parts do
					if not e.fixed then -- el zócalo no se mueve: se mide lo que se pliega
						local rel = n.rest:ToObjectSpace(e.part.CFrame)
						far = math.max(far, -rel.Position.Z + e.part.Size.Z / 2)
					end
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
				deps
			)
			SkinMount.unmount(m, Config)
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
				deps
			)
			expect(m2.nodes.Ola).toBe(nil)
			expect(#m2.nodes.Fuelle).toBe(2)
		end)

		it(
			"Nieve: el hielo es fijo (ningún nodo de peligro) y el banderín de la piel oscila sobre su mástil",
			function()
				local a = arena("Nieve", origin)
				local m = SkinMount.mount(a, template({ noWave = true }), CF.new(origin), base, {}, deps)
				SkinMount.standIns(m, "Nieve", {}, deps)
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
	-----------------------------------------------------------------------
	-- Correcciones de la auditoría de U-17
	-----------------------------------------------------------------------
	describe("Estadios [U-17] · reloj de los peligros y compuerta de LiveOps (servidor, reglas puras)", function()
		local ola = Config.Stadiums.Playa.elements[1]
		local min = Config.Stadiums.MinWarning
		it("un aviso y un disparo por ciclo, con lo que falta de verdad", function()
			local c = StadiumDefinition.newClock()
			expect((StadiumDefinition.periodicStep(c, "Ola1", ola, 10, min))).toBe(nil)
			local what, left = StadiumDefinition.periodicStep(c, "Ola1", ola, 27.2, min)
			expect(what).toBe("warn")
			expect(near(left, 2.8)).toBeTruthy()
			expect((StadiumDefinition.periodicStep(c, "Ola1", ola, 27.3, min))).toBe(nil) -- no se repite
			expect((StadiumDefinition.periodicStep(c, "Ola1", ola, 30.02, min))).toBe("fire")
			expect((StadiumDefinition.periodicStep(c, "Ola1", ola, 30.1, min))).toBe(nil)
			expect((StadiumDefinition.periodicStep(c, "Ola1", ola, 57.5, min))).toBe("warn")
			-- El hielo de Nieve no tiene reloj.
			expect((StadiumDefinition.periodicStep(c, "Hielo1", Config.Stadiums.Nieve.elements[1], 30, min))).toBe(nil)
		end)
		it("nunca hay disparo sin su aviso, aunque LiveOps encienda la ola entre medias (D-40)", function()
			local c = StadiumDefinition.newClock()
			-- Ola apagada al avisar: ni aviso…
			expect(StadiumDefinition.gate(c, "Ola1", "warn", false)).toBe(false)
			-- … ni el disparo de ese ciclo, aunque el interruptor ya esté encendido.
			expect(StadiumDefinition.gate(c, "Ola1", "fire", true)).toBe(false)
			-- El ciclo siguiente va completo.
			expect(StadiumDefinition.gate(c, "Ola1", "warn", true)).toBe(true)
			expect(StadiumDefinition.gate(c, "Ola1", "fire", true)).toBe(true)
			-- Apagada durante el aviso: el disparo no sale (y el aviso del cliente caduca solo).
			expect(StadiumDefinition.gate(c, "Ola1", "warn", true)).toBe(true)
			expect(StadiumDefinition.gate(c, "Ola1", "fire", false)).toBe(false)
			-- Los cañones del Tejado no dependen de ese interruptor.
			expect(StadiumDefinition.gate(c, "Canon1", "warn", true)).toBe(true)
			expect(StadiumDefinition.gate(c, "Canon1", "fire", true)).toBe(true)
		end)
		it("tras una parada (gol, falta) el aviso pendiente se repite con lo que falta", function()
			local c = StadiumDefinition.newClock()
			expect(StadiumDefinition.pendingWarn(c, "Ola1", ola, 28, min)).toBe(nil) -- aún no se avisó
			StadiumDefinition.periodicStep(c, "Ola1", ola, 27.5, min)
			StadiumDefinition.gate(c, "Ola1", "warn", true)
			expect(near(StadiumDefinition.pendingWarn(c, "Ola1", ola, 28.5, min) :: number, 1.5)).toBeTruthy()
			StadiumDefinition.periodicStep(c, "Ola1", ola, 30.01, min) -- dispara
			expect(StadiumDefinition.pendingWarn(c, "Ola1", ola, 30.5, min)).toBe(nil)
			-- Un aviso suprimido no se repite.
			local c2 = StadiumDefinition.newClock()
			StadiumDefinition.periodicStep(c2, "Ola1", ola, 27.5, min)
			StadiumDefinition.gate(c2, "Ola1", "warn", false)
			expect(StadiumDefinition.pendingWarn(c2, "Ola1", ola, 28.5, min)).toBe(nil)
		end)
	end)

	describe("Estadios [U-17] · correcciones de las reglas puras", function()
		it("la ola pertenece a su banda: conserva su distancia a la línea y se repite por sectores", function()
			local base = SS.layout(112, 64, Config)
			local b = SS.placeNode("Ola", 0, -28, base, Config)
			expect(#b).toBe(1)
			expect(b[1].z).toBe(-28)
			local a = SS.placeNode("Ola", 0, 28, SS.layout(336, 192, Config), Config)
			expect(#a).toBe(3)
			expect(a[1].z).toBe(92) -- a 4 studs de la línea de banda (96), como en la plantilla (32 − 28)
			expect(a[1].x).toBe(-112)
			expect(a[3].x).toBe(112)
			expect(a[1].scaleX).toBe(1)
			-- Los demás nodos siguen a su punto.
			local f = SS.placeNode("Fuelle", -28, -29, SS.layout(336, 192, Config), Config)
			expect(#f).toBe(1)
			expect(f[1].x).toBe(-84)
			expect(SS.sideOf(-28, Config)).toBe("Norte")
			expect(SS.sideOf(28, Config)).toBe("Sur")
		end)
		it("una pieza con el pivote justo en el borde va con su banda o con su fondo", function()
			expect(SS.sector(0, 32, Config)).toBe("banda")
			expect(SS.sector(-56, 0, Config)).toBe("fondo")
			expect(SS.sector(0, 31.9, Config)).toBe("campo")
		end)
		it(
			"el suelo de la portería y el banquillo no se ocultan; el respaldo del banquillo, con las gradas",
			function()
				local todas = { Campo = true, Metas = true, Gradas = true, Telon = true }
				expect(SS.hidesNative("SueloPorteria", todas, true, Config)).toBe(false)
				expect(SS.hidesNative("Banquillo", todas, true, Config)).toBe(false)
				expect(SS.hidesNative("BanquilloRespaldo", todas, false, Config)).toBe(true)
				expect(SS.hidesNative("LineaHielo", todas, true, Config)).toBe(false)
				expect(SS.hidesNative("AterrizajeB", todas, true, Config)).toBe(false)
			end
		)
		it("huella del modelo: más mallas que el GLB móvil × 1,5 delata al GLB de referencia", function()
			for sede, n in { Playa = 225, Nieve = 195, Tejado = 252 } do
				expect(SS.meshLimit(sede, Config)).toBe(n)
				expect(S.Models[sede].Alta.meshes > n).toBeTruthy() -- el «Alta» siempre lo supera
				expect(S.Models[sede].Movil.meshes <= n).toBeTruthy()
			end
			expect(SS.meshLimit("Luna", Config)).toBe(0)
		end)
		it("movimiento reducido: la franja se lee sobre la arena (contraste ≥ 3:1 ya mezclada)", function()
			local C = Config.Stadiums.Playa.colors
			local banda = C.sand:Lerp(C.coral, 0.12) -- color de BandaArena (ArenaBuilder)
			for _, fondo in { banda, C.sand } do
				local aviso = SS.blend(P.Static.color, fondo, P.Static.warnOpacity)
				local disparo = SS.blend(P.Static.color, fondo, P.Static.fireOpacity)
				expect(SS.contrast(aviso, fondo) >= P.Static.minContrast).toBeTruthy()
				expect(SS.contrast(disparo, fondo) >= SS.contrast(aviso, fondo)).toBeTruthy()
			end
			-- La espuma clara de la versión con movimiento NO llegaría: por eso la versión quieta usa otro color.
			expect(SS.contrast(SS.blend(P.Ola.foam, banda, 0.35), banda) < P.Static.minContrast).toBeTruthy()
			expect(SS.contrast(R.Color3.new(1, 1, 1), R.Color3.new(0, 0, 0)) > 20).toBeTruthy()
		end)
		it("el disparo arranca desde la pose que había: ni saltos si llega tarde ni si el aviso fue corto", function()
			local settle = P.Ola.settle
			-- Ola: el disparo llega cuando el aviso ya había caducado del todo.
			local tl = SS.newTimeline()
			SS.onWarn(tl, 100, 3)
			local tarde = 100 + 3 + P.ExpireGrace + P.FadeOut + 0.4
			local st0, u0, t0 = SS.phase(tl, tarde - 0.001, settle, Config)
			local antes = SS.olaPose(st0, u0, t0, Config)
			SS.onFire(tl, tarde, Config, "Ola")
			local st1, u1, t1 = SS.phase(tl, tarde, settle, Config)
			expect(st1).toBe("disparo")
			local despues = SS.olaPose(st1, u1, t1, Config, false, tl.fromA, tl.fromB)
			expect(near(antes, despues, 1e-3)).toBeTruthy()
			expect(near(despues, 0)).toBeTruthy() -- parte del reposo, no del 15 % de la cresta
			expect(near((SS.olaPose("disparo", 0, P.Ola.rise, Config, false, tl.fromA, tl.fromB)), P.Ola.crest)).toBeTruthy()
			-- Fuelle: aviso de 2 s recortado por un disparo a los 0,5 s.
			local f = SS.newTimeline()
			SS.onWarn(f, 200, 2)
			local fs, fu, ft = SS.phase(f, 200.5, P.Fuelle.settle, Config)
			local medio = SS.fuellePose(fs, fu, ft, Config)
			expect(medio > P.Fuelle.compress + 0.05).toBeTruthy() -- aún no había llegado al 78 %
			SS.onFire(f, 200.5, Config, "Fuelle")
			local arranque = SS.fuellePose("disparo", 0, 0, Config, false, f.fromA, f.fromB)
			expect(near(arranque, medio, 1e-6)).toBeTruthy()
			expect(
				near(
					(SS.fuellePose("disparo", 0, P.Fuelle.expandTime, Config, false, f.fromA, f.fromB)),
					P.Fuelle.expand
				)
			).toBeTruthy()
			-- El caso normal (aviso completo) no cambia: parte del 15 % y del 78 %.
			local n = SS.newTimeline()
			SS.onWarn(n, 300, 3)
			SS.onFire(n, 303, Config, "Ola")
			expect(near(n.fromA :: number, P.Ola.crest * P.Ola.warnSwell)).toBeTruthy()
			-- Quien entra tarde calcula la misma pose de partida que quien estaba.
			local late = SS.fromAttributes(300, 3, 303, Config, "Ola")
			expect(near(late.fromA :: number, n.fromA :: number, 1e-9)).toBeTruthy()
			-- Un disparo viejo con un aviso más nuevo no inventa pose de partida.
			local old = SS.fromAttributes(330, 3, 303, Config, "Ola")
			expect(old.fromA).toBe(nil)
			expect((SS.phase(old, 331, settle, Config))).toBe("aviso")
		end)
	end)

	describe("Estadios [U-17] · correcciones del montaje", function()
		local origin = V3.new(500, 0, -900)
		local base = SS.layout(112, 64, Config)
		local function tejadoData()
			local data = { cannons = {} }
			for _, cn in StadiumDefinition.cannons("Tejado") do
				table.insert(data.cannons, { id = cn.id, origin = cn.origin, dir = cn.dir })
			end
			return data
		end

		it(
			"la plantilla se rechaza si el tapiz no está a cota cero, si no hay con qué alinearla o si parece el GLB «Alta»",
			function()
				local alto = SkinMount.check(template({ offset = V3.new(0, 0.6, 0) }), Config)
				expect(alto.reason).toBe("tapiz_fuera_de_cota")
				local sinCampo = template()
				sinCampo:FindFirstChild("Campo"):Destroy()
				expect(SkinMount.check(sinCampo, Config).ok).toBe(true) -- trae la pieza Pivote: se puede alinear
				sinCampo:FindFirstChild("Pivote"):Destroy()
				expect(SkinMount.check(sinCampo, Config).reason).toBe("sin_pivote")
				local gorda = template()
				for i = 1, SS.meshLimit("Playa", Config) + 1 do
					local mp = Instance.new("MeshPart")
					mp.Name = "Malla" .. i
					mp.Parent = gorda:FindFirstChild("Telon")
				end
				local fit = SkinMount.check(gorda, Config, 0, "Playa", deps)
				expect(fit.reason).toBe("demasiadas_mallas")
				expect(fit.meshes).toBe(226)
				expect(SkinMount.check(template(), Config, 0, "Playa", deps).ok).toBe(true)
			end
		)

		it("la escala se aplica antes de medir; si el motor no puede escalar, no se monta nada", function()
			local a = arena("Playa", origin)
			local tpl = template()
			-- En Lune no existe Model:ScaleTo: el montaje lo declara en vez de montar algo a medias.
			local m = SkinMount.mount(a, tpl, CF.new(origin), base, { scale = 2 }, deps)
			expect(m.stats.reason).toBe("no_se_puede_escalar")
			expect(m.stats.source).toBe("maqueta")
			expect(next(m.layers)).toBe(nil)
			expect(near(child(tpl, "Campo", "Tapiz").Size.X, 112)).toBeTruthy() -- la plantilla original, intacta
		end)

		it(
			"una pieza nativa solo se oculta si la piel la cubre de verdad; si no, se queda a la vista y se anota",
			function()
				local a = arena("Playa", origin)
				local m = SkinMount.mount(a, template(), CF.new(origin), base, {}, deps)
				-- El poste cae dentro de la meta de la piel: se oculta. La red del fondo queda fuera: se queda.
				expect(child(a, "Grabbables", "Poste").LocalTransparencyModifier).toBe(1)
				expect(a:FindFirstChild("RedFondoElastica").LocalTransparencyModifier).toBe(0)
				expect(table.find(m.stats.warnings, "sin_cobertura:RedFondoElastica") ~= nil).toBeTruthy()
				-- Una hilera de hamacas no tapa la pared hinchable: sigue viéndose (y sigue rebotando).
				expect(child(a, "Grabbables", "ParedHinchable").LocalTransparencyModifier).toBe(0)
				expect(table.find(m.stats.warnings, "sin_cobertura:ParedHinchable") ~= nil).toBeTruthy()
				-- El tapiz de 112 × 64 no llega al suelo de la portería: nunca se oculta.
				expect(a:FindFirstChild("SueloPorteria").LocalTransparencyModifier).toBe(0)
				expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(1)
				-- Cada oculta lleva su marca local y su colisión intacta.
				expect(a:FindFirstChild("CampoBase"):GetAttribute(S.HiddenAttribute)).toBe(true)
				expect(a:FindFirstChild("CampoBase").CanCollide).toBe(true)
			end
		)

		it("montar otra vez sin desmontar no deja ninguna pieza oculta para siempre", function()
			local a = arena("Playa", origin)
			SkinMount.mount(a, template(), CF.new(origin), base, {}, deps) -- se pierde su registro
			local m2 = SkinMount.mount(a, nil, CF.new(origin), base, {}, deps) -- ahora sin piel
			expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(0)
			expect(a:FindFirstChild("CampoBase"):GetAttribute(S.HiddenAttribute)).toBe(nil)
			expect(#m2.hidden).toBe(0)
			for _, d in a:GetDescendants() do
				if d:IsA("BasePart") and not d:IsDescendantOf(m2.folder) then
					expect(d.LocalTransparencyModifier).toBe(0)
				end
			end
		end)

		it("una pieza nativa que replica tarde recibe la misma regla", function()
			local a = arena("Playa", origin)
			local m = SkinMount.mount(a, template(), CF.new(origin), base, {}, deps)
			local tarde = part(a.Grabbables, "Poste", V3.new(1, 21, 1), origin + V3.new(-56, 10.5, -20.5))
			expect(tarde.LocalTransparencyModifier).toBe(0)
			SkinMount.considerNative(m, tarde, deps)
			expect(tarde.LocalTransparencyModifier).toBe(1)
			local linea = part(a, "Linea", V3.new(0.5, 0.06, 20), origin + V3.new(20, 0.03, 0))
			SkinMount.considerNative(m, linea, deps)
			expect(linea.LocalTransparencyModifier).toBe(0)
			SkinMount.unmount(m, Config)
			expect(tarde.LocalTransparencyModifier).toBe(0)
		end)

		it(
			"lo montado no trae sonidos, restricciones ni avisos de proximidad, y en calidad baja no emite partículas",
			function()
				local a = arena("Playa", origin)
				local tpl = template()
				local meta = child(tpl, "Metas", "Meta_Cielo")
				for _, class in { "Sound", "ProximityPrompt", "ClickDetector", "ParticleEmitter" } do
					local x = Instance.new(class)
					x.Parent = meta
				end
				local m = SkinMount.mount(a, tpl, CF.new(origin), base, { lowQuality = true }, deps)
				local emitters = 0
				for _, d in m.folder:GetDescendants() do
					expect(d:IsA("Sound")).toBe(false)
					expect(d:IsA("ProximityPrompt")).toBe(false)
					expect(d:IsA("ClickDetector")).toBe(false)
					if d:IsA("ParticleEmitter") then
						emitters += 1
						expect(d.Enabled).toBe(false)
					end
				end
				expect(emitters).toBe(1)
			end
		)

		it("Tejado: cada fuelle se empareja con su cañón; el que falta lleva maqueta y se avisa", function()
			local a = arena("Tejado", origin)
			local tpl = template({ noWave = true })
			local cannons = StadiumDefinition.cannons("Tejado")
			local cA = cannons[1]
			local nodo = Instance.new("Model")
			nodo.Name = "Fuelle_" .. cA.id
			local basePos = V3.new(cA.origin.x, 0, cA.origin.z)
			local zoc = part(nodo, "Zocalo", V3.new(5, 1, 5), basePos + V3.new(0, 0.5, 0))
			zoc.CFrame = CF.lookAt(basePos + V3.new(0, 0.5, 0), basePos + V3.new(cA.dir.x, 0.5, cA.dir.z))
			part(nodo, "Boquilla", V3.new(2, 2, 1), basePos + V3.new(cA.dir.x * 3, 2, cA.dir.z * 3))
			nodo.PrimaryPart = zoc
			nodo.Parent = tpl:FindFirstChild("Animados")
			local raro = Instance.new("Model")
			raro.Name = "Fuelle_X"
			raro.PrimaryPart = part(raro, "Zocalo", V3.new(2, 1, 2), V3.new(0, 0.5, 40))
			raro.Parent = tpl:FindFirstChild("Animados")
			local m = SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			SkinMount.standIns(m, "Tejado", tejadoData(), deps)
			local byId = {}
			for _, n in m.nodes.Fuelle do
				byId[n.id] = n
			end
			expect(byId.A.standIn).toBe(false) -- el de la piel
			expect(byId.B.standIn).toBe(true) -- el que faltaba: maqueta
			expect(table.find(m.stats.warnings, "falta_nodo:Fuelle_B") ~= nil).toBeTruthy()
			expect(table.find(m.stats.warnings, "nodo_sin_sitio:Fuelle_X") ~= nil).toBeTruthy()
			expect(table.find(m.stats.warnings, "eje_fuelle:Fuelle_A")).toBe(nil) -- apunta a su diana
			-- Los dos cañones nativos tienen fuelle: los dos se ocultan a la vista.
			expect(a:FindFirstChild("CanonAireA").LocalTransparencyModifier).toBe(1)
			expect(a:FindFirstChild("CanonAireB").LocalTransparencyModifier).toBe(1)
		end)

		it("un fuelle de la piel que no apunta a su diana o no trae boquilla se declara", function()
			local a = arena("Tejado", origin)
			local tpl = template({ noWave = true })
			local cA = StadiumDefinition.cannons("Tejado")[1]
			local nodo = Instance.new("Model")
			nodo.Name = "Fuelle_A"
			-- Sin girar: su frente mira a −Z del mundo, no a la diagonal del cañón; y no trae Boquilla.
			nodo.PrimaryPart = part(nodo, "Zocalo", V3.new(5, 1, 5), V3.new(cA.origin.x, 0.5, cA.origin.z))
			nodo.Parent = tpl:FindFirstChild("Animados")
			local m = SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			SkinMount.standIns(m, "Tejado", tejadoData(), deps)
			expect(table.find(m.stats.warnings, "eje_fuelle:Fuelle_A") ~= nil).toBeTruthy()
			expect(table.find(m.stats.warnings, "nodo_sin_senal:Fuelle_A") ~= nil).toBeTruthy()
		end)

		it("Playa: una ola por banda; la que falta lleva maqueta y la que no trae franja de aviso la recibe", function()
			local a = arena("Playa", origin)
			local tpl = template()
			tpl.Animados:FindFirstChild("Ola_Sur"):Destroy()
			tpl.Animados.Ola_Norte:FindFirstChild("Espuma"):Destroy() -- la cresta sola no avisa
			local m = SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			SkinMount.standIns(m, "Playa", { bandWidth = 8 }, deps)
			expect(table.find(m.stats.warnings, "falta_nodo:Ola_Sur") ~= nil).toBeTruthy()
			expect(table.find(m.stats.warnings, "nodo_sin_senal:Ola_Norte") ~= nil).toBeTruthy()
			local norte, sur, aviso = 0, 0, nil
			for _, n in m.nodes.Ola do
				if n.id == "Norte" then
					norte += 1
					aviso = if n.standIn then n else aviso
				else
					sur += 1
					expect(n.standIn).toBe(true)
				end
			end
			expect(norte).toBe(2) -- la cresta de la piel y la franja de aviso añadida
			expect(sur).toBe(1)
			expect(aviso.inst.Name).toBe("Ola_Norte_Aviso")
			expect(#aviso.parts).toBe(1) -- solo la franja: la cresta ya la trae la piel
		end)

		it(
			"la maqueta de la ola: franja en el suelo de la banda y cordón de la cresta sobre la pared del perímetro",
			function()
				local a = arena("Playa", origin)
				local m = SkinMount.standIns(
					SkinMount.mount(a, nil, CF.new(origin), base, {}, deps),
					"Playa",
					{ bandWidth = 8 },
					deps
				)
				for _, n in m.nodes.Ola do
					local sgn = if n.id == "Norte" then -1 else 1
					for _, e in n.parts do
						local c = e.part.CFrame.Position
						if e.part.Name == "Espuma" then
							expect(near(c.Z - -900, sgn * 28)).toBeTruthy() -- centro de la banda
							expect(c.Y < 0.2).toBeTruthy()
						else
							expect(near(c.Z - -900, sgn * (32 + 0.75))).toBeTruthy() -- sobre la pared (1,5 de grosor)
							expect(c.Y > Config.Field.WallHeight).toBeTruthy() -- por encima de los 6 studs de pared
						end
					end
				end
				-- Movimiento reducido: la franja se pinta del color oscuro; al volver, recupera el suyo.
				local n = m.nodes.Ola[1]
				SkinMount.applyOla(n, 0, P.Static.warnOpacity, P.Static.color)
				expect(near(n.parts[1].part.Color.R, P.Static.color.R, 0.01)).toBeTruthy()
				expect(n.parts[1].part.CFrame.Position.Y < 0.2).toBeTruthy() -- no se ha movido
				SkinMount.applyOla(n, 0, 0)
				expect(near(n.parts[1].part.Color.R, P.Ola.foam.R, 0.01)).toBeTruthy()
			end
		)

		it("una pieza que solo invade al vecino al repetirse en una cancha grande tampoco se monta", function()
			local a = arena("Playa", origin)
			local tpl = template()
			part(tpl:FindFirstChild("Gradas"), "Torreta", V3.new(4, 10, 4), V3.new(-150, 5, 0)) -- fondo: cabe en la base…
			local m1 = SkinMount.mount(a, tpl, CF.new(origin), base, {}, deps)
			expect(#named(m1.folder, "Torreta")).toBe(1)
			-- … pero en Amplio se va a x = −262, más allá de la mitad de la separación entre estadios.
			local m2 = SkinMount.mount(a, tpl, CF.new(origin), SS.layout(336, 192, Config), {}, deps)
			expect(#named(m2.folder, "Torreta")).toBe(0)
			expect(table.find(m2.stats.warnings, "invade_vecina:Torreta") ~= nil).toBeTruthy()
		end)

		it("una cancha que no es múltiplo de la plantilla se declara", function()
			local a = arena("Playa", origin)
			local m = SkinMount.mount(a, template(), CF.new(origin), SS.layout(300, 64, Config), {}, deps)
			expect(table.find(m.stats.warnings, "sectores_ajustados") ~= nil).toBeTruthy()
		end)
	end)

	describe("Estadios [U-17] · controlador del presentador (sin servicios)", function()
		local origin = V3.new(3000, 0, 0)
		local mundo = Instance.new("Folder")
		mundo.Name = "Workspace"

		local function nuevo(opts)
			opts = opts or {}
			local st = { now = 0, buscadas = 0 }
			local ctl = SkinController.new({
				Config = Config,
				StadiumSkin = SS,
				SkinMount = SkinMount,
				StadiumDefinition = StadiumDefinition,
				Registry = Registry,
				findTemplate = function(_sede)
					st.buscadas += 1
					return opts.template
				end,
				now = function()
					return st.now
				end,
			})
			return ctl, st
		end
		local function arenaEn(sede: string, at)
			local a = arena(sede, at)
			a:SetAttribute("Origin", at)
			a:SetAttribute("FieldLength", 112)
			a:SetAttribute("FieldWidth", 64)
			a.Parent = mundo
			return a
		end
		local ON = { on = true, low = false }

		it("refresh es idempotente y el interruptor apagado deja el estadio como estaba", function()
			local ctl = nuevo({ template = template() })
			local a = arenaEn("Playa", origin)
			expect(ctl:refresh(a, "M1", ON)).toBe(true)
			local piel = child(a, "Deco", "Piel")
			expect(piel ~= nil).toBeTruthy()
			expect(ctl:refresh(a, "M1", ON)).toBe(false) -- nada que cambiar
			expect(child(a, "Deco", "Piel")).toBe(piel) -- la misma piel: no se ha vuelto a montar
			expect(#named(a.Deco, S.Folder)).toBe(1)
			expect(piel:GetAttribute("Fuente")).toBe("malla")
			expect(piel:GetAttribute("Sede")).toBe("Playa")
			expect(piel:GetAttribute("TriangulosDeclarados")).toBe(36679)
			expect(piel:GetAttribute("Cancha")).toBe("112 x 64")
			expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(1)
			-- Apagar: se desmonta y se restaura todo.
			expect(ctl:refresh(a, "M1", { on = false, low = false })).toBe(true)
			expect(child(a, "Deco", "Piel")).toBe(nil)
			expect(ctl:describe()).toBe(nil)
			for _, d in a:GetDescendants() do
				if d:IsA("BasePart") then
					expect(d.LocalTransparencyModifier).toBe(0)
				end
			end
			-- Sin partido tampoco hay nada.
			expect(ctl:refresh(nil, "", ON)).toBe(false)
		end)

		it("sin plantilla queda el estadio nativo con las maquetas del ambiente", function()
			local ctl = nuevo()
			local a = arenaEn("Playa", origin)
			ctl:refresh(a, "M1", ON)
			local piel = child(a, "Deco", "Piel")
			expect(piel:GetAttribute("Fuente")).toBe("maqueta")
			expect(piel:GetAttribute("TriangulosDeclarados")).toBe(0)
			expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(0)
			expect(child(piel, "Animados", "Ola_Norte") ~= nil).toBeTruthy()
			-- Una sede sin piel (estadios del modo arcade) no monta nada.
			local luna = arenaEn("Luna", origin + V3.new(0, 0, 900))
			local c2 = nuevo()
			expect(c2:refresh(luna, "M2", ON)).toBe(false)
			expect(child(luna, "Deco", "Piel")).toBe(nil)
		end)

		it("cambio de arena y de calidad: se desmonta la anterior y no queda nada suyo", function()
			local ctl = nuevo({ template = template() })
			local a = arenaEn("Playa", origin)
			local b = arenaEn("Playa", origin + V3.new(420, 0, 0))
			ctl:refresh(a, "M1", ON)
			ctl:refresh(b, "M2", ON)
			expect(child(a, "Deco", "Piel")).toBe(nil)
			expect(a:FindFirstChild("CampoBase").LocalTransparencyModifier).toBe(0)
			expect(child(b, "Deco", "Piel") ~= nil).toBeTruthy()
			expect(ctl:describe().matchId).toBe("M2")
			expect(child(b, "Deco", "Piel", "Telon") ~= nil).toBeTruthy()
			-- El jugador elige calidad Baja: se vuelve a montar sin el telón.
			expect(ctl:refresh(b, "M2", { on = true, low = true })).toBe(true)
			expect(child(b, "Deco", "Piel", "Telon")).toBe(nil)
			expect(child(b, "Deco", "Piel", "Animados") ~= nil).toBeTruthy()
		end)

		it("si montar falla, el estadio queda nativo, el fallo se recuerda y no se reintenta en bucle", function()
			local ctl, st = nuevo({ template = { rota = true } }) -- no es una Instance: clonar fallará
			local a = arenaEn("Playa", origin)
			expect(ctl:refresh(a, "M1", ON)).toBe(false)
			expect(ctl:describe()).toBe(nil)
			expect(type(ctl.lastError)).toBe("string")
			expect(type(a:GetAttribute("PielError"))).toBe("string") -- rastro en la arena para verlo en Studio
			expect(child(a, "Deco", "Piel")).toBe(nil)
			for _, d in a:GetDescendants() do
				if d:IsA("BasePart") then
					expect(d.LocalTransparencyModifier).toBe(0)
				end
			end
			local n = st.buscadas
			ctl:refresh(a, "M1", ON)
			ctl:refresh(a, "M1", ON)
			expect(st.buscadas).toBe(n) -- el bucle de medio segundo no vuelve a intentarlo
			expect(ctl:step(false)).toBe(false)
		end)

		it("solo cuentan los avisos del partido de la arena montada", function()
			local ctl, st = nuevo()
			local a = arenaEn("Playa", origin)
			ctl:refresh(a, "M1", ON)
			st.now = 100
			expect(ctl:event("hazardWarn", { kind = "Ola", inSeconds = 3, at = 100 }, "M9")).toBe(false) -- otro partido
			expect(ctl:event("goal", { kind = "Ola" }, "M1")).toBe(false)
			expect(ctl:event("hazardWarn", { kind = "Hielo", at = 100 }, "M1")).toBe(false) -- el hielo es fijo
			st.now = 101.5
			ctl:step(false)
			local espuma = child(a, "Deco", "Piel", "Animados", "Ola_Norte", "Espuma")
			expect(espuma.Transparency).toBe(1) -- nada: el aviso era de otro partido
			expect(ctl:event("hazardWarn", { kind = "Ola", inSeconds = 3, at = 100 }, "M1")).toBe(true)
			ctl:step(false)
			expect(espuma.Transparency < 1).toBeTruthy() -- ahora sí asoma la espuma
		end)

		it("aviso → disparo → reposo con la hora del servidor, en las dos bandas a la vez", function()
			local ctl, st = nuevo()
			local a = arenaEn("Playa", origin)
			ctl:refresh(a, "M1", ON)
			local norte = child(a, "Deco", "Piel", "Animados", "Ola_Norte", "EspumaCordon")
			local sur = child(a, "Deco", "Piel", "Animados", "Ola_Sur", "EspumaCordon")
			local y0 = norte.CFrame.Position.Y
			ctl:event("hazardWarn", { kind = "Ola", inSeconds = 3, at = 100 }, "M1")
			ctl:event("hazard", { kind = "Ola", at = 103 }, "M1")
			local top = 0
			for i = 0, 70 do
				st.now = 99 + i * 0.1
				expect(ctl:step(false)).toBe(true)
				expect(near(norte.CFrame.Position.Y, sur.CFrame.Position.Y, 1e-4)).toBeTruthy()
				top = math.max(top, norte.CFrame.Position.Y - y0)
			end
			expect(near(top, P.Ola.crest, 0.01)).toBeTruthy()
			expect(near(norte.CFrame.Position.Y, y0, 1e-4)).toBeTruthy()
			expect(norte.Transparency).toBe(1)
		end)

		it("movimiento reducido: nada se mueve y la franja contrasta; el aviso sin disparo caduca solo", function()
			local ctl, st = nuevo()
			local a = arenaEn("Playa", origin)
			ctl:refresh(a, "M1", ON)
			local cordon = child(a, "Deco", "Piel", "Animados", "Ola_Norte", "EspumaCordon")
			local franja = child(a, "Deco", "Piel", "Animados", "Ola_Norte", "Espuma")
			local y0 = cordon.CFrame.Position.Y
			ctl:event("hazardWarn", { kind = "Ola", inSeconds = 3, at = 100 }, "M1")
			st.now = 101
			ctl:step(true)
			expect(near(cordon.CFrame.Position.Y, y0, 1e-5)).toBeTruthy()
			expect(near(franja.Color.R, P.Static.color.R, 0.01)).toBeTruthy()
			expect(franja.Transparency < 0.3).toBeTruthy()
			-- El servidor no dispara (LiveOps apagó la ola): la señal se retira sola.
			st.now = 100 + 3 + P.ExpireGrace + P.FadeOut + 0.1
			ctl:step(true)
			expect(franja.Transparency).toBe(1)
			expect(near(franja.Color.R, P.Ola.foam.R, 0.01)).toBeTruthy()
		end)

		it("quien entra tarde lee las marcas de la arena y cae en la misma pose", function()
			local a = arenaEn("Tejado", origin)
			a:SetAttribute("HzKind", "Canon")
			a:SetAttribute("HzWarnAt", 500)
			a:SetAttribute("HzWarnFor", 2)
			local ctl, st = nuevo()
			st.now = 501.9
			ctl:refresh(a, "M7", ON)
			ctl:step(false)
			local function largo(nombre: string): number
				local z = 0
				for _, d in child(a, "Deco", "Piel", "Animados", nombre):GetChildren() do
					if string.sub(d.Name, 1, 7) == "Pliegue" then
						z += d.Size.Z
					end
				end
				return z
			end
			local reposo = 3 * ((P.Fuelle.size - 0.8) / 3 - 0.1)
			expect(largo("Fuelle_A") < reposo * 0.82).toBeTruthy() -- ya comprimido
			expect(near(largo("Fuelle_A"), largo("Fuelle_B"), 1e-4)).toBeTruthy() -- los dos igual
			ctl:event("hazard", { kind = "Canon", at = 502 }, "M7")
			st.now = 502 + P.Fuelle.expandTime
			ctl:step(false)
			expect(near(largo("Fuelle_A") / reposo, P.Fuelle.expand, 0.01)).toBeTruthy()
		end)

		it(
			"el servidor destruye la arena durante un aviso: no queda nada vivo y la siguiente se abre limpia",
			function()
				local ctl, st = nuevo()
				local a = arenaEn("Playa", origin)
				ctl:refresh(a, "M1", ON)
				ctl:event("hazardWarn", { kind = "Ola", inSeconds = 3, at = 100 }, "M1")
				st.now = 101
				expect(ctl:step(false)).toBe(true)
				a.Parent = nil -- Match:close → ArenaBuilder.destroy
				expect(ctl:step(false)).toBe(false)
				expect(ctl:describe()).toBe(nil)
				local b = arenaEn("Playa", origin + V3.new(420, 0, 0))
				ctl:refresh(b, "M2", ON)
				st.now = 101.2
				ctl:step(false)
				-- El aviso de la arena anterior no se hereda.
				expect(child(b, "Deco", "Piel", "Animados", "Ola_Norte", "Espuma").Transparency).toBe(1)
			end
		)

		it("una pieza nativa que llega tarde pasa por el controlador", function()
			local ctl = nuevo({ template = template() })
			local a = arenaEn("Playa", origin)
			ctl:refresh(a, "M1", ON)
			local tarde = part(a.Grabbables, "Larguero", V3.new(1, 1, 42), origin + V3.new(-56, 21.5, 0))
			ctl:nativeAdded(tarde)
			expect(tarde.LocalTransparencyModifier).toBe(1)
			ctl:unmount()
			expect(tarde.LocalTransparencyModifier).toBe(0)
			ctl:nativeAdded(tarde) -- sin nada montado no hace nada
			expect(tarde.LocalTransparencyModifier).toBe(0)
		end)
	end)
end
