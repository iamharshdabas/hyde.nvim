local M = {}

M.defaults = {
	font = {
		enabled = true,
		theme_env = vim.fn.expand("~/.local/share/hyde/theme-env"),
		fallback = "CaskaydiaCove Nerd Font Mono",
		size = 12,
	},
	neovide = {
		enabled = true,
		opacity = 0.9,
		hide_mouse_when_typing = true,
		cursor_trail_size = 0.8,
		cursor_vfx_mode = "pixiedust",
		enable_opacity_keymaps = true,
	},
	tokyonight = {
		transparent = true,
		style = "storm",
		styles = {
			sidebars = "transparent",
			floats = "transparent",
		},
	},
	theme_watcher = true,
}

local function deep_merge(base, override)
	return vim.tbl_deep_extend("force", base, override or {})
end

---Merge user overrides with Hyde defaults.
---@param opts table
---@return table
function M.merge(opts)
	return deep_merge(vim.deepcopy(M.defaults), opts)
end

return M