Stop the game. In Finder place card_library directly next to card_view and deck_import. It is hidden in the Godot FileSystem by .gdignore so CSVs in this folder do not become translation resources.
In Terminal:
cd ~/mtg-simulator
python3 card_library/library.py --install

This updates only card_view/view.gd (backed up as card_library/original_view.backup), imports from card_library/inbox and writes coverage.tsv and issues.tsv. Return to Godot, reload changed scripts and allow import before playing. To restore the old panel: cp card_library/original_view.backup card_view/view.gd

For later imports, put your own files in inbox and run:
python3 card_library/library.py
Or pass a folder path as the last argument instead. Python 3.9+, no dependencies. UTF-8 text. CSV headers: key,name,text or name,text. Copy rona-template.csv into inbox and fill text cells as needed. A key takes priority. Images PNG, JPG, JPEG or WebP. Name by face (e.g. Soporific Springs.txt) or by exact key (mh3-241-back.txt). Each file corresponds to one face. Use separate image and text files if desired. Extra files and conflicting candidates skipped. For a replacement, move the previous matching file out of card_view/images and remove conflicting candidates before running again. Source files never moved. Matching uses current active.json only. Older imports persist in card_view/images and are reused by printing key. Rerun after changing decks. No online downloads. Reports count unique faces, not quantity. The original viewer still picks the first matching printing by card name. Keep local assets private and out of Git if appropriate.
