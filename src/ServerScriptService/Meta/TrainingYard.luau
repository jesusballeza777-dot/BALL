--[[
	TrainingYard — Patio de Entreno con sus nueve ejercicios (Vol. III DOC 04 §4.17, DOC 03 §3.22, prompt 21).

	Funciona en el servidor del Vestuario. Cada ejercicio es una ZONA con su cronómetro, sus muñecos o bots
	entrenadores y su cola (máximo 3 en espera; dos jugadores nunca ocupan la misma zona). La marca da
	medalla de bronce, plata u oro, que se guarda en el perfil (`yard`) y se ve en la tarjeta del jugador y en el
	tablón del club. Oro en los nueve: título «Graduado del Patio».

	Los aciertos salen de los mismos detectores del partido (Physics/Techniques emite `Technique` con los hechos
	ya validados), pero en el Patio NUNCA suben los niveles de técnica (D-48): Techniques marca `counts = false`
	fuera de partido y aquí solo se suman a la marca del ejercicio.

	Simplificaciones de prototipo [PROTO], anotadas en docs/DECISION_LOG.md:
	  · los bots entrenadores son Blanditos quietos (o caídos en «Levanta al equipo»);
	  · en «Placaje sincronizado» el bot marca su llegada con una luz cada 3 s: cuenta el placaje del jugador
	    que llega dentro de la ventana del placaje doble (0,3 s) alrededor de la luz;
	  · en «Slalom del portador» la marca es el tiempo hasta cruzar la meta con el balón abrazado.
]]

local TrainingYard = {}

local ctx, Config, Logic
local yard
local zones = {} -- id → { center, pads, bots, light, finish, ... }
local sessions = {} -- player → { zone, session }

local function now(): number
	return os.clock()
end

local function who(player: Player): string
	return tostring(player.UserId)
end

local function zoneOf(player: Player)
	local s = sessions[player]
	return s and s.zone, s and s.session
end

local function notify(player: Player, kind: string, payload)
	ctx.Requests.notify(player, kind, payload)
end

local function exerciseOf(zoneId: string)
	return Config.TrainingYard.Exercises[zoneId]
end

local function startFor(player: Player, zoneId: string)
	local session = Logic.startSession(zoneId, now(), Config)
	sessions[player] = { zone = zoneId, session = session }
	yard.zones[zoneId].session = session
	local z = zones[zoneId]
	if z and z.reset then
		z.reset()
	end
	local ex = exerciseOf(zoneId)
	notify(player, "yardStart", { zone = zoneId, duration = ex.duration, metric = ex.metric, medals = ex.medals })
end

local function finish(player: Player)
	local zoneId, session = zoneOf(player)
	if not zoneId then
		return
	end
	sessions[player] = nil
	local mark = Logic.result(session, Config)
	local improved, graduate = false, false
	local medal = Logic.medalFor(zoneId, mark, Config)
	ctx.PlayerData.update(player, function(d)
		d.yard = d.yard or {}
		local rec, up = Logic.record(d.yard[zoneId], zoneId, mark, Config)
		d.yard[zoneId] = rec
		improved = up
		graduate = Logic.isGraduate(d.yard, Config)
	end)
	notify(player, "yardResult", { zone = zoneId, mark = mark, medal = medal, improved = improved })
	ctx.Telemetry.event(player, "yard_result", { zone = zoneId, mark = mark or -1, medal = medal })
	if graduate then
		ctx.Rewards.unlockAchievement(player, Config.TrainingYard.GraduateTitle) -- concede el título
	end
	local nextWho = Logic.leave(yard, zoneId, who(player))
	if nextWho then
		local p = ctx.Actors.playerFromUserId(tonumber(nextWho) :: number)
		if p then
			startFor(p, zoneId)
		end
	end
end

local function join(player: Player, zoneId: string)
	if type(zoneId) ~= "string" or not Config.TrainingYard.Exercises[zoneId] then
		return ctx.Requests.fail("zona")
	end
	local actor = ctx.Actors.fromPlayer(player)
	if not actor or actor.match then
		return ctx.Requests.fail("fuera_del_vestuario")
	end
	local status, place = Logic.request(yard, zoneId, who(player), Config)
	if status == "dentro" and not sessions[player] then
		startFor(player, zoneId)
	elseif status == "cola" then
		notify(player, "yardQueue", { zone = zoneId, place = place })
	end
	return ctx.Requests.ok({ status = status, place = place })
end

local function leave(player: Player)
	for id, z in yard.zones do
		if z.occupant == who(player) then
			if sessions[player] then
				finish(player)
			else
				Logic.leave(yard, id, who(player))
			end
		elseif table.find(z.queue, who(player)) then
			Logic.leave(yard, id, who(player))
		end
	end
	return ctx.Requests.ok()
