--[[
	Alerts — señales de salud del servidor y sus umbrales (Vol. III DOC 14 §14.4, prompt 23; US-60).

	Cada 60 s reúne las métricas que este servidor puede medir y las evalúa con Logic/AlertRules:
	  · compras: errores / intentos de ProcessReceipt (SEV1 > 0,5 % en 15 min);
	  · datos: errores / escrituras del perfil (SEV1 > 1 % en 10 min);
	  · latido: Simulation.heartbeat (SEV2 < 55 durante 5 min);
	  · correcciones visibles por minuto (SEV2 > 3 de media en 10 min).
	Las disparadas se envían a la analítica (`alert`) y al registro del servidor. Las que dependen de datos de
	toda la experiencia (denuncias, espera mediana, errores de cliente, D1) se calculan en el panel de analítica
	con los mismos umbrales: ver docs/ALERTAS.md.
]]

local Alerts = {}

local ctx, Config, AlertRules
local events: { [string]: { { t: number, err: boolean } } } = {}
local beats: { { t: number, v: number } } = {}
local corrections: { number } = {}

local function now(): number
	return os.clock()
end

-- Cuenta un intento (y si fue error) de una métrica de tipo ratio: "compras" o "datos".
function Alerts.count(id: string, isError: boolean)
	events[id] = events[id] or {}
	table.insert(events[id], { t = now(), err = isError })
end

local function windowOf(id: string): number
	for _, a in Config.LiveOps.Alerts do
		if a.id == id then
			return a.window
		end
	end
	return 600
end

local function ratioSample(id: string)
	local list = events[id] or {}
	local w = windowOf(id)
	local t = now()
	local keep, errs = {}, 0
	for _, e in list do
		if t - e.t <= w then
			table.insert(keep, e)
			if e.err then
				errs += 1
			end
		end
	end
	events[id] = keep
	return { errors = errs, attempts = #keep }
end

function Alerts.sample()
	local t = now()
	-- Latido medio de la ventana.
	table.insert(beats, { t = t, v = ctx.Simulation.heartbeat() })
	local w = windowOf("latido")
	local sum, n = 0, 0
	local keep = {}
	for _, b in beats do
		if t - b.t <= w then
			table.insert(keep, b)
			sum += b.v
			n += 1
		end
	end
	beats = keep
	-- Correcciones por minuto en su ventana.
	local cw = windowOf("correcciones")
	local kc = {}
	for _, ct in corrections do
		if t - ct <= cw then
			table.insert(kc, ct)
		end
	end
	corrections = kc
	return {
		compras = ratioSample("compras"),
		datos = ratioSample("datos"),
		latido = { value = if n >= 5 then sum / n else nil },
		correcciones = { value = #kc / (cw / 60) },
	}
end

function Alerts.check()
	local fired = AlertRules.evaluate(Alerts.sample(), Config)
	for _, a in fired do
		warn(string.format("[TRAPOBALL][%s] %s", a.level, a.signal))
		ctx.Telemetry.event(nil, "alert", { id = a.id, level = a.level })
	end
	return fired
end

function Alerts.init(c)
	ctx = c
	Config = c.Config
	AlertRules = require(c.Shared.Logic.AlertRules)
	c.Bus.on("Correction", function()
		table.insert(corrections, now())
	end)
end

function Alerts.start()
	task.spawn(function()
		while true do
			task.wait(60)
			pcall(Alerts.check)
		end
	end)
end

return Alerts
