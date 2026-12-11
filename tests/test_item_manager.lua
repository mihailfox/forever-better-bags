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

assert(namespace.ItemManager.SetState(item, 1), "state 1 can be assigned")
assert(namespace.ItemManager.GetState(item) == 1, "numeric state 1 is locked")
assert(namespace.ItemManager.IsLocked(item), "item is locked")
local canMove, moveReason = namespace.ItemManager.CanMove(item)
assert(canMove == false and moveReason == "Item is locked.", "locked items cannot be moved")

-- Selecting another state replaces the previous state.
assert(namespace.ItemManager.SetState(item, 2), "state 2 can replace state 1")
assert(namespace.ItemManager.GetState(item) == 2, "item is now marked for transfer only")
assert(not namespace.ItemManager.IsLocked(item), "transfer state is not locked")
assert(namespace.ItemManager.IsBankMarked(item), "state 2 is the bank-transfer state")
assert(namespace.ItemManager.CanTransferToBank(item), "state 2 can be transferred")

assert(namespace.ItemManager.SetState(item, 3), "state 3 can replace state 2")
assert(namespace.ItemManager.GetState(item) == 3, "item is now trash-marked only")
assert(namespace.ItemManager.IsTrashMarked(item), "state 3 is the trash state")
assert(not namespace.ItemManager.IsBankMarked(item), "trash state is not a transfer state")
assert(namespace.ItemManager.CanCleanup(item), "unlocked trash candidate can be cleaned up")

assert(namespace.ItemManager.SetState(item, 1), "state 1 can replace trash state")
assert(not namespace.ItemManager.CanCleanup(item), "locked item is not a cleanup candidate")

assert(namespace.ItemManager.ToggleState(item, 1), "toggling active state works")
assert(namespace.ItemManager.GetState(item) == 0, "toggling current state returns to no change")
assert(namespace.ItemManager.ToggleFlag(item, "toBank"), "semantic flag toggle selects state 2")
assert(namespace.ItemManager.GetState(item) == 2, "transfer hotkey selects state 2")
assert(namespace.ItemManager.ToggleFlag(item, "toBank"), "semantic flag toggle clears its active state")
assert(namespace.ItemManager.GetState(item) == 0, "cleared state is zero")

-- The normal cycle is 0 -> 1 -> 2 -> 0 and never cycles into Trash.
assert(namespace.ItemManager.CycleState(item), "cycle from state 0")
assert(namespace.ItemManager.GetState(item) == 1, "cycle moves 0 to Locked")
assert(namespace.ItemManager.CycleState(item), "cycle from state 1")
assert(namespace.ItemManager.GetState(item) == 2, "cycle moves Locked to Transfer")
assert(namespace.ItemManager.CycleState(item), "cycle from state 2")
assert(namespace.ItemManager.GetState(item) == 0, "cycle moves Transfer to No change")
assert(namespace.ItemManager.SetState(item, 3), "set Trash before cycle")
assert(namespace.ItemManager.CycleState(item), "cycle from Trash")
assert(namespace.ItemManager.GetState(item) == 0, "cycle from Trash returns to No change")

-- The dedicated Trash action works from any state and toggles back to 0.
assert(namespace.ItemManager.ToggleTrashState(item), "Trash from No change")
assert(namespace.ItemManager.GetState(item) == 3, "Trash action sets state 3")
assert(namespace.ItemManager.ToggleTrashState(item), "clear Trash")
assert(namespace.ItemManager.GetState(item) == 0, "Trash toggles back to state 0")
assert(namespace.ItemManager.SetState(item, 1), "set Locked before Trash")
assert(namespace.ItemManager.ToggleTrashState(item), "Trash overrides Locked")
assert(namespace.ItemManager.GetState(item) == 3, "Trash replaces Locked")
assert(namespace.ItemManager.SetState(item, 2), "set Transfer before Trash")
assert(namespace.ItemManager.ToggleTrashState(item), "Trash overrides Transfer")
assert(namespace.ItemManager.GetState(item) == 3, "Trash replaces Transfer")
assert(namespace.ItemManager.ToggleTrashState(item), "clear Trash after overriding another state")
assert(namespace.ItemManager.GetState(item) == 0, "Trash toggle clears to state 0")

local lockedItem = { key = "locked" }
local transferItem = { key = "transfer" }
local trashItem = { key = "trash" }
local unchangedItem = { key = "unchanged" }
assert(namespace.ItemManager.SetState(lockedItem, 1), "set count-test lock")
assert(namespace.ItemManager.SetState(transferItem, 2), "set count-test transfer")
assert(namespace.ItemManager.SetState(trashItem, 3), "set count-test trash")
local counts = namespace.ItemManager.GetCounts({ lockedItem, transferItem, trashItem, unchangedItem })
assert(counts.total == 4, "total count")
assert(counts.unchanged == 1, "state zero count")
assert(counts.locked == 1, "state one count")
assert(counts.toBank == 1, "state two count")
assert(counts.trash == 1, "state three count")

assert(namespace.ItemManager.GetStateInfo(0).label == "No change", "state zero label")
assert(namespace.ItemManager.GetStateInfo(1).label == "Locked", "state one label")
assert(namespace.ItemManager.GetStateInfo(2).label == "Marked for transfer", "state two label")
assert(namespace.ItemManager.GetStateInfo(3).value == 3, "state three badge value")
assert(namespace.ItemManager.GetStateInfo(3).label == "Marked as trash / deletion candidate", "state three tooltip label")

assert(namespace.ItemManager.ClearFlags(item), "reset state")
assert(namespace.ItemManager.GetState(item) == 0, "reset state returns zero")
assert(item.state == 0, "item snapshot state reset to zero")

UnitName = originalUnitName
GetRealmName = originalGetRealmName
ForeverBetterBagsDB = originalDatabase

print("Item-manager tests passed.")
