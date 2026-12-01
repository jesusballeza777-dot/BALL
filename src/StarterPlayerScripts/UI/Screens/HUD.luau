--[[
	HUD — interfaz en partido (DOC 05 P-06, Vol. II).

	Arriba, en el centro: marcador con color Y patrón de cada equipo (rayas / lunares, nunca solo color) y los
	4 iconos de posición por equipo; los bots en gris y los expulsados con una cruz. Reloj que se vuelve ámbar
	en la «Recta final» y muestra «GOL DE ORO» o los tiros 1v1. Flecha del balón en el borde de la pantalla
	cuando no se ve, con la distancia en studs. Iconos de posición sobre las cabezas.
	Tarjeta de falta de 1,5 s (la tercera, roja, con el contador de 20 s), progreso de técnica 2 s, aviso de
	repetición de 4 s que se puede saltar, marcador completo con Tab, menú ≡ con «Desatascar», propuesta de
	cambio de posición en el descanso (aceptar o rechazar en 5 s) y marca del balón de 2 s para el equipo.
	Caos legible (Pilar 1): siempre se entiende por qué ocurrió algo.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HUD = {}

local State, T, Config, MatchClock, CatapultLogic, MasteryLogic, Geometry, Screens, Input, Camera
local root: Frame
local refs: { [string]: any } = {}
local billboards: { [Model]: BillboardGui } = {}
local arcParts: { BasePart } = {}
local mutedGestures = false

function HUD.init(state, theme, screens, input, camera)
	State = state
	T = theme
	Screens = screens
	Input = input
	Camera = camera
	Config = state.Config
	MatchClock = require(state.Shared.Logic.MatchClock)
	CatapultLogic = require(state.Shared.Logic.CatapultLogic)
	MasteryLogic = require(state.Shared.Logic.MasteryLogic)
	Geometry = require(state.Shared.Util.Geometry)
end

local HAND_ICON = { Libre = "✋", Balon = "⚽", Companero = "🤝", Rival = "✊", Estructura = "🪢" }
local AMBER = Color3.fromRGB(232, 150, 20)
local FOUL_YELLOW = Color3.fromRGB(230, 180, 30)
local FOUL_RED = Color3.fromRGB(200, 40, 40)

local function posIcon(pos: string?): string
	local p = pos and Config.Positions[pos]
	return if type(p) == "table" and p.icon then p.icon else ""
end

---------------------------------------------------------------------------
-- Marcador: color + patrón (P-06; nunca solo color, DOC 03 §3.4)
---------------------------------------------------------------------------
local function drawPattern(holder: Frame, team: string)
	holder:ClearAllChildren()
	local tc = State.teamColors(team)
	if tc.pattern == "Rayas" then
		for i = 0, 2 do
			T.new("Frame", {
				BackgroundColor3 = T.C.white,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 5),
				Position = UDim2.new(0, 0, 0.22 + i * 0.24, 0),
				Parent = holder,
			})
		end
	else
		for i = 0, 3 do
			local d = T.new("Frame", {
				BackgroundColor3 = T.C.white,
				BackgroundTransparency = 0.1,
				Size = UDim2.fromOffset(9, 9),
				Position = UDim2.new(0, 4 + (i % 2) * 16, 0.16 + math.floor(i / 2) * 0.42, 0),
				Parent = holder,
			})
			T.corner(d, 5)
		end
	end
end

local function teamBox(parent: Instance, team: string, order: number)
	local box = T.new("Frame", {
		BackgroundColor3 = State.teamColors(team).color,
		Size = UDim2.fromOffset(160, 56),
		LayoutOrder = order,
		Parent = parent,
	})
	T.corner(box, 14)
	T.stroke(box, T.C.white, 2, 0.2)
	local pattern = T.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 34, 1, 0),
		Position = UDim2.fromOffset(if team == "A" then 6 else 120, 0),
		Parent = box,
	})
	drawPattern(pattern, team)
	local name = T.title(box, State.t("equipo_" .. team), 16, {
		TextColor3 = T.C.white,
		Size = UDim2.new(0, 80, 0, 20),
		Position = UDim2.fromOffset(if team == "A" then 44 else 36, 4),
		TextXAlignment = if team == "A" then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
	})
	name.TextStrokeTransparency = 0.6
	local score = T.title(box, "0", 30, {
		TextColor3 = T.C.white,
		Size = UDim2.new(0, 60, 0, 34),
		Position = UDim2.fromOffset(if team == "A" then 92 else 8, 16),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	score.TextStrokeTransparency = 0.5
	-- 4 iconos de posición bajo el marcador del equipo.
	local icons = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 4),
		Size = UDim2.fromOffset(160, 26),
		Parent = box,
	})
	T.list(icons, true, 4, Enum.HorizontalAlignment.Center)
	local slots = {}
	for i = 1, Config.UI.ScoreboardIconsPerTeam do
		local chip = T.new("Frame", {
			BackgroundColor3 = T.C.ink,
			BackgroundTransparency = 0.2,
			Size = UDim2.fromOffset(34, 24),
			LayoutOrder = i,
			Parent = icons,
		})
		T.corner(chip, 8)
		local ic = T.label(
			chip,
			"",
			15,
			{ Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.C.white }
		)
		local cross = T.label(chip, "✖", 20, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = FOUL_RED,
			Visible = false,
		})
		slots[i] = { frame = chip, icon = ic, cross = cross }
	end
	refs["team" .. team] = { box = box, pattern = pattern, score = score, slots = slots }
	return box, score
