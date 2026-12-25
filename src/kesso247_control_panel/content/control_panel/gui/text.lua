--- Text widths and line breaks, as in Easy Platform Choices (the game's TextViews don't wrap).
local text = {}

-- About how wide a text is, on the safe side (the game can't be asked, and its Lua has no utf8 library): by
-- letters, wider ones for Cyrillic and accents (2 bytes in UTF-8) and for Chinese, Japanese and Korean (3 bytes).
local function width_of(value)
	local width = 0
	for i = 1, #value do
		local b = value:byte(i)
		if b < 128 then width = width + 6.8 elseif b >= 224 then width = width + 14 elseif b >= 192 then width = width + 7.9 end
	end
	return math.ceil(width)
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
