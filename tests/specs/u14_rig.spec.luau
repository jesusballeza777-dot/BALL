-- [U-14] RagdollVisual sobre un rig simulado (sin Studio): el módulo real del cliente, cargado con servicios de
-- mentira, moviendo los Motor6D de un Blandito de tablas con la geometría de BlanditoRig. Comprueba lo que el
-- encargo pide de punta a punta: una fuente por articulación, pie de apoyo sin patinar, palmas al contacto, pase
-- en dos tiempos con las marcas del servidor (PassCharge y ActAt), ceder al ragdoll y recuperar desde la pose
-- visible. No sustituye a la prueba en Studio con dos clientes (réplica, latencia y física real).
local fs = require("@lune/fs")
local luau = require("@lune/luau")

return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/AnimationRules")
	local Rig = H.shared("BlanditoRig")
	local GA = H.client("RagdollVisual/GameplayAnimations")
	local Animations = H.client("RagdollVisual/Animations")
	local CFrame, Vector3 = H.roblox.CFrame, H.roblox.Vector3
	GA.configure(Config, AR, Rig)

	-- ── Mundo de mentira ────────────────────────────────────────────────────────────────────────────────
	local clock, serverNow = 100, 5000
	local step = nil
	local function kind(class: string)
		return function(_, c)
			return c == class or (class == "Part" and c == "BasePart")
		end
	end
	local partMeta = {
		__index = function(self, k)
			if k == "Position" then
				return rawget(self, "CFrame").Position
			end
			return nil
		end,
	}
	local function newPart(name: string, cf)
		return setmetatable({
			Name = name,
			CFrame = cf,
			Size = Vector3.new(1, 1, 1),
			AssemblyLinearVelocity = Vector3.zero,
			IsA = kind("Part"),
			FindFirstChild = function()
				return nil
			end,
		}, partMeta)
	end
	local ball = newPart("Ball", CFrame.new(0, 50, 0))
	ball.Size = Vector3.one * Config.Ball.Diameter
	local ballAttrs = { Holder = 0 }
	function ball:GetAttribute(k)
		return ballAttrs[k]
	end
	local matchState = "EnJuego"
	local matchFolder = {
		GetAttribute = function(_, k)
			return if k == "State" then matchState else nil
		end,
		FindFirstChild = function(_, name)
			return if name == "Ball" then { Value = ball } else nil
		end,
	}

	local function newBlandito()
		local attrs =
			{ BodyState = "Erguido", HandL = "Libre", HandR = "Libre", Carry = "", Cosmetics = "", MatchId = "m1" }
		local children = {}
		local rootY = Rig.Parts.HumanoidRootPart.pos.Y
		for name, def in Rig.Parts do
			children[name] = newPart(name, CFrame.new(def.pos))
		end
		local motors = {}
		for _, j in Rig.Joints do
			local m = {
				Name = j[1],
				IsA = kind("Motor6D"),
				Part0 = children[j[2]],
				Part1 = children[j[3]],
				C0 = CFrame.new(j[4] - Rig.Parts[j[2]].pos),
				C1 = CFrame.new(j[4] - Rig.Parts[j[3]].pos),
				Transform = CFrame.identity,
				writes = 0,
			}
			motors[j[1]] = m
			children[j[1]] = setmetatable({}, {
				__index = m,
				__newindex = function(_, k, v)
					if k == "Transform" then
						m.writes += 1
					end
					m[k] = v
				end,
			})
		end
		for _, key in { "L", "R" } do
			children["Hand" .. key .. "Target"] = { Value = nil, IsA = kind("ObjectValue") }
		end
		local model = {
			attrs = attrs,
			motors = motors,
			parts = children,
			PrimaryPart = children.HumanoidRootPart,
			AncestryChanged = { Connect = function() end },
			IsA = kind("Model"),
		}
		function model:GetAttribute(k)
			return attrs[k]
		end
		function model:FindFirstChild(name)
			return children[name]
		end
		function model:IsDescendantOf()
			return true
		end
		-- Pose escrita en los Motor6D y partes donde las dibuja el motor (FK), como hace Roblox tras el RenderStep.
		function model:pose()
			local pose = {}
			for name, m in motors do
				pose[name] = m.Transform
			end
			return pose
		end
		function model:place(rootCF, velocity)
			children.HumanoidRootPart.CFrame = rootCF
			children.HumanoidRootPart.AssemblyLinearVelocity = velocity or Vector3.zero
		end
		function model:rootCF()
			return children.HumanoidRootPart.CFrame
		end
		model:place(CFrame.new(0, rootY, 0))
		return model
	end

	local actors = {}
	local State = {
		Config = Config,
		settings = { calidad = "Alta" },
		Shared = {
			BlanditoRig = Rig,
			Logic = {
				CosmeticRules = H.shared("Logic/CosmeticRules"),
				AnimationRules = AR,
				FeedbackRules = H.shared("Logic/FeedbackRules"),
			},
		},
		MatchEvent = { Connect = function() end },
		matchFolder = function()
			return matchFolder
		end,
		actorsFolder = function()
			return {
				GetChildren = function()
					return actors
				end,
			}
		end,
		matchId = function()
			return "m1"
		end,
	}
	local services = {
		RunService = {
			BindToRenderStep = function(_, _name, _priority, fn)
				step = fn
			end,
		},
		UserInputService = { TouchEnabled = false },
		Workspace = {
			CurrentCamera = { CFrame = CFrame.new(0, 10, 30) },
			GetServerTimeNow = function()
				return serverNow
			end,
		},
	}
	local source = fs.readFile("src/StarterPlayerScripts/RagdollVisual/RagdollVisual.luau")
	local env = setmetatable({
		script = { Parent = { Animations = Animations, GameplayAnimations = GA } },
		require = function(m)
			return m
		end,
		game = {
			GetService = function(_, name)
				return services[name]
			end,
		},
		Enum = { RenderPriority = { Character = { Value = 300 } } },
		os = {
			clock = function()
				return clock
			end,
		},
		task = {
			spawn = function(f)
				coroutine.resume(coroutine.create(f))
			end,
			wait = coroutine.yield,
			delay = function() end,
		},
		CFrame = CFrame,
		Vector3 = Vector3,
	}, { __index = _G })
	local RagdollVisual = luau.load(source, { debugName = "RagdollVisual", environment = env })()
	RagdollVisual.init(State)

	local model = newBlandito()
	table.insert(actors, model)
	RagdollVisual.start()
	local DT = 1 / 60
	local function frame(n: number?, each: (() -> ())?)
		for _ = 1, n or 1 do
			clock += DT
			serverNow += DT
			step(DT)
			if each then
				each()
			end
		end
	end
	local function finite(pose)
		for _, cf in pose do
			local x, y, z = cf:ToEulerAnglesXYZ()
			local p = cf.Position
			for _, n in { x, y, z, p.X, p.Y, p.Z } do
				if n ~= n or math.abs(n) > 1e4 then
					return false
				end
			end
		end
		return true
	end
	local function sources()
		return RagdollVisual.sources(model)
	end
	-- Corre hacia −Z (el frente del rig) a `speed`.
	local runZ = 0
	local function run(speed: number, n: number, each: (() -> ())?)
		for _ = 1, n do
			runZ -= speed * DT
			model:place(CFrame.new(0, Rig.Parts.HumanoidRootPart.pos.Y, runZ), Vector3.new(0, 0, -speed))
			frame(1, each)
		end
	end
	local R = Config.Ball.Diameter / 2
	local HUG = CFrame.new(0, (R + 0.35) - Rig.Parts.HumanoidRootPart.pos.Y, -(0.8 + R)) -- como Physics/Ball
	local function carry(on: boolean)
		for _, key in { "L", "R" } do
			model.attrs["Hand" .. key] = if on then "Sujetando" else "Libre"
			model.attrs["Hand" .. key .. "Kind"] = if on then "Balon" else "Libre"
			model.parts["Hand" .. key .. "Target"].Value = if on then ball else nil
		end
		model.attrs.Carry = if on then "Both" else ""
		ballAttrs.Holder = if on then 1 else 0
	end
	local function weld()
		ball.CFrame = model:rootCF() * HUG -- el servidor lleva el balón soldado a la raíz
	end

	describe("[U-14] RagdollVisual con un rig simulado: una fuente por articulación", function()
		it("es el único que escribe: cada Motor6D recibe exactamente un giro por cuadro", function()
			frame(3)
			for _, m in model.motors do
				m.writes = 0
			end
			frame(10)
			for name, m in model.motors do
				if m.writes ~= 10 then
					error(name .. " recibió " .. m.writes .. " escrituras en 10 cuadros")
				end
			end
			expect(finite(model:pose())).toBeTruthy()
		end)
		it("carrera: piernas de la zancada, pie de apoyo sin patinar y la raíz física intacta", function()
			run(Config.Body.RunSpeed, 45) -- arranca y entra la mezcla de A-03
			local rest = Rig.Joints[12][4].Y - Rig.Parts.HumanoidRootPart.pos.Y
			local track = { Left = {}, Right = {} }
			run(Config.Body.RunSpeed, 120, function()
				local pose = model:pose()
				for _, side in { "Left", "Right" } do
					local a = GA.anklePosition(side, pose)
					table.insert(track[side], { z = (model:rootCF() * a).Z, down = math.abs(a.Y - rest) < 1e-4 })
				end
			end)
			-- Pie de apoyo: en el suelo en este cuadro, el anterior y el siguiente (el cuadro en que pisa o despega
			-- va a caballo entre vuelo y apoyo y no cuenta).
			local worst, contacts = 0, 0
			for _, list in track do
				for i = 2, #list - 1 do
					if list[i - 1].down and list[i].down and list[i + 1].down then
						worst = math.max(worst, math.abs(list[i].z - list[i - 1].z) / DT) -- studs/s respecto al suelo
						contacts += 1
					end
				end
			end
			expect(contacts).toBeAtLeast(20)
			expect(worst).toBeAtMost(0.05) -- frente a 16 studs/s de carrera
			local src = sources()
			for _, joint in { "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" } do
				expect(src[joint]).toBe("Zancada")
			end
			expect(src.Root).toBe("Locomocion")
			expect(src.Waist).toBe("Locomocion")
			expect(model:rootCF().Position.Y).toBeNear(Rig.Parts.HumanoidRootPart.pos.Y, 1e-6) -- nadie mueve la raíz
			expect(finite(model:pose())).toBeTruthy()
		end)
		it("carrera: la cabeza llega después (retraso > 0 y acotado) y vuelve al frenar", function()
			local max = Config.Animation.HeadLag.Max
			local function neckBack()
				-- Giro del cuello hacia atrás respecto a lo que pide el clip: lo que añade el muelle.
				local up = model:pose().Neck.UpVector
				return math.atan2(up.Z, up.Y)
			end
			frame(90) -- parado: la cabeza se asienta
			local still = neckBack()
			local peak, tPeak = -math.huge, 0
			for i = 1, 40 do
				local speed = math.min(Config.Body.RunSpeed, Config.Body.RunSpeed * (i * DT) / Config.Body.AccelTime)
				run(speed, 1)
				local b = neckBack() - still
				if b > peak then
					peak, tPeak = b, i * DT
				end
			end
			expect(peak).toBeAtLeast(0.04) -- se queda atrás al arrancar
			expect(peak).toBeAtMost(max * 1.35 + 0.1) -- acotado (el clip añade su compensación del torso)
			expect(tPeak).toBeAtLeast(0.05) -- y llega tarde, no a la vez que el cuerpo
			expect(tPeak).toBeAtMost(0.6)
			-- Gama baja: el movimiento secundario (muelles del cuello y del lastre) se apaga.
			frame(120)
			State.settings.calidad = "Baja"
			frame(60)
			local quiet = neckBack()
			local low = 0
			for i = 1, 40 do
				local speed = math.min(Config.Body.RunSpeed, Config.Body.RunSpeed * (i * DT) / Config.Body.AccelTime)
				run(speed, 1)
				if i <= 6 then -- antes de que entre el clip de carrera (que inclina el torso por su cuenta)
					low = math.max(low, math.abs(neckBack() - quiet))
				end
			end
			expect(low).toBeAtMost(0.02)
			State.settings.calidad = "Alta"
			frame(60)
		end)
		it("recepción: las dos palmas quedan en el contacto del balón mientras corre", function()
			carry(true)
			local worst = 0
			local n = 0
			for i = 1, 90 do
				runZ -= Config.Body.RunSpeed * DT
				model:place(
					CFrame.new(0, Rig.Parts.HumanoidRootPart.pos.Y, runZ),
					Vector3.new(0, 0, -Config.Body.RunSpeed)
				)
				weld()
				frame(1)
				if i > 12 then -- pasada la mezcla de entrada (Grip.Blend)
					local pose = model:pose()
					local center = model:rootCF():PointToObjectSpace(ball.Position)
					for _, side in { "Left", "Right" } do
						local hand = GA.handPosition(side, pose)
						-- El contacto se calcula con el Root y la cintura que hay escritos este cuadro.
						local point = GA.gripPoint(side, center, R, pose)
						worst = math.max(worst, (hand - point).Magnitude)
						expect((hand - center).Magnitude).toBeNear(R + Config.Animation.Grip.Palm, 5e-3)
						n += 1
					end
				end
			end
			expect(n).toBe(156)
			expect(worst).toBeAtMost(5e-3) -- studs, corriendo a 16 studs/s
			local src = sources()
			for _, joint in { "LeftShoulder", "LeftElbow", "RightShoulder", "RightElbow" } do
				expect(src[joint]).toBe("Agarre")
			end
			expect(src.Waist).toBe("Manos") -- el abrazo encorva la espalda; las piernas siguen en la zancada
			expect(src.LeftKnee).toBe("Zancada")
		end)
		it("recepción: la mano que busca se presenta al balón que llega antes del contacto", function()
			carry(false)
			model:place(CFrame.new(0, Rig.Parts.HumanoidRootPart.pos.Y, runZ), Vector3.zero)
			ball.CFrame = model:rootCF() * CFrame.new(0, 2, -60) -- lejos: la mano solo se tiende
			model.attrs.HandL, model.attrs.HandR = "Buscando", "Buscando"
			frame(20)
			expect(sources().RightShoulder).toBe("Manos")
			local before = (model:rootCF() * GA.handPosition("Right", model:pose()) - ball.Position).Magnitude
			ball.CFrame = model:rootCF() * CFrame.new(0, 2.2, -(R + 2.4)) -- a punto de llegar
			frame(20)
			expect(sources().RightShoulder).toBe("Agarre")
			expect(sources().LeftElbow).toBe("Agarre")
			local hand = model:rootCF() * GA.handPosition("Right", model:pose())
			expect((hand - ball.Position).Magnitude < before).toBeTruthy()
			expect((hand - ball.Position).Magnitude).toBeAtMost(R + Config.Animation.Grip.Palm + 1.2) -- casi tocando
			carry(true)
			weld()
			frame(12, weld)
			expect(sources().RightShoulder).toBe("Agarre") -- al cerrar el agarre no cambia de fuente: sin salto
		end)
		it("lanzamiento: el torso gira con la carga, ActAt marca la suelta y el codo acaba el arco", function()
			local function yaw()
				return select(2, model:pose().Waist:ToEulerAnglesYXZ())
			end
			local function elbow()
				return select(1, model:pose().RightElbow:ToEulerAnglesXYZ())
			end
			model:place(CFrame.new(0, Rig.Parts.HumanoidRootPart.pos.Y, runZ), Vector3.zero)
			weld()
			frame(40) -- se para con el balón abrazado
			local rest = yaw()
			model.attrs.PassCharge = serverNow -- el servidor sella el inicio de la carga
			frame(24, weld)
			local coiled = yaw()
			expect(coiled - rest).toBeAtMost(-0.3) -- torso girado hacia atrás ANTES de soltar
			expect(sources().Waist).toBe("Lanzar")
			expect(sources().RightShoulder).toBe("Agarre") -- y las palmas siguen en el balón
			-- Suelta: manos libres, balón fuera, PassCharge = 0 y Act/ActAt = instante de liberación.
			carry(false)
			ball.CFrame = CFrame.new(0, 80, 0)
			model.attrs.PassCharge = 0
			model.attrs.Act, model.attrs.ActAt = "Pase", serverNow
			local yawAt, elbowAt = {}, {}
			for i = 1, 30 do
				frame(1)
				yawAt[i], elbowAt[i] = yaw(), elbow()
				if i == 6 then
					expect(sources().Waist).toBe("Lanzar")
				end
			end
			expect(yawAt[4] - coiled).toBeAtLeast(0.35) -- a los 4 cuadros el torso ya ha girado hacia delante
			local torsoDone, elbowDone = nil, nil
			for i = 1, 30 do
				if not torsoDone and yawAt[i] >= yawAt[9] - 0.05 then
					torsoDone = i
				end
				if not elbowDone and math.abs(elbowAt[i] - elbowAt[14]) < 0.08 then
					elbowDone = i
				end
			end
			expect(elbowAt[3]).toBeAtLeast(0.6) -- el codo sigue armado cuando el torso ya gira
			expect(torsoDone < elbowDone).toBeTruthy() -- el codo completa el arco después que el torso
			expect(math.abs(elbowAt[14])).toBeAtMost(0.3) -- y acaba estirado
			frame(40)
			expect(sources().Waist ~= "Lanzar").toBeTruthy() -- el pase termina y devuelve la articulación
			expect(finite(model:pose())).toBeTruthy()
		end)
		it("un golpe se suma sin borrar la acción en curso, y un gesto tiene una sola fuente", function()
			model.attrs.Act, model.attrs.ActAt = "Empujon", serverNow
			frame(2)
			model.attrs.Act, model.attrs.ActAt = "GolpeLeve", serverNow
			frame(2)
			expect(sources().LeftShoulder).toBe("Accion") -- A-21 sigue; A-28 es aditiva
			frame(60)
			model.attrs.Gesture, model.attrs.GestureAt = "Saludo", serverNow -- tiene animación de catálogo
			frame(6)
			expect(sources().RightShoulder).toBe("Catalogo")
			frame(80)
			model.attrs.Gesture, model.attrs.GestureAt = "Atras", serverNow -- no la tiene: clip A-33
			frame(6)
			expect(sources().RightShoulder).toBe("Gesto")
			-- En juego activo el gesto cede si usa una mano.
			model.attrs.HandR = "Buscando"
			frame(2)
			expect(sources().RightShoulder).toBe("Manos")
			model.attrs.HandR = "Libre"
			frame(60)
		end)
	end)

	describe("[U-14] RagdollVisual con un rig simulado: caída y recuperación", function()
		local rig = GA.rig()
		local lying = CFrame.new(3, 0.75, runZ) * CFrame.Angles(math.rad(-84), 0.3, 0.1)
		local visible = { -- lo que dejan las rótulas del servidor
			Waist = CFrame.Angles(0.3, 0.2, -0.25),
			Neck = CFrame.Angles(-0.4, 0.5, 0.1),
			LeftShoulder = CFrame.Angles(1.9, 0.2, -1.1),
			RightShoulder = CFrame.Angles(-0.6, 0, 1.3),
			LeftHip = CFrame.Angles(0.5, 0.1, -0.3),
			RightHip = CFrame.Angles(-0.4, 0, 0.5),
		}
		-- Coloca las partes como las deja la física con la raíz tumbada.
		local function ragdoll()
			model:place(lying, Vector3.zero)
			local pose = model:pose()
			for name, cf in visible do
				pose[name] = cf
			end
			pose.Root = CFrame.identity
			for _, j in Rig.Joints do
				local frameCF = lying * GA.jointFrame(j[1], pose)
				model.parts[j[3]].CFrame = frameCF * (pose[j[1]] or CFrame.identity) * rig.c1[j[1]]:Inverse()
			end
		end
		local function drawnCore()
			local m = model.motors.Root
			return model:rootCF() * m.C0 * m.Transform * m.C1:Inverse()
		end
		it("al caer cede al ragdoll: no escribe las articulaciones con rótula y suelta el resto", function()
			frame(5)
			model.attrs.BodyState = "Caido"
			ragdoll()
			for _, m in model.motors do
				m.writes = 0
			end
			frame(30, ragdoll)
			for name, m in model.motors do
				if AR.ragdollDriver(name, Config) == "Fisica" then
					expect(m.writes).toBe(0)
				else
					expect(m.writes).toBe(30)
				end
				expect(sources()[name]).toBe("Ragdoll")
			end
			-- Las que no tienen rótula cuelgan hacia el reposo (el Root visual vuelve a la raíz física).
			expect(model.motors.Root.Transform.Position.Magnitude).toBeAtMost(0.05)
			local kx = select(1, model.motors.LeftKnee.Transform:ToEulerAnglesXYZ())
			expect(math.abs(kx)).toBeAtMost(0.1)
		end)
		it("al recuperar mezcla desde la pose visible: ni el lastre ni las articulaciones saltan", function()
			local coreBefore = drawnCore()
			-- El servidor: rótulas fuera, raíz de pie, Levantándose y el sello de la acción.
			local upright = CFrame.new(3, Rig.Parts.HumanoidRootPart.pos.Y, runZ)
			model:place(upright, Vector3.zero)
			model.attrs.BodyState = "Levantandose"
			model.attrs.Act, model.attrs.ActAt = "LevantarseArriba", serverNow
			frame(1)
			local pose = model:pose()
			-- Primer cuadro: se dibuja lo mismo que se veía tumbado.
			expect((drawnCore().Position - coreBefore.Position).Magnitude).toBeAtMost(0.02)
			expect(drawnCore().UpVector:Dot(coreBefore.UpVector)).toBeAtLeast(0.999)
			for name, cf in visible do
				expect(pose[name].LookVector:Dot(cf.LookVector)).toBeAtLeast(0.999)
				expect(pose[name].UpVector:Dot(cf.UpVector)).toBeAtLeast(0.999)
			end
			expect(sources().Root).toBe("Accion") -- A-07 es la fuente única al levantarse
			expect(sources().LeftElbow).toBe("Reposo")
			-- Después: continuo cuadro a cuadro hasta quedar de pie.
			local prevCore, prev = drawnCore(), pose
			local worstMove, worstTurn = 0, 0
			local up = math.ceil(Config.Body.GetUpAnim / DT)
			for i = 1, 60 do
				if i == up then
					model.attrs.BodyState = "Erguido"
				end
				frame(1)
				local now = model:pose()
				worstMove = math.max(worstMove, (drawnCore().Position - prevCore.Position).Magnitude)
				for name, cf in now do
					if name ~= "Root" then
						local _, angle = prev[name]:ToObjectSpace(cf):ToAxisAngle()
						worstTurn = math.max(worstTurn, angle)
					end
				end
				prevCore, prev = drawnCore(), now
			end
			expect(worstMove).toBeAtMost(0.3) -- studs por cuadro: el lastre sube sin teletransporte
			expect(worstTurn).toBeAtMost(math.rad(30)) -- rad por cuadro en cualquier articulación
			expect((drawnCore().Position - (upright * rig.c0.Root * rig.c1.Root:Inverse()).Position).Magnitude).toBeAtMost(
				0.3
			)
			expect(finite(model:pose())).toBeTruthy()
		end)
	end)
end
