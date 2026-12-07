"""Run Godot integration checks without touching player saves or preferences."""
import os
from pathlib import Path
import subprocess
import tempfile

from prepare_demo import prepare

ROOT = Path(__file__).resolve().parents[1]
# The sandbox disallows editor discovery listeners. These diagnostics are
# unrelated to import success; all other engine errors fail this runner.
EDITOR_NETWORK_ERRORS = (
    'ERROR: Condition "_sock == -1" is true. Returning: FAILED',
    'ERROR: Condition "err != OK" is true. Returning: ERR_CANT_CREATE',
)


def run(arguments, env, editor=False):
    try:
        result = subprocess.run(
            ['godot', '--headless', '--path', str(ROOT / 'game'), *arguments],
            env=env, capture_output=True, text=True, timeout=90,
        )
    except subprocess.TimeoutExpired as error:
        for stream in (error.stdout, error.stderr):
            if stream:
                print(stream.decode(errors='replace') if isinstance(stream, bytes) else stream)
        raise SystemExit('Godot check timed out before completion') from error
    output = result.stdout + result.stderr
    errors = [line for line in output.splitlines()
              if ('ERROR:' in line or 'Parse Error:' in line)
              and not (editor and line.startswith(EDITOR_NETWORK_ERRORS))]
    if result.returncode or errors:
        print(output)
        raise SystemExit(result.returncode or 1)
    if not editor:
        print(output)
    return output


def main():
    prepare()
    with tempfile.TemporaryDirectory(prefix='rts-tests-') as directory:
        env = os.environ.copy()
        for key in ('XDG_DATA_HOME', 'XDG_CONFIG_HOME', 'XDG_CACHE_HOME'):
            env[key] = directory
        run(['--editor', '--import', '--quit'], env, editor=True)
        arena = run(['--script', 'res://tests/test_arena.gd'], env)
        if 'ARENA TESTS:' not in arena or '0 failures' not in arena:
            raise SystemExit('Arena tests did not finish successfully')
        run(['--quit-after', '60'], env)
        run(['res://scenes/sandbox.tscn', '--quit-after', '60'], env)
    print('Godot integration checks and main-scene smoke test passed.')


if __name__ == '__main__':
    main()
