local _, NS = ...

NS.UI = NS.UI or {}

local FLAG_LABELS = {
    locked = "Lock",
    trash = "Trash",
    toBank = "Bank mark",
}

local function GetCurrentHoveredItem()
    local button = NS.UI.hoveredItemButton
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

    local button = NS.UI.hoveredItemButton
    if not button or not button.item then
        NS.Print("Hover an item in Forever Better Bags before using this shortcut.")
        return false
    end

    local item = GetCurrentHoveredItem()
    if not item then
        NS.UI.hoveredItemButton = nil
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
