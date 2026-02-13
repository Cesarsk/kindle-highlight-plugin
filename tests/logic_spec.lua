package.path = "./menu_sorter.koplugin/?.lua;" .. package.path

local logic = require("logic")

describe("menu_sorter logic", function()
  it("prioritizes configured order and appends remaining keys", function()
    local registry = { a = true, b = true, c = true }
    local order = { "b" }
    local result = logic.build_ordered_keys(registry, order, nil)
    assert.same({ "b", "a", "c" }, result)
  end)

  it("ignores hidden keys", function()
    local registry = { a = true, b = true, c = true }
    local order = { "b" }
    local hidden = { b = true }
    local result = logic.build_ordered_keys(registry, order, hidden)
    assert.same({ "a", "c" }, result)
  end)

  it("drops order entries that are not in registry", function()
    local registry = { a = true }
    local order = { "missing", "a" }
    local result = logic.build_ordered_keys(registry, order, nil)
    assert.same({ "a" }, result)
  end)

  it("deduplicates keys in order list", function()
    local registry = { a = true, b = true }
    local order = { "a", "a", "b" }
    local result = logic.build_ordered_keys(registry, order, nil)
    assert.same({ "a", "b" }, result)
  end)

  it("moves keys within the list", function()
    local order = { "a", "b", "c" }
    logic.move_key(order, "c", 1)
    assert.same({ "c", "a", "b" }, order)
  end)

  it("adds missing key when moving", function()
    local order = { "a", "b" }
    logic.move_key(order, "c", 2)
    assert.same({ "a", "c", "b" }, order)
  end)

  it("migrates config to version 1", function()
    local cfg = logic.migrate_config({ version = 0 })
    assert.same(1, cfg.version)
  end)

  it("marks registry presence for known and ordered keys", function()
    local config = {
      order = { "b", "c" },
      known = { a = { last_label = "A" } },
    }
    local registry = { a = true, b = true }
    local updated = logic.update_registry_presence(config, registry)
    assert.same(true, updated.known.a.present)
    assert.same(true, updated.known.b.present)
    assert.same(false, updated.known.c.present)
  end)
end)
