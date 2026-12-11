local _, NS = ...

NS.Transfer = NS.Transfer or {}

local function GetPickupAPI()
    if C_Container and C_Container.PickupContainerItem then
        return C_Container.PickupContainerItem
    end
    return PickupContainerItem
end

local function CursorHasItemSafely()
    if type(CursorHasItem) == "function" then
        local ok, hasItem = pcall(CursorHasItem)
        if ok then
            return hasItem and true or false
        end
        return nil
    end

    if type(GetCursorInfo) == "function" then
        local ok, cursorType = pcall(GetCursorInfo)
        if ok then
            return cursorType ~= nil
        end
    end

    return nil
end

local function IsPlayerBagItem(item)
    return item.containerKind == NS.CONTAINER_KIND.BACKPACK
        or item.containerKind == NS.CONTAINER_KIND.NORMAL_BAG
        or item.containerKind == NS.CONTAINER_KIND.REAGENT_BAG
        or item.containerKind == NS.CONTAINER_KIND.KEYRING
end

local function IsProtected(item)
    if item.lockedByClient then
        return true, "Item is locked by the client."
    end

    local state = NS.ItemManager.GetState(item)
    if state == NS.ItemManager.STATE.LOCKED then
        return true, "Item is locked."
    end
    if state == NS.ItemManager.STATE.TRASH then
        return true, "Item is marked as trash."
    end

    return false
end

local function IsAllowedInCharacterBank(item)
    if not ItemLocation or not ItemLocation.CreateFromBagAndSlot
        or not C_Bank or not C_Bank.IsItemAllowedInBankType
        or not Enum or not Enum.BankType or Enum.BankType.Character == nil then
        return false, "The client cannot verify whether this item is allowed in the character bank."
    end

    local locationOK, itemLocation = pcall(
        ItemLocation.CreateFromBagAndSlot,
        ItemLocation,
        item.containerIndex,
        item.slotIndex
    )
    if not locationOK or not itemLocation then
        return false, "Could not resolve the source item location."
    end

    local allowedOK, allowed = pcall(
        C_Bank.IsItemAllowedInBankType,
        Enum.BankType.Character,
        itemLocation
    )
    if not allowedOK or not allowed then
        return false, "The character bank does not accept this item."
    end

    return true
end

local function FindEmptyBankSlot(item)
    for _, container in ipairs(NS.Storage.containers or {}) do
        if container.kind == NS.CONTAINER_KIND.BANK and container.index ~= nil then
            local bagFamily = tonumber(container.bagFamily) or 0
            if NS.Item.IsCompatible(item.itemFamily, bagFamily) then
                for slotIndex = 1, (container.slotCount or 0) do
                    if not NS.Storage.GetContainerItemInfo(container.index, slotIndex) then
                        return {
                            containerIndex = container.index,
                            containerID = container.id,
                            slotIndex = slotIndex,
                        }
                    end
                end
            end
        end
    end

    return nil
end

local function ReturnCursorItemToSource(source)
    local hasCursor = CursorHasItemSafely()
    if hasCursor ~= true then
        return hasCursor == false
    end

    if NS.Storage.GetContainerItemInfo(source.containerIndex, source.slotIndex) then
        return false
    end

    local pickup = GetPickupAPI()
    if not pickup then
        return false
    end

    local ok = pcall(pickup, source.containerIndex, source.slotIndex)
    return ok and CursorHasItemSafely() == false
end

