# Forever Better Bags

**Forever Better Bags** is an inventory-management addon for World of Warcraft Forever.

It provides a unified view of character bags and available storage, persistent numeric item-management states, and guarded transfers to the character bank. The interface uses native WoW FrameXML and follows the Forever UI visual language.

## Implemented

- Unified inventory window opened with `/fbb`.
- Two optional item-state keybindings: cycle through No change → Locked → Transfer → No change, and independently toggle the Trash state; no keys are preassigned.
- Native Split Stack modifier support in the inventory window, respecting the player's game setting.
- Addon-locked items cannot be picked up, moved, split or transferred through the Forever Better Bags window; the lock is rechecked before split confirmation.
- Backpack, four standard equipped bags, dedicated reagent bag and keyring discovery.
- Specialty bag recognition through the client's item-family bitmasks:
  - Quivers and ammo pouches.
  - Soul bags and pouches.
  - Herb, mining, enchanting, leatherworking, engineering, inscription and gem bags.
  - Fishing, cooking, alchemy, blacksmithing, First Aid, jewelcrafting, skinning and tailoring families.
- Item filters for locked, trash and bank-marked items, plus name search.
- Persistent, mutually exclusive numeric item states: 0 (no change), 1 (locked), 2 (marked for transfer), and 3 (marked as trash / deletion candidate).
- Left-click item pickup/drop using the native container APIs; right-click opens the item-management menu.
- Guild-bank item pickup and native withdraw actions, with permission checks and a deposit action for each accessible tab.
- Character bank tabs discovered through `C_Bank.FetchPurchasedBankTabIDs`.
- Bank-frame **Deposit Reagents** button using the client's native auto-deposit API.
- Optional automatic bank auto-deposit when the character bank opens.
- Marked-item transfer to character-bank tabs, preferring compatible partial stacks before empty slots.
- Guild-bank deposit/withdraw actions with live tab permission and daily withdrawal-limit checks.
- Forever-style Options panel.
- Lua 5.1 linting, unit tests, TOC validation, ZIP packaging and GitHub Actions release workflows.

## Storage model

Bag compatibility is derived from the client's item-family metadata wherever available. The addon distinguishes container location from container family.

The model includes:
- **Character bags:** backpack and four standard equipped bag slots.
- **Specialty bags:** quivers, ammo pouches, soul bags and profession-specific bags, identified by item-family flags.
- **Reagent bag:** Forever's dedicated equipped reagent-bag slot (BagIndex 5), displayed separately from normal bags.
- **Keyring:** BagIndex -1, when exposed by the client.
- **Character bank:** purchased character-bank tabs returned by the Forever bank API.
- **Guild bank:** viewable guild-bank tabs.

Forever 1.60.1 exposes the equipped ReagentBag container, not a separate reagent-bank storage type or Reagent bank type. The addon therefore names the storage tab **Reagent Bag**.

## Transfer behaviour and safeguards

- **Transfer Marked** moves only items marked for banking from character bags.
- The personal bank must be open.
- Locked items, client-locked items and trash-marked items are skipped.
- The addon verifies bank eligibility and prefers compatible partial stacks before empty slots.
- It rechecks source and destination state, restores unmerged remainders to the original source slot, and keeps state 2 when a partial stack remains.
- State 2 is cleared only after the entire source stack has moved.
- Guild-bank deposits require tab deposit permission; withdrawals require tab view and withdrawal permission, with daily limits checked immediately before the action. Withdrawals also require the target tab to be selected in the native Guild Bank window so the client reports the correct remaining count.
- Guild-bank withdrawals use the native auto-store operation. Deposits use the native guild-bank pickup interaction when the client exposes it; the addon refuses the operation if that API is unavailable.
- The native **Deposit Reagents** operation follows the character-bank tab's configured auto-deposit rules. It may deposit other categories enabled by those rules, not only reagents. The addon refuses to start the bulk operation when a locked or trash-marked item may be eligible, or when eligibility cannot be checked.
- Guild-bank item movement is explicit per item; there is no background or bulk guild-bank transfer.
- Trash marking is only a review flag. It never deletes items.

Each item has exactly one management state: 0 (no change, grey), 1 (locked, amber), 2 (marked for transfer, blue), or 3 (marked as trash / deletion candidate, red). The state number appears in a coloured badge over the item icon. Selecting a state replaces the previous state; selecting the active state again resets it to 0. Item locks prevent pickup, movement, splitting and addon-initiated transfers through the Forever Better Bags window. This does not intercept clicks in Blizzard's separate native bag frames. State 3 is only a deletion candidate marker: marking an item does not delete it.

## Keybindings

The two independently configurable shortcuts appear under **Options → Key Bindings → AddOns → Better Bags**:

- **Cycle Item State:** 0 → 1 → 2 → 0. If the item is currently in state 3 (Trash), cycling returns it to state 0.
- **Toggle Trash State:** any state → 3; state 3 → 0.

They intentionally have no default assignment. The normal cycle never enters Trash, which keeps deletion candidates separate from routine inventory management. The item hover tooltip shows the current numeric state and both shortcut assignments, including secondary keys and unassigned actions. The Split Stack modifier continues to use the client's own modified-click setting.

## Compatibility

Target client: World of Warcraft Forever 1.60.1 (Interface 16001).

The project targets Lua 5.1 and native WoW FrameXML. Optional APIs and storage locations are feature-detected where practical. The addon should degrade gracefully when a client build does not expose a particular API.

## Development

Run tests and package validation:

```sh
lua tests/run.lua
python3 scripts/validate_toc.py --package-output dist/ForeverBetterBags.zip
```

GitHub Actions runs syntax validation, Luacheck, unit tests, TOC validation and package isolation checks on pushes and pull requests.

## Releases

Release ZIP: `ForeverBetterBags.zip`

Git tags use semantic versioning: `vX.Y.Z`.

CurseForge publishing uses these GitHub Actions secrets and variables:
- `CF_API_TOKEN` (secret)
- `CF_PROJECT_ID` (secret)
- `CF_GAME_VERSION` (variable)

## License

See [LICENSE](LICENSE).
