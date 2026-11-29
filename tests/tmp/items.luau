local process = require("@lune/process")
local H = require("../harness")
local Catalog = H.shared("CatalogDefinitions")
for _, id in process.args do
	local it = Catalog.get(id)
	print(id, "|", it and it.slot, "|", it and it.category, "|", it and it.rarity, "|", it and it.design)
end
