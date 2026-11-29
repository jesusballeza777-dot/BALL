--[[
	MobileControls — controles táctiles (DOC 05 §5.8, Vol. II; riesgo R-04 «mala experiencia en móvil»).

	· Joystick en la mitad izquierda: más allá del 85 % de su radio (aro rojo) = sprint (E-07).
	· Botones «I» y «D» de 72 px con AGARRE FIJO por defecto (D-26): la mano se queda cerrada hasta volver a
	  pulsar su botón o lanzar. El pulgar izquierdo nunca deja el joystick.
	· Botón Lanzar: mantener para cargar, arrastrar para ajustar ±15°, soltar. Catapulta en tres toques:
	  «I» sobre el compañero, «D» sobre el mismo compañero, mantener Lanzar y soltar.
	· Placaje, Salto, Gestos (mantener = marcar el balón) y Menú (con «Desatascar»). Sin gestos ocultos.
	· Tablet: botones un 15 % más grandes. Área táctil mínima de 44 px (§5.6).
]]

local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local MobileControls = {}

local State, Input
local gui: ScreenGui
local sprintRing: UIStroke

-- La cámara la consulta InputController (inclinación para la catapulta); aquí no hace falta.
function MobileControls.init(state, input, _camera)
	State = state
	Input = input
end

-- Tablet: pantalla grande con táctil (DOC 05 §5.8).
local function scale(): number
	local cam = Workspace.CurrentCamera
	local isTablet = cam and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) >= 700
	return if isTablet then State.Config.Controls.TabletButtonScale else 1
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

-- Botón de mano: con agarre fijo, cada toque cierra o abre la mano; sin él, mantener = agarrar.
local function handButton(parent, side: string, pos: UDim2)
	local size = math.max(State.Config.UI.MobileHandButton * scale(), State.Config.Controls.MinTouchTarget)
	local b = circle(parent, size, pos, State.Config.UI.Brand.RojoTrapo, side == "L" and "I" or "D")
	local activeInput: InputObject? = nil
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not activeInput then
			activeInput = input
			Input.pressHand(side)
			b.BackgroundTransparency = if Input.isHandDown(side) then 0 else 0.15
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input ~= activeInput then
			return
		end
		activeInput = nil
		Input.releaseHand(side)
		b.BackgroundTransparency = if Input.isHandDown(side) then 0 else 0.15
	end)
	return b
end

-- Botón Lanzar: mantener para cargar, arrastrar para ajustar ±15°, soltar para lanzar.
local function throwButton(parent, pos: UDim2)
	local size = 64 * scale()
	local b = circle(parent, size, pos, State.Config.UI.Brand.AmarilloBoton, "🎯")
	local activeInput: InputObject? = nil
	local startX = 0
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not activeInput then
			activeInput = input
			startX = input.Position.X
			b.BackgroundTransparency = 0
			Input.throwPress()
		end
	end)
	UserInputService.TouchMoved:Connect(function(input)
		if input == activeInput then
			local dx = input.Position.X - startX
			Input.setThrowAim(dx / 6) -- 6 px por grado, acotado a ±15°
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input ~= activeInput then
			return
		end
		activeInput = nil
		b.BackgroundTransparency = 0.15
		Input.throwRelease()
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
	local k = scale()

	-- Joystick (mitad izquierda): aro rojo = sprint.
	local base = Instance.new("Frame")
	base.Size = UDim2.fromOffset(150 * k, 150 * k)
	base.Position = UDim2.new(0, 40, 1, -190 * k)
	base.BackgroundColor3 = Color3.new(0, 0, 0)
	base.BackgroundTransparency = 0.7
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.5, 0)
	bc.Parent = base
	sprintRing = Instance.new("UIStroke")
	sprintRing.Thickness = 4
	sprintRing.Color = Color3.fromRGB(255, 255, 255)
	sprintRing.Transparency = 0.6
	sprintRing.Parent = base
	base.Parent = gui
	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(64 * k, 64 * k)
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
		local sprinting = Input.touchSprinting()
		sprintRing.Color = if sprinting then State.Config.UI.Brand.RojoTrapo else Color3.fromRGB(255, 255, 255)
		sprintRing.Transparency = if sprinting then 0 else 0.6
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
			sprintRing.Color = Color3.fromRGB(255, 255, 255)
			sprintRing.Transparency = 0.6
		end
	end)

	-- Distribución del §5.8: manos simétricas abajo a la derecha, Lanzar y Placaje encima.
	handButton(gui, "L", UDim2.new(1, -230 * k, 1, -120 * k))
	handButton(gui, "R", UDim2.new(1, -110 * k, 1, -120 * k))
	throwButton(gui, UDim2.new(1, -110 * k, 1, -215 * k))
	local tackle = circle(gui, 60 * k, UDim2.new(1, -230 * k, 1, -215 * k), State.Config.Teams.A.color, "💥")
	tackle.Activated:Connect(Input.tackle)
	local jump = circle(gui, 56 * k, UDim2.new(1, -40 * k, 1, -175 * k), State.Config.UI.Brand.AzulVaquero, "⤒")
	jump.Activated:Connect(Input.jump)
	local gest = circle(gui, 48 * k, UDim2.new(1, -60 * k, 1, -300 * k), Color3.fromRGB(120, 80, 190), "☺")
	gest.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			Input.gesturePress(Enum.KeyCode.G)
		end
	end)
	gest.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			Input.gestureRelease()
		end
	end)
	local menu = circle(gui, 44, UDim2.new(0, 34, 0, 34), State.Config.UI.Brand.Tinta, "≡")
	menu.Activated:Connect(function()
		if Input.Menu then
			Input.Menu()
		end
	end)

	UserInputService.LastInputTypeChanged:Connect(function(t)
		gui.Enabled = t == Enum.UserInputType.Touch
			or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	end)
	return gui
end

function MobileControls.setVisible(v: boolean)
	if gui then
		gui.Enabled = v and UserInputService.TouchEnabled
	end
end

return MobileControls
