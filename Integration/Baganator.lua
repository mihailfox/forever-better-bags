local _, NS = ...

NS.BaganatorIntegration = NS.BaganatorIntegration or {}
local Integration = NS.BaganatorIntegration

local WIDGET_ID = "forever_better_bags_item_state"
local WIDGET_LABEL = "Forever Better Bags item state"

local itemIndex = {}

local function MakeLocationKey(kind, containerID, slotID)
    return tostring(kind) .. ":" .. tostring(containerID) .. ":" .. tostring(slotID)
end

local function RebuildItemIndex()
    wipe(itemIndex)
    for _, item in ipairs(NS.Storage.items or {}) do
        if item.containerIndex ~= nil and item.slotIndex ~= nil then
            itemIndex[MakeLocationKey("bag", item.containerIndex, item.slotIndex)] = item
        end

        if item.guildBankTab ~= nil and item.slotIndex ~= nil then
            itemIndex[MakeLocationKey("guild", item.guildBankTab, item.slotIndex)] = item
        end
    end
end

local function ReadFrameID(frame)
    if not frame or type(frame.GetID) ~= "function" then
        return nil
    end

    local ok, value = pcall(frame.GetID, frame)
    if not ok then
        return nil
    end
    return tonumber(value)
end

local function GetButtonLocation(button)
    if not button then
        return nil, nil
    end

    local bagID
    if type(button.GetBagID) == "function" then
        local ok, value = pcall(button.GetBagID, button)
        if ok then
            bagID = tonumber(value)
        end
    end

    if bagID == nil then
        local parent = type(button.GetParent) == "function" and button:GetParent() or nil
        bagID = ReadFrameID(parent)
    end

    local slotID
    if type(button.GetContainerSlotID) == "function" then
        local ok, value = pcall(button.GetContainerSlotID, button)
        if ok then
            slotID = tonumber(value)
        end
    end
    if slotID == nil and type(button.GetID) == "function" then
        local ok, value = pcall(button.GetID, button)
        if ok then
            slotID = tonumber(value)
        end
    end

    return bagID, slotID
end

local function GetItemAtButton(button, refreshIfMissing)
    local bagID, slotID = GetButtonLocation(button)
    if bagID == nil or slotID == nil then
        return nil
    end

    local item = itemIndex[MakeLocationKey("bag", bagID, slotID)]
        or itemIndex[MakeLocationKey("guild", bagID, slotID)]

    local displayedItemID = button and button.BGR and tonumber(button.BGR.itemID)
    if item and displayedItemID and item.itemID and displayedItemID ~= item.itemID then
        item = nil
    end

    if not item and refreshIfMissing and NS.Storage and NS.Storage.Refresh then
        NS.Storage.Refresh()
        RebuildItemIndex()
        item = itemIndex[MakeLocationKey("bag", bagID, slotID)]
            or itemIndex[MakeLocationKey("guild", bagID, slotID)]

        displayedItemID = button and button.BGR and tonumber(button.BGR.itemID)
        if item and displayedItemID and item.itemID and displayedItemID ~= item.itemID then
            item = nil
        end
    end

    return item
end

local function GetBindingLabel(command)
    local firstKey, secondKey
    if type(GetBindingKey) == "function" then
        firstKey, secondKey = GetBindingKey(command)
    end

    local function Format(key)
        if not key then
            return nil
        end
        if type(GetBindingText) == "function" then
            local ok, text = pcall(GetBindingText, key, "KEY_")
            if ok and text and text ~= "" then
                return text
            end
        end
        return tostring(key)
    end

    local firstText = Format(firstKey)
    local secondText = Format(secondKey)
    if firstText and secondText then
        return firstText .. ", " .. secondText
    end
    return firstText or secondText or "Unbound"
end

local function AddItemTooltip(button)
    local tooltip = GameTooltip
    if not tooltip or type(tooltip.AddLine) ~= "function" then
        return
    end

    local item = GetItemAtButton(button, true)
    if not item then
        return
    end

    if tooltip.fbbBetterBagsItemKey == item.key then
        return
    end

    local stateInfo = NS.ItemManager.GetStateInfo(item)
    tooltip:AddLine(
        string.format("Better Bags state %d: %s", stateInfo.value, stateInfo.label),
        stateInfo.red, stateInfo.green, stateInfo.blue
    )
    tooltip:AddLine("Better Bags shortcuts", 0.45, 0.75, 1)
    if type(tooltip.AddDoubleLine) == "function" then
        tooltip:AddDoubleLine(
            "Cycle Item State",
            GetBindingLabel("FBB_CYCLE_ITEM_STATE"),
            0.9, 0.9, 0.9,
            0.7, 0.85, 1
        )
        tooltip:AddDoubleLine(
            "Toggle Trash State",
            GetBindingLabel("FBB_TOGGLE_TRASH_STATE"),
            0.9, 0.9, 0.9,
            0.7, 0.85, 1
        )
    else
        tooltip:AddLine("Cycle Item State: " .. GetBindingLabel("FBB_CYCLE_ITEM_STATE"))
        tooltip:AddLine("Toggle Trash State: " .. GetBindingLabel("FBB_TOGGLE_TRASH_STATE"))
    end
    tooltip.fbbBetterBagsItemKey = item.key
    tooltip:Show()
