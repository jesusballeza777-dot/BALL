--[[
	MetaScreens — Club, Liga, Tienda, Pase y Ajustes.

	Club (DOC 04 §4.5): crear desde nivel 5, emblema combinatorio, rangos, invitar, liga de clubes.
	Liga (DOC 04 §4.5): divisiones, puntos, protección, clasificación individual y de clubes.
	Tienda (DOC 07, DOC 12 §12.5): sin temporizadores de presión, sin azar, con calendario público.
	Pase (DOC 12 §12.9): 40 niveles, 20 gratuitos y 20 premium; reclamable hasta fin de temporada.
	Ajustes (DOC 05 accesibilidad): idioma, cámara, escala de UI, alta legibilidad, alternar,
	agarre automático, subtítulos, señales sonoras, volumen.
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
	local controls = T.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(136, 0), Size = UDim2.new(1, -136, 0, 260), Parent = parent })
	T.list(controls, false, 6)
	local function stepper(label: string, key: string, max: number, names)
		local row = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = controls })
		T.label(row, label, 16, { Size = UDim2.fromOffset(110, 40), Font = T.Font.bold })
		local value = T.label(row, "", 16, { Position = UDim2.fromOffset(160, 0), Size = UDim2.fromOffset(130, 40), TextXAlignment = Enum.TextXAlignment.Center })
		local function show()
			value.Text = if names then tostring(names[emblem[key]]) else tostring(emblem[key])
		end
		T.button(row, "◀", { Position = UDim2.fromOffset(112, 2), Size = UDim2.fromOffset(44, 36), TextSize = 18 }, function()
			emblem[key] = ((emblem[key] - 2) % max) + 1
			show()
			redraw()
		end)
		T.button(row, "▶", { Position = UDim2.fromOffset(294, 2), Size = UDim2.fromOffset(44, 36), TextSize = 18 }, function()
			emblem[key] = (emblem[key] % max) + 1
			show()
			redraw()
		end)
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
		roleButtons[r] = T.button(roleRow, State.t("colores") .. " " .. r, { Size = UDim2.fromOffset(110, 32), TextSize = 14, BackgroundColor3 = if r == 1 then T.C.red else T.C.ink }, function()
			role = r
			for k, b in roleButtons do
				b.BackgroundColor3 = if k == role then T.C.red else T.C.ink
			end
		end)
	end
	local swatches = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = controls })
	T.list(swatches, true, 3)
	for i, c in EmblemRules.Colors do
		local sw = T.new("TextButton", { Text = "", BackgroundColor3 = c, Size = UDim2.fromOffset(22, 32), Parent = swatches })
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
	T.label(head, State.t("club_miembros", { n = #club.members }) .. "  ·  " .. State.t("club_jornada", { n = club.jornada, p = math.floor(club.jornadaPoints) }) .. "  ·  🏆 " .. club.trophies, 16, { Position = UDim2.fromOffset(116, 42), Size = UDim2.new(1, -116, 0, 24) })
	T.label(head, State.t("rango") .. ": " .. State.Config.Club.RankLabels[club.myRank or "Aspirante"], 16, { Position = UDim2.fromOffset(116, 68), Size = UDim2.new(1, -116, 0, 24), Font = T.Font.bold })

	local list = T.scroll(body, { Position = UDim2.fromOffset(0, 120), Size = UDim2.new(0.6, 0, 1, -120) })
	T.list(list, false, 6)
	for i, m in club.members do
		local row = T.new("Frame", { BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -12, 0, 46), LayoutOrder = i, Parent = list })
		T.corner(row, 10)
		T.label(row, "  " .. m.name, 17, { Size = UDim2.new(0.45, 0, 1, 0), Font = T.Font.bold })
		T.chip(row, State.Config.Club.RankLabels[m.rank], T.C.ink, { Position = UDim2.new(0.45, 0, 0.5, -12) })
		if club.permissions and club.permissions.ascender and m.userId ~= State.player.UserId and m.rank ~= "Presidente" then
			local nextRank = if m.rank == "Aspirante" then "Jugador" elseif m.rank == "Jugador" then "Capitan" else nil
			if nextRank then
				T.button(row, "⬆", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(44, 36), TextSize = 18, BackgroundColor3 = T.C.green }, function()
					local ok, e = State.request("clubSetRank", m.userId, nextRank)
					if ok then
						rerender()
					else
						err(e)
					end
				end)
			end
		end
		if club.permissions and club.permissions.expulsar and m.userId ~= State.player.UserId and m.rank ~= "Presidente" then
			T.button(row, "✕", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(44, 36), TextSize = 18 }, function()
				local ok, e = State.request("clubKick", m.userId)
				if ok then
					rerender()
				else
					err(e)
				end
			end)
		end
	end

	local side = T.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.62, 0, 0, 120), Size = UDim2.new(0.38, 0, 1, -120), Parent = body })
	T.list(side, false, 8)
	T.title(side, State.t("jugadores_aqui"), 18, { Size = UDim2.new(1, 0, 0, 24) })
	local here = T.scroll(side, { Size = UDim2.new(1, 0, 0, 220) })
	T.list(here, false, 6)
	task.spawn(function()
		local ok, players = State.request("clubPlayersHere")
		if ok then
			for i, p in players do
				if not p.inClub then
					T.button(here, "＋ " .. p.name, { Size = UDim2.new(1, -10, 0, 38), TextSize = 15, LayoutOrder = i, BackgroundColor3 = T.C.blue }, function()
						local ok2, e = State.request("clubInvite", p.userId)
						if ok2 then
							Screens.toast("✉ " .. p.name)
						else
							err(e)
						end
					end)
				end
			end
		end
	end)
	if club.permissions and club.permissions.emblema then
		T.button(side, "🎨 " .. State.t("emblema"), { Size = UDim2.new(1, 0, 0, 44), TextSize = 18, BackgroundColor3 = T.C.ink }, function()
			local _, eb = T.modal(Screens.modalLayer(), State.t("emblema"), UDim2.fromOffset(560, 380))
			local edited = table.clone(club.emblem)
			edited.colors = table.clone(club.emblem.colors)
			emblemEditor(eb, edited, function() end)
			T.button(eb, State.t("guardar_conjunto"), { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(160, 44) }, function()
				local ok, e = State.request("clubEmblem", edited)
				if ok then
					Screens.toast("✔ " .. State.t("aviso_guardado"), T.C.green)
				else
					err(e)
				end
			end)
		end)
	end
	T.button(side, State.t("club_salir"), { Size = UDim2.new(1, 0, 0, 44), TextSize = 18, BackgroundColor3 = T.C.locked, TextColor3 = T.C.ink }, function()
		State.request("clubLeave")
		rerender()
	end)
