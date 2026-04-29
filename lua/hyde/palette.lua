local config = require("hyde.config")
local utils = require("hyde.utils")

local M = {}
local watcher
local last_palette_signature
local watcher_augroup = vim.api.nvim_create_augroup("HydeThemeWatcher", { clear = true })

---@param hex string|nil
---@return number[]|nil
local function hex_to_rgb_numbers(hex)
	if not hex or hex == "NONE" then
		return nil
	end

	hex = hex:gsub("^#", "")
	if #hex == 3 then
		hex = hex:gsub("(.)", "%1%1")
	end

	if #hex < 6 then
		return nil
	end

	return {
		tonumber(hex:sub(1, 2), 16) or 0,
		tonumber(hex:sub(3, 4), 16) or 0,
		tonumber(hex:sub(5, 6), 16) or 0,
	}
end

---@param rgb number[]|nil
---@return string|nil
local function rgb_numbers_to_hex(rgb)
	if not rgb then
		return nil
	end

	return string.format("#%02x%02x%02x", rgb[1], rgb[2], rgb[3])
end

---@param hex string|nil
---@return number|nil
local function relative_luminance(hex)
	local rgb = hex_to_rgb_numbers(hex)
	if not rgb then
		return nil
	end

	local function linearize(channel)
		channel = channel / 255
		if channel <= 0.03928 then
			return channel / 12.92
		end

		return ((channel + 0.055) / 1.055) ^ 2.4
	end

	return 0.2126 * linearize(rgb[1]) + 0.7152 * linearize(rgb[2]) + 0.0722 * linearize(rgb[3])
end

---@param hex string|nil
---@return boolean
local function is_light_background(hex)
	local luminance = relative_luminance(hex)
	return luminance ~= nil and luminance >= 0.5 or false
end

---@param color string|nil
---@param background string|nil
---@return number|nil
local function mean_channel_delta(color, background)
	local color_rgb = hex_to_rgb_numbers(color)
	local background_rgb = hex_to_rgb_numbers(background)

	if not color_rgb or not background_rgb then
		return nil
	end

	return (
		(color_rgb[1] - background_rgb[1])
		+ (color_rgb[2] - background_rgb[2])
		+ (color_rgb[3] - background_rgb[3])
	) / 3
end

---@param background string|nil
---@param reduction_percent any
---@return string|nil
local function reduce_background_lightness(background, reduction_percent)
	local background_rgb = hex_to_rgb_numbers(background)
	if not background_rgb then
		return nil
	end

	local ratio = utils.clamp((utils.to_number(reduction_percent) or 10) / 100, 0, 1)
	local reduced = vim.tbl_map(function(channel)
		return utils.clamp(math.floor(channel * (1 - ratio) + 0.5), 0, 255)
	end, background_rgb)

	return rgb_numbers_to_hex(reduced)
end

---@param background string|nil
---@param light_mode boolean
---@param ... string|nil
---@return string|nil
local function first_color_brighter_than_background(background, light_mode, ...)
	local first_index = 1
	local last_index = select("#", ...)
	local step = 1

	if light_mode then
		first_index = last_index
		last_index = 1
		step = -1
	end

	for index = first_index, last_index, step do
		local color = select(index, ...)
		local delta = mean_channel_delta(color, background)
		if delta and (light_mode and delta < 0 or not light_mode and delta > 0) then
			return color
		end
	end
end

local function stat_signature(stat)
	if not stat or not stat.mtime then
		return nil
	end

	return table.concat({
		tostring(stat.mtime.sec or 0),
		tostring(stat.mtime.nsec or 0),
		tostring(stat.size or 0),
	}, ":")
end

local function close_handle(handle)
	if not handle then
		return
	end

	pcall(handle.stop, handle)
	pcall(handle.close, handle)
end