end

local function IsLockedButton(button)
    local item = GetItemAtButton(button, false)
    return item and NS.ItemManager.IsLocked(item) or false
end

local function WrapNativeScript(button, scriptName, shouldBlock)
    if type(button.GetScript) ~= "function" or type(button.SetScript) ~= "function" then
        return
    end

    button.FBBOriginalScripts = button.FBBOriginalScripts or {}
    if button.FBBOriginalScripts[scriptName] ~= nil then
        return
    end

    local original = button:GetScript(scriptName)
    if type(original) ~= "function" then
        return
    end

    button.FBBOriginalScripts[scriptName] = original
    button:SetScript(scriptName, function(self, ...)
        if shouldBlock(self, ...) then
            NS.Print("Item is locked. Unlock it before moving, splitting or replacing it.")
            return
        end
        return original(self, ...)
    end)
end

local function HookItemButton(button)
    if not button or button.FBBBetterBagsHooked then
        return
    end

    button.FBBBetterBagsHooked = true

    if type(button.HookScript) == "function" then
        button:HookScript("OnEnter", function(self)
            Integration.hoveredButton = self
            if GameTooltip then
                GameTooltip.fbbBetterBagsItemKey = nil
            end
            AddItemTooltip(self)
        end)

        button:HookScript("OnLeave", function(self)
            if Integration.hoveredButton == self then
                Integration.hoveredButton = nil
            end
            if GameTooltip then
                GameTooltip.fbbBetterBagsItemKey = nil
            end
        end)
    end

    -- Baganator's live buttons inherit Blizzard's native item-button scripts.
    -- Wrap, rather than replace, those handlers so normal pickup and split
    -- behaviour remains unchanged for unlocked items.
    WrapNativeScript(button, "OnClick", function(self, mouseButton)
        return mouseButton == "LeftButton" and IsLockedButton(self)
    end)
    WrapNativeScript(button, "OnDragStart", function(self)
        return IsLockedButton(self)
    end)
    WrapNativeScript(button, "OnReceiveDrag", function(self)
        return IsLockedButton(self)
    end)
end

local function CreateStateWidget(button)
    local badge = CreateFrame("Frame", nil, button, "BackdropTemplate")
    badge:EnableMouse(false)
    badge:SetSize(15, 15)
    badge:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1)
    badge:SetFrameLevel(button:GetFrameLevel() + 8)
    badge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 5,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })

    badge.label = badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    badge.label:SetPoint("CENTER", badge, "CENTER", 0, 0)
    badge.label:SetTextColor(1, 1, 1, 1)
    badge.itemButton = button

    HookItemButton(button)
    return badge
end

local function UpdateStateWidget(badge, details)
    local settings = NS.db and NS.db.global and NS.db.global.settings
    if settings and settings.showManagementIndicators == false then
        return false
    end

    if not details or not details.itemID then
        return false
    end

    local item = GetItemAtButton(badge.itemButton, false)
    if not item then
        return false
    end

    local stateInfo = NS.ItemManager.GetStateInfo(item)
    badge.label:SetText(tostring(stateInfo.value))
    badge.label:SetTextColor(1, 1, 1, 1)
    badge:SetBackdropColor(stateInfo.red, stateInfo.green, stateInfo.blue, 0.96)
    badge:SetBackdropBorderColor(0.08, 0.09, 0.11, 0.95)
    return true
end

function Integration.RefreshButtons()
    RebuildItemIndex()
    if Baganator and Baganator.API and Baganator.API.RequestItemButtonsRefresh then
        Baganator.API.RequestItemButtonsRefresh()
    end
end

function Integration.GetItemAtButton(button)
    return GetItemAtButton(button, true)
end

