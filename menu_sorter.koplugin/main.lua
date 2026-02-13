local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")

local patch = require("plugins/menu_sorter.koplugin/patch_readerhighlight")
local ui_menu = require("plugins/menu_sorter.koplugin/ui_manage_menu")

local MenuSorter = WidgetContainer:extend{
  name = "menu_sorter",
}

function MenuSorter:init()
  if self.ui and self.ui.menu then
    self.ui.menu:registerToMainMenu(self)
  end
  local ok, err = patch.apply()
  if not ok and err then
    logger.warn("menu_sorter: patch not applied: " .. tostring(err))
  end
end

function MenuSorter:onReaderReady()
  local ok, err = patch.apply()
  if not ok and err then
    logger.warn("menu_sorter: patch not applied: " .. tostring(err))
  end
end

function MenuSorter:addToMainMenu(menu_items)
  menu_items.menu_sorter = {
    text = _("Manage Highlight Menu"),
    callback = function()
      ui_menu.show()
    end,
  }
end

return MenuSorter
