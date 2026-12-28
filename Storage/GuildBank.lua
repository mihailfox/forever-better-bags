local _, NS = ...

local guildBankOpen = false
local queriedTabs = {}
local MAX_GUILD_BANK_SLOTS_PER_TAB = 98

local function IsGuildBankEnabled()
    if C_GuildBank and C_GuildBank.IsGuildBankEnabled then
        local ok, enabled = pcall(C_GuildBank.IsGuildBankEnabled)
        return ok and enabled
    end
    return type(GetNumGuildBankTabs) == "function"
        and type(GetGuildBankTabInfo) == "function"
        and type(GetGuildBankItemInfo) == "function"
end

local function GetGuildBankTabContainers()
    if not guildBankOpen or not IsGuildBankEnabled() then
        return {}
    end
    if type(GetNumGuildBankTabs) ~= "function"
        or type(GetGuildBankTabInfo) ~= "function"
        or type(GetGuildBankItemInfo) ~= "function" then
        return {}
    end

    local tabCount = tonumber(GetNumGuildBankTabs()) or 0
    local containers = {}

    for tabIndex = 1, tabCount do
        local name, icon, isViewable, canDeposit, numWithdrawals, remainingWithdrawals =
            GetGuildBankTabInfo(tabIndex)

        if isViewable then
            if not queriedTabs[tabIndex] and type(QueryGuildBankTab) == "function" then
                QueryGuildBankTab(tabIndex)
                queriedTabs[tabIndex] = true
            end

            containers[#containers + 1] = {
                id = "guild-bank-" .. tostring(tabIndex),
                label = name and name ~= "" and name or ("Guild Tab " .. tostring(tabIndex)),
                index = nil,
                guildBankTab = tabIndex,
                kind = NS.CONTAINER_KIND.GUILD_BANK_TAB,
                slotCount = MAX_GUILD_BANK_SLOTS_PER_TAB,
                bagFamily = 0,
                icon = icon,
                canView = true,
                canDeposit = canDeposit and true or false,
                numWithdrawals = tonumber(numWithdrawals) or 0,
                remainingWithdrawals = tonumber(remainingWithdrawals) or 0,
                order = tabIndex,
                GetItemInfo = function(slotIndex)
                    local texture, count, locked, isFiltered, quality =
                        GetGuildBankItemInfo(tabIndex, slotIndex)

                    if not texture then
                        return nil
                    end

                    return {
                        iconFileID = texture,
                        stackCount = count,
                        locked = locked,
                        isFiltered = isFiltered,
                        quality = quality,
                    }
                end,
                GetItemLink = function(slotIndex)
                    if type(GetGuildBankItemLink) == "function" then
                        return GetGuildBankItemLink(tabIndex, slotIndex)
                    end
                    return nil
                end,
            }
        end
    end

    return containers
end

NS.Storage.RegisterAdapter({
    id = "guild-bank",
    label = "Guild Bank",
    GetContainers = GetGuildBankTabContainers,
})

local eventFrame = CreateFrame("Frame")
local events = {
    "GUILDBANKFRAME_OPENED",
    "GUILDBANKFRAME_CLOSED",
    "GUILDBANK_UPDATE_TABS",
    "GUILDBANKBAGSLOTS_CHANGED",
    "GUILDBANK_ITEM_LOCK_CHANGED",
    "GUILD_ROSTER_UPDATE",
}

for _, event in ipairs(events) do
    eventFrame:RegisterEvent(event)
end

eventFrame:SetScript("OnEvent", function(_, event)
    if event == "GUILDBANKFRAME_OPENED" then
        guildBankOpen = true
        queriedTabs = {}
    elseif event == "GUILDBANKFRAME_CLOSED" then
        guildBankOpen = false
        queriedTabs = {}
    elseif event == "GUILDBANK_UPDATE_TABS" or event == "GUILD_ROSTER_UPDATE" then
        queriedTabs = {}
    end

    if NS.Storage and NS.Storage.Refresh then
        NS.Storage.Refresh()
    end
    if NS.BaganatorIntegration and NS.BaganatorIntegration.RefreshButtons then
        NS.BaganatorIntegration.RefreshButtons()
    end
end)
