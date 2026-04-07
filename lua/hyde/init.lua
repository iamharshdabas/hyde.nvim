---@class Hyde
---@field config table
---@field font table
---@field palette table
---@field neovide table
local M = {}

M.config = require("hyde.config")
M.font = require("hyde.font")
M.palette = require("hyde.palette")
M.neovide = require("hyde.neovide")

---Setup function for the hyde.nvim plugin.
---The plugin keeps defaults here and applies them only when requested.
---@param opts? table
function M.setup(opts)
	opts = M.config.merge(opts or {})

	if opts.font.enabled ~= false then
		vim.opt.guifont = M.font.get_guifont(opts.font)
	end

	if opts.neovide.enabled ~= false then
		M.neovide.setup(opts.neovide)
	end

	if opts.theme_watcher ~= false then
		M.palette.start_watcher()
	end

	M._config = opts
end

---Return Tokyonight options derived from Hyde defaults and current mode.
---@param context? { neovide?: boolean }
---@return table
function M.tokyonight_opts(context)
	context = context or {}
	local is_neovide = context.neovide or false
	local opts = vim.deepcopy(M.config.defaults.tokyonight)

	if opts.transparent ~= nil then
		opts.transparent = opts.transparent and not is_neovide
	end

	if opts.styles then
		opts.styles.sidebars = is_neovide and "" or opts.styles.sidebars
		opts.styles.floats = is_neovide and "" or opts.styles.floats
	end

	return opts
end

return M
