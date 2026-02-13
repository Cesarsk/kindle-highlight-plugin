package.path = "./menu_sorter.koplugin/?.lua;" .. package.path

local logic = require("logic")

local M = {}

local function ordered_pairs_sorted(tbl)
  local keys = {}
  for key, _ in pairs(tbl) do
    table.insert(keys, key)
  end
  table.sort(keys)
  local i = 0
  return function()
    i = i + 1
    local key = keys[i]
    if key then
      return key, tbl[key]
    end
    return nil
  end
end

function M.build_visible_keys(registry, order, hidden)
  local keys = logic.build_ordered_keys(registry, order, hidden, ordered_pairs_sorted)
  local visible = {}
  for _, key in ipairs(keys) do
    local fn = registry[key]
    if type(fn) == "function" then
      local button = fn()
      if button and button.show_in_highlight_dialog_func then
        if button.show_in_highlight_dialog_func() then
          table.insert(visible, key)
        end
      else
        table.insert(visible, key)
      end
    end
  end
  return visible
end

return M
