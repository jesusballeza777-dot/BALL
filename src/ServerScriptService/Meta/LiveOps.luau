--[[
	LiveOps — calendario de contenido (DOC 07 Contenido; DOC 12 §12.5).

	Lanzamiento: Playa y Nieve, Casual, Entreno, clubes y Temporada 1.
	Mes 1: Tejado y Ranked. Trimestre: torneos. Año: Copa de Clubes. Nada de esto da poder.
	Fechas [PROTO]: ajustar al calendario real de lanzamiento (DOC11_PENDIENTES).
]]

local LiveOps = {}

-- Ventanas de eventos (UTC).
LiveOps.Events = {
	Nieve = { start = 1797292800, finish = 1799280000, label = "Evento Nieve" }, -- 15-dic-2026 → 7-ene-2027 (UTC)
}

function LiveOps.init(c)
	c.Requests.register("liveops", function()
		local out = {}
		for name, e in LiveOps.Events do
			table.insert(out, { name = name, label = e.label, start = e.start, finish = e.finish, active = LiveOps.eventActive(name) })
		end
		return c.Requests.ok({ events = out, season = c.Config.Pass.Season })
	end)
end

function LiveOps.eventActive(name: string): boolean
	local e = LiveOps.Events[name]
	if not e then
		return false
	end
	local t = os.time()
	return t >= e.start and t < e.finish
end

return LiveOps
