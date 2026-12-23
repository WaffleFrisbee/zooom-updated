require("util")

local default = {
	zoom_limits = {
		closest = { zoom = 6 },
		furthest_game_view = { zoom = 0.21 },
		furthest = { zoom = 1/256 }
	},
	enable_chart = true,
}

local function format_zoom_limits(limits)
	if not limits then return end
	local str = ""
	for _, key in ipairs({ "closest", "furthest_game_view", "furthest" }) do
		local entry = limits[key]
		if entry then
			if entry.zoom then
				str = str .. key .. ": " .. entry.zoom .. "\n"
			elseif entry.distance then
				str = str .. key .. ": " .. entry.distance .. " (max: " .. (entry.max_distance or "?") .. ")\n"
			end
		end
	end
	return str
end

local function isEqual(a, b)
	return serpent.line(a, { comment = false }) == serpent.line(b, { comment = false })
end

-- Writes the stored limits to the player's character controller, whatever controller is active.
-- Called on player creation, controller change, configuration change and after commands change the stored limits.
local function apply_zoom_limits(player)
	if not (player and player.valid) then return end

	storage.players = storage.players or {}
	local plx = storage.players[player.index]
	plx = plx or table.deepcopy(default); storage.players[player.index] = plx

	if storage.shutdown then
		-- one-time cleanup: reset character limits that still match ours
		if player.controller_type == defines.controllers.character and isEqual(player.zoom_limits, plx.zoom_limits) then
			player.zoom_limits = {}
		end
		return
	end

	player.set_zoom_limits(defines.controllers.character, plx.zoom_limits)
	if player.controller_type == defines.controllers.remote then
		player.zoom_limits = {} -- keep remote view vanilla, also clears limits left by other zoom mods
	end
end

script.on_event({ defines.events.on_player_controller_changed, defines.events.on_player_created }, function(e)
	apply_zoom_limits(game.get_player(e.player_index))
end)

script.on_configuration_changed(function()
	for _, player in pairs(game.players) do
		apply_zoom_limits(player)
	end
end)

-- Parses "0.5", "0,5" or "1/256". Returns nil unless the result is a positive finite number.
local function parseNumber(s)
	if not s then return nil end
	s = s:gsub(",", ".")
	local n
	if s:match("^%s*(%d+)%s*/%s*(%d+)%s*$") then
		local slash = s:find("/")
		n = tonumber(s:sub(1, slash - 1)) / tonumber(s:sub(slash + 1))
	else
		n = tonumber(s)
	end
	return (n and n > 0 and n < math.huge) and n or nil
end

