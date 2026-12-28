local namespace = {}
local eventHandler
local buttonVisible = false
local nativeCalls = 0

local bankFrame = {
    GetFrameLevel = function() return 1 end,
}

local button = {
    SetSize = function() end,
    SetText = function() end,
    SetPoint = function() end,
    SetFrameLevel = function() end,
    SetScript = function() end,
    Hide = function() buttonVisible = false end,
    Show = function() buttonVisible = true end,
}

CreateFrame = function(_, name)
    if name == "ForeverBetterBagsDepositReagentsButton" then
        return button
    end
    return {
        RegisterEvent = function() end,
        SetScript = function(_, event, callback)
            if event == "OnEvent" then
                eventHandler = callback
            end
        end,
    }
end

BankFrame = bankFrame
Enum = { BankType = { Character = 0 } }
C_Bank = {
    DoesBankTypeSupportAutoDeposit = function(bankType)
        assert(bankType == 0, "checks character bank")
        return true
    end,
    IsItemAllowedInBankType = function(bankType, itemLocation)
        assert(bankType == 0, "checks eligibility for character bank")
        assert(itemLocation ~= nil, "creates item location")
        return true
    end,
    AutoDepositItemsIntoBank = function(bankType)
        assert(bankType == 0, "deposits into character bank")
        nativeCalls = nativeCalls + 1
    end,
}
ItemLocation = {
    CreateFromBagAndSlot = function(_, bagIndex, slotIndex)
        return { bagIndex = bagIndex, slotIndex = slotIndex }
    end,
}
namespace.ADDON_NAME = "ForeverBetterBags"
namespace.Print = function() end
namespace.CONTAINER_KIND = {
    BACKPACK = "backpack",
    NORMAL_BAG = "normal_bag",
    REAGENT_BAG = "reagent_bag",
    KEYRING = "keyring",
}
namespace.Storage = {
    items = {},
    Refresh = function() end,
}
namespace.ItemManager = {
    STATE = { LOCKED = 1, TO_BANK = 2, TRASH = 3 },
    GetState = function(item) return item.state or 0 end,
}
namespace.UI = { RefreshIfShown = function() end }
namespace.db = { global = { settings = { autoDepositBankItems = false } } }

assert(loadfile("UI/BankButton.lua"))("ForeverBetterBags", namespace)
eventHandler(nil, "ADDON_LOADED", "ForeverBetterBags")
assert(buttonVisible == false, "bank button starts hidden")

local success = namespace.BankActions.DepositReagents()
assert(success == true, "manual deposit action succeeds")
assert(nativeCalls == 1, "native bank API called once")

eventHandler(nil, "BANKFRAME_OPENED")
assert(buttonVisible == true, "bank button appears when bank opens")
assert(nativeCalls == 1, "manual mode does not auto-deposit")

namespace.db.global.settings.autoDepositBankItems = true
eventHandler(nil, "BANKFRAME_OPENED")
assert(nativeCalls == 2, "automatic mode deposits on bank open")

C_Bank.DoesBankTypeSupportAutoDeposit = function() return false end
local canDeposit = namespace.BankActions.CanAutoDeposit()
assert(canDeposit == false, "unsupported bank auto-deposit is rejected")

C_Bank.DoesBankTypeSupportAutoDeposit = function() return true end
namespace.Storage.items = {
    {
        key = "locked-item",
        containerKind = "backpack",
        containerIndex = 0,
        slotIndex = 1,
        state = 1,
    },
}
local protectedDeposit, protectedReason = namespace.BankActions.CanAutoDeposit()
assert(protectedDeposit == false, "locked eligible item blocks bulk deposit")
assert(protectedReason and protectedReason:find("locked", 1, true), "locked item reason returned")

local depositAfterLock = namespace.BankActions.DepositReagents()
assert(depositAfterLock == false, "locked item blocks actual deposit operation")
assert(nativeCalls == 2, "native deposit API is not called with locked items")

namespace.Storage.items[1].state = 3
local trashDeposit = namespace.BankActions.CanAutoDeposit()
assert(trashDeposit == false, "trash-marked eligible item blocks bulk deposit")

C_Bank.IsItemAllowedInBankType = function() return false end
local excludedDeposit = namespace.BankActions.CanAutoDeposit()
assert(excludedDeposit == true, "protected item explicitly excluded by bank flags does not block deposit")

C_Bank.IsItemAllowedInBankType = nil
namespace.Storage.items[1].state = 1
local unknownEligibilityDeposit = namespace.BankActions.CanAutoDeposit()
assert(unknownEligibilityDeposit == false, "unknown eligibility conservatively blocks protected item")

namespace.Storage.Refresh = nil
local missingInventoryDeposit = namespace.BankActions.CanAutoDeposit()
assert(missingInventoryDeposit == false, "missing inventory state blocks bulk deposit")

eventHandler(nil, "BANKFRAME_CLOSED")
assert(buttonVisible == false, "bank button hides when bank closes")

print("Bank action tests passed.")
