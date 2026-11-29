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
    property bool mouseAreaActive: false
    property bool devicesExpanded: false
    property real peerOffset: 0
    readonly property int devicePanelHeight: panel.active ? panel.height + 16 : 0
    signal toggleDevices()

    Lib.Card {
        width: tile.width
        height: tile.height - tile.devicePanelHeight
    }
    Lib.Card {
        visible: tile.devicesExpanded
        x: Math.min(0, tile.peerOffset)
        y: tile.height - tile.devicePanelHeight
        width: tile.width + Math.abs(tile.peerOffset)
        height: tile.devicePanelHeight
    }
    ToolButton {
        anchors.top: parent.top
        width: parent.width
        height: parent.height - tile.devicePanelHeight
        enabled: tile.mouseAreaActive
        Accessible.name: tile.title + ", " + tile.statusText
        Accessible.expanded: tile.devicesExpanded
        onClicked: tile.toggleDevices()
        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon { source: tile.iconName; implicitWidth: 18; implicitHeight: 18 }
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
            Kirigami.Icon {
                implicitWidth: 14
                implicitHeight: 14
                source: tile.devicesExpanded ? "arrow-up" : "arrow-down"
            }
        }
    }
    Loader {
        id: panel
        x: Math.min(0, tile.peerOffset) + 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        width: tile.width + Math.abs(tile.peerOffset) - 24
        active: tile.devicesExpanded
        sourceComponent: tile.details
    }
}
