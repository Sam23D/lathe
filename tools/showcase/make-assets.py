#!/usr/bin/python3
"""Makes what the showcase film needs, all from the real app: STL exports and window pictures.

    tools/showcase/make-assets.py OUT_DIR

Needs ./lathe built. The app window opens briefly for every picture.
"""
import json
import math
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LATHE = ROOT + '/lathe'
OUT = os.path.abspath(sys.argv[1])
ONLY = sys.argv[2:]  # any of 'parts', 'window', 'home' and 'cli'; everything when empty

# Steps in each animated part; the film (lathe_showcase.blood) counts on these.
HOLLOW, SWIRL, PATTERN, DRAIN = 36, 54, 36, 30
DRAG, TURN = 36, 24
SEARCH = 'vase'


def example(file, **k):
    d = json.load(open(f'{ROOT}/examples/{file}.json'))
    d.update(k)
    return d


def ease(t):
    """Starts and ends at rest."""
    return t * t * t * (t * (6 * t - 15) + 10)


def mix(a, b, t):
    return a + (b - a) * t


def export(job):
    name, profile = job
    src, dst = f'{OUT}/json/{name}.json', f'{OUT}/parts/{name}.stl'
    json.dump(profile, open(src, 'w'))
    r = subprocess.run([LATHE, 'export', src, '-o', dst], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f'{name}: {r.stderr}')
    return name, r.stderr.strip().split(': ')[-1]


def parts():
    vase = example('vase', samples=20)
    jobs = [('solid', vase)]
    for i in range(HOLLOW):
        t = ease(i / (HOLLOW - 1))
        jobs.append((f'hollow_{i:02}', dict(vase, hollow=dict(enabled=True, rim='Rounded', wall_mm=mix(10, 2, t)))))
    thin = dict(enabled=True, rim='Rounded', wall_mm=2.0)
    for i in range(SWIRL):
        t = ease(i / (SWIRL - 1))
        s = dict(enabled=True, shape='Flutes', creases=12, depth=max(0.14 * min(1, 2.2 * t), 0.0005), twist_deg=200 * t, fade_top=0.0, fade_bottom=0.0)
        jobs.append((f'swirl_{i:02}', dict(vase, steps=192, swirl=s, hollow=dict(thin, follow_creases=True))))
    dia = example('vase-diamonds')
    for i in range(PATTERN):
        p = dict(dia['pattern'], samples=14)
        p['depth_mm'] = max(p.get('depth_mm', 1.2) * ease(i / (PATTERN - 1)), 0.01)
        jobs.append((f'pattern_{i:02}', dict(dia, samples=20, pattern=p, hollow=thin)))
    pot = example('planter')
    for i in range(DRAIN):
        d = dict(pot['drainage'], diameter_mm=mix(1.0, 8.0, ease(i / (DRAIN - 1))), ring=0.6)
        jobs.append((f'drain_{i:02}', dict(pot, drainage=d)))
    with ThreadPoolExecutor(6) as pool:
        for name, said in pool.map(export, jobs):
            if name.endswith('_00') or '_' not in name or name in (f'swirl_{SWIRL - 1:02}', f'pattern_{PATTERN - 1:02}'):
                print(name, said)


def picture(name, profile, **env):
    d = f'{OUT}/app/{name}'
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d + '/profiles')
    json.dump(profile, open(f"{d}/profiles/{profile['name']}.json", 'w'))
    json.dump(dict(version=1, exports=[], seeded=True), open(d + '/library.json', 'w'))
    png = f'{OUT}/window/{name}.png'
    e = dict(os.environ, LATHE_SHOT=png, LATHE_OPEN='1', LATHE_SHOT_DELAY_MS='700')
    e.update({'LATHE_' + k: v for k, v in env.items()})
    subprocess.run([LATHE, '--dir', d], env=e, capture_output=True, timeout=60)
    subprocess.run(['sips', '-Z', '1240', png], capture_output=True, check=True)


