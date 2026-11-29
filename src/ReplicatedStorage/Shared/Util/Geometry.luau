--[[
	Geometry — utilidades matemáticas puras (sin servicios) usadas por el servidor y el cliente.
]]

local Geometry = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
Geometry.flat = flat

function Geometry.flatUnit(v: Vector3): Vector3
	local f = flat(v)
	if f.Magnitude < 1e-4 then
		return Vector3.zero
	end
	return f.Unit
end

-- Ángulo en grados entre dos vectores (0..180). Devuelve 180 si alguno es nulo.
function Geometry.angleBetween(a: Vector3, b: Vector3): number
	if a.Magnitude < 1e-5 or b.Magnitude < 1e-5 then
		return 180
	end
	local d = math.clamp(a.Unit:Dot(b.Unit), -1, 1)
	return math.deg(math.acos(d))
end

-- Ángulo horizontal (plano XZ) entre dos vectores.
function Geometry.flatAngle(a: Vector3, b: Vector3): number
	return Geometry.angleBetween(flat(a), flat(b))
end

-- ¿Está `point` dentro del cono con origen `origin`, eje `axis`, semiapertura `halfAngleDeg` y alcance `range`?
-- `radius` permite medir hasta la superficie de una esfera (el balón).
function Geometry.inCone(
	origin: Vector3,
	axis: Vector3,
	point: Vector3,
	halfAngleDeg: number,
	range: number,
	radius: number?
)
	local r = radius or 0
	local to = point - origin
	local dist = to.Magnitude - r
	if dist > range then
		return false, dist, 180
	end
	if to.Magnitude <= r + 0.05 then
		return true, 0, 0 -- dentro de la esfera: siempre válido
	end
	-- Ampliación angular por el tamaño del objetivo: una esfera grande se "ve" más ancha.
	local widen = if r > 0 then math.deg(math.asin(math.clamp(r / to.Magnitude, 0, 1))) else 0
	local ang = Geometry.flatAngle(axis, to)
	return ang <= halfAngleDeg + widen, math.max(dist, 0), ang
end

-- Punto más cercano de una caja orientada (CFrame + tamaño) a un punto.
function Geometry.closestPointOnBox(cf: CFrame, size: Vector3, point: Vector3): Vector3
	local localP = cf:PointToObjectSpace(point)
	local h = size / 2
	local clamped =
		Vector3.new(math.clamp(localP.X, -h.X, h.X), math.clamp(localP.Y, -h.Y, h.Y), math.clamp(localP.Z, -h.Z, h.Z))
	return cf:PointToWorldSpace(clamped)
end

-- Cruce de plano de portería: el balón ENTERO cruza (DOC 02 §2.5).
-- `goalX` es la línea de gol (coordenada local), `dir` es +1 o -1 (hacia dentro de la portería).
function Geometry.ballFullyCrossed(
	localPos: Vector3,
	radius: number,
	goalX: number,
	dir: number,
	halfWidth: number,
	height: number,
	floorY: number
)
	local depth = (localPos.X - goalX) * dir
	if depth < radius then
		return false
	end
	if math.abs(localPos.Z) > halfWidth then
		return false
	end
	if localPos.Y - floorY > height then
		return false
	end
	return true
end

-- Velocidad inicial para un tiro parabólico de `from` a `to` con un tiempo de vuelo dado.
function Geometry.ballisticVelocity(from: Vector3, to: Vector3, flightTime: number, gravity: number): Vector3
	local d = to - from
	local vx = d.X / flightTime
	local vz = d.Z / flightTime
	local vy = (d.Y + 0.5 * gravity * flightTime * flightTime) / flightTime
	return Vector3.new(vx, vy, vz)
end

-- Muestras de una trayectoria balística (para el arco visible de la catapulta).
function Geometry.sampleArc(origin: Vector3, velocity: Vector3, gravity: number, steps: number, dt: number): { Vector3 }
	local pts = table.create(steps)
	for i = 1, steps do
		local t = i * dt
		pts[i] = origin + velocity * t + Vector3.new(0, -0.5 * gravity * t * t, 0)
	end
	return pts
end

function Geometry.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Geometry.yawCFrame(pos: Vector3, look: Vector3): CFrame
	local f = Geometry.flatUnit(look)
	if f.Magnitude < 0.5 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, pos + f)
end

-- Rota un vector en el plano XZ por `deg` grados.
function Geometry.rotateY(v: Vector3, deg: number): Vector3
	local r = math.rad(deg)
	local c, s = math.cos(r), math.sin(r)
	return Vector3.new(v.X * c - v.Z * s, v.Y, v.X * s + v.Z * c)
end

return Geometry
