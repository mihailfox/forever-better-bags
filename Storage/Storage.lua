local _, NS = ...

NS.Storage = NS.Storage or {}
NS.Storage.adapters = NS.Storage.adapters or {}
NS.Storage.containers = NS.Storage.containers or {}
NS.Storage.items = NS.Storage.items or {}

local function GetContainerAPI(name)
    if C_Container and C_Container[name] then
        return C_Container[name]
    end
    return _G and _G[name]
end

function NS.Storage.GetNumSlots(containerIndex)
    local fn = GetContainerAPI("GetContainerNumSlots")
    if not fn then
        return 0
    end
    return tonumber(fn(containerIndex)) or 0
end

function NS.Storage.GetContainerFamily(containerIndex)
    local fn = GetContainerAPI("GetContainerNumFreeSlots")
    if not fn then
        return 0
    end
    local _, family = fn(containerIndex)
    return tonumber(family) or 0
end

function NS.Storage.GetContainerItemLink(containerIndex, slotIndex)
    local fn = GetContainerAPI("GetContainerItemLink")
    return fn and fn(containerIndex, slotIndex) or nil
end

function NS.Storage.GetContainerItemInfo(containerIndex, slotIndex)
    local fn = GetContainerAPI("GetContainerItemInfo")
    if not fn then
        return nil
    end

    local values = { fn(containerIndex, slotIndex) }
    local first = values[1]
    if type(first) == "table" then
        return first
    end
    if not first then
        return nil
    end

    -- Legacy tuple return: icon, count, locked, quality, readable,
    -- lootable, itemLink, isFiltered, noValue, itemID.
    return {
        iconFileID = values[1],
        stackCount = values[2],
        locked = values[3],
        quality = values[4],
        itemLink = values[7],
        itemID = values[10],
    }
end

function NS.Storage.GetContainerItemGUID(containerIndex, slotIndex)
    local fn = GetContainerAPI("GetContainerItemGUID")
    return fn and fn(containerIndex, slotIndex) or nil
end

function NS.Storage.RegisterAdapter(adapter)
    if type(adapter) ~= "table" or not adapter.id or type(adapter.GetContainers) ~= "function" then
        error("Storage adapter requires an id and GetContainers function")
    end
    NS.Storage.adapters[adapter.id] = adapter
end

function NS.Storage.ScanContainer(descriptor)
    local slots = NS.Storage.GetNumSlots(descriptor.index)
    local family = NS.Storage.GetContainerFamily(descriptor.index)
    local results = {}

    for slotIndex = 1, slots do
        local info = NS.Storage.GetContainerItemInfo(descriptor.index, slotIndex)
        if info then
            local itemLink = info.hyperlink or info.itemLink
                or NS.Storage.GetContainerItemLink(descriptor.index, slotIndex)
            local itemID = tonumber(info.itemID) or NS.Item.GetItemIDFromLink(itemLink)
            local itemGUID = NS.Storage.GetContainerItemGUID(descriptor.index, slotIndex)
            local key, keyKind = NS.Item.GetStorageKey(
                descriptor.index, slotIndex, itemID, itemLink, itemGUID
            )

            local item = {
                key = key,
                keyKind = keyKind,
                itemID = itemID,
                itemLink = itemLink,
                icon = info.iconFileID or info.icon,
                count = tonumber(info.stackCount or info.count) or 1,
                lockedByClient = info.isLocked or info.locked or false,
                quality = info.quality,
                containerIndex = descriptor.index,
                containerID = descriptor.id,
                containerKind = descriptor.kind,
                slotIndex = slotIndex,
                bagFamily = family,
                bagKind = NS.Item.GetBagKind(family, descriptor.kind),
                itemFamily = itemID and NS.Item.GetFamily(itemID) or nil,
            }
            item.state = NS.ItemManager and NS.ItemManager.GetState(key) or nil
            results[#results + 1] = item
        end
    end

    return results, slots, family
end

function NS.Storage.Refresh()
    local containerCount = 0
    local itemCount = 0
    local nextContainers = {}
    local nextItems = {}

    for _, adapter in pairs(NS.Storage.adapters) do
        local descriptors = adapter.GetContainers() or {}
        for _, descriptor in ipairs(descriptors) do
            local items, slots, family = NS.Storage.ScanContainer(descriptor)
            descriptor.slotCount = slots
            descriptor.bagFamily = family
            descriptor.bagKind = NS.Item.GetBagKind(family, descriptor.kind)
            descriptor.items = items
            nextContainers[#nextContainers + 1] = descriptor
            containerCount = containerCount + 1
            for _, item in ipairs(items) do
                nextItems[#nextItems + 1] = item
                itemCount = itemCount + 1
            end
        end
    end

    NS.Storage.containers = nextContainers
    NS.Storage.items = nextItems
    return containerCount, itemCount
end

function NS.Storage.PrintSummary()
    for _, container in ipairs(NS.Storage.containers) do
        NS.Print(string.format(
            "%s: bag index %s, %d slots, family %d (0x%X), %s",
            container.label,
            tostring(container.index),
            container.slotCount or 0,
            container.bagFamily or 0,
            container.bagFamily or 0,
            container.bagKind or "Unknown"
        ))
    end
end
