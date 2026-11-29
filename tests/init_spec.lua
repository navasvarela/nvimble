describe("nvimble", function()
  it("defines the :Nvimble command", function()
    assert.is_true(vim.fn.exists(":Nvimble") == 2)
  end)

  it("keeps :VimDojo, the command's former name, for configs that still name it", function()
    assert.is_true(vim.fn.exists(":VimDojo") == 2)
  end)

  it("answers to its former module name, which plugin managers call setup() on", function()
    assert.are.equal(require("nvimble"), require("vimdojo"))
  end)

  it("merges setup options over the defaults", function()
    local nvimble = require("nvimble")
    nvimble.setup({ unlock_all = true })
    assert.is_true(nvimble.config.unlock_all)
    assert.are.equal("float", nvimble.config.window)
  end)
end)

describe("completing :Nvimble", function()
  local nvimble = require("nvimble")

  it("offers subcommands", function()
    assert.are.same({ "board" }, nvimble.complete("bo", "Nvimble bo"))
  end)

  it("offers ranked levels after board, and not Setup ones", function()
    local levels = nvimble.complete("", "Nvimble board ")
    assert.is_true(vim.tbl_contains(levels, "basic-motions-01"))
    assert.is_false(vim.tbl_contains(levels, "autocmds-01"))
    assert.are.same(
      { "basic-motions-01" },
      nvimble.complete("basic-motions-01", "Nvimble board basic-motions-01")
    )
  end)
end)
