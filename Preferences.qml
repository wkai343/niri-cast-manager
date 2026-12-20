import QtQuick
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import "Frame.js" as Frame

PluginSettings {
    id: prefs
    pluginId: "niriCastManager"

    function tr(key) {
        return I18n.trFor("niriCastManager", key);
    }

    ToggleSetting {
        settingKey: "iconOnly"
        label: prefs.tr("Show only the icon")
        description: prefs.tr("Hover for the screen name or window title. Vertical bars always use an icon.")
        defaultValue: true
    }

    ToggleSetting {
        id: frame
        settingKey: "windowFrame"
        label: prefs.tr("Outline shared windows")
        description: prefs.tr("A sharp shadow marks the window without resizing it. Entire screens have no outline.")
        defaultValue: true
    }

    ColorSetting {
        id: ink
        visible: frame.value
        settingKey: "windowFrameColor"
        label: prefs.tr("Outline color")
        defaultValue: Frame.defaultColor
    }

    Column {
        width: parent.width
        visible: frame.value
        spacing: Theme.spacingS

        // Only user input writes a preference. Loading a page must preserve stored values.
        function loadValue() {
            size.value = Frame.thickness(prefs.loadValue("windowFrameWidth", Frame.defaultWidth));
        }
        Component.onCompleted: loadValue()

        StyledText {
            id: sizeLabel
            text: prefs.tr("Outline thickness")
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }
        DSlider {
            id: size
            objectName: "thickness"
            Accessible.name: sizeLabel.text
            width: parent.width
            minimum: 1
            maximum: 8
            value: Frame.defaultWidth
            unit: " px"
            wheelEnabled: false
            upDownKeysStep: false
            onSliderValueChanged: newValue => prefs.saveValue("windowFrameWidth", newValue)
        }
    }

    Rectangle {
        width: parent.width
        height: 72
        visible: frame.value
        radius: Theme.cornerRadiusL
        color: Theme.surfaceContainerHigh
        border.color: ink.value
        border.width: Frame.thickness(size.value)
        StyledText {
            anchors.centerIn: parent
            text: prefs.tr("Shared window") + "  ·  " + parent.border.width + " px"
            color: Theme.surfaceText
            font.pixelSize: Theme.fontSizeMedium
        }
    }

    Column {
        width: parent.width
        visible: frame.value
        spacing: Theme.spacingS

        StyledText {
            width: parent.width
            wrapMode: Text.WordWrap
            text: prefs.tr("One-time setup for the outline. Add this line at the end of niri/config.kdl.")
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
        }

        StyledText {
            width: parent.width
            text: Frame.includeLine
            font.pixelSize: Theme.fontSizeSmall
            isMonospace: true
            color: Theme.surfaceText
            wrapMode: Text.Wrap
        }

        DButton {
            text: prefs.tr("Copy include line")
            iconName: "content_copy"
            variant: "tonal"
            onClicked: Quickshell.clipboardText = Frame.includeLine
        }
    }
}
