#!/usr/bin/env python3
"""Validador estático del prototipo 3D de Ceniza de Ámbar.

Comprueba referencias a recursos, datos narrativos, audio, modelos, licencias y
metadatos de exportación sin abrir el editor ni ejecutar el juego.

Uso:
    python3 tools/validate_3d.py
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors: list[str] = []
warnings: list[str] = []
checks = 0


def ok(condition: bool, message: str) -> None:
    global checks
    checks += 1
    if not condition:
        errors.append(message)


def warn(condition: bool, message: str) -> None:
    if not condition:
        warnings.append(message)


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def scan_resource_paths() -> None:
    pattern = re.compile(r'"(res://[^"\n]+)"')
    files = list(ROOT.glob("scripts/**/*.gd"))
    files += list(ROOT.glob("scenes/**/*.tscn"))
    files += list(ROOT.glob("tests/**/*.gd"))
    files += [ROOT / "project.godot", ROOT / "export_presets.cfg"]
    for file in files:
        if not file.exists():
            continue
        for match in pattern.finditer(read(file)):
            value = match.group(1)
            if "%" in value or "{" in value:
                continue
            target = ROOT / value.replace("res://", "")
            ok(target.exists(), f"{file.relative_to(ROOT)} referencia un recurso inexistente: {value}")


def scan_audio_calls() -> None:
    sfx_pattern = re.compile(r'play_sfx\("([a-z0-9_]+)"')
    music_pattern = re.compile(r'play_music\("([a-z0-9_]+)"')
    aliases = {"robledal", "cripta", "boss_raiz", "victoria"}
    for file in (ROOT / "scripts").rglob("*.gd"):
        if file.name == "audio_manager.gd":
            continue
        text = read(file)
        for sfx in sfx_pattern.findall(text):
            ok((ROOT / "assets/audio/sfx" / f"{sfx}.wav").exists(), f"SFX inexistente: {sfx}")
        for track in music_pattern.findall(text):
            if track in aliases:
                continue
            ok((ROOT / "assets/audio/music" / f"{track}.wav").exists(), f"Música inexistente: {track}")


def scan_models() -> None:
    pattern = re.compile(r'LevelKit\.add_(nature|town|dungeon)\([^,\n]+,\s*"([^"]+)"')
    for file in (ROOT / "scripts").rglob("*.gd"):
        for kind, model_id in pattern.findall(read(file)):
            candidate = ROOT / "assets/models" / kind / f"{model_id}.glb"
            if not candidate.exists():
                # Algunas llamadas usan ids con prefijo distinto según el pack.
                candidates = list((ROOT / "assets/models").rglob(f"{model_id}.glb"))
                ok(bool(candidates), f"Modelo inexistente en {file.name}: {kind}/{model_id}")
    for glb in (ROOT / "assets/models").rglob("*.glb"):
        ok(glb.stat().st_size > 0, f"Modelo vacío: {glb.relative_to(ROOT)}")


def validate_cutscenes() -> dict:
    path = ROOT / "data/cutscenes.json"
    ok(path.exists(), "Falta data/cutscenes.json")
    if not path.exists():
        return {}
    try:
        data = json.loads(read(path))
    except json.JSONDecodeError as exc:
        errors.append(f"cutscenes.json no es JSON válido: {exc}")
        return {}
    for scene_id in ("prologue", "boss_raiz", "ending_canto"):
        ok(scene_id in data, f"Falta la cutscene {scene_id}")
    pages_total = 0
    voices_total = 0
    for scene_id, scene in data.items():
        ok(isinstance(scene.get("pages"), list) and scene["pages"], f"Cutscene sin páginas: {scene_id}")
        image = str(scene.get("image", ""))
        if image:
            ok((ROOT / image.replace("res://", "")).exists(), f"Arte inexistente en {scene_id}: {image}")
        music = str(scene.get("music", ""))
        if music:
            ok((ROOT / "assets/audio/music" / f"{music}.wav").exists(),
               f"Música inexistente en {scene_id}: {music}")
        for index, page in enumerate(scene.get("pages", [])):
            ok(isinstance(page, dict), f"Página no estructurada en {scene_id}: {index}")
            if not isinstance(page, dict):
                continue
            pages_total += 1
            ok(bool(str(page.get("text", "")).strip()), f"Página sin texto en {scene_id}: {index}")
            portrait = str(page.get("portrait", ""))
            if portrait:
                ok((ROOT / "assets/portraits" / f"{portrait}.png").exists(),
                   f"Retrato inexistente en {scene_id}: {portrait}")
            voice = str(page.get("voice", ""))
            if voice:
                voices_total += 1
                ok((ROOT / voice.replace("res://", "")).exists(),
                   f"Voz inexistente en {scene_id}: {voice}")
    ok(pages_total >= 9, f"Pocas páginas narradas: {pages_total}")
    ok(voices_total >= 4, f"Pocas páginas con voz: {voices_total}")
    return {"pages": pages_total, "voices": voices_total}


def validate_dialogues() -> int:
    path = ROOT / "data/dialogues.json"
    ok(path.exists(), "Falta data/dialogues.json")
    if not path.exists():
        return 0
    try:
        data = json.loads(read(path))
    except json.JSONDecodeError as exc:
        errors.append(f"dialogues.json no es JSON válido: {exc}")
        return 0
    for dialogue_id in ("maren_intro", "maren_hint", "maren_gate", "maren_victory", "tilo", "eco_liria"):
        ok(dialogue_id in data, f"Falta el diálogo {dialogue_id}")
    for dialogue_id, entry in data.items():
        ok(bool(entry.get("lines")), f"Diálogo sin líneas: {dialogue_id}")
        portrait = str(entry.get("portrait", ""))
        if portrait:
            ok((ROOT / "assets/portraits" / f"{portrait}.png").exists(),
               f"Retrato inexistente en {dialogue_id}: {portrait}")
        for choice in entry.get("choices", []):
            ok(bool(choice.get("text")), f"Opción sin texto en {dialogue_id}")
            ok(bool(choice.get("action")), f"Opción sin acción en {dialogue_id}")
    return len(data)


def validate_project() -> None:
    project = read(ROOT / "project.godot")
    ok('config/version="0.1.0"' in project, "La versión del proyecto no es 0.1.0")
    ok('run/main_scene="res://scenes/Main.tscn"' in project, "La escena principal no está configurada")
    ok('renderer/rendering_method="gl_compatibility"' in project, "El renderizador no es GL Compatibility")
    ok('window/handheld/orientation=0' in project, "La orientación Android no es horizontal")
    for autoload in ("EventBus", "Settings", "GameState", "SaveSystem", "AudioManager"):
        ok(re.search(rf'^{autoload}="\*res://', project, re.MULTILINE) is not None,
           f"Falta el autoload {autoload}")
    for scene in ("scenes/Main.tscn", "assets/ui/icon.png"):
        ok((ROOT / scene).exists(), f"Falta {scene}")

    presets = read(ROOT / "export_presets.cfg")
    ok('version/name="0.1.0"' in presets, "La versión de exportación no es 0.1.0")
    ok("version/code=1" in presets, "El versionCode no es 1")
    ok('package/unique_name="com.sombraluz.cenizaambar3d"' in presets, "El paquete release no coincide")
    ok('package/unique_name="com.sombraluz.cenizaambar3d.debug"' in presets, "El paquete debug no coincide")
    ok("architectures/arm64-v8a=true" in presets, "Falta arm64-v8a")
    ok("architectures/armeabi-v7a=false" in presets, "No debe exportarse armeabi-v7a")
    ok("permissions/vibrate=true" in presets, "Falta el permiso de vibración")
    ok("permissions/wake_lock=true" in presets, "Falta el permiso wake lock")
    ok("exclude_filter=\"tools/*, build/*, tests/*, *.md\"" in presets,
       "El filtro de exportación no excluye herramientas, pruebas y documentación")
    ok("include_filter=\"assets/fonts/OFL-*.txt, assets/licenses/*.txt\"" in presets,
       "Los textos de licencia no se incluyen en el APK")
    for keystore in ("build/debug.keystore", "build/release.keystore"):
        ok((ROOT / keystore).exists(), f"Falta el keystore {keystore}")


def validate_licenses() -> dict:
    packs = {
        "Kenney_Mini_Characters_CC0.txt": "Mini Characters",
        "Kenney_Mini_Dungeon_CC0.txt": "Mini Dungeon",
        "Kenney_Nature_Kit_CC0.txt": "Nature Kit",
        "Kenney_Fantasy_Town_Kit_CC0.txt": "Fantasy Town Kit",
    }
    for filename, title in packs.items():
        path = ROOT / "assets/licenses" / filename
        ok(path.exists(), f"Falta la licencia de {title}")
        if path.exists():
            text = read(path)
            ok("CC0" in text or "Creative Commons Zero" in text,
               f"La licencia de {title} no declara CC0")
            ok("Kenney" in text, f"La licencia de {title} no acredita a Kenney")
    fonts = ROOT / "assets/fonts"
    ofl = list(fonts.glob("OFL-*.txt"))
    ok(len(ofl) >= 3, "Faltan textos OFL de las fuentes")
    model_count = len(list((ROOT / "assets/models").rglob("*.glb")))
    return {"models": model_count, "font_licenses": len(ofl)}


def validate_no_web() -> None:
    for file in list((ROOT / "scripts").rglob("*.gd")):
        text = read(file)
        ok("HTTPRequest" not in text and "JavaScriptBridge" not in text and "WebView" not in text,
           f"Tecnología web detectada en {file.name}")
        ok("http://" not in text and "https://" not in text,
           f"URL externa en tiempo de ejecución en {file.name}")


def main() -> int:
    scan_resource_paths()
    scan_audio_calls()
    scan_models()
    narrative = validate_cutscenes()
    dialogue_count = validate_dialogues()
    validate_project()
    licenses = validate_licenses()
    validate_no_web()

    voice_files = len(list((ROOT / "assets/audio/voice").glob("*.mp3")))
    sfx_files = len([p for p in (ROOT / "assets/audio/sfx").glob("*.wav")])
    music_files = len([p for p in (ROOT / "assets/audio/music").glob("*.wav")])
    print("=== VALIDADOR ESTÁTICO 3D ===")
    print(f"Comprobaciones: {checks}")
    print(f"Modelos GLB: {licenses['models']} · diálogos: {dialogue_count} · "
          f"páginas narradas: {narrative.get('pages', 0)} · voces: {voice_files}")
    print(f"Audio: {music_files} temas · {sfx_files} efectos · "
          f"licencias de fuentes: {licenses['font_licenses']}")
    if warnings:
        print("\nAvisos:")
        for item in warnings:
            print("  -", item)
    if errors:
        print(f"\nERRORES ({len(errors)}):")
        for item in errors:
            print("  -", item)
        return 1
    print("\nTODO OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
