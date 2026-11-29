--[[
	FoulRules — el árbitro automático (DOC 04 §4.10 y reglas 13–14 del Vol. II; DOC 06 §6.6 Referee).

	Seis faltas (regla 13.1), todas castigadas con tiro libre:
	  · placaje fantasma (sin balón y balón a más de 21 studs);
	  · placaje por la espalda en carrera a un jugador sin balón (cono trasero de 90°, D-16);
	  · sujeción doble de más de 1,5 s;
	  · muralla en el área propia;
	  · sujetar a un caído (Caído o Levantándose);
	  · permanencia en el área: defensor no portero más de 3 s seguidos (D-17).
	Ley de la ventaja (regla 13.2): si el equipo que recibe la falta conserva el balón 2 s, el juego sigue
	y la falta se anota igualmente.
	Tiro libre (13.3–13.4): el que sufrió la falta recibe el balón abrazado en el lugar de la falta (en el
	borde del área si fue dentro del área rival); los rivales a 14 studs hasta que el balón se mueva o 3 s.
	Expulsión temporal (regla 14): tres faltas = 20 s en el banquillo, sin bot; la cuenta vuelve a cero.

	Aceptación (DOC 06 §6.6): «Detecta las 6 faltas en escenarios reproducibles».
]]

local FoulRules = {}
FoulRules.__index = FoulRules

FoulRules.Kinds =
	{ "PlacajeFantasma", "PlacajeEspalda", "SujecionDoble", "MurallaAreaPropia", "SujetarCaido", "PermanenciaArea" }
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

-- Registra una falta. Devuelve un resumen con la decisión. `advantage` = se aplicó la ley de la ventaja.
function FoulRules:record(
	now: number,
	offenderId: any,
	offenderTeam: string,
	kind: string,
	position: Vector3?,
	advantage: boolean?
)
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
		advantage = advantage == true,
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

-- Permanencia en el área (regla 12.2 / D-17): un defensor que no sea el portero no puede pasar más de
-- 3 s seguidos en su área. La cuenta se reinicia al salir. Devuelve true una sola vez al superarlo.
function FoulRules.areaStayExceeded(insideFor: number, isGoalkeeper: boolean, alreadyCalled: boolean, cfg): boolean
	return not isGoalkeeper and not alreadyCalled and insideFor > cfg.Match.OwnAreaMaxTime
end

-- Ley de la ventaja (regla 13.2): ¿se mantiene la ventaja? `keptFor` = segundos que el equipo que recibe
-- la falta lleva con el balón desde la falta. Si no lo tiene (o lo pierde antes de 2 s), tiro libre.
-- Devuelve "esperar" | "ventaja" | "tiro_libre".
function FoulRules.advantageState(awardedTeamHasBall: boolean, keptFor: number, cfg): string
	if not awardedTeamHasBall then
		return "tiro_libre"
	end
	if keptFor >= cfg.Match.AdvantageTime then
		return "ventaja"
	end
	return "esperar"
end

--[[
	Lugar del tiro libre (regla 13.3). `side` = lado del campo del equipo que RECIBE la falta (−1 izquierda,
	+1 derecha): ataca hacia −side. Si la falta fue dentro del área rival, el balón va al borde del área.
	Devuelve (x, z) en el plano del campo.
]]
function FoulRules.freeKickSpot(x: number, z: number, side: number, cfg): (number, number)
	local F = cfg.Field
	local half = F.Length / 2
	local rivalGoalX = -side * half -- portería que ataca el equipo que recibe la falta
	local inRivalArea = math.abs(x - rivalGoalX) <= F.AreaDepth and math.abs(z) <= F.AreaWidth / 2
	if inRivalArea then
		x = rivalGoalX + side * (F.AreaDepth + cfg.Match.FreeKickAreaEdgeInset)
	end
	local maxX = half - 2
	local maxZ = F.Width / 2 - 2
	return math.clamp(x, -maxX, maxX), math.clamp(z, -maxZ, maxZ)
end

-- Sujetar a un rival caído (con un pequeño margen si el rival cae mientras ya estaba sujeto).
function FoulRules.holdingFallen(targetDown: boolean, downFor: number, grabbedWhileDown: boolean, cfg): boolean
	if not targetDown then
		return false
	end
	return grabbedWhileDown or downFor > cfg.Hands.FallenRivalGrace
end

return FoulRules
