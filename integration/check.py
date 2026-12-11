"""Run from repository root on macOS with Swift 6, Python 3 and Node 24.9."""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
import json

def read(command):
    return json.loads(run(command, check=True, capture_output=True).stdout)

with TemporaryDirectory() as folder:
    tmp = Path(folder)
    research = tmp/'research'
    run(['python3','-B','-m','markets.demo',research],check=True,stdout=-1)
    row = json.loads((research/'inventory.json').read_text())[0]
    if not row['metals']:
        raise ValueError('Expected a research observation tagged for metal content')
    observation = tmp/'observation.json'
    observation.write_text(json.dumps(row))
    app = tmp/'compare'
    run(['swiftc','-swift-version','6','-j','4','-module-cache-path',tmp/'modules',
         *sorted(Path('apple/Sources/BullionCore').glob('*.swift')),'integration/Compare.swift','-o',app],check=True)
    example = json.loads(Path('integration/example.json').read_text())
    for fee, pieces, change in [(10,90,0),(11,89,31)]:
        case = tmp/'case.json'
        case.write_text(json.dumps(dict(example,entryFee=fee)))
        for name,command,flags in [('web',['node','integration/web.mjs'],[True,True,False,False,False]),
                                  ('apple',[app],[True,True,True,True,False])]:
            result = read([*command,case,observation])
            expected = [3000,pieces,change,flags,False]
            if result != expected:
                raise ValueError((name,result,expected))
            print(name,fee,result)
