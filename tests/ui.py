"""Exercise real QML controls with a disposable DMS host and a fake compositor."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory

PROJECT = Path(__file__).resolve().parents[1]


def fixture(base, dms, lang):
    def put(name, source):
        file = base / name
        file.parent.mkdir(exist_ok=True, parents=True)
        file.write_text(source.strip() + "\n")

    def singleton(name, code, imports=""):
        put(name + ".qml", f"""pragma Singleton
import QtQuick
import Quickshell
{imports}
Singleton {{
{code}
}}""")

    for name in [
        "DCommon", "Common/QmlUtils.js", "Widgets/DDivider.qml", "Widgets/DTooltip.qml",
        "Modules/DBar/Widgets/PillTooltip.qml", "Modules/Plugins/PopoutComponent.qml",
        "Modules/Plugins/PluginSettings.qml", "Modules/Plugins/ToggleSetting.qml",
        "Modules/Plugins/ColorSetting.qml",
    ]:
        dest = base / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.symlink_to(dms / name)
    for pattern in ("*.qml", "*.js"):
        for src in PROJECT.glob(pattern):
            shutil.copyfile(src, base / src.name)
    shutil.copytree(PROJECT / "outline", base / "outline")
    shutil.copyfile(PROJECT / "tests/Fixture.qml", base / "shell.qml")
    # Qt's offscreen backend has no Wayland layer shell.
    put("outline/FrameLayer.qml", """
        import QtQuick
        QtObject {
            required property var modelData
            required property var service
        }
    """)

    terms = json.loads((PROJECT / f"translations/{lang}.json").read_text())["niriCastManager"]
    singleton("Common/I18n", """
        function tr(term) { return term; }
        function trFor(id, term) { return terms[term] ?? term; }
        property var terms: (""" + json.dumps(terms) + ")")
    singleton("Common/SettingsData", "function getScreenDisplayName(screen) { return screen.name; }")
    singleton("Common/Log", "function scoped(id) { return console; }")
    singleton("Common/Paths", """
        readonly property string config: Quickshell.env("TEST_ROOT")
        function strip(path) { return path; }
        function getAppIcon(id, entry) { return entry?.icon ? Quickshell.iconPath(entry.icon) : ""; }
    """)
    singleton("Common/IdleSurfaces", "function surfaceFor(kind, screen) { return null; }")
    palette = "primary error surfaceContainerHigh surfaceText surfaceVariantText outline outlineVariant tooltipText tooltipSurface"
    geometry = "cornerRadiusL cornerRadiusXS cornerRadius fontSizeSmall fontSizeMedium fontSizeLarge fontWeightMedium spacingXS spacingS spacingM spacingL dividerWidth"
    theme = [f"readonly property color {k}: Style.{k}" for k in palette.split()]
    theme += [f"readonly property real {k}: Style.{k}" for k in geometry.split()]
    theme += ["readonly property color outlineStrong: Style.outline", "readonly property int tooltipMaxWidth: 300",
              "readonly property real windowRadius: 8"]
    singleton("Common/Theme", "\n".join(theme), "import qs.DCommon.Common")
    singleton("Services/ToastService", """
        property int errors: 0
        function showError(message, detail) { errors++; console.log(message, detail); }
    """)
    singleton("Services/NiriService", """
        property var outputs: ({
            "DP-2": {logical: {width: 1920, height: 1080}, modes: [{width: 3840, height: 2160}],
                     make: "Studio", model: "27", current_mode: 0},
            "DP-3": {logical: null},
            "eDP-1": {logical: {width: 1920, height: 1200}, make: "Laptop", model: "Display"}
        })
        property bool inOverview: false
        property var workspaces: ({1: {idx: 1, output: "DP-2", is_active: true}, 2: {name: "Studio", idx: 2, output: "eDP-1"}})
        property var windows: [
            {id: 4, workspace_id: 1, app_id: "libreoffice-impress", title: "Design review.odp",
             layout: {tile_pos_in_workspace_view: [10, 50], tile_size: [400, 500]}},
            {id: 7, workspace_id: 1, app_id: "org.kde.kate", title: "Notes.md",
             layout: {tile_pos_in_workspace_view: [420, 50], tile_size: [320, 500]}},
            {id: 8, workspace_id: 2, app_id: "org.kde.dolphin", title: "Presentations"},
            {id: 9, workspace_id: 2, app_id: "blender", title: "Prototype.blend"}
        ]
        property var casts: [{stream_id: 12, session_id: 6, is_dynamic_target: true, is_active: true,
                              kind: "PipeWire", pid: 2304, target: {Window: {id: 4}}}]
        property var sent: []
        function send(msg) { sent = sent.concat([msg.Action]); return true; }
    """)
    put("Modules/Plugins/BasePill.qml", """
        import QtQuick
        Item {
            signal pressedAt()
            signal clicked()
            property var parentScreen: ({name: "demo", width: 1280, height: 800})
            property bool isMouseHovered: false
            property int barThickness: 48
            property int barSpacing: 4
            property bool isVerticalOrientation: false
        }
    """)
    put("Modules/Plugins/PluginComponent.qml", """
        import QtQuick
        Item {
            property var pluginData: ({})
            property bool interactionActive: true
            property bool isVertical: false
            property bool surfaceLive: true
            property string layerNamespacePlugin
            property var parentScreen: ({height: 800, width: 1280})
            property int barThickness: 48
            property int popoutWidth
            property string pillIcon
            property string pillText
            property color pillIconColor
            property Component popoutContent
            function closePopoutImmediately() { interactionActive = false; }
            function runAfterPopoutClosed(fn) { closePopoutImmediately(); Qt.callLater(fn); }
            BasePill { visible: !parent.isVertical }
            BasePill { visible: parent.isVertical }
        }
    """)


def run(dms, pictures, lang, qs):
    with TemporaryDirectory() as tmp:
        root = Path(tmp)
        fixture(root, dms, lang)
        legacy = root / "niri-cast-manager.kdl"
        signature = "// Generated by Niri Cast Manager. Configure this rule in DMS.\n"
        if lang == "en":
            legacy.write_text(signature + "window-rule {\n    match is-window-cast-target=true\n}\n")
        else:
            legacy.write_text("// unmanaged config")
        env = dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                   DISPLAY="", WAYLAND_DISPLAY="test-only", NIRI_SOCKET=str(root / "no-socket"),
                   TEST_ROOT=tmp, QT_SCALE_FACTOR="1", PIPEWIRE_REMOTE="ncm-test-only")
        result = subprocess.run([qs, "--no-color", "-p", str(root)], timeout=15, env=env,
                                capture_output=True, text=True)
        output = result.stdout + result.stderr
        if result.returncode or "UI PASS" not in output or any(
            w in output for w in ["TypeError:", "ReferenceError:", "Binding loop", "Cannot assign", "Unable to assign"]
        ):
            raise SystemExit(str(result.returncode) + "\n" + output)
        assert legacy.read_text() == (signature if lang == "en" else "// unmanaged config")
        if pictures:
            pictures.mkdir(exist_ok=True, parents=True)
            for name in ("windows", "screens", "settings"):
                shutil.copyfile(root / f"{name}.png", pictures / f"{name}-{lang}.png")
            if lang == "en":
                for key in ("window", "screen", "empty", "paused"):
                    shutil.copyfile(root / f"icon-{key}.png", pictures / f"icon-{key}.png")
        print(f"UI PASS ({lang})")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dms", type=Path, help="DMS QML root with DCommon")
    parser.add_argument("--pictures", type=Path, help="save rendered examples")
    parser.add_argument("--qs", default="qs")
    options = parser.parse_args()
    dms = options.dms or next((Path(os.environ["XDG_RUNTIME_DIR"]) / "dms-shell").glob("*/DCommon")).parent
    for language in ("en", "zh_CN"):
        run(dms.resolve(), options.pictures, language, options.qs)
