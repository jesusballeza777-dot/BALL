--[[
	Emblem — dibuja un emblema combinatorio de club (DOC 04 §4.5: 40 símbolos, 12 formas,
	16 colores, 10 patrones; sin dibujo libre).
	emblem = { shape, symbol, pattern, colors = { fondo, símbolo, acento } }
]]

local Emblem = {}

local EmblemRules

function Emblem.init(state)
	EmblemRules = require(state.Shared.Logic.EmblemRules)
end

local SHAPE_GLYPH = {
	Hexagono = "⬢",
	Estrella = "★",
	Corazon = "♥",
	Triangulo = "▲",
	Nube = "☁",
}

local function color(i: number): Color3
	return EmblemRules.Colors[math.clamp(i or 1, 1, #EmblemRules.Colors)]
end

local function patternLayer(parent: Frame, pattern: string, accent: Color3)
	local function f(pos, size, rot)
		local fr = Instance.new("Frame")
		fr.BackgroundColor3 = accent
		fr.BorderSizePixel = 0
		fr.AnchorPoint = Vector2.new(0.5, 0.5)
		fr.Position = pos
		fr.Size = size
		fr.Rotation = rot or 0
		fr.Parent = parent
		return fr
	end
	if pattern == "Rayas" then
		for i = 0, 4 do
			f(UDim2.fromScale(0.5, (i + 0.5) / 5), UDim2.fromScale(1, 0.09))
		end
	elseif pattern == "Lunares" then
		for i = 0, 2 do
			for j = 0, 2 do
				local d = f(UDim2.fromScale((i + 0.5) / 3, (j + 0.5) / 3), UDim2.fromScale(0.12, 0.12))
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0.5, 0)
				c.Parent = d
			end
		end
	elseif pattern == "Cuadros" then
		for i = 0, 3 do
			for j = 0, 3 do
				if (i + j) % 2 == 0 then
					f(UDim2.fromScale((i + 0.5) / 4, (j + 0.5) / 4), UDim2.fromScale(0.25, 0.25))
				end
			end
		end
	elseif pattern == "Diagonal" then
		f(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.6, 0.22), 45)
	elseif pattern == "Mitad" then
		f(UDim2.fromScale(0.75, 0.5), UDim2.fromScale(0.5, 1))
	elseif pattern == "Borde" then
		local st = Instance.new("UIStroke")
		st.Color = accent
		st.Thickness = 6
		st.Parent = parent
	elseif pattern == "Cruz" then
		f(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 0.2))
		f(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.2, 1))
	elseif pattern == "Banda" then
		f(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 0.32))
	elseif pattern == "Degradado" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(parent.BackgroundColor3, accent)
		g.Rotation = 90
		g.Parent = parent
	end
end

function Emblem.render(parent: Instance, emblem, size: UDim2?, position: UDim2?): Frame
	local e = emblem or EmblemRules.default()
	local shapeName = EmblemRules.Shapes[e.shape] or "Escudo"
	local bg, fg, accent = color(e.colors[1]), color(e.colors[2]), color(e.colors[3])
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = size or UDim2.fromOffset(96, 96)
	holder.Position = position or UDim2.new()
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.Parent = holder
	holder.Parent = parent

	local glyphShape = SHAPE_GLYPH[shapeName]
	if glyphShape then
		local g = Instance.new("TextLabel")
		g.BackgroundTransparency = 1
		g.Size = UDim2.fromScale(1.15, 1.15)
		g.Position = UDim2.fromScale(0.5, 0.5)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Text = glyphShape
		g.TextScaled = true
		g.TextColor3 = bg
		g.Font = Enum.Font.GothamBlack
		g.Parent = holder
	else
		local body = Instance.new("Frame")
		body.BackgroundColor3 = bg
		body.BorderSizePixel = 0
		body.ClipsDescendants = true
		body.AnchorPoint = Vector2.new(0.5, 0.5)
		body.Position = UDim2.fromScale(0.5, 0.5)
		body.Size = UDim2.fromScale(0.9, 0.9)
		local corner = Instance.new("UICorner")
		if shapeName == "Circulo" or shapeName == "Anillo" then
			corner.CornerRadius = UDim.new(0.5, 0)
		elseif shapeName == "Redondeado" then
			corner.CornerRadius = UDim.new(0.22, 0)
		elseif shapeName == "Pildora" then
			corner.CornerRadius = UDim.new(0.5, 0)
			body.Size = UDim2.fromScale(0.95, 0.62)
		elseif shapeName == "Escudo" then
			corner.CornerRadius = UDim.new(0.3, 0)
			body.Size = UDim2.fromScale(0.82, 0.92)
		elseif shapeName == "Rombo" then
			body.Rotation = 45
			body.Size = UDim2.fromScale(0.68, 0.68)
		else
			corner.CornerRadius = UDim.new(0.06, 0)
		end
		corner.Parent = body
		body.Parent = holder
		patternLayer(body, EmblemRules.Patterns[e.pattern] or "Liso", accent)
		if shapeName == "Anillo" then
			local st = Instance.new("UIStroke")
			st.Color = accent
			st.Thickness = 5
			st.Parent = body
		end
	end
	local sym = Instance.new("TextLabel")
	sym.BackgroundTransparency = 1
	sym.Size = UDim2.fromScale(0.55, 0.55)
	sym.AnchorPoint = Vector2.new(0.5, 0.5)
	sym.Position = UDim2.fromScale(0.5, 0.5)
	sym.Text = EmblemRules.Symbols[e.symbol] or "★"
	sym.TextScaled = true
	sym.TextColor3 = fg
	sym.Font = Enum.Font.GothamBlack
	sym.ZIndex = 3
	sym.Parent = holder
	return holder
end

return Emblem
