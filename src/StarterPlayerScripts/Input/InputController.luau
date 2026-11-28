--[[
	InputController — controles (DOC 05) y envío de intenciones (DOC 06).

	| Acción               | PC                    | Móvil                  | Mando                          |
	| Mover                | WASD                  | Joystick               | Stick izquierdo                |
	| Mano izq. / der.     | Clic izq. / der.      | Botones I/D de 72 px   | LT / RT                        |
	| Placaje              | Shift                 | Botón                  | B                              |
	| Salto                | Espacio               | Botón                  | A                              |
	| Lanzar               | Soltar moviendo       | Deslizar el botón      | Soltar el gatillo con el stick |
	| Gestos               | G                     | Botón                  | Cruceta                        |
	· Dos botones de «mantener» simétricos en todos los dispositivos y puntería contextual.
	· Accesibilidad: alternar en lugar de mantener; agarre automático opcional en móvil.
	· El cono asistido (35°, 2,2 m) resalta el objetivo antes de cerrar la mano.
]]

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local InputController = {}

local State, Config, Net, CameraController, GrabValidator, BodyStates, BlanditoRig
local player = Players.LocalPlayer

local moveKeys = { W = false, A = false, S = false, D = false, Up = false, Down = false, Left = false, Right = false }
local stickMove = Vector2.zero -- mando
local touchMove = Vector2.zero -- joystick táctil
local handDown = { L = false, R = false }
local lastSent = { move = Vector3.zero, t = 0 }
local seq = 0
local iceDir = Vector3.zero
local highlight: Highlight
local assistTargets = { L = nil, R = nil }

InputController.Gesture = nil -- lo asigna la UI (rueda de gestos)

function InputController.init(state, camera)
	State = state
	Config = state.Config
	CameraController = camera
	Net = require(state.Shared.Net)
	GrabValidator = require(state.Shared.Logic.GrabValidator)
	BodyStates = require(state.Shared.Logic.BodyStates)
	BlanditoRig = require(state.Shared.BlanditoRig)
end

---------------------------------------------------------------------------
-- Movimiento relativo a la cámara
---------------------------------------------------------------------------
local function rawMove(): Vector2
	local x, y = 0, 0
	if moveKeys.W or moveKeys.Up then
		y += 1
	end
	if moveKeys.S or moveKeys.Down then
		y -= 1
	end
	if moveKeys.D or moveKeys.Right then
		x += 1
	end
	if moveKeys.A or moveKeys.Left then
		x -= 1
	end
	local v = Vector2.new(x, y)
	if stickMove.Magnitude > 0.15 then
		v = stickMove
	elseif touchMove.Magnitude > 0.1 then
		v = touchMove
	end
	if v.Magnitude > 1 then
		v = v.Unit
	end
	return v
end

function InputController.worldMove(): Vector3
	local v = rawMove()
	if v.Magnitude < 0.05 then
		return Vector3.zero
	end
	local fwd = CameraController.flatLook()
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local w = fwd * v.Y + right * v.X
	return if w.Magnitude > 1 then w.Unit else w
end

function InputController.setTouchMove(v: Vector2)
	touchMove = v
end

---------------------------------------------------------------------------
-- Manos
---------------------------------------------------------------------------
local function myState(): string
	local c = State.character()
	return (c and c:GetAttribute("BodyState")) or "Erguido"
end

function InputController.pressHand(side: string, throwDir: Vector3?)
	if State.settings.toggleHands then
		-- Alternar: cada pulsación cambia el estado de la mano (DOC 05 accesibilidad).
		if handDown[side] then
			handDown[side] = false
			State.action("hand", side, false, nil, throwDir)
		else
			handDown[side] = true
			State.action("hand", side, true, assistTargets[side])
		end
		return
	end
	if handDown[side] then
		return
	end
	handDown[side] = true
	State.action("hand", side, true, assistTargets[side])
end

function InputController.releaseHand(side: string, throwDir: Vector3?)
	if State.settings.toggleHands then
		return
	end
	if not handDown[side] then
		return
	end
	handDown[side] = false
	State.action("hand", side, false, nil, throwDir)
end

function InputController.tackle()
	State.action("tackle")
end

