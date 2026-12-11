local _, NS = ...

NS.UI = NS.UI or {}

local FRAME_WIDTH = 610
local FRAME_HEIGHT = 520
local SLOT_SIZE = 44
local SLOT_GAP = 6
local GRID_COLUMNS = 10

local function SetPanelBackdrop(frame, backgroundAlpha)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0.025, 0.035, 0.055, backgroundAlpha or 0.96)
    frame:SetBackdropBorderColor(0.24, 0.34, 0.46, 0.95)
end

local function CreateTextButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, height or 24)
    button:SetText(text)
    return button
end

local function GetItemName(item)
    if item.name and item.name ~= "" then
        return item.name
    end
    if item.itemLink and GetItemInfo then
        local name = GetItemInfo(item.itemLink)
        if name then
            item.name = name
            return name
        end
    end
    return item.itemLink or ("Item " .. tostring(item.itemID or "?"))
end

local function ItemMatchesFilter(item, filter, searchText)
    local state = NS.ItemManager.GetState(item)
    if filter == "locked" and state ~= NS.ItemManager.STATE.LOCKED then
        return false
    elseif filter == "trash" and state ~= NS.ItemManager.STATE.TRASH then
        return false
    elseif filter == "toBank" and state ~= NS.ItemManager.STATE.TO_BANK then
        return false
    end

    if searchText ~= "" then
        local name = GetItemName(item):lower()
        if not name:find(searchText, 1, true) then
            return false
        end
    end
    return true
end

