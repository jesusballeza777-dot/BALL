--[[
	HandMatrix — matriz de combinaciones de las dos manos (DOC 02 §2.2).

	Mano I \ Mano D | Libre   | Balón              | Compañero           | Rival           | Estructura
	Libre           | Correr  | Llevar de lado −10%| Remolcar o levantar | Forcejeo        | Colgarse
	Balón           |         | Abrazo −20% sin spr| Pase de mano a mano | Prohibido       | Anclarse
	Compañero       |         |                    | Cadena              | Muralla activa  | Ancla de cadena
	Rival           |         |                    |                     | Falta a los 1,5s|
	Estructura      |         |                    |                     |                 | Escalar o impulsarse

	La matriz es simétrica: se normaliza el par antes de buscar.
	Caso especial (DOC 02 §2.4): las dos manos sobre el MISMO compañero = Catapulta.
]]

local HandMatrix = {}

HandMatrix.Kinds = { "Libre", "Balon", "Companero", "Rival", "Estructura" }

local ORDER = { Libre = 1, Balon = 2, Companero = 3, Rival = 4, Estructura = 5 }

local COMBOS: { [string]: string } = {
	["Libre|Libre"] = "Correr",
	["Libre|Balon"] = "LlevarLado",
	["Libre|Companero"] = "Remolcar",
	["Libre|Rival"] = "Forcejeo",
	["Libre|Estructura"] = "Colgarse",
	["Balon|Balon"] = "Abrazo",
	["Balon|Companero"] = "PaseManoAMano",
	["Balon|Rival"] = "Prohibido",
	["Balon|Estructura"] = "Anclarse",
	["Companero|Companero"] = "Cadena",
	["Companero|Rival"] = "MurallaActiva",
	["Companero|Estructura"] = "AnclaCadena",
	["Rival|Rival"] = "FaltaDoble",
	["Rival|Estructura"] = "Prohibido", -- celda vacía en el documento → no permitida (P-06)
	["Estructura|Estructura"] = "Escalar",
}
HandMatrix.Combos = COMBOS

-- Efecto de cada combinación sobre el movimiento (DOC 02 §2.2).
HandMatrix.Effects = {
	Correr = { speed = 1, sprint = true },
	LlevarLado = { speed = 0.9, sprint = true },
	Abrazo = { speed = 0.8, sprint = false },
	Remolcar = { speed = 0.85, sprint = true },
	Forcejeo = { speed = 0.7, sprint = false },
	Colgarse = { speed = 0, sprint = false, hanging = true },
	PaseManoAMano = { speed = 0.9, sprint = true },
	Anclarse = { speed = 0, sprint = false, anchored = true },
	Cadena = { speed = 0.85, sprint = true },
	MurallaActiva = { speed = 0.35, sprint = false },
	AnclaCadena = { speed = 0, sprint = false, anchored = true },
	FaltaDoble = { speed = 0.5, sprint = false },
	Escalar = { speed = 0, sprint = false, hanging = true },
	Catapulta = { speed = 0, sprint = false },
	Prohibido = { speed = 1, sprint = true },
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
	if sameTarget and left == "Rival" and right == "Rival" then
		return "FaltaDoble"
	end
	local combo = COMBOS[HandMatrix.key(left, right)]
	return combo or "Prohibido"
end

-- ¿Puede una mano coger `newKind` si la otra mano tiene `otherKind`?
function HandMatrix.allowed(otherKind: string, newKind: string): boolean
	return HandMatrix.resolve(otherKind, newKind) ~= "Prohibido"
end

function HandMatrix.effect(combo: string)
	return HandMatrix.Effects[combo] or HandMatrix.Effects.Correr
end

return HandMatrix
