local namespace = {}
assert(loadfile("Constants.lua"))("ForeverBetterBags", namespace)
assert(loadfile("Item.lua"))("ForeverBetterBags", namespace)

local function equal(actual, expected, message)
    assert(actual == expected, (message or "values differ")
        .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local family = namespace.ITEM_FAMILY
equal(namespace.Item.HasFamilyFlag(family.ARROWS + family.HERBS, family.ARROWS), true, "arrow bit present")
equal(namespace.Item.HasFamilyFlag(family.ARROWS + family.HERBS, family.BULLETS), false, "bullet bit absent")

equal(namespace.Item.IsCompatible(family.ARROWS, family.ARROWS), true, "arrow fits quiver")
equal(namespace.Item.IsCompatible(family.BULLETS, family.ARROWS), false, "bullets do not fit quiver")
equal(namespace.Item.IsCompatible(family.SOUL_SHARDS, family.SOUL_SHARDS), true, "shards fit soul bag")
equal(namespace.Item.IsCompatible(0, family.HERBS), false, "general item does not fit herb bag")
equal(namespace.Item.IsCompatible(family.HERBS, 0), true, "herbs fit general bag")

equal(namespace.Item.GetBagKind(family.ENCHANTING), "Enchanting bag", "enchanting classification")
equal(namespace.Item.GetBagKind(family.SOUL_SHARDS), "Soul bag / pouch", "soul bag classification")
equal(namespace.Item.GetBagKind(family.FISHING), "Fishing bag / tackle box", "fishing bag classification")
equal(namespace.Item.GetBagKind(family.COOKING), "Cooking bag", "cooking bag classification")
equal(namespace.Item.GetBagKind(family.ALCHEMY), "Alchemy bag", "alchemy bag classification")
equal(namespace.Item.GetBagKind(family.BLACKSMITHING), "Blacksmithing bag", "blacksmithing bag classification")
equal(namespace.Item.GetBagKind(family.FIRST_AID), "First Aid bag", "first aid bag classification")
equal(namespace.Item.GetBagKind(family.JEWELCRAFTING), "Jewelcrafting bag", "jewelcrafting bag classification")
equal(namespace.Item.GetBagKind(family.SKINNING), "Skinning bag", "skinning bag classification")
equal(namespace.Item.GetBagKind(family.TAILORING), "Tailoring bag", "tailoring bag classification")
equal(namespace.Item.GetBagKind(0, namespace.CONTAINER_KIND.REAGENT_BAG), "Reagent bag", "reagent slot classification")

local labels = namespace.Item.GetFamilyLabels(family.ARROWS + family.BULLETS)
equal(#labels, 2, "combined family labels")

print("Item-family tests passed.")
