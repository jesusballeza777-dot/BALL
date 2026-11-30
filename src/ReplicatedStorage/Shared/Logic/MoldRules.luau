--!strict
-- MoldRules: reglas puras de los MOLDES del prompt 24 «Los del Estante» (U-11). Sin servicios de Roblox.
-- Datos en Config.Molds. Un molde cambia la cabeza y los apéndices; del cuello hacia abajo es el cuerpo del M-00
-- y la hitbox es la misma para todos (QA-05 / QA-46). La economía (precios, obtención) se decide al final.
local MoldRules = {}

-- Datos de un molde con su herencia (variantes VR-xx y conjuntos CJ-xx parten de su molde base).
function MoldRules.spec(id: string, cfg)
	local M = cfg.Molds.List
	local d = M[id]
	if not d then
		d = M[cfg.Molds.Default]
		id = cfg.Molds.Default
	end
	local out = { id = id }
	if d.base then
		for k, v in M[d.base] do
			out[k] = v
		end
		out.baseId = d.base
	end
	for k, v in d do
		out[k] = v
	end
	-- [C-17] Las versiones de partido (matchColors, matchAcc) se heredan del molde base campo a campo; si la variante
	-- redefine un color sin dar su versión neutra, la del base deja de valer (era para el color del base).
	if d.base then
		for _, key in { "matchColors", "matchAcc" } do
			local merged = {}
			for k, v in M[d.base][key] or {} do
				if d[k] == nil then
					merged[k] = v
				end
			end
			for k, v in d[key] or {} do
				merged[k] = v
			end
			out[key] = if next(merged) then merged else nil
		end
	end
	out.id = id
	return out
end

-- Con el interruptor apagado, cualquier molde se trata como el M-00 (el juego queda como antes).
function MoldRules.effective(id: string?, switchOn: boolean, cfg): string
	if not switchOn or type(id) ~= "string" or not cfg.Molds.List[id] then
		return cfg.Molds.Default
	end
	return id
end

-- [QA-46] Envolvente: las medidas (altura total, ancho total, cola por detrás, apéndice plegado) caben.
function MoldRules.withinEnvelope(
	m: { height: number, width: number, tailBack: number?, appendixDepth: number? },
	cfg
): (boolean, string?)
	local E = cfg.Molds.Envelope
	if m.height > E.height + 1e-6 then
		return false, "altura"
	elseif m.width > E.width + 1e-6 then
		return false, "ancho"
	elseif (m.tailBack or 0) > E.tailBack + 1e-6 then
		return false, "cola"
	elseif (m.appendixDepth or 0) > E.appendixDepth + 1e-6 then
		return false, "apendice"
	end
	return true, nil
end

-- [QA-47] Fracción del frontal del torso que tapan las piezas (anchos en studs sobre el torso de 2,2).
function MoldRules.frontCover(widths: { number }, cfg): number
	local torso = cfg.BodyParts.UpperTorso.size[1]
	local sum = 0
	for _, w in widths do
		sum += w
	end
	return sum / torso
end

function MoldRules.frontOk(widths: { number }, cfg): boolean
	return MoldRules.frontCover(widths, cfg) <= cfg.Molds.FrontCoverMax + 1e-9
end

-- [§6.3 / QA-54] Qué hace un sombrero en este molde: "Encima", "Aplasta" o "Incompatible".
function MoldRules.hatRule(id: string, cfg): string
	return MoldRules.spec(id, cfg).hats or "Encima"
end

-- [§4 / QA-49] Accesorios de serie que caben en partido junto a los que lleva el jugador.
function MoldRules.matchAccessories(id: string, playerCount: number, cfg): number
	local acc = MoldRules.spec(id, cfg).acc
	local n = if type(acc) == "table" then #acc else 0
	return math.max(0, math.min(n, cfg.Molds.MatchAccessories - playerCount))
end

-- [§6.7 / QA-55] Apéndice mayor desplegado solo fuera del juego activo.
local OPEN_CONTEXTS =
	{ Entrada = true, Gol = true, Celebracion = true, Vestidor = true, Presentacion = true, Final = true }
function MoldRules.appendixOpen(context: string): boolean
	return OPEN_CONTEXTS[context] == true
end

-- [§6.9 / QA-59] La utilería de mano solo se ve en gestos, celebraciones, poses y el Vestidor.
local PROP_CONTEXTS = { Gesto = true, Celebracion = true, Pose = true, Vestidor = true }
function MoldRules.propVisible(id: string, context: string, cfg): boolean
	return MoldRules.spec(id, cfg).prop ~= nil and PROP_CONTEXTS[context] == true
end

-- [Validación en el servidor] ¿Se puede equipar este molde? (existe e interruptor encendido; la posesión se
-- decidirá con la economía: por ahora todos están disponibles).
function MoldRules.canEquip(id: any, switchOn: boolean, cfg): (boolean, string?)
	if type(id) ~= "string" or not cfg.Molds.List[id] then
		return false, "no existe"
	end
	if not switchOn and id ~= cfg.Molds.Default then
		return false, "moldes apagados"
	end
	return true, nil
end

