local _, NS = ...

NS.StackSplit = NS.StackSplit or {}

local function IsTruthy(value)
    return value == true or value == 1
end

local function IsGuildBankItem(container)
    return container and container.kind == NS.CONTAINER_KIND.GUILD_BANK_TAB
end

local function GetCurrentLink(container, slotIndex)
    if IsGuildBankItem(container) then
        if type(GetGuildBankItemLink) == "function" then
            return GetGuildBankItemLink(container.guildBankTab, slotIndex)
        end
        return nil
    end
    return NS.Storage.GetContainerItemLink(container.index, slotIndex)
end

local function IsClientSlotLocked(container, slotIndex, item)
    if IsGuildBankItem(container) then
        if type(GetGuildBankItemInfo) == "function" then
            local _, _, locked = GetGuildBankItemInfo(container.guildBankTab, slotIndex)
            return IsTruthy(locked)
        end
    else
        local info = NS.Storage.GetContainerItemInfo(container.index, slotIndex)
        if info then
            return IsTruthy(info.locked or info.isLocked)
        end
    end
    return IsTruthy(item and item.lockedByClient)
end

local function GetSplitFunction(container)
    if IsGuildBankItem(container) then
        if type(SplitGuildBankItem) == "function" then
            return function(slot, amount)
                SplitGuildBankItem(container.guildBankTab, slot, amount)
            end
        end
        return nil
    end

    local split = C_Container and C_Container.SplitContainerItem or SplitContainerItem
    if type(split) == "function" then
        return function(slot, amount)
            split(container.index, slot, amount)
        end
    end
    return nil
end

local function OpenNativeSplitFrame(itemCount, button, container)
    if IsGuildBankItem(container)
        and StackSplitFrame
        and type(StackSplitFrame.OpenStackSplitFrame) == "function" then
        return pcall(
            StackSplitFrame.OpenStackSplitFrame,
            StackSplitFrame,
            itemCount,
            button,
            "BOTTOMLEFT",
            "TOPLEFT"
        )
    end

    if type(OpenStackSplitFrame) == "function" then
        return pcall(OpenStackSplitFrame, itemCount, button, "BOTTOMRIGHT", "TOPRIGHT")
    end

    if StackSplitFrame and type(StackSplitFrame.OpenStackSplitFrame) == "function" then
        return pcall(
            StackSplitFrame.OpenStackSplitFrame,
            StackSplitFrame,
            itemCount,
            button,
            "BOTTOMRIGHT",
            "TOPRIGHT"
        )
    end

    return false, "The native stack-splitting dialog is unavailable."
end

function NS.StackSplit.Open(item, container, slotIndex, button)
    if not item or not container or not slotIndex or not button then
        return false, "A valid item slot is required to split a stack."
    end

    if NS.ItemManager.IsLocked(item) then
        return false, "This item is locked and cannot be split."
    end
    if IsTruthy(item.lockedByClient) or IsClientSlotLocked(container, slotIndex, item) then
        return false, "The client has locked this item; it cannot be split right now."
    end

    local itemCount = tonumber(item.count) or 1
    if itemCount <= 1 then
        return false, "Only stacks containing at least two items can be split."
    end
    if type(CursorHasItem) == "function" and CursorHasItem() then
        return false, "Place the item on your cursor before splitting another stack."
    end

    local expectedLink = item.itemLink
    if not expectedLink then
        return false, "The item link is unavailable; the stack cannot be verified."
    end
    if GetCurrentLink(container, slotIndex) ~= expectedLink then
        return false, "The item in this slot has changed. Refresh the inventory and try again."
    end

    local split = GetSplitFunction(container)
    if not split then
        return false, "This client does not expose stack splitting for this storage location."
    end

    button.SplitStack = function(_, amount)
        if NS.ItemManager.IsLocked(item) then
            NS.Print("This item was locked before the split was confirmed.")
            return false
        end
        if IsClientSlotLocked(container, slotIndex, item) then
            NS.Print("The client locked this item before the split was confirmed.")
            return false
        end
        if GetCurrentLink(container, slotIndex) ~= expectedLink then
            NS.Print("The source slot changed before the split was confirmed.")
            return false
        end

        amount = tonumber(amount)
        if not amount or amount < 1 or amount >= itemCount then
            NS.Print("Choose an amount between 1 and " .. tostring(itemCount - 1) .. ".")
            return false
        end

        local ok, err = pcall(split, slotIndex, amount)
        if not ok then
            NS.Print("Stack split failed: " .. tostring(err))
            return false
        end

        if NS.Storage and NS.Storage.Refresh then
            NS.Storage.Refresh()
        end
        if NS.UI and NS.UI.RefreshIfShown then
            NS.UI.RefreshIfShown()
        end
        return true
    end

    local opened, err = OpenNativeSplitFrame(itemCount, button, container)
    if not opened then
        button.SplitStack = nil
        return false, "Could not open the stack-splitting dialog: " .. tostring(err)
    end
    return true
end
