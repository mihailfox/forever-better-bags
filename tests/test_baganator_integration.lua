local state = 0
local messages = {}
local refreshRequests = 0
local storageRefreshes = 0
local badgeFont
local widgetRegistration

local function NewFrame()
    local frame = {
        scripts = {},
        hooks = {},
        lines = {},
        doubleLines = {},
    }
    function frame:RegisterEvent(event)
        self.registeredEvent = event
    end
    function frame:SetScript(name, callback)
        self.scripts[name] = callback
    end
    function frame:HookScript(name, callback)
        self.hooks[name] = callback
    end
    function frame:EnableMouse(value) self.mouseEnabled = value end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:SetText(value) self.text = value end
    function frame:Show() self.shown = true end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:SetFrameLevel(level) self.frameLevel = level end
    function frame:GetFrameLevel() return self.frameLevel or 1 end
    function frame:SetBackdrop(value) self.backdrop = value end
    function frame:SetBackdropColor(...) self.backdropColor = { ... } end
    function frame:SetBackdropBorderColor(...) self.borderColor = { ... } end
    function frame.CreateFontString()
        badgeFont = {
            SetPoint = function(fontString, ...) fontString.point = { ... } end,
            SetText = function(fontString, value) fontString.text = value end,
            SetTextColor = function(fontString, ...) fontString.color = { ... } end,
        }
        return badgeFont
    end
    return frame
end

local originalCreateFrame = _G.CreateFrame
local originalBaganator = _G.Baganator
local originalGameTooltip = _G.GameTooltip
local originalGetBindingKey = _G.GetBindingKey
local originalGetBindingText = _G.GetBindingText
local originalWipe = _G.wipe

_G.CreateFrame = function()
    return NewFrame()
end
_G.wipe = function(target)
    for key in pairs(target) do
        target[key] = nil
    end
end
_G.GetBindingKey = function(command)
    if command == "FBB_CYCLE_ITEM_STATE" then
        return "CTRL-I", "ALT-I"
    elseif command == "FBB_TOGGLE_TRASH_STATE" then
        return "CTRL-T"
    end
end
_G.GetBindingText = function(key)
    local labels = {
        ["CTRL-I"] = "Ctrl+I",
        ["ALT-I"] = "Alt+I",
        ["CTRL-T"] = "Ctrl+T",
    }
    return labels[key] or key
end

