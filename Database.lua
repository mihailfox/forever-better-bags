local _, NS = ...

NS.Database = NS.Database or {}

local DEFAULTS = {
    global = {
        settings = {
            autoDepositBankItems = false,
            showManagementIndicators = true,
            confirmTrash = true,
            showMinimapButton = true,
        },
    },
    characters = {},
    schemaVersion = 3,
}

local function CopyDefaults(source, destination)
    if type(source) ~= "table" then
        return destination
    end
    if type(destination) ~= "table" then
        destination = {}
    end

    for key, value in pairs(source) do
        if type(value) == "table" then
            destination[key] = CopyDefaults(value, destination[key])
        elseif destination[key] == nil then
            destination[key] = value
        end
    end
    return destination
end

local function GetLegacyStateCode(state)
    if type(state) == "number" then
        if state == 1 or state == 2 or state == 3 then
            return state
        end
        return 0
    end

    if type(state) ~= "table" then
        return 0
    end

    -- Old releases allowed overlapping flags. Preserve the most protective
    -- state when converting to the new single-state model.
    if state.locked then
        return 1
    elseif state.trash then
        return 3
    elseif state.toBank then
        return 2
    end
    return 0
end

function NS.Database.GetCharacterKey()
    local name = (UnitName and UnitName("player")) or "Unknown"
    local realm = (GetRealmName and GetRealmName()) or "UnknownRealm"
    return tostring(name) .. "-" .. tostring(realm)
end

function NS.Database.Initialize()
    ForeverBetterBagsDB = CopyDefaults(DEFAULTS, ForeverBetterBagsDB or {})
    local characterKey = NS.Database.GetCharacterKey()

    ForeverBetterBagsDB.characters[characterKey] =
        ForeverBetterBagsDB.characters[characterKey] or { items = {} }
    ForeverBetterBagsDB.characters[characterKey].items =
        ForeverBetterBagsDB.characters[characterKey].items or {}

    NS.db = ForeverBetterBagsDB
    NS.charDB = ForeverBetterBagsDB.characters[characterKey]
    NS.Database.RunMigrations()
end

function NS.Database.RunMigrations()
    if not NS.db then
        return
    end
    local version = tonumber(NS.db.schemaVersion) or 0
    if version < 1 then
        NS.db.schemaVersion = 1
        version = 1
    end

    if version < 2 then
        local settings = NS.db.global and NS.db.global.settings or {}
        if settings.autoDepositReagents ~= nil then
            settings.autoDepositBankItems = settings.autoDepositReagents
        end
        settings.autoDepositReagents = nil
        NS.db.schemaVersion = 2
        version = 2
    end

    if version < 3 then
        for _, characterData in pairs(NS.db.characters or {}) do
            local items = characterData.items or {}
            for itemKey, legacyState in pairs(items) do
                local stateCode = GetLegacyStateCode(legacyState)
                if stateCode == 0 then
                    items[itemKey] = nil
                else
                    items[itemKey] = stateCode
                end
            end
        end
        NS.db.schemaVersion = 3
    end
end

function NS.Database.GetItemState(itemKey)
    if not NS.charDB or not itemKey then
        return 0
    end
    local value = tonumber(NS.charDB.items[itemKey]) or 0
    if value == 1 or value == 2 or value == 3 then
        return value
    end
    return 0
end

function NS.Database.SetItemState(itemKey, value)
    if not NS.charDB or not itemKey then
        return false
    end

    value = tonumber(value)
    if not value or value % 1 ~= 0 or value < 0 or value > 3 then
        return false
    end

    if value == 0 then
        NS.charDB.items[itemKey] = nil
    else
        NS.charDB.items[itemKey] = value
    end
    return true
end

function NS.Database.SetItemFlag(itemKey, flag, enabled)
    local flagStates = {
        locked = 1,
        toBank = 2,
        trash = 3,
    }
    local targetState = flagStates[flag]
    if not targetState then
        return false
    end

    local currentState = NS.Database.GetItemState(itemKey)
    if enabled then
        return NS.Database.SetItemState(itemKey, targetState)
    elseif currentState == targetState then
        return NS.Database.SetItemState(itemKey, 0)
    end
    return true
end
