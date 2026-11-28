--[[
	Menu — vestuario (DOC 05 Pantallas: "Menú: Jugar dominante, Blandito en 3D y club").
	Modos: Casual, Ranked y Entreno (DOC 07 lanzamiento). Grupo para jugar con amigos.
	La parte central queda libre para pasear y practicar en la trastienda.
]]

local Menu = {}

local State, T, Viewport, Emblem, Screens
local root: Frame
local refs = {}
local mode = "Casual"
local queueing = false
local viewport

function Menu.init(state, theme, viewportMod, emblemMod, screens)
	State = state
	T = theme
	Viewport = viewportMod
	Emblem = emblemMod
	Screens = screens
end

local function modeButtons(parent: Instance)
	local row = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 2, Parent = parent })
	T.list(row, true, 8)
	refs.modes = {}
	for i, m in { "Casual", "Ranked", "Entreno" } do
		local b = T.button(row, State.t("modo_" .. m), { Size = UDim2.fromOffset(110, 40), TextSize = 18, LayoutOrder = i }, function()
			mode = m
			Menu.refreshModes()
		end)
		refs.modes[m] = b
	end
end

function Menu.refreshModes()
	for m, b in refs.modes do
		b.BackgroundColor3 = if m == mode then T.C.ink else T.C.locked
	end
end

function Menu.build(parent: Instance)
	root = T.new("Frame", { Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = parent })

	-- Perfil (arriba a la izquierda).
	local prof = T.panel(root, { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(330, 104) })
	T.pad(prof, 14)
	local name = T.title(prof, State.player.DisplayName, 22, { Size = UDim2.new(1, 0, 0, 26) })
	local level = T.chip(prof, "", T.C.red, { Position = UDim2.fromOffset(0, 32) })
	local division = T.chip(prof, "", T.C.ink, { Position = UDim2.fromOffset(110, 32) })
	local retal = T.chip(prof, "", Color3.fromRGB(150, 110, 70), { Position = UDim2.fromOffset(210, 32) })
	local _, xpFill = T.bar(prof, T.C.gold, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 12) })
	refs.name, refs.level, refs.division, refs.retal, refs.xpFill = name, level, division, retal, xpFill

	-- Jugar (dominante) y modos.
	local play = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -120), Size = UDim2.fromOffset(360, 230), Parent = root })
	T.list(play, false, 10)
	local big = T.button(play, State.t("jugar"), { Size = UDim2.fromOffset(340, 116), TextSize = 56, LayoutOrder = 1 }, function()
		Menu.togglePlay()
	end)
	T.stroke(big, T.C.gold, 4)
	refs.play = big
	modeButtons(play)
	local party = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 3, Parent = play })
	T.list(party, true, 8)
	refs.party = T.chip(party, State.t("grupo", { names = State.player.DisplayName }), T.C.ink, { LayoutOrder = 1, Size = UDim2.fromOffset(0, 34) })
	T.button(party, "＋ " .. State.t("invitar_grupo"), { Size = UDim2.fromOffset(190, 34), TextSize = 15, LayoutOrder = 2, BackgroundColor3 = T.C.blue }, function()
		Menu.openPartyInvite()
	end)
	Menu.refreshModes()

	-- Blandito 3D y club (derecha).
	local right = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(300, 470), Parent = root })
	local stage = T.panel(right, { Size = UDim2.fromOffset(300, 340) })
	viewport = Viewport.new(stage, UDim2.new(1, -16, 1, -16), UDim2.fromOffset(8, 8))
	local club = T.panel(right, { Position = UDim2.fromOffset(0, 352), Size = UDim2.fromOffset(300, 110) })
	T.pad(club, 12)
	refs.clubCard = club
	club.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Screens.open("Club")
		end
	end)

	-- Navegación (abajo).
	local nav = T.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(820, 74), Parent = root })
	T.list(nav, true, 10, Enum.HorizontalAlignment.Center)
	for i, spec in {
		{ "Vestidor", "👕", "vestidor" },
		{ "Club", "🛡", "club" },
		{ "Liga", "🏆", "liga" },
		{ "Tienda", "🧵", "tienda" },
		{ "Pase", "🎟", "pase" },
		{ "Ajustes", "⚙", "ajustes" },
	} do
		T.button(nav, spec[2] .. " " .. State.t(spec[3]), { Size = UDim2.fromOffset(124, 60), TextSize = 18, LayoutOrder = i, BackgroundColor3 = T.C.ink }, function()
			Screens.open(spec[1])
		end)
	end

	-- Estado de la cola.
	refs.queue = T.chip(root, "", T.C.ink, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Visible = false, TextSize = 20, Size = UDim2.fromOffset(0, 40) })
	return root
