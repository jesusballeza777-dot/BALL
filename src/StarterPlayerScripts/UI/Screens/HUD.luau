--[[
	HUD — interfaz en partido (DOC 05 Pantallas).

	"HUD: marcador y reloj, flecha del balón, iconos de posición, tarjeta de falta de 1,5 s y
	resistencia en el brazalete." Además: manos (estado de cada mano), arco de la catapulta,
	avisos del estadio, banquillo, cuenta atrás del saque y burbujas de gestos.
	Caos legible (Pilar 1): siempre se entiende por qué ocurrió algo.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HUD = {}

local State, T, Config, MatchClock, CatapultLogic, Geometry
local root: Frame
local refs = {}
local billboards: { [Model]: BillboardGui } = {}
local arcParts: { BasePart } = {}

function HUD.init(state, theme)
	State = state
	T = theme
	Config = state.Config
	MatchClock = require(state.Shared.Logic.MatchClock)
	CatapultLogic = require(state.Shared.Logic.CatapultLogic)
	Geometry = require(state.Shared.Util.Geometry)
end

local POS_ICON = { Ancla = "⚓", Muelle = "🌀", Corredor = "⚡" }
local HAND_ICON = { Libre = "✋", Balon = "⚽", Companero = "🤝", Rival = "✊", Estructura = "🪢" }

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function teamBox(parent: Instance, team: string, order: number)
	local cfg = Config.Teams[team]
	local box = T.new("Frame", { BackgroundColor3 = cfg.color, Size = UDim2.fromOffset(150, 56), LayoutOrder = order, Parent = parent })
	T.corner(box, 14)
	T.stroke(box, T.C.white, 2, 0.2)
	local pattern = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 40, 1, 0), Position = UDim2.fromOffset(if team == "A" then 6 else 104, 0), Parent = box })
	if cfg.pattern == "Rayas" then
		for i = 0, 2 do
			T.new("Frame", { BackgroundColor3 = cfg.dark, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0.25 + i * 0.22, 0), Parent = pattern })
		end
	else
		for i = 0, 2 do
			local d = T.new("Frame", { BackgroundColor3 = cfg.light, Size = UDim2.fromOffset(9, 9), Position = UDim2.new(0, 6 + (i % 2) * 14, 0.2 + i * 0.22, 0), Parent = pattern })
			T.corner(d, 5)
		end
	end
	local name = T.title(box, State.t("equipo_" .. team), 16, {
		TextColor3 = T.C.white,
		Size = UDim2.new(0, 70, 0, 20),
		Position = UDim2.fromOffset(if team == "A" then 46 else 30, 4),
		TextXAlignment = if team == "A" then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
	})
	name.TextStrokeTransparency = 0.6
	local score = T.title(box, "0", 30, {
		TextColor3 = T.C.white,
		Size = UDim2.new(0, 60, 0, 34),
		Position = UDim2.fromOffset(if team == "A" then 86 else 6, 16),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	score.TextStrokeTransparency = 0.5
	return box, score
end

function HUD.build(parent: Instance)
	root = T.new("Frame", { Name = "HUD", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = parent })

	-- Marcador y reloj.
	local board = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(470, 80), Parent = root })
	T.list(board, true, 8, Enum.HorizontalAlignment.Center)
	local _, scoreA = teamBox(board, "A", 1)
	local clockBox = T.new("Frame", { BackgroundColor3 = T.C.ink, Size = UDim2.fromOffset(150, 56), LayoutOrder = 2, Parent = board })
	T.corner(clockBox, 14)
	local clock = T.title(clockBox, "0:00", 30, { TextColor3 = T.C.white, Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 2), TextXAlignment = Enum.TextXAlignment.Center })
	local half = T.label(clockBox, "", 13, { TextColor3 = T.C.gold, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 36), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Font.bold })
	local _, scoreB = teamBox(board, "B", 3)
	refs.scoreA, refs.scoreB, refs.clock, refs.half, refs.clockBox = scoreA, scoreB, clock, half, clockBox

	-- Banner central (estado, gol, falta, cuenta atrás).
	local banner = T.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(560, 96), BackgroundColor3 = T.C.red, Visible = false, Parent = root })
	T.corner(banner, 22)
	T.stroke(banner, T.C.white, 4)
	local bannerText = T.title(banner, "", 44, { TextColor3 = T.C.white, Size = UDim2.fromScale(1, 0.62), TextXAlignment = Enum.TextXAlignment.Center })
	local bannerSub = T.label(banner, "", 18, { TextColor3 = T.C.white, Size = UDim2.new(1, 0, 0.38, 0), Position = UDim2.fromScale(0, 0.6), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Font.bold })
	local bannerScale = T.new("UIScale", { Parent = banner })
	refs.banner, refs.bannerText, refs.bannerSub, refs.bannerScale = banner, bannerText, bannerSub, bannerScale

	-- Avisos breves.
	local notice = T.chip(root, "", T.C.ink, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 100), Visible = false, TextSize = 18, Size = UDim2.fromOffset(0, 34) })
	refs.notice = notice

	-- Manos (abajo, centro).
	local hands = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(260, 78), Parent = root })
	T.list(hands, true, 20, Enum.HorizontalAlignment.Center)
	for _, side in { "L", "R" } do
		local f = T.new("Frame", { BackgroundColor3 = T.C.cream, Size = UDim2.fromOffset(110, 74), LayoutOrder = if side == "L" then 1 else 2, Parent = hands })
		T.corner(f, 18)
		local st = T.stroke(f, T.C.ink, 3)
		local icon = T.label(f, HAND_ICON.Libre, 30, { Size = UDim2.new(1, 0, 0, 38), TextXAlignment = Enum.TextXAlignment.Center })
		local lbl = T.label(f, State.t(if side == "L" then "mano_I" else "mano_D"), 13, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Font.bold })
		refs["hand" .. side] = { frame = f, stroke = st, icon = icon, label = lbl }
	end

	-- Flecha del balón.
	local arrow = T.label(root, "➤", 46, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(56, 56), TextColor3 = T.C.gold, TextXAlignment = Enum.TextXAlignment.Center, Visible = false })
	arrow.TextStrokeTransparency = 0.2
	refs.arrow = arrow

	-- Banquillo.
	local sinbin = T.chip(root, "", T.C.red, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 140), Visible = false, TextSize = 20, Size = UDim2.fromOffset(0, 36) })
	refs.sinbin = sinbin

	-- Salir del entreno.
	local exit = T.button(root, "⟵ " .. State.t("al_lobby"), { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(190, 46), Visible = false, TextSize = 18 }, function()
		State.request("leaveMatch")
	end)
	refs.exit = exit
	return root