end

local function recolorTeams()
	for _, team in { "A", "B" } do
		local r = refs["team" .. team]
		if r then
			r.box.BackgroundColor3 = State.teamColors(team).color
			drawPattern(r.pattern, team)
		end
	end
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function HUD.build(parent: Instance)
	root = T.new(
		"Frame",
		{ Name = "HUD", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = parent }
	)

	-- Marcador y reloj.
	local board = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(500, 90),
		Parent = root,
	})
	T.list(board, true, 8, Enum.HorizontalAlignment.Center)
	local _, scoreA = teamBox(board, "A", 1)
	local clockBox = T.new(
		"Frame",
		{ BackgroundColor3 = T.C.ink, Size = UDim2.fromOffset(150, 56), LayoutOrder = 2, Parent = board }
	)
	T.corner(clockBox, 14)
	local clock = T.title(clockBox, "0:00", 30, {
		TextColor3 = T.C.white,
		Size = UDim2.new(1, 0, 0, 32),
		Position = UDim2.fromOffset(0, 2),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local half = T.label(clockBox, "", 13, {
		TextColor3 = T.C.gold,
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 36),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = T.Font.bold,
	})
	local _, scoreB = teamBox(board, "B", 3)
	refs.scoreA, refs.scoreB, refs.clock, refs.half, refs.clockBox = scoreA, scoreB, clock, half, clockBox

	-- Banner central (estado, gol, falta, cuenta atrás).
	local banner = T.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(560, 96),
		BackgroundColor3 = T.C.red,
		Visible = false,
		Parent = root,
	})
	T.corner(banner, 22)
	T.stroke(banner, T.C.white, 4)
	local bannerText = T.title(
		banner,
		"",
		44,
		{ TextColor3 = T.C.white, Size = UDim2.fromScale(1, 0.62), TextXAlignment = Enum.TextXAlignment.Center }
	)
	local bannerSub = T.label(banner, "", 18, {
		TextColor3 = T.C.white,
		Size = UDim2.new(1, 0, 0.38, 0),
		Position = UDim2.fromScale(0, 0.6),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = T.Font.bold,
	})
	local bannerScale = T.new("UIScale", { Parent = banner })
	refs.banner, refs.bannerText, refs.bannerSub, refs.bannerScale = banner, bannerText, bannerSub, bannerScale

	-- Tarjeta de falta (1,5 s; la tercera es roja y lleva el contador de 20 s).
	local card = T.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 110),
		Size = UDim2.fromOffset(300, 92),
		BackgroundColor3 = FOUL_YELLOW,
		Visible = false,
		Parent = root,
	})
	T.corner(card, 14)
	T.stroke(card, T.C.white, 3)
	refs.cardTitle = T.title(
		card,
		"",
		22,
		{ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 28), TextColor3 = T.C.ink }
	)
	refs.cardSub = T.label(card, "", 15, {
		Position = UDim2.fromOffset(14, 40),
		Size = UDim2.new(1, -28, 0, 44),
		TextColor3 = T.C.ink,
		Font = T.Font.bold,
	})
	refs.card = card

	-- Avisos breves (nunca tapan el balón: arriba, bajo el marcador).
	local notice = T.chip(root, "", T.C.ink, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 108),
		Visible = false,
		TextSize = 18,
		Size = UDim2.fromOffset(0, 34),
	})
	refs.notice = notice

	-- Progreso de técnica (2 s).
	local tech = T.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -120),
		Size = UDim2.fromOffset(280, 58),
		BackgroundColor3 = T.C.ink,
		BackgroundTransparency = 0.15,
		Visible = false,
		Parent = root,
	})
	T.corner(tech, 12)
	refs.techLabel = T.label(tech, "", 16, {
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, -24, 0, 22),
		TextColor3 = T.C.white,
		Font = T.Font.bold,
	})
	local _, techFill = T.bar(tech, T.C.gold, { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 12) })
	refs.tech, refs.techFill = tech, techFill

	-- Manos (abajo, centro).
	local hands = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(260, 78),
		Parent = root,
	})
	T.list(hands, true, 20, Enum.HorizontalAlignment.Center)
	for _, side in { "L", "R" } do
		local f = T.new("Frame", {
			BackgroundColor3 = T.C.cream,
			Size = UDim2.fromOffset(110, 74),
			LayoutOrder = if side == "L" then 1 else 2,
			Parent = hands,
		})
		T.corner(f, 18)
		local st = T.stroke(f, T.C.ink, 3)
		local icon = T.label(
			f,
			HAND_ICON.Libre,
			30,
			{ Size = UDim2.new(1, 0, 0, 38), TextXAlignment = Enum.TextXAlignment.Center }
		)
		local lbl = T.label(f, State.t(if side == "L" then "mano_I" else "mano_D"), 13, {
			Position = UDim2.fromOffset(0, 40),
			Size = UDim2.new(1, 0, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = T.Font.bold,
		})
		refs["hand" .. side] = { frame = f, stroke = st, icon = icon, label = lbl }
	end

	-- Flecha del balón + distancia en studs.
	local arrowHolder = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(70, 80),
		Visible = false,
		Parent = root,
	})
	local arrow = T.label(arrowHolder, "➤", 46, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(56, 56),
		TextColor3 = T.C.gold,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	arrow.TextStrokeTransparency = 0.2
	local dist = T.label(arrowHolder, "", 14, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(70, 18),
		TextColor3 = T.C.white,
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = T.Font.bold,
	})
	dist.TextStrokeTransparency = 0.3
	refs.arrowHolder, refs.arrow, refs.arrowDist = arrowHolder, arrow, dist

	-- Banquillo / expulsión.
	local sinbin = T.chip(root, "", FOUL_RED, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 148),
		Visible = false,
		TextSize = 20,
		Size = UDim2.fromOffset(0, 36),
	})
	refs.sinbin = sinbin

	-- Aviso de repetición (4 s, se puede saltar).
	local replay = T.new("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(20, 110),
		Size = UDim2.fromOffset(330, 50),
		BackgroundColor3 = T.C.red,
		Visible = false,
		Parent = root,
	})
	T.corner(replay, 12)
	T.label(replay, "⏪ " .. State.t("repeticion_titulo"), 20, {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -140, 1, 0),
		TextColor3 = T.C.white,
		Font = T.Font.bold,
	})
	T.button(replay, State.t("saltar") .. " ⏭", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(120, 38),
		TextSize = 16,
		BackgroundColor3 = T.C.ink,
	}, function()
		State.action("skipReplay")
		refs.replay.Visible = false
	end)
	refs.replay = replay

	-- Botón ≡ del menú en partido (también con Esc / Start).
	refs.menuButton = T.button(root, "≡", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(54, 46),
		TextSize = 26,
		BackgroundColor3 = T.C.ink,
	}, function()
		HUD.toggleMenu()
	end)

	-- Salir del entreno.
	local exit = T.button(root, "⟵ " .. State.t("al_lobby"), {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(80, 16),
		Size = UDim2.fromOffset(190, 46),
		Visible = false,
		TextSize = 18,
	}, function()
		State.request("leaveMatch")
	end)
	refs.exit = exit

	HUD.buildScoreboard(root)
	HUD.buildMenu(root)
	HUD.buildProposal(root)
	State.SettingsChanged:Connect(recolorTeams)
	return root