local function GetVisibleSlots()
    local frame = NS.UI.frame
    local filter = frame.selectedFilter or "all"
    local searchText = (frame.searchBox and frame.searchBox:GetText() or ""):lower()
    local selectedContainer = frame.selectedContainer or "all"
    local visible = {}

    for _, container in ipairs(NS.Storage.containers) do
        if selectedContainer == "all" or selectedContainer == container.id then
            if selectedContainer == "all" and filter == "all" and searchText == "" then
                -- The combined view is a compact list of occupied slots.
                for _, item in ipairs(container.items or {}) do
                    visible[#visible + 1] = { item = item, container = container }
                end
            elseif selectedContainer ~= "all" and filter == "all" and searchText == "" then
                local bySlot = {}
                for _, item in ipairs(container.items or {}) do
                    bySlot[item.slotIndex] = item
                end
                for slotIndex = 1, (container.slotCount or 0) do
                    visible[#visible + 1] = {
                        item = bySlot[slotIndex],
                        empty = bySlot[slotIndex] == nil,
                        slotIndex = slotIndex,
                        container = container,
                    }
                end
            else
                for _, item in ipairs(container.items or {}) do
                    if ItemMatchesFilter(item, filter, searchText) then
                        visible[#visible + 1] = { item = item, container = container }
                    end
                end
            end
        end
    end

    return visible
end

local function RefreshFilterButtons()
    local frame = NS.UI.frame
    for filter, button in pairs(frame.filterButtons) do
        if filter == frame.selectedFilter then
            button:SetNormalFontObject("GameFontHighlight")
        else
            button:SetNormalFontObject("GameFontNormal")
        end
    end
end

local function RefreshContainerButtons()
    local frame = NS.UI.frame
    local selectedExists = frame.selectedContainer == "all"
    for _, container in ipairs(NS.Storage.containers) do
        if container.id == frame.selectedContainer then
            selectedExists = true
            break
        end
    end
    if not selectedExists then
        frame.selectedContainer = "all"
    end

    for _, button in ipairs(frame.containerButtons) do
        button:Hide()
        button:SetParent(nil)
    end
    wipe(frame.containerButtons)

    local function AddContainerButton(id, label, order)
        local button = CreateTextButton(frame.containerContent, label, 66, 24)
        button:SetPoint("TOPLEFT", frame.containerContent, "TOPLEFT", (order - 1) * 70, 0)
        button:SetScript("OnClick", function()
            frame.selectedContainer = id
            RefreshContainerButtons()
            NS.UI.RefreshGrid()
        end)

        if frame.selectedContainer == id then
            button:SetNormalFontObject("GameFontHighlight")
        else
            button:SetNormalFontObject("GameFontNormal")
        end
        frame.containerButtons[#frame.containerButtons + 1] = button
    end

    AddContainerButton("all", "All Bags", 1)
    local order = 2
    for _, container in ipairs(NS.Storage.containers) do
        local shortLabels = {
            ["Quiver / arrow bag"] = "Quiver",
            ["Ammo pouch"] = "Ammo",
            ["Soul bag / pouch"] = "Soul Bag",
            ["Leatherworking bag"] = "Leather",
            ["Inscription bag"] = "Inscription",
            ["Herb bag / pouch"] = "Herbs",
            ["Enchanting bag"] = "Enchanting",
            ["Engineering bag"] = "Engineering",
            ["Keyring-compatible storage"] = "Keys",
            ["Gem bag"] = "Gems",
            ["Mining bag"] = "Mining",
            ["Fishing bag / tackle box"] = "Fishing",
            ["Cooking bag"] = "Cooking",
            ["Alchemy bag"] = "Alchemy",
            ["Blacksmithing bag"] = "Smithing",
            ["First Aid bag"] = "First Aid",
            ["Jewelcrafting bag"] = "Jewelcraft",
            ["Skinning bag"] = "Skinning",
            ["Tailoring bag"] = "Tailoring",
            ["Reagent bag"] = "Reagents",
        }
        local label = shortLabels[container.bagKind] or container.label
        if #label > 10 then
            label = label:sub(1, 9) .. "."
        end
        AddContainerButton(container.id, label, order)
        order = order + 1
    end

    frame.containerContent:SetWidth(math.max(1, ((order - 2) * 70) + 66))
    frame.containerContent:SetHeight(24)
    frame.containerScroll:SetHorizontalScroll(0)
end

local function HideContextMenu()
    if NS.UI.contextMenu then
        NS.UI.contextMenu:Hide()
    end
end

local function OpenItemContextMenu(item, anchor)
    HideContextMenu()

    local menu = NS.UI.contextMenu
    if not menu then
        menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        menu:SetSize(190, 182)
        menu:SetFrameStrata("DIALOG")
        menu:SetClampedToScreen(true)
        SetPanelBackdrop(menu, 0.99)
        NS.UI.contextMenu = menu

        menu.buttons = {}
        local actions = {
            { action = "cycle", label = "Cycle State (0 → 1 → 2 → 0)" },
            { action = "trash", label = "Toggle Trash State (3)" },
        }

        for index, action in ipairs(actions) do
            local actionName = action.action
            local label = action.label
            local button = CreateTextButton(menu, label, 166, 23)
            button:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -9 - ((index - 1) * 25))
            button:SetScript("OnClick", function(self)
                if self.item then
                    if actionName == "cycle" then
                        NS.ItemManager.CycleState(self.item)
                    else
                        NS.ItemManager.ToggleTrashState(self.item)
                    end
                    local stateInfo = NS.ItemManager.GetStateInfo(self.item)
                    NS.Print(string.format(
                        "%s: state %d (%s).",
                        GetItemName(self.item),
                        stateInfo.value,
                        stateInfo.label
                    ))
                    HideContextMenu()
                    NS.UI.RefreshGrid()
                    NS.UI.RefreshFooter()
                end
            end)
            menu.buttons[index] = button
        end

        local clearButton = CreateTextButton(menu, "Reset State (0)", 166, 23)
        clearButton:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -61)
        clearButton:SetScript("OnClick", function(self)
            if self.item then
                NS.ItemManager.ClearFlags(self.item)
                HideContextMenu()
                NS.UI.RefreshGrid()
                NS.UI.RefreshFooter()
            end
        end)
        menu.clearButton = clearButton

        menu.depositButtons = {}

        local withdrawButton = CreateTextButton(menu, "Withdraw to Bags", 166, 23)
        withdrawButton:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -136)
        withdrawButton:SetScript("OnClick", function(self)
            if self.item and self.item.guildBankTab and NS.GuildBankTransfer then
                local ok, message = NS.GuildBankTransfer.Withdraw(
                    self.item.guildBankTab, self.item.slotIndex
                )
                NS.Print(message or (ok and "Withdrawal requested." or "Guild-bank withdrawal failed."))
                HideContextMenu()
                NS.Storage.Refresh()
                NS.UI.Refresh()
            end
        end)
        menu.withdrawButton = withdrawButton
    end

    for _, button in ipairs(menu.buttons) do
        button.item = item
    end
    menu.clearButton.item = item

    local depositTabs = {}
    if item.containerKind ~= NS.CONTAINER_KIND.GUILD_BANK_TAB and NS.GuildBankTransfer then
        for _, container in ipairs(NS.Storage.containers or {}) do
            if container.guildBankTab and container.canDeposit then
                depositTabs[#depositTabs + 1] = container
            end
        end
    end

    for index, container in ipairs(depositTabs) do
        local button = menu.depositButtons[index]
        if not button then
            button = CreateTextButton(menu, "", 166, 23)
            button:SetScript("OnClick", function(self)
                if self.item and self.tab and NS.GuildBankTransfer then
                    local ok, message = NS.GuildBankTransfer.Deposit(self.item, self.tab)
                    NS.Print(message or (ok and "Deposit requested." or "Guild-bank deposit failed."))
                    HideContextMenu()
                    NS.Storage.Refresh()
                    NS.UI.Refresh()
                end
            end)
            menu.depositButtons[index] = button
        end
        button:SetText("Deposit: " .. tostring(container.label or ("Tab " .. container.guildBankTab)))
        button.item = item
        button.tab = container.guildBankTab
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -111 - ((index - 1) * 25))
        button:Show()
    end
    for index = #depositTabs + 1, #menu.depositButtons do
        menu.depositButtons[index]:Hide()
    end

    menu.withdrawButton:ClearAllPoints()
    menu.withdrawButton:SetPoint("TOPLEFT", menu, "TOPLEFT", 12, -111 - (#depositTabs * 25))
    if item.containerKind == NS.CONTAINER_KIND.GUILD_BANK_TAB and NS.GuildBankTransfer then
        menu.withdrawButton:Show()
    else
        menu.withdrawButton:Hide()
    end
    menu.withdrawButton.item = item
    menu:SetHeight(145 + (#depositTabs * 25))
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, 0)
    menu:Show()
end

local function CreateItemButton(parent)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(SLOT_SIZE, SLOT_SIZE)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(0.04, 0.05, 0.07, 1)
    button:SetBackdropBorderColor(0.25, 0.29, 0.34, 1)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
    button.icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)

    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)

    button.stateBadge = CreateFrame("Frame", nil, button, "BackdropTemplate")
    button.stateBadge:EnableMouse(false)
    button.stateBadge:SetSize(16, 16)
    button.stateBadge:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1)
    button.stateBadge:SetFrameLevel(button:GetFrameLevel() + 3)
    button.stateBadge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 5,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })

    button.stateBadgeText = button.stateBadge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.stateBadgeText:SetPoint("CENTER", button.stateBadge, "CENTER", 0, 0)
    button.stateBadgeText:SetTextColor(1, 1, 1, 1)

    button.slotLabel = button:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    button.slotLabel:SetPoint("CENTER", button, "CENTER", 0, 0)

    button:SetScript("OnEnter", function(self)
        NS.UI.hoveredItemButton = self.item and self or nil
        if self.item and NS.UI.ShowItemTooltip then
            NS.UI.ShowItemTooltip(self)
        end
    end)
    button:SetScript("OnLeave", function(self)
        if NS.UI.hoveredItemButton == self then
            NS.UI.hoveredItemButton = nil
            if GameTooltip then
                if NS.UI.ResetItemTooltip then
                    NS.UI.ResetItemTooltip(GameTooltip)
                end
                GameTooltip:Hide()
            end
        end
    end)
    button:SetScript("OnClick", function(self, mouseButton)
        local slot = self.slot
        local item = self.item
        if mouseButton == "RightButton" then
            if item then OpenItemContextMenu(item, self) end
            return
        end
        if mouseButton ~= "LeftButton" or not slot then return end

        local container = slot.container
        if item then
            for _, candidate in ipairs(NS.Storage.containers or {}) do
                if candidate.id == item.containerID then
                    container = candidate
                    break
                end
            end
        end
        if not container then return end

        if item then
            local canMove, moveReason = NS.ItemManager.CanMove(item)
            if not canMove then
                NS.Print(moveReason or "This item is locked.")
                return
            end
        end

        if item and IsModifiedClick and IsModifiedClick("SPLITSTACK") then
            local opened, splitError = NS.StackSplit.Open(
                item, container, slot.slotIndex or item.slotIndex, self
            )
            if not opened and splitError then
                NS.Print(splitError)
            end
            return
        end

        local ok, err
        if container.kind == NS.CONTAINER_KIND.GUILD_BANK_TAB then
            if type(PickupGuildBankItem) ~= "function" then
                NS.Print("Guild-bank pickup is not exposed by this client.")
                return
            end
            ok, err = pcall(PickupGuildBankItem, container.guildBankTab, slot.slotIndex or item.slotIndex)
        else
            local pickup = C_Container and C_Container.PickupContainerItem or PickupContainerItem
            if not pickup then
                NS.Print("Native container pickup is unavailable.")
                return
            end
            ok, err = pcall(pickup, container.index, slot.slotIndex or item.slotIndex)
        end
        if not ok then NS.Print("Item interaction failed: " .. tostring(err)) end
        NS.Storage.Refresh()
        NS.UI.RefreshIfShown()
    end)

    return button
