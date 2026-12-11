local _, NS = ...

local bankOpen = false
local bankType = Enum and Enum.BankType and Enum.BankType.Character

local function IsBankAccessible()
    if not bankOpen then
        local frame = _G and _G.BankFrame
        if not (frame and frame.IsShown and frame:IsShown()) then
            return false
        end
    end

    if C_Bank and C_Bank.CanViewBank and bankType ~= nil then
        local ok, canView = pcall(C_Bank.CanViewBank, bankType)
        if not ok or not canView then
            return false
        end
    end
    return true
end

local function GetPurchasedTabIDs()
    if C_Bank and C_Bank.FetchPurchasedBankTabIDs and bankType ~= nil then
        local ok, tabIDs = pcall(C_Bank.FetchPurchasedBankTabIDs, bankType)
        if ok and type(tabIDs) == "table" then
            return tabIDs
        end
    end

    local tabIDs = {}
    local first = NS.BAG_INDEX.FIRST_CHARACTER_BANK_TAB
    local last = NS.BAG_INDEX.LAST_CHARACTER_BANK_TAB
    for containerIndex = first, last do
        if NS.Storage.GetNumSlots(containerIndex) > 0 then
            tabIDs[#tabIDs + 1] = containerIndex
        end
    end
    return tabIDs
end

local function GetCharacterBankContainers()
    if not IsBankAccessible() then
        return {}
    end

    local containers = {}
    for ordinal, containerIndex in ipairs(GetPurchasedTabIDs()) do
        local slotCount = NS.Storage.GetNumSlots(containerIndex)
        if slotCount > 0 then
            containers[#containers + 1] = {
                id = "character-bank-" .. tostring(containerIndex),
                label = "Bank " .. tostring(ordinal),
                index = containerIndex,
                kind = NS.CONTAINER_KIND.BANK,
                bankType = bankType,
                bankTabOrdinal = ordinal,
                order = ordinal,
            }
        end
    end
    return containers
end

NS.Storage.RegisterAdapter({
    id = "character-bank",
    label = "Character Bank",
    GetContainers = GetCharacterBankContainers,
})

local eventFrame = CreateFrame("Frame")
local events = {
    "BANKFRAME_OPENED",
    "BANKFRAME_CLOSED",
    "BANK_TABS_CHANGED",
    "BANK_TAB_SETTINGS_UPDATED",
    "PLAYERBANKSLOTS_CHANGED",
}

for _, event in ipairs(events) do
    eventFrame:RegisterEvent(event)
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = false
    end

    if NS.Storage and NS.Storage.Refresh then
        NS.Storage.Refresh()
    end
    if NS.BaganatorIntegration and NS.BaganatorIntegration.RefreshButtons then
        NS.BaganatorIntegration.RefreshButtons()
    end
end)
