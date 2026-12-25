pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services
import "outline" as Outline
import "outline/Frame.js" as Frame

QtObject {
    id: root

    required property string pluginId
    required property var pluginService

    property bool enabled: false
    property int frameWidth: Frame.defaultWidth
    property color frameColor: Frame.defaultColor
    readonly property var targets: enabled ? Frame.sharedWindowIds(NiriService.casts) : null
    readonly property var tiles: targets?.size && !NiriService.inOverview
                                 ? Frame.visibleTiles(targets, NiriService.windows, NiriService.workspaces) : []

    function setting(key, fallback) {
        return pluginService.loadPluginData(pluginId, key, fallback);
    }

    function sync() {
        frameWidth = Frame.thickness(setting("windowFrameWidth", Frame.defaultWidth));
        frameColor = Frame.color(setting("windowFrameColor", Frame.defaultColor));
        enabled = setting("enabled", true) && setting("windowFrame", true);
    }

    readonly property Connections events: Connections {
        target: root.pluginService
        function onPluginDataChanged(id) {
            if (id === root.pluginId)
                root.sync();
        }
        function onPluginUnloaded(id) {
            if (id === root.pluginId)
                root.enabled = false;
        }
    }

    // Neutralize the 1.0.0 rule once. Leave the include valid and never
    // create a file on new installs or replace a user's own configuration.
    readonly property FileView legacyFile: FileView {
        path: Paths.strip(Paths.config) + "/niri-cast-manager.kdl"
        printErrors: false
        blockAllReads: true
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        onSaveFailed: root.reportError()
    }

    function reportError() {
        ToastService.showError(I18n.trFor(pluginId, "Could not remove the old window outline rule."), legacyFile.path);
    }

    Component.onCompleted: {
        const current = legacyFile.text();
        const updated = Frame.withoutLegacyRule(current);
        if (legacyFile.loaded && updated !== current)
            legacyFile.setText(updated);
        sync();
    }

    readonly property Variants outlines: Variants {
        model: root.tiles.length ? Quickshell.screens : []

        delegate: Outline.FrameLayer {
            service: root
        }
    }
}
