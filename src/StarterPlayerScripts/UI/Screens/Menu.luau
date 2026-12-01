--[[
	Menu — vestuario (DOC 05 P-02/P-03, Vol. II: "Jugar dominante, Blandito en 3D y club").
	Modos: Casual, Ranked y Entreno. Ranked se abre a nivel 10 con 20 partidas jugadas (D-29) y la pantalla
	muestra el requisito. Antes de buscar se ordenan las 3 posiciones preferidas (R-03), que viajan con la
	cola (R-10). Estado de la cola (E-05): jugadores encontrados y espera estimada; si Ranked tarda, se
	ofrece Casual. La parte central queda libre para pasear y practicar en el patio (contadores visibles).
]]

local Menu = {}

local State, T, Viewport, Emblem, Screens
local root: Frame
local refs = {}
local mode = "Casual"
local queueing = false
local viewport
local prefs = { "Corredor", "Muelle", "Ancla" } -- orden de preferencia (R-03)
local LeagueLogic

function Menu.init(state, theme, viewportMod, emblemMod, screens)
	State = state
	T = theme
	Viewport = viewportMod
	Emblem = emblemMod
	Screens = screens
	LeagueLogic = require(state.Shared.Logic.LeagueLogic)
end

local function rankedOpen(): boolean
	local pr = State.profile
	if not pr then
		return false
	end
	return LeagueLogic.canPlayRanked(pr.level or 1, pr.stats and pr.stats.matches or 0, State.Config)
end

local function divisionLabel(lg): string
	if not lg then
		return ""
	end
	if (lg.placementLeft or 0) > 0 then
		return State.t("colocacion", { n = lg.placementLeft })
	end
	local tier = LeagueLogic.tierOf(State.Config, lg.division, lg.sub)
	local _, _, label = LeagueLogic.fromTier(State.Config, tier)
	return label
end

local function modeButtons(parent: Instance)
	local row =
		T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 2, Parent = parent })
	T.list(row, true, 8)
	refs.modes = {}
	for i, m in { "Casual", "Ranked", "Entreno" } do
		local b = T.button(
			row,
			State.t("modo_" .. m),
			{ Size = UDim2.fromOffset(110, 40), TextSize = 18, LayoutOrder = i },
			function()
				if m == "Ranked" and not rankedOpen() then
					Screens.toast("🔒 " .. State.t("ranked_requisito"), T.C.ink, 4)
					return
				end
				mode = m
				Menu.refreshModes()
			end
		)
		refs.modes[m] = b
	end
end

function Menu.refreshModes()
	for m, b in refs.modes do
		local locked = m == "Ranked" and not rankedOpen()
		b.BackgroundColor3 = if m == mode then T.C.ink else T.C.locked
		b.Text = (if locked then "🔒 " else "") .. State.t("modo_" .. m)
	end
	if refs.rankedReq then
		refs.rankedReq.Visible = not rankedOpen()
	end
end

-- Orden de preferencia de las 3 posiciones (R-03): se toca una para subirla al primer puesto.
local function prefButtons(parent: Instance)
	local row =
		T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 4, Parent = parent })
	T.list(row, true, 6)
	T.label(
		row,
		State.t("pref_posicion") .. ":",
		14,
		{ Size = UDim2.fromOffset(150, 40), LayoutOrder = 0, Font = T.Font.bold }
	)
	refs.prefs = {}
	local function render()
		for i, p in prefs do
			local b = refs.prefs[i]
			local cfg = State.Config.Positions[p]
			b.Text = i .. ". " .. cfg.icon
		end
	end
	for i = 1, 3 do
		refs.prefs[i] = T.button(row, "", {
			Size = UDim2.fromOffset(58, 36),
			TextSize = 16,
			LayoutOrder = i,
			BackgroundColor3 = if i == 1 then T.C.green else T.C.ink,
		}, function()
			local p = table.remove(prefs, i)
			table.insert(prefs, 1, p)
			render()
			State.action("positionPref", table.clone(prefs))
		end)
	end
	render()
end

