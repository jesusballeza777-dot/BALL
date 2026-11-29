--[[
	MatchScreens — presentación, resultados, subtítulos, tutorial y rueda de gestos (DOC 05, Vol. II).

	· Presentación (P-05): 8 s con las tarjetas de los 8 jugadores (título, 3 insignias, técnica favorita),
	  elección de posición y botón «Listo»: si los 8 pulsan «Listo», empieza antes.
	· Resultados (P-08, ≤ 25 s): primero la Jugada del partido (10 s), luego victoria/derrota, MVP, XP,
	  Retales, PL con la etiqueta de la división, retos completados, consejo de Don Relleno y revancha
	  «Sí / No» durante 10 s (con 6 de 8 o el 75 % de los humanos, misma sala). Si el guardado falló, se ve
	  «Progreso pendiente».
	· Subtítulos (DOC 03 §3.8, D-21): cada cliente elige sus propias líneas con su director; aquí solo se
	  dibujan. Rayas en Amarillo Botón y Rombo en Azul Vaquero; Don Relleno en Crema Hilo. Tamaño S/M/L.
	· Tutorial (§5.4): iconos grandes y texto mínimo (US-05: aprender en 90 s sin leer).
	· Gestos (§4.16): rueda de 8 que sustituye al chat, con iconos.
]]

local UserInputService = game:GetService("UserInputService")

local MatchScreens = {}

local State, T, Screens, Catalog, CommentaryLines, Strings, Audio, Input, Config
local refs: { [string]: any } = {}

function MatchScreens.init(state, theme, screens, audio, input)
	State = state
	T = theme
	Screens = screens
	Audio = audio
	Input = input
	Config = state.Config
	Catalog = require(state.Shared.CatalogDefinitions)
	CommentaryLines = require(state.Shared.Content.CommentaryLines)
	Strings = require(state.Shared.Content.Strings)
end

local function posIcon(pos: string?): string
	local p = pos and Config.Positions[pos]
	return if type(p) == "table" and p.icon then p.icon else ""
end

local SUB_SIZE = { S = 16, M = 20, L = 26 }

---------------------------------------------------------------------------
-- Construcción de la capa
---------------------------------------------------------------------------
function MatchScreens.build(layer: Frame)
	-- Subtítulos (abajo, por encima de las manos).
	local subs = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(820, 170),
		Parent = layer,
	})
	T.list(subs, false, 6, Enum.HorizontalAlignment.Center)
	local ll = subs:FindFirstChildOfClass("UIListLayout")
	if ll then
		ll.VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
	refs.subs = subs
	-- Indicación del tutorial (arriba).
	local tut = T.panel(layer, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 110),
		Size = UDim2.fromOffset(520, 120),
		Visible = false,
	})
	local tutIcon = T.label(tut, "", 64, {
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.fromOffset(100, 100),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local tutText = T.title(tut, "", 26, { Position = UDim2.fromOffset(126, 14), Size = UDim2.new(1, -140, 0, 40) })
	local tutKey = T.chip(
		tut,
		"",
		T.C.red,
		{ Position = UDim2.fromOffset(126, 66), TextSize = 18, Size = UDim2.fromOffset(0, 34) }
	)
	refs.tut, refs.tutIcon, refs.tutText, refs.tutKey = tut, tutIcon, tutText, tutKey
	local skip = T.button(layer, State.t("tut_saltar"), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(200, 42),
		TextSize = 16,
		BackgroundColor3 = T.C.locked,
		TextColor3 = T.C.ink,
		Visible = false,
	}, function()
		State.action("skipTutorial")
	end)
	refs.skip = skip
	MatchScreens.buildGestureWheel(layer)
end

---------------------------------------------------------------------------
-- Subtítulos: calcetines y Don Relleno
---------------------------------------------------------------------------
local function subtitlesOn(): boolean
	return State.settings.subtitulos ~= false and State.settings.voces ~= "Desactivados"
end

function MatchScreens.subtitle(speaker: string, text: string, color: Color3, seconds: number?)
	if not subtitlesOn() then
		return
	end
	local size = SUB_SIZE[State.settings.tamanoSubtitulos or "M"] or 20
	local row = T.new("Frame", {
		BackgroundColor3 = T.C.ink,
		BackgroundTransparency = 0.15,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, size + 20),
		Parent = refs.subs,
	})
	T.corner(row, 14)
	T.pad(row, 10)
	T.list(row, true, 10)
	local chip = T.chip(row, speaker, color, { TextSize = math.max(14, size - 4), LayoutOrder = 1 })
	-- Texto oscuro sobre los fondos claros (Amarillo Botón, Crema Hilo); blanco sobre Azul Vaquero.
	local lum = color.R * 0.299 + color.G * 0.587 + color.B * 0.114
	chip.TextColor3 = if lum > 0.6 then T.C.ink else T.C.white
	local l = T.label(row, text, size, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, size + 6),
		TextColor3 = T.C.white,
		LayoutOrder = 2,
		TextWrapped = false,
		Font = T.Font.bold,
	})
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

