# Import a Commander deck on Mac

For in-game importing press F5 and use the pregame screen described in START-HERE.md. The following optional Python workflow changes the project deck.

Stop the game. From the project root, run the Python 3.9+ importer with a saved UTF-8 text or CSV export. No packages or network connection are required.

- **Archidekt** — Export quantity-first text with categories enabled. Keep Commander and Maybeboard tags. For CSV include Quantity, Name, Category, Secondary Categories, Edition Code, Collector Number and Finish. Scryfall ID is optional.
- **Moxfield** — Save the “Copy for Moxfield” text in a plain text file. Include the main deck and commanders. When the list has no commander markers, supply the exact name with `--commander`. Repeat for partners. A double-faced card can be selected by its front name. Omit extra boards if the export does not label them.

Preview without changing your active deck:

    python3 deck_import/import_deck.py ~/Downloads/deck.txt --commander "Rona, Herald of Invasion" --output /tmp/preview.json

Check the totals and commander names. To activate the deck, repeat without `--output`. This replaces deck_import/active.json. Start the game with F5. All four seats use separately shuffled copies. To restore the bundled example:

    python3 deck_import/import_deck.py deck_import/rona.txt

Recognized text sections include Commander, Deck, Mainboard, Sideboard, Maybeboard, Considering, Companion and Tokens. After a Commander heading, add a Deck heading before the library. Blank lines do not change sections. Sideboards, companions, tokens and noDeck categories are retained in excluded. Review unmarked lists since missing section information cannot be recovered. CSV requires Name or Card Name plus Quantity, Count or Qty. Use set codes, not full set names.

The importer preserves display names, quantities, tags, foil and etched markers. A normalized card_key matches equivalent name spellings by whitespace, case and apostrophe style. It cannot resolve aliases or match missing back faces. printing_key uses set code and collector number when both are supplied. Godot assigns individual copy IDs per seat. Import does not check legality, fetch art, resolve URLs or simulate card abilities. A size other than 100 produces a warning.

Run the importer tests from the project root with `python3 -B -m unittest discover -s tests -p 'test_import*.py'`.