end

function Menu.togglePlay()
	if queueing then
		State.request("queueLeave")
		queueing = false
		refs.play.Text = State.t("jugar")
		refs.queue.Visible = false
		return
	end
	local ok, res = State.request("queueJoin", mode)
	if not ok then
		Screens.toast(State.t("aviso_error", { why = tostring(res) }))
		return
	end
	if res and res.queued then
		queueing = true
		refs.play.Text = State.t("cancelar")
		refs.queue.Text = State.t("buscando", { t = 0 })
		refs.queue.Visible = true
	end
end

function Menu.openPartyInvite()
	local _, body = T.modal(Screens.modalLayer(), State.t("jugadores_aqui"), UDim2.fromOffset(520, 520))
	local list = T.scroll(body, { Size = UDim2.fromScale(1, 1) })
	T.list(list, false, 8)
	task.spawn(function()
		local ok, players = State.request("clubPlayersHere")
		if not ok then
			return
		end
		for i, p in players do
			local row = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 48), LayoutOrder = i, Parent = list })
			T.label(row, p.name, 20, { Size = UDim2.new(1, -180, 1, 0), Font = T.Font.bold })
			T.button(row, State.t("club_invitar"), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(160, 40), TextSize = 16, BackgroundColor3 = T.C.blue }, function()
				State.request("partyInvite", p.userId)
				Screens.toast("✔ " .. p.name)
			end)
		end
	end)
end

function Menu.refreshProfile()
	local pr = State.profile
	if not pr then
		return
	end
	local Progression = require(State.Shared.Logic.Progression)
	refs.level.Text = State.t("nivel", { n = pr.level })
	refs.division.Text = "🏆 " .. (State.Config.League.DivisionLabels[pr.league.division] or pr.league.division)
	refs.retal.Text = "🧵 " .. State.t("retales", { n = pr.wallet.retal })
	refs.xpFill.Size = UDim2.fromScale(math.clamp(pr.xp / Progression.xpForLevel(pr.level, State.Config), 0, 1), 1)
	local CosmeticRules = require(State.Shared.Logic.CosmeticRules)
	if viewport then
		viewport:setLook(CosmeticRules.encode(pr.cosmetics.equipped), "")
	end
	Menu.refreshClub()
end

function Menu.refreshClub()
	local card = refs.clubCard
	for _, c in card:GetChildren() do
		if c:IsA("GuiObject") and c.Name ~= "Costura" then
			c:Destroy()
		end
	end
	task.spawn(function()
		local ok, club = State.request("clubInfo")
		if ok and club then
			Emblem.render(card, club.emblem, UDim2.fromOffset(80, 80))
			T.title(card, club.name, 22, { Position = UDim2.fromOffset(92, 4), Size = UDim2.new(1, -92, 0, 28) })
			T.label(card, State.t("club_miembros", { n = #club.members }) .. " · " .. State.t("club_jornada", { n = club.jornada, p = math.floor(club.jornadaPoints) }), 14, { Position = UDim2.fromOffset(92, 36), Size = UDim2.new(1, -92, 0, 40) })
		else
			T.title(card, "🛡 " .. State.t("club"), 22, { Size = UDim2.new(1, 0, 0, 28) })
			T.label(card, State.t("sin_club") .. " — " .. State.t("club_nivel_min"), 15, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 44) })
		end
	end)
end

function Menu.update()
	local visible = not State.inMatch() and (State.player:GetAttribute("Tutorial") or "") == ""
	root.Visible = visible and not Screens.anyOpen()
	if not visible and queueing then
		queueing = false
		refs.play.Text = State.t("jugar")
		refs.queue.Visible = false
	end
end

function Menu.start()
	State.ProfileChanged:Connect(Menu.refreshProfile)
	State.Notify:Connect(function(kind, payload)
		if kind == "queue" and queueing then
			if payload.status == "ranked_timeout" then
				queueing = false
				refs.play.Text = State.t("jugar")
				refs.queue.Visible = false
				Screens.toast(State.t("ranked_timeout"))
			else
				refs.queue.Text = "⏳ " .. State.t("buscando", { t = payload.waited })
			end
		elseif kind == "party" then
			refs.party.Text = State.t("grupo", { names = table.concat(payload.members, ", ") })
		elseif kind == "clubJoined" then
			Menu.refreshClub()
		end
	end)
	State.player:GetAttributeChangedSignal("MatchId"):Connect(function()
		queueing = false
		refs.play.Text = State.t("jugar")
		refs.queue.Visible = false
	end)
	task.spawn(function()
		while true do
			pcall(Menu.update)
			task.wait(0.2)
		end
	end)
end

return Menu