end

function MetaScreens.clubJoinView(body: Instance, rerender)
	-- Crear (nivel 5+): nombre filtrado + emblema por piezas (US-08).
	local left = T.panel(body, { Size = UDim2.new(0.55, -8, 1, 0) })
	T.pad(left, 16)
	T.title(left, State.t("club_crear"), 24, { Size = UDim2.new(1, 0, 0, 30), TextColor3 = T.C.red })
	T.label(left, State.t("club_nivel_min"), 15, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 22), TextColor3 = T.C.muted })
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
	local editor = T.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 270), Parent = left })
	emblemEditor(editor, emblem, function() end)
	T.button(left, State.t("club_crear"), { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 52) }, function()
		local ok, e = State.request("clubCreate", nameBox.Text, emblem)
		if ok then
			rerender()
		else
			err(e)
		end
	end)
	-- Unirse a un club abierto.
	local right = T.panel(body, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.45, -8, 1, 0) })
	T.pad(right, 16)
	T.title(right, State.t("clubes_abiertos"), 22, { Size = UDim2.new(1, 0, 0, 28) })
	local list = T.scroll(right, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36) })
	T.list(list, false, 8)
	task.spawn(function()
		local ok, clubs = State.request("clubBrowse")
		if not ok then
			return
		end
		for i, c in clubs do
			local row = T.new("Frame", { BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -10, 0, 64), LayoutOrder = i, Parent = list })
			T.corner(row, 12)
			Emblem.render(row, c.emblem, UDim2.fromOffset(56, 56), UDim2.fromOffset(4, 4))
			T.label(row, c.name .. "\n" .. State.t("club_miembros", { n = c.members }), 15, { Position = UDim2.fromOffset(66, 6), Size = UDim2.new(1, -180, 1, -12), Font = T.Font.bold })
			T.button(row, State.t("club_unirse"), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(104, 42), TextSize = 16, BackgroundColor3 = T.C.green }, function()
				local ok2, e = State.request("clubJoin", c.id)
				if ok2 then
					rerender()
				else
					err(e)
				end
			end)
		end
	end)
