# Highlight Menu Sorter

Reorder and hide actions in KOReader's selection/highlight popup menu from the device UI.

## Install

1. Copy the `menu_sorter.koplugin` folder into `koreader/plugins/` on your device.
2. Restart KOReader.

## Usage

- Open the main menu and choose **Manage Highlight Menu**.
- Use the action list to move items up/down and hide/show actions.
- Select text once to discover new actions from other plugins.
- Use **Reset to default** at any time to restore ordering and visibility.
- Actions no longer present in the registry show as "(missing)".

## Compatibility notes

- This plugin does not rename highlight menu keys and preserves unknown actions.
- If another patch replaces `ReaderHighlight:onShowHighlightMenu` after this plugin loads, the last patch wins.

## Troubleshooting

- If the menu does not appear, check `crash.log` for `menu_sorter` messages.
- Ensure a highlight menu was opened at least once to populate the action list.

## Tests

Unit tests for ordering logic live in `tests/logic_spec.lua` and are designed to run with `busted`.
