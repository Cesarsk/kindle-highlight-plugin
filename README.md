# Kindle Highlight Plugin

Containerized development and tests for the highlight menu sorter plugin.

See `ARCHITECTURE.md` for module and data flow details.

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
