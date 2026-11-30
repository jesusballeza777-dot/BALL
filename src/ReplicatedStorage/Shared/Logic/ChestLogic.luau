--!strict
--[[
	ChestLogic — cofres de recompensa [U-08] (Config.Chests). Lógica pura.

	Los cofres nunca se compran: llegan al subir de nivel, ganar medallas, la Copa Trapo o ascender en Ranked.
	Cada cofre da artículos que aún no tienes (rareza según los pesos del cofre, visibles en la interfaz), Retales y
	gemas. Solo cosméticos: ninguna recompensa cambia el rendimiento en el campo.
]]

local ChestLogic = {}

-- Probabilidad de cada rareza de un cofre (0..1), en el orden de `RarityOrder`.
function ChestLogic.odds(tier: string, cfg): { [string]: number }
	local w = cfg.Chests.Tiers[tier].weights
	local total = 0
	for _, v in w do
		total += v
	end
	local out = {}
	for k, v in w do
		out[k] = v / total
	end
	return out
end

-- Elige una rareza según los pesos. `r` = número aleatorio 0..1. Si no quedan artículos de esa rareza sin tener,
-- baja a la siguiente rareza más común del cofre; si no queda ninguna, devuelve nil.
function ChestLogic.pickRarity(tier: string, available: { [string]: number }, r: number, cfg): string?
	local w = cfg.Chests.Tiers[tier].weights
	local order = { "Comun", "PocoComun", "Raro", "Epico", "Legendario" }
	local live, total = {}, 0
	for _, k in order do
		if w[k] and (available[k] or 0) > 0 then
			table.insert(live, k)
			total += w[k]
		end
	end
	if #live == 0 then
		return nil
	end
	local acc, x = 0, r * total
	for _, k in live do
		acc += w[k]
		if x < acc then
			return k
		end
	end
	return live[#live]
end

-- Rango entero [lo, hi] con r 0..1.
function ChestLogic.range(rng: { number }, r: number): number
	return rng[1] + math.floor(r * (rng[2] - rng[1] + 1))
end

-- Qué cofre llega al subir al nivel `level` (el más alto que corresponda).
function ChestLogic.forLevel(level: number, cfg): string
	local S = cfg.Chests.Sources
	if level % 25 == 0 then
		return S.Level25
	elseif level % 10 == 0 then
		return S.Level10
	elseif level % 5 == 0 then
		return S.Level5
	end
	return S.LevelUp
end

-- Gemas de una medalla según su recompensa en Retales (escala 50/100/200 de las medallas de técnica).
function ChestLogic.medalGems(retales: number, cfg): number
	local T, G = cfg.Retales.Technique, cfg.Gems.PerMedal
	if retales >= T.Oro then
		return G.Oro
	elseif retales >= T.Plata then
		return G.Plata
	end
	return G.Bronce
end

return ChestLogic
