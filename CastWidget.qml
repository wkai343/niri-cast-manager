import QtQuick
import qs.Common
import qs.Services
import qs.Modules.Plugins
import qs.Modules.DBar.Widgets as Bar
import qs.DCommon.Widgets
import "Casts.js" as Casts

PluginComponent {
    id: bar

    function tr(key) {
        return I18n.trFor("niriCastManager", key);
    }

    readonly property var streams: NiriService.casts
    readonly property var primaryStream: Casts.leading(streams)
    readonly property var badge: primaryStream ? Casts.describe(primaryStream, NiriService.windows, tr) : null
    readonly property bool showLabel: pluginData?.iconOnly === false && !isVertical
    readonly property string suffix: streams.length > 1 ? " +" + (streams.length - 1) : ""
    property var pending: null

    visible: streams.length > 0
    pillIcon: badge?.icon ?? ""
    pillIconColor: !primaryStream?.is_active || badge?.type === "blank" ? Theme.surfaceVariantText
                 : badge?.type === "screen" ? Theme.error : Theme.primary
    pillText: showLabel && badge ? badge.label + suffix : ""
    popoutWidth: Math.min(476, (parentScreen?.width || 600) - 32)
    layerNamespacePlugin: "niriCastManager"

    // PluginComponent provides a separate BasePill for each orientation.
    Bar.PillTooltip {
        id: tip
        objectName: "castTooltip"
        pill: bar.children.find(child => child instanceof BasePill && child.visible) ?? null
        blocked: bar.interactionActive || !bar.surfaceLive || !bar.visible
        text: hovered && !blocked ? bar.streams.map(c => Casts.describe(c, NiriService.windows, bar.tr).hint).join("\n") : ""
        customContent: StyledText {
            text: tip.text
            textFormat: Text.PlainText
            color: Theme.tooltipText
            width: Math.min(implicitWidth, Theme.tooltipMaxWidth)
            wrapMode: Text.Wrap
            font.pixelSize: Theme.fontSizeMedium
        }
    }

    popoutContent: Component {
        CastPanel {
            open: bar.interactionActive
            availableHeight: (bar.parentScreen?.height || 864) - bar.barThickness - 88
            busy: bar.pending !== null
            onAction: (kind, key) => bar.act(kind, key)
        }
    }

    function act(kind, key) {
        if (pending)
            return;
        const dynamic = streams.filter(c => c.is_dynamic_target).map(c => c.stream_id);
        pending = { type: kind, key: key, streams: dynamic };
        if (kind === "screen" || kind === "window")
            runAfterPopoutClosed(sendRequest);
        else
            sendRequest();
    }

    function sendRequest() {
        const change = pending;
        if (!change)
            return;
        const request = Casts.request(change.type, change.key, streams, NiriService.windows, NiriService.outputs);
        if (!request || !NiriService.send(request)) {
            pending = null;
            ToastService.showError(tr("The session or target is unavailable."));
            return;
        }
        if (Casts.completed(change, streams))
            pending = null;
        else
            deadline.restart();
    }

    onStreamsChanged: {
        if (deadline.running && pending && Casts.completed(pending, streams)) {
            deadline.stop();
            pending = null;
        }
        if (!streams.length && interactionActive)
            closePopoutImmediately();
    }

    Timer {
        id: deadline
        interval: 3000
        onTriggered: {
            bar.pending = null;
            ToastService.showError(bar.tr("niri did not confirm the change. Check what is being shared."));
        }
    }
}
