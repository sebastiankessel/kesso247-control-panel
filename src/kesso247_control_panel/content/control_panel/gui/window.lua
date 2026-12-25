--- The window: the installed mods in a list at the left, the chosen mod's settings at the right, in the look of
-- Platform Picker: groups, a line of help under each name, the values as buttons. A click applies at once;
-- each mod keeps its own settings. A page that fails shows a message, and its mod gets its own icon back.
--
-- What the game does with sizes and alignment (learned in Line Names): a layout ignores a size, a Component
-- keeps it; an inline style has no gravity, so layouts carry classes (window.css.lua).
local P = "kesso247_control_panel::/control_panel/gui/"
local req = ug_require or require -- luacheck: ignore 113

local react = req("::/gui/main/react.lua")
local builtin = req("::/gui/main/builtin.lua")
local styleutil = req("::/gui/main/styleutil.tl")
local globals = req("::/gui/main/game_react_globals.tl")
local log = require(P .. "log.lua")
local pages = require(P .. "pages.lua")
local settings = require(P .. "settings.lua")
local textutil = require(P .. "text.lua")

local width_of, wrap = textutil.width_of, textutil.wrap

local window = {}

window.ID = "kesso247-control-panel" -- also in window.css.lua

local WHITE, MUTED, AMBER = { 1, 1, 1, 1 }, { 0.655, 0.69, 0.722, 1 }, { 0.941, 0.722, 0.251, 1 }
local STRIP = { 0.157, 0.188, 0.216, 1 } -- a row's background
local BUTTON_EXTRA = 16 -- a button is this much wider than the width it is given (measured in the game)
local BUTTON_GAP, LABEL_GAP = 4, 24
-- at the smallest text size; they grow with it (measure)
local MIN_BUTTONS = 3 * 116 + 2 * BUTTON_GAP -- a row's buttons together
local MIN_LABEL = 440 -- room for the help under a setting's name
local ROW_PADDING = 20 -- left and right of a row
local MIN_LIST = 190
local SCROLL_BAR = 24
local HEIGHT = 540 -- of the page at the right, which scrolls

local is_open, nonce, asked = false, 0, nil
local Window

local function text(value, color, tooltip, width)
	local style = { color = color }
	if width then style.size, style.maxSize = { width, -1 }, { width, -1 } end
	return builtin.TextView{
		text = value,
		meta = { class = "font-scale-body", styleSheet = styleutil.makeStyle(style), tooltip = tooltip },
	}
end

local function gap(w, h)
	return builtin.TextView{ text = "", meta = { styleSheet = styleutil.makeStyle{ size = { w, h }, maxSize = { w, h } } } }
end

local function vertical(children, key)
	return builtin.BoxLayout{ orientation = builtin.type.Orientation.Vertical, children = children,
		meta = { class = "k247-col", localKey = key } }
end

local function horizontal(children, class)
	return builtin.BoxLayout{ orientation = builtin.type.Orientation.Horizontal, children = children,
		meta = { class = class or "k247-row" } }
end

-- a block with a padding (a layout has none); padding = { top, right, bottom, left }
local function block(padding, layout, color)
	local style = styleutil.makeStyle{ backgroundColor = color }
	style.padding = api.type.Vec4f.new(padding[1], padding[2], padding[3], padding[4])
	return builtin.Component{ meta = { styleSheet = style }, layout = layout }
end

-- a flat button of the list or the tabs
local function pick_button(label, on, width, pick)
	local style = width and styleutil.makeStyle{ size = { width, -1 }, maxSize = { width, -1 } } or nil
	return builtin.Button{
		meta = { class = on and "k247-tab-on" or "k247-tab", styleSheet = style },
		content = text(label, on and WHITE or MUTED),
		onClick = pick,
	}
end

local function check(value, what)
	assert(type(value) == "string", what .. " is not a text")
end