function InputController.jump()
	local c = State.character()
	local st = myState()
	if st == "Caido" then
		State.action("getup")
		return
	end
	State.action("jump")
	-- Si el cliente simula su locomoción (opción Hybrid), salta localmente.
	if c and not c:GetAttribute("ServerOwned") and BodyStates.canJump(st) and not c:GetAttribute("Frozen") then
		local hum = c:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Jump = true
		end
	end
end

function InputController.isHandDown(side: string): boolean
	return handDown[side]
end

---------------------------------------------------------------------------
-- Cono asistido: resaltar el objetivo (misma regla que el servidor, con 2,2 m)
---------------------------------------------------------------------------
local function candidates(char: Model)
	local out = {}
	local folder = State.matchFolder()
	local ballRef = folder and folder:FindFirstChild("Ball")
	if ballRef and ballRef.Value then
		table.insert(out, { inst = ballRef.Value, point = ballRef.Value.Position, radius = ballRef.Value.Size.X / 2, kind = "Balon" })
	elseif not folder then
		for _, p in CollectionService:GetTagged("TB_BallClient") do
			table.insert(out, { inst = p, point = p.Position, radius = p.Size.X / 2, kind = "Balon" })
		end
	end
	local actors = State.actorsFolder()
	if actors then
		local myTeam = char:GetAttribute("Team") or ""
		for _, m in actors:GetChildren() do
			if m ~= char and m:IsA("Model") then
				local torso = m:FindFirstChild("UpperTorso")
				if torso then
					local team = m:GetAttribute("Team") or ""
					local kind = if myTeam == "" or team == myTeam then "Companero" else "Rival"
					table.insert(out, { inst = m, point = torso.Position, radius = 1, kind = kind })
				end
			end
		end
	end
	return out
end

local function updateAssist(char: Model)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local showFor = nil
	for _, side in { "R", "L" } do
		local state = char:GetAttribute("Hand" .. side)
		local searching = handDown[side] and state ~= "Sujetando"
		local wantAuto = State.settings.autoGrab and UserInputService.TouchEnabled and state == "Libre"
		assistTargets[side] = nil
		if searching or wantAuto then
			local sign = if side == "R" then 1 else -1
			local origin = (root.CFrame * CFrame.new(sign * Config.Hands.ShoulderOffset, Config.Hands.ShoulderHeight, -0.3)).Position
			local best, bestScore = nil, math.huge
			for _, c in candidates(char) do
				local ok = GrabValidator.validate({
					origin = origin,
					facing = root.CFrame.LookVector,
					targetPoint = c.point,
					targetRadius = c.radius,
					kind = c.kind,
					otherHandKind = "Libre",
					stamina = char:GetAttribute("Stamina") or 100,
					bodyCanUseHands = true,
					isAssist = true,
				}, Config)
				if ok then
					local dist = (c.point - origin).Magnitude - c.radius
					local s = GrabValidator.score(c.kind, dist, 0)
					if s < bestScore then
						best, bestScore = c, s
					end
				end
			end
			if best then
				assistTargets[side] = best.inst
				showFor = best.inst
				if wantAuto and not handDown[side] and best.kind == "Balon" then
					InputController.pressHand(side) -- agarre automático (móvil)
				end
			end
		end
	end
	if showFor then
		highlight.Adornee = showFor
		highlight.Enabled = true
	else
		highlight.Enabled = false
		highlight.Adornee = nil
	end
end

---------------------------------------------------------------------------
-- Bucle
---------------------------------------------------------------------------
local function step(_dt: number)
	local char = State.character()
	local move = InputController.worldMove()
	if char then
		local frozen = char:GetAttribute("Frozen") == true
		if frozen then
			move = Vector3.zero
		end
		-- Envío de intención (≤ 30 Hz; antes si cambia mucho).
		local now = os.clock()
		local changed = (move - lastSent.move).Magnitude > 0.15
		if (changed and now - lastSent.t > 1 / Config.Net.IntentRateHz) or now - lastSent.t > 0.1 then
			seq += 1
			lastSent.move = move
			lastSent.t = now
			Net.get("Intent"):FireServer(move, seq)
		end
		-- Locomoción local cuando el cliente es propietario (Hybrid): respuesta inmediata.
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and not char:GetAttribute("ServerOwned") and Config.Net.AuthorityOption == "Hybrid" then
			local st = char:GetAttribute("BodyState") or "Erguido"
			local m = move
			if not BodyStates.canMove(st) and st ~= "Aire" then
				m = Vector3.zero -- en el aire se mantiene el control de un salto normal
			end
			if char:GetAttribute("Zone") == "Hielo" then
				iceDir = iceDir:Lerp(m, Config.Stadiums.Hazards.IceTraction)
				m = iceDir
			end
			hum:Move(m, false)
		end
		updateAssist(char)
	end
