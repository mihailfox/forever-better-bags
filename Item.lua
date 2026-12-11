local _, NS = ...

NS.Item = NS.Item or {}

local function HasFlag(value, flag)
    value = tonumber(value) or 0
    flag = tonumber(flag) or 0
    if flag <= 0 or value < 0 then
        return false
    end
    return math.floor(value / flag) % 2 == 1
end

function NS.Item.HasFamilyFlag(familyMask, flag)
    return HasFlag(familyMask, flag)
end

function NS.Item.GetFamily(value)
    if value == nil then
        return nil
    end
    if C_Item and C_Item.GetItemFamily then
        return C_Item.GetItemFamily(value)
    end
    if GetItemFamily then
        return GetItemFamily(value)
    end
    return nil
end

function NS.Item.GetFamilyLabels(familyMask)
    local labels = {}
    familyMask = tonumber(familyMask) or 0
    for _, familyInfo in ipairs(NS.ITEM_FAMILY_INFO or {}) do
        if HasFlag(familyMask, familyInfo.flag) then
            labels[#labels + 1] = familyInfo.label
        end
    end
    if #labels == 0 then
        if familyMask == 0 then
            labels[1] = "General-purpose bag"
        else
            labels[1] = string.format("Other bag family (0x%X)", familyMask)
        end
    end
    return labels
end

function NS.Item.GetBagKind(familyMask, containerKind)
    if containerKind == NS.CONTAINER_KIND.REAGENT_BAG then
        return "Reagent bag"
    end
    familyMask = tonumber(familyMask) or 0
    if familyMask == 0 then
        return "General-purpose bag"
    end

    local labels = NS.Item.GetFamilyLabels(familyMask)
    if #labels == 1 then
        return labels[1]
    end
    return "Multi-family specialty bag"
end

-- A normal bag (family 0) accepts all ordinary item families.
-- A specialty bag accepts only items with at least one matching family bit.
function NS.Item.IsCompatible(itemFamily, bagFamily)
    itemFamily = tonumber(itemFamily) or 0
    bagFamily = tonumber(bagFamily) or 0
    if bagFamily == 0 then
        return true
    end
    if itemFamily == 0 then
        return false
    end

    for power = 0, 30 do
        local flag = 2 ^ power
        if HasFlag(itemFamily, flag) and HasFlag(bagFamily, flag) then
            return true
        end
    end
    return false
end

function NS.Item.GetItemIDFromLink(itemLink)
    if type(itemLink) ~= "string" then
        return nil
    end
    local itemID = itemLink:match("item:(%d+)")
    return tonumber(itemID)
end

function NS.Item.GetStorageKey(containerIndex, slotIndex, itemID, itemLink, itemGUID)
    if itemGUID and itemGUID ~= "" then
        return "guid:" .. tostring(itemGUID), "guid"
    end
    -- Prefer native item GUIDs when available. The location-based fallback
    -- keeps identical stacks distinct but cannot follow moves between slots.
    local fingerprint = tostring(itemID or "unknown") .. ":" .. tostring(itemLink or "")
    return string.format("slot:%s:%s:%s", tostring(containerIndex), tostring(slotIndex), fingerprint), "location"
end

function NS.Item.PrintFamilyReference()
    NS.Print("Recognized specialized bag families:")
    for _, familyInfo in ipairs(NS.ITEM_FAMILY_INFO or {}) do
        NS.Print(string.format("%s: %d (0x%X)", familyInfo.label, familyInfo.flag, familyInfo.flag))
    end
    NS.Print("The Forever reagent-bag slot is a separate container kind, not a regular profession-bag family.")
end
