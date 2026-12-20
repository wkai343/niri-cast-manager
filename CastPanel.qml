import QtQuick
import qs.Common
import qs.Services
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "Casts.js" as Casts

PopoutComponent {
    id: panel

    required property bool open
    required property bool busy
    required property real availableHeight
    signal action(string kind, var key)

    function tr(key) {
        return I18n.trFor("niriCastManager", key);
    }

    readonly property var streams: NiriService.casts
    readonly property var dynamic: streams.filter(c => c.is_dynamic_target)
    readonly property bool canSwitch: dynamic.length > 0
    readonly property bool sharingScreen: streams.some(c => Casts.target(c).type === "screen")
    readonly property bool hasTarget: dynamic.some(c => Casts.target(c).type !== "blank")
    property bool screens: false
    readonly property string kind: screens ? "screen" : "window"

    // Do not reveal a list of window titles just by opening the controls on a shared screen.
    function resetTab() {
        screens = sharingScreen;
        choices.positionViewAtBeginning();
    }

    Component.onCompleted: resetTab()
    onOpenChanged: if (open) resetTab()
    onSharingScreenChanged: if (sharingScreen) screens = true
    onScreensChanged: Qt.callLater(() => choices.positionViewAtBeginning())

    headerText: tr("Screen sharing")
    spacing: Theme.spacingS
    headerActions: Component {
        DButton {
            objectName: "clearTarget"
            visible: panel.canSwitch
            enabled: panel.hasTarget && !panel.busy
            text: panel.tr("Clear target")
            iconName: "hide_source"
            variant: "text"
            horizontalPadding: 8
            onClicked: panel.action("blank", null)
        }
    }

    DListView {
        id: sessions
        objectName: "sessions"
        width: parent.width
        model: panel.streams
        clip: true
        fadeEdges: false
        spacing: 4
        height: Math.min(contentHeight, Math.max(112, panel.availableHeight * (panel.canSwitch ? 0.35 : 0.67)))
        delegate: SessionCard {
            required property var modelData
            width: sessions.width
            cast: modelData
            busy: panel.busy
            onStopRequested: panel.action("stop", cast.session_id)
        }
    }

    StyledText {
        id: note
        width: parent.width
        leftPadding: 8
        rightPadding: 8
        topPadding: 4
        visible: !!text
        text: !panel.canSwitch ? panel.tr("To switch sources, choose “niri Dynamic Cast Target” when starting a share.")
              : panel.dynamic.length > 1 ? panel.tr("Switching or clearing affects all dynamic streams.")
              : panel.sharingScreen && !panel.screens ? panel.tr("Window titles may be visible to viewers.")
              : ""
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }

    DButtonGroup {
        id: tabs
        objectName: "sources"
        visible: panel.canSwitch
        width: parent.width
        fillWidth: true
        checkEnabled: false
        model: [
            { text: panel.tr("Windows"), icon: "web_asset" },
            { text: panel.tr("Screens"), icon: "desktop_windows" }
        ]
        currentIndex: panel.screens ? 1 : 0
        onSelectionChanged: (index, selected) => {
            if (selected)
                panel.screens = index === 1;
        }
    }

    DListView {
        id: choices
        objectName: "choices"
        visible: panel.canSwitch && count > 0
        width: parent.width
        readonly property int rowHeight: Math.max(60, Theme.fontSizeMedium + Theme.fontSizeSmall + 30)
        readonly property real budget: panel.availableHeight - panel.headerHeight - sessions.height
                                       - tabs.height - (note.visible ? note.implicitHeight : 0) - 5 * panel.spacing
        height: Math.min(count * (rowHeight + spacing) - spacing, rowHeight * 5 + spacing * 4, Math.max(rowHeight, budget))
        spacing: 3
        clip: true
        fadeEdges: false

        // Binding the model to titles would reset the scroll position with each update.
        readonly property string keys: JSON.stringify(!panel.canSwitch ? [] : panel.screens
            ? Casts.displayKeys(NiriService.outputs) : NiriService.windows.map(w => w.id))
        model: JSON.parse(keys)

        delegate: SourceRow {
            required property var modelData
            required property int index
            width: choices.width
            height: choices.rowHeight
            firstInGroup: index === 0
            lastInGroup: index === choices.count - 1
            kind: panel.kind
            source: panel.screens ? Casts.displayInfo(String(modelData), NiriService.outputs[modelData])
                  : Casts.windowInfo(NiriService.windows.find(w => w.id === modelData), NiriService.workspaces, panel.tr)
            isSelected: panel.dynamic.some(c => Casts.selected(c, kind, modelData))
            enabled: !panel.busy
            onClicked: panel.action(kind, modelData)
        }
    }

    StyledText {
        width: parent.width
        padding: Theme.spacingM
        visible: panel.canSwitch && choices.count === 0
        text: panel.screens ? panel.tr("No enabled screens") : panel.tr("No windows available")
        color: Theme.surfaceVariantText
        horizontalAlignment: Text.AlignHCenter
    }
}
