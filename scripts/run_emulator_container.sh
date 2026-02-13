#!/bin/sh
set -e

if [ -z "$KOREADER_DIR" ]; then
  echo "Set KOREADER_DIR to your KOReader repo path" 1>&2
  exit 1
fi

if [ ! -d "$KOREADER_DIR" ]; then
  echo "KOREADER_DIR does not exist: $KOREADER_DIR" 1>&2
  exit 1
fi

if [ ! -d "./menu_sorter.koplugin" ]; then
  echo "menu_sorter.koplugin not found in repo root" 1>&2
  exit 1
fi

docker build -f Dockerfile.dev -t menu-sorter-dev .

docker run --rm -it \
  -v "$PWD:/app" \
  -v "$KOREADER_DIR:/koreader" \
  -w /koreader \
  menu-sorter-dev \
  sh -lc "mkdir -p /koreader/plugins && ln -sfn /app/menu_sorter.koplugin /koreader/plugins/menu_sorter.koplugin && ./kodev build && ./kodev run"
