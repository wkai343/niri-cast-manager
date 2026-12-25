import QtQuick
import Quickshell
import qs.Services
import qs.Common
import qs.DCommon.Widgets

ShellRoot {
    id: test

    QtObject {
        id: store
        signal pluginDataChanged(string id)
        signal pluginUnloaded(string id)
        property var data: ({ enabled: true, windowFrameWidth: 2 })
        property var availablePlugins: ({})
        function loadPluginData(id, key, fallback) { return data[key] ?? fallback; }
        function savePluginData(id, key, value) {
            if (data[key] === value)
                return;
            data[key] = value;
            pluginDataChanged(id);
        }
    }

    FrameService {
        id: outline
        pluginId: "niriCastManager"
        pluginService: store
    }

    Window {
        visible: true
        width: 600
        height: 850
        CastWidget { id: widget }
        Rectangle {
            id: badge
            x: 536
            width: 34
            height: 34
            radius: 17
            color: "#211f26"
            DIcon {
                anchors.centerIn: parent
                name: widget.pillIcon
                color: widget.pillIconColor
                size: 22
            }
        }
        Rectangle {
            id: preview
            width: widget.popoutWidth
            height: panel.height + 32
            color: "#211f26"
            Loader {
                id: panel
                x: 16
                y: 16
                width: parent.width - 32
                sourceComponent: widget.popoutContent
            }
        }
        Rectangle {
            id: settings
            x: 0
            y: 0
            visible: false
            width: 520
            height: prefs.height + 40
            color: "#211f26"
            Preferences {
                id: prefs
                x: 20
                y: 20
                width: parent.width - 40
                pluginService: store
            }
        }
    }

    function check(ok, reason) {
        if (!ok) {
            console.error("FAILED", reason);
            Qt.quit();
            throw new Error(reason);
        }
    }
    function find(item, name) {
        if (item.objectName === name)
            return item;
        for (const child of item.children) {
            const hit = find(child, name);
            if (hit)
                return hit;
        }
        return null;
    }
    function saveBadge(name) {
        test.check(badge.grabToImage(result => {
            test.check(result.saveToFile(Quickshell.env("TEST_ROOT") + "/icon-" + name + ".png"), "write icon");
        }), "render icon");
    }
    function save(item, name) {
        timer.stop();
        check(item.grabToImage(result => {
            check(result.saveToFile(Quickshell.env("TEST_ROOT") + "/" + name + ".png"), "write preview");
            timer.start();
        }), "render");
    }

    Timer {
        id: timer
        running: true
        interval: 370
        repeat: true
        property int stage: 0
        readonly property var sent: NiriService.sent
        onTriggered: {
            const list = test.find(panel, "choices");
            const tabs = test.find(panel, "sources");
            const cast = NiriService.casts[0];
            switch (stage++) {
            case 0:
                test.check(ToastService.errors === 0 && outline.frameWidth === 2 && test.find(prefs, "thickness").value === 2, "initial frame");
                test.check(outline.tiles.length === 1 && outline.tiles[0].x === 10, "initial window");
                test.check(widget.pillIcon === "web_asset" && widget.pillText === "", "icon");
                test.check(list.count === 4 && list.itemAtIndex(0).isSelected, "window list");
                test.saveBadge("window");
                test.save(preview, "windows");
                break;
            case 1:
                tabs.selectItem(1);
                break;
            case 2:
                test.check(sent.length === 0 && list.count === 2, "tab selection or disabled output");
                list.itemAtIndex(0).clicked();
                break;
            case 3:
                test.check(!widget.interactionActive && sent[0].SetDynamicCastMonitor.output === "DP-2", "screen");
                NiriService.casts = [Object.assign({}, cast, {target: {Output: {name: "DP-2"}}})];
                widget.interactionActive = true;
                break;
            case 4:
                test.check(!outline.tiles.length, "no outline on screen share");
                test.check(widget.pillIcon === "desktop_windows" && tabs.currentIndex === 1 && list.itemAtIndex(0).isSelected, "screen privacy");
                test.check(widget.pending === null, "monitor acknowledged");
                test.saveBadge("screen");
                test.save(preview, "screens");
                break;
            case 5:
                test.find(panel, "clearTarget").clicked();
                test.check(!!sent[1].ClearDynamicCastTarget, "clear");
                NiriService.casts = [Object.assign({}, cast, {target: "Nothing"})];
                tabs.selectItem(0);
                break;
            case 6:
                test.check(!outline.tiles.length, "no outline after clear");
                test.check(widget.pillIcon === "stop_screen_share" && list.count === 4, "blank");
                test.saveBadge("empty");
                list.itemAtIndex(1).clicked();
                break;
            case 7:
                test.check(sent[2].SetDynamicCastWindow.id === 7, "window");
                NiriService.casts = [Object.assign({}, cast, {stream_id: 13, is_dynamic_target: false, target: {Window: {id: 7}}})];
                widget.interactionActive = true;
                break;
            case 8:
                test.check(outline.tiles.length === 1 && outline.tiles[0].x === 420, "fixed window");
                test.check(!tabs.visible && !list.visible, "fixed session");
                test.find(test.find(panel, "sessions").itemAtIndex(0), "stopSession").clicked();
                test.check(sent[3].StopCast.session_id === 6, "stop");
                NiriService.casts = [];
                test.check(!widget.visible && !widget.interactionActive, "hidden");
                settings.visible = true;
                break;
            case 9:
                test.check(!outline.tiles.length, "remove outline on stop");
                test.check(prefs.height > 180, "settings");
                test.save(settings, "settings");
                break;
            case 10:
                test.find(prefs, "thickness").commit(6);
                prefs.content.find(o => o.settingKey === "windowFrameColor").value = "#0284ab";
                break;
            case 11:
                test.check(outline.frameWidth === 6 && outline.frameColor.toString() === "#0284ab", "frame update");
                break;
            case 12:
                const windowCast = {is_active: true, stream_id: 13, session_id: 7, is_dynamic_target: true,
                                    kind: "PipeWire", target: {Window: {id: 7}}};
                const screenCast = Object.assign({}, windowCast, {stream_id: 15, target: {Output: {name: "DP-2"}}});
                NiriService.casts = [windowCast, screenCast];
                widget.pluginData = {iconOnly: false};
                test.check(widget.pillText === "DP-2 +1", "multiple streams");
                test.find(widget, "castTooltip").pill.isMouseHovered = true;
                break;
            case 13:
                const tip = test.find(widget, "castTooltip");
                test.check(tip.shown && tip.text.includes("Notes.md") && tip.text.includes("DP-2"), "tooltip");
                widget.interactionActive = true;
                test.check(!tip.shown && tabs.currentIndex === 1, "suppress hover while open");
                widget.isVertical = true;
                test.check(widget.pillText === "", "vertical bar");
                NiriService.casts = [Object.assign({}, cast, {is_active: false})];
                test.check(widget.pillIcon === "pause_circle" && !outline.tiles.length, "paused");
                test.check(sent.length === 4, "no implicit sharing");
                break;
            case 14:
                test.save(badge, "icon-paused");
                break;
            case 15:
                const previewCast = Object.assign({}, cast, {kind: "ExtImageCopyCapture", is_active: true});
                const share = Object.assign({}, cast, {stream_id: 24, is_active: true, target: {Window: {id: 4}}});
                NiriService.casts = [previewCast];
                test.check(!outline.tiles.length, "Dock preview");
                NiriService.casts = [previewCast, share];
                test.check(outline.tiles.length === 1 && outline.tiles[0].x === 10, "preview while sharing another window");
                NiriService.inOverview = true;
                test.check(!outline.tiles.length, "overview");
                NiriService.inOverview = false;
                store.savePluginData("niriCastManager", "windowFrame", false);
                test.check(!outline.tiles.length, "disable outline");
                store.savePluginData("niriCastManager", "windowFrame", true);
                test.check(outline.tiles.length === 1, "restore outline");
                store.pluginUnloaded("niriCastManager");
                test.check(ToastService.errors === 0 && !outline.tiles.length, "unload");
                console.info("UI PASS");
                Qt.quit();
            }
        }
    }
}
