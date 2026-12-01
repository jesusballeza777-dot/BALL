--[[
	AudioController — sonido (DOC 05 §5.11–5.12, Vol. II).

	· Buses: Música, Voces, Juego, Público e Interfaz, cada uno con su volumen base en dB (Config.Audio.Buses).
	· La música baja 6 dB cuando habla alguien (calcetines o Don Relleno).
	· El público sube 6 dB en los goles y durante la Recta final (E-08: música, cámara y comentaristas).
	· Biblioteca S-01..S-15: cada señal tiene prioridad y un máximo simultáneo; si se llena, la nueva de
	  menor o igual prioridad se descarta y el silbato, el gol y el Trapogol nunca se pierden.
	· Gestos: cada uno tiene su sonido (§4.16).
	· Voces: texto a voz pregenerado donde el idioma exista; si no, «calcetinés» (balbuceo con el tono del
	  personaje) bajo los subtítulos (E-14 / D-22). Ajustes: Música, Efectos y Señales sonoras (§5.10).
	Los identificadores apuntan a sonidos incluidos en el cliente de Roblox como provisionales; el paso de
	arte los sustituye cambiando solo la tabla CUES.
]]

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local AudioController = {}

local State, Config
local buses: { [string]: SoundGroup } = {}
local playing: { [string]: { Sound } } = {} -- por entrada de la biblioteca
local groupCount: { [string]: number } = {}
local voiceUntil = 0
local crowdUntil = 0

