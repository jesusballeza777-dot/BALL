--[[
	Actors — registro de Blanditos (jugadores y bots) en el servidor.

	Un "actor" es la fuente de verdad del servidor para un Blandito: estado del cuerpo, manos,
	resistencia, equipo, posición y estadísticas del partido. Las partes clave se reflejan en
	atributos del modelo para que los clientes las dibujen (nunca para que decidan).
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Actors = {}

local ctx
local list: { any } = {}
local byModel: { [Instance]: any } = {}
local byPlayer: { [Player]: any } = {}
local nextId = 0

local folder: Folder

function Actors.init(c)
	ctx = c
	folder = Instance.new("Folder")
	folder.Name = "TB_Actors"
	folder.Parent = Workspace
end

local function newHand(side: string, actor)
	return {
		side = side,
		owner = actor,
		state = "Libre",
		kind = "Libre",
		target = nil,
		constraint = nil,
		extra = nil,
		since = 0,
		hint = nil,
		cooldownUntil = 0,
		buttonDown = false,
	}
end

--[[
	Crea un actor. spec = { name, player?, isBot?, team?, position?, cosmetics?, color?, mold?, number? }
]]
function Actors.create(spec)
	nextId += 1
	local Rig = ctx.BlanditoRig
	local teamCfg = spec.team and ctx.Config.Teams[spec.team]
	local model, parts, motors, sockets, attach, hum = Rig.build(spec.name, {
		color = spec.color,
		teamColor = teamCfg and teamCfg.color or nil,
	})
	local actor = {
		id = nextId,
		name = spec.name,
		player = spec.player,
		userId = spec.player and spec.player.UserId or nil,
		isBot = spec.isBot == true,
		model = model,
		humanoid = hum,
		root = parts.HumanoidRootPart,
		parts = parts,
		motors = motors,
		sockets = sockets,
		attach = attach,
		match = nil,
		team = spec.team,
		position = spec.position,
		state = "Erguido",
		stateSince = os.clock(),
		stamina = ctx.Config.Body.Stamina.Max,
		lastDrain = 0,
		intent = { move = Vector3.zero, sprint = false, seq = 0, at = 0 },
		hands = {},
		heldBy = {},
		sprinting = false,
		protectedUntil = 0,
		lastInputAt = os.clock(),
		movementStrikes = 0,
		claims = {},
		claimTimers = {},
		serverOwned = false,
		flags = {},
		stats = {},
		frozen = false,
		zone = "",
		removed = false,
		lastImpact = {},
		cosmetics = spec.cosmetics or "",
		moldChosen = if type(spec.mold) == "string" and spec.mold ~= "" then spec.mold else nil, -- [U-14]
	}
	actor.hands.L = newHand("L", actor)
	actor.hands.R = newHand("R", actor)

	model:SetAttribute("TB_ActorId", actor.id)
	model:SetAttribute("BodyState", "Erguido")
	model:SetAttribute("Stamina", actor.stamina)
	model:SetAttribute("Team", spec.team or "")
	model:SetAttribute("Position", spec.position or "")
	model:SetAttribute("IsBot", actor.isBot)
	model:SetAttribute("Cosmetics", actor.cosmetics)
	-- [U-14] Molde ("" = Blandito clásico; lo decide Meta/Cosmetics con el interruptor `moldes_activos`) y dorsal.
	model:SetAttribute("Mold", if type(spec.mold) == "string" then spec.mold else "")
	model:SetAttribute("Number", if type(spec.number) == "number" then spec.number else (actor.id % 98) + 1)
	model:SetAttribute("HandL", "Libre")
	model:SetAttribute("HandR", "Libre")
	model:SetAttribute("HandLKind", "Libre")
	model:SetAttribute("HandRKind", "Libre")
	model:SetAttribute("Carry", "")
	model:SetAttribute("Sprint", false)
	model:SetAttribute("ServerOwned", false)
	model:SetAttribute("Wall", false)
	model:SetAttribute("Chain", 0)
	model:SetAttribute("Zone", "")
	model:SetAttribute("Protected", false)
	model:SetAttribute("ReachL", 0)
	model:SetAttribute("ReachR", 0)
	model:SetAttribute("UserId", actor.userId or 0)
	for _, side in { "L", "R" } do
		local ov = Instance.new("ObjectValue")
		ov.Name = "Hand" .. side .. "Target"
		ov.Parent = model
		actor.hands[side].targetValue = ov
	end

	table.insert(list, actor)
	byModel[model] = actor
	if spec.player then
		byPlayer[spec.player] = actor
	end
	return actor
end

-- Inserta el modelo en el mundo y lo asigna al jugador (si lo hay).
function Actors.spawn(actor, floorCFrame: CFrame)
	ctx.BlanditoRig.placeAt(actor.model, floorCFrame)
	actor.model.Parent = folder
	if actor.player then
		actor.player.Character = actor.model
	end
	ctx.Ownership.refresh(actor)
end

function Actors.teleport(actor, floorCFrame: CFrame)
	local st = actor.state
	if
		st == "Caido"
		or st == "Levantandose"
		or st == "Arrastrado"
		or st == "Lanzado"
		or st == "Colgado"
		or st == "Aire"
	then
		ctx.Body.forceUpright(actor)
	end
	ctx.Grab.releaseAll(actor, { silent = true })
	ctx.BlanditoRig.placeAt(actor.model, floorCFrame)
end

function Actors.remove(actor)
	if actor.removed then
		return
	end
	actor.removed = true
	pcall(function()
		ctx.Grab.releaseAll(actor, { silent = true })
	end)
	local idx = table.find(list, actor)
	if idx then
		table.remove(list, idx)
	end
	byModel[actor.model] = nil
	if actor.player and byPlayer[actor.player] == actor then
		byPlayer[actor.player] = nil
	end
	actor.model:Destroy()
end

function Actors.all()
	return list
end

function Actors.fromModel(model: Instance?)
	if not model then
		return nil
	end
	return byModel[model]
end

-- Busca el actor dueño de una parte cualquiera.
function Actors.fromPart(part: Instance?)
	local m = part and part:FindFirstAncestorOfClass("Model")
	while m do
		local a = byModel[m]
		if a then
			return a
		end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function Actors.fromPlayer(player: Player)
	return byPlayer[player]
end

function Actors.inMatch(match)
	local out = {}
	for _, a in list do
		if a.match == match and not a.removed then
			table.insert(out, a)
		end
	end
	return out
end

function Actors.setAttr(actor, key: string, value: any)
	if actor.model:GetAttribute(key) ~= value then
		actor.model:SetAttribute(key, value)
	end
end

function Actors.rivals(a, b): boolean
	return a.team ~= nil and b.team ~= nil and a.team ~= b.team
end

function Actors.teammates(a, b): boolean
	return a ~= b and a.team ~= nil and a.team == b.team
end

function Actors.playerFromUserId(userId: number)
	return Players:GetPlayerByUserId(userId)
end

return Actors
