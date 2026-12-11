local namespace = {
    UI = {},
    Storage = {
        items = {},
    },
}
local flags = {}
local messages = {}
local refreshCount = 0

local item = {
    key = "test-item",
    containerID = "backpack",
    slotIndex = 4,
    itemID = 1234,
    itemLink = "|Hitem:1234|h[Test Item]|h",
}
local displayedItem = {
    key = item.key,
    containerID = item.containerID,
    slotIndex = item.slotIndex,
    itemID = item.itemID,
    itemLink = item.itemLink,
}

namespace.Storage.items = { item }
namespace.Storage.Refresh = function() end
namespace.ItemManager = {
    ToggleFlag = function(_, flag)
        flags[flag] = not flags[flag]
        return true
    end,
    GetState = function()
        local state = {}
        for flag, value in pairs(flags) do
            state[flag] = value
        end
        return state
    end,
}
namespace.Print = function(message)
    messages[#messages + 1] = message
end
namespace.UI.RefreshIfShown = function()
    refreshCount = refreshCount + 1
end

assert(loadfile("UI/ItemHotkeys.lua"))("ForeverBetterBags", namespace)

local button = { item = displayedItem }
namespace.UI.hoveredItemButton = button

assert(namespace.UI.ToggleHoveredItemFlag("locked"), "lock hotkey toggles the hovered item")
assert(flags.locked == true, "lock flag enabled")
assert(namespace.UI.ToggleHoveredItemFlag("locked"), "lock hotkey toggles off")
assert(flags.locked == false, "lock flag disabled")

assert(namespace.UI.ToggleHoveredItemFlag("trash"), "trash hotkey toggles the hovered item")
assert(flags.trash == true, "trash flag enabled")
assert(namespace.UI.ToggleHoveredItemFlag("toBank"), "bank hotkey toggles the hovered item")
assert(flags.toBank == true, "bank flag enabled")
assert(refreshCount == 4, "UI refreshes after successful flag changes")

local previousRefreshCount = refreshCount
assert(namespace.UI.ToggleHoveredItemFlag("invalid") == false, "unknown flags are rejected")
assert(refreshCount == previousRefreshCount, "invalid flags do not refresh the UI")

namespace.Storage.items = {}
assert(namespace.UI.ToggleHoveredItemFlag("trash") == false, "stale item locations are rejected")
assert(flags.trash == true, "stale item does not have its flag changed")

namespace.UI.hoveredItemButton = nil
assert(namespace.UI.ToggleHoveredItemFlag("locked") == false, "shortcuts require a hovered item")

print("Item-hotkey tests passed.")
