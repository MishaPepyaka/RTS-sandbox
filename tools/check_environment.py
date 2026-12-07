"""Smoke-test the installed engine and sprite renderer in an isolated directory."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def run(command, env, timeout=120):
    print('+ ' + ' '.join(map(str, command)), flush=True)
    subprocess.run(command, env=env, check=True, timeout=timeout)


def main():
    for binary in ('godot', 'blender'):
        if shutil.which(binary) is None:
            raise SystemExit(f'Missing executable: {binary}')
    with tempfile.TemporaryDirectory(prefix='rts-environment-') as directory:
        root = Path(directory)
        env = os.environ.copy()
        env["ALSOFT_DRIVERS"] = "null"
        env["SDL_AUDIODRIVER"] = "dummy"
        for variable, folder in (
            ('XDG_DATA_HOME', 'data'),
            ('XDG_CONFIG_HOME', 'config'),
            ('XDG_CACHE_HOME', 'cache'),
        ):
            target = root / folder
            target.mkdir()
            env[variable] = str(target)
        (root / 'project.godot').write_text(
            'config_version=5\n[application]\nconfig/name="RTS Environment Check"\n'
            '[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
        )
        render = root / 'render.py'
        render.write_text('''import bpy
from pathlib import Path
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 4
scene.render.resolution_x = 64
scene.render.resolution_y = 64
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 6
scene.render.filepath = str(Path(__file__).with_name('sprite.png'))
bpy.ops.render.render(write_still=True)
assert Path(scene.render.filepath).is_file(), 'PNG was not rendered'
print('BLENDER_SMOKE_OK')
''')
        smoke = root / 'smoke.gd'
        smoke.write_text('''extends SceneTree

func _initialize() -> void:
	var sprite := Image.new()
	if sprite.load("res://sprite.png") != OK:
		push_error("Cannot load Blender output")
		quit(1)
		return
	if sprite.get_width() != 64 or sprite.get_height() != 64:
		push_error("Unexpected sprite dimensions")
		quit(1)
		return
	if sprite.get_pixel(0, 0).a > 0.01 or sprite.get_pixel(32, 32).a < 0.99:
		push_error("Expected transparent background and opaque cube")
		quit(1)
		return
	print("GODOT_SMOKE_OK: loaded 64x64 Blender RGBA sprite")
	quit(0)
''')
        run(['godot', '--version'], env)
        run(['blender', '--background', '--factory-startup', '--threads', '2',
             '--python-exit-code', '1', '--python', str(render)], env)
        run(['godot', '--headless', '--path', str(root), '--script', str(smoke)], env)
    print('Environment check passed: CPU rendering and headless sprite loading.')


if __name__ == '__main__':
    main()
