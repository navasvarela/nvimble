local M = {}

---@class nvimble.Config
---@field unlock_all boolean Unlock every pack and level regardless of progress, future dailies included.
---@field window "float"|"tab" Where a level is played.
---@field config "clean"|"mine" Run levels in a stock Neovim (`--clean`), or with your own config.
---@field progress_path string|nil Override for the progress file location (used by tests).
---@field keylog_dir string|nil Override for where key logs are kept (used by tests).
---@field challenges_dir string|nil Load packs from this directory instead of the built-in ones (for authors and tests).
---@field keymaps nvimble.Controls Normal-mode game controls in the level buffer. Never counted as keystrokes.
---@field online nvimble.OnlineConfig Leaderboard accounts. Off until you turn them on.

---@type nvimble.Config
local defaults = {
  unlock_all = false,
  window = "float",
  config = "clean",
  progress_path = nil,
  keylog_dir = nil,
  challenges_dir = nil,
  keymaps = {
    hint = "<leader>h",
    reset = "<leader>r",
    quit = "<Esc><Esc>",
  },
  online = {
    enabled = false,
    url = "https://api.nvimble.org",
    submit = "ask",
    auth_path = nil,
    outbox_path = nil,
  },
}

---@type nvimble.Config
M.config = vim.deepcopy(defaults)

---@param opts nvimble.Config|nil
function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
end

---@type table<string, fun(arg: string|nil)>
local subcommands = {
  menu = function()
    require("nvimble.app").open_menu()
  end,
  daily = function()
    require("nvimble.app").start_daily()
  end,
  practice = function(level_id)
    require("nvimble.app").start_practice(level_id)
  end,
  help = function()
    require("nvimble.help").toggle()
  end,
  reset = function()
    require("nvimble.app").reset()
  end,
  hint = function()
    require("nvimble.app").hint()
  end,
  quit = function()
    require("nvimble.app").quit()
  end,
  login = function()
    require("nvimble.online").login()
  end,
  logout = function()
    require("nvimble.online").logout()
  end,
  account = function()
    require("nvimble.online").account()
  end,
  submit = function()
    require("nvimble.online").submit_all()
  end,
  board = function(level_id)
    require("nvimble.online").board(level_id)
  end,
  scores = function()
    require("nvimble.online").scores()
  end,
}

---@return string[]
function M.subcommands()
  local names = vim.tbl_keys(subcommands)
  table.sort(names)
  return names
end

--- Subcommands, `daily` and level ids after `board`, and level ids after `practice`. Levels
--- only load if one of those was typed.
---@param arg_lead string
---@param cmd_line string
---@return string[]
function M.complete(arg_lead, cmd_line)
  local candidates = M.subcommands()
  if cmd_line:match("^%S+%s+board%s") then
    local online = require("nvimble.online")
    candidates = vim.tbl_map(function(level)
      return level.id
    end, online.browsable_levels())
    table.insert(candidates, 1, online.DAILY_BOARD)
  elseif cmd_line:match("^%S+%s+practice%s") then
    candidates = {}
    local challenges = require("nvimble.challenges")
    for _, pack in ipairs(challenges.curriculum(challenges.load_dir(M.config.challenges_dir) or {})) do
      for _, level in ipairs(pack.levels) do
        table.insert(candidates, level.id)
      end
    end
  end
  return vim.tbl_filter(function(candidate)
    return vim.startswith(candidate, arg_lead)
  end, candidates)
end

--- `:Nvimble [subcommand]`. With no argument it opens the menu.
---@param args string[]
function M.command(args)
  local name = args[1] or "menu"
  local run = subcommands[name]
  if not run then
    vim.notify(("nvimble: unknown subcommand %q"):format(name), vim.log.levels.ERROR)
    return
  end
  run(args[2])
end

return M