end

---------------------------------------------------------------------------
-- Banner
---------------------------------------------------------------------------
local bannerToken = 0
function HUD.banner(text: string, sub: string?, color: Color3?, seconds: number?)
	bannerToken += 1
	local my = bannerToken
	refs.banner.BackgroundColor3 = color or T.C.red
	refs.bannerText.Text = text
	refs.bannerSub.Text = sub or ""
	refs.banner.Visible = true
	refs.bannerScale.Scale = 0.6
	T.tween(refs.bannerScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(seconds or 1.5, function()
		if bannerToken == my then
			refs.banner.Visible = false
		end
	end)
end

local noticeToken = 0
function HUD.notice(text: string, seconds: number?)
	noticeToken += 1
	local my = noticeToken
	refs.notice.Text = text
	refs.notice.Visible = true
	task.delay(seconds or 2.5, function()
		if noticeToken == my then
			refs.notice.Visible = false
		end
	end)
end

---------------------------------------------------------------------------
-- Billboards: icono de posición, nombre y gestos
---------------------------------------------------------------------------
local function ensureBillboard(model: Model)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = billboards[model]
	if not bb or not bb.Parent then
		bb = T.new("BillboardGui", { Name = "TB_Tag", Size = UDim2.fromOffset(150, 70), StudsOffset = Vector3.new(0, 3.1, 0), AlwaysOnTop = true, MaxDistance = 160, Adornee = head, LightInfluence = 0, ResetOnSpawn = false, Parent = State.player:WaitForChild("PlayerGui") })
		local tag = T.chip(bb, "", T.C.ink, { Name = "Tag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), TextSize = 14 })
		tag.BackgroundTransparency = 0.25
		local bubble = T.chip(bb, "", T.C.white, { Name = "Bubble", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), TextSize = 18, TextColor3 = T.C.ink, Visible = false })
		T.stroke(bubble, T.C.ink, 2)
		billboards[model] = bb
		model:GetAttributeChangedSignal("GestureAt"):Connect(function()
			local g = model:GetAttribute("Gesture")
			if not g then
				return
			end
			bubble.Text = (Config.Gestures.Icons[g] or "") .. " " .. State.t("gesto_" .. g)
			bubble.Visible = true
			local at = model:GetAttribute("GestureAt")
			task.delay(Config.Gestures.Duration, function()
				if model:GetAttribute("GestureAt") == at then
					bubble.Visible = false
				end
			end)
		end)
	end
	local tag = bb:FindFirstChild("Tag") :: TextLabel
	local team = model:GetAttribute("Team") or ""
	local pos = model:GetAttribute("Position") or ""
	local isMe = model == State.character()
	local name = model.Name
	local icon = POS_ICON[pos] or ""
	local bot = if model:GetAttribute("IsBot") then " 🔘" else ""
	tag.Text = icon .. " " .. (if isMe then "★ " else "") .. name .. bot
	local cfg = Config.Teams[team]
	tag.BackgroundColor3 = if cfg then cfg.dark else T.C.ink
	tag.Visible = not isMe or State.inMatch()
end

---------------------------------------------------------------------------
-- Arco de la catapulta (visible para lanzador y proyectil)
---------------------------------------------------------------------------
local function drawArc(points: { Vector3 }?)
	for i = 1, 18 do
		local p = arcParts[i]
		if not p then
			p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.one * 0.55
			p.Material = Enum.Material.Neon
			p.Color = T.C.gold
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Parent = Workspace
			arcParts[i] = p
		end
		local pt = points and points[i]
		if pt then
			p.Transparency = 0.15 + i * 0.03
			p.Position = pt
		else
			p.Transparency = 1
		end
	end
end

local function catapultArc(char: Model)
	local launcher: Model? = nil
	if char:GetAttribute("CatapultStart") then
		launcher = char
	elseif char:GetAttribute("CatapultPhase") == "Proyectil" then
		local folder = State.actorsFolder()
		if folder then
			for _, m in folder:GetChildren() do
				if m:GetAttribute("CatapultStart") and m:FindFirstChild("HandRTarget") and (m.HandRTarget :: ObjectValue).Value == char then
					launcher = m
				end
			end
		end
	end
	if not launcher then
		drawArc(nil)
		return
	end
	local start = launcher:GetAttribute("CatapultStart") or Workspace:GetServerTimeNow()
	local rate = launcher:GetAttribute("CatapultRate") or 1
	local elapsed = Workspace:GetServerTimeNow() - start
	local frac = CatapultLogic.chargeFraction(elapsed, rate, Config) or 0
	local root = launcher:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		drawArc(nil)
		return
	end
	local dir = root.CFrame.LookVector
	local vel = CatapultLogic.launchVelocity(frac, dir, Config)
	local origin = root.Position + Vector3.new(0, Config.Catapult.LiftHeight, 0)
	drawArc(Geometry.sampleArc(origin, vel, Workspace.Gravity, 18, 0.09))
end

---------------------------------------------------------------------------
-- Actualización por frame
---------------------------------------------------------------------------
local function updateHands(char: Model)
	for _, side in { "L", "R" } do
		local r = refs["hand" .. side]
		local st = char:GetAttribute("Hand" .. side) or "Libre"
		local kind = char:GetAttribute("Hand" .. side .. "Kind") or "Libre"
		r.icon.Text = if st == "Buscando" then "🫳" elseif st == "Sujetando" then (HAND_ICON[kind] or "✊") elseif st == "Lanzando" then "💨" else HAND_ICON.Libre
		r.label.Text = State.t(if side == "L" then "mano_I" else "mano_D") .. "\n" .. State.t("agarre_" .. (if st == "Sujetando" then kind else "Libre"))
		r.stroke.Color = if st == "Sujetando" then T.C.green elseif st == "Buscando" then T.C.gold else T.C.ink
		r.frame.BackgroundColor3 = if st == "Sujetando" then Color3.fromRGB(225, 245, 225) else T.C.cream
	end
end

local function updateArrow()
	local folder = State.matchFolder()
	local ref = folder and folder:FindFirstChild("Ball")
	local ball = ref and ref.Value :: BasePart?
	if not ball then
		refs.arrow.Visible = false
		return
	end
	local cam = Workspace.CurrentCamera
	local p, onScreen = cam:WorldToViewportPoint(ball.Position)
	local vs = cam.ViewportSize
	if onScreen and p.X > 40 and p.X < vs.X - 40 and p.Y > 40 and p.Y < vs.Y - 40 then
		refs.arrow.Visible = false
		return
	end
	local center = vs / 2
	local dir = Vector2.new(p.X, p.Y) - center
	if p.Z < 0 then
		dir = -dir
	end
	if dir.Magnitude < 1 then
		dir = Vector2.new(0, 1)
	end
	dir = dir.Unit
	local edge = center + dir * math.min(vs.X, vs.Y) * 0.42
	refs.arrow.Visible = true
	refs.arrow.Position = UDim2.fromOffset(edge.X, edge.Y)
	refs.arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X))
