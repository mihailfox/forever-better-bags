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
    local slots = descriptor.slotCount
    if descriptor.GetNumSlots then
        slots = descriptor.GetNumSlots(descriptor)
    elseif not slots then
        slots = NS.Storage.GetNumSlots(descriptor.index)
    end
    slots = tonumber(slots) or 0

    local family = descriptor.bagFamily
    if descriptor.GetFamily then
        family = descriptor.GetFamily(descriptor)
    elseif family == nil and descriptor.index ~= nil then
        family = NS.Storage.GetContainerFamily(descriptor.index)
    end
    family = tonumber(family) or 0

    local results = {}
    for slotIndex = 1, slots do
        local info
        if descriptor.GetItemInfo then
            info = descriptor.GetItemInfo(slotIndex, descriptor)
        else
            info = NS.Storage.GetContainerItemInfo(descriptor.index, slotIndex)
        end

        if info then
            local itemLink = info.hyperlink or info.itemLink
            if not itemLink then
                if descriptor.GetItemLink then
                    itemLink = descriptor.GetItemLink(slotIndex, descriptor)
                elseif descriptor.index ~= nil then
                    itemLink = NS.Storage.GetContainerItemLink(descriptor.index, slotIndex)
                end
            end

            local itemID = tonumber(info.itemID) or NS.Item.GetItemIDFromLink(itemLink)
            local itemGUID
            if descriptor.index ~= nil then
                itemGUID = NS.Storage.GetContainerItemGUID(descriptor.index, slotIndex)
            end
            local locationKey = descriptor.index or descriptor.id
            local key, keyKind = NS.Item.GetStorageKey(
                locationKey, slotIndex, itemID, itemLink, itemGUID
            )

            local item = {
                key = key,
                keyKind = keyKind,
                itemID = itemID,
                itemLink = itemLink,
                icon = info.iconFileID or info.icon or info.texture,
                count = tonumber(info.stackCount or info.count) or 1,
                lockedByClient = info.isLocked or info.locked or false,
                quality = info.quality,
                containerIndex = descriptor.index,
                containerID = descriptor.id,
                containerKind = descriptor.kind,
                guildBankTab = descriptor.guildBankTab,
                slotIndex = slotIndex,
                bagFamily = family,
                bagKind = descriptor.bagKind or NS.Item.GetBagKind(family, descriptor.kind),
                itemFamily = itemID and NS.Item.GetFamily(itemID) or nil,
                isFiltered = info.isFiltered,
            }
            item.state = (NS.ItemManager and NS.ItemManager.GetState(key))
                or (NS.Database and NS.Database.GetItemState(key))
                or 0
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

    local adapterIDs = {}
    for adapterID in pairs(NS.Storage.adapters) do
        adapterIDs[#adapterIDs + 1] = adapterID
    end
    table.sort(adapterIDs)

    for _, adapterID in ipairs(adapterIDs) do
        local adapter = NS.Storage.adapters[adapterID]
        local descriptors = adapter.GetContainers() or {}
        for _, descriptor in ipairs(descriptors) do
            local items, slots, family = NS.Storage.ScanContainer(descriptor)
            descriptor.slotCount = slots
            descriptor.bagFamily = family
            descriptor.bagKind = descriptor.bagKind or NS.Item.GetBagKind(family, descriptor.kind)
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
