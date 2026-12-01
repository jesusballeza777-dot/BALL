--[[
	Exporta a JSON los datos REALES del juego para la vista previa en el navegador (preview/):
	Config completa (v3.0.0), partes del rig del Blandito, líneas de los comentaristas y textos en español.
	Así la vista previa usa exactamente los mismos valores que Roblox. Uso: lune run scripts/export_preview.luau
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local H = require("../tests/harness")

local Config = H.shared("Config")
local BlanditoRig = H.shared("BlanditoRig")
local CommentaryLines = H.shared("Content/CommentaryLines")
local Strings = H.shared("Content/Strings")

local function hex(c): string
	local function b(v: number): number
		return math.clamp(math.floor(v * 255 + 0.5), 0, 255)
	end
	return string.format("#%02x%02x%02x", b(c.R), b(c.G), b(c.B))
end

local function conv(v: any, depth: number): any
	local t = typeof(v)
	if t == "Color3" then
		return hex(v)
	elseif t == "Vector3" then
		return { x = v.X, y = v.Y, z = v.Z }
	elseif t == "table" then
		local out = {}
		local isArray = #v > 0
		for k, x in v do
			local cv = conv(x, depth + 1)
			if cv ~= nil then
				if isArray then
					table.insert(out, cv)
				else
					out[tostring(k)] = cv
				end
			end
		end
		return out
	elseif t == "number" or t == "string" or t == "boolean" then
		if t == "number" and (v ~= v or v == math.huge or v == -math.huge) then
			return nil
		end
		return v
	end
	return nil
end

-- Config sin las secciones que la vista previa no usa (tienda, telemetría…).
local keep = {
	"VERSION",
	"Units",
	"Physics",
	"Body",
	"BodyParts",
	"Hands",
	"Ball",
	"Tackle",
	"Catapult",
	"Chain",
	"Wall",
	"Field",
	"Positions",
	"Match",
	"Stadiums",
	"Bots",
	"Teams",
	"Gestures",
	"Commentary",
	"DonRelleno",
	"Camera",
	"Controls",
	"UI",
	"Retales",
	"Challenges",
	"League",
	"Audio",
	"Replay",
	"Progression",
	-- Vol. III
	"Animation",
	"Expressions",
	"Feedback",
	"ModelSheet",
	"Kits",
	"UIKit",
	"Notices",
	"Mastery",
	"TrainingYard",
	"Arcade", -- [U-06] modo arcade
	"Gems", -- [U-08] gemas, cofres, Copa y códigos
	"Molds", -- [U-11] personajes del prompt 24
	"StadiumSkins", -- [U-17] pieles de estadio: tiempos del ambiente, alturas de las marcas y aro del hielo
	"Chests",
	"Cup",
	"Codes",
}
local cfg = {}
for _, k in keep do
	cfg[k] = conv((Config :: any)[k], 0)
end

local parts = {}
for name, def in BlanditoRig.Parts do
	parts[name] = { pos = conv(def.pos, 0), size = conv(def.size, 0), ball = def.ball == true }
end

-- Comentaristas: cada línea con sus partes {quién, texto} en español y las variables que necesita.
local lines = {}
for category, list in CommentaryLines.ByCategory do
	lines[category] = {}
	for _, line in list do
		local parts_ = {}
		for _, p in CommentaryLines.parts(line.id, "es") do
			table.insert(parts_, { p[1], p[2] })
		end
		local needs = {}
		for k in CommentaryLines.needs(line.id) do
			table.insert(needs, k)
		end
		table.insert(lines[category], { id = line.id, speaker = line.speaker, parts = parts_, needs = needs })
	end
end

local strings = {}
for key, entry in Strings.T do
	if type(entry) == "table" and entry.es then
		strings[key] = entry.es
	end
end

local data = { config = cfg, rig = parts, commentary = lines, strings = strings }
fs.writeFile("preview/data.json", serde.encode("json", data))
print(string.format(
	"preview/data.json · Config %s · %d líneas · %d textos",
	tostring(Config.VERSION),
	(function()
		local n = 0
		for _, l in lines do
			n += #l
		end
		return n
	end)(),
	(function()
		local n = 0
		for _ in strings do
			n += 1
		end
		return n
	end)()
))
