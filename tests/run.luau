--[[
	Ejecutor de pruebas: `lune run tests/run.luau` desde la raíz del repositorio.
	Cubre los módulos puros de src/ReplicatedStorage/Shared (reglas, catálogo y los QA-01…QA-44 automatizables).
]]

local process = require("@lune/process")
local H = require("./harness")

local specs = {
	"./specs/physics_rules.spec",
	"./specs/match_flow.spec",
	"./specs/meta.spec",
	"./specs/vol2_meta.spec",
	"./specs/art.spec",
	"./specs/vol3.spec",
	"./specs/arcade.spec",
	"./specs/alejandria.spec",
	"./specs/u09.spec",
	"./specs/moldes.spec",
	"./specs/u12.spec",
	"./specs/u14_lastre.spec",
	"./specs/u14_rig.spec",
	"./specs/appearance.spec",
	"./specs/u15.spec",
	"./specs/u16.spec",
	"./specs/u16_peligros.spec",
	"./specs/u17_estadios.spec",
}

print("TRAPOBALL · pruebas de lógica (Lune)")
for _, path in specs do
	local ok, err = pcall(function()
		local spec = require(path)
		spec(H)
	end)
	if not ok then
		print("\n✗ Error cargando " .. path .. ": " .. tostring(err))
		H.results().failed += 1
		table.insert(H.results().failures, path .. ": " .. tostring(err))
	end
end

local r = H.results()
print(string.format("\n%d correctas, %d fallidas", r.passed, r.failed))
if r.failed > 0 then
	print("\nFallos:")
	for _, f in r.failures do
		print("  - " .. f)
	end
	process.exit(1)
end
