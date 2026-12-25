-- The window, the button and the shared client file together, as the game runs them.
local fake_react = require("fake_react")

local OWN = "kesso247_control_panel"
local P = OWN .. "::/control_panel/gui/"
local EPC, LMS = "kesso247_easy_platform_choices", "kesso247_line_manager_stats"
local fake, windows

local function made(kind)
	return function(t)
		t.kind = kind
		return t
	end
end

local function setup(params)
	mock.reset()
	unload_mod()
	mock.mod_params(params or { [OWN] = {} })
	fake = fake_react.new()
	fake.react.RegisterPluginRecipe = function(_point, name, body) return fake.react.RegisterRecipe(name, body) end
	fake.react.RegisterWrapperRecipe = function(name, _wrapped, body) return fake.react.RegisterRecipe(name, body) end
	windows = { added = 0, removed = 0 }
	windows.api = {
		addSingletonWindow = function(recipe) windows.added, windows.recipe = windows.added + 1, recipe end,
		removeAllWindows = function() windows.removed = windows.removed + 1 end,
	}
	GAME_MODULES = {}
	GAME_MODULES["::/gui/main/react.lua"] = fake.react
	GAME_MODULES["::/gui/main/builtin.lua"] = { BoxLayout = made("BoxLayout"), Button = made("Button"),
		TextView = made("TextView"), Component = made("Component"), ImageView = made("ImageView"), Window = made("Window"),
		ScrollArea = made("ScrollArea"),
		type = { Orientation = { Horizontal = "h", Vertical = "v" }, ImageViewScaling = {}, ScrollBarPolicy = {} } }
	GAME_MODULES["::/gui/main/styleutil.tl"] = { makeStyle = function(t) return t end }
	GAME_MODULES["::/gui/main/main_mod_button_area.tl"] = { MainModButtonAreaExtension = "area" }
	GAME_MODULES["::/gui/main/game_react_globals.tl"] = { getDefaultWindowApi = function() return windows.api end }
end

local function start_panel()
	require(P .. "button.script.lua")
	local button = fake.mount(fake.recipe("Kesso247ControlPanelButton"))
	local node = button.render()
	return button, node.children[1]
end

local function page(id, name, extra)
	local value = { v = false }
	local p = { modId = id, name = name, value = value, groups = function()
		return { { name = "Group", settings = { { key = "x", name = "Setting of " .. name, help = "Help", description = "More",
			options = { { value = false, label = "Off" }, { value = true, label = "On" } },
			get = function() return value.v end, set = function(v) value.v = v end } } } }
	end }
	for k, v in pairs(extra or {}) do p[k] = v end
	return p
end