function Menu.build(parent: Instance)
	root = T.new(
		"Frame",
		{ Name = "Menu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = parent }
	)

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
	local play = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 24, 1, -100),
		Size = UDim2.fromOffset(380, 300),
		Parent = root,
	})
	T.list(play, false, 10)
	local big = T.button(
		play,
		State.t("jugar"),
		{ Size = UDim2.fromOffset(340, 116), TextSize = 56, LayoutOrder = 1 },
		function()
			Menu.togglePlay()
		end
	)
	T.stroke(big, T.C.gold, 4)
	refs.play = big
	modeButtons(play)
	refs.rankedReq = T.label(
		play,
		"🔒 " .. State.t("ranked_requisito"),
		13,
		{ Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3, TextColor3 = T.C.muted, Font = T.Font.bold }
	)
	prefButtons(play)
	local party =
		T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 5, Parent = play })
	T.list(party, true, 8)
	refs.party = T.chip(
		party,
		State.t("grupo", { names = State.player.DisplayName }),
		T.C.ink,
		{ LayoutOrder = 1, Size = UDim2.fromOffset(0, 34) }
	)
	T.button(
		party,
		"＋ " .. State.t("invitar_grupo"),
		{ Size = UDim2.fromOffset(190, 34), TextSize = 15, LayoutOrder = 2, BackgroundColor3 = T.C.blue },
		function()
			Menu.openPartyInvite()
		end
	)
	Menu.refreshModes()

	-- Blandito 3D y club (derecha).
	local right = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(300, 470),
		Parent = root,
	})
	local stage = T.panel(right, { Size = UDim2.fromOffset(300, 340) })
	viewport = Viewport.new(stage, UDim2.new(1, -16, 1, -16), UDim2.fromOffset(8, 8))
	local club = T.panel(right, { Position = UDim2.fromOffset(0, 352), Size = UDim2.fromOffset(300, 110) })
	T.pad(club, 12)
	refs.clubCard = club
	club.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			Screens.open("Club")
		end
	end)

	-- Navegación (abajo).
	local nav = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(1080, 74),
		Parent = root,
	})
	T.list(nav, true, 8, Enum.HorizontalAlignment.Center)
	for i, spec in
		{
			{ "Vestidor", "👕", "vestidor" },
			{ "Perfil", "🪪", "perfil" },
			{ "Retos", "🎯", "retos" },
			{ "Club", "🛡", "club" },
			{ "Liga", "🏆", "liga" },
			{ "Torneos", "👑", "torneos" },
			{ "Tienda", "🧵", "tienda" },
			{ "Pase", "🎟", "pase" },
			{ "Ajustes", "⚙", "ajustes" },
		}
	do
		refs.nav = refs.nav or {}
		refs.nav[spec[1]] = T.button(
			nav,
			spec[2] .. " " .. State.t(spec[3]),
			{ Size = UDim2.fromOffset(112, 60), TextSize = 16, LayoutOrder = i, BackgroundColor3 = T.C.ink },
			function()
				Screens.open(spec[1])
			end
		)
	end

	-- Estado de la cola.
	refs.queue = T.chip(root, "", T.C.ink, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 18),
		Visible = false,
		TextSize = 20,
		Size = UDim2.fromOffset(0, 40),
	})
	-- Contadores del patio de prácticas (dianas, carril de cadena, muñecos).
	refs.practice = T.chip(root, "", T.C.green, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Visible = false,
		TextSize = 16,
		Size = UDim2.fromOffset(0, 32),
	})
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
	local ok, res = State.request("queueJoin", mode, table.clone(prefs))
	if not ok then
		if res == "ranked_requisito" or res == "ranked_bloqueado" then
			Screens.toast("🔒 " .. State.t(res), T.C.ink, 4)
		else
			Screens.toast(State.t("aviso_error", { why = tostring(res) }))
		end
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
			local row = T.new(
				"Frame",
				{ BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 48), LayoutOrder = i, Parent = list }
			)
			T.label(row, p.name, 20, { Size = UDim2.new(1, -180, 1, 0), Font = T.Font.bold })
			T.button(row, State.t("club_invitar"), {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(160, 40),
				TextSize = 16,
				BackgroundColor3 = T.C.blue,
			}, function()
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
	refs.division.Text = "🏆 " .. divisionLabel(pr.league)
	refs.retal.Text = "🧵 " .. tostring(pr.retales or 0)
	refs.xpFill.Size = UDim2.fromScale(math.clamp(pr.xp / Progression.xpForLevel(pr.level, State.Config), 0, 1), 1)
	local CosmeticRules = require(State.Shared.Logic.CosmeticRules)
	if viewport then
		-- [U-14] mismo molde y dorsal que en la cancha
		viewport:setLook(
			CosmeticRules.encode(pr.cosmetics.equipped, pr.cosmetics.colorVariants),
			"",
			State.myMold(),
			false,
			State.myNumber()
		)
	end
	Menu.refreshModes()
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
			T.label(
				card,
				State.t("club_miembros", { n = #club.members })
					.. " · "
					.. State.t("club_jornada", { n = club.jornada, p = math.floor(club.jornadaPoints) }),
				14,
				{ Position = UDim2.fromOffset(92, 36), Size = UDim2.new(1, -92, 0, 40) }
			)
		else
			T.title(card, "🛡 " .. State.t("club"), 22, { Size = UDim2.new(1, 0, 0, 28) })
			T.label(
				card,
				State.t("sin_club") .. " — " .. State.t("club_nivel_min"),
				15,
				{ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 44) }
			)
		end
	end)
end

-- [Vol. III §1.10 / D-51] Funciones que aparecen cuando el jugador ya puede usarlas bien.
local UNLOCK_BUTTONS = { Retos = "Retos", Tienda = "Tienda", Pase = "Pase" }
local function refreshUnlocks()
	local pr = State.profile
	if not pr or not refs.nav then
		return
	end
	local UnlockRules = require(State.Shared.Logic.UnlockRules)
	local progress = {
		tutorialDone = pr.tutorial ~= nil and pr.tutorial.completed == true,
		matches = (pr.stats and pr.stats.matches) or 0,
		level = pr.level or 1,
		announced = pr.unlocks and pr.unlocks.announced or {},
	}
	for button, feature in UNLOCK_BUTTONS do
		local b = refs.nav[button]
		if b then
			b.Visible = UnlockRules.feature(feature, progress, State.Config)
		end
	end
end

function Menu.update()
	refreshUnlocks()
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
	-- El banquillo del vestuario («Jugar») empieza a buscar partido con el modo elegido.
	State.ScreenRequested:Connect(function(name)
		if name == "Jugar" and not queueing and not State.inMatch() then
			Menu.togglePlay()
		end
	end)
	State.Notify:Connect(function(kind, payload)
		if kind == "queue" and queueing then
			if payload.status == "ranked_timeout" or payload.status == "ofrecer_casual" then
				-- Ranked tarda: se ofrece Casual (aceptar / rechazar, sin chat).
				queueing = false
				refs.play.Text = State.t("jugar")
				refs.queue.Visible = false
				Screens.invite(State.t("ofrecer_casual"), function(yes)
					if yes then
						mode = "Casual"
						Menu.refreshModes()
						Menu.togglePlay()
					end
				end)
			else
				local txt = "⏳ " .. State.t("buscando", { t = payload.waited or 0 })
				if payload.found then
					txt ..= "  ·  " .. State.t("encontrados", { n = payload.found })
				end
				if payload.estimate then
					txt ..= "  ·  " .. State.t("espera_estimada", { s = math.floor(payload.estimate) })
				end
				refs.queue.Text = txt
			end
		elseif kind == "practice" then
			refs.practice.Text = "🎯 " .. State.t("practica_" .. payload.kind, { n = payload.count })
			refs.practice.Visible = true
			local at = os.clock()
			refs.practiceAt = at
			task.delay(4, function()
				if refs.practiceAt == at then
					refs.practice.Visible = false
				end
			end)
		elseif kind == "notice" then
			-- [§5.16] Avisos N-xx fuera del partido: uno a la vez, con el texto de la localización.
			local params = table.clone(payload)
			params.key = nil
			params.code = nil
			Screens.toastQueued(State.t(payload.key, params))
		elseif kind == "yardQueue" then
			Screens.toastQueued(State.t("yard_cola", { n = payload.place }))
		elseif kind == "yardResult" then
			local zona = State.t("yard_" .. payload.zone)
			Screens.toastQueued(
				State.t("yard_medalla", { zona = zona, medalla = if payload.medal ~= "" then payload.medal else "—" })
			)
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
