local _, NS = ...

local function GetOptionalSlotCount(index)
    return NS.Storage.GetNumSlots(index)
end

local function GetCharacterContainers()
    local containers = {
        {
            id = "backpack",
            label = "Backpack",
            index = NS.BAG_INDEX.BACKPACK,
            kind = NS.CONTAINER_KIND.BACKPACK,
            order = 1,
        },
    }

    for bagIndex = NS.BAG_INDEX.FIRST_EQUIPPED_BAG, NS.BAG_INDEX.LAST_EQUIPPED_BAG do
        containers[#containers + 1] = {
            id = "bag-" .. tostring(bagIndex),
            label = "Bag " .. tostring(bagIndex),
            index = bagIndex,
            kind = NS.CONTAINER_KIND.NORMAL_BAG,
            order = bagIndex + 1,
        }
    end

    -- Forever 1.60.1 has a separate reagent-bag container index. It must not
    -- be collapsed into one of the four general-purpose bag slots.
    local reagentIndex = NS.BAG_INDEX.REAGENT_BAG
    if reagentIndex ~= nil and GetOptionalSlotCount(reagentIndex) > 0 then
        containers[#containers + 1] = {
            id = "reagent-bag",
            label = "Reagent Bag",
            index = reagentIndex,
            kind = NS.CONTAINER_KIND.REAGENT_BAG,
            order = 6,
        }
    end

    local keyringIndex = NS.BAG_INDEX.KEYRING
    if keyringIndex ~= nil and GetOptionalSlotCount(keyringIndex) > 0 then
        containers[#containers + 1] = {
            id = "keyring",
            label = "Keyring",
            index = keyringIndex,
            kind = NS.CONTAINER_KIND.KEYRING,
            order = 7,
        }
    end

    table.sort(containers, function(left, right)
        return left.order < right.order
    end)
    return containers
end

NS.Storage.RegisterAdapter({
    id = "character-bags",
    label = "Character Bags",
    GetContainers = GetCharacterContainers,
})
