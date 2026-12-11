local _, NS = ...

NS.Transfer = NS.Transfer or {}

local function CursorState()
    if type(CursorHasItem) == "function" then
        local ok, value = pcall(CursorHasItem)
        if ok then return value and true or false end
    end
    if type(GetCursorInfo) == "function" then
        local ok, value = pcall(GetCursorInfo)
        if ok then return value ~= nil end
    end
    return nil
end

local function ContainerAPI(name)
    if C_Container and type(C_Container[name]) == "function" then
        return C_Container[name]
    end
    return _G and _G[name]
end

local function ItemAt(container, slot)
    return NS.Storage.GetContainerItemInfo(container, slot)
end

local function ItemCount(info)
    return info and (tonumber(info.stackCount or info.count) or 1) or 0
end

local function ItemID(info, link)
    return tonumber(info and info.itemID) or NS.Item.GetItemIDFromLink(link)
end

local function IsProtected(item)
    local state = NS.ItemManager.GetState(item)
    return item.lockedByClient
        or state == NS.ItemManager.STATE.LOCKED
        or state == NS.ItemManager.STATE.TRASH
end

local function IsPlayerItem(item)
    local kind = item.containerKind
    return kind == NS.CONTAINER_KIND.BACKPACK
        or kind == NS.CONTAINER_KIND.NORMAL_BAG
        or kind == NS.CONTAINER_KIND.REAGENT_BAG
        or kind == NS.CONTAINER_KIND.KEYRING
end

local function IsAllowed(item)
    if not ItemLocation or not ItemLocation.CreateFromBagAndSlot
        or not C_Bank or not C_Bank.IsItemAllowedInBankType
        or not Enum or not Enum.BankType or Enum.BankType.Character == nil then
        return false
    end
    local ok, location = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation,
        item.containerIndex, item.slotIndex)
    if not ok or not location then return false end
    local allowedOK, allowed = pcall(C_Bank.IsItemAllowedInBankType,
        Enum.BankType.Character, location)
    return allowedOK and allowed == true
end

local function FindDestination(item)
    local partial, empty
    for _, container in ipairs(NS.Storage.containers or {}) do
        if container.kind == NS.CONTAINER_KIND.BANK and container.index ~= nil
            and NS.Item.IsCompatible(item.itemFamily, container.bagFamily or 0) then
            for slot = 1, (container.slotCount or 0) do
                local info = ItemAt(container.index, slot)
                if not info then
                    empty = empty or { containerIndex = container.index, slotIndex = slot }
                else
                    local link = NS.Storage.GetContainerItemLink(container.index, slot)
                    if ItemID(info, link) == item.itemID and link == item.itemLink
                        and not info.locked and not info.isLocked then
                        partial = partial or { containerIndex = container.index, slotIndex = slot }
                    end
                end
            end
        end
    end
    return partial or empty
end

local function PutCursorBack(container, slot)
    local state = CursorState()
    if state ~= true then return state == false end
    if ItemAt(container, slot) then return false end
    local pickup = ContainerAPI("PickupContainerItem")
    if not pickup then return false end
    local ok = pcall(pickup, container, slot)
    return ok and CursorState() == false
end

