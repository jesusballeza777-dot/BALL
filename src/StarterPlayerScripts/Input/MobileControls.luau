--[[
	MobileControls — controles táctiles (DOC 05; diseño desde móvil, DOC 09 riesgo «Mal móvil»).

	· Joystick a la izquierda.
	· Botones I/D de 72 px (simétricos) + Placaje, Salto y Gestos a la derecha.
	· Lanzar = deslizar el botón de la mano: la dirección del deslizamiento es la del lanzamiento.
]]

local UserInputService = game:GetService("UserInputService")

local MobileControls = {}

local State, Input, CameraController
local gui: ScreenGui

function MobileControls.init(state, input, camera)
	State = state
	Input = input
	CameraController = camera
end

local function circle(parent: Instance, size: number, pos: UDim2, color: Color3, text: string, anchor: Vector2?)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(size, size)
	b.Position = pos
	b.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.15
	b.Text = text
	b.TextScaled = true
	b.Font = Enum.Font.FredokaOne
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(255, 255, 255)
	s.Transparency = 0.3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.22, 0)
	pad.PaddingBottom = UDim.new(0.22, 0)
	pad.Parent = b
	b.Parent = parent
	return b
end

-- Botón de mano: mantener = agarrar; deslizar y soltar = lanzar en esa dirección.
local function handButton(parent, side: string, pos: UDim2)
	local size = State.Config.UI.MobileHandButton
	local b = circle(parent, size, pos, Color3.fromRGB(176, 38, 47), side == "L" and "I" or "D")
	local startPos: Vector2? = nil
	local activeInput: InputObject? = nil
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not activeInput then
			activeInput = input
			startPos = Vector2.new(input.Position.X, input.Position.Y)
			b.BackgroundTransparency = 0
			Input.pressHand(side)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input ~= activeInput then
			return
		end
		activeInput = nil
		b.BackgroundTransparency = 0.15
		local endPos = Vector2.new(input.Position.X, input.Position.Y)
		local d = endPos - (startPos or endPos)
		local throwDir = nil
		if d.Magnitude > 24 then
			local fwd = CameraController.flatLook()
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			throwDir = (fwd * -d.Unit.Y + right * d.Unit.X).Unit
		end
		if State.settings.toggleHands then
			Input.pressHand(side, throwDir)
		else
			Input.releaseHand(side, throwDir)
		end
	end)
	return b
end

function MobileControls.build(parent: Instance)
	gui = Instance.new("ScreenGui")
	gui.Name = "TB_Mobile"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Enabled = UserInputService.TouchEnabled
	gui.Parent = parent

	-- Joystick virtual.
	local base = Instance.new("Frame")
	base.Size = UDim2.fromOffset(150, 150)
	base.Position = UDim2.new(0, 40, 1, -190)
	base.BackgroundColor3 = Color3.new(0, 0, 0)
	base.BackgroundTransparency = 0.7
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.5, 0)
	bc.Parent = base
	base.Parent = gui
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(64, 64)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BackgroundTransparency = 0.2
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(0.5, 0)
	kc.Parent = knob
	knob.Parent = base
	local stickInput: InputObject? = nil
	local function updateStick(input: InputObject)
		local center = base.AbsolutePosition + base.AbsoluteSize / 2
		local d = Vector2.new(input.Position.X, input.Position.Y) - center
		local r = base.AbsoluteSize.X / 2
		if d.Magnitude > r then
			d = d.Unit * r
		end
		knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
		Input.setTouchMove(Vector2.new(d.X / r, -d.Y / r))
	end
	base.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			stickInput = input
			updateStick(input)
		end
	end)
	UserInputService.TouchMoved:Connect(function(input)
		if input == stickInput then
			updateStick(input)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == stickInput then
			stickInput = nil
			knob.Position = UDim2.fromScale(0.5, 0.5)
			Input.setTouchMove(Vector2.zero)
		end
	end)

	-- Manos simétricas, más acción.
	handButton(gui, "L", UDim2.new(1, -230, 1, -120))
	handButton(gui, "R", UDim2.new(1, -110, 1, -120))
	local tackle = circle(gui, 60, UDim2.new(1, -170, 1, -215), Color3.fromRGB(238, 112, 38), "💥")
	tackle.Activated:Connect(Input.tackle)
	local jump = circle(gui, 60, UDim2.new(1, -60, 1, -215), Color3.fromRGB(38, 118, 222), "⤒")
	jump.Activated:Connect(Input.jump)
	local gest = circle(gui, 48, UDim2.new(1, -60, 1, -300), Color3.fromRGB(120, 80, 190), "💬")
	gest.Activated:Connect(function()
		if Input.Gesture then
			Input.Gesture(Enum.KeyCode.G)
		end
	end)

	UserInputService.LastInputTypeChanged:Connect(function(t)
		gui.Enabled = t == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	end)
	return gui
end

function MobileControls.setVisible(v: boolean)
	if gui then
		gui.Enabled = v and UserInputService.TouchEnabled
	end
end

return MobileControls
