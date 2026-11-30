--[[
	UIRoot — raíz de la interfaz: capas, escala (DOC 05 §5.10: «Escala de la interfaz» del 80 al 140 %),
	pantallas modales, avisos e invitaciones (sin chat: todo es aceptar/rechazar, DOC 01 "jugar sin chat").
	Con una pantalla abierta la cámara libera el ratón (State.openScreens). Los objetos del vestuario
	(banquillo, taquillas, tablón) abren su pantalla con un aviso «openScreen» del servidor.
]]

local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local UIRoot = {}

local State, T, Catalog
local gui: ScreenGui
local layers: { [string]: Frame } = {}
local registry: { [string]: () -> () } = {}
local scale: UIScale
local toastList: Frame

function UIRoot.init(state, theme)
	State = state
	T = theme
	Catalog = require(state.Shared.CatalogDefinitions)
end

local function disableCore()
	-- Sin chat (DOC 01 §1.1: jugar sin chat es obligatorio y no opcional; los gestos lo sustituyen).
	for _, t in
		{ Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu }
	do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(t, false)
		end)
	end
	pcall(function()
		local w = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		if w then
			w.Enabled = false
		end
		local b = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if b then
			b.Enabled = false
		end
	end)
end

function UIRoot.build()
	disableCore()
	gui = T.new("ScreenGui", {
		Name = "TB_UI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = State.player:WaitForChild("PlayerGui"),
	})
	local holder =
		T.new("Frame", { Name = "Escala", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	scale = T.new("UIScale", { Parent = holder })
	for i, name in { "Hud", "Menu", "Overlay", "Modal", "Toast" } do
		layers[name] = T.new(
			"Frame",
			{ Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = i, Parent = holder }
		)
	end
	-- Pantallas abiertas → la cámara deja el ratón libre (CameraController consulta State.uiOpen()).
	layers.Modal.ChildAdded:Connect(function()
		State.openScreens += 1
	end)
	layers.Modal.ChildRemoved:Connect(function()
		State.openScreens = math.max(0, State.openScreens - 1)
	end)
	toastList = T.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 130),
		Size = UDim2.fromOffset(380, 600),
		Parent = layers.Toast,
	})
	T.list(toastList, false, 8, Enum.HorizontalAlignment.Right)
	UIRoot.applyScale()
	State.SettingsChanged:Connect(UIRoot.applyScale)
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UIRoot.applyScale)
	return gui
end

-- Escala = ajuste del jugador (0,8–1,4) × ajuste automático por tamaño de pantalla.
function UIRoot.applyScale()
	local vs = Workspace.CurrentCamera.ViewportSize
	local auto = math.clamp(math.min(vs.X / 1280, vs.Y / 760), 0.55, 1.15)
	local user = math.clamp(State.settings.escalaUI or 1, State.Config.UI.ScaleMin, State.Config.UI.ScaleMax)
	scale.Scale = auto * user
	-- El contenedor escalado compensa su tamaño para seguir ocupando toda la pantalla.
	local holder = scale.Parent :: Frame
	holder.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
end

function UIRoot.layer(name: string): Frame
	return layers[name]
end

function UIRoot.modalLayer(): Frame
	return layers.Modal
end

function UIRoot.register(name: string, fn: () -> ())
	registry[name] = fn
end

function UIRoot.open(name: string)
	UIRoot.closeAll()
	local fn = registry[name]
	if fn then
		fn()
		GuiService.SelectedObject = nil
	end
end

function UIRoot.closeAll()
	for _, c in layers.Modal:GetChildren() do
		c:Destroy()
	end
end

function UIRoot.anyOpen(): boolean
	return #layers.Modal:GetChildren() > 0
end

---------------------------------------------------------------------------
-- Avisos (toasts) e invitaciones
---------------------------------------------------------------------------
function UIRoot.toast(text: string, color: Color3?, seconds: number?)
	local t = T.chip(
		toastList,
		text,
		color or T.C.ink,
		{ TextSize = 18, Size = UDim2.fromOffset(0, 40), TextWrapped = false }
	)
	t.BackgroundTransparency = 0.05
	task.delay(seconds or 3.5, function()
		T.tween(t, 0.3, { BackgroundTransparency = 1, TextTransparency = 1 })
		task.wait(0.35)
		t:Destroy()
	end)
	return t
end

