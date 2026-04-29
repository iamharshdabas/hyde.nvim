local M = {}

local notified = {}
local value_patterns = {
	"^%s*([%w_.%-]+)%s*=%s*(.-)%s*$",
	"^%s*([%w_.%-]+)%s+(.-)%s*$",
}

---@param value any
---@return string|nil
function M.trim(value)
	if value == nil then
		return nil
	end

	return tostring(value):match("^%s*(.-)%s*$")
end

---@param value any
---@return string|nil
function M.trim_quotes(value)
	local trimmed = M.trim(value)
	if not trimmed then
		return nil
	end

	return trimmed:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
end

---@param value any
---@return table
function M.to_list(value)
	if type(value) == "table" then
		return vim.deepcopy(value)
	end

	if value == nil then
		return {}
	end

	return { value }
end

---@param path string|nil
---@return string|nil
function M.resolve_path(path)
	local trimmed = M.trim(path)
	if not trimmed or trimmed == "" then
		return nil
	end

	return vim.fn.expand(trimmed)
end

---@param path string|nil
---@return string|nil
function M.dirname(path)
	local resolved = M.resolve_path(path) or path
	if not resolved then
		return nil
	end

	if vim.fs and vim.fs.dirname then
		return vim.fs.dirname(resolved)
	end

	return resolved:match("^(.*)[/\\][^/\\]+$")
end

---@param path string|nil
---@return string|nil
function M.basename(path)
	local resolved = M.resolve_path(path) or path
	if not resolved then
		return nil
	end

	if vim.fs and vim.fs.basename then
		return vim.fs.basename(resolved)
	end

	return resolved:match("([^/\\]+)$")
end

---@param path string|nil
---@return string|nil, string|nil, string|nil
function M.read_file(path)
	local resolved = M.resolve_path(path)
	if not resolved then
		return nil, nil, "invalid path"
	end

	local handle, err = io.open(resolved, "r")
	if not handle then
		return nil, resolved, err
	end

	local content = handle:read("*a")
	handle:close()
	return content, resolved, nil
end

---@param line string
---@param patterns string[]
---@return string|nil, string|nil
function M.match_any(line, patterns)
	for _, pattern in ipairs(patterns) do
		local key, value = line:match(pattern)
		if key and value then
			return key, value
		end
	end

	return nil, nil
end

---@param value any
---@return string|nil
function M.sanitize_value(value)
	local trimmed = M.trim(value)
	if not trimmed then
		return nil
	end

	if trimmed:match('^".*"%s+#') then
		trimmed = trimmed:match('^(".*")') or trimmed
	elseif trimmed:match("^'.*'%s+#") then
		trimmed = trimmed:match("^('.*')") or trimmed
	elseif not trimmed:match("^#") then
		trimmed = trimmed:gsub("%s+#.*$", "")
	end

	return M.trim(trimmed)
end

---@param content string|nil
---@return table<string, string>
function M.parse_key_value_content(content)
	local values = {}
	if not content or content == "" then
		return values
	end

	for line in content:gmatch("[^\r\n]+") do
		local trimmed = M.trim(line)
		if trimmed and trimmed ~= "" and not trimmed:match("^#") then
			local key, value = M.match_any(trimmed, value_patterns)
			if key and value then
				values[key] = M.sanitize_value(value)
			end
		end
	end

	return values
end

---@param path string|nil
---@return table<string, string>, string|nil, string|nil
function M.parse_key_value_file(path)
	local content, resolved, err = M.read_file(path)
	return M.parse_key_value_content(content), resolved, err
end

---@param value any
---@return number|nil
function M.to_number(value)
	if value == nil then
		return nil
	end

	local normalized = M.sanitize_value(value)
	return normalized and tonumber(normalized) or nil
end

---@param value any
---@return string|nil
function M.normalize_hex_or_none(value)
	local normalized = M.sanitize_value(value)
	if not normalized or normalized == "" then
		return nil
	end

	if normalized:lower() == "none" then
		return "NONE"
	end

	local hex = normalized:match("^#?(%x+)$")
	if not hex then
		return nil
	end

	local length = #hex
	if length ~= 3 and length ~= 4 and length ~= 6 and length ~= 8 then
		return nil
	end

	return "#" .. hex:lower()
end

---@param value number
---@param min number
---@param max number
---@return number
function M.clamp(value, min, max)
	if value < min then
		return min
	end

	if value > max then
		return max
	end

	return value
end

---@param value any
---@return string|nil
function M.format_number(value)
	local number = M.to_number(value)
	if not number then
		return nil
	end

	if math.type and math.type(number) == "integer" then
		return tostring(number)
	end

	if number % 1 == 0 then
		return tostring(math.floor(number))
	end

	return tostring(number)
end

---@param ... table
---@return table
function M.deep_merge(...)
	local merged = {}

	for _, value in ipairs({ ... }) do
		if type(value) == "table" then
			merged = vim.tbl_deep_extend("force", merged, vim.deepcopy(value))
		end
	end

	return merged
end

---@param ... any
---@return any
function M.first(...)
	for index = 1, select("#", ...) do
		local value = select(index, ...)
		if value ~= nil then
			return value
		end
	end
end

---@param target table
---@param key string
---@param value any
function M.set_if(target, key, value)
	if value ~= nil then
		target[key] = value
	end
end

---@param target table
---@param keys string[]
---@param value any
function M.set_nested_if(target, keys, value)
	if value == nil or #keys == 0 then
		return
	end

	local node = target
	for index = 1, #keys - 1 do
		local key = keys[index]
		node[key] = node[key] or {}
		node = node[key]
	end

	node[keys[#keys]] = value
end

---@param debug? table
---@return boolean
function M.debug_enabled(debug)
	return debug ~= nil and debug.enabled == true
end

---@param message string
---@param level integer|nil
---@param debug? table
function M.debug_notify(message, level, debug)
	if not M.debug_enabled(debug) then
		return
	end

	vim.schedule(function()
		vim.notify(message, level or vim.log.levels.INFO, { title = "hyde.nvim" })
	end)
end

---@param id string
---@param message string
---@param level integer|nil
---@param debug? table
function M.debug_notify_once(id, message, level, debug)
	if not M.debug_enabled(debug) then
		return
	end

	if notified[id] then
		return
	end

	notified[id] = true
	M.debug_notify(message, level, debug)
end

return M
