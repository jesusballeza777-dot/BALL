-- Informe: escala que se aplica en partido a cada accesorio para cumplir la regla de 0,3 studs.
-- Uso: lune run tests/report_scales.luau
local H = require("./harness")
local Config = H.shared("Config")
local Catalog = H.shared("CatalogDefinitions")
local CosmeticRules = H.shared("Logic/CosmeticRules")
local BlanditoRig = H.shared("BlanditoRig")
local ArtKit = H.client("CosmeticRenderer/ArtKit")
for _, item in Catalog.Items do
	if item.category == "accesorio" then
		local rec = {}
		local b = {}
		local function add(_, part, size, offset)
			table.insert(rec, { part = part, size = size, offset = offset })
			return {}
		end
		b.box, b.ball, b.cyl, b.panel = add, add, add, add
		b.spin, b.bob, b.pulse = function() end, function() end, function() end
		ArtKit.Accessories[item.itemId](b, Config.Teams.A)
		local s = CosmeticRules.protrusionScale(rec, BlanditoRig.Parts, Config.Cosmetics.MaxProtrusion)
		print(string.format("%-28s %3d %%", item.name, math.floor(s * 100 + 0.5)))
	end
end