end

-- Suma a la marca del jugador si está haciendo el ejercicio `zoneId`.
local function score(actor, zoneId: string, points: number?)
	local player = actor and actor.player
	if not player or actor.match then
		return
	end
	local z, session = zoneOf(player)
	if z ~= zoneId or not session then
		return
	end
	Logic.addScore(session, points, now(), Config)
	notify(player, "yardScore", { zone = zoneId, score = session.score })
end

local function complete(actor, zoneId: string)
	local player = actor and actor.player
	if not player then
		return
	end
	local z, session = zoneOf(player)
	if z ~= zoneId or not session then
		return
	end
	Logic.complete(session, now())
end

-- Zonas físicas en el patio del Vestuario (34 × 56, §3.22): una baldosa por ejercicio con su cartel.
function TrainingYard.build(model: Model, grab: Folder, yardOrigin: Vector3)
	local P = ctx.ArenaBuilder.part
	local Brand = Config.UI.Brand
	local order = Config.TrainingYard.Order
	for i, id in order do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local center = yardOrigin + Vector3.new(-22 + col * 22, 0, -18 + row * 18)
		local pad = P(model, {
			name = "Zona_" .. id,
			size = Vector3.new(18, 0.1, 14),
			cframe = CFrame.new(center + Vector3.new(0, 0.05, 0)),
			color = if i % 2 == 0 then Brand.CremaHilo else Color3.fromRGB(214, 236, 214),
			collide = false,
			query = true,
		})
		pad:SetAttribute("TB_YardZone", id)
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Entrenar"
		pp.ObjectText = string.format("%d · %s", exerciseOf(id).n, id)
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 10
		pp.RequiresLineOfSight = false
		pp.Parent = pad
		pp.Triggered:Connect(function(player)
			join(player, id)
		end)
		local z = { id = id, center = center, pad = pad }
		zones[id] = z
		-- Accesorios de cada ejercicio.
		if id == "DianasCatapulta" then
			z.targets = {}
			for k, spec in exerciseOf(id).targets do
				local c = center + Vector3.new(0, 0.06, -spec[1] * 0.3)
				z.targets[k] = { distance = spec[1], points = spec[2], center = c }
			end
		elseif id == "MunecosPlacaje" or id == "PlacajeSincronizado" then
			z.dummies = {}
			for k = -1, 1 do
				local dm = P(grab, {
					name = "MunecoPlacaje",
					class = "Part",
					shape = Enum.PartType.Cylinder,
					size = Vector3.new(6, 3, 3),
					cframe = CFrame.new(center + Vector3.new(k * 5, 3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
					color = Brand.CremaHilo,
					material = Enum.Material.Fabric,
					grab = true,
				})
				table.insert(z.dummies, dm)
			end
			if id == "PlacajeSincronizado" then
				z.light = P(model, {
					name = "LuzBot",
					shape = Enum.PartType.Ball,
					size = Vector3.one * 1.4,
					cframe = CFrame.new(center + Vector3.new(0, 7, 0)),
					color = Brand.AmarilloBoton,
					material = Enum.Material.Neon,
					transparency = 0.8,
					collide = false,
					query = false,
				})
				z.lightPeriod = 3
			end
		elseif id == "SlalomPortador" then
			for k = 0, 3 do
				P(model, {
					name = "Cono",
					size = Vector3.new(1, 2, 1),
					cframe = CFrame.new(center + Vector3.new(-6 + k * 4, 1, if k % 2 == 0 then -2 else 2)),
					color = Color3.fromRGB(255, 122, 89),
					collide = false,
				})
			end
			z.finishX = center.X + 8
		elseif id == "RescateCornisa" then
			z.cornice = P(model, {
				name = "Cornisa",
				size = Vector3.new(14, 6, 3),
				cframe = CFrame.new(center + Vector3.new(0, 3, -6)),
				color = Brand.AzulVaquero,
				material = Enum.Material.Brick,
			})
		end
	end
	-- Bots entrenadores [PROTO]: Blanditos quietos donde el ejercicio necesita un compañero.
	for _, spec in
		{
			{ "RescateCornisa", Vector3.new(-3, 0, 2) },
			{ "RescateCornisa", Vector3.new(3, 0, 2) },
			{ "SaltoMuralla", Vector3.new(0, 0, 0) },
			{ "PaseBajoPresion", Vector3.new(4, 0, 0) },
			{ "LevantaEquipo", Vector3.new(-4, 0, 0) },
			{ "LevantaEquipo", Vector3.new(0, 0, 3) },
			{ "LevantaEquipo", Vector3.new(4, 0, 0) },
		}
	do
		local z = zones[spec[1]]
		local bot = ctx.Actors.create({ name = "Entrenador", isBot = true, position = "Corredor", cosmetics = "" })
		local at = z.center + spec[2]
		ctx.Actors.spawn(bot, CFrame.lookAt(at, at + Vector3.new(0, 0, 1)))
		bot.trainer = spec[1]
		z.bots = z.bots or {}
		table.insert(z.bots, bot)
	end
	zones.LevantaEquipo.reset = function()
		for _, b in zones.LevantaEquipo.bots do
			ctx.Body.knockDown(b, { reason = "patio" })
		end
	end
end

function TrainingYard.init(c)
	ctx = c
	Config = c.Config
	Logic = require(c.Shared.Logic.TrainingYardLogic)
	yard = Logic.newYard(Config)

	c.Requests.register("YardJoin", function(player, zoneId)
		return join(player, zoneId)
	end, "YardJoin")
	c.Requests.register("YardLeave", function(player)
		return leave(player)
	end, "YardLeave")

	-- Aciertos por técnica validada (fuera de partido; D-48: no suben niveles).
	local byTechnique = {
		Cadena = "RescateCornisa",
		EscalonHumano = "SaltoMuralla",
		PlacajeDoble = "PlacajeSincronizado",
		Latigo = "Latigazo",
		Rescate = "LevantaEquipo",
		PaseManoAMano = "PaseBajoPresion",
	}
	c.Bus.on("Technique", function(e)
		local a = e.actor
		if not a or a.match or not a.player then
			return
		end
		local zoneId = byTechnique[e.technique]
		if zoneId == "RescateCornisa" then
			if e.facts and e.facts.recoveredBall then
				complete(a, zoneId)
			end
		elseif zoneId then
			score(a, zoneId, 1)
		end
	end)
	-- Dianas de catapulta: puntos según la distancia del aterrizaje al lanzador (20, 35, 50 → 1, 2, 3).
	c.Bus.on("CatapultLand", function(e)
		local f = e.flight
		local L = f and f.launcher
		if not L or L.match or not L.player or not f.projectile then
			return
		end
		local d = f.projectile.root.Position - (f.launchPos or L.root.Position)
		local pts = Logic.targetPoints(Vector3.new(d.X, 0, d.Z).Magnitude, Config)
		if pts > 0 then
			score(L, "DianasCatapulta", pts)
		end
	end)
	-- Muñecos de placaje (siempre en sprint) y placaje sincronizado con la luz del bot.
	c.Bus.on("TackleStart", function(e)
		local a = e.actor
		if not a or a.match or not a.player then
			return
		end
		local zoneId = zoneOf(a.player)
		local z = zoneId and zones[zoneId]
		if not z or not z.dummies then
			return
		end
		local near = false
		for _, dm in z.dummies do
			if (dm.Position - a.root.Position).Magnitude < 6 then
				near = true
			end
		end
		if not near then
			return
		end
		if zoneId == "MunecosPlacaje" and a.sprinting and e.kind == "Carrera" then
			score(a, zoneId, 1)
		elseif zoneId == "PlacajeSincronizado" and z.lightAt then
			if math.abs(now() - z.lightAt) < Config.Tackle.DoubleWindow then
				score(a, zoneId, 1)
			end
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		pcall(leave, player)
	end)
end

function TrainingYard.step(_dt: number)
	local t = now()
	for player, s in table.clone(sessions) do
		local session = s.session
		local actor = ctx.Actors.fromPlayer(player)
		-- Slalom: meta con el balón abrazado.
		if s.zone == "SlalomPortador" and actor and not session.done then
			local ball = ctx.Grab.carriedBall(actor)
			if ball and ball.mode == "hug" and actor.root.Position.X >= zones.SlalomPortador.finishX then
				Logic.complete(session, t)
			end
		end
		if Logic.expired(session, t, Config) then
			finish(player)
		end
	end
	-- Luz del bot del placaje sincronizado.
	local z = zones.PlacajeSincronizado
	if z and z.light then
		local phase = t % z.lightPeriod
		local on = phase < 0.4
		z.light.Transparency = if on then 0 else 0.8
		if on and (not z.lightAt or t - z.lightAt > 1) then
			z.lightAt = t
		end
	end
end

-- Para la tarjeta del jugador y el tablón del club.
function TrainingYard.medals(player: Player)
	local d = ctx.PlayerData.get(player)
	return d and d.yard or {}
end

-- Don Relleno sugiere el ejercicio de la técnica que más le cuesta.
function TrainingYard.suggest(player: Player): string?
	local d = ctx.PlayerData.get(player)
	if not d then
		return nil
	end
	return Logic.suggest(d.techniques, d.yard, Config)
end

return TrainingYard
