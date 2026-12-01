--[[
	Vestidor (DOC 05 P-09/P-10, Vol. II): vista 3D con giro y zoom; vista previa de animaciones; comparar;
	«Vista en partido» (el aspecto con los colores del equipo y a la distancia de juego, D-34: se ve cómo te
	verán los demás); filtros Obtenido · Comprable · Logro · Temporada; 6 conjuntos y favoritos; variantes
	de color compradas con Retales; «cómo conseguirlo»; pestañas en móvil y LB/RB en mando.
	Probar un objeto que no tienes se registra (item_try_on, X-02). "Ningún objeto cambia la física" se
	recuerda en pantalla (Pilar 5, Expresión sin ventaja).
]]

local UserInputService = game:GetService("UserInputService")

local Vestidor = {}

local State, T, Viewport, Screens, Catalog, CosmeticRules, Animations

function Vestidor.init(state, theme, viewportMod, screens, animations)
	State = state
	T = theme
	Viewport = viewportMod
	Screens = screens
	Animations = animations
	Catalog = require(state.Shared.CatalogDefinitions)
	CosmeticRules = require(state.Shared.Logic.CosmeticRules)
end

local ANIM_SLOTS = {
	entrada = true,
	presentacion = true,
	pose = true,
	celebracion = true,
	gesto = true,
	victoria = true,
	derrota = true,
}

