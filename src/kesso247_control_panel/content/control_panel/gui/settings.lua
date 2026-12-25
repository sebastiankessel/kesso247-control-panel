--- The Control Panel's own settings. "Icons in the top menu" is kept in the save, in this mod's GUI save data; the
-- debug log is for the session only.
local P = "kesso247_control_panel::/control_panel/gui/"
local log = require(P .. "log.lua")

local settings = {}

settings.MOD_ID = "kesso247_control_panel"
local SAVE_VERSION = 1

local hide, debug = true, false
local loaded, dirty, save_failed = false, false, false

--- Whether icons that only open settings are hidden.
function settings.hide_icons() return hide end
function settings.debug() return debug end

function settings.set_hide_icons(on)
	if hide == on then return end
	hide, dirty = on, true
end

function settings.set_debug(on) debug = on end

--- Called on the button's steps, does its work once: takes what the save keeps.
function settings.load()
	if loaded or save_failed then return end
	local ok, data = pcall(function() return api.gui.game.getGuiSaveData(settings.MOD_ID) end)
	if not ok then
		save_failed = true -- nothing is written this session, so the save keeps what it had
		log.once("could not read the settings kept in the save (" .. tostring(data) .. ")")
		return
	end
	loaded = true
	if dirty or type(data) ~= "table" or tonumber(data.version) ~= SAVE_VERSION then return end
	if type(data.hideIcons) == "boolean" then hide = data.hideIcons end
end

--- Called on the button's steps: writes a change into the save.
function settings.step()
	if not dirty or not loaded or save_failed then return end
	dirty = false
	local ok, err = pcall(function()
		api.gui.game.setGuiSaveData(settings.MOD_ID, { version = SAVE_VERSION, hideIcons = hide })
	end)
	if not ok then
		save_failed = true
		log.once("could not keep the settings in the save (" .. tostring(err) .. ")")
	end
end

return settings
