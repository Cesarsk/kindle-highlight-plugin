# KOReader Highlight Menu Sorter

This plugin lets you reorder and hide the actions in KOReader's selection/highlight popup menu (the buttons that appear after you select text or edit a highlight). It also auto-discovers actions added by other plugins so they appear in the menu and can be reordered.

See `menu_sorter.koplugin/README.md` for end-user usage and `ARCHITECTURE.md` for internal design.

## What it does

- Shows an in-app "Manage Highlight Menu" screen to move actions up/down and hide/show them.
- Keeps all existing menu keys intact for compatibility with other plugins.
- Automatically appends unknown actions (from other plugins) to the end until you order them.
- Provides a reset button so you can always return to defaults.

## Install (device)

1. Copy `menu_sorter.koplugin` into your KOReader `plugins/` directory.
2. Restart KOReader.
3. Open the main menu and choose "Manage Highlight Menu".

## Usage

- Select text once to discover available actions.
- Use the list to move actions or hide them.
- Use "Reset to default" any time to recover.

## Tests (container)

Run busted tests in a container:

```bash
docker compose run --rm tests
```

Tests include unit specs for ordering logic and integration-style specs that simulate menu building.

## Dev shell (container)

Open a shell with Lua tooling:

```bash
docker compose run --rm dev
```

## KOReader emulator (container)

This repo does not include KOReader. To run the emulator in a container, point to a local KOReader checkout and run:

```bash
KOREADER_DIR=/path/to/koreader ./scripts/run_emulator_container.sh
```

The plugin source is mounted at `/app`, and KOReader is mounted at `/koreader`.
The script automatically symlinks `/app/menu_sorter.koplugin` into `/koreader/plugins/` before running `./kodev`.
```
