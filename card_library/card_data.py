"""Fetch only gameplay fields for the active deck. No image or flavor data."""
import json
import urllib.request
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FIELDS = ("name", "mana_cost", "type_line", "oracle_text", "power", "toughness", "loyalty", "defense")


def request(path, payload=None):
    req = urllib.request.Request("https://api.scryfall.com/cards/" + path,
        data=json.dumps(payload).encode() if payload else None,
        headers={"User-Agent": "SkyGarden/0.1 (local deck viewer)", "Accept": "application/json",
                 "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as response:
        return json.load(response)


def main():
    deck = json.loads((ROOT / "deck_import/active.json").read_text())
    names = sorted({row["name"] for group in ("library", "commanders") for row in deck[group]})
    result = {}
    aliases = {n.casefold().replace("’", "'"): n for n in names}
    for i in range(0, len(names), 75):
        if i:
            time.sleep(.2)
        batch = names[i:i+75]
        response = request("collection", {"identifiers": [{"name": n.split(" // ")[0]} for n in batch]})
        for card in response["data"]:
            faces = card.get("card_faces", [card])
            for label in {card["name"], faces[0]["name"]}:
                key = aliases.get(label.casefold().replace("’", "'"))
                if key:
                    result[key] = [{k: f[k] for k in FIELDS if k in f} for f in faces]
    missing = set(names) - result.keys()
    if missing:
        raise SystemExit(f"Unresolved cards: {sorted(missing)}")
    dest = ROOT / "card_view/card_data.json"
    dest.write_text(json.dumps(result, ensure_ascii=False, indent=2))
    print(len(result), "cards,", sum(map(len, result.values())), "faces")


if __name__ == "__main__":
    main()