end

---------------------------------------------------------------------------
-- Banner, aviso, tarjeta y progreso de técnica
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
-- [Vol. III §5.13 / §5.16] Avisos de uno en uno: entra, permanece 3 s y sale; los demás esperan en cola.
local noticeQueue
function HUD.notice(text: string, seconds: number?)
	local NQ = require(State.Shared.Logic.NoticeQueue)
	noticeQueue = noticeQueue or NQ.new(Config)
	NQ.push(noticeQueue, { key = text, text = text, stay = seconds })
	local function pump()
		local item, fresh = NQ.update(noticeQueue, os.clock())
		if not item then
			refs.notice.Visible = false
			return
		end
		if fresh then
			noticeToken += 1
			local my = noticeToken
			refs.notice.Text = item.text or item.key
			refs.notice.Visible = true
			task.delay(item.stay or Config.Notices.Stay, function()
				if noticeToken == my then
					pump()
				end
			end)
		end
	end
	pump()
end

local cardToken = 0
local function foulCard(payload)
	cardToken += 1
	local my = cardToken
	local red = payload.sinBin == true
	refs.card.BackgroundColor3 = if red then FOUL_RED else FOUL_YELLOW
	local tc = if red then T.C.white else T.C.ink
	refs.cardTitle.TextColor3 = tc
	refs.cardSub.TextColor3 = tc
	refs.cardTitle.Text = (if red then "🟥 " else "🟨 ")
		.. State.t("falta_" .. payload.kind)
		.. string.format(
			"  (%d/%d)",
			math.min(payload.count or 1, Config.Match.FoulsForSinBin),
			Config.Match.FoulsForSinBin
		)
	local sub = (payload.offenderName or "")
		.. " · "
		.. State.t("tiro_libre", { team = State.t("equipo_" .. (payload.awardedTo or "A")) })
	if red then
		sub = (payload.offenderName or "") .. " · 🪑 " .. State.t("expulsado_s", { s = Config.Match.SinBinDuration })
	elseif payload.advantage then
		sub = (payload.offenderName or "") .. " · " .. State.t("ventaja")
	end
	refs.cardSub.Text = sub
	refs.card.Visible = true
	task.delay(Config.Match.FoulCardDuration, function()
		if cardToken == my then
			refs.card.Visible = false
		end
	end)
