--!strict
--[[
	AppearanceRules — resolvedor ÚNICO de apariencia [U-14] (Biblia «Master Visual & 4D Production»). Lógica pura.

	Un solo camino para decidir qué se dibuja, tanto en el partido (CosmeticRenderer.build) como en el Vestidor
	y los escaparates (Viewport:setLook → buildPreview): mismo molde, mismo equipo y mismo dorsal en inventario,
	vestidor y cancha.

	· Qué molde (con el interruptor `moldes_activos` apagado, siempre el M-00).
	· Versión de partido (zonas reservadas del equipo, colores neutros, ≤ 3 accesorios) o de serie (la lámina).
	· De dónde sale el cuerpo: malla importada si su plantilla existe, maqueta procedural si no. Nunca las dos.
	· Cómo se monta una malla importada sobre el rig real (segmentos rígidos por cercanía en reposo, corrección
	  de la palma al punto de agarre físico) y qué queda pendiente (pliegues con piel).
]]
local Shared = script.Parent.Parent
local MoldRules = require(script.Parent.MoldRules)
local CosmeticRules = require(script.Parent.CosmeticRules)
local AssetRegistry = require(Shared.AssetRegistry)

local AppearanceRules = {}

export type Input = {
	cosmetics: string?, -- atributo "Cosmetics" (equipamiento codificado)
	mold: string?, -- atributo "Mold" (ya validado por el servidor)
	team: string?, -- "A" | "B" | "" (vestuario)
	isBot: boolean?,
	inMatch: boolean?, -- el actor está en un partido
	forceFull: boolean?, -- vista previa: look de serie completo aunque el modelo tenga partido
	matchView: boolean?, -- vista previa «Así te verán en el partido»
	highLegibility: boolean?,
	palette: string?,
	clubId: string?,
	number: number?,
	lowDetail: boolean?, -- LOD de móvil
}

-- ¿Se dibuja la versión de partido? En el partido siempre; en vistas previas solo si se pide.
function AppearanceRules.isMatch(input: Input): boolean
	if input.forceFull then
		return input.matchView == true
	end
	return input.inMatch == true
end

--[[
	Resuelve la apariencia. No crea nada: devuelve la descripción que consumen los dos constructores.
	`cfg` es Config; `starter` = equipamiento por defecto del catálogo (para saber si el pantalón o las botas
	son los de serie: C-33, entonces manda el molde).
]]
function AppearanceRules.resolve(input: Input, cfg, starter: { [string]: string }?)
	local equipped, variants = CosmeticRules.decode(input.cosmetics)
	local match = AppearanceRules.isMatch(input)
	local highLeg = input.highLegibility == true and match
	-- El atributo ya viene filtrado por el servidor; aquí solo se descartan valores desconocidos.
	local moldId = MoldRules.effective(input.mold, true, cfg)
	local spec = MoldRules.spec(moldId, cfg)
	local playerAcc = CosmeticRules.accessoryCount(equipped)
	local seriesAcc = if type(spec.acc) == "table" then #spec.acc else 0
	if match then
		seriesAcc = MoldRules.matchAccessories(moldId, playerAcc, cfg)
	end
	if highLeg then
		seriesAcc = 0 -- la alta legibilidad oculta accesorios y efectos (§5.10)
	end
	local st = starter or {}
	return {
		moldId = moldId,
		spec = spec,
		equipped = equipped,
		variants = variants,
		team = input.team or "",
		match = match,
		highLegibility = highLeg,
		isBot = input.isBot == true,
		number = input.number,
		-- Zonas reservadas: en partido, frontal del torso, manoplas y brazalete son del equipo.
		reservedTeam = match,
		seriesFront = not match and spec.front ~= nil,
		seriesAccessories = seriesAcc,
		playerAccessories = if highLeg then 0 else math.min(playerAcc, cfg.Cosmetics.MaxAccessories),
		-- [C-33] el molde manda con el cuerpo de serie; un cuerpo del catálogo equipado por el jugador se respeta.
		bodyOwner = MoldRules.kitOwner(equipped.cuerpo, st.cuerpo),
		-- Apéndices mayores plegados en el juego activo; utilería nunca en partido.
		appendixOpen = not match,
		showProp = false,
		lowDetail = input.lowDetail == true,
		templates = AssetRegistry.moldCandidates(moldId, input.team, input.lowDetail == true),
	}