end

local function RenderItemButton(button, slot)
    local item = slot and slot.item
    button.item = item
    button.slot = slot
    button.icon:SetTexture(item and item.icon or nil)
    button.count:SetText(item and item.count and item.count > 1 and item.count or "")
    button.slotLabel:SetText(slot and slot.empty and tostring(slot.slotIndex) or "")

    if not item then
        button.stateBadge:Hide()
        button:SetBackdropBorderColor(0.20, 0.23, 0.28, 0.8)
        button:SetBackdropColor(0.025, 0.03, 0.04, 0.8)
        return
    end

    local settings = NS.db and NS.db.global and NS.db.global.settings
    local showIndicators = not settings or settings.showManagementIndicators ~= false
    local stateInfo = NS.ItemManager.GetStateInfo(item)
    button.stateBadgeText:SetText(tostring(stateInfo.value))
    button.stateBadge:SetBackdropColor(
        stateInfo.red,
        stateInfo.green,
        stateInfo.blue,
        stateInfo.value == 0 and 0.62 or 0.96
    )
    if showIndicators then
        button.stateBadge:Show()
    else
        button.stateBadge:Hide()
    end

    if item.quality and GetItemQualityColor then
        local red, green, blue = GetItemQualityColor(item.quality)
        button:SetBackdropBorderColor(red, green, blue, 1)
    else
        button:SetBackdropBorderColor(0.25, 0.29, 0.34, 1)
    end
    button:SetBackdropColor(0.04, 0.05, 0.07, 1)
