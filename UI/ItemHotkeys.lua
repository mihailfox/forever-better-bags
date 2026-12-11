local _, NS = ...

NS.UI = NS.UI or {}

local FLAG_LABELS = {
    locked = "Lock",
    trash = "Trash",
    toBank = "Bank mark",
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

function NS.UI.ToggleHoveredItemFlag(flag)
    local flagLabel = FLAG_LABELS[flag]
    if not flagLabel then
        NS.Print("Unknown item flag.")
        return false
    end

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

    if not NS.ItemManager.ToggleFlag(item, flag) then
        NS.Print("Could not update the item flag.")
        return false
    end

    local state = NS.ItemManager.GetState(item)
    local enabled = state and state[flag] == true
    local itemName = item.itemLink or ("Item " .. tostring(item.itemID or "?"))
    NS.Print(string.format("%s: %s %s.", itemName, flagLabel, enabled and "enabled" or "disabled"))

    if NS.UI.RefreshIfShown then
        NS.UI.RefreshIfShown()
    elseif NS.UI.Refresh then
        NS.UI.Refresh()
    end
    return true
end
