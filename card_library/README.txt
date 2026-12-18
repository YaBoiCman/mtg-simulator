Sky Garden artwork on Mac

Loose illustrations (recommended for saving disk space)
Put your own or permitted fan illustrations directly in card_library/art and restart the game.
No Python, bulk download or duplicate import required. This folder is ignored by the Godot
importer and private files here are ignored by Git. This workflow runs from the project
folder. Loose files in this ignored folder are not bundled into exported builds.

Use the set code in lowercase, a hyphen and the collector number, e.g. mom-75.png.
Add -back for a reverse face, e.g. mom-75-back.png. Alternatively use the face name
such as Island.jpg to cover every printing. Replace invalid filename characters with
underscores. Supported extensions are .png .jpg .jpeg .webp. Landscape art around 3:2
fits best. Loose images are resized in memory to at most 1024 pixels on the long edge.
Original files are untouched. The cache retains up to 16 loose textures in addition to
references held by visible cards. Use reasonably sized source files to limit decoding costs.

Full card faces and optional text
Complete framed card images in card_view/images take priority over loose illustrations.
Use the same filename rules. Godot imports these files. For rules text use the printing
key and .txt. For the optional legacy bulk importer put files in card_library/inbox and run
python3 card_library/library.py
from the project root. This COPIES matched files into card_view/images and updates
coverage.tsv and issues.tsv for the active deck. Reports exclude loose art.
It also accepts UTF-8 CSV with key,name,text or name,text. Ambiguous matches and existing
files are skipped. The old --install flag is accepted but no longer modifies the viewer.

Within each image type exact printing wins over face name. Without a supplied image
the hand displays a rules preview. Right-click for full abilities, cost and stats.

Gameplay data
After changing decks run python3 card_library/card_data.py from the project root.
This sends the active card names to https://api.scryfall.com/cards/collection in
batches up to 75 and replaces card_view/card_data.json after all names resolve.
It does not download any images. Local .txt overrides still take priority.
Restart the game to use refreshed data. Rules display does not automate abilities.
