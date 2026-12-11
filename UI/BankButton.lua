local _, NS = ...

NS.BankActions = NS.BankActions or {}

local function GetCharacterBankType()
    return Enum and Enum.BankType and Enum.BankType.Character
end

local function IsPlayerBagItem(item)
    return item.containerKind == NS.CONTAINER_KIND.BACKPACK
        or item.containerKind == NS.CONTAINER_KIND.NORMAL_BAG
        or item.containerKind == NS.CONTAINER_KIND.REAGENT_BAG
        or item.containerKind == NS.CONTAINER_KIND.KEYRING
end

local function IsItemProtected(item)
    if item.lockedByClient then
        return true
    end
    local state = NS.ItemManager and NS.ItemManager.GetState(item) or item.state or 0
    return state == NS.ItemManager.STATE.LOCKED or state == NS.ItemManager.STATE.TRASH
end

local function IsEligibleForCharacterBank(item, bankType)
    if not ItemLocation or not ItemLocation.CreateFromBagAndSlot
        or not C_Bank or not C_Bank.IsItemAllowedInBankType then
        return nil
    end

    local locationOK, itemLocation = pcall(
        ItemLocation.CreateFromBagAndSlot,
        ItemLocation,
        item.containerIndex,
        item.slotIndex
    )
    if not locationOK or not itemLocation then
        return nil
    end

    local allowedOK, allowed = pcall(C_Bank.IsItemAllowedInBankType, bankType, itemLocation)
    if not allowedOK then
        return nil
    end
    return allowed and true or false
end

local function HasProtectedEligibleItems(bankType)
    if not NS.Storage or type(NS.Storage.Refresh) ~= "function" then
        return true, "Inventory state is unavailable; refusing bulk deposit."
    end

    NS.Storage.Refresh()
    for _, item in ipairs(NS.Storage.items or {}) do
        if IsPlayerBagItem(item) and IsItemProtected(item) then
            local eligible = IsEligibleForCharacterBank(item, bankType)
            if eligible ~= false then
                return true,
                    "A locked or trash-marked item may be eligible for bank deposit. "
                    .. "Clear its management flag before using bulk deposit."
            end
        end
    end

    return false
end

function NS.BankActions.CanAutoDeposit()
    local bankType = GetCharacterBankType()
    if bankType == nil or not C_Bank or not C_Bank.AutoDepositItemsIntoBank then
        return false, "The Forever bank auto-deposit API is unavailable."
    end

    if C_Bank.DoesBankTypeSupportAutoDeposit then
        local ok, supported = pcall(C_Bank.DoesBankTypeSupportAutoDeposit, bankType)
        if not ok or not supported then
            return false, "The character bank does not support auto-deposit."
        end
    end

    local hasProtectedItems, reason = HasProtectedEligibleItems(bankType)
    if hasProtectedItems then
        return false, reason
    end

    return true
end

function NS.BankActions.DepositReagents()
    local canDeposit, reason = NS.BankActions.CanAutoDeposit()
    if not canDeposit then
        return false, reason
    end

    local ok = pcall(C_Bank.AutoDepositItemsIntoBank, GetCharacterBankType())
    if not ok then
        return false, "The bank auto-deposit request failed."
    end

    return true
end

local function CreateBankButton()
    local parent = _G.Baganator_SingleViewBankViewFrame
        or _G.Baganator_CategoryViewBankViewFrame
        or BankFrame
    if NS.BankActions.button or not parent then
        return NS.BankActions.button
    end

    local button = CreateFrame(
        "Button",
        "ForeverBetterBagsDepositReagentsButton",
        parent,
        "UIPanelButtonTemplate"
    )
    button:SetSize(132, 24)
    button:SetText("Deposit Reagents")
    button:SetPoint("TOPRIGHT", BankFrame, "TOPRIGHT", -42, -32)
    button:SetFrameLevel(BankFrame:GetFrameLevel() + 10)
    button:SetScript("OnClick", function()
        local success, reason = NS.BankActions.DepositReagents()
        if success then
            NS.Print("Requested reagent deposit using Forever's native character-bank auto-deposit.")
            if NS.Storage and NS.Storage.Refresh then
                NS.Storage.Refresh()
            end
            if NS.BaganatorIntegration and NS.BaganatorIntegration.RefreshButtons then
                NS.BaganatorIntegration.RefreshButtons()
            end
        else
            NS.Print(reason or "Unable to deposit reagents.")
        end
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Deposit Reagents")
        GameTooltip:AddLine(
            "Uses Forever's native character-bank auto-deposit. Items follow the bank's deposit rules.",
            0.75, 0.82, 0.9, true
        )
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    button:Hide()

    NS.BankActions.button = button
    return button
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("BANKFRAME_OPENED")
eventFrame:RegisterEvent("BANKFRAME_CLOSED")

eventFrame:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" and loadedAddon ~= NS.ADDON_NAME then
        return
    end

    local button = CreateBankButton()
    if not button then
        return
    end

    if event == "BANKFRAME_OPENED" then
        button:Show()
        local settings = NS.db and NS.db.global and NS.db.global.settings
        if settings and settings.autoDepositBankItems then
            local success, reason = NS.BankActions.DepositReagents()
            if not success then
                NS.Print(reason or "Automatic reagent deposit could not be started.")
            else
                if NS.Storage and NS.Storage.Refresh then
                    NS.Storage.Refresh()
                end
                if NS.BaganatorIntegration and NS.BaganatorIntegration.RefreshButtons then
                    NS.BaganatorIntegration.RefreshButtons()
                end
            end
        end
    elseif event == "BANKFRAME_CLOSED" then
        button:Hide()
    end
end)
