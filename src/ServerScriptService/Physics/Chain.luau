--[[
	Chain — cadena, muralla y látigo (DOC 02 §2.4).

	Cadena: de 2 a 4 jugadores. Los extremos dan alcance y el centro, estabilidad.
	        Sirve para rescatar el balón, sujetar a quien cae o hacer de látigo.
	Muralla: dura como máximo 4 s y drena resistencia a 1,5×. Un placaje doble la rompe y está
	        prohibida en el área propia. Se activa al "afianzarse" (botón de placaje dentro de una
	        cadena) o al sujetar a un rival mientras se está enganchado a un compañero
	        (matriz: Compañero + Rival = Muralla activa).
	Látigo: el extremo de una cadena de 3+ suelta en movimiento → el extremo opuesto sale disparado.
]]

local Chain = {}

local ctx, Config, ChainLogic, FoulRules, Geometry

local formed: { [string]: boolean } = {} -- cadenas ya contadas como técnica
local walls: { any } = {}

function Chain.init(c)
	ctx = c
	Config = c.Config
	ChainLogic = require(c.Shared.Logic.ChainLogic)
	FoulRules = require(c.Shared.Logic.FoulRules)
	Geometry = require(c.Shared.Util.Geometry)
end

local function now()
	return os.clock()
end

-- Aristas compañero-compañero de un partido (o del vestuario si match == nil).
function Chain.edgesFor(match)
	local edges = {}
	for _, a in ctx.Actors.all() do
		if a.match == match and not a.removed then
			for _, hand in a.hands do
				if hand.state == "Sujetando" and hand.kind == "Companero" and hand.target and a.catapultRole == nil then
					table.insert(edges, { a.id, hand.target.id })
				end
			end
		end
	end
	return edges
end

local function byId(match)
	local map = {}
	for _, a in ctx.Actors.all() do
		if a.match == match then
			map[a.id] = a
		end
	end
	return map
end

local function holdsRival(actor): boolean
	for _, hand in actor.hands do
		if hand.state == "Sujetando" and hand.kind == "Rival" then
			return true
		end
	end
	return false
end

local function startWall(members, reason: string, starter)
	local t = now()
	for _, m in members do
		if m.wall or t < (m.wallCooldown or 0) then
			return
		end
	end
	local wall = { members = members, since = t, reason = reason, fouled = false }
	for _, m in members do
		m.wall = wall
		ctx.Actors.setAttr(m, "Wall", true)
	end
	table.insert(walls, wall)
	ctx.Bus.fire("WallStart", { members = members, starter = starter })
	ctx.Bus.fire("Technique", { actor = starter or members[1], technique = "Muralla" })
end

local function endWall(wall, reason: string)
	local idx = table.find(walls, wall)
	if not idx then
		return
	end
	table.remove(walls, idx)
	local t = now()
	for _, m in wall.members do
		if m.wall == wall then
			m.wall = nil
			m.wallCooldown = t + Config.Wall.Cooldown
			ctx.Actors.setAttr(m, "Wall", false)
		end
	end
	ctx.Bus.fire("WallEnd", { members = wall.members, reason = reason })
end

-- Botón de placaje dentro de una cadena = afianzarse (muralla).
function Chain.brace(actor)
	if not actor.chain or actor.chain.size < Config.Chain.MinMembers or actor.wall then
		return
	end
	startWall(actor.chain.members, "afianzar", actor)
end

function Chain.breakWall(actor, reason: string)
	if actor.wall then
		endWall(actor.wall, reason)
	end
end

