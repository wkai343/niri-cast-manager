import QtQuick
import Quickshell.Services.Pipewire
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import "Casts.js" as Casts

Rectangle {
    id: card
    required property var cast
    required property bool busy
    signal stopRequested()

    function tr(key) {
        return I18n.trFor("niriCastManager", key);
    }

    readonly property var info: Casts.describe(cast, NiriService.windows, tr)
    readonly property string destination: Casts.receiver(cast, Pipewire.linkGroups.values)
    readonly property string mode: cast.is_dynamic_target ? tr("Dynamic") : tr("Fixed")
    readonly property string statusText: !cast.is_active ? tr("Paused") : info.type === "blank" ? tr("Waiting")
                                  : info.type === "screen" ? tr("Entire screen") : tr("Window")
    readonly property color accent: stateColor()
    function stateColor() {
        if (!cast.is_active || info.type === "blank")
            return Theme.surfaceVariantText;
        return info.type === "screen" ? Theme.error : Theme.primary;
    }

    height: Math.max(96, labels.implicitHeight + 24)
    color: Theme.surfaceContainerHigh
    radius: Theme.cornerRadiusL

    Rectangle {
        id: disc
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: 20
        color: Qt.alpha(card.accent, 0.14)
        DIcon {
            anchors.centerIn: parent
            name: card.info.icon
            size: 23
            color: card.accent
        }
    }

    Column {
        id: labels
        anchors.left: disc.right
        anchors.right: endButton.visible ? endButton.left : parent.right
        anchors.margins: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        StyledText {
            width: parent.width
            text: card.mode + "  ·  " + card.statusText
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: card.accent
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            text: card.info.title
            textFormat: Text.PlainText
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Medium
            color: Theme.surfaceText
            elide: Text.ElideMiddle
        }

        StyledText {
            width: parent.width
            text: [card.destination, card.tr("Session") + " " + card.cast.session_id,
                   card.tr("Stream") + " " + card.cast.stream_id].filter(Boolean).join("  ·  ")
            textFormat: Text.PlainText
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideMiddle
        }
    }

    DButton {
        id: endButton
        objectName: "stopSession"
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: Casts.stoppable(card.cast)
        enabled: !card.busy
        danger: true
        variant: "tonal"
        text: card.tr("Stop")
        iconName: "stop_circle"
        horizontalPadding: 12
        onClicked: card.stopRequested()
    }
}
