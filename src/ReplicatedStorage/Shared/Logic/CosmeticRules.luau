--[[
	CosmeticRules — reglas de personalización (DOC 12 §12.2, §12.12, §12.13; DOC 08 QA-05).

	· Validación en el servidor: propiedad y compatibilidad de la ranura.
	· En partido: torso frontal y manoplas siempre del equipo; ≤ 3 accesorios que no sobresalgan
	  más de 0,3 studs; efectos solo en entrada, gol y celebración; alta legibilidad los oculta.
	· CosmeticRenderer: CanCollide/CanQuery/CanTouch = false y Massless = true.
	· Ninguna compra da velocidad, fuerza, resistencia, agarre, alcance, recuperación, colisión,
	  control ni clasificación (DOC 12 §12.13). QA-05 lo verifica en cada versión.
]]

local Catalog = require(script.Parent.Parent.CatalogDefinitions)

local CosmeticRules = {}

local ACCESSORY_SLOTS = {}
for _, s in Catalog.AccessorySlots do
	ACCESSORY_SLOTS[s] = true
end
CosmeticRules.AccessorySlotSet = ACCESSORY_SLOTS

local VALID_SLOTS = {}
for _, s in Catalog.Slots do
	VALID_SLOTS[s] = true
end

-- Contextos en los que se muestran efectos (DOC 12 §12.2).
CosmeticRules.EffectContexts = { entrada = true, gol = true, celebracion = true }

-- Zonas reservadas al equipo (DOC 12 §12.2 + D-07).
CosmeticRules.ReservedZones = { "TorsoFrontal", "ManoIzquierda", "ManoDerecha" }

local function toSet(list)
	local s = {}
	for _, v in list do
		s[v] = true
	end
	return s
end

-- Cuenta accesorios equipados.
function CosmeticRules.accessoryCount(equipped: { [string]: string }): number
	local n = 0
	for slot, id in equipped do
		if ACCESSORY_SLOTS[slot] and id ~= nil and id ~= "" then
			n += 1
		end
	end
	return n
end

--[[
	¿Puede equipar `itemId` en `slot`? Devuelve (ok, motivo).
	`owned` es una lista de itemIds; `equipped` el mapa actual.
]]
function CosmeticRules.canEquip(owned: { string }, equipped: { [string]: string }, slot: string, itemId: string?, maxAccessories: number): (boolean, string?)
	if type(slot) ~= "string" or not VALID_SLOTS[slot] then
		return false, "ranura"
	end
	if itemId == nil or itemId == "" then
		return true, nil -- desequipar siempre se puede
	end
	if type(itemId) ~= "string" then
		return false, "dato"
	end
	local item = Catalog.get(itemId)
	if not item then
		return false, "inexistente"
	end
	if item.slot ~= slot then
		return false, "ranura_incompatible"
	end
	if not table.find(owned, itemId) then
		return false, "no_propio"
	end
	if ACCESSORY_SLOTS[slot] and (equipped[slot] == nil or equipped[slot] == "") then
		if CosmeticRules.accessoryCount(equipped) >= maxAccessories then
			return false, "max_accesorios"
		end
	end
	return true, nil
end

-- Sanea un mapa equipado completo (al cargar un conjunto o un perfil antiguo).
function CosmeticRules.sanitizeEquipped(owned: { string }, equipped: { [string]: any }, maxAccessories: number)
	local clean: { [string]: string } = {}
	local ownedSet = toSet(owned)
	local accessories = 0
	-- Orden estable para que el límite de accesorios sea determinista.
	for _, slot in Catalog.Slots do
		local id = equipped[slot]
		if type(id) == "string" and id ~= "" then
			local item = Catalog.get(id)
			if item and item.slot == slot and ownedSet[id] then
				if ACCESSORY_SLOTS[slot] then
					if accessories < maxAccessories then
						accessories += 1
						clean[slot] = id
					end
				else
					clean[slot] = id
				end
			end
		end
	end
	return clean
end

-- Codifica/decodifica el equipamiento para un atributo de Roblox (los atributos no admiten tablas).
function CosmeticRules.encode(equipped: { [string]: string }): string
	local parts = {}
	for _, slot in Catalog.Slots do
		local id = equipped[slot]
		if id and id ~= "" then
			table.insert(parts, slot .. "=" .. id)
		end
	end
	return table.concat(parts, ";")
