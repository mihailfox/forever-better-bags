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
    STATE = { NONE = 0, LOCKED = 1, TO_BANK = 2, TRASH = 3 },
    CycleState = function()
        if currentState == 0 then
            currentState = 1
        elseif currentState == 1 then
            currentState = 2
        else
            currentState = 0
        end
        return true
    end,
    ToggleTrashState = function()
        currentState = currentState == 3 and 0 or 3
        return true
    end,
    GetState = function()
        return currentState
    end,
    GetStateInfo = function()
        local labels = {
            [0] = "No change",
            [1] = "Locked",
            [2] = "Marked for transfer",
            [3] = "Marked as trash / deletion candidate",
        }
        return {
            value = currentState,
            label = labels[currentState],
            red = 1, green = 1, blue = 1,
        }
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
local cursorX, cursorY = 50, 50
button.IsMouseOver = function()
    return mouseOverButton
end
button.IsShown = function()
    return true
end
button.GetLeft = function() return 10 end
button.GetRight = function() return 90 end
button.GetBottom = function() return 10 end
button.GetTop = function() return 90 end
button.GetEffectiveScale = function() return 1 end

local originalGetCursorPosition = _G.GetCursorPosition
_G.GetCursorPosition = function()
    return cursorX, cursorY
end
addonFrame.itemButtons = { button }
namespace.UI.frame = addonFrame

local originalGetMouseFocus = _G.GetMouseFocus
local originalGetMouseFoci = _G.GetMouseFoci
_G.GetMouseFocus = function()
    return focusedRegion
end
_G.GetMouseFoci = nil

assert(loadfile("UI/ItemHotkeys.lua"))("ForeverBetterBags", namespace)

-- Tooltips list exactly the two live shortcut assignments.
local originalGetBindingKey = _G.GetBindingKey
local originalGetBindingText = _G.GetBindingText
local bindingMap = {
    FBB_CYCLE_ITEM_STATE = { "CTRL-I", "ALT-I" },
    FBB_TOGGLE_TRASH_STATE = { "CTRL-T" },
}
_G.GetBindingKey = function(command)
    local keys = bindingMap[command] or {}
    return keys[1], keys[2]