end

local function update()
	local folder = State.matchFolder()
	local inMatch = folder ~= nil
	root.Visible = inMatch
	local char = State.character()
	if not inMatch or not char then
		drawArc(nil)
		return
	end
	refs.scoreA.Text = tostring(folder:GetAttribute("ScoreA") or 0)
	refs.scoreB.Text = tostring(folder:GetAttribute("ScoreB") or 0)
	local noClock = folder:GetAttribute("NoClock")
	local clockT = folder:GetAttribute("Clock") or 0
	refs.clock.Text = if noClock then "∞" else MatchClock.format(clockT)
	local state = folder:GetAttribute("State")
	local golden = folder:GetAttribute("GoldenMinute")
	if state == "GolDeOro" then
		refs.half.Text = State.t("estado_GolDeOro")
	elseif state == "Penaltis" then
		refs.half.Text = string.format("%s  %d – %d", State.t("estado_Penaltis"), folder:GetAttribute("ShootoutA") or 0, folder:GetAttribute("ShootoutB") or 0)
	elseif golden then
		refs.half.Text = "✨ " .. State.t("minuto_oro")
	else
		refs.half.Text = State.t("mitad", { n = folder:GetAttribute("Half") or 1 })
	end
	refs.clockBox.BackgroundColor3 = if golden or state == "GolDeOro" then Color3.fromRGB(150, 110, 20) else T.C.ink
	refs.exit.Visible = folder:GetAttribute("Mode") == "Entreno"

	updateHands(char)
	updateArrow()
	catapultArc(char)

	local sin = char:GetAttribute("SinBinUntil") or 0
	local left = sin - Workspace:GetServerTimeNow()
	refs.sinbin.Visible = left > 0
	if left > 0 then
		refs.sinbin.Text = "🪑 " .. State.t("banquillo", { t = math.ceil(left) })
	end
