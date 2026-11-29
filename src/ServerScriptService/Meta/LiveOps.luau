--[[
	LiveOps — calendario de contenido del primer año y eventos (DOC 07 §7.15–7.16, Vol. II).

	Lanzamiento: Playa y Nieve, Casual, Entreno, clubes y Temporada 1. Mes 1: Tejado y Ranked…
	Eventos: Nieve (2 semanas; Copos, Orejeras, Muñeco de Nieve y Copos Cosidos, todo se gana jugando),
	Noche de Tejado (1 fin de semana, torneo nocturno) y Aniversario (1 semana; vuelve la colección T1).
	Regla: el contenido nuevo es siempre visual, de estadio o de formato; nada da poder.
	Las fechas se calculan desde Config.LiveOps.LaunchEpoch [PROTO].
]]

local LiveOps = {}

local Config

-- Ventana (inicio, fin) de un evento en el año `year` (0 = primer año).
function LiveOps.window(name: string, year: number?): (number?, number?)
	local L = Config.LiveOps
	local e = L.Events[name]
	if not e then
		return nil, nil
	end
	local start = L.LaunchEpoch + ((year or 0) * 12 + e.month) * L.MonthDays * 86400
	return start, start + e.days * 86400
end

function LiveOps.init(c)
	Config = c.Config
	c.Requests.register("liveops", function()
		local out = {}
		for name, e in Config.LiveOps.Events do
			local start, finish = LiveOps.window(name, LiveOps.yearOf(os.time()))
			table.insert(
				out,
				{ name = name, label = e.label, start = start, finish = finish, active = LiveOps.eventActive(name) }
			)
		end
		return c.Requests.ok({ events = out, season = Config.Pass.Season, calendar = Config.LiveOps.Calendar })
	end)
end

function LiveOps.yearOf(t: number): number
	local L = Config.LiveOps
	return math.max(0, math.floor((t - L.LaunchEpoch) / (12 * L.MonthDays * 86400)))
end

-- Los eventos vuelven cada año (con la etiqueta del año).
function LiveOps.eventActive(name: string): boolean
	local t = os.time()
	local start, finish = LiveOps.window(name, LiveOps.yearOf(t))
	return start ~= nil and t >= start and t < (finish :: number)
end

return LiveOps
