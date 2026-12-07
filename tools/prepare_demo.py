"""Stage verified reference atlases and native units for the local Godot demo."""
import hashlib
import json
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[1]
ATLAS_FILES = {
    'FinalFootman.png': 'footman.png',
    'FinalGrunt.png': 'grunt.png',
    'HumanBuildings.png': 'human_buildings.png',
    'OrcishBuildings.png': 'orc_buildings.png',
    'summerTiles.png': 'terrain.png',
    'archer.png': 'archer.png',
    'TrollAxethrower.png': 'axethrower.png',
    'gryphonRider.png': 'gryphon.png',
    'dragon.png': 'dragon.png',
    'projectiles.png': 'projectiles.png',
}


def prepare():
    manifest = json.loads((ROOT / 'references/manifest.json').read_text())
    hashes = {entry['file']: entry['sha256'] for entry in manifest['downloads']}
    target = ROOT / 'game/assets'
    target.mkdir(exist_ok=True)
    for source_name, target_name in ATLAS_FILES.items():
        relative = 'warcraft2/' + source_name
        source = ROOT / 'references/downloads' / relative
        if not source.is_file():
            raise SystemExit(f'Missing reference: {source}. See references/README.md.')
        if hashlib.sha256(source.read_bytes()).hexdigest() != hashes[relative]:
            raise SystemExit(f'Reference hash mismatch: {source}')
        destination = target / target_name
        if not destination.exists() or destination.read_bytes() != source.read_bytes():
            shutil.copyfile(source, destination)
    for relative in ('starcraft/bwmapgfx.zip', 'red-alert/ra-quickinstall.zip', 'starcraft/iscript.bin', 'starcraft/images.dat', 'starcraft/images.tbl', 'starcraft/sprites.dat', 'warcraft2/maindat.war'):
        source = ROOT / 'references/downloads' / relative
        if hashlib.sha256(source.read_bytes()).hexdigest() != hashes[relative]:
            raise SystemExit(f'Reference hash mismatch: {source}')
    from import_native_units import build
    native = build()
    print(f"Base atlases and {len(native['units'])} imported unit atlases ready; original references unchanged.")


if __name__ == '__main__':
    prepare()
