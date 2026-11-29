--[[
	MetaScreens — Club, Liga, Tienda, Pase, Retos, Torneos, Perfil y Ajustes.

	Club (DOC 04 §4.14, Vol. II): tipos Abierto/Solicitud/Cerrado, solicitudes, rangos y permisos,
	nivel de club con puntadas, emblema combinatorio, buscador y liga de clubes.
	Liga (§4.12): etiqueta III/II/I, PL, colocación, protección, división máxima y clasificaciones.
	Tienda (DOC 07 §7.10–7.13): precios en tiempo real, Retales, variantes de color, conjuntos con la regla del
	75 % y calendario público; sin temporizadores de presión ni azar.
	Pase (§7.9): 40 niveles de 600 XP; impares gratis y pares premium.
	Retos (§7.7), Torneos (P-14), Perfil (P-13) y Ajustes (§5.10 completo, con reasignación de teclas).
]]

local Players = game:GetService("Players")

local MetaScreens = {}

local State, T, Screens, Emblem, Catalog, EmblemRules, Progression

function MetaScreens.init(state, theme, screens, emblemMod)
	State = state
	T = theme
	Screens = screens
	Emblem = emblemMod
	Catalog = require(state.Shared.CatalogDefinitions)
	EmblemRules = require(state.Shared.Logic.EmblemRules)
	Progression = require(state.Shared.Logic.Progression)
end

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") and c.Name ~= "Costura" then
			c:Destroy()
		end
	end
end

local function err(e)
	Screens.toast(State.t("aviso_error", { why = tostring(e) }), T.C.red)
end

