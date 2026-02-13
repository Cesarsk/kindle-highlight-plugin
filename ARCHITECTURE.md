# Architecture

## Overview

This project is a KOReader plugin that reorders and hides highlight menu actions without renaming menu keys. It patches the menu builder at runtime and keeps configuration in KOReader's settings store.

## Runtime flow

1. Plugin loads and registers a main-menu entry.
2. Patch wraps `ReaderHighlight:onShowHighlightMenu`.
3. When the menu opens, the plugin:
   - Reads config (`order`, `hidden`, `known`).
   - Ensures current registry keys are known.
   - Updates presence flags for known keys.
   - Builds menu by ordered keys first, then remaining keys in deterministic order.
   - Honors `show_in_highlight_dialog_func` per button.
   - Persists updated `known` labels.

## Architecture diagram

```
                         +---------------------------+
                         |  KOReader ReaderHighlight |
                         |  onShowHighlightMenu()    |
                         +--------------+------------+
                                        |
                                        v
  +---------------------+     +---------+----------+     +------------------+
  | settings.lua        |     | patch_readerhighlight |   | ui_manage_menu  |
  | load/save config    |<--->| wraps menu builder |<--->| Manage Highlight |
  +----------+----------+     +---------+----------+     | Menu screen      |
             |                          |                +--------+---------+
             v                          v                         |
  +---------------------+     +--------------------+               |
  | logic.lua           |     | ButtonDialog       |               |
  | order/hide/migrate  |     | highlight menu UI  |               |
  +----------+----------+     +--------------------+               |
             ^                                                    v
             |                                           +------------------+
             +-------------------------------------------| main.lua         |
                                                         | menu registration|
                                                         +------------------+
```

## Data model

Config stored under the plugin settings key:

```
{
  version = 1,
  order = { "06_dictionary", "03_copy", ... },
  hidden = { ["05_wikipedia"] = true },
  known = { ["06_dictionary"] = { last_label = "Dictionary", present = true } }
}
```

## Modules

- `menu_sorter.koplugin/main.lua`
  - Plugin entry; registers main menu and applies patch.
- `menu_sorter.koplugin/patch_readerhighlight.lua`
  - Wraps `ReaderHighlight:onShowHighlightMenu` and rebuilds the dialog.
- `menu_sorter.koplugin/settings.lua`
  - Load/save config via KOReader settings APIs.
- `menu_sorter.koplugin/logic.lua`
  - Pure logic for ordering, hiding, and key movement.
- `menu_sorter.koplugin/ui_manage_menu.lua`
  - In-app UI for ordering, hiding, and reset.

## Compatibility strategy

- Do not rename or delete registry keys.
- Append unknown actions in deterministic order.
- Wrap existing highlight menu builder, with fallback to original on failure.

## Testing

- Unit tests live in `tests/logic_spec.lua` and run with `busted`.
- Integration-style tests simulate menu building in `tests/integration_spec.lua`.
- Container tests are executed via `docker compose run --rm tests`.

## Container tooling

- `Dockerfile` runs tests.
- `Dockerfile.dev` provides a dev shell.
- `scripts/run_emulator_container.sh` runs KOReader emulator in a container with the plugin symlinked into `/koreader/plugins/`.
