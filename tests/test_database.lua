local namespace = {}
assert(loadfile("Database.lua"))("ForeverBetterBags", namespace)

local originalUnitName = UnitName
local originalGetRealmName = GetRealmName
local originalDatabase = ForeverBetterBagsDB

UnitName = function() return "TestCharacter" end
GetRealmName = function() return "TestRealm" end
ForeverBetterBagsDB = nil

namespace.Database.Initialize()
assert(namespace.db.global.settings.autoDepositBankItems == false, "default auto deposit setting")
assert(namespace.db.global.settings.confirmTrash == true, "default trash confirmation")
assert(namespace.charDB.items ~= nil, "character item state table")
assert(namespace.Database.GetCharacterKey() == "TestCharacter-TestRealm", "character key")

-- Upgrade the pre-rename setting without losing the user's preference.
ForeverBetterBagsDB = {
    schemaVersion = 1,
    global = { settings = { autoDepositReagents = true } },
    characters = {},
}
namespace.Database.Initialize()
assert(namespace.db.schemaVersion == 2, "database schema migrated")
assert(namespace.db.global.settings.autoDepositBankItems == true, "legacy auto-deposit preference preserved")
assert(namespace.db.global.settings.autoDepositReagents == nil, "legacy setting key removed")

-- Continue item-state tests against the migrated database.
assert(namespace.Database.SetItemFlag("item:123", "locked", true), "lock flag accepted")
assert(namespace.Database.GetItemState("item:123").locked == true, "lock flag persisted")
assert(namespace.Database.SetItemFlag("item:123", "toBank", true), "bank flag accepted")
assert(namespace.Database.GetItemState("item:123").toBank == true, "bank flag persisted")
assert(namespace.Database.SetItemFlag("item:123", "invalid", true) == false, "invalid flag rejected")
assert(namespace.Database.SetItemFlag("item:123", "locked", false), "unlock accepted")
assert(namespace.Database.SetItemFlag("item:123", "toBank", false), "bank flag cleared")
assert(namespace.Database.GetItemState("item:123") == nil, "empty item state removed")

UnitName = originalUnitName
GetRealmName = originalGetRealmName
ForeverBetterBagsDB = originalDatabase

print("Database tests passed.")
