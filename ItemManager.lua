local _, NS = ...

NS.ItemManager = NS.ItemManager or {}

local FLAG_STATES = {
    locked = 1,
    toBank = 2,
    trash = 3,
}

local STATE_INFO = {
    [0] = {
        value = 0,
        label = "No change",
        red = 0.38, green = 0.42, blue = 0.48,
    },
    [1] = {
        value = 1,
        label = "Locked",
        red = 0.92, green = 0.68, blue = 0.22,
    },
    [2] = {
        value = 2,
        label = "Marked for transfer",
        red = 0.25, green = 0.65, blue = 0.95,
    },
    [3] = {
        value = 3,
        label = "Marked as trash / deletion candidate",
        red = 0.92, green = 0.30, blue = 0.27,
    },
}

NS.ItemManager.STATE = {
    NONE = 0,
    LOCKED = 1,
    TO_BANK = 2,
    TRASH = 3,
}

NS.ItemManager.FLAG_STATES = FLAG_STATES

local function ResolveItem(itemOrKey)
    if type(itemOrKey) == "table" then
        return itemOrKey.key, itemOrKey
    end
    return itemOrKey, nil
end

function NS.ItemManager.GetState(itemOrKey)
    local itemKey = ResolveItem(itemOrKey)
    if not itemKey then
        return 0
    end
    return NS.Database.GetItemState(itemKey)
end

function NS.ItemManager.GetStateInfo(itemOrValue)
    local value
    if type(itemOrValue) == "number" then
        value = itemOrValue
    else
        value = NS.ItemManager.GetState(itemOrValue)
    end
    return STATE_INFO[value] or STATE_INFO[0]
end

function NS.ItemManager.SetState(itemOrKey, value)
    local itemKey, item = ResolveItem(itemOrKey)
    if not itemKey then
        return false
    end

    local success = NS.Database.SetItemState(itemKey, value)
    if not success then
        return false
    end

    if item then
        item.state = NS.Database.GetItemState(itemKey)
    end
    return true
end

function NS.ItemManager.ToggleState(itemOrKey, targetState)
    targetState = tonumber(targetState)
    if not targetState or targetState < 1 or targetState > 3 or targetState % 1 ~= 0 then
        return false
    end

    local currentState = NS.ItemManager.GetState(itemOrKey)
    return NS.ItemManager.SetState(itemOrKey, currentState == targetState and 0 or targetState)
end

-- Normal inventory management cycles only through 0, 1 and 2.
-- Trash is deliberately not part of this cycle; when starting in state 3,
-- cycling returns the item to the neutral state.
function NS.ItemManager.CycleState(itemOrKey)
    local currentState = NS.ItemManager.GetState(itemOrKey)
    local nextState
    if currentState == NS.ItemManager.STATE.NONE then
        nextState = NS.ItemManager.STATE.LOCKED
    elseif currentState == NS.ItemManager.STATE.LOCKED then
        nextState = NS.ItemManager.STATE.TO_BANK
    else
        nextState = NS.ItemManager.STATE.NONE
    end
    return NS.ItemManager.SetState(itemOrKey, nextState)
end

-- Trash can be selected from any current state, and toggled back to neutral.
function NS.ItemManager.ToggleTrashState(itemOrKey)
    local currentState = NS.ItemManager.GetState(itemOrKey)
    local nextState = currentState == NS.ItemManager.STATE.TRASH
        and NS.ItemManager.STATE.NONE
        or NS.ItemManager.STATE.TRASH
    return NS.ItemManager.SetState(itemOrKey, nextState)
end

-- Compatibility helpers for actions that still use the semantic flag names.
-- Setting a new flag replaces the previous state; clearing only clears that flag.
function NS.ItemManager.SetFlag(itemOrKey, flag, enabled)
    local targetState = FLAG_STATES[flag]
    if not targetState then
        return false
    end

    if enabled then
        return NS.ItemManager.SetState(itemOrKey, targetState)
    end

    if NS.ItemManager.GetState(itemOrKey) == targetState then
        return NS.ItemManager.SetState(itemOrKey, 0)
    end
    return true
end

function NS.ItemManager.ToggleFlag(itemOrKey, flag)
    local targetState = FLAG_STATES[flag]
    if not targetState then
        return false
    end
    return NS.ItemManager.ToggleState(itemOrKey, targetState)
end

function NS.ItemManager.ClearFlags(itemOrKey)
    return NS.ItemManager.SetState(itemOrKey, 0)
end

function NS.ItemManager.IsLocked(itemOrKey)
    return NS.ItemManager.GetState(itemOrKey) == NS.ItemManager.STATE.LOCKED
end

function NS.ItemManager.IsTrashMarked(itemOrKey)
    return NS.ItemManager.GetState(itemOrKey) == NS.ItemManager.STATE.TRASH
end

function NS.ItemManager.IsBankMarked(itemOrKey)
    return NS.ItemManager.GetState(itemOrKey) == NS.ItemManager.STATE.TO_BANK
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
    if not NS.ItemManager.IsBankMarked(itemOrKey) then
        return false, "Item is not marked for bank transfer."
    end
    return true
end

-- State 3 is a deletion candidate only. No item is deleted by marking it.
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
        unchanged = 0,
        locked = 0,
        trash = 0,
        toBank = 0,
    }

    for _, item in ipairs(items) do
        local state = NS.ItemManager.GetState(item)
        if state == 0 then
            counts.unchanged = counts.unchanged + 1
        elseif state == NS.ItemManager.STATE.LOCKED then
            counts.locked = counts.locked + 1
        elseif state == NS.ItemManager.STATE.TO_BANK then
            counts.toBank = counts.toBank + 1
        elseif state == NS.ItemManager.STATE.TRASH then
            counts.trash = counts.trash + 1
        end
    end

    return counts
end