-- [Vol. III §5.13 / §5.16, D-53] Avisos en cola: uno a la vez, 3 s cada uno; los repetidos no se duplican.
local queue
local pumping = false
function UIRoot.toastQueued(text: string, color: Color3?)
	local NQ = require(State.Shared.Logic.NoticeQueue)
	queue = queue or NQ.new(State.Config)
	NQ.push(queue, { key = text, text = text, params = color })
	if pumping then
		return
	end
	pumping = true
	task.spawn(function()
		while true do
			local item, fresh = NQ.update(queue, os.clock())
			if not item then
				break
			end
			if fresh then
				UIRoot.toast(item.text or item.key, item.params, State.Config.Notices.Stay)
			end
			task.wait(0.1)
		end
		pumping = false
	end)
end

function UIRoot.invite(text: string, onAnswer: (boolean) -> ())
	local box = T.panel(toastList, { Size = UDim2.fromOffset(370, 120) })
	T.pad(box, 14)
	T.label(box, text, 18, { Size = UDim2.new(1, 0, 0, 48), Font = T.Font.bold })
	local done = false
	local function answer(v: boolean)
		if done then
			return
		end
		done = true
		box:Destroy()
		onAnswer(v)
	end
	T.button(box, State.t("aceptar"), {
		Position = UDim2.new(0, 0, 1, -44),
		Size = UDim2.fromOffset(160, 42),
		TextSize = 18,
		BackgroundColor3 = T.C.green,
	}, function()
		answer(true)
	end)
	T.button(box, State.t("rechazar"), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 1, -44),
		Size = UDim2.fromOffset(160, 42),
		TextSize = 18,
		BackgroundColor3 = T.C.locked,
	}, function()
		answer(false)
	end)
	task.delay(30, function()
		answer(false)
	end)
end

-- Objetos del vestuario → pantalla (Lobby: banquillo «jugar», taquillas, tablón del club).
local OPEN_MAP = {
	vestidor = "Vestidor",
	tienda = "Tienda",
	club = "Club",
	liga = "Liga",
	torneos = "Torneos",
	retos = "Retos",
	perfil = "Perfil",
}

function UIRoot.start()
	State.Notify:Connect(function(kind, payload)
		payload = payload or {}
		if kind == "openScreen" then
			if payload.screen == "jugar" then
				State.ScreenRequested:Fire("Jugar")
			elseif OPEN_MAP[payload.screen] then
				UIRoot.open(OPEN_MAP[payload.screen])
			end
		elseif kind == "notice" then
			local params = table.clone(payload)
			params.key = nil
			UIRoot.toast(State.t(payload.key, params), T.C.ink, 4)
		elseif kind == "newTitle" then
			local def = Catalog.TitlesById and Catalog.TitlesById[payload.titleId]
			UIRoot.toast("🏷 " .. (def and def.name or payload.titleId), T.C.gold, 5)
		elseif kind == "newBadge" then
			local def = Catalog.BadgesById and Catalog.BadgesById[payload.badgeId]
			UIRoot.toast("🏅 " .. (def and def.name or payload.badgeId), T.C.gold, 5)
		elseif kind == "newItem" then
			local item = Catalog.get(payload.itemId)
			if item then
				UIRoot.toast(
					"🎁 " .. State.t("nuevo_objeto", { name = item.name }),
					Catalog.RarityColors[item.rarity],
					5
				)
			end
		elseif kind == "techniqueTier" then
			UIRoot.toast(
				"🏅 "
					.. State.t(
						"tecnica_subida",
						{ tec = State.t("tec_" .. payload.technique), tier = State.t("tier_" .. payload.tier) }
					),
				T.C.gold,
				5
			)
		elseif kind == "clubInvite" then
			UIRoot.invite(State.t("club_invitacion", { who = payload.from, club = payload.club }), function(yes)
				task.spawn(State.request, "clubRespond", yes)
			end)
		elseif kind == "partyInvite" then
			UIRoot.invite(State.t("invitacion_grupo", { from = payload.from }), function(yes)
				task.spawn(State.request, "partyRespond", yes)
			end)
		elseif kind == "clubJoined" then
			UIRoot.toast("🛡 " .. State.t("aviso_club_unido", { club = payload.name }), T.C.green)
		elseif kind == "purchaseDone" or kind == "passPremium" then
			UIRoot.toast("✔ " .. State.t("aviso_guardado"), T.C.green)
		elseif kind == "tutorialDone" then
			local item = Catalog.get(payload.itemId)
			UIRoot.toast("🎁 " .. State.t("nuevo_objeto", { name = item and item.name or "" }), T.C.gold, 6)
		end
	end)
end

return UIRoot