end
_G.GetBindingText = function(key)
    local labels = {
        ["CTRL-I"] = "Ctrl+I",
        ["ALT-I"] = "Alt+I",
        ["CTRL-T"] = "Ctrl+T",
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
assert(#tooltip.doubleLines == 2, "tooltip lists exactly two shortcuts")
assert(tooltip.doubleLines[1][1] == "Cycle Item State", "tooltip lists the cycle shortcut")
assert(tooltip.doubleLines[1][2] == "Ctrl+I, Alt+I", "tooltip shows both cycle key assignments")
assert(tooltip.doubleLines[2][1] == "Toggle Trash State", "tooltip lists the Trash shortcut")
assert(tooltip.doubleLines[2][2] == "Ctrl+T", "tooltip shows the Trash key assignment")
assert(tooltip.lines[2]:find("AddOns > Better Bags", 1, true), "tooltip explains where shortcuts are configured")
-- ShowItemTooltip builds the item tooltip and appends shortcut rows itself.
local liveTooltip = {
    lines = {},
    doubleLines = {},
    handlers = {},
    SetOwner = function(self, owner)
        self.owner = owner
    end,
    SetHyperlink = function(self, link)
        self:ClearLines()
        self.link = link
        if self.handlers.OnTooltipSetItem then
            self.handlers.OnTooltipSetItem(self)
        end
    end,
    ClearLines = function(self)
        self.lines = {}
        self.doubleLines = {}
        self.fbbBetterBagsItem = nil
    end,
    AddLine = function(self, text)
        self.lines[#self.lines + 1] = text
    end,
    AddDoubleLine = function(self, left, right)
        self.doubleLines[#self.doubleLines + 1] = { left, right }
    end,
    HookScript = function(self, scriptName, callback)
        self.handlers[scriptName] = callback
    end,
    Show = function(self)
        self.shown = true
    end,
    Hide = function(self)
        self.shown = false
    end,
}
local originalGameTooltip = _G.GameTooltip
_G.GameTooltip = liveTooltip
_G.GetBindingKey = function(command)
    local keys = bindingMap[command] or {}
    return keys[1], keys[2]
end
_G.GetBindingText = function(key)
    local labels = {
        ["CTRL-I"] = "Ctrl+I",
        ["ALT-I"] = "Alt+I",
        ["CTRL-T"] = "Ctrl+T",
    }
    return labels[key] or key
end
namespace.UI.ShowItemTooltip(button)
assert(liveTooltip.owner == button, "item tooltip is anchored to the item button")
assert(liveTooltip.link == item.itemLink, "item hyperlink is shown")
assert(liveTooltip.shown, "item tooltip is displayed")
assert(liveTooltip.lines[1] == "State 0: No change", "live tooltip shows item state")
assert(liveTooltip.lines[2] == "Better Bags shortcuts", "live tooltip shows shortcut heading")
assert(#liveTooltip.doubleLines == 2, "live tooltip shows both shortcuts")
_G.GetBindingKey = originalGetBindingKey
_G.GetBindingText = originalGetBindingText
_G.GameTooltip = originalGameTooltip

_G.GetBindingKey = originalGetBindingKey
_G.GetBindingText = originalGetBindingText

-- The item tooltip hook appends shortcuts after Blizzard's item-tooltip population.
local hookedTooltip = {
    lines = {},
    doubleLines = {},
    handlers = {},
    AddLine = function(self, text)
        self.lines[#self.lines + 1] = text
    end,
    AddDoubleLine = function(self, left, right)
        self.doubleLines[#self.doubleLines + 1] = { left, right }
    end,
    HookScript = function(self, scriptName, callback)
        self.handlers[scriptName] = callback
    end,
}
namespace.UI.hoveredItemButton = button
namespace.UI.HookItemTooltip(hookedTooltip)
assert(type(hookedTooltip.handlers.OnTooltipSetItem) == "function", "item tooltip hook is installed")
hookedTooltip.handlers.OnTooltipSetItem(hookedTooltip)
assert(hookedTooltip.lines[1] == "State 0: No change", "tooltip hook adds current item state")
assert(hookedTooltip.lines[2] == "Better Bags shortcuts", "tooltip hook adds shortcut heading")
assert(#hookedTooltip.doubleLines == 2, "tooltip hook adds both shortcut rows")
namespace.UI.AddHoveredItemTooltipLines(hookedTooltip, button)
assert(#hookedTooltip.doubleLines == 2, "direct and delayed tooltip paths do not duplicate shortcut rows")
namespace.UI.hoveredItemButton = nil
namespace.UI.ResetItemTooltip(hookedTooltip)

-- Forever 1.60.1 uses TooltipDataProcessor rather than OnTooltipSetItem.
local originalProcessor = _G.TooltipDataProcessor
local originalEnum = _G.Enum
local originalGlobalTooltip = _G.GameTooltip
local postCall
local registeredType
_G.TooltipDataProcessor = {
    AddTooltipPostCall = function(dataType, callback)
        registeredType = dataType
        postCall = callback
    end,
}
_G.Enum = { TooltipDataType = { Item = 0 } }
local modernTooltip = {
    lines = {},
    doubleLines = {},
    handlers = {},
    AddLine = function(self, text)
        self.lines[#self.lines + 1] = text
    end,
    AddDoubleLine = function(self, left, right)
        self.doubleLines[#self.doubleLines + 1] = { left, right }
    end,
    HookScript = function(self, scriptName, callback)
        self.handlers[scriptName] = callback
    end,
}
_G.GameTooltip = modernTooltip
namespace.UI.tooltipPostCallHooked = nil
namespace.UI.hoveredItemButton = button
namespace.UI.HookItemTooltip(modernTooltip)
assert(registeredType == 0, "modern tooltip hook registers the Item data type")
assert(type(postCall) == "function", "modern tooltip post-call is registered")
postCall(modernTooltip, { id = 1234 })
assert(modernTooltip.lines[1] == "State 0: No change", "modern tooltip callback adds item state")
assert(modernTooltip.lines[2] == "Better Bags shortcuts", "modern tooltip callback adds shortcuts")
assert(#modernTooltip.doubleLines == 2, "modern tooltip callback adds both shortcuts")
postCall(modernTooltip, { id = 9999 })
assert(#modernTooltip.doubleLines == 2, "modern callback ignores a different item ID")
_G.GameTooltip = originalGlobalTooltip
_G.TooltipDataProcessor = originalProcessor
_G.Enum = originalEnum
namespace.UI.tooltipPostCallHooked = nil
namespace.UI.hoveredItemButton = nil

-- The OnEnter cache is preferred while the cursor is over the custom inventory item.
namespace.UI.hoveredItemButton = button
assert(namespace.UI.CycleHoveredItemState(), "cycle shortcut resolves the cached hovered item")
assert(currentState == 1, "cycle hotkey moves state 0 to 1")
assert(namespace.UI.CycleHoveredItemState(), "cycle shortcut can be repeated")
assert(currentState == 2, "cycle hotkey moves state 1 to 2")
assert(namespace.UI.CycleHoveredItemState(), "cycle shortcut can complete its cycle")
assert(currentState == 0, "cycle hotkey moves state 2 to 0")

-- Legacy GetMouseFocus() is supported by the Forever 1.60.1 client.
namespace.UI.hoveredItemButton = nil
focusedRegion = iconRegion
currentState = 3
assert(namespace.UI.CycleHoveredItemState(), "cycle shortcut resolves the item through GetMouseFocus")
assert(currentState == 0, "cycling from Trash returns to state 0")

assert(namespace.UI.ToggleHoveredItemTrashState(), "Trash shortcut resolves item from mouse focus")
assert(currentState == 3, "Trash hotkey sets state 3")
assert(namespace.UI.ToggleHoveredItemTrashState(), "Trash shortcut toggles off")
assert(currentState == 0, "Trash hotkey returns to state 0")
assert(refreshCount == 6, "UI refreshes after successful state changes")

-- The IsMouseOver fallback also works if the client returns an empty focus list.
namespace.UI.hoveredItemButton = nil
focusedRegion = nil
mouseOverButton = true
assert(namespace.UI.CycleHoveredItemState(), "IsMouseOver fallback resolves the hovered item")
assert(currentState == 1, "fallback cycles from state 0 to state 1")
assert(refreshCount == 7, "fallback refreshes the UI")

local previousRefreshCount = refreshCount
focusedRegion = nil
mouseOverButton = false
namespace.UI.hoveredItemButton = nil
namespace.Storage.items = {}
-- The already-rendered item carries its persistent item key; no rescan is needed
-- between mouse focus resolution and the state change.
assert(namespace.UI.CycleHoveredItemState(), "cursor geometry resolves item without focus APIs")
assert(currentState == 2, "geometry-resolved item changes to state 2")
assert(refreshCount == previousRefreshCount + 1, "geometry fallback refreshes the UI")

-- The active hover tracker must also render the tooltip when OnEnter never fires.
_G.GameTooltip = liveTooltip
cursorX, cursorY = 50, 50
namespace.UI.hoveredItemButton = nil
namespace.UI.UpdateHoveredItemButton()
assert(namespace.UI.hoveredItemButton == button, "cursor geometry tracks the hovered item button")
assert(liveTooltip.shown, "active hover tracker displays the item tooltip")
assert(liveTooltip.lines[1] == "State 2: Marked for transfer", "active tooltip displays current state")
assert(#liveTooltip.doubleLines == 2, "active tooltip displays both shortcuts")

-- Moving outside every item must clear the hover target and hide its tooltip.
cursorX, cursorY = 150, 150
namespace.UI.UpdateHoveredItemButton()
assert(namespace.UI.hoveredItemButton == nil, "pointer outside the item clears hovered target")
assert(not liveTooltip.shown, "leaving the item hides the tooltip")
_G.GameTooltip = originalGameTooltip

local noHoverRefreshCount = refreshCount
assert(namespace.UI.CycleHoveredItemState() == false, "shortcuts require the cursor to be over an item")
assert(messages[#messages]:find("Hover an item in Forever Better Bags", 1, true), "missing-hover message is clear")
assert(refreshCount == noHoverRefreshCount, "invalid target does not refresh the UI")

_G.GetMouseFocus = originalGetMouseFocus
_G.GetMouseFoci = originalGetMouseFoci
_G.GetCursorPosition = originalGetCursorPosition

print("Item-hotkey tests passed.")
