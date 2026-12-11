local namespace = {}
local cursor
local guildCount = 18
local bagItem = { itemID = 7001, count = 4 }
local depositCalls = 0
local withdrawCalls = 0
local tab = { view = true, deposit = true, limit = 5, remaining = 4, stacksPerDay = 5 }

CursorHasItem = function() return cursor ~= nil end
C_Container = {
    PickupContainerItem = function(bag, slot)
        assert(bag == 0 and slot == 1, "source slot")
        if cursor then
            assert(bagItem == nil, "source slot is empty before remainder return")
            bagItem = cursor
            cursor = nil
        else
            cursor = assert(bagItem, "source item exists")
            bagItem = nil
        end
    end,
}
C_Item = {
    GetItemInfo = function()
        return "Test Ore", "|Hitem:7001|h[Test Ore]|h", 1, 1, 1, "Trade Goods", "Metal", 20
    end,
}
PickupContainerItem = C_Container.PickupContainerItem
PickupGuildBankItem = function(tabIndex, slot)
    assert(tabIndex == 1 and slot == 1, "deposit into matching guild stack")
    assert(cursor ~= nil, "deposit cursor item")
    depositCalls = depositCalls + 1
    local moved = math.min(20 - guildCount, cursor.count)
    guildCount = guildCount + moved
    cursor.count = cursor.count - moved
    if cursor.count == 0 then cursor = nil end
end
AutoStoreGuildBankItem = function(tabIndex, slot)
    assert(tabIndex == 1 and slot == 1, "withdraw from selected guild slot")
    withdrawCalls = withdrawCalls + 1
end
C_GuildBank = { IsGuildBankEnabled = function() return true end }
GetNumGuildBankTabs = function() return 1 end
GetGuildBankTabInfo = function()
    return "Materials", "icon", tab.view, tab.deposit, tab.limit, tab.remaining
end
GetGuildBankTabPermissions = function()
    return tab.view, tab.deposit, false, tab.stacksPerDay
end
GetGuildBankItemInfo = function(_, slot)
    if slot == 1 then return 123, guildCount, false, false, 1 end
    return nil
end
GetGuildBankItemLink = function(_, slot)
    return slot == 1 and "|Hitem:7001|h[Test Ore]|h" or nil
end
IsGuildLeader = function() return false end
GetCurrentGuildBankTab = function() return 1 end

namespace.CONTAINER_KIND = { GUILD_BANK_TAB = "guild_bank_tab" }
namespace.ItemManager = {
    STATE = { LOCKED = 1, TO_BANK = 2, TRASH = 3 },
    GetState = function() return 0 end,
}
namespace.Storage = {
    GetContainerItemInfo = function()
        return bagItem and { itemID = bagItem.itemID, stackCount = bagItem.count } or nil
    end,
    Refresh = function() end,
}
assert(loadfile("Transfer/GuildBankTransfer.lua"))("ForeverBetterBags", namespace)

local item = {
    itemID = 7001,
    itemLink = "|Hitem:7001|h[Test Ore]|h",
    containerIndex = 0,
    containerKind = "backpack",
    slotIndex = 1,
}
local ok, depositMessage = namespace.GuildBankTransfer.Deposit(item, 1)
assert(ok == true, "authorized deposit starts: " .. tostring(depositMessage))
assert(depositCalls == 1 and cursor == nil, "deposit uses guild bank cursor interaction")
assert(guildCount == 20 and bagItem and bagItem.count == 2,
    "deposit fills a partial guild stack and returns the remainder to bags")

ok = namespace.GuildBankTransfer.Withdraw(1, 1)
assert(ok == true and withdrawCalls == 1, "authorized withdrawal uses native auto-store")

tab.deposit = false
local denied, reason = namespace.GuildBankTransfer.Deposit(item, 1)
assert(denied == false and reason:find("deposit permission"), "deposit permission is enforced")

tab.deposit = true
local wrongTab, wrongTabReason = namespace.GuildBankTransfer.Withdraw(2, 1)
assert(wrongTab == false and wrongTabReason:find("Select this tab"), "withdraw requires the native active tab")
tab.limit = 0
tab.remaining = 0
tab.stacksPerDay = 0
denied, reason = namespace.GuildBankTransfer.Withdraw(1, 1)
assert(denied == false and reason:find("deposit%-only"), "withdraw-only permission is enforced")

tab.limit = 5
tab.remaining = 0
tab.stacksPerDay = 5
denied, reason = namespace.GuildBankTransfer.Withdraw(1, 1)
assert(denied == false and reason:find("withdrawals remain"), "daily withdrawal exhaustion is enforced")

print("Guild bank transfer tests passed.")
