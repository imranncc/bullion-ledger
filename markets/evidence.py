from hashlib import sha256
from pathlib import Path
from .collect import identifier


def register(root,items):
    result={}
    for key,name in items:
        identifier(key)
        if key in result:
            raise ValueError('Duplicate source ID')
        if not name:
            result[key]=None
            continue
        if Path(name).name!=name or name in ('.','..'):
            raise ValueError('Only flat local files')
        path=Path(root)/name
        if path.is_symlink() or not path.is_file():
            raise ValueError('Unsafe or missing evidence')
        data=path.read_bytes()
        result[key]=dict(name=name,sha256=sha256(data).hexdigest(),kind='pdf' if data.startswith(b'%PDF-') else 'other')
    return result
