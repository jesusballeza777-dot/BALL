--[[
	MasteryLogic — maestría de técnicas (DOC 04 §4.6).

	Técnicas: Catapulta, Muralla, Cadena, Tortuga, Escalón humano, Látigo, Placaje doble,
	Rescate y Pase de mano a mano.
	Niveles: Bronce 5 usos · Plata 25 usos · Oro 10 usos en Ranked.
	Las técnicas desbloquean cosméticos y NUNCA estadísticas.
	Don Relleno sugiere técnicas casi logradas.
]]

local MasteryLogic = {}

MasteryLogic.Tiers = { "", "Bronce", "Plata", "Oro" }

MasteryLogic.Labels = {
	Catapulta = "Catapulta",
	Muralla = "Muralla",
	Cadena = "Cadena",
	Tortuga = "Tortuga",
	EscalonHumano = "Escalón humano",
	Latigo = "Látigo",
	PlacajeDoble = "Placaje doble",
	Rescate = "Rescate",
	PaseManoAMano = "Pase de mano a mano",
}

function MasteryLogic.tierFor(uses: number, rankedUses: number, cfg): string
	if uses >= cfg.Mastery.Plata and rankedUses >= cfg.Mastery.OroRanked then
		return "Oro"
	elseif uses >= cfg.Mastery.Plata then
		return "Plata"
	elseif uses >= cfg.Mastery.Bronce then
		return "Bronce"
	end
	return ""
end

-- Registra un uso. Devuelve (registro nuevo, nivel nuevo si subió o nil).
function MasteryLogic.recordUse(rec, ranked: boolean, cfg)
	local r = { uses = (rec and rec.uses or 0) + 1, ranked = (rec and rec.ranked or 0) + (if ranked then 1 else 0), tier = rec and rec.tier or "" }
	local newTier = MasteryLogic.tierFor(r.uses, r.ranked, cfg)
	local promoted = nil
	if newTier ~= r.tier then
		r.tier = newTier
		promoted = newTier
	end
	return r, promoted
end

-- Progreso hacia el siguiente nivel (0..1) y nombre del siguiente nivel.
function MasteryLogic.progress(rec, cfg): (number, string?)
	local uses = rec and rec.uses or 0
	local ranked = rec and rec.ranked or 0
	local tier = MasteryLogic.tierFor(uses, ranked, cfg)
	if tier == "" then
		return uses / cfg.Mastery.Bronce, "Bronce"
	elseif tier == "Bronce" then
		return (uses - cfg.Mastery.Bronce) / (cfg.Mastery.Plata - cfg.Mastery.Bronce), "Plata"
	elseif tier == "Plata" then
		return ranked / cfg.Mastery.OroRanked, "Oro"
	end
	return 1, nil
end

-- Técnicas "casi logradas" para la sugerencia de Don Relleno (ordenadas por cercanía).
function MasteryLogic.nearlyAchieved(techniques, cfg): { { technique: string, progress: number, next: string } }
	local out = {}
	for _, t in cfg.Mastery.Techniques do
		local p, nextTier = MasteryLogic.progress(techniques[t], cfg)
		if nextTier and p >= cfg.Mastery.NearlyThreshold and p < 1 then
			table.insert(out, { technique = t, progress = p, next = nextTier })
		end
	end
	table.sort(out, function(a, b)
		return a.progress > b.progress
	end)
	return out
end

-- Logro asociado a un nivel de técnica (desbloquea cosméticos/insignias).
function MasteryLogic.achievementId(technique: string, tier: string): string
	return "tecnica_" .. technique .. "_" .. tier
end

return MasteryLogic
