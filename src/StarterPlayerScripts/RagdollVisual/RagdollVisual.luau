--[[
	RagdollVisual — capa 2 del personaje: "extremidades blandas, que son visuales" (DOC 02 §2.6).

	El servidor decide raíz, manos y estado; cada cliente anima localmente todas las extremidades
	a partir de lo replicado (velocidad, BodyState, manos, catapulta, muralla). Movimiento torpe y
	blando (interpolación con retardo) que transmite «muñeco de trapo» sin afectar a la física.
	Cuando el Blandito está Caído, manda el ragdoll físico del servidor (no se toca nada).
	También reproduce las animaciones del catálogo (entrada, presentación, pose, celebración,
	gesto, victoria y derrota) con duración fija.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RagdollVisual = {}

local State, Animations, CosmeticRules, Config
local GA, AnimationRules, FeedbackRules
local rigs: { [Model]: any } = {}
local A = CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local DOWN = Vector3.new(0, -1, 0)

function RagdollVisual.init(state)
	State = state
	Config = state.Config
	Animations = require(script.Parent.Animations)
	CosmeticRules = require(state.Shared.Logic.CosmeticRules)
	-- [Vol. III §2.25] Biblia de animación A-01…A-40 por capas, con mezclas y marcas sincronizadas con el servidor.
	GA = require(script.Parent.GameplayAnimations)
	AnimationRules = require(state.Shared.Logic.AnimationRules)
	FeedbackRules = require(state.Shared.Logic.FeedbackRules)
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

-- Capa aditiva: suma la rotación del clip encima de la pose.
local function addPose(a, b, w: number)
	for k, v in b do
		a[k] = (a[k] or CFrame.identity) * CFrame.identity:Lerp(v, w)
	end
	return a
end

-- Tiempo de juego activo (los gestos ceden si se usa una mano; A-30 solo en pausas).
local function inPlay(): boolean
	local f = State.matchFolder()
	local st = f and f:GetAttribute("State")
	return st == "EnJuego" or st == "GolDeOro"
end

-- Velocidad de referencia de cada ciclo de paso (studs/s) para que los pies no patinen.
local STRIDE_REF = { ["A-01"] = 1, ["A-02"] = 6, ["A-03"] = 12, ["A-04"] = 0 }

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
		current = {},
		phase = math.random() * 10,
		anim = nil,
		idle = 0,
		lastGestureAt = 0,
		loco = nil, -- { id, phase, start } clip de locomoción (A-01…A-04)
		locoPrev = nil, -- clip anterior mientras dura la mezcla
		act = nil, -- { id, serverAt } acción sellada por el servidor (Act/ActAt)
		gest = nil, -- { id, serverAt } gesto de la rueda (A-31…A-38)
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

-- Reproduce una animación del catálogo en un modelo (local).
function RagdollVisual.play(model: Model, id: string?, dur: number?, loop: boolean?)
	local r = rigFor(model)
	if not r or not id or not Animations.Defs[id] then
		return
	end
	r.anim = { id = id, start = os.clock(), dur = dur or 2, loop = loop == true }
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
		RagdollVisual.play(model, id, dur, loop)
	end
end

---------------------------------------------------------------------------
-- Pose procedural
---------------------------------------------------------------------------
local function aimShoulder(model: Model, side: string, target: Vector3): CFrame?
	local torso = model:FindFirstChild("UpperTorso") :: BasePart?
	local motor = model:FindFirstChild(side .. "Shoulder", true) :: Motor6D?
	if not torso or not motor then
		return nil
	end
	local jointWorld = torso.CFrame * motor.C0
	local dir = jointWorld:VectorToObjectSpace(target - jointWorld.Position)
	if dir.Magnitude < 0.1 then
		return nil
	end
	return CFrame.fromRotationBetweenVectors(DOWN, dir.Unit)
end

local function targetPosition(model: Model, side: string): Vector3?
	local ov = model:FindFirstChild("Hand" .. side .. "Target") :: ObjectValue?
	local v = ov and ov.Value
	if not v then
		return nil
	end
	if v:IsA("BasePart") then
		return v.Position
	elseif v:IsA("Model") then
		local t = v:FindFirstChild("UpperTorso") :: BasePart?
		return t and t.Position
	end
	return nil
end

local function locomotion(r, model: Model, dt: number, t: number)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return {}
	end
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local st = model:GetAttribute("BodyState") or "Erguido"
	local sprint = model:GetAttribute("Sprint") == true
	r.phase += dt * (2 + speed * 0.62)
	local ph = r.phase
	local pose = {}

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
		local ref = STRIDE_REF[id] or 1
		if id == "A-04" then
			ref = Config.Body.SprintSpeed
		end
		local rate = if id == "A-01" then 1 else math.clamp(speed / ref, 0.6, 1.6)
		r.loco.phase += dt * rate
		pose = GA.pose(id, AnimationRules.localTime(id, r.loco.phase, Config), clip.duration) or {}
		if r.locoPrev then
			local w = AnimationRules.weight(id, t - r.loco.start, nil, Config)
			local pc = AnimationRules.clip(r.locoPrev.id, Config)
			local prev = GA.pose(
				r.locoPrev.id,
				AnimationRules.localTime(r.locoPrev.id, r.locoPrev.phase, Config),
				pc.duration
			) or {}
			pose = blendPoses(prev, pose, w)
			if w >= 1 then
				r.locoPrev = nil
			end
		end
		if st == "Agarrado" then
			pose = blendPoses(pose, GA.pose("A-14", t % 0.5, 0.5), 1) -- A-14 Forcejeo
		end
	end

	-- Manos: alcanzar, sujetar, abrazar.
	local carry = model:GetAttribute("Carry") or ""
	if carry == "Both" then
		blendPoses(pose, GA.pose("A-13", t % 0.8, 0.8), 1) -- A-13 Abrazo
	else
		for _, side in { "Left", "Right" } do
			local key = if side == "Left" then "L" else "R"
			local hs = model:GetAttribute("Hand" .. key)
			if hs == "Buscando" then
				pose[side .. "Shoulder"] = A(rad(85), 0, if side == "Left" then -0.1 else 0.1)
				pose[side .. "Elbow"] = A(0.1, 0, 0)
			elseif hs == "Sujetando" then
				local tp = targetPosition(model, key)
				local aim = tp and aimShoulder(model, side, tp)
				if aim then
					pose[side .. "Shoulder"] = aim
					pose[side .. "Elbow"] = A(0.15, 0, 0)
				end
			elseif hs == "Lanzando" then
				pose[side .. "Shoulder"] = A(rad(140), 0, 0)
			end
		end
	end

	-- Catapulta: lanzador con los brazos arriba; proyectil hecho una bola.
	local cat = model:GetAttribute("CatapultPhase")
	if cat == "Propuesta" or cat == "Carga" then
		blendPoses(pose, GA.pose("A-18", t % 0.4, 0.4), 1) -- A-18 Carga de catapulta
	elseif cat == "Proyectil" then
		blendPoses(pose, GA.pose("A-20", t % 0.6, 0.6), 1) -- A-20 Vuelo del proyectil
	end
	if model:GetAttribute("Wall") then
		pose.LeftShoulder = A(rad(10), 0, -rad(80))
		pose.RightShoulder = A(rad(10), 0, rad(80))
		pose.LeftHip = A(0, 0, -0.25)
		pose.RightHip = A(0, 0, 0.25)
		pose.Root = CFrame.new(0, -0.3, 0)
	end
	return pose
end

local function updateRig(r, dt: number, t: number)
	local model = r.model
	local st = model:GetAttribute("BodyState")
	if st == "Caido" then
		r.anim = nil
		return -- manda el ragdoll físico
	end
	local pose = locomotion(r, model, dt, t)
	local serverNow = Workspace:GetServerTimeNow()
	local playing = inPlay()

	-- [§2.25] Acción sellada por el servidor (Act/ActAt): A-07…A-11, A-17, A-19, A-21…A-30.
	local actAt = model:GetAttribute("ActAt")
	if actAt and actAt ~= r.lastActAt then
		r.lastActAt = actAt
		local id = AnimationRules.forAction(model:GetAttribute("Act") or "")
		if id and AnimationRules.allowed(id, playing, Config) and id ~= "A-18" then
			r.act = { id = id, serverAt = actAt }
		end
	end
	if r.act then
		local clip = AnimationRules.clip(r.act.id, Config)
		local el = serverNow - r.act.serverAt
		local w = AnimationRules.weight(r.act.id, el, nil, Config)
		if el > (clip.duration or 0) + (clip.blend and clip.blend[2] or 0) then
			r.act = nil
		elseif w > 0 then
			local ap = GA.pose(r.act.id, AnimationRules.localTime(r.act.id, el, Config), clip.duration)
			if ap then
				if clip.layer == "Aditiva" then
					addPose(pose, ap, w)
				else
					blendPoses(pose, ap, w)
				end
			end
		end
	end

	-- [§2.25] Gestos de la rueda A-31…A-38 (capa del torso); en juego se cancelan si se usa una mano.
	local gAt = model:GetAttribute("GestureAt")
	if gAt and gAt ~= r.lastGestAt then
		r.lastGestAt = gAt
		local id = AnimationRules.forAction(model:GetAttribute("Gesture") or "")
		if id then
			r.gest = { id = id, serverAt = gAt }
		end
	end
	if r.gest then
		local handsBusy = model:GetAttribute("HandL") == "Sujetando"
			or model:GetAttribute("HandR") == "Sujetando"
			or model:GetAttribute("HandL") == "Buscando"
			or model:GetAttribute("HandR") == "Buscando"
		local el = serverNow - r.gest.serverAt
		if not AnimationRules.gestureAllowed(handsBusy, playing) or el > 1.2 then
			r.gest = nil
		else
			local w = AnimationRules.weight(r.gest.id, el, nil, Config)
			blendPoses(pose, GA.pose(r.gest.id, math.min(el, 1), 1) or {}, w)
		end
	end

	-- [§2.25] A-40 Mirar el balón (procedural, capa de la cabeza).
	local folder = State.matchFolder()
	local ballRef = folder and folder:FindFirstChild("Ball")
	local ball = ballRef and (ballRef :: any).Value
	local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local st = model:GetAttribute("BodyState") or "Erguido"
	if ball and rootPart and (st == "Erguido" or st == "Agarrado") then
		local rel = rootPart.CFrame:PointToObjectSpace(ball.Position)
		local yaw = AnimationRules.lookAt(rel.X, rel.Z, 0, rad(60))
		r.look += (yaw - r.look) * (1 - math.exp(-dt * 6))
		pose.Neck = (pose.Neck or CFrame.identity) * GA.look(r.look * 0.8, 0)
	end

	-- [§2.21] Realce local: el cuerpo afectado se «infla» un instante (solo capa visual).
	if r.pulseAt >= 0 then
		local k = FeedbackRules.pulseScale(os.clock() - r.pulseAt, Config) - 1
		if k > 0 then
			pose.Root = (pose.Root or CFrame.identity) * CFrame.new(0, k * 4, 0)
			pose.LeftShoulder = (pose.LeftShoulder or CFrame.identity) * A(0, 0, -k * 6)
			pose.RightShoulder = (pose.RightShoulder or CFrame.identity) * A(0, 0, k * 6)
		else
			r.pulseAt = -1
		end
	end

	-- Animación del catálogo (anula las articulaciones que define).
	if r.anim then
		local elapsed = os.clock() - r.anim.start
		if elapsed > r.anim.dur and not r.anim.loop then
			r.anim = nil
		else
			local tt = if r.anim.loop then elapsed % r.anim.dur else elapsed
			local ap = Animations.pose(r.anim.id, tt, r.anim.dur)
			if ap then
				for k, v in ap do
					pose[k] = v
				end
			end
		end
	end

	-- Extremidades blandas: interpolación con retardo.
	local alpha = 1 - math.exp(-dt * 16)
	for name, motor in r.motors do
		local target = pose[name] or CFrame.identity
		local cur = r.current[name] or CFrame.identity
		local nextCf = cur:Lerp(target, alpha)
		r.current[name] = nextCf
		motor.Transform = nextCf
	end
end

-- [§2.21] Pulso visual del 5 % en 0,1 s sobre el cuerpo afectado (lo pide el FeedbackDirector).
function RagdollVisual.pulse(model: Model)
	local r = rigFor(model)
	if r then
		r.pulseAt = os.clock()
	end
end

function RagdollVisual.start()
	local function scan()
		local folder = State.actorsFolder()
		if not folder then
			return
		end
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and not rigs[m] then
				local r = rigFor(m)
				if r then
					-- Gestos: pequeño movimiento acompañando a la burbuja (DOC 04 §4.7).
					m:GetAttributeChangedSignal("GestureAt"):Connect(function()
						local g = m:GetAttribute("Gesture")
						if g == "Bien" or g == "Celebrar" then
							RagdollVisual.playSlot(m, "gesto")
						elseif g then
							RagdollVisual.play(m, "gesto_" .. g, 1.0)
						end
					end)
				end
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