local function MoveToBank(item, destination)
    local pickup = GetPickupAPI()
    if not pickup then
        return false, "The client item pickup API is unavailable."
    end

    local hasCursor = CursorHasItemSafely()
    if hasCursor == nil then
        return false, "The addon cannot inspect the cursor safely."
    elseif hasCursor then
        return false, "Your cursor is holding an item. Clear it before transferring."
    end

    if NS.Storage.GetContainerItemInfo(destination.containerIndex, destination.slotIndex) then
        return false, "The selected bank slot is no longer empty."
    end

    local sourceInfo = NS.Storage.GetContainerItemInfo(item.containerIndex, item.slotIndex)
    if not sourceInfo then
        return false, "The source item is no longer in its original slot."
    end

    local picked, pickError = pcall(pickup, item.containerIndex, item.slotIndex)
    if not picked then
        return false, "Could not pick up the source item: " .. tostring(pickError)
    end

    if CursorHasItemSafely() ~= true then
        return false, "The client did not place the source item on the cursor."
    end

    local placed, placeError = pcall(
        pickup,
        destination.containerIndex,
        destination.slotIndex
    )

    if not placed then
        local returned = ReturnCursorItemToSource(item)
        if returned then
            return false, "Could not place the item in the bank: " .. tostring(placeError)
        end
        return false, "Bank placement failed and the item could not be returned automatically. Check your cursor."
    end

    if CursorHasItemSafely() ~= false then
        local returned = ReturnCursorItemToSource(item)
        if returned then
            return false, "The bank did not accept the full item stack."
        end
        return false, "The item remains on the cursor; place it manually in a safe slot."
    end

    local destinationInfo = NS.Storage.GetContainerItemInfo(
        destination.containerIndex,
        destination.slotIndex
    )
    local remainingSourceInfo = NS.Storage.GetContainerItemInfo(
        item.containerIndex,
        item.slotIndex
    )

    if not destinationInfo or remainingSourceInfo then
        return false, "The transfer result could not be verified. Check both source and bank slots."
    end

    NS.ItemManager.SetFlag(item, "toBank", false)
    return true
end

function NS.Transfer.TransferMarkedToBank()
    if not NS.Storage or type(NS.Storage.Refresh) ~= "function" then
        return false, "Storage data is unavailable."
    end

    local initialCursorState = CursorHasItemSafely()
    if initialCursorState == nil then
        return false, "The addon cannot inspect the cursor safely."
    elseif initialCursorState then
        return false, "Your cursor is holding an item. Clear it before transferring."
    end

    NS.Storage.Refresh()

    local requestedKeys = {}
    local bankAvailable = false
    for _, container in ipairs(NS.Storage.containers or {}) do
        if container.kind == NS.CONTAINER_KIND.BANK then
            bankAvailable = true
        end
    end

    if not bankAvailable then
        return false, "Open your character bank before transferring marked items."
    end

    for _, item in ipairs(NS.Storage.items or {}) do
        if IsPlayerBagItem(item) and NS.ItemManager.IsBankMarked(item) then
            requestedKeys[#requestedKeys + 1] = item.key
        end
    end

    if #requestedKeys == 0 then
        return true, {
            moved = 0,
            skipped = 0,
            message = "No character-bag items are marked for bank transfer.",
        }
    end

    local result = {
        moved = 0,
        skipped = 0,
        errors = {},
    }

    for _, itemKey in ipairs(requestedKeys) do
        NS.Storage.Refresh()

        local item
        for _, candidate in ipairs(NS.Storage.items or {}) do
            if candidate.key == itemKey then
                item = candidate
                break
            end
        end

        if not item then
            result.skipped = result.skipped + 1
        else
            local protected, protectionReason = IsProtected(item)
            if protected then
                result.skipped = result.skipped + 1
                result.errors[#result.errors + 1] = protectionReason
            else
                local allowed, eligibilityReason = IsAllowedInCharacterBank(item)
                if not allowed then
                    result.skipped = result.skipped + 1
                    result.errors[#result.errors + 1] = eligibilityReason
                else
                    local destination = FindEmptyBankSlot(item)
                    if not destination then
                        result.skipped = result.skipped + 1
                        result.errors[#result.errors + 1] = "No compatible empty character-bank slot is available."
                    else
                        local moved, moveError = MoveToBank(item, destination)
                        if moved then
                            result.moved = result.moved + 1
                        else
                            result.skipped = result.skipped + 1
                            result.errors[#result.errors + 1] = moveError
                            if CursorHasItemSafely() ~= false then
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    NS.Storage.Refresh()
    return true, result
end