end

---------------------------------------------------------------------------
-- Liga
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
		local ladder = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), Parent = body })
		T.list(ladder, true, 12, Enum.HorizontalAlignment.Center)
		for i, d in cfg.Divisions do
			local cur = d == info.division
			local b = T.panel(ladder, { Size = UDim2.fromOffset(150, 110), LayoutOrder = i, BackgroundColor3 = if cur then T.C.gold else T.C.cream })
			T.title(b, cfg.DivisionLabels[d], 22, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Center })
			T.label(b, string.rep("🧵", i), 16, { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center })
		end
		local mid = T.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 130), Size = UDim2.new(1, 0, 0, 70), Parent = body })
		T.label(mid, State.t("temporada", { n = info.season }) .. " · " .. info.seasonWeeks .. " sem.  ·  " .. info.points .. "/" .. cfg.PointsPerDivision .. " pts" .. (if info.protection > 0 then "  ·  🛡 " .. State.t("proteccion", { n = info.protection }) else ""), 18, { Size = UDim2.new(1, 0, 0, 26), Font = T.Font.bold })
		local _, fill = T.bar(mid, T.C.gold, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 18) })
		fill.Size = UDim2.fromScale(math.clamp(info.points / cfg.PointsPerDivision, 0, 1), 1)

		local top = T.panel(body, { Position = UDim2.fromOffset(0, 210), Size = UDim2.new(0.5, -8, 1, -210) })
		T.pad(top, 14)
		T.title(top, State.t("clasificacion"), 20, { Size = UDim2.new(1, 0, 0, 26) })
		local tl = T.scroll(top, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -32) })
		T.list(tl, false, 4)
		for _, e in info.top do
			local name = tostring(e.userId)
			pcall(function()
				name = Players:GetNameFromUserIdAsync(e.userId)
			end)
			T.label(tl, string.format("%d. %s — %s %d", e.rank, name, cfg.DivisionLabels[e.division] or e.division, e.points), 16, { LayoutOrder = e.rank })
		end
		local clubs = T.panel(body, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 210), Size = UDim2.new(0.5, -8, 1, -210) })
		T.pad(clubs, 14)
		T.title(clubs, State.t("clasificacion_clubes") .. " · J" .. info.jornada, 20, { Size = UDim2.new(1, 0, 0, 26) })
		local cl = T.scroll(clubs, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 1, -32) })
		T.list(cl, false, 4)
		for _, e in info.clubs do
			T.label(cl, string.format("%d. %s — %.1f", e.rank, e.clubId, e.points), 16, { LayoutOrder = e.rank })
		end
	end)
end

