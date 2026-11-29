import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../lib" as Lib

Item {
    id: tile
    required property string title
    required property string statusText
    required property string iconName
    required property Component details
    required property Component headerSwitch
    property bool mouseAreaActive: false
    property bool devicesExpanded: false
    readonly property int horizontalInset: 12
    readonly property int devicePanelHeight: panel.active ? panel.height + 16 : 0
    signal toggleDevices()

    Lib.Card { anchors.fill: parent }
    ToolButton {
        anchors.top: parent.top
        width: parent.width
        height: parent.height - tile.devicePanelHeight
        leftPadding: tile.horizontalInset
        rightPadding: tile.horizontalInset
        enabled: tile.mouseAreaActive
        Accessible.name: tile.title + ", " + tile.statusText
        Accessible.expanded: tile.devicesExpanded
        ToolTip.text: tile.statusText
        ToolTip.visible: hovered && !tile.devicesExpanded
        onClicked: tile.toggleDevices()
        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon { visible: tile.devicesExpanded; source: tile.iconName; implicitWidth: 18; implicitHeight: 18 }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { text: tile.title; Layout.fillWidth: true; elide: Text.ElideRight }
                Label {
                    text: tile.statusText
                    Layout.fillWidth: true
                    font: Kirigami.Theme.smallFont
                    opacity: 0.75
                    elide: Text.ElideRight
                }
            }
            Loader {
                sourceComponent: tile.headerSwitch
            }
            Kirigami.Icon {
                implicitWidth: 14
                implicitHeight: 14
                source: tile.devicesExpanded ? "arrow-up" : "arrow-down"
            }
        }
    }
    Loader {
        id: panel
        x: tile.horizontalInset
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        width: tile.width - 2 * tile.horizontalInset
        active: tile.devicesExpanded
        sourceComponent: tile.details
    }
}
