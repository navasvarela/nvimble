-- Level select: tracks, their packs and levels, with lock state, stars, and
-- bests.
local challenges = require("nvimble.challenges")
local help = require("nvimble.help")
local lesson_panel = require("nvimble.lesson_panel")
local ui = require("nvimble.ui")

local M = {}

local TITLE_WIDTH = 28

---@class nvimble.MenuModel
---@field packs nvimble.Pack[]
---@field progress nvimble.Progress
---@field unlocked table<string, true>
---@field supports nvimble.Supports Whether this Neovim can run a level.
---@field daily nvimble.Daily|nil Today's daily challenge.
---@field archive nvimble.Daily[] The daily pack's past dailies, newest first.
---@field streak nvimble.StreakView|nil

---@class nvimble.MenuRows
---@field lines string[]
---@field highlights nvimble.Highlight[]
---@field level_at table<integer, string> 1-based line number -> level id.
---@field pack_at table<integer, nvimble.Pack> 1-based line number -> the pack it's in.
---@field daily_line integer|nil Line of the daily challenge.
---@field first_level integer|nil Line of the first level.
---@field first_open integer|nil Line of the first unlocked, unfinished level.

---@param record nvimble.LevelRecord|nil
---@return string
local function best_text(record)
  if not record then
    return ""
  end
  return ("%d keys · %.1fs"):format(record.best_keys, record.best_seconds)
end

---@alias nvimble.LevelAvailability "open"|"locked"|"unsupported"

---@param model nvimble.MenuModel
---@param level nvimble.Level
---@return nvimble.LevelAvailability
function M.availability(model, level)
  if not model.supports(level) then
    return "unsupported"
  end
  return model.unlocked[level.id] and "open" or "locked"
end

local add = ui.add_line

---@param rows nvimble.MenuRows
---@param stars_count integer
---@param name string
---@param record nvimble.LevelRecord|nil
local function add_open_level(rows, stars_count, name, record)
  local stars = ui.stars(stars_count)
  add(rows, ("    %s  %s  %s"):format(stars, name, best_text(record)))
  table.insert(rows.highlights, {
    line = #rows.lines - 1,
    col = 4,
    end_col = 4 + #stars,
    group = "NvimbleStar",
  })
end

--- The daily ignores locks, so it is always shown as open.
---@param rows nvimble.MenuRows
---@param model nvimble.MenuModel
local function add_daily(rows, model)
  local today = model.daily
  if not today then
    return
  end
  local streak = model.streak
      and (" · %d-day streak (best %d)"):format(model.streak.current, model.streak.best)
    or ""
  add(rows, ("  DAILY · %s%s"):format(today.date, streak), "NvimbleMuted")
  local record = model.progress.levels[today.level.id]
  add_open_level(rows, record and record.stars or 0, ui.pad(today.level.title, TITLE_WIDTH), record)
  rows.daily_line = #rows.lines
  add(rows, "")
end