--- Reads what a page shows now: { page, groups, intro, problem, help }. Every text is checked here, so a mod's bad
-- page gets a message and can't break the window for the others.
local function read(page)
	local ok, result = pcall(function()
		local r = { page = page, groups = page.groups(), intro = page.intro and page.intro(),
			problem = page.problem and page.problem(), help = page.help and page.help() }
		if r.intro then check(r.intro, "intro") end
		if r.problem then check(r.problem, "problem") end
		for _i, group in ipairs(r.groups) do
			check(group.name, "a group's name")
			for _j, s in ipairs(group.settings) do
				check(s.name, "a setting's name")
				check(s.help, "the help of " .. s.name)
				if s.description ~= nil then check(s.description, "the description of " .. s.name) end
				assert(#s.options > 0, "no options: " .. s.name)
				for _k, option in ipairs(s.options) do check(option.label, "an option of " .. s.name) end
				s.now = s.get()
			end
		end
		if r.help then
			if r.help.intro then check(r.help.intro, "the help's intro") end
			for _i, group in ipairs(r.help.groups) do
				check(group.name, "a help group's name")
				for _j, item in ipairs(group.rows) do
					check(item.text, "a help text")
					check(item.image or item.label, "a help row's label or image")
				end
			end
		end
		return r
	end)
	if ok then
		page.failed = nil -- it may have failed before
		return result
	end
	page.failed = true
	log.once("the page of " .. tostring(page.modId) .. " failed: " .. tostring(result))
	return { page = page, groups = {}, problem = _("k247_page_failed") }
end

-- the widths every page uses, so the window keeps its size from mod to mod
local function measure(contents)
	local scale = textutil.font_size() / 14
	local label, buttons = math.ceil(MIN_LABEL * scale), math.ceil(MIN_BUTTONS * scale)
	local list, name, help = math.ceil(MIN_LIST * scale), 0, 0
	for _i, content in ipairs(contents) do
		list = math.max(list, width_of(content.page.name) + 20)
		for _j, group in ipairs(content.groups) do
			for _k, setting in ipairs(group.settings) do
				label = math.max(label, width_of(setting.name))
				local widest, count = 0, #setting.options
				for _l, option in ipairs(setting.options) do widest = math.max(widest, width_of(option.label) + 20) end
				buttons = math.max(buttons, count * widest + (count - 1) * BUTTON_GAP)
			end
		end
		for _j, group in ipairs(content.help and content.help.groups or {}) do
			for _k, item in ipairs(group.rows) do name = math.max(name, item.image and 18 or width_of(item.label)) end
		end
	end
	local row = label + LABEL_GAP + buttons
	help = row - LABEL_GAP - name -- a help text wraps in what the names leave
	return { label = label, buttons = buttons, list = list, name = name, help = help, row = row,
		page = row + ROW_PADDING + SCROLL_BAR }
end

local function setting_row(page, setting, widths, enabled, changed)
	local tooltip = setting.description
	local children = {
		vertical({
			text(setting.name, WHITE, tooltip, widths.label),
			text(wrap(setting.help, widths.label), MUTED, tooltip, widths.label),
		}),
		gap(LABEL_GAP, 1),
	}
	local count = #setting.options
	local each = math.floor((widths.buttons - (count - 1) * BUTTON_GAP) / count)
	for i, option in ipairs(setting.options) do
		local on = option.value == setting.now
		local width = each - BUTTON_EXTRA
		if i == count then width = widths.buttons - (count - 1) * (each + BUTTON_GAP) - BUTTON_EXTRA end
		if i > 1 then children[#children + 1] = gap(BUTTON_GAP, 1) end
		children[#children + 1] = builtin.Button{
			meta = { class = on and "k247-set-on" or "k247-set", tooltip = tooltip, enabled = enabled,
				styleSheet = styleutil.makeStyle{ size = { width, -1 }, maxSize = { width, -1 } } },
			content = text(option.label, on and WHITE or MUTED),
			onClick = function()
				local ok, err = pcall(setting.set, option.value)
				local what = tostring(page.modId) .. " " .. tostring(setting.key) .. " = " .. tostring(option.value)
				if not ok then log.once("could not switch " .. what .. ": " .. tostring(err))
				elseif settings.debug() then log.say("switched " .. what) end
				changed()
			end,
		}
	end
	return block({ 4, 8, 4, 12 }, horizontal(children), STRIP)
end

local function help_row(item, widths)
	local first
	if item.image then
		first = horizontal({
			builtin.ImageView{ path = item.image, scaling = builtin.type.ImageViewScaling.AutoFit,
				meta = { styleSheet = styleutil.makeStyle{ size = { 18, 18 }, maxSize = { 18, 18 }, color = item.color or WHITE } } },
			gap(widths.name - 18, 1),
		})
	else
		first = text(item.label, WHITE, nil, widths.name)
	end
	return block({ 7, 8, 7, 12 }, horizontal({ first, gap(LABEL_GAP, 1),
		text(wrap(item.text, widths.help), item.off and MUTED or WHITE, nil, widths.help) }), STRIP)
end

-- the groups: a heading and the rows make_row(item) draws
local function add_groups(rows, groups, items, make_row)
	for _i, group in ipairs(groups) do
		if #rows > 0 then rows[#rows + 1] = gap(1, 14) end
		rows[#rows + 1] = text(group.name, AMBER)
		rows[#rows + 1] = gap(1, 4)
		for j, item in ipairs(group[items]) do
			if j > 1 then rows[#rows + 1] = gap(1, 2) end
			rows[#rows + 1] = make_row(item)
		end
	end
end

local function page_body(content, widths, show_help, changed)
	local rows = {}
	if show_help then
		if content.help.intro then rows[1] = text(wrap(content.help.intro, widths.row), MUTED) end
		add_groups(rows, content.help.groups, "rows", function(item) return help_row(item, widths) end)
	else
		if content.intro then rows[1] = text(wrap(content.intro, widths.row), MUTED) end
		if content.problem then rows[#rows + 1] = text(wrap(content.problem, widths.row), AMBER) end
		add_groups(rows, content.groups, "settings", function(setting)
			return setting_row(content.page, setting, widths, content.problem == nil, changed)
		end)
	end
	return vertical(rows)
end

-- a ScrollArea takes a Component, not a layout; its key makes each page start at its top
local function scroll(body, width, key)
	return builtin.ScrollArea{
		meta = { localKey = key, styleSheet = styleutil.makeStyle{ size = { width, HEIGHT }, maxSize = { width, HEIGHT } } },
		horizontalPolicy = builtin.type.ScrollBarPolicy.AlwaysOff,
		verticalPolicy = builtin.type.ScrollBarPolicy.AsNeededButAlwaysReserveSpace,
		content = builtin.Component{ layout = body },
	}
end

local function draw(chosen, help, version)
	local contents, shown = {}, nil
	for i, page in ipairs(pages.list()) do
		contents[i] = read(page)
		if page.modId == chosen:old() then shown = contents[i] end
	end
	shown = shown or contents[1]
	local widths = measure(contents)
	local list = {}
	for i, content in ipairs(contents) do
		if i > 1 then list[#list + 1] = gap(1, i == 2 and 12 or 2) end -- the panel's own page stands apart
		list[#list + 1] = pick_button(content.page.name, content == shown, widths.list - BUTTON_EXTRA, function()
			chosen:set(content.page.modId)
			help:set(false)
		end)
	end
	local show_help = help:old() and shown.help ~= nil
	local right = {}
	if shown.help then
		right[1] = horizontal({
			pick_button(_("k247_tab_settings"), not show_help, nil, function() help:set(false) end),
			gap(4, 1),
			pick_button(_("k247_tab_help"), show_help, nil, function() help:set(true) end),
		})
		right[2] = gap(1, 10)
	end
	local body = page_body(shown, widths, show_help, function() version:set(version:old() + 1) end)
	right[#right + 1] = scroll(body, widths.page, "k247-page-" .. shown.page.modId .. (show_help and "-help" or ""))
	return vertical({ block({ 8, 8, 16, 16 }, horizontal({ vertical(list), gap(16, 1), vertical(right) }, "k247-top")) })
end

local Content = react.RegisterRecipe("Kesso247ControlPanelContent", function()
	-- the hooks, always all three: version is set on a click, so the rows show the new value
	local chosen = react.useState(asked)
	local help = react.useState(false)
	local version = react.useState(0)
	local ok, node = pcall(draw, chosen, help, version)
	if ok then return node end
	log.once("the window failed: " .. tostring(node))
	local panel = pages.hub().panel
	if panel then panel.failed = true end -- the mods show their own icons again
	return builtin.BoxLayout{ orientation = builtin.type.Orientation.Vertical,
		children = { builtin.TextView{ text = "[kesso247_control_panel] error: see stdout.txt" } } }
end)
window.Content = Content

local function close()
	if not is_open then return end -- removing the window calls onClose again
	is_open = false
	local windows = globals.getDefaultWindowApi()
	if windows then pcall(windows.removeAllWindows, Window) end
end

Window = react.RegisterWrapperRecipe("Kesso247ControlPanelWindow", builtin.Window, function()
	return builtin.Window{
		id = window.ID,
		title = "K247 Control Panel",
		closable = true,
		movable = true,
		pinnable = true,
		initialX = 0.5,
		initialY = 0.5,
		onClose = close,
		content = builtin.BoxLayout{
			orientation = builtin.type.Orientation.Vertical,
			meta = { localKey = "kesso247-control-panel-" .. tostring(nonce) },
			children = { Content({}) },
		},
	}
end)
window.Window = Window

--- Opens the window on the page of `mod_id` (nil: the panel's own). True when it is open.
function window.show(mod_id)
	close()
	local windows = globals.getDefaultWindowApi()
	if not windows then
		log.once("no window api: can't open the window")
		return false
	end
	asked = mod_id or settings.MOD_ID
	nonce = nonce + 1
	windows.addSingletonWindow(Window, {})
	is_open = true
	return true
end

--- The button: opens the window, or closes it when it is open.
function window.toggle()
	if is_open then return close() end
	window.show()
end

return window