end

local KEYMAP = {
	[Enum.KeyCode.W] = "W",
	[Enum.KeyCode.A] = "A",
	[Enum.KeyCode.S] = "S",
	[Enum.KeyCode.D] = "D",
	[Enum.KeyCode.Up] = "Up",
	[Enum.KeyCode.Down] = "Down",
	[Enum.KeyCode.Left] = "Left",
	[Enum.KeyCode.Right] = "Right",
}

local function throwDirFromStick(): Vector3?
	local m = InputController.worldMove()
	return if m.Magnitude > 0.3 then m else nil
end

function InputController.start()
	-- Desactivar los controles por defecto de Roblox (los sustituimos).
	task.spawn(function()
		local ok, pm = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10) :: ModuleScript)
		end)
		if ok and pm then
			pcall(function()
				pm:GetControls():Disable()
			end)
		end
	end)
	ContextActionService:BindActionAtPriority("TB_SinkJump", function()
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)

	highlight = Instance.new("Highlight")
	highlight.Name = "TB_Assist"
	highlight.FillTransparency = 0.75
	highlight.FillColor = Color3.fromRGB(255, 240, 150)
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = Workspace

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local k = KEYMAP[input.KeyCode]
			if k then
				moveKeys[k] = true
				return
			end
		end
		if processed then
			return
		end
		local kc, ut = input.KeyCode, input.UserInputType
		if ut == Enum.UserInputType.MouseButton1 or kc == Enum.KeyCode.ButtonL2 then
			InputController.pressHand("L")
		elseif ut == Enum.UserInputType.MouseButton2 or kc == Enum.KeyCode.ButtonR2 then
			InputController.pressHand("R")
		elseif kc == Enum.KeyCode.LeftShift or kc == Enum.KeyCode.RightShift or kc == Enum.KeyCode.ButtonB then
			InputController.tackle()
		elseif kc == Enum.KeyCode.Space or kc == Enum.KeyCode.ButtonA then
			InputController.jump()
		elseif kc == Enum.KeyCode.G or kc == Enum.KeyCode.DPadUp or kc == Enum.KeyCode.DPadDown or kc == Enum.KeyCode.DPadLeft or kc == Enum.KeyCode.DPadRight then
			if InputController.Gesture then
				InputController.Gesture(kc)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local k = KEYMAP[input.KeyCode]
			if k then
				moveKeys[k] = false
				return
			end
		end
		local kc, ut = input.KeyCode, input.UserInputType
		if ut == Enum.UserInputType.MouseButton1 or kc == Enum.KeyCode.ButtonL2 then
			InputController.releaseHand("L", if kc == Enum.KeyCode.ButtonL2 then throwDirFromStick() else nil)
		elseif ut == Enum.UserInputType.MouseButton2 or kc == Enum.KeyCode.ButtonR2 then
			InputController.releaseHand("R", if kc == Enum.KeyCode.ButtonR2 then throwDirFromStick() else nil)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stickMove = Vector2.new(input.Position.X, input.Position.Y)
			if stickMove.Magnitude < 0.15 then
				stickMove = Vector2.zero
			end
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		for k in moveKeys do
			moveKeys[k] = false
		end
		for _, side in { "L", "R" } do
			InputController.releaseHand(side)
		end
	end)

	-- Estados del Humanoid gestionados por TRAPOBALL también en el cliente propietario.
	local function onChar(c: Model)
		local hum = c:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			BlanditoRig.configureStates(hum)
		end
		handDown.L, handDown.R = false, false
	end
	if player.Character then
		task.spawn(onChar, player.Character)
	end
	player.CharacterAdded:Connect(onChar)

	RunService.RenderStepped:Connect(step)
end

return InputController
