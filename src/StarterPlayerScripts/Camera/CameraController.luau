--[[
	CameraController — cámara (DOC 05).

	· Alta, siempre con el balón en el encuadre.
	· Se aleja un 15 % al llevar el balón.
	· Nunca gira sola más de 30° respecto al giro elegido por el jugador.
	· Opción lateral fija (accesibilidad / preferencia).
	Controles: Q/E o stick derecho para girar; arrastrar en móvil; rueda para acercar.
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local State, Config
local camera: Camera
local yaw = 0 -- giro elegido por el jugador (rad)
local autoYaw = 0 -- giro automático acotado (rad)
local zoom = 1
local override: ((dt: number) -> CFrame?)? = nil
local smoothFocus: Vector3? = nil
local smoothDist = 34
local shake = 0
local touchRotate: InputObject? = nil

function CameraController.init(state)
	State = state
	Config = state.Config
	camera = Workspace.CurrentCamera
end

function CameraController.yaw(): number
	return yaw + autoYaw
end

-- Dirección "adelante" en el plano (para movimiento relativo a cámara).
function CameraController.flatLook(): Vector3
	local look = camera.CFrame.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

function CameraController.setOverride(fn: ((dt: number) -> CFrame?)?)
	override = fn
end

function CameraController.shake(amount: number)
	shake = math.max(shake, amount)
end

-- Orienta la cámara hacia la portería rival al empezar un partido.
function CameraController.faceTeam(team: string)
	-- El equipo A ataca hacia +X; la cámara mira a lo largo de +X (yaw = -90°).
	yaw = if team == "A" then math.rad(-90) else math.rad(90)
	autoYaw = 0
end

local function ballPart(): BasePart?
	local folder = State.matchFolder()
	local ref = folder and folder:FindFirstChild("Ball")
	return ref and ref.Value
end

local function sideCamera(root: BasePart): CFrame
	local folder = State.matchFolder()
	local origin = folder and folder:GetAttribute("Origin") or root.Position
	local ball = ballPart()
	local focus = ball and ball.Position or root.Position
	local x = math.clamp(focus.X - origin.X, -Config.Field.Length / 2 + 10, Config.Field.Length / 2 - 10)
	local target = origin + Vector3.new(x, 0, 0)
	local pos = target + Vector3.new(0, Config.Camera.SideHeight, -Config.Camera.SideDistance)
	return CFrame.lookAt(pos, target + Vector3.new(0, 0, 4))
end

local function step(dt: number)
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	if override then
		local cf = override(dt)
		if cf then
			camera.CFrame = cf
			return
		end
	end
	local char = State.character()
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	if State.settings.camera == "lateral" and State.inMatch() then
		camera.CFrame = camera.CFrame:Lerp(sideCamera(root), math.min(1, dt * 4))
		return
	end

	-- Rotación manual (Q/E, stick derecho).
	local rot = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
		rot -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.E) then
		rot += 1
	end
	local pads = UserInputService:GetConnectedGamepads()
	if #pads > 0 then
		for _, inp in UserInputService:GetGamepadState(pads[1]) do
			if inp.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(inp.Position.X) > 0.2 then
				rot += inp.Position.X
			end
		end
	end
	yaw += rot * dt * 2.2

	local pos = root.Position
	local ball = ballPart()
	local carrying = char:GetAttribute("Carry") ~= nil and char:GetAttribute("Carry") ~= ""
	local focus = pos
	local sep = 0
	if ball and State.inMatch() then
		local d = ball.Position - pos
		sep = Vector3.new(d.X, 0, d.Z).Magnitude
		focus = pos:Lerp(ball.Position, math.clamp(Config.Camera.BallFramingWeight * math.min(1, sep / 40), 0, 0.5))
		-- Giro automático acotado (≤ 30°) para mantener el balón en el encuadre.
		local camYaw = yaw
		local fwd = Vector3.new(math.sin(camYaw), 0, math.cos(camYaw)) * -1
		local toBall = Vector3.new(d.X, 0, d.Z)
		if toBall.Magnitude > 4 then
			local ang = math.atan2(fwd:Cross(toBall.Unit).Y, fwd:Dot(toBall.Unit))
			local limit = math.rad(Config.Camera.MaxAutoRotateDeg)
			local desired = if math.abs(ang) > math.rad(35) then math.clamp(ang * 0.6, -limit, limit) else autoYaw * 0.98
			autoYaw += (desired - autoYaw) * math.min(1, dt * 1.5)
			autoYaw = math.clamp(autoYaw, -limit, limit)
		end
	else
		autoYaw *= 0.95
	end

	local dist = Config.Camera.Distance * zoom * (1 + math.clamp(sep / 90, 0, 0.6))
	if carrying then
		dist *= 1 + Config.Camera.CarryZoomOut
	end
	smoothDist += (dist - smoothDist) * math.min(1, dt * 3)
	smoothFocus = if smoothFocus then smoothFocus:Lerp(focus, math.min(1, dt * 6)) else focus
	local f = smoothFocus :: Vector3
	local totalYaw = yaw + autoYaw
	local back = Vector3.new(math.sin(totalYaw), 0, math.cos(totalYaw))
	local height = Config.Camera.Height * (smoothDist / Config.Camera.Distance)
	local camPos = f + back * smoothDist + Vector3.new(0, height, 0)
	local cf = CFrame.lookAt(camPos, f + Vector3.new(0, 2, 0))
	if shake > 0.01 then
		cf *= CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
		shake *= 0.86
	end
	camera.CFrame = cf
	camera.FieldOfView = Config.Camera.FOV
end

function CameraController.start()
	RunService:BindToRenderStep("TB_Camera", Enum.RenderPriority.Camera.Value + 1, step)
	UserInputService.InputChanged:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			zoom = math.clamp(zoom - input.Position.Z * 0.08, 0.7, 1.35)
		elseif touchRotate and input == touchRotate then
			yaw -= input.Delta.X * 0.008
		end
	end)
	UserInputService.TouchStarted:Connect(function(input, processed)
		if not processed and input.Position.X > camera.ViewportSize.X * 0.4 and not touchRotate then
			touchRotate = input
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == touchRotate then
			touchRotate = nil
		end
	end)
	-- Al entrar en un partido, mirar hacia la portería rival.
	State.player:GetAttributeChangedSignal("Team"):Connect(function()
		local team = State.player:GetAttribute("Team")
		if team == "A" or team == "B" then
			CameraController.faceTeam(team)
		end
	end)
end

return CameraController