---------------------------------------------------------------------------
-- Club
---------------------------------------------------------------------------
local function emblemEditor(parent: Instance, emblem, onChange)
	local preview = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(120, 120), Parent = parent })
	local function redraw()
		clear(preview)
		Emblem.render(preview, emblem, UDim2.fromScale(1, 1))
		onChange(emblem)
	end
	local controls = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(136, 0),
		Size = UDim2.new(1, -136, 0, 260),
		Parent = parent,
	})
	T.list(controls, false, 6)
	local function stepper(label: string, key: string, max: number, names)
		local row = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = controls })
		T.label(row, label, 16, { Size = UDim2.fromOffset(110, 40), Font = T.Font.bold })
		local value = T.label(row, "", 16, {
			Position = UDim2.fromOffset(160, 0),
			Size = UDim2.fromOffset(130, 40),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local function show()
			value.Text = if names then tostring(names[emblem[key]]) else tostring(emblem[key])
		end
		T.button(
			row,
			"◀",
			{ Position = UDim2.fromOffset(112, 2), Size = UDim2.fromOffset(44, 36), TextSize = 18 },
			function()
				emblem[key] = ((emblem[key] - 2) % max) + 1
				show()
				redraw()
			end
		)
		T.button(
			row,
			"▶",
			{ Position = UDim2.fromOffset(294, 2), Size = UDim2.fromOffset(44, 36), TextSize = 18 },
			function()
				emblem[key] = (emblem[key] % max) + 1
				show()
				redraw()
			end
		)
		show()
	end
	stepper(State.t("forma"), "shape", #EmblemRules.Shapes, EmblemRules.Shapes)
	stepper(State.t("simbolo"), "symbol", #EmblemRules.Symbols, EmblemRules.Symbols)
	stepper(State.t("patron"), "pattern", #EmblemRules.Patterns, EmblemRules.Patterns)
	-- Colores: 3 papeles × 16 muestras.
	local role = 1
	local roleRow = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Parent = controls })
	T.list(roleRow, true, 6)
	local roleButtons = {}
	for r = 1, 3 do
		roleButtons[r] = T.button(
			roleRow,
			State.t("colores") .. " " .. r,
			{ Size = UDim2.fromOffset(110, 32), TextSize = 14, BackgroundColor3 = if r == 1 then T.C.red else T.C.ink },
			function()
				role = r
				for k, b in roleButtons do
					b.BackgroundColor3 = if k == role then T.C.red else T.C.ink
				end
			end
		)
	end
	local swatches = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = controls })
	T.list(swatches, true, 3)
	for i, c in EmblemRules.Colors do
		local sw =
			T.new("TextButton", { Text = "", BackgroundColor3 = c, Size = UDim2.fromOffset(22, 32), Parent = swatches })
		T.corner(sw, 6)
		T.stroke(sw, T.C.ink, 1)
		sw.Activated:Connect(function()
			emblem.colors[role] = i
			redraw()
		end)
	end
	redraw()
end

function MetaScreens.club()
	local _, body = T.modal(Screens.modalLayer(), "🛡 " .. State.t("club"))
	local function render()
		clear(body)
		local loading = T.label(body, State.t("cargando"), 18)
		task.spawn(function()
			local ok, club = State.request("clubInfo")
			loading:Destroy()
			if ok and club then
				MetaScreens.clubView(body, club, render)
			else
				MetaScreens.clubJoinView(body, render)
			end
		end)
	end
	render()
end

function MetaScreens.clubView(body: Instance, club, rerender)
	local head = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 110), Parent = body })
	Emblem.render(head, club.emblem, UDim2.fromOffset(100, 100))
	T.title(head, club.name, 32, { Position = UDim2.fromOffset(116, 0), Size = UDim2.new(1, -116, 0, 40) })
	T.label(
		head,
		State.t("club_miembros", { n = #club.members })
			.. "  ·  "
			.. State.t("club_jornada", { n = club.jornada, p = math.floor(club.jornadaPoints) })
			.. "  ·  "
			.. string.rep("⭐", club.stars or 0),
		16,
		{ Position = UDim2.fromOffset(116, 42), Size = UDim2.new(1, -116, 0, 24) }
	)
	-- Nivel de club (1–20) con puntadas; tipo de club (Abierto · Solicitud · Cerrado).
	T.label(
		head,
		State.t("rango")
			.. ": "
			.. State.Config.Club.RankLabels[club.myRank or "Aspirante"]
			.. "  ·  "
			.. State.t("club_nivel", { n = club.level or 1 })
			.. string.format(
				" (%d/%d)",
				(club.puntadas or 0) % State.Config.Club.PuntadasPerLevel,
				State.Config.Club.PuntadasPerLevel
			)
			.. "  ·  "
			.. State.t("club_tipo_" .. (club.type or "Abierto")),
		15,
		{ Position = UDim2.fromOffset(116, 68), Size = UDim2.new(1, -116, 0, 24), Font = T.Font.bold }
	)

	local list = T.scroll(body, { Position = UDim2.fromOffset(0, 120), Size = UDim2.new(0.6, 0, 1, -120) })
	T.list(list, false, 6)
	for i, m in club.members do
		local row = T.new(
			"Frame",
			{ BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -12, 0, 46), LayoutOrder = i, Parent = list }
		)
		T.corner(row, 10)
		T.label(row, "  " .. m.name, 17, { Size = UDim2.new(0.45, 0, 1, 0), Font = T.Font.bold })
		T.chip(row, State.Config.Club.RankLabels[m.rank], T.C.ink, { Position = UDim2.new(0.45, 0, 0.5, -12) })
		if
			club.permissions
			and club.permissions.rangos
			and m.userId ~= State.player.UserId
			and m.rank ~= "Presidente"
		then
			local nextRank = if m.rank == "Aspirante" then "Jugador" elseif m.rank == "Jugador" then "Capitan" else nil
			if nextRank then
				T.button(row, "⬆", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -56, 0.5, 0),
					Size = UDim2.fromOffset(44, 36),
					TextSize = 18,
					BackgroundColor3 = T.C.green,
				}, function()
					local ok, e = State.request("clubSetRank", m.userId, nextRank)
					if ok then
						rerender()
					else
						err(e)
					end
				end)
			end
		end
		if
			club.permissions
			and club.permissions.expulsar
			and m.userId ~= State.player.UserId
			and m.rank ~= "Presidente"
		then
			T.button(row, "✕", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(44, 36),
				TextSize = 18,
			}, function()
				local ok, e = State.request("clubKick", m.userId)
				if ok then
					rerender()
				else
					err(e)
				end
			end)
		end
	end

	local side = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0.62, 0, 0, 120),
		Size = UDim2.new(0.38, 0, 1, -120),
		Parent = body,
	})
	T.list(side, false, 8)
	-- Solicitudes pendientes (clubes «Solicitud»): aceptar o rechazar.
	if club.permissions and club.permissions.aceptar and #(club.pending or {}) > 0 then
		T.title(
			side,
			State.t("club_solicitudes") .. " (" .. #club.pending .. ")",
			18,
			{ Size = UDim2.new(1, 0, 0, 24) }
		)
		for _, p in club.pending do
			local r = T.new("Frame", { BackgroundColor3 = T.C.paper, Size = UDim2.new(1, 0, 0, 42) })
			r.Parent = side
			T.corner(r, 10)
			T.label(r, "  " .. p.name, 15, { Size = UDim2.new(1, -110, 1, 0), Font = T.Font.bold })
			for k, yes in { true, false } do
				T.button(r, if yes then "✔" else "✕", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -6 - (k - 1) * 50, 0.5, 0),
					Size = UDim2.fromOffset(44, 34),
					TextSize = 16,
					BackgroundColor3 = if yes then T.C.green else T.C.ink,
				}, function()
					local ok, e = State.request("clubApprove", p.userId, yes)
					if ok then
						rerender()
					else
						err(e)
					end
				end)
			end
		end
	end
	-- Tipo de club (Presidente).
	if club.permissions and club.permissions.emblema then
		local tr = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = side })
		T.list(tr, true, 6)
		for _, ty in State.Config.Club.Types do
			T.button(tr, State.t("club_tipo_" .. ty), {
				Size = UDim2.fromOffset(108, 38),
				TextSize = 14,
				BackgroundColor3 = if club.type == ty then T.C.red else T.C.ink,
			}, function()
				local ok, e = State.request("clubSetType", ty)
				if ok then
					rerender()
				else
					err(e)
				end
			end)
		end
	end
	T.title(side, State.t("jugadores_aqui"), 18, { Size = UDim2.new(1, 0, 0, 24) })
	local here = T.scroll(side, { Size = UDim2.new(1, 0, 0, 220) })
	T.list(here, false, 6)
	task.spawn(function()
		local ok, players = State.request("clubPlayersHere")
		if ok then
			for i, p in players do
				if not p.inClub then
					T.button(
						here,
						"＋ " .. p.name,
						{ Size = UDim2.new(1, -10, 0, 38), TextSize = 15, LayoutOrder = i, BackgroundColor3 = T.C.blue },
						function()
							local ok2, e = State.request("clubInvite", p.userId)
							if ok2 then
								Screens.toast("✉ " .. p.name)
							else
								err(e)
							end
						end
					)
				end
			end
		end
	end)
	if club.permissions and club.permissions.emblema then
		T.button(
			side,
			"🎨 " .. State.t("emblema"),
			{ Size = UDim2.new(1, 0, 0, 44), TextSize = 18, BackgroundColor3 = T.C.ink },
			function()
				local _, eb = T.modal(Screens.modalLayer(), State.t("emblema"), UDim2.fromOffset(560, 380))
				local edited = table.clone(club.emblem)
				edited.colors = table.clone(club.emblem.colors)
				emblemEditor(eb, edited, function() end)
				T.button(eb, State.t("guardar_conjunto"), {
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, 0, 1, 0),
					Size = UDim2.fromOffset(160, 44),
				}, function()
					local ok, e = State.request("clubEmblem", edited)
					if ok then
						Screens.toast("✔ " .. State.t("aviso_guardado"), T.C.green)
					else
						err(e)
					end
				end)
			end
		)
	end
	T.button(
		side,
		State.t("club_salir"),
		{ Size = UDim2.new(1, 0, 0, 44), TextSize = 18, BackgroundColor3 = T.C.locked, TextColor3 = T.C.ink },
		function()
			State.request("clubLeave")
			rerender()
		end
	)
end

