local namespace = {
    CONTAINER_KIND = { GUILD_BANK_TAB = "guild_bank_tab" },
}
local locked = false
local clientLocked = false
local currentLink = "|Hitem:1001|h[Test Stack]|h"
local opened
local splitCalls = {}

namespace.ItemManager = {
    IsLocked = function()
        return locked
    end,
}
namespace.Storage = {
    GetContainerItemLink = function()
        return currentLink
    end,
    GetContainerItemInfo = function()
        return { locked = clientLocked }
    end,
}
namespace.Print = function() end

local originalOpenStackSplitFrame = OpenStackSplitFrame
local originalSplitContainerItem = SplitContainerItem
local originalCContainer = C_Container
local originalCursorHasItem = CursorHasItem

C_Container = nil
CursorHasItem = function() return false end
SplitContainerItem = function(bag, slot, amount)
    splitCalls[#splitCalls + 1] = { bag = bag, slot = slot, amount = amount }
end
OpenStackSplitFrame = function(count, button, anchor, anchorTo)
    opened = {
        count = count,
        button = button,
        anchor = anchor,
        anchorTo = anchorTo,
    }
end

assert(loadfile("UI/StackSplit.lua"))("ForeverBetterBags", namespace)

local item = {
    key = "test-stack",
    itemLink = currentLink,
    count = 20,
    containerIndex = 0,
    slotIndex = 3,
}
local container = { id = "bag-0", index = 0, kind = "backpack" }
local button = {}

locked = true
local ok, message = namespace.StackSplit.Open(item, container, 3, button)
assert(ok == false and message:find("locked"), "addon-locked stacks must be rejected")
assert(opened == nil, "locked stack must not open the split dialog")

locked = false
clientLocked = true
ok, message = namespace.StackSplit.Open(item, container, 3, button)
assert(ok == false and message:find("locked"), "client-locked stacks must be rejected")
assert(opened == nil, "client-locked stack must not open the split dialog")

clientLocked = false
ok = namespace.StackSplit.Open(item, container, 3, button)
assert(ok == true, "unlocked stack opens native split dialog")
assert(opened and opened.count == 20, "native dialog receives the current stack size")
assert(opened.anchor == "BOTTOMRIGHT" and opened.anchorTo == "TOPRIGHT", "dialog uses native bag anchoring")

assert(opened.button.SplitStack(opened.button, 5), "unlocked stack split is accepted")
assert(#splitCalls == 1, "split API is called once")
assert(splitCalls[1].bag == 0 and splitCalls[1].slot == 3 and splitCalls[1].amount == 5,
    "split API receives the correct source and quantity")

opened = nil
ok = namespace.StackSplit.Open(item, container, 3, button)
assert(ok == true and opened ~= nil, "second split dialog opens")
locked = true
assert(button.SplitStack(button, 4) == false, "a lock added after opening must block confirmation")
assert(#splitCalls == 1, "late lock must prevent the native split API call")
locked = false

opened = nil
ok = namespace.StackSplit.Open(item, container, 3, button)
assert(ok == true and opened ~= nil, "third split dialog opens")
currentLink = "|Hitem:2002|h[Different Item]|h"
assert(button.SplitStack(button, 4) == false, "a changed source slot must block confirmation")
assert(#splitCalls == 1, "stale source must prevent the native split API call")
currentLink = item.itemLink

item.count = 1
ok, message = namespace.StackSplit.Open(item, container, 3, button)
assert(ok == false and message:find("two"), "single items cannot be split")

OpenStackSplitFrame = originalOpenStackSplitFrame
SplitContainerItem = originalSplitContainerItem
C_Container = originalCContainer
CursorHasItem = originalCursorHasItem

print("Stack-split tests passed.")