-- Látigo: lanza al extremo opuesto de la cadena.
function Chain.whip(actor, edges, dir: Vector3)
	local farId, hops = ChainLogic.farthest(edges, actor.id)
	if not farId or hops < 2 then
		return
	end
	local map = byId(actor.match)
	local far = map[farId]
	if not far then
		return
	end
	local n = hops + 1
	-- Soltar todos los eslabones de esa cadena.
	for _, id in { farId } do
		local a = map[id]
		if a then
			for _, h in a.hands do
				if h.kind == "Companero" and h.state == "Sujetando" then
					ctx.Grab.release(h, { silent = true })
				end
			end
		end
	end
	for _, h in table.clone(far.heldBy) do
		if ctx.Actors.teammates(h.owner, far) or far.match == nil then
			ctx.Grab.release(h, { silent = true })
		end
	end
	local f = Geometry.flatUnit(dir)
	if f.Magnitude < 0.5 then
		f = Geometry.flatUnit(actor.root.CFrame.LookVector)
	end
	local speed = Config.Chain.WhipBaseSpeed + Config.Chain.WhipPerMember * math.max(n - 2, 0)
	ctx.Ownership.claimFor(far, "latigo", 1.2)
	far.root.AssemblyLinearVelocity = f * speed + Vector3.new(0, Config.Chain.WhipUp, 0)
	ctx.Body.setState(far, "Aire")
	far.minVy = 0
	ctx.Bus.fire("Whip", { actor = actor, target = far, size = n })
	ctx.Bus.fire("Technique", { actor = actor, technique = "Latigo" })
end

function Chain.step(_dt: number)
	local t = now()
	-- Agrupar por partido.
	local matches = { [false] = true }
	for _, a in ctx.Actors.all() do
		if a.match then
			matches[a.match] = true
		end
	end
	for key in matches do
		local match = if key == false then nil else key
		local edges = Chain.edgesFor(match)
		local map = byId(match)
		local inChain = {}
		for _, comp in ChainLogic.components(edges) do
			local members = {}
			for _, id in comp.members do
				if map[id] then
					table.insert(members, map[id])
				end
			end
			table.sort(members, function(a, b)
				return a.id < b.id
			end)
			local size = #members
			local ids = {}
			for _, m in members do
				table.insert(ids, tostring(m.id))
			end
			local key2 = table.concat(ids, ",")
			for _, m in members do
				inChain[m] = true
				local role = if (comp.degree[m.id] or 0) >= 2 then "centro" else "extremo"
				m.chain = { size = size, role = role, members = members, key = key2 }
				ctx.Actors.setAttr(m, "Chain", size)
				ctx.Actors.setAttr(m, "ChainRole", role)
			end
			if size >= Config.Chain.TechniqueMinMembers and not formed[key2] then
				formed[key2] = true
				ctx.Bus.fire("ChainFormed", { members = members })
				ctx.Bus.fire("Technique", { actor = members[1], technique = "Cadena", members = members })
			end
			-- Muralla activa: un eslabón sujeta a un rival.
			if not members[1].wall then
				for _, m in members do
					if holdsRival(m) then
						startWall(members, "activa", m)
						break
					end
				end
			end
		end
		for _, a in ctx.Actors.all() do
			if a.match == match and a.chain and not inChain[a] then
				a.chain = nil
				ctx.Actors.setAttr(a, "Chain", 0)
				ctx.Actors.setAttr(a, "ChainRole", "")
			end
		end
	end
	-- Limpiar memoria de cadenas antiguas de vez en cuando.
	if math.random() < 0.002 then
		formed = {}
	end

	-- Muros activos: duración, resistencia, cadena rota y área propia.
	for _, wall in table.clone(walls) do
		local minStamina = math.huge
		local alive = 0
		for _, m in wall.members do
			if not m.removed and m.chain then
				alive += 1
				minStamina = math.min(minStamina, m.stamina)
			end
		end
		local finished, why = ChainLogic.wallShouldEnd(wall.since, t, if alive > 0 then minStamina else 0, alive, Config)
		if finished then
			endWall(wall, why :: string)
			continue
		end
		for _, m in wall.members do
			local match = m.match
			if match and not wall.fouled and FoulRules.wallInOwnArea(true, match:isInOwnArea(m)) then
				wall.fouled = true
				ctx.Bus.fire("Foul", { actor = m, kind = "MurallaAreaPropia", position = m.root.Position })
				endWall(wall, "falta")
				break
			end
		end
	end
end

return Chain
