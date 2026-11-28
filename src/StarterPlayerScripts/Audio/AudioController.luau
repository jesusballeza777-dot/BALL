--[[
	AudioController — sonido (DOC 05 Audio; DOC 05 accesibilidad "señales sonoras").

	· «Flump» de tela, vinilo hinchable y silbato de juguete.
	· Gol con cañón de confeti y música surf-pop.
	· Un máximo de 6 impactos simultáneos.
	Los identificadores apuntan a sonidos incluidos en el cliente de Roblox como provisionales;
	el paso 14 «Arte» los sustituye por audio propio cambiando solo la tabla CUES.
]]

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local AudioController = {}

local State, Config
local activeImpacts = 0
local group: SoundGroup

local CUES = {
	silbato = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.7, pitch = 1.6 },
	silbatoLargo = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.8, pitch = 1.3 },
	flump = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.9, pitch = 0.7, impact = true },
	vinilo = { id = "rbxasset://sounds/action_jump.mp3", volume = 0.6, pitch = 0.6, impact = true },
	agarre = { id = "rbxasset://sounds/snap.wav", volume = 0.4, pitch = 1.2 },
	lanzar = { id = "rbxasset://sounds/swoosh.wav", volume = 0.5, pitch = 1.0 },
	placaje = { id = "rbxasset://sounds/hit.wav", volume = 0.7, pitch = 0.8, impact = true },
	catapulta = { id = "rbxasset://sounds/swoosh.wav", volume = 0.8, pitch = 0.6 },
	gol = { id = "rbxasset://sounds/victory.wav", volume = 0.8, pitch = 1.0 },
	canonConfeti = { id = "rbxasset://sounds/collide.wav", volume = 0.9, pitch = 0.5 },
	ola = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.8, pitch = 0.8 },
	canonAire = { id = "rbxasset://sounds/swoosh.wav", volume = 1.0, pitch = 0.4 },
	aviso = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5, pitch = 1.0 },
	clic = { id = "rbxasset://sounds/button.wav", volume = 0.4, pitch = 1.0 },
	charla = { id = "rbxasset://sounds/clickfast.wav", volume = 0.35, pitch = 1.4 },
	levantarse = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.5, pitch = 1.1 },
	-- Música surf-pop: añadir un asset propio (0 = sin música).
	musicaGol = { id = "", volume = 0.6, pitch = 1.0 },
}
AudioController.Cues = CUES

function AudioController.init(state)
	State = state
	Config = state.Config
	group = Instance.new("SoundGroup")
	group.Name = "TB_Sonido"
	group.Parent = SoundService
end

local function volumeScale(): number
	return State.settings.volume or 0.8
end

-- Reproduce una señal. `at` = parte o posición para sonido 3D (nil = 2D).
function AudioController.play(cue: string, at: any?, pitchMul: number?)
	local def = CUES[cue]
	if not def or def.id == "" then
		return
	end
	if def.impact then
		if activeImpacts >= Config.Audio.MaxSimultaneousImpacts then
			return -- DOC 05: máximo 6 impactos simultáneos
		end
		activeImpacts += 1
	end
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Volume = def.volume * volumeScale()
	s.PlaybackSpeed = def.pitch * (pitchMul or 1) * (0.95 + math.random() * 0.1)
	s.SoundGroup = group
	s.RollOffMaxDistance = 220
	local holder: Instance = SoundService
	local tmp: BasePart? = nil
	if typeof(at) == "Instance" and at:IsA("BasePart") then
		holder = at
	elseif typeof(at) == "Vector3" then
		tmp = Instance.new("Part")
		tmp.Anchored = true
		tmp.CanCollide = false
		tmp.CanQuery = false
		tmp.CanTouch = false
		tmp.Transparency = 1
		tmp.Size = Vector3.one * 0.2
		tmp.Position = at
		tmp.Parent = Workspace
		holder = tmp
	end
	s.Parent = holder
	s:Play()
	task.delay(4, function()
		s:Destroy()
		if tmp then
			tmp:Destroy()
		end
		if def.impact then
			activeImpacts -= 1
		end
	end)
