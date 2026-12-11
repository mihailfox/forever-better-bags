local namespace = {}
local itemData = {
    [1] = {
        { itemID = 1001, stackCount = 1, hyperlink = "|Hitem:1001|h[Arrow pouch]|h" },
    },
}
local slotCounts = {
    [0] = 16,
    [1] = 12,
    [2] = 14,
    [3] = 12,
    [4] = 14,
    [5] = 6,
    [-1] = 12,
}
local families = {
    [0] = 0,
    [1] = 64,
    [2] = 2,
    [3] = 4,
    [4] = 1024,
    [5] = 0,
    [-1] = 256,
}

C_Container = {
    GetContainerNumSlots = function(index) return slotCounts[index] or 0 end,
    GetContainerNumFreeSlots = function(index) return 3, families[index] or 0 end,
    GetContainerItemInfo = function(index, slot)
        return itemData[index] and itemData[index][slot] or nil
    end,
    GetContainerItemLink = function(index, slot)
        local info = itemData[index] and itemData[index][slot]
        return info and info.hyperlink or nil
    end,
}
namespace.BAG_INDEX = {
    BACKPACK = 0,
    FIRST_EQUIPPED_BAG = 1,
    LAST_EQUIPPED_BAG = 4,
    REAGENT_BAG = 5,
    KEYRING = -1,
}
namespace.CONTAINER_KIND = {
    BACKPACK = "backpack",
    NORMAL_BAG = "normal_bag",
    REAGENT_BAG = "reagent_bag",
    KEYRING = "keyring",
}
namespace.ITEM_FAMILY_INFO = {
    { flag = 1, label = "Quiver / arrow bag" },
    { flag = 2, label = "Ammo pouch" },
    { flag = 4, label = "Soul bag / pouch" },
    { flag = 64, label = "Enchanting bag" },
    { flag = 1024, label = "Mining bag" },
    { flag = 256, label = "Keyring-compatible storage" },
}
namespace.Item = {}
function namespace.Item.GetBagKind(family, kind)
    if kind == "reagent_bag" then return "Reagent bag" end
    if family == 0 then return "General-purpose bag" end
    for _, familyInfo in ipairs(namespace.ITEM_FAMILY_INFO) do
        if math.floor(family / familyInfo.flag) % 2 == 1 then
            return familyInfo.label
        end
    end
    return "Unknown"
end
function namespace.Item.GetItemIDFromLink(link)
    return tonumber(link and link:match("item:(%d+)"))
end
function namespace.Item.GetFamily() return nil end
function namespace.Item.GetStorageKey(container, slot, itemID, _link)
    return string.format("slot:%s:%s:%s", container, slot, itemID or "unknown"), "location"
end
namespace.Database = { GetItemState = function() return nil end }

assert(loadfile("Storage/Storage.lua"))("ForeverBetterBags", namespace)
assert(loadfile("Storage/CharacterBags.lua"))("ForeverBetterBags", namespace)

local containerCount, itemCount = namespace.Storage.Refresh()
assert(containerCount == 7, "backpack, four equipped bags, reagent bag and keyring should be enumerated")
assert(itemCount == 1, "one populated item slot should be found")
assert(namespace.Storage.items[1].state == 0, "items without a management state default to state zero")

local byID = {}
for _, container in ipairs(namespace.Storage.containers) do
    byID[container.id] = container
end
assert(byID["reagent-bag"] ~= nil, "dedicated reagent bag container detected")
assert(byID["bag-2"].bagKind == "Ammo pouch", "ammo pouch family detected")
assert(byID["bag-3"].bagKind == "Soul bag / pouch", "soul bag family detected")
assert(byID["bag-4"].bagKind == "Mining bag", "mining bag family detected")
assert(byID["keyring"] ~= nil, "keyring container detected at Forever index -1")

print("Storage tests passed.")
