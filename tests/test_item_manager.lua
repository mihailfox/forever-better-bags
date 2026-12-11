local namespace = {}
assert(loadfile("Database.lua"))("ForeverBetterBags", namespace)
assert(loadfile("ItemManager.lua"))("ForeverBetterBags", namespace)

local originalUnitName = UnitName
local originalGetRealmName = GetRealmName
local originalDatabase = ForeverBetterBagsDB

UnitName = function() return "ManagerTest" end
GetRealmName = function() return "TestRealm" end
ForeverBetterBagsDB = nil
namespace.Database.Initialize()

local item = { key = "test-item" }

assert(namespace.ItemManager.SetFlag(item, "locked", true), "lock set")
assert(namespace.ItemManager.IsLocked(item), "item is locked")
local canMove, moveReason = namespace.ItemManager.CanMove(item)
assert(canMove == false and moveReason == "Item is locked.", "locked items cannot be moved")

assert(namespace.ItemManager.SetFlag(item, "toBank", true), "bank flag set while locked")
assert(namespace.ItemManager.IsBankMarked(item), "bank flag is independent")
local canTransfer = namespace.ItemManager.CanTransferToBank(item)
assert(canTransfer == false, "locked item cannot be transferred")

assert(namespace.ItemManager.SetFlag(item, "locked", false), "unlock item")
assert(namespace.ItemManager.CanTransferToBank(item), "unlocked item can be transferred")

assert(namespace.ItemManager.SetFlag(item, "trash", true), "trash mark set")
assert(namespace.ItemManager.IsTrashMarked(item), "trash state readable")
assert(namespace.ItemManager.CanCleanup(item), "unlocked trash item is a cleanup candidate")

assert(namespace.ItemManager.SetFlag(item, "locked", true), "lock trash item")
local canCleanup = namespace.ItemManager.CanCleanup(item)
assert(canCleanup == false, "locked trash item is excluded from cleanup")

local counts = namespace.ItemManager.GetCounts({ item })
assert(counts.total == 1, "total count")
assert(counts.locked == 1, "locked count")
assert(counts.trash == 1, "trash count")
assert(counts.toBank == 1, "bank count")

assert(namespace.ItemManager.ClearFlags(item), "clear all flags")
assert(namespace.ItemManager.GetState(item) == nil, "cleared state removed")
assert(item.state == nil, "item snapshot state cleared")

UnitName = originalUnitName
GetRealmName = originalGetRealmName
ForeverBetterBagsDB = originalDatabase

print("Item-manager tests passed.")