-- ── [C-17] Colores de partido ────────────────────────────────────────────────────────────────────────
-- Color "#RRGGBB" o Color3 (R, G, B en 0..1) → r, g, b en 0..1.
function MoldRules.rgb(c: any): (number, number, number)
	if type(c) == "string" then
		local h = string.gsub(c, "#", "")
		return tonumber(string.sub(h, 1, 2), 16) / 255,
			tonumber(string.sub(h, 3, 4), 16) / 255,
			tonumber(string.sub(h, 5, 6), 16) / 255
	end
	return c.R, c.G, c.B
end

local function linear(u: number): number
	return if u <= 0.04045 then u / 12.92 else ((u + 0.055) / 1.055) ^ 2.4
end

-- CIE L*a*b* (D65) de un color sRGB.
function MoldRules.lab(c: any): (number, number, number)
	local r, g, b = MoldRules.rgb(c)
	r, g, b = linear(r), linear(g), linear(b)
	local x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	local y = 0.2126 * r + 0.7152 * g + 0.0722 * b
	local z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	local function f(t: number): number
		return if t > 0.008856 then t ^ (1 / 3) else 7.787 * t + 16 / 116
	end
	local fx, fy, fz = f(x), f(y), f(z)
	return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)
end

-- ΔE*ab (CIE76): distancia en L*a*b*.
function MoldRules.deltaE(c1: any, c2: any): number
	local l1, a1, b1 = MoldRules.lab(c1)
	local l2, a2, b2 = MoldRules.lab(c2)
	return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
end

-- Colores de equipo contra los que se mide (Config.Teams × Molds.TeamRefs: normal y daltonismo).
function MoldRules.teamRefs(cfg): { { name: string, color: any } }
	local out = {}
	local keys = {}
	for k in cfg.Teams do
		table.insert(keys, k)
	end
	table.sort(keys)
	for _, k in keys do
		for _, field in cfg.Molds.TeamRefs do
			table.insert(out, { name = cfg.Teams[k].name .. "." .. field, color = cfg.Teams[k][field] })
		end
	end
	return out
end

local function isHex(v: any): boolean
	return type(v) == "string" and string.match(v, "^#%x%x%x%x%x%x$") ~= nil
end

-- Color efectivo en partido de un campo del molde ("jacket") o de un accesorio ("acc:bufanda").
function MoldRules.matchColor(id: string, field: string, cfg): string?
	local s = MoldRules.spec(id, cfg)
	local kind = string.match(field, "^acc:(.+)$")
	if kind then
		if s.matchAcc and s.matchAcc[kind] then
			return s.matchAcc[kind]
		end
		for _, a in (if type(s.acc) == "table" then s.acc else {}) do
			local k, col = string.match(a, "^([^:]+):?(.*)$")
			if k == kind then
				return if isHex(col) then col else nil
			end
		end
		return nil
	end
	if s.matchColors and s.matchColors[field] then
		return s.matchColors[field]
	end
	local v = s[field]
	return if isHex(v) then v else nil
end

-- Todos los colores de serie que se ven en partido: campos de color del molde (menos los SerieOnly) y accesorios.
function MoldRules.matchPalette(id: string, cfg): { { field: string, color: string } }
	local s = MoldRules.spec(id, cfg)
	local skip = {}
	for _, f in cfg.Molds.SerieOnly do
		skip[f] = true
	end
	local fields = {}
	for k, v in s do
		if isHex(v) and not skip[k] then
			table.insert(fields, k)
		end
	end
	table.sort(fields)
	for _, a in (if type(s.acc) == "table" then s.acc else {}) do
		table.insert(fields, "acc:" .. string.match(a, "^([^:]+)"))
	end
	local out = {}
	for _, f in fields do
		local c = MoldRules.matchColor(id, f, cfg)
		if c then
			table.insert(out, { field = f, color = c })
		end
	end
	return out
end

-- ΔE mínimo de la paleta de partido frente a los colores de equipo, con el campo y el equipo que lo dan.
function MoldRules.matchMinDeltaE(id: string, cfg): (number, string?, string?)
	local best, bestField, bestRef = math.huge, nil, nil
	local refs = MoldRules.teamRefs(cfg)
	for _, p in MoldRules.matchPalette(id, cfg) do
		for _, r in refs do
			local d = MoldRules.deltaE(p.color, r.color)
			if d < best then
				best, bestField, bestRef = d, p.field, r.name
			end
		end
	end
	return best, bestField, bestRef
end

-- ── [QA-56] Tinta del número: la de mayor contraste WCAG con el fondo de la etiqueta ──────────────────
function MoldRules.luminance(c: any): number
	local r, g, b = MoldRules.rgb(c)
	return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end

function MoldRules.contrast(c1: any, c2: any): number
	local l1, l2 = MoldRules.luminance(c1), MoldRules.luminance(c2)
	return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05)
end

function MoldRules.inkFor(bg: any, cfg): string
	local ink = cfg.Molds.NumberInk
	return if MoldRules.contrast(bg, ink.dark) >= MoldRules.contrast(bg, ink.light) then ink.dark else ink.light
end

-- ── [C-33] ¿Quién manda en el pantalón y las botas? ──────────────────────────────────────────────────
-- "Molde" si el jugador lleva los de salida (o ninguno); "Jugador" si lleva otros del catálogo.
function MoldRules.kitOwner(equipped: string?, starter: string?): string
	if equipped == nil or equipped == starter then
		return "Molde"
	end
	return "Jugador"
end

return MoldRules
