-- Compila todos los .luau del proyecto con el compilador de Luau para detectar errores de sintaxis.
-- Uso: lune run scripts/check_syntax.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local failures = 0
local count = 0
local function walk(dir)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			walk(p)
		elseif string.sub(name, -5) == ".luau" then
			count += 1
			local ok, err = pcall(luau.compile, fs.readFile(p))
			if not ok then
				failures += 1
				print("✗ " .. p .. "\n   " .. tostring(err))
			end
		end
	end
end
walk("src")
walk("tests")
print(string.format("%d archivos, %d con errores de sintaxis", count, failures))
if failures > 0 then
	process.exit(1)
end