_G.GameTooltip = {
    lines = {},
    doubleLines = {},
    AddLine = function(self, line)
        self.lines[#self.lines + 1] = line
    end,
    AddDoubleLine = function(self, left, right)
        self.doubleLines[#self.doubleLines + 1] = { left, right }
    end,
    Show = function(self)
        self.shown = true
    end,
    GetOwner = function(self)
        return self.owner
    end,
}

local bagView = NewFrame()
bagView.CloseButton = NewFrame()

_G.Baganator = {
    ViewManagement = {
        GetBackpackFrame = function()
            return bagView
        end,
    },
    Config = {
        Options = { VIEW_TYPE = "view_type" },
        value = "category",
        Get = function()
            return _G.Baganator.Config.value
        end,
        Set = function(_, value)
            _G.Baganator.Config.value = value
        end,
    },
    API = {
        RegisterCornerWidget = function(label, id, update, initialize, position)
            widgetRegistration = {
                label = label,
                id = id,
                update = update,
                initialize = initialize,
                position = position,
            }
        end,
        RequestItemButtonsRefresh = function()
            refreshRequests = refreshRequests + 1
        end,
    },
}

local bagParent = {
    GetID = function()
        return 0
    end,
}
local itemButton = {
    BGR = { itemID = 1001, itemLink = "|Hitem:1001|h[Test Item]|h" },
    GetParent = function()
        return bagParent
    end,
    GetID = function()
        return 3
    end,
    GetFrameLevel = function()
        return 10
    end,
    HookScript = function(self, name, callback)
        self.hooks = self.hooks or {}
        self.hooks[name] = callback
    end,
    GetScript = function(self, name)
        return self.scripts and self.scripts[name]
    end,
    SetScript = function(self, name, callback)
        self.scripts = self.scripts or {}
        self.scripts[name] = callback
    end,
}
local originalClicks, originalDrags, originalDrops = 0, 0, 0
itemButton.scripts = {
    OnClick = function(_, mouseButton)
        if mouseButton == "LeftButton" then originalClicks = originalClicks + 1 end
    end,
    OnDragStart = function()
        originalDrags = originalDrags + 1
    end,
    OnReceiveDrag = function()
        originalDrops = originalDrops + 1
    end,
}

local item = {
    key = "bag:0:3:item:1001",
    containerIndex = 0,
    containerID = "backpack",
    slotIndex = 3,
    itemID = 1001,
    itemLink = "|Hitem:1001|h[Test Item]|h",
    state = 0,
}

local namespace = {
    ADDON_NAME = "ForeverBetterBags",
    db = { global = { settings = { showManagementIndicators = true } } },
    Print = function(message)
        messages[#messages + 1] = message
    end,
    Storage = {
        items = { item },
        Refresh = function()
            storageRefreshes = storageRefreshes + 1
        end,
    },
    Transfer = {
        TransferMarkedToBank = function()
            return true, { moved = 2, skipped = 1 }
        end,
    },
    ItemManager = {
        GetStateInfo = function(target)
            local value = type(target) == "table" and state or target
            local labels = {
                [0] = "No change",
                [1] = "Locked",
                [2] = "Marked for transfer",
                [3] = "Marked as trash / deletion candidate",
            }
            return {
                value = value,
                label = labels[value],
                red = value == 0 and 0.38 or (value == 1 and 0.92 or 0.25),
                green = value == 2 and 0.65 or 0.42,
                blue = value == 2 and 0.95 or 0.48,
            }
        end,
        IsLocked = function()
            return state == 1
        end,
        CycleState = function(target)
            state = state == 0 and 1 or (state == 1 and 2 or 0)
            target.state = state
            return true
        end,
        ToggleTrashState = function(target)
            state = state == 3 and 0 or 3
            target.state = state
            return true
        end,
    },
}

assert(loadfile("Integration/Baganator.lua"))("ForeverBetterBags", namespace)
assert(namespace.BaganatorIntegration.Initialize(), "Baganator integration initializes")
assert(widgetRegistration ~= nil, "state badge widget is registered")
assert(widgetRegistration.id == "forever_better_bags_item_state", "widget has stable ID")
assert(widgetRegistration.position.corner == "top_right", "badge uses the top-right item corner")
assert(_G.Baganator.Config.value == "single", "Baganator is switched to Single View")
assert(storageRefreshes == 1, "integration performs one initial storage scan")

assert(namespace.BaganatorIntegration.transferButton ~= nil, "Transfer Marked button is attached to Baganator's backpack view")
assert(namespace.BaganatorIntegration.transferButton.text == "Transfer Marked", "transfer button retains its label")
assert(namespace.BaganatorIntegration.transferButton.shown, "transfer button is shown in Baganator's view")
namespace.BaganatorIntegration.transferButton.scripts.OnClick(namespace.BaganatorIntegration.transferButton)
assert(messages[#messages]:find("2 moved, 1 skipped", 1, true), "transfer button reports the transfer result")

local badge = widgetRegistration.initialize(itemButton)
assert(badge ~= nil, "badge frame is created")
assert(itemButton.hooks.OnEnter ~= nil, "native item button receives an OnEnter hook")
assert(itemButton.hooks.OnLeave ~= nil, "native item button receives an OnLeave hook")

assert(widgetRegistration.update(badge, { itemID = 1001 }), "badge displays the item state")
assert(badgeFont.text == "0", "neutral state badge displays zero")
assert(badge.backdropColor[1] == 0.38, "neutral badge uses the state colour")

-- The native item tooltip is kept intact; Better Bags appends state and key data.
_G.GameTooltip.lines = { "Native item tooltip" }
_G.GameTooltip.doubleLines = {}
_G.GameTooltip.owner = itemButton
itemButton.hooks.OnEnter(itemButton)
assert(_G.GameTooltip.lines[1] == "Native item tooltip", "native tooltip remains intact")
assert(_G.GameTooltip.lines[2] == "Better Bags state 0: No change", "state is appended to the native tooltip")
assert(_G.GameTooltip.lines[3] == "Better Bags shortcuts", "shortcut heading is appended")
assert(_G.GameTooltip.doubleLines[1][2] == "Ctrl+I, Alt+I", "cycle shortcut keys are displayed")
assert(_G.GameTooltip.doubleLines[2][2] == "Ctrl+T", "trash shortcut key is displayed")

-- Shortcuts resolve the hovered Baganator button's real bag and slot IDs.
namespace.BaganatorIntegration.hoveredButton = itemButton
assert(namespace.BaganatorIntegration.CycleHoveredItemState(), "cycle shortcut changes item state")
assert(state == 1, "state cycles from neutral to locked")
assert(refreshRequests >= 2, "state changes request a Baganator item-button refresh")

-- Lock protection wraps, but does not discard, Blizzard's original item scripts.
itemButton.scripts.OnClick(itemButton, "LeftButton")
itemButton.scripts.OnDragStart(itemButton)
itemButton.scripts.OnReceiveDrag(itemButton)
assert(originalClicks == 0, "locked item cannot be picked up or split")
assert(originalDrags == 0, "locked item cannot be dragged")
assert(originalDrops == 0, "locked item cannot receive a drop")
assert(messages[#messages]:find("Item is locked", 1, true), "lock action explains why movement was blocked")

state = 0
itemButton.scripts.OnClick(itemButton, "LeftButton")
assert(originalClicks == 1, "unlocked item retains the native click handler")
itemButton.scripts.OnDragStart(itemButton)
assert(originalDrags == 1, "unlocked item retains the native drag handler")

assert(namespace.BaganatorIntegration.ToggleHoveredItemTrashState(), "Trash shortcut changes item state")
assert(state == 3, "Trash shortcut sets state 3")
assert(widgetRegistration.update(badge, { itemID = 1001 }), "badge updates after the state changes")
assert(badgeFont.text == "3", "badge displays the Trash state")

namespace.db.global.settings.showManagementIndicators = false
assert(not widgetRegistration.update(badge, { itemID = 1001 }), "indicator option hides the state badge")

_G.CreateFrame = originalCreateFrame
_G.Baganator = originalBaganator
_G.GameTooltip = originalGameTooltip
_G.GetBindingKey = originalGetBindingKey
_G.GetBindingText = originalGetBindingText
_G.wipe = originalWipe

print("Baganator integration tests passed.")
