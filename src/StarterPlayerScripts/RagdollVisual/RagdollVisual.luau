--[[
	RagdollVisual — capa 2 del personaje: "extremidades blandas, que son visuales" (DOC 02 §2.6).

	El servidor decide raíz, manos y estado; cada cliente anima localmente todas las extremidades
	a partir de lo replicado (velocidad, BodyState, manos, catapulta, muralla). Movimiento torpe y
	blando (interpolación con retardo) que transmite «muñeco de trapo» sin afectar a la física.
	Cuando el Blandito está Caído, manda el ragdoll físico del servidor (no se toca nada).
	También reproduce las animaciones del catálogo (entrada, presentación, pose, celebración,
	gesto, victoria y derrota) con duración fija.

	[U-14] «Anima un juguete con lastre»: una única fuente de pose por articulación y estado.
	Cada sistema propone su capa (Catalogo, Postura, Agarre, Lanzar, Accion, Gesto, Zancada, Manos, Locomocion) y
	AnimationRules.poseStack decide cuál escribe cada articulación; las aditivas (golpe, mirada, retraso de cabeza,
	lastre y pulso) solo suman donde la regla lo permite. Este módulo es el ÚNICO que escribe Motor6D.Transform de
	los Blanditos en juego (UI/Viewport escribe el de su maqueta del vestidor, que es otro modelo).
	· Carrera: zancada con apoyos (el pie de apoyo va a la velocidad del cuerpo), cabeza con retraso y lastre.
	· Recepción: las dos palmas al punto de contacto del balón que sujeta el servidor (HandL/HandR, Hand?Target).
	· Lanzamiento: el torso gira con la carga (PassCharge) y la marca de suelta es ActAt; el codo completa el arco.
	· Caída: la animación pesa 0 y se mide la pose visible del ragdoll; al levantarse se mezcla desde ella.
	Nada de esto mueve la raíz física: solo Motor6D.Transform (incluido el de Root, que es visual).
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local RagdollVisual = {}

local State, Animations, CosmeticRules, Config
local GA, AnimationRules, FeedbackRules
local rigs: { [Model]: any } = {}
local A = CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi

function RagdollVisual.init(state)
	State = state
	Config = state.Config
	Animations = require(script.Parent.Animations)
	CosmeticRules = require(state.Shared.Logic.CosmeticRules)
	-- [Vol. III §2.25] Biblia de animación A-01…A-40 por capas, con mezclas y marcas sincronizadas con el servidor.
	GA = require(script.Parent.GameplayAnimations)
	AnimationRules = require(state.Shared.Logic.AnimationRules)
	FeedbackRules = require(state.Shared.Logic.FeedbackRules)
	GA.configure(Config, AnimationRules, require(state.Shared.BlanditoRig)) -- [U-14] reglas y geometría del rig
end

-- Mezcla de poses: interpola cada articulación de `a` a `b` con peso w (las que falten, desde la identidad).
local function blendPoses(a, b, w: number)
	if w >= 1 then
		for k, v in b do
			a[k] = v
		end
		return a
	end
	if w <= 0 then
		return a
	end
	for k, v in b do
		a[k] = (a[k] or CFrame.identity):Lerp(v, w)
	end
	return a
end

-- Gama baja (mismo criterio que FeedbackDirector): sin movimiento secundario, es decir, sin los muelles del cuello
-- y del lastre. La zancada, el agarre y el pase no son secundarios y siguen.
local function lowEnd(): boolean
	local q = (State.settings or {}).calidad
	return q == "Baja" or (q == "Automatica" and UserInputService.TouchEnabled)
end

-- Tiempo de juego activo (los gestos ceden si se usa una mano; A-30 solo en pausas).
local function inPlay(): boolean
	local f = State.matchFolder()
	local st = f and f:GetAttribute("State")
	return st == "EnJuego" or st == "GolDeOro"
end

local SIDES = { { name = "Left", key = "L" }, { name = "Right", key = "R" } }
local ARM = {
	Left = { "LeftShoulder", "LeftElbow", "LeftWrist" },
	Right = { "RightShoulder", "RightElbow", "RightWrist" },
}
local JOINT_SIDE = {
	LeftShoulder = "Left",
	LeftElbow = "Left",
	LeftWrist = "Left",
	RightShoulder = "Right",
	RightElbow = "Right",
	RightWrist = "Right",
}
-- Articulaciones que reclama la zancada (su pose se resuelve después, con el Root ya escrito).
local LEG_CLAIM = {
	LeftHip = true,
	LeftKnee = true,
	LeftAnkle = true,
	RightHip = true,
	RightKnee = true,
	RightAnkle = true,
}
local SOFT_RATE = 16 -- [PROTO] retardo de extremidad blanda (1/s)
local LIMP_RATE = 8 -- [PROTO] lo que tarda en soltarse una articulación sin rótula al caer (1/s)
local SENSE_TIME = 0.08 -- [PROTO] s de suavizado de la velocidad replicada antes de derivarla
local SENSE_MAX = 160 -- [PROTO] tope de aceleración leída (studs/s²): un teletransporte no es un empujón

local JOINTS = {
	"Root",
	"Waist",
	"Neck",
	"LeftShoulder",
	"LeftElbow",
	"LeftWrist",
	"RightShoulder",
	"RightElbow",
	"RightWrist",
	"LeftHip",
	"LeftKnee",
	"LeftAnkle",
	"RightHip",
	"RightKnee",
	"RightAnkle",
}

local function rigFor(model: Model)
	local r = rigs[model]
	if r then
		return r
	end
	local motors = {}
	for _, name in JOINTS do
		local m = model:FindFirstChild(name, true)
		if m and m:IsA("Motor6D") then
			motors[name] = m
		end
	end
	if not motors.LeftShoulder then
		return nil
	end
	r = {
		model = model,
		motors = motors,
		soft = {}, -- pose con el retardo de extremidad blanda (sin las fuentes rígidas)
		shown = {}, -- pose visible: lo último escrito en cada Motor6D (o lo medido del ragdoll)
		source = {}, -- [U-14] fuente que escribió cada articulación en el último cuadro
		legs = {}, -- [U-14] piernas de la zancada (pie al apoyo)
		grip = { -- [U-14] palmas al contacto: peso de entrada/salida y brazo resuelto de cada lado
			Left = { w = 0, pose = {}, holding = false, seeking = false },
			Right = { w = 0, pose = {}, holding = false, seeking = false },
		},
		phase = math.random() * 10,
		anim = nil,
		idle = 0,
		lastGestureAt = 0,
		loco = nil, -- { id, phase, start } clip de locomoción (A-01…A-04)
		locoPrev = nil, -- clip anterior mientras dura la mezcla
		act = nil, -- { id, serverAt } acción sellada por el servidor (Act/ActAt)
		add = nil, -- { id, serverAt } capa aditiva sellada por el servidor (A-10, A-28, A-29)
		gest = nil, -- { id, serverAt } gesto de la rueda (A-31…A-38)
		throw = nil, -- [U-14] { chargeAt?, releaseAt?, idle? } pase en dos tiempos (PassCharge y ActAt)
		down = false, -- [U-14] en ragdoll (la animación pesa 0)
		core = nil, -- [U-14] dónde se veía el lastre mientras estaba caído
		recover = nil, -- [U-14] { at, from, core } mezcla desde la pose visible al levantarse
		sense = nil, -- [U-14] velocidad y giro suavizados de la raíz (solo lectura)
		head = { 0, 0, 0, 0, 0, 0 }, -- [U-14] muelle del cuello: atrás, lado y guiñada (valor y velocidad)
		ballast = { 0, 0, 0, 0, 0, 0 }, -- [U-14] muelle del lastre: hundir, atrás y lado
		lastActAt = 0,
		lastGestAt = 0,
		look = 0, -- giro suavizado de la cabeza hacia el balón (A-40)
		pulseAt = -1, -- realce local §2.21
	}
	rigs[model] = r
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(Workspace) then
			rigs[model] = nil
		end
	end)
	return r
end

-- Reproduce una animación del catálogo en un modelo (local). `slot` = ranura (celebracion, gesto, pose…): decide
-- cuándo puede escribir (AnimationRules.catalogAllowed).
function RagdollVisual.play(model: Model, id: string?, dur: number?, loop: boolean?, slot: string?)
	local r = rigFor(model)
	if not r or not id or not Animations.Defs[id] then
		return
	end
	r.anim = { id = id, start = os.clock(), dur = dur or 2, loop = loop == true, slot = slot or "" }
end

function RagdollVisual.stop(model: Model)
	local r = rigs[model]
	if r then
		r.anim = nil
	end
end

-- Animación equipada en una ranura (lee el atributo Cosmetics replicado).
function RagdollVisual.equipped(model: Model, slot: string): string?
	local eq = CosmeticRules.decode(model:GetAttribute("Cosmetics"))
	return eq[slot]
end

function RagdollVisual.playSlot(model: Model, slot: string, loop: boolean?)
	local id = RagdollVisual.equipped(model, slot)
	local dur = Animations.Durations[slot] or 2
	if id then
		RagdollVisual.play(model, id, dur, loop, slot)
	end
end

---------------------------------------------------------------------------
-- Pose procedural. Cada función PROPONE una capa; quién escribe cada articulación lo decide
-- AnimationRules.poseStack con Config.Animation.Sources (una única fuente por articulación y estado).
---------------------------------------------------------------------------

-- Punto de contacto que marca el servidor para una mano que sujeta (en el mundo) y, si es el balón, su radio.
local function contactOf(model: Model, side: string, key: string): (Vector3?, number?)
	local ov = model:FindFirstChild("Hand" .. key .. "Target") :: ObjectValue?
	local v = ov and ov.Value
	if not v then
		return nil, nil
	end
	if model:GetAttribute("Hand" .. key .. "Kind") == "Balon" and v:IsA("BasePart") then
		return v.Position, v.Size.X / 2
	end
	-- Compañero, rival o estructura: el otro extremo de la cuerda de agarre del servidor (Grip L/R).
	local hand = model:FindFirstChild(side .. "Hand")
	local rope = hand and hand:FindFirstChild("Grip" .. key)
	if rope and rope:IsA("RopeConstraint") and rope.Attachment1 then
		return rope.Attachment1.WorldPosition, nil
	end
	if v:IsA("BasePart") then
		return v.Position, nil
	elseif v:IsA("Model") then
		local t = v:FindFirstChild("UpperTorso") :: BasePart?
		return t and t.Position, nil
	end
	return nil, nil
end

-- Capa «Locomocion»: una sola pose base por estado del cuerpo. Devuelve también la zancada si la hay.
local function locomotion(r, st: string, speed: number, sprint: boolean, dt: number, t: number)
	r.phase += dt * (2 + speed * 0.62)
	local ph = r.phase
	local pose = {}
	local gait = nil
	if st ~= "Erguido" and st ~= "Agarrado" then
		r.loco, r.locoPrev = nil, nil -- al volver a estar de pie, la locomoción (y la zancada) entra con su mezcla
	end

	if st == "Aire" then
		pose.LeftShoulder = A(pi * 0.8 + sin(ph * 2) * 0.4, 0, -0.5)
		pose.RightShoulder = A(pi * 0.8 - sin(ph * 2) * 0.4, 0, 0.5)
		pose.LeftHip = A(sin(ph * 1.5) * 0.8, 0, 0)
		pose.RightHip = A(-sin(ph * 1.5) * 0.8, 0, 0)
		pose.LeftKnee = A(-0.6, 0, 0)
		pose.RightKnee = A(-0.6, 0, 0)
	elseif st == "Tambaleo" then
		-- Molinillo de brazos y cintura que se bambolea.
		pose.LeftShoulder = A(sin(t * 14) * 1.6, 0, -0.8)
		pose.RightShoulder = A(cos(t * 14) * 1.6, 0, 0.8)
		pose.Waist = A(sin(t * 9) * 0.25, 0, cos(t * 7) * 0.3)
		pose.Neck = A(0, sin(t * 11) * 0.4, 0)
	elseif st == "Levantandose" then
		-- Solo se ve si no llega el clip de levantarse (A-07…A-09), que en este estado es la fuente única.
		pose.Waist = A(-0.5, 0, 0)
		pose.LeftKnee = A(-1, 0, 0)
		pose.RightKnee = A(-1, 0, 0)
		pose.Root = CFrame.new(0, -0.5, 0)
	elseif st == "Lanzado" then
		-- A-20 Vuelo del proyectil: hecho una bola (DOC 02 §2.11).
		pose = GA.pose("A-20", t % 0.6, 0.6)
	elseif st == "Arrastrado" then
		-- Arrastrado por un rival o en la cadena: piernas que patalean y cuerpo inclinado hacia atrás.
		pose.Waist = A(0.35, 0, sin(t * 6) * 0.15)
		pose.LeftHip = A(sin(t * 16) * 0.5 + 0.4, 0, 0)
		pose.RightHip = A(-sin(t * 16) * 0.5 + 0.4, 0, 0)
		pose.LeftShoulder = A(rad(60) + sin(t * 12) * 0.4, 0, -0.5)
		pose.RightShoulder = A(rad(60) - sin(t * 12) * 0.4, 0, 0.5)
		pose.Neck = A(-0.3, 0, 0)
	elseif st == "Colgado" then
		-- A-15 Colgarse de una estructura (larguero, red, torre).
		pose = GA.pose("A-15", t % 1.0, 1.0)
	elseif st == "Expulsado" then
		-- En el banquillo: sentado, brazos cruzados (regla 14, 20 s).
		pose.LeftHip = A(rad(85), 0, 0)
		pose.RightHip = A(rad(85), 0, 0)
		pose.LeftKnee = A(-rad(85), 0, 0)
		pose.RightKnee = A(-rad(85), 0, 0)
		pose.LeftShoulder = A(rad(70), 0, rad(35))
		pose.RightShoulder = A(rad(70), 0, -rad(35))
		pose.LeftElbow = A(rad(100), 0, 0)
		pose.RightElbow = A(rad(100), 0, 0)
		pose.Neck = A(-0.25 + sin(t * 0.8) * 0.05, 0, 0)
		pose.Root = CFrame.new(0, -1.0, 0)
	else
		-- [§2.25] A-01 Reposo · A-02 Andar · A-03 Correr · A-04 Sprint, con mezcla de entrada/salida entre ellos.
		local id = AnimationRules.locomotion("Erguido", speed, sprint, Config)
		if not r.loco or r.loco.id ~= id then
			r.locoPrev = r.loco and { id = r.loco.id, phase = r.loco.phase, start = r.loco.start, stopAt = t }
			r.loco = { id = id, phase = 0, start = t }
		end
		local clip = AnimationRules.clip(id, Config)
		-- [U-14] La cadencia y el paso salen de la velocidad real: el pie de apoyo no patina.
		local stride = AnimationRules.stride(id, speed, Config)
		r.loco.phase += dt * stride.rate
		local lt = AnimationRules.localTime(id, r.loco.phase, Config)
		pose = GA.pose(id, lt, clip.duration, { stride = stride }) or {}
		local w = AnimationRules.weight(id, t - r.loco.start, nil, Config)
		-- En reposo (paso 0) los pies quedan plantados: el lastre dobla las rodillas en vez de hundirlos.
		gait = { ph = if stride.step > 0 then lt / clip.duration else 0, stride = stride, weight = w }
		if r.locoPrev then
			local pid = r.locoPrev.id
			local pc = AnimationRules.clip(pid, Config)
			local prev = GA.pose(
				pid,
				AnimationRules.localTime(pid, r.locoPrev.phase, Config),
				pc.duration,
				{ stride = AnimationRules.stride(pid, speed, Config) }
			) or {}
			pose = blendPoses(prev, pose, w)
			if w >= 1 then
				r.locoPrev = nil
			end
		end
		if st == "Agarrado" then
			pose = blendPoses(pose, GA.pose("A-14", t % 0.5, 0.5), 1) -- A-14 Forcejeo
			gait = nil
		end
	end
	return pose, gait
end

-- Capa «Postura»: catapulta y muralla. Reclama el brazo entero para que nadie mezcle medio brazo.
local function posture(model: Model, t: number)
	local pose = nil
	local cat = model:GetAttribute("CatapultPhase")
	if cat == "Propuesta" or cat == "Carga" then
		pose = GA.pose("A-18", t % 0.4, 0.4) -- A-18 Carga de catapulta
	elseif cat == "Proyectil" then
		pose = GA.pose("A-20", t % 0.6, 0.6) -- A-20 Vuelo del proyectil
	end
	if model:GetAttribute("Wall") then
		pose = pose or {}
		pose.LeftShoulder = A(rad(10), 0, -rad(80))
		pose.RightShoulder = A(rad(10), 0, rad(80))
		pose.LeftHip = A(0, 0, -0.25)
		pose.RightHip = A(0, 0, 0.25)
		pose.Root = CFrame.new(0, -0.3, 0)
	end
	if pose then
		for _, s in SIDES do
			if pose[s.name .. "Shoulder"] then
				pose[s.name .. "Elbow"] = pose[s.name .. "Elbow"] or A(0.1, 0, 0)
				pose[s.name .. "Wrist"] = CFrame.identity
			end
		end
	end
	return pose
end

-- Capa «Manos»: llevar (A-12 de lado, A-13 abrazo), tender la mano y el gesto de lanzar algo que no es el balón.
-- Los brazos que sujetan los escribe «Agarre» (palma al contacto); aquí queda el resto del cuerpo y su reserva.
local function hands(model: Model, t: number)
	local pose = {}
	local carry = model:GetAttribute("Carry") or ""
	if carry == "Both" then
		pose = GA.pose("A-13", t % 0.8, 0.8) -- A-13 Abrazo
	elseif carry == "L" or carry == "R" then
		local side = GA.pose("A-12", t % 0.6, 0.6) -- A-12 Llevar de lado (dibujado para la derecha)
		pose = if carry == "L" then GA.mirror(side) else side
	end
	for _, s in SIDES do
		local hs = model:GetAttribute("Hand" .. s.key)
		if hs == "Buscando" then
			pose[s.name .. "Shoulder"] = A(rad(85), 0, if s.key == "L" then -0.1 else 0.1)
			pose[s.name .. "Elbow"] = A(0.1, 0, 0)
		elseif hs == "Lanzando" then
			pose[s.name .. "Shoulder"] = A(rad(140), 0, 0)
			pose[s.name .. "Elbow"] = A(0.1, 0, 0)
		end
	end
	return pose
end

-- Capa «Agarre» [U-14]: la palma de cada mano que sujeta va al punto de contacto que marca el servidor. Se
-- resuelve con el Root y la cintura YA escritos (`base`), para que la palma no se despegue con el lastre ni con
-- el giro del torso. Al soltar, la palma vuelve desde donde estaba (peso de salida).
local function grips(r, model: Model, root: BasePart, dt: number, base, freeBall: BasePart?)
	local G = Config.Animation.Grip
	for _, s in SIDES do
		local g = r.grip[s.name]
		local point, radius = nil, nil
		if g.holding then
			point, radius = contactOf(model, s.name, s.key)
		elseif g.seeking and freeBall then
			point, radius = freeBall.Position, freeBall.Size.X / 2 -- presenta la mano al balón que llega
		end
		if point then
			local p = root.CFrame:PointToObjectSpace(point)
			if radius then
				p = GA.gripPoint(s.name, p, radius, base)
			end
			g.miss = GA.reach(s.name, p, base, g.pose)
			g.w = math.min(1, g.w + dt / G.Blend)
		else
			g.w = math.max(0, g.w - dt / G.Blend)
		end
	end
end

-- [U-14] Velocidad, aceleración y giro de la raíz en su propio marco (solo lectura; suavizados porque llegan
-- replicados). Alimenta los muelles del cuello y del lastre.
local function sense(r, root: BasePart, dt: number)
	local cf = root.CFrame
	local v = cf:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local look = cf.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local s = r.sense
	if not s then
		s = { v = v, acc = Vector3.zero, yaw = yaw, turn = 0 }
		r.sense = s
		return s
	end
	local step = math.max(dt, 1e-3)
	local k = 1 - math.exp(-dt / SENSE_TIME)
	local nv = s.v:Lerp(v, k)
	local acc = (nv - s.v) / step
	if acc.Magnitude > SENSE_MAX then
		acc = acc.Unit * SENSE_MAX
	end
	local dyaw = (yaw - s.yaw + pi) % (2 * pi) - pi
	s.turn += (dyaw / step - s.turn) * k
	s.v, s.acc, s.yaw = nv, acc, yaw
	return s
end

-- [U-14] Al caer cede al ragdoll: la animación pesa 0. Las 6 articulaciones con rótula las mueve la física del
-- servidor (se MIDE su pose visible); el resto cuelga suelto hacia el reposo. Nada de clips, gestos ni catálogo.
local function yieldToRagdoll(r, dt: number)
	r.anim, r.act, r.add, r.gest, r.throw, r.recover = nil, nil, nil, nil, nil, nil
	r.loco, r.locoPrev = nil, nil
	r.down = true
	local alpha = 1 - math.exp(-dt * LIMP_RATE)
	for name, motor in r.motors do
		if AnimationRules.ragdollDriver(name, Config) == "Fisica" then
			local p0, p1 = motor.Part0, motor.Part1
			if p0 and p1 then
				r.shown[name] = GA.capture(motor.C0, motor.C1, p0.CFrame, p1.CFrame)
			end
		else
			local cf = (r.shown[name] or CFrame.identity):Lerp(CFrame.identity, alpha)
			r.shown[name] = cf
			motor.Transform = cf
		end
		r.soft[name] = r.shown[name]
		r.source[name] = "Ragdoll"
	end
	for _, s in SIDES do
		r.grip[s.name].w = 0
	end
	local core = r.motors.Root and r.motors.Root.Part1
	r.core = core and core.CFrame -- dónde se ve el lastre: de ahí parte la mezcla al levantarse
end

local function updateRig(r, dt: number, t: number)
	local model = r.model
	local st = model:GetAttribute("BodyState") or "Erguido"
	if AnimationRules.animationWeight(st, Config) <= 0 then
		yieldToRagdoll(r, dt)
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	if r.down then
		-- [U-14] Al recuperar: mezcla desde la pose visible (la medida del ragdoll), no desde la última animada.
		r.down = false
		r.recover = { at = t, from = table.clone(r.shown), core = r.core }
		r.sense = nil
	end

	local serverNow = Workspace:GetServerTimeNow()
	local playing = inPlay()
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local sprint = model:GetAttribute("Sprint") == true
	local handsBusy = false
	-- Balón del partido: A-40 lo mira y, si está libre y cerca, las manos que buscan se presentan a él.
	local folder = State.matchFolder()
	local ballRef = folder and folder:FindFirstChild("Ball")
	local ball = ballRef and (ballRef :: any).Value
	local freeBall = nil
	if ball and (ball:GetAttribute("Holder") or 0) == 0 then
		if (ball.Position - root.Position).Magnitude <= Config.Animation.Grip.Present + ball.Size.X / 2 then
			freeBall = ball
		end
	end
	for _, s in SIDES do
		local hs = model:GetAttribute("Hand" .. s.key)
		local g = r.grip[s.name]
		g.holding = hs == "Sujetando"
		g.seeking = hs == "Buscando" and freeBall ~= nil
		handsBusy = handsBusy or hs == "Sujetando" or hs == "Buscando"
	end

	-- ── Marcas del servidor ──────────────────────────────────────────────────────────────────────────────
	-- [§2.25] Acción sellada (Act/ActAt): A-07…A-11, A-19, A-21…A-30. El pase (A-17) va por «Lanzar».
	local throwCfg = Config.Animation.Throw
	local actAt = model:GetAttribute("ActAt")
	if actAt and actAt ~= r.lastActAt then
		r.lastActAt = actAt
		local id = AnimationRules.forAction(model:GetAttribute("Act") or "")
		if id == throwCfg.Clip then
			r.throw = r.throw or {}
			r.throw.releaseAt = actAt -- ActAt = instante de liberación
		elseif id and AnimationRules.allowed(id, playing, Config) and id ~= "A-18" then
			if AnimationRules.clip(id, Config).layer == "Aditiva" then
				r.add = { id = id, serverAt = actAt } -- un golpe no borra la acción en curso
			else
				r.act = { id = id, serverAt = actAt }
			end
		end
	end
	-- [U-14] Carga del pase (PassCharge = hora del servidor en que empezó; 0 = sin carga).
	local chargeAt = model:GetAttribute("PassCharge") or 0
	if chargeAt > 0 then
		if not r.throw or (r.throw.chargeAt ~= chargeAt and not r.throw.releaseAt) then
			r.throw = { chargeAt = chargeAt }
		end
	elseif r.throw and not r.throw.releaseAt then
		r.throw.idle = (r.throw.idle or 0) + dt -- soltó sin pase: la carga se deshace
	end
	-- [§2.25] Gestos de la rueda. Una sola fuente por gesto: la animación del catálogo si existe; si no, A-31…A-38.
	local gAt = model:GetAttribute("GestureAt")
	if gAt and gAt ~= r.lastGestAt then
		r.lastGestAt = gAt
		local g = model:GetAttribute("Gesture") or ""
		local catalogId = if g == "Bien" or g == "Celebrar"
			then RagdollVisual.equipped(model, "gesto")
			else "gesto_" .. g
		local hasCatalog = catalogId ~= nil and Animations.Defs[catalogId] ~= nil
		if AnimationRules.gestureSource(hasCatalog) == "Catalogo" then
			r.gest = nil
			RagdollVisual.play(model, catalogId, Animations.Durations.gesto, false, "gesto")
		else
			local id = AnimationRules.forAction(g)
			r.gest = id and { id = id, serverAt = gAt } or nil
		end
	end

	-- ── Capas candidatas ─────────────────────────────────────────────────────────────────────────────────
	local layers = {}
	local loco, gait = locomotion(r, st, speed, sprint, dt, t)
	layers.Locomocion = { pose = loco, weight = 1 }
	layers.Manos = { pose = hands(model, t), weight = 1 }
	local post = posture(model, t)
	if post then
		layers.Postura = { pose = post, weight = 1 }
	end
	if gait then
		layers.Zancada = { pose = LEG_CLAIM, weight = gait.weight }
	end
	local gripClaim = {}
	for _, s in SIDES do
		local g = r.grip[s.name]
		if g.holding or g.seeking or g.w > 0 then
			for _, joint in ARM[s.name] do
				gripClaim[joint] = true
			end
		end
	end
	if next(gripClaim) then
		layers.Agarre = { pose = gripClaim, weight = 1 }
	end

	if r.throw then
		local clip = AnimationRules.clip(throwCfg.Clip, Config)
		local tl, w
		if r.throw.releaseAt then
			tl = AnimationRules.throwTime(nil, serverNow - r.throw.releaseAt, Config)
			w = AnimationRules.weight(throwCfg.Clip, tl, nil, Config)
		else
			tl = AnimationRules.throwTime(serverNow - r.throw.chargeAt, nil, Config)
			w = AnimationRules.weight(throwCfg.Clip, tl, nil, Config)
				* math.clamp(1 - (r.throw.idle or 0) / math.max(clip.blend[2], 1e-3), 0, 1)
		end
		if w <= 0 and (r.throw.releaseAt or r.throw.idle) then
			r.throw = nil
		else
			local pose = GA.pose(throwCfg.Clip, tl, clip.duration, AnimationRules.throwChain(tl, Config))
			layers.Lanzar = { pose = pose, weight = w }
		end
	end

	if r.act then
		local id = r.act.id
		local clip = AnimationRules.clip(id, Config)
		local el = serverNow - r.act.serverAt
		-- La marca «De pie» de A-07…A-09 se sincroniza con el servidor: Levantándose dura Body.GetUpAnim.
		local lt = if clip.marks and clip.marks.DePie
			then AnimationRules.syncedTime(id, "DePie", el, Config.Body.GetUpAnim, Config)
			else el
		local w = AnimationRules.weight(id, lt, nil, Config)
		if lt > (clip.duration or 0) + (clip.blend and clip.blend[2] or 0) then
			r.act = nil
		elseif w > 0 then
			local pose = GA.pose(id, AnimationRules.localTime(id, lt, Config), clip.duration)
			if pose and id == "A-11" then
				-- A-11 está dibujado para la derecha: el brazo que alcanza es el de la mano que busca.
				local seekL = model:GetAttribute("HandL") == "Buscando"
				local seekR = model:GetAttribute("HandR") == "Buscando"
				if seekL and not seekR then
					pose = GA.mirror(pose)
				elseif not seekR then
					pose = { Waist = pose.Waist }
				end
			end
			if pose then
				layers.Accion = { pose = pose, weight = w }
			end
		end
	end

	if r.gest then
		local el = serverNow - r.gest.serverAt
		if not AnimationRules.gestureAllowed(handsBusy, playing) or el > 1.2 then
			r.gest = nil
		else
			local pose = GA.pose(r.gest.id, math.min(el, 1), 1)
			if pose then
				layers.Gesto = { pose = pose, weight = AnimationRules.weight(r.gest.id, el, nil, Config) }
			end
		end
	end

	-- Animación del catálogo (celebración, gesto, pose, victoria y derrota): manda en lo que define.
	if r.anim then
		local elapsed = os.clock() - r.anim.start
		local allowed = AnimationRules.catalogAllowed(r.anim.slot, playing, handsBusy)
		if (elapsed > r.anim.dur and not r.anim.loop) or (r.anim.slot == "gesto" and not allowed) then
			r.anim = nil
		elseif allowed then
			local tt = if r.anim.loop then elapsed % r.anim.dur else elapsed
			local pose = Animations.pose(r.anim.id, tt, r.anim.dur)
			if pose then
				layers.Catalogo = { pose = pose, weight = 1 }
			end
		end
	end

	-- ── Capas aditivas (solo suman donde la regla lo permite) ────────────────────────────────────────────
	local additive = {}
	if r.add then
		local clip = AnimationRules.clip(r.add.id, Config)
		local el = serverNow - r.add.serverAt
		local w = AnimationRules.weight(r.add.id, el, nil, Config)
		if el > (clip.duration or 0) + (clip.blend and clip.blend[2] or 0) then
			r.add = nil
		elseif w > 0 then
			local pose = GA.pose(r.add.id, AnimationRules.localTime(r.add.id, el, Config), clip.duration)
			if pose then
				local scaled = {}
				for joint, cf in pose do
					scaled[joint] = CFrame.identity:Lerp(cf, w)
				end
				additive.Golpe = scaled
			end
		end
	end
	-- [§2.25] A-40 Mirar el balón (procedural, capa de la cabeza).
	if ball and (st == "Erguido" or st == "Agarrado") then
		local rel = root.CFrame:PointToObjectSpace(ball.Position)
		local yaw = AnimationRules.lookAt(rel.X, rel.Z, 0, rad(60))
		r.look += (yaw - r.look) * (1 - math.exp(-dt * 6))
		additive.Mirada = { Neck = GA.look(r.look * 0.8, 0) }
	end
	-- [§2.21] Realce local: el cuerpo afectado se «infla» un instante (solo capa visual).
	if r.pulseAt >= 0 then
		local k = FeedbackRules.pulseScale(os.clock() - r.pulseAt, Config) - 1
		if k > 0 then
			additive.Pulso = {
				Root = CFrame.new(0, k * 4, 0),
				LeftShoulder = A(0, 0, -k * 6),
				RightShoulder = A(0, 0, k * 6),
			}
		else
			r.pulseAt = -1
		end
	end
	-- [U-14] La cabeza llega después y el lastre se asienta: muelles amortiguados sobre lo que hace la raíz.
	local s = sense(r, root, dt)
	local H, B = Config.Animation.HeadLag, Config.Animation.Ballast
	local hb, hs, hy = AnimationRules.headLagTarget(-s.acc.Z, s.acc.X, -s.v.Z, s.turn, Config)
	local head = r.head
	head[1], head[2] = AnimationRules.spring(head[1], head[2], hb, dt, H.Freq, H.Damping)
	head[3], head[4] = AnimationRules.spring(head[3], head[4], hs, dt, H.Freq, H.Damping)
	head[5], head[6] = AnimationRules.spring(head[5], head[6], hy, dt, H.Freq, H.Damping)
	local bd, bb, bs = AnimationRules.ballastTarget(s.acc.Y, -s.acc.Z, s.acc.X, Config)
	local bal = r.ballast
	bal[1], bal[2] = AnimationRules.spring(bal[1], bal[2], bd, dt, B.Freq, B.Damping)
	bal[3], bal[4] = AnimationRules.spring(bal[3], bal[4], bb, dt, B.Freq, B.Damping)
	bal[5], bal[6] = AnimationRules.spring(bal[5], bal[6], bs, dt, B.Freq, B.Damping)
	local springs = {}
	if lowEnd() then
		for i = 1, 6 do
			head[i], bal[i] = 0, 0
		end
	else
		springs.CabezaRetraso = { Neck = GA.headLag(head[1], head[5], head[3]) }
		springs.Lastre = { Root = GA.ballast(bal[1], bal[3], bal[5]) }
	end

	-- ── Resolver: una fuente por articulación ────────────────────────────────────────────────────────────
	local softLayers = {}
	for name, layer in layers do
		if AnimationRules.soft(name, Config) then
			softLayers[name] = layer
		end
	end
	local alpha = 1 - math.exp(-dt * SOFT_RATE)
	local shown = r.shown
	local rigid = {} -- articulación → { fuente, peso } si la escribe una fuente rígida
	for _, name in JOINTS do
		local stack = AnimationRules.poseStack(name, st, layers, Config)
		local owner = stack[1] or "Reposo"
		r.source[name] = owner
		-- Pose blanda: las fuentes no rígidas, de abajo arriba, cada una con su peso de entrada/salida.
		local target = CFrame.identity
		local softStack = AnimationRules.poseStack(name, st, softLayers, Config)
		for i = #softStack, 1, -1 do
			local layer = softLayers[softStack[i]]
			target = target:Lerp(layer.pose[name], layer.weight)
		end
		local softOwner = softStack[1] or "Reposo"
		for layerName, pose in additive do
			if pose[name] and AnimationRules.additiveAllowed(layerName, name, softOwner, Config) then
				target *= pose[name]
			end
		end
		local cur = (r.soft[name] or CFrame.identity):Lerp(target, alpha)
		r.soft[name] = cur
		for layerName, pose in springs do
			if pose[name] and AnimationRules.additiveAllowed(layerName, name, softOwner, Config) then
				cur *= pose[name]
			end
		end
		shown[name] = cur
		-- ¿Hay una fuente rígida en la pila? Entra con su peso, menos lo que tapen las de encima.
		local uncovered = 1
		for _, src in stack do
			if not AnimationRules.soft(src, Config) then
				rigid[name] = { src, uncovered }
				break
			end
			uncovered *= 1 - layers[src].weight
		end
	end

	-- Fuentes rígidas, ya con el Root y la cintura de este cuadro: pie al apoyo y palma al contacto.
	if gait then
		GA.gaitLegs(gait.ph, gait.stride, shown, r.legs)
	end
	if layers.Agarre then
		grips(r, model, root, dt, shown, freeBall)
	end
	for name, info in rigid do
		local pose, w
		if info[1] == "Zancada" then
			pose, w = r.legs[name], (gait and gait.weight or 0) * info[2]
		else
			local g = r.grip[JOINT_SIDE[name]]
			pose, w = g.pose[name], g.w * info[2]
		end
		if pose then
			shown[name] = shown[name]:Lerp(pose, w)
		end
	end

	-- [U-14] Recuperación: de la pose visible del ragdoll a la animada en Recover.Blend s. El lastre (Root) se
	-- mezcla en el mundo: el servidor ya ha puesto la raíz física de pie y la tela llega después, sin salto.
	if r.recover then
		local w = AnimationRules.recoverBlend(t - r.recover.at, Config)
		if w >= 1 then
			r.recover = nil
		else
			for _, name in JOINTS do
				local from = r.recover.from[name]
				if name == "Root" and r.recover.core and r.motors.Root then
					local m = r.motors.Root
					local world = r.recover.core:Lerp(root.CFrame * m.C0 * shown.Root * m.C1:Inverse(), w)
					shown.Root = GA.capture(m.C0, m.C1, root.CFrame, world)
				elseif from then
					shown[name] = from:Lerp(shown[name], w)
				end
			end
		end
	end

	for name, motor in r.motors do
		motor.Transform = shown[name] or CFrame.identity
	end
end

-- [§2.21] Pulso visual del 5 % en 0,1 s sobre el cuerpo afectado (lo pide el FeedbackDirector).
function RagdollVisual.pulse(model: Model)
	local r = rigFor(model)
	if r then
		r.pulseAt = os.clock()
	end
end

-- [U-14] Fuente que escribió cada articulación de un modelo en el último cuadro (depuración y pruebas en Studio).
function RagdollVisual.sources(model: Model): { [string]: string }?
	local r = rigs[model]
	return r and r.source
end

function RagdollVisual.start()
	local function scan()
		local folder = State.actorsFolder()
		if not folder then
			return
		end
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and not rigs[m] then
				rigFor(m) -- los gestos se deciden en updateRig: una sola fuente por gesto [U-14]
			end
		end
	end
	task.spawn(function()
		while true do
			scan()
			task.wait(0.5)
		end
	end)

	local cam = Workspace.CurrentCamera
	RunService:BindToRenderStep("TB_RagdollVisual", Enum.RenderPriority.Character.Value, function(dt)
		local t = os.clock()
		local camPos = cam.CFrame.Position
		for model, r in rigs do
			local root = model.PrimaryPart
			if root and (root.Position - camPos).Magnitude < 260 then
				-- Pose de vestuario tras unos segundos quieto (DOC 12 E «Pose»).
				local v = root.AssemblyLinearVelocity
				if
					v.Magnitude < 1
					and (model:GetAttribute("MatchId") or "") == ""
					and model:GetAttribute("BodyState") == "Erguido"
				then
					r.idle += dt
					if r.idle > 4 and not r.anim then
						RagdollVisual.playSlot(model, "pose", true)
					end
				else
					r.idle = 0
					if r.anim and r.anim.loop then
						r.anim = nil
					end
				end
				updateRig(r, dt, t)
			end
		end
	end)

	-- Eventos del partido → animaciones del catálogo.
	State.MatchEvent:Connect(function(kind, payload)
		if kind == "goal" and payload.scorerId and payload.scorerId ~= 0 and not payload.ownGoal then
			local m = State.actorModel(payload.scorerId)
			if m then
				RagdollVisual.playSlot(m, "celebracion")
			end
		elseif kind == "presentation" then
			for _, card in payload.cards or {} do
				local m = State.actorModel(card.id)
				if m then
					RagdollVisual.playSlot(m, "entrada")
					task.delay(2.0, function()
						if m.Parent then
							RagdollVisual.playSlot(m, "presentacion", true)
						end
					end)
				end
			end
		elseif kind == "kickoff" then
			for model in rigs do
				if model:GetAttribute("MatchId") == State.matchId() then
					RagdollVisual.stop(model)
				end
			end
		elseif kind == "final" then
			local winner = payload.winner
			for model in rigs do
				if model:GetAttribute("MatchId") == State.matchId() then
					local team = model:GetAttribute("Team")
					if winner == nil then
						RagdollVisual.playSlot(model, "pose", true)
					elseif team == winner then
						RagdollVisual.playSlot(model, "victoria", true)
					else
						RagdollVisual.playSlot(model, "derrota")
					end
				end
			end
		end
	end)
end

return RagdollVisual
