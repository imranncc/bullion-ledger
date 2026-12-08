from datetime import datetime
from html import escape, unescape
import json
from pathlib import Path
import re
from .collect import identifier


def captions(text):
    previous = ''
    for block in re.split(r'\n\s*\n',text.replace('\r','')):
        lines = block.splitlines()
        for i,line in enumerate(lines):
            cue = re.match(r'((?:\d+:)?\d\d:\d\d)\.\d+\s+-->',line)
            if cue:
                for raw in lines[i+1:]:
                    words = unescape(re.sub('<[^>]+>','',raw)).strip()
                    if words and words != previous:
                        yield f'[{cue[1]}] {words}'
                    if words:
                        previous = words
                break


def index(posts, destination):
    target = Path(destination)
    target.mkdir(exist_ok=False)
    inventory, table = [], []
    for key,item in sorted(posts.items(),key=lambda pair:pair[1]['date'],reverse=True):
        identifier(key)
        day = datetime.strptime(item['date'],'%Y%m%d').date().isoformat()
        title, creator = item['title'],item['creator']
        lines = list(captions(item.get('captions','')))
        method = 'Captions'
        if not lines:
            lines = item.get('asr',[])
            method = 'Local ASR' if lines else 'Pending'
        metals = bool(re.search(r'\b(gold|silver|bullion)\b',' '.join(lines),re.I))
        filename = key+'.txt' if lines else ''
        if filename:
            (target/filename).write_text('\n'.join([creator,day,title,method,*lines])+'\n')
        inventory.append(dict(id=key,date=day,creator=creator,title=title,method=method,metals=metals,file=filename))
        link = f'<a href="{filename}">{method}</a>' if filename else method
        table.append(f'<tr><td>{day}</td><td>{escape(creator)}</td><td>{"◆ " if metals else ""}{escape(title)}</td><td>{link}</td></tr>')
    (target/'inventory.json').write_text(json.dumps(inventory,indent=2))
    (target/'index.html').write_text("""<!doctype html><meta charset=utf-8><title>Evidence</title>
<style>body{font:18px system-ui;margin:5%;color:#224236}td,input{padding:1em}td{border-bottom:1px solid #ccc}</style>
<h1>Evidence index</h1><p>◆ marks a transcript mention. Check the source before quoting.</p>
<label>Filter <input oninput="for(let row of document.querySelectorAll('tr'))row.hidden=!row.textContent.toLowerCase().includes(this.value.toLowerCase())"></label><table>"""+''.join(table)+'</table>')
    return inventory
