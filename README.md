# Forever Better Bags

**Forever Better Bags** is an inventory-management addon for World of Warcraft Forever.

It provides a unified view of character bags and available storage, persistent item-management flags, and guarded transfers to the character bank. The interface uses native WoW FrameXML and follows the Forever UI visual language.

## Implemented

- Unified inventory window opened with `/fbb`.
- Backpack, four standard equipped bags, dedicated reagent bag and keyring discovery.
- Specialty bag recognition through the client's item-family bitmasks:
  - Quivers and ammo pouches.
  - Soul bags and pouches.
  - Herb, mining, enchanting, leatherworking, engineering, inscription and gem bags.
  - Fishing, cooking, alchemy, blacksmithing, First Aid, jewelcrafting, skinning and tailoring families.
- Item filters for locked, trash and bank-marked items, plus name search.
- Persistent, independent item flags: locked, trash and to-bank.
- Right-click item management menu.
- Character bank tabs discovered through `C_Bank.FetchPurchasedBankTabIDs`.
- Bank-frame **Deposit Reagents** button using the client's native auto-deposit API.
- Optional automatic bank auto-deposit when the character bank opens.
- Marked-item transfer to verified empty character-bank slots.
- View-only guild-bank tabs, restricted to tabs the character can view.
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
- The addon verifies bank eligibility and requires a compatible empty bank slot.
- It rechecks source and destination state before moving an item.
- The bank-transfer flag is cleared only after the move is verified.
- Stack merging is not implemented yet; if no empty bank slot exists, the item remains in the bag.
- The native **Deposit Reagents** operation follows the character-bank tab's configured auto-deposit rules. It may deposit other categories enabled by those rules, not only reagents. The addon refuses to start the bulk operation when a locked or trash-marked item may be eligible, or when eligibility cannot be checked.
- Guild-bank access is currently view-only. Guild deposits and withdrawals are not implemented.
- Trash marking is only a review flag. It never deletes items.

Item locks protect against addon-initiated movement and cleanup. They do not intercept every possible manual drag-and-drop or native client action.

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
