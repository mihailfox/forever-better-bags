local _, NS = ...

NS.UI = NS.UI or {}

local ITEM_SHORTCUTS = {
    { command = "FBB_CYCLE_ITEM_STATE", label = "Cycle Item State" },
    { command = "FBB_TOGGLE_TRASH_STATE", label = "Toggle Trash State" },
}

local function FindItemButtonFromRegion(region)
    local current = region

    -- Mouse-focus results can include a texture or child frame. Walk upward and
    -- stop as soon as the custom inventory item button is found; do not assume
    -- the client's returned region hierarchy terminates at the top-level frame.
    while current do
        if current.item and current.slot then
            return current
        end

        local ok, parent = pcall(function()
            return current:GetParent()
        end)
        if not ok or not parent or parent == current then
            break
        end
        current = parent
    end

    return nil
end

local function IsCursorOverButton(button)
    if not button then
        return false
    end

    if type(MouseIsOver) == "function" then
        local ok, isOver = pcall(MouseIsOver, button)
        if ok and isOver then
            return true
        end
    end

    if type(button.IsMouseOver) == "function" then
        local ok, isOver = pcall(button.IsMouseOver, button)
        if ok and isOver then
            return true
        end
    end

    -- Geometry fallback. GetCursorPosition() is screen-relative and must be
    -- converted to the button's effective scale before comparing frame bounds.
    if type(GetCursorPosition) == "function"
        and type(button.GetLeft) == "function"
        and type(button.GetRight) == "function"
        and type(button.GetTop) == "function"
        and type(button.GetBottom) == "function"
        and type(button.GetEffectiveScale) == "function"
    then
        local ok, cursorX, cursorY = pcall(GetCursorPosition)
        if ok and cursorX and cursorY then
            local scaleOk, scale = pcall(button.GetEffectiveScale, button)
            local leftOk, left = pcall(button.GetLeft, button)
            local rightOk, right = pcall(button.GetRight, button)
            local topOk, top = pcall(button.GetTop, button)
            local bottomOk, bottom = pcall(button.GetBottom, button)

            if scaleOk and scale and scale > 0
                and leftOk and rightOk and topOk and bottomOk
                and left and right and top and bottom
            then
                cursorX, cursorY = cursorX / scale, cursorY / scale
                return cursorX >= left and cursorX <= right
                    and cursorY >= bottom and cursorY <= top
            end
        end
    end

    return false
end

local function GetHoveredItemButton()
    local frame = NS.UI.frame
    if not frame then
        return nil
    end
    if type(frame.IsShown) == "function" then
        local ok, isShown = pcall(frame.IsShown, frame)
        if ok and not isShown then
            return nil
        end
    end

    local hoveredButton = NS.UI.hoveredItemButton
    if hoveredButton and hoveredButton.item and hoveredButton.slot
        and IsCursorOverButton(hoveredButton)
    then
        return hoveredButton
    end

    -- Focus APIs are useful when the client reports them, but are not the only
    -- supported route. MouseIsOver and geometry below handle empty focus lists.
    if type(GetMouseFocus) == "function" then
        local ok, focusRegion = pcall(GetMouseFocus)
        if ok and focusRegion then
            local button = FindItemButtonFromRegion(focusRegion)
            if button and button.item and button.slot then
                return button
            end
        end
    end

    if type(GetMouseFoci) == "function" then
        local ok, focusRegions = pcall(GetMouseFoci)
        if ok and type(focusRegions) == "table" then
            for _, region in ipairs(focusRegions) do
                local button = FindItemButtonFromRegion(region)
                if button and button.item and button.slot then
                    return button
                end
            end
        end
    end

    for _, button in ipairs(frame.itemButtons or {}) do
        if button and button.item and button.slot then
            local shown = true
            if type(button.IsShown) == "function" then
                local ok, isShown = pcall(button.IsShown, button)
                shown = ok and isShown
            end
            if shown and IsCursorOverButton(button) then
                return button
            end
        end
    end

    return nil
end

local function FormatBindingKey(key)
    if type(GetBindingText) == "function" then
        local ok, displayText = pcall(GetBindingText, key, "KEY_")
        if ok and type(displayText) == "string" and displayText ~= "" then
            return displayText
        end
    end
    return tostring(key)
end

function NS.UI.AddItemShortcutTooltipLines(tooltip)
    if not tooltip or type(tooltip.AddLine) ~= "function" then
        return
    end

    tooltip:AddLine("Better Bags shortcuts", 0.45, 0.75, 1)

    for _, shortcut in ipairs(ITEM_SHORTCUTS) do
        local firstKey, secondKey
        if type(GetBindingKey) == "function" then
            firstKey, secondKey = GetBindingKey(shortcut.command)
        end

        local bindingText
        if firstKey and secondKey then
            bindingText = FormatBindingKey(firstKey) .. ", " .. FormatBindingKey(secondKey)
        elseif firstKey then
            bindingText = FormatBindingKey(firstKey)
        elseif secondKey then
            bindingText = FormatBindingKey(secondKey)
        else
            bindingText = "Unbound"
        end

        if type(tooltip.AddDoubleLine) == "function" then
            tooltip:AddDoubleLine(
                shortcut.label,
                bindingText,
                0.9, 0.9, 0.9,
                0.7, 0.85, 1
            )
        else
            tooltip:AddLine(shortcut.label .. ": " .. bindingText, 0.9, 0.9, 0.9)
        end
    end

    tooltip:AddLine("Change keys: Options > Key Bindings > AddOns > Better Bags", 0.65, 0.65, 0.65, true)
end

