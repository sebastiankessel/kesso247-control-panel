--- Text widths and line breaks: the game's TextViews don't wrap, and cut off what is wider than they are.
local text = {}

-- How wide each letter from " " to "~" is in the game's font, Lato, in hundredths of the font size
local LETTERS = {
	26, 27, 38, 58, 58, 81, 72, 21, 27, 27, 43, 58, 23, 38, 24, 46, 58, 58, 58, 58, 58, 58, 58, 58,
	58, 58, 25, 27, 58, 58, 58, 45, 84, 68, 65, 67, 77, 58, 57, 74, 77, 28, 43, 67, 52, 93, 77, 81,
	61, 81, 63, 55, 60, 74, 68, 104, 65, 63, 61, 31, 46, 31, 58, 46, 40, 50, 56, 48, 56, 53, 36, 52,
	56, 24, 24, 51, 24, 83, 56, 57, 57, 56, 37, 44, 36, 56, 52, 79, 50, 52, 46, 31, 26, 31, 58,
}
-- letters of 2 bytes in UTF-8, Latin and others, small and capital, and of 3 bytes; on the safe side
local ACCENT, ACCENT_CAPITAL, CYRILLIC, CYRILLIC_CAPITAL, ASIAN = 60, 78, 66, 80, 100
local SPARE = 1.03

--- The size of body text at the player's "Text Scaling" (Settings, Interface): the game's font_scaling.css.lua.
function text.font_size()
	local ok, size = pcall(function()
		local class, classes = api.util.getFontScaleClass(), api.type["enum"].FontScaleClass
		return class == classes.Small and 14 or class == classes.Medium and 17 or 19
	end)
	return ok and size or 14
end

--- How wide a text is in the font "font-scale-body", a little on the safe side.
local function width_of(value)
	local width = 0
	for i = 1, #value do
		local b = value:byte(i)
		if b < 128 then width = width + (LETTERS[b - 31] or 0)
		elseif b >= 224 then width = width + ASIAN
		elseif b >= 208 then
			local capital = b == 208 and (value:byte(i + 1) or 0) < 176
			width = width + (capital and CYRILLIC_CAPITAL or CYRILLIC)
		elseif b >= 192 then
			local capital = b == 195 and (value:byte(i + 1) or 0) < 160
			width = width + (capital and ACCENT_CAPITAL or ACCENT)
		end
	end
	return math.ceil(width / 100 * text.font_size() * SPARE)
end
text.width_of = width_of

local function set_of(marks)
	local set = {}
	for mark in marks:gmatch("%S+") do set[mark] = true end
	return set
end
-- marks that never start a line, and marks that never end one
local CLOSING = set_of("。 、 ， ： ； ！ ？ 」 』 ” ） 》 . , : ; ! ? ) ー "
	.. "っ ゃ ゅ ょ ッ ャ ュ ョ ァ ィ ゥ ェ ォ")
local OPENING = set_of("「 『 “ （ 《 (")

-- the parts of a word that a line may break between: for Chinese and Japanese (3 bytes, first byte 227 to 233)
-- each character, with Latin text and numbers inside kept whole; any other word is one part
local function parts_of(word)
	if not word:find("[\227-\233]") then return { word } end
	local parts, latin, glue = {}, false, false
	for char in word:gmatch("[^\128-\191][\128-\191]*") do
		local is_latin = #char < 3
		if #parts > 0 and (glue or CLOSING[char] or (latin and is_latin)) then
			parts[#parts] = parts[#parts] .. char
		else
			parts[#parts + 1] = char
		end
		glue, latin = OPENING[char] or false, is_latin
	end
	return parts
end

--- Splits a text into lines about `width` wide, since the game's TextViews don't wrap: at spaces, and between
-- Chinese and Japanese characters, which have no spaces.
local function wrap(value, width)
	local lines, line = {}, ""
	for word in value:gmatch("%S+") do
		for i, part in ipairs(parts_of(word)) do
			local longer = line .. (i == 1 and line ~= "" and " " or "") .. part
			if line ~= "" and width_of(longer) > width then
				lines[#lines + 1] = line
				line = part
			else
				line = longer
			end
		end
	end
	lines[#lines + 1] = line
	return table.concat(lines, "\n")
end
text.wrap = wrap

return text
