#!/usr/bin/python3
"""Makes what the showcase film needs, all from the real app: STL exports and window pictures.

    tools/showcase/make-assets.py OUT_DIR

make-video runs this with LATHE naming the app to use; otherwise that is ./lathe.
The app window opens briefly for every picture.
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
LATHE = os.environ.get('LATHE', ROOT + '/lathe')
OUT = os.path.abspath(sys.argv[1])
ONLY = sys.argv[2:]  # any of 'parts', 'mould', 'window', 'home' and 'cli'; everything when empty

# Steps in each animated part; the shots in film/ count on these.
HOLLOW, SWIRL, DRAIN = 36, 54, 30
RIM, SWAY, PATTERN, WEAVE = 24, 24, 12, 12  # for each kind of rim, sway, pattern and weave
RESIZE = 24  # for each of taller, wider and oval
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
    bowl = example('bowl-wavy')
    for shape in ('Soft', 'Pointed'):
        for i in range(RIM):
            w = dict(bowl['waves'], shape=shape, count=7 if shape == 'Soft' else 9, height_mm=mix(0.2, 12, ease(i / (RIM - 1))))
            jobs.append((f'rim_{shape.lower()}_{i:02}', dict(bowl, waves=w)))
    for kind, mm in (('Wave', 9), ('Corkscrew', 8)):
        for i in range(SWAY):
            s = dict(enabled=True, kind=kind, bends=2, turns=2.0, distance_mm=mix(0.5, mm, ease(i / (SWAY - 1))))
            jobs.append((f'sway_{kind.lower()}_{i:02}', dict(vase, sway=s, hollow=thin)))
    for shape, more in (('Diamonds', dict(ratio=1.5)), ('Hexagons', dict(ratio=1.15)), ('Bricks', dict(ratio=0.5)), ('Scales', dict(ratio=1.0, corner=0.5))):
        for i in range(PATTERN):
            most = 2.0 if shape == 'Scales' else 1.2
            p = dict(enabled=True, shape=shape, cells=16, samples=14, depth_mm=max(most * ease(i / (PATTERN - 1)), 0.01), **more)
            jobs.append((f'pattern_{shape.lower()}_{i:02}', dict(vase, pattern=p, hollow=thin)))
    for style, ratio in (('Basket', 0.4), ('Cloth', 1.0), ('Diagonal', 1.0)):
        for i in range(WEAVE):
            p = dict(example('vase-basket')['pattern'], weave=style, ratio=ratio, depth_mm=max(2.0 * ease(i / (WEAVE - 1)), 0.01))
            jobs.append((f'weave_{style.lower()}_{i:02}', dict(vase, pattern=p, hollow=thin)))
    jobs += resize()
    pot = example('planter')
    for i in range(DRAIN):
        d = dict(pot['drainage'], diameter_mm=mix(1.0, 8.0, ease(i / (DRAIN - 1))), ring=0.6)
        jobs.append((f'drain_{i:02}', dict(pot, drainage=d)))
    with ThreadPoolExecutor(6) as pool:
        for name, said in pool.map(export, jobs):
            if name.endswith('_00') or '_' not in name:
                print(name, said)


def resize():
    """A small round planter grows taller, then wider, then becomes the oval example."""
    oval = example('planter-oval')
    wide, tall = 2 * max(a['x'] for a in oval['anchors']), max(a['y'] for a in oval['anchors'])
    jobs, sizes = [], []
    for i in range(3 * RESIZE):
        up, out, flat = (ease(min(max((i - k * RESIZE) / (RESIZE - 1), 0), 1)) for k in range(3))
        w, h, ratio = mix(0.7, 1, out), mix(0.7, 1, up), mix(1, oval['depth_ratio'], flat)
        anchors = [{k: v * (w if 'x' in k else h) if isinstance(v, (int, float)) and not isinstance(v, bool) else v for k, v in a.items()} for a in oval['anchors']]
        jobs.append((f'resize_{i:02}', dict(oval, anchors=anchors, depth_ratio=ratio)))
        sizes.append(f'{wide * w:.0f} × {wide * w * ratio:.0f} × {tall * h:.0f} mm')
    open(f'{OUT}/parts/resize.txt', 'w').write('\n'.join(sizes) + '\n')
    return jobs


def mould():
    """The planter's printed mould, and the planter as it is cast in it: upside down."""
    pot = example('planter')
    pot['drainage'] = dict(pot['drainage'], chamfer=False)
    src, d = f'{OUT}/json/mould.json', f'{OUT}/mould'
    json.dump(pot, open(src, 'w'))
    shutil.rmtree(d, ignore_errors=True)
    subprocess.run([LATHE, 'mould', src, '-o', d], check=True)
    subprocess.run([LATHE, 'export', src, '-o', d + '/part.stl'], check=True)


