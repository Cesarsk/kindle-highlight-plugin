local M = {}

local function normalize_map(value)
  if type(value) == "table" then
    return value
  end
  return {}
end

local function normalize_list(value)
  if type(value) == "table" then
    return value
  end
  return {}
end

function M.normalize_config(config)
  local cfg = config
  if type(cfg) ~= "table" then
    cfg = {}
  end
  if type(cfg.version) ~= "number" then
    cfg.version = 1
  end
  cfg.order = normalize_list(cfg.order)
  cfg.hidden = normalize_map(cfg.hidden)
  cfg.known = normalize_map(cfg.known)
  return cfg
end

function M.migrate_config(config)
  local cfg = M.normalize_config(config)
  if not cfg.version or cfg.version < 1 then
    cfg.version = 1
  end
  return cfg
end

function M.build_ordered_keys(registry, order, hidden, ordered_pairs)
  local result = {}
  local seen = {}
  local reg = registry or {}

  local function add(key)
    if not key or seen[key] then
      return
    end
    if hidden and hidden[key] then
      return
    end
    if reg[key] == nil then
      return
    end
    table.insert(result, key)
    seen[key] = true
  end

  if type(order) == "table" then
    for _, key in ipairs(order) do
      add(key)
    end
  end

  local fallback_keys = {}
  if ordered_pairs then
    for key, _ in ordered_pairs(reg) do
      table.insert(fallback_keys, key)
    end
  else
    for key, _ in pairs(reg) do
      table.insert(fallback_keys, key)
    end
    table.sort(fallback_keys)
  end

  for _, key in ipairs(fallback_keys) do
    add(key)
  end

  return result, seen
end

function M.ensure_known(config, registry)
  local cfg = M.normalize_config(config)
  local reg = registry or {}
  for key, _ in pairs(reg) do
    if cfg.known[key] == nil then
      cfg.known[key] = {}
    end
  end
  return cfg
end

function M.update_registry_presence(config, registry)
  local cfg = M.normalize_config(config)
  local reg = registry or {}

  for _, key in ipairs(cfg.order or {}) do
    if cfg.known[key] == nil then
      cfg.known[key] = {}
    end
  end

  for key, data in pairs(cfg.known) do
    if type(data) ~= "table" then
      data = {}
      cfg.known[key] = data
    end
    if reg[key] ~= nil then
      data.present = true
    else
      data.present = false
    end
  end

  return cfg
end

function M.update_known_label(config, key, label)
  local cfg = M.normalize_config(config)
  if not key or key == "" then
    return cfg
  end
  cfg.known[key] = cfg.known[key] or {}
  if label and label ~= "" then
    cfg.known[key].last_label = label
  end
  return cfg
end

function M.collect_known_registry(config)
  local cfg = M.normalize_config(config)
  local reg = {}
  for key, _ in pairs(cfg.known) do
    reg[key] = true
  end
  for _, key in ipairs(cfg.order) do
    reg[key] = true
  end
  return reg
end

function M.index_of(list, key)
  if type(list) ~= "table" then
    return nil
  end
  for i, value in ipairs(list) do
    if value == key then
      return i
    end
  end
  return nil
end

function M.move_key(list, key, new_index)
  if type(list) ~= "table" or not key or not new_index then
    return list
  end
  local idx = M.index_of(list, key)
  if not idx then
    table.insert(list, key)
    idx = #list
  end
  if new_index < 1 then
    new_index = 1
  end
  if new_index > #list then
    new_index = #list
  end
  if new_index == idx then
    return list
  end
  table.remove(list, idx)
  table.insert(list, new_index, key)
  return list
end

return M
