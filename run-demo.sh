#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
python "$project_dir/tools/prepare_demo.py"
godot --headless --path "$project_dir/game" --editor --import --quit
exec godot --path "$project_dir/game" "$@"