end

local function CreateFrameUI()
    if NS.UI.frame then
        return NS.UI.frame
    end

    local frame = CreateFrame("Frame", "ForeverBetterBagsFrame", UIParent, "BackdropTemplate")
    frame:SetSize(FRAME_WIDTH, FRAME_HEIGHT)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)
    frame:SetScript("OnHide", function()
        HideContextMenu()
        NS.UI.hoveredItemButton = nil
    end)
    SetPanelBackdrop(frame, 0.97)

    local accent = frame:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetVertexColor(0.20, 0.62, 0.92, 1)
    accent:SetSize(3, 34)
    accent:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -14)

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", accent, "RIGHT", 10, 0)
    title:SetText(NS.ADDON_TITLE)
    title:SetTextColor(1, 0.82, 0.35)

    local subtitle = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("LEFT", title, "RIGHT", 12, 0)
    subtitle:SetText("Inventory Manager")
    subtitle:SetTextColor(0.65, 0.72, 0.82)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    frame.containerButtons = {}
    frame.filterButtons = {}
    frame.selectedContainer = "all"
    frame.selectedFilter = "all"

    local containerScroll = CreateFrame("ScrollFrame", nil, frame)
    containerScroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -52)
    containerScroll:SetSize(FRAME_WIDTH - 36, 24)
    containerScroll:EnableMouseWheel(true)

    local containerContent = CreateFrame("Frame", nil, containerScroll)
    containerContent:SetSize(FRAME_WIDTH - 36, 24)
    containerScroll:SetScrollChild(containerContent)
    containerScroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetHorizontalScroll() or 0
        local maximum = self:GetHorizontalScrollRange() or 0
        self:SetHorizontalScroll(math.max(0, math.min(maximum, current - (delta * 70))))
    end)
    frame.containerScroll = containerScroll
    frame.containerContent = containerContent

    local filters = {
        { key = "all", label = "All", width = 52 },
        { key = "locked", label = "Locked", width = 66 },
        { key = "trash", label = "Trash", width = 62 },
        { key = "toBank", label = "To Bank", width = 72 },
    }
    local xOffset = 18
    for _, filter in ipairs(filters) do
        local filterKey = filter.key
        local label = filter.label
        local width = filter.width
        local button = CreateTextButton(frame, label, width, 23)
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", xOffset, -86)
        button:SetScript("OnClick", function()
            frame.selectedFilter = filterKey
            RefreshFilterButtons()
            NS.UI.RefreshGrid()
        end)
        frame.filterButtons[filter.key] = button
        xOffset = xOffset + width + 5
    end

    local searchBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    searchBox:SetSize(205, 23)
    searchBox:SetAutoFocus(false)
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -36, -86)
    searchBox:SetTextInsets(5, 5, 0, 0)
    searchBox:SetScript("OnTextChanged", function()
        NS.UI.RefreshGrid()
    end)
    frame.searchBox = searchBox

    local searchLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    searchLabel:SetPoint("BOTTOMLEFT", searchBox, "TOPLEFT", 0, 3)
    searchLabel:SetText("Search")

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -121)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -34, 58)
    scroll:EnableMouseWheel(true)

    local grid = CreateFrame("Frame", nil, scroll)
    grid:SetSize(520, 200)
    scroll:SetScrollChild(grid)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0
        local maximum = self:GetVerticalScrollRange() or 0
        self:SetVerticalScroll(math.max(0, math.min(maximum, current - (delta * 45))))
    end)

    frame.scrollFrame = scroll
    frame.grid = grid
    frame.itemButtons = {}

    local footer = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 19)
    footer:SetJustifyH("LEFT")
    frame.footer = footer

    local transferButton = CreateTextButton(frame, "Transfer Marked", 124, 26)
    transferButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 12)
    transferButton:SetScript("OnClick", function()
        if not NS.Transfer or not NS.Transfer.TransferMarkedToBank then
            NS.Print("The bank-transfer module is not available.")
            return
        end

        local success, result = NS.Transfer.TransferMarkedToBank()
        if not success then
            NS.Print(result or "Bank transfer could not be started.")
            return
        end

        NS.Print(string.format(
            "Bank transfer: %d stack(s), %d item(s) moved; %d partial stack(s), %d skipped.",
            result.moved or 0,
            result.movedCount or 0,
            result.partial or 0,
            result.skipped or 0
        ))
        if result.errors and #result.errors > 0 then
            NS.Print(result.errors[1])
            if #result.errors > 1 then
                NS.Print(string.format("%d additional item(s) were skipped.", #result.errors - 1))
            end
        end

        NS.UI.Refresh()
    end)
    frame.transferButton = transferButton

    transferButton:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Transfer Marked Items")
        GameTooltip:AddLine(
            "Moves unlocked, non-trash marked items into compatible partial stacks first, "
                .. "then empty character-bank slots. Any remainder is returned to its source slot. "
                .. "Open your personal bank first.",
            0.75, 0.82, 0.9, true
        )
        GameTooltip:Show()
    end)
    transferButton:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    NS.UI.frame = frame
    frame:HookScript("OnHide", function()
        if NS.UI.hoveredItemButton then
            NS.UI.hoveredItemButton = nil
        end
        if GameTooltip then
            if NS.UI.ResetItemTooltip then
                NS.UI.ResetItemTooltip(GameTooltip)
            end
            GameTooltip:Hide()
        end
    end)

    -- Some client/UI combinations do not deliver button OnEnter consistently
    -- for child frames inside the scroll child. Poll the visible item-button
    -- rectangles as a fallback and show the same tooltip/hover target.
    local hoverElapsed = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        hoverElapsed = hoverElapsed + (elapsed or 0)
        if hoverElapsed < 0.05 then
            return
        end
        hoverElapsed = 0
        if NS.UI.UpdateHoveredItemButton then
            NS.UI.UpdateHoveredItemButton()
        end
    end)

    return frame
