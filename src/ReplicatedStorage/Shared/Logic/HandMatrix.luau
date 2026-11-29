--[[
	HandMatrix — matriz completa de las dos manos (DOC 02 §2.12, Vol. II).

	 #  Mano A + Mano B            Resultado                 Resist.  Movimiento     Regla
	 1  Libre + Libre              Correr, saltar, placar    —        100 %          —
	 2  Libre + Balón              Llevar de lado            —        −10 %, sprint  un rival puede arrancarlo
	 3  Libre + Compañero          Remolcar / levantar caído Baja     −25 %          levantar: 0,4 s
	 4  Libre + Rival              Sujetar                   2×       −40 %          máx. 2,0 s y suelta sola
	 5  Libre + Estructura         Colgarse y balancearse    Media    balanceo       —
	 6  Balón + Balón              Abrazo                    —        −20 %, sin spr solo lo suelta un placaje en carrera o doble
	 7  Balón + Compañero          Pase de mano a mano       —        −20 %          entrega a ≤ 4 studs
	 8  Balón + Rival              «Apartar» (empujón corto) Baja     —              enfriamiento 2 s; sujetar sigue prohibido (D-14)
	 9  Balón + Estructura         Anclarse                  Media    0              máx. 3 s; no te pueden mover
	10  Compañero A + Compañero B  Eslabón central           Baja     −30 %          máx. 4 en la cadena
	11  Compañero + Rival          Muralla activa            1,5×     lento          máx. 4 s; prohibida en el área propia
	12  Compañero + Estructura     Ancla de cadena           Baja     0              la cadena no se mueve en el ancla
	13  Compañero + el mismo       Catapulta                 Media    0 al cargar    §2.13
	14  Rival + Rival              Sujeción doble            2×       0              falta a los 1,5 s
	15  Rival + Estructura         Sujeción anclada          2×       0              cuenta como sujeción simple: máx. 2,0 s
	16  Estructura + Estructura    Escalar o impulsarse      Media    vertical       —

	Regla clave (D-20): ambas manos en el MISMO compañero = catapulta; en dos compañeros distintos = cadena.
]]

local HandMatrix = {}

HandMatrix.Kinds = { "Libre", "Balon", "Companero", "Rival", "Estructura" }

local ORDER = { Libre = 1, Balon = 2, Companero = 3, Rival = 4, Estructura = 5 }

local COMBOS: { [string]: string } = {
	["Libre|Libre"] = "Correr", -- 1
	["Libre|Balon"] = "LlevarLado", -- 2
	["Libre|Companero"] = "Remolcar", -- 3
	["Libre|Rival"] = "Sujetar", -- 4
	["Libre|Estructura"] = "Colgarse", -- 5
	["Balon|Balon"] = "Abrazo", -- 6
	["Balon|Companero"] = "PaseManoAMano", -- 7
	["Balon|Rival"] = "Apartar", -- 8 (D-14)
	["Balon|Estructura"] = "Anclarse", -- 9
	["Companero|Companero"] = "Cadena", -- 10 (dos compañeros distintos)
	["Companero|Rival"] = "MurallaActiva", -- 11
	["Companero|Estructura"] = "AnclaCadena", -- 12
	["Rival|Rival"] = "SujecionDoble", -- 14
	["Rival|Estructura"] = "SujecionAnclada", -- 15
	["Estructura|Estructura"] = "Escalar", -- 16
}
HandMatrix.Combos = COMBOS

-- Fila de la tabla del documento para cada resultado (trazabilidad en las pruebas).
HandMatrix.Row = {
	Correr = 1,
	LlevarLado = 2,
	Remolcar = 3,
	Sujetar = 4,
	Colgarse = 5,
	Abrazo = 6,
	PaseManoAMano = 7,
	Apartar = 8,
	Anclarse = 9,
	Cadena = 10,
	MurallaActiva = 11,
	AnclaCadena = 12,
	Catapulta = 13,
	SujecionDoble = 14,
	SujecionAnclada = 15,
	Escalar = 16,
}

--[[
	Efecto de cada combinación sobre el movimiento y la resistencia (columnas «Movimiento» y «Resistencia»).
	cost: nil = no gasta | "Baja" | "Media" | "Rival" (2×) | "Muralla" (1,5× del sprint).
	maxTime: límite de la regla. action = true: la combinación es una acción instantánea, no un agarre.
]]
HandMatrix.Effects = {
	Correr = { speed = 1, sprint = true },
	LlevarLado = { speed = 0.9, sprint = true },
	Remolcar = { speed = 0.75, sprint = true, cost = "Baja" },
	Sujetar = { speed = 0.6, sprint = false, cost = "Rival", maxTime = 2.0 },
	Colgarse = { speed = 0, sprint = false, hanging = true, cost = "Media" },
	Abrazo = { speed = 0.8, sprint = false },
	PaseManoAMano = { speed = 0.8, sprint = true },
	Apartar = { speed = 0.9, sprint = true, cost = "Baja", action = true, cooldown = 2 },
	Anclarse = { speed = 0, sprint = false, anchored = true, immovable = true, cost = "Media", maxTime = 3 },
	Cadena = { speed = 0.7, sprint = true, cost = "Baja" },
	MurallaActiva = { speed = 0.35, sprint = false, cost = "Muralla", maxTime = 4 },
	AnclaCadena = { speed = 0, sprint = false, anchored = true, cost = "Baja" },
	Catapulta = { speed = 0, sprint = false, cost = "Media" },
	SujecionDoble = { speed = 0, sprint = false, cost = "Rival", foulAt = 1.5 },
	SujecionAnclada = { speed = 0, sprint = false, anchored = true, cost = "Rival", maxTime = 2.0 },
	Escalar = { speed = 0, sprint = false, hanging = true, cost = "Media" },
}

function HandMatrix.key(a: string, b: string): string
	if ORDER[a] > ORDER[b] then
		a, b = b, a
	end
	return a .. "|" .. b
end

-- Devuelve el nombre de la combinación de ambas manos.
function HandMatrix.resolve(left: string, right: string, sameTarget: boolean?): string
	if sameTarget and left == "Companero" and right == "Companero" then
		return "Catapulta"
	end
	return COMBOS[HandMatrix.key(left, right)] or "Correr"
end

-- Resultado de que una mano coja `newKind` mientras la otra tiene `otherKind`.
-- Ninguna combinación está prohibida: la fila 8 convierte la mano sobre un rival en «Apartar».
function HandMatrix.outcome(otherKind: string, newKind: string, sameTarget: boolean?): string
	return HandMatrix.resolve(otherKind, newKind, sameTarget)
end

-- ¿La mano llega a sujetar? (falso para las acciones instantáneas como «Apartar»).
function HandMatrix.allowed(otherKind: string, newKind: string): boolean
	local eff = HandMatrix.Effects[HandMatrix.resolve(otherKind, newKind)]
	return eff ~= nil and not eff.action
end

function HandMatrix.effect(combo: string)
	return HandMatrix.Effects[combo] or HandMatrix.Effects.Correr
end

-- Resistencia que gasta una combinación por segundo. `stamina` = Config.Body.Stamina.
function HandMatrix.staminaCost(combo: string, stamina): number
	local eff = HandMatrix.effect(combo)
	if eff.cost == "Baja" then
		return stamina.HandCost.Baja
	elseif eff.cost == "Media" then
		return stamina.HandCost.Media
	elseif eff.cost == "Rival" then
		return stamina.HandCost.Media * stamina.RivalHoldMultiplier
	elseif eff.cost == "Muralla" then
		return stamina.SprintDrain * stamina.WallMultiplier
	end
	return 0
end

return HandMatrix
