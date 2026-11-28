--[[
	MatchScreens — presentación, resultados, subtítulos, tutorial y rueda de gestos.

	· Presentación (DOC 12 §12.6): presentación de 2 s y tarjeta con título, 3 insignias y técnica
	  favorita; elección de posición antes del saque (DOC 04 §4.1).
	· Resultados (DOC 05): MVP, repetición, puntos y técnicas; botón de «revancha» (DOC 04 §4.4).
	· Subtítulos: calcetines comentaristas y Don Relleno (DOC 03), siempre con subtítulos.
	· Tutorial (DOC 05 §5.4): iconos grandes y texto mínimo (US-05: aprender en 90 s sin leer).
	· Gestos (DOC 04 §4.7): rueda de 8 que sustituye al chat.
]]

local UserInputService = game:GetService("UserInputService")

local MatchScreens = {}

local State, T, Screens, Catalog, CommentaryLines, Strings, Audio, Input
local refs = {}

function MatchScreens.init(state, theme, screens, audio, input)
	State = state
	T = theme
	Screens = screens
	Audio = audio
	Input = input
	Catalog = require(state.Shared.CatalogDefinitions)
	CommentaryLines = require(state.Shared.Content.CommentaryLines)
	Strings = require(state.Shared.Content.Strings)
end

local POS_ICON = { Ancla = "⚓", Muelle = "🌀", Corredor = "⚡" }

---------------------------------------------------------------------------
-- Construcción de la capa
---------------------------------------------------------------------------
function MatchScreens.build(layer: Frame)
	-- Subtítulos (abajo).
	local subs = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(760, 150), Parent = layer })
	T.list(subs, false, 6, Enum.HorizontalAlignment.Center)
	refs.subs = subs
	-- Indicación del tutorial (arriba).
	local tut = T.panel(layer, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 110), Size = UDim2.fromOffset(520, 120), Visible = false })
	local tutIcon = T.label(tut, "", 64, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(100, 100), TextXAlignment = Enum.TextXAlignment.Center })
	local tutText = T.title(tut, "", 26, { Position = UDim2.fromOffset(126, 14), Size = UDim2.new(1, -140, 0, 40) })
	local tutKey = T.chip(tut, "", T.C.red, { Position = UDim2.fromOffset(126, 66), TextSize = 18, Size = UDim2.fromOffset(0, 34) })
	refs.tut, refs.tutIcon, refs.tutText, refs.tutKey = tut, tutIcon, tutText, tutKey
	local skip = T.button(layer, State.t("tut_saltar"), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(200, 42), TextSize = 16, BackgroundColor3 = T.C.locked, TextColor3 = T.C.ink, Visible = false }, function()
		State.action("skipTutorial")
	end)
	refs.skip = skip
	-- Repetición.
	refs.replay = T.chip(layer, "⏪ " .. State.t("repeticion_titulo"), T.C.red, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(20, 100), TextSize = 24, Size = UDim2.fromOffset(0, 44), Visible = false })
	MatchScreens.buildGestureWheel(layer)
end

---------------------------------------------------------------------------
-- Subtítulos: calcetines y Don Relleno
---------------------------------------------------------------------------
function MatchScreens.subtitle(speaker: string, text: string, color: Color3, seconds: number?)
	if State.settings.subtitles == false then
		return
	end
	local row = T.new("Frame", { BackgroundColor3 = T.C.ink, BackgroundTransparency = 0.15, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 40), Parent = refs.subs })
	T.corner(row, 14)
	T.pad(row, 10)
	T.list(row, true, 10)
	T.chip(row, speaker, color, { TextSize = 16, LayoutOrder = 1 })
	local l = T.label(row, text, 20, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), TextColor3 = T.C.white, LayoutOrder = 2, TextWrapped = false, Font = T.Font.bold })
	l.TextXAlignment = Enum.TextXAlignment.Left
	task.delay(seconds or 4, function()
		T.tween(row, 0.3, { BackgroundTransparency = 1 })
		task.wait(0.3)
		row:Destroy()
	end)
	while #refs.subs:GetChildren() > 4 do
		for _, c in refs.subs:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
				break
			end
		end
	end
end

