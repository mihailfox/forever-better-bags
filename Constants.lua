local _, NS = ...

NS.BAG_INDEX = {
    BACKPACK = 0,
    FIRST_EQUIPPED_BAG = 1,
    LAST_EQUIPPED_BAG = 4,
    -- Forever 1.60.1 adds a dedicated reagent bag container.
    REAGENT_BAG = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5,
    -- Forever 1.60.1 uses Mainline-style negative indices:
    -- Accountbanktab=-3, Characterbanktab=-2, Keyring=-1.
    KEYRING = (Enum and Enum.BagIndex and Enum.BagIndex.Keyring) or -1,
    CHARACTER_BANK_TAB = (Enum and Enum.BagIndex and Enum.BagIndex.Characterbanktab) or -2,
    ACCOUNT_BANK_TAB = (Enum and Enum.BagIndex and Enum.BagIndex.Accountbanktab) or -3,
    FIRST_CHARACTER_BANK_TAB = (Enum and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1) or 6,
    LAST_CHARACTER_BANK_TAB = (Enum and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_9) or 14,
    FIRST_ACCOUNT_BANK_TAB = (Enum and Enum.BagIndex and Enum.BagIndex.AccountBankTab_1) or 15,
    LAST_ACCOUNT_BANK_TAB = (Enum and Enum.BagIndex and Enum.BagIndex.AccountBankTab_9) or 23,
}

-- ItemFamily values are bit flags, not mutually exclusive enum values.
-- The client reports these through C_Item.GetItemFamily and
-- C_Container.GetContainerNumFreeSlots.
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
    SOULBOUND_EQUIPMENT = 2048,
    VANITY_PETS = 4096,
    CURRENCY_TOKENS = 8192,
    QUEST_ITEMS = 16384,
    FISHING = 32768,
    COOKING = 65536,
    TOYS = 524288,
    ARCHAEOLOGY = 1048576,
    ALCHEMY = 2097152,
    BLACKSMITHING = 4194304,
    FIRST_AID = 8388608,
    JEWELCRAFTING = 16777216,
    SKINNING = 33554432,
    TAILORING = 67108864,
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
    { flag = NS.ITEM_FAMILY.SOULBOUND_EQUIPMENT, key = "soulbound", label = "Soulbound equipment family" },
    { flag = NS.ITEM_FAMILY.VANITY_PETS, key = "pets", label = "Vanity pet family" },
    { flag = NS.ITEM_FAMILY.CURRENCY_TOKENS, key = "currency", label = "Currency token family" },
    { flag = NS.ITEM_FAMILY.QUEST_ITEMS, key = "quest", label = "Quest item family" },
    { flag = NS.ITEM_FAMILY.FISHING, key = "fishing", label = "Fishing bag / tackle box" },
    { flag = NS.ITEM_FAMILY.COOKING, key = "cooking", label = "Cooking bag" },
    { flag = NS.ITEM_FAMILY.TOYS, key = "toys", label = "Toy item family" },
    { flag = NS.ITEM_FAMILY.ARCHAEOLOGY, key = "archaeology", label = "Archaeology family" },
    { flag = NS.ITEM_FAMILY.ALCHEMY, key = "alchemy", label = "Alchemy bag" },
    { flag = NS.ITEM_FAMILY.BLACKSMITHING, key = "blacksmithing", label = "Blacksmithing bag" },
    { flag = NS.ITEM_FAMILY.FIRST_AID, key = "firstAid", label = "First Aid bag" },
    { flag = NS.ITEM_FAMILY.JEWELCRAFTING, key = "jewelcrafting", label = "Jewelcrafting bag" },
    { flag = NS.ITEM_FAMILY.SKINNING, key = "skinning", label = "Skinning bag" },
    { flag = NS.ITEM_FAMILY.TAILORING, key = "tailoring", label = "Tailoring bag" },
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
