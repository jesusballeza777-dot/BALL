--[[
	Replay — repeticiones (DOC 06 §6.12, Vol. II; DOC 05 P-07).

	Cada cliente guarda los últimos 12 s a 30 Hz (Config.Replay) de su partido: CFrame de las 16 partes
	de cada Blandito y del balón. Al marcar se guarda una instantánea; la repetición del gol (4 s, se
	puede saltar) y la Jugada del partido (10 s) se reproducen con "fantasmas" anclados y una cámara
	cinematográfica. El servidor solo puntúa y marca la jugada (E-08 ReplayMarker); no se envía vídeo.
	En la Jugada del partido: «Guardar clip» y «Compartir» con CaptureService cuando esté disponible
	(analítica replay_viewed, capture_saved y capture_shared).
]]

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Replay = {}

local State, CameraController
local frames: { any } = {}
local highlights: { [number]: { any } } = {}
local RATE = 1 / 30
local KEEP = 12
local acc = 0
local playing = false
local cancelToken = 0
local PARTS = {
	"HumanoidRootPart",
	"LowerTorso",
	"UpperTorso",
	"Head",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}

function Replay.init(state, camera)
	State = state
	CameraController = camera
	RATE = 1 / state.Config.Replay.SampleHz
	KEEP = state.Config.Replay.BufferSeconds
end

-- Panel de la Jugada del partido: título y botones Guardar clip / Compartir.
local capturePanel: ScreenGui? = nil
local function captureButtons(highlightId: string?, score: number?)
	if capturePanel then
		capturePanel:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "TB_Jugada"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 24)
	title.Size = UDim2.fromOffset(460, 50)
	title.BackgroundColor3 = State.Config.UI.Brand.RojoTrapo
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 30
	title.Text = "🎬 " .. State.t("jugada_partido")
	Instance.new("UICorner").Parent = title
	title.Parent = gui
	local okCapture, CaptureService = pcall(function()
		return game:GetService("CaptureService")
	end)
	-- [Vol. III §14.3] Interruptor «Capturas y compartir»: los botones desaparecen.
	local live = game:GetService("ReplicatedStorage"):FindFirstChild("LiveConfig")
	if live and live:GetAttribute("Capturas") == false then
		okCapture = false
	end
	local function button(text: string, x: number, onClick)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(0.5, x, 1, -30)
		b.Size = UDim2.fromOffset(200, 52)
		b.BackgroundColor3 = State.Config.UI.Brand.Tinta
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.FredokaOne
		b.TextSize = 20
		b.Text = text
		Instance.new("UICorner").Parent = b
		b.Activated:Connect(onClick)
		b.Parent = gui
		return b
	end
	if okCapture and CaptureService then
		local lastCapture = nil
		button("💾 " .. State.t("guardar_clip"), -110, function()
			pcall(function()
				(CaptureService :: any):CaptureScreenshot(function(contentId)
					lastCapture = contentId
					pcall(function()
						(CaptureService :: any):PromptSaveCapturesToGallery({ contentId }, function() end)
					end)
				end)
			end)
			task.spawn(State.request, "captureEvent", "capture_saved", highlightId, score)
		end)
		button("📤 " .. State.t("compartir"), 110, function()
			pcall(function()
				if lastCapture then
					(CaptureService :: any):PromptShareCapture(lastCapture, "", function() end)
				else
					(CaptureService :: any):CaptureScreenshot(function(contentId)
						lastCapture = contentId
						pcall(function()
							(CaptureService :: any):PromptShareCapture(contentId, "", function() end)
						end)
					end)
				end
			end)
			task.spawn(State.request, "captureEvent", "capture_shared", highlightId, score)
		end)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	capturePanel = gui
	task.spawn(State.request, "captureEvent", "replay_viewed", highlightId, score)
end

-- Corta la repetición en curso (p. ej., si todos la saltaron y el servidor ya pasó al saque).
function Replay.stop()
	cancelToken += 1
end

local function ballPart(): BasePart?
	local folder = State.matchFolder()
	local ref = folder and folder:FindFirstChild("Ball")
	return ref and ref.Value
end

local function record()
	local folder = State.actorsFolder()
	local matchId = State.matchId()
	if not folder or matchId == "" then
		return
	end
	local frame = { t = Workspace:GetServerTimeNow(), actors = {}, ball = nil }
	for _, m in folder:GetChildren() do
		if m:GetAttribute("MatchId") == matchId then
			local id = m:GetAttribute("TB_ActorId")
			local parts = {}
			for _, name in PARTS do
				local p = m:FindFirstChild(name) :: BasePart?
				if p then
					parts[name] = p.CFrame
				end
			end
			frame.actors[id] = parts
		end
	end
	local b = ballPart()
	if b then
		frame.ball = b.CFrame
	end
	table.insert(frames, frame)
	while #frames > 0 and frame.t - frames[1].t > KEEP do
		table.remove(frames, 1)
	end
end

-- Guarda la jugada de un gol para la repetición final (10 s).
function Replay.snapshot(at: number)
	task.delay(1.0, function()
		local list = {}
		for _, f in frames do
			if f.t >= at - 10 and f.t <= at + 1 then
				table.insert(list, f)
			end
		end
		highlights[at] = list
	end)
end

