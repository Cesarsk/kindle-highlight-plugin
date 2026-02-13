package.path = "./tests/helpers/?.lua;" .. package.path

local harness = require("menu_harness")

describe("menu_sorter integration", function()
  it("builds visible menu keys with ordering and show filters", function()
    local registry = {
      a = function()
        return { text = "A" }
      end,
      b = function()
        return {
          text = "B",
          show_in_highlight_dialog_func = function()
            return false
          end,
        }
      end,
      c = function()
        return { text = "C" }
      end,
    }
    local order = { "b", "a" }
    local result = harness.build_visible_keys(registry, order, nil)
    assert.same({ "a", "c" }, result)
  end)

  it("respects hidden keys", function()
    local registry = {
      a = function()
        return { text = "A" }
      end,
      b = function()
        return { text = "B" }
      end,
    }
    local order = { "a", "b" }
    local hidden = { b = true }
    local result = harness.build_visible_keys(registry, order, hidden)
    assert.same({ "a" }, result)
  end)
end)
