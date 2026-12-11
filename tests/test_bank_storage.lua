local namespace = {}
local eventHandler
local slotCounts = {
    [6] = 98,
    [7] = 98,
    [8] = 0,
    [9] = 98,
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

Enum = {
    BankType = { Character = 0 },
    BagIndex = {
        CharacterBankTab_1 = 6,
        CharacterBankTab_9 = 14,
    },
}

C_Bank = {
    CanViewBank = function(bankType)
        assert(bankType == Enum.BankType.Character, "character bank type passed")
        return true
    end,
    FetchPurchasedBankTabIDs = function(bankType)
        assert(bankType == Enum.BankType.Character, "character bank tab query")
        return { 6, 7, 9 }
    end,
}

namespace.BAG_INDEX = {
    FIRST_CHARACTER_BANK_TAB = 6,
    LAST_CHARACTER_BANK_TAB = 14,
}
namespace.CONTAINER_KIND = { BANK = "bank" }
namespace.Storage = {
    adapters = {},
    GetNumSlots = function(index)
        return slotCounts[index] or 0
    end,
    RegisterAdapter = function(adapter)
        namespace.Storage.adapters[adapter.id] = adapter
    end,
    Refresh = function() end,
}
namespace.UI = { RefreshIfShown = function() end }

assert(loadfile("Storage/Bank.lua"))("ForeverBetterBags", namespace)

local adapter = namespace.Storage.adapters["character-bank"]
assert(adapter ~= nil, "character bank adapter registered")
assert(#adapter.GetContainers() == 0, "bank is not enumerated before opening")

eventHandler(nil, "BANKFRAME_OPENED")
local containers = adapter.GetContainers()
assert(#containers == 3, "all purchased bank tabs returned")
assert(containers[1].index == 6 and containers[2].index == 7 and containers[3].index == 9,
    "uses purchased tab IDs instead of contiguous guesses")
assert(containers[1].kind == "bank", "bank container kind")

eventHandler(nil, "BANKFRAME_CLOSED")
assert(#adapter.GetContainers() == 0, "bank is removed from live view after closing")

print("Bank storage tests passed.")