def shoot(png, folder, env):
    """One window picture. A failed one must not leave an older picture in its place."""
    if os.path.exists(png):
        os.remove(png)
    subprocess.run([LATHE, '--dir', folder], env={**os.environ, 'LATHE_SHOT': png, **env}, capture_output=True, timeout=60)
    if not os.path.exists(png):
        sys.exit(f'no picture for {os.path.basename(png)}: is the screen on and unlocked?')
    subprocess.run(['sips', '-Z', '1240', png], capture_output=True, check=True)


def picture(name, profile, **env):
    d = f'{OUT}/app/{name}'
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d + '/profiles')
    json.dump(profile, open(f"{d}/profiles/{profile['name']}.json", 'w'))
    json.dump(dict(version=1, exports=[], seeded=True), open(d + '/library.json', 'w'))
    e = dict(LATHE_OPEN='1', LATHE_SHOT_DELAY_MS='700')
    e.update({'LATHE_' + k: v for k, v in env.items()})
    shoot(f'{OUT}/window/{name}.png', d, e)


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
    vase = example('vase-scales', name='Scaled vase')
    for i in range(TURN):
        picture(f'turn_{i:02}', vase, TAB='3d', YAW=str(0.4 + i * math.radians(4)), SHOT_DELAY_MS='1100')


def home():
    """Home with a small collection, then with each letter of the search typed."""
    d = f'{OUT}/app/Documents/Lathe'
    shutil.rmtree(f'{OUT}/app/Documents', ignore_errors=True)
    os.makedirs(d + '/profiles')
    os.makedirs(f'{OUT}/app/Documents/prints')
    now, hour, thin = time.time(), 3600, dict(enabled=True, rim='Rounded')
    shown = [('Scaled vase', example('vase-scales'), 0.1), ('Planter', example('planter'), 3), ('Ruffled bowl', example('bowl-wavy'), 26),
             ('Swaying vase', example('vase-sway'), 49), ('Fluted vase', example('vase-flutes', hollow=thin), 73), ('Oval planter', example('planter-oval'), 121),
             ('Basket vase', example('vase-basket'), 146), ('Diamond vase', example('vase-diamonds', hollow=thin), 150)]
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
        e = dict(HOME=OUT + '/app', LATHE_SHOT_DELAY_MS='2500')
        if i:
            e.update(LATHE_ACTION='search', LATHE_SEARCH=SEARCH[:i])
        shoot(f'{OUT}/window/home_{i:02}.png', d, e)


def cli():
    """Runs the commands the film types, and keeps what they print."""
    d = OUT + '/cli'
    os.makedirs(d, exist_ok=True)
    lines = []
    for file, args in (('vase-hollow', 'export vase-hollow.json -o vase.stl'), ('planter', 'mould planter.json')):
        shutil.copy(f'{ROOT}/examples/{file}.json', d)
        said = subprocess.run([LATHE, *args.split()], cwd=d, capture_output=True, text=True, check=True).stderr
        lines += ['$ lathe ' + args, *said.strip().split('\n')]
    open(OUT + '/cli.txt', 'w').write('\n'.join(lines) + '\n')
    print('\n'.join(lines))


for d in ('json', 'parts', 'window', 'app'):
    os.makedirs(f'{OUT}/{d}', exist_ok=True)
for make in (parts, mould, window, home, cli):
    if not ONLY or make.__name__ in ONLY:
        make()
