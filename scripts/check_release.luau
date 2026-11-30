--[[
	Comprobación previa a la publicación (Vol. III DOC 14 §14.2, prompt 23).
	Uso: lune run scripts/check_release.luau [--dia=1..7] [--vispera] [--sev1]

	Falla (código 1) si:
	  1. hay algún caso BLOQUEANTE abierto en docs/QA.md (estado ❌ o «bloqueante»);
	  2. algún texto de Strings no tiene sus tres idiomas (es, en, pt) o algún aviso N-xx no tiene texto;
	  3. falta algún interruptor de emergencia del §14.3 o no tiene valor por defecto booleano;
	  4. la página de la experiencia no tiene sus tres descripciones o dice algo que nunca debe decir (§13.4);
	  5. la versión de Config no tiene su entrada en el historial (DOC 02 §2.17);
	  6. (con --dia) hoy no es día de publicación: solo de martes a jueves, nunca la víspera de un evento,
	     salvo un arreglo SEV1 (D-55).
	Lo que esta comprobación NO puede ver (24 h en pruebas, migraciones con perfiles copiados, nota de cambios,
	versión anterior anotada, persona de guardia 2 h) se pide en docs/RUNBOOK.md antes de publicar.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local H = require("../tests/harness")

local Config = H.shared("Config")
local Strings = H.shared("Content/Strings")
local Brand = H.shared("Content/Brand")
local AlertRules = H.shared("Logic/AlertRules")

local problems = {}
local function fail(msg: string)
	table.insert(problems, msg)
end

-- 1. Casos bloqueantes abiertos en el QA.
local qa = fs.readFile("docs/QA.md")
for line in string.gmatch(qa, "[^\n]+") do
	if string.match(line, "^| QA%-") then
		-- Solo cuenta la columna «Estado» (la cuarta): | ID | Área | Caso | Estado | Cómo |
		local cells = string.split(line, "|")
		local estado = string.lower(cells[5] or "")
		if string.find(estado, "❌") or string.find(estado, "bloqueante") then
			fail("caso bloqueante abierto: " .. string.sub(line, 1, 80))
		end
	end
end

-- 2. Textos en los tres idiomas.
local missing = 0
for key, entry in Strings.T do
	for _, lang in Config.Commentary.Languages do
		if type(entry) ~= "table" or type(entry[lang]) ~= "string" or entry[lang] == "" then
			missing += 1
			if missing <= 10 then
				fail(string.format("texto sin %s: %s", lang, key))
			end
		end
	end
end
for _, code in Config.Notices.Codes do
	if not Strings.T["aviso_" .. code] then
		fail("aviso sin texto: " .. code)
	end
end

-- 3. Interruptores de emergencia (§14.3).
local needed = {
	"Tienda",
	"Ranked",
	"Torneos",
	"CanonesTejado",
	"OlaPlaya",
	"Capturas",
	"VideoRecompensado",
	"VocesComentaristas",
	"CreacionClubes",
	"UnirRegiones",
}
for _, name in needed do
	local s = Config.LiveOps.Switches[name]
	if not s or type(s.default) ~= "boolean" then
		fail("falta el interruptor " .. name)
	end
end

-- 4. Página de la experiencia.
for _, lang in { "es", "en", "pt" } do
	local d = Brand.Page.Description[lang]
	if type(d) ~= "string" or #d < 40 then
		fail("descripción de la página sin " .. lang)
	else
		for _, banned in Brand.Page.NeverSays do
			if string.find(string.lower(d), string.lower(banned), 1, true) then
				fail("la descripción (" .. lang .. ") dice «" .. banned .. "»")
			end
		end
	end
end

-- 5. Versión de Config registrada.
local last = Config.CHANGELOG[#Config.CHANGELOG]
if not last or last.version ~= Config.VERSION then
	fail("Config.VERSION " .. Config.VERSION .. " sin entrada en CHANGELOG")
end

-- 6. Día de publicación.
local day, eve, sev1 = nil, false, false
for _, a in process.args do
	local d = string.match(a, "^%-%-dia=(%d)$")
	if d then
		day = tonumber(d)
	elseif a == "--vispera" then
		eve = true
	elseif a == "--sev1" then
		sev1 = true
	end
end
if day and not AlertRules.canRelease(day, eve, sev1, Config) then
	fail("hoy no se publica (D-55): solo de martes a jueves y nunca la víspera de un evento, salvo SEV1")
end

if #problems > 0 then
	print("✗ La versión NO se puede publicar:")
	for _, p in problems do
		print("  - " .. p)
	end
	process.exit(1)
end
print(
	string.format(
		"✓ Lista de publicación en verde (Config %s, %d textos en 3 idiomas)",
		Config.VERSION,
		(function()
			local n = 0
			for _ in Strings.T do
				n += 1
			end
			return n
		end)()
	)
)
