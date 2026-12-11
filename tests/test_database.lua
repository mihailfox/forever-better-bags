local namespace = {}
assert(loadfile("Database.lua"))("ForeverBetterBags", namespace)

local originalUnitName = UnitName
local originalGetRealmName = GetRealmName
local originalDatabase = ForeverBetterBagsDB

UnitName = function() return "TestCharacter" end
GetRealmName = function() return "TestRealm" end
ForeverBetterBagsDB = nil

namespace.Database.Initialize()
assert(namespace.db.global.settings.autoDepositReagents == false, "default auto deposit setting")
assert(namespace.db.global.settings.confirmTrash == true, "default trash confirmation")
assert(namespace.charDB.items ~= nil, "character item state table")
assert(namespace.Database.GetCharacterKey() == "TestCharacter-TestRealm", "character key")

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
