local utils = require("hyde.utils")

local M = {}

M.defaults = {
	font = {
		enabled = true, -- Let Hyde build `guifont`.
		fallback = {
			family = "CaskaydiaCove Nerd Font Mono", -- Used when Kitty does not provide a font family.
			size = 12, -- Used when Kitty does not provide a font size.
		},
		hyde = {
			enabled = true, -- Read font values from Kitty.
			file_path = {
				"~/.config/kitty/theme.conf", -- Theme-level font overrides.
				"~/.config/kitty/hyde.conf", -- Hyde defaults.
			},
			family_key = "font_family", -- Kitty key for the font family.
			size_key = "font_size", -- Kitty key for the font size.
		},
	},
	palette = {
		file_path = "~/.config/kitty/theme.conf", -- Kitty theme file for Tokyonight colors.
		lightness = {
			enabled = true, -- Detect light palettes and derive darker fallback surfaces from the background.
			reduction_percent = 12, -- Clamp to 0-100 before darkening the background by this amount.
		},
		mapping = {
			bg = "background", -- Main background.
			fg = "foreground", -- Main foreground.
			black = "color0", -- Black.
			red = "color1", -- Red.
			green = "color2", -- Green.
			yellow = "color3", -- Yellow.
			blue = "color4", -- Blue.
			magenta = "color5", -- Magenta.
			cyan = "color6", -- Cyan.
			white = "color7", -- White.
			black_bright = "color8", -- Bright black.
			red_bright = "color9", -- Bright red.
			green_bright = "color10", -- Bright green.
			yellow_bright = "color11", -- Bright yellow.
			blue_bright = "color12", -- Bright blue.
			magenta_bright = "color13", -- Bright magenta.
			cyan_bright = "color14", -- Bright cyan.
			white_bright = "color15", -- Bright white.
			selection_bg = "selection_background", -- Selection background.
			active_tab_bg = "active_tab_background", -- Active tab background.
			inactive_tab_bg = "inactive_tab_background", -- Inactive tab background.
			inactive_tab_fg = "inactive_tab_foreground", -- Inactive tab text.
		},
		watcher = {
			enabled = true, -- Watch the theme file for changes.
			debounce = 100, -- Wait this long before reloading after a file event.
			notify = true, -- Show theme change notifications when debug is on.
		},
	},
	neovide = {
		enabled = true, -- Apply Neovide settings when running in Neovide.
		opacity = 0.9, -- Window opacity.
		hide_mouse_when_typing = true, -- Hide the mouse while typing.
		cursor_trail_size = 0.8, -- Cursor trail size.
		cursor_vfx_mode = "pixiedust", -- Cursor effect.
		opacity_keymaps = {
			enabled = true, -- Enable opacity keymaps.
			increase = "<C-A-i>", -- Increase opacity.
			decrease = "<C-A-o>", -- Decrease opacity.
			step = 0.05, -- Change per key press.
			min = 0.0, -- Lowest opacity.
			max = 1.0, -- Highest opacity.
			target = "neovide_opacity", -- `vim.g` key to update.
		},
	},
	tokyonight = {
		style = "storm", -- Tokyonight variant.
		transparent = true, -- Keep the main background transparent outside Neovide.
		styles = {
			sidebars = "transparent", -- Sidebar background style.
			floats = "transparent", -- Float background style.
		},
	},
	debug = {
		enabled = false, -- Show Hyde notifications.
	},
}

local state = utils.deep_merge(M.defaults)

---@param opts? table
---@return table
function M.merge(opts)
	return utils.deep_merge(M.defaults, opts or {})
end

---@param opts? table
---@return table
function M.setup(opts)
	state = M.merge(opts)
	return M.get()
end

---@return table
function M.get()
	return vim.deepcopy(state)
end

---@param opts? table
---@return table
function M.resolve(opts)
	return utils.deep_merge(M.get(), opts or {})
end

return M