local function MoveStack(item, destination)
    local pickup = ContainerAPI("PickupContainerItem")
    if not pickup then return false, 0, "Container pickup API is unavailable." end
    if CursorState() ~= false then return false, 0, "Clear the cursor before transferring items." end

    local sourceInfo = ItemAt(item.containerIndex, item.slotIndex)
    local sourceCount = ItemCount(sourceInfo)
    if sourceCount <= 0 then return false, 0, "Source stack no longer exists." end
    local destinationInfo = ItemAt(destination.containerIndex, destination.slotIndex)
    local destinationLink = NS.Storage.GetContainerItemLink(
        destination.containerIndex, destination.slotIndex
    )
    local destinationCount = ItemCount(destinationInfo)
    if destinationInfo and (ItemID(destinationInfo, destinationLink) ~= item.itemID
        or destinationLink ~= item.itemLink) then
        return false, 0, "Destination stack changed; refresh and retry."
    end

    local picked, pickError = pcall(pickup, item.containerIndex, item.slotIndex)
    local cursorAfterPickup = CursorState()
    if not picked or cursorAfterPickup ~= true then
        if cursorAfterPickup == true then
            PutCursorBack(item.containerIndex, item.slotIndex)
        end
        return false, 0, "Could not pick up the source stack: " .. tostring(pickError or "cursor unchanged")
    end

    local placed, placeError = pcall(pickup, destination.containerIndex, destination.slotIndex)
    if not placed then
        PutCursorBack(item.containerIndex, item.slotIndex)
        return false, 0, "Could not place the stack: " .. tostring(placeError)
    end

    local afterDestination = ItemCount(ItemAt(destination.containerIndex, destination.slotIndex))
    local moved = afterDestination - destinationCount
    local cursor = CursorState()

    if cursor == true then
        if not PutCursorBack(item.containerIndex, item.slotIndex) then
            return false, math.max(0, moved),
                "A remainder is still on the cursor. Place it in a safe bag slot manually."
        end
    elseif cursor ~= false then
        return false, math.max(0, moved), "Could not verify cursor state after the move."
    end

    local afterSource = ItemCount(ItemAt(item.containerIndex, item.slotIndex))
    if moved <= 0 or afterSource + moved ~= sourceCount then
        return false, math.max(0, moved),
            "Stack movement could not be verified; inspect the source and destination slots."
    end

    if afterSource == 0 then
        NS.ItemManager.SetFlag(item, "toBank", false)
    end
    return true, moved
end

function NS.Transfer.TransferMarkedToBank()
    if not NS.Storage or type(NS.Storage.Refresh) ~= "function" then
        return false, "Storage data is unavailable."
    end
    if CursorState() ~= false then
        return false, "Clear the cursor before transferring items."
    end

    NS.Storage.Refresh()
    local bankOpen = false
    for _, container in ipairs(NS.Storage.containers or {}) do
        if container.kind == NS.CONTAINER_KIND.BANK then bankOpen = true end
    end
    if not bankOpen then return false, "Open your character bank before transferring marked items." end

    local keys = {}
    for _, item in ipairs(NS.Storage.items or {}) do
        if IsPlayerItem(item) and NS.ItemManager.IsBankMarked(item) then
            keys[#keys + 1] = item.key
        end
    end

    local result = { moved = 0, movedCount = 0, partial = 0, skipped = 0, errors = {} }
    for _, key in ipairs(keys) do
        NS.Storage.Refresh()
        local item
        for _, candidate in ipairs(NS.Storage.items or {}) do
            if candidate.key == key then item = candidate break end
        end
        if not item then
            result.skipped = result.skipped + 1
        elseif IsProtected(item) then
            result.skipped = result.skipped + 1
            result.errors[#result.errors + 1] = "A locked or trash-marked item was skipped."
        elseif not IsAllowed(item) then
            result.skipped = result.skipped + 1
            result.errors[#result.errors + 1] = "The character bank rejected or could not validate an item."
        else
            local destination = FindDestination(item)
            if not destination then
                result.skipped = result.skipped + 1
                result.errors[#result.errors + 1] = "No compatible bank slot is available."
            else
                local moved, count, reason = MoveStack(item, destination)
                if moved then
                    result.moved = result.moved + 1
                    result.movedCount = result.movedCount + count
                    NS.Storage.Refresh()
                    local remains = false
                    for _, current in ipairs(NS.Storage.items or {}) do
                        if current.key == key then remains = true break end
                    end
                    if remains then result.partial = result.partial + 1 end
                else
                    result.skipped = result.skipped + 1
                    result.errors[#result.errors + 1] = reason
                    if CursorState() ~= false then break end
                end
            end
        end
    end
    NS.Storage.Refresh()
    return true, result
end