---------------------------------------------------------------------------
-- Tienda
---------------------------------------------------------------------------
local function itemCard(parent: Instance, item, priceText: string, owned: boolean, onBuy)
	local c = T.new("Frame", { BackgroundColor3 = T.C.paper, Parent = parent })
	T.corner(c, 14)
	T.stroke(c, Catalog.RarityColors[item.rarity], 3)
	T.new("Frame", { BackgroundColor3 = Catalog.RarityColors[item.rarity], BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 10), Parent = c })
	T.title(c, item.name, 17, { Position = UDim2.fromOffset(8, 14), Size = UDim2.new(1, -16, 0, 44), TextXAlignment = Enum.TextXAlignment.Center })
	T.label(c, Catalog.RarityLabels[item.rarity] .. " · " .. State.t("slot_" .. item.slot), 13, { Position = UDim2.fromOffset(8, 58), Size = UDim2.new(1, -16, 0, 18), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.C.muted })
	if owned then
		T.chip(c, "✔ " .. State.t("ya_tienes"), T.C.green, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10) })
	else
		T.button(c, priceText, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 40), TextSize = 18 }, onBuy)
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
	local content = T.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -86), Parent = body })
	T.label(body, "🤝 " .. State.t("tienda_nota"), 14, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 22), TextColor3 = T.C.muted })
	local view
	local function show(tab: string)
		clear(content)
		task.spawn(function()
			local ok, data = State.request("shopCatalog")
			if not ok then
				return
			end
			local owned = {}
			for _, id in State.profile.cosmetics.owned do
				owned[id] = true
			end
			if tab == "Pase" then
				MetaScreens.pase(content)
				return
			end
			local grid = T.scroll(content, { Size = UDim2.new(if tab == "Semana" then 0.7 else 1, -8, 1, 0) })
			T.grid(grid, UDim2.fromOffset(176, 150), 10)
			if tab == "Semana" or tab == "Siempre" then
				for _, id in (if tab == "Semana" then data.rotating else data.permanent) do
					local item = Catalog.get(id)
					if item then
						itemCard(grid, item, item.acquisition.value .. " R$", owned[id] == true, function()
							buy(id)
						end)
					end
				end
				if tab == "Semana" then
					local cal = T.panel(content, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.3, -8, 1, 0) })
					T.pad(cal, 12)
					T.title(cal, "📅 " .. State.t("tienda_calendario"), 18, { Size = UDim2.new(1, 0, 0, 24) })
					local cl = T.scroll(cal, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
					T.list(cl, false, 6)
					for i, wk in data.calendar do
						local names = {}
						for _, id in wk.items do
							local it = Catalog.get(id)
							table.insert(names, it and it.name or id)
						end
						T.label(cl, State.t("tienda_semana", { n = wk.week }) .. ": " .. table.concat(names, ", "), 14, { LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.Y })
					end
				end
			elseif tab == "Conjuntos" then
				for _, b in data.bundles do
					local have = true
					for _, id in b.items do
						if not owned[id] then
							have = false
						end
					end
					local fake = { name = b.name, rarity = "Legendario", slot = "cuerpo" }
					local price = if b.acquisition.kind == "precio" then b.acquisition.value .. " R$" else State.t("premium")
					local card = itemCard(grid, fake, price, have, function()
						if b.acquisition.kind == "precio" then
							buy(b.id)
						else
							show("Pase")
						end
					end)
					local list = {}
					for _, id in b.items do
						local it = Catalog.get(id)
						table.insert(list, it and it.name or id)
					end
					card:FindFirstChildOfClass("TextLabel").Text = b.name .. "\n" .. table.concat(list, " · ")
				end
			elseif tab == "Club" then
				local kit = { name = State.t("kit_club"), rarity = "Epico", slot = "victoria" }
				itemCard(grid, kit, data.kitPrice .. " R$", owned.anim_lanzar_al_capitan == true and owned.cele_coreografia_de_club == true, function()
					buy("kitclub")
				end)
				T.label(content, "🛡 " .. Catalog.howToGet(Catalog.get("anim_lanzar_al_capitan")) .. " → Lanzar al Capitán + Coreografía de Club", 15, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 22) })
				-- Estampado: anuncio solo para +13 o 3 partidas (QA-06; desactivado hasta cumplir requisitos).
				T.button(content, "🎬 " .. State.t("estampado_anuncio"), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(320, 46), TextSize = 15, BackgroundColor3 = T.C.ink }, function()
					local ok2, e = State.request("adOffer")
					if not ok2 then
						err(e)
					end
				end)
			end
			local credits = State.profile.wallet.credits
			if credits and next(credits) then
				local parts = {}
				for tier, n in credits do
					if n > 0 then
						table.insert(parts, tier .. "×" .. n)
					end
				end
				if #parts > 0 then
					T.chip(content, State.t("creditos", { n = table.concat(parts, " ") }), T.C.gold, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1) })
				end
			end
		end)
	end
	local tabs = { { "Semana", "tienda_destacado" }, { "Siempre", "tienda_permanente" }, { "Conjuntos", "tienda_conjuntos" }, { "Pase", "pase" }, { "Club", "club" } }
	local buttons = {}
	for i, tdef in tabs do
		buttons[tdef[1]] = T.button(tabsRow, State.t(tdef[2]), { Size = UDim2.fromOffset(150, 42), TextSize = 17, LayoutOrder = i, BackgroundColor3 = T.C.ink }, function()
			view = tdef[1]
			for k, b in buttons do
				b.BackgroundColor3 = if k == view then T.C.red else T.C.ink
			end
			show(view)
		end)
	end
	view = startTab or "Semana"
	buttons[view].BackgroundColor3 = T.C.red
	show(view)