-- Señal → { sonido, entrada de la biblioteca (S-xx), bus }.
local CUES = {
	pasos = {
		id = "rbxasset://sounds/action_footsteps_plastic.mp3",
		volume = 0.25,
		pitch = 1.2,
		lib = "Pasos",
		bus = "Juego",
	},
	flump = {
		id = "rbxasset://sounds/action_jump_land.mp3",
		volume = 0.9,
		pitch = 0.7,
		lib = "ChoqueLeve",
		bus = "Juego",
	},
	choqueFuerte = {
		id = "rbxasset://sounds/action_jump_land.mp3",
		volume = 1.0,
		pitch = 0.5,
		lib = "ChoqueFuerte",
		bus = "Juego",
	},
	agarre = { id = "rbxasset://sounds/snap.wav", volume = 0.4, pitch = 1.2, lib = "Agarre", bus = "Juego" },
	soltar = { id = "rbxasset://sounds/snap.wav", volume = 0.3, pitch = 0.8, lib = "Soltar", bus = "Juego" },
	vinilo = { id = "rbxasset://sounds/action_jump.mp3", volume = 0.6, pitch = 0.6, lib = "Bote", bus = "Juego" },
	carga = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.35,
		pitch = 2.2,
		lib = "CargaCatapulta",
		bus = "Juego",
	}, -- el «ñiiic»
	catapulta = { id = "rbxasset://sounds/swoosh.wav", volume = 0.8, pitch = 0.6, lib = "Lanzamiento", bus = "Juego" },
	lanzar = { id = "rbxasset://sounds/swoosh.wav", volume = 0.5, pitch = 1.0, lib = "Lanzamiento", bus = "Juego" },
	placaje = { id = "rbxasset://sounds/hit.wav", volume = 0.7, pitch = 0.8, lib = "Placaje", bus = "Juego" },
	silbato = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.7,
		pitch = 1.6,
		lib = "Silbato",
		bus = "Juego",
	},
	silbatoLargo = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.8,
		pitch = 1.3,
		lib = "Silbato",
		bus = "Juego",
	},
	gol = { id = "rbxasset://sounds/victory.wav", volume = 0.8, pitch = 1.0, lib = "Gol", bus = "Juego" },
	trapogol = { id = "rbxasset://sounds/victory.wav", volume = 0.9, pitch = 1.15, lib = "Trapogol", bus = "Juego" },
	canonConfeti = { id = "rbxasset://sounds/collide.wav", volume = 0.9, pitch = 0.5, lib = "Gol", bus = "Juego" },
	ola = { id = "rbxasset://sounds/impact_water.mp3", volume = 0.8, pitch = 0.8, lib = "Estadio", bus = "Juego" },
	canonAire = { id = "rbxasset://sounds/swoosh.wav", volume = 1.0, pitch = 0.4, lib = "Estadio", bus = "Juego" },
	publico = {
		id = "rbxasset://sounds/bass.wav",
		volume = 0.25,
		pitch = 0.5,
		lib = "Publico",
		bus = "Publico",
		looped = true,
	},
	aviso = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.5,
		pitch = 1.0,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	clic = { id = "rbxasset://sounds/button.wav", volume = 0.4, pitch = 1.0, lib = "Interfaz", bus = "Interfaz" },
	charla = { id = "rbxasset://sounds/clickfast.wav", volume = 0.35, pitch = 1.4, lib = "Interfaz", bus = "Voces" }, -- calcetinés
	levantarse = { id = "rbxasset://sounds/action_get_up.mp3", volume = 0.5, pitch = 1.1, lib = "Pasos", bus = "Juego" },
	-- Gestos (§4.16): Boing, Cascabel, Silbido corto, «¡Eh!», Pitido alegre, «Ups», «Hola», Trompetilla.
	Gesto_Lanzame = {
		id = "rbxasset://sounds/action_jump.mp3",
		volume = 0.5,
		pitch = 1.6,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Cadena = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.4,
		pitch = 2.6,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Atras = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.45,
		pitch = 1.8,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Aqui = {
		id = "rbxasset://sounds/clickfast.wav",
		volume = 0.5,
		pitch = 1.0,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Bien = {
		id = "rbxasset://sounds/electronicpingshort.wav",
		volume = 0.45,
		pitch = 2.0,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Perdon = {
		id = "rbxasset://sounds/clickfast.wav",
		volume = 0.45,
		pitch = 0.7,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Saludo = {
		id = "rbxasset://sounds/clickfast.wav",
		volume = 0.45,
		pitch = 1.3,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	Gesto_Celebrar = {
		id = "rbxasset://sounds/victory.wav",
		volume = 0.35,
		pitch = 1.5,
		lib = "Interfaz",
		bus = "Interfaz",
	},
	-- Música surf-pop: añadir un asset propio ("" = sin música).
	musicaGol = { id = "", volume = 0.6, pitch = 1.0, lib = "Publico", bus = "Musica" },
	musicaRecta = { id = "", volume = 0.6, pitch = 1.08, lib = "Publico", bus = "Musica" },
}
AudioController.Cues = CUES

-- Tono de cada voz (DOC 03 §3.6: Rayas aguda y rápida; Rombo grave y lenta; Don Relleno grave).
local VOICE = {
	Rayas = { pitch = 1.35, speed = 1.15 },
	Rombo = { pitch = 0.8, speed = 0.9 },
	Don = { pitch = 0.75, speed = 0.95 },
}

local function dbToGain(db: number): number
	return 10 ^ (db / 20)
end

function AudioController.init(state)
	State = state
	Config = state.Config
	for name in Config.Audio.Buses do
		local g = Instance.new("SoundGroup")
		g.Name = "TB_" .. name
		g.Parent = SoundService
		buses[name] = g
	end
end

-- Volumen de cada bus = base (dB) × ajuste del jugador; la música se atenúa al hablar y el público sube.
local function updateBuses()
	local s = State.settings
	local t = os.clock()
	for name, g in buses do
		local db = Config.Audio.Buses[name]
		if name == "Musica" and t < voiceUntil then
			db -= Config.Audio.MusicDuckOnVoice
		end
		if name == "Publico" then
			local folder = State.matchFolder()
			if t < crowdUntil or (folder and folder:GetAttribute("RectaFinal")) then
				db += Config.Audio.CrowdBoost
			end
		end
		local user = if name == "Musica" then (s.musica or 1) elseif name == "Voces" then 1 else (s.efectos or 1)
		g.Volume = dbToGain(db) * user
	end
end

-- ¿Cabe otra instancia de esta entrada de la biblioteca? (prioridad y máximo simultáneo)
local function admit(def): boolean
	local lib = Config.Audio.Library[def.lib]
	if not lib then
		return true
	end
	local list = playing[def.lib] or {}
	playing[def.lib] = list
	for i = #list, 1, -1 do
		if not list[i].Parent or not list[i].IsPlaying then
			table.remove(list, i)
		end
	end
	if lib.group and (groupCount[lib.group] or 0) >= Config.Audio.MaxSimultaneousImpacts then
		return lib.neverDrop == true
	end
	if #list >= lib.max then
		if lib.neverDrop then
			local oldest = table.remove(list, 1)
			if oldest then
				oldest:Stop()
			end
			return true
		end
		return false
	end
	return true
end

-- Reproduce una señal. `at` = parte o posición para sonido 3D (nil = 2D).
function AudioController.play(cue: string, at: any?, pitchMul: number?)
	local def = CUES[cue]
	if not def or def.id == "" or not State then
		return
	end
	if not admit(def) then
		return
	end
	local lib = Config.Audio.Library[def.lib]
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Volume = def.volume
	s.Looped = def.looped == true
	s.PlaybackSpeed = def.pitch * (pitchMul or 1) * (0.95 + math.random() * 0.1)
	s.SoundGroup = buses[def.bus] or buses.Juego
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
	table.insert(playing[def.lib] or {}, s)
	if lib and lib.group then
		groupCount[lib.group] = (groupCount[lib.group] or 0) + 1
	end
	if not def.looped then
		task.delay(4, function()
			s:Destroy()
			if tmp then
				tmp:Destroy()
			end
			if lib and lib.group then
				groupCount[lib.group] = math.max(0, (groupCount[lib.group] or 1) - 1)
			end
		end)
	end
	return s
end

-- Señal sonora de accesibilidad («Señales sonoras», §5.10).
function AudioController.cue(cue: string, at: any?)
	if State.settings.senalesSonoras == false then
		return
	end
	AudioController.play(cue, at)
end

-- «Calcetinés»: balbuceo con el tono del personaje, una sílaba por cada ~4 letras.
local function babble(text: string, speaker: string)
	local v = VOICE[speaker] or VOICE.Rayas
	local n = math.clamp(math.floor(#text / 4), 3, 14)
	task.spawn(function()
		for _ = 1, n do
			AudioController.play("charla", nil, v.pitch * (0.9 + math.random() * 0.25))
			task.wait(0.11 / v.speed)
		end
	end)
end

-- Voz (texto a voz si el idioma existe en la API; si no, calcetinés). Siempre con subtítulos.
function AudioController.speak(text: string, speaker: string?)
	local who = speaker or "Don"
	voiceUntil = os.clock() + math.max(1.5, #text / 14)
	-- [Vol. III §14.3] Interruptor «Voces de comentaristas»: solo subtítulos.
	local live = game:GetService("ReplicatedStorage"):FindFirstChild("LiveConfig")
	if live and live:GetAttribute("VocesComentaristas") == false then
		return
	end
	if not Config.Commentary.VoiceLanguages[State.lang] then
		babble(text, who)
		return
	end
	local v = VOICE[who] or VOICE.Don
	task.spawn(function()
		local ok = pcall(function()
			local tts = Instance.new("AudioTextToSpeech" :: any);
			(tts :: any).Text = text;
			(tts :: any).Pitch = v.pitch;
			(tts :: any).Speed = v.speed
			local out = Instance.new("AudioDeviceOutput" :: any)
			local wire = Instance.new("Wire" :: any);
			(wire :: any).SourceInstance = tts;
			(wire :: any).TargetInstance = out
			tts.Parent = SoundService
			out.Parent = SoundService
			wire.Parent = SoundService;
			(tts :: any):LoadAsync();
			(tts :: any):Play()
			task.delay(8, function()
				tts:Destroy()
				out:Destroy()
				wire:Destroy()
			end)
		end)
		if not ok then
			babble(text, who)
		end
	end)
end

local function modelPart(id: number?, name: string): BasePart?
	local m = id and State.actorModel(id)
	return m and (m:FindFirstChild(name) or m:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

local crowd: Sound? = nil
local function ensureCrowd(on: boolean)
	if on and not crowd then
		crowd = AudioController.play("publico")
	elseif not on and crowd then
		crowd:Destroy()
		crowd = nil
	end
end

function AudioController.start()
	State.MatchEvent:Connect(function(kind, payload)
		payload = payload or {}
		if kind == "kickoff" then
			task.delay(payload.countdown or 2, function()
				AudioController.play("silbato")
			end)
		elseif kind == "foul" then
			AudioController.play("silbato")
		elseif kind == "goal" then
			local folder = State.matchFolder()
			local ref = folder and folder:FindFirstChild("Ball")
			AudioController.play("canonConfeti", ref and (ref :: ObjectValue).Value)
			AudioController.play(if payload.trapogol then "trapogol" else "gol")
			AudioController.play("musicaGol")
			crowdUntil = os.clock() + 5
		elseif kind == "rectaFinal" then
			AudioController.play("musicaRecta")
		elseif kind == "final" then
			AudioController.play("silbatoLargo")
		elseif kind == "fall" then
			AudioController.play(if payload.hard then "choqueFuerte" else "flump", modelPart(payload.id, "UpperTorso"))
		elseif kind == "tackle" then
			AudioController.play("placaje", modelPart(payload.target, "UpperTorso"))
		elseif kind == "matBounce" then
			AudioController.play("vinilo", modelPart(payload.id, "HumanoidRootPart"), 1.3)
		elseif
			kind == "hazardWarn"
			or kind == "technique"
			or kind == "notice"
			or kind == "rectaFinal"
			or kind == "markBall"
		then
			AudioController.cue("aviso")
		elseif kind == "hazard" then
			AudioController.play(if payload.kind == "Ola" then "ola" else "canonAire")
		elseif kind == "presentation" then
			ensureCrowd(true)
		elseif kind == "results" then
			ensureCrowd(false)
		end
	end)
	State.Notify:Connect(function(kind)
		if kind == "newItem" or kind == "techniqueTier" or kind == "clubInvite" or kind == "partyInvite" then
			AudioController.cue("aviso")
		end
	end)

	-- Gestos de los demás: su sonido en 3D (los propios suenan al elegirlos en la rueda).
	local watched: { [Model]: boolean } = {}
	task.spawn(function()
		while true do
			local folder = State.actorsFolder()
			for _, m in (folder and folder:GetChildren() or {}) do
				if m:IsA("Model") and not watched[m] then
					watched[m] = true
					m:GetAttributeChangedSignal("GestureAt"):Connect(function()
						local g = m:GetAttribute("Gesture")
						if g and m ~= State.character() then
							AudioController.play("Gesto_" .. g, m:FindFirstChild("Head"))
						end
					end)
					m:GetAttributeChangedSignal("CatapultStart"):Connect(function()
						if m:GetAttribute("CatapultStart") then
							AudioController.play("carga", m:FindFirstChild("HumanoidRootPart"))
						end
					end)
					m.AncestryChanged:Connect(function()
						if not m.Parent then
							watched[m] = nil
						end
					end)
				end
			end
			task.wait(1)
		end
	end)

	-- Botes del balón (vinilo hinchable) y pérdida/recuperación del balón (señal sonora).
	local lastVy = 0
	local lastHolder = 0
	RunService.Heartbeat:Connect(function()
		updateBuses()
		if not State.inMatch() then
			ensureCrowd(false)
		end
		local folder = State.matchFolder()
		local ref = folder and folder:FindFirstChild("Ball")
		local ball = ref and (ref :: ObjectValue).Value :: BasePart?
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
			else
				AudioController.play("soltar", ball)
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
