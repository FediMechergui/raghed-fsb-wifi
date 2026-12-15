"""Check the offline Raghed study. Requires only the Python 3.10+ standard library."""
import argparse
from collections import Counter
import csv
from ipaddress import ip_network, ip_address
from itertools import combinations
import json
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
STUDY = ROOT / 'FSB_Etude'
DATA = ROOT / 'FSB_Godot' / 'data'


def require(test, message):
    if not test:
        raise ValueError(message)


def load(path):
    return json.loads(path.read_text(encoding='utf-8-sig'))


def rows(name):
    with (STUDY / (name + '.csv')).open(encoding='utf-8-sig', newline='') as f:
        stream = csv.reader(f, delimiter=';')
        next(stream)
        return list(stream)


def keyed(records, key, name):
    mapping = {key(row): row for row in records}
    require(len(mapping) == len(records), f'Duplicate key in {name}')
    return mapping


def tags(row):
    return {int(s) for s in row[6].split(',')}


def check():
    ap = keyed(rows('AP'), lambda a: a[0], 'AP')
    study = keyed(rows('Reperes_UniFi'), lambda a: a[0], 'Reperes_UniFi')
    cables = keyed(rows('Liaisons'), lambda a: a[0], 'Liaisons')
    ports = keyed(rows('Profils'), lambda a: (a[1], a[3]), 'Profils')
    racks = keyed(rows('Baies'), lambda a: a[7], 'Baies')
    vlans = keyed(rows('VLAN'), lambda a: int(a[0]), 'VLAN')
    nets = {k: ip_network(a[1]) for k, a in vlans.items()}
    for (i, a), (j, b) in combinations(nets.items(), 2):
        require(not a.overlaps(b), f'Overlapping subnets on VLANs {i}, {j}')
    for vid, row in vlans.items():
        addr = ip_address(row[3])
        require(addr in nets[vid], f'Gateway outside VLAN {vid}')
        if row[6]:
            lo, hi = map(ip_address, row[6:8])
            require(addr < lo <= hi and lo in nets[vid] and hi in nets[vid] and
                    int(hi)-int(lo)+1 == int(row[8]), f'Check DHCP pool {vid}')
    profiles = load(DATA / 'profiles.json')
    levels = load(DATA / 'floors.json')
    routes = keyed(load(DATA / 'Cables.json'), lambda x: x['id'], 'Cables.json')
    require(routes == {a['id']: a for a in load(STUDY / 'Cables.json')},
            'Game cable geometry and study cable geometry differ')
    require(len(racks) == 21 and len(levels) == 39 and
            Counter(f['level'] for f in levels) == {0:21,1:14,2:4}, 'Floor counts')
    expected = {f"IN-{f['building']}-{f['level']}" for f in levels}
    expected.update(f'AP{i:02}' for i in range(1, 9))
    require(set(ap) == set(study) == set(profiles) == expected, 'AP sets differ')
    require(set(cables) == set(routes) and len(routes) == 69, 'Route inventory')
    require(Counter(k.split('-')[0] for k in cables) == {'CU':47,'FO':20,'DAC':2},
            'Cable types')
    with ZipFile(ROOT / 'FSB_UniFi' / 'Import_39_niveaux.zip') as z:
        require(sum(k.endswith('.png') for k in z.namelist()) == 39 and z.testzip() is None,
                'Check the individual floor pack')
    for cid, c in cables.items():
        r = routes[cid]
        require((r['from'], str(r['port_from']), r['to'], str(r['port_to'])) ==
                tuple(c[2:6]), f'{cid} endpoint mismatch')
        require(abs(float(c[20]) - float(r['channel'])) < .11, f'{cid} length')
        require(ports[c[2], c[3]][4] == c[4], f'{cid} source port')
        if not cid.startswith('CU-'):
            require(ports[c[4], c[5]][4] == c[2], f'{cid} remote port')
            require(tags(ports[c[2], c[3]]) == tags(ports[c[4], c[5]]),
                    f'{cid} trunk tag mismatch')
    seen = set()
    for name, row in ap.items():
        p, u = profiles[name], study[name]
        cable, sw, port, address = row[2:6]
        vlan = int(row[7])
        c = cables[cable]
        x, y, z = p['pt']
        rack = racks[sw]
        require((sw, port, name) == tuple(c[2:5]), f'{name} patch')
        require(rack[8+int(port)] == name and float(rack[22]) <= float(rack[23]),
                f'{name} access switch inventory or PoE')
        require((u[2],u[4],u[5],u[6],u[7],u[8],u[9]) ==
                (name,sw,rack[-1],port,cable,address,'B'+rack[19]), f'{name} UI crosswalk')
        require((p['cable'], p['sw'], str(p['port']), p['ip'], p['vlan']) ==
                (cable, sw, port, address, vlan), f'{name} profile mismatch')
        require((p['channel24'], p['channel5'], row[14]) ==
                (int(row[12]), int(row[13]), '20'), f'{name} radio')
        require(address not in seen and ip_address(address) in nets[99] and
                ip_address(address) < ip_address(vlans[99][6]), f'{name} management address')
        seen.add(address)
        require(max(abs(x+578100-float(row[9])), abs(4124870-z-float(row[10])),
                    abs(y-float(c[14]))) < .02, f'{name} coordinates')
        down, up = ports[sw,port], ports[sw,'9']
        require(down[5] == up[5] == '99' and tags(down) == {10,20,40,50,vlan} and
                tags(down) <= tags(up) <= tags(ports['AGG-09','1']), f'{name} VLAN path')
    print(f"OK | {len(levels)} floors | {len(ap)} APs | {len(racks)} access switches | "
          f"{len(routes)} links | {len(nets)} proposed VLANs")
    print('Offline cross-check only. No controller connection, RF survey or cabling test.')
    return ap, study, cables


