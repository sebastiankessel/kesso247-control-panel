--- The parts of the Transport Fever 3 engine API this mod reads. Installs the globals `api`, `debugPrint` and `LOG`.
local mock = {}

--- An empty game: no mod params, nothing in the save.
function mock.reset()
	local state = { params = {}, save = {}, save_error = false, font = 0 }
	mock.state = state
	LOG = {}
	debugPrint = function(s) LOG[#LOG + 1] = tostring(s) end -- luacheck: ignore 121
	api = { -- luacheck: ignore 121
		type = { Vec4f = { new = function(...) return { ... } end },
			enum = { FontScaleClass = { Small = 0, Medium = 1, Large = 2 } } },
		util = { getFontScaleClass = function()
			if state.font == nil then error("no text size") end
			return state.font
		end },
		engine = { config = { getModParams = function()
			if state.params == false then error("getModParams not available") end
			return state.params
		end } },
		gui = { game = {
			getGuiSaveData = function(id)
				if state.save_error then error("no save") end
				return state.save[id]
			end,
			setGuiSaveData = function(id, data) state.save[id] = data end,
		} },
	}
end

--- The mods in the game (id -> params).
function mock.mod_params(params) mock.state.params = params end

return mock
