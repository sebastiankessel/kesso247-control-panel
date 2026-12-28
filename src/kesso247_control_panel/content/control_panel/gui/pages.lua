--- What the window shows: the Control Panel's own page first, then the installed mods from A to Z.
local P = "kesso247_control_panel::/control_panel/gui/"
local req = ug_require or require -- luacheck: ignore 113
local react = req("::/gui/main/react.lua")
local log = require(P .. "log.lua")
local settings = require(P .. "settings.lua")

local pages = {}

pages.API = 1 -- the newest page version this panel can show (shared/k247_client.lua)

-- mods with settings: when one is installed without handing over a page, it is too old
local KNOWN = {
	kesso247_easy_platform_choices = "Platform Picker",
	kesso247_line_manager_stats = "Line Insights",
	kesso247_line_name_studio = "Line Name Studio",
	kesso247_warehouse_transfer = "Warehouse Transfer",
}

--- The table all Kesso247 mods share (shared/k247_client.lua).
function pages.hub()
	local h = react.k247ControlPanel
	if type(h) ~= "table" then
		h = { pages = {} }
		react.k247ControlPanel = h
	end
	return h
end

local function switch(key, name, help, off, on, get, set)
	return { key = key, name = _(name), help = _(help), description = _(help),
		options = { { value = false, label = _(off) }, { value = true, label = _(on) } }, get = get, set = set }
end

local OWN = {
	modId = settings.MOD_ID,
	name = "Control Panel",
	api = pages.API,
	groups = function()
		return {
			{ name = _("k247_group_menu"), settings = {
				switch("icons", "k247_icons", "k247_icons_help", "k247_icons_show", "k247_icons_hide",
					settings.hide_icons, settings.set_hide_icons),
			} },
			{ name = _("k247_group_problem"), settings = {
				switch("debug", "k247_debug", "k247_debug_help", "k247_off", "k247_on", settings.debug, settings.set_debug),
			} },
		}
	end,
}

-- a page with only a message
local function notice(id, name, message)
	return { modId = id, name = name, api = pages.API, groups = function() return {} end,
		problem = function() return _(message) end }
end

--- The pages in the order of the list at the left.
function pages.list()
	local rest, seen = {}, {}
	for id, page in pairs(pages.hub().pages) do
		seen[id] = true
		if type(page) ~= "table" or type(page.name) ~= "string" or type(page.groups) ~= "function" then
			if type(page) == "table" then page.failed = true end -- its mod shows its own icon again
			log.once("the page of " .. tostring(id) .. " has no name or no groups function")
			local name = type(page) == "table" and type(page.name) == "string" and page.name or KNOWN[id] or tostring(id)
			page = notice(id, name, "k247_page_failed")
		elseif (tonumber(page.api) or 0) > pages.API then
			page = notice(id, page.name, "k247_update_panel")
		end
		rest[#rest + 1] = page
	end
	local ok, params = pcall(function() return api.engine.config.getModParams() end)
	for id, name in pairs(KNOWN) do
		if ok and type(params) == "table" and params[id] ~= nil and not seen[id] then
			rest[#rest + 1] = notice(id, name, "k247_update_mod")
		end
	end
	table.sort(rest, function(a, b)
		local x, y = a.name:lower(), b.name:lower()
		if x == y then return a.modId < b.modId end
		return x < y
	end)
	table.insert(rest, 1, OWN)
	return rest
end

return pages
