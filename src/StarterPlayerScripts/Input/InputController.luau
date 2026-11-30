--[[
	InputController — controles por dispositivo (DOC 05 §5.8 y E-07, Vol. II) y envío de intenciones (DOC 06 §6.7).

	| Acción                  | PC                                | Móvil y tablet                       | Mando              |
	| Mover                   | WASD                              | Joystick dinámico (mitad izquierda)  | Stick izquierdo    |
	| Cámara                  | Ratón                             | Arrastrar en la mitad derecha        | Stick derecho      |
	| Sprint                  | Shift (mantener)                  | Empujar el joystick más del 85 %     | Clic del stick o empuje total |
	| Salto / levantarse      | Espacio                           | Botón Salto                          | A                  |
	| Mano izquierda/derecha  | Clic izquierdo / derecho          | Botones «I» / «D» (72 px)            | LT / RT            |
	| Lanzar (pase/catapulta) | E: mantener para cargar, soltar   | Botón Lanzar: mantener, ±15°, soltar | X                  |
	| Placaje                 | F                                 | Botón Placaje                        | B                  |
	| Gestos                  | G (rueda)                         | Botón Gestos (rueda táctil)          | Cruceta            |
	| Marcar el balón         | Mantener G mirando al balón       | Mantener Gestos                      | Mantener cruceta arriba |
	| Marcador completo       | Tab                               | Tocar el marcador                    | Vista              |
	| Menú (con «Desatascar») | Esc                               | Botón de menú                        | Menú               |
	· Agarre fijo (D-26): por defecto en móvil; la mano se queda cerrada hasta volver a pulsar o lanzar.
	· Alternar en lugar de mantener (manos, sprint, lanzar) y agarre automático (DOC 05 §5.10).
	· Reasignación de teclas en PC y mando (ajuste «teclas»); los conflictos se avisan antes de guardar.
	· Puntería contextual: el cono asistido (35°, 4 studs) resalta el objetivo antes de cerrar la mano.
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
local lastSent = { move = Vector3.zero, sprint = false, t = 0 }
local seq = 0
local iceDir = Vector3.zero
local highlight: Highlight
local assistTargets = { L = nil, R = nil }
local sprintHeld = false
local sprintToggled = false
local stickClickSprint = false
local throwHeld = false
local throwAimOffsetDeg = 0
local gestureHeldAt: number? = nil
local gestureMarked = false

InputController.Gesture = nil -- lo asigna la UI (rueda de gestos)
InputController.Scoreboard = nil -- lo asigna el HUD (Tab)
InputController.Menu = nil -- lo asigna el HUD (Esc)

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
-- Ajustes
---------------------------------------------------------------------------
local function setting(key: string): any
	return State.settings[key]
end

-- Agarre fijo: «porDispositivo» = sí en móvil, no en PC y mando (D-26).
function InputController.stickyGrip(): boolean
	local v = setting("agarreFijo")
	if v == "porDispositivo" or v == nil then
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end
	return v == true
end

-- Tecla asignada a una acción (reasignable, DOC 05 §5.8).
local function keyFor(action: string): Enum.KeyCode?
	local custom = setting("teclas")
	local name = (type(custom) == "table" and custom[action]) or Config.Controls.DefaultKeys[action]
	local ok, kc = pcall(function()
		return (Enum.KeyCode :: any)[name]
	end)
	return if ok then kc else nil
end
InputController.keyFor = keyFor

-- Conflictos de reasignación: acciones que comparten tecla.
function InputController.conflicts(bindings: { [string]: string }): { string }
	local seen, out = {}, {}
	for action in Config.Controls.DefaultKeys do
		local name = bindings[action] or Config.Controls.DefaultKeys[action]
		if seen[name] then
			table.insert(out, action .. "/" .. seen[name])
		else
			seen[name] = action
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Movimiento relativo a la cámara y sprint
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

-- E-07: Shift (o alternar), joystick > 85 % (móvil) o clic / empuje total del stick (mando).
function InputController.wantsSprint(): boolean
	if touchMove.Magnitude >= Config.Controls.MobileSprintThreshold then
		return true
	end
	if
		stickMove.Magnitude >= Config.Controls.GamepadSprintThreshold
		or (stickClickSprint and stickMove.Magnitude > 0.15)
	then
		return true
	end
	if setting("alternarSprint") == true then
		return sprintToggled
	end
	return sprintHeld
end

function InputController.setTouchMove(v: Vector2)
	touchMove = v
end

function InputController.touchSprinting(): boolean
	return touchMove.Magnitude >= Config.Controls.MobileSprintThreshold
end

---------------------------------------------------------------------------
-- Manos
---------------------------------------------------------------------------
local function myState(): string
	local c = State.character()
	return (c and c:GetAttribute("BodyState")) or "Erguido"
end

function InputController.pressHand(side: string)
	local toggle = setting("alternarManos") == true or InputController.stickyGrip()
	if toggle then
		-- Alternar / agarre fijo: cada pulsación cambia el estado de la mano.
		if handDown[side] then
			handDown[side] = false
			State.action("hand", side, false)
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

function InputController.releaseHand(side: string)
	if setting("alternarManos") == true or InputController.stickyGrip() then
		return
	end
	if not handDown[side] then
		return
	end
	handDown[side] = false
	State.action("hand", side, false)
end

-- Con agarre fijo, lanzar suelta las manos que llevaban el balón (DOC 05 §5.8).
local function clearStickyAfterThrow()
	if InputController.stickyGrip() then
		local c = State.character()
		for _, side in { "L", "R" } do
			if c and c:GetAttribute("Hand" .. side .. "Kind") == "Balon" then
				handDown[side] = false
			end
		end
	end
end

---------------------------------------------------------------------------
-- Lanzar (E-07): mantener para cargar, soltar para lanzar
---------------------------------------------------------------------------
function InputController.setThrowAim(deg: number)
	throwAimOffsetDeg = math.clamp(deg, -Config.Controls.MobileThrowAimDeg, Config.Controls.MobileThrowAimDeg)
end

local function aimDir(): Vector3
	local fwd = CameraController.flatLook()
	if throwAimOffsetDeg ~= 0 then
		local a = math.rad(throwAimOffsetDeg)
		local c, s = math.cos(a), math.sin(a)
		fwd = Vector3.new(fwd.X * c - fwd.Z * s, 0, fwd.X * s + fwd.Z * c)
	end
	return fwd
end

function InputController.throwPress()
	if setting("alternarLanzar") == true and throwHeld then
		InputController.throwRelease(true)
		return
	end
	if throwHeld then
		return
	end
	throwHeld = true
	CameraController.setAiming(true)
	State.action("throw", true)
end

function InputController.throwRelease(force: boolean?)
	if not throwHeld or (setting("alternarLanzar") == true and not force) then
		return
	end
	throwHeld = false
	CameraController.setAiming(false)
	-- El ángulo de la catapulta sale de la inclinación de la cámara (DOC 02 §2.13).
	State.action("throw", false, aimDir(), CameraController.pitchDeg())
	throwAimOffsetDeg = 0
	clearStickyAfterThrow()
end

function InputController.isThrowing(): boolean
	return throwHeld
end

function InputController.tackle()
	State.action("tackle")
end

function InputController.jump()
	local c = State.character()
	local st = myState()
	if st == "Caido" or st == "Arrastrado" then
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
-- Gestos y marcar el balón (DOC 04 §4.16)
---------------------------------------------------------------------------
local function lookingAtBall(): boolean
	local folder = State.matchFolder()
	local ballRef = folder and folder:FindFirstChild("Ball")
	local cam = Workspace.CurrentCamera
	if not (ballRef and ballRef.Value and cam) then
		return false
	end
	local dir = (ballRef.Value.Position - cam.CFrame.Position).Unit
	local ang = math.deg(math.acos(math.clamp(dir:Dot(cam.CFrame.LookVector), -1, 1)))
	return ang <= Config.Gestures.MarkBallConeDeg
end

function InputController.gesturePress(kc: Enum.KeyCode?)
	gestureHeldAt = os.clock()
	gestureMarked = false
	InputController._gestureKey = kc
end

function InputController.gestureRelease()
	if gestureHeldAt and not gestureMarked and InputController.Gesture then
		InputController.Gesture(InputController._gestureKey or Enum.KeyCode.G)
	end
	gestureHeldAt = nil
end

---------------------------------------------------------------------------
-- Cono asistido: resaltar el objetivo (misma regla que el servidor, con el alcance asistido de 4 studs)
---------------------------------------------------------------------------
local function candidates(char: Model)
	local out = {}
	local folder = State.matchFolder()
	local ballRef = folder and folder:FindFirstChild("Ball")
	if ballRef and ballRef.Value then
		table.insert(
			out,
			{ inst = ballRef.Value, point = ballRef.Value.Position, radius = ballRef.Value.Size.X / 2, kind = "Balon" }
		)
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
		local wantAuto = setting("agarreAutomatico") == true and state == "Libre"
		assistTargets[side] = nil
		if searching or wantAuto then
			local sign = if side == "R" then 1 else -1
			local origin = (root.CFrame * CFrame.new(
				sign * Config.Hands.ShoulderOffset,
				Config.Hands.ShoulderHeight,
				-0.3
			)).Position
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
					InputController.pressHand(side) -- agarre automático (DOC 05 §5.8 punto 4)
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
	local sprint = InputController.wantsSprint()
	if
		gestureHeldAt
		and not gestureMarked
		and os.clock() - gestureHeldAt >= Config.Gestures.MarkBallHold
		and lookingAtBall()
	then
		gestureMarked = true
		State.action("markBall") -- R-02: marca de 2 s visible para el equipo
	end
	if char then
		local frozen = char:GetAttribute("Frozen") == true
		if frozen then
			move = Vector3.zero
			sprint = false
		end
		-- Envío de intención (≤ 30 Hz; antes si cambia mucho).
		local now = os.clock()
		local changed = (move - lastSent.move).Magnitude > 0.15 or sprint ~= lastSent.sprint
		if (changed and now - lastSent.t > 1 / Config.Net.IntentRateHz) or now - lastSent.t > 0.1 then
			seq += 1
			lastSent.move = move
			lastSent.sprint = sprint
			lastSent.t = now
			Net.get("Intent"):FireServer(move, seq, sprint)
		end
		-- Locomoción local cuando el cliente es propietario (Hybrid): respuesta inmediata.
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and not char:GetAttribute("ServerOwned") and Config.Net.AuthorityOption == "Hybrid" then
			local st = char:GetAttribute("BodyState") or "Erguido"
			local m = move
			if not BodyStates.canMove(st) then
				m = Vector3.zero
			end
			if char:GetAttribute("Zone") == "Hielo" then
				iceDir = iceDir:Lerp(m, Config.Stadiums.Nieve.elements[1].traction)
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

local function isGamepadAction(kc: Enum.KeyCode, action: string): boolean
	local name = Config.Controls.DefaultGamepad[action]
	return name ~= nil and kc.Name == name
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
	highlight.FillColor = Config.UI.Brand.AmarilloBoton
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = Workspace

	UserInputService.InputBegan:Connect(function(input, processed)
		local kc, ut = input.KeyCode, input.UserInputType
		if ut == Enum.UserInputType.Keyboard then
			local k = KEYMAP[kc]
			if k then
				moveKeys[k] = true
				return
			end
		end
		if kc == Enum.KeyCode.Escape and InputController.Menu then
			InputController.Menu() -- menú con «Desatascar» (Roblox también abre el suyo)
			return
		end
		if processed then
			return
		end
		if ut == Enum.UserInputType.MouseButton1 or isGamepadAction(kc, "HandLeft") then
			InputController.pressHand("L")
		elseif ut == Enum.UserInputType.MouseButton2 or isGamepadAction(kc, "HandRight") then
			InputController.pressHand("R")
		elseif kc == keyFor("Sprint") then
			sprintHeld = true
			sprintToggled = not sprintToggled
		elseif isGamepadAction(kc, "Sprint") then
			stickClickSprint = not stickClickSprint
		elseif kc == keyFor("Tackle") or isGamepadAction(kc, "Tackle") then
			InputController.tackle()
		elseif kc == keyFor("Ability") or isGamepadAction(kc, "Ability") then
			State.action("ability") -- [U-06] habilidad de la posición
		elseif kc == keyFor("Shoot") or isGamepadAction(kc, "Shoot") then
			State.action("shoot", true) -- [U-06] empieza a cargar el tiro
		elseif kc == keyFor("PassTo") or isGamepadAction(kc, "PassTo") then
			State.action("passTo") -- [U-06] pase directo
		elseif kc == keyFor("Throw") or isGamepadAction(kc, "Throw") then
			InputController.throwPress()
		elseif kc == keyFor("Jump") or isGamepadAction(kc, "Jump") then
			InputController.jump()
		elseif
			kc == keyFor("Gestures")
			or kc == Enum.KeyCode.DPadUp
			or kc == Enum.KeyCode.DPadDown
			or kc == Enum.KeyCode.DPadLeft
			or kc == Enum.KeyCode.DPadRight
		then
			InputController.gesturePress(kc)
		elseif kc == keyFor("Scoreboard") or isGamepadAction(kc, "Scoreboard") then
			if InputController.Scoreboard then
				InputController.Scoreboard(true)
			end
		elseif isGamepadAction(kc, "Menu") and InputController.Menu then
			InputController.Menu()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local kc, ut = input.KeyCode, input.UserInputType
		if ut == Enum.UserInputType.Keyboard then
			local k = KEYMAP[kc]
			if k then
				moveKeys[k] = false
				return
			end
		end
		if kc == keyFor("Shoot") or isGamepadAction(kc, "Shoot") then
			State.action("shoot", false, aimDir()) -- [U-06] suelta: dispara con la fuerza cargada
		end
		if ut == Enum.UserInputType.MouseButton1 or isGamepadAction(kc, "HandLeft") then
			InputController.releaseHand("L")
		elseif ut == Enum.UserInputType.MouseButton2 or isGamepadAction(kc, "HandRight") then
			InputController.releaseHand("R")
		elseif kc == keyFor("Sprint") then
			sprintHeld = false
		elseif kc == keyFor("Throw") or isGamepadAction(kc, "Throw") then
			InputController.throwRelease()
		elseif
			kc == keyFor("Gestures")
			or kc == Enum.KeyCode.DPadUp
			or kc == Enum.KeyCode.DPadDown
			or kc == Enum.KeyCode.DPadLeft
			or kc == Enum.KeyCode.DPadRight
		then
			InputController.gestureRelease()
		elseif kc == keyFor("Scoreboard") or isGamepadAction(kc, "Scoreboard") then
			if InputController.Scoreboard then
				InputController.Scoreboard(false)
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stickMove = Vector2.new(input.Position.X, input.Position.Y)
			if stickMove.Magnitude < 0.15 then
				stickMove = Vector2.zero
				stickClickSprint = false
			end
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		for k in moveKeys do
			moveKeys[k] = false
		end
		sprintHeld = false
		for _, side in { "L", "R" } do
			InputController.releaseHand(side)
		end
		InputController.throwRelease(true)
	end)

	-- Estados del Humanoid gestionados por TRAPOBALL también en el cliente propietario.
	local function onChar(c: Model)
		local hum = c:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			BlanditoRig.configureStates(hum)
		end
		handDown.L, handDown.R = false, false
		throwHeld = false
	end
	if player.Character then
		task.spawn(onChar, player.Character)
	end
	player.CharacterAdded:Connect(onChar)

	RunService.RenderStepped:Connect(step)
end

return InputController
