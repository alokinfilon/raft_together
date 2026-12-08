# 0016 Main menu

Date: 2026-12-08. Status: accepted.

## Context

Phase 16 gives the game its Home screen, level list, start-up messages and a way to erase progress.

## Decisions

- Home and the level list are router screens. A run started from the list returns to the list; any other returns Home.
- A load failure is a popup over the menu, not a line of text on it.
- The welcome is one notice, remembered as the profile milestone `milestone.welcome.seen`. It follows only a healthy start.
- Erasing progress takes two yes answers and is not offered for a save from a newer version.
- The development choice of start-up message (`faulting_save_store.gd`) lives in `src/boot/dev_seam/`, not `src/dev/`, because it needs the real serializer and development code may not use `systems`. It works in memory only and holds for one start.
- Menu pictures are drawn by `tools/make_menu_art.gd`, so they are our own work. They are placeholders.