local function build_palette(opts)
	local resolved = config.resolve(opts)
	local palette_opts = resolved.palette or {}
	local mapping = palette_opts.mapping or {}
	local source, resolved_path, err = utils.parse_key_value_file(palette_opts.file_path)
	local debug = resolved.debug
	local palette = {}
	local missing = {}

	if err then
		utils.debug_notify_once(
			"palette-file:" .. tostring(resolved_path or palette_opts.file_path),
			string.format(
				"Could not read Hyde palette file %s; Tokyonight will keep its own defaults.",
				tostring(resolved_path or palette_opts.file_path)
			),
			vim.log.levels.ERROR,
			debug
		)
		return palette
	end

	for internal_key, source_key in pairs(mapping) do
		local normalized = utils.normalize_hex_or_none(source[source_key])

		if normalized then
			palette[internal_key] = normalized
		else
			table.insert(missing, source_key)
		end
	end

	if #missing > 0 then
		table.sort(missing)
		utils.debug_notify_once(
			"palette-missing:" .. tostring(resolved_path),
			string.format(
				"Palette keys missing or invalid in %s: %s. Tokyonight will use its defaults for those values.",
				tostring(resolved_path),
				table.concat(missing, ", ")
			),
			vim.log.levels.WARN,
			debug
		)
	end

	local signature = table.concat(
		vim.tbl_map(function(key)
			return string.format("%s=%s", key, tostring(palette[key]))
		end, vim.fn.sort(vim.tbl_keys(palette))),
		"|"
	)

	if signature ~= "" and last_palette_signature ~= signature then
		utils.debug_notify(string.format("Palette loaded from %s", tostring(resolved_path)), vim.log.levels.INFO, debug)
		last_palette_signature = signature
	end

	return palette
end

local function build_terminal(palette)
	local terminal = {}

	utils.set_if(terminal, "black", palette.black)
	utils.set_if(terminal, "black_bright", palette.black_bright)
	utils.set_if(terminal, "red", palette.red)
	utils.set_if(terminal, "red_bright", palette.red_bright)
	utils.set_if(terminal, "green", palette.green)
	utils.set_if(terminal, "green_bright", palette.green_bright)
	utils.set_if(terminal, "yellow", palette.yellow)
	utils.set_if(terminal, "yellow_bright", palette.yellow_bright)
	utils.set_if(terminal, "blue", palette.blue)
	utils.set_if(terminal, "blue_bright", palette.blue_bright)
	utils.set_if(terminal, "magenta", palette.magenta)
	utils.set_if(terminal, "magenta_bright", palette.magenta_bright)
	utils.set_if(terminal, "cyan", palette.cyan)
	utils.set_if(terminal, "cyan_bright", palette.cyan_bright)
	utils.set_if(terminal, "white", palette.white)
	utils.set_if(terminal, "white_bright", palette.white_bright)

	return terminal
end

---@param opts? table
---@return boolean
function M.is_light_mode(opts)
	return is_light_background(build_palette(opts).bg)
end

