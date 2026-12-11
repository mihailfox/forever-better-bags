local namespace = {}
local cursorItem
local slots = {
    [0] = {
        [1] = { itemID = 1001, stackCount = 5, hyperlink = "|Hitem:1001|h[Test Reagent]|h" },
        [2] = { itemID = 1002, stackCount = 1, hyperlink = "|Hitem:1002|h[Client Locked Item]|h", locked = true },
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
    GetItemState = function(key)
        return database.items[key] or 0
    end,
    SetItemState = function(key, value)
        if value == 0 then
            database.items[key] = nil
        else
            database.items[key] = value
        end
        return true
    end,
}
namespace.ItemManager = {
    STATE = { NONE = 0, LOCKED = 1, TO_BANK = 2, TRASH = 3 },
    FLAG_STATES = { locked = 1, toBank = 2, trash = 3 },
}
function namespace.ItemManager.GetState(itemOrKey)
    local key = type(itemOrKey) == "table" and itemOrKey.key or itemOrKey
    return namespace.Database.GetItemState(key)
end
function namespace.ItemManager.IsBankMarked(item)
    return namespace.ItemManager.GetState(item) == namespace.ItemManager.STATE.TO_BANK
end
function namespace.ItemManager.SetFlag(item, flag, value)
    local targetState = namespace.ItemManager.FLAG_STATES[flag]
    if not targetState then return false end
    local current = namespace.Database.GetItemState(item.key)
    if value then
        namespace.Database.SetItemState(item.key, targetState)
    elseif current == targetState then
        namespace.Database.SetItemState(item.key, 0)
    end
    item.state = namespace.Database.GetItemState(item.key)
    return true
end

assert(loadfile("Constants.lua"))("ForeverBetterBags", namespace)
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

-- Install exclusive numeric state after storage snapshots have stable keys.
namespace.Storage.Refresh()
local initial = {}
for _, item in ipairs(namespace.Storage.items) do
    if item.containerKind ~= namespace.CONTAINER_KIND.BANK then
        initial[item.itemID] = item
    end
end
database.items[initial[1001].key] = 2
database.items[initial[1002].key] = 2 -- Client lock must still block transfer.
database.items[initial[1003].key] = 3 -- Trash is never queued for transfer.
database.items[initial[1004].key] = 2

assert(loadfile("Transfer/Transfer.lua"))("ForeverBetterBags", namespace)
assert(loadfile("Transfer/StackTransfer.lua"))("ForeverBetterBags", namespace)

local ok, result = namespace.Transfer.TransferMarkedToBank()
assert(ok == true, "transfer operation runs")
assert(result.moved == 2, "partial and full transfer states moved")
assert(result.movedCount == 4, "only transferred units counted")
assert(result.partial == 1, "partially merged source stack retained")
assert(result.skipped == 1, "client-locked transfer state is skipped")
assert(slots[0][1] and slots[0][1].stackCount == 3, "unmerged remainder returned to source")
assert(slots[6][1] and slots[6][1].stackCount == 20, "partial bank stack topped up")
assert(slots[0][4] == nil, "fully transferred source stack removed")
assert(slots[6][2] and slots[6][2].itemID == 1004, "full stack moved to empty bank slot")
assert(cursorItem == nil, "cursor is clear after transfer")
assert(database.items[initial[1001].key] == 2, "partial source remains in state 2")
assert(database.items[initial[1004].key] == nil, "state 2 cleared after full move")
assert(database.items[initial[1002].key] == 2, "client-locked transfer state retained")
assert(database.items[initial[1003].key] == 3, "state 3 remains trash-marked and is not transferred")

print("Transfer tests passed.")
