--[[
	MeshBinder — monta una malla IMPORTADA sobre el rig real del Blandito [U-14].

	Entrada: una plantilla (Model con MeshPart) que alguien importó en Studio con el 3D Importer y dejó en
	`ReplicatedStorage/TB_Assets/Moldes/<plantilla>` (docs/arte/IMPORTAR_EN_STUDIO.md). Este módulo no carga
	nada por ID: solo clona lo que ya existe en el lugar. Si no hay plantilla, el CosmeticRenderer dibuja la
	maqueta procedural (MoldKit): un actor tiene un único cuerpo.

	Dos montajes:
	· "segmentos" (primer lote): cada pieza rígida se suelda a la parte del rig que le toca (por nombre o alias;
	  si no, la más cercana en reposo). Las piezas de cada mano se trasladan para que la palma VISIBLE coincida
	  con el centro FÍSICO de la mano del rig, donde está el agarre (el marcador ATT_Muneca del paquete es la
	  muñeca, no la palma). Pliegues pendientes: AppearanceRules.PendingFolds.
	· "huesos": malla con piel. La malla se suelda a la raíz y cada Bone sigue a su parte del rig cada fotograma
	  (lo actualiza el bucle único del CosmeticRenderer: no hay conexiones por actor que limpiar).

	Toda pieza queda sin masa, sin colisión, sin consulta y sin contacto (CosmeticRules.sanitizePart, QA-05) y
	sin anclar. No crea ni toca nada físico: BlanditoRig, Body, Grab y Ball siguen mandando.

	SIN VERIFICAR EN STUDIO: no había Studio ni el paquete de arte al escribirlo. La lógica de asignación y de
	desplazamientos está probada en Lune con Instances reales (tests/specs/appearance.spec.luau).
]]

local MeshBinder = {}

local function isMarker(inst: Instance): boolean
	return string.sub(inst.Name, 1, 4) == "ATT_"
end

local function pivotOf(model: Instance): CFrame
	local ok, cf = pcall(function()
		return (model :: any):GetPivot()
	end)
	return if ok and typeof(cf) == "CFrame" then cf else CFrame.new()
end

