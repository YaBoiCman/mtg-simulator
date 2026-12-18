# Sky Garden • Zone playtesting
Open project.godot in the Godot 4.8 Project Manager. Run Main. The bundled active deck is the uploaded Rona list. No Python install is needed for play.
 
## Try it
1. Mulligan reshuffles and deals seven. Keep Hand shows the HUD. The opening library contains 92 cards.
2. Click Command zone → Play to battlefield. Right-click Rona and move her to the graveyard. Click Graveyard → choose Rona → Return to command zone.
3. In hand, left-click to play, right-click to inspect, or Shift-click for moves. The Hand list also works for crowded hands and trackpads.
4. Double-click a board card to rotate. Right-click for its actions. A card moved to the library will be drawn next. Returning to play resets rotation.
5. Use −/+ for your own life or Life totals for any of four seats. Draw and zone counts update immediately. Advance phases manually for each player. Round increments after all four seats.
6. To change decks or add local media see deck_import and card_library. Keep main.gd as supplied: older README preload instructions refer to earlier builds. Match state now reads active.json directly. Keep any original project and Git history separately.

## Scope
Free-play sandbox. Changes last for the running match; restarting resets it. Cards keep copy IDs and printing metadata across moves. Commander placement is manual, with no automatic costs or rules checks. Other seats have manual life and turns only. No AI, official assets, or rules database added. Fallback Inspect uses the supplied metadata if local media is absent. Very crowded boards shrink cards.
 
## Test
With the supplied Rona deck, after Godot imports assets, run godot --headless -s tests/match_test.gd from the project directory if the Godot command is installed. Look for PASS.
