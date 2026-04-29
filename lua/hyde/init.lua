local config = require("hyde.config")
local font = require("hyde.font")
local neovide = require("hyde.neovide")
local palette = require("hyde.palette")

---@class Hyde
local M = {}

local function resolve_context(context)
	local resolved = vim.deepcopy(context or {})

	if resolved.neovide == nil then
		resolved.neovide = not not vim.g.neovide
	end

	return resolved
end

---@param opts? table
---@return table
function M.setup(opts)
	return config.setup(opts)
end

---@param opts? table
---@return string|nil
function M.get_guifont(opts)
	return font.get_guifont(opts)
end

---@param opts? table
---@return string|nil
function M.apply_guifont(opts)
	return font.apply(opts)
end

---@param opts? table
---@return table
function M.get_neovide_options(opts)
	return neovide.get_options(opts)
end

---@param opts? table
---@return table
function M.apply_neovide(opts)
	return neovide.apply(opts)
end

---@param opts? table
---@return table
function M.get_neovide_opacity_keymaps(opts)
	return neovide.get_opacity_keymaps(opts)
end

---@param opts? table
---@param context? { neovide?: boolean }
---@return table
function M.get_tokyonight_opts(opts, context)
	local resolved = config.resolve(opts)
	local tokyonight_opts = vim.deepcopy(resolved.tokyonight or {})
	local is_neovide = resolve_context(context).neovide
	local light_mode = M.is_light_mode(opts)

	if tokyonight_opts.transparent ~= nil then
		tokyonight_opts.transparent = tokyonight_opts.transparent and not is_neovide and not light_mode
	end

	if (is_neovide or light_mode) and tokyonight_opts.styles then
		if tokyonight_opts.styles.sidebars == "transparent" then
			tokyonight_opts.styles.sidebars = ""
		end

		if tokyonight_opts.styles.floats == "transparent" then
			tokyonight_opts.styles.floats = ""
		end
	end

	return tokyonight_opts
end

---@param opts? table
---@return table
function M.get_tokyonight_palette(opts)
	return palette.get_tokyonight_palette(opts)
end

---@param opts? table
---@return boolean
function M.is_light_mode(opts)
	return palette.is_light_mode(opts)
end

---@param colors table
---@param opts? table
---@return table
function M.apply_tokyonight_palette(colors, opts)
	return palette.apply_tokyonight_palette(colors, opts)
end

---@param opts? table
---@param context? { neovide?: boolean }
---@return table
function M.get_tokyonight_config(opts, context)
	return vim.tbl_deep_extend("force", M.get_tokyonight_opts(opts, context), {
		on_colors = function(colors)
			M.apply_tokyonight_palette(colors, opts)
		end,
	})
end

---@param opts? table
---@param context? { neovide?: boolean }
---@return table
function M.apply_tokyonight(opts, context)
	local tokyonight_opts = M.get_tokyonight_config(opts, context)

	require("tokyonight").setup(tokyonight_opts)
	vim.cmd.colorscheme("tokyonight")

	return tokyonight_opts
end

---@param opts? table
---@param callback? fun(path: string)
---@return uv_handle_t|nil
function M.start_theme_watcher(opts, callback)
	return palette.start_watcher(opts, callback)
end

function M.stop_theme_watcher()
	return palette.stop_watcher()
end

---@param opts? table
---@param context? { neovide?: boolean }
---@return table
function M.setup_tokyonight(opts, context)
	local resolved_context = resolve_context(context)

	M.apply_guifont(opts)

	if resolved_context.neovide then
		M.apply_neovide(opts)
	end

	local tokyonight_opts = M.apply_tokyonight(opts, resolved_context)

	M.stop_theme_watcher()
	M.start_theme_watcher(opts, function()
		M.apply_guifont(opts)
		M.apply_tokyonight(opts, resolved_context)
	end)

	return tokyonight_opts
end

return M
