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
    required property bool radioOn
    required property bool radioAvailable
    signal setRadio(bool enable)
    property bool mouseAreaActive: false
    property bool devicesExpanded: false
    readonly property int horizontalInset: 12
    readonly property int devicePanelHeight: panel.active ? panel.height + 16 : 0
    signal toggleDevices()

    Lib.Card { anchors.fill: parent }
    RowLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: tile.horizontalInset
        anchors.rightMargin: tile.horizontalInset
        height: parent.height - tile.devicePanelHeight
        spacing: Kirigami.Units.smallSpacing
        enabled: tile.mouseAreaActive
        ToolButton {
            Layout.fillWidth: true
            Layout.fillHeight: true
            padding: 0
            background: Rectangle { color: Kirigami.Theme.textColor; opacity: parent.visualFocus ? 0.12 : 0 }
            enabled: tile.radioAvailable
            Accessible.name: tile.title
            Accessible.checkable: true
            Accessible.checked: tile.radioOn
            ToolTip.text: tile.statusText
            ToolTip.visible: hovered
            onClicked: tile.setRadio(!tile.radioOn)
            contentItem: RowLayout {
                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: width / 2
                    color: tile.radioOn ? "#007681" : Kirigami.Theme.alternateBackgroundColor
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: tile.iconName
                        isMask: true
                        color: tile.radioOn ? "white" : Kirigami.Theme.textColor
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: tile.title; Layout.fillWidth: true }
                    Item {
                        id: subtitle
                        Layout.fillWidth: true
                        implicitHeight: caption.implicitHeight
                        clip: true
                        readonly property real overflow: Math.max(0, caption.implicitWidth - width)
                        Label {
                            id: caption
                            text: tile.statusText
                            font: Kirigami.Theme.smallFont
                            opacity: 0.75
                        }
                        SequentialAnimation {
                            running: tile.visible && subtitle.overflow > 0
                            loops: Animation.Infinite
                            onStopped: caption.x = 0
                            PauseAnimation { duration: 1400 }
                            NumberAnimation { target: caption; property: "x"; from: 0; to: -subtitle.overflow; duration: Math.max(500, subtitle.overflow * 40) }
                            PauseAnimation { duration: 1200 }
                            PropertyAction { target: caption; property: "x"; value: 0 }
                        }
                    }
                }
            }
        }
        ToolButton {
            Layout.minimumWidth: 24
            Layout.preferredWidth: 24
            Layout.fillHeight: true
            padding: 2
            background: Rectangle { color: Kirigami.Theme.textColor; opacity: parent.visualFocus ? 0.12 : 0 }
            text: i18n("%1 details", tile.title)
            contentItem: Item {
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: tile.devicesExpanded ? "arrow-up" : "arrow-down"
                    isMask: true
                    color: Kirigami.Theme.textColor
                }
            }
            Accessible.expanded: tile.devicesExpanded
            onClicked: tile.toggleDevices()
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
