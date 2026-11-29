-- Where nvimble keeps its files when the config names no other place.
local uv = vim.uv or vim.loop

local M = {}

local NAME = "nvimble"
-- The plugin's name until November 2026. Its directory is moved whole, never copied
-- or merged: once the new one exists, whatever is left under the former name is stale.
local FORMER_NAME = "vimdojo"

--- Moves `root/vimdojo` to `root/nvimble`, so progress, the login and unsent runs
--- survive the rename. Does nothing when there is nothing to move, or when the new
--- directory is already there.
---@param root string
---@return string|nil err Set when the former directory is there and could not be moved.
function M.adopt_former(root)
  local dir = ("%s/%s"):format(root, NAME)
  local former = ("%s/%s"):format(root, FORMER_NAME)
  if uv.fs_stat(dir) or not uv.fs_stat(former) then
    return nil
  end
  local moved, err = uv.fs_rename(former, dir)
  if not moved then
    return ("could not move %s to %s (%s)"):format(former, dir, err)
  end
end

---@type table<string, true>
local prepared = {}

--- The directory for one kind of nvimble's files. The first call for a kind first
--- adopts what the plugin saved there under its former name.
---@param kind "data"|"state"
---@return string
function M.prepare(kind)
  local root = vim.fn.stdpath(kind)
  if not prepared[kind] then
    prepared[kind] = true
    local err = M.adopt_former(root)
    if err then
      vim.notify("nvimble: " .. err, vim.log.levels.WARN)
    end
  end
  return ("%s/%s"):format(root, NAME)
end

return M
