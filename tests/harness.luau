--[[
	Arnés de pruebas para Lune.

	Emula el árbol de Roblox (`script.Parent.X`) sobre el sistema de archivos según el mapeo de Rojo,
	para cargar los módulos puros de src/ReplicatedStorage/Shared sin modificarlos.
	Proporciona tipos de datos reales de Roblox (Vector3, CFrame, Color3, Vector2, Random, Instance)
	mediante @lune/roblox.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local H = {}

local ROOT = "src/ReplicatedStorage/Shared"

-- Nodo virtual que imita a una Instance para `script.Parent.Child`.
local nodeCache = {}
local moduleCache = {}

local makeNode

-- Índice del árbol leído una sola vez (las llamadas de fs ceden y no pueden ir en metamétodos).
local FILES: { [string]: string } = {} -- ruta → código fuente
local DIRS: { [string]: boolean } = {}
local function scan(dir: string)
	DIRS[dir] = true
	for _, name in fs.readDir(dir) do
		local p = dir .. "/" .. name
		if fs.isDir(p) then
			scan(p)
		elseif string.sub(name, -5) == ".luau" then
			FILES[p] = fs.readFile(p)
		end
	end
end
scan(ROOT)
scan("src/StarterPlayerScripts")

local function childPath(dir: string, name: string): (string?, string?)
	local file = dir .. "/" .. name .. ".luau"
	if FILES[file] then
		return file, "file"
	end
	local folder = dir .. "/" .. name
	if DIRS[folder] then
		if FILES[folder .. "/init.luau"] then
			return folder, "initdir"
		end
		return folder, "dir"
	end
	return nil, nil
end

function makeNode(path: string, kind: string, parentPath: string?)
	local key = path
	if nodeCache[key] then
		return nodeCache[key]
	end
	local node = {}
	local meta = {}
	meta.__index = function(_, k)
		if k == "Parent" then
			if parentPath == nil then
				return nil
			end
			local grand = string.match(parentPath, "^(.*)/[^/]+$")
			return makeNode(parentPath, "dir", grand)
		elseif k == "Name" then
			return string.match(path, "([^/]+)$")
		elseif k == "__path" then
			return path
		elseif k == "__kind" then
			return kind
		elseif k == "WaitForChild" or k == "FindFirstChild" then
			return function(self, name)
				return self[name]
			end
		end
		local dir = if kind == "file" then string.match(path, "^(.*)/[^/]+$") else path
		if kind == "file" then
			return nil
		end
		local p, ck = childPath(dir, k)
		if not p then
			error(string.format("[harness] '%s' no existe en %s", tostring(k), dir), 2)
		end
		return makeNode(p, ck :: string, path)
	end
	setmetatable(node, meta)
	nodeCache[key] = node
	return node
end

local function warnImpl(...)
	print("[warn]", ...)
end

-- Polyfill de Random (Lune no lo incluye): generador congruencial determinista.
local RandomPolyfill = {}
RandomPolyfill.__index = RandomPolyfill
function RandomPolyfill.new(seed: number?)
	return setmetatable({ s = (math.floor(seed or os.clock() * 1e6) % 2147483646) + 1 }, RandomPolyfill)
end
function RandomPolyfill:NextNumber(a: number?, b: number?)
	self.s = (self.s * 48271) % 2147483647
	local u = self.s / 2147483647
	if a and b then
		return a + (b - a) * u
	end
	return u
end
function RandomPolyfill:NextInteger(a: number, b: number)
	return math.floor(self:NextNumber(a, b + 1 - 1e-9))
end
H.Random = RandomPolyfill

local requireNode

local function loadModule(file: string, scriptNode)
	if moduleCache[file] ~= nil then
		return moduleCache[file]
	end
	local source = FILES[file] or error("[harness] no existe " .. file)
	local env = setmetatable({
		script = scriptNode,
		require = requireNode,
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		Instance = roblox.Instance,
		Enum = roblox.Enum,
		ColorSequence = roblox.ColorSequence,
		NumberRange = roblox.NumberRange,
		Random = RandomPolyfill,
		warn = warnImpl,
		typeof = typeof,
		game = setmetatable({}, {
			__index = function()
				error("[harness] los módulos puros no deben usar `game`", 2)
			end,
		}),
	}, { __index = _G })
	local fn = luau.load(source, { debugName = file, environment = env })
	local result = fn()
	moduleCache[file] = result
	return result
end

function requireNode(target)
	if type(target) == "string" then
		return require(target)
	end
	local path = target.__path
	local kind = target.__kind
	if kind == "file" then
		return loadModule(path, target)
	elseif kind == "initdir" then
		return loadModule(path .. "/init.luau", target)
	end
	error("[harness] no se puede requerir una carpeta: " .. tostring(path))
end

-- Carga un módulo de Shared por ruta relativa ("Logic/GrabValidator").
function H.shared(rel: string)
	local parts = string.split(rel, "/")
	local node = makeNode(ROOT, "dir", "src/ReplicatedStorage")
	for _, p in parts do
		node = node[p]
	end
	return requireNode(node)
end

-- Carga un módulo del cliente por ruta relativa ("CosmeticRenderer/ArtKit"); solo módulos sin servicios.
function H.client(rel: string)
	local parts = string.split(rel, "/")
	local node = makeNode("src/StarterPlayerScripts", "dir", "src")
	for _, p in parts do
		node = node[p]
	end
	return requireNode(node)
end

---------------------------------------------------------------------------
-- Mini framework de pruebas
---------------------------------------------------------------------------
local results = { passed = 0, failed = 0, failures = {} }
local currentSuite = ""

function H.describe(name: string, fn)
	currentSuite = name
	print("\n● " .. name)
	fn()
end

function H.it(name: string, fn)
	local ok, err = pcall(fn)
	if ok then
		results.passed += 1
		print("  ✓ " .. name)
	else
		results.failed += 1
		table.insert(results.failures, currentSuite .. " › " .. name .. ": " .. tostring(err))
		print("  ✗ " .. name .. "\n      " .. tostring(err))
	end
end

function H.expect(v)
	local e = {}
	function e.toBe(x)
		if v ~= x then
			error(string.format("se esperaba %s, se obtuvo %s", tostring(x), tostring(v)), 2)
		end
	end
	function e.toBeTruthy()
		if not v then
			error("se esperaba verdadero, se obtuvo " .. tostring(v), 2)
		end
	end
	function e.toBeFalsy()
		if v then
			error("se esperaba falso, se obtuvo " .. tostring(v), 2)
		end
	end
	function e.toBeNear(x, eps)
		if math.abs(v - x) > (eps or 1e-6) then
			error(string.format("se esperaba ≈%s, se obtuvo %s", tostring(x), tostring(v)), 2)
		end
	end
	function e.toBeAtLeast(x)
		if v < x then
			error(string.format("se esperaba ≥ %s, se obtuvo %s", tostring(x), tostring(v)), 2)
		end
	end
	function e.toBeAtMost(x)
		if v > x then
			error(string.format("se esperaba ≤ %s, se obtuvo %s", tostring(x), tostring(v)), 2)
		end
	end
	return e
end

function H.results()
	return results
end

H.roblox = roblox

return H
