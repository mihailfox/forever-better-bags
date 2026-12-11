local _, NS = ...

NS.BAG_INDEX = {
    BACKPACK = 0,
    FIRST_EQUIPPED_BAG = 1,
    LAST_EQUIPPED_BAG = 4,
    -- Forever 1.60.1 adds a dedicated reagent bag container.
    REAGENT_BAG = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5,
    KEYRING = (Enum and Enum.BagIndex and Enum.BagIndex.Keyring) or -2,
    BANK = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or -1,
    BANK_BAG_CONTAINER = (Enum and Enum.BagIndex and Enum.BagIndex.Bankbag) or -4,
}

-- ItemFamily values are bit flags, not mutually exclusive enum values.
-- The client reports these through GetItemFamily and GetContainerNumFreeSlots.
NS.ITEM_FAMILY = {
    NONE = 0,
    ARROWS = 1,
    BULLETS = 2,
    SOUL_SHARDS = 4,
    LEATHERWORKING = 8,
    INSCRIPTION = 16,
    HERBS = 32,
    ENCHANTING = 64,
    ENGINEERING = 128,
    KEYS = 256,
    GEMS = 512,
    MINING = 1024,
}

NS.ITEM_FAMILY_INFO = {
    { flag = NS.ITEM_FAMILY.ARROWS, key = "arrows", label = "Quiver / arrow bag" },
    { flag = NS.ITEM_FAMILY.BULLETS, key = "bullets", label = "Ammo pouch" },
    { flag = NS.ITEM_FAMILY.SOUL_SHARDS, key = "soul", label = "Soul bag / pouch" },
    { flag = NS.ITEM_FAMILY.LEATHERWORKING, key = "leatherworking", label = "Leatherworking bag" },
    { flag = NS.ITEM_FAMILY.INSCRIPTION, key = "inscription", label = "Inscription bag" },
    { flag = NS.ITEM_FAMILY.HERBS, key = "herbs", label = "Herb bag / pouch" },
    { flag = NS.ITEM_FAMILY.ENCHANTING, key = "enchanting", label = "Enchanting bag" },
    { flag = NS.ITEM_FAMILY.ENGINEERING, key = "engineering", label = "Engineering bag" },
    { flag = NS.ITEM_FAMILY.KEYS, key = "keys", label = "Keyring-compatible storage" },
    { flag = NS.ITEM_FAMILY.GEMS, key = "gems", label = "Gem bag" },
    { flag = NS.ITEM_FAMILY.MINING, key = "mining", label = "Mining bag" },
}

NS.CONTAINER_KIND = {
    BACKPACK = "backpack",
    NORMAL_BAG = "normal_bag",
    SPECIALTY_BAG = "specialty_bag",
    REAGENT_BAG = "reagent_bag",
    KEYRING = "keyring",
    BANK = "bank",
    BANK_BAG = "bank_bag",
    GUILD_BANK_TAB = "guild_bank_tab",
}
