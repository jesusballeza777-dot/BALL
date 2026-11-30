--!strict
--[[
	AlertRules — señales y umbrales de alerta (Vol. III DOC 14 §14.4; prompt 23; US-60). Lógica pura.

	Cada alerta compara una métrica de su ventana con su umbral y devuelve su nivel (SEV1, SEV2 o «Revision»):
	  ratio          errores / intentos > umbral (compras > 0,5 % en 15 min; almacén > 1 % en 10 min)
	  vsWeekMean     valor ≥ factor × media de la semana (denuncias 3×; errores de cliente 2×)
	  below          media < umbral (latido del servidor < 55 durante 5 min)
	  above          media > umbral (correcciones > 3/min; espera mediana en Casual > 90 s)
	  dropVsLastWeek valor ≤ (1 − caída) × semana anterior (D1 un 20 % por debajo: revisión, no incidente)
]]

local AlertRules = {}

export type Sample = {
	value: number?, -- media o mediana de la ventana
	errors: number?,
	attempts: number?,
	weekMean: number?,
	lastWeek: number?,
}

function AlertRules.check(alert, sample: Sample): boolean
	local k = alert.kind
	if k == "ratio" then
		local a = sample.attempts or 0
		return a > 0 and (sample.errors or 0) / a > alert.above
	elseif k == "vsWeekMean" then
		local m = sample.weekMean or 0
		return m > 0 and (sample.value or 0) >= alert.factor * m
	elseif k == "below" then
		return sample.value ~= nil and sample.value < alert.below
	elseif k == "above" then
		return sample.value ~= nil and sample.value > alert.above
	elseif k == "dropVsLastWeek" then
		local w = sample.lastWeek or 0
		return w > 0 and (sample.value or 0) <= (1 - alert.drop) * w
	end
	return false
end

-- Evalúa todas las alertas con las muestras {id = Sample}. Devuelve las disparadas { {id, level, signal} }.
function AlertRules.evaluate(samples: { [string]: Sample }, cfg)
	local out = {}
	for _, alert in cfg.LiveOps.Alerts do
		local s = samples[alert.id]
		if s and AlertRules.check(alert, s) then
			table.insert(out, { id = alert.id, level = alert.level, signal = alert.signal })
		end
	end
	return out
end

-- ¿Se puede publicar hoy? (D-55) `weekday` 1 = lunes … 7 = domingo; `eveOfEvent` = mañana empieza un evento.
function AlertRules.canRelease(weekday: number, eveOfEvent: boolean, sev1Fix: boolean, cfg): boolean
	if sev1Fix then
		return true
	end
	return cfg.LiveOps.ReleaseDays[weekday] == true and not eveOfEvent
end

return AlertRules
