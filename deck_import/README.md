# Offline deck import
Move deck_import alongside scripts in the Godot project. Inside main.gd change the hand manager preload path from res://scripts/hand_manager.gd to res://deck_import/imported_hand.gd. Keep the original script. Reverse the path to undo. The bundled active.json is ready to play. Press Keep to see Draw (92).
For a different deck stop the game and run from the project root with Python 3.9+:
python3 deck_import/import_deck.py deck_import/rona.txt
This replaces active.json. Supply another text file instead of rona.txt to switch decks. For unmarked lists append --commander "Exact Name". Repeat for multiple names. Use quantity-first text, optionally with set and collector number. If using headings put Deck after the Commander section. Review the JSON and counts before running. No URL, CSV, artwork or card database lookup. Use in the editor. Exported games may require including *.json as non-resource files.
Mulligan redeals seven. Colors reflect categories. Full name and color pass through the existing play signal. The existing battlefield and return-to-hand UI do not retain printing metadata. No rules engine or AI included.