end

function CosmeticRules.decode(s: string?): { [string]: string }
	local out = {}
	if type(s) ~= "string" then
		return out
	end
	for pair in string.gmatch(s, "[^;]+") do
		local slot, id = string.match(pair, "^([%w_]+)=([%w_]+)$")
		if slot and id and VALID_SLOTS[slot] and Catalog.get(id) then
			out[slot] = id
		end
	end
	return out
end

-- ¿Se muestra este efecto en este contexto? (DOC 12 §12.2)
function CosmeticRules.effectVisible(context: string, highLegibility: boolean): boolean
	if highLegibility then
		return false
	end
	return CosmeticRules.EffectContexts[context] == true
end

--[[
	QA-05: propiedades físicas obligatorias de toda pieza cosmética.
	Se aplica a instancias reales (BasePart) en el cliente y se comprueba en las pruebas.
]]
CosmeticRules.PartProperties = {
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	Massless = true,
	Anchored = false,
	CastShadow = false,
}

function CosmeticRules.sanitizePart(part: any)
	for prop, value in CosmeticRules.PartProperties do
		part[prop] = value
	end
	return part
end

function CosmeticRules.isPartCompliant(part: any): boolean
	for prop, value in CosmeticRules.PartProperties do
		if prop ~= "CastShadow" and part[prop] ~= value then
			return false
		end
	end
	return true
end

-- Comprueba que un accesorio no sobresale más de lo permitido respecto a su ancla.
function CosmeticRules.withinProtrusion(extent: number, allowed: number): boolean
	return extent <= allowed + 1e-6
end

--[[
	Silueta base del Blandito en reposo (studs; suelo en y = 0; mira a −Z): cabeza de 2,9,
	manoplas de 1,2 a ±1,5. Los accesorios no pueden sobresalir de ella más de 0,3 studs.
]]
CosmeticRules.EnvelopeMin = Vector3.new(-2.1, 0, -1.45)
CosmeticRules.EnvelopeMax = Vector3.new(2.1, 6.3, 1.45)

-- Semiextensiones de la caja envolvente (alineada con los ejes) de una pieza girada: |R|·h.
function CosmeticRules.rotatedHalfExtents(rotation: CFrame, half: Vector3): Vector3
	local r = rotation
	local x, y, z = r.XVector, r.YVector, r.ZVector -- columnas de R
	return Vector3.new(
		math.abs(x.X) * half.X + math.abs(y.X) * half.Y + math.abs(z.X) * half.Z,
		math.abs(x.Y) * half.X + math.abs(y.Y) * half.Y + math.abs(z.Y) * half.Z,
		math.abs(x.Z) * half.X + math.abs(y.Z) * half.Y + math.abs(z.Z) * half.Z
	)
end

--[[
	Escala uniforme (respecto al centro de la parte ancla) para que ninguna pieza del accesorio
	sobresalga más de `allowed` studs de la silueta base (DOC 12 §12.2). Exacta para piezas giradas.
	rec = { {part = nombre de la parte ancla, size = Vector3, offset = CFrame}, ... }
	restParts = BlanditoRig.Parts (centros en reposo).
]]
function CosmeticRules.protrusionScale(rec, restParts, allowed: number): number
	local lo = CosmeticRules.EnvelopeMin - Vector3.one * allowed
	local hi = CosmeticRules.EnvelopeMax + Vector3.one * allowed
	local s = 1
	for _, r in rec do
		local def = restParts[r.part]
		if def then
			local a = def.pos
			local d = r.offset.Position
			local e = CosmeticRules.rotatedHalfExtents(r.offset.Rotation, r.size / 2)
			for _, axis in { "X", "Y", "Z" } do
				local ai, di, ei = (a :: any)[axis], (d :: any)[axis], (e :: any)[axis]
				local maxR, minR = di + ei, di - ei -- relativo al ancla
				local hiR, loR = (hi :: any)[axis] - ai, (lo :: any)[axis] - ai
				if maxR > hiR and maxR > 1e-6 and hiR > 0 then
					s = math.min(s, hiR / maxR)
				end
				if minR < loR and minR < -1e-6 and loR < 0 then
					s = math.min(s, loR / minR)
				end
			end
		end
	end
	return math.max(s, 0.05)
end

return CosmeticRules