end

---------------------------------------------------------------------------
-- Costura del brazalete (resistencia, diegética — DOC 02 §2.1)
---------------------------------------------------------------------------
local seamGui: BillboardGui? = nil
local seamStitches: { Frame } = {}
local function ensureSeam(char: Model)
	local arm = char:FindFirstChild("LeftUpperArm")
	if not arm then
		return
	end
	if seamGui and seamGui.Adornee == arm and seamGui.Parent then
		return
	end
	if seamGui then
		seamGui:Destroy()
	end
	seamGui = T.new("BillboardGui", { Name = "TB_Costura", Size = UDim2.fromOffset(84, 18), StudsOffset = Vector3.new(-0.9, 0.3, 0), AlwaysOnTop = true, Adornee = arm, LightInfluence = 0, ResetOnSpawn = false, Parent = State.player:WaitForChild("PlayerGui") })
	local holder = T.new("Frame", { BackgroundColor3 = T.C.ink, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Parent = seamGui })
	T.corner(holder, 9)
	T.list(holder, true, 2, Enum.HorizontalAlignment.Center)
	T.pad(holder, 4)
	table.clear(seamStitches)
	for i = 1, 10 do
		local s = T.new("Frame", { BackgroundColor3 = T.C.gold, BorderSizePixel = 0, Size = UDim2.fromOffset(5, 10), Rotation = 20, LayoutOrder = i, Parent = holder })
		table.insert(seamStitches, s)
	end