-- Una línea de comentario (una parte o varias, si es un diálogo de la pareja).
local function comment(id: string, speaker: string?, vars)
	local parts = CommentaryLines.parts(id, State.lang, vars)
	if #parts == 0 then
		return
	end
	for i, part in parts do
		local who = part[1] or speaker or "Rayas"
		local color = Config.Commentary.SubtitleColors[who] or T.C.red
		local icon = if who == "Rayas" then "🧦 " else "🧦◆ "
		task.delay((i - 1) * 1.6, function()
			MatchScreens.subtitle(icon .. who, part[2], color, 4)
			if State.settings.voces == "VozYSubtitulos" then
				Audio.speak(part[2], who)
			end
		end)
	end
end

local function don(key: string, params)
	local text = State.t(key, params)
	MatchScreens.subtitle("🧸 Don Relleno", text, Config.Commentary.SubtitleColors.Don, 5)
	if State.settings.voces == "VozYSubtitulos" then
		Audio.speak(text, "Don")
	end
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
		return if touch then "⤒" elseif pad then "X" else "E"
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
-- Presentación (P-05): tarjetas, posiciones y «Listo»
---------------------------------------------------------------------------
local presentationRefs = nil

local function presentation(payload)
	local shade, body = T.modal(Screens.modalLayer(), State.t("estado_Presentacion"), UDim2.new(0.9, 0, 0.66, 0))
	shade.BackgroundTransparency = 0.7
	local cols = {
		A = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.37, 0, 1, -10), Parent = body }),
		B = T.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0.37, 0, 1, -10),
			Parent = body,
		}),
	}
	for _, c in cols do
		T.list(c, false, 6)
	end
	local posLabels = {}
	for i, card in payload.cards or {} do
		local tc = State.teamColors(card.team)
		local f = T.new(
			"Frame",
			{ BackgroundColor3 = tc.color, Size = UDim2.new(1, 0, 0, 74), LayoutOrder = i, Parent = cols[card.team] }
		)
		T.corner(f, 12)
		local pos = ""
		for _, p in payload.positions or {} do
			if p.id == card.id then
				pos = posIcon(p.position)
			end
		end
		local name = T.title(
			f,
			pos .. " " .. card.name .. (if card.isBot then " 🔘" else ""),
			19,
			{ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 26), TextColor3 = T.C.white }
		)
		posLabels[card.id] = { label = name, name = card.name, isBot = card.isBot }
		local badges = {}
		for _ in card.badges or {} do
			table.insert(badges, "🏅")
		end
		local fav = if card.favorite and card.favorite ~= ""
			then State.t("favorita", { t = State.t("tec_" .. card.favorite) })
			else ""
		T.label(
			f,
			(card.title or "") .. "  " .. table.concat(badges, "") .. "\n" .. fav,
			13,
			{ Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 40), TextColor3 = T.C.white }
		)
	end
	-- Elección de posición y «Listo» (centro).
	local mid = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.24, 0, 1, 0),
		Parent = body,
	})
	T.list(mid, false, 6, Enum.HorizontalAlignment.Center)
	T.title(
		mid,
		State.t("elige_posicion"),
		20,
		{ Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center }
	)
	for i, p in Config.Positions.Order do
		T.button(
			mid,
			posIcon(p) .. " " .. State.t("pos_" .. p),
			{ Size = UDim2.new(1, 0, 0, 48), TextSize = 17, LayoutOrder = i * 2 },
			function()
				State.action("position", p)
			end
		)
		T.label(mid, State.t("pos_desc_" .. p), 12, {
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = i * 2 + 1,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = T.C.muted,
		})
	end
	local ready
	ready = T.button(mid, "✔ " .. State.t("listo"), {
		Size = UDim2.new(1, 0, 0, Config.UI.PrimaryButtonHeight),
		TextSize = 24,
		LayoutOrder = 20,
		BackgroundColor3 = T.C.green,
	}, function()
		State.action("ready") -- R-04
		ready.BackgroundColor3 = T.C.locked
		ready.Active = false
	end)
	local count = T.label(mid, "", 15, {
		Size = UDim2.new(1, 0, 0, 22),
		LayoutOrder = 21,
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = T.Font.bold,
	})
	local timer = T.label(mid, "", 14, {
		Size = UDim2.new(1, 0, 0, 20),
		LayoutOrder = 22,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = T.C.muted,
	})
	presentationRefs = { shade = shade, count = count, posLabels = posLabels }
	local duration = payload.duration or Config.Match.PresentationDuration
	task.spawn(function()
		for i = duration, 1, -1 do
			if not shade.Parent then
				return
			end
			timer.Text = i .. " s"
			task.wait(1)
		end
		if shade.Parent then
			shade:Destroy()
		end
	end)