function MetaScreens.clubJoinView(body: Instance, rerender)
	-- Crear (nivel 5+): nombre filtrado + emblema por piezas (US-08).
	local left = T.panel(body, { Size = UDim2.new(0.55, -8, 1, 0) })
	T.pad(left, 16)
	T.title(left, State.t("club_crear"), 24, { Size = UDim2.new(1, 0, 0, 30), TextColor3 = T.C.red })
	T.label(
		left,
		State.t("club_nivel_min"),
		15,
		{ Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 22), TextColor3 = T.C.muted }
	)
	local nameBox = T.new("TextBox", {
		PlaceholderText = State.t("club_nombre"),
		Text = "",
		ClearTextOnFocus = false,
		Font = T.Font.bold,
		TextSize = 20,
		TextColor3 = T.C.ink,
		BackgroundColor3 = T.C.paper,
		Position = UDim2.fromOffset(0, 62),
		Size = UDim2.new(1, 0, 0, 44),
		Parent = left,
	})
	T.corner(nameBox, 10)
	T.stroke(nameBox, T.C.ink, 2)
	local emblem = EmblemRules.default()
	-- Tipo del club nuevo (Abierto por defecto).
	local createType = "Abierto"
	local typeRow = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 112),
		Size = UDim2.new(1, 0, 0, 36),
		Parent = left,
	})
	T.list(typeRow, true, 6)
	local typeButtons = {}
	for i, ty in State.Config.Club.Types do
		typeButtons[ty] = T.button(typeRow, State.t("club_tipo_" .. ty), {
			Size = UDim2.fromOffset(110, 34),
			TextSize = 14,
			LayoutOrder = i,
			BackgroundColor3 = if ty == createType then T.C.red else T.C.ink,
		}, function()
			createType = ty
			for k, b in typeButtons do
				b.BackgroundColor3 = if k == createType then T.C.red else T.C.ink
			end
		end)
	end
	local editor = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 154),
		Size = UDim2.new(1, 0, 0, 250),
		Parent = left,
	})
	emblemEditor(editor, emblem, function() end)
	T.button(
		left,
		State.t("club_crear"),
		{ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 52) },
		function()
			local ok, e = State.request("clubCreate", nameBox.Text, emblem, createType)
			if ok then
				rerender()
			else
				err(e)
			end
		end
	)
	-- Unirse a un club abierto.
	local right = T.panel(
		body,
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.45, -8, 1, 0) }
	)
	T.pad(right, 16)
	T.title(right, State.t("clubes_abiertos"), 22, { Size = UDim2.new(1, 0, 0, 28) })
	local search = T.new("TextBox", {
		PlaceholderText = "🔎 " .. State.t("club_buscar"),
		Text = "",
		ClearTextOnFocus = false,
		Font = T.Font.bold,
		TextSize = 16,
		TextColor3 = T.C.ink,
		BackgroundColor3 = T.C.paper,
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 38),
		Parent = right,
	})
	T.corner(search, 10)
	local list = T.scroll(right, { Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 1, -80) })
	T.list(list, false, 8)
	local function load(query: string?)
		clear(list)
		local ok, clubs = State.request("clubBrowse", query)
		if not ok then
			return
		end
		for i, c in clubs do
			local row = T.new(
				"Frame",
				{ BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -10, 0, 64), LayoutOrder = i, Parent = list }
			)
			T.corner(row, 12)
			Emblem.render(row, c.emblem, UDim2.fromOffset(56, 56), UDim2.fromOffset(4, 4))
			T.label(
				row,
				c.name
					.. "\n"
					.. State.t("club_miembros", { n = c.members })
					.. " · "
					.. State.t("club_tipo_" .. (c.type or "Abierto")),
				15,
				{ Position = UDim2.fromOffset(66, 6), Size = UDim2.new(1, -180, 1, -12), Font = T.Font.bold }
			)
			T.button(row, State.t("club_unirse"), {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(104, 42),
				TextSize = 16,
				BackgroundColor3 = T.C.green,
			}, function()
				local ok2, e = State.request("clubJoin", c.id)
				if ok2 then
					if e and e.pending then
						Screens.toast("✉ " .. State.t("club_solicitudes"), T.C.blue)
					end
					rerender()
				else
					err(e)
				end
			end)
		end
	end
	search.FocusLost:Connect(function()
		task.spawn(load, search.Text)
	end)
	task.spawn(load, nil)
end

---------------------------------------------------------------------------
-- Liga (DOC 05 P-11, Vol. II): etiqueta III/II/I, PL, colocación, protección y división máxima
---------------------------------------------------------------------------
function MetaScreens.liga()
	local _, body = T.modal(Screens.modalLayer(), "🏆 " .. State.t("liga"))
	local loading = T.label(body, State.t("cargando"), 18)
	task.spawn(function()
		local ok, info = State.request("leagueInfo")
		loading:Destroy()
		if not ok then
			return
		end
		local cfg = State.Config.League
		local ladder = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 110), Parent = body })
		T.list(ladder, true, 12, Enum.HorizontalAlignment.Center)
		for i, d in cfg.Divisions do
			local cur = d == info.division and info.visible ~= false
			local b = T.panel(ladder, {
				Size = UDim2.fromOffset(150, 100),
				LayoutOrder = i,
				BackgroundColor3 = if cur then T.C.gold else T.C.cream,
			})
			T.title(b, cfg.DivisionLabels[d], 22, {
				Position = UDim2.fromOffset(0, 14),
				Size = UDim2.new(1, 0, 0, 30),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			T.label(b, string.rep("🧵", i), 16, {
				Position = UDim2.fromOffset(0, 54),
				Size = UDim2.new(1, 0, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
		local mid = T.new("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 120),
			Size = UDim2.new(1, 0, 0, 84),
			Parent = body,
		})
		local line
		if (info.placementLeft or 0) > 0 then
			line = State.t("colocacion", { n = info.placementLeft })
		else
			line = info.label .. "  ·  " .. State.t("pl", { n = info.pl }) .. " / " .. cfg.PointsPerSubdivision
		end
		line ..= "  ·  " .. State.t("temporada", { n = info.season }) .. " (" .. info.seasonWeeks .. " sem.)"
		if (info.protection or 0) > 0 then
			line ..= "  ·  🛡 " .. State.t("proteccion", { n = info.protection })
		end
		T.label(mid, line, 18, { Size = UDim2.new(1, 0, 0, 26), Font = T.Font.bold })
		local _, fill = T.bar(mid, T.C.gold, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 16) })
		fill.Size = UDim2.fromScale(
			if (info.placementLeft or 0) > 0 then 0 else math.clamp((info.pl or 0) / cfg.PointsPerSubdivision, 0, 1),
			1
		)
		T.label(
			mid,
			State.t("division_max", { d = info.maxLabel or "" })
				.. (if not info.canRanked then "   ·   🔒 " .. State.t("ranked_requisito") else ""),
			14,
			{ Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 22), TextColor3 = T.C.muted }
		)

		local top = T.panel(body, { Position = UDim2.fromOffset(0, 214), Size = UDim2.new(0.5, -8, 1, -214) })
		T.pad(top, 14)
		T.title(top, State.t("clasificacion"), 20, { Size = UDim2.new(1, 0, 0, 26) })
		local tl = T.scroll(top, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -32) })
		T.list(tl, false, 4)
		for _, e in info.top or {} do
			local name = tostring(e.userId)
			pcall(function()
				name = Players:GetNameFromUserIdAsync(e.userId)
			end)
			T.label(
				tl,
				string.format(
					"%d. %s — %s",
					e.rank,
					name,
					e.label or (cfg.DivisionLabels[e.division] or tostring(e.division))
				),
				16,
				{ LayoutOrder = e.rank }
			)
		end
		local clubs = T.panel(
			body,
			{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 214), Size = UDim2.new(0.5, -8, 1, -214) }
		)
		T.pad(clubs, 14)
		T.title(
			clubs,
			State.t("clasificacion_clubes") .. " · J" .. tostring(info.jornada),
			20,
			{ Size = UDim2.new(1, 0, 0, 26) }
		)
		local cl = T.scroll(clubs, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -32) })
		T.list(cl, false, 4)
		for _, e in info.clubs or {} do
			T.label(
				cl,
				string.format("%d. %s — %d", e.rank, e.name or e.clubId, math.floor(e.points or 0)),
				16,
				{ LayoutOrder = e.rank }
			)
		end
	end)
