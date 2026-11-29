--[[
	Chain — cadenas, murallas y látigo (DOC 02 §2.4 Vol. I; DOC 02 §2.14 Vol. II; DOC 06 §6.6 FormationSystem).

	Cadena (2 a 4): cada eslabón es un muelle de 3 studs. Un eslabón agarrado a una estructura es un ancla y
	        la cadena gira a su alrededor. Se rompe si un eslabón suelta, si alguien se queda sin
	        resistencia o si un placaje en carrera golpea un eslabón central.
	Muralla: se ACTIVA SOLA con 2+ enlazados moviéndose a menos de 4 studs/s (o con la fila 11 de la matriz,
	        Compañero + Rival). Gasta 1,5×, dura como máximo 4 s y después se suelta (QA-17) con 3 s de
	        enfriamiento. Se rompe con un placaje doble. Prohibida en el área propia (falta).
	Látigo: si el ancla gira en sprint (o pulsa «Lanzar»), el último eslabón sale despedido hasta 1,5× la
	        velocidad de sprint (PH-62) en estado Lanzado.
]]

local Chain = {}

local ctx, Config, ChainLogic, FoulRules, Geometry

local formed: { [string]: boolean } = {} -- cadenas ya anunciadas
local candidates: { [string]: boolean } = {} -- cadenas ya propuestas como técnica (Techniques las confirma)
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
	ctx.Bus.fire("TechniqueCandidate", { actor = starter or members[1], technique = "Muralla", wall = wall })
end

-- Suelta los eslabones compañero-compañero de un miembro (la cadena se deshace en él).
local function releaseLinks(m)
	for _, h in m.hands do
		if h.state == "Sujetando" and h.kind == "Companero" then
			ctx.Grab.release(h, { silent = true })
		end
	end
	for _, h in table.clone(m.heldBy) do
		if ctx.Actors.teammates(h.owner, m) or m.match == nil then
			ctx.Grab.release(h, { silent = true })
		end
	end
end
Chain.releaseLinks = releaseLinks

local function endWall(wall, reason: string)
	local idx = table.find(walls, wall)
	if not idx then
		return
	end
	table.remove(walls, idx)
	local t = now()
	wall.ended = true
	wall.endedAt = t
	for _, m in wall.members do
		if m.wall == wall then
			m.wall = nil
			m.wallCooldown = t + Config.Wall.Cooldown
			ctx.Actors.setAttr(m, "Wall", false)
		end
	end
	-- QA-17: «se suelta a los 4 s». La muralla agotada (tiempo o resistencia) deshace la cadena.
	if reason == "tiempo" or reason == "resistencia" then
		for _, m in wall.members do
			if not m.removed then
				releaseLinks(m)
			end
		end
	end
	ctx.Bus.fire("WallEnd", { members = wall.members, reason = reason })
end

-- Un placaje en carrera sobre un eslabón central rompe la cadena (DOC 02 §2.14).
function Chain.breakAt(actor, reason: string)
	if actor.chain and actor.chain.role == "centro" then
		releaseLinks(actor)
		ctx.Bus.fire("ChainBroken", { actor = actor, reason = reason })
	end
end

function Chain.breakWall(actor, reason: string)
	if actor.wall then
		endWall(actor.wall, reason)
	end
end

-- Ancla de la cadena: el eslabón agarrado a una estructura; si no hay, `actor`.
local function anchorOf(members, fallback)
	for _, m in members do
		for _, h in m.hands do
			if h.state == "Sujetando" and h.kind == "Estructura" then
				return m
			end
		end
	end
	return fallback
end

