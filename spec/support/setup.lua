--- Loaded before every spec file (tools/lua/run_specs.js): makes the mod's modules loadable outside
-- the game, installs the mock engine (global `mock`, `api`, `debugPrint`, `LOG`, `_`) and resolves the
-- game's own modules ("::/...") to stand-ins.
package.path = "spec/support/?.lua;" .. package.path

MOD_ID = "kesso247_control_panel"
local CONTENT = "src/" .. MOD_ID .. "/content"

local fake_react = require("fake_react")
require("json") -- uses utf8, so it loads first
-- the game's Lua has no utf8 library, so the mod must not need it
utf8 = nil -- luacheck: ignore 121

-- Game modules a spec provides ("::/gui/main/cargo_util.tl" -> table); others answer fake_react.any().
GAME_MODULES = {}

local function searcher(name)
	local own = name:match("^" .. MOD_ID .. "::(/.*)$")
	local path = own and CONTENT .. own or name:match("^(shared/.+%.lua)$") or name:match("^(dev/.+%.lua)$")
	if path then
		local read_ok, code = pcall(read_file, path)
		if not read_ok then return "\n\tno file '" .. path .. "'" end
		-- named as the game names it (observed in game: debug.getinfo gives "<mod id>::/path")
		-- the game's Lua has no rawget, rawset, getmetatable or setmetatable (v1.2 in game: "attempt to call
		-- global 'rawget'"): the mod's files see none of them
		local env = setmetatable({}, {
			__index = function(_t, k)
				if k == "rawget" or k == "rawset" or k == "getmetatable" or k == "setmetatable" then return nil end
				return _G[k]
			end,
			__newindex = function(_t, k, v) _G[k] = v end,
		})
		local chunk, err = load(code, "@" .. name, "t", env)
		if not chunk then error(err) end
		return chunk, path
	end
	-- a load-time path ("/x.lua") is this mod's file: load it under its qualified name, so both forms
	-- share one instance
	if name:sub(1, 1) == "/" then
		return function() return require(MOD_ID .. "::" .. name) end
	end
	if name:sub(1, 3) == "::/" then
		return function()
			local stub = GAME_MODULES[name]
			if stub == nil then stub = fake_react.any() end
			return stub
		end
	end
	return nil
end
table.insert(package.searchers, 2, searcher)

--- Forgets every loaded module of this mod and of the game, so the next require loads them anew
-- (with the stand-ins now in GAME_MODULES).
function unload_mod()
	for name in pairs(package.loaded) do
		if type(name) == "string" and (name:find("^" .. MOD_ID .. "::") or name:find("^shared/") or name:find("^dev/") or name:sub(1, 1) == "/"
			or name:sub(1, 3) == "::/") then
			package.loaded[name] = nil
		end
	end
end

--- This mod's module `file` ("settings" -> .../gui/settings.lua), freshly loaded.
function load_mod(file)
	return require(MOD_ID .. "::/control_panel/gui/" .. file .. ".lua")
end

_ = function(s) return s end -- luacheck: ignore 121

mock = require("mock_engine")
mock.reset()
