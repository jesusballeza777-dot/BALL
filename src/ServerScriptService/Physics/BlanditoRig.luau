--[[
	BlanditoRig — construye el cuerpo físico de un Blandito (DOC 02 §2.6, DOC 03).

	Rig: R15 de 15 partes (humanoide de 15 partes) para cumplir la tarifa DevEx de adultos
	("R15 o Custom human-form characters con 12 limb parts") y permitir ragdoll nativo.
	Capas:
	  1. Raíz física y manos con autoridad del servidor y hitbox IDÉNTICA para todos (aquí).
	  2. Extremidades blandas, que son visuales (StarterPlayerScripts/RagdollVisual).
	  3. Accesorios sin masa ni colisión (StarterPlayerScripts/CosmeticRenderer).
	Silueta: cabeza grande, torso de saco, manoplas muy legibles y piernas cortas.
	La geometría de este módulo es la misma para todos: ningún cosmético la modifica (QA-05).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local BlanditoRig = {}

-- Partes: tamaño y centro (rig de pie, suelo en y = 0, mirando a −Z; derecha = +X).
local PARTS = {
	HumanoidRootPart = { size = Vector3.new(2, 1.6, 1), pos = Vector3.new(0, 1.75, 0) },
	LowerTorso = { size = Vector3.new(2.0, 0.6, 1.25), pos = Vector3.new(0, 1.75, 0) },
	UpperTorso = { size = Vector3.new(2.4, 1.6, 1.45), pos = Vector3.new(0, 2.85, 0) },
	Head = { size = Vector3.new(2.6, 2.6, 2.6), pos = Vector3.new(0, 4.85, 0), ball = true },
	LeftUpperArm = { size = Vector3.new(0.6, 0.7, 0.6), pos = Vector3.new(-1.5, 3.1, 0) },
	LeftLowerArm = { size = Vector3.new(0.55, 0.6, 0.55), pos = Vector3.new(-1.5, 2.45, 0) },
	LeftHand = { size = Vector3.new(1.0, 1.0, 1.0), pos = Vector3.new(-1.5, 1.75, 0), ball = true },
	RightUpperArm = { size = Vector3.new(0.6, 0.7, 0.6), pos = Vector3.new(1.5, 3.1, 0) },
	RightLowerArm = { size = Vector3.new(0.55, 0.6, 0.55), pos = Vector3.new(1.5, 2.45, 0) },
	RightHand = { size = Vector3.new(1.0, 1.0, 1.0), pos = Vector3.new(1.5, 1.75, 0), ball = true },
	LeftUpperLeg = { size = Vector3.new(0.8, 0.6, 0.8), pos = Vector3.new(-0.55, 1.15, 0) },
	LeftLowerLeg = { size = Vector3.new(0.75, 0.55, 0.75), pos = Vector3.new(-0.55, 0.575, 0) },
	LeftFoot = { size = Vector3.new(0.85, 0.3, 1.1), pos = Vector3.new(-0.55, 0.15, -0.1) },
	RightUpperLeg = { size = Vector3.new(0.8, 0.6, 0.8), pos = Vector3.new(0.55, 1.15, 0) },
	RightLowerLeg = { size = Vector3.new(0.75, 0.55, 0.75), pos = Vector3.new(0.55, 0.575, 0) },
	RightFoot = { size = Vector3.new(0.85, 0.3, 1.1), pos = Vector3.new(0.55, 0.15, -0.1) },
}
BlanditoRig.Parts = PARTS

-- Articulaciones: {nombre, Part0, Part1, posición mundial de la articulación}
local JOINTS = {
	{ "Root", "HumanoidRootPart", "LowerTorso", Vector3.new(0, 1.75, 0) },
	{ "Waist", "LowerTorso", "UpperTorso", Vector3.new(0, 2.05, 0) },
	{ "Neck", "UpperTorso", "Head", Vector3.new(0, 3.65, 0) },
	{ "LeftShoulder", "UpperTorso", "LeftUpperArm", Vector3.new(-1.5, 3.35, 0) },
	{ "LeftElbow", "LeftUpperArm", "LeftLowerArm", Vector3.new(-1.5, 2.75, 0) },
	{ "LeftWrist", "LeftLowerArm", "LeftHand", Vector3.new(-1.5, 2.15, 0) },
	{ "RightShoulder", "UpperTorso", "RightUpperArm", Vector3.new(1.5, 3.35, 0) },
	{ "RightElbow", "RightUpperArm", "RightLowerArm", Vector3.new(1.5, 2.75, 0) },
	{ "RightWrist", "RightLowerArm", "RightHand", Vector3.new(1.5, 2.15, 0) },
	{ "LeftHip", "LowerTorso", "LeftUpperLeg", Vector3.new(-0.55, 1.45, 0) },
	{ "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", Vector3.new(-0.55, 0.85, 0) },
	{ "LeftAnkle", "LeftLowerLeg", "LeftFoot", Vector3.new(-0.55, 0.3, 0) },
	{ "RightHip", "LowerTorso", "RightUpperLeg", Vector3.new(0.55, 1.45, 0) },
	{ "RightKnee", "RightUpperLeg", "RightLowerLeg", Vector3.new(0.55, 0.85, 0) },
	{ "RightAnkle", "RightLowerLeg", "RightFoot", Vector3.new(0.55, 0.3, 0) },
}
BlanditoRig.Joints = JOINTS

-- Límites del ragdoll ligero (solo 6 articulaciones: presupuesto < 40 constraints, DOC 06 §6.4).
local SOCKET_LIMITS = {
	Neck = { upper = 40, twist = 30 },
	Waist = { upper = 35, twist = 25 },
	LeftShoulder = { upper = 95, twist = 60 },
	RightShoulder = { upper = 95, twist = 60 },
	LeftHip = { upper = 60, twist = 20 },
	RightHip = { upper = 60, twist = 20 },
}

BlanditoRig.HipHeight = PARTS.HumanoidRootPart.pos.Y - PARTS.HumanoidRootPart.size.Y / 2

local function mat(name: string, fallback: Enum.Material): Enum.Material
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else fallback
end

--[[
	Construye el modelo. `opts.color` es el color base de la tela (fallback visual si el cliente
	aún no ha dibujado los cosméticos). Devuelve model, parts, motors, sockets, attachments.
]]
function BlanditoRig.build(name: string, opts: { color: Color3?, teamColor: Color3? }?)
	local o = opts or {}
	local model = Instance.new("Model")
	model.Name = name

	local parts: { [string]: BasePart } = {}
	for partName, def in PARTS do
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = def.size
		p.CFrame = CFrame.new(def.pos)
		p.Shape = if def.ball then Enum.PartType.Ball else Enum.PartType.Block
		p.Material = mat("Fabric", Enum.Material.SmoothPlastic)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Color = if string.find(partName, "Hand") and o.teamColor then o.teamColor else (o.color or Color3.fromRGB(226, 205, 160))
		p.CanCollide = partName ~= "HumanoidRootPart"
		p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.6, 0.1, 1, 1)
		p.CollisionGroup = "TB_Character"
		if partName == "HumanoidRootPart" then
			p.Transparency = 1
		end
		p.Parent = model
		parts[partName] = p
	end
	model.PrimaryPart = parts.HumanoidRootPart

	local motors: { [string]: Motor6D } = {}
	local sockets: { [string]: BallSocketConstraint } = {}
	for _, j in JOINTS do
		local jName, p0n, p1n, worldPos = j[1], j[2], j[3], j[4]
		local p0, p1 = parts[p0n], parts[p1n]
		local m6 = Instance.new("Motor6D")
		m6.Name = jName
		m6.Part0 = p0
		m6.Part1 = p1
		m6.C0 = CFrame.new(worldPos - PARTS[p0n].pos)
		m6.C1 = CFrame.new(worldPos - PARTS[p1n].pos)
		m6.Parent = p1
		motors[jName] = m6

		local lim = SOCKET_LIMITS[jName]
		if lim then
			local a0 = Instance.new("Attachment")
			a0.Name = jName .. "RagA0"
			a0.CFrame = m6.C0
			a0.Parent = p0
			local a1 = Instance.new("Attachment")
			a1.Name = jName .. "RagA1"
			a1.CFrame = m6.C1
			a1.Parent = p1
			local bs = Instance.new("BallSocketConstraint")
			bs.Name = jName .. "Ragdoll"
			bs.Attachment0 = a0
			bs.Attachment1 = a1
			bs.LimitsEnabled = true
			bs.UpperAngle = lim.upper
			bs.TwistLimitsEnabled = true
			bs.TwistLowerAngle = -lim.twist
			bs.TwistUpperAngle = lim.twist
			bs.Enabled = false
			bs.Parent = p1
			sockets[jName] = bs
		end
	end

	-- Anclajes de agarre (manos) y de ser agarrado (pecho/espalda).
	local attach = {}
	local function att(partName: string, aName: string, offset: Vector3)
		local a = Instance.new("Attachment")
		a.Name = aName
		a.Position = offset
		a.Parent = parts[partName]
		attach[aName] = a
		return a
	end
	att("LeftHand", "GripL", Vector3.new(0, -0.1, 0))
	att("RightHand", "GripR", Vector3.new(0, -0.1, 0))
	att("UpperTorso", "Chest", Vector3.new(0, 0, 0))
	att("HumanoidRootPart", "RootAtt", Vector3.zero)
	att("HumanoidRootPart", "LiftAtt", Vector3.new(0, Config.Catapult.LiftHeight, 0.6))
	-- Anclajes de cosméticos (los usa el cliente; nombres estándar de Roblox).
	att("Head", "HatAttachment", Vector3.new(0, PARTS.Head.size.Y / 2, 0))
	att("Head", "FaceFrontAttachment", Vector3.new(0, 0, -PARTS.Head.size.Z / 2))
	att("UpperTorso", "NeckAttachment", Vector3.new(0, PARTS.UpperTorso.size.Y / 2, 0))
	att("UpperTorso", "BodyFrontAttachment", Vector3.new(0, 0, -PARTS.UpperTorso.size.Z / 2))
	att("UpperTorso", "BodyBackAttachment", Vector3.new(0, 0, PARTS.UpperTorso.size.Z / 2))
	att("LowerTorso", "WaistCenterAttachment", Vector3.new(0, 0, 0))
	att("LeftLowerArm", "LeftWristAttachment", Vector3.new(0, -0.25, 0))
	att("RightLowerArm", "RightWristAttachment", Vector3.new(0, -0.25, 0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = BlanditoRig.HipHeight
	hum.WalkSpeed = Config.Body.RunSpeed
	hum.UseJumpPower = true
	hum.JumpPower = Config.Body.JumpPower
	hum.AutomaticScalingEnabled = false
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.MaxHealth = 100
	hum.Health = 100
	hum.Parent = model
	BlanditoRig.configureStates(hum)

	local animator = Instance.new("Animator")
	animator.Parent = hum

	model:SetAttribute("TB_Blandito", true)
	return model, parts, motors, sockets, attach, hum
end

-- Estados del Humanoid que TRAPOBALL gestiona por su cuenta (se aplica en servidor y cliente dueño).
function BlanditoRig.configureStates(hum: Humanoid)
	local disable = {
		Enum.HumanoidStateType.FallingDown,
		Enum.HumanoidStateType.Ragdoll,
		Enum.HumanoidStateType.Climbing,
		Enum.HumanoidStateType.Seated,
		Enum.HumanoidStateType.Swimming,
		Enum.HumanoidStateType.Dead,
	}
	for _, st in disable do
		pcall(function()
			hum:SetStateEnabled(st, false)
		end)
	end
end

-- Posiciona el modelo de pie sobre un CFrame de suelo.
function BlanditoRig.placeAt(model: Model, floorCFrame: CFrame)
	local root = model.PrimaryPart :: BasePart
	local target = floorCFrame * CFrame.new(0, PARTS.HumanoidRootPart.pos.Y, 0)
	model:PivotTo(target * root.CFrame:ToObjectSpace(model:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

BlanditoRig.LimbNames = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}

return BlanditoRig
