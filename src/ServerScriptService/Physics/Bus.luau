--[[
	Bus — bus de eventos del servidor. Desacopla física, reglas, comentaristas, telemetría y maestría.

	Eventos principales:
	  Grab{actor, hand, kind, target} · Release{actor, hand, kind, thrown} · Pass{from, to, kind}
	  Tackle{actor, target, kind, hit} · Fall{actor, reason} · GetUp{actor, helped}
	  CatapultLaunch{launcher, projectile, flight} · CatapultLand{flight, hard} · CatapultCancel{...}
	  ChainFormed{members} · WallStart{members} · WallEnd{reason} · Whip{actor, target}
	  Technique{actor, technique} · Foul{actor, kind, position} · Gesture{actor, name}
	  BallStuck{ball} · Impact{a, b, speed}
]]

local Signal = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Util.Signal)

local Bus = {}
local signals: { [string]: any } = {}

local function get(name: string)
	local s = signals[name]
	if not s then
		s = Signal.new()
		signals[name] = s
	end
	return s
end

function Bus.on(name: string, fn: (any) -> ())
	return get(name):Connect(fn)
end

function Bus.fire(name: string, payload: any)
	get(name):Fire(payload)
end

return Bus
