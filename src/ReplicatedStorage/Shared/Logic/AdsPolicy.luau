--[[
	AdsPolicy — vídeo recompensado (DOC 07 Restricciones verificadas; DOC 08 QA-06).

	· Solo lo ven mayores de 13 (PolicyService.AreAdsAllowed).
	· La recompensa debe ser "pre-determined".
	· El estampado se ofrece mediante GetAdAvailabilityNowAsync; los menores lo ganan jugando 3 partidas.
	· QA-06 (bloqueante): a un menor de 13 años NUNCA se le ofrece un anuncio.
	Política "fallar cerrado": ante cualquier duda, no se ofrece.
]]

local AdsPolicy = {}

--[[
	ctx = {
	  featureEnabled: boolean,     -- Config.Ads.Enabled (requisitos del creador)
	  policyOk: boolean,           -- se pudo consultar PolicyService
	  areAdsAllowed: boolean?,     -- PolicyInfo.AreAdsAllowed
	  availabilityOk: boolean?,    -- GetAdAvailabilityNowAsync == disponible
	  alreadyOwned: boolean,       -- ya tiene la recompensa
	}
]]
function AdsPolicy.canOffer(ctx): (boolean, string)
	if not ctx.featureEnabled then
		return false, "desactivado"
	end
	if not ctx.policyOk then
		return false, "politica_desconocida" -- fallar cerrado
	end
	if ctx.areAdsAllowed ~= true then
		return false, "menor_o_no_permitido"
	end
	if ctx.alreadyOwned then
		return false, "ya_obtenido"
	end
	if ctx.availabilityOk ~= true then
		return false, "sin_inventario"
	end
	return true, "ok"
end

-- Vía alternativa sin anuncios (menores y quien no quiera verlos): 3 partidas.
function AdsPolicy.playProgress(matchesPlayed: number, cfg): (boolean, number)
	local need = cfg.Ads.MatchesForMinorReward
	return matchesPlayed >= need, math.clamp(matchesPlayed / need, 0, 1)
end

return AdsPolicy
