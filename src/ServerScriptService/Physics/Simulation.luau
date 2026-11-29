--[[
	Simulation — orden del paso de simulación del servidor (DOC 06 §6.2/§6.3).

	Orden por tick: propiedad → bots (intenciones) → cuerpo → manos → placajes → catapulta →
	cadena/muralla → partido (balón, reglas, reloj) → vestuario.
	Con la opción "SA" se intenta RunService:BindToSimulation (Server Authority); si no existe,
	se usa Heartbeat. Cada sistema se aísla: un error en uno no detiene a los demás.
]]

local RunService = game:GetService("RunService")

local Simulation = {}

local ctx
local lastWarn: { [string]: number } = {}
local dtSamples: { number } = {}

function Simulation.init(c)
	ctx = c
end

local function safe(name: string, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		local t = os.clock()
		if t - (lastWarn[name] or -99) > 5 then
			lastWarn[name] = t
			warn(string.format("[TRAPOBALL] %s falló: %s", name, tostring(err)))
		end
	end
end

function Simulation.stepOnce(dt: number)
	dt = math.min(dt, 0.1)
	table.insert(dtSamples, dt)
	if #dtSamples > 120 then
		table.remove(dtSamples, 1)
	end
	safe("Ownership", ctx.Ownership.step)
	safe("Bots", ctx.Bots.step, dt)
	safe("Body", ctx.Body.step, dt)
	safe("Grab", ctx.Grab.step, dt)
	safe("Tackle", ctx.Tackle.step, dt)
	safe("Catapult", ctx.Catapult.step, dt)
	safe("Chain", ctx.Chain.step, dt)
	safe("Techniques", ctx.Techniques.step, dt)
	safe("MatchService", ctx.MatchService.step, dt)
	safe("Lobby", ctx.Lobby.step, dt)
	safe("TrainingYard", ctx.TrainingYard.step, dt)
	safe("Tutorial", ctx.Tutorial.step, dt)
end

-- Heartbeat medio (para server_hb, DOC 08).
function Simulation.heartbeat(): number
	if #dtSamples == 0 then
		return 60
	end
	local sum = 0
	for _, d in dtSamples do
		sum += d
	end
	return 1 / (sum / #dtSamples)
end

function Simulation.start()
	if ctx.Config.Net.AuthorityOption == "SA" then
		local ok = pcall(function()
			(RunService :: any):BindToSimulation(Simulation.stepOnce)
		end)
		if ok then
			print("[TRAPOBALL] Simulación enlazada con BindToSimulation (Server Authority)")
			return
		end
		warn("[TRAPOBALL] BindToSimulation no disponible: se usa Heartbeat")
	end
	RunService.Heartbeat:Connect(Simulation.stepOnce)
end

return Simulation
