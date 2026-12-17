#!/usr/bin/env python3
"""Ejecuta Godot en una copia temporal con guardados exclusivos de pruebas."""
import argparse
import re
from pathlib import Path
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument('--godot', default=shutil.which('godot') or '/Applications/Godot.app/Contents/MacOS/Godot')
args = parser.parse_args()
source = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='valdris-regression-') as directory:
    project = Path(directory) / 'project'
    shutil.copytree(source, project, ignore=shutil.ignore_patterns('.git', '.godot', '.claude', '.agents', '.codex', '.DS_Store', '__pycache__'))
    config = project / 'project.godot'
    text = config.read_text()
    # Inject under [application] without changing the user's project or saves.
    text = re.sub(r'^config/(?:use_custom_user_dir|custom_user_dir_name)\s*=.*$', '', text, flags=re.MULTILINE)
    text = text.replace('[application]', '[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="ValdrisValidation"', 1)
    config.write_text(text)
    subprocess.run([args.godot, '--headless', '--path', str(project), '--editor', '--import', '--log-file', str(Path(directory) / 'import.log')], check=True, timeout=180)
    for scene, extra in [('votos_regression', []), ('verde_regression', []), ('escucha_regression', []), ('lengua_regression', []), ('cosecha_regression', []), ('anillo_regression', []), ('bailarin_regression', []), ('capitan_regression', []), ('destinos_regression', []), ('testigo_regression', []), ('clea_regression', []), ('letania_regression', []), ('regression', []), ('regression', ['--', '--verify-snapshot']), ('damage_regression', []), ('health_regression', []), ('finale_regression', []), ('eye_regression', []), ('eye_hand_regression', []), ('audio_regression', []), ('event_choice_regression', []), ('ritual_ui_regression', []), ('archive_ui_regression', []), ('event_relic_regression', []), ('battle_ui_regression', []), ('interaction_regression', []), ('encounter_variety_regression', []), ('map_ui_regression', []), ('refuge_regression', []), ('card_face_regression', []), ('boss_phase_regression', []), ('tactical_enemies_regression', []), ('event_removal_regression', [])]:
        result = subprocess.run([args.godot, '--headless', '--path', str(project), '--scene', f'res://tests/{scene}.tscn', '--log-file', str(Path(directory) / 'test.log'), *extra], capture_output=True, text=True, timeout=120)
        print(result.stdout, end='')
        print(result.stderr, end='')
        if result.returncode or 'SCRIPT ERROR' in result.stderr or 'CHECK FAILED' in result.stderr:
            raise SystemExit(result.returncode or 1)