end

-- Firma: si cambia, hay que redibujar. Incluye todo lo que altera el resultado de `resolve`.
function AppearanceRules.signature(input: Input): string
	return table.concat({
		tostring(input.cosmetics),
		tostring(input.mold),
		tostring(input.team),
		tostring(input.isBot == true),
		tostring(AppearanceRules.isMatch(input)),
		tostring(input.clubId),
		tostring(input.highLegibility == true),
		tostring(input.palette),
		tostring(input.number),
		tostring(input.lowDetail == true),
	}, "|")
end

-- Fuente del cuerpo: una sola. Si hay plantilla importada, la malla; si no, la maqueta procedural.
function AppearanceRules.bodySource(hasTemplate: boolean): string
	return if hasTemplate then "malla" else "procedural"
end

-- ¿Camino clásico? Sin atributo "Mold" (o vacío) el renderizador dibuja el Blandito de siempre, pieza a pieza
-- igual que antes de U-14: es lo que hay con el interruptor `moldes_activos` apagado (prueba de regresión).
function AppearanceRules.isLegacy(mold: any): boolean
	return type(mold) ~= "string" or mold == ""
end

-- [Servidor] Molde que se replica en el atributo "Mold": "" con el interruptor apagado (camino clásico); con él
-- encendido, el elegido si existe o el M-00.
function AppearanceRules.replicatedMold(chosen: any, switchOn: boolean, cfg): string
	if not switchOn then
		return ""
	end
	return MoldRules.effective(if type(chosen) == "string" then chosen else nil, true, cfg)
end

