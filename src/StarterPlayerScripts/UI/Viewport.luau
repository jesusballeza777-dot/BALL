--[[
	Viewport — Blandito en 3D para el menú y el vestidor (DOC 05 "Menú: Blandito en 3D";
	DOC 12 §12.9 vestidor: vista 3D con giro y zoom, vista previa de animaciones, comparar).
	Usa el MISMO rig (Shared/BlanditoRig) y el MISMO CosmeticRenderer que el juego.
]]

local RunService = game:GetService("RunService")

local Viewport = {}
Viewport.__index = Viewport

local BlanditoRig, CosmeticRenderer, Animations

function Viewport.init(state, renderer, animations)
	BlanditoRig = require(state.Shared.BlanditoRig)
	CosmeticRenderer = renderer
	Animations = animations
end

function Viewport.new(parent: Instance, size: UDim2, position: UDim2?)
	local self = setmetatable({}, Viewport)
	local vf = Instance.new("ViewportFrame")
	vf.Size = size
	vf.Position = position or UDim2.new()
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(200, 190, 180)
	vf.LightColor = Color3.fromRGB(255, 245, 230)
	vf.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vf.Parent = parent
	local world = Instance.new("WorldModel")
	world.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.Parent = vf
	vf.CurrentCamera = cam
	self.frame = vf
	self.world = world
	self.camera = cam
	self.yaw = math.rad(200)
	self.zoom = 1
	self.anim = nil

	local model = BlanditoRig.build("Vista", {})
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
		end
	end
	model:SetAttribute("Team", "")
	model:SetAttribute("Cosmetics", "")
	model.Parent = world
	self.model = model
	self.motors = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") then
			self.motors[m.Name] = m
		end
	end

	-- Giro arrastrando y zoom con la rueda.
	local dragging = false
	vf.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
		end
	end)
	vf.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	vf.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			self.yaw -= input.Delta.X * 0.012
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			self.zoom = math.clamp(self.zoom - input.Position.Z * 0.1, 0.6, 1.5)
		end
	end)
	self.autoSpin = true
	self.conn = RunService.RenderStepped:Connect(function(dt)
		if not vf.Parent then
			self:destroy()
			return
		end
		if self.autoSpin and not dragging then
			self.yaw += dt * 0.25
		end
		local target = Vector3.new(0, 3.2, 0)
		local dist = 17 * self.zoom
		cam.CFrame =
			CFrame.lookAt(target + Vector3.new(math.sin(self.yaw) * dist, 1.2, math.cos(self.yaw) * dist), target)
		local pose = nil
		if self.anim then
			local e = os.clock() - self.anim.start
			if e > self.anim.dur then
				if self.anim.loop then
					self.anim.start = os.clock()
				else
					self.anim = nil
				end
			end
			if self.anim then
				pose = Animations.pose(self.anim.id, e % self.anim.dur, self.anim.dur)
			end
		end
		local t = os.clock()
		for name, m in self.motors do
			local cf = pose and pose[name]
			if not cf then
				if name == "LeftShoulder" then
					cf = CFrame.Angles(math.sin(t * 1.5) * 0.08, 0, -0.18)
				elseif name == "RightShoulder" then
					cf = CFrame.Angles(-math.sin(t * 1.5) * 0.08, 0, 0.18)
				elseif name == "Root" then
					cf = CFrame.new(0, math.sin(t * 2) * 0.05, 0)
				else
					cf = CFrame.identity
				end
			end
			m.Transform = cf
		end
	end)
	return self
end

-- [U-14] `mold` = molde a mostrar ("" o nil: Blandito clásico); `matchView` = «Así te verán en el partido».
-- Usa el mismo resolvedor de apariencia que el partido (CosmeticRenderer.buildPreview → build).
function Viewport:setLook(encoded: string, team: string?, mold: string?, matchView: boolean?, number: number?)
	self.model:SetAttribute("Cosmetics", encoded)
	self.model:SetAttribute("Team", team or "")
	self.model:SetAttribute("Mold", mold or "")
	self.model:SetAttribute("MatchView", matchView == true)
	self.model:SetAttribute("Number", number or 0)
	CosmeticRenderer.buildPreview(self.model)
end

function Viewport:play(id: string?, dur: number?, loop: boolean?)
	if id and Animations.Defs[id] then
		self.anim = { id = id, start = os.clock(), dur = dur or 2, loop = loop == true }
	else
		self.anim = nil
	end
end

function Viewport:destroy()
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	if self.frame then
		self.frame:Destroy()
	end
end

return Viewport
