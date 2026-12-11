local ADDON_NAME, NS = ...
NS.ADDON_NAME = ADDON_NAME or "ForeverBetterBags"
NS.ADDON_TITLE = "Forever Better Bags"
NS.VERSION = "0.1.0"
NS.ADDON_ICON = "Interface\\Icons\\INV_Misc_Bag_10"

BINDING_HEADER_FBB = "Forever Better Bags"
BINDING_NAME_FBB_TOGGLE_INVENTORY = "Toggle Inventory Window"
BINDING_NAME_FBB_OPEN_OPTIONS = "Open Options"
BINDING_NAME_FBB_TOGGLE_ITEM_LOCK = "Toggle Item Lock"
BINDING_NAME_FBB_TOGGLE_ITEM_TRASH = "Toggle Item Trash Mark"
BINDING_NAME_FBB_TOGGLE_ITEM_BANK = "Toggle Item Bank Mark"

function NS.Print(message)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cff33aaff[Forever Better Bags]|r " .. tostring(message))
    end
end

function FBB_ToggleInventory()
    if NS.UI and NS.UI.Toggle then
        NS.UI.Toggle()
    elseif NS.Print then
        NS.Print("The inventory window is not available yet.")
    end
end

function FBB_OpenOptions()
    if NS.Options and NS.Options.Open then
        NS.Options.Open()
    elseif NS.Print then
        NS.Print("The options panel is not available yet.")
    end
end

function FBB_ToggleItemFlag(flag)
    if NS.UI and NS.UI.ToggleHoveredItemFlag then
        NS.UI.ToggleHoveredItemFlag(flag)
    elseif NS.Print then
        NS.Print("Hover an item in Forever Better Bags first.")
    end
end

local function PrintHelp()
    NS.Print("Commands:")
    NS.Print("/fbb - open or close the inventory window")
    NS.Print("/fbb scan - scan character bags and report discovered containers")
    NS.Print("/fbb bagtypes - explain detected bag families")
    NS.Print("/fbb options - open addon options (coming in a later phase)")
end

local function HandleSlashCommand(message)
    local command = (message or ""):match("^%s*(.-)%s*$")
    command = command:lower()

    if command == "" or command == "open" then
        if NS.UI and NS.UI.Toggle then
            NS.UI.Toggle()
        else
            PrintHelp()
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
            if NS.UI and NS.UI.RefreshIfShown then
                NS.UI.RefreshIfShown()
            end
        end
    end
end)