end

---------------------------------------------------------------------------
-- Tienda (DOC 07 §7.10–7.13, DOC 05 P-15/P-16, Vol. II)
-- Precios en tiempo real: el escaparate no trae precios; se piden con `shopPrices` por clave de producto
-- («tier:N», «pase», «kitclub»). Si el producto aún no existe (Studio), se ve el precio de referencia (ref.).
---------------------------------------------------------------------------
local function priceText(prices, key: string?): string
	local p = key and prices[key]
	if not p or not p.price then
		return "—"
	end
	return tostring(p.price) .. " R$" .. (if p.reference then " " .. State.t("precio_ref") else "")
end

local function itemCard(parent: Instance, item, label: string, owned: boolean, onBuy, extra)
	local c = T.new("Frame", { BackgroundColor3 = T.C.paper, Parent = parent })
	T.corner(c, 14)
	T.stroke(c, Catalog.RarityColors[item.rarity] or T.C.ink, 3)
	T.new("Frame", {
		BackgroundColor3 = Catalog.RarityColors[item.rarity] or T.C.ink,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 10),
		Parent = c,
	})
	T.title(c, item.name, 16, {
		Name = "Nombre",
		Position = UDim2.fromOffset(8, 14),
		Size = UDim2.new(1, -16, 0, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	T.label(
		c,
		(Catalog.RarityLabels[item.rarity] or "") .. (if item.slot then " · " .. State.t("slot_" .. item.slot) else ""),
		12,
		{
			Position = UDim2.fromOffset(8, 54),
			Size = UDim2.new(1, -16, 0, 16),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = T.C.muted,
		}
	)
	if extra then
		T.label(c, extra, 12, {
			Position = UDim2.fromOffset(8, 70),
			Size = UDim2.new(1, -16, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = T.C.ink,
			Font = T.Font.bold,
		})
	end
	if owned then
		T.chip(
			c,
			"✔ " .. State.t("ya_tienes"),
			T.C.green,
			{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10) }
		)
	elseif onBuy then
		T.button(c, label, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -16, 0, 38),
			TextSize = 16,
		}, onBuy)
	else
		T.chip(c, label, T.C.locked, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10) })
	end
	return c
end

local function buy(offer: string)
	local ok, res = State.request("shopBuy", offer)
	if not ok then
		err(res)
	elseif res and res.simulated then
		Screens.toast("🧪 " .. State.t("compra_simulada"), T.C.blue)
	end
end

