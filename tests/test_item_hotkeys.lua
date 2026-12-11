local namespace = {
    UI = {},
    Storage = {
        items = {},
    },
}
local currentState = 0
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
    FLAG_STATES = { locked = 1, toBank = 2, trash = 3 },
    STATE = { LOCKED = 1, TO_BANK = 2, TRASH = 3 },
    ToggleFlag = function(_, flag)
        local targetState = namespace.ItemManager.FLAG_STATES[flag]
        currentState = currentState == targetState and 0 or targetState
        return true
    end,
    GetState = function()
        return currentState
    end,
    GetStateInfo = function()
        return { value = currentState, label = "Test state", red = 1, green = 1, blue = 1 }
    end,
}
namespace.Print = function(message)
    messages[#messages + 1] = message
end
namespace.UI.RefreshIfShown = function()
    refreshCount = refreshCount + 1
end

local addonFrame = {}
local gridFrame = {
    GetParent = function()
        return addonFrame
    end,
}
local button = {
    item = displayedItem,
    slot = { slotIndex = displayedItem.slotIndex },
    GetParent = function()
        return gridFrame
    end,
}
local iconRegion = {
    GetParent = function()
        return button
    end,
}
local focusedRegion = iconRegion
local mouseOverButton = false
button.IsMouseOver = function()
    return mouseOverButton
end
addonFrame.itemButtons = { button }
namespace.UI.frame = addonFrame

local originalGetMouseFoci = _G.GetMouseFoci
_G.GetMouseFoci = function()
    return focusedRegion and { focusedRegion } or {}
end

assert(loadfile("UI/ItemHotkeys.lua"))("ForeverBetterBags", namespace)

-- The item tooltip shows the live key assignments, including secondary keys and unbound actions.
local originalGetBindingKey = _G.GetBindingKey
local originalGetBindingText = _G.GetBindingText
local bindingMap = {
    FBB_TOGGLE_ITEM_LOCK = { "CTRL-L", "ALT-L" },
    FBB_TOGGLE_ITEM_TRASH = {},
    FBB_TOGGLE_ITEM_BANK = { "CTRL-B" },
}
_G.GetBindingKey = function(command)
    local keys = bindingMap[command] or {}
    return keys[1], keys[2]
end
_G.GetBindingText = function(key)
    local labels = {
        ["CTRL-L"] = "Ctrl+L",
        ["ALT-L"] = "Alt+L",
        ["CTRL-B"] = "Ctrl+B",
    }
    return labels[key] or key
end

local tooltip = {
    lines = {},
    doubleLines = {},
    AddLine = function(self, text)
        self.lines[#self.lines + 1] = text
    end,
    AddDoubleLine = function(self, left, right)
        self.doubleLines[#self.doubleLines + 1] = { left, right }
    end,
}
namespace.UI.AddItemShortcutTooltipLines(tooltip)
assert(tooltip.lines[1] == "Better Bags shortcuts", "tooltip has a Better Bags shortcut heading")
assert(tooltip.doubleLines[1][1] == "Toggle Item Lock", "tooltip lists the lock shortcut")
assert(tooltip.doubleLines[1][2] == "Ctrl+L, Alt+L", "tooltip shows both assigned lock keys")
assert(tooltip.doubleLines[2][2] == "Unbound", "tooltip identifies unassigned shortcuts")
assert(tooltip.doubleLines[3][2] == "Ctrl+B", "tooltip displays the bank shortcut")
assert(tooltip.lines[2]:find("AddOns > Better Bags", 1, true), "tooltip explains where shortcuts are configured")
_G.GetBindingKey = originalGetBindingKey
_G.GetBindingText = originalGetBindingText

-- The focus can be a child region; the resolver must walk up to the item button.
assert(namespace.UI.ToggleHoveredItemFlag("locked"), "lock hotkey resolves the item from mouse focus")
assert(currentState == 1, "lock hotkey sets state 1")
assert(namespace.UI.ToggleHoveredItemFlag("locked"), "lock hotkey toggles off")
assert(currentState == 0, "lock hotkey returns to state 0")

assert(namespace.UI.ToggleHoveredItemFlag("trash"), "trash hotkey sets the focused item")
assert(currentState == 3, "trash hotkey sets state 3")
assert(namespace.UI.ToggleHoveredItemFlag("toBank"), "bank hotkey sets the focused item")
assert(currentState == 2, "bank hotkey replaces trash with state 2")
assert(refreshCount == 4, "UI refreshes after successful state changes")

-- The IsMouseOver fallback also works if the client returns an empty focus list.
focusedRegion = nil
mouseOverButton = true
assert(namespace.UI.ToggleHoveredItemFlag("trash"), "IsMouseOver fallback resolves the hovered item")
assert(currentState == 3, "fallback selects state 3")
assert(refreshCount == 5, "fallback refreshes the UI")

local previousRefreshCount = refreshCount
assert(namespace.UI.ToggleHoveredItemFlag("invalid") == false, "unknown flags are rejected")
assert(refreshCount == previousRefreshCount, "invalid flags do not refresh the UI")

-- A button can still be under the cursor after its original slot has changed.
focusedRegion = iconRegion
mouseOverButton = false
namespace.Storage.items = {}
assert(namespace.UI.ToggleHoveredItemFlag("trash") == false, "stale item locations are rejected")
assert(currentState == 3, "stale item does not have its state changed")

-- A stale OnEnter/OnLeave cache must not be used when the cursor is elsewhere.
namespace.UI.hoveredItemButton = button
focusedRegion = nil
mouseOverButton = false
assert(namespace.UI.ToggleHoveredItemFlag("locked") == false, "shortcuts require the cursor to be over an item")
assert(messages[#messages]:find("Hover an item in Forever Better Bags", 1, true), "missing-hover message is clear")

_G.GetMouseFoci = originalGetMouseFoci

print("Item-hotkey tests passed.")
