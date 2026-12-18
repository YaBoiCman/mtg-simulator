# Sky Garden • Zone playtesting
Open project.godot in Godot 4.8 and press F5. Choose Project deck for the bundled Rona example, or paste an Archidekt or Moxfield export and click Review deck. Open TXT or CSV reads a local file directly. Use plain text or CSV with one card per line, quantity and name. Keep section headings or category tags. If unmarked, enter the commander name exactly as listed, separating partners with a semicolon. Deck URLs are not supported.

Load missing rules from Scryfall optionally sends missing card names and caches gameplay data locally. Deal opening hands saves the latest imported list on this device for Last import without changing active.json. Restart with F5 to choose again. Practice mode mirrors the selected deck.

## Bracket matching
Choose your own bracket (1–5) in Opponent decks. Find online & shuffle samples a page of public Archidekt Commander lists and checks up to seven candidates. Only same-bracket decks with a commander and 100 active cards qualify. These are declared brackets, not power estimates or full legality checks. Decks are saved locally in user://opponents.json. Shuffle saved works offline. Use each rival’s dropdown for manual choices. No two seats can share a commander, including partners.

For Moxfield or Archidekt exports, review each list, select its bracket and click Save deck. Then review your own list, select its bracket and shuffle. A saved export is eligible only under the bracket you assigned. The game will not fill missing seats from other brackets. The optional Moxfield live adapter requires a provider-approved user agent supplied via SKY_GARDEN_MOXFIELD_USER_AGENT. Live Moxfield access could not be verified. Public API availability can change.

Load missing rules after choosing opponents to include their cards. The game sends card names to Scryfall only when you request this. The deck search sends the bracket to Archidekt, without uploading your list.

## Manual mana payment
Rules-assisted mana starts checked on the pregame screen. Load missing rules before dealing for printed costs. After Keep, the mode button above the mana panel switches between Rules-assisted and Sandbox. Switching clears all floating mana and preserves the board.

Play a basic land with a left click. Double-click it on the board to produce one mana, or use its right-click menu to tap without producing mana. Ready counts untapped basic lands. Floating is spendable now. Potential adds both. W, U, B, R, G and C mean white, blue, black, red, green and colorless. Wastes produces C. Nonbasic lands and artifacts do not produce mana yet.

Click a spell in hand or cast from the command zone. The game reserves specific symbols first. If the generic portion has multiple payments, use + and − and confirm. Close cancels without spending. A failed payment keeps the card and mana. Floating mana clears on each phase change. Basic lands untap at the start of their controller's next turn.

Only printed fixed costs are supported. Missing costs, X, hybrid and Phyrexian symbols require Sandbox. Instants and sorceries go directly to the graveyard. Other paid cards enter the battlefield. No spell effects, stack, timing checks, land limits, cost adjustments or commander tax yet.

## Try it in Sandbox
1. Mulligan reshuffles and deals seven. Keep Hand shows the HUD. The opening library contains 92 cards.
2. Click Command zone → Play to battlefield. Right-click Rona and move her to the graveyard. Click Graveyard → choose Rona → Return to command zone.
3. In hand, left-click to play, right-click to inspect, or Shift-click for moves. The Hand list also works for crowded hands and trackpads.
4. Double-click a board card to rotate. Right-click for its actions. A card moved to the library will be drawn next. Returning to play resets rotation.
5. Use −/+ for your own life or Life totals for any of four seats. Draw and zone counts update immediately. Advance phases manually for each player. Round increments after all four seats.
6. After Keep, click Kael, Lysera or Thorn. Hand and library show counts only. Open Command zone, Battlefield, Graveyard or Exile to inspect public cards. Close the inspector to return to the list.
7. To change decks or add local media see deck_import and card_library. Keep main.gd as supplied: older README preload instructions refer to earlier builds. Match state now reads active.json directly. Keep any original project and Git history separately.

## Scope
Match changes last for the running match; restarting resets it. Cards keep copy IDs and printing metadata across moves. Each seat has a separately shuffled deck. Your mulligans affect only your hand. Opponents take no automatic actions yet. No AI, official assets, or rules database added. Fallback Inspect uses the supplied metadata if local media is absent. Very crowded boards shrink cards.
 
## Test
With the supplied Rona deck, after Godot imports assets, run godot --headless -s tests/match_test.gd from the project directory if the Godot command is installed. Run the separate Phase 11 checks with `godot --headless --quit-after 300 -s tests/opponent_test.gd`. Look for PASS and no script errors in each run.

## Phase 12 actions

The table controls call MatchState shortcuts such as move_for, draw_for and adjust.
Each builds a GameAction with a seat, action kind, match revision and any required
card ID, destination or delta. MatchState.validate checks the request without
changing state. MatchState.submit returns an ok flag with either a reason or a
public event. Rejected requests leave the revision unchanged. Successful requests
advance it once. The action_applied signal is synchronous. Schedule any follow-up
decision after submit returns to avoid overlapping actions.

For future controllers, the trusted game loop chooses the seat and passes only
the result of decision(seat) to the agent. The agent returns a choice index.
Keep the original seat and revision in the game loop.

```gdscript
var seat = state.turns.current_player
var snapshot = state.decision(seat)
var version = snapshot.revision
var index = controller.pick(snapshot)
var result = state.choose(seat, version, index)
```

The controller in this example is a placeholder. A stale decision needs a fresh
snapshot. The model rebuilds the choices before execution. A snapshot includes
the deciding seat's own hand and public information for every seat. Neither
library order nor other hands are included. Avoid passing the controller the
full model, the manual submit interface or scene nodes.

Rules-assisted choices include producing basic mana and affordable casts. Sandbox allows free movement. Draw frequency is unrestricted. Turn advancement stays manual. Run the mana checks with `godot --headless --quit-after 300 -s tests/mana_test.gd`. Run the headless action checks with
`godot --headless --quit-after 300 -s tests/action_test.gd`.