-- [Servidor] Molde de un bot: con el interruptor apagado, "" (clásico); encendido, uno de la lista al azar.
function AppearanceRules.botMold(rand01: number, switchOn: boolean, cfg): string
	if not switchOn then
		return ""
	end
	local order = cfg.Molds.Order
	return order[math.clamp(math.floor(rand01 * #order) + 1, 1, #order)]
end

---------------------------------------------------------------------------
-- Montaje de una malla importada sobre el rig real
---------------------------------------------------------------------------

-- Nombre de parte del rig que corresponde a una pieza por su nombre («Head», «Head_oreja», «LeftHand.001»…) o
-- por la tabla de alias del registro (nombres del archivo de arte → parte del rig).
function AppearanceRules.partByName(pieceName: string, restParts, aliases: { [string]: string }?): string?
	if aliases and aliases[pieceName] then
		return aliases[pieceName]
	end
	local best: string? = nil
	for partName in restParts do
		if
			string.sub(pieceName, 1, #partName) == partName
			and (
				#pieceName == #partName
				or string.match(string.sub(pieceName, #partName + 1, #partName + 1), "[_%.%s%-]")
			)
		then
			if not best or #partName > #best then
				best = partName
			end
		end
	end
	return best
end

-- Parte del rig más cercana al centro de una pieza en reposo (distancia a la caja de la parte; 0 si está dentro).
function AppearanceRules.nearestPart(center: Vector3, restParts): (string, number)
	local bestName, bestD = "UpperTorso", math.huge
	for name, def in restParts do
		local half = def.size / 2
		local d = center - def.pos
		local dx = math.max(math.abs(d.X) - half.X, 0)
		local dy = math.max(math.abs(d.Y) - half.Y, 0)
		local dz = math.max(math.abs(d.Z) - half.Z, 0)
		local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
		-- Empates (pieza dentro de dos cajas): gana la de centro más cercano.
		if
			dist < bestD - 1e-6
			or (math.abs(dist - bestD) <= 1e-6 and d.Magnitude < (center - restParts[bestName].pos).Magnitude)
		then
			bestName, bestD = name, dist
		end
	end
	return bestName, bestD
end

-- A qué parte del rig se suelda una pieza: por nombre o alias; si no, por cercanía en reposo.
function AppearanceRules.bindSegment(
	pieceName: string,
	center: Vector3,
	restParts,
	aliases: { [string]: string }?
): string
	local byName = AppearanceRules.partByName(pieceName, restParts, aliases)
	if byName then
		return byName
	end
	return (AppearanceRules.nearestPart(center, restParts))
end

-- Desplazamiento de soldadura: CFrame de la pieza en el espacio de su parte del rig, ambas en reposo y con el
-- origen entre los pies (la plantilla ya escalada y girada con `frontYaw`).
function AppearanceRules.segmentOffset(partRestPos: Vector3, pieceRest: CFrame): CFrame
	return CFrame.new(partRestPos):ToObjectSpace(pieceRest)
end

--[[
	Palma visible ↔ punto de agarre físico. El marcador ATT_Muneca del paquete (muñeca de la malla, a 2,35 en
	su A-pose) y el centro de la mano del rig (1,4 con el brazo vertical) son puntos distintos: las piezas de la
	mano se trasladan para que el centro VISIBLE de la manopla coincida con el centro FÍSICO de la mano del rig,
	donde está el agarre. Devuelve el desplazamiento que hay que aplicar a las piezas de esa mano (en reposo) y
	el residuo que quedaría sin corregir (para medirlo en pruebas y en Studio).
]]
function AppearanceRules.palmCorrection(rigHandCenter: Vector3, meshHandCenter: Vector3): (Vector3, number)
	local delta = rigHandCenter - meshHandCenter
	return delta, delta.Magnitude
end

-- Punto de agarre del rig (centro de la mano + desplazamiento del Attachment Grip) y distancia a la muñeca
-- de la malla: es la medida «muñeca del paquete frente a agarre real».
function AppearanceRules.gripGap(rigHandCenter: Vector3, gripLocal: Vector3, meshWrist: Vector3): number
	return ((rigHandCenter + gripLocal) - meshWrist).Magnitude
end

--[[
	Reposo de un segmento de extremidad: la malla viene en A-pose (brazos abiertos) y el rig tiene los brazos
	verticales. Giro que lleva la dirección del hueso de la malla (a → b) a la del rig (ra → rb), alrededor de
	la articulación. Con piezas ya exportadas en la pose del rig, devuelve la identidad.
]]
function AppearanceRules.restAlign(meshA: Vector3, meshB: Vector3, rigA: Vector3, rigB: Vector3): CFrame
	local u = meshB - meshA
	local v = rigB - rigA
	if u.Magnitude < 1e-6 or v.Magnitude < 1e-6 then
		return CFrame.new()
	end
	u, v = u.Unit, v.Unit
	local dot = math.clamp(u:Dot(v), -1, 1)
	if dot > 1 - 1e-9 then
		return CFrame.new()
	end
	local axis = u:Cross(v)
	if axis.Magnitude < 1e-6 then
		-- Opuestos: medio giro alrededor de cualquier eje perpendicular.
		axis = if math.abs(u.X) < 0.9 then u:Cross(Vector3.new(1, 0, 0)) else u:Cross(Vector3.new(0, 1, 0))
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(dot))
end

-- Pieza de extremidad recolocada: gira alrededor de la articulación de la malla y se lleva a la del rig.
function AppearanceRules.retargetPiece(pieceRest: CFrame, meshJoint: Vector3, rigJoint: Vector3, align: CFrame): CFrame
	local rel = CFrame.new(meshJoint):ToObjectSpace(pieceRest)
	return CFrame.new(rigJoint) * align * rel
end

-- Pliegues pendientes cuando se montan segmentos rígidos (primer lote): las articulaciones donde la tela se
-- separa al doblar y hará falta piel de 2–4 influencias.
AppearanceRules.PendingFolds = {
	"Neck",
	"LeftShoulder",
	"RightShoulder",
	"LeftElbow",
	"RightElbow",
	"LeftHip",
	"RightHip",
	"LeftKnee",
	"RightKnee",
}

return AppearanceRules