end

local function updatePositions(list)
	if not presentationRefs or not presentationRefs.shade.Parent then
		return
	end
	for _, p in list or {} do
		local r = presentationRefs.posLabels[p.id]
		if r then
			r.label.Text = posIcon(p.position) .. " " .. r.name .. (if r.isBot then " 🔘" else "")
		end
	end
end

---------------------------------------------------------------------------
-- Resultados (P-08)
---------------------------------------------------------------------------
local function results(payload)
	-- Primero la Jugada del partido (10 s, Replay), luego el panel. Total ≤ 25 s.
	local replayLen = payload.replay or Config.Match.PostMatchReplay
	task.delay(replayLen + 0.6, function()
		local s = payload.summary or {}
		local r = payload.rewards or {}
		local outcomeKey = if s.outcome == "win" then "victoria" elseif s.outcome == "loss" then "derrota" else "empate"
		local score = s.score or { A = 0, B = 0 }
		local shade, body =
			T.modal(Screens.modalLayer(), State.t(outcomeKey) .. string.format("   %d – %d", score.A, score.B))
		-- Columna 1: MVP y estadísticas.
		local left = T.panel(body, { Size = UDim2.new(0.33, -8, 1, -74) })
		T.pad(left, 14)
		T.list(left, false, 6)
		if payload.mvp then
			T.title(left, "⭐ " .. State.t("mvp") .. ": " .. payload.mvp.name, 22, { TextColor3 = T.C.red })
		end
		T.title(left, State.t("estadisticas"), 18)
		local st = s.stats or {}
		for _, k in
			{
				{ "goles", st.goals },
				{ "placajes", st.tackles },
				{ "pases", st.passes },
				{ "catapultas", st.catapults },
				{ "faltas", st.fouls },
			}
		do
			T.label(left, State.t(k[1]) .. ": " .. tostring(k[2] or 0), 17)
		end
		if payload.highlight then
			T.label(
				left,
				"🎬 " .. State.t("jugada_partido") .. " · " .. tostring(payload.highlight.score or 0),
				15,
				{ TextColor3 = T.C.muted, Font = T.Font.bold }
			)
		end
		-- Columna 2: recompensas, liga y retos.
		local mid = T.panel(body, { Position = UDim2.new(0.33, 0, 0, 0), Size = UDim2.new(0.34, -8, 1, -74) })
		T.pad(mid, 14)
		T.list(mid, false, 6)
		T.title(mid, State.t("recompensas"), 18)
		T.label(
			mid,
			State.t("xp_ganada", { n = r.xp or 0 })
				.. "   🧵 +"
				.. tostring(r.retales or 0)
				.. " "
				.. State.t("retales"),
			18,
			{ Font = T.Font.bold }
		)
		if (r.levelUps or 0) > 0 then
			T.label(
				mid,
				"⬆ " .. State.t("subes_nivel", { n = r.level or (State.profile and State.profile.level) or 0 }),
				18,
				{ TextColor3 = T.C.green, Font = T.Font.bold }
			)
		end
		if r.league then
			local lg = r.league
			local plText = if lg.placement and lg.placement > 0
				then State.t("colocacion", { n = lg.placement })
				elseif lg.visible == false then State.t("colocacion", { n = 0 })
				else (lg.label or "") .. " · " .. State.t("pl", { n = lg.pl or 0 }) .. (if (lg.delta or 0)
						~= 0
					then string.format("  (%+d)", lg.delta)
					else "")
			T.label(mid, "🏆 " .. plText, 16, { Font = T.Font.bold })
			if lg.promoted then
				T.label(
					mid,
					"🎉 " .. State.t("ascenso", { d = lg.label or "" }),
					18,
					{ TextColor3 = T.C.gold, Font = T.Font.bold }
				)
			end
		end
		for _, id in r.challengesDone or {} do
			T.label(
				mid,
				"🎯 " .. State.t("reto_" .. id) .. "  ✔",
				15,
				{ TextColor3 = T.C.green, Font = T.Font.bold }
			)
		end
		if #(r.challengesDone or {}) > 0 then
			T.label(
				mid,
				State.t(
					"reto_completado",
					{ xp = Config.Challenges.XP * #r.challengesDone, r = Config.Challenges.Retales * #r.challengesDone }
				),
				13,
				{ TextColor3 = T.C.muted }
			)
		end
		for _, id in r.newItems or {} do
			local item = Catalog.get(id)
			if item then
				T.label(
					mid,
					"🎁 " .. item.name,
					17,
					{ TextColor3 = Catalog.RarityColors[item.rarity], Font = T.Font.bold }
				)
			end
		end
		if r.advice then
			local params = table.clone(r.adviceParams or {})
			if params.technique then
				params.tec = State.t("tec_" .. params.technique)
				params.tier = State.t("tier_" .. (params.next or "Bronce"))
			end
			T.label(
				mid,
				"🧸 " .. Strings.get(r.advice, State.lang, params),
				15,
				{ AutomaticSize = Enum.AutomaticSize.Y, TextColor3 = Color3.fromRGB(120, 80, 40) }
			)
			don(r.advice, params)
		end
		if r.saved == false then
			T.chip(mid, "⏳ " .. State.t("progreso_pendiente"), T.C.orange, { TextSize = 14 })
		end
		-- Columna 3: técnicas.
		local right = T.panel(
			body,
			{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.33, -8, 1, -74) }
		)
		T.pad(right, 14)
		T.title(right, State.t("tecnicas"), 18, { Size = UDim2.new(1, 0, 0, 24) })
		local tl = T.scroll(right, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
		T.list(tl, false, 6)
		for i, tinfo in r.techniques or {} do
			local row = T.new(
				"Frame",
				{ BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 36), LayoutOrder = i, Parent = tl }
			)
			T.label(
				row,
				State.t("tec_" .. tinfo.technique)
					.. (if tinfo.tier and tinfo.tier ~= "" then " · " .. State.t("tier_" .. tinfo.tier) else ""),
				14,
				{ Size = UDim2.new(1, 0, 0, 18), Font = T.Font.bold }
			)
			local _, fill = T.bar(row, T.C.gold, { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 10) })
			fill.Size = UDim2.fromScale(math.clamp(tinfo.progress or 0, 0, 1), 1)
		end
		-- Botones: revancha Sí / No (10 s) o, tras el tutorial, «otra partida».
		local bar = T.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, 0, 0, 64),
			Parent = body,
		})
		T.list(bar, true, 12, Enum.HorizontalAlignment.Center)
		if r.tutorial then
			T.button(bar, "▶ " .. State.t("otra_partida"), {
				Size = UDim2.fromOffset(300, Config.UI.PrimaryButtonHeight),
				TextSize = 24,
				BackgroundColor3 = T.C.green,
			}, function()
				shade:Destroy()
				task.delay(0.5, function()
					State.request("queueJoin", "Casual")
				end)
			end)
		else
			local voted = false
			local yes, no
			local function vote(v: boolean)
				if voted then
					return
				end
				voted = true
				State.action("rematch", v) -- R-05: sí o no, una vez
				yes.BackgroundColor3 = if v then T.C.green else T.C.locked
				no.BackgroundColor3 = if v then T.C.locked else T.C.ink
			end
			yes = T.button(bar, "🔁 " .. State.t("revancha_si"), {
				Size = UDim2.fromOffset(240, Config.UI.PrimaryButtonHeight),
				TextSize = 22,
				BackgroundColor3 = T.C.blue,
			}, function()
				vote(true)
			end)
			no = T.button(bar, State.t("revancha_no"), {
				Size = UDim2.fromOffset(140, Config.UI.PrimaryButtonHeight),
				TextSize = 20,
				BackgroundColor3 = T.C.ink,
			}, function()
				vote(false)
				shade:Destroy()
			end)
			refs.rematchVotes = T.label(
				bar,
				State.t("revancha_votos", { n = 0, needed = Config.Match.RematchMinAccept }),
				16,
				{ Size = UDim2.fromOffset(180, Config.UI.PrimaryButtonHeight), Font = T.Font.bold }
			)
			local window = payload.rematchWindow or Config.Match.RematchVoteWindow
			task.delay(window, function()
				if not voted and yes.Parent then
					yes.BackgroundColor3 = T.C.locked
					yes.Active = false
					voted = true -- sin respuesta = no
				end
			end)
		end
		local total = payload.duration or Config.Match.ResultsDuration
		task.delay(math.max(4, total - replayLen - 1), function()
			if shade.Parent then
				shade:Destroy()
			end
		end)
	end)
