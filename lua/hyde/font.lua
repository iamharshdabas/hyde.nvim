local config = require("hyde.config")
local utils = require("hyde.utils")

local M = {}
local last_guifont

---@param opts? table
---@return string|nil
function M.get_guifont(opts)
  local resolved = config.resolve(opts)
  local font_opts = resolved.font or {}
  local debug = resolved.debug

  if font_opts.enabled == false then
    return nil
  end

  local fallback = font_opts.fallback or {}
  local family = fallback.family
  local size = fallback.size
  local hyde_opts = font_opts.hyde or {}
  local family_found = false
  local size_found = false

  if hyde_opts.enabled ~= false then
    for _, path in ipairs(utils.to_list(hyde_opts.file_path)) do
      local values, resolved_path, err = utils.parse_key_value_file(path)

      if err then
        utils.debug_notify_once(
          "font-file:" .. tostring(resolved_path or path),
          string.format("Could not read Hyde font file %s; fallback values will be used when needed.", tostring(resolved_path or path)),
          vim.log.levels.WARN,
          debug
        )
      else
        local file_family = values[hyde_opts.family_key]
        local file_size = utils.to_number(values[hyde_opts.size_key])

        if not family_found and file_family then
          family = file_family
          family_found = true
        end

        if not size_found and file_size then
          size = file_size
          size_found = true
        elseif not size_found and values[hyde_opts.size_key] ~= nil then
          utils.debug_notify_once(
            "font-size-invalid:" .. tostring(resolved_path),
            string.format("Font size key %s in %s is invalid; using the next available value or fallback size.", hyde_opts.size_key, tostring(resolved_path)),
            vim.log.levels.WARN,
            debug
          )
        end
      end
    end

    if not family_found then
      utils.debug_notify_once(
        "font-family-fallback",
        string.format("Font key %s was not found in the configured Kitty files; using fallback family %s.", hyde_opts.family_key, tostring(fallback.family)),
        vim.log.levels.WARN,
        debug
      )
    end

    if not size_found then
      utils.debug_notify_once(
        "font-size-fallback",
        string.format("Font key %s was not found in the configured Kitty files; using fallback size %s.", hyde_opts.size_key, tostring(fallback.size)),
        vim.log.levels.WARN,
        debug
      )
    end
  end

  local family_name = utils.trim_quotes(family)
  local font_size = utils.format_number(size)

  if not family_name or family_name == "" then
    utils.debug_notify_once(
      "font-family-missing",
      "No valid GUI font family is available from Hyde or fallback config.",
      vim.log.levels.ERROR,
      debug
    )
    return nil
  end

  if not font_size then
    utils.debug_notify_once(
      "font-size-missing",
      "No valid GUI font size is available from Hyde or fallback config.",
      vim.log.levels.ERROR,
      debug
    )
    return nil
  end

  local guifont = string.format("%s:h%s", family_name, font_size)

  if last_guifont ~= guifont then
    utils.debug_notify(string.format("GUI font resolved: %s", guifont), vim.log.levels.INFO, debug)
    last_guifont = guifont
  end

  return guifont
end

---@param opts? table
---@return string|nil
function M.apply(opts)
  local guifont = M.get_guifont(opts)

  if guifont then
    vim.o.guifont = guifont
  end

  return guifont
end

return M
