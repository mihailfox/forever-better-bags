local _, NS = ...

NS.Options = NS.Options or {}

local function CreateHeader(parent, titleText, subtitleText)
    local accent = parent:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetVertexColor(0.20, 0.62, 0.92, 1)
    accent:SetSize(3, 38)
    accent:SetPoint("TOPLEFT", parent, "TOPLEFT", 17, -17)

    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(30, 30)
    icon:SetTexture(NS.ADDON_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("LEFT", accent, "RIGHT", 10, 0)

    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    title:SetText(titleText)
    title:SetTextColor(1, 0.82, 0.35)

    local subtitle = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -6)
    subtitle:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -12, -36)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetWordWrap(true)
    subtitle:SetText(subtitleText or "")
end

local function CreateCard(parent, titleText, descriptionText, topOffset, height)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, -topOffset)
    card:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, -topOffset)
    card:SetHeight(height)
    card:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 12,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    card:SetBackdropColor(0.025, 0.035, 0.055, 0.92)
    card:SetBackdropBorderColor(0.24, 0.34, 0.46, 0.85)

    local accent = card:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetVertexColor(0.20, 0.62, 0.92, 0.9)
    accent:SetSize(2, 22)
    accent:SetPoint("TOPLEFT", card, "TOPLEFT", 13, -11)

    local heading = card:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("LEFT", accent, "RIGHT", 8, 0)
    heading:SetText(titleText)
    heading:SetTextColor(0.55, 0.78, 1)

    if descriptionText and descriptionText ~= "" then
        local description = card:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        description:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -36)
        description:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -36)
        description:SetJustifyH("LEFT")
        description:SetWordWrap(true)
        description:SetText(descriptionText)
    end

    local divider = card:CreateTexture(nil, "ARTWORK")
    divider:SetTexture("Interface\\Buttons\\WHITE8X8")
    divider:SetVertexColor(0.24, 0.34, 0.46, 0.55)
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -51)
    divider:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -51)

    return card
end

local function CreateCheckbox(parent, labelText, initialValue, onChanged)
    local checkbox = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    checkbox:SetSize(26, 26)
    checkbox.Text:SetFontObject("GameFontHighlight")
    checkbox.Text:SetText(labelText)
    checkbox:SetChecked(initialValue and true or false)
    checkbox:SetScript("OnClick", function(self)
        onChanged(self:GetChecked())
    end)
    return checkbox
end

local function CreateScrollableContent(panel, contentHeight)
    local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -30, 6)
    scrollFrame:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(640, contentHeight)
    scrollFrame:SetScrollChild(content)

    local function UpdateWidth(self, width)
        local availableWidth = width or self:GetWidth()
        if availableWidth and availableWidth > 200 then
            content:SetWidth(availableWidth - 8)
        end
    end

    scrollFrame:HookScript("OnSizeChanged", UpdateWidth)
    UpdateWidth(scrollFrame, scrollFrame:GetWidth())
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0
        local maximum = self:GetVerticalScrollRange() or 0
        local step = math.max(60, self:GetHeight() * 0.25)
        self:SetVerticalScroll(math.max(0, math.min(maximum, current - delta * step)))
    end)
    return content
end