function Integration.CycleHoveredItemState()
    local button = Integration.hoveredButton
    if not button and GameTooltip and type(GameTooltip.GetOwner) == "function" then
        button = GameTooltip:GetOwner()
    end

    local item = GetItemAtButton(button, true)
    if not item then
        NS.Print("Hover an item in Baganator's combined bag view before using this shortcut.")
        return false
    end

    if not NS.ItemManager.CycleState(item) then
        NS.Print("Could not update the item state.")
        return false
    end

    local stateInfo = NS.ItemManager.GetStateInfo(item)
    local itemLabel = item.itemLink or ("Item " .. tostring(item.itemID or "?"))
    NS.Print(string.format(
        "%s: state %d (%s).",
        itemLabel,
        stateInfo.value,
        stateInfo.label
    ))
    Integration.RefreshButtons()
    return true
end

function Integration.ToggleHoveredItemTrashState()
    local button = Integration.hoveredButton
    if not button and GameTooltip and type(GameTooltip.GetOwner) == "function" then
        button = GameTooltip:GetOwner()
    end

    local item = GetItemAtButton(button, true)
    if not item then
        NS.Print("Hover an item in Baganator's combined bag view before using this shortcut.")
        return false
    end

    if not NS.ItemManager.ToggleTrashState(item) then
        NS.Print("Could not update the item state.")
        return false
    end

    local stateInfo = NS.ItemManager.GetStateInfo(item)
    local itemLabel = item.itemLink or ("Item " .. tostring(item.itemID or "?"))
    NS.Print(string.format(
        "%s: state %d (%s).",
        itemLabel,
        stateInfo.value,
        stateInfo.label
    ))
    Integration.RefreshButtons()
    return true
end

local function CreateTransferMarkedButton()
    if Integration.transferButton then
        return Integration.transferButton
    end

    local frame = Baganator.ViewManagement
        and Baganator.ViewManagement.GetBackpackFrame
        and Baganator.ViewManagement.GetBackpackFrame()
    if not frame then
        return nil
    end

    local button = CreateFrame(
        "Button",
        "ForeverBetterBagsTransferMarkedButton",
        frame,
        "UIPanelButtonTemplate"
    )
    button:SetSize(116, 22)
    button:SetText("Transfer Marked")
    if frame.CloseButton then
        button:SetPoint("RIGHT", frame.CloseButton, "LEFT", -6, 0)
    else
        button:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -46, -8)
    end
    button:SetFrameLevel(frame:GetFrameLevel() + 8)
    button:SetScript("OnClick", function()
        if not NS.Transfer or type(NS.Transfer.TransferMarkedToBank) ~= "function" then
            NS.Print("The bank-transfer module is not available.")
            return
        end

        local success, result = NS.Transfer.TransferMarkedToBank()
        if not success then
            NS.Print(result or "Bank transfer could not be started.")
            return
        end

        result = type(result) == "table" and result or {}
        if result.message and (result.moved or 0) == 0 then
            NS.Print(result.message)
        else
            NS.Print(string.format(
                "Bank transfer complete: %d moved, %d skipped.",
                tonumber(result.moved) or 0,
                tonumber(result.skipped) or 0
            ))
        end

        if NS.Storage and NS.Storage.Refresh then
            NS.Storage.Refresh()
        end
        Integration.RefreshButtons()
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Transfer Marked Items")
        GameTooltip:AddLine(
            "Moves state-2 items from character bags into compatible character-bank stacks and empty slots. Open your personal bank first.",
            0.75, 0.82, 0.9, true
        )
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    button:Show()

    Integration.transferButton = button
    return button
end

function Integration.Initialize()
    if Integration.initialized then
        return true
    end

    if not Baganator or not Baganator.API or type(Baganator.API.RegisterCornerWidget) ~= "function" then
        NS.Print("Baganator is required for the combined inventory UI. Install and enable Baganator.")
        return false
    end

    -- Keep the Bag UI as one combined inventory without category grouping.
    local viewTypeOption = Baganator.Config and Baganator.Config.Options
        and Baganator.Config.Options.VIEW_TYPE
    if viewTypeOption and Baganator.Config.Get and Baganator.Config.Set then
        local currentViewType = Baganator.Config.Get(viewTypeOption)
        if currentViewType ~= "single" then
            Baganator.Config.Set(viewTypeOption, "single")
        end
    end

    Baganator.API.RegisterCornerWidget(
        WIDGET_LABEL,
        WIDGET_ID,
        UpdateStateWidget,
        CreateStateWidget,
        { corner = "top_right", priority = 1 }
    )

    Integration.initialized = true
    CreateTransferMarkedButton()
    if NS.Storage and NS.Storage.Refresh then
        NS.Storage.Refresh()
    end
    Integration.RefreshButtons()
    NS.Print("Baganator Single View integration loaded. Item states and shortcuts are attached to the combined bags.")
    return true
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, _, loadedAddon)
    if loadedAddon == NS.ADDON_NAME then
        Integration.Initialize()
    end
end)
