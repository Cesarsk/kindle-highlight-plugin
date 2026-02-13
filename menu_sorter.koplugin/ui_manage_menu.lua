local UIManager = require("ui/uimanager")
local Menu = require("ui/widget/menu")
local ButtonDialog = require("ui/widget/buttondialog")
local InfoMessage = require("ui/widget/infomessage")
local _ = require("gettext")

local logic = require("plugins/menu_sorter.koplugin/logic")
local settings = require("plugins/menu_sorter.koplugin/settings")

local M = {}

local function build_button_grid(buttons, columns)
  local grid = { {} }
  for _, button in ipairs(buttons) do
    if #grid[#grid] >= columns then
      table.insert(grid, {})
    end
    table.insert(grid[#grid], button)
  end
  return grid
end

local function is_critical_key(key)
  if not key then
    return false
  end
  local lower = string.lower(key)
  return lower:find("select", 1, true) ~= nil
    or lower:find("highlight", 1, true) ~= nil
end

local function ensure_display_order(config)
  local registry = logic.collect_known_registry(config)
  local order = logic.build_ordered_keys(registry, config.order, nil)
  return order
end

local function action_dialog(config, display_order, key, refresh)
  local is_hidden = config.hidden and config.hidden[key]
  local idx = logic.index_of(display_order, key)
  if not idx then
    return
  end

  local function save_and_refresh()
    config.order = display_order
    settings.save(config)
    refresh()
  end

  local function move_to(new_index)
    logic.move_key(display_order, key, new_index)
    save_and_refresh()
  end

  local function toggle_hidden()
    config.hidden = config.hidden or {}
    if config.hidden[key] then
      config.hidden[key] = nil
    else
      config.hidden[key] = true
    end
    save_and_refresh()
  end

  local function confirm_hide()
    if not is_critical_key(key) then
      toggle_hidden()
      return
    end
    local confirm = ButtonDialog:new{
      title = _("Hide critical action?"),
      buttons = build_button_grid({
          {
            text = _("Hide anyway"),
            callback = function()
              UIManager:close(confirm)
              toggle_hidden()
            end,
          },
          {
            text = _("Cancel"),
            callback = function()
              UIManager:close(confirm)
            end,
          },
        }, 2),
    }
    UIManager:show(confirm)
  end

  local hide_label = is_hidden and _("Show action") or _("Hide action")
  local hide_action = is_hidden and toggle_hidden or confirm_hide

  local dialog = ButtonDialog:new{
    title = key,
    buttons = build_button_grid({
      {
        text = _("Move up"),
        callback = function()
          UIManager:close(dialog)
          move_to(idx - 1)
        end,
      },
      {
        text = _("Move down"),
        callback = function()
          UIManager:close(dialog)
          move_to(idx + 1)
        end,
      },
      {
        text = _("Move top"),
        callback = function()
          UIManager:close(dialog)
          move_to(1)
        end,
      },
      {
        text = _("Move bottom"),
        callback = function()
          UIManager:close(dialog)
          move_to(#display_order)
        end,
      },
      {
        text = hide_label,
        callback = function()
          UIManager:close(dialog)
          hide_action()
        end,
      },
      {
        text = _("Cancel"),
        callback = function()
          UIManager:close(dialog)
        end,
      },
    }, 2),
  }

  UIManager:show(dialog)
end

local function discover_message()
  return InfoMessage:new{
    text = _("To discover actions, select text in a book and open the highlight menu once. New actions will appear here automatically."),
  }
end

local function reset_confirm(config, refresh)
  local confirm
  confirm = ButtonDialog:new{
    title = _("Reset menu order?"),
    buttons = build_button_grid({
        {
          text = _("Reset"),
          callback = function()
            UIManager:close(confirm)
            config.order = {}
            config.hidden = {}
            settings.save(config)
            refresh()
          end,
        },
        {
          text = _("Cancel"),
          callback = function()
            UIManager:close(confirm)
          end,
        },
      }, 2),
  }
  UIManager:show(confirm)
end

local function build_menu(refresh)
  local config = settings.load()
  local display_order = ensure_display_order(config)

  local items = {
    {
      text = _("Discover actions now"),
      callback = function()
        UIManager:show(discover_message())
      end,
    },
    {
      text = _("Reset to default"),
      callback = function()
        reset_confirm(config, refresh)
      end,
    },
  }

  if #display_order == 0 then
    table.insert(items, {
      text = _("No actions discovered yet"),
      callback = function()
        UIManager:show(discover_message())
      end,
    })
  else
    for _, key in ipairs(display_order) do
      local label = key
      if config.known and config.known[key] and config.known[key].last_label then
        label = config.known[key].last_label
      end
      local hidden = config.hidden and config.hidden[key]
      local present = true
      if config.known and config.known[key] and config.known[key].present == false then
        present = false
      end
      local text = label
      local suffixes = {}
      if not present then
        table.insert(suffixes, "missing")
      end
      if hidden then
        table.insert(suffixes, "hidden")
      end
      if #suffixes > 0 then
        text = text .. " (" .. table.concat(suffixes, ", ") .. ")"
      end
      table.insert(items, {
        text = text,
        callback = function()
          action_dialog(config, display_order, key, refresh)
        end,
        help_text = key,
      })
    end
  end

  return Menu:new{
    title = _("Manage Highlight Menu"),
    items = items,
  }
end

function M.show()
  local menu
  local function refresh()
    if menu then
      UIManager:close(menu)
    end
    menu = build_menu(refresh)
    UIManager:show(menu)
  end

  refresh()
end

return M
