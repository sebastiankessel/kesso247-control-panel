--- The button in the mod button area at the top of the screen. Once drawn, it tells the other Kesso247 mods that the
-- panel runs, so they hide icons that only open settings. It loads while the game UI starts, so the window loads on
-- the first click, inside pcall: an error is logged, the other mods' icons come back, and the game UI goes on.
local P = "kesso247_control_panel::/control_panel/gui/"
local req = ug_require or require -- luacheck: ignore 113

local react = req("::/gui/main/react.lua")
local builtin = req("::/gui/main/builtin.lua")
local styleutil = req("::/gui/main/styleutil.tl")
local log = require(P .. "log.lua")
local pages = require(P .. "pages.lua")
local settings = require(P .. "settings.lua")

local area_ok, area = pcall(req, "::/gui/main/main_mod_button_area.tl")
local extension = area_ok and type(area) == "table" and area.MainModButtonAreaExtension or nil

local panel = { api = pages.API, ready = false, failed = false, hide_icons = settings.hide_icons }
pages.hub().panel = panel

-- runs the window's function `name`; false when it failed
local function call(name, ...)
	local ok, result = pcall(function(...) return require(P .. "window.lua")[name](...) end, ...)
	if ok then return result end
	panel.failed = true
	log.once("could not open the window: " .. tostring(result))
	return false
end

function panel.open(mod_id) return call("show", mod_id) end

local function step()
	local ok, err = pcall(function()
		settings.load()
		settings.step()
	end)
	if not ok then log.once("could not keep the settings: " .. tostring(err)) end
end

-- the K gear (tools/art/make_icon.py draws it); a short text when it can't be shown
local function icon()
	local ok, node = pcall(function()
		return builtin.ImageView{
			meta = { styleSheet = styleutil.makeStyle{ size = { 26, 26 } } },
			path = P .. "k247_toolbar.tga",
			scaling = builtin.type.ImageViewScaling.AutoFit,
		}
	end)
	if ok then return node end
	log.once("toolbar icon failed: " .. tostring(node))
	return builtin.TextView{ text = "K247" }
end

local function button()
	react.onStep(step)
	local ok, node = pcall(function()
		return builtin.BoxLayout{
			orientation = builtin.type.Orientation.Horizontal,
			children = {
				builtin.Button{
					meta = { class = "k247-toolbar", tooltip = "K247 Control Panel\n" .. _("k247_about") },
					content = icon(),
					onClick = function() call("toggle") end,
				},
			},
		}
	end)
	if ok then
		panel.ready = true
		return node
	end
	panel.failed = true
	log.once("toolbar button failed: " .. tostring(node))
	return builtin.BoxLayout{ orientation = builtin.type.Orientation.Horizontal, children = {} }
end

local ModButton
if extension then
	ModButton = react.RegisterPluginRecipe(extension, "Kesso247ControlPanelButton", button)
else
	panel.failed = true
	log.once("mod button area not found; no button")
	ModButton = react.RegisterRecipe("Kesso247ControlPanelButton", button)
end

local M = { ModButton = ModButton }

-- the game loads *.script.lua resources by calling data()
function data()
	return M
end

return M
