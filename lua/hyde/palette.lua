---@class HydePalette
local M = {}

---@param value string|nil
---@return string|nil
local function normalize(value)
	if not value then
		return nil
	end

	local lowered = value:lower()
	if lowered == "none" then
		return "NONE"
	end

	if lowered:match("^#%x%x%x%x%x%x$") then
		return lowered
	end

	return nil
end

local function load_palette_file(path)
	local palette = {}
	local handle = io.open(path, "r")
	if not handle then
		return palette
	end

	for line in handle:lines() do
		local key, value = line:match("^%s*([%w_]+)%s+(#?[%w]+)")
		if key then
			local normalized = normalize(value)
			if normalized then
				palette[key] = normalized
			end
		end
	end

	handle:close()
	return palette
end

local function file_exists(path)
	local stat = vim.uv and vim.uv.fs_stat(path) or vim.loop.fs_stat(path)
	return stat ~= nil
end

---Load Kitty colors from the generated Hyde config.
---@param opts? table
---@return table
function M.load_kitty_palette(opts)
	opts = opts or {}
	local path = opts.theme_conf or vim.fn.expand("~/.config/kitty/theme.conf")
	return load_palette_file(path)
end

---Apply Hyde colors to Tokyonight.
---@param colors table
function M.apply_tokyonight(colors)
	local k = M.load_kitty_palette()

	local function resolve_tab_fallback()
		local selection = k.selection_background
		if selection and selection ~= k.foreground and selection ~= k.background then
			return selection
		end
		return k.color0
	end

	local has_tab_colors = k.active_tab_background and k.inactive_tab_foreground
	local tab_fallback = resolve_tab_fallback()
	local tab_active_bg = has_tab_colors and k.active_tab_background or tab_fallback
	local tab_inactive_fg = has_tab_colors and k.inactive_tab_foreground or tab_fallback

	colors.bg = k.background
	colors.bg_dark = k.background
	colors.bg_dark1 = tab_active_bg
	colors.bg_float = k.background
	colors.bg_highlight = tab_fallback
	colors.bg_popup = k.background
	colors.bg_search = tab_fallback
	colors.bg_sidebar = k.background
	colors.bg_statusline = k.background
	colors.bg_visual = tab_fallback

	colors.black = k.color0
	colors.blue = k.color4
	colors.blue0 = k.color4
	colors.blue1 = k.color6
	colors.blue2 = k.color14
	colors.blue5 = k.color12
	colors.blue6 = k.color14
	colors.blue7 = k.color8

	colors.border = k.color8
	colors.border_highlight = k.color4
	colors.comment = k.color8
	colors.cyan = k.color12
	colors.dark3 = k.color8
	colors.dark5 = k.color7

	colors.diff = {
		add = k.color2,
		change = k.color4,
		delete = k.color1,
		text = k.color6,
	}

	colors.error = k.color1
	colors.fg = k.foreground
	colors.fg_dark = tab_inactive_fg
	colors.fg_float = k.foreground
	colors.fg_gutter = k.color8
	colors.fg_sidebar = k.foreground

	colors.git = {
		add = k.color2,
		change = k.color4,
		delete = k.color1,
		ignore = k.color8,
	}

	colors.green = k.color2
	colors.green1 = k.color10
	colors.green2 = k.color6
	colors.hint = k.color14
	colors.info = k.color12

	colors.magenta = k.color5
	colors.magenta2 = k.color13
	colors.none = "NONE"
	colors.orange = k.color3
	colors.purple = k.color13

	colors.rainbow = {
		k.color4,
		k.color6,
		k.color2,
		k.color3,
		k.color9,
		k.color5,
		k.color13,
		k.color1,
	}

	colors.red = k.color1
	colors.red1 = k.color9
	colors.teal = k.color6

	colors.terminal = {
		black = k.color0,
		black_bright = k.color8,
		red = k.color1,
		red_bright = k.color9,
		green = k.color2,
		green_bright = k.color10,
		yellow = k.color3,
		yellow_bright = k.color11,
		blue = k.color4,
		blue_bright = k.color12,
		magenta = k.color5,
		magenta_bright = k.color13,
		cyan = k.color6,
		cyan_bright = k.color14,
		white = k.color7,
		white_bright = k.color15,
	}

	colors.terminal_black = k.color8
	colors.todo = k.color4
	colors.warning = k.color3
	colors.yellow = k.color3
end

---Start watching the Kitty theme file for changes.
function M.start_watcher()
	if M._watching then
		return
	end

	local uv = vim.uv or vim.loop
	local kitty_theme_path = vim.fn.expand("~/.config/kitty/theme.conf")
	if not file_exists(kitty_theme_path) then
		return
	end

	local poll = uv.new_fs_poll()
	if not poll then
		return
	end

	poll:start(kitty_theme_path, 1000, function(err, prev, curr)
		if err or not prev or not curr then
			return
		end

		if prev.mtime.sec == curr.mtime.sec and prev.mtime.nsec == curr.mtime.nsec then
			return
		end

		vim.schedule(function()
			if vim.g.colors_name and vim.g.colors_name:match("tokyonight") then
				pcall(vim.cmd, "colorscheme tokyonight")
			end
		end)
	end)

	vim.api.nvim_create_autocmd("VimLeavePre", {
		callback = function()
			pcall(function()
				poll:stop()
				poll:close()
			end)
			M._watching = false
		end,
	})

	M._watching = true
end

return M

