--[[
	Theme — sistema visual de la interfaz: tela, costuras y botones grandes.
	Colores de marca (rojo Trapoball), tipografía redondeada (Fredoka) y componentes reutilizables.
	Accesibilidad (DOC 05): tamaños grandes, alto contraste, escala de UI 80–140 % en UIRoot.
]]

local TweenService = game:GetService("TweenService")

local T = {}

T.C = {
	red = Color3.fromRGB(176, 38, 47),
	redDark = Color3.fromRGB(120, 22, 30),
	cream = Color3.fromRGB(251, 244, 230),
	paper = Color3.fromRGB(255, 251, 243),
	ink = Color3.fromRGB(42, 35, 38),
	muted = Color3.fromRGB(120, 108, 104),
	gold = Color3.fromRGB(246, 196, 60),
	green = Color3.fromRGB(70, 170, 100),
	blue = Color3.fromRGB(38, 118, 222),
	orange = Color3.fromRGB(238, 112, 38),
	white = Color3.fromRGB(255, 255, 255),
	shadow = Color3.fromRGB(0, 0, 0),
	locked = Color3.fromRGB(190, 182, 176),
}

T.Font = {
	title = Enum.Font.FredokaOne,
	body = Enum.Font.GothamMedium,
	bold = Enum.Font.GothamBold,
}

local clickSound: ((string) -> ())? = nil
function T.setClickSound(fn)
	clickSound = fn
end

function T.new(className: string, props: { [string]: any }?, children: { Instance }?)
	local inst = Instance.new(className)
	for k, v in props or {} do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function T.corner(inst: Instance, r: number?)
	return T.new("UICorner", { CornerRadius = UDim.new(0, r or 14), Parent = inst })
end

function T.stroke(inst: Instance, color: Color3?, thickness: number?, transparency: number?)
	return T.new("UIStroke", {
		Color = color or T.C.ink,
		Thickness = thickness or 2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = inst,
	})
end

function T.pad(inst: Instance, px: number)
	return T.new("UIPadding", {
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
		Parent = inst,
	})
end

function T.list(inst: Instance, horizontal: boolean?, padding: number?, align: Enum.HorizontalAlignment?)
	return T.new("UIListLayout", {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, padding or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Parent = inst,
	})
end

function T.grid(inst: Instance, cell: UDim2, padding: number?)
	return T.new("UIGridLayout", {
		CellSize = cell,
		CellPadding = UDim2.fromOffset(padding or 8, padding or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = inst,
	})
end

function T.label(parent: Instance?, text: string, size: number?, props: { [string]: any }?)
	local l = T.new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size or 18,
		Font = T.Font.body,
		TextColor3 = T.C.ink,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, (size or 18) + 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

function T.title(parent: Instance?, text: string, size: number?, props: { [string]: any }?)
	local l = T.label(parent, text, size or 28, props)
	l.Font = T.Font.title
	return l
end

-- Panel de tela con costura (borde doble discontinuo simulado).
function T.panel(parent: Instance?, props: { [string]: any }?)
	local f = T.new("Frame", {
		BackgroundColor3 = T.C.cream,
		BorderSizePixel = 0,
		Parent = parent,
	})
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	T.corner(f, 18)
	T.stroke(f, T.C.red, 3)
	local seam = T.new("Frame", {
		Name = "Costura",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		ZIndex = f.ZIndex,
		Parent = f,
	})
	T.corner(seam, 14)
	local st = T.stroke(seam, T.C.red, 1.5, 0.55)
	st.LineJoinMode = Enum.LineJoinMode.Round
	return f
end

function T.tween(inst: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local tw =
		TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function T.button(parent: Instance?, text: string, props: { [string]: any }?, onClick: (() -> ())?)
	local b = T.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = T.C.red,
		Text = text,
		TextColor3 = T.C.white,
		Font = T.Font.title,
		TextSize = 22,
		Size = UDim2.fromOffset(180, 52),
		Parent = parent,
	})
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	T.corner(b, 16)
	local st = T.stroke(b, T.C.white, 2, 0.4)
	local scale = T.new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		T.tween(scale, 0.12, { Scale = 1.05 })
		st.Transparency = 0
	end)
	b.MouseLeave:Connect(function()
		T.tween(scale, 0.12, { Scale = 1 })
		st.Transparency = 0.4
	end)
	b.MouseButton1Down:Connect(function()
		T.tween(scale, 0.06, { Scale = 0.96 })
	end)
	b.Activated:Connect(function()
		T.tween(scale, 0.1, { Scale = 1 })
		if clickSound then
			clickSound("clic")
		end
		if onClick then
			onClick()
		end
	end)
	return b
end

function T.chip(parent: Instance?, text: string, color: Color3?, props: { [string]: any }?)
	local c = T.new("TextLabel", {
		BackgroundColor3 = color or T.C.ink,
		TextColor3 = T.C.white,
		Text = text,
		Font = T.Font.bold,
		TextSize = 14,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		Parent = parent,
	})
	for k, v in props or {} do
		(c :: any)[k] = v
	end
	T.corner(c, 12)
	T.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = c })
	return c
end

function T.scroll(parent: Instance?, props: { [string]: any }?)
	local s = T.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = T.C.red,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = parent,
	})
	for k, v in props or {} do
		(s :: any)[k] = v
	end
	return s
end

-- Barra de progreso con costuras (también la "costura del brazalete" de resistencia).
function T.bar(parent: Instance?, color: Color3?, props: { [string]: any }?)
	local bg = T.new("Frame", {
		BackgroundColor3 = Color3.fromRGB(225, 214, 200),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 14),
		Parent = parent,
	})
	for k, v in props or {} do
		(bg :: any)[k] = v
	end
	T.corner(bg, 7)
	local fill = T.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = color or T.C.red,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Parent = bg,
	})
	T.corner(fill, 7)
	return bg, fill
end

-- Ventana modal estándar con título y botón de cerrar.
function T.modal(parent: Instance, title: string, size: UDim2?, onClose: (() -> ())?)
	local shade = T.new("TextButton", {
		Name = "Modal",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = T.C.shadow,
		BackgroundTransparency = 0.45,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20,
		Parent = parent,
	})
	local win = T.panel(shade, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = size or UDim2.new(0.82, 0, 0.82, 0),
		ZIndex = 21,
	})
	T.new("UISizeConstraint", { MaxSize = Vector2.new(1180, 760), Parent = win })
	local head = T.title(
		win,
		title,
		30,
		{ Position = UDim2.fromOffset(24, 14), Size = UDim2.new(1, -120, 0, 40), ZIndex = 22, TextColor3 = T.C.red }
	)
	head.TextXAlignment = Enum.TextXAlignment.Left
	local close = T.button(
		win,
		"✕",
		{ Size = UDim2.fromOffset(46, 46), Position = UDim2.new(1, -60, 0, 12), ZIndex = 22, TextSize = 24 },
		function()
			shade:Destroy()
			if onClose then
				onClose()
			end
		end
	)
	close.Name = "Cerrar"
	local body = T.new("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 66),
		Size = UDim2.new(1, -40, 1, -84),
		ZIndex = 22,
		Parent = win,
	})
	return shade, body, win
end

return T
