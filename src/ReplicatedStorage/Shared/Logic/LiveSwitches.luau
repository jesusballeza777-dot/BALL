--!strict
--[[
	LiveSwitches — interruptores de emergencia (Vol. III DOC 14 §14.3, D-56; prompt 23; US-59). Lógica pura.

	Cada función arriesgada tiene un interruptor que se cambia sin publicar una versión: los servidores leen el
	almacenamiento de configuración cada 60 s. Reglas:
	  · si la lectura falla (o devuelve basura), NINGÚN interruptor cambia: se queda el último valor bueno;
	  · solo cuentan las claves conocidas con valores booleanos;
	  · al arrancar, los valores por defecto (todo encendido salvo «Unir regiones»).
]]

local LiveSwitches = {}

export type State = { values: { [string]: boolean }, lastOkAt: number?, lastError: string? }

function LiveSwitches.defaults(cfg): State
	local values = {}
	for name, def in cfg.LiveOps.Switches do
		values[name] = def.default
	end
	return { values = values, lastOkAt = nil, lastError = nil }
end

-- Aplica una lectura. `ok` = la lectura funcionó; `data` = tabla {nombre = booleano}. Devuelve los cambios.
function LiveSwitches.apply(state: State, ok: boolean, data: any, now: number, cfg): { [string]: boolean }
	local changes = {}
	if not ok or type(data) ~= "table" then
		state.lastError = if ok then "formato" else tostring(data)
		return changes -- valor por defecto seguro: nada cambia
	end
	for name, value in data do
		if cfg.LiveOps.Switches[name] and type(value) == "boolean" and state.values[name] ~= value then
			state.values[name] = value
			changes[name] = value
		end
	end
	state.lastOkAt = now
	state.lastError = nil
	return changes
end

function LiveSwitches.isOn(state: State, name: string): boolean
	local v = state.values[name]
	if v == nil then
		return true -- una función sin interruptor nunca se apaga sola
	end
	return v
end

-- Tiempo máximo hasta que un cambio surte efecto en todos los servidores (prueba de aceptación: < 90 s).
function LiveSwitches.worstCaseDelay(cfg): number
	return cfg.LiveOps.SwitchPollSeconds
end

return LiveSwitches
