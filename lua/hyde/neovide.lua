local config = require("hyde.config")
local utils = require("hyde.utils")

local M = {}

local function clamp(value, min, max)
  return math.max(min, math.min(max, value))
end

---@param opts? table
---@return table
function M.get_options(opts)
  local resolved = config.resolve(opts)
  local neovide_opts = resolved.neovide or {}

  if neovide_opts.enabled == false then
    return {}
  end

  return {
    neovide_opacity = neovide_opts.opacity,
    neovide_hide_mouse_when_typing = neovide_opts.hide_mouse_when_typing,
    neovide_cursor_trail_size = neovide_opts.cursor_trail_size,
    neovide_cursor_vfx_mode = neovide_opts.cursor_vfx_mode,
  }
end

---@param opts? table
---@return table
function M.get_opacity_keymaps(opts)
  local resolved = config.resolve(opts)
  local neovide_opts = resolved.neovide or {}
  local keymap_opts = neovide_opts.opacity_keymaps or {}

  if neovide_opts.enabled == false or keymap_opts.enabled == false then
    return {}
  end

  local target = keymap_opts.target or "neovide_opacity"
  local step = utils.to_number(keymap_opts.step) or 0.05
  local minimum = utils.to_number(keymap_opts.min) or 0.0
  local maximum = utils.to_number(keymap_opts.max) or 1.0
  local default_opacity = utils.to_number(neovide_opts.opacity) or maximum
  local keymaps = {}

  local function adjust(delta)
    local current = utils.to_number(vim.g[target]) or default_opacity
    vim.g[target] = clamp(current + delta, minimum, maximum)
  end

  if keymap_opts.increase then
    table.insert(keymaps, {
      mode = "n",
      lhs = keymap_opts.increase,
      rhs = function()
        adjust(step)
      end,
      desc = "Increase Neovide opacity",
    })
  end

  if keymap_opts.decrease then
    table.insert(keymaps, {
      mode = "n",
      lhs = keymap_opts.decrease,
      rhs = function()
        adjust(-step)
      end,
      desc = "Decrease Neovide opacity",
    })
  end

  return keymaps
end

---@param opts? table
---@return table
function M.apply(opts)
  local applied = M.get_options(opts)

  for key, value in pairs(applied) do
    vim.g[key] = value
  end

  for _, keymap in ipairs(M.get_opacity_keymaps(opts)) do
    vim.keymap.set(keymap.mode, keymap.lhs, keymap.rhs, { desc = keymap.desc })
  end

  return applied
end

return M
