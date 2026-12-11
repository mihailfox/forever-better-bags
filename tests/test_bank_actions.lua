local namespace = {}
local eventHandler
local buttonScripts = {}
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
    SetScript = function(_, scriptName, callback)
        buttonScripts[scriptName] = callback
    end,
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
    AutoDepositItemsIntoBank = function(bankType)
        assert(bankType == 0, "deposits into character bank")
        nativeCalls = nativeCalls + 1
    end,
}
namespace.ADDON_NAME = "ForeverBetterBags"
namespace.Print = function() end
namespace.Storage = { Refresh = function() end }
namespace.UI = { RefreshIfShown = function() end }
namespace.db = { global = { settings = { autoDepositReagents = false } } }

assert(loadfile("UI/BankButton.lua"))("ForeverBetterBags", namespace)
eventHandler(nil, "ADDON_LOADED", "ForeverBetterBags")
assert(buttonVisible == false, "bank button starts hidden")

local success = namespace.BankActions.DepositReagents()
assert(success == true, "manual deposit action succeeds")
assert(nativeCalls == 1, "native bank API called once")

eventHandler(nil, "BANKFRAME_OPENED")
assert(buttonVisible == true, "bank button appears when bank opens")
assert(nativeCalls == 1, "manual mode does not auto-deposit")

namespace.db.global.settings.autoDepositReagents = true
eventHandler(nil, "BANKFRAME_OPENED")
assert(nativeCalls == 2, "automatic mode deposits on bank open")

C_Bank.DoesBankTypeSupportAutoDeposit = function() return false end
local canDeposit = namespace.BankActions.CanAutoDeposit()
assert(canDeposit == false, "unsupported bank auto-deposit is rejected")

eventHandler(nil, "BANKFRAME_CLOSED")
assert(buttonVisible == false, "bank button hides when bank closes")

print("Bank action tests passed.")
