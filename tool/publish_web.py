#!/usr/bin/env python3
"""Build Flutter Web and stage a text-only GitHub Pages snapshot.

The publish route (GitHub connector) carries UTF-8 files only, so binary
assets (icon fonts, wasm, png) cannot be uploaded. Icon fonts are embedded
base64 into index.html (see web/index.html fetch interceptor); CanvasKit is
loaded from Flutter's CDN by the bootstrap. Run from the project root:
    python3 tool/publish_web.py
Stages the snapshot in ../sun-tracking-pages.
"""
import base64, pathlib, shutil, subprocess, sys

root = pathlib.Path(__file__).resolve().parent.parent
flutter = pathlib.Path.home() / "tools/flutter/bin/flutter"
subprocess.run([str(flutter), "build", "web", "--release",
                "--base-href", "/Sun-tracking/"], cwd=root, check=True)
build = root / "build/web"
index = (build / "index.html").read_text()
for placeholder, font in [
    ("__MATERIAL_ICONS_B64__", build / "assets/fonts/MaterialIcons-Regular.otf"),
    ("__CUPERTINO_ICONS_B64__",
     build / "assets/packages/cupertino_icons/assets/CupertinoIcons.ttf"),
]:
    assert placeholder in index, placeholder
    index = index.replace(placeholder, base64.b64encode(font.read_bytes()).decode())
assert "__MATERIAL_ICONS_B64__" not in index
out = root.parent / "sun-tracking-pages"
if out.exists():
    shutil.rmtree(out)
out.mkdir()
(out / ".nojekyll").write_text("")
(out / "index.html").write_text(index)
for rel in ["flutter.js", "flutter_bootstrap.js", "flutter_service_worker.js",
            "main.dart.js", "manifest.json", "version.json",
            "assets/AssetManifest.json", "assets/AssetManifest.bin.json",
            "assets/FontManifest.json", "assets/NOTICES",
            "assets/shaders/ink_sparkle.frag"]:
    src = build / rel
    if src.exists():
        dst = out / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
print("staged", out, "index", len(index))
