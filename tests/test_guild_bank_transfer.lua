local namespace = {}
local cursor
local guildCount = 3
local depositCalls = 0
local withdrawCalls = 0
local tab = { view = true, deposit = true, limit = 5, remaining = 4, stacksPerDay = 5 }

CursorHasItem = function() return cursor ~= nil end
C_Container = {
    PickupContainerItem = function(bag, slot)
        if cursor then
            assert(bag == 0 and slot == 1, "return to source")
            cursor = nil
        else
            cursor = { itemID = 7001, count = 4 }
        end
    end,
}
PickupContainerItem = C_Container.PickupContainerItem
PickupGuildBankItem = function(tabIndex, slot)
    assert(tabIndex == 1 and slot == 1, "deposit into matching guild stack")
    assert(cursor ~= nil, "deposit cursor item")
    depositCalls = depositCalls + 1
    guildCount = guildCount + cursor.count
    cursor = nil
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

namespace.CONTAINER_KIND = { GUILD_BANK_TAB = "guild_bank_tab" }
namespace.ItemManager = {
    GetState = function() return nil end,
}
namespace.Storage = {
    GetContainerItemInfo = function()
        if cursor then return nil end
        return { itemID = 7001, stackCount = 4 }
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
local ok = namespace.GuildBankTransfer.Deposit(item, 1)
assert(ok == true, "authorized deposit starts")
assert(depositCalls == 1 and cursor == nil, "deposit uses guild bank cursor interaction")

ok = namespace.GuildBankTransfer.Withdraw(1, 1)
assert(ok == true and withdrawCalls == 1, "authorized withdrawal uses native auto-store")

tab.deposit = false
local denied, reason = namespace.GuildBankTransfer.Deposit(item, 1)
assert(denied == false and reason:find("deposit permission"), "deposit permission is enforced")

tab.deposit = true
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
