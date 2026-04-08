local config = require("hyde.config")
local utils = require("hyde.utils")

local M = {}
local watcher
local last_palette_signature
local watcher_augroup = vim.api.nvim_create_augroup("HydeThemeWatcher", { clear = true })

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
      string.format("Could not read Hyde palette file %s; Tokyonight will keep its own defaults.", tostring(resolved_path or palette_opts.file_path)),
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

  local signature = table.concat(vim.tbl_map(function(key)
    return string.format("%s=%s", key, tostring(palette[key]))
  end, vim.fn.sort(vim.tbl_keys(palette))), "|")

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
  utils.set_if(terminal, "red_bright", utils.first(palette.red_bright, palette.red))
  utils.set_if(terminal, "green", palette.green)
  utils.set_if(terminal, "green_bright", utils.first(palette.green_bright, palette.green))
  utils.set_if(terminal, "yellow", palette.yellow)
  utils.set_if(terminal, "yellow_bright", utils.first(palette.yellow_bright, palette.yellow))
  utils.set_if(terminal, "blue", palette.blue)
  utils.set_if(terminal, "blue_bright", utils.first(palette.blue_bright, palette.blue))
  utils.set_if(terminal, "magenta", palette.magenta)
  utils.set_if(terminal, "magenta_bright", utils.first(palette.magenta_bright, palette.magenta))
  utils.set_if(terminal, "cyan", palette.cyan)
  utils.set_if(terminal, "cyan_bright", utils.first(palette.cyan_bright, palette.cyan))
  utils.set_if(terminal, "white", utils.first(palette.white, palette.fg))
  utils.set_if(terminal, "white_bright", utils.first(palette.white_bright, palette.fg))

  return terminal
end

---@param opts? table
---@return table
function M.get_tokyonight_palette(opts)
  local palette = build_palette(opts)
  local overrides = {
    diff = {},
    git = {},
    terminal = {},
  }

  local tab_fallback = utils.first(
    palette.selection_bg,
    palette.active_tab_bg,
    palette.inactive_tab_fg,
    palette.black_bright,
    palette.black
  )

  local tab_active_bg = utils.first(palette.active_tab_bg, tab_fallback)
  local tab_inactive_fg = utils.first(palette.inactive_tab_fg, tab_fallback)
  local accent_cyan = utils.first(palette.cyan, palette.blue_bright, palette.blue)
  local accent_cyan_bright = utils.first(palette.cyan_bright, accent_cyan)

  utils.set_if(overrides, "bg", palette.bg)
  utils.set_if(overrides, "bg_dark", palette.bg)
  utils.set_if(overrides, "bg_dark1", tab_active_bg)
  utils.set_if(overrides, "bg_float", palette.bg)
  utils.set_if(overrides, "bg_highlight", tab_fallback)
  utils.set_if(overrides, "bg_popup", palette.bg)
  utils.set_if(overrides, "bg_search", tab_fallback)
  utils.set_if(overrides, "bg_sidebar", palette.bg)
  utils.set_if(overrides, "bg_statusline", palette.bg)
  utils.set_if(overrides, "bg_visual", tab_fallback)

  utils.set_if(overrides, "black", palette.black)
  utils.set_if(overrides, "blue", palette.blue)
  utils.set_if(overrides, "blue0", palette.blue)
  utils.set_if(overrides, "blue1", accent_cyan)
  utils.set_if(overrides, "blue2", accent_cyan_bright)
  utils.set_if(overrides, "blue5", utils.first(palette.blue_bright, palette.blue))
  utils.set_if(overrides, "blue6", accent_cyan_bright)
  utils.set_if(overrides, "blue7", utils.first(palette.black_bright, palette.black))

  utils.set_if(overrides, "border", utils.first(palette.black_bright, palette.black))
  utils.set_if(overrides, "border_highlight", palette.blue)
  utils.set_if(overrides, "comment", utils.first(palette.black_bright, palette.black))
  utils.set_if(overrides, "cyan", accent_cyan)
  utils.set_if(overrides, "dark3", utils.first(palette.black_bright, palette.black))
  utils.set_if(overrides, "dark5", utils.first(palette.white, palette.fg))

  utils.set_nested_if(overrides, { "diff", "add" }, palette.green)
  utils.set_nested_if(overrides, { "diff", "change" }, palette.blue)
  utils.set_nested_if(overrides, { "diff", "delete" }, palette.red)
  utils.set_nested_if(overrides, { "diff", "text" }, accent_cyan)

  utils.set_if(overrides, "error", palette.red)
  utils.set_if(overrides, "fg", palette.fg)
  utils.set_if(overrides, "fg_dark", tab_inactive_fg)
  utils.set_if(overrides, "fg_float", palette.fg)
  utils.set_if(overrides, "fg_gutter", utils.first(palette.black_bright, palette.black))
  utils.set_if(overrides, "fg_sidebar", palette.fg)

  utils.set_nested_if(overrides, { "git", "add" }, palette.green)
  utils.set_nested_if(overrides, { "git", "change" }, palette.blue)
  utils.set_nested_if(overrides, { "git", "delete" }, palette.red)
  utils.set_nested_if(overrides, { "git", "ignore" }, utils.first(palette.black_bright, palette.black))

  utils.set_if(overrides, "green", palette.green)
  utils.set_if(overrides, "green1", utils.first(palette.green_bright, palette.green))
  utils.set_if(overrides, "green2", accent_cyan)
  utils.set_if(overrides, "hint", accent_cyan_bright)
  utils.set_if(overrides, "info", accent_cyan_bright)

  utils.set_if(overrides, "magenta", palette.magenta)
  utils.set_if(overrides, "magenta2", utils.first(palette.magenta_bright, palette.magenta))
  overrides.none = "NONE"
  utils.set_if(overrides, "orange", palette.yellow)
  utils.set_if(overrides, "purple", utils.first(palette.magenta_bright, palette.magenta))

  overrides.rainbow = vim.tbl_filter(function(value)
    return value ~= nil
  end, {
    palette.blue,
    accent_cyan,
    palette.green,
    palette.yellow,
    utils.first(palette.red_bright, palette.red),
    palette.magenta,
    utils.first(palette.magenta_bright, palette.magenta),
    palette.red,
  })

  utils.set_if(overrides, "red", palette.red)
  utils.set_if(overrides, "red1", utils.first(palette.red_bright, palette.red))
  utils.set_if(overrides, "teal", accent_cyan)

  overrides.terminal = build_terminal(palette)

  utils.set_if(overrides, "terminal_black", utils.first(palette.black_bright, palette.black))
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
