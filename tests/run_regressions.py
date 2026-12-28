#!/usr/bin/env python3
"""Ejecuta Godot en una copia temporal con guardados exclusivos de pruebas."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


def cases(project):
    for path in sorted((project / 'tests').glob('*regression.tscn')):
        yield path.stem, []
        if path.stem == 'regression':
            yield path.stem, ['--', '--verify-snapshot']


def run_suite(project, godot, directory):
    failures = []
    tests = list(cases(project))
    if not tests:
        raise SystemExit('No se encontraron pruebas de regresión.')
    for scene, extra in tests:
        # Solo la verificación de reinicio comparte perfil con su primera ejecución.
        profile = directory / scene
        profile.mkdir(exist_ok=True)
        label = scene + ('_snapshot' if extra else '')
        print(f'--- {label} ---', flush=True)
        command = [godot, '--verbose', '--headless', '--path', str(project), '--scene',
                   f'res://tests/{scene}.tscn', '--log-file', str(directory / (label + '.log')), *extra]
        try:
            result = subprocess.run(command, capture_output=True, text=True,
                                    env=dict(os.environ, HOME=str(profile), CFFIXED_USER_HOME=str(profile),
                                             XDG_DATA_HOME=str(profile), APPDATA=str(profile), CASOS=''),
                                    timeout=600 if scene == 'bestiario_regression' else 180)
        except subprocess.TimeoutExpired:
            print(f'Tiempo agotado en {label}')
            failures.append(label)
            continue
        output = result.stdout + result.stderr
        print(output, end='')
        markers = ('SCRIPT ERROR', 'CHECK FAILED', 'ObjectDB instances leaked',
                   'resources still in use at exit', 'RID allocations of type', 'Orphan StringName: process_frame')
        if result.returncode or any(marker in output for marker in markers):
            failures.append(label)
    print(f'{len(tests)} ejecuciones, {len(failures)} fallidas', *failures)
    return int(bool(failures))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--godot', default=shutil.which('godot') or '/Applications/Godot.app/Contents/MacOS/Godot')
    args = parser.parse_args()
    source = Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix='valdris-regression-') as directory:
        root = Path(directory)
        project = root / 'project'
        ignored = shutil.ignore_patterns('.git', '.godot', '.claude', '.agents', '.codex', '.DS_Store', '__pycache__')
        shutil.copytree(source, project, ignore=ignored)
        config = project / 'project.godot'
        text = re.sub(r'^config/(?:use_custom_user_dir|custom_user_dir_name)\s*=.*$', '', config.read_text(), flags=re.MULTILINE)
        config.write_text(text.replace('[application]', '[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="ValdrisValidation"', 1))
        subprocess.run([args.godot, '--headless', '--path', str(project), '--editor', '--import',
                        '--log-file', str(root / 'import.log')], check=True, timeout=600)
        return run_suite(project, args.godot, root)


if __name__ == '__main__':
    raise SystemExit(main())