function MetaScreens.tienda(startTab: string?)
	local _, body = T.modal(Screens.modalLayer(), "🧵 " .. State.t("tienda"))
	local tabsRow = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), Parent = body })
	T.list(tabsRow, true, 8)
	local content = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.new(1, 0, 1, -86),
		Parent = body,
	})
	T.label(body, "🤝 " .. State.t("tienda_nota"), 14, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 22),
		TextColor3 = T.C.muted,
	})
	local view
	local function show(tab: string)
		clear(content)
		if tab == "Pase" then
			MetaScreens.pase(content)
			return
		end
		task.spawn(function()
			local ok, data = State.request("shopCatalog")
			if not ok then
				return
			end
			-- Precios reales de todas las claves de producto de esta vista.
			local keys, seen = {}, {}
			local function want(k: string?)
				if k and not seen[k] then
					seen[k] = true
					table.insert(keys, k)
				end
			end
			for _, it in data.items do
				want(it.product)
			end
			for _, b in data.bundles do
				want(b.product)
			end
			want(data.passProduct)
			want(data.kitProduct)
			local _, prices = State.request("shopPrices", keys)
			prices = prices or {}
			local paid = data.paidAllowed ~= false

			local grid = T.scroll(content, { Size = UDim2.new(if tab == "Semana" then 0.7 else 1, -8, 1, 0) })
			T.grid(grid, UDim2.fromOffset(176, 160), 10)
			if tab == "Semana" or tab == "Siempre" then
				for _, entry in data.items do
					if (tab == "Semana") == entry.rotating then
						local item = Catalog.get(entry.itemId)
						if item then
							local extra = if entry.rotating then State.t("rotativo") else State.t("permanente")
							itemCard(
								grid,
								item,
								if paid then priceText(prices, entry.product) else State.t("no_disponible_region"),
								entry.owned,
								if paid
									then function()
										buy(entry.itemId)
									end
									else nil,
								extra
							)
						end
					end
				end
				if tab == "Semana" then
					local cal = T.panel(content, {
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.fromScale(1, 0),
						Size = UDim2.new(0.3, -8, 1, 0),
					})
					T.pad(cal, 12)
					T.title(cal, "📅 " .. State.t("tienda_calendario"), 18, { Size = UDim2.new(1, 0, 0, 24) })
					local cl = T.scroll(cal, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
					T.list(cl, false, 6)
					for i, wk in data.calendar or {} do
						local names = {}
						for _, id in wk.items do
							local it = Catalog.get(id)
							table.insert(names, it and it.name or id)
						end
						-- Calendario público: cada rotativo dice cuándo vuelve («Vuelve la semana N»).
						T.label(
							cl,
							State.t("vuelve", { n = wk.week }) .. ": " .. table.concat(names, ", "),
							14,
							{ LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.Y }
						)
					end
				end
			elseif tab == "Retales" then
				-- Sumidero de Retales: Común y Poco común de la tienda permanente y variantes de color (§7.5).
				T.chip(
					content,
					"🧵 " .. tostring(data.retales or 0),
					Color3.fromRGB(150, 110, 70),
					{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) }
				)
				for _, entry in data.items do
					local item = Catalog.get(entry.itemId)
					if item and entry.retales then
						itemCard(grid, item, "🧵 " .. entry.retales, entry.owned, function()
							local ok2, e = State.request("shopBuyRetales", entry.itemId)
							if ok2 then
								Screens.toast("✔ " .. item.name, T.C.green)
								show(view)
							else
								err(e)
							end
						end)
					end
				end
				-- Variantes de color de lo que ya tienes.
				for _, id in State.profile.cosmetics.owned do
					local item = Catalog.get(id)
					if
						item
						and item.category ~= "animacion"
						and item.category ~= "celebracion"
						and item.category ~= "efecto"
						and item.slot ~= "cuerpo"
					then
						local card = itemCard(
							grid,
							item,
							"🎨 "
								.. State.t("variante_color")
								.. " · 🧵 "
								.. State.Config.Retales.Prices.ColorVariant,
							false,
							function()
								local _, pick = T.modal(
									Screens.modalLayer(),
									State.t("variante_color") .. " · " .. item.name,
									UDim2.fromOffset(520, 260)
								)
								local row = T.new(
									"Frame",
									{ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), Parent = pick }
								)
								T.list(row, true, 8, Enum.HorizontalAlignment.Center)
								for _, v in State.Config.Retales.ColorVariants do
									T.button(row, v, { Size = UDim2.fromOffset(74, 50), TextSize = 14 }, function()
										local ok2, e = State.request("shopColorVariant", id, v)
										if ok2 then
											Screens.toast("🎨 " .. item.name .. " · " .. v, T.C.green)
										else
											err(e)
										end
									end)
								end
							end
						)
						card.LayoutOrder = 100
					end
				end
			elseif tab == "Conjuntos" then
				-- Regla del 75 % (E-11): el precio baja por lo que ya tienes; «Te faltan N».
				for _, b in data.bundles do
					local fake = { name = b.name, rarity = "Legendario" }
					local extra = if b.complete
						then nil
						elseif #b.missing > 0 then State.t("te_faltan", { n = #b.missing })
						else nil
					local label = if b.viaPass
						then "🎟 " .. State.t("pase")
						elseif paid then priceText(prices, b.product)
						else State.t("no_disponible_region")
					local card = itemCard(
						grid,
						fake,
						label,
						b.complete,
						if b.viaPass
							then function()
								show("Pase")
							end
							elseif paid then function()
								buy(b.id)
							end
							else nil,
						extra
					)
					local list = {}
					for _, id in b.items do
						local it = Catalog.get(id)
						table.insert(list, it and it.name or id)
					end
					local nameLabel = card:FindFirstChild("Nombre") :: TextLabel?
					if nameLabel then
						nameLabel.Text = b.name
					end
					card:SetAttribute("Contenido", table.concat(list, " · "))
				end
			elseif tab == "Club" then
				local kit = { name = State.t("kit_club"), rarity = "Epico", slot = "victoria" }
				local owned = {}
				for _, id in State.profile.cosmetics.owned do
					owned[id] = true
				end
				itemCard(
					grid,
					kit,
					if paid then priceText(prices, data.kitProduct) else State.t("no_disponible_region"),
					owned.anim_lanzar_al_capitan == true and owned.cele_coreografia_de_club == true,
					if paid
						then function()
							buy("kitclub")
						end
						else nil
				)
				T.button(content, "🎬 " .. State.t("estampado_anuncio"), {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, 0, 0, 0),
					Size = UDim2.fromOffset(320, 46),
					TextSize = 15,
					BackgroundColor3 = T.C.ink,
				}, function()
					local ok2, e = State.request("adOffer")
					if not ok2 then
						err(e)
					end
				end)
			end
			local credits = State.profile.shop and State.profile.shop.credits
			if credits and next(credits) then
				local parts = {}
				for tier, n in credits do
					if n > 0 then
						table.insert(parts, tostring(tier) .. "×" .. n)
					end
				end
				if #parts > 0 then
					T.chip(
						content,
						State.t("creditos", { n = table.concat(parts, " ") }),
						T.C.gold,
						{ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1) }
					)
				end
			end
		end)
	end
	local tabs = {
		{ "Semana", "tienda_destacado" },
		{ "Siempre", "tienda_permanente" },
		{ "Conjuntos", "tienda_conjuntos" },
		{ "Retales", "tienda_retales" },
		{ "Pase", "pase" },
		{ "Club", "club" },
	}
	local buttons = {}
	for i, tdef in tabs do
		buttons[tdef[1]] = T.button(
			tabsRow,
			State.t(tdef[2]),
			{ Size = UDim2.fromOffset(150, 42), TextSize = 16, LayoutOrder = i, BackgroundColor3 = T.C.ink },
			function()
				view = tdef[1]
				for k, b in buttons do
					b.BackgroundColor3 = if k == view then T.C.red else T.C.ink
				end
				show(view)
			end
		)
	end
	view = startTab or "Semana"
	buttons[view].BackgroundColor3 = T.C.red
	show(view)
end

---------------------------------------------------------------------------
-- Pase de temporada (40 niveles × 600 XP; impares gratis y pares premium, D-28)
---------------------------------------------------------------------------
local function rewardName(r): string
	if not r then
		return "?"
	end
	if r.kind == "retales" then
		return "+" .. r.amount .. " 🧵"
	elseif r.kind == "title" then
		local t = Catalog.TitlesById[r.id]
		return "🏷 " .. (t and t.name or r.id)
	elseif r.kind == "badge" then
		local b = Catalog.BadgesById[r.id]
		return "🏅 " .. (b and b.name or r.id)
	end
	local it = Catalog.get(r.id)
	return it and it.name or r.id
end