end

---------------------------------------------------------------------------
-- Rueda de gestos (8): Lánzame, Cadena, Atrás, Aquí, Bien, Perdón, Saludo, Celebrar
---------------------------------------------------------------------------
function MatchScreens.buildGestureWheel(layer: Frame)
	local wheel = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(380, 380),
		Visible = false,
		Parent = layer,
	})
	local center = T.new("Frame", {
		BackgroundColor3 = T.C.ink,
		BackgroundTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(110, 110),
		Parent = wheel,
	})
	T.corner(center, 55)
	T.label(center, "💬", 40, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	local list = Config.Gestures.List
	local function close()
		wheel.Visible = false
	end
	local function send(g: string)
		State.action("gesture", g)
		Audio.play("Gesto_" .. g)
		close()
	end
	for i, g in list do
		local a = (i - 1) / #list * math.pi * 2 - math.pi / 2
		T.button(wheel, Config.Gestures.Icons[g] .. "\n" .. i .. " · " .. State.t("gesto_" .. g), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(a) * 140, 0.5, math.sin(a) * 140),
			Size = UDim2.fromOffset(108, 74),
			TextSize = 15,
			BackgroundColor3 = T.C.red,
		}, function()
			send(g)
		end)
	end
	refs.wheel = wheel
	-- Teclado: 1–8 eligen directamente mientras la rueda está abierta.
	UserInputService.InputBegan:Connect(function(input, processed)
		if not wheel.Visible or processed then
			return
		end
		local n = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= #list then
			send(list[n])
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
			send(direct[kc])
			return
		end
		wheel.Visible = not wheel.Visible
	end
end

---------------------------------------------------------------------------
-- Enlace de eventos
---------------------------------------------------------------------------
function MatchScreens.start()
	-- Líneas elegidas por el director de este cliente (ClientState).
	State.CommentLine:Connect(function(id, speaker, vars)
		comment(id, speaker, vars)
	end)
	State.MatchEvent:Connect(function(kind, payload)
		payload = payload or {}
		if kind == "comment" then
			comment(payload.id, payload.speaker, payload.vars) -- guion del tutorial
		elseif kind == "don" then
			-- Consejo del patio (Lobby): «Te faltan {n} de {technique} para la {next}».
			local params = payload.params
				or {
					n = payload.n,
					technique = if payload.technique then State.t("tec_" .. payload.technique) else nil,
					next = if payload.next then State.t("tier_" .. payload.next) else nil,
				}
			don(payload.key, params)
		elseif kind == "tutorial" then
			tutorialPrompt(payload)
		elseif kind == "presentation" then
			presentation(payload)
		elseif kind == "positions" then
			updatePositions(payload)
		elseif kind == "readyCount" then
			if presentationRefs and presentationRefs.shade.Parent then
				presentationRefs.count.Text = State.t("listos", { n = payload.ready, t = payload.total })
			end
		elseif kind == "results" then
			results(payload)
		elseif kind == "rematchVotes" and refs.rematchVotes and refs.rematchVotes.Parent then
			refs.rematchVotes.Text = State.t("revancha_votos", { n = payload.votes, needed = payload.needed })
		elseif kind == "kickoff" then
			-- Cierra presentaciones abiertas al empezar a jugar.
			for _, c in Screens.modalLayer():GetChildren() do
				c:Destroy()
			end
			presentationRefs = nil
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
