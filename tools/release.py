"""Check a local release, build the plugin ZIP and prepare the registry entry."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
PLUGIN = json.loads((ROOT / "plugin.json").read_text())
REPO = PLUGIN["repo"].split("/")[-1]
FILES = [
    "plugin.json", "LICENSE", "README.md", "README.zh-CN.md", "CHANGELOG.md",
    "CastWidget.qml", "CastPanel.qml", "SessionCard.qml", "SourceRow.qml",
    "FrameService.qml", "outline/FrameLayer.qml", "Preferences.qml", "Casts.js", "outline/Frame.js",
    "translations/en.json", "translations/zh_CN.json", "examples/binds.kdl",
    "docs/icon-window.png", "docs/icon-screen.png", "docs/icon-empty.png", "docs/icon-paused.png",
    "docs/RELEASING.md", "docs/windows-en.png", "docs/screens-en.png", "docs/settings-en.png",
    "docs/windows-zh_CN.png", "docs/screens-zh_CN.png", "docs/settings-zh_CN.png",
]


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def verify():
    require(re.fullmatch(r"[a-z][A-Za-z0-9]*", PLUGIN["id"]), "Invalid plugin ID")
    require(re.fullmatch(r"\d+\.\d+\.\d+", PLUGIN["version"]), "Invalid version")
    require(PLUGIN["repo"] == f"https://github.com/{PLUGIN['author']}/{REPO}", "Unexpected repository")
    require(PLUGIN["author"] in (ROOT / "LICENSE").read_text(), "Check license attribution")
    for path in list(PLUGIN["components"].values()) + [PLUGIN["settings"]]:
        require(str(Path(path)) in FILES, f"Missing entry point {path}")

    strings = set()
    for name in FILES:
        src = ROOT / name
        require(src.is_file() and not src.is_symlink(), f"Missing file or symlink {name}")
        if src.suffix == ".png":
            require(src.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), f"Invalid screenshot {name}")
            continue
        data = src.read_text()
        require(not re.search(r"/home/[^/]+/|/run/user/|/tmp/", data), f"Local reference in {name}")
        if src.suffix in (".js", ".qml"):
            strings.update(re.findall(r'\b(?:tr\(|trFor\(pluginId, )"([^"]+)"', data))
        if src.suffix == ".md":
            for link in re.findall(r"\]\(([^)]+)\)", data):
                if "://" not in link and not link.startswith("#"):
                    rel = (src.parent / link.split("#")[0]).resolve().relative_to(ROOT)
                    require(str(rel) in FILES, f"Broken relative link in {name}: {rel}")
    for language in ("en", "zh_CN"):
        terms = json.loads((ROOT / f"translations/{language}.json").read_text())[PLUGIN["id"]]
        require(set(terms) == strings and all(terms.values()), f"Check {language} translations: {strings ^ set(terms)}")
    subprocess.run(["node", "--test", "tests/model.test.cjs"], cwd=ROOT, check=True)
    subprocess.run(["niri", "validate", "-c", str(ROOT / "examples/binds.kdl")], check=True)


def registry_entry():
    fields = ("id", "name", "capabilities", "repo", "author", "description",
              "compositors", "dependencies", "requires_dms")
    entry = {key: PLUGIN[key] for key in fields}
    entry.update(category="utilities", distro=["any"],
                 screenshot=f"https://raw.githubusercontent.com/{PLUGIN['author']}/{REPO}/main/docs/windows-en.png")
    dest = DIST / "registry" / "plugins" / f"{PLUGIN['author'].lower()}-{REPO}.json"
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(entry, indent=4) + "\n")
    return dest


def check_registry(checkout, entry):
    # Run the registry's own validator in a scratch copy. Leave the checkout alone.
    with tempfile.TemporaryDirectory() as work:
        base = Path(work)
        for name in [".github", "plugins", "edit/plugins", "themes"]:
            shutil.copytree(checkout / name, base / name)
        for path in (base / "plugins").glob("*.json"):
            if path.name != entry.name:
                require(json.loads(path.read_text())["id"] != PLUGIN["id"], f"ID used by {path.name}")
        shutil.copyfile(entry, base / "plugins" / entry.name)
        import sys
        subprocess.run([sys.executable, ".github/generate.py", "--validate"], cwd=base, check=True)


def archive():
    dest = DIST / f"{REPO}-v{PLUGIN['version']}.zip"
    with ZipFile(dest, "w") as bundle:
        for name in sorted(FILES):
            info = ZipInfo(f"{PLUGIN['id']}/{name}", (1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            bundle.writestr(info, (ROOT / name).read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(dest) as bundle:
        require(bundle.testzip() is None, "Damaged ZIP")
        for name in FILES:
            require(bundle.read(f"{PLUGIN['id']}/{name}") == (ROOT / name).read_bytes(), name)
    (DIST / "SHA256SUMS").write_text(f"{sha256(dest.read_bytes()).hexdigest()}  {dest.name}\n")
    return dest


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--registry", type=Path, help="local Dux registry checkout to validate against")
    args = parser.parse_args()
    verify()
    entry_file = registry_entry()
    if args.registry:
        check_registry(args.registry, entry_file)
    print(archive())
    print(entry_file)