function MetaScreens.pase(container: Instance?)
	local body = container
	if not body then
		local _, b = T.modal(Screens.modalLayer(), "🎟 " .. State.t("pase"))
		body = b
	end
	local function render()
		clear(body :: Instance)
		task.spawn(function()
			local ok, track = State.request("passTrack")
			if not ok then
				return
			end
			local _, prices = State.request("shopPrices", { "pase" })
			local pass = State.profile.pass
			local level = Progression.passLevel(pass.xp, State.Config)
			local head = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Parent = body })
			T.title(head, State.t("nivel_pase", { n = level }), 22, { Size = UDim2.new(0.5, 0, 0, 30) })
			local _, fill =
				T.bar(head, T.C.gold, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(0.5, 0, 0, 14) })
			fill.Size = UDim2.fromScale(level / State.Config.Pass.Levels, 1)
			if not pass.premium then
				local p = prices and prices.pase
				local label =
					State.t("pase_premium", { p = if p and p.price then p.price else State.Config.Shop.PassPrice })
				T.button(head, label .. (if p and p.reference then " " .. State.t("precio_ref") else ""), {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(1, 0),
					Size = UDim2.fromOffset(300, 50),
					TextSize = 17,
					BackgroundColor3 = T.C.gold,
					TextColor3 = T.C.ink,
				}, function()
					buy("pase")
				end)
			else
				T.chip(
					head,
					"✔ " .. State.t("premium"),
					T.C.gold,
					{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) }
				)
			end
			local grid = T.scroll(body, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 1, -64) })
			T.grid(grid, UDim2.fromOffset(132, 112), 8)
			for _, entry in track do
				local claimed = pass.claimed[tostring(entry.level)] == true
				local premium = entry.track == "premium"
				local cell = T.new("Frame", {
					BackgroundColor3 = if premium then Color3.fromRGB(255, 240, 200) else T.C.paper,
					LayoutOrder = entry.level,
					Parent = grid,
				})
				T.corner(cell, 12)
				T.stroke(cell, if premium then T.C.gold else T.C.ink, 2)
				T.title(
					cell,
					tostring(entry.level),
					18,
					{ Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(40, 22) }
				)
				T.label(cell, if premium then "★ " .. State.t("premium") else State.t("gratis"), 12, {
					Position = UDim2.new(1, -80, 0, 6),
					Size = UDim2.fromOffset(74, 16),
					TextXAlignment = Enum.TextXAlignment.Right,
				})
				T.label(cell, rewardName(entry.reward), 13, {
					Position = UDim2.fromOffset(6, 28),
					Size = UDim2.new(1, -12, 0, 38),
					Font = T.Font.bold,
					TextXAlignment = Enum.TextXAlignment.Center,
				})
				if claimed then
					T.chip(
						cell,
						"✔",
						T.C.green,
						{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8) }
					)
				elseif level >= entry.level and (not premium or pass.premium) then
					T.button(cell, State.t("reclamar"), {
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -6),
						Size = UDim2.new(1, -12, 0, 32),
						TextSize = 14,
						BackgroundColor3 = T.C.green,
					}, function()
						local ok2, e = State.request("passClaim", entry.level)
						if ok2 then
							task.delay(0.3, render)
						else
							err(e)
						end
					end)
				else
					T.chip(
						cell,
						"🔒",
						T.C.locked,
						{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8) }
					)
				end
			end
		end)
	end
	render()
end

---------------------------------------------------------------------------
-- Retos diarios acumulables (DOC 07 §7.7): reserva de hasta 7, 300 XP + 50 Retales, 1 cambio al día
---------------------------------------------------------------------------
function MetaScreens.retos()
	local _, body = T.modal(Screens.modalLayer(), "🎯 " .. State.t("retos"), UDim2.fromOffset(720, 560))
	local list = T.scroll(body, { Size = UDim2.fromScale(1, 1) })
	T.list(list, false, 8)
	local ChallengeLogic = require(State.Shared.Logic.ChallengeLogic)
	local function render()
		clear(list)
		local ch = State.profile and State.profile.challenges or { reserve = {} }
		local today = ChallengeLogic.dayIndex(os.time())
		local canReroll = ch.lastRerollDay ~= today
		T.label(
			list,
			State.t("reto_completado", { xp = State.Config.Challenges.XP, r = State.Config.Challenges.Retales })
				.. "  ·  "
				.. #ch.reserve
				.. "/"
				.. State.Config.Challenges.ReserveMax,
			14,
			{ LayoutOrder = 0, TextColor3 = T.C.muted }
		)
		for i, r in ch.reserve do
			local def = ChallengeLogic.ById[r.id]
			local row = T.new(
				"Frame",
				{ BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -12, 0, 64), LayoutOrder = i, Parent = list }
			)
			T.corner(row, 12)
			T.label(row, "  " .. State.t("reto_" .. r.id), 17, { Size = UDim2.new(0.62, 0, 0, 32), Font = T.Font.bold })
			local goal = def and def.goal or 1
			local _, fill =
				T.bar(row, T.C.gold, { Position = UDim2.fromOffset(12, 38), Size = UDim2.new(0.55, 0, 0, 12) })
			fill.Size = UDim2.fromScale(math.clamp((r.progress or 0) / goal, 0, 1), 1)
			T.label(
				row,
				string.format("%d/%d", r.progress or 0, goal),
				14,
				{ Position = UDim2.new(0.57, 4, 0, 34), Size = UDim2.fromOffset(60, 20) }
			)
			if canReroll then
				T.button(row, "🔄 " .. State.t("cambiar_reto"), {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(190, 44),
					TextSize = 14,
					BackgroundColor3 = T.C.ink,
				}, function()
					local ok, e = State.request("challengeReroll", r.id)
					if not ok then
						err(e)
					end
					task.delay(0.4, render)
				end)
			end
		end
	end
	render()
	local conn
	conn = State.ProfileChanged:Connect(function()
		if body.Parent then
			render()
		else
			conn:Disconnect()
		end
	end)
end