end

function NS.UI.RefreshFooter()
    if not NS.UI.frame then
        return
    end
    local counts = NS.ItemManager.GetCounts(NS.Storage.items)
    NS.UI.frame.footer:SetText(string.format(
        "Items: %d    0 Clear: %d    1 Locked: %d    2 Transfer: %d    3 Trash: %d",
        counts.total,
        counts.unchanged,
        counts.locked,
        counts.toBank,
        counts.trash
    ))
end

function NS.UI.RefreshGrid()
    local frame = NS.UI.frame
    if not frame then
        return
    end

    local visibleSlots = GetVisibleSlots()
    local requiredButtons = #visibleSlots
    for index = 1, requiredButtons do
        if not frame.itemButtons[index] then
            frame.itemButtons[index] = CreateItemButton(frame.grid)
        end
        local button = frame.itemButtons[index]
        local column = (index - 1) % GRID_COLUMNS
        local row = math.floor((index - 1) / GRID_COLUMNS)
        button:ClearAllPoints()
        button:SetPoint(
            "TOPLEFT",
            frame.grid,
            "TOPLEFT",
            column * (SLOT_SIZE + SLOT_GAP),
            -row * (SLOT_SIZE + SLOT_GAP)
        )
        RenderItemButton(button, visibleSlots[index])
        button:Show()
    end

    for index = requiredButtons + 1, #frame.itemButtons do
        frame.itemButtons[index]:Hide()
        frame.itemButtons[index].item = nil
    end

    local rows = math.max(1, math.ceil(requiredButtons / GRID_COLUMNS))
    frame.grid:SetHeight(rows * (SLOT_SIZE + SLOT_GAP))
    frame.scrollFrame:SetVerticalScroll(0)
end

function NS.UI.Refresh()
    if not NS.UI.frame then
        return
    end
    RefreshContainerButtons()
    RefreshFilterButtons()
    NS.UI.RefreshGrid()
    NS.UI.RefreshFooter()
end

function NS.UI.RefreshIfShown()
    if NS.UI.frame and NS.UI.frame:IsShown() then
        NS.UI.Refresh()
    end
end

function NS.UI.Toggle()
    local frame = CreateFrameUI()
    if frame:IsShown() then
        frame:Hide()
        return
    end

    NS.Storage.Refresh()
    frame:Show()
    NS.UI.Refresh()
end

function NS.UI.Open()
    local frame = CreateFrameUI()
    NS.Storage.Refresh()
    frame:Show()
    NS.UI.Refresh()
end