end

-- Señal sonora de accesibilidad (se puede desactivar en Ajustes).
function AudioController.cue(cue: string, at: any?)
	if State.settings.audioCues == false then
		return
	end
	AudioController.play(cue, at)
end

-- Voz de Don Relleno (TTS grave con subtítulos, DOC 03). Si el motor no ofrece TTS, solo subtítulos.
function AudioController.speak(text: string)
	task.spawn(function()
		pcall(function()
			local tts = Instance.new("AudioTextToSpeech" :: any)
			;(tts :: any).Text = text
			;(tts :: any).Pitch = 0.75
			;(tts :: any).Speed = 0.95
			local out = Instance.new("AudioDeviceOutput" :: any)
			local wire = Instance.new("Wire" :: any)
			;(wire :: any).SourceInstance = tts
			;(wire :: any).TargetInstance = out
			tts.Parent = SoundService
			out.Parent = SoundService
			wire.Parent = SoundService
			;(tts :: any):LoadAsync()
			;(tts :: any):Play()
			task.delay(8, function()
				tts:Destroy()
				out:Destroy()
				wire:Destroy()
			end)
		end)
	end)
end

local function modelPart(id: number?, name: string): BasePart?
	local m = id and State.actorModel(id)
	return m and m:FindFirstChild(name) :: BasePart?
end

function AudioController.start()
	State.MatchEvent:Connect(function(kind, payload)
		if kind == "kickoff" then
			task.delay(payload.countdown or 2, function()
				AudioController.play("silbato")
			end)
		elseif kind == "foul" then
			AudioController.play("silbato")
		elseif kind == "goal" then
			local folder = State.matchFolder()
			local ref = folder and folder:FindFirstChild("Ball")
			AudioController.play("canonConfeti", ref and ref.Value)
			AudioController.play("gol")
			AudioController.play("musicaGol")
		elseif kind == "final" then
			AudioController.play("silbatoLargo")
		elseif kind == "fall" then
			AudioController.play("flump", modelPart(payload.id, "UpperTorso"))
		elseif kind == "tackle" then
			AudioController.play("placaje", modelPart(payload.target, "UpperTorso"))
		elseif kind == "matBounce" then
			AudioController.play("vinilo", modelPart(payload.id, "HumanoidRootPart"), 1.3)
		elseif kind == "hazardWarn" or kind == "technique" or kind == "notice" or kind == "goldenMinute" then
			AudioController.cue("aviso")
		elseif kind == "hazard" then
			AudioController.play(if payload.kind == "ola" then "ola" else "canonAire")
		elseif kind == "comment" then
			AudioController.play("charla")
		end
	end)
	State.Notify:Connect(function(kind)
		if kind == "newItem" or kind == "techniqueTier" or kind == "clubInvite" or kind == "partyInvite" then
			AudioController.cue("aviso")
		end
	end)

	-- Botes del balón (vinilo hinchable) y pérdida/recuperación del balón (señal sonora).
	local lastVy = 0
	local lastHolder = 0
	RunService.Heartbeat:Connect(function()
		local folder = State.matchFolder()
		local ref = folder and folder:FindFirstChild("Ball")
		local ball = ref and ref.Value :: BasePart?
		if not ball then
			return
		end
		local vy = ball.AssemblyLinearVelocity.Y
		if lastVy < -12 and vy > 2 then
			AudioController.play("vinilo", ball, math.clamp(-lastVy / 40, 0.6, 1.4))
		end
		lastVy = vy
		local holder = ball:GetAttribute("Holder") or 0
		if holder ~= lastHolder then
			if holder ~= 0 then
				AudioController.play("agarre", ball)
			end
			local mine = State.character() and State.character():GetAttribute("TB_ActorId")
			if lastHolder == mine and holder ~= mine then
				AudioController.cue("aviso") -- has perdido el balón
			end
			lastHolder = holder
		end
	end)
end

return AudioController