local function comment(id: string, speaker: string)
	local info = CommentaryLines.Speakers[speaker]
	local icon = if speaker == "Rayas" then "🧦 " else "🧦◆ "
	MatchScreens.subtitle(icon .. speaker, CommentaryLines.text(id, State.lang), info and info.color or T.C.red)
end

local function don(key: string)
	local text = State.t(key)
	MatchScreens.subtitle("🧸 Don Relleno", text, Color3.fromRGB(150, 100, 60), 5)
	Audio.speak(text)
end
MatchScreens.don = don

---------------------------------------------------------------------------
-- Tutorial
---------------------------------------------------------------------------
local TUT_ICONS = { mano_D = "🫱", balon = "⚽", catapulta = "🚀", tunel = "🏟" }

local function keyHint(icon: string): string
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local pad = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	if icon == "mano_D" then
		return if touch then "D" elseif pad then "RT" else "🖱 Clic derecho"
	elseif icon == "balon" then
		return if touch then "I / D" elseif pad then "LT / RT" else "🖱 Clic + WASD"
	elseif icon == "catapulta" then
		return "⤒"
	end
	return if touch then "🕹" elseif pad then "L" else "WASD"
end

local function tutorialPrompt(payload)
	local step = payload.step
	if step == "PartidoBots" then
		refs.tut.Visible = false
		refs.skip.Visible = false
		return
	end
	if not payload.prompt then
		return
	end
	refs.tut.Visible = true
	refs.tutIcon.Text = TUT_ICONS[payload.icon] or "✋"
	refs.tutText.Text = State.t(payload.prompt)
	refs.tutKey.Text = keyHint(payload.icon or "")
	refs.skip.Visible = false
	task.delay(10, function()
		if (State.player:GetAttribute("Tutorial") or "") ~= "" and refs.tut.Visible then
			refs.skip.Visible = true
		end
	end)
end

---------------------------------------------------------------------------
-- Presentación y elección de posición
---------------------------------------------------------------------------
local function presentation(payload)
	local shade, body = T.modal(Screens.modalLayer(), State.t("estado_Presentacion"), UDim2.new(0.9, 0, 0.62, 0))
	shade.BackgroundTransparency = 0.7
	local cols = { A = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.38, 0, 1, 0), Parent = body }), B = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.38, 0, 1, 0), Parent = body }) }
	for _, c in cols do
		T.list(c, false, 6)
	end
	for i, card in payload.cards do
		local cfg = State.Config.Teams[card.team]
		local f = T.new("Frame", { BackgroundColor3 = cfg.color, Size = UDim2.new(1, 0, 0, 72), LayoutOrder = i, Parent = cols[card.team] })
		T.corner(f, 12)
		local pos = ""
		for _, p in payload.positions do
			if p.id == card.id then
				pos = POS_ICON[p.position] or ""
			end
		end
		T.title(f, pos .. " " .. card.name .. (if card.isBot then " 🔘" else ""), 19, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), TextColor3 = T.C.white })
		local badges = {}
		for _ in card.badges or {} do
			table.insert(badges, "🏅")
		end
		local fav = if card.favorite ~= "" then State.t("favorita", { t = State.t("tec_" .. card.favorite) }) else ""
		T.label(f, (card.title or "") .. "  " .. table.concat(badges, "") .. "\n" .. fav, 13, { Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 38), TextColor3 = T.C.white })
	end
	-- Elección de posición (centro).
	local mid = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.22, 0, 1, 0), Parent = body })
	T.list(mid, false, 8, Enum.HorizontalAlignment.Center)
	T.title(mid, State.t("elige_posicion"), 20, { Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center })
	for i, p in State.Config.Positions.Order do
		T.button(mid, POS_ICON[p] .. " " .. State.t("pos_" .. p), { Size = UDim2.new(1, 0, 0, 52), TextSize = 17, LayoutOrder = i + 1 }, function()
			State.action("position", p)
		end)
		T.label(mid, State.t("pos_desc_" .. p), 12, { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i + 1, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.C.muted })
	end
	task.delay(payload.duration or 8, function()
		if shade.Parent then
			shade:Destroy()
		end
	end)
end

