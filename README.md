# K247 Control Panel

A Transport Fever 3 mod by Kesso247: one icon in the top menu opens the settings of every Kesso247
mod you have installed. Without it, each mod works on its own, as before.

Status: version 1.0, on [mod.io](https://mod.io/g/transportfever3/m/k247-control-panel-10) since 2026-12-25.

## Layout

```
src/kesso247_control_panel/   the mod (folder name == modId)
shared/k247_client.lua        the file every Kesso247 mod with settings ships a copy of
dev/skessel_k247_example/     made-up settings pages for trying the window in the game; never published
docs/testing.md               the in-game checklist
spec/                         specs (npm test)
tools/deploy.sh               copy a mod folder into the staging area (--remove takes it out)
tools/sync_client.sh          copy the shared file into the other mods (--check compares only)
tools/link_panel.py           link the other mods to this one on mod.io, once it has a page
tools/mod_images.py           build the mod.io images from assets/screenshots/
tools/art/make_icon.py        draws the toolbar icon
```

## How a mod adds its settings

1. Copy `shared/k247_client.lua` into the mod, next to its GUI code. Never change the copy.
2. Call `client.register(page)` while the game UI loads. The file's header describes a page.
3. If the mod's icon only opens settings, call `client.useHidden()` in the icon's recipe and draw nothing when it
   says true. The icon comes back when K247 Control Panel is missing, too old or broken.
4. Keep loading and saving the settings in the mod itself. The Control Panel only calls `get` and `set`.

`npm install` once, then `npm test`. `tools/deploy.sh` stages the mod for the game.

## License

MIT, see `LICENSE`. The spec tooling comes from UI Overhaul by maxblan (MIT), see
`THIRD_PARTY_NOTICES.md`.
