--[[
	Comprueba que cada ruta `Config.A.B.C` usada en el código existe en Shared/Config.
	Sigue también los alias locales (`local B = Config.Body` → `B.RunSpeed`).
	Uso: lune run scripts/check_config.luau
	Motivo: Vol. II §0.2 — todos los valores viven en Config; una clave mal escrita solo fallaría en Roblox.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local H = require("../tests/harness")

local Config = H.shared("Config")

local files = {}
local function scan(dir: string)
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			scan(p)
		elseif string.sub(name, -5) == ".luau" then
			table.insert(files, p)
		end
	end
end
scan("src")
scan("tests")

-- Recorre una cadena «A.B.C» desde `root`; devuelve la parte que falla o nil.
local function walk(root: any, chain: string): string?
	local node = root
	local walked = {}
	for key in string.gmatch(chain, "[%w_]+") do
		if type(node) ~= "table" then
			return nil -- llegó a un valor (número, función, Color3...): lo que sigue es un método
		end
		local v = node[key]
		table.insert(walked, key)
		if v == nil then
			return table.concat(walked, ".")
		end
		node = v
	end
	return nil
end

local problems = 0
for _, path in files do
	if string.find(path, "Shared/Config.luau", 1, true) or string.find(path, "check_config", 1, true) then
		continue
	end
	local src = fs.readFile(path)
	local aliases: { [string]: any } = {}
	local lineNo = 0
	for line in string.gmatch(src .. "\n", "([^\n]*)\n") do
		lineNo += 1
		if string.match(line, "^%s*%-%-") then
			continue
		end
		-- Alias: local X = (algo.)Config.A.B
		local alias, chain = string.match(line, "local%s+([%w_]+)%s*=%s*[%w_%.]*Config%.([%w_%.]+)%s*$")
		if alias and chain then
			local node: any = Config
			for key in string.gmatch(chain, "[%w_]+") do
				node = if type(node) == "table" then node[key] else nil
			end
			if type(node) == "table" then
				aliases[alias] = node
			end
		end
		for chainUse in string.gmatch(line, "Config%.([%w_][%w_%.]*)") do
			chainUse = string.gsub(chainUse, "%.$", "")
			local bad = walk(Config, chainUse)
			if bad then
				print(string.format("%s:%d: Config.%s no existe", path, lineNo, bad))
				problems += 1
			end
		end
		for name, node in aliases do
			for chainUse in string.gmatch(line, "%f[%w_]" .. name .. "%.([%w_][%w_%.]*)") do
				local bad = walk(node, chainUse)
				if bad then
					print(string.format("%s:%d: %s.%s no existe en Config", path, lineNo, name, bad))
					problems += 1
				end
			end
		end
	end
end

print(string.format("%d rutas de Config rotas", problems))
if problems > 0 then
	process.exit(1)
end