local function on_zoom_cmd(e)
	if not e.player_index then return end -- server console
	local player = game.get_player(e.player_index)
	if not player then return end
	storage.players = storage.players or {}
	local plx = storage.players[e.player_index]
	plx = plx or table.deepcopy(default); storage.players[e.player_index] = plx

	local args = {}
	for word in string.gmatch(e.parameter or "", "%S+") do table.insert(args, word) end

	local sub = args[1] or "help"

	if sub == "limits" then
		local action = args[2]
		if not action then
			player.print("zoom limits:\n"..format_zoom_limits(player.zoom_limits))
		elseif action == "reset" then
			local vanilla = args[3]=="vanilla" or args[4] == "vanilla"
			local current_only = args[3]=="current-only" or args[4] == "current-only"
			local zoom_limits = vanilla and {} or table.deepcopy(default.zoom_limits)
			if current_only then
				player.zoom_limits = zoom_limits
			else
				plx.zoom_limits = zoom_limits
				plx.enable_chart = not vanilla
				apply_zoom_limits(player)
			end
		elseif action == "help" then
			player.print(table.concat({
				"Zooom limits reset help",
				"  Resets the limits to Zooom defaults.",
				"  Usage: [color=blue]/zooom limits reset [vanilla] [current-only][/color]",
				"  [color=blue]vanilla[/color] - resets to Factorio's defaults instead",
				"  [color=blue]current-only[/color] - applies to the current controller only"
			}, "\n"))
		else
			local closest = parseNumber(args[2])
			local furthest_game = parseNumber(args[3])
			local furthest = parseNumber(args[4])
			local controller = args[5] -- nil|current-only
			if closest and furthest_game and furthest then
				local zoom_limits = {
					closest = closest<20 and { zoom = closest } or { distance = closest, max_distance = closest },
					furthest_game_view = closest<20 and { zoom = furthest_game } or { distance = furthest_game, max_distance = furthest_game },
					furthest = closest<20 and { zoom = furthest } or { distance = furthest, max_distance = furthest },
				}
				if controller == "current" or controller == "current-only" then
					player.zoom_limits = zoom_limits
				else
					plx.zoom_limits = zoom_limits
					apply_zoom_limits(player)
				end
			else
				player.print("Invalid arguments. Usage: [color=blue]/zooom limits <closest> <furthest_game_view> <furthest>[/color]")
			end
		end

	elseif sub == "enable-chart" then
		local value = args[2]
		if not value then
			player.print("enable-chart: " .. tostring(plx.enable_chart ~= false))
		elseif value == "true" or  value == "on" then
			plx.enable_chart = true
			plx.zoom_limits.furthest=table.deepcopy(default.zoom_limits.furthest)
			player.print("enable-chart: true")
			apply_zoom_limits(player)
		elseif value == "false" or value == "off" then
			plx.enable_chart = false
			-- {} after "limits reset vanilla" has no stored value, fall back to the engine's
			plx.zoom_limits.furthest=table.deepcopy(plx.zoom_limits.furthest_game_view or player.zoom_limits.furthest_game_view)
			player.print("enable-chart: false")
			apply_zoom_limits(player)
		else
			player.print("Invalid argument. Usage: [color=blue]/zooom enable-chart <true|false>[/color]")
		end
	elseif sub == "reset" then
		storage.players[e.player_index] = table.deepcopy(default)
		apply_zoom_limits(player)
	elseif sub == "shutdown" then
		if not player.admin then player.print("You must be an admin to use this command!") return end
		local action = args[2]
		if action == "help" then
			player.print(table.concat({
				"Zooom shutdown command help",
				"  [color=blue]/zooom shutdown[/color] will reset all limits for all players to vanilla defaults.",
				"  This happens for each player as soon as a controller switch is detected.",
				"  After this final one-time reset, no limits will be set automatically anymore."
			}, "\n"))
		elseif action == nil then
			storage.shutdown = true
			game.print("[color=green]Zooom shutdown in progress.[/color] ")
		else
			player.print("Unknown shutdown subcommand. Usage [color=blue]/zooom shutdown [help][/color]")
		end
	elseif sub == "activate" then
		if not player.admin then player.print("You must be an admin to use this command!") return end
		local action = args[2]
		if action == nil then
			storage.shutdown = false
			game.print("[color=green]Zooom reactivated.[/color]")
		else
			player.print("Unknown activate subcommand. Usage [color=blue]/zooom activate[/color]")
		end
	else
		player.print(table.concat({
			"Zooom command help",
			"  [color=blue]limits[/color]  --show current limits",
			"  [color=blue]limits reset [current-only][/color]  --reset to zooom default limits",
			"  [color=blue]limits reset vanilla [current-only][/color]  --reset to vanilla limits",
			"  [color=blue]limits <closest> <furthest_game_view> <furthest> [current-only][/color]",
			"  [color=blue]enable-chart[/color]  --show current value",
			"  [color=blue]enable-chart <true|false>[/color]",
			"  [color=blue]shutdown[/color]  --[color=orange][Admin][/color] shutdown the mod for all players, see [color=blue]/zooom shutdown help[/color]",
			"  [color=blue]activate[/color]  --[color=orange][Admin][/color] reactivate the mod after a shutdown command",
			"  [color=blue]help[/color] --shows this help"
		}, "\n"))
	end
end

commands.add_command("zooom", "Zooom settings. use [color=blue]/zooom help[/color] for more information", on_zoom_cmd)

-- Informatron page. Informatron finds it through these two functions, so no dependency is needed.
-- Text is in locale/en/strings.cfg; the menu and title keys there must match the interface name.
remote.add_interface("zooom-updated", {
	informatron_menu = function() return {} end, -- main page only, no sub-pages
	informatron_page_content = function(data)
		if data.page_name ~= "zooom-updated" then return end
		local element = data.element
		element.add { type = "label", caption = { "zooom-updated.page_intro" } }
		for _, section in ipairs({ "limits", "chart", "other", "admin" }) do
			element.add { type = "label", caption = { "zooom-updated.page_" .. section .. "_heading" }, style = "heading_1_label" }
			element.add { type = "label", caption = { "zooom-updated.page_" .. section } }
		end
	end
})