---------------------------------------------------------------------------
-- Resultados
---------------------------------------------------------------------------
local function results(payload)
	-- Primero la repetición de 10 s (Replay), luego el panel.
	task.delay((payload.replay or 10) + 0.8, function()
		local s = payload.summary
		local r = payload.rewards or {}
		local title = if s.outcome == "win" then State.t("victoria") elseif s.outcome == "loss" then State.t("derrota") else State.t("empate")
		local shade, body = T.modal(Screens.modalLayer(), title .. string.format("   %d – %d", s.score.A, s.score.B))
		local left = T.panel(body, { Size = UDim2.new(0.33, -8, 1, -70) })
		T.pad(left, 14)
		T.list(left, false, 6)
		if payload.mvp then
			T.title(left, "⭐ " .. State.t("mvp") .. ": " .. payload.mvp.name, 22, { TextColor3 = T.C.red })
		end
		T.title(left, State.t("estadisticas"), 18)
		local st = s.stats or {}
		for _, k in { { "goles", st.goals }, { "placajes", st.tackles }, { "pases", st.passes }, { "catapultas", st.catapults }, { "faltas", st.fouls } } do
			T.label(left, State.t(k[1]) .. ": " .. tostring(k[2] or 0), 17)
		end
		local mid = T.panel(body, { Position = UDim2.new(0.33, 0, 0, 0), Size = UDim2.new(0.34, -8, 1, -70) })
		T.pad(mid, 14)
		T.list(mid, false, 6)
		T.title(mid, State.t("recompensas"), 18)
		T.label(mid, State.t("xp_ganada", { n = r.xp or 0 }) .. "   🧵 +" .. tostring(r.retal or 0), 18, { Font = T.Font.bold })
		if (r.levelUps or 0) > 0 then
			T.label(mid, "⬆ " .. State.t("subes_nivel", { n = State.profile and State.profile.level or 0 }), 18, { TextColor3 = T.C.green, Font = T.Font.bold })
		end
		if r.league then
			local lg = r.league
			T.label(mid, State.t("puntos_liga", { d = State.Config.League.DivisionLabels[lg.division] or lg.division, p = lg.points }) .. (if lg.delta ~= 0 then string.format(" (%+d)", lg.delta) else ""), 16)
			if lg.promoted then
				T.label(mid, "🎉 " .. State.t("ascenso", { d = State.Config.League.DivisionLabels[lg.division] }), 18, { TextColor3 = T.C.gold, Font = T.Font.bold })
			end
		end
		for _, id in r.newItems or {} do
			local item = Catalog.get(id)
			if item then
				T.label(mid, "🎁 " .. item.name, 17, { TextColor3 = Catalog.RarityColors[item.rarity], Font = T.Font.bold })
			end
		end
		if r.advice then
			local params = table.clone(r.adviceParams or {})
			if params.technique then
				params.tec = State.t("tec_" .. params.technique)
				params.tier = State.t("tier_" .. (params.next or "Bronce"))
			end
			T.label(mid, "🧸 " .. Strings.get(r.advice, State.lang, params), 15, { AutomaticSize = Enum.AutomaticSize.Y, TextColor3 = Color3.fromRGB(120, 80, 40) })
			don(r.advice)
		end
		local right = T.panel(body, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.33, -8, 1, -70) })
		T.pad(right, 14)
		T.title(right, State.t("tecnicas"), 18, { Size = UDim2.new(1, 0, 0, 24) })
		local tl = T.scroll(right, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
		T.list(tl, false, 6)
		for i, tinfo in r.techniques or {} do
			local row = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 36), LayoutOrder = i, Parent = tl })
			T.label(row, State.t("tec_" .. tinfo.technique) .. (if tinfo.tier ~= "" then " · " .. State.t("tier_" .. tinfo.tier) else ""), 14, { Size = UDim2.new(1, 0, 0, 18), Font = T.Font.bold })
			local _, fill = T.bar(row, T.C.gold, { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 10) })
			fill.Size = UDim2.fromScale(math.clamp(tinfo.progress or 0, 0, 1), 1)
		end
		-- Botones: revancha / otra partida (tutorial) / vestuario.
		local bar = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 60), Parent = body })
		T.list(bar, true, 12, Enum.HorizontalAlignment.Center)
		if r.tutorial then
			T.button(bar, "▶ " .. State.t("otra_partida"), { Size = UDim2.fromOffset(300, 56), TextSize = 24, BackgroundColor3 = T.C.green }, function()
				shade:Destroy()
				task.delay(0.5, function()
					State.request("queueJoin", "Casual")
				end)
			end)
		else
			refs.rematch = T.button(bar, "🔁 " .. State.t("revancha"), { Size = UDim2.fromOffset(240, 56), TextSize = 22, BackgroundColor3 = T.C.blue }, function()
				State.action("rematch")
			end)
		end
		T.button(bar, State.t("al_lobby"), { Size = UDim2.fromOffset(220, 56), TextSize = 20, BackgroundColor3 = T.C.ink }, function()
			shade:Destroy()
		end)
		task.delay(math.max(4, (payload.duration or 25) - (payload.replay or 10) - 1), function()
			if shade.Parent then
				shade:Destroy()
			end
		end)
	end)
