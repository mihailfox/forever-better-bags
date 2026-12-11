local namespace = {}
local cursorItem
local slots = {
    [0] = {
        [1] = { itemID = 1001, stackCount = 5, hyperlink = "|Hitem:1001|h[Test Reagent]|h" },
        [2] = { itemID = 1002, stackCount = 1, hyperlink = "|Hitem:1002|h[Locked Item]|h" },
        [3] = { itemID = 1003, stackCount = 2, hyperlink = "|Hitem:1003|h[Trash Item]|h" },
        [4] = { itemID = 1004, stackCount = 2, hyperlink = "|Hitem:1004|h[Full Move Item]|h" },
    },
    [6] = {
        [1] = { itemID = 1001, stackCount = 18, hyperlink = "|Hitem:1001|h[Test Reagent]|h" },
    },
}

C_Container = {
    GetContainerNumSlots = function(index)
        if index == 0 then return 16 end
        if index == 6 then return 98 end
        return 0
    end,
    GetContainerNumFreeSlots = function() return 0, 0 end,
    GetContainerItemInfo = function(index, slot)
        return slots[index] and slots[index][slot] or nil
    end,
    GetContainerItemLink = function(index, slot)
        local info = slots[index] and slots[index][slot]
        return info and info.hyperlink or nil
    end,
    PickupContainerItem = function(index, slot)
        slots[index] = slots[index] or {}
        if cursorItem then
            local destination = slots[index][slot]
            if not destination then
                slots[index][slot] = cursorItem
                cursorItem = nil
            else
                assert(destination.itemID == cursorItem.itemID, "only matching stacks may merge")
                local capacity = 20 - destination.stackCount
                local moved = math.min(capacity, cursorItem.stackCount)
                destination.stackCount = destination.stackCount + moved
                cursorItem.stackCount = cursorItem.stackCount - moved
                if cursorItem.stackCount == 0 then cursorItem = nil end
            end
        else
            cursorItem = assert(slots[index][slot], "source slot must contain an item")
            slots[index][slot] = nil
        end
    end,
}

CursorHasItem = function()
    return cursorItem ~= nil
end

ItemLocation = {
    CreateFromBagAndSlot = function(_, bag, slot)
        return { bag = bag, slot = slot }
    end,
}

Enum = { BankType = { Character = 0 } }
C_Bank = {
    IsItemAllowedInBankType = function(bankType, location)
        assert(bankType == 0, "character bank type")
        assert(location ~= nil, "item location passed")
        return true
    end,
}

namespace.BAG_INDEX = {}
namespace.CONTAINER_KIND = {
    BACKPACK = "backpack",
    NORMAL_BAG = "normal_bag",
    REAGENT_BAG = "reagent_bag",
    KEYRING = "keyring",
    BANK = "bank",
}
namespace.ITEM_FAMILY_INFO = {}
namespace.Item = {}
function namespace.Item.GetItemIDFromLink(link)
    return tonumber(link and link:match("item:(%d+)"))
end
function namespace.Item.GetStorageKey(container, slot, itemID, link)
    return string.format("slot:%s:%s:%s:%s", container, slot, itemID or "unknown", link or ""), "location"
end
function namespace.Item.GetFamily() return 0 end
function namespace.Item.IsCompatible() return true end
function namespace.Item.GetBagKind() return "General-purpose bag" end

local database = { items = {} }
namespace.Database = {
    GetItemState = function(key) return database.items[key] end,
    SetItemFlag = function(key, flag, value)
        local state = database.items[key] or {}
        state[flag] = value and true or false
        if not state.locked and not state.trash and not state.toBank then
            database.items[key] = nil
        else
            database.items[key] = state
        end
        return true
    end,
}
namespace.ItemManager = {}
function namespace.ItemManager.GetState(item)
    return namespace.Database.GetItemState(item.key)
end
function namespace.ItemManager.IsBankMarked(item)
    local state = namespace.ItemManager.GetState(item)
    return state and state.toBank == true or false
end
function namespace.ItemManager.SetFlag(item, flag, value)
    local ok = namespace.Database.SetItemFlag(item.key, flag, value)
    item.state = namespace.Database.GetItemState(item.key)
    return ok
end

assert(loadfile("Constants.lua"))("ForeverBetterBags", namespace)
-- The test namespace uses the explicit container names above.
namespace.CONTAINER_KIND = {
    BACKPACK = "backpack",
    NORMAL_BAG = "normal_bag",
    REAGENT_BAG = "reagent_bag",
    KEYRING = "keyring",
    BANK = "bank",
}

assert(loadfile("Storage/Storage.lua"))("ForeverBetterBags", namespace)
assert(loadfile("Storage/CharacterBags.lua"))("ForeverBetterBags", namespace)

namespace.Storage.RegisterAdapter({
    id = "test-bank",
    GetContainers = function()
        return {
            {
                id = "bank-1",
                label = "Bank 1",
                index = 6,
                kind = namespace.CONTAINER_KIND.BANK,
                slotCount = 98,
                bagFamily = 0,
            },
        }
    end,
})

-- Install state after storage snapshots have stable location-based keys.
namespace.Storage.Refresh()
local initial = {}
for _, item in ipairs(namespace.Storage.items) do
    if item.containerKind ~= namespace.CONTAINER_KIND.BANK then
        initial[item.itemID] = item
    end
end
database.items[initial[1001].key] = { toBank = true }
database.items[initial[1002].key] = { toBank = true, locked = true }
database.items[initial[1003].key] = { toBank = true, trash = true }
database.items[initial[1004].key] = { toBank = true }

assert(loadfile("Transfer/Transfer.lua"))("ForeverBetterBags", namespace)
assert(loadfile("Transfer/StackTransfer.lua"))("ForeverBetterBags", namespace)

local ok, result = namespace.Transfer.TransferMarkedToBank()
assert(ok == true, "transfer operation runs")
assert(result.moved == 2, "partial and full stacks moved")
assert(result.movedCount == 4, "only transferred units counted")
assert(result.partial == 1, "partially merged source stack retained")
assert(result.skipped == 2, "locked and trash marked items skipped")
assert(slots[0][1] and slots[0][1].stackCount == 3, "unmerged remainder returned to source")
assert(slots[6][1] and slots[6][1].stackCount == 20, "partial bank stack topped up")
assert(slots[0][4] == nil, "fully transferred source stack removed")
assert(slots[6][2] and slots[6][2].itemID == 1004, "full stack moved to empty bank slot")
assert(cursorItem == nil, "cursor is clear after transfer")
assert(database.items[initial[1001].key].toBank == true, "partial source remains marked for bank transfer")
assert(database.items[initial[1004].key] == nil, "bank-transfer flag cleared after full move")
assert(database.items[initial[1002].key].locked == true, "locked item state retained")
assert(database.items[initial[1003].key].trash == true, "trash item state retained")

print("Transfer tests passed.")
