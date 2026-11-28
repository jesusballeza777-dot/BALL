--[[
	FoulRules — registro determinista de faltas y expulsiones (DOC 04 §4.2, DOC 06 §6.3 Rules).

	Faltas (tiro libre a 10 m):
	  · placaje fantasma;
	  · placaje por la espalda en sprint;
	  · sujeción doble de más de 1,5 s;
	  · muralla en el área propia;
	  · sujetar a un rival caído.
	Expulsión temporal: tres faltas = 20 s en el banquillo.

	Aceptación (DOC 06 §6.3): "Determinista y registrado — se detectan las 5 faltas".
]]

local FoulRules = {}
FoulRules.__index = FoulRules

FoulRules.Kinds = { "PlacajeFantasma", "PlacajeEspalda", "SujecionDoble", "MurallaAreaPropia", "SujetarCaido" }
local KIND_SET = {}
for _, k in FoulRules.Kinds do
	KIND_SET[k] = true
end

function FoulRules.isFoul(kind: string): boolean
	return KIND_SET[kind] == true
end

function FoulRules.new(cfg)
	local self = setmetatable({}, FoulRules)
	self.cfg = cfg
	self.counts = {} -- [actorId] = faltas acumuladas desde la última expulsión
	self.log = {} -- registro completo
	self.sinBin = {} -- [actorId] = instante de salida
	return self
end

-- Registra una falta. Devuelve un resumen con la decisión.
function FoulRules:record(now: number, offenderId: any, offenderTeam: string, kind: string, position: Vector3?)
	assert(KIND_SET[kind], "Falta desconocida: " .. tostring(kind))
	local count = (self.counts[offenderId] or 0) + 1
	self.counts[offenderId] = count
	local sinBin = false
	if count >= self.cfg.Match.FoulsForSinBin then
		sinBin = true
		self.counts[offenderId] = 0
		self.sinBin[offenderId] = now + self.cfg.Match.SinBinDuration
	end
	local entry = {
		t = now,
		offender = offenderId,
		team = offenderTeam,
		awardedTo = if offenderTeam == "A" then "B" else "A",
		kind = kind,
		position = position,
		count = count,
		sinBin = sinBin,
	}
	table.insert(self.log, entry)
	return entry
end

function FoulRules:isInSinBin(actorId: any, now: number): boolean
	local untilT = self.sinBin[actorId]
	return untilT ~= nil and now < untilT
end

-- Devuelve los actores cuya expulsión ha terminado (y los saca de la lista).
function FoulRules:releaseExpired(now: number): { any }
	local out = {}
	for id, untilT in self.sinBin do
		if now >= untilT then
			table.insert(out, id)
		end
	end
	for _, id in out do
		self.sinBin[id] = nil
	end
	return out
end

-- Detector de sujeción doble: llamado cada tick con el tiempo que un jugador lleva
-- con las dos manos sobre rivales. Devuelve true una sola vez al superar 1,5 s.
function FoulRules.doubleHoldExceeded(heldFor: number, alreadyCalled: boolean, cfg): boolean
	return not alreadyCalled and heldFor > cfg.Hands.DoubleHoldFoulAt
end

-- Muralla en el área propia: cualquier miembro dentro de su área mientras la muralla está activa.
function FoulRules.wallInOwnArea(wallActive: boolean, memberInOwnArea: boolean): boolean
	return wallActive and memberInOwnArea
end

-- Sujetar a un rival caído (con un pequeño margen si el rival cae mientras ya estaba sujeto).
function FoulRules.holdingFallen(targetDown: boolean, downFor: number, grabbedWhileDown: boolean, cfg): boolean
	if not targetDown then
		return false
	end
	return grabbedWhileDown or downFor > cfg.Hands.FallenRivalGrace
end

return FoulRules
