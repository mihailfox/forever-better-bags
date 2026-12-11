# Forever client API and bag compatibility notes

Target: WoW Forever 1.60.1 (Interface 16001).

## Container model

Forever 1.60.1 adds a dedicated equipped reagent-bag slot at BagIndex 5. Its contents are represented as a separate container from the four regular equipped bag containers. The addon therefore treats the reagent bag as a storage location with its own container kind.

The generated Forever 1.60.1 BagIndex and BankType surfaces do not expose a distinct reagent-bank container or Reagent bank type. The supported storage model is the equipped ReagentBag (index 5), character bank tabs (indices 6-14), keyring (index -1), and guild bank. The user-facing storage tab is therefore named "Reagent Bag", not a fictional separate "Reagent Bank".

This must not be confused with ordinary profession bags. Quivers, ammo pouches, soul bags and profession-specific bags may be equipped in the normal four bag slots and are identified by their item-family bitmask.

## Item-family flags

Item-family values are bit flags. Several bits may be combined on one item or bag; they must never be treated as mutually exclusive enum values.

The Forever C_Item.GetItemFamily API documentation includes the following family flags:

| Family | Value | Container family / classification |
|---|---:|---|
| Arrows | 1 | Quiver |
| Bullets | 2 | Ammo pouch |
| Soul shards | 4 | Soul bag / pouch |
| Leatherworking supplies | 8 | Leatherworking bag |
| Inscription supplies | 16 | Inscription bag |
| Herbs | 32 | Herb bag / pouch |
| Enchanting supplies | 64 | Enchanting bag |
| Engineering supplies | 128 | Engineering bag |
| Keys | 256 | Key-compatible storage |
| Gems | 512 | Gem bag |
| Mining supplies | 1024 | Mining bag |
| Fishing supplies | 32768 | Fishing bag / tackle box |
| Cooking supplies | 65536 | Cooking bag |
| Alchemy | 2097152 | Alchemy bag |
| Blacksmithing | 4194304 | Blacksmithing bag |
| First Aid | 8388608 | First Aid bag |
| Jewelcrafting | 16777216 | Jewelcrafting bag |
| Skinning | 33554432 | Skinning bag |
| Tailoring | 67108864 | Tailoring bag |

The API also defines family bits for soulbound equipment, vanity pets, currency tokens, quest items, toys and archaeology. These are retained in the family map even though they are not currently expected to correspond to separate bag types in the Forever Classic ruleset.

The addon reads the bag family from the second return value of C_Container.GetContainerNumFreeSlots(containerIndex) and reads item family from C_Item.GetItemFamily(itemID) when available. Legacy global API fallbacks are retained.

Unknown family bits are preserved; they must not be silently treated as general-purpose storage.

## APIs feature-detected by the initial storage scanner

- C_Container.GetContainerNumSlots
- C_Container.GetContainerNumFreeSlots
- C_Container.GetContainerItemInfo
- C_Container.GetContainerItemLink
- C_Container.GetContainerItemGUID
- C_Item.GetItemFamily

The global legacy equivalents are used when present.

## Current behaviour and limitations

- Character bag enumeration covers the backpack, four standard bag indexes, the dedicated Forever reagent-bag container at index 5, and the optional keyring at index -1.
- The Forever 1.60.1 API does not expose a separate reagent-bank storage type; reagent storage is the equipped reagent bag at index 5. The native character-bank auto-deposit operation follows character-bank tab deposit rules.
- Forever 1.60.1 uses character bank tab container IDs 6-14. These must be discovered from C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character), not treated as the older Classic Bank=-1 / Bankbag=-4 layout.
- Guild bank is a separate adapter and API surface.
- Item GUIDs are preferred for persistent item-state keys when the client exposes them. The fallback key includes container and slot coordinates, so a flag may not follow an item after it is moved on clients without item GUID support.
- The item-management layer persists independent locked, trash and to-bank flags. Addon-initiated transfers reject locked items; the marked-item transfer workflow also skips trash-marked and client-locked items. Trash marking never deletes an item.
- The personal-bank adapter reads purchased character-bank tab IDs from `C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character)`.
- The bank-frame **Deposit Reagents** button uses `C_Bank.AutoDepositItemsIntoBank(Enum.BankType.Character)` after checking `C_Bank.DoesBankTypeSupportAutoDeposit` when available. It follows the client's bank-tab deposit rules. Automatic invocation on `BANKFRAME_OPENED` is optional and disabled by default.
- Guild-bank inventory is enumerated through the client GuildBank UI APIs, with only viewable tabs exposed and deposit/withdraw permissions retained as tab metadata. Its item reads are separate from `C_Container` and use the guild-bank tab APIs. The transfer layer re-reads tab permissions immediately before each operation.
- Guild-bank deposits require the selected tab's `canDeposit` permission, reject locked/trash-marked items, prefer matching partial stacks with room, and use `PickupGuildBankItem` when exposed by the client. If the interaction API is missing, the deposit is refused without picking up the source item.
- Guild-bank withdrawals use `AutoStoreGuildBankItem` after checking view access, the tab's daily withdrawal count, and rank withdrawal permission from `GetGuildBankTabPermissions`. Because the client reports the remaining withdrawal count for the currently selected native tab, withdrawals are refused unless the requested tab is also the active tab in the native Guild Bank window. Guild-master unlimited access is handled separately. Withdrawals are one stack per explicit user action; the native auto-store operation handles bag placement and compatible stack merging.
- The **Transfer Marked** action moves marked character-bag items to character-bank slots. It validates the item with `C_Bank.IsItemAllowedInBankType`, prefers a matching partial stack in a compatible bank container, and falls back to a compatible empty slot. It verifies source/destination count deltas and returns an unmerged remainder to the source slot. The to-bank mark remains until the source stack is fully transferred.
- A partial stack merge is deliberately one destination operation per source stack per run. Remaining items keep their mark and can be transferred again later.
- The native **Deposit Reagents** button calls `C_Bank.AutoDepositItemsIntoBank(Enum.BankType.Character)`, which follows the bank's configured deposit rules and can therefore deposit other enabled item categories as well. A preflight check blocks the native bulk action when a locked or trash-marked item may be deposited, or when that eligibility check cannot be completed.
- Left-clicking an item or empty slot in the main inventory frame uses the native container pickup/drop API; guild-bank slots use the native guild-bank pickup API when available. This preserves the client's cursor-based interaction model rather than simulating drag events.
- The main inventory frame does not intercept unrelated native client moves. Destructive trash cleanup is not implemented.
- Item-state keys use item GUIDs when exposed by the client. On clients without item GUIDs, the fallback is location-based, so manually moving an item can prevent a saved flag from following it to its new slot.

## References

- Warcraft Wiki API reference: C_Container.GetContainerNumFreeSlots (Forever 1.60.1 support).
- Warcraft Wiki API reference: C_Item.GetItemFamily (Forever 1.60.1 support).
- Warcraft Wiki ItemFamily reference: family bit values and professions.
- WoW Forever 1.60.1 reference: reagent-bag slot and profession bag behaviour.
