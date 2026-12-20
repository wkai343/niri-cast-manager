import QtQuick
import Quickshell.Io
import qs.Common
import qs.Services
import "Frame.js" as Frame

QtObject {
    id: service

    required property string pluginId
    required property var pluginService

    function setting(key, fallback) {
        return pluginService.loadPluginData(pluginId, key, fallback);
    }

    function reportError() {
        ToastService.showError(I18n.trFor(pluginId, "Could not update the window frame."), file.path);
    }

    function sync() {
        const enabled = setting("enabled", true) && setting("windowFrame", true);
        const next = Frame.rule(enabled, setting("windowFrameWidth", Frame.defaultWidth),
                               setting("windowFrameColor", Frame.defaultColor));
        file.reload();
        const current = file.text();
        if (current === next)
            return;
        if (!file.missing && (!file.loaded || !current.startsWith(Frame.signature))) {
            reportError();
            return;
        }
        file.setText(next);
    }

    readonly property FileView file: FileView {
        property bool missing: false
        path: Paths.strip(Paths.config) + "/niri-cast-manager.kdl"
        printErrors: false
        blockAllReads: true
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        onLoaded: missing = false
        onLoadFailed: error => missing = error === FileViewError.FileNotFound
        onSaved: missing = false
        onSaveFailed: service.reportError()
    }

    readonly property Timer debounce: Timer {
        interval: 180
        onTriggered: service.sync()
    }

    readonly property Connections events: Connections {
        target: service.pluginService
        function onPluginDataChanged(id) {
            if (id === service.pluginId)
                service.debounce.restart();
        }
        function onPluginUnloaded(id) {
            if (id === service.pluginId && !service.setting("enabled", true))
                service.sync();
        }
    }

    Component.onCompleted: sync()
}