end

local techToken = 0
local function techniqueProgress(technique: string)
	techToken += 1
	local my = techToken
	local rec = State.profile and State.profile.techniques and State.profile.techniques[technique]
	-- El perfil local aún no cuenta este uso: se suma uno para mostrar el progreso real.
	local local_ = { uses = (rec and rec.uses or 0) + 1, usesRanked = rec and rec.usesRanked or 0 }
	local p, nextTier = MasteryLogic.progress(local_, Config)
	local left = MasteryLogic.usesLeft(local_, Config)
	refs.techLabel.Text = "✔ "
		.. State.t("tec_" .. technique)
		.. (
			if nextTier
				then "  →  " .. State.t("tier_" .. nextTier) .. " (" .. left .. ")"
				else "  · " .. State.t("tier_Oro")
		)
	refs.techFill.Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)
	refs.tech.Visible = true
	task.delay(Config.UI.TechniqueProgressDuration, function()
		if techToken == my then
			refs.tech.Visible = false
		end
	end)
end

---------------------------------------------------------------------------
-- Marcador completo (Tab / Select)
---------------------------------------------------------------------------
function HUD.buildScoreboard(parent: Instance)
	local sb = T.panel(parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(720, 360),
		Visible = false,
	})
	T.pad(sb, 16)
	T.title(sb, State.t("marcador"), 24, { Size = UDim2.new(1, 0, 0, 30), TextColor3 = T.C.red })
	local cols = {}
	for i, team in { "A", "B" } do
		local col = T.new("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new((i - 1) * 0.5, if i == 2 then 8 else 0, 0, 40),
			Size = UDim2.new(0.5, -8, 1, -40),
			Parent = sb,
		})
		T.list(col, false, 6)
		cols[team] = col
	end
	refs.scoreboard, refs.scoreboardCols = sb, cols
end

local function fillScoreboard()
	local folder = State.actorsFolder()
	for team, col in refs.scoreboardCols do
		for _, c in col:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local tc = State.teamColors(team)
		local head = T.new(
			"Frame",
			{ BackgroundColor3 = tc.color, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 0, Parent = col }
		)
		T.corner(head, 8)
		T.title(
			head,
			State.t("equipo_" .. team) .. " · " .. (if tc.pattern == "Rayas" then "≡" else "⦁⦁"),
			18,
			{ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), TextColor3 = T.C.white }
		)
		local n = 0
		for _, m in (folder and folder:GetChildren() or {}) do
			if m:IsA("Model") and m:GetAttribute("Team") == team then
				n += 1
				local row = T.new("Frame", {
					BackgroundColor3 = if m == State.character() then Color3.fromRGB(255, 240, 200) else T.C.cream,
					Size = UDim2.new(1, 0, 0, 36),
					LayoutOrder = n,
					Parent = col,
				})
				T.corner(row, 8)
				local bot = if m:GetAttribute("IsBot") or m:GetAttribute("Absent") then " 🔘" else ""
				local out = (m:GetAttribute("SinBinUntil") or 0) > Workspace:GetServerTimeNow()
				T.label(
					row,
					posIcon(m:GetAttribute("Position")) .. "  " .. m.Name .. bot .. (if out then "  ✖" else ""),
					17,
					{
						Position = UDim2.fromOffset(10, 0),
						Size = UDim2.new(1, -20, 1, 0),
						Font = T.Font.bold,
						TextColor3 = if m:GetAttribute("IsBot") then T.C.muted else T.C.ink,
					}
				)
			end
		end
	end
end

function HUD.showScoreboard(on: boolean)
	if not State.inMatch() then
		on = false
	end
	if on then
		fillScoreboard()
	end
	refs.scoreboard.Visible = on
end

