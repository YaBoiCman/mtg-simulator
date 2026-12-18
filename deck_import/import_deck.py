"""Offline, quantity-first text deck importer. Requires only Python 3."""
import argparse, json, re
from pathlib import Path

def parse(text, commanders=()):
    result = {"library": [], "commanders": [], "excluded": []}
    headings = {"deck":"library", "mainboard":"library", "main deck":"library",
                "commander":"commanders", "commanders":"commanders",
                "sideboard":"excluded", "maybeboard":"excluded", "considering":"excluded"}
    section = "library"
    wanted = {x.casefold() for x in commanders}
    for i, raw in enumerate(text.splitlines(),1):
        line = raw.strip()
        if not line: continue
        key = line.removeprefix("//").strip().rstrip(":").casefold()
        if key in headings:
            section = headings[key]
            continue
        match = re.fullmatch(r"([1-9]\d*)[xX]?\s+(.+)", line)
        if not match: raise ValueError(f"Line {i}: expected a quantity or known heading: {line}")
        qty, body = match.groups()
        cats = re.findall(r"\[([^\]]+)\]", body)
        tags = [s.strip() for group in cats for s in group.split(",")]
        names = {t.split("{")[0].casefold() for t in tags}
        body = re.sub(r"\s*\[[^\]]+\]", "", body).strip()
        foil = bool(re.search(r"\s+\*F\*$",body))
        body = re.sub(r"\s+\*F\*$","",body)
        edition = re.search(r"\s+\(([a-zA-Z0-9]+)\)(?:\s+([^\s]+))?$",body)
        code, number = edition.groups() if edition else (None,None)
        name = body[:edition.start()].strip() if edition else body.strip()
        if not name or any(x in name for x in ['[',']','*F*','^Label']):
            raise ValueError(f"Line {i}: unsupported metadata: {line}")
        zone = section
        if section=="excluded" or "{nodeck}" in line.casefold() or names & {"sideboard","maybeboard","considering"}:
            zone = "excluded"
        elif "commander" in names or {name.casefold(),name.split(" // ")[0].casefold()} & wanted:
            zone = "commanders"
        result[zone].append(dict(name=name,quantity=int(qty),set=code,collector=number,foil=foil,categories=tags))
    if not result["library"]: raise ValueError("Empty library. Check the Deck heading.")
    if not result["commanders"]: raise ValueError("No commander. Use --commander 'Name' or a Commander section followed by Deck.")
    return result

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("file",type=Path)
    p.add_argument("--commander",action="append",default=[])
    args=p.parse_args()
    try: data=parse(args.file.read_text(encoding="utf-8-sig"),args.commander)
    except (OSError,ValueError) as error: p.error(str(error))
    counts={k:sum(c["quantity"] for c in v) for k,v in data.items()}
    print(counts)
    print("Commanders:",[c["name"] for c in data["commanders"]])
    if counts["library"]+counts["commanders"]!=100: print("Warning: active deck size differs from 100.")
    output=Path(__file__).with_name("active.json")
    if output.resolve()==args.file.resolve(): p.error("Input must be a text export.")
    output.write_text(json.dumps(data,indent=2,ensure_ascii=False),encoding="utf-8")
    print("Saved", output)