--[[
	Látigo (PH-62): el último eslabón (el más lejano del ancla) sale despedido a 1,5× la velocidad de sprint,
	en la dirección tangencial al giro, y pasa a estado Lanzado.
]]
function Chain.whip(actor, edges, dir: Vector3?)
	local farId, hops = ChainLogic.farthest(edges, actor.id)
	if not farId or hops < 1 then
		return false
	end
	local map = byId(actor.match)
	local far = map[farId]
	if not far or far.removed then
		return false
	end
	local n = hops + 1
	releaseLinks(far)
	local radial = Geometry.flatUnit(far.root.Position - actor.root.Position)
	local tangent = Vector3.new(-radial.Z, 0, radial.X)
	local f = if dir and dir.Magnitude > 0.5 then Geometry.flatUnit(dir) else tangent
	if f.Magnitude < 0.5 then
		f = Geometry.flatUnit(actor.root.CFrame.LookVector)
	end
	local speed = ChainLogic.whipSpeed(Config.Body.SprintSpeed, Config)
	ctx.Body.launch(far, f * speed + Vector3.new(0, Config.Chain.WhipUp, 0), "latigo")
	ctx.Bus.fire("Whip", { actor = actor, target = far, size = n })
	ctx.Bus.fire("TechniqueCandidate", {
		actor = actor,
		technique = "Latigo",
		members = actor.chain and actor.chain.members,
		releaseSpeed = speed,
	})
	return true
end

-- «Lanzar» dentro de una cadena: el ancla dispara el látigo hacia donde mira (E-07).
function Chain.tryWhip(actor): boolean
	if not actor.chain or actor.chain.size < Config.Chain.TechniqueMinMembers then
		return false
	end
	local anchor = anchorOf(actor.chain.members, actor)
	if anchor ~= actor then
		return false
	end
	return Chain.whip(actor, Chain.edgesFor(actor.match), nil)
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
			end
			-- [Vol. III §2.20] Candidato a técnica «Cadena»: 3+ eslabones durante 1 s, o 2 que recuperan el balón.
			if size >= Config.Mastery.Rules.Cadena.recoverLinks and not candidates[key2] then
				candidates[key2] = true
				ctx.Bus.fire(
					"TechniqueCandidate",
					{ actor = members[1], technique = "Cadena", members = members, key = key2 }
				)
			end
			-- Muralla activa (fila 11): un eslabón sujeta a un rival.
			if not members[1].wall then
				for _, m in members do
					if holdsRival(m) then
						startWall(members, "activa", m)
						break
					end
				end
			end
			-- Muralla automática (§2.14): 2+ enlazados casi quietos (< 4 studs/s).
			if not members[1].wall and size >= Config.Wall.MinMembers then
				local speeds = {}
				local cooldownUntil = 0
				for _, m in members do
					table.insert(speeds, m.speed or 0)
					cooldownUntil = math.max(cooldownUntil, m.wallCooldown or 0)
				end
				members[1].wallStillSince = members[1].wallStillSince or t
				if ChainLogic.wallShouldStart(speeds, t, cooldownUntil, Config) then
					if t - members[1].wallStillSince >= 0.35 then
						startWall(members, "quietos", members[1])
					end
				else
					members[1].wallStillSince = t
				end
			end
			-- Sin resistencia, el eslabón suelta (§2.14).
			for _, m in members do
				if m.stamina <= 0 then
					releaseLinks(m)
				end
			end
			-- Látigo automático: el ancla gira en sprint.
			if size >= Config.Chain.TechniqueMinMembers then
				local anchor = anchorOf(members, nil)
				for _, m in members do
					local look = Geometry.flatUnit(m.root.CFrame.LookVector)
					local prev = m.prevLook
					m.prevLook = look
					local lead = anchor or (if m.sprinting then m else nil)
					if lead == m and prev and m.sprinting then
						local yawRate = Geometry.angleBetween(prev, look) / math.max(_dt, 1e-3)
						if yawRate > Config.Chain.WhipTurnRateDeg then
							Chain.whip(m, edges, nil)
							break
						end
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
		candidates = {}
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
		local finished, why =
			ChainLogic.wallShouldEnd(wall.since, t, if alive > 0 then minStamina else 0, alive, Config)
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
