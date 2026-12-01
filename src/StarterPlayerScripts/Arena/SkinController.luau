--[[
	SkinController — qué piel está montada y en qué pose está el ambiente [U-17].

	Es el estado del presentador de estadios SIN servicios de Roblox: todo lo que necesita del motor (la hora del
	servidor, dónde está la plantilla) le llega por `deps`, así que se prueba entero en Lune
	(tests/specs/u17_estadios.spec.luau). `Arena/StadiumPresenter` solo lo conecta a los eventos y al bucle.

	Reglas:
	· Una sola piel a la vez: la de la arena del partido de este jugador, y solo con el interruptor encendido.
	· `refresh` es idempotente: se puede llamar cada medio segundo. Si montar falla (plantilla rota), se deshace lo
	  hecho, se recuerda el fallo para no reintentarlo en bucle y el estadio queda nativo.
	· Los avisos y disparos solo cuentan si son del partido de la arena montada. La pose es función de las marcas de
	  tiempo y de la hora del servidor: no hay nada que cancelar.
	· Al cambiar de arena, de calidad o al desaparecer la arena, se desmonta todo y se restauran las piezas nativas.
]]

local SkinController = {}
SkinController.__index = SkinController

--[[
	deps = {
	  Config, StadiumSkin, SkinMount, StadiumDefinition, Registry,
	  findTemplate = function(sede): Instance?   -- la plantilla importada, si existe en el lugar
	  now = function(): number                   -- hora del servidor
	}
]]
function SkinController.new(deps)
	local self = setmetatable({}, SkinController)
	self.deps = deps
	self.current = nil
	self.failed = {} -- nombre de la arena (único por partido) → motivo del fallo al montar
	self.lastError = nil
	return self
end

function SkinController:unmount()
	local c = self.current
	self.current = nil
	if c then
		self.deps.SkinMount.unmount(c.mounted, self.deps.Config)
	end
end

function SkinController:_mount(arena: Instance, matchId: string, opts)
	local d = self.deps
	local Config, SS, SkinMount = d.Config, d.StadiumSkin, d.SkinMount
	local sede = arena:GetAttribute("Stadium")
	if type(sede) ~= "string" or not SS.hasSkin(sede, Config) then
		return
	end
	local S = Config.StadiumSkins
	local L, W = SS.fieldSize(arena:GetAttribute("FieldLength"), arena:GetAttribute("FieldWidth"), Config)
	local plan = SS.layout(L, W, Config)
	local originV = arena:GetAttribute("Origin") or opts.origin or Vector3.new(0, 0, 0)
	local origin = CFrame.new(originV)

	local entry = d.Registry.Stadiums[sede]
	local template = d.findTemplate(sede)
	local budget = SS.budget(sede, L, W, Config)
	local reason = ""
	if template and not budget.ok then
		template, reason = nil, budget.reason -- no cabe en el presupuesto tras repetir módulos: se queda lo nativo
	end
	local mdeps = { StadiumSkin = SS, Config = Config }
	local mounted = SkinMount.mount(
		arena,
		template,
		origin,
		plan,
		{ lowQuality = opts.low == true, yaw = entry.yaw, scale = entry.scale, sede = sede },
		mdeps
	)
	-- Desde aquí hay algo montado: si lo que sigue falla, `refresh` lo deshace con este registro.
	self.current = {
		arena = arena,
		matchId = matchId,
		sede = sede,
		mounted = mounted,
		timelines = {},
		last = {},
		low = opts.low == true,
	}

	-- Datos del estadio para las maquetas, llevados al tamaño activo.
	local data = { cannons = {}, wallHeight = Config.Field.WallHeight }
	local def = Config.Stadiums[sede]
	for _, el in (def and def.elements) or {} do
		if el.kind == "Ola" then
			data.bandWidth = el.bandWidth
		end
	end
	for _, cn in d.StadiumDefinition.cannons(sede) do
		local at = SS.place("anclar", cn.origin.x, cn.origin.z, plan, Config)[1]
		table.insert(data.cannons, { id = cn.id, origin = { x = at.x, z = at.z }, dir = cn.dir })
	end
	SkinMount.standIns(mounted, sede, data, mdeps)

	-- Rastro para auditar en Studio qué se ha montado de verdad.
	local piel = mounted.folder
	local skinned = mounted.stats.source == "malla"
	piel:SetAttribute("Sede", sede)
	piel:SetAttribute("Fuente", mounted.stats.source) -- "malla" (plantilla importada) o "maqueta"
	piel:SetAttribute("Piezas", mounted.stats.pieces)
	piel:SetAttribute("Copias", mounted.stats.copies)
	piel:SetAttribute("Mallas", if mounted.stats.fit then mounted.stats.fit.meshes else 0) -- contadas en la plantilla
	-- Los triángulos NO se pueden contar en el motor: es la cifra del documento multiplicada por lo que se repite.
	piel:SetAttribute("TriangulosDeclarados", if skinned then budget.triangles else 0)
	piel:SetAttribute("Presupuesto", S.TriangleBudget)
	piel:SetAttribute("Motivo", if reason ~= "" then reason else mounted.stats.reason)
	piel:SetAttribute("Avisos", table.concat(mounted.stats.warnings, ","))
	piel:SetAttribute("Cancha", string.format("%g x %g", L, W))

	-- Líneas de tiempo. Quien entra tarde parte de los atributos de la arena.
	local timelines = { Ola = SS.newTimeline(), Fuelle = SS.newTimeline() }
	local node = SS.HazardNode[arena:GetAttribute("HzKind") or ""]
	if node then
		timelines[node] = SS.fromAttributes(
			arena:GetAttribute("HzWarnAt"),
			arena:GetAttribute("HzWarnFor"),
			arena:GetAttribute("HzFireAt"),
			Config,
			node
		)
	end
	self.current.timelines = timelines
