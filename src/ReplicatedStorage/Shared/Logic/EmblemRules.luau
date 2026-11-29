--[[
	EmblemRules — editor combinatorio de emblemas (DOC 04 §4.5, D-09, US-08).

	40 símbolos, 12 formas, 16 colores y 10 patrones. No hay dibujo libre porque:
	  · el vídeo recompensado exige «no free-form user creation»;
	  · EditableImage exige un creador mayor de 13 años con DNI verificado.
	US-08: "Edito el emblema por piezas — solo combinatorio; nombre filtrado".
]]

local EmblemRules = {}

EmblemRules.Symbols = {
	"★",
	"♥",
	"♦",
	"♣",
	"♠",
	"☀",
	"☂",
	"☁",
	"⚡",
	"✿",
	"❄",
	"⚓",
	"☘",
	"✚",
	"✦",
	"♛",
	"♞",
	"☾",
	"✈",
	"⚑",
	"♫",
	"☯",
	"✪",
	"❖",
	"✧",
	"◉",
	"✱",
	"⌘",
	"♨",
	"☕",
	"✂",
	"✎",
	"☮",
	"❀",
	"✺",
	"⬆",
	"♺",
	"☄",
	"✌",
	"♔",
}

EmblemRules.Shapes = {
	"Circulo",
	"Cuadrado",
	"Redondeado",
	"Rombo",
	"Pildora",
	"Anillo",
	"Escudo",
	"Hexagono",
	"Estrella",
	"Corazon",
	"Triangulo",
	"Nube",
}

EmblemRules.Colors = {
	Color3.fromRGB(176, 38, 47), -- rojo Trapoball
	Color3.fromRGB(238, 112, 38),
	Color3.fromRGB(246, 196, 60),
	Color3.fromRGB(120, 190, 70),
	Color3.fromRGB(40, 150, 110),
	Color3.fromRGB(46, 170, 200),
	Color3.fromRGB(38, 118, 222),
	Color3.fromRGB(70, 60, 170),
	Color3.fromRGB(150, 80, 190),
	Color3.fromRGB(226, 110, 170),
	Color3.fromRGB(140, 90, 60),
	Color3.fromRGB(235, 220, 190),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(150, 150, 150),
	Color3.fromRGB(60, 60, 64),
	Color3.fromRGB(20, 20, 24),
}

EmblemRules.Patterns = {
	"Liso",
	"Rayas",
	"Lunares",
	"Cuadros",
	"Diagonal",
	"Mitad",
	"Borde",
	"Cruz",
	"Banda",
	"Degradado",
}

-- Emblema por defecto.
function EmblemRules.default()
	return { shape = 7, symbol = 1, pattern = 1, colors = { 1, 13, 3 } }
end

-- Valida que el emblema solo use piezas del catálogo combinatorio.
function EmblemRules.validate(emblem, cfg): (boolean, string?)
	if type(emblem) ~= "table" then
		return false, "formato"
	end
	local function intIn(v, max)
		return type(v) == "number" and v == math.floor(v) and v >= 1 and v <= max
	end
	if not intIn(emblem.shape, cfg.Emblem.Shapes) then
		return false, "forma"
	end
	if not intIn(emblem.symbol, cfg.Emblem.Symbols) then
		return false, "simbolo"
	end
	if not intIn(emblem.pattern, cfg.Emblem.Patterns) then
		return false, "patron"
	end
	if type(emblem.colors) ~= "table" or #emblem.colors ~= 3 then
		return false, "colores"
	end
	for _, c in emblem.colors do
		if not intIn(c, cfg.Emblem.Colors) then
			return false, "colores"
		end
	end
	-- Ningún otro campo (evita colar datos libres).
	for k in emblem do
		if k ~= "shape" and k ~= "symbol" and k ~= "pattern" and k ~= "colors" then
			return false, "campo_extra"
		end
	end
	return true, nil
end

-- Copia limpia (solo los campos válidos).
function EmblemRules.clean(emblem)
	return {
		shape = emblem.shape,
		symbol = emblem.symbol,
		pattern = emblem.pattern,
		colors = { emblem.colors[1], emblem.colors[2], emblem.colors[3] },
	}
end

-- Validación previa del nombre (el filtrado real usa TextService en el servidor).
function EmblemRules.nameShapeOk(name: string, cfg): (boolean, string?)
	if type(name) ~= "string" then
		return false, "formato"
	end
	local trimmed = string.match(name, "^%s*(.-)%s*$") or ""
	local len = utf8.len(trimmed) or #trimmed
	if len < cfg.Club.NameMin or len > cfg.Club.NameMax then
		return false, "longitud"
	end
	if string.find(trimmed, "[%c]") then
		return false, "caracteres"
	end
	return true, nil
end

return EmblemRules
