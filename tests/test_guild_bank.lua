local namespace = {}
local eventHandler
local queried = {}
local slotItems = {
    [1] = {
        [1] = { texture = 123, count = 4, itemLink = "|Hitem:9001|h[Guild Reagent]|h" },
    },
    [2] = {
        [1] = { texture = 456, count = 1, itemLink = "|Hitem:9002|h[Guild Equipment]|h" },
    },
}

local tabs = {
    [1] = { name = "Materials", icon = "materials", view = true, deposit = true, withdrawals = 5, remaining = 4 },
    [2] = { name = "Officer", icon = "officer", view = false, deposit = false, withdrawals = 0, remaining = 0 },
}

CreateFrame = function()
    return {
        RegisterEvent = function() end,
        SetScript = function(_, event, callback)
            if event == "OnEvent" then
                eventHandler = callback
            end
        end,
    }
end

C_GuildBank = { IsGuildBankEnabled = function() return true end }
GetNumGuildBankTabs = function() return 2 end
GetGuildBankTabInfo = function(index)
    local tab = tabs[index]
    if not tab then return nil end
    return tab.name, tab.icon, tab.view, tab.deposit, tab.withdrawals, tab.remaining
end
GetGuildBankItemInfo = function(tab, slot)
    local item = slotItems[tab] and slotItems[tab][slot]
    if not item then return nil end
    return item.texture, item.count, false, false, 2
end
GetGuildBankItemLink = function(tab, slot)
    local item = slotItems[tab] and slotItems[tab][slot]
    return item and item.itemLink or nil
end
QueryGuildBankTab = function(index)
    queried[index] = (queried[index] or 0) + 1
end

namespace.CONTAINER_KIND = { GUILD_BANK_TAB = "guild_bank_tab" }
namespace.ITEM_FAMILY_INFO = {}
namespace.Item = {
    GetBagKind = function() return "Guild bank tab" end,
    GetItemIDFromLink = function(link) return tonumber(link and link:match("item:(%d+)")) end,
    GetFamily = function() return nil end,
    GetStorageKey = function(container, slot, itemID)
        return string.format("guild:%s:%s:%s", container, slot, itemID or "unknown"), "location"
    end,
}
namespace.Database = { GetItemState = function() return nil end }
namespace.Storage = {
    adapters = {},
    containers = {},
    items = {},
    RegisterAdapter = function(adapter) namespace.Storage.adapters[adapter.id] = adapter end,
    Refresh = function() end,
}
namespace.UI = { RefreshIfShown = function() end }

assert(loadfile("Storage/GuildBank.lua"))("ForeverBetterBags", namespace)

local adapter = namespace.Storage.adapters["guild-bank"]
assert(adapter ~= nil, "guild bank adapter registered")
assert(#adapter.GetContainers() == 0, "guild bank is hidden before opening")

eventHandler(nil, "GUILDBANKFRAME_OPENED")
local containers = adapter.GetContainers()
assert(#containers == 1, "only viewable guild tabs exposed")
assert(containers[1].guildBankTab == 1, "correct tab id")
assert(containers[1].canDeposit == true, "deposit permission captured")
assert(containers[1].numWithdrawals == 5, "withdrawal limit captured")
assert(queried[1] == 1 and not queried[2], "only viewable tab queried")

local info = containers[1].GetItemInfo(1)
assert(info and info.iconFileID == 123 and info.stackCount == 4, "guild item details read")
assert(containers[1].GetItemLink(1):find("9001", 1, true), "guild item hyperlink read")

eventHandler(nil, "GUILDBANKFRAME_CLOSED")
assert(#adapter.GetContainers() == 0, "guild bank hidden after closing")

print("Guild bank tests passed.")
