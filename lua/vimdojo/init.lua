-- The plugin was called vimdojo until November 2026. A plugin manager that still knows
-- it by that name looks for this module to call `setup()` (lazy.nvim does, for a spec
-- with `opts`), so the module stays and hands over nvimble.
return require("nvimble")
