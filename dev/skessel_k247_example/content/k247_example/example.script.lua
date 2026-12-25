--- Made-up pages for trying K247 Control Panel in the game: Helicopter Maintenance and Warehouse Transfer as they might
-- look once they have settings. The switches change nothing. Two buttons: EX only opens settings, so it hides
-- while the panel runs; EX WINDOW stands for a mod with a window of its own and opens the panel on its page.
local P = "skessel_k247_example::/k247_example/"
local req = ug_require or require
local react = req("::/gui/main/react.lua")
local builtin = req("::/gui/main/builtin.lua")
local area = req("::/gui/main/main_mod_button_area.tl")
local client = require(P .. "k247_client.lua")

local values = { a = true, b = 2, c = false, d = 1 }
local function setting(key, name, help, options)
	return { key = key, name = name, help = help, description = help .. " (made up, changes nothing)", options = options,
		get = function() return values[key] end, set = function(v) values[key] = v end }
end
local OFF_ON = { { value = false, label = "Off" }, { value = true, label = "On" } }

local function heli_groups()
	local groups = { { name = "Building", settings = {
		setting("a", "Example: repair automatically", "A made-up switch, to see how two buttons look.", OFF_ON),
		setting("b", "Example: repair speed", "A made-up choice with three values, and a longer line of help that has to continue on a second line.",
			{ { value = 1, label = "Slow" }, { value = 2, label = "Normal" }, { value = 3, label = "Fast" } }),
	} } }
	for i = 1, 3 do -- enough rows to scroll
		groups[#groups + 1] = { name = "More rows " .. i, settings = {
			setting("c", "Example: switch", "These rows are here so the page has to scroll.", OFF_ON),
			setting("d", "Example: four values", "The most values a setting can have.", { { value = 1, label = "One" },
				{ value = 2, label = "Two" }, { value = 3, label = "Three" }, { value = 4, label = "Four" } }),
		} }
	end
	return groups
end

-- one mod registers one page, so the second one goes in the way another mod's copy of the file would put it
client.register({ modId = "skessel_example_warehouse", name = "Warehouse Transfer (example)", groups = function()
	return { { name = "Transfers", settings = { setting("a", "Example: ask before moving", "A made-up switch.", OFF_ON) } } }
end })
client.register({ modId = "skessel_k247_example", name = "Helicopter Maintenance (example)", groups = heli_groups,
	help = function()
		return { intro = "A made-up Help tab.", groups = { { name = "Clicks", rows = {
			{ label = "Click", text = "What a click does." },
			{ label = "Shift + click", text = "What a Shift + click does (Off)", off = true },
		} } } }
	end })

local function row(children)
	return builtin.BoxLayout{ orientation = builtin.type.Orientation.Horizontal, children = children }
end
local function button(label, click) return builtin.Button{ content = builtin.TextView{ text = label }, onClick = click } end

local M = {
	IconOnly = react.RegisterPluginRecipe(area.MainModButtonAreaExtension, "K247ExampleIcon", function()
		if client.useHidden() then return row({}) end
		return row({ button("EX", function() debugPrint("[k247_example] its own settings would open") end) })
	end),
	Window = react.RegisterPluginRecipe(area.MainModButtonAreaExtension, "K247ExampleWindow", function()
		return row({ button("EX WINDOW", function() debugPrint("[k247_example] opened: " .. tostring(client.open())) end) })
	end),
}
function data() return M end
return M
