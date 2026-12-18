# Sky Garden | Godot tabletop project

## Start here
- Treat local code as authoritative. Check git status and read project.godot, scripts/main.gd, scripts/match_state.gd, ui/zones.gd and tests/match_test.gd first. If the last three are missing, flag the older project copy before editing. Do not overwrite local edits, replace the repository with a ZIP, or push without a request.
- Godot 4.8, GDScript, macOS Apple Silicon. Python 3.9+ standard library tools for offline imports. No Python runtime dependency during play. Prefer small tested changes and brief explanations of what changed and how to try it on Mac.
- Goal: an original first-person fantasy tabletop deck playtester for the user's supplied decks with three eventual computer opponents. Emphasize legible decisions, a tactile 3D board, illustrated portraits, a fanned 2D hand and restrained, colorful hand-painted landscapes. Keep the existing Sky Garden layout and controls. Use original or user-provided assets. Later allow avatars from user-supplied commander art.

## Last tested baseline: Zones
- main.tscn loads scripts/main.gd. scripts/match_state.gd owns a single deck, per-copy IDs, zone lists and life for four seats. State lasts for the current session only. Card identity survives moves. IDs are local to the deck.
- card_view/hand.gd and board.gd extend scripts/hand_manager.gd and battlefield.gd. card_view/view.gd inspects local face files. ui/zones.gd handles zone actions and life. scripts/turn_manager.gd cycles five manual stages. HUD highlights the active seat through rivals/rivals.gd. Opponents currently have no independent deck or decision engine.
- deck_import/active.json contains the user's Rona example. 1 commander, 99 in library before drawing, 7 opening cards, 92 left, 8 excluded. Mulligan simply redeals seven. deck_import/import_deck.py replaces active.json; test imports on copies. Text formats only. card_library/library.py imports local files. Missing rules text or images is expected. No full rules engine, AI, or automatic card downloads. Old README preload examples predate Zones.
- After Keep: left click to play, right click to inspect hand cards, Shift-click for hand actions. Board double-click rotates, right-click opens actions. Command zone, Hand, Graveyard, Exile, life controls and Draw are manual.
- Previous editor p_gutter messages were not reproduced headlessly. Check actual logs before diagnosing.

## Verification
Run from the project root. On Mac use the Godot executable on PATH or /Applications/Godot.app/Contents/MacOS/Godot if present.
    godot --headless --import
    godot --headless --quit-after 300 -s tests/match_test.gd
Check for PASS and no script errors, not just process exit status. This regression uses the bundled Rona fixture. Keep it separate from new tests. Headless testing does not verify visual appearance. Check HUD at 1152 x 648 and with window resizing when possible.

## Proposed next milestone, when requested
Give each opponent independent zones, shuffled deck and opening hand. Allow separate deck data per seat, using copies of the supplied deck as initial fixtures. Use a seat plus copy ID for identity and one source of truth for life totals. Test that moving or drawing a card for one seat cannot change another. Keep opponent hands private. Show public counts and public zones when clicking portraits. Preserve manual phase controls. Defer autonomous play until state isolation works. Report tests and limitations.