---------------------------------------------------------------------------
-- Menú en partido (≡): Desatascar, silenciar gestos, ajustes, salir
---------------------------------------------------------------------------
function HUD.buildMenu(parent: Instance)
	local m = T.panel(parent, {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(16, 70),
		Size = UDim2.fromOffset(300, 260),
		Visible = false,
	})
	T.pad(m, 12)
	T.list(m, false, 8)
	T.title(m, State.t("menu"), 20, { Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 0 })
	T.button(
		m,
		"🧶 " .. State.t("desatascar"),
		{ Size = UDim2.new(1, 0, 0, 46), TextSize = 18, LayoutOrder = 1 },
		function()
			State.action("unstuck") -- R-06: reaparece en su línea de portería tras 3 s
			m.Visible = false
		end
	)
	local mute
	mute = T.button(
		m,
		"🔇 " .. State.t("silenciar_gestos"),
		{ Size = UDim2.new(1, 0, 0, 46), TextSize = 16, LayoutOrder = 2, BackgroundColor3 = T.C.ink },
		function()
			mutedGestures = not mutedGestures
			mute.Text = (if mutedGestures then "🔈 " else "🔇 ")
				.. State.t("silenciar_gestos")
				.. (if mutedGestures then " ✔" else "")
		end
	)
	T.button(
		m,
		"⚙ " .. State.t("ajustes"),
		{ Size = UDim2.new(1, 0, 0, 46), TextSize = 16, LayoutOrder = 3, BackgroundColor3 = T.C.blue },
		function()
			m.Visible = false
			Screens.open("Ajustes")
		end
	)
	T.button(m, "⟵ " .. State.t("al_lobby"), {
		Size = UDim2.new(1, 0, 0, 46),
		TextSize = 16,
		LayoutOrder = 4,
		BackgroundColor3 = T.C.locked,
		TextColor3 = T.C.ink,
	}, function()
		m.Visible = false
		State.request("leaveMatch")
	end)
	refs.menu = m
	m:GetPropertyChangedSignal("Visible"):Connect(function()
		State.openScreens = math.max(0, State.openScreens + (if m.Visible then 1 else -1))
	end)
end

function HUD.toggleMenu()
	if not State.inMatch() then
		return
	end
	refs.menu.Visible = not refs.menu.Visible
end

function HUD.gesturesMuted(): boolean
	return mutedGestures
end

---------------------------------------------------------------------------
-- Propuesta de cambio de posición en el descanso (E-09: 5 s para aceptar o rechazar)
---------------------------------------------------------------------------
function HUD.buildProposal(parent: Instance)
	local p = T.panel(parent, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.fromOffset(440, 130),
		Visible = false,
	})
	T.pad(p, 14)
	refs.propText = T.title(p, "", 20, { Size = UDim2.new(1, 0, 0, 52), TextWrapped = true })
	refs.propTimer = T.label(p, "", 14, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(40, 20),
		TextColor3 = T.C.muted,
	})
	T.button(p, "✔ " .. State.t("aceptar"), {
		Position = UDim2.new(0, 0, 1, -48),
		Size = UDim2.new(0.48, 0, 0, 46),
		TextSize = 18,
		BackgroundColor3 = T.C.green,
	}, function()
		State.action("halftimeAnswer", true)
		p.Visible = false
	end)
	T.button(p, "✖ " .. State.t("rechazar"), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 1, -48),
		Size = UDim2.new(0.48, 0, 0, 46),
		TextSize = 18,
		BackgroundColor3 = T.C.locked,
		TextColor3 = T.C.ink,
	}, function()
		State.action("halftimeAnswer", false)
		p.Visible = false
	end)
	refs.proposal = p
end

local proposalToken = 0
local function showProposal(payload)
	proposalToken += 1
	local my = proposalToken
	refs.propText.Text = posIcon(payload.position)
		.. " "
		.. State.t("propuesta_posicion", { pos = State.t("pos_" .. payload.position), name = payload.with or "" })
	refs.proposal.Visible = true
	local secs = payload.seconds or Config.Positions.HalftimeProposalTime
	task.spawn(function()
		for i = secs, 1, -1 do
			if proposalToken ~= my or not refs.proposal.Visible then
				return
			end
			refs.propTimer.Text = i .. " s"
			task.wait(1)
		end
		if proposalToken == my then
			refs.proposal.Visible = false -- sin respuesta = rechazo (el servidor mantiene las posiciones)
		end
	end)
end

