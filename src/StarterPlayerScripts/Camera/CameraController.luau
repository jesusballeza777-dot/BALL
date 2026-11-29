--[[
	CameraController — la cámara (DOC 05 §5.9, Vol. II).

	| Estado                     | Distancia          | Inclinación        | Comportamiento                                  |
	| Normal                     | 22                 | −35°               | detrás y encima; encuadre 30 % hacia el balón a < 40 studs |
	| Con balón                  | 25 (+15 %)         | −35°               | más campo visible hacia delante                  |
	| Apuntando (catapulta/pase) | 12, sobre el hombro| libre −10°…−45°    | sensibilidad −30 %                               |
	| Caído                      | 24                 | −40°               | sigue la raíz suavizada, nunca el giro del cuerpo|
	| Lanzado                    | 26                 | −30°               | sigue con retardo y se aleja para ver el aterrizaje |
	| Expulsado                  | banquillo          | —                  | vista lateral del campo                          |
	Reglas: nunca gira sola más de 30° sin entrada del jugador; los Blanditos que se interponen se vuelven
	semitransparentes solo en esta pantalla; se queda dentro del estadio (contra una pared, se acerca);
	vibración configurable 0–100 % (0 en alta legibilidad).
	Ajustes: sensibilidad, invertir eje Y, distancia (cerca/normal/lejos), seguimiento del balón y cámara
	lateral fija (vista de retransmisión). PC: ratón; móvil: arrastrar en la mitad derecha; mando: stick derecho.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraController = {}

local State, Config
local camera: Camera
local yaw = 0 -- giro elegido por el jugador (rad)
local pitch = math.rad(-35) -- inclinación al apuntar (rad)
local autoYaw = 0 -- giro automático acotado (rad)
local override: ((dt: number) -> CFrame?)? = nil
local smoothFocus: Vector3? = nil
local smoothDist = 22
local shake = 0
local touchRotate: InputObject? = nil
local aiming = false
local occluded: { BasePart } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

function CameraController.init(state)
	State = state
	Config = state.Config
	camera = Workspace.CurrentCamera
end

function CameraController.yaw(): number
	return yaw + autoYaw
end

-- Dirección «adelante» en el plano (para movimiento relativo a cámara y puntería).
function CameraController.flatLook(): Vector3
	local look = camera.CFrame.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

function CameraController.setOverride(fn: ((dt: number) -> CFrame?)?)
	override = fn
end

function CameraController.setAiming(v: boolean)
	aiming = v
	if v then
		pitch = math.rad(-30)
	end
end

--[[
	Ángulo de salida de la catapulta a partir de la inclinación de la cámara (DOC 02 §2.13): la cámara de
	apuntar va de −45° (mirando abajo) a −10° (mirando al horizonte); se proyecta sobre 25°–60°: mirar más
	arriba = arco más alto. [PROTO: correspondencia lineal]
]]
function CameraController.pitchDeg(): number
	local A = Config.Camera.States.Apuntando
	local p = math.deg(pitch)
	local f = math.clamp((p - A.pitchMin) / (A.pitchMax - A.pitchMin), 0, 1)
	return Config.Catapult.PitchMinDeg + f * (Config.Catapult.PitchMaxDeg - Config.Catapult.PitchMinDeg)
end

-- Vibración (golpes, goles). Se escala con el ajuste 0–100 % y es 0 en alta legibilidad.
function CameraController.shake(amount: number)
	local k = State.settings.vibracion
	if type(k) ~= "number" then
		k = Config.Camera.ShakeDefault
	end
	-- [Vol. III §5.15 / D-52] «Reducir movimiento» también reduce la vibración de cámara a 0.
	if State.settings.altaLegibilidad == true or State.settings.reducirMovimiento == true then
		k = 0
	end
	shake = math.max(shake, amount * k)
end

-- [Vol. III §2.21] Micro-zoom del 3 % durante 0,12 s y alejamiento breve (§2.22: abrazo 15 %, lanzar 10 %).
-- Solo cambian el encuadre de quien lo vive; nunca la simulación.
local zoomAt, pullAmount, pullAt = -1, 0, -1
function CameraController.microZoom()
	if State.settings.reducirMovimiento ~= true then
		zoomAt = os.clock()
	end
end
function CameraController.pullback(amount: number)
	if State.settings.reducirMovimiento ~= true then
		pullAmount, pullAt = amount, os.clock()
	end
end
local function fovMul(): number
	local FR = require(State.Shared.Logic.FeedbackRules)
	local m = if zoomAt >= 0 then FR.microZoom(os.clock() - zoomAt, false, Config) else 1
	if pullAt >= 0 then
		local e = os.clock() - pullAt
		if e < 0.6 then
			m *= 1 + pullAmount * math.sin(math.pi * e / 0.6)
		else
			pullAt = -1
		end
	end
	return m
end

-- Orienta la cámara hacia la portería rival al empezar un partido.
function CameraController.faceTeam(team: string)
	-- Tomate (A) ataca hacia +X; la cámara mira a lo largo de +X (yaw = −90°).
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

-- Estado de cámara según el cuerpo y las manos (§5.9).
local function cameraState(char: Model): string
	if aiming then
		return "Apuntando"
	end
	local st = char:GetAttribute("BodyState")
	if st == "Expulsado" then
		return "Expulsado"
	elseif st == "Caido" or st == "Arrastrado" or st == "Levantandose" then
		return "Caido"
	elseif st == "Lanzado" then
		return "Lanzado"
	end
	local carry = char:GetAttribute("HandLKind") == "Balon" or char:GetAttribute("HandRKind") == "Balon"
	return if carry then "ConBalon" else "Normal"
end

local function sensitivity(): number
	local s = State.settings.sensibilidadCamara
	return if type(s) == "number" then s else 1
end

-- Los Blanditos entre la cámara y el jugador se vuelven semitransparentes (solo en esta pantalla).
local function updateOccluders(camPos: Vector3, target: Vector3, char: Model)
	for _, p in occluded do
		if p.Parent then
			p.LocalTransparencyModifier = 0
		end
	end
	occluded = {}
	local actors = State.actorsFolder()
	if not actors then
		return
	end
	local include = {}
	for _, m in actors:GetChildren() do
		if m ~= char then
			table.insert(include, m)
		end
	end
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = include
	local dir = target - camPos
	local hit = Workspace:Raycast(camPos, dir, rayParams)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = Config.Camera.OccluderTransparency
					table.insert(occluded, d)
				end
			end
		end
	end
end

-- Se queda dentro del estadio: contra una pared, se acerca en vez de atravesarla.
local function clampToWalls(focus: Vector3, camPos: Vector3, char: Model): Vector3
	local folder = State.matchFolder()
	local arenaRef = folder and folder:FindFirstChild("Arena")
	local arena = arenaRef and arenaRef.Value
	if not arena then
		return camPos
	end
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { arena }
	local hit = Workspace:Raycast(focus, camPos - focus, rayParams)
	if
		hit
		and hit.Instance.Transparency < 0.9
		and not hit.Instance:GetAttribute("TB_Floor")
		and hit.Instance.CanCollide
	then
		return hit.Position - (camPos - focus).Unit * 1.5
	end
	local _ = char
	return camPos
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
	if not root or not char then
		return
	end
	local cs = cameraState(char)
	if (State.settings.camaraLateral == true and State.inMatch()) or cs == "Expulsado" then
		camera.CFrame = camera.CFrame:Lerp(sideCamera(root), math.min(1, dt * 4))
		return
	end

	-- Rotación del stick derecho (el ratón y el táctil se aplican en InputChanged).
	local pads = UserInputService:GetConnectedGamepads()
	if #pads > 0 then
		for _, inp in UserInputService:GetGamepadState(pads[1]) do
			if inp.KeyCode == Enum.KeyCode.Thumbstick2 then
				local k = sensitivity() * (if aiming then Config.Camera.States.Apuntando.sensitivity else 1)
				if math.abs(inp.Position.X) > 0.2 then
					yaw -= inp.Position.X * dt * 2.4 * k
				end
				if aiming and math.abs(inp.Position.Y) > 0.2 then
					local inv = if State.settings.invertirY == true then -1 else 1
					pitch += inp.Position.Y * dt * 1.6 * k * inv
				end
			end
		end
	end

	local S = Config.Camera.States[cs]
	local preset = Config.Camera.DistancePresets[State.settings.distanciaCamara or "Normal"] or 1
	local pos = root.Position
	local ball = ballPart()
	local focus = pos
	local follow = State.settings.seguirBalon ~= false
	if ball and State.inMatch() and cs ~= "Apuntando" then
		local d = ball.Position - pos
		local sep = Vector3.new(d.X, 0, d.Z).Magnitude
		if follow and sep < Config.Camera.BallFramingRange then
			focus = pos:Lerp(ball.Position, Config.Camera.BallFramingShift) -- encuadre 30 % hacia el balón
		end
		-- Giro automático acotado (≤ 30°) para mantener el balón en el encuadre.
		if follow then
			local fwd = Vector3.new(math.sin(yaw), 0, math.cos(yaw)) * -1
			local toBall = Vector3.new(d.X, 0, d.Z)
			if toBall.Magnitude > 4 then
				local ang = math.atan2(fwd:Cross(toBall.Unit).Y, fwd:Dot(toBall.Unit))
				local limit = math.rad(Config.Camera.MaxAutoRotateDeg)
				local desired = if math.abs(ang) > math.rad(35)
					then math.clamp(ang * 0.6, -limit, limit)
					else autoYaw * 0.98
				autoYaw += (desired - autoYaw) * math.min(1, dt * 1.5)
				autoYaw = math.clamp(autoYaw, -limit, limit)
			end
		end
	else
		autoYaw *= 0.95
	end

	local dist = (S.distance or 22) * preset
	local pitchDeg = S.pitch or -35
	if cs == "Apuntando" then
		local A = Config.Camera.States.Apuntando
		pitch = math.clamp(pitch, math.rad(A.pitchMin), math.rad(A.pitchMax))
		pitchDeg = math.deg(pitch)
	end
	-- Lanzado: sigue con retardo; Caído: posición suavizada de la raíz, nunca su giro.
	local followRate = if cs == "Lanzado" then 1 / (S.lag or 0.35) elseif cs == "Caido" then 3 else 6
	smoothDist += (dist - smoothDist) * math.min(1, dt * 3)
	smoothFocus = if smoothFocus then smoothFocus:Lerp(focus, math.min(1, dt * followRate)) else focus
	local f = smoothFocus :: Vector3
	local totalYaw = yaw + autoYaw
	local back = Vector3.new(math.sin(totalYaw), 0, math.cos(totalYaw))
	local p = math.rad(-pitchDeg)
	local camPos = f + back * (smoothDist * math.cos(p)) + Vector3.new(0, smoothDist * math.sin(p), 0)
	local lookAt = f + Vector3.new(0, 2, 0)
	if cs == "Apuntando" then
		-- Sobre el hombro, mirando en la dirección del giro con la inclinación elegida.
		local right = Vector3.new(-back.Z, 0, back.X)
		camPos += right * Config.Camera.States.Apuntando.shoulder + Vector3.new(0, 2, 0)
		local pr = math.rad(pitchDeg)
		local dir = Vector3.new(-back.X * math.cos(pr), math.sin(pr), -back.Z * math.cos(pr))
		lookAt = camPos + dir * 50
	end
	camPos = clampToWalls(f + Vector3.new(0, 2, 0), camPos, char)
	local cf = CFrame.lookAt(camPos, lookAt)
	if shake > 0.01 then
		cf *= CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
		shake *= 0.86
	end
	camera.CFrame = cf
	camera.FieldOfView = Config.Camera.FOV * fovMul()
	updateOccluders(camPos, root.Position, char)
end

function CameraController.start()
	RunService:BindToRenderStep("TB_Camera", Enum.RenderPriority.Camera.Value + 1, step)
	UserInputService.InputChanged:Connect(function(input, processed)
		local k = sensitivity() * (if aiming then Config.Camera.States.Apuntando.sensitivity else 1)
		local inv = if State.settings.invertirY == true then -1 else 1
		if
			input.UserInputType == Enum.UserInputType.MouseMovement
			and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
		then
			yaw -= input.Delta.X * 0.006 * k
			if aiming then
				pitch -= input.Delta.Y * 0.005 * k * inv
			end
		elseif touchRotate and input == touchRotate then
			yaw -= input.Delta.X * 0.008 * k
			if aiming then
				pitch -= input.Delta.Y * 0.006 * k * inv
			end
		end
		local _ = processed
	end)
	UserInputService.TouchStarted:Connect(function(input, processed)
		-- Arrastrar en la mitad derecha mueve la cámara (§5.8).
		if not processed and input.Position.X > camera.ViewportSize.X * 0.5 and not touchRotate then
			touchRotate = input
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == touchRotate then
			touchRotate = nil
		end
	end)
	-- PC: el ratón mueve la cámara (cursor bloqueado en el centro mientras no hay menús abiertos).
	RunService.RenderStepped:Connect(function()
		if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
			local want = if State.uiOpen and State.uiOpen()
				then Enum.MouseBehavior.Default
				else Enum.MouseBehavior.LockCenter
			if UserInputService.MouseBehavior ~= want then
				UserInputService.MouseBehavior = want
			end
		end
	end)
	-- Al entrar en un partido, mirar hacia la portería rival.
	State.player:GetAttributeChangedSignal("Team"):Connect(function()
		local team = State.player:GetAttribute("Team")
		if team == "A" or team == "B" then
			CameraController.faceTeam(team)
		end
	end)
	local _ = Players
end

return CameraController
