"""Offline Commander deck import, Python 3.9+."""
import argparse
import csv
import io
import json
import re
import tempfile
import unicodedata
from pathlib import Path

BOARDS = {
    "library": {"deck", "main", "mainboard", "main deck", "maindeck", "library"},
    "commanders": {"commander", "commanders", "command zone", "cmdr"},
    "excluded": {"sideboard", "maybeboard", "maybe board", "considering", "companion",
                 "companions", "tokens", "token", "attractions", "stickers", "signature spells"},
}
SECTIONS = {name: zone for zone, names in BOARDS.items() for name in names}


def normalized(value):
    return " ".join(unicodedata.normalize("NFC", value).replace("’", "'").casefold().split())


def text_rows(text):
    section = "library"
    for line_no, raw in enumerate(text.splitlines(), 1):
        line = raw.strip()
        if not line:
            continue
        key = re.sub(r"^(?://|#)\s*", "", line).rstrip(":").strip().casefold()
        if key in SECTIONS:
            section = SECTIONS[key]
            continue
        if line.startswith(("#", "//")):
            continue
        match = re.fullmatch(r"([1-9]\d*)[xX]?\s+(.+)", line)
        if not match:
            raise ValueError(f"Line {line_no}: expected a quantity or section: {line}")
        qty, body = match.groups()
        body, _, hashtags = body.partition(" #")
        tags = [s.strip() for group in re.findall(r"\[([^\]]+)\]", body)
                for s in group.split(",") if s.strip()]
        tags.extend(s.strip() for s in hashtags.split("#") if s.strip())
        body = re.sub(r"\[[^\]]+\]|\^[^^]+\^", "", body).strip()
        flags = []
        while True:
            marker = re.search(r"\s+\*(F|E|CMDR|COMMANDER|COMPANION)\*$", body, re.I)
            if not marker:
                break
            flags.append(marker[1].lower())
            body = body[:marker.start()].strip()
        tags.extend(flag for flag in flags if flag not in ("f", "e"))
        edition = re.search(r"\s+\(([a-zA-Z0-9]+)\)(?:\s+([^\s]+))?$", body)
        code, number = edition.groups() if edition else (None, None)
        name = body[:edition.start()].strip() if edition else body
        if any(c in name for c in "[]^") or re.search(r"\*\w+\*", name):
            raise ValueError(f"Line {line_no}: unsupported metadata: {line}")
        finish = "etched" if "e" in flags else "foil" if "f" in flags else None
        yield line_no, section, name, qty, code, number, finish, tags, None


def csv_rows(text):
    reader = csv.reader(io.StringIO(text, newline=""), strict=True)
    headers = [normalized(h) for h in next(reader)]
    for fields in reader:
        if not any(f.strip() for f in fields):
            continue
        if len(fields) != len(headers):
            raise ValueError(f"Line {reader.line_num}: wrong CSV column count")
        row = dict(zip(headers, (v.strip() for v in fields)))

        def field(*keys):
            return next((row[k] for k in keys if row.get(k)), "")

        board = normalized(field("board", "board type", "section", "zone") or "mainboard")
        if board not in SECTIONS:
            raise ValueError(f"Line {reader.line_num}: unknown board {board}")
        tags = [s.strip().lstrip("#") for column in ("category", "secondary categories", "categories", "tags")
                for s in re.split(r"[,;|]", field(column)) if s.strip()]
        if normalized(field("commander", "is commander")) in ("1", "yes", "true"):
            tags.append("Commander")
        raw_finish = normalized(field("finish", "foil", "foiling", "printing"))
        finish = None
        if raw_finish in ("etched", "etched foil", "foil etched", "e", "*e*"):
            finish = "etched"
        elif raw_finish in ("foil", "true", "yes", "1", "f", "*f*"):
            finish = "foil"
        yield (reader.line_num, SECTIONS[board], field("name", "card name"),
               field("quantity", "count", "qty"), field("edition code", "set code", "set", "edition"),
               field("collector number", "collector #", "collector_number", "collector"),
               finish, tags, field("scryfall id", "scryfall_id") or None)


def parse(text, commanders=()):
    text = text.lstrip("\ufeff").strip()
    if not text:
        raise ValueError("Empty deck export.")
    headers = {normalized(h) for h in next(csv.reader([text.splitlines()[0]]))}
    rows = csv_rows(text) if headers & {"name", "card name"} and headers & {"quantity", "count", "qty"} else text_rows(text)
    result = {zone: [] for zone in BOARDS}
    wanted = {normalized(c) for c in commanders}
    missing = wanted.copy()
    for line_no, section, name, qty, code, number, finish, tags, scryfall_id in rows:
        if not name or not re.fullmatch(r"[1-9]\d*", qty):
            raise ValueError(f"Line {line_no}: expected a card name and positive integer quantity")
        name = re.sub(r"\s*//\s*", " // ", name)
        code = code.lower() if code else None
        if code and not code.isalnum():
            raise ValueError(f"Line {line_no}: export the set code instead of the full edition name")
        names = {normalized(t.split("{")[0]) for t in tags}
        matches = wanted & {normalized(name), normalized(name.split(" // ")[0])}
        zone = section
        if section == "excluded" or names & BOARDS["excluded"] or any("{nodeck}" in t.lower() for t in tags):
            zone = "excluded"
        elif names & BOARDS["commanders"] or matches:
            zone = "commanders"
            missing -= matches
        # Name identity is provisional until a card database resolves aliases.
        result[zone].append(dict(name=name, quantity=int(qty), set=code, collector=number or None,
                                 foil=bool(finish), finish=finish, categories=tags,
                                 scryfall_id=scryfall_id, card_key=normalized(name),
                                 printing_key=f"{code}:{number}" if code and number else None))
    if missing:
        raise ValueError("Commander not found in active cards: " + ", ".join(sorted(missing)))
    if not result["library"]:
        raise ValueError("Empty library. Check the Deck heading.")
    if not result["commanders"]:
        raise ValueError("No commander. Use --commander 'Name' or a Commander section followed by Deck.")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path)
    parser.add_argument("--commander", action="append", default=[])
    parser.add_argument("--output", type=Path, default=Path(__file__).with_name("active.json"))
    args = parser.parse_args()
    if args.output.resolve() == args.file.resolve():
        parser.error("Input and output must be different files.")
    try:
        data = parse(args.file.read_text(encoding="utf-8-sig"), args.commander)
        with tempfile.NamedTemporaryFile(dir=args.output.parent, delete=False) as temp:
            try:
                temp.write(json.dumps(data, indent=2, ensure_ascii=False).encode("utf-8"))
                temp.close()
                Path(temp.name).replace(args.output)
            finally:
                Path(temp.name).unlink(missing_ok=True)
    except (OSError, ValueError, csv.Error) as error:
        parser.error(str(error))
    counts = {k: sum(c["quantity"] for c in v) for k, v in data.items()}
    print(counts)
    print("Commanders:", [c["name"] for c in data["commanders"]])
    if counts["library"] + counts["commanders"] != 100:
        print("Warning: active deck size differs from 100.")
    print("Saved", args.output)


if __name__ == "__main__":
    main()
