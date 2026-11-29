local helpers = require("helpers")
local home = require("nvimble.home")

local uv = vim.uv or vim.loop

---@param root string
---@param name string
---@param file string
local function save(root, name, file)
  vim.fn.mkdir(("%s/%s"):format(root, name), "p")
  vim.fn.writefile({ name }, ("%s/%s/%s"):format(root, name, file))
end

---@param root string
---@param name string
---@return string[]|nil files Nil when the directory is missing.
local function saved(root, name)
  local dir = ("%s/%s"):format(root, name)
  return uv.fs_stat(dir) and vim.fn.readdir(dir) or nil
end

describe("adopting the files saved under the plugin's former name", function()
  local cases = {
    {
      name = "moves the former directory into place",
      former = "progress.json",
      expected = { nvimble = { "progress.json" } },
    },
    {
      name = "leaves both alone when the new directory already exists",
      former = "progress.json",
      current = "auth.json",
      expected = { nvimble = { "auth.json" }, vimdojo = { "progress.json" } },
    },
    {
      name = "does nothing for a player who never had the former one",
      expected = {},
    },
  }

  for _, case in ipairs(cases) do
    it(case.name, function()
      local root = helpers.temp_dir()
      if case.former then
        save(root, "vimdojo", case.former)
      end
      if case.current then
        save(root, "nvimble", case.current)
      end

      assert.is_nil(home.adopt_former(root))

      assert.are.same(case.expected.nvimble, saved(root, "nvimble"))
      assert.are.same(case.expected.vimdojo, saved(root, "vimdojo"))
    end)
  end

  -- The move is made to fail by taking write permission off the parent directory.
  -- Windows doesn't stop a rename that way, and offers no other portable way to.
  if vim.fn.has("win32") == 0 then
    it("reports a former directory it could not move, and leaves it there", function()
      local root = helpers.temp_dir()
      save(root, "vimdojo", "progress.json")
      local read_and_enter_only = tonumber("500", 8)
      uv.fs_chmod(root, read_and_enter_only)

      local err = home.adopt_former(root)

      uv.fs_chmod(root, tonumber("700", 8))
      assert.is_truthy(err and err:find("could not move", 1, true))
      assert.are.same({ "progress.json" }, saved(root, "vimdojo"))
    end)
  end
end)