---------------------------------------------------------------------------
-- Torneos (P-14): Copa de Fin de Semana; inscripción abierta · lleno · en curso · terminado
---------------------------------------------------------------------------
function MetaScreens.torneos()
	local _, body = T.modal(Screens.modalLayer(), "👑 " .. State.t("torneos"), UDim2.fromOffset(820, 600))
	local function render(info)
		clear(body)
		info = info or {}
		local state = info.state or "fuera_de_fecha"
		T.title(
			body,
			State.t("torneo_estado_" .. (if state == "cerrada" then "inscripcion" else state)),
			22,
			{ Size = UDim2.new(1, 0, 0, 30) }
		)
		if info.teams then
			T.label(
				body,
				string.format("%d/%d · +%d", #info.teams, info.needed or 8, info.solos or 0),
				16,
				{ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 22) }
			)
		end
		local row = T.new("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 62),
			Size = UDim2.new(1, 0, 0, 50),
			Parent = body,
		})
		T.list(row, true, 10)
		if state == "inscripcion" or state == "cerrada" then
			T.button(
				row,
				"✍ " .. State.t("torneo_inscribirse"),
				{ Size = UDim2.fromOffset(240, 48), TextSize = 18, BackgroundColor3 = T.C.green },
				function()
					local ok, res = State.request("tournamentRegister")
					if ok then
						render(res)
					else
						err(res)
					end
				end
			)
			T.button(
				row,
				State.t("salir"),
				{ Size = UDim2.fromOffset(160, 48), TextSize = 16, BackgroundColor3 = T.C.locked, TextColor3 = T.C.ink },
				function()
					State.request("tournamentLeave")
					task.spawn(function()
						local ok, res = State.request("tournamentInfo")
						if ok then
							render(res)
						end
					end)
				end
			)
		end
		-- Cuadro (3 rondas).
		local bracket = info.bracket
		if bracket then
			local cols = T.new("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 124),
				Size = UDim2.new(1, 0, 1, -124),
				Parent = body,
			})
			T.list(cols, true, 12)
			for r = 1, bracket.rounds do
				local col = T.new("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1 / bracket.rounds, -12, 1, 0),
					LayoutOrder = r,
					Parent = cols,
				})
				T.list(col, false, 8)
				for _, m in bracket.matches do
					if m.round == r then
						local function teamName(idx)
							local t = idx and info.teams and info.teams[idx]
							return if t then table.concat(t, ", ") else "—"
						end
						local cell = T.panel(col, { Size = UDim2.new(1, 0, 0, 72), LayoutOrder = m.slot })
						T.pad(cell, 6)
						T.label(
							cell,
							(if m.winner == m.a and m.a then "🏆 " else "") .. teamName(m.a),
							12,
							{ Size = UDim2.new(1, 0, 0.5, 0) }
						)
						T.label(
							cell,
							(if m.winner == m.b and m.b then "🏆 " else "") .. teamName(m.b),
							12,
							{ Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0.5, 0) }
						)
					end
				end
			end
		end
	end
	task.spawn(function()
		local ok, res = State.request("tournamentInfo")
		if ok then
			render(res)
		end
	end)
	local conn
	conn = State.Notify:Connect(function(kind, payload)
		if not body.Parent then
			conn:Disconnect()
		elseif kind == "tournament" then
			render(payload)
		end
	end)
end

