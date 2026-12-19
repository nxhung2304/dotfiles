local wezterm = require("wezterm")
local act = wezterm.action

local FILE_LINK_SCHEME = "file-open://"
local FILE_PATH_PATTERN = [[(?:[\w.~@+-]*/)+[\w.@+-]+(?::\d+(?::\d+)?)?|[\w@+-][\w.@+-]*\.\w+:\d+(?::\d+)?]]
local EDITOR_SHELL = "/opt/homebrew/bin/zsh"
local HERDR_EXECUTABLE = "/opt/homebrew/bin/herdr"
local FALLBACK_BACKGROUND = "#1e1e1e"
local THEME_FILE = (os.getenv("XDG_STATE_HOME") or (wezterm.home_dir .. "/.local/state")) .. "/theme/wezterm.lua"

local config = wezterm.config_builder()

config.font = wezterm.font_with_fallback({ "Maple Mono NF", "JetBrains Mono" })
config.font_size = 15
config.line_height = 1.15
config.use_resize_increments = true
config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = true
config.show_new_tab_button_in_tab_bar = false
config.bypass_mouse_reporting_modifiers = "SUPER"

wezterm.add_to_config_reload_watch_list(THEME_FILE)
local theme_loaded, theme_colors = pcall(dofile, THEME_FILE)
local titlebar_background = FALLBACK_BACKGROUND
if theme_loaded then
	config.colors = theme_colors
	titlebar_background = theme_colors.background
end
config.colors = config.colors or {}
config.colors.tab_bar = {
	background = titlebar_background,
	active_tab = { bg_color = titlebar_background, fg_color = titlebar_background },
	inactive_tab = { bg_color = titlebar_background, fg_color = titlebar_background },
	inactive_tab_hover = { bg_color = titlebar_background, fg_color = titlebar_background },
	new_tab = { bg_color = titlebar_background, fg_color = titlebar_background },
	new_tab_hover = { bg_color = titlebar_background, fg_color = titlebar_background },
}
config.window_frame = {
	active_titlebar_bg = titlebar_background,
	inactive_titlebar_bg = titlebar_background,
}

config.hyperlink_rules = wezterm.default_hyperlink_rules()
table.insert(config.hyperlink_rules, {
	regex = FILE_PATH_PATTERN,
	format = FILE_LINK_SCHEME .. "$0",
})

config.mouse_bindings = {
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "SUPER",
		action = act.OpenLinkAtMouseCursor,
	},
	{
		event = { Down = { streak = 1, button = "Left" } },
		mods = "SUPER",
		action = act.Nop,
	},
}

local function split_path_and_position(link_text)
	local path, line, column = link_text:match("^(.-):(%d+):(%d+)$")
	if path then
		return path, line, column
	end
	path, line = link_text:match("^(.-):(%d+)$")
	if path then
		return path, line, nil
	end
	return link_text, nil, nil
end

local function run_herdr(arguments)
	local command = { HERDR_EXECUTABLE }
	for _, argument in ipairs(arguments) do
		table.insert(command, argument)
	end
	local succeeded, stdout = wezterm.run_child_process(command)
	if not succeeded then
		return nil
	end
	if stdout == "" then
		return {}
	end
	local parsed, response = pcall(wezterm.json_parse, stdout)
	if not parsed then
		return nil
	end
	return response.result
end

local function focused_herdr_pane()
	local result = run_herdr({ "pane", "list" })
	if not result then
		return nil
	end
	for _, herdr_pane in ipairs(result.panes) do
		if herdr_pane.focused then
			return herdr_pane
		end
	end
	return nil
end

local function resolve_absolute_path(path, pane, focused_pane)
	if path:sub(1, 1) == "/" then
		return path
	end
	if path:sub(1, 2) == "~/" then
		return wezterm.home_dir .. path:sub(2)
	end
	local working_directory = pane:get_current_working_dir()
	local base_directory = (focused_pane and (focused_pane.foreground_cwd or focused_pane.cwd))
		or (working_directory and working_directory.file_path)
		or wezterm.home_dir
	return base_directory .. "/" .. path
end

local function file_exists(path)
	local handle = io.open(path, "r")
	if handle then
		handle:close()
		return true
	end
	return false
end

local function build_editor_command(absolute_path, line, column)
	local cursor_position = "+call cursor(" .. (line or "1") .. "," .. (column or "1") .. ")"
	return "nvim " .. wezterm.shell_quote_arg(cursor_position) .. " " .. wezterm.shell_quote_arg(absolute_path)
end

local function open_in_herdr_tab(focused_pane, absolute_path, editor_command)
	local created_tab = run_herdr({
		"tab",
		"create",
		"--workspace",
		focused_pane.workspace_id,
		"--cwd",
		absolute_path:match("^(.*)/[^/]*$"),
		"--label",
		absolute_path:match("[^/]*$"),
		"--focus",
	})
	if not created_tab then
		return false
	end
	return run_herdr({ "pane", "run", created_tab.root_pane.pane_id, editor_command }) ~= nil
end

local function open_in_wezterm_tab(window, pane, absolute_path, line, column)
	local cursor_position = "+call cursor(" .. (line or "1") .. "," .. (column or "1") .. ")"
	window:perform_action(
		act.SpawnCommandInNewTab({
			args = { EDITOR_SHELL, "-lc", 'exec nvim "$@"', "_", cursor_position, absolute_path },
		}),
		pane
	)
end

wezterm.on("open-uri", function(window, pane, uri)
	if uri:sub(1, #FILE_LINK_SCHEME) ~= FILE_LINK_SCHEME then
		return
	end
	local link_text = uri:sub(#FILE_LINK_SCHEME + 1)
	local path, line, column = split_path_and_position(link_text)
	local focused_pane = focused_herdr_pane()
	local absolute_path = resolve_absolute_path(path, pane, focused_pane)
	if file_exists(absolute_path) then
		local opened_in_herdr = focused_pane
			and open_in_herdr_tab(focused_pane, absolute_path, build_editor_command(absolute_path, line, column))
		if not opened_in_herdr then
			open_in_wezterm_tab(window, pane, absolute_path, line, column)
		end
	end
	return false
end)

wezterm.on("format-tab-title", function()
	return " "
end)

wezterm.on("format-window-title", function()
	return " "
end)

return config