---------------------------------------------------------------------------
-- Marca del balón (gesto mantenido mirando al balón: 2 s visible para el equipo)
---------------------------------------------------------------------------
local function markBall(payload)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = payload.position or Vector3.zero
	part.Parent = Workspace
	local bb = T.new("BillboardGui", {
		Size = UDim2.fromOffset(90, 90),
		AlwaysOnTop = true,
		LightInfluence = 0,
		StudsOffset = Vector3.new(0, 7, 0),
		Adornee = part,
		Parent = part,
	})
	local l = T.label(bb, "⬇\n" .. State.t("marcar_balon"), 26, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = T.C.gold,
		Font = T.Font.bold,
	})
	l.TextStrokeTransparency = 0.1
	task.delay(payload.duration or Config.Gestures.MarkBallDuration, function()
		part:Destroy()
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
		bb = T.new("BillboardGui", {
			Name = "TB_Tag",
			Size = UDim2.fromOffset(170, 74),
			StudsOffset = Vector3.new(0, 3.1, 0),
			AlwaysOnTop = true,
			MaxDistance = 160,
			Adornee = head,
			LightInfluence = 0,
			ResetOnSpawn = false,
			Parent = State.player:WaitForChild("PlayerGui"),
		})
		local tag = T.chip(
			bb,
			"",
			T.C.ink,
			{ Name = "Tag", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), TextSize = 14 }
		)
		tag.BackgroundTransparency = 0.25
		local bubble = T.chip(bb, "", T.C.white, {
			Name = "Bubble",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -28),
			TextSize = 18,
			TextColor3 = T.C.ink,
			Visible = false,
		})
		T.stroke(bubble, T.C.ink, 2)
		billboards[model] = bb
		model:GetAttributeChangedSignal("GestureAt"):Connect(function()
			local g = model:GetAttribute("Gesture")
			-- «Silenciar gestos» oculta los de los demás (DOC 04 §4.16); los propios se siguen viendo.
			if not g or (mutedGestures and model ~= State.character()) then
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
	local isMe = model == State.character()
	local bot = if model:GetAttribute("IsBot") or model:GetAttribute("Absent") then " 🔘" else "" -- botón cosido (DOC 03)
	tag.Text = posIcon(model:GetAttribute("Position")) .. " " .. (if isMe then "★ " else "") .. model.Name .. bot
	local tc = if team ~= "" then State.teamColors(team) else nil
	tag.BackgroundColor3 = if tc then tc.dark else T.C.ink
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
				if
					m:GetAttribute("CatapultStart")
					and m:FindFirstChild("HandRTarget")
					and (m.HandRTarget :: ObjectValue).Value == char
				then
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
	local rootPart = launcher:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then
		drawArc(nil)
		return
	end
	-- Alcance según la carga (15–50 studs; Muelle +5) y ángulo según la inclinación de la cámara (25°–60°).
	local range = CatapultLogic.range(frac, launcher:GetAttribute("Position"), false, Config)
	local camPitch = if launcher == char and Camera and Camera.pitchDeg then Camera.pitchDeg() else nil
	local pitch = CatapultLogic.pitchFromCamera(camPitch, Config)
	local vel = CatapultLogic.launchVelocity(range, pitch, rootPart.CFrame.LookVector, Config.Physics.Gravity)
	local origin = rootPart.Position + Vector3.new(0, Config.Catapult.LiftHeight, 0)
	drawArc(Geometry.sampleArc(origin, vel, Config.Physics.Gravity, 18, 0.09))
end

---------------------------------------------------------------------------
-- Actualización por frame
---------------------------------------------------------------------------
local function updateHands(char: Model)
	for _, side in { "L", "R" } do
		local r = refs["hand" .. side]
		local st = char:GetAttribute("Hand" .. side) or "Libre"
		local kind = char:GetAttribute("Hand" .. side .. "Kind") or "Libre"
		r.icon.Text = if st == "Buscando"
			then "🫳"
			elseif st == "Sujetando" then (HAND_ICON[kind] or "✊")
			elseif st == "Lanzando" then "💨"
			else HAND_ICON.Libre
		r.label.Text = State.t(if side == "L" then "mano_I" else "mano_D")
			.. "\n"
			.. State.t("agarre_" .. (if st == "Sujetando" then kind else "Libre"))
		r.stroke.Color = if st == "Sujetando" then T.C.green elseif st == "Buscando" then T.C.gold else T.C.ink
		r.frame.BackgroundColor3 = if st == "Sujetando" then Color3.fromRGB(225, 245, 225) else T.C.cream
	end
end

local function updateArrow(char: Model)
	local folder = State.matchFolder()
	local ref = folder and folder:FindFirstChild("Ball")
	local ball = ref and (ref :: ObjectValue).Value :: BasePart?
	if not ball then
		refs.arrowHolder.Visible = false
		return
	end
	local cam = Workspace.CurrentCamera
	local p, onScreen = cam:WorldToViewportPoint(ball.Position)
	local vs = cam.ViewportSize
	if onScreen and p.X > 40 and p.X < vs.X - 40 and p.Y > 40 and p.Y < vs.Y - 40 then
		refs.arrowHolder.Visible = false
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
	refs.arrowHolder.Visible = true
	refs.arrowHolder.Position = UDim2.fromOffset(edge.X, edge.Y)
	refs.arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X))
	local rootPart = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rootPart then
		refs.arrowDist.Text = string.format("%d studs", math.floor((ball.Position - rootPart.Position).Magnitude + 0.5))
	end
