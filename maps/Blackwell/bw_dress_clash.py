# Does anything in the dressing run into what the map already has? blender -b --factory-startup --python bw_dress_clash.py -- <boxes.txt>
# boxes.txt: one `name;x,y,z;x,y,z` (min, max) per prop / lamp, dumped from Studio. Prints our props with many points inside one.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bw_dress as D
B = []
for l in open(sys.argv[sys.argv.index('--') + 1], encoding='utf-8'):
    n, a, b = l.strip().split(';'); B.append((n, [float(v) + .12 for v in a.split(',')], [float(v) - .12 for v in b.split(',')]))
for fn, _ in list(D.JOBS) + list(D.JOBS2):
    P = fn(); V = P.solid.V
    for n, a, b in B:
        if 'Pipe' in n or 'PowerBox' in n and 'Gen' not in P.name: pass
        c = sum(1 for v in V if all(a[k] < v[k] < b[k] for k in range(3)))
        if c > 3: print('CLASH', P.name, n, a, c)
