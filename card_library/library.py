"""Local Godot card-asset importer, Python 3.9+. No network or third-party modules."""
import argparse, csv, json, re, shutil, unicodedata
from collections import defaultdict
from pathlib import Path
ROOT = Path(__file__).resolve().parent
PROJECT = ROOT.parent
DEST = PROJECT/'card_view/images'
IMAGES = ('.png','.jpg','.jpeg','.webp')
def norm(s):
    return ''.join(c for c in unicodedata.normalize("NFKD",s.casefold()) if c.isalnum())
def safe(s):
    return re.sub(r'[\\/:*?"<>|]', '_', s)
def faces(deck):
    for group in ('commanders','library'):
        for r in deck[group]:
            base = safe(str(r['set']).lower()+'-'+str(r['collector'])) if r.get('set') and r.get('collector') else safe(r['name'])
            for i,title in enumerate(r['name'].split(' // ')):
                yield base+('-back' if i else ''),title
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder",type=Path,nargs="?",default=ROOT/'inbox')
    p.add_argument("--install",action='store_true',help="Back up and update the previous inspector")
    a=p.parse_args()
    view=DEST.parent/'view.gd'
    if not view.is_file() or not (PROJECT/'deck_import/active.json').is_file():
        p.error('Place card_library next to deck_import and card_view.')
    if not a.folder.is_dir(): p.error('Choose a folder containing your local files.')
    deck=json.loads((PROJECT/'deck_import/active.json').read_text(encoding='utf-8-sig'))
    cards=dict(faces(deck))
    if a.install:
        patch=(ROOT/'inspector.template').read_bytes()
        if view.read_bytes()!=patch:
            backup=ROOT/'original_view.backup'
            if backup.exists(): p.error('Backup exists and inspector has changed. No overwrite.')
            shutil.copyfile(view,backup)
            view.write_bytes(patch)
            print('Updated Inspect. Original saved as card_library/original_view.backup')
    DEST.mkdir(exist_ok=True)
    aliases=defaultdict(set)
    for k,title in cards.items():
        for alias in (k,title): aliases[norm(alias)].add(k)
    pending=defaultdict(list)
    issues=[]
    def add(stem,ext,src,content=None):
        matches=aliases.get(norm(stem),set())
        if len(matches)!=1:
            issues.append(('ambiguous' if matches else 'unmatched',str(src))); return
        k=next(iter(matches))
        pending[k,ext=='.txt'].append((ext,src,content))
    for f in sorted(a.folder.rglob('*')):
        if not f.is_file() or f.is_symlink() or f.name.startswith('.') or DEST.resolve() in f.resolve().parents: continue
        ext=f.suffix.lower()
        if ext in IMAGES:
            with f.open('rb') as stream: sig=stream.read(12)
            ok={'.png':sig.startswith(b'\x89PNG\r\n\x1a\n'),'.jpg':sig.startswith(b'\xff\xd8'),'.jpeg':sig.startswith(b'\xff\xd8'),'.webp':sig[:4]==b'RIFF' and sig[8:]==b'WEBP'}
            if ok[ext]: add(f.stem,ext,f)
            else: issues.append(('invalid image header',str(f)))
        elif ext=='.txt':
            try: body=f.read_text(encoding='utf-8-sig').strip()
            except UnicodeError: body=''
            if body: add(f.stem,ext,f,body)
            else: issues.append(('empty or invalid text',str(f)))
        elif ext=='.csv':
            with f.open(encoding='utf-8-sig',newline='') as stream:
                for i,r in enumerate(csv.DictReader(stream),2):
                    body=(r.get('text') or '').strip()
                    if body: add(r.get('key') or r.get('name') or '', '.txt',f'{f.name} row {i}',body)
        else: issues.append(('unsupported',str(f)))
    copied=0
    for (k,is_text),items in pending.items():
        if len(items)>1:
            issues.append(('multiple matches for '+k,', '.join(str(x[1]) for x in items))); continue
        ext,src,body=items[0]
        if any((DEST/(k+x)).exists() for x in (('.txt',) if is_text else IMAGES)):
            issues.append(('kept existing '+k,str(src))); continue
        out=DEST/(k+ext)
        if is_text: out.write_text(body,encoding='utf-8')
        else: shutil.copyfile(src,out)
        copied+=1
    rows=[]
    for k,title in cards.items():
        image=next((k+x for x in IMAGES if (DEST/(k+x)).is_file()),'')
        txt=k+'.txt' if (DEST/(k+'.txt')).is_file() else ''
        rows.append([k,title,image,txt])
    for name,head,values in [('coverage',['key','name','image','text_file'],rows),('issues',['reason','source'],issues)]:
        with (ROOT/(name+'.tsv')).open('w',encoding='utf-8',newline='') as stream:
            w=csv.writer(stream,delimiter='\t');w.writerow(head);w.writerows(values)
    print(f'{copied} new files. {sum(bool(x[2] or x[3]) for x in rows)}/{len(rows)} faces with art or text. {len(issues)} skipped. See coverage.tsv and issues.tsv.')
if __name__=='__main__': main()
