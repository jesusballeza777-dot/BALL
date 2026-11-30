--!strict
--[[
	UnlockRules — desbloqueo progresivo de funciones (Vol. III DOC 01 §1.10, D-51; US-57). Lógica pura.

	| Momento                | Se abre                                   | Cómo se anuncia                         |
	|------------------------|-------------------------------------------|-----------------------------------------|
	| Tutorial completado    | Casual, vestidor, Patio, rueda de gestos  | Don Relleno, una frase en resultados    |
	| Tras 2 partidos        | Retos (la reserva ya guardaba el primero) | El botón de retos late una vez          |
	| Tras 3 partidos        | Tienda de pago y pase de temporada        | Aviso sin oferta: «La tienda ya…»       |
	| Tras 3 partidos        | Sugerencia de club                        | El tablón muestra 3 clubes abiertos     |
	| Nivel 5                | Crear club                                | Don Relleno, en el rincón               |
	| Nivel 10 y 20 partidos | Ranked                                    | Aviso N-14 cambia a «¡Ranked abierto!»  |
	| Primer fin de semana   | Copa de Fin de Semana                     | Banner (solo si hay una en curso)       |
	Reglas: unirse a un club, desde el primer día; un anuncio de desbloqueo por pantalla (si coinciden dos, el
	segundo espera a la siguiente); nada de lo desbloqueado caduca.
]]

local UnlockRules = {}

export type Progress = {
	tutorialDone: boolean,
	matches: number,
	level: number,
	weekend: boolean?, -- ¿hay una Copa de Fin de Semana en curso?
	announced: { [string]: any }?, -- desbloqueos ya anunciados (nunca caducan)
}

local function meets(rule, p: Progress): boolean
	if rule.tutorial and not p.tutorialDone then
		return false
	end
	if rule.matches and p.matches < rule.matches then
		return false
	end
	if rule.level and p.level < rule.level then
		return false
	end
	if rule.weekend and not p.weekend then
		return false
	end
	return true
end

-- ¿Está abierto el desbloqueo `name`? Lo ya anunciado sigue abierto aunque cambien las condiciones.
function UnlockRules.isOpen(name: string, p: Progress, cfg): boolean
	if p.announced and p.announced[name] then
		return true
	end
	local rule = cfg.Unlocks.Rules[name]
	return rule ~= nil and meets(rule, p)
end

-- ¿Está disponible una FUNCIÓN concreta (Tienda, Pase, Ranked, Retos…)?
function UnlockRules.feature(feature: string, p: Progress, cfg): boolean
	if table.find(cfg.Unlocks.AlwaysOpen, feature) then
		return true
	end
	for _, name in cfg.Unlocks.Order do
		local rule = cfg.Unlocks.Rules[name]
		if table.find(rule.opens, feature) then
			return UnlockRules.isOpen(name, p, cfg)
		end
	end
	return true -- lo que no está en la tabla no se esconde
end

-- Desbloqueo que toca anunciar en esta pantalla (como mucho uno). nil si no hay ninguno pendiente.
function UnlockRules.nextAnnouncement(p: Progress, cfg): string?
	for _, name in cfg.Unlocks.Order do
		local rule = cfg.Unlocks.Rules[name]
		if not (p.announced and p.announced[name]) and meets(rule, p) then
			return name
		end
	end
	return nil
end

-- Progreso a partir del perfil del servidor.
function UnlockRules.progressOf(data, weekend: boolean?): Progress
	return {
		tutorialDone = data.tutorial ~= nil and data.tutorial.completed == true,
		matches = (data.stats and data.stats.matches) or 0,
		level = data.level or 1,
		weekend = weekend,
		announced = data.unlocks and data.unlocks.announced or {},
	}
end

return UnlockRules
