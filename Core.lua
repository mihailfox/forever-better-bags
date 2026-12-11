local ADDON_NAME, NS = ...
NS.ADDON_NAME = ADDON_NAME or "ForeverBetterBags"
NS.ADDON_TITLE = "Forever Better Bags"
NS.VERSION = "0.1.0"
NS.ADDON_ICON = "Interface\\Icons\\INV_Misc_Bag_10"

BINDING_HEADER_FBB = "Better Bags"
BINDING_NAME_FBB_CYCLE_ITEM_STATE = "Cycle Item State"
BINDING_NAME_FBB_TOGGLE_TRASH_STATE = "Toggle Trash State"

function NS.Print(message)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cff33aaff[Forever Better Bags]|r " .. tostring(message))
    end
end

function FBB_CycleItemState()
    if NS.BaganatorIntegration and NS.BaganatorIntegration.CycleHoveredItemState then
        NS.BaganatorIntegration.CycleHoveredItemState()
    else
        NS.Print("Baganator integration is not available.")
    end
end

function FBB_ToggleTrashState()
    if NS.BaganatorIntegration and NS.BaganatorIntegration.ToggleHoveredItemTrashState then
        NS.BaganatorIntegration.ToggleHoveredItemTrashState()
    else
        NS.Print("Baganator integration is not available.")
    end
end

local function PrintHelp()
    NS.Print("Commands:")
    NS.Print("/fbb - toggle Baganator's combined backpack view")
    NS.Print("/fbb scan - scan character bags and report discovered containers")
    NS.Print("/fbb bagtypes - explain detected bag families")
    NS.Print("/fbb options - open addon options (coming in a later phase)")
end

local function HandleSlashCommand(message)
    local command = (message or ""):match("^%s*(.-)%s*$")
    command = command:lower()

    if command == "" or command == "open" then
        local integration = NS.BaganatorIntegration
        local view = Baganator and Baganator.ViewManagement
            and Baganator.ViewManagement.GetBackpackFrame
            and Baganator.ViewManagement.GetBackpackFrame()
        local callbacks = Baganator and Baganator.CallbackRegistry
        if view and callbacks then
            if view:IsShown() then
                callbacks:TriggerEvent("BagHide")
            else
                callbacks:TriggerEvent("BagShow")
            end
        elseif integration and not integration.initialized then
            NS.Print("Baganator is required for the combined inventory UI.")
        else
            NS.Print("Baganator's combined backpack view is unavailable.")
        end
    elseif command == "help" then
        PrintHelp()
    elseif command == "scan" then
        if NS.Storage and NS.Storage.Refresh then
            local containers, itemCount = NS.Storage.Refresh()
            NS.Print(string.format("Scanned %d supported containers; found %d occupied slots.", containers, itemCount))
            if NS.Storage.PrintSummary then
                NS.Storage.PrintSummary()
            end
            if NS.BaganatorIntegration and NS.BaganatorIntegration.RefreshButtons then
                NS.BaganatorIntegration.RefreshButtons()
            end
        else
            NS.Print("Storage scanner is not initialized.")
        end
    elseif command == "bagtypes" then
        if NS.Item and NS.Item.PrintFamilyReference then
            NS.Item.PrintFamilyReference()
        end
    elseif command == "options" then
        if NS.Options and NS.Options.Open then
            NS.Options.Open()
        else
            NS.Print("Options UI is not available yet.")
        end
    else
        PrintHelp()
    end
end

SLASH_FOREVERBETTERBAGS1 = "/fbb"
SlashCmdList = SlashCmdList or {}
SlashCmdList.FOREVERBETTERBAGS = HandleSlashCommand

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("BAG_UPDATE")
eventFrame:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" then
        if loadedAddon ~= ADDON_NAME then
            return
        end
        NS.Database.Initialize()
        NS.Print("loaded. Type /fbb for commands.")
    elseif event == "PLAYER_ENTERING_WORLD" or event == "BAG_UPDATE" then
        if NS.Storage and NS.Storage.Refresh then
            NS.Storage.Refresh()
            if NS.BaganatorIntegration and NS.BaganatorIntegration.RefreshButtons then
                NS.BaganatorIntegration.RefreshButtons()
            end
        end
    end
end)
