local logic = require("plugins/menu_sorter.koplugin/logic")

local M = {}

local SETTINGS_KEY = "menu_sorter"

local function try_require(name)
  local ok, mod = pcall(require, name)
  if ok then
    return mod
  end
  return nil
end

local LuaSettings = try_require("luasettings")
local LuaDefaults = try_require("luadefaults")

local function open_settings()
  if LuaSettings and LuaSettings.open then
    local ok, settings = pcall(LuaSettings.open, LuaSettings, SETTINGS_KEY)
    if ok then
      return settings
    end
  end
  if LuaDefaults and LuaDefaults.open then
    local ok, defaults = pcall(LuaDefaults.open, LuaDefaults, SETTINGS_KEY)
    if ok then
      return defaults
    end
  end
  return nil
end

local function read_setting(settings, key)
  if not settings then
    return nil
  end
  if settings.readSetting then
    local ok, value = pcall(settings.readSetting, settings, key)
    if ok then
      return value
    end
  end
  if settings.readSettingTable then
    local ok, value = pcall(settings.readSettingTable, settings, key)
    if ok then
      return value
    end
  end
  return nil
end

local function save_setting(settings, key, value)
  if not settings then
    return false
  end
  if settings.saveSetting then
    local ok = pcall(settings.saveSetting, settings, key, value)
    return ok
  end
  if settings.writeSetting then
    local ok = pcall(settings.writeSetting, settings, key, value)
    return ok
  end
  return false
end

function M.load()
  local store = open_settings()
  local config = read_setting(store, "config")
  config = logic.migrate_config(config)
  M._store = store
  return config
end

function M.save(config)
  local cfg = logic.normalize_config(config)
  local store = M._store or open_settings()
  if store then
    save_setting(store, "config", cfg)
    if store.flush then
      pcall(store.flush, store)
    end
  end
  return cfg
end

return M
