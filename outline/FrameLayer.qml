pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common

PanelWindow {
    id: overlay
    required property var modelData
    required property var service
    readonly property var frames: service.tiles.filter(tile => tile.output === modelData.name)

    screen: modelData
    visible: frames.length > 0
    color: "transparent"
    mask: Region {}
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "dms:niri-cast-manager"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Repeater {
        model: overlay.frames
        Rectangle {
            required property var modelData
            // Keep the stroke outside the tile when space permits.
            readonly property real pad: Math.max(0, Math.min(overlay.service.frameWidth,
                modelData.x, modelData.y, overlay.width - modelData.x - modelData.width,
                overlay.height - modelData.y - modelData.height))
            x: modelData.x - pad
            y: modelData.y - pad
            width: modelData.width + 2 * pad
            height: modelData.height + 2 * pad
            radius: Theme.windowRadius + pad
            color: "transparent"
            border.color: overlay.service.frameColor
            border.width: overlay.service.frameWidth
        }
    }
}