---------------------------------------------------------------------------
-- Perfil (P-13): tarjeta, título, 3 insignias, vitrina de 6 y los últimos 20 partidos
---------------------------------------------------------------------------
function MetaScreens.perfil()
	local _, body = T.modal(Screens.modalLayer(), "🪪 " .. State.t("perfil"))
	local pr = State.profile
	if not pr then
		return
	end
	local card = T.panel(body, { Size = UDim2.new(0.4, -8, 1, 0) })
	T.pad(card, 14)
	T.list(card, false, 8)
	T.title(card, State.player.DisplayName, 26, { TextColor3 = T.C.red })
	T.label(
		card,
		State.t("nivel", { n = pr.level }) .. "  ·  🧵 " .. tostring(pr.retales or 0),
		17,
		{ Font = T.Font.bold }
	)
	local st = pr.stats or {}
	T.label(
		card,
		string.format(
			"%s: %d  ·  %s: %d  ·  %s: %d",
			State.t("victoria"),
			st.wins or 0,
			State.t("goles"),
			st.goals or 0,
			State.t("placajes"),
			st.tackles or 0
		),
		15
	)
	-- Título (uno de los obtenidos).
	T.title(card, "🏷 " .. State.t("titulo"), 18)
	local trow = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 80), Parent = card })
	T.list(trow, true, 6)
	for _, id in (pr.titles and pr.titles.owned) or {} do
		local def = Catalog.TitlesById[id]
		T.button(trow, def and def.name or id, {
			Size = UDim2.fromOffset(150, 36),
			TextSize = 13,
			BackgroundColor3 = if pr.titles.equipped == id then T.C.red else T.C.ink,
		}, function()
			local ok, e = State.request("setTitle", id)
			if not ok then
				err(e)
			end
		end)
	end
	-- Insignias (3 a la vista).
	T.title(card, "🏅 " .. State.t("insignias") .. " (3)", 18)
	local brow = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 80), Parent = card })
	T.list(brow, true, 6)
	local shown = table.clone((pr.badges and pr.badges.shown) or {})
	for _, id in (pr.badges and pr.badges.owned) or {} do
		local def = Catalog.BadgesById[id]
		local b
		b = T.button(brow, def and def.name or id, {
			Size = UDim2.fromOffset(150, 36),
			TextSize = 12,
			BackgroundColor3 = if table.find(shown, id) then T.C.gold else T.C.ink,
		}, function()
			local idx = table.find(shown, id)
			if idx then
				table.remove(shown, idx)
			elseif #shown < State.Config.Cosmetics.ProfileBadges then
				table.insert(shown, id)
			end
			b.BackgroundColor3 = if table.find(shown, id) then T.C.gold else T.C.ink
			State.request("setBadges", shown)
		end)
	end
	-- Vitrina (6) e historial (20).
	local right = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.6, -8, 1, 0),
		Parent = body,
	})
	local vit = T.panel(right, { Size = UDim2.new(1, 0, 0, 150) })
	T.pad(vit, 12)
	T.title(
		vit,
		"🗄 " .. State.t("vitrina") .. " (" .. State.Config.Cosmetics.Showcase .. ")",
		18,
		{ Size = UDim2.new(1, 0, 0, 24) }
	)
	local vgrid = T.new(
		"Frame",
		{ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30), Parent = vit }
	)
	T.list(vgrid, true, 6)
	for _, id in (pr.cosmetics and pr.cosmetics.showcase) or {} do
		local it = Catalog.get(id)
		T.chip(vgrid, it and it.name or id, it and Catalog.RarityColors[it.rarity] or T.C.ink, { TextSize = 13 })
	end
	local hist = T.panel(right, { Position = UDim2.fromOffset(0, 160), Size = UDim2.new(1, 0, 1, -160) })
	T.pad(hist, 12)
	T.title(hist, "📜 " .. State.t("historial"), 18, { Size = UDim2.new(1, 0, 0, 24) })
	local hl = T.scroll(hist, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
	T.list(hl, false, 4)
	local h = pr.history or {}
	for i = #h, 1, -1 do
		local e = h[i]
		local res = if e.result == "win" then "✔" elseif e.result == "loss" then "✖" else "＝"
		local score = e.score or { A = 0, B = 0 }
		T.label(
			hl,
			string.format(
				"%s  %s · %s  %d–%d%s",
				res,
				State.t("modo_" .. (e.mode or "Casual")),
				e.stadium or "",
				score.A,
				score.B,
				if (e.pl or 0) ~= 0 then string.format("  (%+d PL)", e.pl) else ""
			),
			14,
			{ LayoutOrder = #h - i + 1 }
		)
	end
end

---------------------------------------------------------------------------
-- Ajustes (DOC 05 §5.10): todo se aplica al instante y se guarda en el perfil (R-15)
---------------------------------------------------------------------------
local SETTINGS_ORDER = {
	{ "controles", { "agarreFijo", "alternarManos", "alternarSprint", "alternarLanzar", "agarreAutomatico" } },
	{
		"accesibilidad",
		{ "paleta", "altaLegibilidad", "escalaUI", "subtitulos", "tamanoSubtitulos", "voces", "senalesSonoras" },
	},
	{ "camara", { "sensibilidadCamara", "invertirY", "distanciaCamara", "seguirBalon", "camaraLateral", "vibracion" } },
	{ "sonido", { "musica", "efectos" } },
	{ "general", { "calidad", "idioma" } },
}

local function optionLabel(key: string, value: any): string
	if value == true then
		return State.t("si")
	elseif value == false then
		return State.t("no")
	end
	local v = tostring(value)
	for _, k in { "aj_" .. key .. "_" .. v, "aj_" .. v } do
		local txt = State.t(k)
		if txt ~= k then
			return txt
		end
	end
	return string.upper(v)
end

function MetaScreens.ajustes()
	local _, body = T.modal(Screens.modalLayer(), "⚙ " .. State.t("ajustes"), UDim2.fromOffset(780, 660))
	local list = T.scroll(body, { Size = UDim2.fromScale(1, 1) })
	T.list(list, false, 8)
	local order = 0
	local function row(label: string)
		order += 1
		local r = T.new(
			"Frame",
			{ BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -12, 0, 52), LayoutOrder = order, Parent = list }
		)
		T.corner(r, 12)
		T.label(r, "  " .. label, 17, { Size = UDim2.new(0.42, 0, 1, 0), Font = T.Font.bold })
		local right = T.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.new(0.58, 0, 0, 42),
			Parent = r,
		})
		T.list(right, true, 6, Enum.HorizontalAlignment.Right)
		return right
	end
	local function choice(key: string, options: { any })
		local right = row(State.t("aj_" .. key))
		local buttons = {}
		local function paint()
			for i, b in buttons do
				b.BackgroundColor3 = if State.settings[key] == options[i] then T.C.red else T.C.ink
			end
		end
		for i, opt in options do
			buttons[i] = T.button(
				right,
				optionLabel(key, opt),
				{ Size = UDim2.fromOffset(if #options > 3 then 82 else 104, 40), TextSize = 13, LayoutOrder = i },
				function()
					State.setSetting(key, opt)
					paint()
				end
			)
		end
		paint()
	end
	local function stepper(key: string, def)
		local right = row(State.t("aj_" .. key))
		local value
		local step = 0.1
		local function show()
			value.Text = string.format("%d %%", math.floor((State.settings[key] or def.default) * 100 + 0.5))
		end
		T.button(right, "−", { Size = UDim2.fromOffset(46, 40), LayoutOrder = 1 }, function()
			State.setSetting(key, math.clamp((State.settings[key] or def.default) - step, def.min, def.max))
			show()
		end)
		value = T.label(right, "", 18, {
			Size = UDim2.fromOffset(80, 40),
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = 2,
			Font = T.Font.bold,
		})
		T.button(right, "+", { Size = UDim2.fromOffset(46, 40), LayoutOrder = 3 }, function()
			State.setSetting(key, math.clamp((State.settings[key] or def.default) + step, def.min, def.max))
			show()
		end)
		show()
	end
	for _, section in SETTINGS_ORDER do
		order += 1
		T.title(
			list,
			State.t("aj_seccion_" .. section[1]) ~= "aj_seccion_" .. section[1] and State.t("aj_seccion_" .. section[1])
				or string.upper(section[1]),
			16,
			{ LayoutOrder = order, Size = UDim2.new(1, -12, 0, 24), TextColor3 = T.C.red }
		)
		for _, key in section[2] do
			local def = State.Config.Settings[key]
			if def then
				if def.kind == "bool" then
					choice(key, { true, false })
				elseif def.kind == "enum" then
					local opts = table.clone(def.options)
					if key == "idioma" then
						table.insert(opts, 1, "cuenta")
					end
					choice(key, opts)
				elseif def.kind == "number" then
					stepper(key, def)
				end
			end
		end
	end
	-- Reasignación de teclas con aviso de conflicto.
	order += 1
	T.title(
		list,
		State.t("aj_teclas"),
		16,
		{ LayoutOrder = order, Size = UDim2.new(1, -12, 0, 24), TextColor3 = T.C.red }
	)
	local UserInputService = game:GetService("UserInputService")
	for action, default in State.Config.Controls.DefaultKeys do
		local right =
			row(State.t("aj_tecla_" .. action) ~= "aj_tecla_" .. action and State.t("aj_tecla_" .. action) or action)
		local b
		local function current(): string
			local custom = State.settings.teclas
			return (type(custom) == "table" and custom[action]) or default
		end
		b = T.button(right, current(), { Size = UDim2.fromOffset(200, 40), TextSize = 14 }, function()
			b.Text = "…"
			local conn
			conn = UserInputService.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				conn:Disconnect()
				local name = input.KeyCode.Name
				local map = table.clone(type(State.settings.teclas) == "table" and State.settings.teclas or {})
				for other, kc in State.Config.Controls.DefaultKeys do
					local used = map[other] or kc
					if other ~= action and used == name then
						Screens.toast("⚠ " .. State.t("aj_conflicto", { a = other }), T.C.orange, 4)
						b.Text = current()
						return
					end
				end
				map[action] = name
				State.setSetting("teclas", map)
				b.Text = name
			end)
		end)
	end
end

return MetaScreens