---@param rows nvimble.MenuRows
---@param model nvimble.MenuModel
---@param level nvimble.Level
---@param index integer Position within its pack.
local function add_level(rows, model, level, index)
  local name = ui.pad(("%02d %s"):format(index, level.title), TITLE_WIDTH)
  local availability = M.availability(model, level)
  if availability == "unsupported" then
    add(
      rows,
      ("    ···  %s  needs Neovim %s"):format(name, level.requires.nvim),
      "NvimbleLocked"
    )
  elseif availability == "locked" then
    add(rows, ("    ···  %s  locked"):format(name), "NvimbleLocked")
  else
    local record = model.progress.levels[level.id]
    add_open_level(rows, record and record.stars or 0, name, record)
    if not record and not rows.first_open then
      rows.first_open = #rows.lines
    end
  end
  rows.level_at[#rows.lines] = level.id
  rows.first_level = rows.first_level or #rows.lines
end

local LESSON_LABEL = "  L lesson"

---@param rows nvimble.MenuRows
---@param pack nvimble.Pack
local function add_pack_title(rows, pack)
  local title = ("  %d. %s"):format(pack.order, pack.title)
  add(rows, title .. (pack.lesson and LESSON_LABEL or ""))
  local line = #rows.lines - 1
  table.insert(rows.highlights, { line = line, col = 0, end_col = #title, group = "NvimbleTitle" })
  if pack.lesson then
    table.insert(rows.highlights, { line = line, col = #title, group = "NvimbleMuted" })
  end
  rows.pack_at[#rows.lines] = pack
end

--- Past dailies stay playable after their day, like any open level.
---@param rows nvimble.MenuRows
---@param model nvimble.MenuModel
local function add_archive(rows, model)
  if #model.archive == 0 then
    return
  end
  add(rows, "  PAST DAILIES", "NvimbleMuted")
  for _, past in ipairs(model.archive) do
    local record = model.progress.levels[past.level.id]
    local name = ui.pad(("%s %s"):format(past.date, past.level.title), TITLE_WIDTH)
    add_open_level(rows, record and record.stars or 0, name, record)
    rows.level_at[#rows.lines] = past.level.id
  end
  add(rows, "")
end

---@param model nvimble.MenuModel
---@return nvimble.MenuRows
function M.rows(model)
  local rows = { lines = { "" }, highlights = {}, level_at = {}, pack_at = {} }
  add_daily(rows, model)
  for _, track in ipairs(challenges.TRACKS) do
    local packs = vim.tbl_filter(function(pack)
      return pack.track == track.id
    end, model.packs)
    if #packs > 0 then
      add(rows, ("  %s"):format(track.title:upper()), "NvimbleMuted")
      for _, pack in ipairs(packs) do
        add_pack_title(rows, pack)
        for index, level in ipairs(pack.levels) do
          add_level(rows, model, level, index)
          rows.pack_at[#rows.lines] = pack
        end
        add(rows, "")
      end
    end
  end
  add_archive(rows, model)
  return rows
end

---@class nvimble.MenuActions
---@field level fun(level_id: string)
---@field daily fun()
---@field practice fun(level_id: string)

---@param model nvimble.MenuModel
---@param on_select nvimble.MenuActions
function M.open(model, on_select)
  ui.define_highlights()
  local rows = M.rows(model)
  local panel = ui.open_panel({
    title = " nvimble ",
    lines = rows.lines,
    highlights = rows.highlights,
    footer = " <CR> play · p practice · L lesson · ? help · q close ",
  })
  local start_line = rows.first_open or rows.first_level or 1
  vim.api.nvim_win_set_cursor(panel.win, { start_line, 4 })

  ---@return integer
  local function cursor_line()
    return vim.api.nvim_win_get_cursor(panel.win)[1]
  end

  --- Runs `action` on the level at `line`, or says why it can't be played.
  ---@param line integer
  ---@param action fun(level_id: string)
  local function open_row(line, action)
    local level_id = rows.level_at[line]
    local level = level_id and challenges.find(model.packs, level_id)
    if not level then
      return
    end
    local availability = M.availability(model, level)
    if availability == "unsupported" then
      vim.notify(
        ("nvimble: this level needs Neovim %s or newer"):format(level.requires.nvim),
        vim.log.levels.INFO
      )
    elseif availability == "locked" then
      vim.notify(
        "nvimble: finish the previous level to unlock this one,"
          .. " or skip ahead with unlock_all (:help nvimble-config)",
        vim.log.levels.INFO
      )
    else
      panel.close()
      action(level_id)
    end
  end

  local function select()
    local line = cursor_line()
    if line == rows.daily_line then
      panel.close()
      on_select.daily()
    else
      open_row(line, on_select.level)
    end
  end

  local function practice()
    local line = cursor_line()
    if line == rows.daily_line then
      panel.close()
      on_select.practice(model.daily.level.id)
    else
      open_row(line, on_select.practice)
    end
  end

  --- Shown over the menu, so closing it comes back here. Locked packs' lessons can be
  --- read too: reading ahead costs nothing.
  local function lesson()
    local pack = rows.pack_at[cursor_line()]
    if pack and pack.lesson then
      lesson_panel.open(pack.title, pack.lesson)
    elseif pack then
      vim.notify("nvimble: this pack has no lesson yet", vim.log.levels.INFO)
    end
  end

  ui.map(panel.buf, {
    ["<CR>"] = select,
    p = practice,
    L = lesson,
    ["?"] = help.toggle,
    q = panel.close,
    ["<Esc>"] = panel.close,
  })
end

return M
