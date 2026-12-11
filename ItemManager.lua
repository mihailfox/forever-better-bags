local _, NS = ...

NS.ItemManager = NS.ItemManager or {}

local VALID_FLAGS = {
    locked = true,
    trash = true,
    toBank = true,
}

local function ResolveItem(itemOrKey)
    if type(itemOrKey) == "table" then
        return itemOrKey.key, itemOrKey
    end
    return itemOrKey, nil
end

function NS.ItemManager.GetState(itemOrKey)
    local itemKey = ResolveItem(itemOrKey)
    if not itemKey then
        return nil
    end
    return NS.Database.GetItemState(itemKey)
end

function NS.ItemManager.SetFlag(itemOrKey, flag, value)
    local itemKey, item = ResolveItem(itemOrKey)
    if not itemKey or not VALID_FLAGS[flag] then
        return false
    end

    local success = NS.Database.SetItemFlag(itemKey, flag, value)
    if not success then
        return false
    end

    if item then
        item.state = NS.Database.GetItemState(itemKey)
    end
    return true
end

function NS.ItemManager.ToggleFlag(itemOrKey, flag)
    if not VALID_FLAGS[flag] then
        return false
    end
    local current = NS.ItemManager.GetState(itemOrKey)
    return NS.ItemManager.SetFlag(itemOrKey, flag, not (current and current[flag]))
end

function NS.ItemManager.ClearFlags(itemOrKey)
    local itemKey, item = ResolveItem(itemOrKey)
    if not itemKey then
        return false
    end

    for flag in pairs(VALID_FLAGS) do
        if not NS.Database.SetItemFlag(itemKey, flag, false) then
            return false
        end
    end
    if item then
        item.state = nil
    end
    return true
end

function NS.ItemManager.IsLocked(itemOrKey)
    local state = NS.ItemManager.GetState(itemOrKey)
    return state and state.locked == true or false
end

function NS.ItemManager.IsTrashMarked(itemOrKey)
    local state = NS.ItemManager.GetState(itemOrKey)
    return state and state.trash == true or false
end

function NS.ItemManager.IsBankMarked(itemOrKey)
    local state = NS.ItemManager.GetState(itemOrKey)
    return state and state.toBank == true or false
end

-- Every addon-initiated move must pass through this guard. Native manual
-- drag-and-drop is not intercepted by this manager.
function NS.ItemManager.CanMove(itemOrKey)
    if NS.ItemManager.IsLocked(itemOrKey) then
        return false, "Item is locked."
    end
    return true
end

function NS.ItemManager.CanTransferToBank(itemOrKey)
    local canMove, reason = NS.ItemManager.CanMove(itemOrKey)
    if not canMove then
        return false, reason
    end
    return true
end

-- Trash marking is only a review state. This predicate allows a later,
-- explicit cleanup operation to select candidates; it does not delete them.
function NS.ItemManager.CanCleanup(itemOrKey)
    if NS.ItemManager.IsLocked(itemOrKey) then
        return false, "Item is locked."
    end
    if not NS.ItemManager.IsTrashMarked(itemOrKey) then
        return false, "Item is not marked as trash."
    end
    return true
end

function NS.ItemManager.GetCounts(items)
    items = items or (NS.Storage and NS.Storage.items) or {}
    local counts = {
        total = #items,
        locked = 0,
        trash = 0,
        toBank = 0,
    }

    for _, item in ipairs(items) do
        local state = NS.ItemManager.GetState(item)
        if state then
            if state.locked then
                counts.locked = counts.locked + 1
            end
            if state.trash then
                counts.trash = counts.trash + 1
            end
            if state.toBank then
                counts.toBank = counts.toBank + 1
            end
        end
    end

    return counts
end