end

local function updateSeam()
	local char = State.character()
	if not char then
		return
	end
	ensureSeam(char)
	local stamina = char:GetAttribute("Stamina") or 100
	local n = math.ceil(stamina / 10)
	for i, s in seamStitches do
		s.Visible = i <= n
		s.BackgroundColor3 = if stamina < 25 then T.C.red elseif char:GetAttribute("Sprint") then T.C.white else T.C.gold
	end
	if seamGui then
		seamGui.Enabled = stamina < 99.5 or char:GetAttribute("Sprint") == true
	end
end

---------------------------------------------------------------------------
-- Eventos del partido
---------------------------------------------------------------------------
function HUD.start()
	RunService.RenderStepped:Connect(function()
		pcall(update)
		pcall(updateSeam)
	end)
	task.spawn(function()
		while true do
			local folder = State.actorsFolder()
			if folder then
				for _, m in folder:GetChildren() do
					if m:IsA("Model") then
						pcall(ensureBillboard, m)
					end
				end
			end
			for m, bb in billboards do
				if not m.Parent then
					bb:Destroy()
					billboards[m] = nil
				end
			end
			task.wait(0.4)
		end
	end)

	State.MatchEvent:Connect(function(kind, payload)
		if kind == "kickoff" then
			local n = math.ceil(payload.countdown or 2)
			for i = n, 1, -1 do
				task.delay(n - i, function()
					HUD.banner(tostring(i), State.t("estado_Saque"), T.C.ink, 0.9)
				end)
			end
			task.delay(n, function()
				HUD.banner(State.t("ya"), nil, T.C.green, 0.7)
			end)
		elseif kind == "goal" then
			local teamName = State.t("equipo_" .. payload.team)
			if payload.trapogol then
				HUD.banner(State.t("trapogol"), payload.scorerName, Color3.fromRGB(150, 80, 200), 3)
			elseif payload.ownGoal then
				HUD.banner(State.t("estado_Gol"), State.t("gol_propia") .. " · " .. teamName, Config.Teams[payload.team].color, 3)
			else
				HUD.banner(State.t("estado_Gol"), payload.scorerName .. " · " .. teamName, Config.Teams[payload.team].color, 3)
			end
		elseif kind == "foul" then
			-- Tarjeta de falta de 1,5 s (DOC 05).
			local sub = State.t("tiro_libre", { team = State.t("equipo_" .. payload.awardedTo) })
			if payload.sinBin then
				sub ..= " · 🪑 " .. payload.offenderName
			end
			HUD.banner("⚠ " .. State.t("falta_" .. payload.kind), sub, Color3.fromRGB(220, 170, 30), Config.Match.FoulCardDuration)
		elseif kind == "halftime" then
			HUD.banner(State.t("estado_Descanso"), "🔄 " .. State.t("elige_posicion"), T.C.ink, 3)
		elseif kind == "goldenGoal" then
			HUD.banner(State.t("estado_GolDeOro"), "60 s", Color3.fromRGB(200, 150, 20), 2.5)
		elseif kind == "goldenMinute" then
			HUD.banner("✨ " .. State.t("minuto_oro"), "4:30", Color3.fromRGB(200, 150, 20), 2)
		elseif kind == "shootout" then
			HUD.banner(State.t("estado_Penaltis"), State.t("equipo_" .. payload.team), Config.Teams[payload.team].color, 1.6)
		elseif kind == "final" then
			HUD.banner(State.t("estado_Final"), string.format("%d – %d", payload.scoreA, payload.scoreB), T.C.red, 2.4)
		elseif kind == "notice" then
			HUD.notice(State.t(payload.key))
		elseif kind == "hazardWarn" then
			HUD.notice(if payload.kind == "ola" then "🌊 " .. State.t("aviso_ola") else "💨 " .. State.t("aviso_canon"), 2)
		elseif kind == "technique" then
			HUD.notice("✔ " .. State.t("tec_" .. payload.technique), 1.6)
		end
	end)
end

return HUD
