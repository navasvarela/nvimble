-- Behavior probes for Setup levels: declarative checks of what a player's
-- init.lua *does* (an option's value, what a mapping does to a buffer), not
-- how it's written, so `vim.keymap.set` and `vim.cmd("nnoremap ...")` both
-- pass. Validation runs in the game's Neovim when packs load; `run` runs
-- inside the sandbox (sandbox.lua) after the config has been loaded.
local check = require("nvimble.check")

local M = {}

---@class nvimble.Probe
---@field kind string
---@field description string|nil Shown in the level header; each kind has a default.

---@class nvimble.ProbeContext
---@field source_config fun(): nvimble.LoadError|nil Loads the player's config again.

---@class nvimble.ProbeKind
---@field validate fun(probe: table): string|nil
---@field describe fun(probe: table): string
---@field run fun(probe: table, context: nvimble.ProbeContext): string|nil Why the probe failed, or nil when it passed.

---@type table<string, nvimble.ProbeKind>
local kinds = {
  option = require("nvimble.probes.option"),
  keys = require("nvimble.probes.keys"),
  filetype = require("nvimble.probes.filetype"),
  command = require("nvimble.probes.command"),
  source_twice = require("nvimble.probes.source_twice"),
  extmarks_after = require("nvimble.probes.extmarks_after"),
  lua = require("nvimble.probes.lua"),
}

---@param probe any
---@return string|nil err
function M.validate(probe)
  if type(probe) ~= "table" then
    return "probe must be an object"
  end
  local kind = kinds[probe.kind]
  if not kind then
    return ("unknown probe kind %q"):format(tostring(probe.kind))
  end
  if probe.description ~= nil and not check.is_non_empty_string(probe.description) then
    return "description must be a non-empty string"
  end
  return (kind.validate(probe))
end

---@param probes any
---@return string|nil err
function M.validate_list(probes)
  if type(probes) ~= "table" or #probes == 0 then
    return "probes must be a non-empty array"
  end
  for index, probe in ipairs(probes) do
    local err = M.validate(probe)
    if err then
      return ("probes[%d]: %s"):format(index, err)
    end
  end
end

--- Callers must pass a probe that `validate` accepted.
---@param probe nvimble.Probe
---@return string
function M.describe(probe)
  return probe.description or kinds[probe.kind].describe(probe)
end

--- Runs one probe in the sandbox. A probe that throws fails rather than
--- aborting the remaining probes.
---@param probe nvimble.Probe
---@param context nvimble.ProbeContext
---@return string|nil failure Why it failed, or nil when it passed.
function M.run(probe, context)
  local kind = kinds[probe.kind]
  if not kind then
    return ("unknown probe kind %q"):format(tostring(probe.kind))
  end
  local ok, failure = pcall(kind.run, probe, context)
  if not ok then
    return "the check crashed: " .. tostring(failure)
  end
  return failure
end

return M