def index(data):
    ap, study, cables = data
    out = ['# Access point directory', '',
           '[Setup walkthrough](unifi-setup.md) · [Player tutorial](game-tutorial.md) · '
           '[Detailed proposal](../FSB_Etude/AP.csv)', '',
           'Find **AP06** or **IN-15-0** with your browser’s Find command. The AP name opens '
           'the relevant floor in Design Center for an authorized account. A switch label such as '
           '**Q4** means switch Q, port 4. **B16** means aggregation port 16. Each switch uplink '
           'uses its local port 9. Cable totals include patch cords. Both bands use 20 MHz in the '
           'study. Management addresses and student VLANs are proposed for a lab.', '',
           'The coordinates in the last column are metres from the upper left of the 400 × 340 m '
           'sheet, increasing right and down. They are placement targets, subject to snapping.', '']
    for code, label in [('Extérieur','Courtyards'), ('RDC','Ground floor'),
                        ('R+1','First floor'), ('R+2','Second floor')]:
        out += ['## '+label, '',
                '| AP / plan | Switch | Port | Core | Cable | Total m | 2.4 / 5 GHz | VLAN | Proposed IP | Right / down (m) |',
                '|---|---|---|---|---|---:|---|---:|---|---|']
        for name, r in sorted(ap.items()):
            if r[8] != code:
                continue
            u, c = study[name], cables[r[2]]
            out.append(f'| [{name}]({u[10]}) | {r[3]} | {u[5]}{r[4]} | {u[9]} | {r[2]} | '
                       f'{float(c[20]):.1f} | {r[12]} / {r[13]} | {r[7]} | {r[5]} | '
                       f'{float(r[9])-577900:.2f} / {4125040-float(r[10]):.2f} |')
        out += ['']
    require(sum(line.startswith('| [') for line in out) == 47, 'Missing AP rows')
    return '\n'.join(out)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write-index', action='store_true', help='Refresh docs/access-points.md')
    opts = parser.parse_args()
    page = ROOT / 'docs' / 'access-points.md'
    actual = index(check())
    if opts.write_index:
        page.write_text(actual, encoding='utf-8')
    else:
        require(page.read_text(encoding='utf-8') == actual, 'Refresh the directory with --write-index')
