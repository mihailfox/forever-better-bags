local _, NS = ...

NS.UI = NS.UI or {}

local ITEM_SHORTCUTS = {
    { command = "FBB_CYCLE_ITEM_STATE", label = "Cycle Item State" },
    { command = "FBB_TOGGLE_TRASH_STATE", label = "Toggle Trash State" },
}

local function FindItemButtonFromRegion(region, rootFrame)
    local current = region
    local candidate

    while current and current ~= rootFrame do
        if current.item and current.slot then
            candidate = current
        end

        if type(current.GetParent) ~= "function" then
            return nil
        end

        local ok, parent = pcall(current.GetParent, current)
        if not ok then
            return nil
        end
        current = parent
    end

    if current == rootFrame then
        return candidate
    end
    return nil
end

local function GetHoveredItemButton()
    local frame = NS.UI.frame
    if not frame then
        return nil
    end

    -- Forever 1.60.1 exposes GetMouseFoci(), not the legacy GetMouseFocus().
    -- Resolve the actual item button from the current focus hierarchy instead of
    -- relying on OnEnter/OnLeave state, which can be cleared by tooltip/UI changes.
    if type(GetMouseFoci) == "function" then
        local ok, focusRegions = pcall(GetMouseFoci)
        if ok and type(focusRegions) == "table" then
            for _, region in ipairs(focusRegions) do
                local button = FindItemButtonFromRegion(region, frame)
                if button then
                    return button
                end
            end
        end
    end

    -- Fallback for clients that expose IsMouseOver() but no focus list.
    for _, button in ipairs(frame.itemButtons or {}) do
        if button and button.item and type(button.IsMouseOver) == "function" then
            local ok, isMouseOver = pcall(button.IsMouseOver, button)
            if ok and isMouseOver then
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

local function GetCurrentHoveredItem(button)
    local sourceItem = button and button.item
    if not sourceItem then
        return nil
    end

    local containerID = sourceItem.containerID
    local slotIndex = sourceItem.slotIndex
    if not containerID or not slotIndex then
        return nil
    end

    if NS.Storage and NS.Storage.Refresh then
        NS.Storage.Refresh()
    end

    for _, item in ipairs(NS.Storage.items or {}) do
        if item.containerID == containerID and item.slotIndex == slotIndex then
            local sameLink = sourceItem.itemLink
                and item.itemLink == sourceItem.itemLink
            local sameID = not sourceItem.itemLink
                and item.itemID == sourceItem.itemID
            if sameLink or sameID then
                return item
            end
        end
    end

    return nil
end

local function ApplyHoveredItemAction(actionLabel, action)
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
    return ApplyHoveredItemAction("Cycle Item State", function(item)
        return NS.ItemManager.CycleState(item)
    end)
end

function NS.UI.ToggleHoveredItemTrashState()
    return ApplyHoveredItemAction("Toggle Trash State", function(item)
        return NS.ItemManager.ToggleTrashState(item)
    end)
end