end

---------------------------------------------------------------------------
-- Rueda de gestos (8): Lánzame, Cadena, Atrás, Bien, Perdón, Aquí, Saludo, Celebrar
---------------------------------------------------------------------------
function MatchScreens.buildGestureWheel(layer: Frame)
	local wheel = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 380), Visible = false, Parent = layer })
	local center = T.new("Frame", { BackgroundColor3 = T.C.ink, BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(110, 110), Parent = wheel })
	T.corner(center, 55)
	T.label(center, "💬", 40, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	local list = State.Config.Gestures.List
	local buttons = {}
	local function close()
		wheel.Visible = false
	end
	for i, g in list do
		local a = (i - 1) / #list * math.pi * 2 - math.pi / 2
		local b = T.button(wheel, State.Config.Gestures.Icons[g] .. "\n" .. State.t("gesto_" .. g), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(a) * 140, 0.5, math.sin(a) * 140),
			Size = UDim2.fromOffset(104, 74),
			TextSize = 15,
			BackgroundColor3 = T.C.red,
		}, function()
			State.action("gesture", g)
			close()
		end)
		buttons[i] = b
	end
	refs.wheel = wheel
	-- Teclado: 1–8 eligen directamente mientras la rueda está abierta.
	UserInputService.InputBegan:Connect(function(input, processed)
		if not wheel.Visible or processed then
			return
		end
		local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= #list then
			State.action("gesture", list[n])
			close()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			close()
		end
	end)
	-- Mando: cruceta abre; arriba/derecha/abajo/izquierda = Lánzame/Aquí/Atrás/Cadena directos.
	Input.Gesture = function(kc: Enum.KeyCode)
		local direct = {
			[Enum.KeyCode.DPadUp] = "Lanzame",
			[Enum.KeyCode.DPadRight] = "Aqui",
			[Enum.KeyCode.DPadDown] = "Atras",
			[Enum.KeyCode.DPadLeft] = "Cadena",
		}
		if wheel.Visible and direct[kc] then
			State.action("gesture", direct[kc])
			close()
			return
		end
		wheel.Visible = not wheel.Visible
	end
end

---------------------------------------------------------------------------
-- Enlace de eventos
---------------------------------------------------------------------------
function MatchScreens.start()
	State.MatchEvent:Connect(function(kind, payload)
		if kind == "comment" then
			comment(payload.id, payload.speaker)
		elseif kind == "don" then
			don(payload.key)
		elseif kind == "tutorial" then
			tutorialPrompt(payload)
		elseif kind == "presentation" then
			presentation(payload)
		elseif kind == "results" then
			results(payload)
		elseif kind == "replay" then
			refs.replay.Visible = true
			task.delay((payload.length or 4) + 0.4, function()
				refs.replay.Visible = false
			end)
		elseif kind == "rematchVotes" and refs.rematch and refs.rematch.Parent then
			refs.rematch.Text = "🔁 " .. State.t("votos", { v = payload.votes, n = payload.needed })
		elseif kind == "kickoff" then
			-- Cierra presentaciones abiertas al empezar a jugar.
			for _, c in Screens.modalLayer():GetChildren() do
				c:Destroy()
			end
		end
	end)
	State.player:GetAttributeChangedSignal("Tutorial"):Connect(function()
		if (State.player:GetAttribute("Tutorial") or "") == "" then
			refs.tut.Visible = false
			refs.skip.Visible = false
		end
	end)
end

return MatchScreens
