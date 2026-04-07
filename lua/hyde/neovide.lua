---@class HydeNeovide
local M = {}

---Setup Neovide-specific options and optional opacity keymaps.
---@param opts? table
function M.setup(opts)
  opts = opts or {}

  local g = vim.g

  if opts.opacity ~= nil then
    g.neovide_opacity = opts.opacity
  end

  if opts.hide_mouse_when_typing ~= nil then
    g.neovide_hide_mouse_when_typing = opts.hide_mouse_when_typing
  end

  if opts.cursor_trail_size ~= nil then
    g.neovide_cursor_trail_size = opts.cursor_trail_size
  end

  if opts.cursor_vfx_mode ~= nil then
    g.neovide_cursor_vfx_mode = opts.cursor_vfx_mode
  end

  if opts.enable_opacity_keymaps then
    vim.keymap.set("n", "<C-A-i>", function()
      g.neovide_opacity = math.min(g.neovide_opacity + 0.05, 1)
    end, { desc = "Increase Neovide opacity" })

    vim.keymap.set("n", "<C-A-o>", function()
      g.neovide_opacity = math.max(g.neovide_opacity - 0.05, 0)
    end, { desc = "Decrease Neovide opacity" })
  end
end

return M
