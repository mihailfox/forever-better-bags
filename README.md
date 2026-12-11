# Forever Better Bags

**Forever Better Bags** adds persistent item-management states and guarded storage transfers to [Baganator](https://www.curseforge.com/wow/addons/baganator) on World of Warcraft Forever.

It uses Baganator's existing **Single View** combined-bag interface. It does not create a second inventory window, rebuild the bag grid, or implement a category system. On initialization it selects Baganator's Single View so all bag slots remain in one combined grid.

## Requirements

- World of Warcraft Forever 1.60.1 (Interface 16001).
- Baganator, enabled and loaded before Forever Better Bags.

## Item states

Each item has one persistent numeric state:

| Value | State | Badge |
|---:|---|---|
| 0 | No change | Grey |
| 1 | Locked | Amber |
| 2 | Marked for transfer | Blue |
| 3 | Trash / deletion candidate | Red |

The state badge is registered through Baganator's item-button corner-widget API and appears on the existing item icons. Hovering an item retains Baganator's native item tooltip and appends the state description and current shortcut assignments.

The two keybindings appear under **Options → Key Bindings → AddOns → Better Bags**. Neither has a default assignment.

- **Cycle Item State:** 0 → 1 → 2 → 0. If the current state is 3, it returns to 0.
- **Toggle Trash State:** any state → 3; state 3 → 0.

The shortcuts act on the item currently hovered in Baganator's live combined-bag view. A **Transfer Marked** button is placed in the Baganator backpack toolbar.

Locked items are protected from native pickup, drag and drop actions on Baganator's live item buttons. The original Blizzard item-button handlers are retained for unlocked items, including the native Split Stack modifier. Locked, client-locked and trash-marked items are also excluded from the addon's bank-transfer and bulk auto-deposit safeguards.

## Storage and transfers

Bag compatibility is derived from the client's item-family metadata wherever available. The storage model includes:

- Character backpack and four standard equipped bags.
- Specialty bags such as quivers, ammo pouches, soul bags and profession-specific bags.
- Forever's dedicated reagent-bag slot and keyring.
- Purchased character-bank tabs.
- Viewable guild-bank tabs.

**Transfer Marked** (the button in Baganator's backpack toolbar) moves only state-2 items from character bags to the character bank. It checks bank eligibility, prefers compatible partial stacks before empty slots, and rechecks source and destination state before moving items.

Guild-bank deposits and withdrawals remain explicit per-item operations and apply the client's tab permissions and withdrawal limits. The **Deposit Reagents** button is attached to Baganator's bank view and calls Forever's native auto-deposit API. The automatic option is disabled by default.

State 3 is only a review marker. It never deletes items.

## Commands and options

- `/fbb` toggles Baganator's combined backpack view.
- `/fbb scan` rescans supported storage containers and reports their contents.
- `/fbb bagtypes` prints the supported bag-family reference.
- `/fbb options` opens the Forever Better Bags options panel.

The options panel can show or hide numeric state badges and configure optional bank auto-deposit behaviour.

## Development

The project targets Lua 5.1 and native WoW FrameXML. Run tests and package validation with:

```sh
lua tests/run.lua
python3 scripts/validate_toc.py --package-output dist/ForeverBetterBags.zip
```

GitHub Actions runs Lua syntax validation, Luacheck, unit tests, TOC validation and ZIP package verification.

## Releases

Release ZIP: `ForeverBetterBags.zip`

Git tags use semantic versioning: `vX.Y.Z`.

CurseForge publishing uses these GitHub Actions secrets and variables:

- `CF_API_TOKEN` (secret)
- `CF_PROJECT_ID` (secret)
- `CF_GAME_VERSION` (variable)

## License

See [LICENSE](LICENSE).