end

---------------------------------------------------------------------------
-- Pase de temporada (40 niveles)
---------------------------------------------------------------------------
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
			local pass = State.profile.pass
			local level = Progression.passLevel(pass.xp, State.Config)
			local head = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Parent = body })
			T.title(head, State.t("nivel_pase", { n = level }), 22, { Size = UDim2.new(0.5, 0, 0, 30) })
			local _, fill = T.bar(head, T.C.gold, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(0.5, 0, 0, 14) })
			fill.Size = UDim2.fromScale(level / State.Config.Pass.Levels, 1)
			if not pass.premium then
				T.button(head, State.t("pase_premium", { p = State.Config.Shop.PassPrice }), { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(280, 50), TextSize = 18, BackgroundColor3 = T.C.gold, TextColor3 = T.C.ink }, function()
					buy("pase")
				end)
			else
				T.chip(head, "✔ " .. State.t("premium"), T.C.gold, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) })
			end
			local grid = T.scroll(body, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 1, -64) })
			T.grid(grid, UDim2.fromOffset(132, 112), 8)
			for _, entry in track do
				local r = entry.reward
				local name = if r.kind == "retal" then ("+" .. r.amount .. " 🧵") else ((Catalog.get(r.id) and Catalog.get(r.id).name) or (if r.kind == "bundle" then "Socorrista" else r.id))
				local claimed = pass.claimed[tostring(entry.level)] == true
				local premium = entry.track == "premium"
				local cell = T.new("Frame", { BackgroundColor3 = if premium then Color3.fromRGB(255, 240, 200) else T.C.paper, LayoutOrder = entry.level, Parent = grid })
				T.corner(cell, 12)
				T.stroke(cell, if premium then T.C.gold else T.C.ink, 2)
				T.title(cell, tostring(entry.level), 18, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(40, 22) })
				T.label(cell, if premium then "★" else State.t("gratis"), 12, { Position = UDim2.new(1, -60, 0, 6), Size = UDim2.fromOffset(54, 16), TextXAlignment = Enum.TextXAlignment.Right })
				T.label(cell, name, 14, { Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 36), Font = T.Font.bold, TextXAlignment = Enum.TextXAlignment.Center })
				if claimed then
					T.chip(cell, "✔", T.C.green, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8) })
				elseif level >= entry.level and (not premium or pass.premium) then
					T.button(cell, State.t("reclamar"), { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -12, 0, 32), TextSize = 14, BackgroundColor3 = T.C.green }, function()
						local ok2, e = State.request("passClaim", entry.level)
						if ok2 then
							task.delay(0.3, render)
						else
							err(e)
						end
					end)
				else
					T.chip(cell, "🔒", T.C.locked, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8) })
				end
			end
		end)
	end
	render()
