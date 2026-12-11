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
    schemaVersion = 2,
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
    end
end

function NS.Database.GetItemState(itemKey)
    if not NS.charDB or not itemKey then
        return nil
    end
    return NS.charDB.items[itemKey]
end

function NS.Database.SetItemFlag(itemKey, flag, value)
    if not NS.charDB or not itemKey then
        return false
    end
    if flag ~= "locked" and flag ~= "trash" and flag ~= "toBank" then
        return false
    end

    local state = NS.charDB.items[itemKey] or {}
    state[flag] = value and true or false
    if not state.locked and not state.trash and not state.toBank then
        NS.charDB.items[itemKey] = nil
    else
        NS.charDB.items[itemKey] = state
    end
    return true
end
