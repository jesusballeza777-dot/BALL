-- [U-14] «Anima un juguete con lastre» (Biblia Master Visual & 4D). Reglas puras de AnimationRules y la cinemática
-- de GameplayAnimations sobre el rig real (BlanditoRig): una única fuente de pose por articulación y estado, zancada
-- con apoyos, retraso de cabeza, lastre, recepción con las palmas al contacto, pase en dos tiempos y recuperación
-- desde la pose visible. Nada de esto necesita Studio; lo que sí lo necesita está en el informe B4D_animacion_lastre.
return function(H)
	local describe, it, expect = H.describe, H.it, H.expect
	local Config = H.shared("Config")
	local AR = H.shared("Logic/AnimationRules")
	local Rig = H.shared("BlanditoRig")
	local GA = H.client("RagdollVisual/GameplayAnimations")
	local CFrame, Vector3 = H.roblox.CFrame, H.roblox.Vector3
	GA.configure(Config, AR, Rig)

	local JOINTS = {}
	for _, j in Rig.Joints do
		table.insert(JOINTS, j[1])
	end
	local STATES = {
		"Erguido",
		"Tambaleo",
		"Caido",
		"Levantandose",
		"Aire",
		"Lanzado",
		"Agarrado",
		"Arrastrado",
		"Colgado",
		"Expulsado",
	}
	local ARMS = { "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist" }
	local LEGS = { "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }
	local function all(list, weight)
		local pose = {}
		for _, j in list do
			pose[j] = true
		end
		return { pose = pose, weight = weight or 1 }
	end
	-- Todas las fuentes queriendo escribir TODAS las articulaciones a la vez: el peor caso.
	local function everything()
		local layers = {}
		for _, name in Config.Animation.Sources.Order do
			layers[name] = all(JOINTS)
		end
		return layers
	end

	describe("[U-14] Una única fuente de pose por articulación y estado", function()
		it("con todas las fuentes compitiendo, cada articulación tiene exactamente una en cada estado", function()
			local S = Config.Animation.Sources
			for _, st in STATES do
				for _, joint in JOINTS do
					local stack = AR.poseStack(joint, st, everything(), Config)
					expect(#stack).toBe(1) -- todas pesan 1: la pila se corta en la primera
					local src = AR.poseSource(joint, st, everything(), Config)
					expect(src).toBe(stack[1])
					expect(src == "Ragdoll" or table.find(S.Order, src) ~= nil).toBeTruthy()
				end
			end
		end)
		it("al caer cede al ragdoll: la animación pesa 0 y ninguna fuente animada escribe", function()
			expect(AR.animationWeight("Caido", Config)).toBe(0)
			expect(AR.animationWeight("Erguido", Config)).toBe(1)
			expect(AR.animationWeight("Levantandose", Config)).toBe(1)
			local fisica, flojo = 0, 0
			for _, joint in JOINTS do
				expect(AR.poseSource(joint, "Caido", everything(), Config)).toBe("Ragdoll")
				if AR.ragdollDriver(joint, Config) == "Fisica" then
					fisica += 1
				else
					flojo += 1
				end
			end
			expect(fisica).toBe(#Config.Performance.RagdollJoints) -- 6 rótulas del servidor
			expect(flojo).toBe(#JOINTS - fisica)
		end)
		it("al levantarse el clip de levantarse es la fuente única (lo que no define queda en reposo)", function()
			local layers = everything()
			layers.Accion = { pose = { Root = true, Waist = true }, weight = 1 }
			expect(AR.poseSource("Root", "Levantandose", layers, Config)).toBe("Accion")
			expect(AR.poseSource("LeftKnee", "Levantandose", layers, Config)).toBe("Reposo")
			layers.Accion = nil -- sin clip, vuelve el orden normal
			expect(AR.poseSource("LeftKnee", "Levantandose", layers, Config) ~= "Reposo").toBeTruthy()
		end)
		it("recepción: los brazos que sujetan son de Agarre aunque haya acción, gesto o manos", function()
			local layers = { Locomocion = all(JOINTS), Manos = all(ARMS), Accion = all(JOINTS), Gesto = all(ARMS) }
			layers.Agarre = all(ARMS)
			for _, joint in ARMS do
				expect(AR.poseSource(joint, "Erguido", layers, Config)).toBe("Agarre")
			end
			expect(AR.poseSource("Waist", "Erguido", layers, Config)).toBe("Accion")
			-- Agarre no puede reclamar otra cosa que brazos, aunque lo pida.
			layers.Agarre = all(JOINTS)
			expect(AR.poseSource("LeftHip", "Erguido", layers, Config)).toBe("Accion")
			-- Solo una mano: el otro brazo sigue con su fuente.
			layers.Agarre = all({ "RightShoulder", "RightElbow", "RightWrist" })
			expect(AR.poseSource("RightElbow", "Erguido", layers, Config)).toBe("Agarre")
			expect(AR.poseSource("LeftElbow", "Erguido", layers, Config)).toBe("Accion")
		end)
		it("carrera: las piernas son de la zancada solo erguido y nunca por encima de una acción", function()
			local layers = { Locomocion = all(JOINTS), Zancada = all(LEGS) }
			for _, joint in LEGS do
				expect(AR.poseSource(joint, "Erguido", layers, Config)).toBe("Zancada")
				expect(AR.poseSource(joint, "Aire", layers, Config)).toBe("Locomocion")
				expect(AR.poseSource(joint, "Tambaleo", layers, Config)).toBe("Locomocion")
			end
			expect(AR.poseSource("Waist", "Erguido", layers, Config)).toBe("Locomocion")
			layers.Accion = all(LEGS) -- placaje, salto…
			expect(AR.poseSource("LeftHip", "Erguido", layers, Config)).toBe("Accion")
		end)
		it("catálogo y gestos solo de pie; la postura (catapulta, muralla) manda sobre agarre y lanzar", function()
			local layers = everything()
			expect(AR.poseSource("Neck", "Erguido", layers, Config)).toBe("Catalogo")
			expect(AR.poseSource("Neck", "Lanzado", layers, Config)).toBe("Postura")
			layers.Catalogo, layers.Postura = nil, nil
			expect(AR.poseSource("Waist", "Erguido", layers, Config)).toBe("Lanzar")
			expect(AR.poseSource("Waist", "Colgado", layers, Config)).toBe("Accion")
			layers.Lanzar, layers.Accion = nil, nil
			expect(AR.poseSource("Neck", "Aire", layers, Config)).toBe("Gesto")
			expect(AR.poseSource("Neck", "Tambaleo", layers, Config)).toBe("Manos")
		end)
		it("los pesos de entrada y salida solo apilan fuentes mientras la de arriba no pesa 1", function()
			local layers = { Locomocion = all(JOINTS), Accion = all(JOINTS, 0.4), Gesto = all(JOINTS, 0.5) }
			local stack = AR.poseStack("Waist", "Erguido", layers, Config)
			expect(table.concat(stack, ">")).toBe("Accion>Gesto>Locomocion")
			layers.Gesto.weight = 1
			expect(table.concat(AR.poseStack("Waist", "Erguido", layers, Config), ">")).toBe("Accion>Gesto")
			layers.Accion.weight = 0 -- una fuente sin peso no reclama nada
			expect(AR.poseSource("Waist", "Erguido", layers, Config)).toBe("Gesto")
			expect(AR.poseSource("Waist", "Erguido", {}, Config)).toBe("Reposo")
		end)
		it("las aditivas solo suman donde toca: nunca sobre el ragdoll ni sobre una fuente rígida", function()
			expect(AR.additiveAllowed("CabezaRetraso", "Neck", "Locomocion", Config)).toBeTruthy()
			expect(AR.additiveAllowed("CabezaRetraso", "Waist", "Locomocion", Config)).toBeFalsy()
			expect(AR.additiveAllowed("Lastre", "Root", "Accion", Config)).toBeTruthy()
			expect(AR.additiveAllowed("Lastre", "LeftHip", "Locomocion", Config)).toBeFalsy()
			expect(AR.additiveAllowed("Mirada", "Neck", "Gesto", Config)).toBeTruthy()
			expect(AR.additiveAllowed("Golpe", "Waist", "Locomocion", Config)).toBeTruthy()
			expect(AR.additiveAllowed("Pulso", "LeftShoulder", "Manos", Config)).toBeTruthy()
			expect(AR.additiveAllowed("Pulso", "LeftShoulder", "Agarre", Config)).toBeFalsy() -- la palma no se despega
			expect(AR.additiveAllowed("Golpe", "LeftHip", "Zancada", Config)).toBeFalsy() -- el pie no patina
			expect(AR.additiveAllowed("Golpe", "Waist", "Ragdoll", Config)).toBeFalsy()
			expect(AR.additiveAllowed("Inventada", "Neck", "Locomocion", Config)).toBeFalsy()
			expect(AR.soft("Agarre", Config)).toBeFalsy()
			expect(AR.soft("Zancada", Config)).toBeFalsy()
			expect(AR.soft("Locomocion", Config)).toBeTruthy()
		end)
		it("un gesto tiene una sola fuente y el catálogo no escribe en el juego activo", function()
			expect(AR.gestureSource(true)).toBe("Catalogo")
			expect(AR.gestureSource(false)).toBe("Gesto")
			expect(AR.catalogAllowed("celebracion", true, false)).toBeFalsy()
			expect(AR.catalogAllowed("celebracion", false, false)).toBeTruthy()
			expect(AR.catalogAllowed("victoria", false, true)).toBeTruthy()
			expect(AR.catalogAllowed("gesto", true, false)).toBeTruthy()
			expect(AR.catalogAllowed("gesto", true, true)).toBeFalsy() -- manos ocupadas en juego
			expect(AR.catalogAllowed("gesto", false, true)).toBeTruthy()
		end)
		it("toda fuente y toda aditiva de Config existe en las tablas que la gobiernan", function()
			local S = Config.Animation.Sources
			for _, group in { S.States, S.Joints, S.Rigid } do
				for name in group do
					expect(table.find(S.Order, name) ~= nil).toBeTruthy()
				end
			end
			for _, name in S.Exclusive do
				expect(table.find(S.Order, name) ~= nil).toBeTruthy()
			end
			for _, joints in S.Joints do
				for joint in joints do
					expect(table.find(JOINTS, joint) ~= nil).toBeTruthy()
				end
			end
		end)
	end)

	describe("[U-14] Carrera: apoyos, manoplas, retraso de cabeza y lastre", function()
		local function strideClip(speed, sprint)
			return AR.locomotion("Erguido", speed, sprint, Config)
		end
		it("la zancada sigue a la velocidad: el pie de apoyo no patina en todo el rango de juego", function()
			for speed = 0.6, Config.Body.SprintSpeed, 0.2 do
				local id = strideClip(speed, speed > Config.Body.RunSpeed)
				local st = AR.stride(id, speed, Config)
				expect(math.abs(st.skate)).toBeAtMost(1e-6)
				expect(st.step).toBeAtMost(Config.Animation.Stride.MaxStep)
				expect(st.rate).toBeAtLeast(Config.Animation.Stride.RateMin)
				expect(st.rate).toBeAtMost(Config.Animation.Stride.RateMax)
			end
			-- Fuera de los límites la regla lo dice en vez de esconderlo.
			expect(AR.stride("A-02", 40, Config).skate).toBeAtLeast(1)
			expect(AR.stride("A-01", 0.2, Config).step).toBe(0) -- el reposo no tiene zancada
		end)
		it("el pie retrocede a velocidad constante en el apoyo y vuelve por el aire sin frenazo", function()
			for _, duty in { 0.2, 0.26, 0.5 } do
				local x0, h0, down0 = AR.gaitFoot(0, duty)
				expect(x0).toBeNear(0.5, 1e-9)
				expect(h0).toBe(0)
				expect(down0).toBeTruthy()
				local xm = AR.gaitFoot(duty / 2, duty)
				expect(xm).toBeNear(0, 1e-9)
				-- Continuo en el despegue y en la pisada, también en velocidad.
				local e = 1e-5
				local a, b = AR.gaitFoot(duty - e, duty), AR.gaitFoot(duty + e, duty)
				expect(a).toBeNear(b, 1e-3)
				local c, d = AR.gaitFoot(1 - e, duty), AR.gaitFoot(e, duty)
				expect(c).toBeNear(d, 1e-3)
				local vStance = (AR.gaitFoot(duty * 0.6, duty) - AR.gaitFoot(duty * 0.4, duty)) / (duty * 0.2)
				local vLand = (AR.gaitFoot(1 - e, duty) - AR.gaitFoot(1 - 2 * e, duty)) / e
				expect(vStance).toBeNear(-1 / duty, 1e-6)
				-- Al pisar el pie ya retrocede: iguala la velocidad del suelo con medio ciclo de apoyo y en parte con menos.
				expect(vLand).toBeNear(-math.min(1 / duty, 1 / (1 - duty)), 1e-2)
				local ahead = -math.huge
				for i = 0, 200 do
					ahead = math.max(ahead, (AR.gaitFoot(i / 200, duty)))
				end
				expect(ahead).toBeAtMost(0.66) -- la pierna no se adelanta mucho más allá de donde va a pisar
				local _, lift, down = AR.gaitFoot(duty + (1 - duty) / 2, duty)
				expect(lift).toBeNear(1, 1e-9)
				expect(down).toBeFalsy()
			end
		end)
		it("con el rig real, el tobillo de apoyo queda clavado en el suelo mientras la raíz avanza", function()
			for _, speed in { 3, 7, 12, 16, 22 } do
				local id = strideClip(speed, speed > Config.Body.RunSpeed)
				local clip = Config.Animation.Clips[id]
				local st = AR.stride(id, speed, Config)
				local restY = Rig.Joints[12][4].Y - Rig.Parts.HumanoidRootPart.pos.Y -- tobillo en reposo
				for side, offset in { Left = 0, Right = 0.5 } do
					local first, worst, n = nil, 0, 0
					for i = 0, 40 do
						local ph = (i / 40) * st.duty * 0.999 -- solo el apoyo de este pie
						local t = ((ph - offset) % 1) * clip.duration
						local pose = GA.pose(id, t, clip.duration, { stride = st })
						local ankle = GA.anklePosition(side, pose)
						-- La raíz avanza hacia −Z a `speed`; el tiempo real del ciclo es el del clip entre la cadencia.
						local worldZ = ankle.Z - speed * (ph * clip.duration / st.rate)
						first = first or worldZ
						worst = math.max(worst, math.abs(worldZ - first), math.abs(ankle.Y - restY))
						n += 1
					end
					expect(n).toBe(41)
					expect(worst).toBeAtMost(0.01) -- studs: ni patina ni se hunde ni flota
				end
			end
		end)
		it("el pie queda plano en el apoyo y la cadera baja con el lastre (nunca la raíz)", function()
			local st = AR.stride("A-03", 16, Config)
			local clip = Config.Animation.Clips["A-03"]
			local low, high = math.huge, -math.huge
			for i = 0, 60 do
				local ph = i / 60
				local pose = GA.pose("A-03", ph * clip.duration, clip.duration, { stride = st })
				low, high = math.min(low, pose.Root.Position.Y), math.max(high, pose.Root.Position.Y)
				if ph < st.duty * 0.98 then -- apoyo izquierdo: suela horizontal
					local foot = GA.jointFrame("LeftAnkle", pose) * pose.LeftAnkle
					expect(foot.UpVector.Y).toBeNear(1, 1e-4)
				end
			end
			expect(high).toBeAtMost(0) -- el lastre no levanta la cadera por encima de su altura de reposo
			expect(low).toBeAtLeast(-0.7)
			expect(high - low).toBeAtLeast(0.15) -- dos golpes de lastre por ciclo
			expect(GA.jointFrame("Root", {}).Position.Magnitude).toBeNear(0, 1e-9) -- la raíz física no se mueve
		end)
		it("manoplas en contrafase con los pies, con amplitud contenida y sin meterse en el torso", function()
			local half = Config.BodyParts.UpperTorso.size[1] / 2
			for _, case in { { 5, 0.3, 1.6 }, { 16, 0.8, 2.6 }, { 22, 1.0, 3.0 } } do
				local speed, minAmp, maxAmp = case[1], case[2], case[3]
				local id = strideClip(speed, speed > Config.Body.RunSpeed)
				local clip = Config.Animation.Clips[id]
				local st = AR.stride(id, speed, Config)
				local zMin, zMax = math.huge, -math.huge
				for i = 0, 60 do
					local pose = GA.pose(id, (i / 60) * clip.duration, clip.duration, { stride = st })
					for _, side in { "Left", "Right" } do
						local hand = GA.handPosition(side, pose)
						expect(math.abs(hand.X)).toBeAtLeast(half + 0.1) -- por fuera del torso
						if side == "Right" then
							zMin, zMax = math.min(zMin, hand.Z), math.max(zMax, hand.Z)
						end
					end
				end
				expect(zMax - zMin).toBeAtLeast(minAmp)
				expect(zMax - zMin).toBeAtMost(maxAmp)
				-- Pisada izquierda (ph = 0): pie izquierdo delante y manopla derecha delante.
				local pose = GA.pose(id, 0, clip.duration, { stride = st })
				expect(GA.anklePosition("Left", pose).Z < GA.anklePosition("Right", pose).Z).toBeTruthy()
				expect(GA.handPosition("Right", pose).Z < GA.handPosition("Left", pose).Z).toBeTruthy()
			end
		end)
		it("el muelle amortiguado es estable con cualquier paso de tiempo y acaba en su objetivo", function()
			for _, dt in { 1 / 240, 1 / 60, 1 / 20, 0.25 } do
				local x, v, peak = 0, 0, 0
				for _ = 1, math.ceil(4 / dt) do
					x, v = AR.spring(x, v, 1, dt, 2.4, 0.4)
					peak = math.max(peak, x)
				end
				expect(x).toBeNear(1, 1e-2)
				expect(peak).toBeAtMost(1.35) -- rebota, pero no se dispara
				expect(peak).toBeAtLeast(1.05) -- subamortiguado: es de trapo
			end
			local x, v = AR.spring(0.3, 2, 1, 0, 2.4, 0.4)
			expect(x).toBe(0.3)
			expect(v).toBe(2)
		end)
		it("retraso de cabeza: al arrancar se queda atrás, al frenar cabecea, siempre acotado", function()
			local H2 = Config.Animation.HeadLag
			local run = Config.Body.RunSpeed
			local acc = run / Config.Body.AccelTime
			local back = AR.headLagTarget(acc, 0, 0, 0, Config)
			expect(back).toBeAtLeast(0.05)
			expect(back).toBeAtMost(H2.Max)
			local brake = AR.headLagTarget(-run / Config.Body.BrakeTime, 0, run, 0, Config)
			expect(brake < 0).toBeTruthy() -- cabecea hacia delante
			expect(math.abs(select(1, AR.headLagTarget(1e6, 0, 0, 0, Config)))).toBeAtMost(H2.Max)
			expect(math.abs(select(2, AR.headLagTarget(0, -1e6, 0, 0, Config)))).toBeAtMost(H2.Max)
			expect(select(3, AR.headLagTarget(0, 0, 0, 4, Config)) < 0).toBeTruthy() -- gira después que el cuerpo
			-- Arranque completo (PH-03): la cabeza llega después (retraso > 0) y sin pasarse del tope.
			local dt, x, v, peak, tPeak = 1 / 60, 0, 0, 0, 0
			for i = 1, 180 do
				local t = i * dt
				local a = if t <= Config.Body.AccelTime then acc else 0
				local speed = math.min(run, acc * t)
				local target = AR.headLagTarget(a, 0, speed, 0, Config)
				x, v = AR.spring(x, v, target, dt, H2.Freq, H2.Damping)
				if x > peak then
					peak, tPeak = x, t
				end
			end
			expect(peak).toBeAtLeast(0.05)
			expect(peak).toBeAtMost(H2.Max * 1.35)
			expect(tPeak).toBeAtLeast(0.05) -- no es instantáneo
			expect(tPeak).toBeAtMost(0.6) -- ni se queda colgada
			expect(x).toBeNear(H2.PerSpeed * run, 0.02) -- en carrera va un poco por detrás (el aire)
		end)
		it("lastre: se hunde al aterrizar y se balancea alrededor del centro de masas, sin mover la raíz", function()
			local B = Config.Animation.Ballast
			local drop, back, side = AR.ballastTarget(120, 0, 0, Config)
			expect(drop).toBeAtLeast(0.2)
			expect(drop).toBeAtMost(B.MaxDrop)
			expect(back).toBe(0)
			expect(side).toBe(0)
			expect(select(1, AR.ballastTarget(1e6, 0, 0, Config))).toBeAtMost(B.MaxDrop)
			expect(math.abs(select(2, AR.ballastTarget(0, -1e6, 0, Config)))).toBeAtMost(B.MaxTilt)
			-- El punto de balanceo es el lastre (centro de masas a 1,9), no la articulación Root (2,1).
			local rootAt = Rig.Joints[1][4].Y
			local py = AR.ballastPivot(rootAt, Config)
			expect(py).toBeNear(Config.Body.CenterOfMassHeight - rootAt, 1e-9)
			local tilt = GA.ballast(0, 0.15, -0.1)
			local pivot = tilt * Vector3.new(0, py, 0)
			expect((pivot - Vector3.new(0, py, 0)).Magnitude).toBeAtMost(1e-5) -- el lastre no se desplaza al balancearse
			expect((GA.ballast(0.3, 0, 0).Position - Vector3.new(0, -0.3, 0)).Magnitude).toBeAtMost(1e-5)
			-- La raíz física es el origen del marco: ninguna pose la toca.
			local pose = { Root = GA.ballast(0.3, 0.15, 0.1) }
			expect(GA.jointFrame("Root", pose).Position.Magnitude).toBeNear(0, 1e-9)
			expect((GA.jointFrame("Waist", pose).Position - GA.jointFrame("Waist", {}).Position).Magnitude).toBeAtLeast(
				0.05
			)
		end)
	end)

	describe("[U-14] Recepción: las dos palmas al punto de contacto", function()
		local R = Config.Ball.Diameter / 2
		local rootY = Rig.Parts.HumanoidRootPart.pos.Y
		local carryY = (R + 0.35) - rootY -- como Physics/Ball: el balón, 0,35 por encima del suelo
		local HUG = Vector3.new(0, carryY, -(0.8 + R))
		local SIDE = Vector3.new(1.15 + R, carryY, -0.6)
		local palm = Config.Animation.Grip.Palm
		local function hold(center, sides, pose)
			local out = {}
			for k, v in pose do
				out[k] = v
			end
			local worst, missed = 0, 0
			for _, side in sides do
				local point, miss = GA.gripPoint(side, center, R, pose)
				missed = math.max(missed, miss, GA.reach(side, point, pose, out))
				local hand = GA.handPosition(side, out)
				worst = math.max(worst, (hand - point).Magnitude)
				-- La palma toca la superficie: el centro de la manopla queda a radio + palma del centro.
				expect((hand - center).Magnitude).toBeNear(R + palm, 2e-3)
			end
			return worst, missed, out
		end
		it("abrazo: las dos manoplas llegan al contacto del balón que sujeta el servidor", function()
			local worst, missed, out = hold(HUG, { "Left", "Right" }, {})
			expect(missed).toBe(0)
			expect(worst).toBeAtMost(2e-3) -- studs
			-- Cada mano a su lado del balón y por delante del cuerpo.
			local l, r = GA.handPosition("Left", out), GA.handPosition("Right", out)
			expect(l.X < -0.5).toBeTruthy()
			expect(r.X > 0.5).toBeTruthy()
			expect(l.Z < 0 and r.Z < 0).toBeTruthy()
			expect(l.X).toBeNear(-r.X, 1e-3) -- simétricas
		end)
		it("de lado: la mano que lleva el balón llega a su contacto (derecha e izquierda)", function()
			local worst, missed = hold(SIDE, { "Right" }, {})
			expect(missed).toBe(0)
			expect(worst).toBeAtMost(2e-3)
			worst, missed = hold(Vector3.new(-SIDE.X, SIDE.Y, SIDE.Z), { "Left" }, {})
			expect(missed).toBe(0)
			expect(worst).toBeAtMost(2e-3)
		end)
		it("la palma no se despega con el lastre, la zancada ni el giro del torso al cargar el pase", function()
			local clip = Config.Animation.Clips["A-03"]
			local st = AR.stride("A-03", 16, Config)
			local worstAll = 0
			for i = 0, 24 do
				local pose = GA.pose("A-03", (i / 24) * clip.duration, clip.duration, { stride = st })
				pose.Root *= GA.ballast(0.25 * math.sin(i), 0.12 * math.cos(i), 0.08 * math.sin(i * 2))
				local worst, missed = hold(HUG, { "Left", "Right" }, pose)
				expect(missed).toBe(0)
				worstAll = math.max(worstAll, worst)
			end
			expect(worstAll).toBeAtMost(2e-3)
			-- Carga del pase: el torso girado hacia atrás (Throw.Hold) y las palmas siguen en el balón.
			local hold17 = Config.Animation.Throw.Hold
			local coil = GA.pose("A-17", hold17, 0.35, AR.throwChain(hold17, Config))
			local worst, missed = hold(HUG, { "Left", "Right" }, { Root = coil.Root, Waist = coil.Waist })
			expect(missed).toBe(0)
			expect(worst).toBeAtMost(2e-3)
		end)
		it("si el contacto queda fuera de alcance lo dice (y el brazo se estira hacia él)", function()
			local far = Vector3.new(0, carryY, -14)
			local point, miss = GA.gripPoint("Right", far, R, {})
			expect(miss).toBeAtLeast(1)
			local out = {}
			expect(GA.reach("Right", point, {}, out)).toBeAtLeast(1)
			local shoulder = GA.jointFrame("RightShoulder", {}).Position
			local hand = GA.handPosition("Right", out)
			local reach = (Rig.Joints[7][4] - Rig.Parts.RightHand.pos).Magnitude
			expect((hand - shoulder).Magnitude).toBeNear(reach, 1e-2) -- brazo estirado
			expect((hand - shoulder).Unit:Dot((point - shoulder).Unit)).toBeAtLeast(0.999) -- hacia el contacto
		end)
		it("dos huesos: llega exacto dentro del alcance y devuelve lo que falta fuera", function()
			local lean, bend, miss = AR.twoBone(1.2, 0.9, 1.15)
			expect(miss).toBe(0)
			-- Ley del coseno: con esos ángulos la punta queda a 1,2 de la articulación.
			local d = math.sqrt(0.9 ^ 2 + 1.15 ^ 2 + 2 * 0.9 * 1.15 * math.cos(bend))
			expect(d).toBeNear(1.2, 1e-9)
			expect(lean).toBeAtLeast(0)
			expect(select(3, AR.twoBone(3, 0.9, 1.15))).toBeNear(3 - 2.05, 1e-9)
			expect(select(2, AR.twoBone(3, 0.9, 1.15))).toBeAtMost(0.05) -- estirado
		end)
		it("A-11 y A-12 se reflejan para la mano izquierda", function()
			local right = GA.pose("A-12", 0.1, 0.6)
			local left = GA.mirror(right)
			expect(left.LeftShoulder ~= nil and left.RightShoulder ~= nil).toBeTruthy()
			local rx, ry, rz = right.RightShoulder:ToEulerAnglesXYZ()
			local lx, ly, lz = left.LeftShoulder:ToEulerAnglesXYZ()
			expect(lx).toBeNear(rx, 1e-5)
			expect(ly).toBeNear(-ry, 1e-5)
			expect(lz).toBeNear(-rz, 1e-5)
			-- La manopla reflejada queda en el punto espejo.
			local a = GA.handPosition("Right", right)
			local b = GA.handPosition("Left", left)
			expect((Vector3.new(-a.X, a.Y, a.Z) - b).Magnitude).toBeAtMost(1e-4)
		end)
	end)

	describe("[U-14] Lanzamiento en dos tiempos (PassCharge → ActAt)", function()
		local T = Config.Animation.Throw
		local clip = Config.Animation.Clips[T.Clip]
		local mark = clip.marks[T.Mark][1]
		it("la carga espera con el torso girado y la marca del servidor alinea la suelta", function()
			local t, phase = AR.throwTime(0.05, nil, Config)
			expect(t).toBeNear(0.05, 1e-9)
			expect(phase).toBe("Carga")
			t = AR.throwTime(5, nil, Config) -- carga larga: espera en Hold, no se sale del clip
			expect(t).toBe(T.Hold)
			expect(T.Hold < mark).toBeTruthy()
			t, phase = AR.throwTime(5, 0, Config) -- ActAt = instante de liberación
			expect(t).toBeNear(mark, 1e-9)
			expect(phase).toBe("Suelta")
			t = AR.throwTime(nil, 0.1, Config) -- sin carga (bot, pase instantáneo): la marca manda igual
			expect(t).toBeNear(mark + 0.1, 1e-9)
			expect(AR.forAction("Pase")).toBe(T.Clip)
		end)
		it("el torso gira antes de soltar, el hombro le sigue y el codo completa el arco después", function()
			expect(T.Torso[1] < mark).toBeTruthy() -- empieza antes de la marca
			expect(T.Elbow[1] >= mark).toBeTruthy() -- el codo, desde la suelta
			expect(T.Elbow[2]).toBeNear(clip.duration, 1e-9)
			local at = AR.throwChain(mark, Config)
			expect(at.coil).toBe(1)
			expect(at.torso).toBeAtLeast(0.5) -- en la suelta el torso ya va girando
			expect(at.torso > at.shoulder and at.shoulder > at.elbow).toBeTruthy()
			expect(at.elbow).toBeAtMost(0.05)
			local fin = AR.throwChain(clip.duration, Config)
			expect(fin.torso).toBe(1)
			expect(fin.shoulder).toBe(1)
			expect(fin.elbow).toBe(1)
			local prev = AR.throwChain(0, Config)
			for i = 1, 70 do -- cada eslabón solo avanza y nunca adelanta al anterior
				local k = AR.throwChain(i / 70 * clip.duration, Config)
				expect(k.torso >= prev.torso and k.shoulder >= prev.shoulder and k.elbow >= prev.elbow).toBeTruthy()
				expect(k.torso >= k.shoulder and k.shoulder >= k.elbow).toBeTruthy()
				prev = k
			end
		end)
		it(
			"la pose de A-17 lo cumple: torso atrás en la carga, girando en la suelta, codo estirado al final",
			function()
				local function at(t)
					return GA.pose(T.Clip, t, clip.duration, AR.throwChain(t, Config))
				end
				local function yaw(cf)
					return select(2, cf:ToEulerAnglesYXZ())
				end
				local function flex(cf)
					return select(1, cf:ToEulerAnglesXYZ())
				end
				local hold, release, fin = at(T.Hold), at(mark), at(clip.duration)
				expect(yaw(hold.Waist) < -0.4).toBeTruthy() -- cargado: hombro derecho atrás
				expect(yaw(release.Waist) - yaw(hold.Waist)).toBeAtLeast(0.5) -- ya ha girado ≥ 0,5 rad al soltar
				expect(yaw(fin.Waist) > 0.3).toBeTruthy()
				expect(flex(release.RightElbow)).toBeAtLeast(1.2) -- en la suelta el codo sigue armado
				expect(math.abs(flex(fin.RightElbow))).toBeAtMost(0.15) -- y acaba estirado
				-- La manopla derecha termina delante y la izquierda de contrapeso, como la lámina P-00 D.
				expect(GA.handPosition("Right", fin).Z < -1.5).toBeTruthy()
				expect(GA.handPosition("Left", fin).Z > GA.handPosition("Right", fin).Z + 1).toBeTruthy()
				-- Sin reglas (clip a secas) la pose es la misma cadena.
				local plain = GA.pose(T.Clip, clip.duration, clip.duration)
				expect(math.abs(flex(plain.RightElbow))).toBeAtMost(0.15)
			end
		)
	end)

	describe("[U-14] Caída y recuperación desde la pose visible", function()
		it("la mezcla de recuperación va de 0 a 1 sin saltos en Recover.Blend", function()
			local Tb = Config.Animation.Recover.Blend
			expect(AR.recoverBlend(0, Config)).toBe(0)
			expect(AR.recoverBlend(Tb, Config)).toBe(1)
			expect(AR.recoverBlend(Tb * 3, Config)).toBe(1)
			local prev = 0
			for i = 1, 60 do
				local w = AR.recoverBlend(Tb * i / 60, Config)
				expect(w >= prev).toBeTruthy()
				expect(w - prev).toBeAtMost(0.03) -- por cuadro de 1/60·Blend: sin escalón
				prev = w
			end
		end)
		it("la pose visible del ragdoll se mide de las partes: es el giro que dibuja lo mismo", function()
			local rig = GA.rig()
			local pose = {
				Root = CFrame.new(0, -0.4, 0.2) * CFrame.Angles(1.2, 0.3, -0.5),
				Waist = CFrame.Angles(-0.4, 0.2, 0.3),
				Neck = CFrame.Angles(0.5, -0.6, 0.1),
				LeftShoulder = CFrame.Angles(2.1, 0.4, -1.0),
				RightHip = CFrame.Angles(-0.7, 0.1, 0.4),
			}
			for _, name in { "Root", "Waist", "Neck", "LeftShoulder", "RightHip" } do
				-- Partes como las deja la física: Part1 = Part0 · C0 · giro · C1⁻¹.
				local frame = GA.jointFrame(name, pose)
				local part0 = frame * rig.c0[name]:Inverse()
				local part1 = frame * pose[name] * rig.c1[name]:Inverse()
				local got = GA.capture(rig.c0[name], rig.c1[name], part0, part1)
				expect((got.Position - pose[name].Position).Magnitude).toBeAtMost(1e-4)
				expect(got.LookVector:Dot(pose[name].LookVector)).toBeAtLeast(0.99999)
				expect(got.UpVector:Dot(pose[name].UpVector)).toBeAtLeast(0.99999)
			end
		end)
		it("al levantarse, la tela parte de donde se veía aunque la raíz física ya esté de pie", function()
			local rig = GA.rig()
			-- Caído: el lastre tumbado en el suelo. El servidor pone la raíz de pie y 1,5 studs más arriba.
			local lying = CFrame.new(10, 0.7, -4) * CFrame.Angles(math.rad(85), 0.4, 0)
			local upright = CFrame.new(10, 2.1, -4)
			local animated = GA.pose("A-07", 0, 1.2).Root
			local last = nil
			for i = 0, 30 do
				local w = AR.recoverBlend(Config.Animation.Recover.Blend * i / 30, Config)
				local target = upright * rig.c0.Root * animated * rig.c1.Root:Inverse()
				local world = lying:Lerp(target, w)
				local transform = GA.capture(rig.c0.Root, rig.c1.Root, upright, world)
				-- Lo que se dibuja con ese giro del Motor6D Root es exactamente la mezcla en el mundo.
				local drawn = upright * rig.c0.Root * transform * rig.c1.Root:Inverse()
				expect((drawn.Position - world.Position).Magnitude).toBeAtMost(1e-4)
				if i == 0 then
					expect((drawn.Position - lying.Position).Magnitude).toBeAtMost(1e-4) -- sin salto al empezar
				end
				if last then
					expect((drawn.Position - last).Magnitude).toBeAtMost(0.25) -- ni entre cuadros
				end
				last = drawn.Position
			end
		end)
		it("la marca «De pie» se sincroniza con el servidor (Levantándose dura Body.GetUpAnim)", function()
			local up = Config.Body.GetUpAnim
			for _, id in { "A-07", "A-08", "A-09" } do
				local clip = Config.Animation.Clips[id]
				local mark = clip.marks.DePie[1]
				expect(AR.syncedTime(id, "DePie", 0, up, Config)).toBe(0)
				expect(AR.syncedTime(id, "DePie", up, up, Config)).toBeNear(mark, 1e-9)
				expect(AR.syncedTime(id, "DePie", up + 0.05, up, Config)).toBeNear(mark + 0.05, 1e-9)
				expect(AR.syncedTime(id, "DePie", up / 2, up, Config)).toBeNear(mark / 2, 1e-9)
			end
			expect(AR.syncedTime("A-21", "DePie", 0.2, up, Config)).toBe(0.2) -- sin esa marca, tiempo normal
		end)
	end)

	describe("[U-14] A-01…A-38 siguen funcionando con el rig real", function()
		it("todas las poses son finitas y solo nombran articulaciones del rig", function()
			local known = {}
			for _, j in JOINTS do
				known[j] = true
			end
			for i = 1, 38 do
				local id = string.format("A-%02d", i)
				local clip = Config.Animation.Clips[id]
				local dur = clip.duration or 1
				for k = 0, 8 do
					local pose = GA.pose(id, dur * k / 8, dur)
					if pose then
						for joint, cf in pose do
							expect(known[joint] == true).toBeTruthy()
							local x, y, z = cf:ToEulerAnglesXYZ()
							local p = cf.Position
							for _, n in { x, y, z, p.X, p.Y, p.Z } do
								expect(n == n and math.abs(n) < 1e4).toBeTruthy()
							end
						end
					end
				end
			end
		end)
	end)
end