end

-- 4 iconos por equipo: gris = bot (o ausente con un bot al mando), cruz = expulsado.
local function updateTeamIcons()
	local folder = State.actorsFolder()
	local nowT = Workspace:GetServerTimeNow()
	for _, team in { "A", "B" } do
		local list = {}
		for _, m in (folder and folder:GetChildren() or {}) do
			if m:IsA("Model") and m:GetAttribute("Team") == team then
				table.insert(list, m)
			end
		end
		local order = {}
		for i, p in Config.Positions.Order do
			order[p] = i
		end
		table.sort(list, function(a, b)
			local pa, pb = order[a:GetAttribute("Position") or ""] or 9, order[b:GetAttribute("Position") or ""] or 9
			if pa ~= pb then
				return pa < pb
			end
			return (a:GetAttribute("TB_ActorId") or 0) < (b:GetAttribute("TB_ActorId") or 0)
		end)
		for i, slot in refs["team" .. team].slots do
			local m = list[i]
			if m then
				local bot = m:GetAttribute("IsBot") == true or m:GetAttribute("Absent") == true
				local out = (m:GetAttribute("SinBinUntil") or 0) > nowT or m:GetAttribute("BodyState") == "Expulsado"
				slot.icon.Text = posIcon(m:GetAttribute("Position"))
				slot.frame.BackgroundColor3 = if bot then T.C.locked else T.C.ink
				slot.icon.TextTransparency = if out then 0.6 else 0
				slot.cross.Visible = out
				slot.frame.Visible = true
			else
				slot.frame.Visible = false
			end
		end
	end
end

local lastIcons = 0
local function update()
	local folder = State.matchFolder()
	local inMatch = folder ~= nil
	root.Visible = inMatch
	local char = State.character()
	if not inMatch or not char then
		drawArc(nil)
		if refs.menu.Visible then
			refs.menu.Visible = false
		end
		return
	end
	refs.scoreA.Text = tostring(folder:GetAttribute("ScoreA") or 0)
	refs.scoreB.Text = tostring(folder:GetAttribute("ScoreB") or 0)
	local noClock = folder:GetAttribute("NoClock")
	local clockT = folder:GetAttribute("Clock") or 0
	local state = folder:GetAttribute("State")
	local recta = folder:GetAttribute("RectaFinal") == true
	if state == "Tiros" then
		refs.clock.Text =
			string.format("%d – %d", folder:GetAttribute("ShootoutA") or 0, folder:GetAttribute("ShootoutB") or 0)
		refs.half.Text = State.t("estado_Tiros")
	elseif state == "GolDeOro" then
		refs.clock.Text = if noClock then "∞" else MatchClock.format(clockT)
		refs.half.Text = "✨ " .. State.t("gol_de_oro")
	else
		refs.clock.Text = if noClock then "∞" else MatchClock.format(clockT)
		refs.half.Text = if recta
			then "⏱ " .. State.t("recta_final")
			else State.t("mitad", { n = folder:GetAttribute("Half") or 1 })
	end
	-- Ámbar en la Recta final y en el gol de oro (solo el reloj; las reglas no cambian, E-08).
	refs.clockBox.BackgroundColor3 = if recta or state == "GolDeOro"
		then AMBER
		elseif state == "Tiros" then T.C.blue
		else T.C.ink
	refs.exit.Visible = folder:GetAttribute("Mode") == "Entreno"

	updateHands(char)
	updateArrow(char)
	catapultArc(char)
	if os.clock() - lastIcons > 0.25 then
		lastIcons = os.clock()
		updateTeamIcons()
	end

	local sin = char:GetAttribute("SinBinUntil") or 0
	local left = sin - Workspace:GetServerTimeNow()
	refs.sinbin.Visible = left > 0
	if left > 0 then
		refs.sinbin.Text = "🟥 " .. State.t("expulsado_s", { s = math.ceil(left) })
	end
end