local function BuildPanel()
    if NS.Options.panel then
        return NS.Options.panel
    end

    local panel = CreateFrame("Frame")
    panel.name = NS.ADDON_TITLE
    CreateHeader(
        panel,
        NS.ADDON_TITLE,
        "Manage bag contents, protected items and storage transfers. Changes are saved automatically."
    )

    local content = CreateScrollableContent(panel, 770)
    local itemCard = CreateCard(
        content,
        "ITEM MANAGEMENT",
        "Choose how Forever Better Bags presents and protects managed items.",
        88,
        166
    )

    local settings = NS.db.global.settings
    local indicators = CreateCheckbox(
        itemCard,
        "Show lock, trash and bank-transfer indicators",
        settings.showManagementIndicators,
        function(value)
            settings.showManagementIndicators = value
        end
    )
    indicators:SetPoint("TOPLEFT", itemCard, "TOPLEFT", 18, -64)

    local keyCard = CreateCard(
        content,
        "KEYBOARD SHORTCUTS",
        "Assign your own keys in Game Menu > Key Bindings > AddOns > Forever Better Bags. " ..
            "No default keys are assigned, so existing game and addon bindings are left untouched.",
        270,
        172
    )
    local function BindingText(command)
        if type(GetBindingKey) ~= "function" then
            return "Unavailable"
        end
        local first, second = GetBindingKey(command)
        if first and second then
            return first .. ", " .. second
        end
        return first or "Not assigned"
    end
    local toggleBinding = keyCard:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    toggleBinding:SetPoint("TOPLEFT", keyCard, "TOPLEFT", 18, -67)
    toggleBinding:SetText("Toggle Inventory: " .. BindingText("FBB_TOGGLE_INVENTORY"))
    local optionsBinding = keyCard:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    optionsBinding:SetPoint("TOPLEFT", keyCard, "TOPLEFT", 18, -87)
    optionsBinding:SetText("Open Options: " .. BindingText("FBB_OPEN_OPTIONS"))
    local lockBinding = keyCard:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    lockBinding:SetPoint("TOPLEFT", keyCard, "TOPLEFT", 18, -107)
    lockBinding:SetText("Toggle Item Lock: " .. BindingText("FBB_TOGGLE_ITEM_LOCK"))
    local trashBinding = keyCard:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    trashBinding:SetPoint("TOPLEFT", keyCard, "TOPLEFT", 18, -127)
    trashBinding:SetText("Toggle Trash Mark: " .. BindingText("FBB_TOGGLE_ITEM_TRASH"))
    local bankBinding = keyCard:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    bankBinding:SetPoint("TOPLEFT", keyCard, "TOPLEFT", 18, -147)
    bankBinding:SetText("Toggle Bank Mark: " .. BindingText("FBB_TOGGLE_ITEM_BANK"))
    panel:SetScript("OnShow", function()
        toggleBinding:SetText("Toggle Inventory: " .. BindingText("FBB_TOGGLE_INVENTORY"))
        optionsBinding:SetText("Open Options: " .. BindingText("FBB_OPEN_OPTIONS"))
        lockBinding:SetText("Toggle Item Lock: " .. BindingText("FBB_TOGGLE_ITEM_LOCK"))
        trashBinding:SetText("Toggle Trash Mark: " .. BindingText("FBB_TOGGLE_ITEM_TRASH"))
        bankBinding:SetText("Toggle Bank Mark: " .. BindingText("FBB_TOGGLE_ITEM_BANK"))
    end)

    local transferCard = CreateCard(
        content,
        "BANK AUTO-DEPOSIT",
        "Uses Forever's native character-bank auto-deposit and follows the bank tab's "
            .. "eligible-item deposit rules. Automatic mode is disabled by default.",
        456,
        116
    )
    local autoDeposit = CreateCheckbox(
        transferCard,
        "Automatically run the bank's configured auto-deposit when it opens",
        settings.autoDepositBankItems,
        function(value)
            settings.autoDepositBankItems = value
        end
    )
    autoDeposit:SetPoint("TOPLEFT", transferCard, "TOPLEFT", 18, -64)

    local supportedCard = CreateCard(
        content,
        "SUPPORTED BAG FAMILIES",
        "Bag compatibility comes from the client's item-family metadata: quivers, ammo pouches, soul bags, "
            .. "herb, mining, enchanting, leatherworking, engineering, inscription, gem, fishing, cooking, "
            .. "alchemy, blacksmithing, First Aid, jewelcrafting, skinning and tailoring families. "
            .. "Forever's dedicated reagent-bag slot is a separate container.",
        404,
        150
    )
    supportedCard:SetPoint("TOPLEFT", content, "TOPLEFT", 18, -590)
    supportedCard:SetPoint("TOPRIGHT", content, "TOPRIGHT", -18, -590)

    panel:SetHeight(820)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        NS.Options.category = category
        NS.Options.categoryID = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
        NS.Options.category = panel
    end

    NS.Options.panel = panel
    return panel
end

function NS.Options.Initialize()
    if not NS.db then
        return
    end
    BuildPanel()
end

function NS.Options.Open()
    local panel = BuildPanel()
    if NS.Options.categoryID and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(NS.Options.categoryID)
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, _, loadedAddon)
    if loadedAddon == NS.ADDON_NAME then
        NS.Options.Initialize()
    end
end)