---@param opts? table
---@return table
function M.get_tokyonight_palette(opts)
	local resolved = config.resolve(opts)
	local palette = build_palette(resolved)
	local lightness_opts = resolved.palette and resolved.palette.lightness or {}
	local light_mode = is_light_background(palette.bg)
	local effective_bg = palette.bg
	local overrides = {
		diff = {},
		git = {},
		terminal = {},
	}

	if light_mode and lightness_opts.enabled ~= false then
		effective_bg =
			utils.first(reduce_background_lightness(palette.bg, lightness_opts.reduction_percent), palette.bg)
	end

	local tab_fallback = first_color_brighter_than_background(
		effective_bg,
		light_mode,
		palette.black,
		palette.black_bright,
		palette.inactive_tab_bg,
		palette.inactive_tab_fg,
		palette.selection_bg
	)

	if not tab_fallback then
		tab_fallback =
			utils.first(palette.black, palette.inactive_tab_bg, palette.inactive_tab_fg, palette.selection_bg)
	end

	local tab_active_bg = utils.first(palette.active_tab_bg, tab_fallback)
	local tab_inactive_fg = utils.first(palette.inactive_tab_fg, tab_fallback)

	utils.set_if(overrides, "bg", effective_bg)
	utils.set_if(overrides, "bg_dark", effective_bg)
	utils.set_if(overrides, "bg_dark1", tab_active_bg)
	utils.set_if(overrides, "bg_float", effective_bg)
	utils.set_if(overrides, "bg_highlight", tab_fallback)
	utils.set_if(overrides, "bg_popup", effective_bg)
	utils.set_if(overrides, "bg_search", tab_fallback)
	utils.set_if(overrides, "bg_sidebar", effective_bg)
	utils.set_if(overrides, "bg_statusline", effective_bg)
	utils.set_if(overrides, "bg_visual", tab_fallback)

	utils.set_if(overrides, "black", palette.black)
	utils.set_if(overrides, "blue", palette.blue)
	utils.set_if(overrides, "blue0", palette.blue)
	utils.set_if(overrides, "blue1", palette.cyan)
	utils.set_if(overrides, "blue2", palette.cyan_bright)
	utils.set_if(overrides, "blue5", palette.blue_bright)
	utils.set_if(overrides, "blue6", palette.cyan_bright)
	utils.set_if(overrides, "blue7", palette.black_bright)

	utils.set_if(overrides, "border", palette.black_bright)
	utils.set_if(overrides, "border_highlight", palette.blue)
	utils.set_if(overrides, "comment", palette.black_bright)
	utils.set_if(overrides, "cyan", palette.cyan)
	utils.set_if(overrides, "dark3", palette.black_bright)
	utils.set_if(overrides, "dark5", palette.white)

	utils.set_nested_if(overrides, { "diff", "add" }, palette.green)
	utils.set_nested_if(overrides, { "diff", "change" }, palette.blue)
	utils.set_nested_if(overrides, { "diff", "delete" }, palette.red)
	utils.set_nested_if(overrides, { "diff", "text" }, palette.cyan)

	utils.set_if(overrides, "error", palette.red)
	utils.set_if(overrides, "fg", palette.fg)
	utils.set_if(overrides, "fg_dark", tab_inactive_fg)
	utils.set_if(overrides, "fg_float", palette.fg)
	utils.set_if(overrides, "fg_gutter", palette.black_bright)
	utils.set_if(overrides, "fg_sidebar", palette.fg)

	utils.set_nested_if(overrides, { "git", "add" }, palette.green)
	utils.set_nested_if(overrides, { "git", "change" }, palette.blue)
	utils.set_nested_if(overrides, { "git", "delete" }, palette.red)
	utils.set_nested_if(overrides, { "git", "ignore" }, palette.black_bright)

	utils.set_if(overrides, "green", palette.green)
	utils.set_if(overrides, "green1", palette.green_bright)
	utils.set_if(overrides, "green2", palette.cyan)
	utils.set_if(overrides, "hint", palette.cyan_bright)
	utils.set_if(overrides, "info", palette.cyan_bright)

	utils.set_if(overrides, "magenta", palette.magenta)
	utils.set_if(overrides, "magenta2", palette.magenta_bright)
	overrides.none = "NONE"
	utils.set_if(overrides, "orange", palette.yellow)
	utils.set_if(overrides, "purple", palette.magenta_bright)

	overrides.rainbow = vim.tbl_filter(function(value)
		return value ~= nil
	end, {
		palette.blue,
		palette.cyan,
		palette.green,
		palette.yellow,
		palette.red_bright,
		palette.magenta,
		palette.magenta_bright,
		palette.red,
	})

	utils.set_if(overrides, "red", palette.red)
	utils.set_if(overrides, "red1", palette.red_bright)
	utils.set_if(overrides, "teal", palette.cyan)

	overrides.terminal = build_terminal(palette)

	utils.set_if(overrides, "terminal_black", palette.black_bright)
	utils.set_if(overrides, "todo", palette.blue)
	utils.set_if(overrides, "warning", palette.yellow)
	utils.set_if(overrides, "yellow", palette.yellow)

	if vim.tbl_isempty(overrides.diff) then
		overrides.diff = nil
	end

	if vim.tbl_isempty(overrides.git) then
		overrides.git = nil
	end

	if vim.tbl_isempty(overrides.terminal) then
		overrides.terminal = nil
	end

	if overrides.rainbow and #overrides.rainbow == 0 then
		overrides.rainbow = nil
	end

	return overrides
end

---@param colors table
---@param opts? table
---@return table
function M.apply_tokyonight_palette(colors, opts)
	local merged = vim.tbl_deep_extend("force", colors, M.get_tokyonight_palette(opts))

	for key, value in pairs(merged) do
		colors[key] = value
	end

	return colors
