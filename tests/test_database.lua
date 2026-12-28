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
assert(namespace.db.schemaVersion == 3, "new database uses numeric-state schema")

-- Migrate schema 1 settings and old independent item flags.
ForeverBetterBagsDB = {
    schemaVersion = 1,
    global = { settings = { autoDepositReagents = true } },
    characters = {
        ["TestCharacter-TestRealm"] = {
            items = {
                ["legacy-lock"] = { locked = true, toBank = true },
                ["legacy-trash"] = { trash = true, toBank = true },
                ["legacy-transfer"] = { toBank = true },
                ["legacy-empty"] = { locked = false, trash = false, toBank = false },
            },
        },
    },
}
namespace.Database.Initialize()
assert(namespace.db.schemaVersion == 3, "database schema migrated to version 3")
assert(namespace.db.global.settings.autoDepositBankItems == true, "legacy auto-deposit preference preserved")
assert(namespace.db.global.settings.autoDepositReagents == nil, "legacy setting key removed")
assert(namespace.Database.GetItemState("legacy-lock") == 1, "migration preserves lock over conflicting marks")
assert(namespace.Database.GetItemState("legacy-trash") == 3, "migration preserves trash over transfer")
assert(namespace.Database.GetItemState("legacy-transfer") == 2, "migration preserves transfer state")
assert(namespace.Database.GetItemState("legacy-empty") == 0, "empty legacy flags migrate to state zero")
assert(namespace.charDB.items["legacy-empty"] == nil, "empty state is not persisted")

-- The new state is a single integer: setting one replaces the previous state.
assert(namespace.Database.SetItemFlag("item:123", "locked", true), "lock flag accepted")
assert(namespace.Database.GetItemState("item:123") == 1, "lock persisted as state 1")
assert(namespace.Database.SetItemFlag("item:123", "toBank", true), "transfer state accepted")
assert(namespace.Database.GetItemState("item:123") == 2, "transfer state replaces lock")
assert(namespace.Database.SetItemFlag("item:123", "locked", false), "clearing an inactive state is a no-op")
assert(namespace.Database.GetItemState("item:123") == 2, "clearing a different state does not clear active state")
assert(namespace.Database.SetItemFlag("item:123", "trash", true), "trash state accepted")
assert(namespace.Database.GetItemState("item:123") == 3, "trash persisted as state 3")
assert(namespace.Database.SetItemFlag("item:123", "invalid", true) == false, "invalid flag rejected")
assert(namespace.Database.SetItemState("item:123", 4) == false, "state outside range rejected")
assert(namespace.Database.SetItemState("item:123", 0), "state zero accepted")
assert(namespace.Database.GetItemState("item:123") == 0, "state zero means no change")
assert(namespace.charDB.items["item:123"] == nil, "state zero removes the saved entry")

UnitName = originalUnitName
GetRealmName = originalGetRealmName
ForeverBetterBagsDB = originalDatabase

print("Database tests passed.")
