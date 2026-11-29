-- Minimal Neovim config for recording docs/demo.gif (see docs/demo.tape):
-- loads nvimble from this checkout with a throwaway progress file.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root)
vim.o.swapfile = false
vim.o.shadafile = "NONE"
vim.o.termguicolors = true
vim.opt.fillchars = { eob = " " }
vim.o.laststatus = 0
vim.o.ruler = false
vim.o.showcmd = false

vim.cmd("runtime plugin/nvimble.lua")
require("nvimble").setup({ progress_path = vim.fn.tempname() .. "/progress.json" })