function Vestidor.open()
	local profile = State.profile
	if not profile then
		return
	end
	local shade, body = T.modal(Screens.modalLayer(), "👕 " .. State.t("vestidor"))
	local preview = table.clone(profile.cosmetics.equipped)
	local slotIndex = 1
	local selectedItem: string? = nil
	local compare = false

	-- Columna de ranuras.
	local tabs = T.scroll(body, { Size = UDim2.new(0, 190, 1, 0) })
	T.list(tabs, false, 6)

	-- Centro: vista 3D.
	local center = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(200, 0),
		Size = UDim2.new(0.38, 0, 1, 0),
		Parent = body,
	})
	local stage = T.new("Frame", { BackgroundColor3 = T.C.paper, Size = UDim2.new(1, 0, 1, -120), Parent = center })
	T.corner(stage, 16)
	local vMain = Viewport.new(stage, UDim2.fromScale(1, 1))
	local vCompare = nil
	local matchView = false
	-- [U-14] Molde en la vista: el mismo resolvedor de apariencia que la cancha (molde, equipo y dorsal).
	local previewMold = State.myMold()
	local function refreshPreview()
		local variants = State.profile.cosmetics.colorVariants
		-- Vista en partido: con un equipo asignado (colores y patrón del equipo) y la cámara a distancia de juego.
		local team = if matchView then (if State.myTeam() ~= "" then State.myTeam() else "A") else State.myTeam()
		vMain:setLook(CosmeticRules.encode(preview, variants), team, previewMold, matchView, State.myNumber())
		vMain.zoom = if matchView then 2.6 else 1
		if vCompare then
			vCompare:setLook(
				CosmeticRules.encode(profile.cosmetics.equipped, variants),
				team,
				State.myMold(),
				matchView,
				State.myNumber()
			)
			vCompare.zoom = vMain.zoom
		end
	end
	refreshPreview()
	-- [U-14] Selector de personaje (solo con `moldes_activos` encendido): tocar enseña; el servidor valida y guarda.
	if State.moldsOn() then
		local strip = T.scroll(stage, {
			Size = UDim2.new(1, -16, 0, 44),
			Position = UDim2.new(0, 8, 1, -52),
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollBarThickness = 4,
			ZIndex = 5,
		})
		T.list(strip, true, 6)
		local moldButtons = {}
		for i, id in State.Config.Molds.Order do
			moldButtons[id] = T.button(
				strip,
				State.Config.Molds.List[id].name,
				{
					Size = UDim2.fromOffset(120, 40),
					TextSize = 15,
					LayoutOrder = i,
					ZIndex = 5,
					BackgroundColor3 = if id == previewMold then T.C.red else T.C.ink,
				},
				function()
					previewMold = id
					refreshPreview()
					task.spawn(function()
						local ok = State.request("equipMold", id)
						if not ok then
							previewMold = State.myMold() -- el servidor no lo aceptó: se vuelve al guardado
							refreshPreview()
						end
						for k, btn in moldButtons do
							btn.BackgroundColor3 = if k == previewMold then T.C.red else T.C.ink
						end
					end)
				end
			)
		end
	end

	local controls = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 1, -112),
		Size = UDim2.new(1, 0, 0, 112),
		Parent = center,
	})
	T.list(controls, false, 6)
	local row1 = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), Parent = controls })
	T.list(row1, true, 6)
	T.button(
		row1,
		"▶ " .. State.t("previsualizar"),
		{ Size = UDim2.fromOffset(170, 40), TextSize = 15, BackgroundColor3 = T.C.blue },
		function()
			local slot = Catalog.Slots[slotIndex]
			local id = preview[slot]
			if id and ANIM_SLOTS[slot] then
				vMain:play(id, Animations.Durations[slot] or 2, false)
			end
		end
	)
	T.button(
		row1,
		"⇆ " .. State.t("comparar"),
		{ Size = UDim2.fromOffset(150, 40), TextSize = 15, BackgroundColor3 = T.C.ink },
		function()
			compare = not compare
			if compare then
				stage.Size = UDim2.new(1, 0, 1, -120)
				vMain.frame.Size = UDim2.fromScale(0.5, 1)
				vCompare = Viewport.new(stage, UDim2.fromScale(0.5, 1), UDim2.fromScale(0.5, 0))
				refreshPreview()
			else
				vMain.frame.Size = UDim2.fromScale(1, 1)
				if vCompare then
					vCompare:destroy()
					vCompare = nil
				end
			end
		end
	)
	T.button(
		row1,
		"🏟 " .. State.t("vista_partido"),
		{ Size = UDim2.fromOffset(170, 40), TextSize = 14, BackgroundColor3 = T.C.ink },
		function()
			matchView = not matchView
			refreshPreview()
		end
	)
	-- Conjuntos (6).
	local row2 = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), Parent = controls })
	T.list(row2, true, 6)
	local saveMode = false
	local saveBtn
	for i = 1, State.Config.Cosmetics.Outfits do
		local has = profile.cosmetics.outfits[i] ~= nil
		T.button(
			row2,
			tostring(i),
			{ Size = UDim2.fromOffset(40, 40), TextSize = 18, BackgroundColor3 = if has then T.C.red else T.C.locked },
			function()
				if saveMode then
					State.request("saveOutfit", i)
					saveMode = false
					saveBtn.BackgroundColor3 = T.C.ink
					Screens.toast("✔ " .. State.t("aviso_guardado"))
				else
					local ok = State.request("applyOutfit", i)
					if ok then
						task.delay(0.3, function()
							preview = table.clone(State.profile.cosmetics.equipped)
							refreshPreview()
						end)
					end
				end
			end
		)
	end
	saveBtn = T.button(
		row2,
		"💾",
		{ Size = UDim2.fromOffset(48, 40), TextSize = 18, BackgroundColor3 = T.C.ink },
		function()
			saveMode = not saveMode
			saveBtn.BackgroundColor3 = if saveMode then T.C.gold else T.C.ink
		end
	)
	T.label(controls, "🔒 " .. State.t("sin_ventaja"), 13, { TextColor3 = T.C.muted, Size = UDim2.new(1, 0, 0, 18) })

	-- Derecha: objetos de la ranura + ficha.
	local right = T.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0.38, 210, 0, 0),
		Size = UDim2.new(0.62, -214, 1, 0),
		Parent = body,
	})
	-- Filtros (P-10).
	local filter = "todo"
	local filterRow = T.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), Parent = right })
	T.list(filterRow, true, 6)
	local filterButtons = {}
	local renderSlotRef
	for i, f in { "todo", "obtenido", "comprable", "logro", "temporada" } do
		filterButtons[f] = T.button(filterRow, if f == "todo" then State.t("todos") else State.t("filtro_" .. f), {
			Size = UDim2.fromOffset(104, 32),
			TextSize = 13,
			LayoutOrder = i,
			BackgroundColor3 = if f == filter then T.C.red else T.C.ink,
		}, function()
			filter = f
			for k, b in filterButtons do
				b.BackgroundColor3 = if k == filter then T.C.red else T.C.ink
			end
			if renderSlotRef then
				renderSlotRef()
			end
		end)
	end
	local grid = T.scroll(right, { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -212) })
	T.grid(grid, UDim2.fromOffset(132, 92), 8)
	local card = T.panel(right, { Position = UDim2.new(0, 0, 1, -160), Size = UDim2.new(1, 0, 0, 160) })
	T.pad(card, 12)

	local function owned(id: string): boolean
		return table.find(State.profile.cosmetics.owned, id) ~= nil
	end
	local function passes(item): boolean
		local k = item.acquisition and item.acquisition.kind
		if filter == "obtenido" then
			return owned(item.itemId)
		elseif filter == "comprable" then
			return Catalog.isPurchasable(item)
		elseif filter == "logro" then
			return k == "logro" or k == "nivel" or k == "partidos" or k == "victorias" or k == "tutorial"
		elseif filter == "temporada" then
			return k == "pase" or k == "temporada" or k == "evento"
		end
		return true
	end

	local renderSlot
	local function showCard(item)
		for _, c in card:GetChildren() do
			if c:IsA("GuiObject") and c.Name ~= "Costura" then
				c:Destroy()
			end
		end
		if not item then
			return
		end
		T.title(
			card,
			item.name,
			22,
			{ Size = UDim2.new(1, -150, 0, 26), TextColor3 = Catalog.RarityColors[item.rarity] }
		)
		T.label(
			card,
			Catalog.RarityLabels[item.rarity] .. " · " .. Catalog.RarityMeaning[item.rarity] .. "\n" .. item.design,
			14,
			{ Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, -150, 0, 40) }
		)
		local variant = State.profile.cosmetics.colorVariants and State.profile.cosmetics.colorVariants[item.itemId]
		T.label(
			card,
			"📍 "
				.. State.t("como_conseguirlo")
				.. ": "
				.. Catalog.howToGet(item)
				.. (if variant then "   🎨 " .. variant else ""),
			14,
			{ Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, -150, 0, 40), Font = T.Font.bold }
		)
		local slot = item.slot
		local isEquipped = State.profile.cosmetics.equipped[slot] == item.itemId
		if owned(item.itemId) then
			T.button(card, if isEquipped then State.t("quitar") else State.t("equipar"), {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.fromOffset(140, 46),
				TextSize = 18,
				BackgroundColor3 = if isEquipped then T.C.ink else T.C.green,
			}, function()
				local ok, err = State.request("equip", slot, if isEquipped then "" else item.itemId)
				if not ok then
					Screens.toast(State.t("aviso_error", { why = tostring(err) }), T.C.red)
				end
			end)
			local fav = table.find(State.profile.cosmetics.favorites, item.itemId) ~= nil
			T.button(card, if fav then "★" else "☆", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 54),
				Size = UDim2.fromOffset(140, 40),
				TextSize = 22,
				BackgroundColor3 = T.C.gold,
			}, function()
				State.request("toggleFavorite", item.itemId)
			end)
		else
			T.chip(
				card,
				"🔒 " .. State.t("bloqueado"),
				T.C.locked,
				{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 8) }
			)
		end
	end

	function renderSlot()
		for _, c in grid:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local slot = Catalog.Slots[slotIndex]
		local items = {}
		for _, it in Catalog.bySlot(slot) do
			if passes(it) then
				table.insert(items, it)
			end
		end
		table.sort(items, function(a, b)
			local oa, ob = owned(a.itemId), owned(b.itemId)
			if oa ~= ob then
				return oa
			end
			return (table.find(Catalog.RarityOrder, a.rarity) or 0) < (table.find(Catalog.RarityOrder, b.rarity) or 0)
		end)
		for i, item in items do
			local own = owned(item.itemId)
			local b = T.new("TextButton", {
				AutoButtonColor = true,
				Text = "",
				BackgroundColor3 = if own then T.C.paper else T.C.locked,
				LayoutOrder = i,
				Parent = grid,
			})
			T.corner(b, 12)
			local equipped = State.profile.cosmetics.equipped[slot] == item.itemId
			T.stroke(b, if equipped then T.C.green else Catalog.RarityColors[item.rarity], if equipped then 4 else 2)
			T.new("Frame", {
				BackgroundColor3 = Catalog.RarityColors[item.rarity],
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 8),
				Parent = b,
			})
			T.label(b, (if own then "" else "🔒 ") .. item.name, 14, {
				Position = UDim2.fromOffset(6, 12),
				Size = UDim2.new(1, -12, 0, 44),
				Font = T.Font.bold,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			T.label(
				b,
				if table.find(State.profile.cosmetics.favorites, item.itemId) then "★" else "",
				16,
				{ Position = UDim2.new(1, -24, 1, -26), Size = UDim2.fromOffset(20, 22), TextColor3 = T.C.gold }
			)
			b.Activated:Connect(function()
				selectedItem = item.itemId
				if not own then
					task.spawn(State.request, "tryOn", item.itemId) -- analítica item_try_on
				end
				preview[slot] = item.itemId
				refreshPreview()
				if ANIM_SLOTS[slot] then
					vMain:play(item.itemId, Animations.Durations[slot] or 2, false)
				end
				showCard(item)
			end)
		end
		local current = State.profile.cosmetics.equipped[slot]
		showCard(current and Catalog.get(current))
	end

	renderSlotRef = renderSlot
	local tabButtons = {}
	local function selectTab(i: number)
		slotIndex = ((i - 1) % #Catalog.Slots) + 1
		for k, b in tabButtons do
			b.BackgroundColor3 = if k == slotIndex then T.C.red else T.C.ink
		end
		renderSlot()
	end
	for i, slot in Catalog.Slots do
		local b = T.button(
			tabs,
			State.t("slot_" .. slot),
			{ Size = UDim2.new(1, -10, 0, 38), TextSize = 16, LayoutOrder = i, BackgroundColor3 = T.C.ink },
			function()
				selectTab(i)
			end
		)
		tabButtons[i] = b
	end
	selectTab(1)

	-- LB/RB en mando para cambiar de pestaña (DOC 12 §12.9).
	local conn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonL1 then
			selectTab(slotIndex - 1)
		elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
			selectTab(slotIndex + 1)
		end
	end)
	local profConn = State.ProfileChanged:Connect(function()
		profile = State.profile
		renderSlot()
		if selectedItem then
			showCard(Catalog.get(selectedItem))
		end
	end)
	shade.Destroying:Connect(function()
		conn:Disconnect()
		profConn:Disconnect()
		vMain:destroy()
		if vCompare then
			vCompare:destroy()
		end
	end)
end

return Vestidor
