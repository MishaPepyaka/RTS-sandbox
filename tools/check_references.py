"""Check downloaded references against their recorded hashes and archive CRCs."""
import hashlib
import json
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[1] / 'references'


def main():
    entries = json.loads((ROOT / 'manifest.json').read_text())['downloads']
    for entry in entries:
        path = ROOT / 'downloads' / entry['file']
        data = path.read_bytes()
        if len(data) != entry['bytes']:
            raise SystemExit(f'Size mismatch: {path}')
        if hashlib.sha256(data).hexdigest() != entry['sha256']:
            raise SystemExit(f'Hash mismatch: {path}')
        if path.suffix == '.zip':
            with zipfile.ZipFile(path) as archive:
                bad = archive.testzip()
                if bad is not None:
                    raise SystemExit(f'Archive CRC failure: {bad}')
        print(f'OK {entry["file"]}')
    print(f'Checked {len(entries)} local reference downloads.')


if __name__ == '__main__':
    main()