end

---------------------------------------------------------------------------
-- Ajustes (accesibilidad)
---------------------------------------------------------------------------
function MetaScreens.ajustes()
	local _, body = T.modal(Screens.modalLayer(), "⚙ " .. State.t("ajustes"), UDim2.fromOffset(720, 640))
	local list = T.scroll(body, { Size = UDim2.fromScale(1, 1) })
	T.list(list, false, 10)
	local order = 0
	local function row(label: string)
		order += 1
		local r = T.new("Frame", { BackgroundColor3 = T.C.paper, Size = UDim2.new(1, -12, 0, 54), LayoutOrder = order, Parent = list })
		T.corner(r, 12)
		T.label(r, "  " .. label, 18, { Size = UDim2.new(0.5, 0, 1, 0), Font = T.Font.bold })
		local right = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.5, 0, 0, 42), Parent = r })
		T.list(right, true, 6, Enum.HorizontalAlignment.Right)
		return right
	end
	local function choice(label: string, key: string, options: { { any } })
		local right = row(label)
		local buttons = {}
		local function paint()
			for v, b in buttons do
				b.BackgroundColor3 = if State.settings[key] == v then T.C.red else T.C.ink
			end
		end
		for i, opt in options do
			buttons[opt[1]] = T.button(right, opt[2], { Size = UDim2.fromOffset(92, 40), TextSize = 15, LayoutOrder = i }, function()
				State.setSetting(key, opt[1])
				paint()
			end)
		end
		paint()
	end
	local function toggle(label: string, key: string)
		choice(label, key, { { true, State.t("si") }, { false, State.t("no") } })
	end
	local function stepper(label: string, key: string, minV: number, maxV: number, step: number)
		local right = row(label)
		local value
		local function show()
			value.Text = string.format("%d %%", math.floor((State.settings[key] or 1) * 100 + 0.5))
		end
		T.button(right, "−", { Size = UDim2.fromOffset(46, 40), LayoutOrder = 1 }, function()
			State.setSetting(key, math.clamp((State.settings[key] or 1) - step, minV, maxV))
			show()
		end)
		value = T.label(right, "", 18, { Size = UDim2.fromOffset(80, 40), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2, Font = T.Font.bold })
		T.button(right, "+", { Size = UDim2.fromOffset(46, 40), LayoutOrder = 3 }, function()
			State.setSetting(key, math.clamp((State.settings[key] or 1) + step, minV, maxV))
			show()
		end)
		show()
	end
	choice(State.t("aj_idioma"), "language", { { "auto", "Auto" }, { "es", "ES" }, { "en", "EN" }, { "pt", "PT" } })
	choice(State.t("aj_camara"), "camera", { { "alta", State.t("aj_camara_alta") }, { "lateral", State.t("aj_camara_lateral") } })
	stepper(State.t("aj_escala"), "uiScale", State.Config.UI.ScaleMin, State.Config.UI.ScaleMax, 0.1)
	toggle(State.t("aj_legibilidad"), "highLegibility")
	toggle(State.t("aj_alternar"), "toggleHands")
	toggle(State.t("aj_autoagarre"), "autoGrab")
	toggle(State.t("aj_subtitulos"), "subtitles")
	toggle(State.t("aj_senales"), "audioCues")
	stepper(State.t("aj_volumen"), "volume", 0, 1, 0.1)
end

return MetaScreens