local function makeGhost(model: Model, parent: Instance): Model?
	local wasArchivable = model.Archivable
	model.Archivable = true
	for _, d in model:GetDescendants() do
		d.Archivable = true
	end
	local ok, clone = pcall(function()
		return model:Clone()
	end)
	model.Archivable = wasArchivable
	if not ok or not clone then
		return nil
	end
	for _, d in clone:GetDescendants() do
		if
			d:IsA("Humanoid")
			or d:IsA("Motor6D")
			or d:IsA("Constraint")
			or d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("ObjectValue")
			or d:IsA("BillboardGui")
		then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.LocalTransparencyModifier = 0
		end
	end
	local hasVisual = clone:FindFirstChild("TB_Visual") ~= nil
	for _, name in PARTS do
		local p = clone:FindFirstChild(name) :: BasePart?
		if p then
			p.Anchored = true
			if hasVisual then
				p.Transparency = 1 -- la caja física no se ve: solo la tela
			end
		end
	end
	clone.Parent = parent
	return clone
end

local hidden: { BasePart } = {}
local function hideReal(on: boolean)
	if on then
		local folder = State.actorsFolder()
		if folder then
			for _, d in folder:GetDescendants() do
				if d:IsA("BasePart") and d.LocalTransparencyModifier < 1 then
					d.LocalTransparencyModifier = 1
					table.insert(hidden, d)
				end
			end
		end
		local b = ballPart()
		if b then
			b.LocalTransparencyModifier = 1
			table.insert(hidden, b)
		end
	else
		for _, p in hidden do
			if p.Parent then
				p.LocalTransparencyModifier = 0
			end
		end
		table.clear(hidden)
	end
end

local function sampleAt(list, t: number)
	if #list == 0 then
		return nil, nil, 0
	end
	for i = 1, #list - 1 do
		local a, b = list[i], list[i + 1]
		if t >= a.t and t <= b.t then
			local k = (t - a.t) / math.max(b.t - a.t, 1e-3)
			return a, b, k
		end
	end
	local last = list[#list]
	return last, last, 0
end

--[[
	Reproduce la jugada alrededor de `at` (tiempo de servidor) durante `length` segundos.
	Usa la instantánea de un gol si existe; si no, el búfer en curso.
]]
function Replay.play(at: number, length: number, onDone: (() -> ())?)
	if playing then
		return
	end
	local list = highlights[at]
	if not list then
		list = {}
		for _, f in frames do
			if f.t >= at - length and f.t <= at + 0.8 then
				table.insert(list, f)
			end
		end
	end
	if #list < 4 then
		if onDone then
			onDone()
		end
		return
	end
	playing = true
	local ghostsFolder = Instance.new("Folder")
	ghostsFolder.Name = "TB_ReplayGhosts"
	ghostsFolder.Parent = Workspace
	local ghosts = {}
	local folder = State.actorsFolder()
	if folder then
		for _, m in folder:GetChildren() do
			local id = m:GetAttribute("TB_ActorId")
			if id and list[1].actors[id] then
				ghosts[id] = makeGhost(m, ghostsFolder)
			end
		end
	end
	local realBall = ballPart()
	local ghostBall = realBall and realBall:Clone()
	if ghostBall then
		ghostBall.Anchored = true
		ghostBall.CanCollide = false
		ghostBall.CanQuery = false
		ghostBall.LocalTransparencyModifier = 0
		ghostBall.Parent = ghostsFolder
	end
	hideReal(true)

	local t0 = list[1].t
	local t1 = list[#list].t
	local duration = math.min(length, t1 - t0)
	local start = os.clock()
	local orbit = 0
	cancelToken += 1
	local myToken = cancelToken
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		CameraController.setOverride(nil)
		hideReal(false)
		ghostsFolder:Destroy()
		playing = false
		if onDone then
			onDone()
		end
	end
	CameraController.setOverride(function(dt)
		if cancelToken ~= myToken then
			task.defer(finish)
		end
		local elapsed = os.clock() - start
		-- Cámara lenta en el último segundo (la jugada).
		local slow = if elapsed > duration - 1.2 then 0.5 else 1
		local tt = t0 + math.min(elapsed * slow, duration)
		local a, b, k = sampleAt(list, tt)
		if a and b then
			for id, ghost in ghosts do
				local pa, pb = a.actors[id], b.actors[id]
				if ghost and pa and pb then
					for name, cf in pa do
						local part = ghost:FindFirstChild(name) :: BasePart?
						if part and pb[name] then
							part.CFrame = cf:Lerp(pb[name], k)
						end
					end
				end
			end
			if ghostBall and a.ball and b.ball then
				ghostBall.CFrame = a.ball:Lerp(b.ball, k)
			end
		end
		orbit += dt * 0.35
		local focus = if ghostBall then ghostBall.Position else Workspace.CurrentCamera.CFrame.Position
		local pos = focus + Vector3.new(math.cos(orbit) * 32, 16, math.sin(orbit) * 32)
		return CFrame.lookAt(pos, focus)
	end)
	task.delay(duration + 0.6, finish)
end

function Replay.isPlaying(): boolean
	return playing
end

function Replay.start()
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= RATE then
			acc = 0
			record()
		end
	end)
	State.MatchEvent:Connect(function(kind, payload)
		if kind == "goal" then
			Replay.snapshot(payload.t)
		elseif kind == "replay" then
			Replay.play(payload.at, payload.length)
		elseif kind == "results" then
			local h = payload.highlight
			if h then
				captureButtons(tostring(State.matchId()) .. "-final", h.score)
				Replay.play(h.t, payload.replay or State.Config.Match.PostMatchReplay, function()
					if capturePanel then
						capturePanel:Destroy()
						capturePanel = nil
					end
				end)
			end
		elseif kind == "state" then
			if payload.from == "Repeticion" and playing then
				Replay.stop() -- repetición saltada por todos (P-06)
			end
			if payload.to == "Lobby" then
				table.clear(frames)
				table.clear(highlights)
			end
		end
	end)
end

return Replay
