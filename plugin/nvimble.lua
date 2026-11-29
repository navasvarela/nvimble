-- Kept deliberately thin so startup cost stays near zero: everything else is
-- required lazily the first time the command runs.
if vim.g.loaded_nvimble then
  return
end
vim.g.loaded_nvimble = true

local function run(cmd)
  require("nvimble").command(cmd.fargs)
end

local function complete(arg_lead, cmd_line)
  return require("nvimble").complete(arg_lead, cmd_line)
end

vim.api.nvim_create_user_command("Nvimble", run, {
  nargs = "*",
  desc = "Open the nvimble game",
  complete = complete,
})

-- The plugin was called vimdojo until November 2026. Configs written before then still
-- name its command: lazy.nvim's `cmd = "VimDojo"` loads the plugin and then runs
-- :VimDojo, which fails unless the command still exists.
vim.api.nvim_create_user_command("VimDojo", function(cmd)
  vim.notify_once("nvimble: vimdojo is now nvimble. Use :Nvimble.", vim.log.levels.WARN)
  run(cmd)
end, {
  nargs = "*",
  desc = "The former name of :Nvimble",
  complete = complete,
})