end

--[[
	Deja montada exactamente la piel que toca (o ninguna).
	  arena   — la arena del partido de este jugador (nil fuera de un partido o si aún no ha replicado)
	  matchId — id de ese partido
	  opts    — { on: boolean (interruptor), low: boolean (calidad baja), origin: Vector3? }
	Devuelve true si el montaje ha cambiado (para que el presentador rehaga sus conexiones).
]]
function SkinController:refresh(arena: Instance?, matchId: string, opts): boolean
	local desired = if opts.on then arena else nil
	local before = self.current
	local c = self.current
	if c and (c.arena ~= desired or c.low ~= (opts.low == true) or not c.mounted.folder.Parent) then
		self:unmount()
	end
	if desired and not self.current and not self.failed[desired.Name] then
		local ok, err = pcall(self._mount, self, desired, matchId, opts)
		if not ok then
			-- Montaje a medias: se deshace, se restauran las piezas nativas y no se reintenta con esta arena.
			self.failed[desired.Name] = tostring(err)
			self.lastError = tostring(err)
			self:unmount()
			pcall(function()
				local SkinMount, Config = self.deps.SkinMount, self.deps.Config
				SkinMount.restore(desired, Config)
				local deco = desired:FindFirstChild("Deco")
				local piel = deco and deco:FindFirstChild(Config.StadiumSkins.Folder)
				if piel then
					piel:Destroy()
				end
				-- Rastro local para verlo en Studio (panel de Propiedades de la arena, en ese cliente).
				desired:SetAttribute("PielError", string.sub(tostring(err), 1, 200))
			end)
		end
	end
	return self.current ~= before
end

-- Aviso o disparo del servidor. Solo cuenta si es del partido de la arena montada.
function SkinController:event(kind: string, payload: any, matchId: string?)
	local c = self.current
	if not c or type(payload) ~= "table" or (matchId ~= nil and matchId ~= c.matchId) then
		return false
	end
	local d = self.deps
	local node = d.StadiumSkin.HazardNode[payload.kind] or ""
	local tl = c.timelines[node]
	if not tl then
		return false
	end
	local at = if type(payload.at) == "number" then payload.at else d.now()
	if kind == "hazardWarn" then
		local left = if type(payload.inSeconds) == "number" then payload.inSeconds else d.Config.Stadiums.MinWarning
		d.StadiumSkin.onWarn(tl, at, left)
	elseif kind == "hazard" then
		d.StadiumSkin.onFire(tl, at, d.Config, node)
	else
		return false
	end
	return true
end

-- Una pieza nativa que llega después de montar (réplica tardía): se le aplica la misma regla.
function SkinController:nativeAdded(inst: Instance)
	local c = self.current
	if c then
		local d = self.deps
		d.SkinMount.considerNative(c.mounted, inst, { StadiumSkin = d.StadiumSkin, Config = d.Config })
	end
end

-- Un fotograma del ambiente. `static` = movimiento reducido. Devuelve false si ya no hay nada montado.
function SkinController:step(static: boolean): boolean
	local c = self.current
	if not c then
		return false
	end
	if not c.arena.Parent or not c.mounted.folder.Parent then
		self:unmount() -- el servidor destruyó la arena (o cambió el partido): no queda nada vivo
		return false
	end
	local d = self.deps
	local Config, SS, SkinMount = d.Config, d.StadiumSkin, d.SkinMount
	local P = Config.StadiumSkins.Presentation
	local now = d.now()
	local nodes = c.mounted.nodes
	for node, tl in c.timelines do
		local list = nodes[node]
		if list then
			local state, u, t = SS.phase(tl, now, SS.settleOf(node, Config), Config)
			local mode = state .. (if static then "/quieto" else "")
			-- En reposo solo se aplica una vez (al volver): nada se mueve fotograma a fotograma.
			if state ~= "reposo" or c.last[node] ~= mode then
				if node == "Ola" then
					local crest, foam = SS.olaPose(state, u, t, Config, static, tl.fromA, tl.fromB)
					local tint = if static and state ~= "reposo" then P.Static.color else nil
					for _, n in list do
						SkinMount.applyOla(n, crest, foam, tint)
					end
				else
					local scale, glow = SS.fuellePose(state, u, t, Config, static, tl.fromA, tl.fromB)
					for _, n in list do
						SkinMount.applyFuelle(n, scale, glow, P.Fuelle.warn)
					end
				end
				c.last[node] = mode
			end
		end
	end
	local flags = nodes.Banderin
	if flags then
		local still = static or c.low
		if not still or c.last.Banderin ~= "quieto" then
			local angle = SS.banderinAngle(now, Config, still)
			for _, n in flags do
				SkinMount.applyBanderin(n, angle)
			end
			c.last.Banderin = if still then "quieto" else "vivo"
		end
	end
	return true
end

-- Qué hay montado ahora (pruebas y consola de Studio).
function SkinController:describe()
	local c = self.current
	if not c then
		return nil
	end
	return {
		sede = c.sede,
		matchId = c.matchId,
		arena = c.arena,
		stats = c.mounted.stats,
		layers = c.mounted.layers,
		low = c.low,
	}
end

return SkinController