-- Forever 1.60.1 uses the modern TooltipDataProcessor pipeline.
-- OnTooltipSetItem belongs to the old Classic UI and is not supported here.
function NS.UI.HookItemTooltip(tooltip)
    if not tooltip then
        return
    end

    if not NS.UI.tooltipPostCallHooked
        and TooltipDataProcessor
        and type(TooltipDataProcessor.AddTooltipPostCall) == "function"
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    then
        local callback = function(tooltipFrame, data)
            if tooltipFrame ~= GameTooltip then
                return
            end

            local button = NS.UI.hoveredItemButton
            local item = button and button.item
            if not item or not IsCursorOverButton(button) then
                return
            end

            local tooltipItemID = data and tonumber(data.id)
            local hoveredItemID = tonumber(item.itemID)
            if tooltipItemID and hoveredItemID and tooltipItemID ~= hoveredItemID then
                return
            end

            NS.UI.AddHoveredItemTooltipLines(tooltipFrame, button)
        end

        local ok = pcall(
            TooltipDataProcessor.AddTooltipPostCall,
            Enum.TooltipDataType.Item,
            callback
        )
        if ok then
            NS.UI.tooltipPostCallHooked = true
        end
    elseif not NS.UI.tooltipPostCallHooked
        and (not TooltipDataProcessor or not TooltipDataProcessor.AddTooltipPostCall)
        and type(tooltip.HookScript) == "function"
    then
        -- Compatibility fallback for genuinely Classic clients only.
        local ok = pcall(tooltip.HookScript, tooltip, "OnTooltipSetItem", function(self)
            local button = NS.UI.hoveredItemButton
            if button and button.item then
                NS.UI.AddHoveredItemTooltipLines(self, button)
            end
        end)
        if ok then
            NS.UI.tooltipPostCallHooked = true
        end
    end

    if not tooltip.fbbBetterBagsClearedHooked and type(tooltip.HookScript) == "function" then
        local ok = pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", function(self)
            self.fbbBetterBagsItem = nil
        end)
        if ok then
            tooltip.fbbBetterBagsClearedHooked = true
        end
    end
end

function NS.UI.ResetItemTooltip(tooltip)
    if tooltip then
        tooltip.fbbBetterBagsItem = nil
    end
end

function NS.UI.ShowItemTooltip(button)
    local tooltip = GameTooltip
    local item = button and button.item
    if not tooltip or not item then
        return
    end

    NS.UI.hoveredItemButton = button
    NS.UI.HookItemTooltip(tooltip)
    NS.UI.ResetItemTooltip(tooltip)
    tooltip:SetOwner(button, "ANCHOR_RIGHT")

    if item.itemLink then
        tooltip:SetHyperlink(item.itemLink)
    else
        tooltip:ClearLines()
        tooltip:AddLine(item.name or ("Item " .. tostring(item.itemID or "?")))
    end

    NS.UI.AddHoveredItemTooltipLines(tooltip, button)
    tooltip:Show()
end

function NS.UI.UpdateHoveredItemButton()
    local frame = NS.UI.frame
    if not frame then
        return
    end

    local button = GetHoveredItemButton()
    if button and button.item then
        if NS.UI.hoveredItemButton ~= button
            or (GameTooltip and GameTooltip.fbbBetterBagsItem ~= button.item)
        then
            NS.UI.ShowItemTooltip(button)
        end
        return
    end

    if NS.UI.hoveredItemButton then
        NS.UI.hoveredItemButton = nil
        if GameTooltip then
            NS.UI.ResetItemTooltip(GameTooltip)
            GameTooltip:Hide()
        end
    end
end

function NS.UI.AddHoveredItemTooltipLines(tooltip, button)
    if not tooltip or type(tooltip.AddLine) ~= "function" then
        return
    end

    button = button or NS.UI.hoveredItemButton
    local item = button and button.item
    if not item or tooltip.fbbBetterBagsItem == item then
        return
    end

    tooltip.fbbBetterBagsItem = item
    local stateInfo = NS.ItemManager.GetStateInfo(item)
    tooltip:AddLine(
        string.format("State %d: %s", stateInfo.value, stateInfo.label),
        stateInfo.red, stateInfo.green, stateInfo.blue
    )
    NS.UI.AddItemShortcutTooltipLines(tooltip)
end

local function GetCurrentHoveredItem(button)
    -- The rendered item already contains the persistent storage key. Refreshing
    -- storage here can rebuild the snapshot while the cursor is over the old
    -- button, invalidating the very item we are trying to act on.
    return button and button.item or nil
end

local function ApplyHoveredItemAction(action)
    local button = GetHoveredItemButton()
    if not button or not button.item then
        NS.Print("Hover an item in Forever Better Bags before using this shortcut.")
        return false
    end

    local item = GetCurrentHoveredItem(button)
    if not item then
        NS.Print("The item under the cursor changed. Move the cursor over it and try again.")
        return false
    end

    if not action(item) then
        NS.Print("Could not update the item state.")
        return false
    end

    local stateInfo = NS.ItemManager.GetStateInfo(item)
    local itemName = item.itemLink or ("Item " .. tostring(item.itemID or "?"))
    NS.Print(string.format(
        "%s: state %d (%s).",
        itemName,
        stateInfo.value,
        stateInfo.label
    ))

    if NS.UI.RefreshIfShown then
        NS.UI.RefreshIfShown()
    elseif NS.UI.Refresh then
        NS.UI.Refresh()
    end
    return true
end

function NS.UI.CycleHoveredItemState()
    return ApplyHoveredItemAction(function(item)
        return NS.ItemManager.CycleState(item)
    end)
end

function NS.UI.ToggleHoveredItemTrashState()
    return ApplyHoveredItemAction(function(item)
        return NS.ItemManager.ToggleTrashState(item)
    end)
end