---------------------------------------------------------------------------
-- Costura del brazalete (resistencia, diegética — DOC 02 §2.1)
---------------------------------------------------------------------------
local seamGui: BillboardGui? = nil
local seamStitches: { Frame } = {}
local function ensureSeam(char: Model)
	local arm = char:FindFirstChild("LeftUpperArm") or char:FindFirstChild("LeftArm")
	if not arm then
		return
	end
	if seamGui and seamGui.Adornee == arm and seamGui.Parent then
		return
	end
	if seamGui then
		seamGui:Destroy()
	end
	seamGui = T.new("BillboardGui", {
		Name = "TB_Costura",
		Size = UDim2.fromOffset(84, 18),
		StudsOffset = Vector3.new(-0.9, 0.3, 0),
		AlwaysOnTop = true,
		Adornee = arm,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Parent = State.player:WaitForChild("PlayerGui"),
	})
	local holder = T.new(
		"Frame",
		{ BackgroundColor3 = T.C.ink, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Parent = seamGui }
	)
	T.corner(holder, 9)
	T.list(holder, true, 2, Enum.HorizontalAlignment.Center)
	T.pad(holder, 4)
	table.clear(seamStitches)
	for i = 1, 10 do
		local s = T.new("Frame", {
			BackgroundColor3 = T.C.gold,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(5, 10),
			Rotation = 20,
			LayoutOrder = i,
			Parent = holder,
		})
		table.insert(seamStitches, s)
	end
end

local function updateSeam()
	local char = State.character()
	if not char then
		return
	end
	ensureSeam(char)
	local stamina = char:GetAttribute("Stamina") or Config.Body.Stamina.Max
	local frac = stamina / Config.Body.Stamina.Max
	local n = math.ceil(frac * 10)
	for i, s in seamStitches do
		s.Visible = i <= n
		s.BackgroundColor3 = if frac < 0.25 then T.C.red elseif char:GetAttribute("Sprint") then T.C.white else T.C.gold
	end
	if seamGui then
		seamGui.Enabled = frac < 0.995 or char:GetAttribute("Sprint") == true
	end
end

---------------------------------------------------------------------------
-- Eventos del partido
---------------------------------------------------------------------------
function HUD.start()
	if Input then
		Input.Scoreboard = HUD.showScoreboard
		Input.Menu = HUD.toggleMenu
	end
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
		payload = payload or {}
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
			local color = State.teamColors(payload.team).color
			if payload.trapogol then
				HUD.banner(
					State.t("trapogol"),
					(payload.scorerName or "") .. " · +" .. Config.Match.TrapogolPoints,
					Color3.fromRGB(150, 80, 200),
					3
				)
			elseif payload.ownGoal then
				HUD.banner(State.t("estado_Gol"), State.t("gol_propia") .. " · " .. teamName, color, 3)
			else
				HUD.banner(State.t("estado_Gol"), (payload.scorerName or "") .. " · " .. teamName, color, 3)
			end
		elseif kind == "foul" then
			foulCard(payload)
		elseif kind == "halftime" then
			HUD.banner(
				State.t("estado_Descanso"),
				string.format("%d s", payload.duration or Config.Match.HalftimeDuration),
				T.C.ink,
				2.5
			)
		elseif kind == "positionProposal" then
			showProposal(payload)
		elseif kind == "rectaFinal" then
			HUD.banner("⏱ " .. State.t("recta_final"), "0:30", AMBER, 1.8)
		elseif kind == "goldenGoal" then
			HUD.banner(
				"✨ " .. State.t("gol_de_oro"),
				(payload.duration or Config.Match.GoldenGoalDuration) .. " s",
				AMBER,
				2.5
			)
		elseif kind == "shootout" then
			HUD.banner(
				State.t("estado_Tiros"),
				State.t("equipo_" .. payload.team) .. " · " .. (payload.seconds or Config.Match.ShootoutTime) .. " s",
				State.teamColors(payload.team).color,
				1.6
			)
		elseif kind == "shootoutResult" then
			HUD.notice(
				(if payload.scored then "⚽ " else "✖ ")
					.. State.t("equipo_" .. payload.team)
					.. string.format("  %d – %d", payload.scores.A, payload.scores.B),
				2
			)
		elseif kind == "final" then
			HUD.banner(
				State.t("estado_Final"),
				string.format("%d – %d", payload.scoreA, payload.scoreB),
				T.C.red,
				2.4
			)
			refs.replay.Visible = false
		elseif kind == "replay" then
			refs.replay.Visible = true
			task.delay((payload.length or Config.Match.GoalReplay) + 0.3, function()
				refs.replay.Visible = false
			end)
		elseif kind == "markBall" then
			markBall(payload)
		elseif kind == "notice" then
			local params = table.clone(payload)
			params.key = nil
			HUD.notice(State.t(payload.key, params))
		elseif kind == "hazardWarn" then
			HUD.notice(
				if payload.kind == "Ola" then "🌊 " .. State.t("aviso_ola") else "💨 " .. State.t("aviso_canon"),
				2
			)
		elseif kind == "technique" then
			techniqueProgress(payload.technique)
		end
	end)
end

return HUD
