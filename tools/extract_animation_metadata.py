"""Extract frame rectangles from the pinned reference project's config.xml."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
UNITS = {'footman': 'humans/footman', 'archer': 'humans/elvenArcher',
         'gryphon': 'humans/gryphonRider', 'grunt': 'orcs/grunt',
         'axethrower': 'orcs/trollAxethrower', 'dragon': 'orcs/dragon'}


def rectangle(node):
    return [int(node.get(key)) for key in ('x', 'y', 'w', 'h')]


def extract():
    root = ET.parse(ROOT / 'references/downloads/warcraft2/config.xml').getroot()
    units = {}
    for name, path in UNITS.items():
        animations = root.find('entities/dynamicEntities/' + path + '/animations')
        units[name] = {animation.tag: [rectangle(frame) for frame in animation.findall('frame')]
                       for animation in animations}
    particles = root.find('particles')
    effects = {name: [rectangle(frame) for frame in particles.find(path).findall('frame')]
               for name, path in {'axe': 'trollAxe', 'fire': 'dragonFire',
                                  'frost': 'gryphonFire'}.items()}
    effects['arrow'] = {node.tag: rectangle(node) for node in particles.find('towerArrows')}
    return {'units': units, 'effects': effects}


if __name__ == '__main__':
    destination = ROOT / 'game/data/animations.json'
    destination.write_text(json.dumps(extract(), indent=2) + '\n')
    print('Extracted directional movement, attack, death and projectile frame rectangles.')