--[[
	deps = { AppearanceRules, CosmeticRules, restParts (BlanditoRig.Parts), gripLocal: Vector3? }
	entry = fila del AssetRegistry (bind, frontYaw, scale, aliases?)
	opts  = { origin: CFrame? } — origen de la plantilla (entre los pies); por defecto, su pivote.
	Devuelve { root = Instance, bones = { {bone, part, offset} }, stats = {...} } o nil si no hay nada que montar.
]]
function MeshBinder.bind(model: Model, template: Instance, entry, deps, opts)
	local AR, CR, P = deps.AppearanceRules, deps.CosmeticRules, deps.restParts
	local clone = template:Clone()
	clone.Name = "TB_Malla"
	if entry.scale and entry.scale ~= 1 then
		pcall(function()
			(clone :: any):ScaleTo(entry.scale)
		end)
	end
	local origin = ((opts and opts.origin) or pivotOf(clone)) * CFrame.Angles(0, math.rad(entry.frontYaw or 0), 0)
	local function rest(cf: CFrame): CFrame
		return origin:ToObjectSpace(cf)
	end

	local stats = {
		pieces = 0,
		bound = {} :: { [string]: number },
		byName = 0,
		byNearest = 0,
		markers = {} :: { [string]: Vector3 },
		palmResidual = {} :: { [string]: number },
		gripGap = {} :: { [string]: number },
		mode = entry.bind or "segmentos",
		pendingFolds = AR.PendingFolds,
	}

	-- Marcadores ATT_ (cabeza, rostro, cuello, espalda, cintura y dos muñecas): se miden y se ocultan.
	local pieces: { BasePart } = {}
	local bones: { Bone } = {}
	for _, d in clone:GetDescendants() do
		if isMarker(d) then
			if d:IsA("BasePart") then
				stats.markers[d.Name] = rest(d.CFrame).Position
				d.Transparency = 1
				CR.sanitizePart(d)
			elseif d:IsA("Attachment") then
				stats.markers[d.Name] = rest(d.WorldCFrame).Position
			end
		elseif d:IsA("Bone") then
			table.insert(bones, d)
		elseif d:IsA("BasePart") then
			table.insert(pieces, d)
		end
	end
	if #pieces == 0 then
		clone:Destroy()
		return nil
	end

	local out = { root = clone, bones = {}, stats = stats }

	if stats.mode == "huesos" and #bones > 0 then
		-- Malla con piel: se suelda entera a la raíz en su sitio de reposo y los huesos siguen al rig.
		local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, piece in pieces do
			CR.sanitizePart(piece)
			piece.Anchored = false
			stats.pieces += 1
			if rootPart then
				local w = Instance.new("Weld")
				w.Part0 = rootPart
				w.Part1 = piece
				-- La raíz del rig en reposo está en el centro del LowerTorso (BlanditoRig).
				w.C0 = AR.segmentOffset(P.LowerTorso.pos, rest(piece.CFrame))
				w.Parent = piece
			end
		end
		for _, bone in bones do
			local name = AR.partByName(bone.Name, P, entry.aliases)
			local part = name and model:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				table.insert(
					out.bones,
					{ bone = bone, part = part, offset = AR.segmentOffset(P[name].pos, rest(bone.WorldCFrame)) }
				)
				stats.bound[name] = (stats.bound[name] or 0) + 1
			end
		end
		clone.Parent = model
		return out
	end

	-- Segmentos rígidos: a qué parte va cada pieza.
	local assigned: { { piece: BasePart, part: string, cf: CFrame } } = {}
	local handSum: { [string]: Vector3 } = {}
	local handN: { [string]: number } = {}
	for _, piece in pieces do
		local cf = rest(piece.CFrame)
		local byName = AR.partByName(piece.Name, P, entry.aliases)
		local name = byName or (AR.nearestPart(cf.Position, P))
		if byName then
			stats.byName += 1
		else
			stats.byNearest += 1
		end
		table.insert(assigned, { piece = piece, part = name, cf = cf })
		stats.bound[name] = (stats.bound[name] or 0) + 1
		if name == "LeftHand" or name == "RightHand" then
			handSum[name] = (handSum[name] or Vector3.zero) + cf.Position
			handN[name] = (handN[name] or 0) + 1
		end
	end
	-- Palma visible → centro físico de la mano del rig (medido sobre este actor y esta plantilla).
	local handDelta: { [string]: Vector3 } = {}
	for hand, n in handN do
		local center = handSum[hand] / n
		local delta, residual = AR.palmCorrection(P[hand].pos, center)
		handDelta[hand] = delta
		stats.palmResidual[hand] = residual
		local wrist = stats.markers[if hand == "LeftHand" then "ATT_Muneca_L" else "ATT_Muneca_R"]
			or stats.markers[if hand == "LeftHand" then "ATT_Muneca_Izq" else "ATT_Muneca_Der"]
		if wrist then
			stats.gripGap[hand] = AR.gripGap(P[hand].pos, deps.gripLocal or Vector3.zero, wrist)
		end
	end
	for _, a in assigned do
		local anchor = model:FindFirstChild(a.part)
		local cf = a.cf
		if handDelta[a.part] then
			cf = cf + handDelta[a.part]
		end
		CR.sanitizePart(a.piece)
		a.piece.Anchored = false
		stats.pieces += 1
		if anchor and anchor:IsA("BasePart") then
			local w = Instance.new("Weld")
			w.Part0 = anchor
			w.Part1 = a.piece
			w.C0 = AR.segmentOffset(P[a.part].pos, cf)
			w.Parent = a.piece
			a.piece.CFrame = anchor.CFrame * w.C0
		end
	end
	clone.Parent = model
	return out
end

-- Un paso de los huesos de una malla con piel (lo llama el bucle de RenderStepped del CosmeticRenderer).
function MeshBinder.stepBones(list)
	for _, b in list do
		if b.bone.Parent and b.part.Parent then
			b.bone.WorldCFrame = b.part.CFrame * b.offset
		end
	end
end

-- Busca la primera plantilla disponible bajo `folder` (ReplicatedStorage/TB_Assets/Moldes).
function MeshBinder.findTemplate(folder: Instance?, names: { string }): (Instance?, string?)
	if not folder then
		return nil, nil
	end
	for _, n in names do
		local t = folder:FindFirstChild(n)
		if t then
			return t, n
		end
	end
	return nil, nil
end

return MeshBinder
