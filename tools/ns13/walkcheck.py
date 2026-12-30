#!/usr/bin/env python3
"""Проверка проходимости палубы NS-13 глазами игрока. Запускать до и после каждой правки карты:
    python3 tools/ns13/walkcheck.py [карта.dmm]
Плотность объектов берётся из tools/ns13/collision.txt (снята с запущенной игры: тип|density|border|bw|bh).
Ошибки: отрезанный пол, дверь, за которой тупик, предмет, к которому не подойти, консоль лицом в стену,
настенный предмет не на стене."""
import re, sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
MAP = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '../../maps/ns13/ns13-1.dmm')
START = (75, 22)                    # коридор
NICHES = {(36, 18)}                 # ниша за дверью водяного бака: с неё обслуживают пульт воды и водозабор, так и задумано
D = {1: (0, 1), 2: (0, -1), 4: (1, 0), 8: (-1, 0)}
dense, border = {}, {}
for line in open(os.path.join(HERE, 'collision.txt'), encoding='utf8'):
    p = line.strip().split('|')
    if len(p) >= 4:
        dense[p[1]], border[p[1]] = p[2] == '1', p[3] == '1'
# новые типы, которых не было в снимке: плотность по предку
NEW = (('/obj/structure/closet/walllocker', False), ('/obj/structure/closet', True), ('/obj/machinery/vending', True),
       ('/obj/machinery/computer', True), ('/obj/structure/table', True), ('/obj/machinery/fabricator', True),
       ('/obj/structure/bookcase', True), ('/obj/structure/dispenser', True), ('/obj/machinery/portable_atmospherics', True),
       ('/obj/machinery/disposal', True), ('/obj/structure/disposaloutlet', True))

def is_dense(p):
    if p in dense:
        return dense[p]
    for k, v in NEW:
        if p.startswith(k):
            return v
    return False

def load(path):
    text = open(path, encoding='utf8').read().replace('\r', '')
    keys = {}
    for m in re.finditer(r'^"(\w+)" = \((.*?)\)$', text, re.M | re.S):
        body, out, depth, cur, quote = m.group(2).strip(), [], 0, '', False
        for ch in body:
            if ch == '"': quote = not quote
            if not quote:
                depth += ch in '{('; depth -= ch in '})'
                if ch == ',' and depth == 0:
                    out.append(cur.strip()); cur = ''; continue
            cur += ch
        out.append(cur.strip())
        keys[m.group(1)] = out
    g = {}
    for m in re.finditer(r'^\((\d+),(\d+),1\) = \{"\n(.*?)\n"\}', text, re.M | re.S):
        x, col = int(m.group(1)), m.group(3).split('\n')
        for i, k in enumerate(col):
            g[(x, len(col) - i)] = keys[k]
    return g

def path_of(o): return o.split('{')[0].strip()
def var(o, name, default=0):
    m = re.search(r'\b%s = (-?\d+)' % name, o)
    return int(m.group(1)) if m else default

WALLMOUNT = ('extinguisher_cabinet', 'medical_wall', 'walllocker', 'fireaxecabinet', 'status_board', 'wall_geiger',
             'light_switch', 'radio/intercom', 'button/blast_door', 'power/apc', 'ns13_lift')

def analyse(g):
    wall, door, solid, edge = set(), set(), {}, {}
    for p, objs in g.items():
        for o in objs:
            t = path_of(o)
            if t.startswith('/turf'):
                if is_dense(t) or '/wall' in t or '/turf/space' in t or 'ns13_void' in t: wall.add(p)
            elif t.startswith('/area'):
                continue
            elif '/door/airlock' in t or 'submarine_hatch' in t:
                door.add(p)
            elif '/door/blast' in t or '/door/window' in t:
                continue
            elif 'wingrille_spawn' in t or 'wall_frame' in t or ('/window/' in t and t.endswith('/full')):
                wall.add(p)
            elif border.get(t) or t.startswith('/obj/structure/railing'):
                d = var(o, 'dir', 2)
                if d in D: edge.setdefault(p, set()).add(D[d])
            elif is_dense(t) and '/obj/item/' not in t:
                solid.setdefault(p, []).append(t)
    free = {p for p in g if p not in wall and p not in solid}
    def can(a, b):
        d = (b[0] - a[0], b[1] - a[1])
        return d not in edge.get(a, ()) and (-d[0], -d[1]) not in edge.get(b, ())
    def nbrs(p):
        return [(p[0] + dx, p[1] + dy) for dx, dy in D.values()]
    def flood(s, blocked=()):
        seen, st = {s}, [s]
        while st:
            a = st.pop()
            for b in nbrs(a):
                if b in free and b not in seen and b not in blocked and can(a, b):
                    seen.add(b); st.append(b)
        return seen
    reach = flood(START)
    area = {p: next((path_of(o).split('/')[-1] for o in objs if o.startswith('/area')), '') for p, objs in g.items()}
    bad = []
    for p in sorted(free - reach):
        if area[p] not in ('space', 'ballast', 'ns13'):
            bad.append(('cut off floor', p, area[p]))
    for p in sorted(door):
        for axis in (((-1, 0), (1, 0)), ((0, -1), (0, 1))):
            sides = [(p[0] + dx, p[1] + dy) for dx, dy in axis]
            if all(s not in wall for s in sides):
                for s in sides:
                    if s in solid:
                        bad.append(('door blocked', p, solid[s][0].split('/')[-1], s))
                    elif len(flood(s, door)) < 4:
                        if s not in NICHES: bad.append(('door leads to a dead pocket', p, s))
    for p, objs in solid.items():
        for t in objs:
            if p == (60, 27) and 'turbine_desk' in t: continue   # глухой угол пульта БЩУ без кнопок: перед ним стоит мусорка (замечание автора 30.12)
            if 'tank_glass' in t or '/grille' in t or '/window' in t or 'water_tank' in t: continue
            if not any(n in reach and can(n, p) for n in nbrs(p)):
                bad.append(('cannot reach', p, t))
    for p, objs in g.items():
        for o in objs:
            t = path_of(o)
            if '/obj/machinery/computer' in t and p not in wall:
                d = var(o, 'dir', 2); back = (p[0] - D[d][0], p[1] - D[d][1]); front = (p[0] + D[d][0], p[1] + D[d][1])
                if back not in wall and back not in solid or front in wall:
                    bad.append(('console turned wrong', p, t.split('/')[-1], 'dir', d))
            if any(n in t for n in WALLMOUNT) and p not in wall:
                px, py = var(o, 'pixel_x'), var(o, 'pixel_y')
                target = (p[0] + (px > 15) - (px < -15), p[1] + (py > 15) - (py < -15))
                if target == p or target not in wall:
                    bad.append(('wall item not on a wall', p, t.split('/')[-1]))
    return bad

if __name__ == '__main__':
    bad = analyse(load(MAP))
    for b in bad: print(*b)
    print('walkcheck: %d problem(s)' % len(bad))
    sys.exit(1 if bad else 0)
