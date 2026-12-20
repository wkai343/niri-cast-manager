import QtQuick
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import "Casts.js" as Casts

DListItem {
    id: row
    required property var source
    required property string kind

    Accessible.name: source.title + ", " + source.detail

    Item {
        id: icon
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: width

        Image {
            id: appIcon
            anchors.fill: parent
            sourceSize.width: 40
            sourceSize.height: 40
            fillMode: Image.PreserveAspectFit
            source: row.source.app ? Paths.getAppIcon(row.source.app, DesktopEntries.heuristicLookup(row.source.app)) : ""
            asynchronous: true
        }

        DIcon {
            anchors.centerIn: parent
            visible: appIcon.status !== Image.Ready
            name: Casts.sourceIcon(row.kind)
            color: row.contentColor
            size: 24
        }
    }

    Column {
        anchors.left: icon.right
        anchors.right: tick.left
        anchors.margins: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StyledText {
            width: parent.width
            text: row.source.title
            textFormat: Text.PlainText
            color: row.contentColor
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            visible: text.length > 0
            text: row.source.detail
            textFormat: Text.PlainText
            color: row.supportingContentColor
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideMiddle
        }
    }

    DIcon {
        id: tick
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        name: "check_circle"
        opacity: row.isSelected ? 1 : 0
        size: 20
        color: row.contentColor
        filled: true
    }
}
