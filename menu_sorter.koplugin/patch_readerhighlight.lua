local ffiUtil = require("ffi/util")
local ButtonDialog = require("ui/widget/buttondialog")
local UIManager = require("ui/uimanager")
local logger = require("logger")

local logic = require("plugins/menu_sorter.koplugin/logic")
local settings = require("plugins/menu_sorter.koplugin/settings")

local M = {}

local function try_require(name)
  local ok, mod = pcall(require, name)
  if ok then
    return mod
  end
  return nil
end

local ReaderHighlight = try_require("apps/reader/modules/readerhighlight")
if not ReaderHighlight then
  ReaderHighlight = try_require("readerhighlight")
end

local function build_dialog(self, index, config)
  local registry = self._highlight_buttons
  local columns = 2
  local grid = { {} }
  local seen = {}

  local function push_button(button)
    if #grid[#grid] >= columns then
      table.insert(grid, {})
    end
    table.insert(grid[#grid], button)
  end

  local function try_add(key)
    if seen[key] then
      return
    end
    if config.hidden and config.hidden[key] then
      return
    end
    local fn = registry[key]
    if type(fn) ~= "function" then
      return
    end
    local button = fn(self, index)
    if not button then
      return
    end
    if button.show_in_highlight_dialog_func
      and not button.show_in_highlight_dialog_func() then
      return
    end
    if button.text then
      logic.update_known_label(config, key, button.text)
    end
    push_button(button)
    seen[key] = true
  end

  for _, key in ipairs(config.order or {}) do
    try_add(key)
  end

  for key, _ in ffiUtil.orderedPairs(registry) do
    if not seen[key] then
      try_add(key)
    end
  end

  settings.save(config)

  self.highlight_dialog = ButtonDialog:new{
    buttons = grid,
    anchor = function()
      return self:_getDialogAnchor(self.highlight_dialog, index)
    end,
    tap_close_callback = function()
      if self.hold_pos then
        self:clear()
      end
    end,
  }
  UIManager:show(self.highlight_dialog)
end

function M.apply()
  if not ReaderHighlight then
    return false, "ReaderHighlight module unavailable"
  end
  if ReaderHighlight.__menu_sorter_patched then
    return true
  end

  local orig = ReaderHighlight.onShowHighlightMenu
  ReaderHighlight.onShowHighlightMenu = function(self, index)
    if not self or not self._highlight_buttons then
      if orig then
        return orig(self, index)
      end
      return
    end
    if not self.selected_text and index == nil then
      return
    end

    local ok, err = pcall(function()
      local config = settings.load()
      config = logic.ensure_known(config, self._highlight_buttons)
      config = logic.update_registry_presence(config, self._highlight_buttons)
      build_dialog(self, index, config)
    end)

    if not ok then
      logger.err("menu_sorter: failed to build highlight menu: " .. tostring(err))
      if orig then
        return orig(self, index)
      end
    end
  end

  ReaderHighlight.__menu_sorter_patched = true
  ReaderHighlight.__menu_sorter_original_onShowHighlightMenu = orig
  return true
end

return M
