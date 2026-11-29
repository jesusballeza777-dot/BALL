--[[
	FeedbackDirector — qué siente el jugador en cada acción (Vol. III DOC 02 §2.21–2.24, prompt 22; US-53, US-54).

	El servidor envía `fx` con el evento de la tabla del §2.22 y el modelo implicado (Match/FeedbackRelay). Este
	director lo resuelve con Logic/FeedbackRules y los ajustes del jugador y dispara, a la vez:
	  · el sonido (AudioController), · el efecto V-xx (partículas con presupuesto por gama y alta legibilidad),
	  · la cámara (sacudida solo al implicado, alejamiento, micro-zoom), · la vibración VB-xx (mando o móvil) y
	  · el realce local del §2.21 (pulso del 5 % en 0,1 s sobre el cuerpo afectado).
	Nada de pausas globales: todo vive en la pantalla de quien lo recibe. «Reducir movimiento» quita la cámara
	que tiembla y el micro-zoom; la vibración tiene su propio ajuste (0–100 %, 60 % por defecto) [D-46].
]]

local HapticService = game:GetService("HapticService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local FeedbackDirector = {}

local State, Config, Rules, Audio, Camera, Ragdoll
local liveParticles = 0

-- Sonido de cada evento (§2.22) en la tabla CUES del AudioController (recursos provisionales).
local SOUND = {
	Agarre = "agarre",
	SoplidoSuave = "soltar",
	Soltar = "soltar",
	CrujidoVinilo = "vinilo",
	Placaje = "placaje",
	Fiuuu = "lanzar",
	ChoqueFuerte = "choqueFuerte",
	Pop = "levantarse",
	CargaCatapulta = "carga",
	Lanzamiento = "catapulta",
	Flump = "flump",
	Gol = "canonConfeti",
	Trapogol = "trapogol",
	Uuuh = "publico",
	Silbato = "silbato",
	SilbatoLargo = "silbatoLargo",
	BocinaOSilbido = "aviso",
	Campanilla = "aviso",
	FanfarriaCorta = "gol",
	Percusion = "aviso",
}

local function settings()
	return State.settings or {}
end

local function quality(): string
	local q = settings().calidad
	if q == "Baja" or (q == "Automatica" and UserInputService.TouchEnabled) then
		return "basica"
	end
	return "alta"
end

-- Pulsos de vibración en el mando (motores) o en el dispositivo si la plataforma lo permite [DEV verificar].
local function vibrate(pulses)
	if #pulses == 0 then
		return
	end
	local gamepad = Enum.UserInputType.Gamepad1
	local ok = pcall(function()
		return HapticService:IsVibrationSupported(gamepad)
	end)
	if not ok then
		return
	end
	for _, p in pulses do
		task.delay(p.t / 1000, function()
			pcall(function()
				HapticService:SetMotor(gamepad, Enum.VibrationMotor.Large, p.intensity)
				HapticService:SetMotor(gamepad, Enum.VibrationMotor.Small, p.intensity)
			end)
			task.delay(p.dur / 1000, function()
				pcall(function()
					HapticService:SetMotor(gamepad, Enum.VibrationMotor.Large, 0)
					HapticService:SetMotor(gamepad, Enum.VibrationMotor.Small, 0)
				end)
			end)
		end)
	end
end

-- Efecto de partículas sencillo (provisional: el arte final sustituye la textura) con presupuesto global.
local function burst(at: Vector3, id: string, count: number?, color: Color3?)
	local e = Config.Feedback.Effects[id]
	local n = count or 0
	if not e or n <= 0 then
		return
	end
	local budget = Config.Feedback.ParticleBudget
	if not e.info and liveParticles + n > budget then
		n = math.max(0, budget - liveParticles)
		if n <= 0 then
			return
		end
	end
	local dur = if type(e.duration) == "number" then e.duration else 0.6
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = at
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(dur * 0.6, dur)
	pe.Speed = NumberRange.new(6, 14)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.35, 0.05)
	pe.Color = ColorSequence.new(color or Config.UI.Brand.CremaHilo)
	pe.Parent = p
	p.Parent = Workspace
	pe:Emit(n)
	liveParticles += n
	task.delay(dur + 0.1, function()
		liveParticles = math.max(0, liveParticles - n)
		p:Destroy()
	end)
end

local EFFECT_COLOR = {
	["V-08"] = nil, -- color del equipo que marca (se resuelve abajo)
	["V-09"] = Color3.fromRGB(255, 205, 70),
	["V-10"] = Color3.fromRGB(150, 150, 150),
	["V-12"] = Color3.fromRGB(255, 255, 255),
}

function FeedbackDirector.handle(payload)
	if type(payload) ~= "table" or type(payload.e) ~= "string" then
		return
	end
	local me = State.character()
	local model: Model? = payload.a
	local other: Model? = payload.b
	local involved = me ~= nil and (model == me or other == me)
	local res = Rules.forEvent(payload.e, {
		reduceMotion = settings().reducirMovimiento == true,
		vibration = settings().vibracion,
		quality = quality(),
		legible = settings().altaLegibilidad == true,
		involved = involved,
	}, Config)
	if not res then
		return
	end
	local where = model and model.PrimaryPart and model.PrimaryPart.Position
	if res.sound and SOUND[res.sound] then
		Audio.play(SOUND[res.sound], where)
	end
	if res.fx and where then
		local color = EFFECT_COLOR[res.fx]
		if res.fx == "V-08" and model then
			local team = model:GetAttribute("Team")
			color = team and Config.Teams[team] and Config.Teams[team].color or nil
		end
		burst(where + Vector3.new(0, 2, 0), res.fx, res.particles, color)
	end
	if res.cam and involved then
		if res.cam.kind == "sacudida" then
			Camera.shake((res.cam.duration or 0.1) * 6)
		elseif res.cam.kind == "alejar" then
			Camera.pullback(res.cam.amount or 0.1)
		end
	end
	if res.microZoom and involved then
		Camera.microZoom()
	end
	if involved then
		vibrate(res.vib)
	end
	if res.pulse then
		-- El cuerpo afectado es el que recibe (placaje) o el propio (caída).
		local target = other or model
		if target then
			Ragdoll.pulse(target)
		end
	end
end

function FeedbackDirector.init(state, audio, camera, ragdoll)
	State = state
	Config = state.Config
	Rules = require(state.Shared.Logic.FeedbackRules)
	Audio = audio
	Camera = camera
	Ragdoll = ragdoll
	State.MatchEvent:Connect(function(kind, payload)
		if kind == "fx" then
			FeedbackDirector.handle(payload)
		end
	end)
end

return FeedbackDirector
