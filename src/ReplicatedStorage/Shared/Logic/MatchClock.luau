--[[
	MatchClock — reloj del partido (DOC 04 §4.2/§4.4).

	· Dos mitades de 2:30.
	· El reloj se detiene en goles y faltas, hasta 30 s en total; agotado ese margen, corre.
	· 4:30–5:00 = minuto de oro.
	· Empate a 5:00 → gol de oro 60 s.
	Puro y determinista: el servidor lo avanza con dt.
]]

local MatchClock = {}
MatchClock.__index = MatchClock

-- Estados en los que el reloj puede detenerse (consumiendo el margen de 30 s).
local STOPPABLE = { Gol = true, Repeticion = true, Falta = true, Saque = true }
-- Estados en los que el reloj corre siempre.
local RUNNING = { EnJuego = true }

function MatchClock.new(halfDuration: number, stoppageCap: number, goldenMinuteStart: number?)
	local self = setmetatable({}, MatchClock)
	self.half = 1
	self.halfDuration = halfDuration
	self.elapsed = 0 -- tiempo de juego total (0..2·half)
	self.stoppageCap = stoppageCap
	self.stoppageUsed = 0
	self.goldenMinuteStart = goldenMinuteStart or (2 * halfDuration - 30)
	return self
end

-- Avanza el reloj según el estado actual del partido.
-- `stoppageEligible` indica si la parada actual es por gol/falta (el saque inicial de mitad no consume).
function MatchClock:tick(dt: number, state: string, stoppageEligible: boolean?)
	if RUNNING[state] then
		self:_advance(dt)
	elseif STOPPABLE[state] and stoppageEligible then
		local remaining = self.stoppageCap - self.stoppageUsed
		if remaining > 0 then
			local used = math.min(dt, remaining)
			self.stoppageUsed += used
			-- Si se agota durante este dt, el resto corre.
			if dt > used then
				self:_advance(dt - used)
			end
		else
			self:_advance(dt)
		end
	end
end

function MatchClock:_advance(dt: number)
	local limit = self.half * self.halfDuration
	local nextT = self.elapsed + dt
	-- Ajuste contra el error acumulado de coma flotante (evita mitades atascadas en 149,9999 s).
	if nextT >= limit - 1e-6 then
		nextT = limit
	end
	self.elapsed = nextT
end

function MatchClock:halfOver(): boolean
	return self.elapsed >= self.half * self.halfDuration
end

function MatchClock:startSecondHalf()
	self.half = 2
	self.elapsed = math.max(self.elapsed, self.halfDuration)
end

function MatchClock:isFullTime(): boolean
	return self.half == 2 and self.elapsed >= 2 * self.halfDuration
end

function MatchClock:isGoldenMinute(): boolean
	return self.elapsed >= self.goldenMinuteStart and self.elapsed < 2 * self.halfDuration
end

-- Texto mm:ss del tiempo jugado.
function MatchClock.format(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

return MatchClock
