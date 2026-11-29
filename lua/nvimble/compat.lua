-- Which levels this Neovim can run. Levels declare `requires = { nvim =
-- "0.11" }` when they rely on newer defaults or APIs. Pure functions; the
-- running version is passed in.
local M = {}

---@class nvimble.Version
---@field major integer
---@field minor integer
---@field patch integer

---@param text string "0.11" or "0.11.2"
---@return nvimble.Version|nil
function M.parse(text)
  if type(text) ~= "string" then
    return nil
  end
  local major, minor, patch = text:match("^(%d+)%.(%d+)%.?(%d*)$")
  if not major then
    return nil
  end
  return { major = tonumber(major), minor = tonumber(minor), patch = tonumber(patch) or 0 }
end

---@param required nvimble.Version
---@param current nvimble.Version
---@return boolean
function M.at_least(required, current)
  if current.major ~= required.major then
    return current.major > required.major
  end
  if current.minor ~= required.minor then
    return current.minor > required.minor
  end
  return current.patch >= required.patch
end

---@param level nvimble.Level
---@param current nvimble.Version
---@return boolean
function M.supports(level, current)
  local required = level.requires and M.parse(level.requires.nvim)
  return required == nil or M.at_least(required, current)
end

---@return nvimble.Version
function M.running()
  local v = vim.version()
  return { major = v.major, minor = v.minor, patch = v.patch }
end

return M