def shape(drags):
    """A plain tube with its points dragged part of the way to the sample vase."""
    vase = example('vase')
    tube = [(0, 0), (28, 0), (28, 38), (28, 78), (28, 100)]
    out = []
    for (x, y), a, t in zip(tube, vase['anchors'], drags):
        b = dict(a, x=mix(x, a['x'], t), y=mix(y, a['y'], t))
        for k in ('in_dx', 'out_dx'):
            if k in b:
                b[k] = b[k] * t
        out.append(b)
    return dict(vase, name='Vase', anchors=out)


def window():
    # Three drags, one after another: the belly, the neck, the lip.
    each = DRAG // 3
    for i in range(DRAG):
        t = [ease(min(max((i - k * each) / (each - 1), 0), 1)) for k in range(3)]
        picture(f'drag_{i:02}', shape([1, 1, t[0], t[1], t[2]]))
    dia = example('vase-diamonds', name='Diamond vase', hollow=dict(enabled=True, rim='Rounded'))
    for i in range(TURN):
        picture(f'turn_{i:02}', dia, TAB='3d', YAW=str(0.4 + i * math.radians(4)), SHOT_DELAY_MS='1100')


def home():
    """Home with a small collection, then with each letter of the search typed."""
    d = f'{OUT}/app/Documents/Lathe'
    shutil.rmtree(f'{OUT}/app/Documents', ignore_errors=True)
    os.makedirs(d + '/profiles')
    os.makedirs(f'{OUT}/app/Documents/prints')
    now, hour, thin = time.time(), 3600, dict(enabled=True, rim='Rounded')
    shown = [('Diamond vase', example('vase-diamonds', hollow=thin), 0.1), ('Planter', example('planter'), 3), ('Hex vase', example('vase-hex', hollow=thin), 26),
             ('Highball glass', example('highball'), 49), ('Fluted vase', example('vase-flutes', hollow=thin), 73), ('Pillow swirl', example('vase-pillow-swirl', hollow=thin), 121),
             ('Faceted vase', example('vase-facets', hollow=thin), 480), ('Hollow vase', example('vase-hollow'), 720)]
    exports = []
    for name, profile, hours in shown:
        profile['name'] = name
        path = f'{d}/profiles/{name}.json'
        json.dump(profile, open(path, 'w'))
        os.utime(path, (now - hours * hour,) * 2)
        if len(exports) < 3:
            stl = f"{OUT}/app/Documents/prints/{name.lower().replace(' ', '-')}.stl"
            said = subprocess.run([LATHE, 'export', path, '-o', stl], capture_output=True, text=True, check=True).stderr
            exports.append(dict(path=stl, profile_file=name, name=name, at=int(now - hours * hour), triangles=int(re.search(r'(\d+) triangles', said)[1]), bytes=os.path.getsize(stl), settings=profile))
    json.dump(dict(version=1, exports=exports, seeded=True), open(d + '/library.json', 'w'))
    for i in range(len(SEARCH) + 1):
        png = f'{OUT}/window/home_{i:02}.png'
        e = dict(os.environ, HOME=OUT + '/app', LATHE_SHOT=png, LATHE_SHOT_DELAY_MS='2500')
        if i:
            e.update(LATHE_ACTION='search', LATHE_SEARCH=SEARCH[:i])
        subprocess.run([LATHE, '--dir', d], env=e, capture_output=True, timeout=60)
        subprocess.run(['sips', '-Z', '1240', png], capture_output=True, check=True)


def cli():
    """Runs the commands the film types, and keeps what they print."""
    d = OUT + '/cli'
    os.makedirs(d, exist_ok=True)
    lines = []
    for file, args in (('vase-hollow', 'export vase-hollow.json -o vase.stl'), ('planter', 'export planter.json')):
        shutil.copy(f'{ROOT}/examples/{file}.json', d)
        said = subprocess.run([LATHE, *args.split()], cwd=d, capture_output=True, text=True, check=True).stderr
        lines += ['lathe ' + args, said.strip()]
    open(OUT + '/cli.txt', 'w').write('\n'.join(lines) + '\n')
    print('\n'.join(lines))


for d in ('json', 'parts', 'window', 'app'):
    os.makedirs(f'{OUT}/{d}', exist_ok=True)
for make in (parts, window, home, cli):
    if not ONLY or make.__name__ in ONLY:
        make()
