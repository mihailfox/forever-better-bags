local _, NS = ...

NS.GuildBankTransfer = NS.GuildBankTransfer or {}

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

local function IsGuildBankOpen()
    return type(GetNumGuildBankTabs) == "function"
        and type(GetGuildBankTabInfo) == "function"
        and type(GetGuildBankItemInfo) == "function"
        and C_GuildBank and C_GuildBank.IsGuildBankEnabled
        and C_GuildBank.IsGuildBankEnabled()
end

local function GetTabPermissions(tab)
    if not IsGuildBankOpen() then return nil, "Open the guild bank first." end
    local name, _, canView, canDeposit, dailyLimit, remaining =
        GetGuildBankTabInfo(tab)
    if not canView then return nil, "This guild-bank tab is not viewable." end

    local permission = {
        name = name,
        canView = canView and true or false,
        canDeposit = canDeposit and true or false,
        dailyLimit = tonumber(dailyLimit) or 0,
        remaining = tonumber(remaining) or 0,
    }
    if type(GetGuildBankTabPermissions) == "function" then
        local ok, view, deposit, _, stacksPerDay = pcall(GetGuildBankTabPermissions, tab)
        if ok then
            permission.canView = view and true or false
            permission.canDeposit = deposit and true or false
            permission.stacksPerDay = tonumber(stacksPerDay)
        end
    end
    return permission
end

local function BagItemInfo(item)
    return NS.Storage.GetContainerItemInfo(item.containerIndex, item.slotIndex)
end

local function GetMaxStack(item)
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        local _, _, _, _, _, _, _, maxStack = C_Item.GetItemInfo(item.itemLink)
        if tonumber(maxStack) and maxStack > 0 then return tonumber(maxStack) end
    end
    if type(GetItemInfo) == "function" then
        local _, _, _, _, _, _, _, maxStack = GetItemInfo(item.itemLink)
        if tonumber(maxStack) and maxStack > 0 then return tonumber(maxStack) end
    end
    return nil
end

local function FindGuildDestination(tab, item)
    local empty, partial
    local maxStack = GetMaxStack(item)
    for slot = 1, 98 do
        local texture, count, locked = GetGuildBankItemInfo(tab, slot)
        if not texture then
            empty = empty or slot
        elseif not locked and maxStack and (tonumber(count) or 0) < maxStack
            and GetGuildBankItemLink(tab, slot) == item.itemLink then
            partial = partial or slot
        end
    end
    return partial or empty
end

local function ReturnCursor(item)
    if CursorState() ~= true then return CursorState() == false end
    if NS.Storage.GetContainerItemInfo(item.containerIndex, item.slotIndex) then return false end
    local pickup = C_Container and C_Container.PickupContainerItem or PickupContainerItem
    if not pickup then return false end
    local ok = pcall(pickup, item.containerIndex, item.slotIndex)
    return ok and CursorState() == false
end

function NS.GuildBankTransfer.Deposit(item, tab)
    if type(item) ~= "table" or item.containerIndex == nil
        or item.containerKind == NS.CONTAINER_KIND.GUILD_BANK_TAB then
        return false, "Select an item from your character bags to deposit."
    end
    local permission, reason = GetTabPermissions(tab)
    if not permission then return false, reason end
    if not permission.canDeposit then return false, "You do not have deposit permission for this guild-bank tab." end
    if item.lockedByClient then return false, "The item is locked by the client." end
    local state = NS.ItemManager.GetState(item)
    if state == NS.ItemManager.STATE.LOCKED or state == NS.ItemManager.STATE.TRASH then
        return false, "Locked or trash-marked items cannot be deposited."
    end
    if CursorState() ~= false then return false, "Clear the cursor before depositing." end

    local pickupBag = C_Container and C_Container.PickupContainerItem or PickupContainerItem
    local pickupGuild = PickupGuildBankItem
    if not pickupBag or type(pickupGuild) ~= "function" then
        return false, "This client does not expose the guild-bank deposit interaction API."
    end

    local slot = FindGuildDestination(tab, item)
    if not slot then return false, "The selected guild-bank tab has no available slot." end
    local before = BagItemInfo(item)
    local beforeCount = before and (tonumber(before.stackCount or before.count) or 1) or 0
    if beforeCount <= 0 then return false, "The source item is no longer in its original slot." end

    local picked, pickError = pcall(pickupBag, item.containerIndex, item.slotIndex)
    local cursorAfterPickup = CursorState()
    if not picked or cursorAfterPickup ~= true then
        if cursorAfterPickup == true then ReturnCursor(item) end
        return false, "Could not pick up the source item: " .. tostring(pickError or "cursor unchanged")
    end
    local placed = pcall(pickupGuild, tab, slot)
    if not placed then
        ReturnCursor(item)
        return false, "Guild-bank deposit could not be initiated."
    end
    if CursorState() == true then
        if not ReturnCursor(item) then
            return false, "A remainder remains on the cursor. Place it in a safe bag slot."
        end
    elseif CursorState() == nil then
        return false, "Could not verify the cursor after the deposit."
    end

    local after = BagItemInfo(item)
    local afterCount = after and (tonumber(after.stackCount or after.count) or 1) or 0
    if afterCount >= beforeCount then
        return false, "The client did not remove any quantity from the source slot; deposit was not verified."
    end

    NS.Storage.Refresh()
    return true, string.format(
        "Deposit accepted locally; %d item(s) moved. Guild-bank updates may take a moment to synchronize.",
        beforeCount - afterCount
    )
end

function NS.GuildBankTransfer.Withdraw(tab, slot)
    local permission, reason = GetTabPermissions(tab)
    if not permission then return false, reason end
    if type(GetCurrentGuildBankTab) == "function"
        and GetCurrentGuildBankTab() ~= tab then
        return false,
            "Select this tab in the native guild bank window first; the client reports remaining withdrawals for the current tab."
    end
    local guildLeader = type(IsGuildLeader) == "function" and IsGuildLeader() == true
    if permission.dailyLimit == 0 and not guildLeader then
        return false, "This guild-bank tab is deposit-only for your rank."
    end
    if permission.stacksPerDay == 0 and not guildLeader then
        return false, "Your rank has no withdrawal permission for this tab."
    end
    if permission.remaining == 0 and not guildLeader then
        return false, "No guild-bank withdrawals remain for this tab today."
    end
    local texture, count, locked = GetGuildBankItemInfo(tab, slot)
    if not texture or (tonumber(count) or 0) <= 0 then
        return false, "The selected guild-bank slot is empty."
    end
    if locked then return false, "The selected guild-bank item is locked." end
    if CursorState() ~= false then return false, "Clear the cursor before withdrawing." end
    if type(AutoStoreGuildBankItem) ~= "function" then
        return false, "This client does not expose the guild-bank withdrawal API."
    end

    local link = GetGuildBankItemLink(tab, slot)
    local ok, err = pcall(AutoStoreGuildBankItem, tab, slot)
    if not ok then
        return false, "Guild-bank withdrawal could not be initiated: " .. tostring(err)
    end
    NS.Storage.Refresh()
    return true, string.format("Withdrawal requested: %s. Inventory refresh follows the guild-bank update.",
        link or "guild-bank item")
end
