local M = {}

local function trim_quotes(value)
	return (value or ""):gsub('"', "")
end

local function read_file(path)
	local handle = io.open(path, "r")
	if not handle then
		return nil
	end

	local content = handle:read("*a")
	handle:close()
	return content
end

---Read the font family from Hyde's theme environment file.
---@param opts table
---@return string|nil
function M.get_font_family(opts)
	opts = opts or {}

	local content = read_file(opts.theme_env)
	if not content then
		return nil
	end

	local font = content:match("MONOSPACE_FONT=([^\n]+)")
	return font and trim_quotes(font) or nil
end

---Build a guifont string from Hyde font settings.
---@param opts table
---@return string
function M.get_guifont(opts)
	opts = opts or {}

	local font = M.get_font_family(opts) or opts.fallback or "CaskaydiaCove Nerd Font Mono"
	local size = opts.size or 12

	return font .. ":h" .. size
end

return M