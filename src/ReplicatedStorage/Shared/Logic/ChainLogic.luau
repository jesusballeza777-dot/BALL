--[[
	ChainLogic — cadena y muralla como grafo (DOC 02 §2.4).

	Cadena: de 2 a 4 jugadores. Los extremos dan alcance y el centro, estabilidad.
	Sirve para rescatar el balón, sujetar a quien cae o hacer de látigo.
	Muralla: dura como máximo 4 s y drena resistencia a 1,5×. Un placaje doble la rompe y está
	prohibida en el área propia.

	Nodos = jugadores; aristas = una mano de un jugador sobre un compañero.
]]

local ChainLogic = {}

-- Componentes conexas a partir de una lista de aristas {a, b}.
function ChainLogic.components(edges: { { any } })
	local adj = {}
	local function link(a, b)
		adj[a] = adj[a] or {}
		adj[a][b] = true
	end
	for _, e in edges do
		if e[1] ~= e[2] then
			link(e[1], e[2])
			link(e[2], e[1])
		end
	end
	local seen = {}
	local comps = {}
	for node in adj do
		if not seen[node] then
			local comp = { members = {}, degree = {} }
			local stack = { node }
			seen[node] = true
			while #stack > 0 do
				local n = table.remove(stack)
				table.insert(comp.members, n)
				local d = 0
				for nb in adj[n] do
					d += 1
					if not seen[nb] then
						seen[nb] = true
						table.insert(stack, nb)
					end
				end
				comp.degree[n] = d
			end
			table.insert(comps, comp)
		end
	end
	return comps
end

-- Extremos (grado 1) y centro (grado ≥ 2) de una cadena.
function ChainLogic.roles(comp)
	local extremes, centers = {}, {}
	for _, m in comp.members do
		if (comp.degree[m] or 0) >= 2 then
			table.insert(centers, m)
		else
			table.insert(extremes, m)
		end
	end
	return extremes, centers
end

-- ¿Añadir la arista a–b haría una cadena de más de `max` miembros?
function ChainLogic.wouldExceed(edges: { { any } }, a: any, b: any, max: number): boolean
	local test = table.clone(edges)
	table.insert(test, { a, b })
	for _, comp in ChainLogic.components(test) do
		if #comp.members > max then
			return true
		end
	end
	return false
end

-- Extremo opuesto a `from` (el más lejano en saltos) para el látigo.
function ChainLogic.farthest(edges: { { any } }, from: any)
	local adj = {}
	for _, e in edges do
		adj[e[1]] = adj[e[1]] or {}
		adj[e[2]] = adj[e[2]] or {}
		table.insert(adj[e[1]], e[2])
		table.insert(adj[e[2]], e[1])
	end
	if not adj[from] then
		return nil, 0
	end
	local dist = { [from] = 0 }
	local queue = { from }
	local best, bestD = from, 0
	local head = 1
	while head <= #queue do
		local n = queue[head]
		head += 1
		for _, nb in adj[n] do
			if dist[nb] == nil then
				dist[nb] = dist[n] + 1
				if dist[nb] > bestD then
					best, bestD = nb, dist[nb]
				end
				table.insert(queue, nb)
			end
		end
	end
	return best, bestD
end

-- Estado de la muralla para un instante (puro).
function ChainLogic.wallShouldEnd(since: number, now: number, minStamina: number, chainSize: number, cfg): (boolean, string?)
	if now - since >= cfg.Wall.MaxDuration then
		return true, "tiempo"
	end
	if minStamina <= 0 then
		return true, "resistencia"
	end
	if chainSize < cfg.Chain.MinMembers then
		return true, "cadena_rota"
	end
	return false, nil
end

return ChainLogic