-- every node of `kind` under `node`, in order
local function all(node, kind, out)
	out = out or {}
	if type(node) ~= "table" then return out end
	if node.kind == kind then out[#out + 1] = node end
	for _i, child in ipairs(node.children or {}) do all(child, kind, out) end
	if node.layout then all(node.layout, kind, out) end
	if node.content then all(node.content, kind, out) end
	return out
end

local function find_button(node, label)
	for _i, b in ipairs(all(node, "Button")) do if b.content.text == label then return b end end
end

local function shows(node, needle)
	for _i, t in ipairs(all(node, "TextView")) do if t.text:gsub("\n", " "):find(needle, 1, true) then return true end end
	return false
end

-- the window's content as the player sees it after a click on the button
local function open_content()
	local content = fake.mount(require(P .. "window.lua").Content)
	return content, content.render({})
end

local function mod_list(node)
	local out = {}
	for _i, b in ipairs(all(node, "Button")) do
		if b.meta.class:find("k247-tab", 1, true) and not b.content.text:find("k247_tab", 1, true) then out[#out + 1] = b.content.text end
	end
	return table.concat(out, ", ")
end

describe("the window", function()
	it("lists its own page first, then the mods from A to Z, and only what is installed", function()
		setup({ [OWN] = {}, zebra = {}, apple = {} })
		local client = require("shared/k247_client.lua")
		client.register(page("zebra", "Zebra"))
		client.register(page("apple", "apple"))
		start_panel()
		local _c, node = open_content()
		assert.are.equal("Control Panel, apple, Zebra", mod_list(node))
		assert.is_true(shows(node, "k247_icons_help"))
	end)
	it("shows the chosen mod, switches its setting at once and draws the new value", function()
		setup()
		local p = page("m", "Mod")
		require("shared/k247_client.lua").register(p)
		start_panel()
		local content, node = open_content()
		find_button(node, "Mod").onClick()
		node = content.render({})
		assert.is_true(shows(node, "Setting of Mod"))
		assert.are.equal("k247-set-on", find_button(node, "Off").meta.class)
		find_button(node, "On").onClick()
		assert.is_true(p.value.v)
		assert.is_true(content.dirty)
		node = content.render({})
		assert.are.equal("k247-set-on", find_button(node, "On").meta.class)
		assert.are.equal("k247-set", find_button(node, "Off").meta.class)
	end)
	it("opens on the page another mod asks for", function()
		setup()
		local client = require("shared/k247_client.lua")
		client.register(page("m", "Mod"))
		start_panel()
		assert.is_true(client.open())
		assert.are.equal(1, windows.added)
		local _c, node = open_content()
		assert.is_true(shows(node, "Setting of Mod"))
		assert.is_true(client.open()) -- open already: opened anew on the page
		assert.are.equal(2, windows.added)
		assert.are.equal(1, windows.removed)
	end)
	it("opens and closes with its button", function()
		setup()
		local _b, node = start_panel()
		node.onClick()
		assert.are.equal(1, windows.added)
		node.onClick()
		assert.are.equal(1, windows.added)
		assert.are.equal(1, windows.removed)
	end)
	it("has a Help tab only for a mod with help", function()
		setup()
		require("shared/k247_client.lua").register(page("m", "Mod", { help = function()
			return { intro = "Intro", groups = { { name = "Clicks", rows = { { label = "Click", text = "Does it", off = true },
				{ image = "x.tga", text = "Icon" } } } } }
		end }))
		start_panel()
		local content, node = open_content()
		assert.is_nil(find_button(node, "k247_tab_help"))
		find_button(node, "Mod").onClick()
		node = content.render({})
		find_button(node, "k247_tab_help").onClick()
		node = content.render({})
		assert.is_true(shows(node, "Does it"))
		assert.is_false(shows(node, "Setting of Mod"))
	end)
	it("asks to update a known mod that is too old, and itself for a page that is too new", function()
		setup({ [OWN] = {}, [EPC] = {} })
		start_panel()
		require(P .. "pages.lua").hub().pages.future = { modId = "future", name = "Future", api = 99, groups = function() error("new") end }
		local content, node = open_content()
		assert.are.equal("Control Panel, Future, Platform Picker", mod_list(node))
		find_button(node, "Platform Picker").onClick()
		assert.is_true(shows(content.render({}), "k247_update_mod"))
		find_button(node, "Future").onClick()
		assert.is_true(shows(content.render({}), "k247_update_panel"))
	end)
	it("shows a message for a page that fails, and the others go on", function()
		setup()
		local client = require("shared/k247_client.lua")
		client.register(page("bad", "Bad", { groups = function() error("boom") end }))
		start_panel()
		local content, node = open_content()
		assert.is_true(shows(node, "k247_icons_help"))
		find_button(node, "Bad").onClick()
		assert.is_true(shows(content.render({}), "k247_page_failed"))
		assert.is_false(client.hidden()) -- its icon comes back
	end)
	it("shows a message for a page with a wrong text or a wrong help, and the others go on", function()
		for _i, extra in ipairs({
			{ help = function() return { groups = { { name = "Clicks" } } } end },
			{ help = function() return { groups = { { name = "Clicks", rows = { { text = "No label" } } } } } end },
			{ intro = function() return 5 end },
			{ groups = function() return { { name = "G", settings = { { name = "S", help = "H", get = function() end,
				options = { { value = 1, label = 1 } } } } } } end },
			{ groups = {} },
		}) do
			setup()
			local client = require("shared/k247_client.lua")
			client.register(page("bad", "Bad", extra))
			start_panel()
			local content, node = open_content()
			assert.is_true(shows(node, "k247_icons_help"))
			assert.is_false(client.hidden())
			find_button(node, "Bad").onClick()
			assert.is_true(shows(content.render({}), "k247_page_failed"))
		end
	end)
	it("takes a page back that works again", function()
		setup()
		local client = require("shared/k247_client.lua")
		local bad, p = true, page("m", "Mod")
		local groups = p.groups
		p.groups = function() return bad and error("not yet") or groups() end
		client.register(p)
		start_panel()
		local content = open_content()
		assert.is_false(client.hidden())
		bad = false
		content.render({})
		assert.is_true(client.hidden())
		assert.is_true(client.open())
	end)
	it("shows why a mod's settings can't be changed, and switches nothing", function()
		setup()
		require("shared/k247_client.lua").register(page("m", "Mod", { problem = function() return "Not now" end }))
		start_panel()
		local content, node = open_content()
		find_button(node, "Mod").onClick()
		node = content.render({})
		assert.is_true(shows(node, "Not now"))
		assert.is_false(find_button(node, "On").meta.enabled)
	end)
	it("keeps every row's buttons equally wide in all", function()
		setup()
		local p = page("m", "Mod")
		local groups = p.groups
		p.groups = function()
			local g = groups()
			g[1].settings[2] = { key = "y", name = "Four", help = "Help", get = function() return 1 end, set = function() end,
				options = { { value = 1, label = "1" }, { value = 2, label = "2" }, { value = 3, label = "3" }, { value = 4, label = "A long label here" } } }
			return g
		end
		require("shared/k247_client.lua").register(p)
		start_panel()
		local content, node = open_content()
		find_button(node, "Mod").onClick()
		node = content.render({})
		local totals = {}
		for _i, strip in ipairs(all(node, "Component")) do
			local cells = strip.layout and strip.layout.children or {}
			if strip.meta and strip.meta.styleSheet.backgroundColor then
				local total = 0
				for i = 3, #cells do
					total = total + cells[i].meta.styleSheet.size[1] + (cells[i].kind == "Button" and 16 or 0)
				end
				totals[#totals + 1] = total
			end
		end
		assert.are.equal(2, #totals)
		assert.are.equal(totals[1], totals[2])
	end)
end)

describe("text widths", function()
	-- seen cut off in the game at "moved." (Seb, 2026-12-25)
	local COST = "The price of each unit you move. You pay when the goods have moved."
	local COST_WIDTH = 31.355 -- in Lato, for each unit of the font size (from the font file)

	it("breaks a help text that does not fit under a setting's name", function()
		setup()
		local wrap = load_mod("text").wrap
		assert.is_true(load_mod("text").width_of(COST) >= COST_WIDTH * 14)
		assert.are.equal("The price of each unit you move. You pay when the goods have\nmoved.", wrap(COST, 440))
	end)

	it("follows the game's text size, and takes the smallest when the game can't say", function()
		setup()
		local text = load_mod("text")
		local small = text.width_of(COST)
		mock.state.font = 1
		assert.are.equal(17, text.font_size())
		assert.is_true(text.width_of(COST) > small * 1.2)
		mock.state.font = 2
		assert.are.equal(19, text.font_size())
		mock.state.font = nil
		assert.are.equal(14, text.font_size())
	end)

	it("never draws a line wider than its box, at any text size", function()
		for font = 0, 2 do
			setup({ [OWN] = {}, [EPC] = {} })
			mock.state.font = font
			local p = page(EPC, "Platform Picker")
			local groups = p.groups()
			groups[1].settings[1].help = COST .. " " .. COST
			p.groups = function() return groups end
			local client = require("shared/k247_client.lua")
			client.register(p)
			start_panel()
			assert.is_true(client.open())
			local _c, node = open_content()
			assert.is_true(shows(node, COST))
			local text, checked = load_mod("text"), 0
			for _i, view in ipairs(all(node, "TextView")) do
				local size = view.meta and view.meta.styleSheet and view.meta.styleSheet.size
				if size and view.text ~= "" then
					for line in view.text:gmatch("[^\n]+") do
						assert.is_true(text.width_of(line) <= size[1], line)
						checked = checked + 1
					end
				end
			end
			assert.is_true(checked >= 4)
			local area = all(node, "ScrollArea")[1].meta.styleSheet.size[1]
			assert.is_true(area + 16 + 260 + 32 <= 1280, "too wide: " .. area) -- a small screen (1280 x 800)
		end
	end)
end)

describe("an icon that only opens settings", function()
	local function icon(client)
		fake.react.RegisterRecipe("Icon", function() return client.useHidden() end)
		return fake.mount(fake.recipe("Icon"))
	end
	it("stays without the panel", function()
		setup({ [LMS] = {} })
		local client = require("shared/k247_client.lua")
		client.register(page(LMS, "Line Insights"))
		assert.is_false(icon(client).render())
		assert.is_false(client.open())
	end)
	it("is hidden from the first frame, whichever loads first", function()
		setup()
		local client = require("shared/k247_client.lua")
		client.register(page("m", "Mod"))
		local i = icon(client)
		assert.is_true(i.render())
		start_panel()
		i.step()
		assert.is_true(i.render())
	end)
	it("comes back when the panel never reports in", function()
		setup()
		local client = require("shared/k247_client.lua")
		client.register(page("m", "Mod"))
		local i = icon(client)
		assert.is_true(i.render())
		for _n = 1, 200 do i.step() end
		assert.is_false(i.render())
		start_panel() -- late, but there
		i.step()
		assert.is_true(i.render())
	end)
	it("comes back when the player wants the icons, and the choice is kept in the save", function()
		setup()
		local client = require("shared/k247_client.lua")
		client.register(page("m", "Mod"))
		local button = start_panel()
		button.step()
		local i = icon(client)
		assert.is_true(i.render())
		local _c, node = open_content()
		find_button(node, "k247_icons_show").onClick()
		i.step()
		assert.is_false(i.render())
		button.step()
		assert.are.same({ version = 1, hideIcons = false }, mock.state.save[OWN])
		local save = mock.state.save
		setup()
		mock.state.save = save
		start_panel().step()
		assert.is_false(require(P .. "settings.lua").hide_icons())
	end)
	it("stays when the panel is too old or its window fails", function()
		setup()
		local client = require("shared/k247_client.lua")
		client.register(page("m", "Mod"))
		local _b, node = start_panel()
		client.API = 2
		assert.is_false(client.hidden())
		client.API = 1
		assert.is_true(client.hidden())
		windows.api.addSingletonWindow = function() error("boom") end
		node.onClick()
		assert.is_false(client.hidden())
	end)
	it("stays when the game can't say which mods are active", function()
		setup()
		mock.state.params = false
		local client = require("shared/k247_client.lua")
		client.register(page("m", "Mod"))
		assert.is_false(client.hidden())
	end)
end)

describe("the save", function()
	it("is not written when it could not be read", function()
		setup()
		mock.state.save_error = true
		local button = start_panel()
		require(P .. "settings.lua").set_hide_icons(false)
		button.step()
		button.step()
		assert.is_nil(next(mock.state.save))
	end)
end)

describe("the example mod", function()
	it("hands over two pages and opens the panel on its own", function()
		setup({ [OWN] = {}, skessel_k247_example = {} })
		package.loaded["skessel_k247_example::/k247_example/k247_client.lua"] = require("dev/skessel_k247_example/content/k247_example/k247_client.lua")
		require("dev/skessel_k247_example/content/k247_example/example.script.lua")
		start_panel()
		fake.mount(fake.recipe("K247ExampleWindow")).render().children[1].onClick()
		local _c, node = open_content()
		assert.are.equal("Control Panel, Helicopter Maintenance (example), Warehouse Transfer (example)", mod_list(node))
		assert.is_true(shows(node, "Example: repair speed"))
		assert.are.equal(0, #fake.mount(fake.recipe("K247ExampleIcon")).render().children)
	end)
end)

describe("strings.json", function()
	it("has every text the code uses in English", function()
		local en = require("json").read("src/" .. OWN .. "/strings.json").en
		for _i, path in ipairs(list_files("src/" .. OWN .. "/content")) do
			if path:match("%.lua$") then
				for key in read_file(path):gmatch('"(k247_[%w_]+)"') do assert.is_truthy(en[key], key) end
			end
		end
	end)
	it("has the same texts in every language", function()
		local all_texts = require("json").read("src/" .. OWN .. "/strings.json")
		for lang, texts in pairs(all_texts) do
			for key in pairs(all_texts.en) do assert.is_truthy(texts[key], lang .. ": " .. key) end
			for key in pairs(texts) do assert.is_truthy(all_texts.en[key], lang .. ": " .. key) end
		end
	end)
end)