end

---@param opts? table
---@param callback? fun(path: string)
---@return uv_handle_t|nil
function M.start_watcher(opts, callback)
	local resolved = config.resolve(opts)
	local palette_opts = resolved.palette or {}
	local watcher_opts = palette_opts.watcher or {}
	local debug = resolved.debug
	local debounce = utils.to_number(watcher_opts.debounce) or 100

	if watcher_opts.enabled == false then
		return nil
	end

	local path = utils.resolve_path(palette_opts.file_path)
	if not path then
		utils.debug_notify_once(
			"watcher-path",
			"Theme watcher could not start because the palette file path is invalid.",
			vim.log.levels.ERROR,
			debug
		)
		return nil
	end

	if watcher then
		M.stop_watcher()
	end

	local uv = vim.uv or vim.loop
	local directory = utils.dirname(path)
	local target_name = utils.basename(path)
	local directory_stat = directory and uv.fs_stat(directory) or nil

	if not directory or not target_name or not directory_stat then
		utils.debug_notify_once(
			"watcher-directory:" .. tostring(directory or path),
			string.format("Theme watcher could not start because %s was not found.", tostring(directory or path)),
			vim.log.levels.ERROR,
			debug
		)
		return nil
	end

	local handle = uv.new_fs_event()
	local timer = uv.new_timer()
	if not handle or not timer then
		close_handle(handle)
		close_handle(timer)
		utils.debug_notify_once(
			"watcher-init",
			"Theme watcher could not start because fs_event is unavailable.",
			vim.log.levels.ERROR,
			debug
		)
		return nil
	end

	watcher = {
		path = path,
		directory = directory,
		target_name = target_name,
		handle = handle,
		timer = timer,
		last_signature = stat_signature(uv.fs_stat(path)),
	}

	if not watcher.last_signature then
		utils.debug_notify_once(
			"watcher-file:" .. path,
			string.format("Theme watcher started, but %s was not found.", path),
			vim.log.levels.WARN,
			debug
		)
	end

	utils.debug_notify(string.format("Watching theme file: %s", path), vim.log.levels.INFO, debug)

	local ok, start_err = pcall(handle.start, handle, directory, {}, function(err, filename)
		if err then
			utils.debug_notify_once(
				"watcher-error:" .. path,
				string.format("Theme watcher failed for %s: %s", path, err),
				vim.log.levels.ERROR,
				debug
			)
			return
		end

		if filename and filename ~= target_name then
			return
		end

		timer:stop()
		timer:start(debounce, 0, function()
			local stat = uv.fs_stat(path)
			local signature = stat_signature(stat)

			if not signature then
				watcher.last_signature = nil
				utils.debug_notify_once(
					"watcher-file-missing:" .. path,
					string.format("Theme file %s is missing.", path),
					vim.log.levels.WARN,
					debug
				)
				return
			end

			if signature == watcher.last_signature then
				return
			end

			watcher.last_signature = signature

			vim.schedule(function()
				if watcher_opts.notify ~= false then
					utils.debug_notify(string.format("Theme file changed: %s", path), vim.log.levels.INFO, debug)
				end

				if callback then
					local callback_ok, callback_err = pcall(callback, path)
					if not callback_ok then
						utils.debug_notify(
							string.format("Theme watcher callback failed: %s", callback_err),
							vim.log.levels.ERROR,
							debug
						)
					end
				end
			end)
		end)
	end)

	if not ok then
		M.stop_watcher()
		utils.debug_notify_once(
			"watcher-start:" .. path,
			string.format("Theme watcher could not start for %s: %s", path, tostring(start_err)),
			vim.log.levels.ERROR,
			debug
		)
		return nil
	end

	vim.api.nvim_clear_autocmds({ group = watcher_augroup })
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = watcher_augroup,
		once = true,
		callback = function()
			M.stop_watcher()
		end,
	})

	return handle
end

function M.stop_watcher()
	vim.api.nvim_clear_autocmds({ group = watcher_augroup })

	if not watcher then
		return
	end

	close_handle(watcher.timer)
	close_handle(watcher.handle)
	watcher = nil
end

return M
