# Forever Better Bags

**Forever Better Bags** is an inventory-management addon for World of Warcraft Forever.

It is designed to manage character bags and supported storage locations through a consistent interface, with persistent item protection and transfer preferences.

## Planned functionality

- Manage character backpack and equipped bags.
- Recognize normal bags, quivers, ammo pouches, soul bags, reagent bags and profession-specific bags (including herb, mining, enchanting, leatherworking, engineering, inscription, fishing, cooking, alchemy, blacksmithing, First Aid, jewelcrafting, skinning and tailoring families).
- Support Forever's dedicated reagent-bag equipment slot (BagIndex 5) and display its contents separately from normal bags.
- Lock items, mark trash and mark items for bank transfer.
- Integrate character bank tabs (through the Forever bank API), the dedicated reagent-bag container, keyring and viewable guild-bank tabs.
- Provide a unified inventory interface with Forever-native styling.
- Configure behaviour and appearance through addon options.

## Bag and container model

Bag compatibility is derived from the client's item-family metadata wherever available. The addon must not assume that every equipped bag accepts every item.

The model distinguishes:
- **Container location:** backpack, one of the four standard bag slots, the dedicated reagent-bag container, bank, keyring or guild-bank tab.
- **Container family:** the item-family bitmask returned by the client for a bag.
- **Bag kind:** a user-facing classification such as quiver, ammo pouch, soul bag, herb bag, mining bag, enchanting bag, leatherworking bag, engineering bag or reagent bag.
- **Item state:** independent lock, trash and bank-transfer flags.

The dedicated reagent-bag slot in Forever is not the same thing as an ordinary profession bag equipped in one of the four standard bag slots. Forever 1.60.1 exposes this equipped reagent bag, rather than a separate reagent-bank storage type.

## Compatibility

Target client: World of Warcraft Forever 1.60.1 (Interface 16001).

Optional APIs and storage locations are feature-detected. The addon must degrade gracefully when a client build does not expose a particular API.

## Development

The project targets Lua 5.1 and native WoW FrameXML.

Run tests and package validation:

```sh
lua tests/run.lua
python3 scripts/validate_toc.py --package-output dist/ForeverBetterBags.zip
```

## Release

Release ZIP: `ForeverBetterBags.zip`

Git tags use semantic versioning: `vX.Y.Z`.

CurseForge publishing uses the GitHub Actions variables/secrets:
- `CF_API_TOKEN` (secret)
- `CF_PROJECT_ID` (secret)
- `CF_GAME_VERSION` (variable)

## License

See [LICENSE](LICENSE).
